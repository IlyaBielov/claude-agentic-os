#!/usr/bin/env bash
# tests/plan-cases-diff-selftest.sh — ~1 s, temp files only: plan/plan-cases-diff.sh, the computed plan ↔ QA-cases
# disagreement list the plan gate shows. Run it after touching the script, agents/planner.md's Output format or
# agents/qa-cases.md's file format (the script parses both).
#   1. a matching pair → DIFF: 0
#   2. each gap kind fires once: AC without a case · case without a step · a criterion with no P1 / not in § Тести ·
#      a step without «Стани» · «не перевірено» · no «Тексти з тікета» · a case without its lines · a write with no
#      cleanup · a cases' ❓ not in Open questions; requests and states are NOT compared (the critic's job)
#   3. a missing file / a wrong format → REFUSED (exit 2)
#   4. source coverage: a criterion / a comment-requirement of the research digest that no case names and nobody set
#      aside fires once; a list «AC2, 5, 6, 8» and a range «AC1–AC3» are read whole; a digest without `C<n>` ids (an
#      old ticket) or without the criteria row asks for nothing; no research.md → skipped
#   5. the base: a criterion whose every P1 case carries «База: вже так» needs a ★ unit or another P1 case; one P1
#      case that fails on the base, a ★ unit, or no «База» line at all (no rehearsal) → no line
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
D() { bash "$S/plan/plan-cases-diff.sh" ISTL-1 --plan "$T/plan.md" --cases "$T/cases.md" 2>&1; }
has() { if grep -qF -- "$2" <<<"$3"; then ok "$1"; else bad "$1 — missing «$2» in: $(printf '%s' "$3" | tr '\n' '|')"; fi; }
hasnt() { if grep -qF -- "$2" <<<"$3"; then bad "$1 — unexpected «$2»"; else ok "$1"; fi; }

# 1 ── a matching pair
cat > "$T/plan.md" <<'MD'
# План — ISTL-1
Смуга: S — 2 файли

## Розуміння
- Що змінюється для користувача: телефон підставляється
- Чого не робимо: AC9 (BE)
- Суперечності: нема

## Контракт FE↔BE
| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| `PATCH /api/leads/:id` | `{ "phone": "+1" }` | `200 {}` | `400` | `be/x.js:1` |

## Хто ще це використовує
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| `LeadsStore.phone` | `a.ts:1` | не чіпаємо, бо читає лише довжину |

## Кроки
### AC1 — телефон
- `a.ts` — підставити
- Стани: порожньо — поле пусте · завантаження — не стосується · помилка BE — тост · мобілка — як є · роль/флаг/гість — не стосується · повернення на крок — не стосується · клавіатура — Enter зберігає

## Тексти з тікета
текстів нема

## Тести
- AC1 ★ QA: TC1

## Рішення
- так

## Measurement
measure: not needed — UI

## Open questions
- нема
MD
cat > "$T/cases.md" <<'MD'
# QA-кейси — ISTL-1
Джерела: опис · AC1

## TC1 · P1 · AC1 — телефон підставляється
- Хто: покупець
- Кроки: 1. відкрити
- Екран: поле з телефоном
- Запит: PATCH /api/leads/123 — phone
- БД: leads.phone = +1
MD
out="$(D)"; rc=$?
if [ "$rc" = 0 ] && [ "$(tail -1 <<<"$out")" = "DIFF: 0 розбіжностей" ]; then ok "matching pair → DIFF: 0"; else bad "matching pair: rc=$rc $out"; fi

# 2 ── every kind once
cat > "$T/plan.md" <<'MD'
# План — ISTL-1
## Розуміння
- Що змінюється для користувача: x
- Чого не робимо: AC9 (BE)
- Суперечності: Sergey 01.11 каже А, Anna 02.11 каже Б

## Контракт FE↔BE
| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| `PATCH /api/leads/:id` | `{}` | `200 {}` | `400` | не перевірено |
| `GET /api/foo` | — | `200 []` | `500` | `be/y.js:2` |

## Кроки
### AC1 — телефон
- `a.ts` — підставити
- Стани: порожньо — поле пусте · мобілка — питання
### AC2 — другий
- `b.ts` — щось
### AC4 — четвертий
- `c.ts` — щось
- Стани: порожньо — не стосується

## Open questions
- чи лишати 2-story
MD
cat > "$T/cases.md" <<'MD'
# QA-кейси — ISTL-1

## TC1 · P1 · AC1 — телефон підставляється
- Хто: покупець
- Кроки: 1. відкрити
- Екран: поле
- Запит: PATCH /api/leads/123 — phone
- БД: leads.phone
- Джерело: AC1
- Запис: змінює leads.phone свого ліда → повернення: PATCH старим номером
## TC2 · P1 · AC3 — третій критерій
- Запит: GET /api/settings/enums
## TC3 · P2 · AC1 — на мобілці поле ховається
- Запит: —
## TC4 · P1 · AC9 — BE валідує
- Запит: —
## TC5 · P2 · AC4 — четвертий
- Хто: покупець
- Кроки: 1. зберегти
- Екран: тост
- Запит: POST /api/x
- БД: x.y
- Джерело: AC4
- Запис: створює фільтр qa-ISTL-1-a

