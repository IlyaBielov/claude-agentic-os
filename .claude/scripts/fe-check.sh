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
# Usage:  fe-check.sh <KEY> [tsc] [lint] [fix] [test [<spec.ts>…]] [suite]   (no step = tsc lint test)
#   tsc         tsc --noEmit on tsconfig.app.json and tsconfig.spec.json (whichever exist)
#   lint        eslint + prettier --check on the ticket's changed *.ts/*.html/*.scss (vs origin/main AND
#               vs origin/dev when that ref exists — CI lints the PR against dev; working tree and untracked
#               included) — never on an empty list (that sweeps the repo)
#   fix         eslint --fix + prettier --write on the same list, then lint
#   test        ng test --no-watch on the given specs; none given = the affected specs (changed spec
#               files + the sibling spec of each changed .ts / .html file). Serialized on the ticket's
#               <KEY>-ng-test lock, the same one parallel spec-authors use.
#   suite       the FULL unit suite (ng test --no-watch, ~1–2 min) — what CI runs. A spec far from the
#               diff can go red (ISTL-7787: found only at /dev-push, one more fix round), so /dev-implement
#               runs it once per round and /dev-push reads the cached result.
#
# Result cache: a step that PASSED on the same code is not run again. The key is the worktree's tree id
# (lib/ws.sh tree_id: tracked edits + untracked files) + origin/main + origin/dev + the step (+ its spec
# list), so any edit, a moved base, or other specs miss it. A passing `suite` also answers `test` on that
# tree; `fix` and `lint` answer each other. Only PASS is cached; FE_CHECK_NO_CACHE=1 bypasses it.
# Env: FE_CHECK_BUDGET (default 540 s) — the whole call's deadline; each step gets what is left.
# Logs: ${XDG_RUNTIME_DIR:-/tmp}/istl-check/<KEY>/<step>.log (full output; the report shows the tail).
# Last line: RESULT: PASS · RESULT: FAIL (<steps>) · RESULT: TIMEOUT (<step>) · ERROR: <why>
# Exit: 0 pass · 1 fail · 124 timeout · 2 usage / no worktree.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/ws.sh"

KEY=${1:-}
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "ERROR: usage: fe-check.sh <KEY> [tsc] [lint] [fix] [test [<spec.ts>…]] [suite]"; exit 2; }
shift
WT="$(ws_root)/.worktrees/$KEY"
[ -f "$WT/angular.json" ] || { echo "ERROR: no worktree with angular.json at $WT"; exit 2; }

STEPS=() SPECS=()
while [ $# -gt 0 ]; do
  case "$1" in
    tsc|lint|fix|test|suite) STEPS+=("$1") ;;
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

