#!/usr/bin/env bash
# ac-status.sh — the ticket's acceptance criteria, ticked exactly as the /dev-hud pane ticks them,
# plus every place plan.md, the spec map and verify.md disagree.
#
# One parser for the pane and the gates (skills/dev-hud/hooks/criteria.ts via lib/ac-status.ts):
# a per-AC table built by hand at a gate drifted from the pane — verify rows named loosely
# (`R7 prod build`, `R1, R2 — carried`) ticked nothing, criteria the plan called «already true» read
# as gaps. Run it at the Plan gate (fates, map ↔ ticket) and after every verify round (row names).
# Costs 0 tokens.
#
# Usage: ac-status.sh <KEY | work dir> [--json]
# Exit: 0 = CLEAN, 1 = FINDINGS=<n> (each one line, 🟠), 2 = REFUSED. A verify-side finding while a plan or
# implement round is newer than the last verify round is 🔵 «чекає перевірки»: listed, not counted.
set -uo pipefail

WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ARG=${1:?usage: ac-status.sh <KEY|work dir> [--json]}
if [ -d "$ARG" ]; then D="$ARG"; else D="$WS/.claude/work/$ARG"; fi
[ -d "$D" ] || { echo "REFUSED: no work dir at $D"; exit 2; }
command -v node >/dev/null || { echo "REFUSED: node not on PATH"; exit 2; }
NODE_NO_WARNINGS=1 exec node "$WS/.claude/scripts/lib/ac-status.ts" "$D" "${2:-}"