## Питання
- ❓ стан: lead-card — порожній список — тікет мовчить
- ❓ суперечність: Sergey vs Anna про кнопку
MD
out="$(D)"; rc=$?
has "AC without a case"            "AC2 «другий» є у плані, QA-кейсу на нього нема" "$out"
has "case without a step"          "AC3 є в кейсах (TC2), у плані кроку на нього нема" "$out"
has "case on a not-doing AC"       "AC9 план свідомо не робить, а кейси TC4" "$out"
hasnt "requests are not compared"  "жоден кейс" "$out"
hasnt "states are not compared"    "стан «" "$out"
has "criterion with no P1"         "AC4: є кейси (TC5), але жодного P1" "$out"
has "no Тести section"             "у плані нема секції «Тести»" "$out"
has "case without its lines"       "TC2: у кейсі нема рядка «Хто», «Кроки», «Екран», «БД», «Джерело», «Запис»" "$out"
has "a write with no cleanup"      "TC5: «Запис» створює або змінює, а як прибрати — не сказано" "$out"
hasnt "a write with a cleanup"     "TC1: «Запис»" "$out"
has "step without Стани"           "AC2: крок без рядка «Стани»" "$out"
has "не перевірено"                "лишилось «не перевірено»" "$out"
has "no Тексти з тікета table"     "у плані нема таблиці «Тексти з тікета»" "$out"
has "❓ not in Open questions"      "суперечність кейсів («суперечність: Sergey vs Anna про кнопку») не винесена" "$out"
[ "$rc" = 0 ] && ok "exit 0 with disagreements" || bad "exit $rc with disagreements"
grep -q '^DIFF: [0-9]* розбіжностей$' <<<"$(tail -1 <<<"$out")" && ok "last line is the verdict" || bad "last line: $(tail -1 <<<"$out")"

# a criterion § Тести does not name
printf '\n## Тести\n- AC1 ★ QA: TC1\n' >> "$T/plan.md"
out="$(D)"
has "criterion missing from Тести" "AC2: секція «Тести» його не називає" "$out"
hasnt "criterion named in Тести"   "AC1: секція «Тести»" "$out"

# 4 ── source coverage (the digest of research.md)
DR() { PCD_HISTORY="${HISTDIR:-$T/nohist}" bash "$S/plan/plan-cases-diff.sh" ISTL-1 --plan "$T/p4.md" --cases "$T/c4.md" --research "$T/research.md" 2>&1; }
cat > "$T/p4.md" <<'MD'
## Розуміння
- Що змінюється для користувача: x
- Чого не робимо:
  - BE-критерії AC2, 5 і 6; C3 — мобільний клієнт (Yevhen)
- Суперечності: нема

## Контракт FE↔BE
запитів нема

## Кроки
### AC1 — перший
- `a.ts` — x
- Стани: порожньо — не стосується
### AC7 — сьомий
- `b.ts` — y
- Стани: порожньо — не стосується

## Тексти з тікета
текстів нема

## Тести
- AC1 ★ QA: TC1
- AC7 ★ unit: `b.spec.ts`
MD
cat > "$T/c4.md" <<'MD'
# QA-кейси — ISTL-1
Поза скоупом FE: AC8 — BE (research analysis 3.4)

## TC1 · P1 · AC1 — перший
- Хто: покупець
- Кроки: 1. відкрити
- Екран: є
- Запит: —
- БД: —
- Джерело: AC1 · C1 · повернення ISTL-7787 R2
- Запис: нема
## TC2 · P1 · AC7 — сьомий
- Хто: покупець
- Кроки: 1. відкрити
- Екран: є
- Запит: —
- БД: —
- Джерело: AC7 · AC3–AC4
- Запис: нема
MD
digest() { printf '# research\n\n## section: digest\nISTL-1 · Task\nbody: x\n%s\n❓ uncertainties: 0\n\n## section: analysis\n- Критерії приймання: 99) не дайджест\n- Коментарі: C9 не дайджест\n' "$1" > "$T/research.md"; }
digest '   - Критерії приймання: 1) перший · 2) другий · 3) третій · 4) четвертий · 5) п'"'"'ятий · 6) шостий · 7) сьомий · 8) восьмий · 9) дев'"'"'ятий · 10) десятий
   - Коментарі: Anna 01.11: підтверджує AC1 · Sergey 02.11: C1 змінює AC1: без тултіпа · Anna 03.11: C2 вимога: прибрати кнопку · Yevhen 03.11: C3 вимога: мобілка'
