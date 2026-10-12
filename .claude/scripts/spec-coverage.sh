#!/usr/bin/env bash
# spec-coverage.sh — where does proof exist, and where is there only prose?
#
# Three layers describe FE behavior: the living capability spec (prose truth), the browser tests (since
# 2026-10-12 in the company e2e repo, linked from spec.md by test id; before that the frozen .claude/e2e
# suite, matched by name) and unit specs (the TDD certification). This prints their balance so a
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

# Prose ↔ proof: e2e-coverage.py resolves every test id a Provenance line cites against the e2e repo
# (origin/main = merged · the ticket's branch / worktree = in review · nowhere = missing) and counts the
# frozen suite by NAME through e2e-trace.py's parser. A folder that merely exists covers nothing.
python3 "$SDIR/e2e-coverage.py" ${CAP:+--cap "$CAP"}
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
echo "Reading this: ON MAIN / REVIEW count test ids cited in spec.md (REVIEW = the PR waits for stage — expected);"
echo "MISSING is an id cited but gone from the e2e repo — fix the Provenance at the next /dev-spec-sync of that area."
echo "LEGACY is the frozen .claude/e2e suite; E2E-TODO is requirements routed verify·e2e with no test yet — a PRIORITY"
echo "list, not a defect list. Pick by blast radius (auth, money, the lead/order pipeline); new tests come only with"
echo "a ticket, written at its /dev-e2e in the company repo (rules/e2e-repo.md) — never a backfill run outside one."
