# lib/ff-refs.sh — keep the LOCAL base branches (main, dev) at their origin refs. Source it; defines functions only.
#
#   ff_local_refs <repo> <branch>…  → after a fetch: every local <branch> that is behind origin/<branch> moves to it
#
# Why: the scripts compare against origin/<b>, but people and tools do not — `git diff dev`, an IDE's
# branch widget, `coderabbit review --base main` read the local ref. On 2026-10-19 the FE's local dev
# was 350 commits behind origin/dev with a fetch minutes old. A fetch alone never moves a local branch.
#
# Fast-forward ONLY, never a merge, rebase or reset:
#   - a branch checked out nowhere → `git update-ref` with the old value (compare-and-swap: a parallel
#     session moving it first makes ours a no-op, never a clobber);
#   - a branch checked out in some worktree → its files would move under someone: only with
#     FF_REFS_CHECKOUT=1, and only when that tree is clean (untracked files ignored — git refuses on its
#     own if one would be overwritten); else a 🟠 line. The BE checkouts are be-sync.sh's, never this;
#   - a local branch with commits origin lacks → a 🟠 line, untouched.
# Prints only 🟠 lines (FF_REFS_VERBOSE=1 adds a 🟢 line per moved branch). No network. Always returns 0.

ff_local_refs() {
  local repo="$1" b old new wt name; shift
  git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || return 0
  name="${repo##*/}"
  for b in "$@"; do
    old="$(git -C "$repo" rev-parse -q --verify "refs/heads/$b" 2>/dev/null)" || continue
    new="$(git -C "$repo" rev-parse -q --verify "refs/remotes/origin/$b" 2>/dev/null)" || continue
    [ "$old" = "$new" ] && continue
    if ! git -C "$repo" merge-base --is-ancestor "$old" "$new" 2>/dev/null; then
      echo "🟠 $name: local '$b' has $(git -C "$repo" rev-list --count "$new..$old" 2>/dev/null) commit(s) origin/$b lacks — not touched"
      continue
    fi
    wt="$(git -C "$repo" worktree list --porcelain 2>/dev/null \
      | awk -v ref="branch refs/heads/$b" '/^worktree /{w=substr($0,10)} $0==ref{print w; exit}')"
    if [ -z "$wt" ]; then
      git -C "$repo" update-ref -m "ff-refs: fast-forward to origin/$b" "refs/heads/$b" "$new" "$old" 2>/dev/null || continue
    elif [ "${FF_REFS_CHECKOUT:-0}" = "1" ] \
       && [ -z "$(git -C "$wt" status --porcelain --untracked-files=no 2>/dev/null)" ] \
       && git -C "$wt" merge --ff-only --quiet "origin/$b" >/dev/null 2>&1; then
      :
    else
      echo "🟠 $name: '$b' — $(git -C "$repo" rev-list --count "$old..$new" 2>/dev/null) behind origin/$b, checked out at $wt — not moved"
      continue
    fi
    [ "${FF_REFS_VERBOSE:-0}" = "1" ] && echo "🟢 $name: '$b' → origin/$b (+$(git -C "$repo" rev-list --count "$old..$new" 2>/dev/null))"
  done
  return 0
}
