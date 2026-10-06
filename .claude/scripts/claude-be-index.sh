#!/usr/bin/env bash
# claude-be-index.sh — index the LOCAL backend's live API contract into .claude/project.db.
#
# Thin wrapper over claude-be-index.py, which discovers the services from the monorepo checkout, fetches
# each one's OpenAPI from the live gateway (:3001/api/v2/<svc>/doc-json) in parallel and refreshes the be_*
# tables per service: a compose-listed service that didn't answer is named and its earlier rows are kept
# (meta be_stale_services). Needs the local BE up (/dev-be-serve); a down BE is a clean no-op with a message.
#
# Usage:  claude-be-index.sh        (paths/ports overridable via ISTL_MONO_DIR / ISTL_MONO_PORT)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SCRIPT_DIR/lib/ws.sh"
ROOT="$(ws_root)"
command -v python3 >/dev/null 2>&1 || { echo "be-index: python3 required" >&2; exit 1; }

# same lock as claude-reseed.sh: its copy-and-swap would otherwise drop a BE layer written mid-build
exec 9>"$(lock_path project-db)"; flock 9
python3 "$SCRIPT_DIR/claude-be-index.py" --db "$ROOT/.claude/project.db" \
  --port "${ISTL_MONO_PORT:-3001}" --mono-dir "${ISTL_MONO_DIR:-$ROOT/istl-monorepo}"
