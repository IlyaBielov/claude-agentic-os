#!/usr/bin/env bash
# tests/fix-list-selftest.sh — ~1 s, temp dirs only: check/fix-list.sh + lib/fix_list.py, the one writer of
# work/<KEY>/fix-list.md. Run it after touching either.
#   1. tagged items (fe-check · / TC<n> · код — / R<n> · код —, a `  - ` continuation) are written as one round
#   2. an untagged line and a `· дані` item are refused, nothing written
#   3. the cap: a 3rd round `from review` since the plan is refused; `--person` passes it; `--from check` never counts;
#      a 2nd round where every case of the 1st fails again is refused (`cap — not falling`), fewer passes
#   4. `plan` closes an open round and restarts the count; `close` closes, a 2nd close is refused; `open` prints it
#   5. fix-list.sh itself (on a copied workspace — never a live work dir): usage, a removed mode refused
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_RUNTIME_DIR="$T/run"; mkdir -p "$XDG_RUNTIME_DIR"
W="$T/work"; mkdir -p "$W"; F="$W/fix-list.md"
FL() { python3 -I "$S/lib/fix_list.py" "$@"; }
rounds() { grep -c '^## round ' "$F" 2>/dev/null || echo 0; }

# 1 ── tagged items
out="$(printf '%s\n' '- fe-check · tsc: TS2322 — src/app/a.ts:12' \
  '- TC3 · код — вимкнув перемикач, Save → у PATCH нема `phone` (очікувалось: phone = +1…)' \
  '  - знімок: screens/r1/tc3.png' \
  '- R1 · код — `src/app/b.ts:40` — null при пустому списку — відтворення: [] — fix: guard' \
  | FL round "$W" --from review)"; rc=$?
check "tagged items → WROTE round 1, 3 items" "$rc:$(tail -1 <<<"$out")" "0:WROTE: fix-list.md round 1 — from review · 3 item(s)"
grep -q '^  - знімок' "$F" && ok "a continuation line stays under its item" || bad "continuation lost: $(cat "$F")"
check "open prints the open round" "$(FL open "$W" | head -1 | grep -c "^## round 1 — from review · 20")" "1"

# 2 ── refused lines
cp "$F" "$T/before"
out="$(printf '%s\n' 'the button is a bit off' | FL round "$W" --from review)"; rc=$?
check "an untagged line → REFUSED (2)" "$rc:$(tail -1 <<<"$out" | cut -c1-8)" "2:REFUSED:"
out="$(printf '%s\n' '- TC2 · дані — у профілі нема US-номера' | FL round "$W" --from review)"; rc=$?
check "a · дані item → REFUSED (2)" "$rc:$(tail -1 <<<"$out" | cut -c1-8)" "2:REFUSED:"
grep -q 'only a code defect' <<<"$out" && ok "the refusal says only a code defect is an item" || bad "refusal text: $out"
out="$(printf '' | FL round "$W" --from review)"; rc=$?
check "no items → REFUSED (2)" "$rc:$(tail -1 <<<"$out" | cut -c1-8)" "2:REFUSED:"
cmp -s "$F" "$T/before" && ok "a refused round writes nothing" || bad "fix-list.md changed on a refusal"

# 3 ── the cap
printf '%s\n' '- R2 · код — `src/app/c.ts:1` — x — відтворення: y — fix: z' | FL round "$W" --from review >/dev/null
check "round 2 from review → written, round 1 superseded" "$(rounds):$(grep -c '^closed: superseded' "$F")" "2:1"
out="$(printf '%s\n' '- R3 · код — `src/app/c.ts:2` — x — відтворення: y — fix: z' | FL round "$W" --from review)"; rc=$?
check "a 3rd round from review → REFUSED (cap)" "$rc:$(tail -1 <<<"$out" | cut -c1-12)" "2:REFUSED: cap"
check "the refused 3rd round wrote nothing" "$(rounds)" "2"
out="$(printf '%s\n' '- fe-check · suite: red — src/app/x.spec.ts:3' | FL round "$W" --from check)"; rc=$?
check "--from check is not capped" "$rc" "0"
out="$(printf '%s\n' '- R3 · код — `src/app/c.ts:2` — x — відтворення: y — fix: z' | FL round "$W" --from review --person)"; rc=$?
check "--person passes the cap" "$rc:$(tail -1 <<<"$out" | grep -o '· person$')" "0:· person"

