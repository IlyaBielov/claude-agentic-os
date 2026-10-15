#!/usr/bin/env bash
# worktree-serve.sh <TICKET-KEY> [--remote-dev] [--foreground] [extra ng serve args...]
# Serve a ticket worktree on a STABLE per-ticket port (4201, 4202, ...) so that
# port 4200 always stays free for the user's manual `ng serve` in the main checkout.
# Port assignment is persisted in <workspace>/.worktrees/.ports (KEY=PORT per line):
# the same ticket always gets the same port across restarts; freed at teardown (/dev-spec-sync,
# /dev-ticket-close).
#
# BACKEND TARGET (toggle):
#   default        → LOCAL backend: `npm start` (ng serve, defaultConfiguration=local →
#                    environment.local.ts: v1 :3000 / v2 :3001). Warns loudly if that backend
#                    is down (bring it up with /dev-be-serve) so we never silently serve a dead API.
#   --remote-dev   → REMOTE dev API: `npm run start-local-dev` (environment.local-dev.ts →
#                    api.dev.ispeedtolead.com). ⛔ USER OPT-IN ONLY (user rule 2026-07-24): agents
#                    must NEVER pick this as an automatic fallback — a degraded local backend
#                    (BE down, VPN/DNS broken) is a STOP-and-ask, not a reason to switch. The
#                    remote API sits behind Cloudflare Access anyway, so without the VPN it just
#                    CORS-fails. Also settable via env WORKTREE_SERVE_REMOTE=1 (same rule applies).
#
# DETACHED BY DEFAULT: `ng serve` is started in its own session (setsid, stdio → log) and the script
# RETURNS once the port binds — last line `READY:` / `STARTING:` / `FAILED:`. A detached serve belongs
# to no Bash task, so no agent hangs on it and no background time limit kills it. `--foreground` execs
# ng serve instead, for a human terminal.
#   log:  .worktrees/.serves/<KEY>.log   pid: .worktrees/.serves/<KEY>.pid (session leader → stop kills the group)
#   WORKTREE_SERVE_WAIT=<s> (default 90) — how long to wait for the bind before reporting STARTING.
#
# CAPS (lib/heavy.sh, 2026-10-15): a NEW detached serve starts only while fewer than ISTL_MAX_SERVE (3)
# serves are alive and ≥ ISTL_MIN_FREE_GB (6) of RAM is available — parallel sessions stacked serves and
# warm runners until the machine swapped. Over a cap → last line `NEEDS-DECISION (res-cap): …` naming the
# idlest serve; nothing is stopped here. RES_GUARD_FORCE=1 starts it anyway (the person's call). A port
# already listening, a serve still compiling and --foreground are never refused.
set -euo pipefail

KEY="${1:?usage: worktree-serve.sh <TICKET-KEY> [--remote-dev] [extra ng serve args...]}"
shift || true

# Pull the --remote-dev toggle out of the arg list; everything else passes through to ng serve.
REMOTE_DEV="${WORKTREE_SERVE_REMOTE:-0}"
FOREGROUND=0
ARGS=()
for a in "$@"; do case "$a" in --remote-dev) REMOTE_DEV=1 ;; --foreground) FOREGROUND=1 ;; *) ARGS+=("$a") ;; esac; done
set -- ${ARGS[@]+"${ARGS[@]}"}

# be-lib: BE_PORT/MONO_PORT/SEARCH_PORT + backend_healthy; it sources lib/ws.sh (ws_root, port_of,
# port_listening, serve_pid_alive, lock_path) — one ROOT for serve, stop and the backend scripts.
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/be-lib.sh" || { echo "FAILED: cannot load be-lib.sh"; exit 1; }
. "$SDIR/lib/heavy.sh" || { echo "FAILED: cannot load lib/heavy.sh"; exit 1; }
WT="$ROOT/.worktrees/$KEY"
REG="$ROOT/.worktrees/.ports"

[ -d "$WT" ] || { echo "ERROR: no worktree at $WT — run worktree-setup.sh $KEY first"; exit 1; }
[ -d "$WT/node_modules" ] || { echo "ERROR: node_modules missing in $WT — run worktree-setup.sh $KEY first"; exit 1; }
touch "$REG"

# Stable port: reuse registry entry, else first port >= 4201 that is neither
# registered to another ticket nor currently listening (4200 is reserved).
# flock guards read-allocate-append so two concurrent serves can't grab one port.
exec 9>"$(lock_path ports)"
flock 9
PORT="$(port_of "$KEY")"
if [ -z "$PORT" ]; then
  P=4201
  while grep -q "=$P\$" "$REG" 2>/dev/null || port_listening "$P"; do P=$((P+1)); done
  PORT="$P"
  echo "$KEY=$PORT" >> "$REG"
  echo "→ assigned port $PORT to $KEY (saved in .worktrees/.ports)"
else
  echo "→ $KEY has stable port $PORT (from .worktrees/.ports)"
