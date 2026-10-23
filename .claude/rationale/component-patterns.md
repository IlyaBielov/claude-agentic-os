# component-patterns — why its rules exist

## L-039
ISTL-7710 (2026-10-14, retro-1): the verify gate recommended `@defer` for the MyCRM Kanban; fix round 1
removed `OrderKanbanComponent` from `my-leads.module`. `MyLeadsComponent` is NgModule-declared, so `@defer`
split nothing and `<app-order-kanban>` became an unknown element — an empty board with no console error.
Verify r2 FAILED; fix round 2 used `import()` + `createComponent`. ~25 min.
