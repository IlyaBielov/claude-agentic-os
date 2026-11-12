#!/usr/bin/env bash
# tests/merge-siblings-selftest.sh — ~1 s, a temp git repo only: lib/merge-siblings.sh, the «one component, two sides»
# check of merge-to-dev.sh (L-117). Run it after touching either.
#   1. msib_list: the component's other files, specs and other components excluded; a non-component path → nothing
#   2. msib_differ: only siblings whose content differs between two refs
#   3. msib_off_side: a sibling in the tree that is not the taken side's version → reported with a count; one listed
#      in the skip file → silent; all siblings from the same side → nothing
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
. "$S/lib/merge-siblings.sh"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
R="$T/repo"; D="src/app/x"; mkdir -p "$R/$D"
g() { git -C "$R" -c user.email=t@t -c user.name=t "$@"; }
g init -q -b dev
for e in ts html scss spec.ts; do printf 'base %s\n' "$e" > "$R/$D/a.component.$e"; done
printf 'other\n' > "$R/$D/b.component.ts"; printf 'svc\n' > "$R/$D/a.service.ts"
g add -A && g commit -q -m base
g checkout -q -b feature
printf 'feature ts\n' > "$R/$D/a.component.ts"; printf 'feature scss\nmore\n' > "$R/$D/a.component.scss"
g commit -q -am feature

# 1
check "list: siblings of a.component.ts" "$(msib_list "$R" dev "$D/a.component.ts" | sort | paste -sd' ' -)" \
  "$D/a.component.html $D/a.component.scss"
check "list: a non-component path → nothing" "$(msib_list "$R" dev "$D/a.service.ts")" ""
# 2
check "differ: only the changed sibling" "$(msib_differ "$R" dev feature "$D/a.component.html")" \
  "$D/a.component.scss
$D/a.component.ts"
check "differ: none when the siblings are equal" "$(msib_differ "$R" dev feature "$D/b.component.ts")" ""
# 3 — the tree has .ts from dev (taken) but .scss from the feature
W="$T/tree"; g worktree add -q --detach "$W" feature 2>/dev/null
git -C "$R" show "dev:$D/a.component.ts" > "$W/$D/a.component.ts"
out="$(msib_off_side "$R" "$W" dev "$D/a.component.ts" "")"
check "off-side: .scss not dev's → reported with its count" "$out" "$D/a.component.scss	3"
printf '%s\n' "$D/a.component.scss" > "$T/skip"
check "off-side: a sibling settled explicitly → silent" "$(msib_off_side "$R" "$W" dev "$D/a.component.ts" "$T/skip")" ""
git -C "$R" show "dev:$D/a.component.scss" > "$W/$D/a.component.scss"
check "off-side: every sibling from the same side → nothing" "$(msib_off_side "$R" "$W" dev "$D/a.component.ts" "")" ""

echo "merge-siblings selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
