# План — ISTL-7974
Смуга: S — 5 файлів (компонент ts/html/spec, store, один коментар у filters.component.ts), нового екрана нема

## Розуміння
- Що змінюється для користувача: в AI-режимі на /leads рядок State / County / Status і «More Filters» видно завжди — до першого AI-пошуку, після перезавантаження з фільтрами в URL, після відповіді лише з search, після «Clear all» / «All leads». У закріпленій панелі при скролі є кнопка «Filters» з лічильником; на телефоні (≤767) — плаваюча пілюля Sort/Filter, як у Classic. Відповідь AI, як і раніше, лягає в контроли рядка і чипи; ручна зміна контролу перезапускає список і не торкається тексту в AI-полі. Перемикання режимів нічого не ховає й не скидає.
- Чого не робимо: AI-промпт, ендпоінт і форму відповіді не чіпаємо; Orders / MyCRM / Automatch / Issues / Lead Hub (`aiSearch: false`) — без змін; режими не зливаємо; нових стилів не малюємо (мокапа нема — еталон Classic, `state.md` `note: research settled`).
- Суперечності: нема. Gene Blinkov (через Eugene Lohinov, #99-technical, 09.11): «dont hide filters during AI search»; Dmytro Ovcharenko (09.11) пояснив нинішню поведінку як логіку ISTL-7589 і виставив тікет терміновим; тікет Sergey Maystrenko (09.11) робить саме це. Коментарів у Jira нема.

## Контракт FE↔BE
| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| запитів нема | — | — | — | тікет міняє лише видимість рядка; запит лідів іде тим самим шляхом `filtersChanged` → host (`search-filters.component.ts:248-259`, `leads-list.component.html:10`), AI-ендпоінт і `applyAiFilters` без змін (`filters-search.component.ts:116-139`, `search-filters.store.ts:558-582`) |

## Хто ще це використовує
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| `aiFiltersApplied` / `getAiFiltersApplied` (store:107,173,265; писачі 391,416,451,580,594) | `search-filters.component.ts:133` — єдиний читач (grep по `src`) | міняємо — видаляємо поле, computed і всі 5 записів; spec-файли поля не згадують (grep `*.spec.ts` — 0) |
| `showClassicFilters` | `search-filters.component.html:63`, `.ts:138,155` | міняємо — computed і `@if` видаляємо, `.search-filters__classic` рендериться завжди |
| `showFilterInputs`, `showFilterCard` | `search-filters.component.html:45,54` | міняємо — після зміни обидва завжди `true` (`showFilterInputs = saved ∥ classic`, `showFilterCard = inputs ∥ …`), тому computed і `@if` видаляємо — порожньої картки бути не може |
| `showCompactFilters` | `search-filters.component.html:11` | міняємо — стає лише `canOpenAllFilters(config, credentials)` (ts:136-140), той самий gate, що в Classic |
| `showFloatingActions` | `search-filters.component.html:86`, `.ts:273,334`; коментарі `filters-floating.component.ts:16`, `.scss:1` | міняємо — прибираємо `!this.aiModeActive()` (ts:184); решта умов (`mobileFloatingActions` ∧ `allFilters !== false` ∧ `isPhone` ∧ `isCompact` ∧ `!isOpen`) — і є «як у Classic» |
| `getStickyBottom` (наслідок: пілюля тепер і в AI) | `leads-list.component.ts:252-254` — New-leads pill піднімається під закріплену панель, поки пілюля на екрані | не чіпаємо, бо в Classic на телефоні це вже так працює; у коментарі store:138-143 прибрати «AI mode» зі списку причин `null` |
| `aiModeActive` | `search-filters.component.html:32` (рядок пошуку), `filters-search.component.ts:89` | не чіпаємо, бо потрібен для AI-поля |
| `app-search-filters` інші хости: `my-leads`, `auto-match-list`, `issues`, `lead-hub` | `aiSearch: false` у їхніх конфігах (`search-filters-schema.constant.ts:83,265,329,410,490`) → `aiModeActive` там завжди `false` | не чіпаємо, бо в них рядок і сьогодні безумовний (AC9) |
| гість `/get-leads` | `get-leads.component.ts:57-58`, `filters-search.component.ts:146-148` вимикають AI-режим | не чіпаємо — AI-режиму там нема |
| `body.no-scroll` cleanup | `filters.component.ts:224-236` | не чіпаємо логіку; переписуємо коментар 232-235 (тепер рядок розмонтовується лише при виході зі сторінки / зміні хоста), без ключа тікета |

## Кроки
### AC1 · AC2 · AC4 — рядок видно завжди в AI-режимі
- `src/app/modules/search-filters/search-filters.component.ts` — видалити `showClassicFilters` (126-134), `showFilterInputs` (152-155), `showFilterCard` (157-166) з коментарями; `showCompactFilters` → `computed(() => canOpenAllFilters(this.store.getConfig(), this.userStore.user()?.credentials))`.
- `src/app/modules/search-filters/search-filters.component.html` — прибрати `@if (showFilterCard())` (45), `@if (showFilterInputs())` (54), `@if (showClassicFilters())` (63); `.search-filters__classic` з `[@modeBlock]` і `<app-filters>` лишаються; коментарі 51-53 прибрати.
- `src/app/modules/search-filters/store/search-filters.store.ts` — видалити `aiFiltersApplied` з інтерфейсу (104-107), `initialState` (173), `getAiFiltersApplied` (265), записи в `keepLocationFilters` (391), `clearFilters` (416), `hydrate` (451), `applyAiFilters` (580), `setSavedFilters` (594).
- Стани: порожньо — акаунт без saved filters і без фільтрів: картка містить лише рядок (як Classic, `showSavedFiltersHost` ховає свій блок) · завантаження — поки AI-запит іде, рядок видимий; відповідь AI замінює фільтри через `applyAiFilters` (store:558-582) — «як зараз» за тікетом · помилка BE — помилка AI-пошуку (`ai-search.store.ts:107`) рядка не стосується, він лишається · мобілка — рядок у картці під Saved filters, мобільна розкладка `topBarMobileFields` та сама, що в Classic (`filters.component.ts:130-182`) · роль/флаг/гість — гість: AI вимкнено (`get-leads.component.ts:57-58`); флаг `combinedStateCountyFilter` однаково діє в обох режимах (store:210-219) · повернення на крок — reload з фільтрами в URL: `hydrate` у `ngOnInit` (ts:429-440) не залежить від режиму, контроли заповнює `patchValue` (`filters.component.ts:299`) · клавіатура — Tab: AI-поле → перемикач → Saved filters → селекти рядка; нічого нового.

### AC3 · AC5 — відповідь AI в контролах; ручна зміна не чіпає AI-поле
- Коду не міняємо: `applyAiFilters` пише `filters` → `filters.component.ts:213-222` `updateForm()` заповнює контроли; ручна зміна → `store.setFilters` (`filters.component.ts:293-295`, store:480-507) → effect `setSearchResult` (ts:232-246) → `filtersChanged` + `handleRoute` (ts:248-259) — `aiSearchStore.setQuery` ніде в цьому шляху нема.
- Стани: порожньо — не стосується · завантаження — не стосується · помилка BE — не стосується · мобілка — те саме · роль/флаг/гість — не стосується · повернення на крок — після AI-відповіді лише з `search` (`hasAiFilters(res)` false → `applyAiFilters(null)`, `filters-search.component.ts:130`) контроли порожні, рядок на місці · клавіатура — Enter у селекті застосовує як у Classic.

### AC6 — «More Filters» в AI-режимі
- Коду не міняємо: `toggleFilters` / `applyDraft` (store:473-478, 533-554) не знають про режим; `showCompactFilters` більше не залежить від `showClassicFilters`.
- Стани: порожньо — Apply з порожнім draft: `getIsDraftDirty` (store:324) · завантаження — лічильник `pendingCount` як у Classic · помилка BE — не стосується · мобілка — All-filters sheet; пілюля не монтується поки `isOpen` (ts:185) · роль/флаг/гість — `canOpenAllFilters` (ts:136-140) · повернення на крок — dismiss зберігає `draftPending` (store:469) · клавіатура — Esc закриває, як сьогодні.

### AC7 — закріплена панель і плаваюча пілюля
- `src/app/modules/search-filters/search-filters.component.ts` — `showFloatingActions`: прибрати рядок 184 `!this.aiModeActive() &&`; коментар 174-177 переписати (пілюля не монтується, поки відкритий sheet).
- `src/app/modules/search-filters/store/search-filters.store.ts` — коментар 138-143: прибрати «AI mode» зі списку.
- Стани: порожньо — без фільтрів бейдж не рендериться (html:22) · завантаження — не стосується · помилка BE — не стосується · мобілка — ≤767 кнопка панелі схована CSS (`scss:382-390` `--floating-host`), пілюля через `showFloatingActions`; `syncStickyBottom` (ts:333-353) публікує край · роль/флаг/гість — лише `/leads` передає `mobileFloatingActions` (`leads-list.component.ts:247-249`) · повернення на крок — перехід за 767 розмонтовує пілюлю (ts:168-172) · клавіатура — не стосується.

### AC8 — перемикання режимів
- Коду не міняємо: `setSearchMode(false)` чистить лише AI-результати (`ai-search.store.ts:87-95`), `filters` не чіпає; рядок більше не має `@if`, картка без `@if` → порожньої картки нема.
- Стани: порожньо — не стосується · завантаження — перемикання під час AI-запиту: `cancelSearch$` (ai-search.store:92) · помилка BE — не стосується · мобілка — те саме · роль/флаг/гість — не стосується · повернення на крок — AI → Classic → AI: фільтри й чипи на місці, AI-текст — `query` зберігається (`setSearchMode` його не скидає) · клавіатура — не стосується.

### AC9 · AC10 — інші сторінки; консоль; overflow
- `src/app/modules/search-filters/components/filters/filters.component.ts` — коментар 232-235 переписати: onDestroy-cleanup лишається для виходу зі сторінки (без ключа тікета).
- Стани: порожньо — не стосується · завантаження — не стосується · помилка BE — не стосується · мобілка — не стосується · роль/флаг/гість — MyCRM `aiSearch: false` → без змін · повернення на крок — закрити More Filters → `isOpen=false` → effect (filters.component.ts:224-230) знімає `no-scroll`; вихід зі сторінки → onDestroy (236) · клавіатура — не стосується.

### Тести у коді
- `src/app/modules/search-filters/search-filters.component.spec.ts` — `AISearchStoreFake.isSearchMode` зробити параметром `RenderHostOptions`; додати два кейси (нижче).

## Дизайн
| AC | Екран | Елемент | Що змінюється на екрані | Макет |
|---|---|---|---|---|
| AC1 | leadfeed-ai | `.search-filters__filters` → `.search-filters__classic` (новий в AI-режимі) | під Saved filters з'являється рядок State / County / Status + «More Filters», як у Classic | мокапа нема — еталон Classic (design.md) |
| AC7 | leadfeed-ai | `.search-filters__compact` → `.search-filters__compact-filters` (новий в AI-режимі) | при скролі в панелі кнопка «Filters» з бейджем | — |
| AC7 | leadfeed-ai (390) | `.search-filters` → `app-filters-floating` (новий в AI-режимі) | при скролі плаваюча пілюля Sort/Filter над таб-баром | — |
| AC9 | mycrm | `.search-filters__classic` | без змін | design/shots/before/mycrm--default--1280.png |
- Ширини: 1280 — before є, еталон Classic · 390 — before є; «mobile: як у Classic» (design.md: стани після AI-пошуку і скрол на 390 перевіряє verify)

## Тести
- AC1 ★ unit: `search-filters.component.spec.ts` — AI-режим, користувач залогінений, без фільтрів → `FakeFiltersComponent` у DOM і `.search-filters__compact-filters`-gate (`showCompactFilters()`) true | QA: TC AC1
- AC2 ★ QA: reload `/leads?state=TX` в AI-режимі → контроли заповнені
- AC3 ★ QA (AI-відповідь з фільтрами → контроли = чипи)
- AC4 ★ QA (search-only відповідь, Clear all, All leads)
- AC5 ★ QA (зміна State → новий запит, чипи, URL, AI-текст не змінився)
- AC6 ★ QA (More Filters → Apply)
- AC7 ★ unit: `search-filters.component.spec.ts` — `mobileFloatingActions: true`, `windowWidth: 390`, `isCompact.set(true)`, AI-режим → `showFloatingActions()` true (було false) | QA: скрол 1280 і 390
- AC8 ★ QA (AI ↔ Classic, картка не порожня)
- AC9 ★ QA: /my-leads без змін (design-check mycrm)
- AC10 ★ QA: консоль; `document.body.classList` без `no-scroll` після закриття More Filters і переходу на іншу сторінку

## Рішення
- Три gate-computed (`showClassicFilters`, `showFilterInputs`, `showFilterCard`) видаляємо повністю, а не «робимо true»: після зміни кожен тотожно `true`, і мертвий `@if` лише зберігав би коментарі про порожню картку, яка більше неможлива.
- `[@modeBlock]` на `.search-filters__classic` лишаємо — анімація спільна з блоком чипів (html:78), шкоди не робить.
- Під час AI-запиту рядок видимий — ручний вибір може бути замінений відповіддю AI; тікет каже «Applying an AI answer keeps working as now», тож не блокуємо.
- Unit-тести лише там, де є логіка (видимість у AI-режимі, пілюля); екран доводять QA-кейси.

## Measurement
measure: not needed — міняється лише умова рендеру вже наявного рядка; нових запитів і важких обчислень нема.

## Open questions
- нема
