# component-patterns — why its rules exist

## L-039
ISTL-7710 (2026-10-14, retro-1): the verify gate recommended `@defer` for the MyCRM Kanban; fix round 1
removed `OrderKanbanComponent` from `my-leads.module`. `MyLeadsComponent` is NgModule-declared, so `@defer`
split nothing and `<app-order-kanban>` became an unknown element — an empty board with no console error.
Verify r2 FAILED; fix round 2 used `import()` + `createComponent`. ~25 min.

## L-127
ISTL-7958 retro-1 (2026-11-09). `@defer` варіантів A/B мав `@placeholder`, але не `@error`: заблокований або видалений
після деплою chunk лишав порожній резерв 700px без CTA, а відвідувач уже був в експерименті (QA, TC-8.6). Правило
називало лише `@placeholder` / `@loading`, і пункт фікс-раунду повторив його дослівно. Тепер `@error` рендерить те, що
блок замінює.
