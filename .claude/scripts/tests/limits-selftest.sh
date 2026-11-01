#!/usr/bin/env bash
# tests/limits-selftest.sh — ~10 s, temp dirs only, no worktree, no ng: the checks-ladder / resource-limit
# pieces added 2026-10-15. Run it after touching lib/heavy.sh, res-guard.sh or fe-check.sh.
#   1. heavy lock: serial, nested (ISTL_HEAVY_HELD), wait timeout 75, command timeout 124, fd not inherited
#   2. res_check: caps from env → READY / NEEDS-DECISION, never kills
#   3. fe-check: the heavy-lock wait outside the budget, NEEDS-DECISION (lock), tsc ∥ lint ∥ suite, no
#      flaky-specs.txt → nothing excluded, flaky-specs.txt excluded, an all-cached gate writes no check.md round,
#      a removed step (`ac <n>`) is refused
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_RUNTIME_DIR="$T/run"; mkdir -p "$XDG_RUNTIME_DIR"

# 1 ── heavy lock
. "$HERE/../lib/ws.sh"; . "$HERE/../lib/heavy.sh"
out="$(bash "$S/env/res-guard.sh" heavy a -- bash -c 'echo held=$ISTL_HEAVY_HELD')"; check "heavy runs the command with ISTL_HEAVY_HELD=1" "$out" "held=1"
out="$(bash "$S/env/res-guard.sh" heavy outer -- bash -c ". $HERE/../lib/ws.sh; . $HERE/../lib/heavy.sh; heavy_enter inner 1 && echo nested")"; check "nested heavy_enter is a no-op, not a deadlock" "$out" "nested"
bash "$S/env/res-guard.sh" heavy hold -- sleep 2 >/dev/null & sleep 0.4
RES_GUARD_WAIT=1 bash "$S/env/res-guard.sh" heavy late -- true >/dev/null 2>&1; check "a second job waits, then gives up with 75" "$?" "75"
wait
bash "$S/env/res-guard.sh" heavy slow --timeout 1 -- sleep 4 >/dev/null 2>&1; check "the command timeout is 124" "$?" "124"
bash "$S/env/res-guard.sh" heavy daemon -- bash -c 'ls -l /proc/$$/fd | grep -c heavy.lock' >"$T/fd" 2>&1
check "the command does not inherit the lock fd" "$(cat "$T/fd")" "0"

# 2 ── res_check (no live runners in a temp XDG: the counts are the real ones, the caps come from env)
ISTL_MIN_FREE_GB=0 res_check warm >/dev/null; check "under the caps → READY (0)" "$?" "0"
ISTL_MIN_FREE_GB=100000 res_check warm >"$T/rc" 2>&1; check "too little RAM → NEEDS-DECISION (3)" "$?" "3"
tail -1 "$T/rc" | grep -q '^NEEDS-DECISION (res-cap): ' && ok "the verdict line is NEEDS-DECISION (res-cap)" || bad "verdict line: $(tail -1 "$T/rc")"
RES_GUARD_FORCE=1 ISTL_MIN_FREE_GB=100000 res_check warm >/dev/null; check "RES_GUARD_FORCE=1 → READY" "$?" "0"

