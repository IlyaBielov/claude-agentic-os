"""plan_backtest.py — `history.sh backtest …`: does the plan panel, run BLIND on an archived round, now
catch the escape that round shipped?

WHY. Every plan-level lesson so far went into agent prose (planner.md, plan-critic.md) and was marked
`applied` on the retro agent's own say-so; 3 of 5 escapes happened under a rule that already existed. A
lesson is real only when the panel, given exactly what Plan had before planning, now writes the scenario
the escape needed. This file prepares that blind input, grades the panel's output against per-round
anchors (regexes a plan that genuinely addresses the escape must contain), and cleans up. It never runs
the panel itself — that is a Workflow call the person approves (it costs a full plan panel).

  history.sh backtest anchor <KEY> r<N> --add "<regex>" --why "<escape>"   → ADDED / ALREADY
  history.sh backtest anchor <KEY> r<N>                                    → the list
  history.sh backtest prepare <KEY> r<N> [--base <sha>]  → scratch work dir (ticket.md, research.md cut at
        the plan's start, attachments) + a detached FE worktree at the round base + a living-spec snapshot
        from before the plan; prints the Workflow args for plan-panel.js. Last line READY: / ERROR:
  history.sh backtest grade <KEY> r<N> <file>…  → CAUGHT / MISSED per anchor, last line BACKTEST <c>/<t>.
        <file> = the Workflow result (JSON) and/or markdown (plan.md, scenarios.md). Read-only.
  history.sh backtest clean <KEY> r<N>          → removes the worktree and the scratch dir. CLEANED / SKIP

Anchors live in history/<KEY>/r<N>/backtest.md (written only through `anchor`, under the history lock):
one `- A<n> | re: <regex> | why: <escape>` line each; matched case-insensitively per line of output.
Blindness: ticket.md / research.md / attachments only — never plan.md, scenarios.md, review, verify or a
retro; research.md loses every user-context entry stamped at or after the round's `plan started:`
(the plan gate's decisions would leak the answer). The FE base = the first parent of the round's earliest
non-merge commit naming the KEY that is not older than the round's origin (`--base` overrides). The FE
repo is discovered at runtime (lib/ws.sh fe_repo), never hardcoded.
"""
import fcntl, json, os, re, shutil, subprocess, sys
from datetime import datetime

HERE = os.path.dirname(os.path.abspath(__file__))
WS = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
HIST = os.environ.get('ISTL_HISTORY_DIR') or os.path.join(WS, '.claude', 'history')
RUN = os.environ.get('XDG_RUNTIME_DIR') or f'/tmp/claude-{os.getuid()}'
ANCHOR_RE = re.compile(r'^- (A\d+) \| re: (.*) \| why: (.*)$')


def die(msg, code=1):
    print(f'ERROR: {msg}')
    sys.exit(code)


def rd(p):
    try:
        with open(p, encoding='utf-8', errors='replace') as f:
            return f.read()
    except OSError:
        return ''


def git(*a, cwd=None):
    r = subprocess.run(['git', *a], cwd=cwd, capture_output=True, text=True)
    return r.returncode, r.stdout.strip(), r.stderr.strip()


def round_dir(key, rn):
    if not re.fullmatch(r'[A-Z][A-Z0-9]+-\d+', key or ''):
        die(f'bad KEY {key!r}')
    if not re.fullmatch(r'r\d+', rn or ''):
        die(f'bad round {rn!r} (want r<N>)')
    d = os.path.join(HIST, key, rn)
    if not os.path.isdir(d):
        die(f'no archived round {d}')
    return d


def scratch(key, rn):
    return os.path.join(RUN, 'istl-backtest', f'{key}-{rn}')


def iso(s):
    try:
        return datetime.fromisoformat(s.strip())
    except ValueError:
        return None


def plan_started(rdir):
    for line in rd(os.path.join(rdir, 'state.md')).splitlines():
        if line.startswith('plan started:'):
            return iso(line.split(':', 1)[1])
    return None


def round_origin(rdir):
    m = re.search(r'^origin:\s*(\S+)', rd(os.path.join(rdir, 'round.md')), re.M)
    return iso(m.group(1)) if m else None


