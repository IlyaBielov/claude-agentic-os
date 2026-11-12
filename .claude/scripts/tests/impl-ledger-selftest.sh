#!/usr/bin/env bash
# tests/impl-ledger-selftest.sh — ~1 s, a temp git repo only: check/impl-ledger.sh, the implementer's report against
# the plan and the disk. Run it after touching the script, the plan's § Кроки format or implement.md's format.
#   1. a complete report → GAPS: 0
#   2. each gap once: a criterion with no line · not-done · a planned file not in the diff · a screen proof without a
#      file / with a missing file · a hazard «не перевірялось»; a file the step says it does not change is not a gap
#   3. a fix round's report (items, `### Фікси`) is not held to the plan's criteria
#   4. refusals: no report, no § Критерії
#   5. --verdicts: a `screen:` claim + FAILED (код) → 1; + PASS → 0; FAILED (дані) → 0; no verify.md → 0
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
R="$T/repo"; mkdir -p "$R/src" "$T/w/screens/impl"
git -C "$R" init -q -b main && git -C "$R" -c user.email=t@t -c user.name=t commit -q --allow-empty -m base
git -C "$R" update-ref refs/remotes/origin/main HEAD
printf 'x\n' > "$R/src/a.ts"; printf 'y\n' > "$R/src/b.component.html"
L() { bash "$S/check/impl-ledger.sh" ISTL-1 --plan "$T/plan.md" --report "$T/w/implement.md" --tree "$R" 2>&1; }
has() { if grep -qF -- "$2" <<<"$3"; then ok "$1"; else bad "$1 — missing «$2» in: $(printf '%s' "$3" | tr '\n' '|')"; fi; }
hasnt() { if grep -qF -- "$2" <<<"$3"; then bad "$1 — unexpected «$2»"; else ok "$1"; fi; }

cat > "$T/plan.md" <<'MD'
## Кроки
### AC1 — телефон
- `src/a.ts` — підставити
- `src/c.ts` — не міняємо, лише читає
- Стани: порожньо — як є
### AC2 + AC3 — шаблон
- `b.component.html` — показати
### S1 — рішення
- `src/d.ts` — прибрати значення

## Тести
- AC1 ★ unit
MD
cat > "$T/w/implement.md" <<'MD'
## round · 2026-11-09 · tree old
### Критерії
- AC1 — not-done — старий раунд, не рахується

## round · 2026-11-10 · tree abc
### Критерії
- AC1 — done — unit: `a.spec.ts` › t
- AC2 — done — screen: TC2 — screens/impl/tc2.png — видно
- AC3 — done — unit: `b.spec.ts` › t
- S1 — done — unit: `d.spec.ts` › t
### Пастки
- дія із запитом — `a.ts:1` — другий клік нічого не шле (unit)
### Нотатки
- нема
MD
: > "$T/w/screens/impl/tc2.png"; printf 'z\n' > "$R/src/d.ts"
out="$(L)"; [ "$(tail -1 <<<"$out")" = "GAPS: 0" ] && ok "a complete report → GAPS: 0" || bad "complete: $out"

rm "$R/src/d.ts" "$T/w/screens/impl/tc2.png"
cat > "$T/w/implement.md" <<'MD'
## round · 2026-11-10 · tree abc
### Критерії
- AC1 — done — screen: TC1 — бачив на екрані
- AC2 — done — screen: TC2 — screens/impl/tc2.png — видно
- S1 — НЕ ЗРОБЛЕНО — нема даних
### Пастки
- дія із запитом — `a.ts:1` — подвійний клік не перевірявся
MD
out="$(L)"
has "criterion with no line"        "AC3 «шаблон» є в плані, у звіті рядка на нього нема" "$out"
has "not done"                      "не зроблено: S1 — НЕ ЗРОБЛЕНО" "$out"
has "planned file not in the diff"  "S1: план називає \`src/d.ts\`, у diff цього файла нема" "$out"
hasnt "a file the step does not change" "src/c.ts" "$out"
hasnt "a bare file name matches by basename" "b.component.html" "$out"
has "screen proof without a file"   "AC1: доказ \`screen:\` без файла знімка" "$out"
has "screen file missing"           "AC2: знімка screens/impl/tc2.png нема на диску" "$out"
has "hazard not checked"            "пастку не перевірено: дія із запитом" "$out"
grep -q '^GAPS: [0-9]*$' <<<"$(tail -1 <<<"$out")" && ok "last line is the count" || bad "last: $(tail -1 <<<"$out")"

cat > "$T/w/implement.md" <<'MD'
## round · 2026-11-10 · tree abc
### Критерії
- R1 — done — unit: `a.spec.ts` › t
- TC4 — done — unit: `a.spec.ts` › t2
### Пастки
### Фікси
- R1: було — стало
MD
out="$(L)"; [ "$(tail -1 <<<"$out")" = "GAPS: 0" ] && ok "a fix round is not held to the plan's criteria" || bad "fix round: $out"

printf '## round\n### Нотатки\n- x\n' > "$T/w/implement.md"; out="$(L)"; rc=$?
[ "$rc" = 2 ] && grep -q 'REFUSED: the report has no' <<<"$out" && ok "no § Критерії → REFUSED (2)" || bad "no criteria: rc=$rc $out"
rm "$T/w/implement.md"; out="$(L)"; rc=$?
[ "$rc" = 2 ] && grep -q '^REFUSED: no ' <<<"$out" && ok "no report → REFUSED (2)" || bad "no report: rc=$rc $out"

# 5 ── --verdicts: a `screen:` claim against verify's last round (step 18)
V() { bash "$S/check/impl-ledger.sh" ISTL-1 --verdicts --report "$T/w/implement.md" --verify "$T/w/verify.md" 2>&1; }
cat > "$T/w/implement.md" <<'MD'
## round · 2026-11-10 · tree abc
### Критерії
- AC1 — done — screen: TC4 — screens/impl/tc4.png — видно
- AC2 — done — screen: TC5, TC6 — screens/impl/tc5.png — видно
- AC3 — done — unit: `a.spec.ts` › t
MD
cat > "$T/w/verify.md" <<'MD'
## round 1 · 2026-11-10 · tree old
- TC4 — PASS: було добре
## round 2 · 2026-11-11 · tree abc
- TC4 — FAILED (код): Save → у PATCH нема `phone` (очікувалось: phone)
- TC5 — PASS: видно
- TC6 — FAILED (дані: нема акаунта)
MD
out="$(V)"
has "a claim + FAILED (код) → a claim line" "▲ claim: AC1 — ти заявив screen: TC4; verify: FAILED (код): Save" "$out"
check_last() { if [ "$(tail -1 <<<"$2")" = "$3" ]; then ok "$1"; else bad "$1 — got: $(tr '\n' '|' <<<"$2")"; fi; }
check_last "only FAILED (код) counts (PASS and FAILED (дані) → 0)" "$out" "CLAIMS: 1 false"
sed -i 's/TC4 — FAILED (код).*/TC4 — PASS: тепер добре/' "$T/w/verify.md"
check_last "a claim + PASS → 0" "$(V)" "CLAIMS: 0 false"
rm "$T/w/verify.md"; out="$(V)"; rc=$?
[ "$rc" = 0 ] && [ "$(tail -1 <<<"$out")" = "CLAIMS: 0 false" ] && ok "--verdicts with no verify.md → CLAIMS: 0 false" || bad "no verify: rc=$rc $out"

echo "impl-ledger-selftest: $pass ok · $fail failed"
[ "$fail" -eq 0 ]
