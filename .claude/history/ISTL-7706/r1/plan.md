## Plan: ISTL-7706 — Менше запитів на /leads: кеш провайдерів · websocket-first транспорт · чистка слухачів · **раунд 3: переплан за рев'ю Dmytro (PR #923, 2026-10-19) і 4 рішеннями гейту Research 2026-10-20**

Worktree: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706` (ребейз на origin/main 705370c30; на гілці — раунди 1–4 цього тікета). Шляхи нижче відносно worktree, якщо не абсолютні. **Що стоїть без змін** (раунди 1–2, verified, reviewed): кеш провайдерів (`providers.service.ts` + spec), `filters-more` на `getAllCached`, скидання кешу в `logout.service.ts`, злиті слухачі `issues.component.ts`, `orders.service.ts` зі спільним `buildQueryParams`, контролі `header-messenger.component.spec.ts`. **Що цей раунд змінює** — чотири рішення користувача (research.md:59-64), кожне нижче в `### Amendments`.

### Що саме змінюється відносно гілки (removal inventory)
1. **`leads-list.component.ts` → origin/main.** Гілка перевела `probeDraftCount` (`:396-415`) на `leadsService.getCount` з інжекцією `removed:false` для не-адмінів. Повернення на main повертає limit-1 пробу (`getLeadsServiceMethod(filters, { page: 1, itemsPerPage: 1, search })`, `catchError(() => of(null))`) для всіх, хто заходить. Хто читав нове: тільки `leads-list.component.spec.ts` (новий на гілці, +319) — видаляється разом. Інших викликів `leadsService.getCount` у `src/app` гілка не додавала (Grep: `getCount(` у `leads.service.ts:1266` — визначення; споживач був лише leads-list). Через це при `/dev-merge` файл береться з dev (ISTL-7681: `filter-counts` для buyers + `probeFeedCount` limit=1) без конфлікту.
2. **`leads.service.ts` + `leads.service.spec.ts` → origin/main.** `getCount` існував на main до тікета (`plan.md` § premise 3, `:1266`); гілка лише додала `search?.trim()` (`:1269`) і один рядок у spec (`:30-31`). Відкат лишає метод як був — невикористаним, як і до тікета (Decision 1).
3. **`leads-filters.component.ts` + spec → origin/main.** Компонент не рендериться ніде (`plan.md` § premise 1: `<app-leads-filters>` без рендерера; `/leads` → `app-search-filters` → `FiltersMoreComponent`). Повернення `refreshUser()` і `getAll(…,10000)` у мертвий код нічого не коштує рантайму; `search-filters/spec.md:878` цитує цей spec-файл — після відкату файл = main, не торкаємось. Знімає другий dev-конфлікт (ISTL-7701).
4. **`web-socket.service.ts`** — прибрати `polledBack`, `everConnected` (`:20-21`), обидва `socket.on('connect'|'connect_error')` у конструкторі (`:36-48`); опції `transports: ['websocket', 'polling'], tryAllTransports: true`. **Головний факт раунду:** origin/main уже відкривав сокет з `transports: ['websocket','polling']` і без власного fallback (`plan.md:140` — читання main `web-socket.service.ts:16-27` у раунді 1; `verify.md:23` — red-proof PERF-03 робили перестановкою на `['polling','websocket']`, а не поверненням до main). Тобто websocket-first був на main і до тікета; гілка звузила список до `['websocket']` і додала власний перемикач — саме це раунд 3 відкочує, додаючи лише `tryAllTransports: true`. Поведінки, які давав наш обробник: (a) один перехід на polling після першого `connect_error` до першого `connect`; (b) без переходу після обриву. Обидві тепер дає бібліотека **в межах однієї спроби**: engine.io-client 6.6.4 `_open()` відкриває `this.transports[0]` (`node_modules/engine.io-client/build/esm/socket.js:182-199`) — коментар «skips the polling handshake» був хибним; `_onError()` при `tryAllTransports && transports.length > 1 && readyState === 'opening'` робить `transports.shift()` і `_open()` знову (`:487-494`); на реконекті список транспортів будується заново з `opts.transports` (`:96-99`), тож після обриву знову websocket-first. Інших читачів приватних полів немає (spec читав лише `socket.io.opts.transports`). `connected()` (`:61-72`) і `emit()` (`:74-80`) не змінюються — `closer-program-notification` ре-підписка (living spec `:202`) стоїть.
5. **`my-leads.component.ts:651-656`** — умова list-проби розширюється: company-акаунт (було) **або** сорт `predictor_contract_score` **або** `checkCredentials('orders_list') && search?.trim()`. BE: список при сорті за DealPredictor додає `predictor_rate_number: {$ne: null}` (`ispeedtolead-be/controllers/orders.js:956-958`; FE-поле `predictor_contract_score` мапиться в `predictor_rate_number` там же `:716-725`), `count` цього не робить (`:1591`); адмінський пошук у списку будує `tagIds` з `Tag.find` (`:926-939`) **лише під `orders_list`** (`:927`) і при збігу вимикає текстовий `$or` (`:382`), `count` передає `tagIds = []` → текстовий пошук; для покупця без `orders_list` список і count шукають однаково (текст), тож count лишається правильним. `search` у драфті = `store.search()` (`search-filters.store.ts:270`; сетер `setSearch` `:591-594` трімить і патчить стейт, нічого не перезавантажує), проба вже витягує його з драфту (`my-leads.component.ts:643`). **DB (stl-dev, read-only):** `ilya-admin` (`users._id 67a1fc2e4b175d8f7ed13348`, `role: admin`, `orders_list` у credentials, `timezone: EST`) має 226 orders: **177 з `predictor_rate_number`, 49 без** — під сортом DealPredictor список показує 177, `/orders/count` сказав би 226. Розбіжність реальна на dev — саме її правило тікета «the number in the footer matches totalDocs after Apply» (ticket.md:174) має ловити.

