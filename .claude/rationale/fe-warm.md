# fe-warm — why

## L-095
ISTL-7710 r2 (2026-10-28): the spec-author wrote 3 RED tests at 12:44:14, inside the warm runner's first full build (12:43:52–12:45:13). Angular's watcher starts watching only after that build, so the edit never existed for it; the primed cycle after it reported «Added: 0, Modified: 0 — No test specifications to rerun», L-075's `began > latest` check read that as «the edit is in», and `fe-check test` answered «5 passed» on an 8-test file. The PASS went into ac-runs.md and fe-check's tree cache, so even `cold test` answered cached; only FE_CHECK_NO_CACHE=1 showed the 3 failures, and red-proof later called AC3 UNPROVEN. Now any file under WATCH_ROOTS written in [start, full_at) makes the reader answer rc 6, and fe-check restarts the runner.
