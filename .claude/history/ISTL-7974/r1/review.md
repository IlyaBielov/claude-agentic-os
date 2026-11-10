## round 1 · tree 25158165cc37f1400a47e1a20489bb087b8d6737 · reviewer

## Review: ISTL-7974: класичний рядок фільтрів у режимі AI Search показується завжди

Перевірено весь diff. Гілка проти `origin/main` порожня, усі зміни лежать у робочому дереві (6 файлів змінено, нових файлів немає). Контракт FE↔BE у плані: «запитів нема». Gate `fe-check` round 1 пройшов (tsc, lint, suite, build).

### Blocking
Блокуючих проблем немає.

### Notes (not blocking)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7974/src/app/modules/search-filters/search-filters.component.html:74`: `[@modeBlock]` на `.search-filters__classic` лишився, хоча блок більше не монтується за умовою. Анімація входу тепер спрацює лише один раз, при першому рендері картки. Перемикання AI↔Classic нічого не анімує. Це не шкодить, і план це рішення фіксує свідомо.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7974/src/app/modules/search-filters/search-filters.component.html:81-84`: коментар «...or while the Save-filters dialog is open» починається зі сполучника «or» і посилається на попередній `@if`, а його в цьому місці вже немає. Тепер коментар читається уривком. Це лише стиль.
- Пілюля на телефоні (`filters-floating`) у режимі AI відкриває і Sort. Сортування йде через `store.setFilters({sort_field, sort_direction})`, тобто тим самим шляхом, що й ручна зміна рядка (AC5). Нової поведінки тут немає, але QA варто подивитися сортування в AI-режимі на ширині 390.
- Unit-тест AC7 (`search-filters.component.spec.ts`, другий новий кейс) перевіряє `showFloatingActions()` і монтування `FakeFiltersFloatingComponent`. Те, що CSS ховає кнопку компактної панелі на ширині ≤767 (`--floating-host`), лишається на QA, як і в Classic.

### Verified OK
- **AC1/AC2/AC4.** `showClassicFilters`, `showFilterInputs` і `showFilterCard` видалено разом з усіма трьома `@if`. Картка `filter-card`, `.search-filters__filters` і `<app-filters>` рендеряться безумовно. В інших файлах (`src`) не лишилося жодного посилання на видалені computed чи на `aiFiltersApplied`. `hydrate` у `ngOnInit` від режиму не залежить, тож контроли після reload заповнюються.
- **Порожня картка (AC8).** Перший дочірній елемент картки тепер завжди `.search-filters__filters`, тому видалене правило `&__selected-filters:first-child` більше не може спрацювати. Його прибрали коректно. У Classic розмітка така сама, як і раніше.
- **AC7.** `showCompactFilters` = `canOpenAllFilters(config, credentials)`, той самий gate, що в Classic. Бейдж компактної панелі не змінювався. У `showFloatingActions` прибрано лише `!this.aiModeActive()`, решта умов на місці, зокрема `!getIsOpen()`.
- **Store.** `aiFiltersApplied` видалено з інтерфейсу, `initialState`, computed `getAiFiltersApplied` і з усіх п'яти записів (keepLocationFilters, clearFilters, hydrate, applyAiFilters, setSavedFilters). Інших читачів не було. Логіку `applyAiFilters` не зачеплено (AC3).
- **AC5/AC6.** Шлях ручної зміни `setFilters` → `filtersChanged` → `leads-list.applyFilters` і шлях `toggleFilters`/`applyDraft` від режиму не залежать і в diff не змінювалися. `aiSearchStore.setQuery` у цьому шляху не викликається.
- **AC9.** Хости з `aiSearch: false` мають `aiModeActive()` = false, тож для них поведінка лишається такою ж.
- **AC10.** Cleanup `body.no-scroll` в `onDestroy` у `filters.component.ts` залишено. Змінився лише коментар, логіка та сама.
- `aiModeActive` і далі використовується в `html:32` (рядок пошуку), тож видаляти його не треба. Новий імпорт не з'явився, а `canOpenAllFilters` використовується.
- **Тести.** `RenderHostOptions` отримав `aiMode`, `windowWidth` і `mobileFloatingActions`. Значення за замовчуванням (Classic, 1200) не змінилися, тож наявні кейси поводяться як раніше. Додано два кейси за планом (AC1 і AC7).
- Безпеки diff не стосується: `innerHTML`, URL і секретів у ньому немає. Заборонених патернів (Tailwind, template-driven forms) теж немає.
## round 2 · tree 9f80a3c6b4b6a6ea62a90d9c665da2c6e1e7652b · fix delta

## Review: ISTL-7974 — fix round 1 (delta 2515816..9f80a3c)

### Fix-round check
- TC11 — fixed. Корінь проблеми: `SearchFiltersStore` має `providedIn: 'root'`. Старий `onDestroy` знімав лише клас із `body`, а `isOpen=true` лишався в store. `/saved-leads` (main.routes.ts:661) і `/leads` рендерять `leads-list`, який монтує `app-search-filters`, а той безумовно монтує `app-filters`. Тому новий `FiltersComponent` (ефект на filters.component.ts:224-229) і `FiltersMoreComponent` (ефект на filters-more.component.ts:608-614, inline `overflow: hidden`) одразу знову блокували сторінку. Тепер `onDestroy` викликає `this.store.closeFilters()` (`/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7974/src/app/modules/search-filters/components/filters/filters.component.ts:236-239`), тож на новій сторінці обидва ефекти бачать `false`, і ні класу, ні inline-стилю немає. `history.back` на `/leads` іде тим самим шляхом. Classic працює так само, бо `app-filters` один на обидва режими.

### Blocking
Немає.

### Notes (not blocking)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7974/src/app/modules/search-filters/components/filters/filters.component.ts:237` — `closeFilters()` працює як звичайний dismiss і навмисно не чіпає `draftPending`. Незастосований draft з однієї сторінки теоретично може відновитися в All filters на іншій сторінці з тим самим root-store. Але так поводиться й наявний store, а гідрація хоста при монтуванні (`hydrate`) і так скидає `draftPending: false`. Цей diff тут нічого не погіршує.
- Новий тест (`filters.component.spec.ts`, `Requirement: Leaving the page…`) перевіряє лише `no-scroll` і `isOpen`. Inline `overflow` від `FiltersMoreComponent` у ньому не перевіряється, бо в цьому spec той компонент підмінений stub-ом. Поведінку це не змінює: inline-стиль тепер знімається, бо `isOpen` стає `false`.

### Verified OK
- `closeFilters` є в store (`search-filters.store.ts:460`, `patchState({ isOpen: false })`). Fake-store у spec доповнено полем `closeFilters`.
- `app-filters` у `search-filters.component.html` змонтовано безумовно. `app-search-filters` теж безумовний у всіх хостах (leads-list, my-leads, issues, auto-match-list, lead-hub). Отже `onDestroy` спрацьовує лише при виході зі сторінки, а не при перемиканні AI/Classic чи compact-режиму. Відкритий drawer більше ніщо не закриває.
- Усі підписники `getIsOpen()` сидять у модулі search-filters, який знищується разом із компонентом. Сторонніх реакцій на `patchState` під час destroy немає.
- `RouteReuseStrategy` у проєкті немає, тож компонент справді знищується при навігації.
- `npx ng test --include filters.component.spec.ts`: 30/30 passed.