### Scope
- Files to modify (раунд 3):
  - `src/app/core/services/web-socket.service.ts:20-21, 25-48` — опції транспорту як на main + `tryAllTransports`, без власного fallback, коментар WHY.
  - `src/app/core/services/web-socket.service.spec.ts:77-126` — переписати рядки опцій/fallback (`Scenario:`-describe).
  - `src/app/pages/my-leads/my-leads.component.ts:651-656` — два відкати на limit-1.
  - `src/app/pages/my-leads/my-leads.component.spec.ts` — +4 сценарії поруч із `:221-310`.
  - → origin/main: `src/app/pages/leads/leads-list/leads-list.component.ts`, `src/app/core/services/leads.service.ts`, `src/app/core/services/leads.service.spec.ts`, `src/app/shared/components/leads-filters/leads-filters.component.ts`, `src/app/shared/components/leads-filters/leads-filters.component.spec.ts`; **видалити** `src/app/pages/leads/leads-list/leads-list.component.spec.ts` (новий на гілці).
  - e2e worktree `/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/.worktrees/ISTL-7706` (verify-агент, leg 2, не implementer): **видалити** `tests/ISTL/UI/LeadFeed page/lead-feed-live-count.spec.ts` (UI-LEADFEED-FILTER-02/03) і `tests/ISTL/UI/Guest Buy/guest-buy-live-count.spec.ts` (UI-GUESTBUY-FILTER-01); `pages/get-leads/get-leads.page.ts:14, :25, :48-50` — прибрати `filtersMoreDialog`/`openAllFilters` (на e2e main їх нема; єдиний споживач — видалений spec); `scripts/test-id-registry.json` — рядки FILTER-02/03 і GUESTBUY-FILTER-01 геть, `MYCRM` (`:32`) і `UI-MYCRM-FILTER-01` лишаються; `Documentation/subsystems/ui-leadfeed.md:102`, `ui-auto-match.md:23`, `cart-checkout.md:132` — зняти згадки, `last_touched` = `date +%F`; `tests/ISTL/UI/LeadFeed page/lead-feed-providers-cache.spec.ts:20, :27-28, :34-36, :50, :61-62` — прибрати `tokenPostsOnReentry` і другий JSDoc `Scenario:`; `tests/ISTL/UI/LeadFeed page/lead-feed-socket.spec.ts:51-54` — JSDoc/назва під новий сценарій, асерти без змін; **`tests/ISTL/UI/My Leads/my-leads-live-count.spec.ts`** (UI-MYCRM-FILTER-01) — розширити кроком Apply: число з футера = `totalDocs` відповіді списку після Apply; **`pages/lead-feed/filters-more.dialog.ts`** — `+ apply()` (клік `applyButton` `:29`, чекати закриття діалогу; адитивно, PERF-01/FILTER-01 не торкає); **`pages/my-leads/my-leads.page.ts`** — `+ waitForOrdersListResponse()` (`GET /orders/all` з `page=1` і `limit ≠ 1`, як `leads-feed.page.ts:33-44`); карта, чий `boundary_paths` покриває `pages/my-leads/**` і `tests/ISTL/UI/My Leads/**` — `last_touched`.
  - **Стоять:** PERF-01..04, FILTER-01 (асерти), `pages/lead-feed/leads-feed.page.ts`.
