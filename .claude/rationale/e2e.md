## L-036
ISTL-7706 (2026-10-20): verify edited one spec (`my-leads-live-count.spec.ts`) seconds after PERF-01 and FILTER-01 ran green; `e2e_code_id` hashed the whole e2e worktree, so `ship-preflight ## ac` called four ★ unproven and a «Довести» round re-ran the same three tests (~8 min). AC7 failed too, only because its verify row did not repeat the Target id that was green in `e2e-runs.tsv`.
The e2e code id is now per spec file: the shared support code (no `*.spec.ts`, `*.md`, `Documentation/**`) plus that test's own spec, hashed once by `e2e.sh code-id` for both `e2e-results.py` and `ac-status.ts --ship`. A strict PASS row that cites no `(e2e: <id>)` takes its Target ids, so the ledger decides. Ledger lines from before the change carry the whole-repo id and simply stop matching.

## L-048 — a held click waits out the app's timing (ISTL-7787 retro-4)
The verify agent's `resetAllWithHumanClick()` held Reset 250 ms to land after the 200 ms echo window, so the
test stood on the healthy side of the very defect (a click ≤ 30 ms left `0`). The window was removed in r4;
the hold and its comment stayed, and in r5 a commented-out `clearShownBounds()` was not caught by FILTER-07.
`rules/tdd-bdd.md` («No greenwashed bugs») and their `playwright-conventions.md` («No `page.waitForTimeout()`»)
forbid it, and the author even wrote «(no `waitForTimeout`)» — a rule read and stepped around. `e2e.sh lint`
now fails an added `waitForTimeout(` or a `delay:` ≥ 100 ms unless the line names its reason with
`// e2e-hold: <why>`, which the reviewer then sees.
