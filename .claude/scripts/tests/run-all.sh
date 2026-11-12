#!/usr/bin/env bash
# run-all.sh — every selftest of the Agentic OS scripts, one line each, then the tally.
#
# The selftests build their own temp dirs and never touch a live worktree (rules/flow-os-internals.md).
# Run after moving or touching any script they cover; § 4 of an OS change runs it before the commit.
#   bash .claude/scripts/tests/run-all.sh          # last line: TESTS: n passed · m failed (exit 1 on any failure)
#   bash .claude/scripts/tests/run-all.sh -v       # also prints the tail of a failing test's output
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
V=0; [ "${1:-}" = "-v" ] && V=1
PASS=0; FAIL=0
for t in limits-selftest.sh fix-list-selftest.sh perf-compare-selftest.sh rule_scan-selftest.sh plan-cases-diff-selftest.sh db-ledger-selftest.sh impl-ledger-selftest.sh merge-siblings-selftest.sh \
         notify-selftest.sh dev-access-selftest.sh codex-profile.test.sh codex-run-selftest.sh workflows-selftest.js fe-warm-selftest.py; do
  case "$t" in
    *.py) out="$(timeout 600 python3 -I "$HERE/$t" 2>&1)"; rc=$? ;;
    *.js) out="$(timeout 600 node "$HERE/$t" 2>&1 </dev/null)"; rc=$? ;;
    *)    out="$(timeout 600 bash "$HERE/$t" 2>&1 </dev/null)"; rc=$? ;;
  esac
  if [ "$rc" -eq 0 ]; then PASS=$((PASS+1)); echo "🟢 $t"
  else FAIL=$((FAIL+1)); echo "🔴 $t — exit $rc"; [ "$V" = 1 ] && printf '%s\n' "$out" | tail -15 | sed 's/^/   /'; fi
done
echo "TESTS: $PASS passed · $FAIL failed"
[ "$FAIL" -eq 0 ]
