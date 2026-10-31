#!/usr/bin/env bash
# tests/epoch-selftest.sh — ~10 s, temp dirs only, no ng, no live worktree: lib/epoch.sh (os-rebuild step 4.1–4.5)
# on a throwaway git repo, with a stand-in fe-check (EPOCH_FE_CHECK) that judges a criterion by its files:
#   src/ac<n>.ts says `done` → AC<n> PASS; says `half` → FAIL with 1 red scenario; else FAIL with 2; a file
#   src/break<n> → AC<n> FAIL. AC9 has no unit rows (🟤).
#   1. base: wip(epoch 0), head0, /.epoch/ excluded (the worktree stays clean with trees inside)
#   2. tree: under the tree cap (NEEDS-DECISION (res-cap) over it), reused when present
#   3. patch + verify: gain = red rows turned PASS; a criterion green on the base turned red = gain 0 + regress
#   4. merge: edge on a shared file, the best colour in, the other deferred with the file; wip(epoch 1)
#   5. confirm: the merged base judged on the worktree's own ac-runs.md
#   6. rebase: the deferred tree onto the new base, conflict markers named
#   7. status: merged, zero-gain streaks · squash: the wip commits back into the working tree, files intact
# Run after touching lib/epoch.sh, lib/heavy.sh's tree cap or fe-check.sh --tree.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_RUNTIME_DIR="$T/run" ISTL_MIN_FREE_GB=0 ISTL_MAX_TREES=5; mkdir -p "$XDG_RUNTIME_DIR"
K=ISTL-1; WSX="$T/ws"; mkdir -p "$WSX/.claude/scripts" "$WSX/.claude/work/$K" "$WSX/.worktrees/$K/src"
cp -r "$S/lib" "$WSX/.claude/scripts/lib"
E="$WSX/.claude/scripts/lib/epoch.sh"; WT="$WSX/.worktrees/$K"; WORK="$WSX/.claude/work/$K"
cat >"$T/fe.sh" <<EOF
#!/usr/bin/env bash
. "$WSX/.claude/scripts/lib/ws.sh"
KEY=\$1; shift; TR=""; [ "\$1" = --tree ] && { TR=\$2; shift 2; }
W="$WSX/.worktrees/\$KEY\${TR:+/.epoch/\$TR}"; R="$WORK/ac-runs.md"; [ -z "\$TR" ] || R="$WORK/.epoch/\$TR.ac-runs.md"
case "\$1" in
  ac) n=\$2
      [ "\$n" = 9 ] && { echo "🟤 ac 9 — no unit scenario under AC9 in the spec map (verify proves it)"; echo "RESULT: PASS"; exit 0; }
      c=\$(cat "\$W/src/ac\$n.ts" 2>/dev/null)
      if [ "\$c" = done ] && [ ! -e "\$W/src/break\$n" ]; then v=PASS; note=""
      elif [ "\$c" = half ]; then v=FAIL; note=" · 1 red: src/ac\$n.spec.ts · scenarios: A"
      else v=FAIL; note=" · 1 red: src/ac\$n.spec.ts · scenarios: A|B"; fi
      echo "AC\$n unit: \$v \$(date -Iseconds) · tree \$(tree_id "\$W") · 1 spec file(s) · src/ac\$n.spec.ts\$note" >>"\$R"
      echo "RESULT: \$v" ;;
  *) echo "RESULT: PASS" ;;
esac
EOF
export EPOCH_FE_CHECK="bash $T/fe.sh" EPOCH_AC_SPECS="true"
git -C "$WT" init -q -b main; git -C "$WT" config user.email t@t; git -C "$WT" config user.name t
echo '{}' >"$WT/angular.json"; printf 'a\nb\nc\n' >"$WT/src/shared.ts"; git -C "$WT" add -A; git -C "$WT" commit -qm init
H0="$(git -C "$WT" rev-parse HEAD)"
echo red-spec >"$WT/src/ac1.spec.ts"   # Red's uncommitted work rides into epoch 0
last() { "$@" 2>&1 | tail -1; }
js() { sed 's/^READY: //' <<<"$1" | jq -r "$2"; }

