#!/usr/bin/env bash
# be-sync.sh — keep the local backend repos from silently drifting behind remote (the reason an FE
# ticket whose BE landed on dev can be un-runnable locally). Fetch + FAST-FORWARD ONLY — never merge
# or rebase; a diverged repo (local commits) is reported as NEEDS-DECISION and left untouched, mirroring
# the FE worktree freshness guard. Never touches uncommitted work. Always exits 0.
#
# Only `dev` is fast-forwarded (2026-10-06): the local BE stands in for the shared dev environment, so
# a checkout on any other branch is someone's deliberate choice (a BE ticket, a bisect) — fast-forwarding
# it to its own upstream would be wrong, switching it would be worse. → NEEDS-DECISION, untouched.
# Untracked files don't block the ff (`--untracked-files=no`): git refuses on its own if one would be
# overwritten, and a stray log/dump in the repo must not freeze the BE at an old commit forever.
#
# After a ff: the legacy BE runs under nodemon, which reloads on a source change by itself — no restart
# hint. What nodemon can NOT pick up is a dependency change, so when package-lock.json moved in the
# fast-forwarded range the report says `npm ci` is needed. The monorepo's containers run ECR images
# (services.config.json mode `ecr`), not this checkout: a ff changes nothing they execute.
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/be-lib.sh"
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/../lib/ff-refs.sh"

SYNC_BRANCH="dev"

sync_repo() {  # <name> <dir> <restart hint for after `npm ci`>
  local name="$1" dir="$2" after="${3:-}" br up old ffd=0 locks
  [ -d "$dir/.git" ] || { echo "🟤 $name: not a git repo at $dir — skipped"; return; }
  br="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  if [ "$br" != "$SYNC_BRANCH" ]; then
    echo "🟠 $name: on '${br:-?}', not '$SYNC_BRANCH' — NEEDS-DECISION: switch it yourself (git -C \"$dir\" switch $SYNC_BRANCH); not fast-forwarded"
    return
  fi
  if [ -n "$(git -C "$dir" status --porcelain --untracked-files=no 2>/dev/null)" ]; then
    echo "🟠 $name: uncommitted changes — skipped (won't touch your work)"; return
  fi
  # git_fetch: queued behind any other fetch of the repo; GIT_TERMINAL_PROMPT=0 → fails fast, never a prompt.
  git_fetch "$dir" --quiet origin 2>/dev/null || { echo "🟠 $name: fetch failed (offline / auth) — skipped"; return; }
  up="origin/$SYNC_BRANCH"
  git -C "$dir" rev-parse -q --verify "refs/remotes/$up" >/dev/null 2>&1 \
    || { echo "🟡 $name: no $up after fetch — skipped"; return; }
  ff_local_refs "$dir" main   # the local main ref follows origin too (not checked out: no file moves)
  old="$(git -C "$dir" rev-parse HEAD)"
  if [ "$old" = "$(git -C "$dir" rev-parse "$up")" ]; then
    echo "🟢 $name: '$br' up to date"
  elif git -C "$dir" merge-base --is-ancestor HEAD "$up" 2>/dev/null; then
    if git -C "$dir" merge --ff-only "$up" --quiet; then
      echo "🟢 $name: '$br' fast-forwarded → $up ($(git -C "$dir" rev-list --count "$old..HEAD") commits)"; ffd=1
    else echo "🟠 $name: '$br' fast-forward to $up FAILED (a file would be overwritten?) — NEEDS-DECISION: not touched"; fi
  else
    echo "🟠 $name: '$br' diverged from $up (local commits) — NEEDS-DECISION: rebase/reset yourself; not touched"
  fi
  if (( ffd )); then
    locks="$(git -C "$dir" diff --name-only "$old" HEAD -- 'package-lock.json' '**/package-lock.json' 2>/dev/null | tr '\n' ' ')"
    if [ -n "$locks" ]; then
      echo "   🟠 $name: ${locks% } changed in the pulled range — run npm ci in $dir${after:+, then $after}"
    fi
  fi
}

# the two repos are independent — fetch them in parallel, print each one's lines in a fixed order
T1="$(mktemp)"; T2="$(mktemp)"; trap 'rm -f "$T1" "$T2"' EXIT
sync_repo "legacy BE" "$BE_DIR"   "restart the BE (be-stop.sh --be && /dev-be-serve --be) — nodemon doesn't watch node_modules" >"$T1" 2>&1 &
sync_repo "monorepo"  "$MONO_DIR" "" >"$T2" 2>&1 &
wait
cat "$T1" "$T2"
exit 0
