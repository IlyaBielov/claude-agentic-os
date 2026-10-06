#!/usr/bin/env bash
# best-of-n.sh — isolated candidate worktrees for /dev-best-of-n's `fix` mode.
#
# WHY: N implementers fixing the same defect in ONE tree would overwrite each other, and fixing in
# the ticket worktree would leave a half-applied loser behind. Each candidate gets its own detached
# worktree cut from a SNAPSHOT of the ticket worktree — committed + staged + unstaged + untracked,
# built in a private index, so the ticket's real index, branch and `git status` are never touched.
# The winner comes back as a patch, applied only if the ticket worktree has not moved since the
# snapshot (a parallel session may share it — CLAUDE.md § Parallel sessions).
#
# Layout: .worktrees/.bon/<KEY>/<id>/   (dot-dir: the statusline's `.worktrees/*/` glob and the port
# registry never see it — same convention as merge-to-dev.sh's .worktrees/.merge/)
# node_modules is a symlink to the ticket worktree's — no `npm ci` per candidate.
#
# Usage:
#   best-of-n.sh <KEY> create <n>          snapshot + n candidates → SNAPSHOT=<sha> · CANDIDATE=<id> <path>
#   best-of-n.sh <KEY> check  <id> <spec>… tsc (app + spec) + the named specs → CHECK <id> tsc=… specs=… · diffstat · ticket=untouched|MOVED
#   best-of-n.sh <KEY> diff   <id>         the candidate's patch vs the snapshot, on stdout
#   best-of-n.sh <KEY> apply  <id>         patch → ticket worktree; REFUSED if the worktree moved since create
#   best-of-n.sh <KEY> clean               remove every candidate worktree of KEY
#   best-of-n.sh <KEY> status              snapshot + candidates on disk
# Last line: READY: / CHECK / APPLIED: / CLEANED: / REFUSED: / ERROR:
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/ws.sh"

KEY=${1:-}; CMD=${2:-}
[[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ && -n "$CMD" ]] || { sed -n '16,22p' "$0" >&2; exit 2; }
shift 2
WS=$(ws_root); WT="$WS/.worktrees/$KEY"; BON="$WS/.worktrees/.bon/$KEY"
[[ -e "$WT/.git" ]] || { echo "ERROR: no ticket worktree $WT — run /dev-workspace $KEY first"; exit 1; }

# snapshot_tree <dir> → the tree id of <dir>'s working state incl. untracked, via a private index
snapshot_tree() {
  local idx; idx=$(mktemp)
  cp "$(git -C "$1" rev-parse --absolute-git-dir)/index" "$idx" 2>/dev/null || : > "$idx"
  GIT_INDEX_FILE="$idx" git -C "$1" add -A -- . >/dev/null 2>&1
  GIT_INDEX_FILE="$idx" git -C "$1" write-tree
  rm -f "$idx"
}

case "$CMD" in
create)
  n=${1:-3}; [[ "$n" =~ ^[2-5]$ ]] || { echo "ERROR: n must be 2–5 (got '$n')"; exit 2; }
  [[ -d "$BON" ]] && { echo "REFUSED: candidates for $KEY already exist — '$0 $KEY clean' first"; exit 1; }
  tree=$(snapshot_tree "$WT") || { echo "ERROR: could not snapshot $WT"; exit 1; }
  snap=$(git -C "$WT" -c user.name=best-of-n -c user.email=best-of-n@localhost \
         commit-tree "$tree" -p HEAD -m "best-of-n snapshot $KEY") || { echo "ERROR: commit-tree failed"; exit 1; }
  mkdir -p "$BON"; printf 'SNAPSHOT=%s\nTREE=%s\n' "$snap" "$tree" > "$BON/.snapshot"
  echo "SNAPSHOT=$snap"
  for _ in $(seq "$n"); do
    id=$(od -An -N2 -tx1 /dev/urandom | tr -d ' \n')     # opaque: the judge never learns order or origin
    git -C "$WT" worktree add --detach "$BON/$id" "$snap" >/dev/null 2>&1 \
      || { echo "ERROR: worktree add failed for $id"; exit 1; }
    [[ -d "$WT/node_modules" ]] && ln -s "$WT/node_modules" "$BON/$id/node_modules"
    echo "CANDIDATE=$id $BON/$id"
  done
  echo "READY: $n candidates of $KEY at $BON"
  ;;
