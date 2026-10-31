#!/usr/bin/env bash
# ac-ledger.sh — the verify round's checklist, decided from files: which runtime scenarios it drives,
# which it carries, which stay 🟤. Replaces the hand mapping of the verify round (/dev-review step 1) (changed file → plan
# step → AC → row), which cost a judgment every round and named rows loosely (`A1`, `B gaps`).
#
# A scenario is re-opened when it has no verify row, was not PASS / 🟤 last time, or a file in its spec-map
# `Files` cell changed since the round that judged it (that round's `tree <sha>` vs the worktree now). A
# changed runtime file that is in no scenario's Files re-opens every runtime scenario (full round).
# `unit` scenarios are never driven here — fe-check proves them. Rationale: lib/ac-ledger.ts.
#
# Usage: ac-ledger.sh <KEY> [plan | open | unmapped] [--drive <file>] [--carry <file>]
#        ac-ledger.sh <KEY> rows [--pretty] | record | note "<section>" | check <k> [--ws] | close [<why>]
#   plan   (default) print DRIVE / CARRY / SKIPPED — read-only
#   open   append `## round N · <ISO> · tree <sha>` to work/<KEY>/verify.md with every carried row under
#          the scenario's own name and a `⏳` row per scenario to drive; the verify agent appends verdicts
#   unmapped  the ticket's diff (vs merge-base with origin/main) files in NO scenario's Files — each one
#          would make every verify round full; run it at the end of Implement
#   --drive <file>  titles (one per line) to drive whatever the files say (a 🟤 row the user wants re-tried)
#   --carry <file>  titles to carry although they would re-open — only a PASS / 🟤 row, the caller's call
#   plan --touched [--since <tree>] [--acs "1 3"]   MICRO_ROUNDS=1 (os-rebuild 5.1): the criteria whose Files moved since
#          <tree> (default the last verify round's) and their ★ rows — what a micro fix re-runs; READY: {json}
#   plan --adjacent <review result json>   MICRO_ROUNDS=1 (5.2): the code review's blastRadius as smoke rows
#          `[extra] ADJACENT (diff) · <neighbour>` (own, never ★, never a map row; ≤ 6); READY: {json}
# The open round as a ledger (lib/verify-round.ts — the only writer of a round's verdicts; verify-flow.js's agents):
#   rows      the open round's ⏳ rows + their spec-map cells as JSON (mode drive · check · e2e-wait · author, media index k)
#   record    stdin: verdict rows (`- [x] <title> — PASS: …` + indented sub-lines) → each replaces its row in place;
#             a title not in the map verbatim, a carried row, no verdict word, a check row with no `check` run → REFUSED, nothing written
#   note "<section>"  stdin: `- ` lines under `### Console / network` · `### Performance` · `### e2e suite`
#   check <k> [--ws]  stdin: the check row's command, run in the worktree (--ws: the workspace root) → checks/r<N>-row<k>.txt
#   close [<why>]     the `### Verdict:` line counted from the rows (FAILED → FAIL · ⏳ → PARTIAL · else PASS)
#   failed            read-only: the last round's FAILED rows as fix-list items with their criterion (lib/fix_list.py —
#                     the same lines `fix-list.sh <KEY> round --verify` writes; the main loop never reads verify.md for them)
#   Writes hold one lock per KEY: parallel drivers record at once.
# Last line: READY: … · OPENED: … · RECORDED: … · NOTED: … · RAN: … · CLOSED: … · NEEDS-DECISION (…) · REFUSED: …
# Exit: 0 · 2 refused.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"

KEY=${1:-}
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "REFUSED: usage: ac-ledger.sh <KEY> [plan|open|unmapped] [--drive <file>] [--carry <file>]"; exit 2; }
shift
MODE=plan
case "${1:-}" in
  plan|open|unmapped|rows|record|note|check|close|failed) MODE=$1; shift ;;
  ''|--*) ;;
  *) echo "REFUSED: unknown mode '$1' (plan · open · unmapped · rows · record · note · check · close · failed)"; exit 2 ;;
esac
WS="$(ws_root)"
D="$WS/.claude/work/$KEY"
WT="$WS/.worktrees/$KEY"
[ -f "$D/scenarios.md" ] || { echo "REFUSED: no scenarios.md in $D"; exit 2; }
[ -d "$WT" ] || { echo "REFUSED: no worktree at $WT"; exit 2; }
[ "$MODE" != failed ] || exec python3 -I "$WS/.claude/scripts/lib/fix_list.py" failed "$D"
command -v node >/dev/null || { echo "REFUSED: node not on PATH"; exit 2; }
# the tree id hashes the whole worktree: only the modes that stamp or compare it pay for it (drivers record often)
TREE=-
case "$MODE" in rows|record|note) ;; *) TREE="$(tree_id "$WT")" || { echo "REFUSED: cannot compute the worktree's tree id"; exit 2; } ;; esac
case "$MODE" in
  open|record|note|close)   # one writer of verify.md at a time: parallel drivers record at once
    exec 9>"$(lock_path "verify-ledger-$KEY")"
    flock -w 60 9 || { echo "REFUSED: verify.md of $KEY is locked by another writer for 60 s"; exit 2; } ;;
esac
NODE_NO_WARNINGS=1 exec node "$WS/.claude/scripts/lib/ac-ledger.ts" "$D" "$WT" "$TREE" "$MODE" "$@"
