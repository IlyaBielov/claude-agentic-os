# ac-specs — rationale

## L-042
ISTL-7708 r2 (2026-10-20): the fix round's #undefined item named leads-filters.component.html:748 and comping-service.component.html:3; the spec-author rightly put the regression tests in those components' specs, outside AC5's spec map, so fe-check ac 5 never ran them and red-proof --regression said UNPROVEN; two scenarios were added at the review gate (~4 min). In an open fix round the sibling spec of each file an item names now belongs to its criterion.
