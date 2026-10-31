#!/usr/bin/env bash
# be-serve.sh [--be] [--mono] [--for <KEY>] [--svc a,b] [--all-svc] [--swagger] [--sync] — bring up the
# SHARED local backend that a worktree served with `--local` talks to: legacy BE on :3000 (v1 /api) +
# NestJS monorepo on :3001 (v2 /api/v2). Both against the shared stl-dev Mongo.
#
#   - ON DEMAND ONLY (2026-10-19): the default serve target is the remote dev API (be-lib § Remote dev);
#     the local backend comes up only when a ticket needs it — a BE change not deployed on dev, BE logs,
#     a BE debug session — never "just in case".
#   - ONLY THE NEEDED SERVICES: the monorepo starts the selection of be-lib § Monorepo service selection —
#     infra + core + `--svc` + the v2 services `--for <KEY>` finds in the ticket's diff and plan (+
#     search-service with the legacy BE). The monorepo's own dev/start.js still runs (override, ECR
#     images); lib/docker-shim narrows its one `compose up`. `--all-svc` = every enabled service, as
#     `npm start` alone would. A running selection is extended, never shrunk.
#
#   - IDEMPOTENT: a service already answering HTTP on its port is left running (never double-started).
#     A nodemon still alive in the BE repo with its app crashed (port free) is REPORTED, not joined by a
#     second nodemon (2026-10-06): two watchers on one repo fight over :3000 on every reload.
#   - HEALTH ≠ port: readiness is an HTTP probe on a route that proves the app (backend_healthy +
#     be-lib's *_HEALTH_PATH — v1 hits Mongo, v2/search hit terminus /health/ready), so we don't
#     green-light a docker-proxy, a catch-all 404, or a BE that listens with no DB behind it.
#   - REPORTS, NEVER REPAIRS, what it finds next to a running stack: a BE checkout behind origin/dev
#     (🟠 + `--sync` hint — no auto-sync) and exited/unhealthy monorepo containers (no `up -d`: one that
#     crashed on its own config would crash again). Both in the already-up AND the fresh-start path.
#   - FOREIGN-SAFE: refuses to claim a :3000 held by a process that isn't the BE repo (NEEDS-DECISION).
#   - Detaches each service with setsid (own session, so a caller's process group / background task
#     can't take it down; stdio → logfile under .worktrees/.be/, the lock fd closed) and records a
#     deterministic pid, under a flock so two concurrent runs can't double-start. RETURNS with a
#     snapshot; it does not stay attached.
#   - START BOTH, THEN PROBE: the legacy BE is launched, then the monorepo (ECR login + compose) while
#     the BE boots, then ONE joint health loop waits for whatever was started — instead of
#     start→wait→start→wait. Stage timestamps go to .worktrees/.be/serve-times.log (ISO, append-only)
#     so a slow start can be attributed (SSO refresh · image pull · app boot) after the fact.
#   - Default (no flag) = legacy BE + monorepo. --be / --mono select one. --sync fast-forwards the
#     repos first — INSIDE the flock (a concurrent serve must not start the BE mid-pull). --swagger is ADDITIVE and OPT-IN: the swagger-ui docs container (:8080) is not part
#     of the default stack (nobody drives it during FE work), so ask for it explicitly when you do.
set -uo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/be-lib.sh"

DO_BE=0; DO_MONO=0; DO_SWAGGER=0; DO_SYNC=0; SVC_ARG=""; FOR_KEY=""; ALL_SVC=0
USAGE="usage: be-serve.sh [--be] [--mono] [--for <KEY>] [--svc a,b] [--all-svc] [--swagger] [--sync]"
while [ $# -gt 0 ]; do
  case "$1" in
    --be)            DO_BE=1 ;;
    --mono|--monorepo) DO_MONO=1 ;;
    --swagger|--docs) DO_SWAGGER=1 ;;
    --sync)          DO_SYNC=1 ;;
    --svc)           SVC_ARG="${SVC_ARG:+$SVC_ARG,}${2:?--svc needs a list}"; shift ;;
    --svc=*)         SVC_ARG="${SVC_ARG:+$SVC_ARG,}${1#--svc=}" ;;
    --for)           FOR_KEY="${2:?--for needs a KEY}"; shift ;;
    --for=*)         FOR_KEY="${1#--for=}" ;;
    --all-svc)       ALL_SVC=1 ;;
    *) echo "unknown arg: $1  ($USAGE)" >&2; exit 2 ;;
  esac
  shift
done
# No app selector → the default pair. --swagger alone counts as a selector (it must NOT drag the whole
# backend up as a side effect), but it is never implied by the default. A service list implies --mono.
[ -n "$SVC_ARG" ] && DO_MONO=1
(( DO_BE || DO_MONO || DO_SWAGGER )) || { DO_BE=1; DO_MONO=1; }