# 1 ── base
o="$(last bash "$E" $K begin --acs "AC1 2 3")"; check "begin opens the round, commits nothing" "$(js "$o" .resumed) $(git -C "$WT" rev-parse HEAD)" "false $H0"
grep -q '^started: .* · acs 1 2 3$' "$WORK/epochs.md" && ok "begin records the criteria" || bad "started line: $(grep started "$WORK/epochs.md")"
o="$(last bash "$E" $K base)"; check "base → READY epoch 0" "$(js "$o" .epoch)" "0"
check "base records head0" "$(js "$o" .head0)" "$H0"
check "epoch 0 is a wip commit" "$(git -C "$WT" log -1 --format=%s)" "wip(epoch 0)"
check "Red's spec is in the base" "$(git -C "$WT" show HEAD:src/ac1.spec.ts)" "red-spec"
o="$(last bash "$E" $K base)"; check "a second base resumes" "$(js "$o" .resumed)" "true"

# 2 ── trees
o="$(last bash "$E" $K tree AC1)"; check "tree AC1 made" "$(js "$o" .reused)" "false"
[ -f "$WT/.epoch/AC1/angular.json" ] && ok "the tree is a checkout of the base" || bad "no checkout at .epoch/AC1"
check "the worktree stays clean with a tree inside" "$(git -C "$WT" status --porcelain | wc -l)" "0"
o="$(ISTL_MAX_TREES=1 last bash "$E" $K tree AC2)"; [[ "$o" == "NEEDS-DECISION (res-cap)"* ]] && ok "over the tree cap → res-cap" || bad "tree cap: $o"
o="$(last bash "$E" $K tree 1)"; check "tree reused" "$(js "$o" .reused)" "true"
bash "$E" $K tree AC2 >/dev/null; bash "$E" $K tree AC3 >/dev/null
echo done >"$WT/.epoch/AC1/src/ac1.ts"
echo done >"$WT/.epoch/AC2/src/ac2.ts"; printf 'a\nB2\nc\n' >"$WT/.epoch/AC2/src/shared.ts"
echo done >"$WT/.epoch/AC3/src/ac3.ts"; printf 'a\nB3\nc\n' >"$WT/.epoch/AC3/src/shared.ts"

# 3 ── patch + verify
o="$(last bash "$E" $K patch AC2)"; check "patch lists the tree's files (untracked included)" "$(js "$o" '.files|join(",")')" "src/ac2.ts,src/shared.ts"
for n in 1 2 3; do bash "$E" $K patch $n >/dev/null; done
o="$(last bash "$E" $K verify AC1)"; check "verify AC1: 2 red rows turned PASS" "$(js "$o" '"\(.gain) \(.pass) \(.before) \(.after)"')" "2 true 2 0"
bash "$E" $K verify AC2 >/dev/null; bash "$E" $K verify AC3 >/dev/null
check "verify leaves the verification tree at the base" "$(git -C "$WT/.epoch/verify" status --porcelain | wc -l)" "0"
grep -q '^verify AC3 epoch 0: gain 2' "$WORK/epochs.md" && ok "verify is logged in epochs.md" || bad "no verify line"

# 4 ── merge
o="$(last bash "$E" $K merge 1 2 3)"
check "merge: the best colour (AC1+AC2) goes in" "$(js "$o" '.merged|join(",")')" "1,2"
check "merge: AC3 deferred on the shared file" "$(js "$o" '.deferred.AC3')" "conflict: src/shared.ts with AC2"
check "merge commits wip(epoch 1)" "$(git -C "$WT" log -1 --format=%s)" "wip(epoch 1)"
check "the base has AC2's shared.ts" "$(sed -n 2p "$WT/src/shared.ts")" "B2"

# 5 ── confirm
o="$(last bash "$E" $K confirm)"; check "confirm: the merged base is green" "$(js "$o" '.undone|length')" "0"
grep -q '^AC1 unit: PASS' "$WORK/ac-runs.md" && ok "confirm writes the worktree's ac-runs.md" || bad "no AC1 PASS in ac-runs.md"

