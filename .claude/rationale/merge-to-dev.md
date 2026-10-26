
## L-030
ISTL-7711 (2026-10-19, extends L-003): PR #937 conflicted on subscription2-edit-summary.component.html. L-003 flagged it as a --take-dev candidate, but the --take-feature option did not say the feature side calls onSwipe(), which dev had removed from the .ts. The user picked feature, the merged tree went red and was rebuilt (~6 min). report_categories now names, for a *.component.html CONTENT conflict, every bare call the feature side adds that dev's .ts of the same component does not contain.

## L-032
ISTL-7708 (2026-10-19): `--verify` printed «merged tree GREEN» (tsc + lint + 2309 tests) while the feature's
own `scripts/check-icons.mjs` failed on the same tree — 2 orphaned symbols and a dev spec fixture. dev had
also added 23 `file=` consumers and 2 new sprites that merged cleanly as text but would have rendered empty
icons; the build tolerates a static attribute for a removed input, so only the feature's guard sees it.
`run_checks` now runs every `scripts/check-*` the branch added or changed (vs the merge base) after the suite.
Recurring area: ISTL-7691, ISTL-7711.

## L-038
ISTL-7710 (2026-10-19/20): the merge was held at the gate overnight for Dmytro's PR approval; the approved
`--resolve` file (app.module.ts = dev + pendingHttpInterceptor) lived in that session's scratchpad and was
gone the next day, so the first `--verify` exited 3 on the same two conflicts and another session rebuilt the
resolution by hand from the conflict export — same result, but nothing guaranteed it. Approved `--resolve` /
`--rm` now persist in `work/<KEY>/merge/` with the dev and feature blobs, re-applied while both are unchanged.
Recurring area: ISTL-7691, ISTL-7708, ISTL-7711.

## L-064
ISTL-7711 (merged 2026-10-26, 5c87ca76d) bumped eslint 9 → 10 and, through the lock, prettier 3.8.1 → 3.9.10.
PR #943's CI never ran (CONFLICTING → skipped) and `run_lint` linted only the files the merge changed, so the
new rules (`prettier/prettier` on union types, `no-useless-assignment`) hit 35 untouched files: dev-CI lint red
with 52 errors. The ISTL-7708 and ISTL-7706 merges were then verified «clean» on top of the red dev; the person
saw it on a CI screenshot. A merge that changes the lint toolchain re-judges every file, so the delta is the
whole tree. Recurring area: ISTL-7691, ISTL-7700, ISTL-7708, ISTL-7710, ISTL-7711, ISTL-7793.

## L-065
ISTL-7706 (2026-10-26): the merged tree was red on `flag-based-preloading.strategy.spec.ts`, a spec the
feature never touches. dev CI was green on the same sha, so the main loop briefed the implementer «find why the
feature's arrival changes this spec»; ~7.5 min later it showed the spec red on HEAD^1 = origin/dev locally on
its own (`vi.useFakeTimers()` also fakes `requestIdleCallback`, replacing the spec's mock). The CI-vs-local
difference stayed unexplained. The script now answers «whose failure» before anyone starts diagnosing.
