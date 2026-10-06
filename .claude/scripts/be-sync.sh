#!/usr/bin/env bash
# be-sync.sh — keep the local backend repos from silently drifting behind remote (the reason an FE
# ticket whose BE landed on dev can be un-runnable locally). Fetch + FAST-FORWARD ONLY — never merge
# or rebase; a diverged repo (local commits) is reported as NEEDS-DECISION and left untouched, mirroring
# the FE worktree freshness guard. Never touches uncommitted work. Always exits 0.
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/be-lib.sh"

sync_repo() {  # <name> <dir> <running-port>
  local name="$1" dir="$2" runport="${3:-}" br up ffd=0
  [ -d "$dir/.git" ] || { echo "🟤 $name: not a git repo at $dir — skipped"; return; }
  if [ -n "$(git -C "$dir" status --porcelain 2>/dev/null)" ]; then
    echo "🟠 $name: uncommitted changes — skipped (won't touch your work)"; return
  fi
  # GIT_TERMINAL_PROMPT=0 → fail fast instead of hanging on a credential prompt.
  GIT_TERMINAL_PROMPT=0 git -C "$dir" fetch --quiet 2>/dev/null || { echo "🟠 $name: fetch failed (offline / auth) — skipped"; return; }
  br="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  up="$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)" \
    || { echo "🟡 $name: '$br' has no upstream — skipped"; return; }
  if [ "$(git -C "$dir" rev-parse HEAD)" = "$(git -C "$dir" rev-parse "$up")" ]; then
    echo "🟢 $name: '$br' up to date"
  elif git -C "$dir" merge-base --is-ancestor HEAD "$up" 2>/dev/null; then
    if git -C "$dir" merge --ff-only "$up" --quiet; then echo "🟢 $name: '$br' fast-forwarded → $up"; ffd=1
    else echo "🟠 $name: '$br' fast-forward to $up FAILED (a tracked file would be overwritten?) — NEEDS-DECISION: not touched"; fi
  else
    echo "🟠 $name: '$br' diverged from $up (local commits) — NEEDS-DECISION: rebase/reset yourself; not touched"
  fi
  # A git ff updates the SOURCE, not the RUNNING process. nodemon hot-reloads the BE, but the
  # monorepo's docker containers keep executing the OLD images until restarted/re-pulled — so a
  # green "fast-forwarded" would be silent drift. Warn when the service is currently up.
  if (( ffd )) && [ -n "$runport" ] && port_listening "$runport"; then
    echo "   ⚠ $name is running on :$runport with the OLD code — restart to pick up the pull:"
    echo "     BE:  bash .claude/scripts/be-stop.sh --be && /dev-be-serve --be    ·    monorepo:  (cd \"$dir\" && npm run restart)   (ecr-mode: re-pull images)"
  fi
}

# the two repos are independent — fetch them in parallel, print each one's lines in a fixed order
T1="$(mktemp)"; T2="$(mktemp)"; trap 'rm -f "$T1" "$T2"' EXIT
sync_repo "legacy BE" "$BE_DIR"   "$BE_PORT"   >"$T1" 2>&1 &
sync_repo "monorepo"  "$MONO_DIR" "$MONO_PORT" >"$T2" 2>&1 &
wait
cat "$T1" "$T2"
exit 0
