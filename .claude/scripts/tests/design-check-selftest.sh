#!/usr/bin/env bash
# tests/design-check-selftest.sh — ~5 s, temp dirs only, NO browser: check/design-check.sh + lib/design-check.ts
# (os-rebuild 4.6–4.7) on a fixture design.md, a fixture token sheet and fixture measurements (--measure):
#   1. rows: the `### Checklist` table parsed, the node's `route:` read, header / separator rows skipped
#   2. compare: ±1px, a token name resolved through design-tokens.sh map, rgb() vs hex, text exact, a missing
#      element, an undriven state SKIPPED; `RESULT: PASS` / `RESULT: FAIL (n)`
#   3. skips: no design.md, no serve → `RESULT: SKIPPED (…)`, exit 0
#   4. evalfn: the in-page function names the rows of one breakpoint × state only
#   5. the contact sheet from fixture shots (--shots) → sheet.png + sheet.pending; --sheet-answer / --sheet-wait
# Run after touching design-check.sh, lib/design-check.ts or design-tokens.sh's map output.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_RUNTIME_DIR="$T/run"; mkdir -p "$XDG_RUNTIME_DIR"
K=ISTL-2; WSX="$T/ws"; mkdir -p "$WSX/.claude/scripts/check" "$WSX/.claude/scripts/plan" "$WSX/.claude/work/$K" "$WSX/.worktrees/$K/src"
cp -r "$S/lib" "$WSX/.claude/scripts/lib"; cp "$S/check/design-check.sh" "$WSX/.claude/scripts/check/"; cp "$S/plan/design-tokens.sh" "$WSX/.claude/scripts/plan/"
DC="$WSX/.claude/scripts/check/design-check.sh"; W="$WSX/.claude/work/$K"
printf ':root {\n  --main-base: #375DFB;\n}\n' >"$WSX/.worktrees/$K/src/styles.scss"

# 3a ── no design.md
o="$(bash "$DC" $K --measure /dev/null | tail -1)"; check "no design.md → SKIPPED" "$o" "RESULT: SKIPPED (no work/$K/design.md)"

cat >"$W/design.md" <<'EOF'
## 12:34 · Pager · desktop 1440×900 · 2026-10-31T10:00:00+02:00
url: https://www.figma.com/design/x/y?node-id=12-34
route: /my-leads
### Tokens
| figma | value | our token |
|---|---|---|
| `main/base` | `#375DFB` | var(--main-base) |
### Checklist
| елемент | селектор або data-testid | брейкпоінт | стан | властивість | очікуване |
|---|---|---|---|---|---|
| кнопка «Go» | `[data-testid=pager-go]` | 991 | default | height | 40px |
| кнопка «Go» | [data-testid=pager-go] | 991 | default | background-color | --main-base |
| підпис | .pager__label | 767 | default | text | Сторінка 1 |
| кнопка «Go» | [data-testid=pager-go] | 991 | hover | color | #FFFFFF |
| спінер | .pager__spinner | 991 | loading | height | 16px |
EOF

# 1 ── rows
node "$S/lib/design-check.ts" rows "$W/design.md" >"$T/rows.json"
check "rows: five checklist rows" "$(jq length "$T/rows.json")" "5"
check "rows: backticks stripped from the selector" "$(jq -r '.[0].sel' "$T/rows.json")" "[data-testid=pager-go]"
check "rows: the node's route" "$(jq -r '.[0].route' "$T/rows.json")" "/my-leads"
check "rows: --node of another node → none" "$(node "$S/lib/design-check.ts" rows "$W/design.md" 99:1 | jq length)" "0"

# 2 ── compare
echo '[{"i":0,"found":true,"value":"40.4px"},{"i":1,"found":true,"value":"rgb(55, 93, 251)"},{"i":2,"found":true,"value":"Сторінка 1"},{"i":3,"found":true,"value":"rgb(255, 255, 255)"}]' >"$T/good.json"
echo '[{"i":0,"found":true,"value":"44px"},{"i":1,"found":true,"value":"rgb(55, 93, 251)"},{"i":2,"found":true,"value":"Сторінка 2"},{"i":3,"found":false,"value":""}]' >"$T/bad.json"
out="$(bash "$DC" $K --measure "$T/good.json")"; rc=$?
check "all within the rules → RESULT: PASS" "$(tail -1 <<<"$out") rc=$rc" "RESULT: PASS rc=0"
grep -q '^кнопка «Go» · 991 · default · background-color --main-base #375dfb · #375dfb · PASS$' <<<"$out" && ok "a token name resolves through design-tokens.sh map" || bad "token row: $(grep background <<<"$out")"
grep -q '^спінер · 991 · loading · 16px · — · SKIPPED' <<<"$out" && ok "an undriven state is SKIPPED, not counted" || bad "loading row: $(grep спінер <<<"$out")"
out="$(bash "$DC" $K --measure "$T/bad.json")"; rc=$?
check "4px off, wrong text, missing element → FAIL (3)" "$(tail -1 <<<"$out") rc=$rc" "RESULT: FAIL (3) rc=1"
grep -q '^кнопка «Go» · 991 · default · height 40px · 44px · FAIL$' <<<"$out" && ok "the row line: елемент · брейкпоінт · стан · очікувано · є · FAIL" || bad "height row: $(grep height <<<"$out")"
out="$(bash "$DC" $K --measure "$T/good.json" --bp 767)"; check "--bp narrows to one breakpoint" "$(grep -c ' · PASS$' <<<"$out")" "1"

# 3b ── no serve
o="$(bash "$DC" $K | tail -1)"; [[ "$o" == "RESULT: SKIPPED ("* ]] && ok "no serve / no playwright-cli → SKIPPED ($o)" || bad "no serve: $o"

# 4 ── evalfn
fn="$(node "$S/lib/design-check.ts" evalfn "$T/rows.json" 991 default)"
[[ "$fn" == "() => JSON.stringify("* && "$fn" == *'"i":0'* && "$fn" == *'"i":1'* && "$fn" != *'"i":3'* ]] && ok "evalfn: the default rows of 991 only" || bad "evalfn: $fn"
v="$(node -e 'const fn=eval(process.argv[1]); global.document={querySelector:()=>null}; console.log(fn())' "$fn")"
check "evalfn: a missing element → found false" "$(jq -c '.[0]' <<<"$v")" '{"i":0,"found":false,"value":""}'

# 5 ── the contact sheet
mkdir -p "$T/shots"
python3 -I -c '
import sys
from PIL import Image
for n in ("991-default","991-hover","767-default"): Image.new("RGB",(800,600),"#cde").save(f"{sys.argv[1]}/{n}.png")' "$T/shots"
o="$(bash "$DC" $K --sheet --shots "$T/shots" | tail -1)"; check "--sheet composes sheet.png" "$o" "SHEET: $W/screens/sheet.png"
[ -s "$W/screens/sheet.png" ] && [ -f "$W/screens/sheet.pending" ] && ok "sheet.png + sheet.pending written" || bad "no sheet.png / pending"
check "--sheet-wait without an answer" "$(bash "$DC" $K --sheet-wait 1)" "WAITING: no answer yet"
bash "$DC" $K --sheet-answer "Правки: кнопка вища" >/dev/null
check "--sheet-wait returns the answer" "$(bash "$DC" $K --sheet-wait 1)" "ANSWER: Правки: кнопка вища"
[ ! -f "$W/screens/sheet.pending" ] && ok "the answer clears sheet.pending" || bad "sheet.pending left"

echo "design-check-selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
