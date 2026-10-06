#!/usr/bin/env bash
# fe-check.sh — tsc · lint · unit specs for ONE ticket worktree, bounded so the call always RETURNS.
#
# WHY: agents ran these checks by hand and hung. `tsc` ×2 + `flock … ng test` easily passes the Bash
# tool's 120 s default, the harness moves the call to the background, and the agent then polls it with
# `until ! pgrep -f "ng test"; do sleep 5; done` — a pattern that matches the poller's OWN command line,
# so it spins until the 10-min ceiling (seen: ISTL-7698 600 s + 590 s, ISTL-7683, ISTL-7746) and leaves
# "1 shell still running" behind. Here every step runs in the foreground under `timeout` (which kills the
# whole process group — vitest workers included), inside one deadline below the tool's 600 s ceiling,
# and the script prints a verdict instead of leaving something to poll.
#
# Usage:  fe-check.sh <KEY> [tsc] [lint] [fix] [test [<spec.ts>…]]      (no step = tsc lint test)
#   tsc         tsc --noEmit on tsconfig.app.json and tsconfig.spec.json (whichever exist)
#   lint        eslint + prettier --check on the ticket's changed *.ts/*.html/*.scss (vs origin/main,
#               working tree and untracked included) — never on an empty list (that sweeps the repo)
#   fix         eslint --fix + prettier --write on the same list, then lint
#   test        ng test --no-watch on the given specs; none given = the affected specs (changed spec
#               files + the sibling spec of each changed .ts / .html file). Serialized on the ticket's
#               <KEY>-ng-test lock, the same one parallel spec-authors use.
# Env: FE_CHECK_BUDGET (default 540 s) — the whole call's deadline; each step gets what is left.
# Logs: ${XDG_RUNTIME_DIR:-/tmp}/istl-check/<KEY>/<step>.log (full output; the report shows the tail).
# Last line: RESULT: PASS · RESULT: FAIL (<steps>) · RESULT: TIMEOUT (<step>) · ERROR: <why>
# Exit: 0 pass · 1 fail · 124 timeout · 2 usage / no worktree.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/ws.sh"

KEY=${1:-}
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "ERROR: usage: fe-check.sh <KEY> [tsc] [lint] [fix] [test [<spec.ts>…]]"; exit 2; }
shift
WT="$(ws_root)/.worktrees/$KEY"
[ -f "$WT/angular.json" ] || { echo "ERROR: no worktree with angular.json at $WT"; exit 2; }

STEPS=() SPECS=()
while [ $# -gt 0 ]; do
  case "$1" in
    tsc|lint|fix|test) STEPS+=("$1") ;;
    *.spec.ts) SPECS+=("${1#"$WT"/}") ;;
    *) echo "ERROR: unknown argument: $1"; exit 2 ;;
  esac
  shift
