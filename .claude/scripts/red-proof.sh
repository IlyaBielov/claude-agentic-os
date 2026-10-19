#!/usr/bin/env bash
# red-proof.sh <KEY> <n>… — did each criterion's NEW specs fail before the code that turned them green?
#
# WHY: a spec that passes the moment it is written certifies nothing (rules/tdd-bdd.md), and the
# spec-author's own «red» is a claim. fe-check.sh is the only writer of work/<KEY>/ac-runs.md, so the proof is
# there: in this implement round (since the last `implement started:` line of state.md), each named criterion
# needs an `AC<n> unit: FAIL` line from a real test failure — not `spec missing` / `scenario without a test`,
# which ran nothing — BEFORE its first PASS. Implement's Red stage runs `fe-check ac <n>` once per criterion
# right after freezing; /dev-implement step 3 runs this script on the criteria the workflow sent to Red.
#
# Output: one line per criterion — `🟢 AC<n> red first …` · `🔴 AC<n> …why…`; last line
# `PROVED: <n> criterion/criteria` (exit 0) or `UNPROVEN: AC<k>, …` (exit 1). Usage error → `ERROR:` (exit 2).
set -uo pipefail
KEY=${1:-}; shift || true
[[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ ]] && [ $# -gt 0 ] || { echo "ERROR: usage: red-proof.sh <KEY> <n>…"; exit 2; }
WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
W="${RED_PROOF_WORK:-$WS/.claude/work/$KEY}"   # RED_PROOF_WORK: a temp work dir for tests
SINCE=$(grep -E '^implement started: ' "$W/state.md" 2>/dev/null | tail -n 1 | sed -E 's/^implement started: //')
[ -n "$SINCE" ] || { echo "ERROR: no \`implement started:\` line in $W/state.md"; exit 2; }
[ -f "$W/ac-runs.md" ] || { echo "UNPROVEN: no ac-runs.md — fe-check never ran a criterion"; exit 1; }
# A FAIL line that names its red scenarios (` · scenarios: a|b`) must cover every NEW unit scenario of the
# criterion (spec-map rows `AC<n>` / `AC<n>*` / `AC<n> · user` routed unit — not an `AC<n> · own` guard, not an `(existing` test): a red
# neighbour in the same spec file is no proof for a scenario that passed from the start. Older lines name no
# scenarios and keep the file-level rule. Matching and case-folding: lib/red-scenarios.py `check`.
BAD=()
for n in "$@"; do
  n=${n#AC}
  # lines of this criterion at/after SINCE (ISO-8601 with the same offset compares as text), in file order
  verdict=$(awk -v k="AC$n unit:" -v s="$SINCE" '
    index($0, k) == 1 && $4 >= s {
      if ($3 == "PASS") { found = 1; pass = $4; exit }
      if ($3 == "FAIL" && $0 !~ /spec missing|scenario without a test|could not build/) {
        if (!red) red = $4
        print "SCEN " $0
      }
    }
    END { if (found) print (red ? "red-first " red : "pass-first " pass); else print (red ? "red-only " red : "none") }' "$W/ac-runs.md")
  # the red scenarios the FAIL lines before the first PASS name (` · scenarios: a|b`, fe-check.sh)
  scen_red=$(sed -n 's/^SCEN //p' <<<"$verdict" | grep -o ' · scenarios: [^·]*' | sed 's/^ · scenarios: //; s/[[:space:]]*$//' | sed 's/^/|/' | tr -d '\n')
  verdict=$(sed '/^SCEN /d' <<<"$verdict")
  if [[ "$verdict" == red-* && -n "${scen_red#|}" ]]; then
    miss=()
    while IFS= read -r want; do [ -n "$want" ] && miss+=("$want"); done \
      < <(python3 -I "$WS/.claude/scripts/lib/red-scenarios.py" check "$W/scenarios.md" "$W/specs.red.md" "$n" "${scen_red#|}")
    if [ ${#miss[@]} -gt 0 ]; then
      echo "🔴 AC$n red, but not on its own scenario(s): ${miss[*]} — a red neighbour in the file proves nothing for them"; BAD+=("AC$n"); continue
    fi
  fi
  # guards only: every NEW unit scenario of the criterion is an `AC<n> · own` guard of existing behavior (or a
  # reused `(existing` test) — green from the first run is right (implement-flow.js, agents/spec-author.md)
  if [[ "$verdict" == pass-first* ]] && [ -f "$W/scenarios.md" ] \
     && [ -z "$(python3 -I "$WS/.claude/scripts/lib/red-scenarios.py" check "$W/scenarios.md" "$W/specs.red.md" "$n" "" 2>/dev/null)" ] \
     && grep -qE "^\|[^|]*\|[[:space:]]*AC$n[[:space:]]*·[[:space:]]*own" "$W/scenarios.md"; then
    echo "🟢 AC$n guards only — green from the start is right (${verdict#* })"; continue
  fi
  case "$verdict" in
    red-first*|red-only*) echo "🟢 AC$n red first (${verdict#* })" ;;
    pass-first*)          echo "🔴 AC$n passed (${verdict#* }) with no failing run before it — its specs may prove nothing"; BAD+=("AC$n") ;;
    *)                    echo "🔴 AC$n no fe-check run in this round"; BAD+=("AC$n") ;;
  esac
done
[ ${#BAD[@]} -eq 0 ] && { echo "PROVED: $# criterion/criteria"; exit 0; }
( IFS=,; echo "UNPROVEN: ${BAD[*]}" ); exit 1
