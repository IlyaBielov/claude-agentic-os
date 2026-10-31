#!/usr/bin/env bash
# claude-be-index.sh — index the backend's live API contract (the v2 gateway's OpenAPI) into .claude/project.db.
#
# Thin wrapper over claude-be-index.py, which discovers the services from the monorepo checkout, fetches
# each one's OpenAPI from the live gateway (:3001/api/v2/<svc>/doc-json) in parallel and refreshes the be_*
# tables per service: a compose-listed service that didn't answer is named and its earlier rows are kept
# (meta be_stale_services). A source that does not answer is a clean no-op with a message.
#
# Source, first that applies: ISTL_BE_OPENAPI (a full …/api/v2 URL) · the local gateway :3001 when it answers
# · remote dev — baseUrlV2 of the FE repo's environment.dev.ts on origin/main (2026-10-19 the BE target is remote
# dev and agents never run a BE; this only GETs /api/v2/<svc>/doc-json — reading, never starting anything).
#
# Usage:  claude-be-index.sh        (paths/ports overridable via ISTL_MONO_DIR / ISTL_MONO_PORT)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SCRIPT_DIR/../lib/ws.sh"
ROOT="$(ws_root)"
command -v python3 >/dev/null 2>&1 || { echo "be-index: python3 required" >&2; exit 1; }

# same lock as claude-reseed.sh: its copy-and-swap would otherwise drop a BE layer written mid-build
exec 9>"$(lock_path project-db)"; flock 9
PORT="${ISTL_MONO_PORT:-3001}"
BASE="${ISTL_BE_OPENAPI:-}"
if [ -z "$BASE" ] && ! curl -s -o /dev/null -m 3 "http://localhost:$PORT/api/v2"; then
  FE="$(fe_repo 2>/dev/null)" && BASE="$(git -C "$FE" show "origin/main:src/environments/environment.dev.ts" 2>/dev/null \
    | sed -n "s/.*baseUrlV2:[[:space:]]*['\"]\([^'\"]*\)['\"].*/\1/p" | head -1)" || BASE=""
fi
python3 "$SCRIPT_DIR/claude-be-index.py" --db "$ROOT/.claude/project.db" \
  --port "$PORT" ${BASE:+--base "$BASE"} --mono-dir "${ISTL_MONO_DIR:-$ROOT/istl-monorepo}"
