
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
