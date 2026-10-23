# implement-flow — rationale

## L-041
ISTL-7708 r2 (2026-10-20): ac-specs printed AC5 !lead-detail.component.spec.ts, but the skill passed only the own lines verbatim and red: true for AC5. The Red prompt named one file (notice), so the spec-author treated lead-detail as «outside this task» and stopped; a retry round and a gate followed (~4 min). Every missing line of every criterion now goes into the Red prompt by name.

## L-052 — a red spec the plan changes is rewritten in-flow (ISTL-7856 retro-1)
Red may not touch existing tests («no change to an existing test»), so older specs the plan itself changes broke one
by one after the code: `istl-search.component.spec.ts` (the plan lists «переписані сім наявних тестів `:733`,
`:775`, `:1094`…») and `filters-search.component.spec.ts` (its host `filters-search.component.ts` is a plan step).
The once-per-`/dev-implement` «settle it yourself» allowance was already spent, so the suite FAIL on
`filters-search` (state.md «suite FAIL on filters-search.component.spec.ts (pins one call per typed query =
debounce)») went to a selector; the person waited 6 min and picked the obvious «Спек застарів — оновити». ~10 min
plus a second Check. The test for «an old spec on a changed subject» was already mechanical in the SKILL (the file
is in a plan step or under MODIFIED / REMOVED) but lived in main-loop prose with a once-per-call cap. Now the
workflow's Check matches each `stillRed` spec (or its source sibling) against the basenames plan.md `### Scope` /
`### Steps` and the MODIFIED / REMOVED Targets name (`A.planned`, or a scout reads them), sends the matches to one
spec-author without a freeze, re-runs the gate and returns them in `outdated`; only the rest reaches the selector.