# 3 ── fe-check under the heavy lock, on a throwaway workspace: a copy of scripts/ + a fake worktree
#      whose tsc / eslint / prettier / ng are stubs. Scaled from «lock taken 70 s, budget 60 s» to 10 s / 8 s.
W="$T/ws"; mkdir -p "$W/.claude/work/ISTL-1" "$W/.worktrees/ISTL-1/node_modules/.bin"
cp -r "$S" "$W/.claude/scripts"
WT="$W/.worktrees/ISTL-1"; B="$WT/node_modules/.bin"
printf '{"projects":{"app":{"architect":{"build":{"configurations":{"dev":{}}}}}}}\n' >"$WT/angular.json"
printf '{}\n' >"$WT/tsconfig.app.json"
for b in tsc eslint prettier; do printf '#!/usr/bin/env bash\nexit 0\n' >"$B/$b"; done
printf '#!/usr/bin/env bash\necho "$*" >>"%s/ng-args"\nsleep 1\necho "Application bundle generation complete. [0.1 seconds]"\necho " Test Files  1 passed (1)"\nexit 0\n' "$T" >"$B/ng"
chmod +x "$B"/*
printf 'node_modules/\ndist/\n' >"$WT/.gitignore"; printf '{}\n' >"$WT/package-lock.json"; printf '{}\n' >"$WT/node_modules/.package-lock.json"
# the deps mark fe-check expects (lib/deps-store.sh), computed by the real lib against the copy's worktree
( ws_root() { printf '%s\n' "$W"; }; . "$S/lib/deps-store.sh"; printf '%s' "$(_deps_want "$WT")" >"$WT/node_modules/.istl-deps" )
git -C "$WT" init -q && git -C "$WT" add -A && git -C "$WT" -c user.email=t@t -c user.name=t commit -qm base
git -C "$WT" update-ref refs/remotes/origin/main HEAD && git -C "$WT" update-ref refs/remotes/origin/dev HEAD
FC="$W/.claude/scripts/check/fe-check.sh"
bash "$S/env/res-guard.sh" heavy hold -- sleep 10 >/dev/null & sleep 0.5
ISTL_HEAVY_TICK=1 ISTL_HEAVY_WAIT=2 bash "$FC" ISTL-1 build >"$T/fc1" 2>&1; rc=$?
check "lock never free within ISTL_HEAVY_WAIT → exit 3" "$rc" "3"
tail -1 "$T/fc1" | grep -q '^NEEDS-DECISION (lock: hold · pid' && ok "verdict NEEDS-DECISION (lock: <holder>)" || bad "verdict: $(tail -1 "$T/fc1")"
grep -q 'heavy lock: held' "$T/fc1" && ok "res-guard status printed before the verdict" || bad "no res-guard status in the output"
ISTL_HEAVY_TICK=1 FE_CHECK_BUDGET=7 bash "$FC" ISTL-1 build >"$T/fc2" 2>&1; rc=$?
wait
check "lock taken longer than the budget, then free → PASS (the wait is not in the budget)" "$rc:$(tail -1 "$T/fc2" | cut -c1-12)" "0:RESULT: PASS"
[ "$(grep -c '^WAITING: heavy lock — hold · pid' "$T/fc2")" -ge 3 ] && ok "WAITING printed once per tick while waiting" || bad "WAITING lines: $(grep -c WAITING "$T/fc2")"
# no flaky-specs.txt (it is optional): the suite runs with nothing left out
rm -f "$W/.claude/flaky-specs.txt"; : >"$T/ng-args"
bash "$FC" ISTL-1 suite >"$T/fc0" 2>&1; rc=$?
check "suite with no flaky-specs.txt → PASS" "$rc:$(tail -1 "$T/fc0" | cut -c1-12)" "0:RESULT: PASS"
grep -q -- '--exclude' "$T/ng-args" && bad "suite excluded something with no flaky-specs.txt: $(cat "$T/ng-args")" || ok "no --exclude without flaky-specs.txt"
bash "$FC" ISTL-1 ac 1 >"$T/fcx" 2>&1; rc=$?
check "the removed ac step is refused as usage (exit 2)" "$rc:$(tail -1 "$T/fcx" | cut -c1-30)" "2:ERROR: unknown argument: ac"
# tsc ∥ lint ∥ suite, reported in order; flaky excluded; an all-cached gate on the same tree adds no round
printf 'src/app/flaky.spec.ts   # ISTL-1 2026-10-31\n# a comment\n' >"$W/.claude/flaky-specs.txt"
: >"$T/ng-args"
FE_CHECK_NO_CACHE=1 bash "$FC" ISTL-1 gate >"$T/fc3" 2>&1; rc=$?
check "gate on the stub tree → PASS" "$rc" "0"
check "the three are reported in order, then build" "$(grep -oE '^🟢 (tsc|suite|build)|^🟤 lint' "$T/fc3" | paste -sd' ')" "🟢 tsc 🟤 lint 🟢 suite 🟢 build"
grep -q '^🟤 flaky skipped: 1 (src/app/flaky.spec.ts)' "$T/fc3" && ok "flaky skipped: 1 printed" || bad "no flaky line: $(grep -i flaky "$T/fc3")"
grep -q -- '--exclude=src/app/flaky.spec.ts' "$T/ng-args" && ok "suite runs with --exclude=<flaky>" || bad "ng args: $(cat "$T/ng-args")"
bash "$FC" ISTL-1 gate >"$T/fc4" 2>&1
check "check.md after a fresh gate + an all-cached gate: one round" "$(grep -c '^## round ' "$W/.claude/work/ISTL-1/check.md")" "1"
grep -q 'no new round' "$T/fc4" && ok "the all-cached gate says it wrote no round" || bad "cached gate output: $(tail -3 "$T/fc4" | paste -sd'|')"

echo "limits selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
