#!/usr/bin/env bash
# fix-list.sh — the ONE writer of work/<KEY>/fix-list.md rounds, from structured results (os-rebuild 3.3).
#
# WHY: the main loop composed every fix-list round by hand from the review markdown and verify.md — reading
# both whole into its context each round (ISTL-7923: 4 rounds), and the shape drifted (an item without its
# criterion, a FAILED row without its repro). Here the round comes from the review workflow's saved JSON
# (wf-result.sh → work/<KEY>/review.result.json) and the last verify round; the main loop only adds what its
# settling decided (`add` / `sub`), one line per call.
#
# Usage: fix-list.sh <KEY> round [--from review|check|push] [--review <json>] [--verify]
#            one item per confirmed 🔴 and ⚠ unverified blocking finding (its failing input under it) and,
#            with --verify, per FAILED row of verify.md's last round (its repro / expect lines verbatim);
#            the criterion from the spec map (scenarios.md: a finding's file in a row's Files, a row by title),
#            else `own`; in the ticket's order
#        fix-list.sh <KEY> add "<item line>"     one more `- AC<n> · …` item in the open round
#        fix-list.sh <KEY> sub "<sub line>"      one `  - …` line under the open round's last item
#            (resolved at gate · departs · red-spec · failing-input-waived — rules/flow-phase-report.md § 4)
#        fix-list.sh <KEY> failed                print verify.md's last round's FAILED rows as items (read-only)
#        MICRO_ROUNDS=1 (os-rebuild 5.1 — a micro fix is no round: `## micro <n>`, not `## round N`, nothing in state.md):
#        fix-list.sh <KEY> micro-check --review <json> | --replay   may these findings go as a micro fix (read-only;
#            READY: micro <n> … · SKIP: round — <why>); --replay judges every archived review round the same way
#        fix-list.sh <KEY> micro --review <json>  append `## micro <n> — from review · <ISO>`, print its items (REFUSED when
#            micro-check would say SKIP: > 5 items, an item without file:line, a spec / new test / FAILED row, the cap of 3)
#        fix-list.sh <KEY> micro-close <n> "<verdict>"   `closed: micro <n> · <ISO> · <verdict>`
# Last line: WROTE: … · REFUSED: … · ERROR: …   Exit: 0 · 2.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"
KEY=${1:-}
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "ERROR: usage: fix-list.sh <KEY> round|add|sub|failed …"; exit 2; }
shift
D="$(ws_root)/.claude/work/$KEY"
[ -d "$D" ] || { echo "ERROR: no work dir $D"; exit 2; }
MODE=${1:-}; shift || true
case "$MODE" in
  round|add|sub|failed|micro|micro-close|micro-check) ;;
  *) echo "ERROR: usage: fix-list.sh <KEY> round|add|sub|failed|micro|micro-close|micro-check …"; exit 2 ;;
esac
[ "$MODE" != micro-check ] || exec python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/fix_list.py" "$MODE" "$D" "$@"
# one writer at a time (the main loop and a retried workflow transport)
exec 9>"$(lock_path "fix-list-$KEY")"; flock -w 30 9 || { echo "REFUSED: fix-list.md of $KEY is locked"; exit 2; }
python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/fix_list.py" "$MODE" "$D" "$@"
