#!/usr/bin/env bash
# worktree-teardown.sh <KEY> [--keep-branch] [--merged-head <sha|branch>] [--force]
#
# The ONE worktree teardown, shared by /dev-close (§ 4.5b) and /dev-sweep (Mode B step 5).
# Until 2026-10-09 both skills spelled the same nine steps out by hand and had already drifted; the
# mechanics live here once, the skills decide WHEN (merged PR, user confirmation) and call this.
#
# What it does, in order (each step idempotent — a missing piece is "nothing to do", not an error):
#   0. precondition — the worktree is CLEAN and PUSHED: `status --porcelain` empty and every commit is on
#      some origin ref (`rev-list HEAD --not --remotes` = 0 — still true after origin deleted the merged
#      branch), or HEAD equals --merged-head (the merged PR's headRefOid). Otherwise REFUSED: nothing is
#      touched; the caller reports what is unsynced and the user pushes or discards. --force skips this
#      check ONLY (the user confirmed discarding), never the branch rule below.
#   2. worktree-stop.sh <KEY>            — the serve AND its watcher (a watcher that survived a failed build
#                                           holds no port, so a port kill alone misses it) AND the warm
#                                           unit-test runner (fe-check.sh <KEY> warm)
#   3. playwright-cli -s=<KEY>[-<group>] close — the ticket's browser sessions (verify-flow.js names one per driver), best effort
#   4. git worktree remove --force       — --force is for untracked node_modules / build output only: step 0
#                                           already proved the tracked tree is clean; then the deps store
#                                           drops entries no tree links (lib/deps-store.sh deps_prune)
#   5. .worktrees/.ports                 — the KEY's line removed under the same lock worktree-serve.sh takes
#   6. .idea/vcs.xml                     — the KEY's <mapping/> line removed (IDE git widget)
#   7. the local branch (unless --keep-branch): the KEY's branches under ANY prefix (key_branch_re —
#      ISTL-7746's branch has no feature/ prefix; ISTL-123 never matches ISTL-1234). Exactly one →
#      `branch -d`; when -d refuses "not fully merged", `-D` ONLY if the branch tip is --merged-head or is
#      an ancestor of origin/dev (squash / rebase merge artifact) — else NEEDS-DECISION. More than one
#      match → NEEDS-DECISION (a re-setup can leave a second branch of the KEY; never blind-delete).
#
# Never touches .claude/work/<KEY>/ (history.sh archive + rm are the caller's, in that order),
# .claude/specs/, .claude/browser/. Last line is the verdict: READY: · NEEDS-DECISION (…) · REFUSED: · ERROR:
set -uo pipefail

KEY="${1:?usage: worktree-teardown.sh <KEY> [--keep-branch] [--merged-head <sha|branch>] [--force]}"; shift
KEEP_BRANCH=0; MERGED_HEAD=""; FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --keep-branch) KEEP_BRANCH=1 ;;
    --merged-head) MERGED_HEAD="${2:-}"; shift ;;
    --force) FORCE=1 ;;
    *) echo "ERROR: unknown argument $1"; exit 2 ;;
  esac
  shift
done
[[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ ]] || { echo "ERROR: not a ticket key: $KEY"; exit 2; }

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$HERE/../lib/ws.sh"; . "$HERE/../lib/git-branch.sh"
ROOT="$(ws_root)" || { echo "ERROR: workspace root not found"; exit 2; }
FE="$(fe_repo)" || { echo "ERROR: the Angular repo was not found (fe_repo)"; exit 2; }
WT="$ROOT/.worktrees/$KEY"
done_lines=()

# ── 0. precondition ────────────────────────────────────────────────────────────────────────────────
if [ -d "$WT" ] && git -C "$WT" rev-parse --is-inside-work-tree >/dev/null 2>&1 && [ "$FORCE" = 0 ]; then
  dirty="$(git --no-optional-locks -C "$WT" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  unpushed="$(git -C "$WT" rev-list --count HEAD --not --remotes 2>/dev/null || echo '?')"
  head="$(git -C "$WT" rev-parse HEAD 2>/dev/null || echo '')"
  merged_sha=""
  [ -n "$MERGED_HEAD" ] && merged_sha="$(git -C "$FE" rev-parse --verify --quiet "$MERGED_HEAD^{commit}" 2>/dev/null || echo "$MERGED_HEAD")"
  if [ "$dirty" != 0 ]; then
    echo "REFUSED: $WT has $dirty uncommitted change(s) — push or discard first (never torn down over unsynced code)"; exit 1
  fi
  if [ "$unpushed" != 0 ] && [ "$head" != "$merged_sha" ]; then
    echo "REFUSED: $WT has $unpushed commit(s) on no origin ref and HEAD is not the merged PR head — push first"; exit 1
  fi
