# ac-specs — rationale

## L-042
ISTL-7708 r2 (2026-10-20): the fix round's #undefined item named leads-filters.component.html:748 and comping-service.component.html:3; the spec-author rightly put the regression tests in those components' specs, outside AC5's spec map, so fe-check ac 5 never ran them and red-proof --regression said UNPROVEN; two scenarios were added at the review gate (~4 min). In an open fix round the sibling spec of each file an item names now belongs to its criterion.

## L-109
ISTL-7911 r2 (2026-10-28): the plan marked five unit rows of AC24/26/28 as MODIFIED existing r1 specs. ac-specs
counted a row covered as soon as its file held the scenario block, so Red was skipped; Green hit the stale r1
assertions three times (4 implement-flow runs, one gate to the person, ~20 min). A MODIFIED row whose file has not
moved since the plan's first implement base (the last `r<N>+` line of implement-base) is now emitted as `?<path>`,
so Red rewrites it. A fix round's own base is not used: it would re-owe a row an earlier round of the plan rewrote.
