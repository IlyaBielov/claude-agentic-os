# lib/codex-profile.sh — what Codex may read for one role of one ticket. Source it; functions only.
#
# Our hooks do not bind Codex, and its `-s read-only` sandbox reads the whole disk (~/.ssh, ~/.aws, ~/.codex), so
# the profile is an ALLOWLIST passed inline (`-c`), never `-s` (the flag overrides the profile) and never a deny
# glob (it scans the tree through rg and trips over .worktrees/.deps):
#   ":minimal" + the Node prefix that holds bin/codex (without it: `bwrap: execvp`)
#   the ticket's FE worktree + the FE's shared .git (git-common-dir — the worktree's own .git is a pointer)
#   the .git of both BE repos — the BE is read as `git --git-dir=<be>/.git show|grep origin/dev`; the BE working
#     trees (and their .env files) are NOT listed
#   <ws>/.claude/rules — review-logic only
#   work/<KEY>/.round/codex-in — the files codex-run.sh copied for this role, nothing else of work/<KEY>/
# Never listed: research.md (Slack), attachments/, screens/ (client data on shots), state.md, db-writes.md,
# .claude/.env, .claude/browser/, the home directory. No network, no MCP servers, a write never reaches the disk.
#
#   codex_roles                  → the roles roles.tsv names
#   codex_dirs <KEY> <role>      → the allowlisted absolute dirs, one per line (":minimal" excluded); returns 1 with
#                                  `ERROR: …` on stderr when the worktree / Node prefix cannot be found
#   codex_be_gits                → the two BE .git dirs that exist, one per line
#   codex_args <KEY> <role>      → fills the array CODEX_ARGS with the `-c` arguments shared by `codex exec` and
#                                  `codex sandbox` (the selftest runs the very same profile: tests/codex-profile.test.sh)
# Env: ISTL_BE_DIR / ISTL_MONO_DIR as in env/be-lib.sh; CODEX_WS points the functions at another workspace root.

_cx_here="${BASH_SOURCE[0]%/*}"
# shellcheck source=/dev/null
. "$_cx_here/../../lib/ws.sh"

codex_ws() { if [ -n "${CODEX_WS:-}" ]; then printf '%s\n' "$CODEX_WS"; else (cd "$_cx_here/../../../.." && pwd); fi; }

codex_roles() { awk -F'\t' '!/^#/ && NF >= 4 { print $1 }' "$_cx_here/../roles.tsv"; }

codex_be_gits() {
  local w d; w=$(codex_ws) || return 1
  for d in "${ISTL_BE_DIR:-$w/ispeedtolead-be}" "${ISTL_MONO_DIR:-$w/istl-monorepo}"; do
    [ -d "$d/.git" ] && printf '%s\n' "$d/.git"
  done
  return 0
}

codex_dirs() {
  local key=$1 role=$2 w wt common node bin
  key_ok "$key" || { echo "ERROR: bad key '$key'" >&2; return 1; }
  codex_roles | grep -qx -- "$role" || { echo "ERROR: unknown role '$role'" >&2; return 1; }
  w=$(codex_ws) || return 1
  wt="$w/.worktrees/$key"
  [ -d "$wt" ] || { echo "ERROR: no worktree $wt" >&2; return 1; }
  bin=$(command -v codex) || { echo "ERROR: codex is not installed" >&2; return 1; }
  node=$(dirname "$(dirname "$bin")")
  common=$(git -C "$wt" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) \
    || { echo "ERROR: $wt is not a git worktree" >&2; return 1; }
  printf '%s\n' "$node" "$wt" "$common"
  codex_be_gits
  [ "$role" = review-logic ] && printf '%s\n' "$w/.claude/rules"
  printf '%s\n' "$w/.claude/work/$key/.round/codex-in"
}

codex_args() {
  local dirs d toml='":minimal" = "read"'
  dirs=$(codex_dirs "$1" "$2") || return 1
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    case "$d" in *'"'*|*'\'*) echo "ERROR: a quote or backslash in an allowlisted path: $d" >&2; return 1 ;; esac
    toml+=", \"$d\" = \"read\""
  done <<<"$dirs"
  CODEX_ARGS=(-c "permissions.istl={ filesystem = { $toml } }" -c 'default_permissions="istl"' -c 'mcp_servers={}')
}
