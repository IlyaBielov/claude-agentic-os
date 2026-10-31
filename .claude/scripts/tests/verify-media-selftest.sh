#!/usr/bin/env bash
# tests/verify-media-selftest.sh — ~2 s, temp dirs only: `ac-ledger.sh record` keeps a verify row's `shot:` / `clip:`
# lines only when they name a file of THIS round's screens/r<N>/ (rules/flow-verify-media.md), and the reader
# (lib/criteria.ts) shows exactly what was kept. Run after touching lib/verify-round.ts or the media rules.
#   kept:    a relative path · an absolute path under the work dir (cut to relative) · a take shared by two rows
#   dropped: a missing file · an earlier round's file · a `../` escape · a clip that is not a .webm
#   hints:   a hand row with no clip (🔵) · none for a PASS (e2e: …) row or a check row
#   re-record: same verdict keeps the shots and adds the clip · FAILED drops the PASS media
#   evidence (PLAN_BUDGET on): a FAILED verify·manual row that is not the ★ → the round still PASS, the row stays
#     visible in verify.md and ac-status marks it EVIDENCE; unset → the same row makes the round FAIL (the old way)
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
D="$T/ws/.claude/work/TEST-1"; WT="$T/wt"; TREE=1111111111111111111111111111111111111111
L() { NODE_NO_WARNINGS=1 node "$HERE/../lib/ac-ledger.ts" "$D" "$WT" "$TREE" "$@"; }
has()  { grep -qF -- "$2" <<<"$1" && ok "$3" || bad "$3 — «$2» not in: $1"; }
hasnt() { grep -qF -- "$2" <<<"$1" && bad "$3 — «$2» found" || ok "$3"; }
round() { sed -n '/^## round 2/,$p' "$D/verify.md"; }

mkdir -p "$D/screens/r1" "$D/screens/r2" "$WT"
git -C "$WT" init -q && echo x > "$WT/a.txt" && git -C "$WT" add -A \
  && git -C "$WT" -c user.email=t@t -c user.name=t commit -qm i
cat > "$D/scenarios.md" <<'EOF'
## Spec map

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Search · Typing keeps the panel open | AC1 | ★ verify·manual | `/leads` | panel stays | `src/a.ts` |
| Search · Phone layout | AC2 | ★ verify·manual | `/leads` 375x667 | panel fits | `src/a.ts` |
| Search · Build is green | AC3 | ★ check | `npm run build` | exit 0 | `src/a.ts` |
EOF
printf '### Acceptance criteria\n1. Typing keeps the panel open\n2. The phone layout works\n3. The build is green\n' > "$D/ticket.md"
cat > "$D/verify.md" <<'EOF'
## round 1 · 2026-10-01T00:00:00.000Z · tree 0000000000000000000000000000000000000000
### Acceptance criteria
- [x] Search · Typing keeps the panel open — PASS: old
  shot: screens/r1/row1-1.png — старий знімок
### Verdict: PASS
EOF
for f in r1/row1-1.png r2/row1-1.png r2/row2-1.png; do printf 'png' > "$D/screens/$f"; done
printf 'webm' > "$D/screens/r2/row1.webm"
printf 'Search · Typing keeps the panel open\nSearch · Phone layout\nSearch · Build is green\n' > "$T/drive.txt"
out="$(L open --drive "$T/drive.txt" 2>&1)"; has "$out" 'OPENED: round 2' 'open a round to record into'

out="$(L record 2>&1 <<EOF
- [x] Search · Typing keeps the panel open — PASS: typed four letters, the panel stayed
  shot: $D/screens/r2/row1-1.png — абсолютний шлях
  shot: screens/r2/missing.png — файлу нема
  shot: screens/r1/row1-1.png — знімок минулого раунду
  shot: screens/r2/../r1/row1-1.png — обхід через ..
  clip: screens/r2/row1-1.png — не відео
  clip: screens/r2/row1.webm — набір → панель лишилась
- [x] Search · Phone layout — PASS: fits 375 wide
  shot: screens/r2/row2-1.png — телефон
EOF
)"
has "$out" 'RECORDED: 2 row(s)' 'a batch with bad media lines is still recorded (media is not proof)'
r="$(round)"
has "$r" '  shot: screens/r2/row1-1.png — абсолютний шлях' 'an absolute path under the work dir is kept, cut to relative'
has "$r" '  clip: screens/r2/row1.webm — набір → панель лишилась' 'a clip of this round is kept'
hasnt "$r" 'missing.png' 'a missing file is dropped'
hasnt "$r" 'screens/r1/' "an earlier round's file is dropped (a ../ escape too)"
hasnt "$r" 'не відео' 'a clip that is not a .webm is dropped'
has "$out" '🟠 «Search · Typing keeps the panel open»: shot screens/r2/missing.png — no such file' 'each drop is named'
has "$out" '🔵 «Search · Phone layout»: no clip' 'a hand row with no clip gets a hint'
hasnt "$out" '🔵 «Search · Typing keeps the panel open»' 'no hint for a row that has its clip'

