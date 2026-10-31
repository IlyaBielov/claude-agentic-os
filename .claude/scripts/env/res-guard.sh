#!/usr/bin/env bash
# res-guard.sh — machine-wide limits on the OS's heavy processes (the why: lib/heavy.sh's header).
#
# Usage:
#   res-guard.sh heavy <label> [--timeout <s>] -- <cmd…>
#       run <cmd> under the ONE machine-wide heavy lock ($XDG_RUNTIME_DIR/istl-locks/heavy.lock), with
#       nice 10 + idle I/O and a timeout (default 1200 s; RES_GUARD_TIMEOUT). While another heavy job holds
#       the lock it prints `WAITING: heavy lock — <holder>` and waits (RES_GUARD_WAIT, default 1200 s).
#       The child sees ISTL_HEAVY_HELD=1, so a script that takes the lock itself (fe-check suite / build,
#       e2e.sh run) does not wait on its own parent. Exit: the command's · 124 timeout · 75 no lock in time.
#   res-guard.sh check warm|serve|tree [<KEY>]
#       may one more warm runner / serve / epoch tree start? Caps: ISTL_MAX_WARM 2 · ISTL_MAX_SERVE 3 ·
#       ISTL_MAX_TREES (= ISTL_MAX_WARM: each epoch tree carries its own warm runner, lib/epoch.sh) · ISTL_MIN_FREE_GB 6.
#       Lists the live ones, idlest first. Last line `READY: …` (exit 0) or
#       `NEEDS-DECISION (res-cap): …` (exit 3) — it names what could be stopped and never stops anything.
#   res-guard.sh status
#       the heavy lock's holder (or free) + both inventories.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$HERE/../lib/ws.sh"
. "$HERE/../lib/heavy.sh"

cmd=${1:-}; shift || true
case "$cmd" in
  heavy)
    label=${1:-}; [ -n "$label" ] || { echo "ERROR: usage: res-guard.sh heavy <label> [--timeout <s>] -- <cmd…>"; exit 2; }
    shift; t=${RES_GUARD_TIMEOUT:-1200}
    [ "${1:-}" != --timeout ] || { t=${2:?--timeout needs seconds}; shift 2; }
    [ "${1:-}" = -- ] && shift
    [ $# -gt 0 ] || { echo "ERROR: res-guard.sh heavy: no command after --"; exit 2; }
    heavy_enter "$label" "${RES_GUARD_WAIT:-1200}" || { echo "ERROR: no heavy lock within ${RES_GUARD_WAIT:-1200}s — $(cat "$(lock_path heavy).holder" 2>/dev/null || echo 'holder unknown')"; exit 75; }
    # 6>&-: the lock is held by THIS shell; a daemon the command starts must not inherit it for life
    timeout -k 10 "$t" "${HEAVY_NICE[@]}" "$@" 6>&-; rc=$?
    heavy_leave
    [ $rc -ne 124 ] || echo "ERROR: $label hit the ${t}s timeout"
    exit $rc ;;
  check)
    kind=${1:-}; [[ "$kind" == warm || "$kind" == serve || "$kind" == tree ]] || { echo "ERROR: usage: res-guard.sh check warm|serve|tree [<KEY>]"; exit 2; }
    res_check "$kind" "${2:-}"; exit $? ;;
  status)
    h="$(lock_path heavy)"
    if ( flock -n 7 ) 7>"$h"; then echo "heavy lock: free"; else echo "heavy lock: held — $(cat "$h.holder" 2>/dev/null || echo '?')"; fi
    res_check warm | sed '$d'; res_check serve | sed '$d'; res_check tree | sed '$d'
    exit 0 ;;
  *) echo "ERROR: usage: res-guard.sh heavy <label> [--timeout <s>] -- <cmd…> · check warm|serve|tree [<KEY>] · status"; exit 2 ;;
esac
