#!/usr/bin/env python3
"""stylelint-diff.py <worktree> <stylelint-json> — keep only warnings on lines the ticket ADDED.

Called by fe-check.sh `gate` (the stylelint step). rules/scss-bem.md bans NEW em/rem/calc() «unless the file
already uses them», so a warning on an untouched line is noise: the ticket's added lines come from
`git diff -U0 <merge-base origin/main>` (working tree included); an untracked file counts whole.
Prints one `path:line  rule  text` per kept warning and a last line `KEPT <n> of <m>`. Exit 0 always —
stylelint is advisory in the gate.
"""
import json, re, subprocess, sys

wt, report = sys.argv[1], sys.argv[2]
def git(*a):
    return subprocess.run(['git', '-C', wt, *a], capture_output=True, text=True).stdout
base = git('merge-base', 'origin/main', 'HEAD').strip() or 'HEAD'
added = {}   # path -> set of line numbers, or None = whole file
cur = None
for line in git('diff', '-U0', base, '--', '*.scss').splitlines():
    if line.startswith('+++ '):
        cur = line[6:] if line.startswith('+++ b/') else None
        if cur is not None: added.setdefault(cur, set())
    elif line.startswith('@@') and cur is not None:
        m = re.search(r'\+(\d+)(?:,(\d+))?', line)
        start, n = int(m.group(1)), int(m.group(2) if m.group(2) is not None else 1)
        added[cur].update(range(start, start + n))
for f in git('ls-files', '--others', '--exclude-standard', '--', '*.scss').splitlines():
    added[f] = None
try:
    results = json.load(open(report))
except Exception:
    results = []
kept = total = 0
for r in results:
    path = r.get('source', '')
    rel = path[len(wt) + 1:] if path.startswith(wt + '/') else path
    lines = added.get(rel, set())
    for w in r.get('warnings', []):
        total += 1
        if lines is None or w.get('line') in lines:
            kept += 1
            text = re.sub(r'\s*\([^)]*\)$', '', w.get('text', ''))
            print(f"{rel}:{w.get('line')}  {w.get('rule')}  {text}")
print(f'KEPT {kept} of {total}')
