#!/usr/bin/env bash
# claude-reseed.sh — build the FE project index (.claude/project.db) via claude-reseed.py.
#
# WHAT is indexed: origin/main — the base every ticket branch is cut from — read straight out of git
# (`git archive` into a temp dir, deleted afterwards). No extra worktree, and the user's FE checkout (its
# files, its branch) is never touched; the repo is discovered at runtime (lib/ws.sh fe_repo), never
# hardcoded. A full scan takes seconds, so there is no incremental mode: the run is skipped only when
# origin/main AND the parser are both unchanged since the last build.
#
# Usage:
#   claude-reseed.sh [--full] [--no-fetch]   shared index of origin/main (--full: rebuild even if current;
#                                            --no-fetch: the caller already fetched — /dev-research runs
#                                            this right after git-context.sh, so two fetches never race)
#   claude-reseed.sh --repo <dir> [--db <p>] index <dir>'s files AS THEY ARE (e.g. a ticket worktree with
#                                            its uncommitted work) into a SEPARATE db — default
#                                            .claude/work/<basename dir>/project.db — never the shared one.
#                                            Query it with  CLAUDE_DB=<p> claude-db.sh …
set -euo pipefail

FULL=0; FETCH=1; REPO_OVERRIDE=""; DB_OVERRIDE=""
while [ $# -gt 0 ]; do case "$1" in
  --full) FULL=1;; --no-fetch) FETCH=0;;
  --repo) REPO_OVERRIDE="${2:?--repo needs a dir}"; shift;;
  --db)   DB_OVERRIDE="${2:?--db needs a path}"; shift;;
  *) echo "unknown arg: $1" >&2; exit 2;; esac; shift; done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SCRIPT_DIR/../lib/ws.sh"
ROOT="$(ws_root)"
command -v sqlite3 >/dev/null 2>&1 || { echo "reseed: sqlite3 not installed" >&2; exit 1; }
PARSER_SHA="$(sha1sum "$SCRIPT_DIR/claude-reseed.py" | cut -c1-12)"

# ── a given tree, as-is, into its own db ────────────────────────────────────────────────────────────
if [ -n "$REPO_OVERRIDE" ]; then
  T="$(cd "$REPO_OVERRIDE" && pwd -P)"
  [ -d "$T/src" ] || { echo "reseed: $T has no src/" >&2; exit 1; }
  DB="${DB_OVERRIDE:-$ROOT/.claude/work/$(basename "$T")/project.db}"
  [ "$DB" != "$ROOT/.claude/project.db" ] || { echo "reseed: --repo never writes the shared index" >&2; exit 2; }
  mkdir -p "$(dirname "$DB")"
  python3 "$SCRIPT_DIR/claude-reseed.py" --db "$DB" --root "$T" --sha "$(git -C "$T" rev-parse HEAD 2>/dev/null || echo '')" \
    --parser "$PARSER_SHA" --tree as-is
  echo "reseed: $T (as-is) → ${DB#$ROOT/}   query: CLAUDE_DB=$DB bash .claude/scripts/index/claude-db.sh …"
  exit 0
fi

# ── the shared index: origin/main ───────────────────────────────────────────────────────────────────
DB="$ROOT/.claude/project.db"
FE="$(fe_repo)" || exit 1
git -C "$FE" rev-parse --git-dir >/dev/null 2>&1 || { echo "reseed: $FE is not a git repo" >&2; exit 1; }

exec 9>"$(lock_path project-db)"; flock 9      # one writer of project.db at a time (claude-be-index.sh takes it too)

if [ "$FETCH" = 1 ]; then
  . "$SCRIPT_DIR/../lib/ff-refs.sh"; git_fetch "$FE" -q origin main 2>/dev/null || echo "reseed: ▲ fetch failed — indexing the last fetched origin/main" >&2
fi
SHA="$(git -C "$FE" rev-parse --verify -q origin/main)" || { echo "reseed: no origin/main ref in $FE" >&2; exit 1; }
meta() { sqlite3 "$DB" "SELECT value FROM meta WHERE key='$1'" 2>/dev/null || true; }
if [ "$FULL" = 0 ] && [ -f "$DB" ] && [ "$(meta fe_head_sha)" = "$SHA" ] && [ "$(meta parser)" = "$PARSER_SHA" ]; then
  echo "reseed: up to date — origin/main ${SHA:0:8}"; exit 0
fi
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
git -C "$FE" archive "$SHA" | tar -x -C "$TMP"
# fe_root = the repo (the STALE check asks it for origin/main), not the temp dir
python3 "$SCRIPT_DIR/claude-reseed.py" --db "$DB" --root "$TMP" --sha "$SHA" \
  --fe-root "$FE" --parser "$PARSER_SHA" --tree origin/main
echo "reseed: origin/main ${SHA:0:8} → .claude/project.db"
