#!/usr/bin/env bash
# spec-coverage.sh — where does proof exist, and where is there only prose?
#
# Three layers describe FE behavior: the living capability spec (prose truth), the capability e2e
# suite (its executable twin), and unit specs (the TDD certification). This prints their balance so a
# coverage decision is made on numbers and an e2e backfill is prioritised by RISK, not alphabetically.
#
# Read-only. Costs 0 tokens. Usage: spec-coverage.sh [--cap <capability>] [--worktree <path>]
#   --cap: per-requirement detail for one capability (what /dev-plan hands the planner)
#   the unit layer is measured in --worktree, else in the main FE checkout (lib/ws.sh fe_repo)
set -uo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/lib/ws.sh"
WS="$(ws_root)"

WT=""; CAP=""
while [ $# -gt 0 ]; do
  case "$1" in
    --worktree) WT=${2:-}; shift 2 ;;
    --cap)      CAP=${2:-}; shift 2 ;;
    *)          shift ;;
  esac
done
[ -n "$WT" ] || WT="$(fe_repo 2>/dev/null || true)"

# Prose ↔ proof is matched by NAME (describe = Requirement, test = Scenario) in e2e-trace.py — the
# same parser e2e.sh status and /dev-spec-sync's promotion use, so the three never disagree on what
# "a test" or "covered" means. A folder that merely exists covers nothing.
python3 "$SDIR/e2e-trace.py" coverage ${CAP:+--cap "$CAP"}
[ -n "$CAP" ] && exit 0

# unit layer
if [ -n "$WT" ] && [ -d "$WT/src/app" ]; then
  units=$(find "$WT/src/app" \( -name "*.component.ts" -o -name "*.service.ts" -o -name "*.store.ts" \) ! -name "*.spec.ts" | wc -l | tr -d ' ')
  specs=$(find "$WT/src/app" -name "*.spec.ts" | wc -l | tr -d ' ')
  br=$(git -C "$WT" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '?')
  echo
  echo "Unit layer (measured in $(basename "$WT") @ $br): $specs spec files for $units components/services/stores"
  echo "NOTE: this is that tree's checked-out branch — pass --worktree <path> to measure a ticket's tree."
fi
echo
echo "Reading this: TESTED is scenarios with a same-named e2e test; E2E-TODO is requirements the planner routed"
echo "verify·e2e that no test certifies yet — the backlog. Neither is a defect list, it is a PRIORITY list. Pick by blast radius"
echo "(auth, money, the lead/order pipeline), not by requirement count, and author with /dev-e2e —"
echo "authoring needs a real browser, so it is serial; do NOT fan it out (12 chromiums is the cliff)."
