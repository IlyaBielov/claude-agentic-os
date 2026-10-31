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
#   account_take / account_give / account_holder <email> → the test-account lease (bottom of this file; CLI: e2e.sh account)
#   tree_id <dir>      → the git tree id of the worktree AS IT IS ON DISK (tracked edits + untracked files,
#                        .gitignore respected) via a throwaway index — nothing is committed before Push (/dev-push),
#                        so HEAD cannot tell two rounds apart; the same code = the same id
#
# Discovery stays runtime-only on purpose: the OS never hardcodes the FE repo's path (CLAUDE.md § Constraint).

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

# ── test-account lock (os-rebuild 3.2) ─────────────────────────────────────────────────────────────
# Two drivers (or a driver and an e2e run) on ONE dev test account log each other out and read each
# other's data. A driver holds the account for one row; an agent's Bash calls do not share a process, so
# the lock is a lease file beside lock_path's: `<owner>|<pid>|<epoch>` in lock_path account-<email>.
# Live while its pid is alive (an e2e run), or — no pid (a driver between calls) — for ACCOUNT_LEASE s
# (900) after the take. The CLI is `e2e.sh account take|give|status`.
#   account_lease <email>              → the lease file's path
#   account_holder <email>             → prints the live holder line, 1 when free
#   account_take <email> <owner> [wait-s] [pid] → 0 taken (or already <owner>'s) · 75 still busy after
#                                        wait-s (300): prints `WAITING: account <email> — <holder>` every
#                                        30 s while it waits, then `BUSY: …`
#   account_give <email> <owner>       → releases it when <owner> holds it (0); anyone else's lease stays (1)
account_lease() { lock_path "account-$(printf '%s' "$1" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9@._-' '_')"; }
_account_live() { # <lease> → prints its line when live
  local o p e; [ -s "$1" ] || return 1
  IFS='|' read -r o p e <"$1" || [ -n "$o" ] || return 1
  if [ -n "$p" ]; then kill -0 "$p" 2>/dev/null || return 1
  else [ $(( $(date +%s) - ${e:-0} )) -lt "${ACCOUNT_LEASE:-900}" ] || return 1; fi
  printf '%s · since %s\n' "$o${p:+ (pid $p)}" "$(date -d "@${e:-0}" +%H:%M:%S 2>/dev/null || echo '?')"
}
account_holder() { _account_live "$(account_lease "$1")"; }
account_take() {
  local email=$1 owner=$2 wait=${3:-300} pid=${4:-} f start=$SECONDS last=-30 cur
  f="$(account_lease "$email")"
  while :; do
    cur="$( ( flock -w 5 9 || exit 2
              if live="$(_account_live "$f")" && [ "$(cut -d'|' -f1 "$f")" != "$owner" ]; then printf '%s' "$live"; exit 1; fi
              printf '%s|%s|%s\n' "$owner" "$pid" "$(date +%s)" >"$f" ) 9>"$f.mx" )" && return 0
    [ $((SECONDS - start)) -lt "$wait" ] || { echo "BUSY: account $email — ${cur:-?} — still held after ${wait}s"; return 75; }
    [ $((SECONDS - last)) -lt 30 ] || { echo "WAITING: account $email — ${cur:-?} — $((SECONDS - start))s of up to ${wait}s"; last=$SECONDS; }
    sleep 3
  done
}
account_give() {
  local f; f="$(account_lease "$1")"
  ( flock -w 5 9 || exit 0; [ "$(cut -d'|' -f1 "$f" 2>/dev/null)" = "$2" ] || exit 1; : >"$f" ) 9>"$f.mx"
}
