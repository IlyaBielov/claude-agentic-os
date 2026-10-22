
## round 3 · 2026-10-21T00:00:00Z
Файл: src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts (лише додані блоки, існуючі тести не чіпано). Стабів нема.
- Очищене поле лишається порожнім на закритому краї — RED: Min показує '0' замість ''.
- Порожнє після очищення в кожній секції (Lot size, Square footage) — RED: '0' замість ''.
- Очищення Min не повертає відро, виключене ручкою — owned_years RED ('0' замість ''); Year built — guard (зелений на main).
- Набране нижче підлоги показує підлогу — частина `-5 → 0` guard (зелена); стирання після цього RED ('0').
- Reset одразу після обрізаної межі — RED: після blur(max)+writeValue(null) лишається '0'; негатив-контроль T+1 і показ '0' — guard.
- Клік у поле очищує показану межу — RED: нема (focus) обробника, '0' лишається; Year built 2010 на focus — guard.
- Max усередині останнього скінченного відра — RED: Max '50' замість '', емісія без 50+/20+; Max 99 → null — guard.
- Обмін місцями на blur — RED: Max '2010' замість ''. Старий тест :271-283 (Max 2010, slice(3,7)) суперечить новому контракту — його правка лишається за implementer (прав. змінює існуючий тест).

## round 4 · 2026-10-21T00:00:00Z
Файл: src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts (додано один тест, існуючі не чіпано). Стабів нема.
- Reset одразу після обрізаної межі (AC3, fix-round) — `When Reset all writeValue(null) lands in a later macrotask, within 200 ms of the dirty blur` › `should blank the Min field` — RED: Min показує '0' замість '' (Reset у наступному macrotask усередині 200 мс вікна лишається «луною»). Існуючий Date.now-тест T+1 («same tick echo keeps 0») лишено як є — він і є контролем: guard (зелений на main).

## round 5 · 2026-10-21T18:00:00Z
Файл: src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts (додано один тест, існуючі не чіпано). Стабів нема.
- Reset одразу після обрізаної межі (AC3, fix-round 3) — `When Reset all writeValue(null) lands in a later task that starts before any timer of the component` › `should blank the Min field regardless of how soon the Reset comes`: fake setTimeout, `-5` + blur, потім writeValue(null) у наступному MessageChannel-таску (раніше за будь-який таймер компонента) — RED: '0' замість '' (awaitingEcho знімається лише таймером).
- Існуючі тести цього сценарію (Max blur 500 мс, same-task echo '0') лишено — same-task echo є контролем (guard, зелений).

## round 6 · 2026-10-21T20:00:00Z
Файл: src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts (допоміжний `renderFiltersMore` отримав параметр `realRange` — справжній FiltersRangeComponent замість фейка; існуючі тести не чіпано). Стабів нема. Рядок spec map «Reset одразу після обрізаної межі» (unit) доповнено цим файлом, інакше `fe-check ac 3` його не запускає.
- `Scenario: Reset одразу після обрізаної межі` › `When Min -5 is typed on Years of ownership, blurred, and resetAll() runs in the same task` › `should blank the Min field without waiting for any timer or message` — RED: Min '0' замість '' (резет у тій самій задачі сприймається як луна коміту).
- guard: `should keep showing 0 after the commit echo (guard)` — Tab без Reset лишає '0'; зелений на main за задумом.

## round 7 · 2026-10-21T21:00:00Z
Нових тестів не додано. Регресійні тести для цього пункту (AC3, явний скид через resetAll) вже написані в round 6 у filters-more.component.spec.ts (`should blank the Min field without waiting for any timer or message` + guard `should keep showing 0 after the commit echo (guard)`) — не дублюю. Дерево вже містить фікс (`clearShownBounds()`, `resetAll()` викликає його, `awaitingEcho`/`MessageChannel` прибрано), тож `fe-check ac 3` зараз PASS (2/2 файли) — red-доказ на цьому коді неможливий; червоний стан зафіксовано в ac-runs.md (AC3 FAIL 17:58:57, round 6). Заморозка не виконувалась: файлів не змінено.

## round 8 · 2026-10-21T22:00:00Z
Файл: src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts (додано 2 тести в `Scenario: Reset одразу після обрізаної межі`, існуючі не чіпано). Стабів нема.
- `When the shown 0 outlives the modal and the filters are cleared outside it` › `should blank the Min field when the modal opens again` — RED: Min '0' замість '' (Min -5 + blur, модалку закрито, store.clearFilters(), відкрито).
- guard: `should keep a real Min 10 on reopening (guard)` — справжній Min 10 лишається після закриття/відкриття; зелений на main за задумом.