# changed_files [dev] — the ticket's files; `dev` adds what the branch differs by from origin/dev, which also
# holds main-only commits dev's merge-base lacks: fine to CHECK (CI lints the PR against dev), never to
# rewrite (`fix`) or to pick specs from — those stay on the ticket's own diff.
changed_files() {
  { git -C "$WT" diff --name-only origin/main...HEAD 2>/dev/null
    [ "${1:-}" = dev ] && git -C "$WT" rev-parse -q --verify origin/dev >/dev/null && git -C "$WT" diff --name-only origin/dev...HEAD 2>/dev/null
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
  local files=() lintable=() own=() ownlint=() rc=0
  mapfile -t files < <(changed_files dev)
  if [ ${#files[@]} -eq 0 ]; then echo "🟤 lint — no changed .ts/.html/.scss files"; return 0; fi
  for f in "${files[@]}"; do [[ "$f" == *.scss ]] || lintable+=("$f"); done
  : >"$LOGS/lint.log"
  if [ "$1" = fix ]; then
    mapfile -t own < <(changed_files)
    for f in "${own[@]}"; do [[ "$f" == *.scss ]] || ownlint+=("$f"); done
    [ ${#ownlint[@]} -eq 0 ] || run lint "$BIN/eslint" --fix "${ownlint[@]}"
    [ -n "$TIMED_OUT" ] || [ ${#own[@]} -eq 0 ] || run lint "$BIN/prettier" --write "${own[@]}"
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

# ng_test <step> <label> [--include=…] — the ticket's ng-test lock, bounded, summarized
ng_test() {
  local step=$1 label=$2 lock rc t summary; shift 2
  lock="$(lock_path "$KEY-ng-test")"
  t=$(left)
  : >"$LOGS/$step.log"
  # flock -w keeps the wait for a parallel run inside the same deadline
  # a lock-wait timeout is silent exit 1 by default — -E 75 makes it distinguishable from a red run
  run "$step" flock -w "$t" -E 75 "$lock" "$BIN/ng" test --no-watch "$@"; rc=$?
  if [ $rc -eq 75 ]; then rc=124; TIMED_OUT=$step; echo "flock: no lock within ${t}s ($lock)" >>"$LOGS/$step.log"; fi
  summary="$(grep -E '^\s*(Test Files|Tests)\s' "$LOGS/$step.log" | sed -E 's/\s+/ /g; s/^ //' | sed ':a;N;$!ba;s/\n/ · /g')"
  case $rc in
    0)   echo "🟢 $step — ${summary:-passed} ($label)";;
    124) echo "🔴 $step — TIMEOUT (lock wait or run over budget)"; tail_log "$step" 10;;
    *)   echo "🔴 $step — ${summary:-failed} ($label)"
         { grep -E '^\s*FAIL |AssertionError|^\s*Error:' "$LOGS/$step.log" | head -20; } | sed 's/^/    /'
         [ -n "$summary" ] || tail_log "$step" 20;;
  esac
  return $rc
}

step_test() {
  local s inc=()
  [ ${#TEST_SPECS[@]} -gt 0 ] || { echo "🟤 test — no affected specs"; return 0; }
  for s in "${TEST_SPECS[@]}"; do inc+=("--include=$s"); done
  ng_test test "${#TEST_SPECS[@]} spec file(s)" "${inc[@]}"
}

step_suite() { ng_test suite "full suite"; }

# ── result cache (see the header) ──────────────────────────────────────────
CACHE="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/fe-check/$KEY"
TREE=""
cache_key() { # <step> → the key of that step on the current tree
  local extra=""
  [ "$1" = test ] && extra="${TEST_SPECS[*]}"
  printf '%s\n' "$TREE" "$BASES" "$1" "$extra" | sha1sum | cut -c1-40
}
cache_hit() { # <step> → 0 when that step (or one that implies it) passed on this tree
  [ "${FE_CHECK_NO_CACHE:-0}" != 1 ] && [ -n "$TREE" ] || return 1
  local s
  for s in "$@"; do [ -f "$CACHE/$(cache_key "$s")" ] && return 0; done
  return 1
}
cache_put() { [ -n "$TREE" ] || return 0; mkdir -p "$CACHE"; local s; for s in "$@"; do echo "$TREE" >"$CACHE/$(cache_key "$s")"; done; }

TEST_SPECS=("${SPECS[@]}")
[ ${#TEST_SPECS[@]} -gt 0 ] || [[ " ${STEPS[*]} " != *" test "* ]] || mapfile -t TEST_SPECS < <(affected_specs)
[ ${#TEST_SPECS[@]} -eq 0 ] || mapfile -t TEST_SPECS < <(printf '%s\n' "${TEST_SPECS[@]}" | sort -u)
BASES="$(git -C "$WT" rev-parse -q --verify origin/main 2>/dev/null) $(git -C "$WT" rev-parse -q --verify origin/dev 2>/dev/null)"
TREE="$(tree_id "$WT" 2>/dev/null)" || TREE=""

echo "fe-check $KEY · ${STEPS[*]} · budget ${FE_CHECK_BUDGET:-540}s · tree ${TREE:0:9} · logs $LOGS"
for step in "${STEPS[@]}"; do
  [ -z "$TIMED_OUT" ] || { echo "🟤 $step — skipped after the $TIMED_OUT timeout"; continue; }
  case "$step" in
    tsc)   implied=(tsc) ;;
    lint|fix) implied=(lint fix) ;;
    test)  implied=(test suite) ;;
    suite) implied=(suite) ;;
  esac
  if cache_hit "${implied[@]}"; then echo "🟢 $step — cached: passed on this tree (${TREE:0:9})"; continue; fi
  case "$step" in
    tsc)   step_tsc ;;
    lint)  step_lint check ;;
    fix)   step_lint fix ;;
    test)  step_test ;;
    suite) step_suite ;;
  esac
  rc=$?
  # --fix may have rewritten files: what follows runs on (and is cached under) the new tree
  [ "$step" != fix ] || TREE="$(tree_id "$WT" 2>/dev/null)" || TREE=""
  if [ $rc -eq 0 ]; then
    case "$step" in lint|fix) cache_put lint fix ;; *) cache_put "$step" ;; esac
  elif [ $rc -ne 124 ]; then FAILED+=("$step"); fi
done

if [ -n "$TIMED_OUT" ]; then echo "RESULT: TIMEOUT ($TIMED_OUT) after $SECONDS s — report it, do not poll or re-run it in the background"; exit 124; fi
if [ ${#FAILED[@]} -gt 0 ]; then echo "RESULT: FAIL (${FAILED[*]}) in $SECONDS s"; exit 1; fi
echo "RESULT: PASS in $SECONDS s"