# 3b ── the second round only while it falls (step 20)
W2="$T/work2"; mkdir -p "$W2"
printf '%s\n' '- TC1 · код — a → b (очікувалось: c)' '- TC2 · код — a → b (очікувалось: c)' | FL round "$W2" --from review >/dev/null
out="$(printf '%s\n' '- TC1 · код — a → b2 (очікувалось: c)' '- TC2 · код — a → b2 (очікувалось: c)' | FL round "$W2" --from review)"; rc=$?
check "the same cases fail again → REFUSED cap (not falling)" "$rc:$(tail -1 <<<"$out" | grep -o '^REFUSED: cap — not falling: TC1, TC2')" "2:REFUSED: cap — not falling: TC1, TC2"
out="$(printf '%s\n' '- TC2 · код — a → b2 (очікувалось: c)' '- R1 · код — `a.ts:1` — x — відтворення: y — fix: z' | FL round "$W2" --from review)"; rc=$?
check "fewer of the same cases → round 2 written" "$rc" "0"
W3="$T/work3"; mkdir -p "$W3"
printf '%s\n' '- TC1 · код — a → b (очікувалось: c)' | FL round "$W3" --from review >/dev/null
out="$(printf '%s\n' '- TC1 · код — a → b (очікувалось: c)' | FL round "$W3" --from review --person)"; rc=$?
check "--person passes «not falling»" "$rc" "0"

# 4 ── plan resets, close
out="$(FL plan "$W")"; rc=$?
check "plan → WROTE" "$rc:$(cut -c1-6 <<<"$out")" "0:WROTE:"
grep -q '^closed: superseded by a new plan' "$F" && ok "plan closes the open round" || bad "open round left open by plan"
check "nothing open after plan" "$(FL open "$W")" ""
printf '%s\n' '- R4 · код — `a.ts:1` — x — відтворення: y — fix: z' | FL round "$W" --from review >/dev/null; r1=$?
printf '%s\n' '- R5 · код — `a.ts:2` — x — відтворення: y — fix: z' | FL round "$W" --from review >/dev/null; r2=$?
check "after plan two review rounds fit again" "$r1:$r2" "0:0"
out="$(FL close "$W" "PASS r3")"; rc=$?
check "close → WROTE" "$rc:$(tail -1 <<<"$out")" "0:WROTE: fix-list.md — round closed (PASS r3)"
check "close writes its closed: line" "$(tail -1 "$F" | cut -c1-15)" "closed: PASS r3"
out="$(FL close "$W" again)"; rc=$?
check "a 2nd close → REFUSED" "$rc:$(cut -c1-8 <<<"$out")" "2:REFUSED:"

# 5 ── fix-list.sh on a copied workspace (ws_root = the copy's root)
WS="$T/ws"; mkdir -p "$WS/.claude/work/ISTL-1"; cp -r "$S" "$WS/.claude/scripts"
FS="$WS/.claude/scripts/check/fix-list.sh"
out="$(printf '%s\n' '- fe-check · lint: x — src/a.ts:1' | bash "$FS" ISTL-1 round --from check)"; rc=$?
check "fix-list.sh round on the copy → WROTE" "$rc:$(tail -1 <<<"$out" | cut -c1-6)" "0:WROTE:"
[ -f "$WS/.claude/work/ISTL-1/fix-list.md" ] && ok "written into the copy's work dir" || bad "no fix-list.md in the copy"
out="$(bash "$FS" ISTL-1 micro 2>&1)"; rc=$?
check "a removed mode (micro) → usage ERROR (2)" "$rc:$(tail -1 <<<"$out" | cut -c1-6)" "2:ERROR:"
out="$(bash "$FS" ISTL-2 open 2>&1)"; rc=$?
check "no work dir → ERROR (2)" "$rc:$(tail -1 <<<"$out" | cut -c1-6)" "2:ERROR:"

echo "fix-list selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
