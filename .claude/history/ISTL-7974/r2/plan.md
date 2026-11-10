# План — ISTL-7974
Смуга: S — 2 файли (`filters.component.ts` + його spec), повернення QA R1, нового екрана нема

Дерево: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7974` (шляхи `src/…` нижче — від нього). BE: `/home/ilya/WebstormProjects/ispeedtolead/ispeedtolead-be`.

## Розуміння
- Що вже є в гілці (коміт `7309ec843`, PR #998, у dev): рядок фільтрів в AI-режимі змонтований завжди, кнопка «Filters» у закріпленій панелі, плаваюча пілюля на телефоні, `aiFiltersApplied` видалено. Це не чіпаємо.
- Що змінюється для користувача (дельта): після AI-запиту «exclusive leads in Florida» Status з відповіді AI доходить до поля, чипа, URL і запиту лідів — як на prod. AI-відповідь знову ЗАМІНЮЄ попередні фільтри: якщо до запиту стояв Sale, після відповіді з exclusive Sale зникає; після відповіді без статусу поле Status порожнє.
- Знайдена причина (з коду, підтверджується кроком 1): на dev увімкнено об'єднане поле «State & County» (`history/ISTL-7974/r1/verify.md:3`). Воно не контрол форми: сирий `state: "FL"` з відповіді AI воно саме розв'язує в опції й віддає через `onLocationChange` → `form.patchValue` → `valueChanges` → `store.setFilters(УСЯ форма)` (`filters.component.ts:296-298, 316-318`; `filters-location.component.ts:155-166`). Форма в цей момент ще стара: її синхронізує effect `updateForm` (`filters.component.ts:213-222`), а після #998 `<app-filters>` стоїть у кореневому шаблоні (`search-filters.component.html:60`), тож цей effect виконується РАНІШЕ за effect AI-відповіді, який живе у вкладеному `@if` (`search-filters.component.html:4-9, 32-41`; `filters-search.component.ts:116-139`), і спрацьовує лише наступним проходом (Angular: effect конструктора прив'язаний до view-хоста — `node_modules/@angular/core/fesm2022/_pending_tasks-chunk.mjs:2919-2921, 3025-3030`; effects view йдуть перед вкладеними view — `_debug_node-chunk.mjs:6072-6073, 6197-6203`). Стара форма несе `status: null`, `setFilters` зливає `{...store.filters(), ...value}` (`search-filters.store.ts:471-472`), а `null` ключ викидає (`search-filters.utils.ts:321`) → status зник. До #998 `<app-filters>` був усередині `@if (showClassicFilters())` після AI-блоку, тому порядок був правильний — звідси «prod працює».
- Другий доказ того самого механізму: у r1 TC3 старт був `state=FL&status=sale`, відповідь AI — `{"filters":{"state":"TX"},"search":"Houston"}` (stl-dev `ai_searches` `6af1c1a203deac97c714216d`), а на екрані лишилось «Texas/Sale» (`history/ISTL-7974/r1/verify.md:7`) — старий Sale з форми перезаписав відповідь AI.
- Чого не робимо: AI-промпт, ендпоінт і форму відповіді; модалку All filters (`filters-more`); istl-select; порядок effect-ів / шаблон `search-filters`; Orders / MyCRM.
- Інших змін на dev нема: HEAD dev = наш merge `562662406`, решта search-filters збігається з main (`history/ISTL-7974/retro-1.md:15`).
- Суперечності: нема. Oleksii Vasylenko (Jira, 09.11) описує те саме, що вимагають Scope «Applying an AI answer keeps working as now» і AC3; його гіпотеза про istl-select стосується причини, а не того, що бачить користувач.

## Контракт FE↔BE
| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| `POST /api/ai_searches` | `{ "user_input": "exclusive leads in Florida" }` | `200 {"filters":{"state":"FL","status":"exclusive"},"search":"Florida"}` — значення сирі рядки; повтор того самого запиту тим самим користувачем віддає ЗБЕРЕЖЕНУ відповідь, а не нову (у stl-dev для цього тексту є й документ без `search` — `6af2137a725abcd04fbec5ee`), тож еталон кейсу — документ саме цього користувача | `400 {"message":"Missing required fields"}` без `user_input` · `{"search":"Houston"}` / `{"filters":{}}` → FE кличе `applyAiFilters(null)` · 500 → діалог «AI searching error…» | `ispeedtolead-be/modules/ai_searches/ai_searches.controller.js:10-16`, `ai_searches.service.js:11-14, 24-30`; FE `filters-search.component.ts:130-132`, `ai-search.store.ts:134-139`; stl-dev `ai_searches` `6af210e1ad06d9c50cef8fa4` |
| `POST /api/leads/all` | `{ "state": "FL", "status": "exclusive", "search": "Florida", "published": "true", "visible": "true", "page": 1, "limit": 24, "sortField": "published_date", "sortValue": "desc" }` — `status` через кому → `$in` | `200 { "docs": [...], "totalDocs": N, … }` — у цьому раунді не змінюється | `status` відсутній або `null` = фільтр не надіслано, список не відфільтровано за статусом (саме так виглядає баг) | `ispeedtolead-be/routes/leads.js:586, 636`, `middlewear/leadsFiltersFromBody.js:22-26, 102-107`, `controllers/leads.js:363-367`; FE `src/app/core/services/leads.service.ts:1200-1226`, `leads-list.component.ts:472` |

## Хто ще це використовує
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| `FiltersComponent.onLocationChange` | `filters.component.html:18` (десктопна сітка), `:232` (мобільна сітка) | міняємо — AC3; обидва виклики йдуть через той самий метод |
| `form.valueChanges → store.setFilters(вся форма)` (`filters.component.ts:296-298`) | istl-select-и рядка (State, County, Status, Orders/Automatch/Issues/Lead Hub) | не чіпаємо, бо селект отримує сире значення лише з `updateForm`/`ngOnInit`, які синхронізують усю форму разом, — стара форма туди не потрапляє |
| `store.setFilters` з частковим об'єктом | уже так кличуть `filters-bottom.component.ts:130, 138, 158, 165`, `filters-floating.component.ts:54` | не чіпаємо — злиття по ключах і є його контракт (`search-filters.store.ts:471-497`) |
| `FiltersMoreComponent.onLocationChange` (`filters-more.component.ts:828-830`) | `filters-more.component.html:66, 94` | не чіпаємо, бо пише лише чернетку (`setDraftFilters`, `filters-more.component.ts:1154`), у запит не йде; у QA-кейсі після AI-відповіді відкриваємо All filters і звіряємо значення |
| `FiltersLocationComponent` (effect розв'язання сирого значення) | верхній рядок і модалка | не чіпаємо — його подія правильна, помилявся обробник |
| `updateForm` effect, шаблон `search-filters.component.html` | — | не чіпаємо: повертати `@if` заради порядку effect-ів — крихко |

## Кроки
### AC3 — значення з AI-відповіді в контролах, чипах і запиті (повернення R1)
- Перед правкою (відтворення, `state.md` «відтворити перед фіксом»): дві спеки з розділу Тести мають бути RED на нинішньому дереві. Якщо вони GREEN без правки — СТОП, причина інша, назад до плану.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7974/src/app/modules/search-filters/components/filters/filters.component.ts` — `onLocationChange(selection)` (316-318): поле локації пише в store лише свої два ключі — `this.form.patchValue({ ...selection }, { emitEvent: false })`, потім `this.store.setFilters({ ...selection })`. Коментар 314-315 замінити одним рядком WHY (форма може відставати від store на один прохід, тому поле пише тільки свої ключі), без ключа тікета.
- Тихий patch форми лишаємо обов'язково: наступний `valueChanges` від Status несе всю форму, і без нього в store повернувся б сирий рядок штату.
- Стани: порожньо — відповідь AI без `filters` (`{"search":"Houston"}`): `applyAiFilters(null)`, поле локації нічого не розв'язує (`resolveRawLocation` → null), рядок порожній і на місці · завантаження — поки кеш округів вантажиться, поле не розв'язує сире значення (`filters-location.component.ts:158`), у store лишається рядок `"FL"`, чип і запит правильні (`filtersToAPI` пропускає рядок) · помилка BE — AI 500: фільтри не змінюються, діалог як зараз · мобілка — у рядку лише State & County (`search-filters-schema.constant.ts:148`), Status видно в чипі й у All filters (`:152`); запит той самий · роль/флаг/гість — флаг `combined-state-county-filter` вимкнений: шлях через селекти, баг не відтворюється, поведінка не міняється; wholesaler і admin однаково; гість AI-режиму не має · повернення на крок — стартовий `status=sale` + AI exclusive → Sale замінено на Exclusive; AI-відповідь без статусу → Status порожній; Back у браузері відновлює з URL як зараз (`followUrl`, `search-filters.component.ts:486-508`) · клавіатура — Enter в AI-полі запускає пошук; нічого нового.

