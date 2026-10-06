#!/usr/bin/env bash
# run-affected-specs.sh [base-ref]
# Run ONLY the specs affected by your current changes, headless, via the Vitest builder.
# Mapping: changed source file foo.ts -> its sibling foo.spec.ts (if present); changed
# spec files are included directly. base-ref defaults to origin/main (falls back to HEAD).
# Requires: angular.json `test` target on @angular/build:unit-test (the Vitest builder).
set -euo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_lib.sh
. "$SDIR/_lib.sh"

ROOT="$(find_ng_root "$PWD")" || { echo "ERROR: no angular.json found upward from $PWD" >&2; exit 1; }
cd "$ROOT"

BASE="${1:-}"
if [ -z "$BASE" ]; then
  if git rev-parse --verify -q origin/main >/dev/null; then BASE="origin/main"; else BASE="HEAD"; fi
fi

# git prints paths relative to the repo top-level, which may differ from the ng root — resolve
# candidates against the git root for the -f checks, then emit --include globs relative to ROOT.
GITROOT="$(git rev-parse --show-toplevel 2>/dev/null || echo "$ROOT")"

# Collect changed .ts (committed vs base + working tree), map to spec siblings.
mapfile -t CHANGED < <(
  { git diff --name-only "$BASE"...HEAD 2>/dev/null; git diff --name-only; git ls-files --others --exclude-standard; } \
    | grep -E '\.ts$' | sort -u
)

specs=()
for f in "${CHANGED[@]:-}"; do
  [ -n "$f" ] || continue
  abs="$GITROOT/$f"
  case "$f" in
    *.spec.ts) [ -f "$abs" ] && specs+=("$abs") ;;
    *.d.ts) ;;
    *.ts)
      s="$(spec_of "$abs")"
      [ -f "$s" ] && specs+=("$s")
      ;;
  esac
done

# de-dup
mapfile -t specs < <(printf '%s\n' "${specs[@]:-}" | sed '/^$/d' | sort -u)

if [ "${#specs[@]}" -eq 0 ]; then
  echo "No affected specs found (base: $BASE). Nothing to run."
  exit 0
fi

echo "Affected specs (base: $BASE):"
printf '  %s\n' "${specs[@]}"
echo "----------------------------------------------------------------"

# The unit-test builder accepts repeatable --include globs, resolved from the project root (cwd=ROOT).
inc=()
for s in "${specs[@]}"; do inc+=("--include=${s#"$ROOT"/}"); done
set -x
npx ng test --no-watch "${inc[@]}"
