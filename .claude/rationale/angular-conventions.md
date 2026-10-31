# rules/code-angular-conventions.md — why its lines exist
## L-071
ISTL-7707 migrated ≈133 `<img>` tags to `ngSrc`, many to `fill`. A `fill` image leaves the flow, so every
wrapper without its own height collapsed or jumped: fix rounds 7 (photo block with no height), 10 (17px step
between photos and neighbours), 11 (80px anchor vs 160px img at ≤991px, plus the skeleton) and 12 (skeleton
300px vs 243px at 1440, 0 vs 220px at 390) — ~55 min, caught one site per review / verify round. The `ngSrc`
rule said nothing about `fill`. The NG8113 and `data-testid` sentences were compressed in the same edit: they
pointed at reviewer checks `agents/reviewer.md` no longer carries.
