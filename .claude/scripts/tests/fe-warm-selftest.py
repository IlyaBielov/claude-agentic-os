#!/usr/bin/env python3
"""fe-warm-selftest.py — the reader (lib/fe-warm.py) against synthetic watcher logs: no worktree, no ng, ~5 s.

Run it after touching fe-warm.py:  python3 -I .claude/scripts/tests/fe-warm-selftest.py
Each case builds a warm.log + warm-state.json in a temp dir and a fake worktree with a spec file, points
the reader at this process as the "runner" (its own pid is alive; a bogus pidfile is "gone"), and checks
the exit code and the first line. Exit 0 = all cases pass; the failing case is named otherwise.
"""
import importlib.util
import io
import os
import sys
import tempfile
import time
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('fe_warm', os.path.join(HERE, '..', 'lib', 'fe-warm.py'))
W = importlib.util.module_from_spec(spec)
spec.loader.exec_module(W)

NOW = lambda: int(time.time() * 1000)  # noqa: E731


class Case:
    def __init__(self, name):
        self.name = name
        self.dir = tempfile.mkdtemp(prefix='fe-warm-selftest-')
        self.logs = os.path.join(self.dir, 'logs')
        self.wt = os.path.join(self.dir, 'wt')
        os.makedirs(self.logs)
        os.makedirs(os.path.join(self.wt, 'src', 'app'))
        self.spec = os.path.join(self.wt, 'src', 'app', 'a.spec.ts')
        with open(self.spec, 'w') as f:
            f.write('it')
        self.pidfile = os.path.join(self.dir, 'runner.pid')
        with open(self.pidfile, 'w') as f:
            f.write(str(os.getpid()))
        self.lines = []

    def log(self, text, age_ms=0):
        self.lines.append('%d %s' % (NOW() - age_ms, text))
        with open(os.path.join(self.logs, 'warm.log'), 'w') as f:
            f.write('\n'.join(self.lines) + '\n')

    def state(self, status='passed', failed=None, extra=None):
        files = {self.spec: {'status': status, 'tests': 3, 'failed': failed or [], 'message': '', 'at': NOW()}}
        if extra:
            files.update(extra)
        W.write_json(os.path.join(self.logs, 'warm-state.json'), {'files': files, 'runs': 1})

    def run(self, timeout=4, expect=(), only=(), pidfile=None):
        out = io.StringIO()
        with redirect_stdout(out):
            rc = W.cmd_test(self.logs, self.wt, timeout, list(expect), list(only), self.pidfile if pidfile is None else pidfile)
        return rc, out.getvalue().splitlines()


def touch_old(path, age_s=30):
    t = time.time() - age_s
    os.utime(path, (t, t))


cases = []


def case(name):
    def deco(fn):
        cases.append((name, fn))
        return fn
    return deco


@case('quiet merged cycle after the last edit → PASS, vitest-shaped tally')
def _(c):
    touch_old(c.spec)
    c.log('❯ Changes detected. Rebuilding...', 5000)
    c.log('fe-warm: merged 1 file(s) (incremental) · state 1 files · failed 0', 2000)
    c.state()
    rc, out = c.run(only=['src/app/a.spec.ts'])
    assert rc == 0, (rc, out)
    assert out[0].startswith(' Test Files  1 passed (1)') and out[1].startswith('      Tests  3 passed (3)'), out
    assert any(l.startswith(' PASS  src/app/a.spec.ts') for l in out), out


@case('a red file → FAIL with the test name and the assertion')
def _(c):
    touch_old(c.spec)
    c.log('fe-warm: merged 1 file(s) (incremental) · state 1 files · failed 1', 2000)
    c.state('failed', failed=[{'name': 'x should y', 'message': 'AssertionError: expected 1 to be 2\n  at a.spec.ts:1'}])
    rc, out = c.run()
    assert rc == 1, (rc, out)
    assert out[0].startswith(' Test Files  1 failed | 0 passed (1)'), out
    assert any('× x should y' in l for l in out) and any('AssertionError' in l for l in out), out


@case('edit newer than the last cycle → waits for the next cycle, then answers')
def _(c):
    c.log('fe-warm: merged 1 file(s) (incremental) · state 1 files · failed 0', 2000)
    c.state()
    os.utime(c.spec, None)          # edited now: the 2 s old cycle must not answer
    t0 = time.time()
    rc, out = c.run(timeout=3)
    assert rc == 124 and time.time() - t0 >= 2.5, (rc, out)
    assert 'TIMEOUT' in out[0], out


