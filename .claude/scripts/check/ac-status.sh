#!/usr/bin/env bash
# ac-status.sh — the ticket's acceptance criteria, ticked by one parser (lib/criteria.ts),
# plus every place plan.md, the spec map and verify.md disagree.
#
# One parser for every gate (lib/criteria.ts via lib/ac-status.ts):
# a per-AC table built by hand at a gate drifted from the pane — verify rows named loosely
# (`R7 prod build`, `R1, R2 — carried`) ticked nothing, criteria the plan called «already true» read
# as gaps. Run it at the Plan gate (fates, map ↔ ticket) and after every verify round (row names).
# Costs 0 tokens.
#
# Usage: ac-status.sh <KEY | work dir> [--json | --ship | --howto]
# --howto (dev-push Q1 after an auto review, L-061): the last verify round as a hand-test plan — per row the
#   name, role, pages as http://localhost:<port>/<route> (.worktrees/.ports), what was checked; writes
#   work/<KEY>/dev-test-plan.md, prints it, last line READY: (exit 0) · REFUSED: no verify round (exit 2).
# --ship (ship-preflight.sh): every criterion this round proves has a ★ that ran and passed on the code being
#   shipped — a unit ★ by its ac-runs.md PASS, an e2e / check ★ by a verify row naming it verbatim in a round
#   whose tree differs from the worktree in none of the row's Files-cell runtime files that the ticket
#   touches (specs, notes and origin/main's files moved by a rebase do not count — ac-ledger's rule), not
#   «by hand» unless the person deferred its test — a carried row judged by the row it was carried from,
#   a `--carry` forced one never counts — and no id it names (prefix: a family id) in e2e-known-red.txt.
#   Plans from 2026-10-18 on: an e2e ★ row must read `PASS (e2e: <id>)` naming the ★'s own test (a PASS row that
#   cites none takes the Target cell's ids), and the newest line of that id in work/<KEY>/e2e-runs.tsv (e2e.sh
#   writes it from Playwright's report) on undrifted FE code and on the current e2e code of ITS spec file
#   (`e2e.sh code-id`: shared support code + that spec — another test's spec never voids it) must be green.
#   Ledger lines from before 2026-10-20 carry the whole-repo id and no longer match (L-036).
#   Prints only the gaps (`🔴 unproven-headline: …`), last line SHIP-READY (exit 0) · UNPROVEN=<n> (exit 1) ·
#   SKIP: (no ★ in the map, exit 0).
# Exit: 0 = CLEAN, 1 = FINDINGS=<n> (each one line, 🟠), 2 = REFUSED. A verify-side finding while a plan or
# implement round is newer than the last verify round is 🔵 «чекає перевірки»: listed, not counted.
set -uo pipefail

WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ARG=${1:?usage: ac-status.sh <KEY|work dir> [--json|--ship|--howto]}
if [ -d "$ARG" ]; then D="$ARG"; else D="$WS/.claude/work/$ARG"; fi
[ -d "$D" ] || { echo "REFUSED: no work dir at $D"; exit 2; }
command -v node >/dev/null || { echo "REFUSED: node not on PATH"; exit 2; }
NODE_NO_WARNINGS=1 exec node "$WS/.claude/scripts/lib/ac-status.ts" "$D" "${2:-}"
