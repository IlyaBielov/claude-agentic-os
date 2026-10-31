#!/usr/bin/env bash
# tests/plan-budget-selftest.sh — ~1 s, temp dirs only: `scenarios-lint.sh` under PLAN_BUDGET (os-rebuild step 2,
# rules/flow-verify-design.md § Budget; the counting is lib/criteria.ts planBudgetReport).
#   unset → no budget line at all (the old behavior) · warn → the violations printed, the exit unchanged ·
#   block → last line NEEDS-DECISION (plan-budget), exit 1 · BUDGET-OVERRIDE lifts the ceiling only ·
#   ★+2 per criterion · one `own` per criterion and only unit · one spec file per criterion · `AC3 · own · P3` parses
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
LINT="$HERE/../plan/scenarios-lint.sh"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
has()   { grep -qF -- "$2" <<<"$1" && ok "$3" || bad "$3 — «$2» not in: $1"; }
hasnt() { grep -qF -- "$2" <<<"$1" && bad "$3 — «$2» found" || ok "$3"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
D="$T/TEST-1"; mkdir -p "$D"

{ echo '**Capability: budget-test**'; echo; echo '## ADDED Requirements'; echo '### Requirement: Pager'; echo 'The pager SHALL page.'
  for i in $(seq 1 26); do echo "#### Scenario: Case $i"; echo "- Given a list · When page $i · Then page $i shows"; done
  echo; echo '## Spec map'; echo
  echo '| Requirement · Scenario | AC | Route | Target | Assert via | Files |'
  echo '|---|---|---|---|---|---|'
  echo '| Pager · Case 1 | AC1 · P1 | ★ check | `npm run build` | exit 0 | `src/a/**` |'
  echo '| Pager · Case 2 | AC1 · P2 | unit | `src/a/a.component.spec.ts` | out | `src/a/**` |'
  echo '| Pager · Case 3 | AC1 · P2 | unit | `src/a/a.component.spec.ts` | out | `src/a/**` |'
  echo '| Pager · Case 4 | AC1 · P3 | unit | `src/a/a.component.spec.ts` | out | `src/a/**` |'
  echo '| Pager · Case 5 | AC2 · P1 | ★ check | `npm run lint` | exit 0 | `src/a/**` |'
  echo '| Pager · Case 6 | AC2 · P2 | unit | `src/a/a.component.spec.ts` | out | `src/a/**` |'
  echo '| Pager · Case 7 | AC2 · own · P3 — guard | unit | `src/b/b.spec.ts` | out | `src/b/**` |'
  echo '| Pager · Case 8 | AC2 · own · P3 — guard two | check | `grep -c x src` | 0 | `src/b/**` |'
} > "$D/scenarios.md"
cat > "$D/plan.md" <<'EOF2'
## Plan: TEST-1

### Scope
- Files to modify: `src/a/a.component.ts`
- Acceptance criteria:
  - AC1 «Pager» → this round: x
  - AC2 «Lint» → this round: y

### Decisions
- none
EOF2

out="$(unset PLAN_BUDGET; bash "$LINT" "$D/scenarios.md" 2>&1)"; rc=$?
hasnt "$out" 'budget:' 'PLAN_BUDGET unset: no budget line (old behavior)'
base_rc=$rc

out="$(PLAN_BUDGET=warn bash "$LINT" "$D/scenarios.md" 2>&1)"; rc=$?
has "$out" 'budget-violation: 26 рядків проти стелі 25 (1 поверхня за Files to modify)' 'warn: the set against the ceiling of one surface'
has "$out" 'budget-violation: 2 понад ★+2 (AC1: 4, AC2: 4)' 'warn: rows past ★+2 per criterion'
has "$out" 'budget-violation: own 2 > 2 (більше одного під AC2)' 'warn: two own rows under one criterion'
has "$out" 'own не unit: 1 рядк' 'warn: an own row that is not unit'
has "$out" 'один spec-файл на 2 AC: a.component.spec.ts (AC1, AC2)' 'warn: one spec file shared by two criteria'
hasnt "$out" 'без тиру' 'every row tiered → no untiered count (`AC2 · own · P3 — …` parses)'
[ "$rc" -eq "$base_rc" ] && ok 'warn: the exit code is the same as without the budget' || bad "warn changed the exit ($base_rc → $rc)"
hasnt "$out" 'NEEDS-DECISION' 'warn: never asks'

out="$(PLAN_BUDGET=block bash "$LINT" "$D/scenarios.md" 2>&1)"; rc=$?
has "$(tail -1 <<<"$out")" 'NEEDS-DECISION (plan-budget): 5 порушень' 'block: the last line asks'
[ "$rc" -eq 1 ] && ok 'block: exit 1' || bad "block: exit $rc"

sed -i 's/^- none$/- BUDGET-OVERRIDE: пейджер на 48 сторінках/' "$D/plan.md"
out="$(PLAN_BUDGET=block bash "$LINT" "$D/scenarios.md" 2>&1)"
has "$out" 'BUDGET-OVERRIDE: пейджер на 48 сторінках' 'the override is named'
hasnt "$out" 'budget-violation: 26 рядків' 'the override lifts the ceiling'
has "$(tail -1 <<<"$out")" 'NEEDS-DECISION (plan-budget): 4 порушень' '…but not the other caps'

echo "plan-budget selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