# ── The monorepo selection (be-lib § Monorepo service selection) ───────────────────────────────────
SEL=""; SKIPPED=""
if (( DO_MONO )) && (( ! ALL_SVC )) && [ -f "$MONO_DIR/dev/services.config.json" ]; then
  want="$(mono_infra) $MONO_CORE"
  (( DO_BE )) && want="$want search-service"
  [ -n "$FOR_KEY" ] && want="$want $(mono_services_for "$FOR_KEY")"
  for t in ${SVC_ARG//,/ }; do
    n="$(mono_svc_name "$t")" && want="$want $n" || echo "🟤 --svc $t: no app answers to it in $MONO_DIR/apps — ignored"
  done
  # extend a RUNNING selection, never shrink it; a file left by a stack stopped outside be-stop.sh is stale
  [ -f "$MONO_SEL" ] && port_listening "$MONO_PORT" && want="$want $(cat "$MONO_SEL" 2>/dev/null)"
  enabled=" $(mono_services_enabled) "
  for s in $(tr ' ' '\n' <<<"$want" | awk 'NF && !seen[$0]++'); do
    if [[ "$enabled" == *" $s "* ]]; then SEL="$SEL $s"; else SKIPPED="$SKIPPED $s"; fi
  done
  SEL="${SEL# }"
fi

mkdir -p "$BE_STATE"

# Serialize start attempts so two concurrent be-serve runs can't both pass the port check and
# double-start (mirrors worktree-serve.sh's flock discipline). be-stop.sh takes the same lock.
exec 8>"$(lock_path be-serve)"; flock 8   # children close fd 8 — a surviving nodemon must not hold the lock
(( DO_SYNC )) && bash "$SDIR/be-sync.sh" 8>&-

TIMES="$BE_STATE/serve-times.log"
T0=$(date +%s)
stamp() { printf '%s %s\n' "$(date -Is)" "$*" >>"$TIMES" 2>/dev/null || true; }   # <stage text>
stamp "be-serve start (args: ${*:-default})"
BE_STARTED=0; MONO_STARTED=0; BE_SEEN=0; MONO_SEEN=0   # SEEN = found running or launched → report its freshness

# ── Legacy BE (:3000) — nodemon daemonized; index.js reads $PORT ─────────────────────────────
if (( DO_BE )); then
  if port_listening "$BE_PORT"; then
    owner="$(port_owner "$BE_PORT" "$BE_DIR")"   # settles a nodemon reload (after --sync's pull) before judging
    case "$owner" in
      ours|reloading)
        BE_SEEN=1
        if [ "$owner" = reloading ]; then
          echo "🔵 legacy BE is reloading on :$BE_PORT (nodemon after the pull) — waiting up to 20 s"
          wait_healthy "$BE_PORT" "$BE_HEALTH_PATH" 20 || true
        fi
        if backend_healthy "$BE_PORT" "$BE_HEALTH_PATH"; then
          echo "🟢 legacy BE already up on :$BE_PORT (left running, pid $(port_pid "$BE_PORT"))"
        else
          mongo_err="$(be_log_mongo_error)"
          echo "🟠 legacy BE is listening on :$BE_PORT but $BE_HEALTH_PATH isn't answering — Mongo not connected?${mongo_err:+ be.log: $mongo_err} Left running. Tail: $BE_LOG"
        fi ;;
      foreign|unreadable)
        pp="$(port_pid "$BE_PORT")"
        echo "🟤 NEEDS-DECISION: :$BE_PORT is held by a FOREIGN process (pid ${pp:-unreadable, another user?}, cwd $(pid_cwd "$pp")) — not the BE repo."
        echo "    Free it (fuser -k $BE_PORT/tcp) or set ISTL_BE_PORT, then re-run. Not touching it." ;;
      *)
        echo "🟠 :$BE_PORT was listening but no process owned it for ~5 s and no BE nodemon is alive — a listener dying? Re-run be-serve.sh in a moment." ;;
    esac
  elif nm="$(be_nodemon_pids | tr '\n' ' ')"; [ -n "${nm// }" ]; then
    # nodemon outlived its app ("app crashed - waiting for file changes"): a second nodemon would race it.
    BE_SEEN=1
    echo "🟠 legacy BE: nodemon is alive in $BE_DIR (pid ${nm% }) but :$BE_PORT is unbound — the app crashed. NOT starting a second one."
    echo "    Tail: $BE_LOG   ·   restart: bash .claude/scripts/env/be-stop.sh --be && /dev-be-serve --be"
  elif [ ! -d "$BE_DIR" ]; then
    echo "🟤 legacy BE: no repo at $BE_DIR — set ISTL_BE_DIR — skipped"
  elif [ ! -f "$BE_DIR/.env" ]; then
    echo "🟤 legacy BE: $BE_DIR/.env missing — create it (MONGO_URI→stl-dev + secrets) — skipped"
  else
    echo "→ starting legacy BE on :$BE_PORT  (PORT=$BE_PORT npm run server)  log: $BE_LOG"
    # exec setsid in the subshell keeps $! = the service pid (setsid doesn't fork: the subshell isn't a group leader).
    ( cd "$BE_DIR" && exec setsid env PORT="$BE_PORT" npm run server ) </dev/null >"$BE_LOG" 2>&1 8>&- &
    echo $! >"$BE_PID"
    BE_STARTED=1; BE_SEEN=1; stamp "legacy BE launched (pid $(cat "$BE_PID" 2>/dev/null))"
  fi