@case('build failed after the edit → exit 3 with the ✘ lines (logged after the failed line)')
def _(c):
    touch_old(c.spec)
    c.log('❯ Changes detected. Rebuilding...', 4000)
    c.log('Application bundle generation failed. [2.369 seconds]', 2000)
    c.log('✘ [ERROR] TS2322: Type \'string\' is not assignable to type \'number\'. [plugin angular-compiler]', 1900)
    c.log('    src/app/a.ts:15:13:', 1900)
    c.state()
    rc, out = c.run()
    assert rc == 3, (rc, out)
    assert any('TS2322' in l for l in out), out


@case('a bundled spec file that no longer exists → exit 6 (restart), not a build error')
def _(c):
    touch_old(c.spec)
    gone = os.path.join(c.wt, 'src', 'app', 'gone.spec.ts')
    c.log('❯ Changes detected. Rebuilding...', 4000)
    c.log('Application bundle generation failed. [1 seconds]', 2000)
    c.log('✘ [ERROR] Could not resolve "%s"' % gone, 1900)
    c.state()
    rc, out = c.run()
    assert rc == 6 and 'gone.spec.ts' in out[0], (rc, out)


@case('a spec edited during the first full build, then a cycle that rebuilt nothing → exit 6 (L-095)')
def _(c):
    touch_old(c.spec, 45)            # written while the first build ran: [-60 s, -30 s)
    c.log('fe-warm: starting ng test --watch in wt (pid 1, prime 1)', 60000)
    c.log('fe-warm: merged 1 file(s) (full) · state 1 files · failed 0', 30000)
    c.log('❯ Changes detected. Rebuilding...', 5000)
    c.log('Incremental build results received.Added: 0, Modified: 0, Removed: 0. No test specifications to rerun.', 2000)
    c.state()
    st = W.load_json(os.path.join(c.logs, 'warm-state.json'), {})
    st['full_at'] = NOW() - 30000
    W.write_json(os.path.join(c.logs, 'warm-state.json'), st)
    rc, out = c.run()
    assert rc == 6 and 'first full build' in out[0], (rc, out)


@case('a requested spec the state does not know → exit 5')
def _(c):
    touch_old(c.spec)
    c.log('fe-warm: merged 1 file(s) (full) · state 1 files · failed 0', 2000)
    c.state()
    rc, out = c.run(expect=['src/app/new.spec.ts'])
    assert rc == 5 and 'new.spec.ts' in out[0], (rc, out)


@case('./ and absolute spec paths are the same file')
def _(c):
    touch_old(c.spec)
    c.log('fe-warm: merged 1 file(s) (full) · state 1 files · failed 0', 2000)
    c.state()
    rc, out = c.run(only=['./src/app/a.spec.ts', c.spec])
    assert rc == 0, (rc, out)


@case('runner gone (dead pid) → exit 3 after the grace, not at the deadline')
def _(c):
    touch_old(c.spec)
    c.log('❯ Changes detected. Rebuilding...', 1000)
    c.state()
    bogus = os.path.join(c.dir, 'bogus.pid')
    with open(bogus, 'w') as f:
        f.write('999999999')
    t0 = time.time()
    rc, out = c.run(timeout=20, pidfile=bogus)
    assert rc == 3 and 'gone' in out[0] and time.time() - t0 < 8, (rc, out, time.time() - t0)


@case('a merge that failed → exit 3 naming it')
def _(c):
    touch_old(c.spec)
    c.log('fe-warm: merge failed (rc 1): fe-warm: merge failed — unreadable x.json', 2000)
    c.state()
    rc, out = c.run()
    assert rc == 3 and 'merged' in out[0], (rc, out)


@case('an edit the watcher never reacts to → the last cycle answers after REACT_MS, with the note')
def _(c):
    c.log('fe-warm: merged 1 file(s) (full) · state 1 files · failed 0', W.REACT_MS + 2000)
    c.state()
    t = time.time() - (W.REACT_MS + 1000) / 1000.0
    os.utime(c.spec, (t, t))        # edited after the cycle, long enough ago
    rc, out = c.run()
    assert rc == 0 and any('no rebuild' in l for l in out), (rc, out)


@case('deleted spec is pruned from the verdict; a cycle still rebuilding → waits')
def _(c):
    touch_old(c.spec)
    gone = os.path.join(c.wt, 'src', 'app', 'gone.spec.ts')
    c.log('fe-warm: merged 2 file(s) (full) · state 2 files · failed 1', 2000)
    c.state(extra={gone: {'status': 'failed', 'tests': 1, 'failed': [], 'message': 'x', 'at': NOW()}})
    rc, out = c.run()
    assert rc == 0 and out[0].startswith(' Test Files  1 passed (1)'), (rc, out)
    c.log('❯ Changes detected. Rebuilding...', 0)
    rc, out = c.run(timeout=2)
    assert rc == 124 and 'rebuilding' in out[0], (rc, out)


