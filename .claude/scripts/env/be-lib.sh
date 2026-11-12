#!/usr/bin/env bash
# be-lib.sh — shared helpers for the LOCAL backend layer that stands behind the FE worktrees when
# they serve the `local` env (environment.local.ts: v1 → :3000, v2 → :3001). Sourced by
# be-serve.sh / be-stop.sh / be-status.sh / be-sync.sh — never run directly.
#
# The backends are SHARED SINGLETONS: ONE legacy BE + ONE NestJS monorepo behind EVERY FE worktree,
# pointed at the shared stl-dev Mongo — they are NOT per-worktree. (Per-ticket BE worktrees are a
# deferred P3; the default backend is remote dev — § Remote dev below.)

# ROOT = workspace root (the parent of .claude/). The BE + monorepo are workspace siblings; override
# either path via env for a non-standard layout. Ports match environment.local.ts and the monorepo's
# docker host mapping — override via env only if you remap them.
BE_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$BE_LIB_DIR/../lib/ws.sh"   # ws_root, port_listening (bounded TCP probe), lock_path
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
# Callers pass the path, so worktree-serve.sh uses these same constants. Degrades to a bare TCP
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
port_pid() {       # fuser (psmisc) first; `ss` when it is missing — without a pid every held port read FOREIGN
  local p; p="$(fuser "$1/tcp" 2>/dev/null | tr -s ' ' '\n' | grep -E '^[0-9]+$' | head -1)"
  [ -n "$p" ] || p="$(ss -ltnpH "sport = :$1" 2>/dev/null | grep -oE 'pid=[0-9]+' | head -1 | cut -d= -f2)"
  printf '%s' "$p"
}
pid_cwd()  { [ -n "${1:-}" ] && readlink -f "/proc/$1/cwd" 2>/dev/null; }
# True if the process on <port> is cwd'd inside <dir> (i.e. it's ours, not a foreign squatter). One-shot.
port_owned_by() {  # <port> <dir>
  local c; c=$(pid_cwd "$(port_pid "$1")"); [ -n "$c" ] && case "$c" in "$2"|"$2"/*) return 0;; esac; return 1;
}
# port_owner <port> <dir> → prints `ours` (0) · `reloading` (0: the port went quiet and a nodemon of <dir> is alive —
# it is restarting the app, e.g. after be-sync's pull) · `foreign` (1: a pid whose cwd is outside <dir>) ·
# `unreadable` (1: still listening after ~5 s with no pid we may read — another user's process, e.g. a root
# docker-proxy) · `transient` (1: the port went quiet and no nodemon). port_listening and fuser are two probes
# some ms apart: mid-reload the old listener dies between them and the one-shot check printed «FOREIGN (pid ,
# cwd )» (ISTL-7787).
port_owner() {  # <port> <dir>
  local i pid cwd
  for i in 1 2 3 4 5 6 7 8 9 10; do
    pid="$(port_pid "$1")"
    if [ -n "$pid" ]; then
      cwd="$(pid_cwd "$pid")"
      case "$cwd" in "$2"|"$2"/*) echo ours; return 0 ;; esac
      [ -n "$cwd" ] && { echo foreign; return 1; }   # an empty cwd = the pid died under us: probe again
    fi
    port_listening "$1" || break                     # nothing listens any more — nothing to own
    sleep 0.5
  done
  port_listening "$1" && { echo unreadable; return 1; }
  [ -z "$(be_nodemon_pids 2>/dev/null)" ] || { echo reloading; return 0; }
  echo transient; return 1
}
# wait_healthy <port> <path> [<seconds>=20] → 0 once backend_healthy answers, 1 after the wait
wait_healthy() { local i; for i in $(seq 1 "${3:-20}"); do backend_healthy "$1" "$2" && return 0; sleep 1; done; return 1; }

# ── Remote dev — the DEFAULT backend of every serve (2026-10-19) ─────────────────────────────────────
# A worktree serves `local-dev` (environment.local-dev.ts → the deployed dev API) unless the ticket needs
# something only a local backend gives (a BE change not deployed on dev, BE logs, a BE debug session):
# then `worktree-serve.sh <KEY> --local` + `be-serve.sh --for <KEY>`. The host is read from the FE's
# env file at runtime (CLAUDE.md § Constraint), ISTL_REMOTE_API overrides. The remote sits behind
# Cloudflare Access: without the VPN every call is a 302 to the Access login — named `vpn`, not `down`.
remote_api() {
  [ -n "${ISTL_REMOTE_API:-}" ] && { printf '%s\n' "$ISTL_REMOTE_API"; return 0; }
  local fe f; fe="$(fe_repo 2>/dev/null)" || return 1
  f="$fe/src/environments/environment.local-dev.ts"
  grep -oE "baseUrl:[[:space:]]*'[^']+'" "$f" 2>/dev/null | head -1 | sed -E "s/^baseUrl:[[:space:]]*'//; s/'$//; s#/api/?\$##"
}
remote_state() {  # → up | vpn (Cloudflare Access wants a login: VPN off) | down
  local base out code loc
  base="$(remote_api)" || { echo down; return; }
  [ -n "$base" ] && command -v curl >/dev/null 2>&1 || { echo down; return; }
  out="$(curl -s -o /dev/null -m 4 -w '%{http_code} %{redirect_url}' "$base$BE_HEALTH_PATH" 2>/dev/null)" || true
  code="${out%% *}"; loc="${out#* }"
  case "$code" in
    2??|401) echo up ;;
    3??) case "$loc" in *cloudflareaccess*) echo vpn ;; *) echo down ;; esac ;;
    *) echo down ;;
  esac
}
# remote_access → up | warp-off | access-login | down — WHY dev is closed, so the hint names the fix that works
# (2026-11-10, ISTL-0796 run 2: «WARP увімкнено» was answered twice while dev still sent the Access login — the
# client was connected and the Access SESSION had expired; `warp-cli connect` does nothing for that).
#   vpn + WARP not connected → warp-off          vpn + WARP connected → access-login
# Whether WARP is connected: `warp-cli status` when it answers; from an agent's shell (no TTY) it only prints «accept
# the Terms of Service…» even while connected, and passing --accept-tos for the person is not ours to do — then the
# tunnel interface decides (CloudflareWARP exists = connected).
# DEV_ACCESS_STATE / DEV_ACCESS_WARP / DEV_ACCESS_IFACE (up|down) replace the probe, `warp-cli status` and the
# interface check (the selftest; nobody turns WARP off for it).
remote_access() {
  local st warp iface
  st="${DEV_ACCESS_STATE:-$(remote_state)}"
  [ "$st" = vpn ] || { echo "$st"; return; }
  if [ -n "${DEV_ACCESS_WARP+x}" ]; then warp="$DEV_ACCESS_WARP"
  else warp="$(timeout 3 warp-cli status 2>&1 </dev/null || true)"; fi
  iface="${DEV_ACCESS_IFACE:-$([ -e /sys/class/net/CloudflareWARP ] && echo up || echo down)}"
  case "$warp" in
    *Disconnected*|*Connecting*) echo warp-off ;;
    *Connected*) echo access-login ;;
    *) if [ "$iface" = up ]; then echo access-login; else echo warp-off; fi ;;
  esac
}
# remote_hint <warp-off|access-login|down> → what the person does about it, one line
remote_hint() {
  case "$1" in
    warp-off)     echo "WARP вимкнений → \`warp-cli connect\` (на свіжому демоні перша команда — \`warp-cli --accept-tos connect\`)" ;;
    access-login) echo "WARP увімкнений, але сесія Cloudflare Access прострочена → \`warp-cli debug access-reauth\` і вхід Google у браузері, що відкриється" ;;
    down)         echo "dev API не відповідає (не WARP: сервер лежить або нема мережі)" ;;
  esac
}
# The backend a ticket's serve talks to: worktree-serve.sh writes .worktrees/.serves/<KEY>.backend.
# No file = a serve started before the switch, when local was the only default.
serve_backend() {  # <KEY> → remote | local
  local b; b="$(cat "$ROOT/.worktrees/.serves/$1.backend" 2>/dev/null)"
  case "$b" in remote|local) echo "$b" ;; *) echo local ;; esac
}

# ── Monorepo service selection — only what the ticket needs, never the whole project ───────────────────
# `npm start` (dev/start.js) brings up EVERY service enabled in the person's dev/services.config.json —
# 20+ containers for a ticket that touches one. be-serve.sh starts a SELECTION instead: the infra from that
# config (swagger excluded), the core every login needs, the services named by --svc / --for, and
# search-service whenever the legacy BE runs (it calls :3002 for every lead search). The selection is
# recorded in $MONO_SEL, so the status tally judges what was asked for, not every container on disk.
MONO_SEL="$BE_STATE/mono-services"
MONO_CORE="api-gateway auth-service user-service setting-service"
mono_services_enabled() {  # the services start.js would start (mode ≠ false) and the infra minus swagger
  python3 -I - "$MONO_DIR/dev/services.config.json" <<'PY' 2>/dev/null
import json, sys
c = json.load(open(sys.argv[1]))
print(" ".join([i for i in c.get("infra", []) if i != "swagger"] + [k for k, v in c.get("services", {}).items() if v]))
PY
}
mono_infra() {
  python3 -I -c 'import json,sys; print(" ".join(i for i in json.load(open(sys.argv[1])).get("infra", []) if i != "swagger"))' \
    "$MONO_DIR/dev/services.config.json" 2>/dev/null
}
# A name, a short name or a gateway path prefix → the compose service (`lead` · `lead-service` ·
# `orders` → order-service). Prints nothing for a token no app answers to.
mono_svc_name() {  # <token>
  local t="${1%/}" s
  case "$t" in orders) t=order ;; esac
  for s in "$t" "$t-service"; do [ -d "$MONO_DIR/apps/$s" ] && { echo "$s"; return 0; }; done
  return 1
}
# The v2 services a ticket's FE diff calls: `/api/v2/<prefix>`, `baseUrlV2 + '/<prefix>'`,
# `${…baseUrlV2}/<prefix>` and `v2/<prefix>` in the lines the ticket added, plus plan.md — mapped through
# the gateway's own prefixes. A guess to start from: --svc adds what it misses.
mono_services_for() {  # <KEY>
  local wt="$ROOT/.worktrees/$1" plan="$ROOT/.claude/work/$1/plan.md" p s
  local base; base="$(git -C "$wt" merge-base origin/main HEAD 2>/dev/null)"
  { [ -n "$base" ] && git -C "$wt" diff "$base" -- 'src/*.ts' 2>/dev/null | grep -E '^\+' ; [ -f "$plan" ] && cat "$plan"; } \
    | grep -oE "(baseUrlV2[^/]{0,6}|api/v2|v2)/[a-z][a-z-]+" | sed -E 's#.*/##' | sort -u \
    | while read -r p; do s="$(mono_svc_name "$p")" && echo "$s"; done | sort -u | tr '\n' ' '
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
# Returns 1 when anything is down; silent + 0 when docker is unreachable or the project has no containers;
# one 🟤 line + 0 when none of them runs (a stopped stack is the resting state, not a list of failures).
# With a recorded selection only ITS containers count: a service nobody asked for is not "down".
mono_container_report() {
  local rows name svc state status total=0 bad=() last b svcs=() sel=""
  [ -f "$MONO_SEL" ] && sel=" $(cat "$MONO_SEL" 2>/dev/null) "
  rows="$(docker ps -a --filter "label=com.docker.compose.project=$MONO_PROJECT" \
            --format '{{.Names}}|{{.Label "com.docker.compose.service"}}|{{.State}}|{{.Status}}' 2>/dev/null)" || return 0
  [ -n "$rows" ] || return 0
  while IFS='|' read -r name svc state status; do
    [ -n "$name" ] && [ "$name" != "swagger" ] && [ "$svc" != "swagger" ] || continue
    [ -z "$sel" ] || [[ "$sel" == *" ${svc:-$name} "* ]] || continue
    total=$((total + 1))
    case "$state:$status" in
      running:*"(unhealthy)"*|exited:*|dead:*|restarting:*|created:*) bad+=("$name|${svc:-$name}|$status") ;;
    esac
  done <<<"$rows"
  (( total > 0 )) || return 0
  # Nothing running = a stopped stack, not 37 crashes: one quiet line (the 0/37 svc of 2026-10-19).
  if (( ${#bad[@]} == total )); then
    echo "🟤 monorepo containers — stopped ($total left on disk; be-stop.sh --mono removes them)"; return 0
  fi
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
  echo "     (cd \"$MONO_DIR\" && docker compose up -d $(printf '%s\n' "${svcs[@]}" | awk '!seen[$0]++' | tr '\n' ' '))"
  return 1
}
