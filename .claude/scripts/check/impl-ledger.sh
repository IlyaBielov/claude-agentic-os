#!/usr/bin/env bash
# impl-ledger.sh <KEY> [--plan f] [--report f] [--tree dir] — the implementer's report against the plan and the disk:
# what it says it did, checked where a script can check it. A hint for ONE more pass of the same implementer
# («дороби або поясни»), never a verdict — the code's verdict is `fe-check.sh <KEY> gate`.
#
# WHY (2026-11-10, rationale/os-2026-11.md § 4, step 5; ISTL-0796): the report said `screen:` for one criterion with a
# file and for another without one, a hazard was closed with «не перевірялось», and nothing compared the plan's files
# with the diff — «нічого не забув» rested on the implementer's own notes. These four things a script can know.
# What it does NOT check: whether a text is in the code (the plan's «Тексти з тікета» also lists texts to REMOVE —
# a script cannot tell), whether the code is right (the gate, the reviewer, verify).
#
# Reads (never writes): work/<KEY>/plan.md, work/<KEY>/implement.md (the last `## round`), the worktree's diff
# against origin/main (+ untracked), work/<KEY>/screens/impl/.
# stdout — `▲ implement: …` lines (≤ 20), then `GAPS: <n>` (exit 0) · `REFUSED: <why>` (exit 2).
#   1. a `### <id> — …` step of the plan's § Кроки with no `- <id> — …` line under `### Критерії` (a first round only:
#      a fix round's report names its items, so the check is skipped when the report has no AC line at all)
#   2. a criterion reported `not-done` / «НЕ ЗРОБЛЕНО»
#   3. a file a step names first in its bullet (`- \`path\` — …`) that the diff does not touch — unless the bullet
#      says it is not changed
#   4. a `screen:` proof whose `screens/impl/tc<n>.png` is not on disk, or that names no file
#   5. a `### Пастки` line that says it was not checked
#
# impl-ledger.sh <KEY> --verdicts [--report f] [--verify f] — after a review round (rationale/os-2026-11.md § 8,
# step 18): each `screen: TC<n>` claim of the report's last round whose case verify's last round marked
# `FAILED (код)` → `▲ claim: <id> — ти заявив screen: TC<n>; verify: FAILED (код): <note>`, then `CLAIMS: <n> false`
# (exit 0; a missing report or verify.md → `CLAIMS: 0 false`). `/dev-review` § 2.5 puts the lines under the fix items and the count on the
# `review done` line. Logic: lib/impl_claims.py.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"
KEY=${1:-}
key_ok "$KEY" || { echo "ERROR: usage: impl-ledger.sh <KEY> [--plan f] [--report f] [--tree dir] | --verdicts [--report f] [--verify f]"; exit 2; }
shift
ROOT="$(ws_root)"
W="$ROOT/.claude/work/$KEY"
PLAN="$W/plan.md"; REPORT="$W/implement.md"; TREE="$ROOT/.worktrees/$KEY"; SHOTS=""; VERIFY="$W/verify.md"; VERDICTS=0
while [ $# -gt 0 ]; do
  case "$1" in
    --plan) PLAN="${2:?}"; shift 2 ;;
    --report) REPORT="${2:?}"; shift 2 ;;
    --tree) TREE="${2:?}"; shift 2 ;;
    --shots) SHOTS="${2:?}"; shift 2 ;;
    --verify) VERIFY="${2:?}"; shift 2 ;;
    --verdicts) VERDICTS=1; shift ;;
    *) echo "ERROR: unknown argument '$1'"; exit 2 ;;
  esac
done
if [ "$VERDICTS" = 1 ]; then
  # no report (a lane-S round in the main loop) or no verify round (a review without the browser) → nothing claimed
  for f in "$REPORT" "$VERIFY"; do [ -f "$f" ] || { echo "▲ claim: нема $(basename "$f") — нічого звіряти"; echo "CLAIMS: 0 false"; exit 0; }; done
  LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd -P)" REPORT="$REPORT" VERIFY="$VERIFY" python3 -I - <<'PY'
import os, sys
sys.path.insert(0, os.environ["LIB"])
from impl_claims import false_claims
rd = lambda p: open(p, encoding="utf-8", errors="replace").read()
fc = false_claims(rd(os.environ["REPORT"]), rd(os.environ["VERIFY"]))
for i, tc, note in fc[:20]:
    print(f"▲ claim: {i} — ти заявив screen: {tc}; verify: FAILED (код): {note[:160]}")
print(f"CLAIMS: {len(fc)} false")
PY
  exit $?