### AC2 · AC5 — регресія зачепленого шляху (коду не додаємо)
- Той самий `onLocationChange` обслуговує відновлення з URL і ручний вибір State & County: після правки вибір штату/округу, як і раніше, перезапускає список, оновлює чипи й URL і не чіпає текст AI-поля; `(changed)` і далі знімає вибраний saved filter (`filters.component.html:17, 231`).
- Стани: порожньо — зняття всіх галочок дає `{state: null, county_slugs: null}` → обидва ключі зникають зі store · завантаження — не стосується · помилка BE — не стосується · мобілка — sheet пише чернетку і застосовує через `applyDraft` (`filters-location.component.ts:222-239`), `onLocationChange` там не бере участі · роль/флаг/гість — не стосується · повернення на крок — reload `/leads?state=FL&status=exclusive`: поле, чипи й запит як у r1 TC2 · клавіатура — не стосується.

## Дизайн
UI не змінюється: виправляється лише те, які значення стоять у вже наявних контролах. `design.md` цього раунду нема, макета в тікеті нема (research digest: «мокапа немає»), еталон — Classic-режим, як у r1.

## Тести
- AC3 ★ unit: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7974/src/app/modules/search-filters/components/filters/filters.component.spec.ts` (через наявний `renderWithRealStore`, виклики в одному синхронному блоці, без `detectChanges` між ними — форма навмисно стара):
  1. `store.applyAiFilters({ state: 'FL', status: 'exclusive' })` → `onLocationChange({ state: [опція FL], county_slugs: null })` → у `store.getFilters()` `status === 'exclusive'`, `state` — масив опцій;
  2. форма синхронізована зі `status: [Sale]` → `store.applyAiFilters({ state: 'TX' })` → `onLocationChange({ state: [опція TX], county_slugs: null })` → у store `status` нема.
- AC3 ★ QA (регресійний кейс із `retro-1.md`): wholesaler, у рядку видно «State & County» (флаг увімкнено — інакше кейс нічого не доводить), чистий `/leads` без saved filter, AI-режим, «exclusive leads in Florida» → Status = Exclusive у полі, чипі, URL (`status=exclusive`) і в тілі `POST /api/leads/all` — ті самі значення, що у відповіді `POST /api/ai_searches` (еталон — документ цього користувача в `ai_searches`, лише читання; чип «Search: …» є тільки якщо у відповіді є `search`); після нього нема нового `leads/all` без `status`. Варіанти: старт з `/leads?status=sale` → Sale замінено; 375 px → чип Exclusive, запит зі `status`, у All filters Status = Exclusive.
- AC5 ★ QA: в AI-режимі вручну вибрати штат у State & County → новий `leads/all` зі `state`, чип і URL оновлені, текст AI-поля той самий, `ai_searches` не викликається.
- AC2 ★ QA: reload `/leads?state=FL&status=exclusive` в AI-режимі → поле, чипи і запит з обома значеннями.

## Рішення
- Виправляємо обробник, а не порядок effect-ів: поле локації не є контролом форми, тому пише в store лише `state` і `county_slugs`. Це правильно за будь-якого порядку проходів і закриває обидва прояви (зниклий Exclusive і «живучий» Sale), а також той самий шлях для saved filter, який повторно застосовується з effect-а (`saved-filters.component.ts:62-79`).
- Гіпотезу з коментаря (асинхронний `writeValue` istl-select) не беремо за основу: шлях Back/URL іде через той самий `updateForm` + istl-select і працює (коментар Oleksii, `ticket.md:192`); різниця лише в тому, що AI-відповідь пишеться в store посеред проходу.
- Unit-спека перевіряє метод на навмисно старій формі — вона детермінована і не залежить від порядку change detection; екран і запит доводить QA-кейс.
- r1 TC3 («Texas/Sale» після AI) був хибним PASS; після фіксу Sale там зникає — це і є «AI-відповідь застосовується як зараз» (`applyAiFilters` замінює все, крім тумблерів, `search-filters.store.ts:547-572`).

## Measurement
measure: not needed — логіка одного обробника в одному компоненті, перше завантаження не зачіпається.

## Open questions
- нема

