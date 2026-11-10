# lib/ws.sh — workspace helpers shared by the Agentic OS scripts. Source it; it defines functions only.
#
#   ws_root            → the workspace root (parent of .claude/), from this file's location — no git, no fork
#   fe_repo            → the ONE Angular repo (dir holding angular.json, depth ≤2, never under .worktrees/);
#                        prints it, or prints an error to stderr and returns 1 when there are 0 or >1
#   port_of <KEY>      → the ticket's reserved port from .worktrees/.ports (first match), empty if none
#   port_listening <p> → 0 when 127.0.0.1:<p> accepts a TCP connection; bounded to 0.5 s, because an
#                        unbounded /dev/tcp probe hangs ~2 min on a dropped SYN
#   serve_pid_alive <KEY> [warm] → the live serve (or warm test runner) pid of that worktree (pid alive + cwd check), else return 1
#   lock_path <name>   → ${XDG_RUNTIME_DIR:-/tmp}/istl-locks/<name>.lock, directory created
#                        (locks live outside the tree: nothing to see or clean up)
#   tree_id <dir>      → the git tree id of the worktree AS IT IS ON DISK (tracked edits + untracked files,
#                        .gitignore respected) via a throwaway index — nothing is committed before Push (/dev-push),
#                        so HEAD cannot tell two rounds apart; the same code = the same id
#   KEY_PAT / key_ok <KEY> → THE ticket-key shape (a Jira project key: a letter, then letters, digits or `_`;
#                        a dash; digits) — every script that takes a KEY checks it here before building a path
#                        from it (2026-11-05: three different patterns, and four scripts that checked none)
#
# Discovery stays runtime-only on purpose: the OS never hardcodes the FE repo's path (CLAUDE.md § Constraint).

KEY_PAT='[A-Z][A-Z0-9_]+-[0-9]+'
key_ok() { [[ "${1:-}" =~ ^${KEY_PAT}$ ]]; }

ws_root() {
  local d="${BASH_SOURCE[0]%/*}"
  d="$(cd "$d/../../.." && pwd)" || return 1
  printf '%s\n' "$d"
}

fe_repo() {
  local root f m=()
  root="$(ws_root)" || return 1
  while IFS= read -r f; do
    case "$f" in */.worktrees/*|*/node_modules/*) continue ;; esac
    m+=("${f%/angular.json}")
  done < <(find "$root" -maxdepth 2 -name angular.json 2>/dev/null | sort)
  if [ "${#m[@]}" -eq 1 ]; then printf '%s\n' "${m[0]}"; return 0; fi
  if [ "${#m[@]}" -eq 0 ]; then echo "ERROR: no angular.json found under $root (maxdepth 2)" >&2
  else echo "ERROR: multiple Angular repos found — refusing to guess: ${m[*]}" >&2; fi
  return 1
}

port_of() {
  local root line
  root="$(ws_root)" || return 1
  [ -f "$root/.worktrees/.ports" ] || return 0
  while IFS= read -r line; do
    case "$line" in "$1="*) printf '%s\n' "${line#*=}"; return 0 ;; esac
  done < "$root/.worktrees/.ports"
}

# serve_pid_alive <KEY> [name] → prints the pid and returns 0 only when the pidfile's process is alive AND
# its cwd is the KEY's worktree (a recycled pid belongs to something else — never kill or trust it).
# No name = the serve (.serves/<KEY>.pid); `warm` = fe-check.sh's warm test runner (.serves/<KEY>.warm.pid).
serve_pid_alive() {
  local root pid cwd f
  root="$(ws_root)" || return 1
  f="$root/.worktrees/.serves/$1${2:+.$2}.pid"
  # test first: a missing pidfile (every first serve/stop) is "no serve", not a "No such file" on stderr
  [ -f "$f" ] || return 1
  read -r pid < "$f" 2>/dev/null || return 1
  [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null || return 1
  cwd="$(readlink -f "/proc/$pid/cwd" 2>/dev/null)" || return 1
  [ "$cwd" = "$root/.worktrees/$1" ] || [[ "$cwd" == "$root/.worktrees/$1/"* ]] || return 1
  printf '%s\n' "$pid"
}

port_listening() { timeout 0.5 bash -c 'exec 3<>"/dev/tcp/127.0.0.1/'"$1"'"' 2>/dev/null; }

lock_path() {
  local d="${XDG_RUNTIME_DIR:-/tmp}/istl-locks"
  [ -d "$d" ] || mkdir -p "$d"
  printf '%s/%s.lock\n' "$d" "$1"
}

tree_id() {
  local t rc
  t="$(mktemp)" || return 1
  GIT_INDEX_FILE="$t" git -C "$1" read-tree HEAD 2>/dev/null \
    && GIT_INDEX_FILE="$t" git -C "$1" add -A 2>/dev/null \
    && GIT_INDEX_FILE="$t" git -C "$1" write-tree
  rc=$?
  rm -f "$t"
  return $rc
}
