# lib/heavy.sh — machine-wide limits on the OS's heavy processes. Source it (after lib/ws.sh); it
# defines functions only. The CLI is res-guard.sh; fe-check.sh, e2e.sh and worktree-serve.sh source this.
#
# WHY (2026-10-15): a cold full suite, an `ng build`, a Playwright run, two ~5 GB warm runners and a few
# `ng serve`s from parallel sessions landed on one 31 GB / 16-core machine at once: the box swapped, every
# foreground call slowed to its timeout and the agents looked frozen. Nothing capped how many of them
# could live, and a runner nobody used stayed up for days. So:
#   - ONE heavy job at a time (cold suite · ng build · e2e run), machine-wide, under nice/ionice — they
#     queue instead of fighting; the holder is named while you wait;
#   - a NEW warm runner or serve starts only under the caps below; over them the caller gets a
#     `NEEDS-DECISION (res-cap)` naming what could be stopped, idle first. Nothing here kills a process:
#     another session may own it (the 2026-10-13 runner kill), the person decides.
#
#   heavy_enter <label> [wait-s]   take the heavy lock on fd 6 (no-op when ISTL_HEAVY_HELD=1: an outer
#                                  caller already holds it — the lock is taken once, outermost); while it
#                                  waits it prints `WAITING: heavy lock — <holder>` every ISTL_HEAVY_TICK s
#                                  (30) to fd HEAVY_MSG_FD (1); sets HEAVY_WAITED (s spent waiting — a caller
#                                  with a budget adds it back: the wait is not work, fe-check.sh);
#                                  0 held · 75 lock wait timed out
#   heavy_leave                    release it (also released when the process exits)
#   HEAVY_NICE=(nice -n 10 ionice -c3)   prefix for the heavy command
#   res_check warm|serve|tree [<KEY>]   the caps for starting one more; prints the inventory and a last line
#                                  `READY: …` (0) or `NEEDS-DECISION (res-cap): …` (3). <KEY>'s own live
#                                  process does not count (starting it again is a no-op anyway). `tree` = an
#                                  epoch tree (lib/epoch.sh, os-rebuild 4.1: .worktrees/<KEY>/.epoch/AC<n>, each with
#                                  its own ~5 GB warm runner) — capped like warm runners; <KEY> there is `<KEY>/AC<n>`.
#   warm_pid_of <name>             the live warm runner of a .serves/<name>.warm.pid: <KEY> (the worktree's) or
#                                  <KEY>.epoch-<tree> (an epoch tree's — fe-check.sh --tree); 1 when none
#   Caps (env): ISTL_MAX_WARM (2) · ISTL_MAX_SERVE (3) · ISTL_MAX_TREES (= ISTL_MAX_WARM) · ISTL_MIN_FREE_GB (6) ·
#   RES_GUARD_FORCE=1 skips the check (the person chose to go over it).

HEAVY_NICE=(nice -n 10 ionice -c3)
command -v ionice >/dev/null 2>&1 || HEAVY_NICE=(nice -n 10)

heavy_enter() {
  local label=$1 wait=${2:-1200} tick=${ISTL_HEAVY_TICK:-30} lock start slice
  HEAVY_WAITED=0
  [ "${ISTL_HEAVY_HELD:-0}" != 1 ] || return 0
  lock="$(lock_path heavy)"
  exec 6>"$lock"
  if ! flock -n 6; then
    start=$SECONDS
    while :; do
      echo "WAITING: heavy lock — $(cat "$lock.holder" 2>/dev/null || echo 'another heavy job') — $((SECONDS - start))s of up to ${wait}s (one heavy job at a time: cold suite · ng build · e2e)" >&"${HEAVY_MSG_FD:-1}"
      slice=$(( wait - (SECONDS - start) )); [ "$slice" -le "$tick" ] || slice=$tick
      [ "$slice" -gt 0 ] || { HEAVY_WAITED=$((SECONDS - start)); exec 6>&-; return 75; }
      flock -w "$slice" 6 && break
    done
    HEAVY_WAITED=$((SECONDS - start))
  fi
  printf '%s · pid %s · since %s\n' "$label" "$$" "$(date +%H:%M:%S)" >"$lock.holder"
  export ISTL_HEAVY_HELD=1
  return 0
}

heavy_leave() {
  [ "${ISTL_HEAVY_HELD:-0}" = 1 ] || return 0
  { true >&6; } 2>/dev/null || return 0   # not ours (held by an outer caller): nothing to release
  rm -f "$(lock_path heavy).holder"
  exec 6>&-
  unset ISTL_HEAVY_HELD
}

