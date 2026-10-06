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

# HTTP readiness — the REAL "is the backend serving?" signal. ONLY a 2xx (or a 401 from an auth-guarded
# route) counts: "any HTTP code" was too lax (2026-10-06) — `:3000/api` and `:3002/` are the apps'
# catch-all 404s, which answer with no DB behind them (the BE's mongoose.connect failure only logs; it
# listens anyway), so the old probe painted a DB-less BE and a search-service without its search
# backend 🟢. Hence each service is probed on a route that PROVES it, not on its API base:
#   v1  GET /api/settings/version — unauthenticated, one Mongo findOne (app_version). Mongoose buffers a
#       query while disconnected (10 s), so with no DB this times out under the 2 s cap → not healthy.
#   v2  GET /health/ready         — the gateway's terminus readiness (outside the /api/v2 prefix).
#   search GET /health/ready      — terminus with the searchClient indicator: 503 when its backend is down.
# BE_ALIVE_PATH (/api/version, a static 200, no DB) separates "process up, Mongo not" from "down".
# Callers pass the path, so e2e.sh / worktree-serve.sh use these same constants. Degrades to a bare TCP
# probe only when curl is absent, so it never hard-fails.
BE_HEALTH_PATH="/api/settings/version"
BE_ALIVE_PATH="/api/version"
MONO_HEALTH_PATH="/health/ready"
SEARCH_HEALTH_PATH="/health/ready"
http_code() {  # <port> <path> → the HTTP status ("000" = refused / timeout / reset), 2 s cap
  if command -v curl >/dev/null 2>&1; then
    curl -s -o /dev/null -m 2 -w '%{http_code}' "http://127.0.0.1:$1$2" 2>/dev/null || true
  elif port_listening "$1"; then echo 200; else echo 000; fi
}
backend_healthy() {  # <port> <path> — 2xx or 401 only
  case "$(http_code "$1" "$2")" in 2??|401) return 0 ;; esac; return 1
}
backend_answering() {  # <port> <path> — any HTTP answer at all: the process is up (says nothing of its deps)
  local c; c="$(http_code "$1" "$2")"; [ -n "$c" ] && [ "$c" != "000" ]
}
# Name of the last Mongo error class in the tail of the BE log (e.g. MongoServerSelectionError), or
# nothing. Prints ONLY the class name — never the line, which can carry the connection string.
be_log_mongo_error() {
  [ -f "$BE_LOG" ] && tail -n 300 "$BE_LOG" 2>/dev/null | grep -oE 'Mongo[A-Za-z]*Error' | tail -n 1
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

# Is the tracked BE pid still OUR live process? A bare `kill -0` trusted a recycled pid after a reboot or
# crash — be-stop.sh then killed a stranger and be-status.sh labelled it "(ours)". Same rule as
# serve_pid_alive (lib/ws.sh): the pid must be alive AND cwd'd inside $BE_DIR. Stale pidfile → not running.
be_pid_alive() {
  local pid cwd
  [ -f "$BE_PID" ] || return 1
  read -r pid < "$BE_PID" 2>/dev/null || return 1
  [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null || return 1
  cwd="$(pid_cwd "$pid")" || return 1
  case "$cwd" in "$BE_DIR"|"$BE_DIR"/*) return 0 ;; esac; return 1
}

# nodemon watcher(s) rooted in the BE repo (pids, one per line). nodemon OUTLIVES a crashed app — it
# sits on "[nodemon] app crashed - waiting for file changes" with :3000 unbound — so a free port does
# not mean the BE is gone. be-serve must not launch a second one beside it; be-stop kills it first.
be_nodemon_pids() {
  local p cwd
  for p in $(pgrep -f nodemon 2>/dev/null || true); do
    [ "$p" = "$$" ] || [ "$p" = "${BASHPID:-}" ] && continue
    cwd="$(pid_cwd "$p")"
    case "$cwd" in "$BE_DIR"|"$BE_DIR"/*) echo "$p" ;; esac
  done
}

# Is a usable docker daemon reachable? (monorepo start is a no-go without it — fail loud, don't hang).
docker_up() { command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; }

# ── Freshness of the BE checkouts — LOCAL refs only (no fetch: a status probe must stay fast + offline) ─
# The legacy BE sat on `dev` 71 commits behind origin/dev and no step noticed (2026-10-06): a ticket
# whose BE landed on dev was "un-runnable locally" for a reason no row showed. One line per repo:
# branch + behind/ahead vs origin/<branch> + how old that ref is (FETCH_HEAD mtime). Returns 1 when the
# line deserves attention (🟠): behind > 0, or not on `dev` (be-sync.sh fast-forwards only `dev`).
repo_freshness() {  # <label> <dir>
  local label="$1" dir="$2" br lr behind ahead fh age="never fetched" s
  git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || { echo "🟤 $label — no git repo at $dir"; return 0; }
  br="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  fh="$(git -C "$dir" rev-parse --path-format=absolute --git-path FETCH_HEAD 2>/dev/null)"
  if [ -n "$fh" ] && [ -f "$fh" ]; then
    s=$(( $(date +%s) - $(stat -c %Y "$fh" 2>/dev/null || date +%s) ))
    if   (( s < 3600 ));  then age="fetched $(( s / 60 ))m ago"
    elif (( s < 172800 )); then age="fetched $(( s / 3600 ))h ago"
    else age="fetched $(( s / 86400 ))d ago"; fi
  fi
  if [ "$br" = "HEAD" ] || [ -z "$br" ]; then
    echo "🟠 $label — detached HEAD, not on dev — /dev-be-serve --sync only fast-forwards dev"; return 1
  fi
  if ! git -C "$dir" rev-parse -q --verify "refs/remotes/origin/$br" >/dev/null 2>&1; then
    echo "🟠 $label — on '$br' (no origin/$br), not dev — check it out yourself; --sync won't touch it"; return 1
  fi
  lr="$(git -C "$dir" rev-list --left-right --count "origin/$br...HEAD" 2>/dev/null)" || lr="0 0"
  read -r behind ahead <<<"$lr"
  local tail=""; (( ahead > 0 )) && tail=" · $ahead ahead (local commits)"
  if [ "$br" != "dev" ]; then
    echo "🟠 $label — on '$br', not dev · $behind behind origin/$br$tail ($age) — the local BE should serve dev"; return 1
  fi
  if (( behind > 0 && ahead > 0 )); then
    echo "🟠 $label — dev diverged: $behind behind / $ahead ahead origin/dev ($age) — --sync can't fast-forward (NEEDS-DECISION)"; return 1
  elif (( behind > 0 )); then
    echo "🟠 $label — dev · $behind behind origin/dev ($age) — /dev-be-serve --sync"; return 1
  fi
  echo "🟢 $label — dev · up to date with origin/dev$tail ($age)"
}

# ── Monorepo containers that are NOT serving — exited / dead / restarting / created / unhealthy ───────
# auto-connect-service sat `Exited (1)` for hours (a malformed Mongo URL in its user-owned env file) while
# every be-status row read 🟢 (2026-10-06): the gateway answers fine with one service dead behind it.
# Scope = the monorepo's compose project (label), swagger excluded (opt-in, it has its own row).
# REPORT ONLY — never `up -d` from here: a container that crashed on its own config crashes again.
MONO_PROJECT="${ISTL_MONO_PROJECT:-$(basename "$MONO_DIR" | tr '[:upper:]' '[:lower:]')}"

# Last MEANINGFUL log line of a container, made safe to print: ANSI stripped, stack frames skipped, and
# any line that could carry a secret DROPPED (not redacted) — a URL with user:pass@, a KEY=value / env
# assignment, or a password/secret/token/apikey/authorization word. An error-looking line is preferred.
container_last_line() {  # <container>
  local lines
  lines="$(docker logs --tail 60 "$1" 2>&1 \
    | sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g; s/\r$//' \
    | grep -vE '^[[:space:]]*(at |$)' \
    | grep -viE '://[^/[:space:]@]*:[^/[:space:]@]*@|(^|[[:space:]"'\''{,])[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]|password|passwd|secret|token|api[_-]?key|authorization|credential')"
  [ -n "$lines" ] || return 0
  { grep -E 'Error|ERROR|FATAL|Exception|fatal' <<<"$lines" || printf '%s\n' "$lines"; } | tail -n 1 \
    | sed -E 's/^\[Nest\][[:space:]]+[0-9]+[[:space:]]+-[[:space:]]+[0-9\/]+,[[:space:]]+[0-9:]+[[:space:]]*[AP]M[[:space:]]+//; s/[[:space:]]+/ /g' \
    | cut -c1-160
}

# One summary row, then one indented 🟠 row per non-serving container (+ its last safe log line).
# Returns 1 when anything is down; silent + 0 when docker is unreachable or the project has no containers.
mono_container_report() {
  local rows name svc state status total=0 bad=() last b svcs=()
  rows="$(docker ps -a --filter "label=com.docker.compose.project=$MONO_PROJECT" \
            --format '{{.Names}}|{{.Label "com.docker.compose.service"}}|{{.State}}|{{.Status}}' 2>/dev/null)" || return 0
  [ -n "$rows" ] || return 0
  while IFS='|' read -r name svc state status; do
    [ -n "$name" ] && [ "$name" != "swagger" ] && [ "$svc" != "swagger" ] || continue
    total=$((total + 1))
    case "$state:$status" in
      running:*"(unhealthy)"*|exited:*|dead:*|restarting:*|created:*) bad+=("$name|${svc:-$name}|$status") ;;
    esac
  done <<<"$rows"
  if (( ${#bad[@]} == 0 )); then
    echo "🟢 monorepo containers — $total/$total running ($MONO_PROJECT)"; return 0
  fi
  echo "🟠 monorepo containers — $(( total - ${#bad[@]} ))/$total running ($MONO_PROJECT); not serving:"
  for b in "${bad[@]}"; do
    IFS='|' read -r name svc status <<<"$b"; svcs+=("$svc")
    last="$(container_last_line "$name")"
    echo "   🟠 $name — $status${last:+ · $last}"
  done
  echo "     report only (a crash on its own config recurs) — fix the cause, then recreate it:"
  echo "     (cd \"$MONO_DIR\" && docker compose up -d ${svcs[*]})"
  return 1
}
