#!/usr/bin/env bash
# be-lib.sh — shared helpers for the LOCAL backend layer that stands behind the FE worktrees when
# they serve the `local` env (environment.local.ts: v1 → :3000, v2 → :3001). Sourced by
# be-serve.sh / be-stop.sh / be-status.sh / be-sync.sh — never run directly.
#
# The backends are SHARED SINGLETONS: ONE legacy BE + ONE NestJS monorepo behind EVERY FE worktree,
# pointed at the shared stl-dev Mongo — they are NOT per-worktree. (Per-ticket BE worktrees are a
# deferred P3; see CLAUDE.md § Environment.)

# ROOT = workspace root (the parent of .claude/). The BE + monorepo are workspace siblings; override
# either path via env for a non-standard layout. Ports match environment.local.ts and the monorepo's
# docker host mapping — override via env only if you remap them.
BE_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$BE_LIB_DIR/lib/ws.sh"   # ws_root, port_listening (bounded TCP probe), lock_path
ROOT="$(ws_root)" || { echo "be-lib: cannot derive workspace root from $BE_LIB_DIR" >&2; return 1 2>/dev/null || exit 1; }

BE_DIR="${ISTL_BE_DIR:-$ROOT/ispeedtolead-be}"        # legacy Express monolith
MONO_DIR="${ISTL_MONO_DIR:-$ROOT/istl-monorepo}"      # NestJS microservices monorepo
BE_PORT="${ISTL_BE_PORT:-3000}"                        # legacy BE serves v1 /api here (index.js honors $PORT)
MONO_PORT="${ISTL_MONO_PORT:-3001}"                    # monorepo api-gateway host port → /api/v2
RABBIT_PORT="${ISTL_RABBIT_PORT:-5672}"                # monorepo message bus (docker)
SWAGGER_PORT="${ISTL_SWAGGER_PORT:-8080}"              # monorepo aggregated swagger — OPT-IN, see below
SEARCH_PORT="${ISTL_SEARCH_PORT:-3002}"                # monorepo `search-service` container (3000→3002).
                                                       # NOT cosmetic: the legacy BE calls it for the
                                                       # lead-search paths, so :3000 can answer /api while
                                                       # /leads 500s with ECONNREFUSED 127.0.0.1:3002.

# Swagger (:8080) is NOT part of the default local stack (2026-08-27): it is a docs UI nobody drives
# during FE work, so it was dropped from the monorepo's `dev/services.config.json` → `infra` list and
# `be-serve.sh --swagger` / `be-stop.sh --swagger` are the on-demand switch. Consequences to respect:
#   • a DOWN swagger is the resting state, not a fault — never render it red and never "fix" it;
#   • claude-be-index.sh must not depend on the :8080 aggregator to enumerate services (it doesn't);
#   • stop it by REMOVING the container (compose rm -sf), not `docker stop` — a stopped-but-present
#     container keeps showing up in `docker ps -a` and would poison the status row's N/M svc tally.

BE_STATE="$ROOT/.worktrees/.be"                        # pid/log home (mirrors the .worktrees/.ports convention)
BE_PID="$BE_STATE/be.pid"
BE_LOG="$BE_STATE/be.log"
MONO_PID="$BE_STATE/mono.pid"
MONO_LOG="$BE_STATE/mono.log"

# port_listening (lib/ws.sh) is a bounded TCP probe: for a docker-mapped port it only means docker-proxy
# is listening, NOT that the app inside is ready — use backend_healthy() for that.

# HTTP liveness — the REAL "is the backend answering?" signal. Any HTTP status back (even 401/404)
# means the app is up; a connection-refused/timeout/reset means it isn't (docker-proxy false-green).
# Degrades to a bare TCP probe only when curl is absent, so it never hard-fails.
backend_healthy() {  # <port> <path>
  local url="http://127.0.0.1:$1$2"
  if command -v curl >/dev/null 2>&1; then
    local code; code=$(curl -s -o /dev/null -m 2 -w '%{http_code}' "$url" 2>/dev/null)
    [ -n "$code" ] && [ "$code" != "000" ]
  else
    port_listening "$1"
  fi
}

# pid currently listening on a TCP port (first match), and the cwd of a pid — used to tell OUR
# process from a foreign app squatting on the same port before we adopt/kill it.
port_pid() { fuser "$1/tcp" 2>/dev/null | tr -s ' ' '\n' | grep -E '^[0-9]+$' | head -1; }
pid_cwd()  { [ -n "${1:-}" ] && readlink -f "/proc/$1/cwd" 2>/dev/null; }
# True if the process on <port> is cwd'd inside <dir> (i.e. it's ours, not a foreign squatter).
port_owned_by() {  # <port> <dir>
  local c; c=$(pid_cwd "$(port_pid "$1")"); [ -n "$c" ] && case "$c" in "$2"|"$2"/*) return 0;; esac; return 1;
}

# Swagger container present at all? (running or exited). Lets a caller distinguish "opt-in, never
# started" from "started and fell over". Cheap; returns false when docker is unreachable.
swagger_container_exists() {
  docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx 'swagger'
}

# Is the tracked BE pid still a live process? (a stale pidfile → treated as not-running).
be_pid_alive() { [ -f "$BE_PID" ] && kill -0 "$(cat "$BE_PID" 2>/dev/null)" 2>/dev/null; }

# Is a usable docker daemon reachable? (monorepo start is a no-go without it — fail loud, don't hang).
docker_up() { command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; }
