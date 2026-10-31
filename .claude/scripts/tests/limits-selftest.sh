#!/usr/bin/env bash
# tests/limits-selftest.sh — ~10 s, temp dirs only, no worktree, no ng: the checks-ladder / resource-limit
# pieces added 2026-10-15. Run it after touching lib/heavy.sh, res-guard.sh, fe-check.sh's ac parsing,
# or e2e-affected.py's `planned` mode.
#   1. fe-check `ac_path`: a `?` marker is stripped, a plain path is NOT (the `${p#?}` bug: `src/…` → `rc/…`)
#   2. heavy lock: serial, nested (ISTL_HEAVY_HELD), wait timeout 75, command timeout 124, fd not inherited
#   3. res_check: caps from env → READY / NEEDS-DECISION, never kills
#   4. e2e-affected.py planned: section missing → 4; spec path, backticked path with spaces, test id, ticket key ignored
#   5. e2e-affected.py changed_files: a path with a space stays one name (git -z)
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

echo "limits selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