- Files to read for context: `src/app/pages/my-leads/my-leads.component.ts:118, :143-146, :250-252, :440-453, :639-662, :1000-1002` (DEFAULT_SORT, ALLOWED_SORT_FIELDS, `sort`/`search` сигнали, draft-пайплайн, проба, `checkCredentials`); `src/app/modules/search-filters/constants/search-filters.constant.ts:393-409` (`sort_field: 'predictor_contract_score'` у Sort-by); `my-leads.component.html:318` (той самий sortField з заголовка таблиці); `src/app/core/services/orders.service.ts:496-553`; `src/app/modules/search-filters/store/search-filters.store.ts:265-285` (draft/applied API-shape, `search: store.search()`), `:426-435, :467` (`setDraftFilters`), `:591-594` (`setSearch`), `:645-661` (`clearDraftFilters`, `setPendingCount*`); `node_modules/engine.io-client/build/esm/socket.js:96-99, :182-199, :487-497`, `build/esm/socket.d.ts:71-79` (`tryAllTransports`); BE `ispeedtolead-be/controllers/orders.js:382, :716-725, :918-958, :1591`; `.claude/specs/orders-list-filters/spec.md:202-226`, `.claude/specs/search-filters/spec.md:624-671`; `work/ISTL-7706/plan.md:140` (main's socket options), `work/ISTL-7706/verify.md:23, :127, :227-232`, `work/ISTL-7706/e2e-known-red.txt:4`, `work/ISTL-7706/ISTL-7706-FE-IMPACT.md:15, :25, :43, :52, :73` (що правити на `/dev-push`).
- Acceptance criteria:
  - AC1 «Провайдери раз за сесію, без refresh користувача» → this round: раунд 1 стоїть (`providers.service.ts` + `filters-more`); leads-filters відкочується (Amendment 3) — «без refresh» на `/leads` просто істинне на main (user лише через `initUser`), окремого сценарію нема; ★ UI-LEADFEED-PERF-01 без token-асерту.
  - AC2 «Розмір providers/getAll записано в тікеті» → this round: записано (452.4 KB / 31.1 KB br, 66 docs — verify.md раунду 1); ★ check стоїть, повторного заміру нема.
  - AC3 «Фільтр провайдерів: список, пошук, баланс після покупки» → this round: ★ UI-LEADFEED-FILTER-01; баланс після покупки — шлях `lead-checkout.store.ts:973-985, :1006, :1250` тікет тепер не торкається, раунд-1 PASS стоїть (Decision 3).
  - AC4 «Сокет одразу по websocket, без polling» → already true: origin/main уже відкриває сокет з `transports: ['websocket','polling']` (`plan.md:140`), engine.io бере `transports[0]` (`socket.js:182-199`) — перший запит до socket-хоста і на main є websocket-апгрейдом; UI-LEADFEED-PERF-03 проходить на main так само (Amendment 4). Раунд 3 повертає опції main; під AC5 PERF-03 лишається регресійним контролем, що порядок пережив зміну опцій.
  - AC5 «Заблокований websocket → fallback на polling» → this round: `tryAllTransports: true` — fallback = бібліотечний у тій самій спробі, власний перемикач прибрано (Amendment 4); ★ UI-LEADFEED-PERF-04 (known-red на remote dev через CORS ws.dev, BE-6 — Open question 1).
  - AC6 «Бейджі й лічильник оновлюються, один набір слухачів» → this round: раунд 1 стоїть (`issues.component.ts` + spec `:335-399`, ★ unit).
  - AC7 «Один count-запит у More Filters на /my-leads; число у футері = totalDocs після Apply» → this round: `/my-leads` — `GET /orders/count` для персонального акаунта, крім сорту DealPredictor і `orders_list`+пошук (limit-1 список), company — limit-1 як було (Amendment 2); футер = `totalDocs` після Apply — крок у UI-MYCRM-FILTER-01 + ручний рядок для DealPredictor (ilya-admin, 177); **`/leads` — поза тікетом до BE-фіксу** (`/leads/count` = Mongo `countDocuments` `controllers/leads.js:2684` ≠ список з OpenSearch `:1338`; Amendment 1, user 2026-10-20).
  - AC8 «lint і тести зелені» → every commit: `fe-check.sh gate` наприкінці Implement.
- Out of scope: усе з раундів 1–2 (видалення socket.io-client; переписування слухачів `chat`/`order-data`/`leads-list`; debounce драфту; BE-ендпоінт пошуку провайдерів; `main.component.ts` listen-замість-emit; messenger 400) **плюс** цього раунду: будь-які зміни BE (`/leads/count` на `_searchServiceQuery$`, `/orders/count` з сортом/тегами — BE-запити у FE-Impact); `my-leads-counters.service.ts` «N New» limit-1; `/bookmarks`; `LeadsService.getCount` як код (лишається як на main); CORS polling до ws.dev (BE-6); імітація `Tag.find` на FE; виправлення тексту FE-Impact — робить `/dev-push` (user: «FE-Impact виправити»), не крок плану, але з переліком: leads-filters (Amendment 3) **і сокет** — `ISTL-7706-FE-IMPACT.md:15, :25, :43, :52, :73` приписують тікету «прибраний polling-handshake», якого на main не було; дельта тікета по сокету = `tryAllTransports: true` + чистка слухачів, не «websocket-only».

### Steps
#### AC1 — Провайдери раз за сесію, без refresh користувача
1. Відкотити `src/app/shared/components/leads-filters/leads-filters.component.ts` і `leads-filters.component.spec.ts` до `origin/main` — `git -C <worktree> checkout origin/main -- <обидва шляхи>` — компонент не рендериться (plan.md § premise 1), правка нічого не економить, а конфлікт з ISTL-7701 у dev знімається.
#### AC5 — Заблокований websocket → fallback на polling
2. `src/app/core/services/web-socket.service.ts:20-21, 25-48` — опції `io(uri, { path: '/api/socket.io', transports: ['websocket', 'polling'], tryAllTransports: true, withCredentials: isAccessFrontedUrl(this.uri), query: { domain } })`; прибрати `polledBack`; лишити `everConnected` (true на `connect`) і звузити обробник `connect_error`: лише `!everConnected && err.message === 'timeout'` → `this.socket.io.opts.transports = ['polling']` (гейт плану 2026-10-20 «Латати timeout»: проксі, що мовчки вішає upgrade, дає таймаут Manager 20 с без помилки транспорту, `tryAllTransports` тут не спрацьовує — `manager.js:135-142`, `socket.js:487-494`). Коментар WHY на 2 рядки: перший транспорт зі списку + `tryAllTransports` на помилку транспорту; `timeout` до першого connect — наш єдиний перемикач.
3. `src/app/core/services/web-socket.service.spec.ts:77-88` — `describe('Scenario: Websocket first with polling behind it')`: фабрика викликана раз; `options.transports` = `['websocket', 'polling']` (саме в цьому порядку), `options.tryAllTransports === true`, `path`, `query.domain` як було. Рядок `:86` (`not.toContain('polling')`) геть. Це закриває «AC4 unit row has no Scenario describe» (рядок тепер під AC5). Сьогодні RED (`transports` = `['websocket']`, `tryAllTransports` нема).
4. `web-socket.service.spec.ts:90-126` — замінити три describe на два: `describe('Scenario: A websocket that times out falls back to polling')` — `fire('connect_error', new Error('timeout'))` до `connect` → `transportAssignments` = `[['polling']]`; `describe('Scenario: Other errors and later drops keep the transport list')` — (a) `fire('connect_error', new Error('xhr poll error'))` → `[]`; (b) `fire('connect')`, потім `fire('connect_error', new Error('timeout'))` → `[]`. Fake (`:35-44`, сеттер `transports`) лишається. RED сьогодні: (a) негативу — гілка перемикає на будь-яку помилку.
#### AC7 — Один count-запит у More Filters на /my-leads; число у футері = totalDocs після Apply
5. Відкотити `src/app/pages/leads/leads-list/leads-list.component.ts`, `src/app/core/services/leads.service.ts`, `src/app/core/services/leads.service.spec.ts` до `origin/main`; видалити `src/app/pages/leads/leads-list/leads-list.component.spec.ts` — `/leads` лишає limit-1 пробу, при `/dev-merge` береться версія dev (ISTL-7681 `probeFeedCount`).
6. `src/app/pages/my-leads/my-leads.component.ts:651-656` — приватний предикат `private draftProbeUsesList(search: string | null): boolean` = `!!this.company()?._id || this.sort().field === 'predictor_contract_score' || (this.checkCredentials('orders_list') && !!search?.trim())`; `probe$ = this.draftProbeUsesList(search) ? this.ordersService.getAll(1, this.sort(), requestFilters, search, 1).pipe(map(res => res?.totalDocs ?? 0)) : this.ordersService.getCount(requestFilters, search, { shiftDates: true })`. Коментар WHY (≤ 2 рядки): count не знає company-скоупу, не додає `predictor_rate_number ≠ null` під сортом DealPredictor і не шукає по тегах, як адмінський список. `search` — той, що проба вже витягує з драфту (`:643`; у драфті це `store.search()`, `search-filters.store.ts:270`), не `this.search()` (`:252`). `catchError(() => of(null))` (`:660`) стоїть (ticket.md:74).
7. `src/app/pages/my-leads/my-leads.component.spec.ts` — поруч із `:271-310` чотири describe, через наявні `createPage()` (`:84`) і `draftContractStatus()` (`:94`); пошук у драфт потрапляє **тільки** через `store.setSearch('smith')` (`search-filters.store.ts:591-594`; у `setDraftFilters` ключ `search` перетирається на `store.search()`, `:270`) — викликати після `createPage()`, потім `ordersService.getAll.mockClear(); ordersService.getCount.mockClear()`, і лише тоді `draftContractStatus()`:
   - `Scenario: DealPredictor sort keeps the list probe` — `fixture.componentInstance.sort.set({ field: 'predictor_contract_score', value: 'desc' })` до драфту → `getAll(1, { field: 'predictor_contract_score', value: 'desc' }, filters, null, 1)` один раз, `getCount` ніколи, `totalDocs` 177 → `getDraftCount()` 177;
   - `Scenario: An orders_list search keeps the list probe` — user `credentials: ['orders_list']`, `store.setSearch('smith')` → `getAll(…, 'smith', 1)` один раз, `getCount` ніколи;
   - `Scenario: An orders_list draft without a search is counted` — `credentials: ['orders_list']`, без search → `getCount(filters, null, { shiftDates: true })` один раз, `getAll` ніколи;
   - `Scenario: A search without orders_list is counted` — `credentials: []`, `store.setSearch('smith')` → `getCount(filters, 'smith', { shiftDates: true })` один раз, `getAll` ніколи; другий `it`: `store.setSearch('   ')` → `search` у `getCount` null (сетер трімить, `:592-593`), `getAll` ніколи.
   Перші три сьогодні RED (гілка рахує count для будь-якого персонального акаунта — перший і другий; третій RED лише разом із предикатом, бо `credentials` фейка `:110` поки `[]`), четвертий сьогодні зелений і лишається зеленим — парний негатив, що ловить предикат без `checkCredentials`.
#### e2e
8. У `e2e-tests/.worktrees/ISTL-7706` (verify-агент, leg 2): видалити `lead-feed-live-count.spec.ts` і `guest-buy-live-count.spec.ts` разом із `GetLeadsPage.filtersMoreDialog`/`openAllFilters` (`pages/get-leads/get-leads.page.ts:14, :25, :48-50`) і рядками реєстру `UI-LEADFEED-FILTER-02/03`, `UI-GUESTBUY-FILTER-01`; у `lead-feed-providers-cache.spec.ts` прибрати `tokenPostsOnReentry` (`:27-28, :34-36, :50, :61-62`) і JSDoc-рядок `:20`; у `lead-feed-socket.spec.ts:51-54` JSDoc → `Scenario: A blocked websocket falls back to polling inside the connection attempt · Aborted websocket keeps the app connected over polling`, назва «falls back to polling inside the same attempt»; **UI-MYCRM-FILTER-01** (`my-leads-live-count.spec.ts:52-65`): після наявних асертів — `const listResponse = myLeadsPage.waitForOrdersListResponse(); await dialog.apply(); const { totalDocs } = await (await listResponse).json();` → `expect(totalDocs).toBe(counted)` (при `counted === 0` — `totalDocs` 0), другий JSDoc `Scenario: … · The footer number matches the applied list`; `FiltersMoreDialog.apply()` і `MyLeadsPage.waitForOrdersListResponse()` як у Scope; мапи `ui-leadfeed.md:102`, `ui-auto-match.md:23`, `cart-checkout.md:132` + карта `pages/my-leads/**`, `last_touched`; `e2e.sh lint`.

### Amendments
- **2026-10-20 · Amendment 1 (user, Research gate):** AC7 для `/leads` — поза тікетом до BE-фіксу (`/leads/count` на `_searchServiceQuery$`/OpenSearch). `leads-list.component.ts`, `leads.service.ts` (+spec) → origin/main, `leads-list.component.spec.ts` видалено; вимога «The leads live count is a dedicated count request» і всі її сценарії випадають з дельти (вона не була в living spec — не REMOVED, просто знята); e2e UI-LEADFEED-FILTER-02/03 і UI-GUESTBUY-FILTER-01 видалено з e2e-гілки.
- **2026-10-20 · Amendment 2 (user, Research gate):** `/my-leads` лишає `GET /orders/count`, крім сорту DealPredictor (`orders.js:956-958`) і `orders_list` + непорожній пошук (`orders.js:926-939`, `:382`) — обидва на limit-1 список; company-акаунт — limit-1 як вирішено 2026-10-14. Два `AC7 · user` unit-сценарії + парний позитив (`orders_list` без пошуку → count) + парний негатив (пошук без `orders_list` → count, `orders.js:927`). Правило тікета «футер = totalDocs після Apply» (ticket.md:174) отримує свій Then: крок Apply у UI-MYCRM-FILTER-01 і ручний рядок DealPredictor на ilya-admin (177 ≠ 226).
- **2026-10-20 · Amendment 3 (user, Research gate):** `LeadsFiltersComponent` не рендериться — `.ts` і `.spec.ts` → origin/main; вимога «Entering /leads does not refresh the signed-in user» і сценарії «The legacy filters component …» зняті з дельти; PERF-01 без token-асерту. FE-Impact у Jira (34190) правиться на `/dev-push`.
- **2026-10-20 · Amendment 4 (user, Research gate):** websocket: `transports: ['websocket','polling']` + `tryAllTransports: true`, власний `connect_error`/`everConnected`-перемикач прибрано, коментар виправлено. **Уточнення:** origin/main уже мав `transports: ['websocket','polling']` і жодного fallback (`plan.md:140`), engine.io 6.6.4 і так відкривав `transports[0]` — websocket-first на main був, перший запит до socket-хоста і там websocket-апгрейд, PERF-03 проходить на main. Тож AC4 → `already true`; дельта тікета по сокету відносно main = лише `tryAllTransports: true` (AC5) + чистка слухачів (AC6). Вимоги AC4/AC5 у `realtime-socket` переписано; «Websocket first with polling behind it» — seed поведінки main + новий прапорець. FE-Impact (`:15, :25, :43, :52, :73`) правиться на `/dev-push` разом із leads-filters: зняти «removes the polling handshake» і «websocket-only with one fallback».
- **2026-10-20 · plan gate (user):** «Латати timeout» — до `tryAllTransports` лишається вузький перемикач: `connect_error` з `timeout` до першого `connect` → `['polling']` (критик: мовчазний проксі не дає помилки транспорту). AC7 для /leads звужено «за рев'ю» — Dmytro сам запропонував лишити limit-1 на /leads (PR #923, 2026-10-19). AC5 ★ на remote dev = 🟤 env (BE-6), доказ — unit-рядки + трейс PERF-04; зелений PERF-04 — на stage/prod до релізу.
- **2026-10-20 · fold-in:** unit-рядок опцій сокета отримує `Scenario:`-describe (крок 3); MODIFIED «Orders modal footer shows a live result count» повертає сценарій «Probe maps totalDocs» (тепер для list-проби: company / DealPredictor / orders_list+пошук).

### Decisions
- **`LeadsService.getCount` лишається як на origin/main** — відкат файлу прибирає лише `search?.trim()`; метод використовує адмінський дашборд (`src/app/pages/admin/dashboard/dashboard-widgets.ts:132-142, :152, :231-233`, без `search`), тож видаляти його не можна (критик, false-premise — виправлено в тексті).
- **Guest-buy-live-count і lead-feed-live-count видаляються, не лишаються «контролями»** — chose «видалити» over «лишити зелені»: обидва описують поведінку `/leads`, яку тікет більше не змінює; у QA-PR тести незмінної main-поведінки під id цього тікета вводять в оману · B лишає 3 зелені тести, рядки реєстру і два члени `GetLeadsPage`, яких нема на їхньому main.
- **AC3 «баланс після покупки» — без сценарію в дельті** — chose «раунд-1 PASS стоїть» over «новий verify·manual рядок»: після відкату leads-filters тікет не торкається жодного шляху refresh (`lead-checkout.store.ts:973-985`, `:1006`, `:1250`), а рядок був доказом саме прибраного `refreshUser()` · B — ще один ручний прогін покупки на shared-даних без зміненого коду.
- **AC4 → `already true`, PERF-03 лишається під AC5 як `· own` регресійний контроль** — chose «чесна доля» over «★ this round»: main уже websocket-first (`plan.md:140`, `verify.md:23`); ★ за критерій, якого раунд не змінює, зарахував би тікету чужу поведінку · B — AC4 «done» у FE-Impact за зміну, якої не було (саме це закидає гап 4).
- **Відкат «orders_list + пошук» спрацьовує на будь-який непорожній пошук адміна, не лише коли тег збігся** — chose «просте правило з рішення користувача» over «імітувати `Tag.find` на FE»: при незбігу тегів список і так падає на текстовий пошук (`orders.js:382`), тож limit-1 список завжди дорівнює списку; FE не знає тегів · B — зайвий запит тегів або угадування.
- **Парний негатив «пошук без `orders_list` → count» як `AC7 · own`** — chose «додати» over «покластись на `:221-233`»: наявний ряд має `credentials: []` і `search` null (`:229`), тож предикат без `checkCredentials` (`… || !!search?.trim()`) пройшов би всі рядки; для покупця список і count шукають однаково (теги лише під `orders_list`, `orders.js:927`), тож має йти count · B — зайвий limit-1 список для кожного пошуку покупця, непомітний для тестів.
- **Пошук у spec задається через `store.setSearch('smith')`, не через `setDraftFilters({ search })`** — chose «сетер пошуку» over «ключ у драфті»: драфт будує `search: store.search()` (`search-filters.store.ts:270`), `setDraftFilters` перетирає переданий `search`; предикат читає той самий `search`, що й проба (`my-leads.component.ts:643`), а не застосований `this.search()` (`:252`) · B — RED з хибної причини, який лишився б червоним після реалізації (гап 3).
- **«Футер = totalDocs після Apply» для тегового пошуку — без окремого рядка** — chose «лише unit-рядок `orders_list` + пошук» over «ручний рядок з тегом»: чи має хоч один order `ilya-admin` на stl-dev тег, що збігається з текстом пошуку, — не перевірено (DB-запит до `tags` не робився), а ручний рядок на неперевірених shared-даних не має що асертити; DealPredictor-рядок (177 ≠ 226, DB-факт) доводить саме механізм «список ≠ count» · B — рядок, який на dev може бути нерозв'язним.
- **«Probe maps totalDocs» у MODIFIED-блоку маршрутизується на наявний company-рядок (`my-leads.component.spec.ts:271-310`, зелений)** — chose «переназначити» over «новий spec»: той рядок уже асертить `totalDocs → getDraftCount()`.

### Risks
- **AC5 ★ (UI-LEADFEED-PERF-04) known-red на remote dev** (`e2e-known-red.txt:4`: polling до ws.dev.is2l.net без відповіді — CORS, BE-6; PASS був у раунді з локальним стеком, `verify.md:127`) → unit-рядок доводить лише опції; перехід на polling у бібліотеці — `socket.js:487-494`; у трейсі PERF-04 видно polling-запити після блокування websocket (fallback спрацьовує), 200 не приходять через CORS. Як зараховувати — Open question 1.
- **Три dev-конфлікти стають одним** — після відкатів `leads-list.component.ts` = main (dev бере ISTL-7681 чисто), `leads-filters.component.spec.ts` = main; лишається `filters-more.component.spec.ts` (ISTL-7701) → `/dev-merge`.
- **`page.route` не перехоплює WS-апгрейд у старих Playwright** — PERF-04 вже користується `leadsFeedPage.blockSocketWebSocket()` і проходив; з `tryAllTransports` перехід на polling стається в тій самій спробі (`readyState === 'opening'`), тож тест має лише швидшати; асерти без змін.
- **Сорт з заголовка таблиці** (`my-leads.component.html:318`, `sortField="predictor_contract_score"`) і з Sort-by (`search-filters.constant.ts:399, :407`) дають один і той самий `sort().field` → один предикат покриває обидва; BE ріже `sortField` по `,` (`orders.js:717`), FE на `/my-leads` шле одне поле.
- **DB:** `ilya-admin` 177/49 orders за `predictor_rate_number` (вище) — фікстура для unit-рядка DealPredictor (`totalDocs` 177) і ручного рядка «футер = totalDocs після Apply» (shared-дані — verify·manual, не ★; число може зсунутись, якщо хтось додасть orders — асерт на рівність футера і `totalDocs`, не на 177); `ilya-wholesaler` без `orders_list` — для e2e UI-MYCRM-FILTER-01 правило не вмикається (пошуку в тесті нема, сорт default `date_created`), тож Apply там дає список з тим самим фільтром, що й count.
- **Apply у UI-MYCRM-FILTER-01 перезавантажує список** — `waitForOrdersListResponse()` має брати відповідь з `page=1` і без `limit=1` (лічильники вкладок теж шлють `/orders/all`), інакше `totalDocs` чужого запиту; `tracking` лишається увімкненим, тому `listProbes` асерт до Apply виконується першим.
- **Верифікаційні рядки AC6/AC1 на shared-даних** — як у раунді 1 (verify·manual, не ★).
- Раунд-1 ризики (роль для providers-рядків, AC2 prod-розмір не вимірюваний, CF Access на nonprod, тривалість кешу, messenger 400, мультикапабіліті sync) стоять як записані.

### Measurement
measure: needed — AC1/AC5 — DevTools-базлайн до/після вже знято в раундах 1–5 (`work/ISTL-7706/perf/compare.md`, «в межах шуму»); раунд 3 не торкається first-load шляху (відкат `/leads` повертає limit-1 пробу лише в відкритому модалі; опції сокета повертаються до main's `['websocket','polling']` — перший запит до socket-хоста був websocket-апгрейдом і на main, `plan.md:140`, тож AC4 нічого не рухав і в раундах 1–5) → повторного прогону нема, запис стоїть.
modules: net
routes: admin /leads, wholesaler /leads (control: без `leads_list`), guest / (control)
expect: без руху відносно compare.md і відносно main по сокету; перший запит до `/api/socket.io` — `transport=websocket`, polling-GET перед ним нема (як на main).

### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7706/scenarios.md

### Open questions (block implementation until answered)
- [x] **(вирішено на гейті 2026-10-20: unit + трейс PERF-04, ★ = 🟤 env BE-6)** **AC5 на remote dev: `UI-LEADFEED-PERF-04` — known-red (BE-6: polling до ws.dev.is2l.net без відповіді через CORS, `e2e-known-red.txt:4`; PASS був лише на локальному стеку, `verify.md:127`).** Рекомендую: зарахувати AC5 цього раунду за unit-рядком «The service owns no transport fallback» + трейсом PERF-04 (після блокування websocket ідуть `transport=polling`-запити — fallback бібліотеки спрацьовує; 200 не приходять через CORS, це BE-6), а зелений PERF-04 — на stage/prod до релізу, як вирішено на гейті Research (uncertainty 1). Альтернатива: один прогін PERF-04 на `--local` серві (твоє слово, агент BE не запускає; socket-сервер — окремий `stl-websocket`, не в BE-репо, тож локальний стек може й не допомогти). Приклад: при «зарахувати» — у verify.md рядок AC5 ★ = `🟤 env (BE-6)` + PASS unit; при «--local» — ще один раунд review з локальним серві.

## Brief
- **Orientation:** `work/ISTL-7706/research.md` — `digest` (що схвалено на Research) · `user-context` (рішення 2026-10-20 за рев'ю Dmytro — обов'язкові).
- **Binding rules:** `rules/tdd-bdd.md` · `rules/angular-conventions.md` · `rules/async-signals.md` · `rules/typescript.md` · `rules/naming-structure.md` · `rules/signal-store.md` · `rules/domain-knowledge.md` · `rules/verify-design.md` · `rules/e2e-repo.md`.
- Removal inventory вище — що відкочується до origin/main (`git -C <worktree> checkout origin/main -- <file>` робить implementer по кроках плану).

### Index
See the existing plan's ### Index: /home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7706/plan.md (sections ### Index, ### Amendment 2026-10-13, ### Index — round 2 (AC7)). Branch diff vs origin/main: `git -C /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706 diff origin/main...HEAD` (21 files: providers.service, web-socket.service, orders.service, leads.service, logout.service, filters-more, issues, leads-list, my-leads, leads-filters, header-messenger spec).

### Тести поруч
#### unit
## Unit-test map for ISTL-7706 (read-only)

Spec paths in headers are absolute. Row refs are `<spec basename>:line` in the same directory. "New on branch" means the file is in `git diff origin/main...HEAD` with a large `+` count and is not on main. Those specs pin the planned AC7/round-2 behavior, not main's behavior.

### 1. providers.service.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/providers.service.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/providers.service.spec.ts` (new on branch, +166)
- Fakes: real `HttpClient` with `provideHttpClientTesting()` (:31-32), `HttpTestingController.verify()` in afterEach (:40). `UserStoreFake = Mocked<Pick<UserStore, never>>` (:14), provided as `useValue` (:33). Local helpers `provider()` (:16) and `response()` (:18).
- :21 `getAllCached` describe
- :43 two callers before the response → one `GET /providers/all?limit=10000`, both get the same docs
- :62 caller after resolve → cached list synchronously, no request (:71 expectNone)
- :76 first request errors → callers get `[]`; next caller issues a fresh request
- :93 older request errors after cache cleared → newer cache is kept
- :112 after cache clear → next call issues a new GET
- :126-147 `it.each` over create / update / remove / updateWithdraw / generateApiKey → each write invalidates the cache (next call refetches)
- :151-164 write fails (500) → cache kept, no new GET, cached list still `[provider('1')]`
- Sibling-method spec: none; the whole file is new on the branch.

### 2. web-socket.service.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/web-socket.service.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/web-socket.service.spec.ts` (new on branch, +147)
- Fakes: `FakeSocket` (:12-18) with `on`/`off`/`emit` as `vi.fn`, `connected`, and `io.opts.transports` captured by a setter (:35-44). `factory` is injected through `SOCKET_IO` (:72). `UserStore` is `{ company: vi.fn(() => null) }` (:65-67, `useValue` :71).
- :22 describe; `fire()` helper (:28-29) drives handlers
- :78 construct → one `io()` call, `transports: ['websocket']` only, path `/api/socket.io`, `domain` from `environment.socketDomain`
- :92 first `connect_error` → transports become `['polling','websocket']`
- :104 further `connect_error`s → fallback not re-applied (one assignment only)
- :116 `connect` then `connect_error` → stays websocket-only, no reassignment
- :129 `listen()` unsubscribed → same handler removed via `off`, nothing delivered after
- No row covers `emit()` or `connected()` (source :39-58).

### 3. orders.service.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/orders.service.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/orders.service.spec.ts` (new on branch, +133)
- Fakes: `provideHttpClient()` + `provideHttpClientTesting()` (:20-21). `UserStore` as a plain object `{ user: () => ({ timezone }), company: () => null }` (:22-25, not `Mocked<Pick>`). Helpers: `countParams()` calls `getCount(filters, search, { shiftDates })` and flushes 0 (:34-43); `listParams()` calls `getAll(1, null, filters, search, 1)` and flushes `{docs:[],totalDocs:0}` (:45-53).
- :11 describe "OrdersService count request"
- :56 EST user + date range → `getCount` sends the same `date_start`/`date_end` as the list
- :71 caller without the shift opt-in → digit-string date unchanged (:71)
- :79 numeric dates → sent unshifted
- :90 timezone null → raw ms values sent
- :108 nulls dropped; bucket arrays sent as comma strings
- :117 padded search → sent trimmed, same as list
- :125 count request carries no `page`/`limit`/sort keys
- Sibling-method spec: `getAll` has no spec on main; this file is the only one.

### 4. leads.service.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/leads.service.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/leads.service.spec.ts` (+10 on branch)
- Fakes: `provideHttpClientTesting()` (:2), `UserStore` as `useValue: userStoreStub` (:21).
- :12 describe LeadsService
- :30 describe `getCount`; :31 search sent trimmed, same as the list body (branch addition, per the +10 diff)
- :40 describe "postpone (ISTL-7628)", pre-existing sibling method, with rows at :41 (POST `/leads/postpone/:id`), :55 (nulls dropped), :63 (empty body without choices), :71 (`skip_fpm: false` kept)
- The sibling `postpone` spec is the existing coverage for the same service.

### 5. logout.service.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/logout.service.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/services/logout.service.spec.ts` (+12 on branch)
- Fakes: `UserStoreFake = Pick<UserStore, 'logout'|'setCompany'>` (:15). Shared `callLog` plus `log(name)` wrapper on every fake. `providersFake = { clearCache: vi.fn(log(...)) }` (:83), provided as `ProvidersService` (:94). Also Survicate, StripePaymentState, Premiums, Vips, Subscriptions, GrowthBook fakes (:88-95), and `MatDialog`/`Router` stubs (:96-97). `Storage.prototype.removeItem` spied (:102-108).
- :32 describe LogoutService
- :111 `clearSession` → side effects fire in the original `store.logout()` order (`CLEAR_SESSION_ORDER`)
- :117 `clearSession` → `providersFake.clearCache` called once (branch row)
- :123 `logOut` → personal caches cleared, then session, then growthbook/dialogs/navigation (exact `callLog` order)

### 6. filters-more.component.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/modules/search-filters/components/filters-more/filters-more.component.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts` (+95 on branch)
- Fakes: `renderFiltersMore(opts, extraProviders)` helper at :303 (testing-library `render`). `providersServiceFake: Mocked<Pick<ProvidersService,'getAllCached'>>` at :319, provided :378. Also `userFiltersServiceFake` (:316), `settingsServiceFake`, `saleStatusABFake`, `datalayerFake` (`DatalayerFake` type :296), `growthBookServiceFake` (:376-382).
- :397 describe FiltersMoreComponent
- :399-:519 "Show results button with live count": no number before the probe answers (:399); real count replaces the countless label (:410); a draft change hides the previous count at once (:424); Show results stays clickable with a number (:444); disabled while the draft's own count is loading (:493); re-enabled when the draft's own count answers (:504); null answer → loading ends, no number, button enabled (:519)
- :543-:594 analytics: `leads_found` is the draft's own answer, or null, never a stale count
- :615-:644 `apply()` with a clean draft skips `applyDraft()` but still closes; a dirty draft still applies
- :666 spinner clears when the modal closes
- :1642-1700 "Provider options come from the session cache": :1669 leads_list credential → `getAllCached` called once, `getAll` never, options `p1`,`p2`; :1687 no credential → neither method called, options `[]`
- :1435 / :1471 / :1507 raw providers id restored from the URL resolves against the fetched list, including the late-arrival case (:1508)
- Remaining groups (chips, ZIP switch, credentials, QualityHub labels) are untouched by the branch diff; their rows are at :682-:1640.

### 7. issues.component.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/pages/issues/issues.component.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/pages/issues/issues.component.spec.ts` (+121 on branch)
- Fakes: `createComponent(issuesService, opts)` at :33. `issuesService: Mocked<Pick<IssuesService,'getAll'>>` as parameter. Providers at :43-73: `IssuesService`, `MatDialog` `{}`, `Router` `{}`, `ActivatedRoute`, `TitleService` (satisfies `Mocked<Pick<...>>`), `WebSocketService` (`Mocked<Pick<'listen'>>`, :58), `UserStore` (:62), `CsatService` (:68-73). `createSocketFake()` at :299.
- :120 filter changes drive the list: out-of-order responses → the latest query wins (:122)
- :151 deep-linked mount → rows from the hydrated query only (:152)
- :184 a websocket refresh (`isLoad=false`) cancels a user load → `tableLoad` cleared once the survivor resolves (:186)
- :229 stale CSAT enrichment for query A after B loaded → B stays on screen (:231)
- :263 fetch error → `tableLoad` cleared, list emptied, count reset, next fetch still works (:265)
- :335 "My Tickets keeps one socket listener set across visits" → one live listener per event after two visits; one extra `getAll` per event (:337). This is the AC6 unit row (plan.md:35).
- :371 leaving the page → every issue listener released; no refetch on later event (:372)
- :398 no `issues_list` credential → no issue event listened to (:399)

### 8. leads-list.component.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/pages/leads/leads-list/leads-list.component.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/pages/leads/leads-list/leads-list.component.spec.ts` (new on branch, +319). Pins the planned count-endpoint behavior.
- Fakes: `LeadsServiceFake = Mocked<...>` (:54), `GuestCheckoutFake = Mocked<Pick<GuestCheckoutService,'getFirstTimeLeads'>>` (:58). `createPage(options)` at :70 (constructor-only; no `detectChanges`). Providers at :146-172: `LeadsService`, `UserStore`, `LeadUpdatesService`, `AISearchStore`, `BannersService`, `CartService`, `GrowthBookService`, `UserFiltersService` (:135 `Mocked<Pick<'getByUser'>>`), `ActivatedRoute`. Unused services are `{} satisfies Pick<X, never>` (:156-172).
- :60 describe LeadsListComponent
- :183-:207 wholesaler drafts state + search → one count request carrying draft, search and company (:184); no one-document list request (:197); the count answer shows as the draft count (:207)
- :217-:232 admin → count body has no injected `removed` flag (:222)
- :234-:245 company account → count body carries the company id (:235)
- :247-:273 guest funnel → keeps one-document `getFirstTimeLeads` probe, no count request (:254); probe `totalDocs` shown (:267)
- :276-:292 signed-out → `getPublic` one-document probe, no count request (:281)
- :295-:314 count fails for a wholesaler → label stays countless, not zero (:300); loading stops (:310)

### 9. my-leads.component.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/pages/my-leads/my-leads.component.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/pages/my-leads/my-leads.component.spec.ts` (new on branch, +338)
- Fakes: `OrdersServiceFake = Mocked<Pick<OrdersService,'getAll'|'getCount'>>` (:70), `CountersFake` (:71), `DatalayerFake` (:73). `createPage()` at :84 (constructor-only). Providers :152-211: `OrdersService`, `UserStore`, `MyLeadsCountersService`, `CategoriesService`, `ActivatedRoute`, `GrowthBookService`, `OrderDataService`, `OrderNotesStore`, `ColumnPreferencesService` (:152 `Mocked<Pick<'load'>>`), `TitleService`, `PremiumsService`, `SettingsService`, `UserFiltersService`. Unused services are `{} satisfies Pick<X, never>`.
- :75 describe MyLeadsComponent
- :221-:253 personal account drafts a Contract status → one count with request filters and search (:223); no one-document list request (:235); count shown (:244)
- :256 personal drafts → count asks for the timezone date shift (:256)
- :271-:310 company account → keeps the one-document `getAll(…,1)` scoped to the company (:277); no count request (:291); probe `totalDocs` shown (:300)
- :312-:330 personal count fails → countless, not zero (:318); loading stops (:328)

### 10. leads-filters.component.ts
Source: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/shared/components/leads-filters/leads-filters.component.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/shared/components/leads-filters/leads-filters.component.spec.ts` (+156 on branch)
- Fakes: `createProvidersServiceFake()` at :53 with `ProvidersServiceFake = Mocked<Pick<'getAll'|'getAllCached'>>` (:41), provided :141. `UsersServiceFake = Mocked<Pick<'refreshUser'>>` (:42), provided :124. `createComponent()` at :96. `createCitiesFake()` at :165. `LeadsService`, `UserFiltersService`, `MatDialog` as `{} as EmptyFake<T>` (:127-129). `ScrollService` stub (:131-134).
- :185 describe LeadsFiltersComponent
- :187 `getCounty` on an incomplete cache → warms via the full fetch, never default-limit `getCounties()`
- :209 `onSearch` on an incomplete cache → warms via the full fetch before `onFilterBy`
- :235 ngOnInit with `leads_list` → reads the cached provider list once, never `getAll`, filters by name
- :260 ngOnInit without `leads_list` → no cached request, init still completes
- :277 destroyed before the cached stream completes → provider subscription closed, later emission changes nothing
- :298 ngOnInit with a token → `refreshUser` not called, init chain still completes
- Plan premise (plan.md:6): this component is not rendered on `/leads` on main.

### 11. header-messenger
Source (not in the branch diff; spec-only on branch): `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/components/header/header-messenger/header-messenger.component.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7706/src/app/core/components/header/header-messenger/header-messenger.component.spec.ts`
- Fakes: `MessengerServiceFake = Mocked<Pick<'getUnviewedMessages'>>` (:17), `WebSocketServiceFake = Mocked<Pick<'listen'|'emit'>>` (:18). Providers `UserStore`, `MessengerService`, `WebSocketService` as `useValue` (:49-51). Renders with `@testing-library/angular` `render` (:4).
- :22 describe HeaderMessengerComponent
- :59 chats_managing user renders → subscribes to the unviewed room with the token, shows the initial count
- :68 socket unviewed event → count shown; badge hidden when `viewed` emits 0
- :82 destroyed → leaves the room, closes both listeners, ignores later emissions
- :96 no chats_managing → no link; no fetch, emit or listen
- Plan premise (plan.md:7): dead UI on main; its round-1 specs are controls.

### Living specs that cite these spec files (`.claude/specs`)
- `providers.service.spec.ts`, `web-socket.service.spec.ts`, `orders.service.spec.ts`, `leads.service.spec.ts`, `logout.service.spec.ts`, `leads-list.component.spec.ts`, `my-leads.component.spec.ts`, `issues.component.spec.ts`, `header-messenger.component.spec.ts`: no hits.
- `leads-list.component.spec.ts`: `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/README.md:40` (provenance example line).
- `filters-more.component.spec.ts`: `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/automatch-list-filters/spec.md:137`, `:152`; `issues-list-filters/spec.md:37`; `lead-hub-filters/spec.md:47`; `orders-list-filters/spec.md:424`; `search-filters/spec.md:671`, `:1356`, `:1376`, `:1392`, `:1466`, `:1609`, `:1969`, `:1994`, `:2043`, `:2120`, `:2134`, `:2181`, `:2300`.
- `leads-filters.component.spec.ts`: `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/search-filters/spec.md:878`.
#### e2e
Scope: the ticket's rendered selectors are `app-leads-list`, `app-issues`, `app-my-leads`, `app-header-messenger`, plus `/leads`, `/my-leads` and `/issues`. `app-leads-filters` is not rendered (plan § premise 1). Filters-more sits under `app-search-filters`.

**Selectors and routes → Page Objects → UI specs**
- `app-leads-list` (`src/app/pages/leads/leads-list/leads-list.component.ts:117`) → `pages/shared-sections/leads-list/leads-list.section.ts:12` (`locator('app-leads-list')`), used by `pages/lead-feed/leads-feed.page.ts:3`. Specs: `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts` and `checkout-payment-error.spec.ts` (below).
- `app-search-filters>section` (the filters-more host) → `pages/shared-sections/leads-list/search-filters.section.ts:13` (`app-filters-search>section`), `:14` (`app-filters`), `:15` (`app-filters-bottom>div`). Its switch `:88` (`hide on hold and sold out`) is toggled in `lead-feed-smoke.spec.ts:34`.
- Labels there: `'All filters'` (`search-filters.section.ts:65`), `'State & County'` (`:54`), `'Sort by'` (`:80`), `'leads found'` count text (`:81`), `'Search'` (`:35`). No Page Object locates `filters-more-apply`; the plan's planned `pages/lead-feed/filters-more.dialog.ts` does not exist on the e2e main.
- `app-lead-card` / `app-lead-item` cards → `leads-feed.page.ts:21`, `shared-sections/leads-list/leads.section.ts:11,15,30-33`; `'Buy lead now'` → `leads-feed.page.ts:22`, `:113`.
- Route `/leads` → `leads-feed.page.ts:50-54` (`goto /leads` or `/leads?status=`). The response wait `leads-feed.page.ts:27-29` matches `/leads/all`.
- `app-leads` (parent of the list) → `leads-feed.page.ts:18`.

**UI specs that reach that code (one line per test, as the e2e repo states it)**
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16` `UI-LEADFEED-FLOW-01`: after login the feed shows a card and a Buy control (asserts `leadCardLocator`, `buyButton`).
- `lead-feed-smoke.spec.ts:42` `UI-LEADFEED-FLOW-02`: `exclusive` tab → Buy opens checkout and reaches the payment step with Stripe host and Pay button.
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:231` `UI-LEADFEED-FLOW-03`: a refused charge shows the processor message verbatim.
- `checkout-payment-error.spec.ts:262` `UI-LEADFEED-FLOW-04`: payment failure text is readable per answer shape.
- `checkout-payment-error.spec.ts:292` `UI-LEADFEED-FLOW-05`: the Pay control is usable again after a refused payment.
- `tests/ISTL/UI/Guest Buy/guest-buy-smoke.spec.ts:60`: asserts only the `/my-leads` link href, not the page. Not a `/my-leads` test.

**Selectors the ticket renders with no test reaching them**
- `app-my-leads` / `/my-leads`: no Page Object and no spec (only the href check above). `no test reaches it`
- `app-issues` / `data-testid="issues-filters"` (`src/app/pages/issues/issues.component.html:9`): `no test reaches it`
- `app-header-messenger`: `no test reaches it`
- `app-leads-filters`: not rendered on any route, `no test reaches it`
- `data-testid="empty-state-adjust-filters"` (`src/app/pages/leads/leads-list/leads-empty-state/leads-empty-state.component.html:23`) and `empty-state-clear-search` (`:35`): `no test reaches it`
- `lead-item-details-merged-grid` (`lead-item-details.component.html:6`), `lead-details-address` (`order-data-header.component.html:7`), `partnership-manager-*` (`partnership-manager-banner.component.html:1,6,14,35,102,126,141`): `no test reaches it`
- Plan-named ids `UI-LEADFEED-PERF-01..04` and `UI-LEADFEED-FILTER-01` have no spec in the e2e repo (grep of `tests` and the registry finds none).

**Test-id vocabulary (`scripts/test-id-registry.json`)**
- Grammar: `:3` `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`
- Domains: `LEAD` `:8`, `LEAD_SRCH` `:10`, `LEAD_FIRST_TIME` `:11`, `LEADFEED` `:26`, `AUTOMATCH` `:30`. No `MYCRM`, `ORDERS`, `ISSUES` or `MESSENGER` domain exists.
- Groups (`groups` starts `:33`): `LIST` `:36`, `SEARCH` `:40`, `FILTER` `:41`, `PERF` `:45`, `FLOW` `:46`.
- Registry test entries for `UI-LEADFEED-FLOW-01` `:1895` and `-02` `:1901`.

**API-client methods (`utils/clients/http/ispeedtolead/routes/api/**`)**
- `getAllLeads` → `GET /api/leads/all`: `leads/leads.ts:102-108`, request `leads/requests.ts`.
- `getAdminLeads` → `GET /api/leads/admin`: `leads/leads.ts:110-116`.
- `getFirstTimeLeads` → `GET /api/leads/first-time`: `leads/leads.ts:126-132`.
- `getLeadCount` → `GET /api/leads/count`: `leads/leads.ts:150-156`, typed `GetLeadCountRequest` at `leads/requests.ts:240-243` with `queryParams?: LeadsQueryParams`.
  - The FE sends `POST /leads/count` with a body, and the client is GET with query params. Verb and body shape differ.
  - `LeadsQueryParams` has `removed` (`requests.ts:23`), `visible` (`:22`), `published` (`:24`) and `unholded` (`:64`). It has no `company` key, which the FE sends to this endpoint.
- Orders: `getAllOrders` at `orders/orders.ts:31`, request `orders/requests.ts:3-10`. `GetAllOrdersQueryParams` has only `user: string` on top of `QueryParamsRequest`, so the filter fields the ticket's `getCount` mirrors (`date_start`, `date_end`, `search`) are untyped there. The route string was not verified.
- No orders count client, no providers client (`/providers/all`) and no issues client exist under `utils/clients/http/ispeedtolead/routes`.
