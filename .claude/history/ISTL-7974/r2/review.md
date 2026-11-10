## round 1 · tree 8b0a4eef1e05d8e8f7f0ea9fa2c14c35d5bce695 · reviewer

## Review: ISTL-7974 — класичний рядок фільтрів завжди видно в AI-режимі (коміт r1 + незакомічена правка за поверненням QA R1: Status з AI-відповіді губився)

Блокерів немає. Нижче лише нотатки.

### Fix-round check
- Повернення QA R1 (коментар Oleksii Vasylenko: на dev після «exclusive leads in Florida» Status зникав; r1 TC3 лишав старий Sale) — **виправлено в коді**. `FiltersComponent.onLocationChange` (`filters.component.ts:316-319`) тепер оновлює форму без події і пише в store лише свої `state` / `county_slugs`. Тому застаріла форма (`status: null` або старий `sale`) більше не перетирає відповідь AI через `setFilters({...store.filters(), ...value})`. Чи справді з'явиться Exclusive на екрані dev, покаже лише QA TC1 з увімкненим прапорцем `combined-state-county-filter`: unit-тести викликають метод напряму і порядок effect-ів не відтворюють.
- `fix-list.md` має лише заголовок `## plan`, пунктів R<n> немає, тож звіряти більше нічого.

### Blocking
- нема

### Notes (not blocking)
- `src/app/modules/search-filters/components/filters/filters.component.spec.ts:1040-1078` — тести перевіряють метод на навмисно застарілій формі, тобто реальний порядок effect-ів (`updateForm` раніше за effect AI-відповіді) не відтворено. Перевірка `JSON.stringify(...).toContain('exclusive')` слабка: пройде за будь-якої форми значення. Проте до правки обидва тести падали, а після проходять: 32/32, я запускав `ng test --include` цього файлу.
- `src/app/modules/search-filters/components/filters/filters.component.ts:232-235` — коментар до `destroyRef.onDestroy` займає 4 рядки. Правило `code-angular-conventions` (F12) просить один короткий рядок WHY. Це лише стиль.
- `filters.component.ts:190` — у коментарі лишився `ISTL-7618`. Він був там і до цієї зміни, диф його не чіпає.
- `onLocationChange` тепер пише в store напряму, а не через `form.valueChanges`. Інших підписників на `valueChanges`, крім `store.setFilters`, немає (`filters.component.ts:296`), тож для ручного вибору State & County (AC5) результат той самий: один `setFilters`, один `filtersChanged`, один `POST /api/leads/all`. Якщо зняти всі галочки, прийде `{state:null, county_slugs:null}`, і `handleFiltersFromApi` викине обидва ключі (`search-filters.utils.ts:320`).
- `[@modeBlock]` на `.search-filters__classic` більше не стоїть під `@if`, тож анімація входу спрацює лише при першому рендері. Шкоди від цього немає.

### Verified OK
- **Контракт `POST /api/leads/all`.** Після AI-відповіді в store лишаються ключі з `applyAiFilters` (сирі `status`, `state`). Поле локації замінює тільки `state` / `county_slugs`, а `status` іде в запит. Наступний `updateForm` синхронізує форму без подій. Коли `istl-select` розв'яже сирий `status`, він віддає вже синхронізовану форму, тож другий запит без `status` не з'явиться.
- **AI-відповідь без статусу після `sale`** (`applyAiFilters` замінює все, крім тумблерів): старий Sale у store не повертається.
- **Поки вантажиться кеш округів**, поле локації нічого не емітить (`filters-location.component.ts:158`). У store лишається рядок `"FL"`, і чип та запит правильні.
- **AC1 / AC4 / AC8.** Картка `filter-card` і `<app-filters>` тепер рендеряться без умов. `showClassicFilters`, `showFilterInputs` і `showFilterCard` видалено, посилань на них не лишилось. Блок `.search-filters__selected-filters` більше не буває першим дочірнім, тому видалений `&:first-child` у SCSS уже нічого не робив. Порожньої картки бути не може, бо рядок є завжди.
- **AC7.** `showCompactFilters` зводиться до `canOpenAllFilters(...)`. У `showFloatingActions` прибрано `!aiModeActive()`, решту умов збережено (телефон, `isCompact`, `!getIsOpen`, `allFilters !== false`). Нові специфікації в `search-filters.component.spec.ts` це покривають.
- **AC9.** Для Orders / MyCRM (`config.aiSearch = false`) `aiModeActive` завжди false, тож поведінка не змінилась.
- **`aiFiltersApplied` і `getAiFiltersApplied` видалено повністю** зі стану, initialState, `setSavedFilters`, `clearFilters`, `applyAiFilters` і `setFilters`. Залишкових посилань у `src/` немає.
- **AC10.** При знищенні `FiltersComponent` викликаються `store.closeFilters()` і знімається `body.no-scroll`. Store має `providedIn: 'root'`, тож без цього `isOpen` перейшов би на наступну сторінку. `<app-filters>` монтується лише в `search-filters.component.html:60`, тож інший екземпляр закрити не може.
- **Безпека.** `innerHTML`, небезпечних URL і секретів у дифі немає. Tailwind і template-driven форм теж немає.