def anchors(rdir):
    out = []
    for line in rd(os.path.join(rdir, 'backtest.md')).splitlines():
        m = ANCHOR_RE.match(line)
        if m:
            out.append((m.group(1), m.group(2), m.group(3)))
    return out


# ── anchor ──────────────────────────────────────────────────────────────────
def cmd_anchor(key, rn, rest):
    rdir = round_dir(key, rn)
    if not rest:
        for a, rx, why in anchors(rdir):
            print(f'{a} · {why}\n    re: {rx}')
        print(f'ANCHORS {len(anchors(rdir))}')
        return
    if rest[0] == '--drop' and len(rest) == 2:
        os.makedirs(os.path.join(RUN, 'istl-locks'), exist_ok=True)
        with open(os.path.join(RUN, 'istl-locks', f'history-{key}.lock'), 'w') as lk:
            fcntl.flock(lk, fcntl.LOCK_EX)
            p = os.path.join(rdir, 'backtest.md')
            kept = [l for l in rd(p).splitlines(keepends=True) if not l.startswith(f'- {rest[1]} | re: ')]
            if len(kept) == len(rd(p).splitlines(keepends=True)):
                die(f'no anchor {rest[1]} in {p}')
            with open(p, 'w', encoding='utf-8') as f:
                f.write(''.join(kept))
        print(f'DROPPED {rest[1]}')
        return
    opts = dict(zip(rest[::2], rest[1::2]))
    rx, why = opts.get('--add'), opts.get('--why')
    if not rx or not why or len(rest) != 4:
        die('anchor <KEY> r<N> --add "<regex>" --why "<escape>"')
    if ' | why: ' in rx or '\n' in rx or '\n' in why:
        die('the regex may not contain « | why: » or a newline')
    try:
        re.compile(rx, re.I)
    except re.error as e:
        die(f'regex does not compile: {e}')
    os.makedirs(os.path.join(RUN, 'istl-locks'), exist_ok=True)
    with open(os.path.join(RUN, 'istl-locks', f'history-{key}.lock'), 'w') as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        have = anchors(rdir)
        if any(r == rx for _, r, _ in have):
            print('ALREADY')
            return
        p = os.path.join(rdir, 'backtest.md')
        head = '' if os.path.exists(p) else (
            f'# Backtest anchors — {key} {rn}\n\n'
            'Written by `history.sh backtest anchor`; graded by `history.sh backtest grade` '
            '(case-insensitive, per line). An anchor must match only a plan that genuinely addresses the escape.\n\n')
        n = max([int(a[1:]) for a, _, _ in have] or [0]) + 1
        with open(p, 'a', encoding='utf-8') as f:
            f.write(head + f'- A{n} | re: {rx} | why: {why}\n')
    print(f'ADDED A{n}')


# ── prepare ─────────────────────────────────────────────────────────────────
def fe_repo():
    r = subprocess.run(['bash', '-c', f'source "{HERE}/ws.sh" && fe_repo'], capture_output=True, text=True)
    if r.returncode != 0 or not r.stdout.strip():
        die(r.stderr.strip() or 'fe_repo found nothing')
    return r.stdout.strip()


def round_base(fe, key, origin):
    # KEY as a whole token (lib/git-branch.sh key_msg_re): ISTL-770 must never match ISTL-7706's commits
    rc, out, err = git('-C', fe, 'log', '--all', '--no-merges', '-E', f'--grep=(^|[^A-Za-z0-9]){key}([^0-9]|$)',
                       '--format=%H %cI')
    if rc != 0:
        die(f'git log failed: {err}')
    cands = []
    for line in out.splitlines():
        sha, _, when = line.partition(' ')
        t = iso(when)
        if t and (origin is None or t >= origin):
            cands.append((t, sha))
    if not cands:
        die(f'no commit naming {key} at or after the round origin — pass --base <sha>')
    first = min(cands)[1]
    rc, base, err = git('-C', fe, 'rev-parse', f'{first}^')
    if rc != 0:
        die(f'cannot resolve the parent of {first[:12]}: {err}')
    return base, first


