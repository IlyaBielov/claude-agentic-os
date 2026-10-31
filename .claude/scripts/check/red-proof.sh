#!/usr/bin/env bash
# red-proof.sh <KEY> <n>… — did each criterion's NEW specs fail before the code that turned them green?
#
# WHY: a spec that passes the moment it is written certifies nothing (rules/flow-tdd-bdd.md), and the
# spec-author's own «red» is a claim. fe-check.sh is the only writer of work/<KEY>/ac-runs.md, so the proof is
# there: in this implement round (since the last `implement started:` line of state.md), each named criterion
# needs an `AC<n> unit: FAIL` line from a real test failure — not `spec missing` / `scenario without a test`,
# which ran nothing — BEFORE its first PASS. Implement's Red stage runs `fe-check ac <n>` once per criterion
# right after freezing; /dev-implement step 3 runs this script on the criteria the workflow sent to Red.
#
# Output: one line per criterion — `🟢 AC<n> red first …` · `🔴 AC<n> …why…`; last line
# `PROVED: <n> criterion/criteria` (exit 0) or `UNPROVEN: AC<k>, …` (exit 1). Usage error → `ERROR:` (exit 2).
#
# `--regression`: a FIX round's regression tests (implement-flow.js `proof.regression`) — the spec-author adds `it`s
# to the criterion's existing scenarios BEFORE the fix, on a tree whose every spec was green, so the proof is file
# level. The scenario-coverage rule would demand every scenario of the criterion go red again, which a regression
# test never does (ISTL-7710 round 4: its 5 tests were proven nowhere). «A FAIL before the first PASS» alone is not
# enough: an implementer's own red run half way through the fix would count. So the FAIL must be on a tree that
# differs from the round's BASE — the worktree as /dev-implement found it, recorded by `--mark-base` before the
# workflow — in test files only (`*.spec.ts`, `*.mock.ts`, `*.fixture.ts`, `testing/`, `*test-utils*`, or a NEW file
# that is a compile-only stub): the old code, the new tests. And it is judged per TEST, not per file: every test the
# criterion's spec files gained since the base must be among the red ones (` · tests:` of the FAIL line) — a red
# neighbour, or another criterion's test in a shared spec file, proves nothing for a test that stayed green. A positive
# control the last specs.red.md round calls a «guard» is green by design. No such run (the Red stage skipped its
# `ac <n>`) → the fallback runs the specs on the base tree itself (`spec-tamper.sh prove-new --base`, one cold run,
# the same per-test rule). `RED_PROOF_NO_FALLBACK=1` skips it (a stopped round); `SPEC_TAMPER_LOCK_WAIT` is capped
# at 360 s so the call ends inside a 600 s Bash timeout.
#
#   red-proof.sh <KEY> --mark-base      → work/<KEY>/implement-base gets `<ISO> <tree id> <round>`; last line
#                                         `BASE: <tree> (<round>)`. <round> = the open fix-list round (`r<N>`), else
#                                         `r<N>+` (the first round after round N closed). A re-run of the SAME round
#                                         keeps its base: the code it found is the code before any of its attempts.
set -uo pipefail
KEY=${1:-}; shift || true
WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
W="${RED_PROOF_WORK:-$WS/.claude/work/$KEY}"   # RED_PROOF_WORK: a temp work dir for tests
WT="${RED_PROOF_TREE:-$WS/.worktrees/$KEY}"     # RED_PROOF_TREE: a temp worktree for tests
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"
# round_label → `r<N>` for an open last round of fix-list.md (no `closed:` under it), `r<N>+` after it closed, `r0+` with none
round_label() {
  awk '/^## round [0-9]+/ { n = $3; open = 1; next } /^closed:/ { open = 0 }
       END { if (n == "") print "r0+"; else print "r" n (open ? "" : "+") }' "$W/fix-list.md" 2>/dev/null || echo "r0+"
}
if [ "${1:-}" = --mark-base ]; then
  [[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ ]] || { echo "ERROR: usage: red-proof.sh <KEY> --mark-base"; exit 2; }
  [ -e "$WT/.git" ] || { echo "ERROR: no worktree $WT"; exit 2; }
  label=$(round_label)
  kept=$(awk -v l="$label" '$3 == l' "$W/implement-base" 2>/dev/null | tail -n 1)
  if [ -n "$kept" ]; then echo "BASE: $(cut -d' ' -f2 <<<"$kept") ($label, kept from $(cut -d' ' -f1 <<<"$kept"))"; exit 0; fi
  t=$(tree_id "$WT") && [ -n "$t" ] || { echo "ERROR: could not read the tree of $WT"; exit 2; }
  mkdir -p "$W"; printf '%s %s %s\n' "$(date -Iseconds)" "$t" "$label" >> "$W/implement-base"
  echo "BASE: $t ($label)"; exit 0
