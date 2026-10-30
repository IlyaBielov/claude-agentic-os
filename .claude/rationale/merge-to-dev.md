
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

## L-100
ISTL-7708 (2026-10-28, retro-6 friction 3): after main was merged into a shipped branch, main's ISTL-7761 revert deleted a pipe and two utils that dev still uses. The person approved restoring dev's versions. When dev advanced mid-gate, the rebuild with `--apply` refused the three deleted paths («does not exist in dev», though dev had them): the check looked at the merge tree, which is exactly where a restore is missing. Two extra merged-tree runs, a hand copy and a third Merge gate (~8 min). apply_provided now accepts a path the merge deleted when origin/dev or the feature still has it.

## L-106 — flaky suite under load
ISTL-7858 r2 (2026-10-28): the merged-tree verify went red on 20 × «Test timed out in 5000ms» in 15 files no side touched,
at load average 44 from parallel sessions' warm runners and suites; the same tree re-run with no change was green
(~2.5 min lost to diagnosis + a full re-run). The suite now takes the machine-wide heavy lock like fe-check's, and a red
run with timeouts re-runs only its red files once, alone: all green → `🟠 flaky under load` at the gate, not a red tree.
A real failure stays red in the alone run. Retro: history/ISTL-7858/retro-3.md.

## L-117
ISTL-7895, 2026-10-30. The merge took `set-password.component.ts` and `header-user.component.html` from dev
(`--take-dev`, the branch never touched them), while their `.html` / `.scss` merged clean from main's side.
The merged-tree verify ran tsc (app + spec), eslint and `test:ci` — all green, 3586/3586 — and the push went.
dev-ci #1880 then failed in `build-deploy` and `Bundle stats`: TS2339 `legalUrls` in the template, which only
the Angular compiler type-checks. The header-user `.scss` drift did not fail at all (the dropdown lost its
position). Fixed on dev by 7812f28a6 (both files back to dev's pre-merge versions, the person's pick).
Now `run_checks` runs `ng build` in the configuration dev-ci builds after the suite, inside the same heavy
lock. Cost ~1.5 min per merge. Still open: a style file from one side next to a template from the other
compiles — a `--take-dev` of one file of a component does not take its siblings.
