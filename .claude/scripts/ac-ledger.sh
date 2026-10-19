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
#   plan   (default) print DRIVE / CARRY / SKIPPED — read-only
#   open   append `## round N · <ISO> · tree <sha>` to work/<KEY>/verify.md with every carried row under
#          the scenario's own name and a `⏳` row per scenario to drive; the verify agent appends verdicts
#   unmapped  the ticket's diff (vs merge-base with origin/main) files in NO scenario's Files — each one
#          would make every verify round full; run it at the end of Implement
#   --drive <file>  titles (one per line) to drive whatever the files say (a 🟤 row the user wants re-tried)
#   --carry <file>  titles to carry although they would re-open — only a PASS / 🟤 row, the caller's call
# Last line: READY: … · OPENED: … · NEEDS-DECISION (…) · REFUSED: …   Exit: 0 · 2 refused.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/ws.sh"

KEY=${1:-}
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "REFUSED: usage: ac-ledger.sh <KEY> [plan|open|unmapped] [--drive <file>] [--carry <file>]"; exit 2; }
shift
MODE=plan
case "${1:-}" in plan|open|unmapped) MODE=$1; shift ;; esac
WS="$(ws_root)"
D="$WS/.claude/work/$KEY"
WT="$WS/.worktrees/$KEY"
[ -f "$D/scenarios.md" ] || { echo "REFUSED: no scenarios.md in $D"; exit 2; }
[ -d "$WT" ] || { echo "REFUSED: no worktree at $WT"; exit 2; }
command -v node >/dev/null || { echo "REFUSED: node not on PATH"; exit 2; }
TREE="$(tree_id "$WT")" || { echo "REFUSED: cannot compute the worktree's tree id"; exit 2; }
NODE_NO_WARNINGS=1 exec node "$WS/.claude/scripts/lib/ac-ledger.ts" "$D" "$WT" "$TREE" "$MODE" "$@"
