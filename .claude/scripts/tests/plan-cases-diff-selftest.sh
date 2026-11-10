#!/usr/bin/env bash
# tests/plan-cases-diff-selftest.sh — ~1 s, temp files only: plan/plan-cases-diff.sh, the computed plan ↔ QA-cases
# disagreement list the plan gate shows. Run it after touching the script, agents/planner.md's Output format or
# agents/qa-cases.md's file format (the script parses both).
#   1. a matching pair → DIFF: 0
#   2. each gap kind fires once: AC without a case · case without a step · a criterion with no P1 / not in § Тести ·
#      a step without «Стани» · «не перевірено» · no «Тексти з тікета» · a case without its lines · a write with no
#      cleanup · a cases' ❓ not in Open questions; requests and states are NOT compared (the critic's job)
#   3. a missing file / a wrong format → REFUSED (exit 2)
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

# 3 ── refusals
rm "$T/cases.md"; out="$(D)"; rc=$?
[ "$rc" = 2 ] && grep -q '^REFUSED: no ' <<<"$out" && ok "missing cases → REFUSED (2)" || bad "missing cases: rc=$rc $out"
printf '# x\n' > "$T/cases.md"; out="$(D)"; rc=$?
[ "$rc" = 2 ] && grep -q 'REFUSED: qa-cases.md has no' <<<"$out" && ok "cases without TC → REFUSED (2)" || bad "bad cases: rc=$rc $out"
printf '# x\n' > "$T/plan.md"; out="$(D)"; rc=$?
[ "$rc" = 2 ] && grep -q 'REFUSED: plan.md has no' <<<"$out" && ok "plan without Кроки → REFUSED (2)" || bad "bad plan: rc=$rc $out"

echo "plan-cases-diff-selftest: $pass ok · $fail failed"
[ "$fail" -eq 0 ]