done
[ ${#STEPS[@]} -gt 0 ] || STEPS=(tsc lint test)
[ ${#SPECS[@]} -eq 0 ] || [[ " ${STEPS[*]} " == *" test "* ]] || STEPS+=(test)

LOGS="${XDG_RUNTIME_DIR:-/tmp}/istl-check/$KEY"; mkdir -p "$LOGS"
DEADLINE=$(( SECONDS + ${FE_CHECK_BUDGET:-540} ))
BIN="$WT/node_modules/.bin"
# No prompt may ever wait on stdin: CI=1 + analytics off + </dev/null on every step.
export CI=1 NG_CLI_ANALYTICS=false FORCE_COLOR=0 NO_COLOR=1

FAILED=() TIMED_OUT=""

left() { echo $(( DEADLINE - SECONDS )); }

# run <step> <cmd…> — bounded, foreground, output to the step's log; 0 ok · 1 fail · 124 timeout
run() {
  local step=$1 log="$LOGS/$1.log" t rc; shift
  t=$(left)
  if [ "$t" -le 5 ]; then TIMED_OUT=$step; echo "🔴 $step — no time left in the ${FE_CHECK_BUDGET:-540}s budget"; return 124; fi
  ( cd "$WT" && timeout -k 10 "$t" "$@" ) </dev/null >>"$log" 2>&1; rc=$?
  if [ $rc -eq 124 ] || [ $rc -eq 137 ]; then TIMED_OUT=$step; return 124; fi
  return $rc
}

changed_files() {
  { git -C "$WT" diff --name-only origin/main...HEAD 2>/dev/null
    git -C "$WT" diff --name-only HEAD 2>/dev/null
    git -C "$WT" ls-files --others --exclude-standard; } \
    | grep -E '\.(ts|html|scss)$' | sort -u | while IFS= read -r f; do [ -f "$WT/$f" ] && echo "$f"; done
}

tail_log() { grep -vE '^\s*$' "$LOGS/$1.log" | tail -n "${2:-15}" | sed 's/^/    /'; }

step_tsc() {
  local cfg ok=0 n=0
  : >"$LOGS/tsc.log"
  for cfg in tsconfig.app.json tsconfig.spec.json; do
    [ -f "$WT/$cfg" ] || continue
    n=$((n + 1)); echo "== $cfg" >>"$LOGS/tsc.log"
    run tsc "$BIN/tsc" -p "$cfg" --noEmit || { ok=$?; [ $ok -eq 124 ] && break; }
  done
  [ $n -gt 0 ] || { echo "🟤 tsc — no tsconfig.app.json / tsconfig.spec.json"; return 0; }
  case $ok in
    0)   echo "🟢 tsc — clean ($n config)";;
    124) echo "🔴 tsc — TIMEOUT"; tail_log tsc 8;;
    *)   echo "🔴 tsc — $(grep -c 'error TS' "$LOGS/tsc.log") error(s)"; grep 'error TS' "$LOGS/tsc.log" | head -15 | sed 's/^/    /';;
  esac
  return $ok
}

step_lint() { # $1 = fix|check
  local files=() lintable=() rc=0
  mapfile -t files < <(changed_files)
  if [ ${#files[@]} -eq 0 ]; then echo "🟤 lint — no changed .ts/.html/.scss files"; return 0; fi
  for f in "${files[@]}"; do [[ "$f" == *.scss ]] || lintable+=("$f"); done
  : >"$LOGS/lint.log"
  if [ "$1" = fix ]; then
    [ ${#lintable[@]} -eq 0 ] || run lint "$BIN/eslint" --fix "${lintable[@]}"
    [ -n "$TIMED_OUT" ] || run lint "$BIN/prettier" --write "${files[@]}"
    [ -z "$TIMED_OUT" ] || { echo "🔴 lint — TIMEOUT during --fix"; return 124; }
    : >"$LOGS/lint.log"
  fi
  if [ ${#lintable[@]} -gt 0 ]; then run lint "$BIN/eslint" "${lintable[@]}" || rc=$?; fi
  if [ $rc -ne 124 ]; then run lint "$BIN/prettier" --check "${files[@]}" || { local p=$?; [ $rc -eq 0 ] && rc=$p; }; fi
  case $rc in
    0)   echo "🟢 lint — eslint + prettier clean on ${#files[@]} file(s)$([ "$1" = fix ] && echo ', after --fix')";;
    124) echo "🔴 lint — TIMEOUT"; tail_log lint 8;;
    *)   echo "🔴 lint — residue on ${#files[@]} file(s)"; tail_log lint 20;;
  esac
  return $rc
}

affected_specs() {
  local f s
  changed_files | grep -E '\.(ts|html)$' | while IFS= read -r f; do
    case "$f" in
      *.spec.ts) echo "$f" ;;
      *.d.ts) ;;
      *) s="${f%.*}.spec.ts"; [ -f "$WT/$s" ] && echo "$s" ;;
    esac
  done | sort -u
}

step_test() {
  local specs=("${SPECS[@]}") inc=() lock rc t
  [ ${#specs[@]} -gt 0 ] || mapfile -t specs < <(affected_specs)
  if [ ${#specs[@]} -eq 0 ]; then echo "🟤 test — no affected specs"; return 0; fi
  for s in "${specs[@]}"; do inc+=("--include=$s"); done
  lock="$(lock_path "$KEY-ng-test")"
  t=$(left)
  : >"$LOGS/test.log"
  # flock -w keeps the wait for a parallel run inside the same deadline
  # a lock-wait timeout is silent exit 1 by default — -E 75 makes it distinguishable from a red run
  run test flock -w "$t" -E 75 "$lock" "$BIN/ng" test --no-watch "${inc[@]}"; rc=$?
  if [ $rc -eq 75 ]; then rc=124; TIMED_OUT=test; echo "flock: no lock within ${t}s ($lock)" >>"$LOGS/test.log"; fi
  local summary
  summary="$(grep -E '^\s*(Test Files|Tests)\s' "$LOGS/test.log" | sed -E 's/\s+/ /g; s/^ //' | sed ':a;N;$!ba;s/\n/ · /g')"
  case $rc in
    0)   echo "🟢 test — ${summary:-passed} (${#specs[@]} spec file(s))";;
    124) echo "🔴 test — TIMEOUT (lock wait or run over budget)"; tail_log test 10;;
    *)   echo "🔴 test — ${summary:-failed} (${#specs[@]} spec file(s))"
         { grep -E '^\s*FAIL |AssertionError|^\s*Error:' "$LOGS/test.log" | head -20; } | sed 's/^/    /'
         [ -n "$summary" ] || tail_log test 20;;
  esac
  return $rc
}

echo "fe-check $KEY · ${STEPS[*]} · budget ${FE_CHECK_BUDGET:-540}s · logs $LOGS"
for step in "${STEPS[@]}"; do
  [ -z "$TIMED_OUT" ] || { echo "🟤 $step — skipped after the $TIMED_OUT timeout"; continue; }
  case "$step" in
    tsc)  step_tsc ;;
    lint) step_lint check ;;
    fix)  step_lint fix ;;
    test) step_test ;;
  esac
  rc=$?
  [ $rc -eq 0 ] || [ $rc -eq 124 ] || FAILED+=("$step")
done

if [ -n "$TIMED_OUT" ]; then echo "RESULT: TIMEOUT ($TIMED_OUT) after $SECONDS s — report it, do not poll or re-run it in the background"; exit 124; fi
if [ ${#FAILED[@]} -gt 0 ]; then echo "RESULT: FAIL (${FAILED[*]}) in $SECONDS s"; exit 1; fi
echo "RESULT: PASS in $SECONDS s"
