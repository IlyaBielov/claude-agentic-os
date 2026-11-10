#!/usr/bin/env bash
# worktree-serve.sh <TICKET-KEY> [--local|--remote] [--foreground] [extra ng serve args...]
# Serve a ticket worktree on a STABLE per-ticket port (4201, 4202, ...) so that
# port 4200 always stays free for the user's manual `ng serve` in the main checkout.
# Port assignment is persisted in <workspace>/.worktrees/.ports (KEY=PORT per line):
# the same ticket always gets the same port across restarts; freed at teardown (/dev-close,
# /dev-sweep).
#
# BACKEND TARGET (user rule 2026-10-19 — remote dev by default, the local backend only when needed):
#   default        → REMOTE dev API: `npm run start-local-dev` (environment.local-dev.ts). Nothing starts on
#                    this machine. It sits behind Cloudflare Access: with the VPN off every call is a 302 to
#                    the Access login — the probe says `VPN off` instead of serving a silent wall.
#   --local        → LOCAL backend: `npm start` (environment.local.ts: v1 :3000 / v2 :3001), for a ticket that
#                    needs it (a BE change not deployed on dev, BE logs, a BE debug session). Warns when that
#                    backend is down; `/dev-be-serve --for <KEY>` starts only the services the ticket needs.
#   --remote       → back to the remote dev API.
#   The choice is STICKY per ticket: written to .worktrees/.serves/<KEY>.backend and reused by the next
#   serve without a flag (a restart keeps a ticket on local); the status line and verify read it
#   (be-lib serve_backend). WORKTREE_SERVE_BACKEND=local|remote sets it from the env.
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

KEY="${1:?usage: worktree-serve.sh <TICKET-KEY> [--local|--remote] [extra ng serve args...]}"
shift || true

# Pull the backend toggle out of the arg list; everything else passes through to ng serve.
BACKEND="${WORKTREE_SERVE_BACKEND:-}"
FOREGROUND=0
ARGS=()
for a in "$@"; do case "$a" in --local) BACKEND=local ;; --remote) BACKEND=remote ;; --foreground) FOREGROUND=1 ;; *) ARGS+=("$a") ;; esac; done
set -- ${ARGS[@]+"${ARGS[@]}"}
ASKED="$BACKEND"   # non-empty only when a flag / the env named a backend

# be-lib: BE_PORT/MONO_PORT/SEARCH_PORT + backend_healthy; it sources lib/ws.sh (ws_root, port_of,
# port_listening, serve_pid_alive, lock_path) — one ROOT for serve, stop and the backend scripts.
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/../env/be-lib.sh" || { echo "FAILED: cannot load be-lib.sh"; exit 1; }
. "$SDIR/../lib/heavy.sh" || { echo "FAILED: cannot load lib/heavy.sh"; exit 1; }
# the KEY names a dir, a port line and a pidfile below — never from an unchecked string
key_ok "$KEY" || { echo "ERROR: not a ticket key: '$KEY' (e.g. ISTL-1234)"; exit 2; }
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
PIDF="$SERVE_PIDDIR/$KEY.pid"; LOG="$SERVE_PIDDIR/$KEY.log"; BEF="$SERVE_PIDDIR/$KEY.backend"
[ -n "$BACKEND" ] || BACKEND="$(cat "$BEF" 2>/dev/null || true)"   # sticky: the ticket's last choice (|| true: set -e)
case "$BACKEND" in local|remote) ;; *) BACKEND=remote ;; esac

if port_listening "$PORT"; then
  RUNNING="$(serve_backend "$KEY")"
  echo "▲ :$PORT already listening — if it is a foreign/stale process: worktree-stop.sh $KEY, then re-run."
  [ -z "$ASKED" ] || [ "$RUNNING" = "$BACKEND" ] || echo "🟠 it serves the $RUNNING backend, not $BACKEND — to switch: /dev-serve $KEY --restart --$BACKEND"
  echo "READY: http://localhost:$PORT/ (already listening · backend $RUNNING)"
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
if [ "$BACKEND" = remote ]; then
  echo "→ backend: REMOTE dev API ($(remote_api)) via npm run start-local-dev"
  case "$(remote_state)" in
    up)  ;;
    vpn) echo "🟠 remote dev answers with the Cloudflare Access login — every API call fails: $(remote_hint "$(DEV_ACCESS_STATE=vpn remote_access)")" ;;
    *)   echo "🟠 remote dev API is not answering — the FE will serve but its API calls will fail." ;;
  esac
  SERVE=(npm run start-local-dev --)
else
  # LOCAL backend (--local). Guard: if it's down, warn — the FE will load but every API call 500s.
  down=""; v1_ok=0
  backend_healthy "$BE_PORT" "$BE_HEALTH_PATH" && v1_ok=1 || down="v1 :$BE_PORT"
  backend_healthy "$MONO_PORT" "$MONO_HEALTH_PATH" || down="${down:+$down, }v2 :$MONO_PORT"
  if [ -n "$down" ]; then
    echo "⚠ LOCAL backend DOWN ($down) — the FE will serve but its API calls will fail."
    echo "  Bring it up:  /dev-be-serve --for $KEY   (only the services the ticket needs)"
  fi
  # v1 answering while search-service is down still 500s every lead-search path (same guard as be-status)
  if [ "$v1_ok" = 1 ] && ! backend_healthy "$SEARCH_PORT" "$SEARCH_HEALTH_PATH"; then
    echo "⚠ search-service :$SEARCH_PORT is DOWN — /leads and every lead-search path will 500. /dev-be-serve --svc search"
  fi
  echo "→ backend: LOCAL (environment.local → v1 :$BE_PORT / v2 :$MONO_PORT) via npm start"
  SERVE=(npm start --)
fi

echo "→ serving $WT on http://localhost:$PORT/  (main checkout keeps :4200)"
# Serve pidfile → lets the status line show 🟠 "coming up" (process alive, compiling, port not bound
# yet) vs 🟤 "down". Written OUTSIDE the FE worktree (a central .worktrees/.serves/) so it never dirties
# that git tree. When the process dies the pid goes stale and the status line's kill -0 falls back to 🟤.
echo "$BACKEND" > "$BEF" 2>/dev/null || true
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