fi

# ── Monorepo (:3001) — `npm start` brings up docker compose; gateway host-maps to :3001 ──────
for s in $SKIPPED; do echo "🟤 $s: off (false) in the monorepo's dev/services.config.json — your file; enable it there to start it"; done
# A selection with a service not running yet goes through the start below even with the gateway up.
SEL_MISSING=""; (( ALL_SVC )) && SEL_MISSING="all"
if [ -n "$SEL" ] && docker_up; then
  running=" $(docker ps --filter "label=com.docker.compose.project=$MONO_PROJECT" --format '{{.Label "com.docker.compose.service"}}' 2>/dev/null | tr '\n' ' ') "
  for s in $SEL; do [[ "$running" == *" $s "* ]] || SEL_MISSING="$SEL_MISSING $s"; done
fi
if (( DO_MONO )); then
  if [ -z "$SEL_MISSING" ] && backend_healthy "$MONO_PORT" "$MONO_HEALTH_PATH"; then
    MONO_SEEN=1
    echo "🟢 monorepo gateway already answering on :$MONO_PORT (left running)"
  elif [ -z "$SEL_MISSING" ] && port_listening "$MONO_PORT"; then
    MONO_SEEN=1
    echo "🟠 :$MONO_PORT is bound (docker-proxy) but the gateway isn't ready ($MONO_HEALTH_PATH) — still booting or crash-looping. Tail: $MONO_LOG"
  elif [ ! -d "$MONO_DIR" ]; then
    echo "🟤 monorepo: no repo at $MONO_DIR — set ISTL_MONO_DIR — skipped"
  elif ! docker_up; then
    echo "🟤 monorepo: docker daemon not reachable — start Docker, then re-run — skipped"
  elif [ ! -f "$MONO_DIR/dev/services.config.json" ]; then
    echo "🟤 monorepo: dev/services.config.json missing — copy dev/example-services.config.json — skipped"
  elif stamp "monorepo: ECR login check"; ecr_rc=0; bash "$SDIR/be-ecr-login.sh" 8>&- || ecr_rc=$?; [ "$ecr_rc" -ne 0 ]; then
    # compose pulls private ECR images — no fresh docker login, no stack. rc is captured before the
    # test (a `! cmd` would reset $? to 0); 3 = the SSO session needs a human refresh.
    if [ "$ecr_rc" = 3 ]; then
      echo "🟠 monorepo: ECR login needs an AWS SSO refresh (see above) — skipped until you log in."
    else
      echo "🟤 monorepo: ECR login unavailable (rc=$ecr_rc, see above) — skipped."
    fi
  else
    if [ -n "$SEL" ]; then
      echo "→ starting monorepo on :$MONO_PORT — only: $SEL  log: $MONO_LOG"
      printf '%s\n' "$SEL" >"$MONO_SEL"
      # `up` only what is missing: with pull_policy always, naming a running service would recreate it
      only="$SEL"; [ -n "$SEL_MISSING" ] && [ "$SEL_MISSING" != all ] && only="${SEL_MISSING# }"
      shim=(env PATH="$SDIR/../lib/docker-shim:$PATH" ISTL_REAL_DOCKER="$(command -v docker)" ISTL_MONO_ONLY="$only")
    else
      echo "→ starting monorepo on :$MONO_PORT — every enabled service (npm start)  log: $MONO_LOG"
      rm -f "$MONO_SEL"; shim=(env)
    fi
    echo "   first run pulls/builds images — this can take a few minutes."
    # docker compose detaches (up -d), so there is no long-lived pid to track — don't write one.
    ( cd "$MONO_DIR" && exec setsid "${shim[@]}" npm start ) </dev/null >"$MONO_LOG" 2>&1 8>&- &
    MONO_STARTED=1; MONO_SEEN=1; stamp "monorepo launched (npm start)"
  fi