check)
  id=${1:?id}; shift; C="$BON/$id"; [[ -d "$C" ]] || { echo "ERROR: no candidate $id"; exit 1; }
  . "$BON/.snapshot"
  # The Brief's file:line rows point into .worktrees/<KEY>; a candidate that followed one literally wrote
  # into the TICKET tree. Caught here, before any score is trusted or anything is applied.
  ticket=untouched; [[ "$(snapshot_tree "$WT")" == "$TREE" ]] || ticket="MOVED"
  tsc=green
  for cfg in tsconfig.app.json tsconfig.spec.json; do
    [[ -f "$C/$cfg" ]] || continue
    ( cd "$C" && npx tsc -p "$cfg" --noEmit ) > "$BON/$id.$cfg.log" 2>&1 || tsc="red ($cfg, log $BON/$id.$cfg.log)"
  done
  specs=green
  if (( $# )); then
    inc=(); for s in "$@"; do inc+=("--include=$s"); done
    ( cd "$C" && npx ng test --no-watch "${inc[@]}" ) > "$BON/$id.specs.log" 2>&1 || specs="red (log $BON/$id.specs.log)"
  else specs="none named"; fi
  stat=$(git -C "$C" diff --stat "$SNAPSHOT" -- . ':!node_modules' | tail -1)
  new=$(git -C "$C" ls-files --others --exclude-standard | grep -vc '^node_modules$')
  echo "CHECK $id tsc=$tsc specs=$specs · ${stat:-no changes} · new files: $new · ticket=$ticket"
  [[ "$ticket" == untouched ]] || echo "REFUSED: $WT changed since the snapshot — a candidate (or a parallel session) wrote into the ticket tree"
  ;;
diff)
  id=${1:?id}; C="$BON/$id"; [[ -d "$C" ]] || { echo "ERROR: no candidate $id"; exit 1; }
  . "$BON/.snapshot"
  idx=$(mktemp); trap 'rm -f "$idx"' EXIT
  GIT_INDEX_FILE="$idx" git -C "$C" read-tree "$SNAPSHOT"
  GIT_INDEX_FILE="$idx" git -C "$C" add -A -- . ':!node_modules' >/dev/null 2>&1
  GIT_INDEX_FILE="$idx" git -C "$C" diff --cached --binary "$SNAPSHOT"
  ;;
apply)
  id=${1:?id}; [[ -d "$BON/$id" ]] || { echo "ERROR: no candidate $id"; exit 1; }
  . "$BON/.snapshot"
  [[ "$(snapshot_tree "$WT")" == "$TREE" ]] \
    || { echo "REFUSED: $WT changed since the snapshot — a parallel edit; re-run create on the current tree"; exit 1; }
  p=$(mktemp); trap 'rm -f "$p"' EXIT
  "$0" "$KEY" diff "$id" > "$p"
  [[ -s "$p" ]] || { echo "REFUSED: candidate $id has no changes"; exit 1; }
  git -C "$WT" apply --whitespace=nowarn "$p" || { echo "ERROR: git apply failed — $WT untouched"; exit 1; }
  echo "APPLIED: candidate $id → $WT ($(grep -c '^diff --git' "$p") files)"
  ;;
clean)
  [[ -d "$BON" ]] || { echo "CLEANED: nothing for $KEY"; exit 0; }
  for d in "$BON"/*/; do
    [[ -d "$d" ]] || continue
    rm -f "${d}node_modules"                           # the symlink only — never the ticket's deps
    git -C "$WT" worktree remove --force "${d%/}" >/dev/null 2>&1
  done
  git -C "$WT" worktree prune
  rm -rf "$BON"; rmdir "$WS/.worktrees/.bon" 2>/dev/null
  echo "CLEANED: candidates of $KEY removed"
  ;;
status)
  [[ -f "$BON/.snapshot" ]] || { echo "none"; exit 0; }
  cat "$BON/.snapshot"; for d in "$BON"/*/; do [[ -d "$d" ]] && echo "CANDIDATE=$(basename "$d") $d"; done
  ;;
*) echo "ERROR: unknown command '$CMD'"; exit 2 ;;
esac
