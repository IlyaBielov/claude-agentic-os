#!/usr/bin/env bash
# tests/limits-selftest.sh — ~10 s, temp dirs only, no worktree, no ng: the checks-ladder / resource-limit
# pieces added 2026-10-15. Run it after touching lib/heavy.sh, res-guard.sh, fe-check.sh's ac parsing,
# or e2e-affected.py's `planned` mode.
#   1. fe-check `ac_path`: a `?` marker is stripped, a plain path is NOT (the `${p#?}` bug: `src/…` → `rc/…`)
#   2. heavy lock: serial, nested (ISTL_HEAVY_HELD), wait timeout 75, command timeout 124, fd not inherited
#   3. res_check: caps from env → READY / NEEDS-DECISION, never kills
#   4. e2e-affected.py planned: section missing → 4; spec path, backticked path with spaces, test id, ticket key ignored
#   5. e2e-affected.py changed_files: a path with a space stays one name (git -z)
#   6. fe-check (step 3.1): the heavy-lock wait outside the budget, NEEDS-DECISION (lock), tsc ∥ lint ∥ suite,
#      flaky-specs.txt excluded, an all-cached gate writes no check.md round
#   7. the test-account lock (step 3.2): e2e.sh account take/give, BUSY after --wait, pid-bound and expiring leases
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_RUNTIME_DIR="$T/run"; mkdir -p "$XDG_RUNTIME_DIR"

# 1 ── ac_path
eval "$(grep -E '^ac_path\(\)' "$S/check/fe-check.sh")"
check "ac_path keeps a plain path" "$(ac_path src/app/a.spec.ts)" "src/app/a.spec.ts"
check "ac_path strips the ? marker" "$(ac_path '?src/app/a.spec.ts')" "src/app/a.spec.ts"
grep -qE 'p="\$\{p#\?\}"; others' "$S/check/fe-check.sh" && bad "fe-check still strips the first char of every other criterion's path" || ok "no unconditional \${p#?} on other criteria's paths"

# 2 ── heavy lock
. "$HERE/../lib/ws.sh"; . "$HERE/../lib/heavy.sh"
out="$(bash "$S/env/res-guard.sh" heavy a -- bash -c 'echo held=$ISTL_HEAVY_HELD')"; check "heavy runs the command with ISTL_HEAVY_HELD=1" "$out" "held=1"
out="$(bash "$S/env/res-guard.sh" heavy outer -- bash -c ". $HERE/../lib/ws.sh; . $HERE/../lib/heavy.sh; heavy_enter inner 1 && echo nested")"; check "nested heavy_enter is a no-op, not a deadlock" "$out" "nested"
bash "$S/env/res-guard.sh" heavy hold -- sleep 2 >/dev/null & sleep 0.4
RES_GUARD_WAIT=1 bash "$S/env/res-guard.sh" heavy late -- true >/dev/null 2>&1; check "a second job waits, then gives up with 75" "$?" "75"
wait
bash "$S/env/res-guard.sh" heavy slow --timeout 1 -- sleep 4 >/dev/null 2>&1; check "the command timeout is 124" "$?" "124"
bash "$S/env/res-guard.sh" heavy daemon -- bash -c 'ls -l /proc/$$/fd | grep -c heavy.lock' >"$T/fd" 2>&1
check "the command does not inherit the lock fd" "$(cat "$T/fd")" "0"

# 3 ── res_check (no live runners in a temp XDG: the counts are the real ones, the caps come from env)
ISTL_MIN_FREE_GB=0 res_check warm >/dev/null; check "under the caps → READY (0)" "$?" "0"
ISTL_MIN_FREE_GB=100000 res_check warm >"$T/rc" 2>&1; check "too little RAM → NEEDS-DECISION (3)" "$?" "3"
tail -1 "$T/rc" | grep -q '^NEEDS-DECISION (res-cap): ' && ok "the verdict line is NEEDS-DECISION (res-cap)" || bad "verdict line: $(tail -1 "$T/rc")"
RES_GUARD_FORCE=1 ISTL_MIN_FREE_GB=100000 res_check warm >/dev/null; check "RES_GUARD_FORCE=1 → READY" "$?" "0"

# 4 ── planned
E="$T/e2e"; mkdir -p "$E/tests/UI/Guest Buy" "$E/tests/UI/Home"
printf "test('UI-GUEST-BUY-01 buys', () => {})\n" >"$E/tests/UI/Guest Buy/guest.spec.ts"
printf "test('UI-HOME-02 shows', () => {})\n" >"$E/tests/UI/Home/home.spec.ts"
git -C "$E" init -q && git -C "$E" add -A
printf '# Plan\n' >"$T/p0.md"
python3 -I "$S/e2e/e2e-affected.py" planned "$T/p0.md" "$E" --paths >/dev/null 2>&1; check "no section → exit 4" "$?" "4"
printf '### e2e to check\n- `tests/UI/Guest Buy/guest.spec.ts` — smoke\n- UI-HOME-02 — its id\n- ISTL-7689 is a ticket\n### Risks\n- UI-NOPE-9\n' >"$T/p1.md"
out="$(python3 -I "$S/e2e/e2e-affected.py" planned "$T/p1.md" "$E" --paths 2>/dev/null | paste -sd'|' -)"
check "planned: backticked path with spaces + an id, nothing past the section" "$out" "tests/UI/Guest Buy/guest.spec.ts|tests/UI/Home/home.spec.ts"
printf '### e2e to check: none\n### Risks\n- UI-HOME-02\n' >"$T/p2.md"
out="$(python3 -I "$S/e2e/e2e-affected.py" planned "$T/p2.md" "$E" --paths 2>/dev/null | paste -sd'|' -)"; rc=$?
check 'planned: "### e2e to check: none" (colon form) → an empty list, exit 0' "$rc:$out" "0:"
printf '### e2e to check: `tests/UI/Home/home.spec.ts`\n' >"$T/p3.md"
out="$(python3 -I "$S/e2e/e2e-affected.py" planned "$T/p3.md" "$E" --paths 2>/dev/null | paste -sd'|' -)"
check "planned: a spec named on the heading line counts" "$out" "tests/UI/Home/home.spec.ts"