fi

# ── Joint health wait — both services boot concurrently; one loop, ≤45 s wall ─────────────────
# (was 30 s per service, back to back; the joint budget covers both without doubling the wait)
if (( BE_STARTED || MONO_STARTED )); then
  be_ok=0; mono_ok=0
  for _ in $(seq 1 45); do
    (( BE_STARTED && !be_ok ))     && backend_healthy "$BE_PORT" "$BE_HEALTH_PATH"     && { be_ok=1;   stamp "legacy BE healthy"; }
    (( MONO_STARTED && !mono_ok )) && backend_healthy "$MONO_PORT" "$MONO_HEALTH_PATH" && { mono_ok=1; stamp "monorepo healthy"; }
    (( (!BE_STARTED || be_ok) && (!MONO_STARTED || mono_ok) )) && break
    sleep 1
  done
  if (( BE_STARTED )); then
    if (( be_ok )); then
      echo "🟢 legacy BE up + answering /api on :$BE_PORT (Mongo connected)  (pid $(cat "$BE_PID" 2>/dev/null))"
    elif backend_answering "$BE_PORT" "$BE_ALIVE_PATH"; then
      mongo_err="$(be_log_mongo_error)"
      echo "🟠 legacy BE is listening on :$BE_PORT but $BE_HEALTH_PATH isn't answering — Mongo not connected?${mongo_err:+ be.log: $mongo_err} Tail: $BE_LOG"
    else
      echo "🟠 legacy BE not answering on :$BE_PORT yet — still booting or errored. Tail: $BE_LOG"
    fi
  fi
  if (( MONO_STARTED )); then
    if (( mono_ok )); then
      echo "🟢 monorepo gateway up + ready on :$MONO_PORT (/api/v2)"
    else
      echo "🟠 monorepo still coming up — gateway not ready ($MONO_HEALTH_PATH) on :$MONO_PORT yet (images may be building)."
      echo "    Watch:  tail -f $MONO_LOG   ·   re-check:  bash .claude/scripts/env/be-status.sh"
    fi
  fi
fi

# ── What a running stack can still hide — reported, never repaired ─────────────────────────────
# After the health wait, so a fresh start's containers had their chance to come up. Only 🟠 lines
# print (a fresh, all-running stack adds nothing); the full picture is be-status.sh.
if (( MONO_SEEN )) && docker_up; then
  cr="$(mono_container_report)" || echo "$cr"
fi
if (( BE_SEEN )); then fr="$(repo_freshness "ispeedtolead-be" "$BE_DIR")" || echo "$fr"; fi
if (( MONO_SEEN )); then fr="$(repo_freshness "istl-monorepo" "$MONO_DIR")" || echo "$fr"; fi

# ── Swagger UI (:8080) — OPT-IN docs container, never started by the default run ──────────────
# It lives in the monorepo's docker-compose.yml but was removed from dev/services.config.json's
# `infra` list, so `npm start` no longer creates it. Bring it up on its own here (plain `docker
# compose up -d swagger`: the default file discovery + project name match how the rest of the stack
# was created, so it joins that same project instead of forking a second one).
if (( DO_SWAGGER )); then
  if port_listening "$SWAGGER_PORT"; then
    echo "🟢 swagger already up on :$SWAGGER_PORT  (http://localhost:$SWAGGER_PORT/swagger)"
  elif [ ! -d "$MONO_DIR" ]; then
    echo "🟤 swagger: no monorepo at $MONO_DIR — set ISTL_MONO_DIR — skipped"
  elif ! docker_up; then
    echo "🟤 swagger: docker daemon not reachable — start Docker, then re-run — skipped"
  else
    echo "→ starting swagger docs on :$SWAGGER_PORT  (docker compose up -d swagger)"
    if ( cd "$MONO_DIR" && docker compose up -d swagger ) >>"$MONO_LOG" 2>&1 8>&-; then
      for _ in $(seq 1 15); do port_listening "$SWAGGER_PORT" && break; sleep 1; done
      if port_listening "$SWAGGER_PORT"; then
        echo "🟢 swagger up  (http://localhost:$SWAGGER_PORT/swagger)"
      else
        echo "🟠 swagger container created but :$SWAGGER_PORT isn't bound yet. Tail: $MONO_LOG"
      fi
    else
      echo "🟠 swagger: docker compose up failed — tail $MONO_LOG"
    fi
    echo "   (stop it again with be-stop.sh --swagger — it is not part of the default stack)"
  fi
fi

stamp "be-serve done ($(( $(date +%s) - T0 ))s)"
flock -u 8
echo "— serve the FE against this with:  /dev-serve <KEY> --local   (the default serve is remote dev)"
exit 0
