#!/usr/bin/env python3
"""fe-warm.py — the reader side of the warm unit-test runner (`fe-check.sh <KEY> warm`, lib/fe-warm.sh).

The watcher reruns only the spec files a change reaches and its JSON report holds only that rerun, so the
truth about the suite is the MERGE of the last full run and every incremental report since — kept in
<LOGS>/warm-state.json, one entry per spec file, folded in log order by the watcher's own shell (never by a
later reader, which could miss a report between two calls).

  merge <warm.json> <state.json> [--full]     fold one report in; --full replaces the state (the first run)
  test  <LOGS> <WT> <timeout-s> [--pidfile <f>] [--expect <spec>…] [--only <spec>…]
        wait until the watcher is quiet AND its last cycle started after the newest edit under <WT>/src
        (plus angular.json / package.json / tsconfig*.json), then print the verdict from the state.
        --expect: spec files (relative to WT) that must be in the state, else exit 5 — a spec file created
        after the watcher started is NOT an entry point of its bundle (the Angular builder fixes the list at
        start), so the caller restarts the watcher. --only: judge just these files (the spec-author's slice);
        without it the whole state is judged (the suite as the watcher knows it).
        --pidfile: the runner's pidfile — a missing file or a dead pid ends the wait at once (exit 3)
        instead of sitting on the deadline after a worktree-stop or a crash.
        exit 0 pass · 1 fail · 3 build failed (the ✘ [ERROR] lines printed) or the runner is gone · 5 spec unknown to the runner
        · 6 the runner bundles a spec file that no longer exists (deleted / renamed: restart), or an edit
        landed mid-build and no cycle followed it (restart) · 124 timeout
        · 2 usage
  status <LOGS>                                one line: last cycle, files, failures
  first  <state.json>                          the first spec file the watcher knows (fe-warm.sh's prime target)

Self-test: tests/fe-warm-selftest.py (synthetic logs, no worktree) — run it after any change here.
"""
import json
import os
import signal
import re
import sys
import time

START = ('Changes detected. Rebuilding...', 'Building...')
END_FAILED = 'Application bundle generation failed'
END_MERGED = 'fe-warm: merged'
END_NORERUN = 'No test specifications to rerun'
END_EXITED = 'fe-warm: ng test exited'
END_MERGEFAIL = 'fe-warm: merge failed'
WATCH_ROOTS = ('src',)
WATCH_FILES = ('angular.json', 'package.json')
SETTLE_MS = 1000       # a cycle counts once it has been quiet this long (a queued change shows up well within it)
REACT_MS = 10000       # an edit the watcher has not reacted to after this long touched nothing it watches
GONE_MS = 3000         # a missing pidfile / dead pid must persist this long: a restart by a parallel caller rewrites it within ~1 s


def now_ms():
    return int(time.time() * 1000)


def load_json(path, default):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def write_json(path, data):
    tmp = path + '.tmp'
    with open(tmp, 'w') as f:
        json.dump(data, f)
    os.replace(tmp, path)


def merge(report_path, state_path, full):
    report = None
    for _ in range(4):                      # vitest truncates + rewrites the file: a torn read is retried
        report = load_json(report_path, None)
        if report is not None:
            break
        time.sleep(0.3)
    if report is None:
        print('fe-warm: merge failed — unreadable ' + report_path)
        return 1
    state = {'files': {}, 'runs': 0} if full else load_json(state_path, {'files': {}, 'runs': 0})
    files = state.setdefault('files', {})
    at = now_ms()
    for r in report.get('testResults', []):
        tests = r.get('assertionResults', [])
        files[r['name']] = {
            'status': r.get('status', 'failed'),
            'tests': len(tests),
            'failed': [{'name': a.get('fullName', '?'), 'message': (a.get('failureMessages') or [''])[0][:600]}
                       for a in tests if a.get('status') == 'failed'],
            'message': (r.get('message') or '')[:600],
            'at': at,
        }
    state['runs'] = state.get('runs', 0) + 1
    state['updated'] = at
    if full:
        state['full_at'] = at
    write_json(state_path, state)
    n_failed = sum(1 for v in files.values() if v['status'] != 'passed')
    print('fe-warm: merged %d file(s) (%s) · state %d files · failed %d'
          % (len(report.get('testResults', [])), 'full' if full else 'incremental', len(files), n_failed))
    return 0