out="$(DR)"
has "a criterion nobody names"       "AC9 з тікета не є джерелом жодного кейса" "$out"
has "…and the next one"              "AC10 з тікета не є джерелом жодного кейса" "$out"
has "a comment-requirement nobody names" "C2 (коментар-вимога з дайджесту) не є джерелом жодного кейса" "$out"
hasnt "a criterion in a case heading"     "AC1 з тікета" "$out"
hasnt "a list «AC2, 5 і 6» in Чого не робимо" "AC5 з тікета" "$out"
hasnt "…its last item"                    "AC6 з тікета" "$out"
hasnt "a range AC3–AC4 in Джерело"        "AC3 з тікета" "$out"
hasnt "…its end"                          "AC4 з тікета" "$out"
hasnt "Поза скоупом FE in the cases"      "AC8 з тікета" "$out"
hasnt "a comment a case names"            "C1 (коментар" "$out"
hasnt "a comment set aside in the plan"   "C3 (коментар" "$out"
hasnt "another section's rows are not the digest" "AC99" "$out"
[ "$(tail -1 <<<"$out")" = "DIFF: 3 розбіжностей" ] && ok "exactly the three gaps" || bad "source coverage verdict: $(tail -1 <<<"$out") :: $(tr '\n' '|' <<<"$out")"
# a reason that starts with a number is not a list or a range: AC9 stays uncovered, AC10 too
sed -i 's|^Поза скоупом FE: AC8 — BE (research analysis 3.4)$|Поза скоупом FE: AC8 — 30 днів чекаємо BE, 2 кейси зняті|' "$T/c4.md"
out="$(DR)"; has "«AC8 — 30 днів» is not a range to AC30" "AC9 з тікета" "$out"; has "…nor «, 2 кейси» a list" "AC10 з тікета" "$out"
# a return from QA: the ticket has an archived round → its plan is a delta, the digest's whole list is not asked
mkdir -p "$T/hist/r1"; out="$(HISTDIR="$T/hist" DR)"
[ "$(tail -1 <<<"$out")" = "DIFF: 0 розбіжностей" ] && ok "a ticket with an archived round (a return) → source coverage skipped" || bad "return: $(tr '\n' '|' <<<"$out")"
# an old ticket: the criteria row is there, no C<n> ids → only the criteria are asked
digest '   - Критерії приймання: 1) перший · 7) сьомий
   - Коментарі: Anna 01.11: змінює AC1: без тултіпа · Sergey 02.11: не про AC'
out="$(DR)"; rc=$?
[ "$rc" = 0 ] && [ "$(tail -1 <<<"$out")" = "DIFF: 0 розбіжностей" ] && ok "no C<n> ids in the digest → only the criteria, DIFF: 0" || bad "old ticket: rc=$rc $out"
# a bug: no criteria row at all
digest '   - Проблема: кнопка не працює'
out="$(DR)"; [ "$(tail -1 <<<"$out")" = "DIFF: 0 розбіжностей" ] && ok "no criteria row → nothing asked" || bad "no criteria row: $out"
rm "$T/research.md"; out="$(DR)"; rc=$?
[ "$rc" = 0 ] && [ "$(tail -1 <<<"$out")" = "DIFF: 0 розбіжностей" ] && ok "no research.md → the check is skipped" || bad "no research: rc=$rc $out"

# 5 ── the base
base() { sed -i "/^## TC$1 /,/^- Запис:/ s/^- Запис: нема\$/- Запис: нема\n- База: вже так — кейс не відрізняє «зроблено» від «не зроблено»/" "$T/c4.md"; }
out="$(DR)"; hasnt "no «База» line (no rehearsal) → nothing asked" "База" "$out"
base 1; out="$(DR)"
has "every P1 case of a criterion passes on the base" "AC1: усі P1-кейси (TC1) проходять і на старому коді («База: вже так»)" "$out"
base 2; out="$(DR)"
hasnt "a ★ unit proves the criterion instead" "AC7: усі P1-кейси" "$out"
cat >> "$T/c4.md" <<'MD'
## TC3 · P1 · AC1 — перший, стан до зміни
- Хто: покупець
- Кроки: 1. відкрити
- Екран: нема
- Запит: —
- БД: —
- Джерело: AC1
- Запис: нема
MD
out="$(DR)"; hasnt "one P1 case that does not pass on the base is enough" "AC1: усі P1-кейси" "$out"
[ "$(tail -1 <<<"$out")" = "DIFF: 0 розбіжностей" ] && ok "…and the pair is clean again" || bad "base verdict: $(tr '\n' '|' <<<"$out")"

# 3 ── refusals
rm "$T/cases.md"; out="$(D)"; rc=$?
[ "$rc" = 2 ] && grep -q '^REFUSED: no ' <<<"$out" && ok "missing cases → REFUSED (2)" || bad "missing cases: rc=$rc $out"
printf '# x\n' > "$T/cases.md"; out="$(D)"; rc=$?
[ "$rc" = 2 ] && grep -q 'REFUSED: qa-cases.md has no' <<<"$out" && ok "cases without TC → REFUSED (2)" || bad "bad cases: rc=$rc $out"
printf '# x\n' > "$T/plan.md"; out="$(D)"; rc=$?
[ "$rc" = 2 ] && grep -q 'REFUSED: plan.md has no' <<<"$out" && ok "plan without Кроки → REFUSED (2)" || bad "bad plan: rc=$rc $out"

echo "plan-cases-diff-selftest: $pass ok · $fail failed"
[ "$fail" -eq 0 ]
