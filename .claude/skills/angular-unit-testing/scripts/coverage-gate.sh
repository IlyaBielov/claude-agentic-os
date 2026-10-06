#!/usr/bin/env bash
# coverage-gate.sh [min] [--metric lines|statements|branches|functions]
# Run the full suite with coverage (Vitest builder) and FAIL if the chosen metric is
# below <min> (default 80, metric=lines). Prints the global summary.
# Requires: @vitest/coverage-v8 installed and angular.json test options with a json-summary
#   reporter so coverage/coverage-summary.json is written (Angular builder option names):
#   "codeCoverageReporters": ["text","html","json-summary","lcov"],
#   "codeCoverageExclude": ["**/assets/**","**/*.spec.ts","src/environments/**", ...]
set -euo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_lib.sh
. "$SDIR/_lib.sh"

MIN=80
METRIC="lines"
while [ $# -gt 0 ]; do
  case "$1" in
    --metric) METRIC="${2:?}"; shift 2 ;;
    *[!0-9]*) echo "ERROR: bad arg '$1'" >&2; exit 2 ;;
    *) MIN="$1"; shift ;;
  esac
done
case "$METRIC" in lines|statements|branches|functions) ;; *) echo "ERROR: bad --metric $METRIC" >&2; exit 2 ;; esac

ROOT="$(find_ng_root "$PWD")" || { echo "ERROR: no angular.json found upward from $PWD" >&2; exit 1; }
cd "$ROOT"

# v8 coverage is EMPTY in browser mode — it must run on a jsdom target. If the project defines a
# dedicated jsdom `test-cov` target (the skill's convention for browser-first repos), use it;
# otherwise fall back to the default `test` target (correct only when it is jsdom-first).
PROJ="$(ng_project "$ROOT")"
if [ -n "$PROJ" ] && ng_has_target "$ROOT" "$PROJ" "test-cov"; then
  echo "→ ng run $PROJ:test-cov --no-watch  (jsdom coverage; gate: $METRIC >= $MIN%)"
  npx ng run "$PROJ:test-cov" --no-watch
else
  echo "→ ng test --no-watch --code-coverage  (gate: $METRIC >= $MIN%; assumes jsdom-first default)"
  npx ng test --no-watch --code-coverage
fi

SUM="$ROOT/coverage/coverage-summary.json"
[ -f "$SUM" ] || { echo "ERROR: $SUM not found — enable the 'json-summary' coverage reporter in the coverage target's angular.json options." >&2; exit 1; }

read -r PCT < <(node -e '
  const s=require(process.argv[1]); const m=process.argv[2];
  const p=s.total?.[m]?.pct; if(p==null){console.error("metric not in summary:",m);process.exit(1);} console.log(p);
' "$SUM" "$METRIC")

echo "----------------------------------------------------------------"
node -e '
  const s=require(process.argv[1]).total;
  for (const k of ["lines","statements","branches","functions"])
    console.log(`  ${k.padEnd(11)} ${s[k].pct}%  (${s[k].covered}/${s[k].total})`);
' "$SUM"
echo "----------------------------------------------------------------"

awk -v p="$PCT" -v m="$MIN" 'BEGIN{ exit !(p+0 >= m+0) }' \
  && { echo "PASS: $METRIC ${PCT}% >= ${MIN}%"; exit 0; } \
  || { echo "FAIL: $METRIC ${PCT}% < ${MIN}%"; exit 1; }