@case('merge: incremental reports fold into the full one; --full replaces')
def _(c):
    rep = os.path.join(c.dir, 'r.json')
    st = os.path.join(c.logs, 'warm-state.json')
    W.write_json(rep, {'testResults': [{'name': '/a.spec.ts', 'status': 'passed', 'assertionResults': [{'status': 'passed'}]},
                                       {'name': '/b.spec.ts', 'status': 'passed', 'assertionResults': [{'status': 'passed'}]}]})
    with redirect_stdout(io.StringIO()):
        W.merge(rep, st, True)
    W.write_json(rep, {'testResults': [{'name': '/b.spec.ts', 'status': 'failed', 'assertionResults': [
        {'status': 'failed', 'fullName': 'b fails', 'failureMessages': ['boom']}]}]})
    out = io.StringIO()
    with redirect_stdout(out):
        W.merge(rep, st, False)
    s = W.load_json(st, {})
    assert s['files']['/a.spec.ts']['status'] == 'passed' and s['files']['/b.spec.ts']['status'] == 'failed', s
    assert s['runs'] == 2 and 'failed 1' in out.getvalue(), (s, out.getvalue())
    with redirect_stdout(io.StringIO()):
        W.merge(rep, st, True)
    assert list(W.load_json(st, {})['files']) == ['/b.spec.ts']


@case('read_log keeps only the tail of a huge log and never a cut first line')
def _(c):
    big = os.path.join(c.logs, 'warm.log')
    with open(big, 'w') as f:
        f.write(('1791874415323 filler ' + 'x' * 100 + '\n') * 8000)
        f.write('1791874415999 ❯ Changes detected. Rebuilding...\n1791874416999 fe-warm: merged 1 file(s) (incremental)\n')
    lines = W.read_log(big)
    assert 0 < len(lines) < 8000 and W.last_event(lines)[2] == 'merged', len(lines)
    assert all(len(str(ts)) == 13 for ts, _ in lines)


FAKE_NG = r"""#!/usr/bin/env bash
# a stand-in for `ng test --watch`: the lines the real builder prints, driven by the spec files' content
# (a file containing FAIL goes red; an mtime-only touch is "No test specifications to rerun"); FILL=<n>
# in the environment makes it print n filler lines after the first report (log rotation).
out=""; for a in "$@"; do case "$a" in --output-file=*) out="${a#--output-file=}";; esac; done
report() { # <kind> <files…>
  local kind=$1; shift; local items="" f status
  for f in "$@"; do
    if grep -q FAIL "$f" 2>/dev/null; then status=failed; else status=passed; fi
    items="$items${items:+,}{\"name\":\"$PWD/$f\",\"status\":\"$status\",\"assertionResults\":[{\"status\":\"$status\",\"fullName\":\"$f t1\",\"failureMessages\":[\"AssertionError: red on purpose\"]}]}"
  done
  printf '{"numTotalTests":%d,"testResults":[%s]}' "$#" "$items" > "$out"
  echo "JSON report written to $out"
}
sig() { for f in src/app/*.spec.ts; do printf '%s %s\n' "$f" "$(md5sum < "$f")"; done; }
mt() { stat -c '%y' src/app/*.spec.ts | tr '\n' ' '; }
S="$(sig)"; M="$(mt)"   # captured BEFORE the first report: the prime touch lands right after it
echo "❯ Building..."; sleep 0.3; echo "✔ Building..."; echo "Application bundle generation complete. [0.3 seconds]"
echo "Watch mode enabled. Watching for file changes..."
echo "[VitestExecutor:Info] Executing test run (kind: 1)."; echo "[VitestExecutor:Info] Full build results received. Total files: 9."
report full src/app/*.spec.ts
echo "[VitestExecutor:Info] Test run finished with success: true. Reason: All tests passed."
[ -z "${FILL:-}" ] || for ((i = 0; i < FILL; i++)); do echo "chunk-filler-$i.js | - | 1.00 kB"; done
while sleep 0.2; do
  m="$(mt)"; [ "$m" != "$M" ] || continue; M=$m
  echo "❯ Changes detected. Rebuilding..."; sleep 0.3; echo "✔ Changes detected. Rebuilding..."
  if grep -q BREAK src/app/*.spec.ts 2>/dev/null; then
    echo "Application bundle generation failed. [0.3 seconds]"; echo "✘ [ERROR] TS1005: BREAK is not a statement. [plugin angular-compiler]"; continue
  fi
  echo "Application bundle generation complete. [0.3 seconds]"; echo "[VitestExecutor:Info] Executing test run (kind: 2)."
  s="$(sig)"
  if [ "$s" = "$S" ]; then echo "[VitestExecutor:Info] Incremental build results received.Added: 0, Modified: 0, Removed: 0."; echo "[VitestExecutor:Info] No test specifications to rerun."; continue; fi
  changed=$(diff <(echo "$S") <(echo "$s") | awk '/^>/ {print $2}'); S=$s
  echo "[VitestExecutor:Info] Incremental build results received.Added: 0, Modified: 1, Removed: 0."
  echo "[VitestExecutor:Info] Re-running 1 test specifications."
  report incremental $changed
  echo "[VitestExecutor:Info] Test run finished with success: true. Reason: All tests passed."
done
"""


