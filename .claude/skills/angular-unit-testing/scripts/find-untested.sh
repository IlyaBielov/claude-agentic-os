#!/usr/bin/env bash
# find-untested.sh [dir]
# List Angular source files (component/service/pipe/directive) that have NO sibling
# *.spec.ts. Repo-agnostic: [dir] defaults to <ng-root>/src. Exit 0 always (report tool).
set -euo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_lib.sh
. "$SDIR/_lib.sh"

ROOT="$(find_ng_root "$PWD")" || { echo "ERROR: no angular.json found upward from $PWD" >&2; exit 1; }
DIR="${1:-$ROOT/src}"
[ -d "$DIR" ] || { echo "ERROR: no such dir: $DIR" >&2; exit 1; }

total=0; untested=0
while IFS= read -r f; do
  is_source_ts "$f" || continue
  case "$(ng_kind "$f")" in component|service|pipe|directive) ;; *) continue ;; esac
  total=$((total+1))
  spec="$(spec_of "$f")"
  if [ ! -f "$spec" ]; then
    untested=$((untested+1))
    printf '%s\t[%s]\n' "${f#"$ROOT"/}" "$(ng_kind "$f")"
  fi
done < <(find "$DIR" -type f -name '*.ts' ! -name '*.spec.ts' ! -name '*.d.ts' | sort)

echo "----------------------------------------------------------------"
echo "untested: $untested / $total classified source files under ${DIR#"$ROOT"/}"
