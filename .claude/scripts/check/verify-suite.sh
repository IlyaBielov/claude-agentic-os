#!/usr/bin/env bash
# verify-suite.sh <KEY> [ticket|own] --start | --wait <s> — a verify round's e2e run, detached, for verify-flow.js.
#
# A workflow has no shell and an agent's Bash call ends at 10 min, while `e2e.sh run ticket` can take longer
# (ISTL-7684: 14 tests, 8.4 min). So the run is started detached and polled, the way coderabbit.sh is, by one
# transport agent; the drivers keep the browser meanwhile. The known-red ids of work/<KEY>/e2e-known-red.txt
# are left out of the run (e2e.sh --known-red). One run per KEY and scope at a time.
#
#   ticket (default)  the round's run: the ticket's own tests ∪ plan.md § e2e to check
#   own               the re-run after authoring — every user of a Page Object the round changed rides along
#   --start     start it detached → STARTED · RUNNING (one is going already: --wait for it)
#   --wait <s>  poll up to <s> seconds → the run's summary lines + `SUITE: PASS|FAIL|ENV rc=<n> · log <path>`,
#               or WAITING (call again)
# Last line: STARTED: · RUNNING: · WAITING: · SUITE: … · ERROR: …   Exit 0, ERROR 1.
set -uo pipefail

KEY="${1:-}"
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "ERROR: usage: verify-suite.sh <KEY> [ticket|own] --start | --wait <s>"; exit 1; }
shift
SCOPE=ticket
case "${1:-}" in ticket|own) SCOPE=$1; shift ;; esac
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/../lib/ws.sh"   # ws_root · lock_path
ROOT="$(ws_root)"
WORK="$ROOT/.claude/work/$KEY"
L="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/$KEY"; mkdir -p "$L"
LOG="$L/verify-e2e-$SCOPE.log"
# one run per KEY and scope: a `--wait` never reads another scope's run as its own
LOCK="$(lock_path "verify-suite-$KEY-$SCOPE")"

summary() {
  sed 's/\x1b\[[0-9;]*m//g' "$LOG" | grep -E '^suite rc=|^(PASS|FAIL|WAITING)|CACHED|passed|failed|flaky|no .* tests|nothing planned|known-red|ENV-SKIP|✘' | grep -v '^suite rc=' | tail -40
  local rc; rc="$(sed -n 's/^suite rc=\([0-9]*\)$/\1/p' "$LOG" | tail -n 1)"
  local word=FAIL; [[ "$rc" == 0 ]] && word=PASS; [[ "$rc" == 3 ]] && word=ENV
  echo "SUITE: $word rc=$rc · $SCOPE · log $LOG"
}

case "${1:-}" in
  --start)
    flock -n "$LOCK" true || { echo "RUNNING: a verify e2e run of $KEY is already going (--wait for it)"; exit 0; }
    : >"$LOG"
    KR=(); [[ -f "$WORK/e2e-known-red.txt" ]] && KR=(--known-red "$WORK/e2e-known-red.txt")
    # the child holds the lock for the run's whole life; `suite rc=` is the run's own last line
    setsid nohup flock "$LOCK" bash -c 'bash "$1" run "$2" --key "$3" "${@:4}"; echo "suite rc=$?"' _ \
      "$SDIR/../e2e/e2e.sh" "$SCOPE" "$KEY" "${KR[@]}" >>"$LOG" 2>&1 </dev/null &
    for _ in $(seq 1 40); do flock -n "$LOCK" true || break; grep -q "^suite rc=" "$LOG" && break; sleep 0.5; done   # the child holds the lock → --wait can tell
    echo "STARTED: e2e $SCOPE of $KEY (log: $LOG)"; exit 0 ;;
  --wait)
    end=$(( SECONDS + ${2:-540} ))
    while :; do
      if flock -n "$LOCK" true; then
        grep -q '^suite rc=' "$LOG" 2>/dev/null && { summary; exit 0; }
        echo "ERROR: no verify e2e run of $KEY to wait for, or it died without a result (--start first; see $LOG)"; exit 1
      fi
      (( SECONDS < end )) || { echo "WAITING: e2e $SCOPE of $KEY still running"; exit 0; }
      sleep 10
    done ;;
  *) echo "ERROR: usage: verify-suite.sh <KEY> [ticket|own] --start | --wait <s>"; exit 1 ;;
esac