# 5 ── changed_files keeps a path with a space whole (L-097): «LeadFeed page/…» split into two names before
git -C "$E" -c user.email=t@t -c user.name=t commit -qm base && git -C "$E" update-ref refs/remotes/origin/main HEAD
printf "test('UI-GUEST-BUY-02 more', () => {})\n" >>"$E/tests/UI/Guest Buy/guest.spec.ts"
mkdir -p "$E/tests/A B" && printf "test('UI-AB-01 x', () => {})\n" >"$E/tests/A B/x.spec.ts"
out="$(python3 -I - "$S/e2e/e2e-affected.py" "$E" <<'PY' | paste -sd'|' -
import importlib.util, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("ea", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
print("\n".join(m.changed_files(Path(sys.argv[2]))))
PY
)"
check "changed_files: modified + untracked paths with spaces stay whole" "$out" "tests/A B/x.spec.ts|tests/UI/Guest Buy/guest.spec.ts"

# 6 ── fe-check under the heavy lock (step 3.1), on a throwaway workspace: a copy of scripts/ + a fake worktree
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
# (в) tsc ∥ lint ∥ suite, reported in order; (д) flaky excluded; (г) an all-cached gate on the same tree adds no round
printf 'src/app/flaky.spec.ts   # ISTL-1 2026-10-31\n# a comment\n' >"$W/.claude/flaky-specs.txt"
: >"$T/ng-args"
bash "$FC" ISTL-1 gate >"$T/fc3" 2>&1; rc=$?
check "gate on the stub tree → PASS" "$rc" "0"
check "the three are reported in order, then build" "$(grep -oE '^🟢 (tsc|suite|build)|^🟤 lint' "$T/fc3" | paste -sd' ')" "🟢 tsc 🟤 lint 🟢 suite 🟢 build"
grep -q '^🟤 flaky skipped: 1 (src/app/flaky.spec.ts)' "$T/fc3" && ok "flaky skipped: 1 printed" || bad "no flaky line: $(grep -i flaky "$T/fc3")"
grep -q -- '--exclude=src/app/flaky.spec.ts' "$T/ng-args" && ok "suite runs with --exclude=<flaky>" || bad "ng args: $(cat "$T/ng-args")"
bash "$FC" ISTL-1 gate >"$T/fc4" 2>&1
check "check.md after a fresh gate + an all-cached gate: one round" "$(grep -c '^## round ' "$W/.claude/work/ISTL-1/check.md")" "1"
grep -q 'no new round' "$T/fc4" && ok "the all-cached gate says it wrote no round" || bad "cached gate output: $(tail -3 "$T/fc4" | paste -sd'|')"

# 7 ── the test-account lock (step 3.2): two KEYs on one account run one after the other; an e2e lease dies with its pid
E2="$S/e2e/e2e.sh"
check "take a free account" "$(bash "$E2" account take a@t.io --key ISTL-1 | cut -c1-6)" "TAKEN:"
bash "$E2" account take a@t.io --key ISTL-2 --wait 2 >"$T/ac1" 2>&1; rc=$?
check "another KEY on the same account → BUSY after --wait (75)" "$rc:$(tail -1 "$T/ac1" | cut -c1-5)" "75:BUSY:"
grep -q '^WAITING: account a@t.io — ISTL-1' "$T/ac1" && ok "WAITING: account names the holder" || bad "no WAITING line: $(cat "$T/ac1")"
check "a KEY that does not hold it releases nothing" "$(bash "$E2" account give a@t.io --key ISTL-2 | cut -c1-9)" "NOT-HELD:"
( sleep 2; bash "$E2" account give a@t.io --key ISTL-1 >/dev/null ) &
bash "$E2" account take a@t.io --key ISTL-2 --wait 15 >"$T/ac2" 2>&1; rc=$?; wait
check "the second KEY gets it once the first gives it" "$rc:$(tail -1 "$T/ac2" | cut -c1-6)" "0:TAKEN:"
sleep 0 & dead=$!; wait "$dead"
account_take b@t.io "e2e ISTL-3" 1 "$dead" >/dev/null
account_holder b@t.io >/dev/null && bad "an e2e lease outlived its pid" || ok "an e2e lease whose pid is gone is free"
ACCOUNT_LEASE=0 account_holder a@t.io >/dev/null && bad "a driver lease past ACCOUNT_LEASE still held" || ok "a driver lease expires after ACCOUNT_LEASE"

echo "limits selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
