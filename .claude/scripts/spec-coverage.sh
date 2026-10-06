#!/usr/bin/env bash
# spec-coverage.sh — where does proof exist, and where is there only prose?
#
# Three layers describe FE behavior: the living capability spec (prose truth), the capability e2e
# suite (its executable twin), and unit specs (the TDD certification). This prints their balance so a
# coverage decision is made on numbers and an e2e backfill is prioritised by RISK, not alphabetically.
#
# Read-only. Costs 0 tokens. Usage: spec-coverage.sh [--worktree <path>]
#   the unit layer is measured in --worktree, else in the main FE checkout (lib/ws.sh fe_repo)
set -uo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/lib/ws.sh"
WS="$(ws_root)"

WT=""
[ "${1:-}" = "--worktree" ] && WT=${2:-}
[ -n "$WT" ] || WT="$(fe_repo 2>/dev/null || true)"

# test counts come from e2e.sh so both scripts share one definition of "a test"
declare -A TESTS
while read -r cap n _; do [[ "$n" =~ ^[0-9]+$ ]] && TESTS[$cap]=$n; done < <(bash "$SDIR/e2e.sh" status 2>/dev/null)

# rows go to a temp file and are counted OUTSIDE the loop: a loop piped into `sort` runs in a subshell
ROWS=$(mktemp); trap 'rm -f "$ROWS"' EXIT
NO_E2E=0; TOT=0; TOTREQ=0
for d in "$WS"/.claude/specs/*/; do
  [ -f "$d/spec.md" ] || continue
  cap=$(basename "$d"); TOT=$((TOT+1))
  reqs=$(grep -c "^### Requirement: " "$d/spec.md" || true); TOTREQ=$((TOTREQ+reqs))
  if [ -d "$WS/.claude/e2e/$cap" ]; then
    printf '%s\t%s\t%s\t%s\n' "$cap" "$reqs" "${TESTS[$cap]:-0} tests" "covered" >> "$ROWS"
  else
    NO_E2E=$((NO_E2E+1))
    printf '%s\t%s\t%s\t%s\n' "$cap" "$reqs" "-" "PROSE-ONLY" >> "$ROWS"
  fi
done

printf '%-42s %-6s %-9s %-7s\n' "CAPABILITY" "REQS" "E2E" "STATUS"
printf '%-42s %-6s %-9s %-7s\n' "------------------------------------------" "-----" "--------" "------"
sort -t$'\t' -k4,4 -k2,2nr "$ROWS" | while IFS=$'\t' read -r a b c e; do printf '%-42s %-6s %-9s %-7s\n' "$a" "$b" "$c" "$e"; done

# An e2e suite whose capability has no living spec is the mirror gap: proof with no prose, so
# /dev-spec-sync never learned the behavior and the review's spec-delta finder has nothing to diff.
ORPHAN=""
for e in "$WS"/.claude/e2e/*/; do
  [ -d "$e" ] || continue
  n=$(basename "$e"); case "$n" in fixtures|node_modules|.state) continue;; esac
  [ -f "$WS/.claude/specs/$n/spec.md" ] || ORPHAN="$ORPHAN $n"
done

echo
echo "Living specs: $TOT capabilities · $TOTREQ requirements"
echo "Without an executable twin: $NO_E2E / $TOT  →  those requirements are asserted nowhere."
[ -n "$ORPHAN" ] && echo "⚠ e2e suite but NO living spec:$ORPHAN — proof with no prose; spec-sync never learned it."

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
echo "Reading this: PROSE-ONLY is not a defect list, it is a PRIORITY list. Pick by blast radius"
echo "(auth, money, the lead/order pipeline), not by requirement count, and author with /dev-e2e —"
echo "authoring needs a real browser, so it is serial; do NOT fan it out (12 chromiums is the cliff)."
