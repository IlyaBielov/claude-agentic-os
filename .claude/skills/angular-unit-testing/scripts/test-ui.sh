#!/usr/bin/env bash
# test-ui.sh [start|stop] [--browser <name>] [--coverage]
# Run unit tests in a REAL browser with the interactive Vitest Browser UI and open it in
# your default browser. Watch mode — stays running and reruns on file changes.
#
# Prerequisites (see references/browser-mode.md + references/ui.md):
#   - the repo's angular.json `test` target uses @angular/build:unit-test (runner: vitest)
#   - devDeps: @vitest/browser + playwright (+ @vitest/coverage-v8 for --coverage)
#   - a running X/Wayland display for the visible browser window
#
# NOTE: the Angular builder ignores a hand-written vitest.config.ts, so `vitest --ui`
# (port 51204, /__vitest__/) does NOT apply. The browser-mode Browser UI (/__vitest_test__/)
# is the equivalent; its port is dynamic, so this script DISCOVERS it by probing.
set -euo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_lib.sh
. "$SDIR/_lib.sh"

ROOT="$(find_ng_root "$PWD")" || { echo "ERROR: no angular.json found upward from $PWD" >&2; exit 1; }
cd "$ROOT"
PIDFILE="$ROOT/.vitest-ui.pid"
# Default: HEADED executor — Playwright opens ONE real browser window ("Chrome for Testing")
# that shows the full interactive Vitest Browser UI (test tree, filters, run buttons, live
# render, dashboard). That single window IS what you see and control.
#   --open      also open the UI URL in YOUR default browser (adds a second window/tab).
#   --headless  run the executor headless (CI/no-UI; NOTE: no visible dashboard then).
CMD="start"; BROWSER="chromium"; COV=""; OPEN=""
while [ $# -gt 0 ]; do
  case "$1" in
    start|stop) CMD="$1"; shift ;;
    --open) OPEN=1; shift ;;
    --headless) BROWSER="chromiumHeadless"; shift ;;
    --browser) BROWSER="${2:?}"; shift 2 ;;
    --coverage) COV="--code-coverage"; shift ;;   # builder flag is --code-coverage (NOT --coverage); note: browser-mode coverage is empty — use coverage-gate.sh for real numbers
    *) echo "usage: test-ui.sh [start|stop] [--open] [--headless] [--browser <name>] [--coverage]" >&2; exit 2 ;;
  esac
done

stop_ui() {
  if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
    kill "$(cat "$PIDFILE")" 2>/dev/null || true
    echo "stopped Vitest UI runner (pid $(cat "$PIDFILE"))."
  else
    echo "no running Vitest UI runner recorded."
  fi
  rm -f "$PIDFILE"
}

[ "$CMD" = "stop" ] && { stop_ui; exit 0; }

# don't double-start
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "already running (pid $(cat "$PIDFILE")). Run 'test-ui.sh stop' first."; exit 0
fi

LOG="$ROOT/.vitest-ui.log"
MODE="headless executor — view/control via the UI in your browser"; case "$BROWSER" in *Headless) ;; *) MODE="headed executor window + UI";; esac
echo "→ ng test --browsers=$BROWSER --watch $COV   ($MODE; watch; log: $LOG)"
# setsid+nohup so it survives this script exiting; NO CI (CI forces headless).
env -u CI DISPLAY="${DISPLAY:-:0}" setsid nohup \
  npx ng test --browsers="$BROWSER" --watch $COV >"$LOG" 2>&1 &
NGPID=$!
echo "$NGPID" > "$PIDFILE"
echo "launched (pid $NGPID)."

# Wait for the first run to settle (dev server up + tests collected).
for _ in $(seq 1 60); do
  grep -qE 'Waiting for file changes|Test Files ' "$LOG" 2>/dev/null && break
  kill -0 "$NGPID" 2>/dev/null || { echo "runner exited early — see $LOG" >&2; exit 1; }
  sleep 2
done
echo "Runner up (pid $NGPID). $(grep -E 'Tests ' "$LOG" | tail -1)"
case "$BROWSER" in
  *Headless) echo "▲ HEADLESS executor — no visible UI; results are in $LOG only." ;;
  *) echo "▶ The interactive Vitest UI is the 'Chrome for Testing' window that just opened —"
     echo "  test tree, Fail/Pass/Skip filters, per-test & run-all buttons, live render, Dashboard." ;;
esac
# --open is BEST-EFFORT: the UI lives on the executor's own port inside the Chrome-for-Testing
# window; opening it in another browser can mismatch the session and render blank. Prefer the
# Chrome-for-Testing window.
if [ -n "$OPEN" ]; then
  for hp in $(ss -ltnp 2>/dev/null | grep -oE '127\.0\.0\.1:[0-9]+' | sort -u); do
    port="${hp##*:}"
    if [ "$(curl -s -m1 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/__vitest_test__/" 2>/dev/null)" = "200" ]; then
      ( xdg-open "http://localhost:$port/__vitest_test__/" >/dev/null 2>&1 & )
      echo "also tried http://localhost:$port/__vitest_test__/ in your browser (--open, best-effort)."; break
    fi
  done
fi
echo "Watch mode ON — edit a spec and save to rerun live.  Stop: bash $SDIR/test-ui.sh stop"