LOG_TAIL = 512 * 1024   # the reader needs only the last cycles; a day of rebuilds (≈300 lines each) must not slow every poll


def read_log(path):
    out = []
    try:
        with open(path, 'rb') as fb:
            fb.seek(0, os.SEEK_END)
            size = fb.tell()
            fb.seek(max(0, size - LOG_TAIL))
            chunk = fb.read().decode('utf-8', errors='replace')
        if size > LOG_TAIL:
            chunk = chunk.split('\n', 1)[1] if '\n' in chunk else ''   # drop the cut first line
        for line in chunk.splitlines():
            if True:
                m = re.match(r'(\d{13}) (.*)$', line)
                if m:
                    out.append((int(m.group(1)), m.group(2)))
    except OSError:
        pass
    return out


def latest_edit_ms(wt):
    latest = 0
    names = list(WATCH_FILES) + [n for n in os.listdir(wt) if n.startswith('tsconfig') and n.endswith('.json')]
    for name in names:
        try:
            latest = max(latest, os.stat(os.path.join(wt, name)).st_mtime_ns // 1_000_000)
        except OSError:
            pass
    for root in WATCH_ROOTS:
        for d, _dirs, fnames in os.walk(os.path.join(wt, root)):
            for fn in fnames:
                try:
                    latest = max(latest, os.stat(os.path.join(d, fn)).st_mtime_ns // 1_000_000)
                except OSError:
                    pass
    return latest


def edited_between(wt, a, b):
    """True when a file under WATCH_ROOTS was last written in [a, b) ms — the watcher was not running yet."""
    for root in WATCH_ROOTS:
        for d, _dirs, fnames in os.walk(os.path.join(wt, root)):
            for fn in fnames:
                try:
                    m = os.stat(os.path.join(d, fn)).st_mtime_ns // 1_000_000
                except OSError:
                    continue
                if a <= m < b:
                    return True
    return False


def is_start(text):
    return text.lstrip().startswith('❯') and any(s in text for s in START)


def last_event(lines):
    """(index, ts, kind) of the last start/end event in the log, kind ∈ start·failed·merged·norerun·exited·none."""
    for i in range(len(lines) - 1, -1, -1):
        ts, text = lines[i]
        if END_FAILED in text:
            return i, ts, 'failed'
        if text.startswith(END_MERGED):
            return i, ts, 'merged'
        if END_NORERUN in text:
            return i, ts, 'norerun'
        if text.startswith(END_EXITED):
            return i, ts, 'exited'
        if text.startswith(END_MERGEFAIL):
            return i, ts, 'mergefail'
        if is_start(text):
            return i, ts, 'start'
    return -1, 0, 'none'


def cycle_start(lines, end_index):
    """ts of the start line of the cycle that ended at end_index — its bundle read the files then (L-075)."""
    for i in range(end_index, -1, -1):
        if is_start(lines[i][1]):
            return lines[i][0]
    return lines[end_index][0] if end_index >= 0 else 0   # no start logged (a trimmed log): judge by its end


def build_errors(lines, end_index):
    """The ✘ [ERROR] blocks of the cycle that ended at end_index — the builder logs them AFTER its
    `generation failed` line, so the scan runs on to the next cycle's start (or the end of the log)."""
    start = 0
    for i in range(end_index, -1, -1):
        if is_start(lines[i][1]):
            start = i
            break
    stop = len(lines)
    for i in range(end_index + 1, len(lines)):
        if is_start(lines[i][1]):
            stop = i
            break
    out, grab = [], 0
    for _, text in lines[start:stop]:
        if '[ERROR]' in text:
            grab = 4
        if grab > 0 and text.strip():
            out.append(text)
            grab -= 1
    return out[:24]


def stale_entry_points(errors):
    """Spec files the watcher still bundles but that are gone from disk (deleted or renamed after the
    start): the build stays broken until a restart — `Could not resolve "<abs path>"`."""
    gone = []
    for e in errors:
        m = re.search(r'Could not resolve "([^"]+)"', e)
        if m and os.path.isabs(m.group(1)) and not os.path.exists(m.group(1)):
            gone.append(m.group(1))
    return gone


def rel(wt, path):
    return os.path.relpath(path, wt) if path.startswith(wt + os.sep) else path


def resume_runner(pidfile):
    """SIGCONT this ticket's runner group. Another session's cold ng test freezes every live runner
    (fe-check.sh warm_pause) and may hold it for minutes; a reader that resumed only once, at its start,
    timed out waiting on a frozen watcher — so the wait loop resumes its own runner on every poll."""
    if not pidfile:
        return
    try:
        with open(pidfile) as f:
            os.killpg(int(f.read().strip()), signal.SIGCONT)
    except (OSError, ValueError):
        pass


def runner_alive(pidfile):
    if not pidfile:
        return True
    try:
        with open(pidfile) as f:
            pid = int(f.read().strip())
        os.kill(pid, 0)
        return True
    except (OSError, ValueError):
        return False


def norm_spec(wt, s):
    """A spec path as the caller typed it → relative to the worktree, the shape the state is compared in."""
    s = os.path.normpath(s)
    if os.path.isabs(s):
        return rel(wt, os.path.realpath(s))
    return s


def cmd_test(logs, wt, timeout_s, expect, only, pidfile=''):
    wt = os.path.realpath(wt)
    expect = [norm_spec(wt, s) for s in expect]
    only = [norm_spec(wt, s) for s in only]
    log_path = os.path.join(logs, 'warm.log')
    state_path = os.path.join(logs, 'warm-state.json')
    deadline = now_ms() + int(float(timeout_s) * 1000)
    note = ''
    gone_since = 0
    while True:
        resume_runner(pidfile)
        lines = read_log(log_path)
        idx, ts, kind = last_event(lines)
        latest = latest_edit_ms(wt)
        now = now_ms()
        if runner_alive(pidfile):
            gone_since = 0
        elif gone_since == 0:
            gone_since = now
        if kind == 'exited' or (gone_since and now - gone_since >= GONE_MS):
            print('🔴 warm runner — gone (ng test exited, stopped or crashed); the next fe-check.sh <KEY> test starts a fresh one')
            return 3
        if kind == 'mergefail':
            print('🔴 warm runner — its last report could not be merged (%s); restart it: fe-check.sh <KEY> cold warm' % lines[idx][1])
            return 3
        if kind == 'failed' and (ts > latest or now - latest >= REACT_MS):
            errors = build_errors(lines, idx)
            gone = stale_entry_points(errors)
            if gone:
                print('🟠 warm runner is stale: %d spec file(s) it bundles no longer exist (%s)'
                      % (len(gone), ' '.join(rel(wt, g) for g in gone)))
                return 6
            print('🔴 build failed — the watcher could not bundle the tree; no spec ran:')
            for e in errors:
                print('    ' + e)
            return 3
        began = cycle_start(lines, idx)   # its bundle read the files when it began, not when it ended
        ready = kind in ('merged', 'norerun') and began > latest and now - ts >= SETTLE_MS
        if not ready and kind in ('merged', 'norerun') and began <= latest < ts and now - latest >= REACT_MS:
            print('🟠 warm runner is stale: an edit landed mid-build and no cycle followed it')
            return 6
        if not ready and kind in ('merged', 'norerun') and ts <= latest and now - latest >= REACT_MS:
            # the watcher saw nothing to rebuild after the newest edit: its last cycle still holds
            ready = True
            note = ' · no rebuild after the last edit (nothing the bundle watches changed)'
        if ready:
            break
        if now >= deadline:
            what = {'start': 'still rebuilding',
                    'none': 'no cycle logged yet (the first run takes ~50 s)'}.get(kind, 'waiting for the watcher to catch up')
            print('🔴 warm runner — TIMEOUT: %s (log %s)' % (what, log_path))
            return 124
        time.sleep(0.5)

    # an edit made while the first full build ran is invisible to the watcher, and a later cycle that rebuilt
    # nothing («Modified: 0») does not cure it: the merged state still holds the old file (L-095)
    start0 = next((t for t, x in lines if x.startswith('fe-warm: starting')), 0)
    full_at = load_json(state_path, {}).get('full_at', 0)
    if start0 and full_at > start0 and edited_between(wt, start0, full_at):
        print('🟠 warm runner is stale: a file changed during its first full build, before the watcher ran')
        return 6

    state = load_json(state_path, {'files': {}})
    files = {p: v for p, v in state.get('files', {}).items() if os.path.exists(p)}
    known = {rel(wt, p) for p in files}
    missing = [s for s in expect + only if s not in known]
    if missing:
        print('🟠 warm runner does not know %d spec file(s): %s' % (len(missing), ' '.join(missing)))
        return 5
    only_set = set(only)
    judged = {p: v for p, v in files.items() if not only_set or rel(wt, p) in only_set}
    failed = {p: v for p, v in judged.items() if v['status'] != 'passed'}
    n_tests = sum(v['tests'] for v in judged.values())
    n_ftests = sum(len(v['failed']) for v in judged.values())
    scope = ('%d spec file(s)' % len(only)) if only else 'the suite as the watcher knows it'
    cycle_age = (now_ms() - ts) // 1000
    # the tally in vitest's own two-line shape: fe-check.sh and the HUD pane read `Test Files` / `Tests` lines
    files_failed = ('%d failed | ' % len(failed)) if failed else ''
    tests_failed = ('%d failed | ' % n_ftests) if n_ftests else ''
    print(' Test Files  %s%d passed (%d)' % (files_failed, len(judged) - len(failed), len(judged)))
    print('      Tests  %s%d passed (%d)' % (tests_failed, n_tests - n_ftests, n_tests))
    print('   %s · warm runner, cycle %ds ago%s' % (scope, cycle_age, note))
    if failed:
        for p, v in failed.items():
            print(' FAIL  %s' % rel(wt, p))
            if v['message'] and not v['failed']:
                print('       ' + v['message'].splitlines()[0][:200])
            for t in v['failed'][:60]:   # red-proof.sh reads every failed scenario from these lines
                print('   × %s' % t['name'])
                for line in [x for x in t['message'].splitlines() if x.strip()][:3]:
                    print('       ' + line[:200])
        return 1
    if only:
        for p in sorted(judged):
            print(' PASS  %s (%d)' % (rel(wt, p), judged[p]['tests']))
    return 0


def cmd_status(logs):
    lines = read_log(os.path.join(logs, 'warm.log'))
    _idx, ts, kind = last_event(lines)
    state = load_json(os.path.join(logs, 'warm-state.json'), {'files': {}})
    files = state.get('files', {})
    n_failed = sum(1 for v in files.values() if v['status'] != 'passed')
    age = (now_ms() - ts) // 1000 if ts else -1
    print('last cycle: %s%s · state: %d files, %d failed, %d run(s)'
          % (kind, (' %ds ago' % age) if age >= 0 else '', len(files), n_failed, state.get('runs', 0)))
    return 0


def main(argv):
    if len(argv) >= 4 and argv[1] == 'merge':
        return merge(argv[2], argv[3], '--full' in argv[4:])
    if len(argv) >= 5 and argv[1] == 'test':
        expect, only, mode, pidfile = [], [], None, ''
        rest = list(argv[5:])
        while rest:
            a = rest.pop(0)
            if a == '--pidfile':
                pidfile = rest.pop(0) if rest else ''
            elif a == '--expect':
                mode = expect
            elif a == '--only':
                mode = only
            elif mode is not None:
                mode.append(a)
        return cmd_test(argv[2], argv[3], argv[4], expect, only, pidfile)
    if len(argv) >= 3 and argv[1] == 'status':
        return cmd_status(argv[2])
    if len(argv) >= 3 and argv[1] == 'first':
        files = sorted(load_json(argv[2], {'files': {}}).get('files', {}))
        print(files[0] if files else '')
        return 0 if files else 1
    print(__doc__)
    return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv))
