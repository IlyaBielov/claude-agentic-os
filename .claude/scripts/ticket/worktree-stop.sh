#!/usr/bin/env bash
# worktree-stop.sh <TICKET-KEY>
# Stop the dev serve for a ticket worktree. Kills BOTH the process listening on the ticket's
# port AND the `ng serve` / start-local-dev watcher for that worktree — the watcher survives a
# failed build in watch mode WITHOUT binding the port, so `fuser -k <port>/tcp` alone misses it.
# Also stops the ticket's warm unit-test runner (`fe-check.sh <KEY> warm`, ~5 GB): this script is the
# "free the ticket's RAM" action (/dev-exit, the teardown) — unless --keep-warm (/dev-serve --restart).
# Always exits 0 (a "nothing to stop" is success, not a failure).
set -uo pipefail

KEY="${1:?usage: worktree-stop.sh <TICKET-KEY> [--keep-warm]}"
KEEP_WARM=0; [ "${2:-}" = --keep-warm ] && KEEP_WARM=1   # /dev-serve --restart: the serve goes, the test runner stays warm
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/../lib/ws.sh"
ROOT="$(ws_root)"
WT="$ROOT/.worktrees/$KEY"

killed=0
# the warm unit-test runner (fe-check.sh <KEY> warm) — same shape as the serve: a session leader cwd'd in
# the worktree, so its group is killed whole; its next `fe-check.sh <KEY> test` starts a fresh one
if [ "$KEEP_WARM" = 0 ]; then
  if wpid="$(serve_pid_alive "$KEY" warm)" && kill -- "-$wpid" 2>/dev/null; then echo "  · killed warm test runner group $wpid"; killed=1; fi
  rm -f "$ROOT/.worktrees/.serves/$KEY.warm.pid"
fi

PORT="$(port_of "$KEY")"
if [ -z "${PORT:-}" ]; then echo "no port registered for $KEY — nothing else to stop"; exit 0; fi

echo "→ stopping serve for $KEY on :$PORT"

# 0) the detached serve's whole process group (worktree-serve.sh starts it with setsid → pid = pgid)
# only when the pid is alive AND cwd'd in this worktree — a recycled pid's group is someone else's
PIDF="$ROOT/.worktrees/.serves/$KEY.pid"
if spid="$(serve_pid_alive "$KEY")" && kill -- "-$spid" 2>/dev/null; then echo "  · killed serve group $spid"; killed=1; fi
rm -f "$PIDF"

# 1) anything listening on the port
if fuser -k "$PORT/tcp" >/dev/null 2>&1; then echo "  · killed listener on :$PORT"; killed=1; fi

# 2) the ng serve / start-local-dev watcher for THIS worktree (may be alive but not listening)
# anchored: `--port 4201` / `--port=4201` followed by a space or the end — 4201 must never match 42010
for pid in $(pgrep -f "port[ =]$PORT( |\$)" 2>/dev/null || true); do
  cmd="$( { tr '\0' ' ' < "/proc/$pid/cmdline"; } 2>/dev/null || true)"
  cwd="$(readlink -f "/proc/$pid/cwd" 2>/dev/null || true)"
  case "$cmd$cwd" in
    *"ng serve"*|*start-local-dev*|*"$WT"*)
      if kill "$pid" 2>/dev/null; then echo "  · killed serve process $pid"; killed=1; fi ;;
  esac
done

[ "$killed" = 1 ] && echo "✓ stopped :$PORT" || echo "nothing was running on :$PORT"
exit 0
