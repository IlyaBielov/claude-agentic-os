#!/usr/bin/env bash
# be-status.sh — human-readable health of the SHARED local backend: legacy BE (:3000 v1),
# monorepo gateway (:3001 v2), the search-service dependency (:3002), rabbitmq (:5672), the opt-in
# swagger docs (:8080), + docker reachability, the monorepo's containers, and how fresh the two BE
# checkouts are. v1/v2/search use an HTTP READINESS probe on a route that proves the app (be-lib.sh
# § HTTP readiness — not the API base, whose catch-all 404 answers even with no DB); rabbit/swagger
# use a timed TCP probe. Read-only (no fetch, no docker writes); always exits 0. Backs be-serve's snapshot.
#
# Swagger is OPT-IN (2026-08-27) — off is its RESTING STATE, not a fault, so its row says "off
# (opt-in)" and never reads as something to repair. It is also excluded from the "is the backend
# healthy" judgement: only v1/v2/search/rabbit/docker speak to that.
#
# search-service (:3002) was ADDED 2026-09-01 because its absence produced the worst kind of status:
# a GREEN one. The legacy BE answers /api perfectly while every lead-search path 500s with
# `connect ECONNREFUSED 127.0.0.1:3002`, so a verify run on /leads fails for a reason the health
# check swore was fine. A dependency that can silently break a whole page belongs in the tally.
#
# Added 2026-10-06, same false-green family: (1) the repos block — branch + behind/ahead vs
# origin/<branch> from LOCAL refs (the BE sat 71 commits behind origin/dev, unseen); (2) the containers
# block — an `Exited (1)` monorepo service behind a healthy gateway, with its last log line (filtered:
# a line that could carry a credential or an env assignment is never printed).
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/be-lib.sh"

# each HTTP probe can take up to 2 s — probe once, reuse the answer
V1_OK=0;  backend_healthy "$BE_PORT"     "$BE_HEALTH_PATH"     && V1_OK=1
V2_OK=0;  backend_healthy "$MONO_PORT"   "$MONO_HEALTH_PATH"   && V2_OK=1
SRCH_OK=0; backend_healthy "$SEARCH_PORT" "$SEARCH_HEALTH_PATH" && SRCH_OK=1

http_row() {  # <label> <port> <healthy 0|1> <liveness path> <what "alive but not ready" means>
  if [ "$3" = 1 ]; then echo "🟢 $1 :$2 (answering)"
  elif backend_answering "$2" "$4"; then echo "🟠 $1 :$2 (process answers, but $5)"
  elif port_listening "$2"; then echo "🟠 $1 :$2 (port bound but not answering — booting/crash-loop?)"
  else echo "🟤 $1 :$2 (down)"; fi
}
tcp_row() {  # <label> <port>
  if port_listening "$2"; then echo "🟢 $1 :$2"; else echo "🟤 $1 :$2 (down)"; fi
}
# Opt-in service: down is expected. Distinguish "never started" from "started and gone" so a real
# crash is still visible instead of being flattened into the same quiet line.
optin_row() {  # <label> <port> <how-to-start>
  if port_listening "$2"; then echo "🟢 $1 :$2"
  elif swagger_container_exists; then echo "🟠 $1 :$2 (container exists but port not bound — crashed?)"
  else echo "🟤 $1 :$2 (off — opt-in: $3)"; fi
}

MONGO_ERR="$(be_log_mongo_error)"
echo "Local backend (shared singletons → stl-dev):"
http_row "legacy BE   v1  /api        " "$BE_PORT"     "$V1_OK"   "$BE_ALIVE_PATH" \
  "Mongo doesn't — $BE_HEALTH_PATH timed out${MONGO_ERR:+; be.log: $MONGO_ERR}"
http_row "monorepo    v2  /api/v2     " "$MONO_PORT"   "$V2_OK"   "/health/live" "$MONO_HEALTH_PATH is not ready"
tcp_row  "rabbitmq    (bus)           " "$RABBIT_PORT"
http_row "search-svc  (v1 lead search)" "$SEARCH_PORT" "$SRCH_OK" "/health/live" \
  "its search backend isn't ready ($SEARCH_HEALTH_PATH)"
optin_row "swagger     (docs, opt-in)  " "$SWAGGER_PORT" "/dev-be-serve --swagger"
if docker_up; then
  echo "🟢 docker daemon reachable"
  mono_container_report
else
  echo "🟤 docker daemon not reachable"
fi

# The false-green guard: v1 answering while its search dependency is not is exactly the state that
# makes /leads unverifiable, so name the symptom instead of leaving a green row to be misread.
if [ "$V1_OK" = 1 ] && [ "$SRCH_OK" = 0 ]; then
  echo "   ⚠ v1 is answering but search-service :$SEARCH_PORT is NOT ready — /leads and every lead-search"
  echo "     path will 500. This is NOT a healthy backend; start the monorepo"
  echo "     containers (/dev-be-serve --mono) or check that one container (plain 'docker ps', active context)."
fi

# BE pid note: distinguish "up via us" from a foreign process squatting on :3000, and name the
# nodemon-survived-a-crash state (watcher alive, app dead, port free) instead of calling it "down".
if be_pid_alive; then echo "   legacy BE pid $(cat "$BE_PID" 2>/dev/null) (ours) · log $BE_LOG"
elif port_listening "$BE_PORT" && ! port_owned_by "$BE_PORT" "$BE_DIR"; then
  pp="$(port_pid "$BE_PORT")"; echo "   ⚠ :$BE_PORT is held by a non-BE process (pid $pp, cwd $(pid_cwd "$pp"))"
fi
if ! port_listening "$BE_PORT"; then
  nm="$(be_nodemon_pids | tr '\n' ' ')"
  [ -n "${nm// }" ] && echo "   ⚠ nodemon is alive in the BE repo (pid ${nm% }) but :$BE_PORT is unbound — the app crashed. Tail $BE_LOG; restart: be-stop.sh --be && /dev-be-serve --be"
fi

echo "BE checkouts (local refs — no fetch):"
repo_freshness "ispeedtolead-be" "$BE_DIR"
repo_freshness "istl-monorepo  " "$MONO_DIR"
exit 0
