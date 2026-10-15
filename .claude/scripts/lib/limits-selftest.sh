#!/usr/bin/env bash
# lib/limits-selftest.sh — ~10 s, temp dirs only, no worktree, no ng: the checks-ladder / resource-limit
# pieces added 2026-10-15. Run it after touching lib/heavy.sh, res-guard.sh, fe-check.sh's ac parsing,
# e2e-affected.py's `planned` mode or lib/stylelint-diff.py.
#   1. fe-check `ac_path`: a `?` marker is stripped, a plain path is NOT (the `${p#?}` bug: `src/…` → `rc/…`)
#   2. heavy lock: serial, nested (ISTL_HEAVY_HELD), wait timeout 75, command timeout 124, fd not inherited
#   3. res_check: caps from env → READY / NEEDS-DECISION, never kills
#   4. e2e-affected.py planned: section missing → 4; spec path, backticked path with spaces, test id, ticket key ignored
#   5. stylelint-diff.py: only warnings on ADDED lines survive; an untracked file counts whole
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_RUNTIME_DIR="$T/run"; mkdir -p "$XDG_RUNTIME_DIR"

# 1 ── ac_path
eval "$(grep -E '^ac_path\(\)' "$S/fe-check.sh")"
check "ac_path keeps a plain path" "$(ac_path src/app/a.spec.ts)" "src/app/a.spec.ts"
check "ac_path strips the ? marker" "$(ac_path '?src/app/a.spec.ts')" "src/app/a.spec.ts"
grep -qE 'p="\$\{p#\?\}"; others' "$S/fe-check.sh" && bad "fe-check still strips the first char of every other criterion's path" || ok "no unconditional \${p#?} on other criteria's paths"

# 2 ── heavy lock
. "$HERE/ws.sh"; . "$HERE/heavy.sh"
out="$(bash "$S/res-guard.sh" heavy a -- bash -c 'echo held=$ISTL_HEAVY_HELD')"; check "heavy runs the command with ISTL_HEAVY_HELD=1" "$out" "held=1"
out="$(bash "$S/res-guard.sh" heavy outer -- bash -c ". $HERE/ws.sh; . $HERE/heavy.sh; heavy_enter inner 1 && echo nested")"; check "nested heavy_enter is a no-op, not a deadlock" "$out" "nested"
bash "$S/res-guard.sh" heavy hold -- sleep 2 >/dev/null & sleep 0.4
RES_GUARD_WAIT=1 bash "$S/res-guard.sh" heavy late -- true >/dev/null 2>&1; check "a second job waits, then gives up with 75" "$?" "75"
wait
bash "$S/res-guard.sh" heavy slow --timeout 1 -- sleep 4 >/dev/null 2>&1; check "the command timeout is 124" "$?" "124"
bash "$S/res-guard.sh" heavy daemon -- bash -c 'ls -l /proc/$$/fd | grep -c heavy.lock' >"$T/fd" 2>&1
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
python3 -I "$S/e2e-affected.py" planned "$T/p0.md" "$E" --paths >/dev/null 2>&1; check "no section → exit 4" "$?" "4"
printf '### e2e to check\n- `tests/UI/Guest Buy/guest.spec.ts` — smoke\n- UI-HOME-02 — its id\n- ISTL-7689 is a ticket\n### Risks\n- UI-NOPE-9\n' >"$T/p1.md"
out="$(python3 -I "$S/e2e-affected.py" planned "$T/p1.md" "$E" --paths 2>/dev/null | paste -sd'|' -)"
check "planned: backticked path with spaces + an id, nothing past the section" "$out" "tests/UI/Guest Buy/guest.spec.ts|tests/UI/Home/home.spec.ts"

# 5 ── stylelint-diff
G="$T/fe"; mkdir -p "$G"; git -C "$G" init -q; printf '.a { width: 1rem; }\n' >"$G/a.scss"; git -C "$G" add -A
git -C "$G" -c user.email=t@t -c user.name=t commit -qm base; git -C "$G" update-ref refs/remotes/origin/main HEAD
printf '.a { width: 1rem; }\n.b { width: 2rem; }\n' >"$G/a.scss"; printf '.c { width: 3em; }\n' >"$G/new.scss"
printf '[{"source":"%s/a.scss","warnings":[{"line":1,"rule":"unit-disallowed-list","text":"old"},{"line":2,"rule":"unit-disallowed-list","text":"new"}]},{"source":"%s/new.scss","warnings":[{"line":1,"rule":"unit-disallowed-list","text":"untracked"}]}]' "$G" "$G" >"$T/sl.json"
out="$(python3 -I "$HERE/stylelint-diff.py" "$G" "$T/sl.json")"
check "stylelint-diff keeps added + untracked lines only" "$(printf '%s\n' "$out" | tail -1)" "KEPT 2 of 3"

echo "limits selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
