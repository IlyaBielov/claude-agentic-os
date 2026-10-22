# impl-critic — why it exists

## The gap it closes
Green's done is `fe-check ac <n>` PASS: the criterion's specs are green. That proves the specs, not the
steps. A criterion without unit rows, a fix item that leaves no code (run a migration, record a number), a
step the specs never reach — for those the only verdict was the implementer's own word, and Review saw it
only as a diff.

## The incident
ISTL-7711 round 5 (2026-10-20): one fix item — run the Angular 22.2 migrations with `--from=22.1.6` and
record what they changed. Red skipped (no spec), one implementer answered «змін нуль», 0 files, Check
PASS; Review saw an empty delta and ran 0 agents. Nobody checked that the command ran, with that flag, and
what it printed. The workflow now asks the implementer for `evidence` and a critic reads it.

## Why per criterion, and why once
A gap caught right after its criterion costs one revise implementer with the context still small; caught
at Review it costs a fix-list round, an implement run and another review. One revise and one re-check —
a criterion still not done after that is the person's call (the flow stops), never a loop.

## L-045 — the state lifecycle check moved to the critic (ISTL-7793 retro-2)
Fix round 3 added an optimistic state on the Sources step with no reset after the response and with the next
click computed from the store, not from what the user saw; the critic said «AC5 OK». The lifecycle checklist
lived only in implementer.md — the author who missed it. Review r2 found both holes (round 4, ~11 min) and the
guest route was a third. The line moved to the independent critic's `not-done` definition (−16 B net).

## L-047 — a repro nobody drove is a gap, not the critic's call (ISTL-7787 retro-4)
The implementer's own browser session `-s=<KEY>-fix` started logged out. In r3 it opened :4208 as a guest,
never drove the repro and said so; the critic weighed that against the green red-spec («does not block») and
the MessageChannel fix failed review r3 in Chrome. In r4 and r5 the first attempt was again logged out (r5
looked for logins under :4201/:4202, another origin). The saved verify login for the serve port was in
`.claude/browser/.state/localhost-<port>/`, but only `verify.md` had the recipe. Now the FIX prompt carries
the recipe, and a fix round with `repro:` items whose evidence holds no playwright-cli output gets an
`unproven` gap before the critic's verdict counts. The implementer.md repro paragraph moved into the prompt.