_mem_avail_kb() { awk '/^MemAvailable:/{print $2; exit}' /proc/meminfo 2>/dev/null || echo 0; }
_age() { # <file> → minutes since its mtime, or "?"
  local m; m="$(stat -c %Y "$1" 2>/dev/null)" || { echo '?'; return; }
  echo $(( ($(date +%s) - m) / 60 ))
}

warm_pid_of() { case "$1" in *.epoch-*) serve_pid_alive "${1%%.epoch-*}" "epoch-${1#*.epoch-}.warm" ;; *) serve_pid_alive "$1" warm ;; esac; }
_warm_logs_of() { printf '%s/istl-check/%s' "${XDG_RUNTIME_DIR:-/tmp}" "$(printf '%s' "$1" | sed 's#\.epoch-#/epoch-#')"; }

res_check() {
  local kind=$1 self=${2:-} root f k idle cap live=() lines=() n=0 avail need reasons=()
  root="$(ws_root)"
  case "$kind" in
    warm)
      cap=${ISTL_MAX_WARM:-2}
      for f in "$root"/.worktrees/.serves/*.warm.pid; do
        [ -f "$f" ] || continue
        k="${f##*/}"; k="${k%.warm.pid}"
        warm_pid_of "$k" >/dev/null || continue
        [ "$k" != "$self" ] || continue
        idle="$(_age "$(_warm_logs_of "$k")/warm.used")"
        [ "$idle" != '?' ] || idle="$(_age "$(_warm_logs_of "$k")/warm.log")"
        lines+=("$idle $k")
      done ;;
    tree)
      cap=${ISTL_MAX_TREES:-${ISTL_MAX_WARM:-2}}
      for f in "$root"/.worktrees/*/.epoch/AC*; do
        [ -d "$f" ] || continue
        k="${f#"$root"/.worktrees/}"; k="${k/\/.epoch\//\/}"
        [ "$k" != "$self" ] || continue
        lines+=("$(_age "$f") $k")
      done ;;
    serve)
      cap=${ISTL_MAX_SERVE:-3}
      [ -f "$root/.worktrees/.ports" ] || true
      while IFS='=' read -r k _; do
        [ -n "$k" ] && [ "$k" != "$self" ] || continue
        serve_pid_alive "$k" >/dev/null || continue
        lines+=("$(_age "$root/.worktrees/.serves/$k.log") $k")
      done < <(cat "$root/.worktrees/.ports" 2>/dev/null)
      ;;
    *) echo "ERROR: res_check warm|serve|tree"; return 2 ;;
  esac
  n=${#lines[@]}
  avail=$(( $(_mem_avail_kb) / 1024 / 1024 ))
  need=${ISTL_MIN_FREE_GB:-6}
  echo "res-guard · $kind: $n live (cap $cap) · RAM available ${avail} GB (need ≥ ${need} GB)"
  # idle first: the likeliest to stop
  while read -r idle k; do [ -n "$k" ] && echo "  · $k — idle ${idle} min$(case "$kind" in warm) echo ' (last test request)' ;; tree) echo ' (epoch tree untouched)' ;; *) echo ' (serve log quiet)' ;; esac)"; done \
    < <(printf '%s\n' "${lines[@]+"${lines[@]}"}" | sort -rn)
  [ "$n" -lt "$cap" ] || reasons+=("$n $kind already running (cap $cap)")
  [ "$avail" -ge "$need" ] || reasons+=("only ${avail} GB RAM available (need ≥ ${need} GB)")
  if [ ${#reasons[@]} -eq 0 ] || [ "${RES_GUARD_FORCE:-0}" = 1 ]; then
    [ ${#reasons[@]} -eq 0 ] || echo "  ▲ RES_GUARD_FORCE=1 — over the cap on the person's call: ${reasons[*]}"
    echo "READY: one more $kind fits"; return 0
  fi
  local stop
  stop="$(printf '%s\n' "${lines[@]+"${lines[@]}"}" | sort -rn | head -1 | awk '{print $2}')"
  echo "NEEDS-DECISION (res-cap): $(IFS='; '; echo "${reasons[*]}") — stop one first${stop:+ (idlest: $stop — $(case "$kind" in warm) echo "fe-check.sh $stop cold" ;; tree) echo "epoch.sh ${stop%%/*} drop ${stop#*/}" ;; *) echo "worktree-stop.sh $stop" ;; esac))}, or RES_GUARD_FORCE=1 to go over"
  return 3
}