out="$(L record 2>&1 <<'EOF'
- [x] Search · Phone layout — PASS: fits 375 wide
  clip: screens/r2/row1.webm — спільний дубль
EOF
)"
r="$(round)"
has "$(grep -A3 'Phone layout — PASS' <<<"$r")" 'shot: screens/r2/row2-1.png — телефон' 're-record with the same verdict keeps the shots'
has "$(grep -A3 'Phone layout — PASS' <<<"$r")" 'clip: screens/r2/row1.webm — спільний дубль' '…and adds the clip (a take two rows share)'
has "$(grep -A2 'Phone layout — PASS' <<<"$r" | tail -1)" 'clip:' '…after the kept shots: shots first, then the video'

out="$(L record 2>&1 <<'EOF'
- [x] Search · Build is green — PASS: built
  by hand: no serve in this test
EOF
)"
hasnt "$out" '🔵' 'no clip hint for a check row'

media="$(NODE_NO_WARNINGS=1 node "$HERE/../lib/ac-status.ts" "$D" --json | python3 -I -c '
import json, sys
for a in json.load(sys.stdin)["items"]:
    for s in a["scenarios"]:
        print(a["n"], ",".join(m["path"] for m in (s.get("shots") or []) + (s.get("clips") or [])))')"
has "$media" '1 screens/r2/row1-1.png,screens/r2/row1.webm' 'the reader shows AC1 only what round 2 kept'
has "$media" '2 screens/r2/row2-1.png,screens/r2/row1.webm' 'the reader shows the shared take under AC2'

out="$(L record 2>&1 <<'EOF'
- [ ] Search · Phone layout — FAILED: the panel overflows at 375
EOF
)"
r="$(round)"
hasnt "$(grep -A3 'Phone layout — FAILED' <<<"$r")" 'shot:' "a FAILED re-check drops the PASS pictures"

# ── EVIDENCE: a hand read under PLAN_BUDGET is never the round's FAIL ─────────────────────────────────────
evidence_round() {   # $1 = PLAN_BUDGET value ('' = unset) → prints the close output; verify.md left in $D
  rm -f "$D/verify.md"
  cat > "$D/scenarios.md" <<'EOF2'
## Spec map

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Search · Build is green | AC1 · P1 | ★ check | `npm run build` | exit 0 | `src/a.ts` |
| Search · Panel spacing | AC1 · P3 | verify·manual | `/leads` | 16px gap | `src/a.ts` |
EOF2
  printf '### Acceptance criteria\n1. The build is green\n' > "$D/ticket.md"
  printf 'Search · Build is green\nSearch · Panel spacing\n' > "$T/drive2.txt"
  L open --drive "$T/drive2.txt" >/dev/null 2>&1
  L record >/dev/null 2>&1 <<'EOF2'
- [x] Search · Build is green — PASS: built
  by hand: no serve in this test
- [ ] Search · Panel spacing — FAILED: the gap is 12px
EOF2
  if [ -n "$1" ]; then PLAN_BUDGET="$1" L close 2>&1; else (unset PLAN_BUDGET; L close 2>&1); fi
}
out="$(evidence_round warn)"
has "$out" 'CLOSED: round 1 — PASS' 'PLAN_BUDGET=warn: a FAILED hand read (not the ★) leaves the round PASS'
has "$out" '🔵 EVIDENCE «Search · Panel spacing»' '…and is named as EVIDENCE at close'
has "$(cat "$D/verify.md")" 'Search · Panel spacing — FAILED: the gap is 12px' '…and stays visible in verify.md'
has "$(cat "$D/verify.md")" '1 EVIDENCE FAILED' '…and is counted on the verdict line'
st="$(PLAN_BUDGET=warn NODE_NO_WARNINGS=1 node "$HERE/../lib/ac-status.ts" "$D" 2>&1)"
has "$st" '◇ EVIDENCE 1' 'ac-status shows the hand read under its own EVIDENCE mark'
out="$(evidence_round '')"
has "$out" 'CLOSED: round 1 — FAIL' 'PLAN_BUDGET unset: the same FAILED hand read makes the round FAIL (old behavior)'

echo "verify-media selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
