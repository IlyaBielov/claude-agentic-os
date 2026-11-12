#!/usr/bin/env bash
# fix-list.sh — the ONE writer of work/<KEY>/fix-list.md.
#
# WHY (2026-11-01, ISTL-7895: 4 fixes took 2 days): «only a real bug opens a round» lived in prose while 30+ paths in
# procedures and workflows wrote fix items — data on dev, non-blocking notes, stale specs, critic gaps — and every
# one became another round. Here the rule is code: an item is refused unless it is a red fe-check step, a QA case
# that failed because of the code, or a reviewer's blocking finding with a concrete repro (lib/fix_list.py). And at
# most 2 fix rounds from review per plan — the third is the person's answer (`--person`).
# 2026-11-12 (rationale/os-2026-11.md § 8, step 20): the second only while the failures fall — every TC<n> of the
# last review round failing again is `REFUSED: cap — not falling` (the person's call, `--person`).
#
# Usage: fix-list.sh <KEY> round --from review|check|push [--person]  < items (one per line; `  - …` continues one)
#        fix-list.sh <KEY> close "<verdict>"
#        fix-list.sh <KEY> open          the open round, or nothing
#        fix-list.sh <KEY> plan          a new plan: closes an open round, restarts the cap count
# Item shapes:
#   - fe-check · <step>: <error> — <file:line>
#   - TC<n> · код — <що зробили> → <що побачили> (очікувалось: <що>)
#   - R<n> · код — `<file:line>` — <що ламається> — відтворення: <кроки або вхід> — fix: <як>
# Last line: WROTE: … · REFUSED: … · ERROR: …   Exit: 0 · 2.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"
KEY=${1:-}
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "ERROR: usage: fix-list.sh <KEY> round|close|open|plan …"; exit 2; }
shift
D="$(ws_root)/.claude/work/$KEY"
[ -d "$D" ] || { echo "ERROR: no work dir $D"; exit 2; }
MODE=${1:-}; shift || true
case "$MODE" in
  round|close|open|plan) ;;
  *) echo "ERROR: usage: fix-list.sh <KEY> round|close|open|plan …"; exit 2 ;;
esac
[ "$MODE" != open ] || exec python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/fix_list.py" open "$D"
exec 9>"$(lock_path "fix-list-$KEY")"; flock -w 30 9 || { echo "REFUSED: fix-list.md of $KEY is locked"; exit 2; }
python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/fix_list.py" "$MODE" "$D" "$@"