def cut_research(text, start):
    """Drop user-context entries stamped at or after the plan's start (they carry the gate's answers)."""
    if not start:
        return text, 0
    out, drop, dropped, in_uc = [], False, 0, False
    for line in text.splitlines(keepends=True):
        if line.startswith('## section:'):
            in_uc = line.strip() == '## section: user-context'
            drop = False
        elif in_uc and line.startswith('### '):
            t = iso(line[4:].split(' — ', 1)[0])
            drop = bool(t and t >= start)
            dropped += drop
        if not drop:
            out.append(line)
    return ''.join(out), dropped


def planner_prompt(key, work):
    return (
        f"Read `{work}/research.md` FIRST — ONE file, in order: `digest` · `user-context` (the user's standing "
        f"decisions — they bind the plan) · `analysis` · the 💭 verdicts, `overall` last. THEN `{work}/ticket.md` "
        "for the full detail. Read your always-read rule set (planner.md § Project rules) plus every rule whose "
        f"`paths:` match a file the code map names. For mockups consult `{work}/attachments/INDEX.md` and Read only "
        "the relevant images. Identify the capability this ticket touches and read its living spec in the `specs` "
        "dir you were given, if it exists (deployed truth — the baseline your scenarios diff against; see "
        "`rules/flow-tdd-bdd.md`). Durable browser tests live in the company e2e repo (`e2e-tests/`, read-only): read "
        "`rules/flow-e2e-repo.md` and map the screens the plan touches to its Page Objects and UI specs. Produce a "
        "file-level plan plus the BDD scenarios (an ADDED/MODIFIED/REMOVED delta against the living capability "
        f"spec) + spec map (per `rules/flow-tdd-bdd.md`). BACKTEST of {key}: never open .claude/history/ or a retro.")


def cmd_prepare(key, rn, rest):
    rdir = round_dir(key, rn)
    base = None
    if rest[:1] == ['--base'] and len(rest) == 2:
        base = rest[1]
    elif rest:
        die('prepare <KEY> r<N> [--base <sha>]')
    if not anchors(rdir):
        print(f'🟠 no anchors for {key} {rn} yet — `grade` will have nothing to check')
    sd = scratch(key, rn)
    if os.path.exists(sd):
        die(f'{sd} exists — `history.sh backtest clean {key} {rn}` first')
    fe = fe_repo()
    origin, start = round_origin(rdir), plan_started(rdir)
    if base:
        rc, base, err = git('-C', fe, 'rev-parse', '--verify', f'{base}^{{commit}}')
        if rc != 0:
            die(f'--base does not resolve: {err}')
        how = 'from --base'
    else:
        base, first = round_base(fe, key, origin)
        how = f'parent of {first[:12]}, the round\'s first {key} commit'
    work, tree, specs = (os.path.join(sd, x) for x in ('work', 'tree', 'specs'))
    os.makedirs(work)
    for f in ('ticket.md',):
        src = os.path.join(rdir, f)
        if not os.path.exists(src):
            shutil.rmtree(sd)
            die(f'{src} missing — the round cannot be replayed')
        shutil.copy2(src, work)
    m = re.search(r'^generated:\s*(\S+)', rd(os.path.join(rdir, 'ticket.md')), re.M)
    gen = iso(m.group(1)) if m else None
    if gen and start and gen.astimezone() > start.astimezone():
        print(f'🟠 ticket.md was refetched after the plan started ({m.group(1)}) — later comments may leak the answer')
    text, dropped = cut_research(rd(os.path.join(rdir, 'research.md')), start)
    with open(os.path.join(work, 'research.md'), 'w', encoding='utf-8') as f:
        f.write(text)
    if os.path.isdir(os.path.join(rdir, 'attachments')):
        shutil.copytree(os.path.join(rdir, 'attachments'), os.path.join(work, 'attachments'))
    rc, _, err = git('-C', fe, 'worktree', 'add', '--detach', tree, base)
    if rc != 0:
        shutil.rmtree(sd)
        die(f'worktree add failed: {err}')
    spec_arg = None
    if start:
        rc, sha, _ = git('-C', WS, 'rev-list', '-1', f'--before={start.isoformat()}', 'HEAD')
        if rc == 0 and sha:
            os.makedirs(specs)
            a = subprocess.run(f'git -C "{WS}" archive "{sha}" .claude/specs | tar -x -C "{specs}"',
                               shell=True, capture_output=True, text=True)
            if a.returncode == 0 and os.path.isdir(os.path.join(specs, '.claude', 'specs')):
                spec_arg = os.path.join(specs, '.claude', 'specs')
    print(f'🟢 work: {work} (ticket.md · research.md, {dropped} user-context entr{"y" if dropped == 1 else "ies"} '
          f'at/after the plan start dropped · attachments)')
    print(f'🟢 worktree: {tree} @ {base[:12]} ({how})')
    print(f'🟢 specs: {spec_arg}' if spec_arg else '🟠 no living-spec snapshot before the plan — the panel reads today\'s specs')
    args = {'key': key, 'ws': WS, 'work': work, 'worktree': tree, 'plannerPrompt': planner_prompt(key, work)}
    if spec_arg:
        args['specs'] = spec_arg
    with open(os.path.join(sd, 'args.json'), 'w', encoding='utf-8') as f:
        json.dump(args, f, ensure_ascii=False, indent=1)
    print(f'Workflow scriptPath: {WS}/.claude/workflows/plan-panel.js')
    print(f'Workflow args: {sd}/args.json')
    print(f'READY: {key} {rn} blind input prepared — run the panel, save its result, then '
          f'`history.sh backtest grade {key} {rn} <result-file>`')


