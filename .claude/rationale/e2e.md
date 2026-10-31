## L-036
ISTL-7706 (2026-10-20): verify edited one spec (`my-leads-live-count.spec.ts`) seconds after PERF-01 and FILTER-01 ran green; `e2e_code_id` hashed the whole e2e worktree, so `ship-preflight ## ac` called four ★ unproven and a «Довести» round re-ran the same three tests (~8 min). AC7 failed too, only because its verify row did not repeat the Target id that was green in `e2e-runs.tsv`.
The e2e code id is now per spec file: the shared support code (no `*.spec.ts`, `*.md`, `Documentation/**`) plus that test's own spec, hashed once by `e2e.sh code-id` for both `e2e-results.py` and `ac-status.ts --ship`. A strict PASS row that cites no `(e2e: <id>)` takes its Target ids, so the ledger decides. Ledger lines from before the change carry the whole-repo id and simply stop matching.

## L-048 — a held click waits out the app's timing (ISTL-7787 retro-4)
The verify agent's `resetAllWithHumanClick()` held Reset 250 ms to land after the 200 ms echo window, so the
test stood on the healthy side of the very defect (a click ≤ 30 ms left `0`). The window was removed in r4;
the hold and its comment stayed, and in r5 a commented-out `clearShownBounds()` was not caught by FILTER-07.
`rules/flow-tdd-bdd.md` («No greenwashed bugs») and their `playwright-conventions.md` («No `page.waitForTimeout()`»)
forbid it, and the author even wrote «(no `waitForTimeout`)» — a rule read and stepped around. `e2e.sh lint`
now fails an added `waitForTimeout(` or a `delay:` ≥ 100 ms unless the line names its reason with
`// e2e-hold: <why>`, which the reviewer then sees.

## L-056
ISTL-7858 (2026-10-23): the saved admin login of `:4208` (from 15.10) answered 401, so verify set the custom price by a `route.fetch` mock in round 1, again in round 2 and once more for the push screenshots — both AC1 browser rows were checked on a rewritten GET, not on data an admin set, while the e2e suite logged in by itself and did the real admin PATCH. Nothing checked a saved login before verify; `e2e.sh doctor --key` (run by /dev-review before verify) did not look at logins. First proposed in ISTL-7708 retro-2 friction 5 (dead login on `:4203`) and never recorded. Doctor now opens `/leads` with each saved state of the port (a revoked token passes any exp check), ports the newest live state of the same role from another port over a dead one (the dead one kept as `.dead`), and prints ✗ when the role is dead everywhere.

## L-058
ISTL-7858 (2026-10-23): (a) verify changed `subscriptions/requests.ts` and `responses.ts` and reconciled only `ui-auto-match.md`; the e2e repo's pre-commit map-freshness hook wanted `subscriptions-premiums.md` too and refused the commit at /dev-push, and the verify agent had to be resumed to fix the map. `cmd_lint` ran map freshness only over committed work (`rev-list origin/main..HEAD` ≠ 0), and verify commits nothing — so the check was silent until the push. It now also runs `--staged` on a throwaway index of the whole uncommitted tree (the real index untouched). (b) in round 2 verify tightened FLOW-02 and re-ran only it (`verify.md`: «re-run only the red ids … a green test is never run twice»), but `e2e_code_id` hashes the whole spec file, so READ-02 (AC2) and UPDATE-06 (AC4) in the same file lost their proof and `ship-preflight` gave NEEDS-DECISION (2 headlines unproven); the whole file was re-run, 1.6 min. L-036 settled that an edit to ANOTHER spec file voids nothing; a shared file it did not cover. A `--grep` run now adds the ids of each run file whose last `e2e-runs.tsv` row (col 5 spec, col 6 code id) is on another code id. ~5 min.

## L-080
ISTL-7708 (2026-10-26): о 12:26 сесія аудиту OS за вибором «Усе, і на GitHub» запустила `e2e.sh teardown <KEY> --force` для шести тікетів, і серед них був ISTL-7708 посеред фікс-раунду 1 (`implement started` без `done`): e2e-worktree із 7 незакоміченими файлами і новим ★ UI-LEADFEED-PAGE-03 зник. Селектор тієї сесії показав його нейтральною 🔵, бо будувався з виводу git. Тести писали заново, red-proof повторили, ~14 хв. `--force` перевіряв лише git, а не те, чи тікет зараз у роботі. Тепер teardown відмовляє, коли останній рядок фази в `work/<KEY>/state.md` — `started`; обійти можна лише явним `--force-live`.

## L-091 — lint runs every gate and names each that failed (ISTL-7911 retro-1)
In verify round 1 `e2e.sh lint` went red on tsc + eslint («✖ 86 problems (75 errors, 11 warnings)»); `cmd_lint` was a
chain of early `return 1`, so `check_test_ids.py` (and the L-058 map check after it) never ran. The last 3 lines
(eslint's «0 errors and 1 warning potentially fixable») read as «1 warning» and were noted as non-blocking. At push
the e2e repo's test-id hook refused the commit: 9 ids shared by 2–4 tests each; the ticket's e2e tests stayed
uncommitted, no e2e PR. ~10 min plus a separate push gate. Every gate now runs; the last line lists all that failed
(`FAIL  lint — tsc + eslint; test ids — their commit hook refuses`), so `verify-flow.js`'s tail shows them.
