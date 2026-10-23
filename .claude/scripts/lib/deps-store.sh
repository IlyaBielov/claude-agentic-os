#!/usr/bin/env bash
# lib/deps-store.sh — ONE node_modules per lock, shared by every FE worktree through hardlinks.
# Source it for the functions, or run it: `deps-store.sh status | prune | adopt <dir>`.
#
# Why: every worktree used to carry its own 1.2 GB node_modules (copied or `npm ci`'d), and the merge
# cache kept two more. The store is the pnpm model on a filesystem without reflinks (ext4):
#   .worktrees/.deps/<key>-<node>/node_modules   one complete install per lock + patches/ + node version
#   <tree>/node_modules                           a `cp -al` clone of it: real directories, hardlinked files
# A clone takes ~2 s and ~40 MB (directory inodes) instead of 1–6 min and 1.2 GB.
#
# Isolation between trees — the reason the old rsync copy refused hardlinks:
#   · store files are read-only (chmod a-w on the shared inode): an in-place write into a package file
#     fails with EACCES in the tree that tried it instead of leaking into every other tree;
#   · patch-package (postinstall) runs once, inside the `npm ci` that builds the store entry;
#   · `npm ci` in a tree first deletes its node_modules — that unlinks, the store keeps its inodes;
#   · directories are per tree, so caches a tool creates (.cache, .vite) stay private to that tree;
#     they are dropped from the store copy when it is published.
# Completeness marker: node_modules/.istl-deps (`key=<sha16> node=<vX.Y.Z>`) is written only after a
# finished install, and is itself one of the shared inodes — its link count minus one is the number of
# trees using that store entry, which is how `prune` knows an entry is unreferenced.
#
#   deps_key <dir>      → sha16 of package-lock.json + patches/** (sorted), empty without a lock
#   deps_current <dir>  → 0 when <dir>/node_modules is complete for its lock + patches + node
#   deps_linked <dir>   → 0 when <dir>/node_modules is a clone of its store entry
#   deps_link <dir> [log] → make <dir>/node_modules a clone of its store entry, building the entry first
#                         (`npm ci --force` in <dir>, published into the store) when the key is new.
#                         0 ok · 1 npm ci / clone failed (log) · 2 no package-lock.json
#   deps_adopt <dir>    → an already-current tree joins the store (published if the key is new, else
#                         swapped for a clone, freeing its copy). No reinstall; 1 when not current.
#   deps_prune [keep]   → drop store entries no tree links, except the <keep> (2) most recently used
# Callers source lib/ws.sh first (ws_root, lock_path).

[ "${BASH_SOURCE[0]}" = "$0" ] && . "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/ws.sh"
DEPS_MARK=".istl-deps"
DEPS_NODE="$(node --version 2>/dev/null || echo none)"
DEPS_STORE="$(ws_root)/.worktrees/.deps"

deps_key() {
  [ -f "$1/package-lock.json" ] || return 0
  { cat "$1/package-lock.json"
    if [ -d "$1/patches" ]; then find "$1/patches" -type f -print0 | sort -z | xargs -0 -r cat; fi
  } | sha256sum | cut -c1-16
}
_deps_want()  { printf 'key=%s node=%s' "$(deps_key "$1")" "$DEPS_NODE"; }
_deps_entry() { printf '%s/%s-%s' "$DEPS_STORE" "$(deps_key "$1")" "$DEPS_NODE"; }

deps_current() {
  [ -f "$1/package-lock.json" ] && [ -f "$1/node_modules/.package-lock.json" ] \
    && [ "$(cat "$1/node_modules/$DEPS_MARK" 2>/dev/null)" = "$(_deps_want "$1")" ]
}

deps_linked() {
  local e; e="$(_deps_entry "$1")/node_modules/$DEPS_MARK"
  [ -f "$e" ] && [ -f "$1/node_modules/$DEPS_MARK" ] && [ "$1/node_modules/$DEPS_MARK" -ef "$e" ]
}

# _deps_publish <dir> <entry> — hardlink the tree's complete node_modules into the store as <entry>.
# The tree is not touched (it already shares every inode), so a live serve never sees a gap.
_deps_publish() {
  local dir="$1" entry="$2" tmp="$DEPS_STORE/.publish.$$"
  rm -rf "$tmp"; mkdir -p "$tmp"
  cp -al "$dir/node_modules" "$tmp/node_modules" || { rm -rf "$tmp"; return 1; }
  rm -rf "$tmp/node_modules/.cache" "$tmp/node_modules/.vite" "$tmp/node_modules/.angular"
  find "$tmp/node_modules" -type f -perm /222 -exec chmod a-w {} + 2>/dev/null
  rm -rf "$entry" && mv "$tmp" "$entry"
}

# _deps_clone <entry> <dir> — swap <dir>/node_modules for a clone of <entry> (two renames: no real gap).
# A failed swap puts the previous node_modules back and returns 1 — never a tree left without deps.
_deps_clone() {
  local entry="$1" dir="$2" tmp="$DEPS_STORE/.clone.$$" old="$DEPS_STORE/.old.$$"
  rm -rf "$tmp" "$old"
  cp -al "$entry/node_modules" "$tmp" || { rm -rf "$tmp"; return 1; }
  if [ -e "$dir/node_modules" ] || [ -L "$dir/node_modules" ]; then
    mv "$dir/node_modules" "$old" || { rm -rf "$tmp"; return 1; }
  fi
  if ! mv "$tmp" "$dir/node_modules"; then
    if [ -e "$old" ] || [ -L "$old" ]; then mv "$old" "$dir/node_modules"; fi
    rm -rf "$tmp"; return 1
  fi
  touch "$dir/node_modules" "$entry"
  rm -rf "$old"
}

