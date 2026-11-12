# merge-siblings.sh — sourced by merge-to-dev.sh: the files of ONE Angular component taken from different sides.
#
# WHY (2026-11-12, L-117, rationale/os-2026-11.md § 10): `--take-dev` of `set-password.component.ts` took dev's class
# while its `.html` / `.scss` merged clean from the feature's side. The template / class mismatch reached dev-ci
# (TS2339); the `.scss` drift failed nothing at all (a dropdown lost its position). A component is one unit: its
# `.ts` / `.html` / `.scss` / `.css` must agree. Not a stop — the person or `merge-resolver` decides — but never silent.
#
#   msib_list <repo> <ref> <path>          → the other files of <path>'s component in <ref> (same dir, same stem up to
#                                            `.component.`; specs excluded), one per line
#   msib_differ <repo> <a> <b> <path>      → siblings whose content differs between refs <a> and <b>, one per line
#   msib_off_side <repo> <tree> <ref> <path> <skip-file>
#                                          → siblings whose file in the worktree <tree> is NOT <ref>'s version (the side
#                                            <path> was taken from), as `<sibling>\t<changed lines>`; paths listed in
#                                            <skip-file> (resolved explicitly) are skipped

msib_stem() { case "$1" in *.component.*) printf '%s\n' "${1%%.component.*}.component" ;; *) return 1 ;; esac; }

msib_list() {   # <repo> <ref> <path>
  local stem dir; stem="$(msib_stem "$3")" || return 0; dir="$(dirname "$3")"
  git -C "$1" ls-tree --name-only "$2" -- "$dir/" 2>/dev/null \
    | grep -E "^$(printf '%s' "$stem" | sed 's/[.[\*^$/]/\\&/g')\.(ts|html|scss|css)$" | grep -vxF -- "$3" || true
}

msib_differ() {   # <repo> <a> <b> <path>
  local s
  { msib_list "$1" "$2" "$4"; msib_list "$1" "$3" "$4"; } | sort -u | while IFS= read -r s; do
    [ -n "$s" ] || continue
    cmp -s <(git -C "$1" show "$2:$s" 2>/dev/null) <(git -C "$1" show "$3:$s" 2>/dev/null) || printf '%s\n' "$s"
  done
}

msib_off_side() {   # <repo> <tree> <ref> <path> <skip-file>
  local s n
  { msib_list "$1" "$3" "$4"; ( cd "$2" 2>/dev/null && git ls-files -- "$(dirname "$4")/" ) | while IFS= read -r s; do
      [ "$(msib_stem "$s" 2>/dev/null)" = "$(msib_stem "$4")" ] && [ "$s" != "$4" ] && [[ "$s" =~ \.(ts|html|scss|css)$ ]] \
        && [[ "$s" != *.spec.ts ]] && printf '%s\n' "$s"; done; } | sort -u | while IFS= read -r s; do
    [ -n "$s" ] || continue
    [ -n "${5:-}" ] && grep -qxF -- "$s" "$5" 2>/dev/null && continue
    if ! cmp -s <(git -C "$1" show "$3:$s" 2>/dev/null) "$2/$s" 2>/dev/null; then
      n="$(diff <(git -C "$1" show "$3:$s" 2>/dev/null) "$2/$s" 2>/dev/null | grep -c '^[<>]')"
      printf '%s\t%s\n' "$s" "$n"
    fi
  done
}