# 6 ── rebase + a regression
bash "$E" $K drop AC1 >/dev/null; bash "$E" $K drop AC2 >/dev/null
[ ! -d "$WT/.epoch/AC1" ] && ok "drop removes the tree" || bad "drop left .epoch/AC1"
o="$(last bash "$E" $K rebase AC3)"; check "rebase AC3: conflict on shared.ts" "$(js "$o" '"\(.clean) \(.conflicts|join(","))"')" "false src/shared.ts"
printf 'a\nB2\nB3\nc\n' >"$WT/.epoch/AC3/src/shared.ts"; touch "$WT/.epoch/AC3/src/break1"
bash "$E" $K patch AC3 >/dev/null
o="$(last bash "$E" $K verify AC3)"; check "a patch turning AC1 red: gain 0, regress AC1" "$(js "$o" '"\(.gain) \(.regress|join(","))"')" "0 AC1"
o="$(last bash "$E" $K merge 3)"; check "merge refuses a regressing patch" "$(js "$o" '.merged|length')" "0"
o="$(last bash "$E" $K status)"; check "status: zero-gain streak of AC3 = 1" "$(js "$o" .zero.AC3)" "1"
rm -f "$WT/.epoch/AC3/src/break1"; bash "$E" $K patch AC3 >/dev/null
o="$(last bash "$E" $K verify AC3)"; check "fixed patch: gain 2" "$(js "$o" .gain)" "2"
o="$(last bash "$E" $K merge 3)"; check "AC3 merged in epoch 2" "$(js "$o" '"\(.epoch) \(.merged|join(","))"')" "2 3"
bash "$E" $K confirm >/dev/null

# 7 ── status + squash
o="$(last bash "$E" $K status)"; check "status: all merged" "$(js "$o" .merged)" "AC1 AC2 AC3"
check "status: streak reset by a gain" "$(js "$o" .zero.AC3)" "0"
o="$(last bash "$E" $K squash)"; check "squash" "$(js "$o" .squashed)" "true"
check "squash: HEAD back at head0" "$(git -C "$WT" rev-parse HEAD)" "$H0"
check "squash: the files stay (uncommitted)" "$(cat "$WT/src/ac3.ts") $(sed -n 3p "$WT/src/shared.ts")" "done B3"
[ ! -d "$WT/.epoch" ] && ok "squash drops every tree" || bad ".epoch left after squash"
o="$(last bash "$E" $K status)"; check "a squashed round is not live" "$(js "$o" .live)" "false"
o="$(last bash "$E" $K tree AC1)"; [[ "$o" == ERROR:* ]] && ok "no tree without a live round" || bad "tree after squash: $o"

# 8 ── spec-tamper prove-new --after-green's per-test judge (lib/red-scenarios.py added)
printf "it('a', () => {})\n" >"$T/frozen.ts"; printf "it('a', () => {})\nit('should b', () => {})\nit('c', () => {})\n" >"$T/now.ts"
check "after-green: a gained test green on main is named" "$(python3 -I "$S/lib/red-scenarios.py" added "$T/frozen.ts" "$T/now.ts" "Scenario: X should b")" "c"
check "after-green: no gained test → NONE-ADDED" "$(python3 -I "$S/lib/red-scenarios.py" added "$T/frozen.ts" "$T/frozen.ts" "")" "NONE-ADDED"
# 9 ── fe-check --tree refuses a missing tree; ac-specs reads AC_SPECS_HEADLINE_ONLY
o="$(bash "$S/check/fe-check.sh" ISTL-999999 --tree AC1 gate 2>&1 | tail -1)"; [[ "$o" == ERROR:* ]] && ok "fe-check --tree without a tree → ERROR" || bad "fe-check --tree: $o"
grep -q "AC_SPECS_HEADLINE_ONLY === '1'" "$S/lib/ac-specs.ts" && grep -q 'export AC_SPECS_HEADLINE_ONLY=1' "$S/check/fe-check.sh" && ok "ac judges ★ rows only while epochs are live" || bad "headline-only wiring missing"

echo "epoch-selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
