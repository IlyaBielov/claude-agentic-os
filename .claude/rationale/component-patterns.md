# rules/code-component-patterns.md — чому

## L-039 — `@defer` нічого не ділить у компоненті з NgModule
ISTL-7710 (14.10): за порадою verify Kanban прибрали з `my-leads.module` під `@defer`. `MyLeadsComponent` оголошений у
NgModule, тож `@defer` нічого не відділив, і `<app-order-kanban>` став невідомим елементом — порожня дошка без помилки в
консолі. Другий раунд зробив `import()` + `createComponent` (~25 хв); правило тепер — `import()` + `ngComponentOutlet`.

## L-127 — `@defer` завжди з `@error`
ISTL-7958 (09.11): `@defer` A/B-варіантів мав `@placeholder`, але не `@error`. Заблокований чи видалений після деплою
chunk лишав порожні 700px без CTA, а відвідувач уже був в експерименті (QA, TC-8.6). Тепер `@error` рендерить те, що
блок замінює.
