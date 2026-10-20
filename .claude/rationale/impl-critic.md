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