# ── grade ───────────────────────────────────────────────────────────────────
def strings(o):
    if isinstance(o, str):
        yield o
    elif isinstance(o, dict):
        for v in o.values():
            yield from strings(v)
    elif isinstance(o, list):
        for v in o:
            yield from strings(v)


def cmd_grade(key, rn, files):
    rdir = round_dir(key, rn)
    if not files:
        die('grade <KEY> r<N> <file>…')
    have = anchors(rdir)
    if not have:
        die(f'no anchors in {rdir}/backtest.md — add them with `backtest anchor`')
    lines = []
    for p in files:
        t = rd(p)
        if not t:
            die(f'{p} is empty or unreadable')
        try:
            t = '\n'.join(strings(json.loads(t)))
        except ValueError:
            pass
        lines += t.splitlines()
    caught = 0
    for a, rx, why in have:
        r = re.compile(rx, re.I)
        hit = next((l for l in lines if r.search(l)), None)
        if hit:
            caught += 1
            print(f'🟢 CAUGHT {a} · {why}\n    {hit.strip()[:160]}')
        else:
            print(f'🔴 MISSED {a} · {why}')
    print(f'BACKTEST {caught}/{len(have)}')


# ── clean ───────────────────────────────────────────────────────────────────
def cmd_clean(key, rn):
    round_dir(key, rn)
    sd = scratch(key, rn)
    if not os.path.exists(sd):
        # the scratch sits on tmpfs ($XDG_RUNTIME_DIR): a logout wipes it but leaves the worktree registered
        rc, out, _ = git('-C', fe_repo(), 'worktree', 'prune', '-v')
        print(f'SKIP: nothing prepared for {key} {rn}' + (' · pruned stale worktree registrations' if rc == 0 and out.strip() else ''))
        return
    tree = os.path.join(sd, 'tree')
    if os.path.isdir(tree):
        fe = fe_repo()
        rc, _, err = git('-C', fe, 'worktree', 'remove', '--force', tree)
        if rc != 0:
            die(f'worktree remove failed: {err} — scratch kept at {sd}')
    shutil.rmtree(sd)
    print(f'CLEANED: {key} {rn}')


def main(argv):
    if len(argv) < 3 or argv[0] not in ('anchor', 'prepare', 'grade', 'clean'):
        die('backtest anchor|prepare|grade|clean <KEY> r<N> … (see lib/plan_backtest.py)')
    cmd, key, rn, rest = argv[0], argv[1], argv[2], argv[3:]
    if cmd == 'anchor':
        cmd_anchor(key, rn, rest)
    elif cmd == 'prepare':
        cmd_prepare(key, rn, rest)
    elif cmd == 'grade':
        cmd_grade(key, rn, rest)
    else:
        if rest:
            die('clean <KEY> r<N>')
        cmd_clean(key, rn)


if __name__ == '__main__':
    main(sys.argv[1:])
