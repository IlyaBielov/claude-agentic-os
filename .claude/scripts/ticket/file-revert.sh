#!/usr/bin/env bash
# file-revert.sh <KEY> <path>… — put files of the ticket worktree back to origin/main, for a step an approved
# plan (or a gate) already asked for: «this file leaves the diff».
#
# WHY (L-035, ISTL-7706): the plan said `git -C <worktree> checkout origin/main -- <file>`; the
# dangerous-actions-blocker refuses every `checkout <ref> -- <path>` because it silently discards uncommitted
# work, and it is right to. With no sanctioned way, two implementers wrote `git show origin/main:<f> > <f>`
# instead — the same discard, unchecked, past the hook. This script is that sanctioned way: it does the one
# check the hook stands for (no uncommitted edit is lost) itself, then reverts.
#
# Per path (relative to the worktree root):
#   uncommitted edits (staged or not, vs HEAD) or untracked → REFUSED, and NOTHING is touched — every path is
#                                                             checked before the first write
#   a file on origin/main                                  → its origin/main content written in place
#   absent on origin/main, tracked                         → `git rm -q` (the ticket added it)
#   absent on origin/main and in the worktree              → already = origin/main
# Uses the local origin/main ref as is — no fetch (the caller's freshness step owns that).
#
# Last line: READY: <n> file(s) = origin/main · REFUSED: <why> (exit 1) · ERROR: <why> (exit 1/2).
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"

KEY="${1:-}"; shift 2>/dev/null || true
[[ "$KEY" =~ ^[A-Z][A-Z0-9]*-[0-9]+$ ]] && [ $# -gt 0 ] || { echo "ERROR: usage: file-revert.sh <KEY> <path>…"; exit 2; }
WT="$(ws_root)/.worktrees/$KEY"
[ -e "$WT/.git" ] || { echo "ERROR: no ticket worktree $WT"; exit 1; }
g() { git -C "$WT" "$@"; }
g rev-parse -q --verify origin/main >/dev/null || { echo "ERROR: no origin/main ref in $WT"; exit 1; }

# check every path first: one refusal leaves the whole set untouched
for p in "$@"; do
  case "$p" in /*|..|../*|*/../*|*/..) echo "REFUSED: $p is not a path inside the worktree"; exit 1 ;; esac
  if ! g diff --quiet HEAD -- "$p" 2>/dev/null || [ -n "$(g ls-files --others --exclude-standard -- "$p" 2>/dev/null)" ]; then
    echo "REFUSED: $p has uncommitted edits"; exit 1
  fi
  if g cat-file -e "origin/main:$p" 2>/dev/null && [ "$(g cat-file -t "origin/main:$p")" != blob ]; then
    echo "REFUSED: $p is a directory on origin/main — name its files"; exit 1
  fi
done

n=0
for p in "$@"; do
  if g cat-file -e "origin/main:$p" 2>/dev/null; then
    mkdir -p "$(dirname "$WT/$p")" && g show "origin/main:$p" >"$WT/$p" || { echo "ERROR: could not write $p"; exit 1; }
    echo "  = $p (origin/main content)"
  elif g ls-files --error-unmatch -- "$p" >/dev/null 2>&1; then
    g rm -q -- "$p" || { echo "ERROR: git rm $p failed"; exit 1; }
    echo "  - $p (absent on origin/main — removed)"
  else
    echo "  · $p (absent on origin/main and here)"
  fi
  n=$((n + 1))
done
echo "READY: $n file(s) = origin/main"
