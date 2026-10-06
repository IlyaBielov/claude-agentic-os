#!/usr/bin/env bash
# be-status.sh — human-readable health of the SHARED local backend: legacy BE (:3000 v1),
# monorepo gateway (:3001 v2), the search-service dependency (:3002), rabbitmq (:5672), the opt-in
# swagger docs (:8080), + docker reachability. v1/v2 use an HTTP probe (real "answering?" signal, not docker-proxy false-green);
# rabbit/swagger use a timed TCP probe. Read-only; always exits 0. Backs
# be-serve's snapshot.
#
# Swagger is OPT-IN (2026-08-27) — off is its RESTING STATE, not a fault, so its row says "off
# (opt-in)" and never reads as something to repair. It is also excluded from the "is the backend
# healthy" judgement: only v1/v2/search/rabbit/docker speak to that.
#
# search-service (:3002) was ADDED 2026-09-01 because its absence produced the worst kind of status:
# a GREEN one. The legacy BE answers /api perfectly while every lead-search path 500s with
# `connect ECONNREFUSED 127.0.0.1:3002`, so a verify run on /leads fails for a reason the health
# check swore was fine. A dependency that can silently break a whole page belongs in the tally.
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/be-lib.sh"

# each HTTP probe can take up to 2 s — probe once, reuse the answer
V1_OK=0;  backend_healthy "$BE_PORT" "/api"       && V1_OK=1
V2_OK=0;  backend_healthy "$MONO_PORT" "/api/v2"  && V2_OK=1
SRCH_OK=0; backend_healthy "$SEARCH_PORT" "/"     && SRCH_OK=1

http_row() {  # <label> <port> <healthy 0|1>
  if [ "$3" = 1 ]; then echo "🟢 $1 :$2 (answering)"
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

echo "Local backend (shared singletons → stl-dev):"
http_row "legacy BE   v1  /api        " "$BE_PORT"     "$V1_OK"
http_row "monorepo    v2  /api/v2     " "$MONO_PORT"   "$V2_OK"
tcp_row  "rabbitmq    (bus)           " "$RABBIT_PORT"
http_row "search-svc  (v1 lead search)" "$SEARCH_PORT" "$SRCH_OK"
optin_row "swagger     (docs, opt-in)  " "$SWAGGER_PORT" "/dev-be-serve --swagger"
if docker_up; then echo "🟢 docker daemon reachable"; else echo "🟤 docker daemon not reachable"; fi

# The false-green guard: v1 answering while its search dependency is not is exactly the state that
# makes /leads unverifiable, so name the symptom instead of leaving a green row to be misread.
if [ "$V1_OK" = 1 ] && [ "$SRCH_OK" = 0 ]; then
  echo "   ⚠ v1 is answering but search-service :$SEARCH_PORT is NOT — /leads and every lead-search"
  echo "     path will 500 (ECONNREFUSED). This is NOT a healthy backend; start the monorepo"
  echo "     containers (/dev-be-serve --mono) or check that one container (plain 'docker ps', active context)."
fi

# BE pid note: distinguish "up via us" from a foreign process squatting on :3000.
if be_pid_alive; then echo "   legacy BE pid $(cat "$BE_PID" 2>/dev/null) (ours) · log $BE_LOG"
elif port_listening "$BE_PORT" && ! port_owned_by "$BE_PORT" "$BE_DIR"; then
  pp="$(port_pid "$BE_PORT")"; echo "   ⚠ :$BE_PORT is held by a non-BE process (pid $pp, cwd $(pid_cwd "$pp"))"
fi
exit 0