fi
REGRESSION=0; [ "${1:-}" = --regression ] && { REGRESSION=1; shift; }
[[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ ]] && [ $# -gt 0 ] || { echo "ERROR: usage: red-proof.sh <KEY> [--regression] <n>… | --mark-base"; exit 2; }
SINCE=$(grep -E '^implement started: ' "$W/state.md" 2>/dev/null | tail -n 1 | sed -E 's/^implement started: //')
[ -n "$SINCE" ] || { echo "ERROR: no \`implement started:\` line in $W/state.md"; exit 2; }
BASE=""; LABEL=""
if (( REGRESSION )); then
  LABEL=$(round_label)
  read -r base_at BASE _ < <(awk -v l="$LABEL" '$3 == l' "$W/implement-base" 2>/dev/null | tail -n 1) || BASE=""
  # the round's runs start at its base — an earlier attempt of the same round included (its `implement started:` is older)
  [ -n "$BASE" ] && SINCE=$base_at
fi
# test_only <tree> → 0 when <tree> differs from BASE in test files only (and in at least one); a file the tree ADDS
# that is a compile-only stub (`not implemented`) is the spec-author's too
test_only() {
  local st f any=0
  while IFS=$'\t' read -r st f; do
    [ -n "$f" ] || continue
    if [[ "$f" == *.spec.ts || "$f" == *.mock.ts || "$f" == *.fixture.ts || "$f" == */testing/* || "$f" == *test-utils* ]]; then any=1; continue; fi
    [[ "$st" == A ]] && git -C "$WT" cat-file -p "$1:$f" 2>/dev/null | grep -q "not implemented" && continue
    return 1
  done < <(git -C "$WT" -c core.quotePath=false diff-tree -r --name-status --no-renames "$BASE" "$1" 2>/dev/null || printf 'X\t<unreadable>\n')
  (( any ))
}
# line_files <ac-runs line> → its spec files, one per line (a `?` marks a file with a scenario no block names)
line_files() { sed -E 's/^.* spec file\(s\) · //; s/ · .*$//' <<<"$1" | tr ',' '\n' | sed 's/^ *//; s/^?//' | grep -v '^$'; }
# misses <entries> <file>… → the tests the files gained since BASE that no entry names (`NONE-ADDED`: they gained none)
misses() { local e=$1; shift; python3 -I "$WS/.claude/scripts/lib/red-scenarios.py" regress "$WT" "$BASE" "$W/specs.red.md" "$e" "$@"; }
[ -f "$W/ac-runs.md" ] || { echo "UNPROVEN: no ac-runs.md — fe-check never ran a criterion"; exit 1; }
# A FAIL line that names its red scenarios (` · scenarios: a|b`) must cover every NEW unit scenario of the
# criterion (spec-map rows `AC<n>` / `AC<n>*` / `AC<n> · user` routed unit — not an `AC<n> · own` guard, not an `(existing` test): a red
# neighbour in the same spec file is no proof for a scenario that passed from the start. Older lines name no
# scenarios and keep the file-level rule. Matching and case-folding: lib/red-scenarios.py `check`.
BAD=(); LATER=(); declare -A WHY=()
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
  verdict_all=$verdict
  verdict=$(sed '/^SCEN /d' <<<"$verdict")
  if (( REGRESSION )); then
    [ -n "$BASE" ] || { echo "🔴 AC$n no base tree marked for round $LABEL (\`red-proof.sh $KEY --mark-base\` before the workflow) — the old code is unknown"; BAD+=("AC$n"); continue; }
    # the FAIL lines before the first PASS on «base + test files only»: the red tests of all of them together
    ents=""; files=""; tonly=0; other=0
    while IFS= read -r l; do
      [ -n "$l" ] || continue
      t=$(grep -oE ' · tree [0-9a-f]{40}' <<<"$l" | awk '{print $3}')
      if [ -n "$t" ] && test_only "$t"; then
        tonly=$((tonly+1)); files=$(printf '%s\n%s' "$files" "$(line_files "$l")")
        e=$(grep -oE ' · tests: .*$' <<<"$l" | sed 's/^ · tests: //'); ents="$ents${ents:+|}$e"
      else other=$((other+1)); fi
    done < <(sed -n 's/^SCEN //p' <<<"$verdict_all")
    if (( tonly )); then
      mapfile -t fl < <(grep -v '^$' <<<"$files" | sort -u)
      miss=$(misses "$ents" "${fl[@]}")
      if [ -z "$miss" ]; then echo "🟢 AC$n regression tests red on the old code (base ${BASE:0:8} + test files only, every added test red)"; continue; fi
      if [ "$miss" = NONE-ADDED ]; then echo "🔴 AC$n its spec files gained no test since the base — no regression test was written"; BAD+=("AC$n"); continue; fi
      WHY[$n]="red on the old code, but these added tests stayed green: $(paste -sd ';' <<<"$miss")"
    elif [[ "$verdict" == none ]]; then echo "🔴 AC$n no fe-check run in round $LABEL"; BAD+=("AC$n"); continue
    elif (( other )); then WHY[$n]="red only on trees where the code had already moved ($other run(s)) — never on the old code with the new tests"
    else WHY[$n]="passed (${verdict#* }) with no failing run before it"; fi
    LATER+=("$n")
    continue
  fi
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
# fallback for the regression criteria no recorded run proves: their specs on the base tree itself, one cold run, held
# to the same per-test rule (spec-tamper's `   red tests on the base tree: <file>: <tests>` lines).
if (( ${#LATER[@]} )); then
  if [ -n "${RED_PROOF_NO_FALLBACK:-}" ]; then out=""
  else out=$(SPEC_TAMPER_LOCK_WAIT=$(( ${SPEC_TAMPER_LOCK_WAIT:-360} < 360 ? ${SPEC_TAMPER_LOCK_WAIT:-360} : 360 )) \
               bash "$WS/.claude/scripts/check/spec-tamper.sh" "$KEY" prove-new --base "$BASE" 2>&1); fi
  for n in "${LATER[@]}"; do
    mapfile -t fl < <(line_files "$(grep -E "^AC$n unit: " "$W/ac-runs.md" | tail -n 1)")
    ents=""
    for f in "${fl[@]}"; do
      e=$(grep -F "   red tests on the base tree: $f: " <<<"$out" | tail -n 1 | sed "s|^   red tests on the base tree: $f: ||; s|^none named$||")
      ents="$ents${ents:+${e:+|}}$e"
    done
    if [ -z "$out" ]; then miss="(the base-tree run was skipped)"
    elif grep -q '^ERROR:' <<<"$(tail -n 1 <<<"$out")"; then miss="(the base-tree run gave no verdict: $(tail -n 1 <<<"$out") — call red-proof.sh again)"
    else miss=$(misses "$ents" "${fl[@]}"); fi
    if [ -z "$miss" ]; then echo "🟢 AC$n regression tests red on the old code — run on the base tree ${BASE:0:8}, every added test red (${WHY[$n]}; the Red stage skipped its \`ac $n\`)"
    elif [ "$miss" = NONE-ADDED ]; then echo "🔴 AC$n its spec files gained no test since the base — no regression test was written"; BAD+=("AC$n")
    else echo "🔴 AC$n ${WHY[$n]}; on the base tree green: $(paste -sd ';' <<<"$miss")"; BAD+=("AC$n"); fi
  done
fi
[ ${#BAD[@]} -eq 0 ] && { echo "PROVED: $# criterion/criteria"; exit 0; }
( IFS=,; echo "UNPROVEN: ${BAD[*]}" ); exit 1
