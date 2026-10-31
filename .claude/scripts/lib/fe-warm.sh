#!/usr/bin/env bash
# lib/fe-warm.sh <WT> <LOGS> <PIDFILE> — the detached warm unit-test runner behind `fe-check.sh <KEY> warm`
# (the why and the reader's contract are in fe-check.sh's header and in lib/fe-warm.py).
#
# Runs ONE `ng test --watch` with the JSON reporter inside the worktree, stamps every line of its output
# with a millisecond epoch into <LOGS>/warm.log, and folds each report it announces (`JSON report written`)
# into <LOGS>/warm-state.json through fe-warm.py — in order, so no report is ever skipped. NG_TEST_LOG=1
# makes the Angular executor say what it did after each rebuild (`Executing test run (kind: Full|
# Incremental)`, `Re-running N test specifications.`, `No test specifications to rerun.`); the reader
# needs those lines to know when the watcher has caught up with the latest edit.
#
# fe-check.sh starts this with setsid, so this shell is the session leader: its pid is the pidfile and
# `kill -- -<pid>` takes ng, esbuild and the vitest workers with it (never `pkill -f 'ng test'`: a pattern
# that names the watcher also matches the shell that runs the pkill).
# `--prime`: after the first full run, touch one spec file the watcher knows. The first rebuild after a
# start is always a FULL one (~35 s, measured 2026-10-13, whatever changed — even a bare mtime touch);
# paying it here, while nobody waits, gives the first real edit the 3 s incremental path. Not used on a
# restart from inside `fe-check.sh … test` (a reader is waiting there; the prime would hold its verdict).
# Idle stop: every `test` / `ac` / `warm` call touches <LOGS>/warm.used; a runner nobody asked for in
# FE_WARM_IDLE seconds (default 1800) stops itself — ~5 GB a runner, and one left from a finished phase
# stayed up for days (2026-10-15). The next `test` starts a fresh one (~50 s) if res-guard's caps allow.
set -uo pipefail
WT=$1 LOGS=$2 PIDFILE=$3; shift 3
PRIME=0; [ "${1:-}" = --prime ] && PRIME=1
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$WT" || exit 1
mkdir -p "$LOGS"
echo $$ >"$PIDFILE"
export CI=1 NG_CLI_ANALYTICS=false FORCE_COLOR=0 NO_COLOR=1 NG_TEST_LOG=1 LC_ALL=C
rm -f "$LOGS/warm.json"
LOG="$LOGS/warm.log"
stamp() { local t=${EPOCHREALTIME//[.,]/}; printf '%s %s\n' "${t:0:13}" "$1" >>"$LOG"; }
# The log lives on tmpfs (XDG_RUNTIME_DIR) and every rebuild adds its ~300-line chunk table, so a runner
# that lives for days would eat RAM: past 8 MB the file is cut back to its last MB (the reader only ever
# needs the last cycles — lib/fe-warm.py reads the tail). Per-line appends make the cut safe mid-stream.
rotate() { [ "$(stat -c %s "$LOG" 2>/dev/null || echo 0)" -gt "${FE_WARM_LOG_MAX:-$((8 * 1024 * 1024))}" ] || return 0
  tail -c $((1024 * 1024)) "$LOG" > "$LOG.cut" 2>/dev/null && mv -f "$LOG.cut" "$LOG"; stamp "fe-warm: log rotated"; }
stamp "fe-warm: starting ng test --watch in $WT (pid $$, prime $PRIME)"
# a group kill (fe-check.sh cold, worktree-stop.sh) ends the pipeline first, then this trap: the pidfile
# must not outlive the runner, and the log must say the exit was an order, not a crash
trap '[ -z "${WD:-}" ] || kill "$WD" 2>/dev/null; rm -f "$PIDFILE"; stamp "fe-warm: ng test exited (stopped)"; exit 0' TERM INT HUP
touch "$LOGS/warm.used"
IDLE="${FE_WARM_IDLE:-1800}"
# the watchdog: a TERM to this session leader's group is exactly what `fe-check.sh cold` sends
( while sleep "${FE_WARM_IDLE_TICK:-60}"; do
    kill -0 $$ 2>/dev/null || exit 0
    u="$(stat -c %Y "$LOGS/warm.used" 2>/dev/null || echo 0)"
    if [ $(( $(date +%s) - u )) -ge "$IDLE" ]; then
      stamp "fe-warm: idle ${IDLE}s with no test request — stopping"
      kill -TERM -- "-$$" 2>/dev/null || kill -TERM $$ 2>/dev/null; exit 0
    fi
  done ) &
WD=$!
kind=incremental n=0
NG="${FE_WARM_NG:-node_modules/.bin/ng}"   # FE_WARM_NG: a stand-in for the self-test (tests/fe-warm-selftest.py)
# nice 10: a cold ng test, the serve and the agent's own work win the CPU over a background rerun
nice -n 10 "$NG" test --watch --reporters=json --output-file="$LOGS/warm.json" </dev/null 2>&1 \
| while IFS= read -r l; do
    stamp "$l"; n=$((n + 1)); [ $((n % 500)) -ne 0 ] || rotate
    case "$l" in
      *'Full build results received'*) kind=full ;;
      *'Incremental build results received'*) kind=incremental ;;
      *'JSON report written to'*)
        full=(); [ "$kind" = full ] && full=(--full)
        out="$(python3 -I "$HERE/fe-warm.py" merge "$LOGS/warm.json" "$LOGS/warm-state.json" "${full[@]}" 2>&1)"; mrc=$?
        [ $mrc -eq 0 ] && stamp "${out##*$'\n'}" || stamp "fe-warm: merge failed (rc $mrc): ${out##*$'\n'}"
        if [ "$kind" = full ] && [ "$PRIME" = 1 ]; then
          PRIME=0
          target="$(python3 -I "$HERE/fe-warm.py" first "$LOGS/warm-state.json" 2>/dev/null)"
          if [ -n "$target" ] && [ -f "$target" ]; then touch "$target"; stamp "fe-warm: primed — touched $target for the full first rebuild"; fi
        fi ;;
    esac
  done
stamp "fe-warm: ng test exited"
kill "$WD" 2>/dev/null
rm -f "$PIDFILE"