fi

# ── 2–3. serve, browser ───────────────────────────────────────────────────────────────────────────
out="$(bash "$HERE/worktree-stop.sh" "$KEY" 2>&1 | tail -1)"; done_lines+=("serve: ${out:-stopped}")
if command -v playwright-cli >/dev/null 2>&1; then
  # `<KEY>` and every `<KEY>-<group>` session a verify-flow driver opened (playwright-cli list: `- <name>:`)
  sess="$(cd "$ROOT" && timeout 15 playwright-cli list 2>/dev/null | sed -n 's/^- \([^:]*\):$/\1/p' | grep -E "^$KEY(-|\$)")"
  for s in $(printf '%s\n' "$KEY" $sess | sort -u); do ( cd "$ROOT" && timeout 15 playwright-cli -s="$s" close >/dev/null 2>&1 ); done
  done_lines+=("browser sessions $KEY*: closed (best effort)")
fi

# ── 4. the worktree ────────────────────────────────────────────────────────────────────────────────
if [ -d "$WT" ]; then
  if git -C "$FE" worktree remove --force "$WT" 2>/dev/null; then done_lines+=("worktree: removed $WT")
  else
    rm -rf "$WT" && done_lines+=("worktree: directory removed (git did not know it)")
  fi
fi
git -C "$FE" worktree prune 2>/dev/null || true
# its node_modules was a hardlink clone — a deps-store entry no tree links any more is dropped
# (the 2 most recently used stay for the next worktree / merge)
. "$HERE/../lib/deps-store.sh"
pruned="$(deps_prune 2>/dev/null | wc -l | tr -d ' ')"; [ "$pruned" = 0 ] || done_lines+=("deps store: $pruned unused entr(ies) pruned")

# ── 5. the port, under the serve lock ─────────────────────────────────────────────────────────────
PORTS="$ROOT/.worktrees/.ports"
if [ -f "$PORTS" ] && grep -q "^$KEY=" "$PORTS"; then
  ( flock -w 5 9 || exit 0; sed -i "/^$KEY=/d" "$PORTS" ) 9>"$(lock_path ports)"
  done_lines+=("port: reservation of $KEY freed")
fi

# ── 6. the IDE mapping ────────────────────────────────────────────────────────────────────────────
VCS="$ROOT/.idea/vcs.xml"
if [ -f "$VCS" ] && grep -q "/.worktrees/$KEY\"" "$VCS"; then
  sed -i "\#<mapping directory=\"[^\"]*/\.worktrees/$KEY\"#d" "$VCS"; done_lines+=("vcs.xml: mapping of $KEY removed")
fi

# ── 7. the branch ─────────────────────────────────────────────────────────────────────────────────
verdict="READY: $KEY torn down"
if [ "$KEEP_BRANCH" = 0 ]; then
  mapfile -t BRS < <(git -C "$FE" for-each-ref --format='%(refname:short)' refs/heads | grep -E "$(key_branch_re "$KEY")")
  if [ "${#BRS[@]}" -gt 1 ]; then
    verdict="NEEDS-DECISION (multiple branches of $KEY: ${BRS[*]} — pick which to delete; nothing deleted)"
  elif [ "${#BRS[@]}" -eq 1 ]; then
    BR="${BRS[0]}"
    if git -C "$FE" branch -d "$BR" >/dev/null 2>&1; then done_lines+=("branch: $BR deleted (-d)")
    else
      tip="$(git -C "$FE" rev-parse --verify --quiet "$BR" 2>/dev/null)"
      merged_sha=""; [ -n "$MERGED_HEAD" ] && merged_sha="$(git -C "$FE" rev-parse --verify --quiet "$MERGED_HEAD^{commit}" 2>/dev/null || echo "$MERGED_HEAD")"
      git_fetch "$FE" origin dev --quiet 2>/dev/null || true
      if { [ -n "$merged_sha" ] && [ "$tip" = "$merged_sha" ]; } || git -C "$FE" merge-base --is-ancestor "$BR" origin/dev 2>/dev/null; then
        git -C "$FE" branch -D "$BR" >/dev/null 2>&1 && done_lines+=("branch: $BR deleted (-D — tip is the merged PR head / in origin/dev)")
      else
        verdict="NEEDS-DECISION (branch $BR is not fully merged and its tip is not the merged PR head — delete by hand or pass --merged-head <sha>)"
      fi
    fi
  else
    done_lines+=("branch: none of $KEY left locally")
  fi
fi

for l in "${done_lines[@]}"; do echo "  $l"; done
echo "$verdict"
case "$verdict" in READY:*) exit 0 ;; *) exit 1 ;; esac
