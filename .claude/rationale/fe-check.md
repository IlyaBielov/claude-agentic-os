
## L-029
ISTL-7711 (2026-10-19): removing the signup orphan left two private inject() fields unread; tsc and lint were green, the reviewer caught it and a fix round cost ~17 min. The app pass now runs with --noUnusedLocals; TS6133/6138 in the files the diff changed print as 🟠 and never fail the verdict (the whole app is not clean under that flag).

## L-043 — after-red (ISTL-7793 retro-2)
Fix round 5: the suite went red on a sources spec (check.md round 8, FAIL (suite)); the Check agent did not
report `stillRed` and stop, it rewrote `shownSources` itself and the next gate was green (round 9). The change
skipped the impl-critic and introduced a guest-path regression that review r4 caught — one more fix round
(~16 min). The gate now refuses a non-test file changed after a red suite of the same implement round, so the
flow takes its Stopped path and an implementer makes the change under the critic.

## L-049 — a shared spec's red belongs to the criterion whose scenario went red (ISTL-7856 retro-1)
Every criterion of ISTL-7856 shared one file, `istl-search.component.spec.ts`. In round 1 Green stopped twice on
AC1 although its own tests were green: the red ones were older tests of the same file (`:802 :1104 :1119 :1147`,
then `:625 :660 :2168`). In round 2 the AC2 regression tests, red by design, kept `ac 1` red, the workflow never
reached AC2, and the stop cost three selectors and a guard refusal (state.md «ac 1 red only on the 4 AC2
regression specs of the same file»; session-trace E18–E23). ~25 min. The cause: `ac <n>` put a file in `red` as
soon as any test in it failed, while red-proof.sh already held a criterion to its own scenarios only — and L-042
adds a fix item's sibling spec to the criterion, so a shared file shows up even more often in a fix round. Now
`ac <n>` keeps a red file only when `red-scenarios.py owns` finds one of AC<n>'s unit scenarios among its red
entries; the rest prints as «red elsewhere in a shared spec» and the suite judges it at Check. A plan older than
2026-10-18 (ac-specs.ts `legacy`) keeps the per-file verdict.

## L-068 — a moved lint toolchain re-judges the whole src/ (ISTL-7711 retro-2, 2026-10-26)
ISTL-7711 r2 bumped eslint 9→10 and, through the lock, prettier 3.8→3.9. `step_lint` lints `changed_files dev`, so
check.md wrote `lint: PASS` while 23 files the branch never edited were already red under the new tools; verify ticked
AC10* from check.md, PR #943's CI never ran (CONFLICTING), and merge-to-dev.sh linted only the merge's delta. dev-CI
then showed 52 errors in 35 files: a fix round, follow-up PR #953 and 11 dev-only files fixed in the re-merge commit
(~25 min, 51 min of red dev). The cause: «a file nobody touched keeps its verdict» is false when the tool itself
moves. `lib/lint-tools.sh` `lint_tool_moved` (lock versions of eslint / prettier / their plugins, or their config)
is now shared by `fe-check.sh` step_lint (vs the merge-base with origin/main) and `merge-to-dev.sh` run_lint (L-064).

## L-074 — L-068's base is the branch's last arrival in dev (ISTL-7711 retro-3, 2026-10-26)
L-068 compared the lint toolchain with the merge-base of origin/main. On ISTL-7711 round 3 the eslint 10 bump was
already in dev (and re-linted there by the re-merge, L-064), yet step_lint still saw «moved» and the Check stage
reformatted 10 files outside the plan; two of them then conflicted with dev and needed --take-dev (~16 min). The
base is now `merge-base origin/dev HEAD`: a first round (the bump not in dev yet) still lints the whole src/, a
later round only its delta.

## L-075 — a warm cycle counts only if it began after the newest edit (ISTL-7711 retro-3, 2026-10-26)
The warm runner's first full build ran 11:00:25→11:01:09; the spec-author's edit landed at 11:00:47. `ready` judged
freshness by the cycle's END, so `ac 3` recorded PASS from the old 3-test spec (the file had 7), and red-proof
reported a false UNPROVEN AC3. `ready` now takes the cycle's start line (`cycle_start`); an edit inside a build with
no cycle after it → rc 6, which fe-check already answers with a restart. A log with no start line falls back to
the end time (selftest fixtures; a trimmed log).

## L-083 — prettier judges what the commit hook rewrites (ISTL-7708 retro-5)
ISTL-7708 (2026-10-26/27): fe-check's lint parted from the repo's own lint four times. Check stopped on an eslint
parse error in `maintenance/maintenance.html` (outside `src/`, CI never lints it) and 1084 lines of prettier noise;
after fe-check was narrowed to `src/**`, husky's lint-staged (`"*.{html,scss}": ["prettier --write"]`) reflowed the
same maintenance.html at commit, so the review ran again; after an `eslint.config.js` change the whole-tree mode ran
`prettier --check` over all of `src/` and 4 origin/main `.ts` files that opt out via `eslint-disable prettier/prettier`
failed the gate (prettier ignores that comment, CI runs no standalone prettier); merge-to-dev's `npx eslint` died with
rc 249 and an empty log. ~25 min. The cause: the scripts built their own lint command instead of repeating the repo's
two gates — CI (`npm run lint`, `src/` only) and the commit hook (`.ts` through eslint, html/scss through prettier in
any directory). Now `prettier --check` (and `fix`'s `--write`) takes the ticket's changed files that match
`.lintstagedrc.json`'s prettier globs, any directory, matched by the worktree's micromatch; eslint stays on CI's
scope and whole-tree mode widens eslint only.

## L-101
ISTL-7708 (2026-10-28, retro-6 friction 5): merging origin/main into the ticket branch added @datadog/browser-rum* to package-lock. fe-check ran tsc + lint for 141 s on the old node_modules and failed on TS2307; worktree-setup.sh had to be re-run to relink. Only worktree-setup.sh and merge-to-dev.sh checked lock freshness. fe-check now relinks from the deps store (stopping the warm runner first) when deps_current says the lock moved.

## L-120 — rules visible in the added lines are checked by lint, not the reviewer (ISTL-7923 retro-1)
Implement shipped two `effect()`s writing state through `patchState` and deep relative imports
`../../pages/leads/…` in `shared/utils`. The impl-critic saw the imports and deferred them («layering — Review»);
review made both 🔴, and fix round 1 carried the trigger's rewrite to `rxMethod` and three moved helpers (−1487
lines, 7 files outside the fix-list → `fix-scope.sh` DRIFT). That rewritten trigger then broke twice (L-118). ~10 min.
Both rules ended in «a `reviewer` finding»: nothing mechanical checked them, so a violation surfaced only when the
fix cost a round. `step_lint` now runs `lib/rule_scan.py` on the ADDED lines of the changed .ts files (specs are
spec-tamper's): `deep-relative` — a `../../` specifier landing in another top-level `src/app/<dir>` than the
importer's; `effect-writes` — inside an `effect(` callback (parentheses matched, strings and comments masked) a
`patchState(` or a `.set(` / `.update(` on a signal the file declares. Each hit is a lint FAIL `file:line —
rules/<file>.md`, so `fe-check ac <n>` / `gate` go red inside the implementer's loop. Only added lines, so an old
violation in a touched file never blocks the ticket. Selftest: `bash tests/rule_scan-selftest.sh`.
Retro: history/ISTL-7923/retro-1.md.