fi
[ -n "$SHOTS" ] || SHOTS="$(dirname "$REPORT")"
[ -f "$PLAN" ] || { echo "REFUSED: no $PLAN"; exit 2; }
[ -f "$REPORT" ] || { echo "REFUSED: no $REPORT — /dev-implement § 2 writes the implementer's report there first"; exit 2; }
[ -d "$TREE" ] || { echo "REFUSED: no worktree $TREE"; exit 2; }
CHANGED="$( { git -C "$TREE" diff --name-only origin/main...HEAD 2>/dev/null; git -C "$TREE" diff --name-only 2>/dev/null; git -C "$TREE" diff --name-only --cached 2>/dev/null; git -C "$TREE" ls-files --others --exclude-standard 2>/dev/null; } | sort -u)"
PLAN="$PLAN" REPORT="$REPORT" SHOTS="$SHOTS" CHANGED="$CHANGED" python3 -I - <<'PY'
import os, re, sys
plan = open(os.environ["PLAN"], encoding="utf-8", errors="replace").read()
rep_all = open(os.environ["REPORT"], encoding="utf-8", errors="replace").read()
rounds = re.split(r'^## round\b', rep_all, flags=re.M)
rep = rounds[-1]
changed = [l for l in os.environ["CHANGED"].split("\n") if l.strip()]
shots = os.environ["SHOTS"]

def section(md, title, level="## "):
    m = re.search(r'^' + re.escape(level + title) + r'[^\n]*\n(.*?)(?=^' + re.escape(level) + r'|\Z)', md, re.S | re.M)
    return m.group(1) if m else None
steps = section(plan, "Кроки")
if steps is None:
    print("REFUSED: plan.md has no `## Кроки`"); sys.exit(2)
crit = section(rep, "Критерії", "### ")
if crit is None:
    print("REFUSED: the report has no `### Критерії` — not /dev-implement § 2's format"); sys.exit(2)
out = []
def line(s): out.append("▲ implement: " + s)
ID = r'(AC\s?\d+|[A-Z]{1,3}\d+)'
norm = lambda s: re.sub(r'\s', '', s).upper()

rep_lines = [l for l in crit.split("\n") if l.lstrip().startswith("- ")]
rep_ids = {}
for l in rep_lines:
    m = re.match(r'\s*-\s*' + ID + r'\b', l)
    if m: rep_ids[norm(m.group(1))] = l
first_round = any(k.startswith("AC") or k.startswith("S") for k in rep_ids) and not re.search(r'^### Фікси\s*\n\s*-\s*\S', rep, re.M)

# 1 + 3
for m in re.finditer(r'^### ([^\n]+)\n(.*?)(?=^### |\Z)', steps, re.S | re.M):
    title, body = m.group(1).strip(), m.group(2)
    ids = [norm(x) for x in re.findall(ID, title.split("—")[0])]
    if first_round:
        for i in ids:
            if i not in rep_ids:
                line(f"{i} «{title.split('—', 1)[-1].strip()[:60]}» є в плані, у звіті рядка на нього нема")
    for b in re.findall(r'^\s*-\s*`([^`\s]+\.(?:ts|html|scss|json|svg))`\s*[—–-]\s*([^\n]*)', body, re.M):
        path, what = b
        if re.search(r'не міня|не чіпа|без змін|коду нема|лише чита|як є', what, re.I): continue
        if not first_round: continue
        if not any(c == path or c.endswith("/" + path.lstrip("./")) or (("/" not in path) and os.path.basename(c) == path) for c in changed):
            line(f"{(ids or ['?'])[0]}: план називає `{path}`, у diff цього файла нема")
# 2
for l in rep_lines:
    if re.search(r'not-done|НЕ ЗРОБЛЕНО', l):
        line("не зроблено: " + l.strip("- ").strip()[:120])
# 4
for l in rep_lines:
    if "screen:" in l:
        f = re.search(r'screens/impl/[\w.-]+\.png', l)
        idm = re.match(r'\s*-\s*(\S+)', l)
        if not f:
            line(f"{idm.group(1)}: доказ `screen:` без файла знімка")
        elif not os.path.isfile(os.path.join(shots, f.group(0))):
            line(f"{idm.group(1)}: знімка {f.group(0)} нема на диску")
# 5
haz = section(rep, "Пастки", "### ") or ""
for l in haz.split("\n"):
    if re.search(r'не перевір|не перевіря|NOT checked|не запуска', l, re.I):
        line("пастку не перевірено: " + l.strip("- ").strip()[:120])

for l in out[:20]: print(l)
if len(out) > 20: print(f"▲ implement: … ще {len(out) - 20}")
print(f"GAPS: {len(out)}")
PY