fi
flock -u 9

SERVE_PIDDIR="$ROOT/.worktrees/.serves"; mkdir -p "$SERVE_PIDDIR" 2>/dev/null || true
PIDF="$SERVE_PIDDIR/$KEY.pid"; LOG="$SERVE_PIDDIR/$KEY.log"

if port_listening "$PORT"; then
  echo "▲ :$PORT already listening — if it is a foreign/stale process: worktree-stop.sh $KEY, then re-run."
  echo "READY: http://localhost:$PORT/ (already listening)"
  exit 0
fi

# One serve per KEY: the check + launch run under a per-KEY lock, and a live pid that has not bound
# the port yet is a serve still compiling — report it instead of starting a duplicate watcher.
exec 8>"$(lock_path "serve-$KEY")"
flock 8
# serve_pid_alive also checks the pid's cwd is this worktree — a recycled pid is not our serve
if [ "$FOREGROUND" = 0 ] && LIVE_PID="$(serve_pid_alive "$KEY")"; then
  echo "STARTING: http://localhost:$PORT/ — serve pid $LIVE_PID is still compiling (log $LOG)"
  exit 0
fi

# A NEW serve: only under the machine's caps (see the header)
if [ "$FOREGROUND" = 0 ] && ! CAP="$(res_check serve "$KEY")"; then
  printf '%s\n' "$CAP"; flock -u 8; exit 0
fi

# Choose the backend the served FE talks to.
if [ "$REMOTE_DEV" = 1 ]; then
  echo "→ backend: REMOTE dev API (api.dev.ispeedtolead.com) via npm run start-local-dev"
  echo "⚠ --remote-dev is USER OPT-IN ONLY — if an agent chose this as a fallback, stop it and serve LOCAL."
  SERVE=(npm run start-local-dev --)
else
  # LOCAL backend (default). Guard: if it's down, warn — the FE will load but every API call 500s.
  down=""; v1_ok=0
  backend_healthy "$BE_PORT" "$BE_HEALTH_PATH" && v1_ok=1 || down="v1 :$BE_PORT"
  backend_healthy "$MONO_PORT" "$MONO_HEALTH_PATH" || down="${down:+$down, }v2 :$MONO_PORT"
  if [ -n "$down" ]; then
    echo "⚠ LOCAL backend DOWN ($down) — the FE will serve but its API calls will fail."
    echo "  Bring it up:  /dev-be-serve   (remote is NOT an auto-fallback — user decides)"
  fi
  # v1 answering while search-service is down still 500s every lead-search path (same guard as be-status)
  if [ "$v1_ok" = 1 ] && ! backend_healthy "$SEARCH_PORT" "$SEARCH_HEALTH_PATH"; then
    echo "⚠ search-service :$SEARCH_PORT is DOWN — /leads and every lead-search path will 500. /dev-be-serve --mono"
  fi
  echo "→ backend: LOCAL (environment.local → v1 :$BE_PORT / v2 :$MONO_PORT) via npm start"
  SERVE=(npm start --)
fi

echo "→ serving $WT on http://localhost:$PORT/  (main checkout keeps :4200)"
# Serve pidfile → lets the status line show 🟠 "coming up" (process alive, compiling, port not bound
# yet) vs 🟤 "down". Written OUTSIDE the FE worktree (a central .worktrees/.serves/) so it never dirties
# that git tree. When the process dies the pid goes stale and the status line's kill -0 falls back to 🟤.
cd "$WT"
if [ "$FOREGROUND" = 1 ]; then
  flock -u 8; exec 8>&- 9>&-
  echo "$$" > "$PIDF" 2>/dev/null || true
  exec "${SERVE[@]}" --port "$PORT" "$@"
fi

# setsid: own session + process group, so no Bash task / agent owns it and worktree-stop can kill the
# whole group. The lock fds are closed in the child — an inherited fd 8 would hold the per-KEY lock
# for the serve's lifetime.
setsid "${SERVE[@]}" --port "$PORT" "$@" </dev/null >"$LOG" 2>&1 8>&- 9>&- &
SPID=$!
echo "$SPID" > "$PIDF" 2>/dev/null || true
flock -u 8

WAIT="${WORKTREE_SERVE_WAIT:-90}"
for ((i = 0; i < WAIT; i += 2)); do
  if port_listening "$PORT"; then echo "READY: http://localhost:$PORT/ (pid $SPID, log $LOG)"; exit 0; fi
  if ! kill -0 "$SPID" 2>/dev/null; then
    echo "── last lines of $LOG ──"; tail -20 "$LOG" 2>/dev/null || true
    echo "FAILED: serve exited before binding :$PORT (log $LOG)"; exit 1
  fi
  sleep 2
done
echo "STARTING: http://localhost:$PORT/ — still compiling after ${WAIT}s; poll the port, don't re-run (pid $SPID, log $LOG)"
exit 0
