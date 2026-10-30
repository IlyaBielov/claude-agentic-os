# lib/e2e-results.py + e2e.sh verdict — why their rules exist

## L-111
ISTL-7911 (2026-10-28): the e2e-author's run of checkout-variant.spec.ts (widened to the whole file by L-058) was
cut by the 600 s Bash limit. Playwright marked the 14 tests it never reached `unexpected`; the ledger wrote them
`failed` and e2e.sh said FAIL. Two days later ac-status --ship read FLOW-13/19 as unproven from that run although
they were green on the same tree 13 min earlier, and the publish window blocked a re-run — a «Докази» dispute.
A test whose results are all `interrupted` (or none) is now `skipped`, and a run whose log shows interrupted /
did-not-run tests ends PARTIAL with the ids still owed, so the caller re-runs them instead of diagnosing reds.
