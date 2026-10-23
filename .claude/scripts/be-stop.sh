#!/usr/bin/env bash
# be-stop.sh [--be] [--mono] [--swagger] — stop the SHARED local backend. Default (no flag) = the
# legacy BE + the monorepo (which takes the opt-in swagger container down with it, if it was up).
# Legacy BE: kill the RESPAWNER (nodemon) FIRST — otherwise killing the node child first just makes
# nodemon respawn it in the gap — then the tracked pid, then anything still on :3000 (but only if
# it's the BE repo, never a foreign squatter), then re-probe and report honestly. Monorepo: `npm
# stop` (docker compose down), then re-probe. Always exits 0 — "nothing to stop" is success.
#
# Holds be-serve.sh's flock (2026-10-06): a stop racing a start used to kill a half-launched BE, or
# let the start's port check pass mid-stop. The tracked pid is trusted only via be_pid_alive (alive AND
# cwd'd in the BE repo) — a recycled pid after a reboot/crash belongs to someone else, never killed.
set -uo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/be-lib.sh"

DO_BE=0; DO_MONO=0; DO_SWAGGER=0
for a in "$@"; do
  case "$a" in
    --be)              DO_BE=1 ;;
    --mono|--monorepo) DO_MONO=1 ;;
    --swagger|--docs)  DO_SWAGGER=1 ;;
    *) echo "unknown arg: $a  (usage: be-stop.sh [--be] [--mono] [--swagger])" >&2; exit 2 ;;
  esac
done
# --swagger alone = take ONLY the docs container down (leave the backend serving).
(( DO_BE || DO_MONO || DO_SWAGGER )) || { DO_BE=1; DO_MONO=1; }

# Same lock as be-serve.sh. Bounded: a start can legitimately hold it for its ≤45 s health wait plus an
# ECR login, but a wedged one must not hang the stop forever.
exec 8>"$(lock_path be-serve)"
flock -w 180 8 || { echo "🟠 be-stop: be-serve lock still held after 180 s (a start in flight?) — nothing stopped; re-run"; exit 0; }

# ── Legacy BE (:3000) ─────────────────────────────────────────────────────────────────────
if (( DO_BE )); then
  killed=0
  # 1) the nodemon watcher(s) rooted in the BE repo — kill the respawner BEFORE its child.
  for p in $(be_nodemon_pids); do kill "$p" 2>/dev/null && killed=1; done
  # 2) the tracked pid + its child (npm/sh → node index) — only while it is still OUR process.
  if be_pid_alive; then
    pid="$(cat "$BE_PID" 2>/dev/null)"
    pkill -P "$pid" 2>/dev/null && killed=1
    kill "$pid" 2>/dev/null && killed=1
  fi
  # 3) whatever still holds :3000 — but ONLY if it's the BE repo, never a foreign process.
  if port_listening "$BE_PORT"; then
    case "$(port_owner "$BE_PORT" "$BE_DIR")" in
      ours) fuser -k "$BE_PORT/tcp" >/dev/null 2>&1 && killed=1 ;;
      foreign|unreadable) pp="$(port_pid "$BE_PORT")"; echo "⚠ :$BE_PORT held by a FOREIGN process (pid ${pp:-unreadable}, cwd $(pid_cwd "$pp")) — NOT killing it." ;;
      *) ;;                                                                     # nobody owns it any more
    esac
  fi
  rm -f "$BE_PID"
  # 4) honest re-probe.
  if port_listening "$BE_PORT"; then
    echo "🟠 legacy BE: :$BE_PORT still occupied after stop — check pid $(port_pid "$BE_PORT") (cwd $(pid_cwd "$(port_pid "$BE_PORT")"))"
  elif [ "$killed" = 1 ]; then
    echo "✓ stopped legacy BE (:$BE_PORT)"
  else
    echo "legacy BE: nothing running on :$BE_PORT"
  fi
fi

# ── Swagger UI (:8080) — the opt-in docs container, on its own ──────────────────────────────
# REMOVE it (compose rm -sf), don't just stop it: a stopped-but-present container still shows in
# `docker ps -a` and would sit in the status row's N/M svc tally as a permanently "down" service.
if (( DO_SWAGGER )); then
  if [ ! -d "$MONO_DIR" ]; then
    echo "swagger: no monorepo at $MONO_DIR — nothing to stop"
  elif ! docker_up; then
    echo "swagger: docker daemon not reachable — nothing to stop"
  elif ! swagger_container_exists; then
    echo "swagger: no container (it is opt-in — /dev-be-serve --swagger starts it)"
  else
    ( cd "$MONO_DIR" && docker compose rm -sf swagger ) >>"$MONO_LOG" 2>&1 8>&- || true
    if port_listening "$SWAGGER_PORT"; then
      echo "🟠 swagger: :$SWAGGER_PORT still bound after removal — check: docker ps -a | grep swagger"
    else
      echo "✓ stopped + removed swagger (:$SWAGGER_PORT)"
    fi
  fi
fi

# ── Monorepo (:3001) — its own stop script owns docker compose down ─────────────────────────
if (( DO_MONO )); then
  if [ -d "$MONO_DIR" ]; then
    echo "→ monorepo: npm stop (docker compose down)"
    ( cd "$MONO_DIR" && npm stop >>"$MONO_LOG" 2>&1 ) 8>&- || true
    rm -f "$MONO_SEL"
    # Honest re-probe — `npm stop` may use a narrower compose-file set than `npm start`, so don't
    # claim success blindly; report what's still listening.
    if port_listening "$MONO_PORT"; then
      echo "🟠 monorepo: :$MONO_PORT still bound after npm stop — some compose services may not be in stop's file set. Check: docker compose -p <proj> ps"
    else
      echo "✓ stopped monorepo (:$MONO_PORT)"
    fi
  else
    echo "monorepo: no repo at $MONO_DIR — nothing to stop"
  fi
fi
exit 0