_deps_locked() {   # _deps_locked <entry> <cmd…> — one builder per store entry; others wait (≤ 30 min)
  local fd rc=0
  exec {fd}>"$(lock_path "deps-${1##*/}")"
  flock -w 1800 "$fd" || { echo "🔴 timed out waiting for the deps-store lock of ${1##*/} (another install)"; exec {fd}>&-; return 1; }
  shift; "$@" || rc=$?
  exec {fd}>&-
  return "$rc"
}

deps_link() {
  local dir="$1" log="${2:-/dev/null}" entry
  [ -f "$dir/package-lock.json" ] || return 2
  mkdir -p "$DEPS_STORE" "${log%/*}" 2>/dev/null
  entry="$(_deps_entry "$dir")"
  _deps_locked "$entry" _deps_link "$dir" "$log" "$entry"
}
_deps_link() {
  local dir="$1" log="$2" entry="$3"
  if [ ! -f "$entry/node_modules/$DEPS_MARK" ]; then
    echo "→ npm ci --force — new lock for the deps store, this can take a few minutes (log $log)"
    [ -L "$dir/node_modules" ] && rm -f "$dir/node_modules"
    ( cd "$dir" && npm ci --force --prefer-offline --no-audit --no-fund ) >"$log" 2>&1 || return 1
    _deps_want "$dir" >"$dir/node_modules/$DEPS_MARK"
    _deps_publish "$dir" "$entry" || { echo "🔴 could not publish node_modules into $entry"; return 1; }
    touch "$dir/node_modules" "$entry"
    echo "✓ npm ci --force done ($(grep -E '^added [0-9]+' "$log" | tail -1 || true)) — stored as ${entry##*/}"
    return 0
  fi
  deps_linked "$dir" && { touch "$entry"; return 0; }
  _deps_clone "$entry" "$dir" || { echo "🔴 hardlink clone of ${entry##*/} failed"; return 1; }
  echo "✓ node_modules linked from the deps store (${entry##*/}) — npm ci skipped"
}

deps_adopt() {
  local dir="$1" entry
  deps_current "$dir" || return 1
  deps_linked "$dir" && return 0
  mkdir -p "$DEPS_STORE"
  entry="$(_deps_entry "$dir")"
  _deps_locked "$entry" _deps_adopt "$dir" "$entry"
}
_deps_adopt() {
  if [ -f "$2/node_modules/$DEPS_MARK" ]; then
    _deps_clone "$2" "$1" && echo "✓ node_modules swapped for a clone of ${2##*/} — its own copy freed"
  else
    _deps_publish "$1" "$2" && touch "$2" && echo "✓ node_modules published into the deps store as ${2##*/}"
  fi
}

deps_prune() {
  local keep="${1:-2}" d n=0 fd
  [ -d "$DEPS_STORE" ] || return 0
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    if [ ! -f "$d/node_modules/$DEPS_MARK" ]; then            # no marker — never published whole, not in use
      exec {fd}>"$(lock_path "deps-${d##*/}")"; flock -n "$fd" && rm -rf "$d"; exec {fd}>&-; continue
    fi
    [ "$(stat -c %h "$d/node_modules/$DEPS_MARK")" -gt 1 ] && continue   # a tree links it
    n=$((n + 1)); [ "$n" -le "$keep" ] && continue
    exec {fd}>"$(lock_path "deps-${d##*/}")"
    if flock -n "$fd"; then rm -rf "$d" && echo "  deps store: pruned unused ${d##*/}"; fi
    exec {fd}>&-
  done < <(ls -1dt "$DEPS_STORE"/*/ 2>/dev/null | sed 's#/$##')
  # scratch dirs (.clone/.old/.publish.<pid>) of a process that died mid-swap; a live one is in use
  for d in "$DEPS_STORE"/.clone.* "$DEPS_STORE"/.old.* "$DEPS_STORE"/.publish.*; do
    [ -e "$d" ] || continue
    kill -0 "${d##*.}" 2>/dev/null || rm -rf "$d"
  done
  return 0
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  set -uo pipefail
  case "${1:-status}" in
    adopt) deps_adopt "${2:?usage: deps-store.sh adopt <dir>}" || { echo "▲ ${2##*/}: node_modules not current for its lock — run worktree-setup.sh"; exit 1; } ;;
    prune) deps_prune "${2:-2}" ;;
    status)
      for d in "$DEPS_STORE"/*/; do
        [ -f "$d/node_modules/$DEPS_MARK" ] || continue
        printf '%s  trees=%s  %s\n' "$(basename "$d")" "$(( $(stat -c %h "$d/node_modules/$DEPS_MARK") - 1 ))" "$(du -sh "$d" 2>/dev/null | cut -f1)"
      done ;;
    *) echo "usage: deps-store.sh status | prune [keep] | adopt <dir>"; exit 2 ;;
  esac
fi