def wait_for(path, needle, timeout=10):
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            if needle in open(path, errors='replace').read():
                return True
        except OSError:
            pass
        time.sleep(0.1)
    return False


@case('wrapper + reader end to end on a stand-in ng: full run, prime, red edit, restore, touch, log rotation, exit line')
def _(c):
    import subprocess
    import signal
    fake = os.path.join(c.dir, 'ng'); open(fake, 'w').write(FAKE_NG); os.chmod(fake, 0o755)
    b = os.path.join(c.wt, 'src', 'app', 'b.spec.ts'); open(b, 'w').write('it b')
    pidf = os.path.join(c.dir, 'warm.pid')
    env = dict(os.environ, FE_WARM_NG=fake, FILL='20000', FE_WARM_LOG_MAX=str(600 * 1024))
    subprocess.Popen(['setsid', 'bash', os.path.join(HERE, '..', 'lib', 'fe-warm.sh'), c.wt, c.logs, pidf, '--prime'],
                     env=env, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    log = os.path.join(c.logs, 'warm.log')
    try:
        assert wait_for(log, 'fe-warm: merged 2 file(s) (full)'), open(log).read()[-800:]
        assert wait_for(log, 'fe-warm: primed'), 'no prime'
        assert wait_for(log, 'No test specifications to rerun', 15), 'the prime touch did not cycle'
        assert wait_for(log, 'fe-warm: log rotated', 30), 'no rotation at %d bytes' % os.path.getsize(log)
        assert os.path.getsize(log) < 1.5 * 1024 * 1024, os.path.getsize(log)
        rc, out = c.run(timeout=15, pidfile=pidf)
        assert rc == 0 and out[0].startswith(' Test Files  2 passed (2)'), (rc, out)
        open(c.spec, 'w').write('FAIL now')
        rc, out = c.run(timeout=15, only=['src/app/a.spec.ts'], pidfile=pidf)
        assert rc == 1 and any('red on purpose' in l for l in out), (rc, out)
        rc, out = c.run(timeout=15, pidfile=pidf)
        assert rc == 1 and out[0].startswith(' Test Files  1 failed | 1 passed (2)'), (rc, out)
        open(c.spec, 'w').write('it a again')
        rc, out = c.run(timeout=15, pidfile=pidf)
        assert rc == 0 and out[0].startswith(' Test Files  2 passed (2)'), (rc, out)
        os.utime(b, None)
        rc, out = c.run(timeout=15, pidfile=pidf)
        assert rc == 0 and 'cycle' in out[2], (rc, out)
        open(b, 'w').write('BREAK')
        rc, out = c.run(timeout=15, pidfile=pidf)
        assert rc == 3 and any('TS1005' in l for l in out), (rc, out)
        open(b, 'w').write('it b fixed')
        rc, out = c.run(timeout=15, pidfile=pidf)
        assert rc == 0, (rc, out)
    finally:
        try:
            pid = int(open(pidf).read())
            os.killpg(pid, signal.SIGTERM)
        except (OSError, ValueError):
            pass
    time.sleep(0.5)
    assert not os.path.exists(pidf), 'pidfile left behind'


failed = 0
for name, fn in cases:
    c = Case(name)
    try:
        fn(c)
        print('  ok   ' + name)
    except AssertionError as e:
        failed += 1
        print('  FAIL ' + name + ' — ' + str(e)[:300])
    except Exception as e:  # noqa: BLE001
        failed += 1
        print('  ERROR ' + name + ' — ' + repr(e)[:300])
print('fe-warm selftest: %d passed · %d failed' % (len(cases) - failed, failed))
sys.exit(1 if failed else 0)
