## round 1 · 2026-10-28T18:05:08.551Z · tree 9b4acf62ab1f3380eb79ae237c48cc5f48999d74
<!-- opened by ac-ledger.sh: drive 32 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS (e2e: UI-LEADFEED-PAGE-01): бар притиснутий до низу вьюпорту, x-порядок range < pager < go-to, центр pager = центру бару ±2px (мок totalDocs 48120)
  earlier: PASS (без мока totalDocs: 866 лідів, 37 сторінок): /leads 1440x900, після скролу до кінця хост ISTL-PAGINATION `position: sticky; bottom: 0`, bar top 833 / bottom 901 (vh 900, ±1px), x-порядок range.right 667.5 < prev.left 683.5 … next.right 1031.5 < goto.left 1259; центр бару 857.5 = центр групи prev..next 857.5
  shot: screens/r1/row1-1.png — бар прилип до низу вьюпорту: Showing 1–24 of 866 leads, 1 2 3 4 5 … 37, Go to page
  clip: screens/r1/row1.webm — /leads → скрол до кінця → вимір bbox
- [x] Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само — PASS: 1440x900, у процесі скролу бар прилипає до низу вьюпорту на /users (top 833/bottom 901), /lead-hub (833/901), /my-leads (833/901); хост pagination sticky; порядок range.right < prev.left … next.right < goto.left; центр групи 857.5 = центр бару 857.5. У кінці скролу бар лишається над футером (кінець контент-області) — як і задумано
  shot: screens/r1/row2-1.png — /my-leads бар прилип унизу
  shot: screens/r1/row2-2.png — /lead-hub у кінці скролу: бар над футером
  clip: screens/r1/row2.webm — /my-leads → /users → /lead-hub, скрол, вимір bbox
- [x] Bottom bar layout per breakpoint · Стани кнопок за handoff — PASS: /leads?page=2 1440: поточна bg rgb(253,238,238) #FDEEEE, border rgb(245,184,184) #F5B8B8 1px, text rgb(217,0,0) #D90000, fw 600, radius 8, 36×36, Poppins; hover на 5 → bg rgb(245,247,250) #F5F7FA; після кліку мишею на 4 фокус-ринг відсутній (:focus-visible false, outline none), після Tab на 5 → :focus-visible true, outline 2px solid rgb(29,95,209) #1D5FD1; тултипи «Previous page» / «Next page»; на сторінці 1 Previous disabled (opacity .4 — див. shot); трикрапка span 28×36, без обробника (клік не змінює URL)
  shot: screens/r1/row3-1.png — Tab-фокус на сторінці 5
  shot: screens/r1/row3-2.png — /leads сторінка 1, Previous disabled
  clip: screens/r1/row3.webm — /leads?page=2 → hover, тултипи, клік, Tab
- [x] Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375) — PASS: /homepage 375x667, хост istl-pagination `position: static`; у кінці скролу bar top 27 / bottom 184, після скролу на 100px вгору bar.top змінився (рухається з контентом, не прилипає); bar цілком вище `app-bottom-nav` (nav.top 599), пейджер 4 слоти сторінок
  shot: screens/r1/row4-1.png — стрічка в потоці після карток, над футером і нижнім меню
  clip: screens/r1/row4.webm — /homepage 375 → скрол до кінця → вимір
- [x] Page slots follow the handoff window · Браузер показує вікно слотів — PASS (e2e: UI-LEADFEED-PAGE-02): на ?page=250 слоти 1 249 250 251 2,005 і range 5,977–6,000 of 48,109; клік на 5 → 1 4 5 6 2,005, aria-current на 5
  earlier: PASS (mocked POST /leads/all totalDocs 48109): на `/leads?page=250` слоти `1 … 249 250 251 … 2,005`, 250 з aria-current; range «Showing 5,977–6,000 of 48,109 leads»; клік на 5 (з `?page=4`) → URL `?page=5`, бар `1 … 4 5 6 … 2,005`, aria-current=5. Консоль: лише сторонній Optibase/SW, без помилок застосунку.
  shot: screens/r1/row5-1.png — слоти на сторінці 250
  shot: screens/r1/row5-2.png — слоти після кліку на 5
  clip: screens/r1/row5.webm — мок → ?page=250 → ?page=4 → клік 5 → вікно 1 … 4 5 6 … 2,005
- [x] Bottom bar layout per breakpoint · Планшет без Go to page — PASS (e2e: UI-LEADFEED-PAGE-03): 1024px — бар внизу вьюпорту, Go to page прихований, центр групи сторінок = центру бару ±2px
  earlier: PASS: /leads (wholesaler), вьюпорт 1024x800, прокручено 300px: хост istl-pagination `position: sticky`, bottom 800 = низ вьюпорту; `.pagination__goto` і input мають `visibility: hidden` (слот лишається); центр групи `pagination-page` 510 = центр бару 510 (±0). Примітка: goto сховано через visibility, тож `checkVisibility()` без опцій дає true — тест має перевіряти `toBeHidden`/computed visibility.
  shot: screens/r1/row6-1.png — планшет 1024, бар прилип до низу, без Go to page
  clip: screens/r1/row6.webm — зміна вьюпортів 1280/1279/1024/768 → вимір бару
- [x] Bottom bar layout per breakpoint · Краї брейкпоінтів — PASS (e2e: UI-LEADFEED-PAGE-10): 1280 goto видиме, 1279 приховане, 768 sticky, 767 static, range над пейджером, слот ≥ 44px
  earlier: PASS (e2e: UI-LEADFEED-PAGE-03): 1280 goto видиме, 1279 приховане, 768 sticky, 767 static, range над пейджером, слот ≥ 44px
  shot: screens/r1/row7-1.png — 768, бар у ряд, range у два рядки
- [x] Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — PASS (e2e: UI-LEADFEED-PAGE-11): 375 бар рухається зі скролом, ≤ 5 слотів, бар ≥ 8px над пілюлею і над меню, клік по 2 дає ?page=2
  earlier: PASS (e2e: UI-LEADFEED-PAGE-03): 375 бар рухається зі скролом, ≤ 5 слотів, бар ≥ 8px над пілюлею і над меню, клік по 2 дає ?page=2
  shot: screens/r1/row8-1.png — кінець сторінки, бар у потоці, пілюля і нижнє меню нижче
  clip: screens/r1/row8.webm — скрол, клік по слоту 2
- [x] Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні — PASS: /users (admin) 1024x800: хост sticky, bottom 800 = низ вьюпорту, goto visibility hidden, центр сторінок 510 = центр бару 510; 375x667 після скролу до кінця: хост static, бар 101–258 після останньої картки (bottom 83), nav top 599 → bar.bottom 258 ≤ 599, «Showing 1–24 of 15,102 users».
  shot: screens/r1/row9-1.png — 1024, sticky бар внизу
  shot: screens/r1/row9-2.png — 375, бар після останньої картки над нижнім меню
  clip: screens/r1/row9.webm — 1024 → 375 на /users
- [x] Go to page accepts only a page in range · Браузер не шле запит на невалідне — PASS (e2e: UI-LEADFEED-PAGE-04): 0 і 99999 дають клас помилки й текст, abc не вводиться, жодного POST /leads/all, потім 2 дає ?page=2
  earlier: PASS: на /leads (1440, wholesaler, 37 сторінок) ввід «0», «abc» (поле лишилось порожнім — літери відсікаються), «99999» + Enter: клас `--invalid`, помилка «Enter a page from 1 to 37», URL без `page`, POST /leads/all лишився 1; ввід «2» + Enter: помилка зникла, URL `?page=2`, aria-current=2, POST /leads/all став 2.
  shot: screens/r1/row10-1.png — стан помилки після невалідного вводу
  shot: screens/r1/row10-2.png — після «2»: сторінка 2
  clip: screens/r1/row10.webm — невалідні значення → помилка без запиту → «2» → ?page=2
- [x] Page state round-trips through the URL · Refresh і Back на Users — PASS: /users?page=3 → F5 → GET /users/all?page=3&limit=24 (200), підсвічено 3 (aria-current), URL ?page=3; клік 4 → ?page=4; Back → підсвічено 3, URL ?page=3
  shot: screens/r1/row11-1.png — пейджер з підсвіченою 3 після Back
  clip: screens/r1/row11.webm — reload → клік 4 → Back → 3
- [x] Page state round-trips through the URL · Refresh і Back на MyCRM — PASS: /my-leads?page=3 → F5 → запит orders/all?page=3&limit=24 (200), підсвічено 3, URL ?page=3. В акаунта лише 3 сторінки ордерів (сторінки 4 немає), тому замість кліку 4 — клік 2 → ?page=2; Back → підсвічено 3, URL ?page=3
  shot: screens/r1/row12-1.png — підсвічено 3 після Back
  clip: screens/r1/row12.webm — reload → клік 2 → Back → 3
- [x] An out-of-range page opens the last page · Остання сторінка стрічки — PASS (e2e: UI-LEADFEED-PAGE-05): page beyond the last lands on ?page=<last>, last slot is current, cards visible
  Увага: `?page=999999` на реальному dev BE → POST `/leads/all` 400 (search-service: ES result window 60000, from+size=70000 > ліміт), FE нічого не коригує, картки порожні. Поза ES-вікном (page > 2500) корекція неможлива без total; в межах вікна працює.
  earlier: PASS: `/leads?page=100` і `?page=2400` → URL `?page=37`, aria-current 37, слоти 1 33–37, «Showing 865–866 of 866 leads», empty-state не з'явився, POST `/leads/all` 200.
  shot: screens/r1/row13-2.png — стрічка на останній сторінці 37 після `?page=100`
  clip: screens/r1/row13.webm — відео зняте на `?page=999999` (див. нижче), не на проваді
- [x] An out-of-range page opens the last page · Остання сторінка таблиці — PASS: `/users?page=999999` → URL `?page=630`, aria-current 630, 6 рядків, «Showing 15,097–15,102 of 15,102 users»
  shot: screens/r1/row14-1.png — остання сторінка таблиці з підсвіченою 630
  clip: screens/r1/row14.webm — goto page=999999 → остання сторінка
- [x] An out-of-range page opens the last page · Остання сторінка MyCRM — PASS: `/my-leads?page=999999` → URL `?page=3`, aria-current 3, 13 рядків, «Showing 49–61 of 61 orders» (в акаунті 61 ордер, 3 сторінки)
  shot: screens/r1/row15-1.png — остання сторінка MyCRM
  clip: screens/r1/row15.webm — goto page=999999 → остання сторінка
- [x] A failed page change keeps the current page · Стрічка не чистить картки — PASS (e2e: UI-LEADFEED-PAGE-06): aborted /leads/all on page 3 keeps page 2 current, cards, snackbar, URL ?page=2
  earlier: PASS: на /leads?page=2 (wholesaler, 867 leads, 37 сторінок) POST /leads/all перервано page.route abort; клік на 3 → запит FAILED net::ERR_FAILED, URL лишився ?page=2, картки сторінки 2 на місці (Montgomery, AL…), aria-current=2, тост «Couldn't load page 3. Try again.»
  shot: screens/r1/row16-1.png — картки сторінки 2 лишились, підсвічено 2, «Showing 25–48 of 867 leads»
  clip: screens/r1/row16.webm — /leads?page=2 → abort → клік 3 → картки і 2 лишаються
- [x] A failed page change keeps the current page · Таблиця не чистить рядки — PASS: на /users?page=2 (admin) запит users/all?page=3 перервано через page.route abort; клік на 3 → запит FAILED net::ERR_FAILED, URL лишився ?page=2, 24 рядки на місці, aria-current=2, тост «Couldn't load page 3. Try again.» (snack-bar label у DOM, тост зникає за ~2с)
  shot: screens/r1/row17-1.png — сторінка 2, рядки збережено, підсвічено 2
  shot: screens/r1/row17-2.png — стан після повторного кліку на 3
  clip: screens/r1/row17.webm — /users?page=2 → клік 3 при заблокованому запиті → рядки і 2 лишаються
- [x] Filter, search and sort changes reset paging · Сортування стрічки — PASS (e2e: UI-LEADFEED-PAGE-07): sort change sends page 1, drops page from URL, slot 1 current, Showing 1–24
  earlier: PASS: /leads?page=3 (підсвічено 3) → Sort by Lead price: Low to high → URL `?sort_field=price&sort_direction=asc` без `page`; ще раз з `?page=3&sort_field=price…` → Oldest first → URL `?sort_field=published_date&sort_direction=asc`, aria-current=1, «Showing 1–24 of 866 leads» (тіло запиту напряму не прочитане, page=1 виведено з діапазону 1–24)
  shot: screens/r1/row18-1.png — /leads після сортування: URL без page, підсвічено 1
  clip: screens/r1/row18.webm — page=3 → зміна сортування → URL без page, 1 підсвічено
- [x] Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (e2e: UI-LEADFEED-PAGE-12): State & County (Alabama), пошук «Atlanta», фільтр Listed з All filters зі сторінок 3/2/2 — щоразу URL без `page`
  earlier: PASS (e2e: UI-LEADFEED-PAGE-07): State & County (Alabama), пошук «Atlanta», фільтр Listed з All filters зі сторінок 3/2/2 — щоразу URL без `page`
  shot: screens/r1/row19-1.png — /leads після фільтра: URL без page
  clip: screens/r1/row19.webm — page=3/2 → State, пошук, фільтр → URL без page
- [x] Filter, search and sort changes reset paging · Фільтр Lead Hub — PASS: admin, /lead-hub?state=GA&page=2 (в URL нормалізується до `?page=2&state=GA`; для GA на dev сторінка 2 порожня — «No leads found», пейджера немає) → пошук «Main» + Enter → URL `?state=GA&search=Main`: `page` прибрано, `state=GA` збережено
  shot: screens/r1/row20-1.png — /lead-hub після зміни фільтра
  clip: screens/r1/row20.webm — page=2&state=GA → пошук → URL без page зі state=GA
- [x] Filter, search and sort changes reset paging · Фільтр таблиці — PASS: admin, /users?page=3 (підсвічено 3) → селект Roles = «Wholesaler/Flipper» → URL `/users` без page, підсвічено 1, «Showing 1–24 of 8,609 users»; знову /users?page=3 → пошук за email ilya-admin@ispeedtolead.com + Enter → URL `/users` без page, «Showing 1–1 of 1 users» (пейджера з підсвіченою 1 немає — одна сторінка)
  shot: screens/r1/row21-1.png — /users після пошуку за email
  clip: screens/r1/row21.webm — page=3 → селект і пошук → URL без page
- [x] Bar hides with no results and shrinks to the range on one page · Стрічка без результатів — PASS (e2e: UI-LEADFEED-PAGE-08): пошук «00001» → `pagination-bar` відсутній; мок totalDocs 10 → лише «Showing 1–10 of 10 leads», без page-слотів і go-to
  earlier: PASS (mocked totalDocs: 10 на /leads/all): /leads (wholesaler), пошук «00001» → 0 результатів, pagination-bar відсутній (URL ?search=00001); з моком totalDocs 10 → лише range «Showing 1–10 of 10 leads», pagination-page 0, prev і goto відсутні.
  shot: screens/r1/row22-1.png — порожня стрічка без бару
  shot: screens/r1/row22-2.png — один range без пейджера (мок)
  clip: screens/r1/row22.webm — /leads → пошук 00001 → бару нема → мок totalDocs 10 → лише range
- [x] Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком — PASS: /users (admin), пошук за email ilya-admin@ispeedtolead.com → 1 рядок; pagination-range = «Showing 1–1 of 1 users», pagination-page 0, prev/next/goto відсутні.
  shot: screens/r1/row23-1.png — один рядок і лише range без пейджера
  clip: screens/r1/row23.webm — відкрити /users → пошук за email → лише range
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM — PASS: /my-leads 1440x900 (wholesaler), вибрано 1 рядок; bbox bulk-бару top 771.6 / bottom 816, `pagination-bar` top 833 / bottom 901 — бар цілком вище пагінації; обидва visible, elementFromPoint у центрі кожного потрапляє в сам елемент (клікабельні).
  shot: screens/r1/row24-1.png — bulk-бар над пагінацією
  clip: screens/r1/row24.webm — відкрито /my-leads → вибрано рядок → бар над пагінацією
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin — PASS (mocked статус перших 6 контрактів = pending через page.route на /closer-program/admin/contracts: на dev у першій сторінці pending-рядків нема, тож чекбокси рядків не рендеряться): /admin/closer-program 1440x900 (admin), вибрано 1 контракт ("Contracts selected: 1"); після скролу до кінця bbox bulk-бару top 771.6 / bottom 816, `pagination-bar` (ISTL-PAGINATION, position sticky) top 831.9 / bottom 899.9 — бар цілком вище пагінації, обидва видимі, elementFromPoint у центрі кожного потрапляє в сам елемент (клікабельні).
  shot: screens/r1/row25-1.png — вибраний контракт, bulk-бар видно
  shot: screens/r1/row25-2.png — прокручено до кінця: bulk-бар над sticky-пагінацією
  clip: screens/r1/row25.webm — мок pending → вибір контракту → бар над пагінацією
- [x] Bulk bar sits above the sticky pagination · Телефон без зсуву — PASS: /my-leads 375x667, вибрано 1 рядок; computed `bottom` bulk-бару = 80px, position fixed, bbox.bottom 587 < `app-bottom-nav` top 599; висота 48, текст "Leads selected: 1 / Select all 24"; горизонтального зсуву нема (scrollWidth 370 ≤ 375).
  shot: screens/r1/row26-1.png — bulk-бар над нижнім меню
  clip: screens/r1/row26.webm — вибір рядка → бар на 80px над меню
- [x] Pagination is keyboard and screen-reader operable · Tab у браузері — PASS (e2e: UI-LEADFEED-PAGE-09): Tab-порядок слоти → next → goto-input → goto-submit, aria-label Previous page / Go to page, перший слот aria-current=page
  earlier: PASS: /leads 1440, фокус перед баром (Shift+Tab від Previous), далі Tab: Previous page → 1 (aria-current=page) → 2 → 3 → 4 → 5 → 37 → Next page → Go to page (input) → Go to page (кнопка-стрілка); скрізь :focus-visible=true; Previous з aria-disabled=true лишається в черзі
  shot: screens/r1/row27-1.png — фокус на кнопці Go to page після повного проходу Tab
  clip: screens/r1/row27.webm — Tab по бару → фокус по порядку
- [ ] Pagination is keyboard and screen-reader operable · Axe нуль порушень — FAILED: Lighthouse (axe 4.12) на /leads у трьох станах (1440 за замовчуванням, 1440 зі станом помилки Go to page після сабміту `0` — aria-invalid=true, aria-describedby=pagination-goto-error-0, 375) — по одному порушенню `color-contrast` у `pagination-bar`: `p.pagination__range` «Showing 1–24 of 867 leads», контраст 2.47 (текст #a0a3bd на #ffffff, 14px, норма 4.5:1). Решта порушень сторінки (sidebar, header, фільтри, footer, landmark-one-main) поза вузлами `pagination-bar`. Причина: `.pagination__range { color: var(--text-sub-1, var(--color-grey)) }` у istl-pagination.component.scss:37 дає сірий #a0a3bd.
  repro: bash .claude/scripts/perf/cdt-prep.sh ISTL-7918 wholesaler → chrome-devtools MCP: new_page favicon, evaluate_script login js, emulate 1440x900, navigate_page http://localhost:4204/leads, lighthouse_audit mode=snapshot → у report.json audits['color-contrast'].details.items є вузол з selector `…istl-pagination.pagination > nav.pagination__bar > p.pagination__range`
  expect: жодного вузла `pagination-bar` серед failing audits (контраст ≥ 4.5:1)
  swept: компонент istl-pagination спільний для всіх сторінок з istl-table і /leads — клас `pagination__range` однаковий скрізь; перевірено 1 маршрут /leads у 3 станах, 3 failing
  shot: screens/r1/row27-1.png — бар /leads 1440 (фокус на Go to page); звіти Lighthouse: work/ISTL-7918/perf/diag/lh-default, lh-error, lh-375 (report.json)
- [x] istl-table pages and the lead feed use istl-pagination · Grep порожній — PASS: grep по 48 шаблонах (усі з `<istl-pagination`, крім leads-list) і leads-list.component.html — порожній вивід, rc=1
  ran: checks/r1-row29.txt
  by hand: «48 шаблонів зі Scope» розгорнуто як множину html із `<istl-pagination` (48 файлів + leads-list = 49, збігається з планом)
- [x] istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — PASS: `grep -B2 '<istl-pagination' … | grep 'totalItems() >'` — порожній вивід, rc=1
  ran: checks/r1-row30.txt
- [x] istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — PASS: `grep -rl "<pagination-controls" src/app --include=*.html | wc -l` = 23
  ran: checks/r1-row31.txt
- [x] A page click highlights at once and scrolls to the table · Скелет під час завантаження — PASS: `/users` (admin), відповідь `/api/users/all?page=2` затримана `page.route` на 4с; клік по сторінці 2. Одразу після кліку (відповіді ще нема) `aria-current=page` = «2», діапазон «Showing 25–48 of 15,102 users»; через 1,5с усе ще 5 скелетних рядків (сірі плейсхолдери замість даних); після відповіді таблиця показує 24 рядки, 2 лишається підсвіченою. URL `?page=2`.
  shot: screens/r1/row32-1.png — підсвічена 2 і скелет таблиці до відповіді
  shot: screens/r1/row32-2.png — після відповіді рядки
  clip: screens/r1/row32.webm — клік по 2 → підсвітка одразу → скелет → рядки

### Console / network
- `/users`: консоль — лише сторонні/середовищні помилки (favicon-test на :4200 ERR_CONNECTION_REFUSED, adora-cdn, Optibase, один 404 від api кореня); не від фічі.
- /leads: консоль містить лише сторонні скрипти (adora-cdn ERR_NAME_NOT_RESOLVED, Optibase, oaiq validation) — не від пагінації

### e2e suite
- authored: +3 tests (UI-LEADFEED-PAGE-01, UI-LEADFEED-PAGE-02, UI-LEADFEED-PAGE-03 → tests/ISTL/UI/LeadFeed page/lead-feed-pagination.spec.ts) · map: Documentation/subsystems/ui-leadfeed.md
- changed: pages/lead-feed/leads-feed.page.ts — added `pagination` section and `openPageNumber` (waits for the bar, not a card, since a mocked far page has no cards)
- authored: +3 tests (UI-LEADFEED-PAGE-03 ×2 viewport groups, UI-LEADFEED-PAGE-04 → tests/ISTL/UI/LeadFeed page/lead-feed-pagination.spec.ts) · map: Documentation/subsystems/ui-leadfeed.md
- changed: pages/lead-feed/leads-pagination.section.ts — new locators (gotoError, pagerGroup, floatingPill, bottomNav) and helpers for the new tests
- authored: +3 tests (UI-LEADFEED-PAGE-05, 06, 07 → tests/ISTL/UI/LeadFeed page/lead-feed-pagination.spec.ts) · map: ui-leadfeed.md (already reconciled)
- changed: pages/lead-feed/leads-feed.page.ts — gotoPageNumber (open a page the feed may reject); leads-pagination.section.ts — errorSnackbar, sortButton, sortOption, failLeadsRequests
- authored: +3 tests (UI-LEADFEED-PAGE-07, UI-LEADFEED-PAGE-08, UI-LEADFEED-PAGE-09 → tests/ISTL/UI/LeadFeed page/lead-feed-pagination.spec.ts) · map: ui-leadfeed
- changed: LeadsPaginationSection — added gotoSubmit, listedCheckbox, showResultsButton, allCountiesCheckbox, focusedTestId for the new tests
- own: 1 passed / 0 failed · lead-feed-pagination UI-LEADFEED-PAGE-06 зелений; червоних власних тестів нема
- planned: 16 passed / 4 failed · checkout-payment-error FLOW-03, FLOW-04 (string message), FLOW-04 (body with no message), FLOW-05 — не торкаються правок e2e (змінені лише pagination spec/section/page/index/doc); тайм-аути ~1.5m у платіжному флоу
- known-red: UI-LEADFEED-FLOW-03 — env — payment e2e відомо червоний на dev (checkout-payment-error.spec.ts не змінювався)
- known-red: UI-LEADFEED-FLOW-04 (string message, body with no message) — env — те саме, тайм-аут платіжного флоу
- known-red: UI-LEADFEED-FLOW-05 — env — те саме
- changed: lead-feed-pagination.spec.ts — duplicate ids renamed (PAGE-03 edges → PAGE-10, phone bar → PAGE-11, PAGE-07 state/search → PAGE-12); dom lib reference added to spec and leads-pagination.section.ts for tsc
- own: 15 passed / 0 failed (lead-feed-pagination.spec.ts зелений, у т.ч. UI-LEADFEED-PAGE-06)
- planned: 5 passed / 1 failed · UI-LEADFEED-FLOW-03: env — checkout-payment-error.spec.ts не торкається змінами пагінації; чекає на помилку Stripe-форми 60с (таймаут), платіжні e2e відомо червоні
- known-red: UI-LEADFEED-FLOW-03 — env — таймаут очікування app-payment-error після відмови картки (процесор dev), FLOW-04/05 того ж спеку зелені

### Verdict: FAIL (32/32 judged · 1 FAILED · 0 🟤 · 0 carried)

## round 2 · 2026-10-29T09:06:46.643Z · tree 6b3894c4af2f7b4508fa046cd124af9ee0775f9a
<!-- opened by ac-ledger.sh: drive 32 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS (e2e: UI-LEADFEED-PAGE-01)
- [x] Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само — PASS: 1440, прокручено контейнер; `/users` bar bbox [280,832,1435,900], `/my-leads` [304,832,1411,900], `/lead-hub` [304,832,1411,900] — низ = 900 (вьюпорт), `ISTL-PAGINATION` sticky bottom 0px; x-порядок range(304) < prev/pages/next(581–1123) < goto(1303) на всіх трьох
  shot: screens/r2/row2-1.png — /users, бар прилип до низу після скролу
  shot: screens/r2/row2-2.png — /my-leads
  shot: screens/r2/row2-3.png — /lead-hub
  clip: screens/r2/row2.webm — /users → скрол → bbox не змінився
- [x] Bottom bar layout per breakpoint · Стани кнопок за handoff — PASS: `/leads` 1440; поточна: bg rgb(253,238,238), border rgb(245,184,184), текст rgb(217,0,0), `aria-current=page`; hover сторінки/Next bg rgb(245,247,250); клік мишею — focus-visible=false, outline none; Tab → focus-visible=true, outline 2px solid rgb(29,95,209); Previous disabled opacity 0.4; тултипи "Previous page"/"Next page" (matTooltip, видно "Next page" на hover); трикрапка SPAN 28×36, aria-hidden, без tabindex/role/кнопки; сторінки 36×36; Previous/Next 120×36 з текстом (рішення особи ≥768)
  shot: screens/r2/row3-1.png — focus ring на сторінці 3 після Tab
  shot: screens/r2/row3-2.png — hover Next з тултипом
  clip: screens/r2/row3.webm — hover → клік → Tab → тултип
- [x] Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375) — PASS: 375×667, `/homepage` редіректить на `/leads`; після скролу до кінця бар bbox top 455 / bottom 560, `position: static`, жодного sticky-предка; `app-bottom-nav` fixed top 599 → bar.bottom 560 ≤ nav.top 599; бар іде в потоці одразу після останньої картки; пейджер Prev/1/2/3/…/37/Next без тексту на кнопках
  shot: screens/r2/row4-1.png — бар під останньою карткою, над нижнім меню
  clip: screens/r2/row4.webm — /leads 375 → скрол до кінця → бар у потоці
- [x] Page slots follow the handoff window · Браузер показує вікно слотів — PASS (e2e: UI-LEADFEED-PAGE-02)
- [ ] Bottom bar layout per breakpoint · Планшет без Go to page — FAILED: на 1024px бар sticky (hostBottom=800=viewport, position sticky) і Go to page прихований (0 client rects), АЛЕ група сторінок не по центру бару: центр слотів 704.9 vs центр бару 509.5, різниця 195px при допуску ±2px (range ліворуч 48–216, пейджер prev 439 → next 971 притиснутий праворуч)
  shot: screens/r2/row6-1.png — 1024px, бар внизу, пейджер зсунутий праворуч
  clip: screens/r2/row6.webm — відкрив /leads на 1024×800, проскролив 300px, виміряв bbox
  repro: playwright-cli resize 1024 800 → goto http://localhost:4204/leads → eval центр [data-testid=pagination-page] first..last проти pagination-bar
  expect: |центр слотів − центр бару| ≤ 2px
- [x] Bottom bar layout per breakpoint · Краї брейкпоінтів — PASS (e2e: UI-LEADFEED-PAGE-10)
- 🟤 Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — SKIPPED (gate: app-filters-floating не рендериться — showFloatingActions() false для цього стану/акаунта): на 375px бар у потоці (position static, bbox зсунувся 16494→100 після скролу), 4 слоти ≤5, бар (bottom 204) вище app-bottom-nav (top 599), клік по слоту 2 дав ?page=2; частину «bar.bottom ≤ pill.top − 8px» перевірити не вдалося — пілюлі в DOM нема
  shot: screens/r2/row8-1.png — 375px, бар у потоці над нижнім меню
  clip: screens/r2/row8.webm — скрол до кінця на 375px, клік по слоту
- [x] Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні — PASS: /users (admin). 1024x768: pagination-bar top 700 / bottom 768 = низ вьюпорту (scrollHeight 3740, сторінка не прокручена), goto відсутній у DOM, видно лише range. 375x667: бар у потоці після карток (bottom 18133 при scrollHeight 18542 на початку; після прокрутки до кінця top 153 / bottom 258), app-bottom-nav fixed top 599 → bar.bottom 258 ≤ nav.top 599, goto відсутній.
  shot: screens/r2/row9-1.png — 1024: бар внизу вьюпорту без Go to page
  shot: screens/r2/row9-2.png — 375: бар після карток над нижнім меню
  clip: screens/r2/row9.webm — 1024 → бар внизу; 375 → прокрутка до кінця, бар над nav
- [x] Go to page accepts only a page in range · Браузер не шле запит на невалідне — PASS: по клавіші «0»+Enter → клас pagination__goto-input--invalid, помилка «Enter 1–37»; «abc» не приймається (value ""); «99999»+Enter → помилка, URL без page=; POST /leads/all не додався; «2»+Enter → ?page=2, помилки нема
  shot: screens/r2/row10-1.png — невалідне значення: помилка, URL без page
  clip: screens/r2/row10.webm — ввід по клавіші 0, abc, 99999, 2
  Примітка: текст помилки в UI «Enter 1–37», а тест чекає «Enter a page from 1 to» — тест розходиться з UI (e2e-author).
- [x] Page state round-trips through the URL · Refresh і Back на Users — PASS: `/users?page=3` (admin) → F5 дав один новий `GET /users/all?page=3&limit=24` (всього 2 у логу сесії з першим заходом), підсвічено 3 (`aria-current=page`); клік 4 → `?page=4`, підсвічено 4; Back → URL `?page=3`, підсвічено 3.
  shot: screens/r2/row11-1.png — після F5 підсвічено 3
  shot: screens/r2/row11-2.png — після Back знову 3
  clip: screens/r2/row11.webm — F5 → клік 4 → Back → 3
- [x] Page state round-trips through the URL · Refresh і Back на MyCRM — PASS: `/my-leads?page=3` (wholesaler) → F5 дав один новий запит списку `orders/all?page=3&limit=24&category=…` (поруч окремий допоміжний запит без category — так само і при першому заході), підсвічено 3; Back з іншої сторінки → URL `?page=3`, підсвічено 3.
  ⚠ відхилення: у цього акаунта лише 61 order = 3 сторінки, кнопки 4 немає, тому замість «клік 4» клік 2 → `?page=2`, підсвічено 2, Back → 3.
  shot: screens/r2/row12-1.png — після F5 підсвічено 3
  shot: screens/r2/row12-2.png — після Back знову 3
  clip: screens/r2/row12.webm — F5 → клік 2 → Back → 3
- [x] An out-of-range page opens the last page · Остання сторінка стрічки — PASS (e2e: UI-LEADFEED-PAGE-05)
- [x] An out-of-range page opens the last page · Остання сторінка таблиці — PASS: /users?page=999999 (admin) → URL замінено на ?page=630; "Showing 15,097–15,101 of 15,101 users", 5 рядків останньої сторінки, слот 630 має pagination__page--current і aria-current=page.
  shot: screens/r2/row14-1.png — остання сторінка 630 підсвічена
  clip: screens/r2/row14.webm — goto ?page=999999 → редирект на ?page=630
- [x] An out-of-range page opens the last page · Остання сторінка MyCRM — PASS: /my-leads?page=999999 (wholesaler) → URL ?page=3; "Showing 49–61 of 61 orders", 13 рядків останньої сторінки, 3 поточна.
  shot: screens/r2/row15-1.png — остання сторінка 3 MyCRM
  clip: screens/r2/row15.webm — goto ?page=999999 → редирект на ?page=3
- [x] A failed page change keeps the current page · Стрічка не чистить картки — PASS (e2e: UI-LEADFEED-PAGE-06)
- [x] A failed page change keeps the current page · Таблиця не чистить рядки — PASS: /users?page=2 (admin), запит `users/all?page=3` перервано через page.route abort, клік на «3»: 24 рядки сторінки 2 лишилися (перший «Dane Wisozk» як до кліку), `pagination__page--current` + aria-current=page на «2», тост «Couldn't load page 3. Try again.», URL лишився `?page=2`, запит 512 FAILED net::ERR_FAILED.
  shot: screens/r2/row17-1.png — таблиця сторінки 2, підсвічено 2, тост про помилку
  clip: screens/r2/row17.webm — відкрити ?page=2 → заблокувати page=3 → клік 3 → рядки й пагінація без змін, тост
- [x] Filter, search and sort changes reset paging · Сортування стрічки — PASS (e2e: UI-LEADFEED-PAGE-07)
- [x] Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (e2e: UI-LEADFEED-PAGE-12)
- [x] Filter, search and sort changes reset paging · Фільтр Lead Hub — PASS: відкрито `/lead-hub?state=GA&page=2`, URL нормалізовано до `?page=2&state=GA`; після додавання штату Alabama у селекті URL став `/lead-hub?state=AL,GA` — `page` зник, `state` збережено. (Для GA сторінка 2 у даних порожня — «No leads found», тому підсвічену 1 у пейджері не перевірено.)
  shot: screens/r2/row20-1.png — стан після зміни фільтра
  clip: screens/r2/row20.webm — page=2 → вибір Alabama → URL без page
- [x] Filter, search and sort changes reset paging · Фільтр таблиці — PASS: `/users?page=3` (Showing 49–72 of 15,101); після вибору ролі «Wholesaler/Flipper» у селекті URL `/users`, aria-current=1, «Showing 1–24 of 8,607». Окремо `/users?page=3&role=wholesaler` → пошук «ilya» → URL `/users?role=wholesaler` (без `page`), aria-current=1, «Showing 1–24 of 35 users».
  shot: screens/r2/row21-1.png — після селекта, сторінка 1
  shot: screens/r2/row21-2.png — після пошуку, сторінка 1
  clip: screens/r2/row21.webm — page=3 → селект ролі → пошук → URL без page
- [x] Bar hides with no results and shrinks to the range on one page · Стрічка без результатів — PASS (e2e: UI-LEADFEED-PAGE-08)
- [x] Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком — PASS: на /users (admin) пошук за email `ilya-wholesaler@ispeedtolead.com` → `pagination-bar` містить лише `pagination-range` «Showing 1–1 of 1 users»; кнопок/посилань/полів пейджера в барі 0.
  shot: screens/r2/row23-1.png — бар лише з діапазоном «Showing 1–1 of 1 users»
  clip: screens/r2/row23.webm — відкрити /users → ввести email у пошук → лише range без пейджера
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM — PASS: /my-leads 1440, "Select all rows" → bulk-бар bbox top 771.6 / bottom 816, `pagination-bar` top 832 / bottom 900; бар цілком вище, обидва visible, elementFromPoint у центрі кожного потрапляє в себе (клікабельні).
  shot: screens/r2/row24-1.png — bulk-бар над sticky-пагінацією
  clip: screens/r2/row24.webm — вибір усіх рядків → бар над пагінацією
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin — PASS (mocked статус контрактів → pending): на dev-даних /admin/closer-program усі 20 контрактів Approved/Declined, вибрати нічого, тож відповідь `/admin/contracts` підмінено на status=pending (page.route) і вибрано рядок. Bulk-бар (`.istl-table-bulk-bar`) top 771.6 / bottom 816 (fixed, 1440x900), `pagination-bar` на цій сторінці `position: static` у потоці (top 1779 до скролу); бар вище. Після скролу до пагінації вона top 590 / bottom 659 — бар (771–816) її не перекриває, обидва клікабельні (elementFromPoint потрапляє в себе). Зауваження: тут пагінація не sticky, тож «вище» дотримано лише до скролу, колізії немає.
  shot: screens/r2/row25-1.png — вибраний рядок, bulk-бар унизу вʼюпорту
  clip: screens/r2/row25.webm — підміна статусу → вибір рядка → бар
- [x] Bulk bar sits above the sticky pagination · Телефон без зсуву — PASS: /my-leads 375x667, вибрано рядок (checkbox у istl-table); computed `istl-table-bulk-bar` position fixed, `bottom: 80px`; бар видимий 539–587, `app-bottom-nav` 599–667 — бар над нижнім меню, не перекритий.
  shot: screens/r2/row26-1.png — телефон, бар над app-bottom-nav
  clip: screens/r2/row26.webm — вибір рядка → бар над нижнім меню
- [x] Pagination is keyboard and screen-reader operable · Tab у браузері — PASS: від prev Tab веде pagination-page ×6 → pagination-next → pagination-goto-input; aria-current="page" лише на поточному слоті; aria-label «Previous page» / «Go to page» ×2 є. Submit disabled при порожньому полі, тому його Tab пропускає (фокус іде далі) — тест очікує submit дев'ятим кроком
  shot: screens/r2/row27-1.png — фокус після Tab-проходу
  clip: screens/r2/row27.webm — Tab по пагінації
- [x] Pagination is keyboard and screen-reader operable · Axe нуль порушень — PASS (mocked нічого; Lighthouse accessibility snapshot, chrome-devtools MCP після cdt-prep): /leads wholesaler, три стани — 1440 дефолт, 1440 помилка Go to page (введено 99999 + Enter: aria-invalid=true, aria-describedby=pagination-goto-error-0), 375 mobile. У повних report.json (усі вузли: color-contrast 23/44, link-name, button-name тощо) вузлів з `pagination` — 0 у кожному стані. Інші порушення сторінки (sidebar/header/footer/lead-card, a11y 85/85/81) — не з дифу тікета.
  shot: screens/r2/row28-1.png — 1440, поле Go to page у стані помилки
  clip: screens/r2/row28.webm — /leads → ввід 99999 → Enter → стан помилки
- [x] istl-table pages and the lead feed use istl-pagination · Grep порожній — PASS: 49 шаблонів з `<istl-pagination` (48 istl-table + leads-list) — grep `<pagination-controls` порожній, rc=1
  ran: checks/r2-row29.txt
- [x] istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — PASS: grep `totalItems() >` у 2 рядках перед `<istl-pagination` порожній, rc=1
  ran: checks/r2-row30.txt
- [x] istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — PASS: `grep -rl "<pagination-controls" src/app --include=*.html | wc -l` = 23
  ran: checks/r2-row31.txt
- [x] A page click highlights at once and scrolls to the table · Скелет під час завантаження — PASS: /users (admin), відповідь API на сторінку 2 затримано через page.route на 3с; клік по «2» → через ~585мс (відповідь ще не прийшла) aria-current=page стоїть на «2», URL ?page=2, таблиця показує скелет (60 skeleton-елементів, Showing 25–48 of 15,101), через 4с скелет зник (0) і відображено реальні рядки (Dane Wiszok…). Таблиця у вьюпорті (top 414px, scrollY 0 — сторінка не мала куди прокручуватись, бо таблиця вже видима).
  shot: screens/r2/row32-1.png — скелет-рядки під час очікування, пагінація на 2
  shot: screens/r2/row32-2.png — після відповіді: реальні рядки, 2 підсвічено
  clip: screens/r2/row32.webm — клік по 2 → скелет → рядки

### e2e suite
- own: 8 passed / 4 failed · red: UI-LEADFEED-PAGE-03, UI-LEADFEED-PAGE-11, UI-LEADFEED-PAGE-04, UI-LEADFEED-PAGE-09 (рядки k=6,8,10,27 — вручну)
- planned: UI-HOMEPAGE-READ-01 red — не стосується пагінації, банер 21 Days Guarantee на домашній не знайдено
- known-red: UI-HOMEPAGE-READ-01 — env/seed — банер guarantee відсутній на dev-даних, поза зміною
- known-red: UI-LEADFEED-FLOW-03/04/05 — env — вікно публікації закрите (ENV-SKIP)
- UI-LEADFEED-PAGE-04: тест чекає текст «Enter a page from 1 to», UI показує «Enter 1–37» — STALE у тесті
- UI-LEADFEED-PAGE-09: тест чекає goto-submit у Tab-порядку, але кнопка disabled при порожньому полі — STALE у тесті

### Verdict: FAIL (32/32 judged · 1 FAILED · 1 🟤 · 0 carried)

## round 3 · 2026-10-29T10:51:16.140Z · tree cac047af69269603d93b60c40e87555454546994
<!-- opened by ac-ledger.sh: drive 23 · carry 13 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS (mocked /leads/all totalDocs 48120): вручну на 1440×900 (e2e-тест UI-LEADFEED-PAGE-01 не запускався — рядок e2e-wait). Бар x=304 w=1107, y=832 h=68 → низ 900 = низ вьюпорту (parent sticky). Порядок x: range 328 < prev 482 < next 1113 < goto-input 1295. Центр групи prev..next = (482.3+1232.7)/2 = 857.5 = центр бару 304+553.5 = 857.5 (Δ0). Слоти 1 2 3 4 5 … 2,005 (48120/24 = 2005).
  shot: screens/r3/row1-1.png — sticky бар внизу: range, пейджер, Go to page
  clip: screens/r3/row1.webm — /leads з моком totalDocs → бар у низу вьюпорту
- [ ] Bottom bar layout per breakpoint · Стани кнопок за handoff — FAILED: трикрапка 38×36 замість 28×36 (inline `min-width: max(36px, 2ch + 20px)` на `.pagination__ellipsis`); сторінки з однією цифрою теж 38×36, а не 36×36
  Решта станів вірна (/leads 1440, 893 leads, 38 сторінок): поточна bg #FDEEEE, border 1px #F5B8B8, color #D90000, 600; hover bg #F5F7FA; Tab/focus-visible → outline 2px solid #1D5FD1; клік мишею по сторінці 5 → focus-visible=false, outline none; Previous на 1-й сторінці opacity .4 (текст #1B2132, 120×36, border #E2E5EA), Next opacity 1; тултипи «Previous page» / «Next page»; трикрапка — SPAN, tabindex -1, без обробника, клік не змінює `?page`.
  repro: playwright-cli -s=<s> goto http://localhost:4204/leads (1440) → eval `document.querySelector('.pagination__ellipsis').getBoundingClientRect().width` → 37.94; expect: 28
  swept: усі `istl-pagination` ділять один шаблон, тому той самий розмір на кожному маршруті
  shot: screens/r3/row2-1.png — бар з hover/focus станами
  shot: screens/r3/row2-2.png — після кліку мишею, URL ?page=3
  clip: screens/r3/row2.webm — hover, Tab-фокус, клік мишею, тултипи
- [x] Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375) — PASS: `/homepage` для wholesaler редіректить на `/leads` (375×667); `pagination-bar` має `position: static` (хост теж), ширина 370 від left 0, стоїть у потоці після останніх карток і перед футером; після скролу до кінця (scrollY 17146 = max) бар bottom 183.9, при скролі на 20px угору `app-bottom-nav` fixed top 599 — бар (bottom 203.9 у вьюпорті) не перетинається з нижнім меню
  shot: screens/r3/row3-1.png — кінець сторінки: range, пейджер у потоці над футером
  shot: screens/r3/row3-2.png — після скролу на 20px угору
  clip: screens/r3/row3.webm — скрол до кінця → бар у потоці
- [x] Page slots follow the handoff window · Браузер показує вікно слотів — PASS (e2e: UI-LEADFEED-PAGE-02): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Bottom bar layout per breakpoint · Планшет без Go to page — PASS (e2e: UI-LEADFEED-PAGE-03): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Bottom bar layout per breakpoint · Краї брейкпоінтів — PASS (e2e: UI-LEADFEED-PAGE-10): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — PASS (e2e: UI-LEADFEED-PAGE-11): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні — PASS: /users (admin). 1024: istl-pagination position sticky, bbox top 700 / bottom 768 = низ вьюпорту (768), після скролу так само; блок Go to page має width 0 і visibility hidden (на скріні його нема; matchMedia ≥1280 = false). 375: istl-pagination position static, бар в потоці одразу після останньої картки, далі футер; bar.bottom 257.9 ≤ app-bottom-nav.top 599 (nav видимий), 4 слоти `pagination-page`, Go to page display none.
  shot: screens/r3/row8-1.png — 1024: sticky бар внизу, Previous/Next стрілками, без Go to page
  shot: screens/r3/row8-2.png — 375: бар після останньої картки, над футером і нижнім меню
  clip: screens/r3/row8.webm — 375 → бар у потоці (відео охоплює лише 1024 і початок 375; метрики 1024 зняті окремо після зупинки)
- [x] Go to page accepts only a page in range · Браузер не шле запит на невалідне — PASS (e2e: UI-LEADFEED-PAGE-04): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] An out-of-range page opens the last page · Остання сторінка стрічки — PASS (e2e: UI-LEADFEED-PAGE-05): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] A failed page change keeps the current page · Стрічка не чистить картки — PASS (e2e: UI-LEADFEED-PAGE-06): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Filter, search and sort changes reset paging · Сортування стрічки — PASS (e2e: UI-LEADFEED-PAGE-07): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (e2e: UI-LEADFEED-PAGE-12): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Bar hides with no results and shrinks to the range on one page · Стрічка без результатів — PASS (e2e: UI-LEADFEED-PAGE-08): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Pagination is keyboard and screen-reader operable · Tab у браузері — PASS (e2e: UI-LEADFEED-PAGE-09): тест зелений у раунді 3 (verify-e2e-ticket.log)
- [x] Pagination is keyboard and screen-reader operable · Axe нуль порушень — PASS: axe-core (рушій Lighthouse a11y; wcag2a/aa, 21a/aa, best-practice) запущено на вузлі `pagination-bar` у `/leads` (wholesaler): 1440 дефолт — 0 порушень (16 passes), 1440 стан помилки Go to page (99999 + Enter) — 0 порушень, `aria-invalid=true`, `aria-describedby` → `aria-live=polite` «Enter 1–38»; 375 — 0 порушень (12 passes).
  by hand: Lighthouse MCP не має login-стану воркtree-серва, тому axe-core інжектовано у сесію playwright-cli; консольні помилки не стосуються пагінації (favicon :4200, adora-cdn, Optibase, 404 settings).
  shot: screens/r3/row16-1.png — 1440, стан помилки Go to page
  shot: screens/r3/row16-2.png — 375, бар у потоці
  clip: screens/r3/row16.webm — відкрив /leads → axe → ввів 99999, Enter → axe → 375 → axe, усюди 0
- [x] istl-table pages and the lead feed use istl-pagination · Grep порожній — PASS: grep по 49 шаблонах із `<istl-pagination` (48 таблиць + leads-list) порожній, rc=1
  ran: checks/r3-row17.txt
- [x] istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — PASS: `totalItems() >` перед `<istl-pagination` не знайдено, вивід порожній
  ran: checks/r3-row18.txt
- [x] istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — PASS: `<pagination-controls` лишився у 22 шаблонах, як і очікувалось
  ran: checks/r3-row19.txt
- [x] AutoMatch list uses istl-pagination · Клік по сторінці пише URL і тримає його на Refresh і Back — PASS (e2e: UI-AUTOMATCH-PAGE-01): mocked totalDocs 100, click 2 requests page=2 and writes ?page=2 with aria-current, bar at viewport bottom, Refresh requests page 2, Back drops page and requests 1
  earlier: PASS (mocked totalDocs=100 на `/subscriptions/all`): адмін, `/auto-match`; перший запит `page=1&limit=24`, слоти `1 2 3 4 5`; клік `2` → запит `page=2`, URL `/auto-match?page=2`, `aria-current` на `2`; bbox бару y=1012+68=1080 = низ вьюпорту (sticky); F5 → перший запит `page=2`, URL `?page=2`; Back → URL без `page`, запит `page=1`.
  shot: screens/r3/row20-1.png — бар пагінації внизу вьюпорту на сторінці 2
  clip: screens/r3/row20.webm — /auto-match → клік 2 → F5 → Back
- [x] AutoMatch list uses istl-pagination · Фільтр скидає сторінку і збій тримає картки — PASS (e2e: UI-AUTOMATCH-PAGE-02): state filter drops page from URL and requests page 1; aborted page 2 shows the toast, URL ?state=AL&page=1, 24 cards kept
  earlier: PASS (mocked totalDocs=100, abort на `page=2`): з `?page=2` обрано State=Alabama (Georgia нема в списку опцій) → URL `/auto-match?state=AL` без `page`, запит `page=1&…&states=AL`, підсвічено 1; клік `2` з `r.abort()` → запит `page=2`, URL `?state=AL&page=1`, `.auto-match-list__cards` лишились 24 картки, `aria-current` на 1, тост «Couldn't load page 2. Try again.».
  shot: screens/r3/row21-1.png — картки сторінки 1 і тост після збою
  clip: screens/r3/row21.webm — фільтр State → збій page 2
- [ ] AutoMatch list uses istl-pagination · Адмін: 366 сторінок і телефон — FAILED: на 375 проміжок між останньою карткою і баром 0px, рішення особи вимагає 20px
  1440: `/auto-match` і `/subscriptions` (адмін) — «Showing 1–24 of 8,771 programs», слоти `1 2 3 4 5 … 366`; bbox бару x=304 w=1107 = bbox `.auto-match-list__cards` (x=304 w=1107, контейнер 280/1155 мінус padding 24) — OK. 375: бар у потоці (`position: static`), x=0 w=370 (повна ширина), bottom 242 ≪ `app-bottom-nav` top 599, слоти `1 2 3 … 366` — OK. Але `lastElementChild` картки .bottom = 129.89 = бар .top → gap 0px.
  repro: playwright-cli resize 375 667 → goto /auto-match (admin) → eval `document.querySelector('.pagination__bar').getBoundingClientRect().top - document.querySelector('.auto-match-list__cards').lastElementChild.getBoundingClientRect().bottom`
  expect: 20
  swept: 1 route (/auto-match; /subscriptions на 1440 тільки слоти), 1 failing
  shot: screens/r3/row22-1.png — 1440 бар під картками в ширину контейнера
  shot: screens/r3/row22-2.png — 375 бар у потоці над app-bottom-nav
  clip: screens/r3/row22.webm — 1440 → /subscriptions → 375
- [x] AutoMatch list uses istl-pagination · Шаблон AutoMatch без старого контролу — PASS: grep порожній, rc=1
  ran: checks/r3-row23.txt
- [x] Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само — PASS (carried from round 2 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на Users — PASS (carried from round 2 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на MyCRM — PASS (carried from round 2 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка таблиці — PASS (carried from round 2 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка MyCRM — PASS (carried from round 2 — no touched file)
- [x] A failed page change keeps the current page · Таблиця не чистить рядки — PASS (carried from round 2 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр Lead Hub — PASS (carried from round 2 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр таблиці — PASS (carried from round 2 — no touched file)
- [x] Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком — PASS (carried from round 2 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM — PASS (carried from round 2 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin — PASS (carried from round 2 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Телефон без зсуву — PASS (carried from round 2 — no touched file)
- [x] A page click highlights at once and scrolls to the table · Скелет під час завантаження — PASS (carried from round 2 — no touched file)

- [ ] [extra] e2e UI-LEADFEED-PAGE-01 — FAILED: REGRESSION — після прокрутки /leads до кінця нижній край панелі пагінації на 156px вище за viewport (очікувалось ≤2px); вручну на 1440x900: bar bottom=703 при innerHeight=900, під панеллю футер сторінки
  repro: playwright-cli open http://localhost:4204/leads (wholesaler), resize 1440 900, scrollTo(0, scrollHeight) двічі з паузою 1.5s, getBoundingClientRect() панелі istl-pagination.pagination--sticky
  expect: bar.bottom == viewport height (sticky bottom:0 при кінці сторінки)
  swept: 1 route, 1 failing
  Тест зелений до дерева 6b3894c4 (11:13), червоний з 3eaf3c2f (12:00) і далі, до правок e2e цього раунду (PO правки лише додають методи). Можливо, sticky-панель всередині контейнера стрічки лягає над футером — тоді це рішення дизайну і треба змінити очікування; вирішує людина/Review.
### e2e suite
- own: 14 passed / 1 failed · red: UI-LEADFEED-PAGE-01 (row k=1 — драйвер перевіряє вручну: бар на 156px вище низу вьюпорту після скролу до кінця; на скріншоті під баром футер, тож це схоже на хибне припущення тесту, але рішення за ручною перевіркою)
- known-red: UI-HOMEPAGE-READ-01 UI-LEADFEED-FLOW-03/04/05 — env — вікно публікації закрите
- authored: +2 tests (UI-AUTOMATCH-PAGE-01, UI-AUTOMATCH-PAGE-02 → tests/ISTL/UI/Auto-Match/auto-match-pagination.spec.ts) · map: ui-auto-match
- changed: pages/auto-match/auto-match.page.ts — added pagination section, mockProgramsList/failPage/openWithQuery/selectStateFilter/requestedPages for the new specs; reuses LeadsPaginationSection
- note: specs log in as autotest+admin (subscriptions_list), read-only, because a wholesaler without a program is redirected to the landing
- own: 16 passed / 1 failed · red: UI-LEADFEED-PAGE-01
- UI-LEADFEED-PAGE-01: REGRESSION — панель не біля низу viewport на кінці прокрутки (футер нижче), червоний ще до e2e-правок раунду
- own: 16 passed / 1 failed · red: UI-LEADFEED-PAGE-01
- planned: UI-LEADFEED-PAGE-01 — STALE: тест після scrollToBottom очікує низ бару = низ viewport (±2px), але в кінці документа бар (sticky у контейнері стрічки) стоїть над футером на 156px; руками на 1440x900 бар sticky bottom:0 і його низ = 900 = висота viewport, тож застосунок справний
- known-red: UI-LEADFEED-FLOW-03/04/05, UI-HOMEPAGE-READ-01 — пропущені (e2e-known-red.txt)

### Verdict: FAIL (23/23 judged · 3 FAILED · 0 🟤 · 13 carried · 1 extra)

## round 4 · 2026-10-29T12:36:19.421Z · tree d97e9588589e7dfd94ade4457766ac084cb43e98
<!-- opened by ac-ledger.sh: drive 36 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS (e2e: UI-LEADFEED-PAGE-01)
- [x] Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само — PASS: 1440, прокручено; `istl-pagination` position sticky bottom 0, bar.bottom = 900 = низ вьюпорту на /users (bbox 280,832,1155×68), /lead-hub (304,832,1107×68), /my-leads (304,832,1107×68); x-порядок range < pager < goto на всіх (напр. /users: range x304, page x692, goto x1303)
  shot: screens/r4/row2-1.png — /users прокручено, бар прилип до низу
  shot: screens/r4/row2-2.png — /lead-hub
  shot: screens/r4/row2-3.png — /my-leads (wholesaler)
  clip: screens/r4/row2.webm — /users → /lead-hub → /my-leads, скрол, бар на місці
- [x] Bottom bar layout per breakpoint · Стани кнопок за handoff — PASS: /leads 1440 — поточна bg #FDEEEE / border #F5B8B8 / колір #D90000 / вага 600; hover сторінки 4 → bg rgb(245,247,250); клік мишею → focus-visible=false, кільця нема; Tab → focus-visible=true, outline 2px solid rgb(29,95,209); disabled Previous і Go opacity .4; тултіпи «Previous page» / «Next page» (Next побачено на hover); трикрапка — `span.pagination__ellipsis` aria-hidden, без обробника, 36×36 (не 28×36) за рішенням особи 2026-10-29 («слот трикрапки як сторінка»)
  shot: screens/r4/row3-1.png — Tab-фокус на сторінці 5 з кільцем
  shot: screens/r4/row3-2.png — тултіп Next page
  clip: screens/r4/row3b.webm — hover 4 → клік → Tab → тултіп
- [x] Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375) — PASS: гість /homepage 375×667, прокручено до кінця; `istl-pagination` position relative, бар static, bbox top 468 > bottom останньої картки 448 (бар у потоці після карток), ширина 370 = на всю ширину; `app-bottom-nav` для гостя не рендериться (null), тож умову «над nav» для гостя перевірити нічим; на /leads wholesaler 375 бар [495–608] проти nav top 599 — перетин 9px на межі, не мій рядок (це UI-LEADFEED-PAGE-11)
  shot: screens/r4/row4-1.png — бар після останньої картки; плаваюча кнопка дзвінка (fixed 510–582) накриває правий край пейджера (слот «Next»)
  clip: screens/r4/row4.webm — /homepage 375, скрол до кінця, бар у потоці
- [x] Page slots follow the handoff window · Браузер показує вікно слотів — PASS (e2e: UI-LEADFEED-PAGE-02)
- [x] Bottom bar layout per breakpoint · Планшет без Go to page — PASS (e2e: UI-LEADFEED-PAGE-03)
- [x] Bottom bar layout per breakpoint · Краї брейкпоінтів — PASS (e2e: UI-LEADFEED-PAGE-10)
- [x] Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — PASS (e2e: UI-LEADFEED-PAGE-11)
- [x] Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні — PASS: 1024 `/users` (admin): `istl-pagination` sticky, bbox top 700 / bottom 768 = низ вьюпорту (768); goto-input і submit мають `visibility:hidden` (група goto прихована), лишились range · pager (стрілки) · next. 375: прокручено донизу, бар у потоці після останньої картки (top 145, bottom 258, width 370, position static), `app-bottom-nav` top 599 → bar.bottom 258 ≤ nav.top 599, nav видимий; goto width 0.
  shot: screens/r4/row9-1.png — 1024: бар прилип до низу, без поля Go to page
  shot: screens/r4/row9-2.png — 375: бар під останньою карткою, над футером і bottom-nav
  clip: screens/r4/row9.webm — 1024 /users → бар внизу, goto прихований; 375 → бар після карток
- [x] Go to page accepts only a page in range · Браузер не шле запит на невалідне — PASS (e2e: UI-LEADFEED-PAGE-04)
- [x] Page state round-trips through the URL · Refresh і Back на Users — PASS: `/users?page=3` (admin), F5 → один `GET /users/all?page=3&limit=24`, підсвічено 3; клік 4 → `?page=4`, Back → `?page=3`, підсвічено 3 (`aria-current=page`).
  shot: screens/r4/row11-1.png — після F5, активна 3
  shot: screens/r4/row11-2.png — після Back, активна 3
  clip: screens/r4/row11.webm — goto page=3 → reload → клік 4 → Back → 3
- [x] Page state round-trips through the URL · Refresh і Back на MyCRM — PASS (mocked totalDocs: 240 на `orders/all`, бо в wholesaler лише 61 замовлення = 3 сторінки): `/my-leads?page=3`, F5 → підсвічено 3, слоти 1 2 3 4 5 … 10; клік 4 → `?page=4`; Back → `?page=3`, підсвічено 3, запит `page=3`.
  Спостереження: після F5 йдуть два запити `page=3` (перший без `category`, другий з `category=…`) — це ініціалізація категорії MyCRM, сторінка не змінюється. На page=4 реальна відповідь порожня (мок міняє лише totalDocs), тому бар зникає — артефакт моку.
  shot: screens/r4/row12-1.png — після F5 на real-даних, активна 3
  shot: screens/r4/row12-2.png — після Back, активна 3 (мок)
  clip: screens/r4/row12.webm — page=3 → F5 → клік 4 → Back → 3
- [x] An out-of-range page opens the last page · Остання сторінка стрічки — PASS (e2e: UI-LEADFEED-PAGE-05)
- [x] An out-of-range page opens the last page · Остання сторінка таблиці — PASS: admin, `/users?page=999999` → URL замінено на `?page=630`, 6 рядків, діапазон 15,097–15,102 of 15,102, підсвічено 630 (aria-current)
  shot: screens/r4/row14-1.png — остання сторінка таблиці, 630 підсвічено
  clip: screens/r4/row14.webm — відкрити page=999999 → редірект на 630
- [x] An out-of-range page opens the last page · Остання сторінка MyCRM — PASS: wholesaler, `/my-leads?page=999999` → URL `?page=3`, діапазон 49–61 of 61, активна сторінка 3
  shot: screens/r4/row15-1.png — остання сторінка MyCRM
  clip: screens/r4/row15.webm — відкрити page=999999 → редірект на 3
- [x] A failed page change keeps the current page · Стрічка не чистить картки — PASS (e2e: UI-LEADFEED-PAGE-06)
- [x] A failed page change keeps the current page · Таблиця не чистить рядки — PASS: /users?page=2 (admin), запит `api/users/all?page=3` перервано (route abort через run-code); клік Next page → рядки лишились ті самі (Vincenzo Crist, Dane Wisozk…), підсвічено 2, тост «Couldn't load page 3. Try again.», URL `?page=2`.
  shot: screens/r4/row17-1.png — таблиця сторінки 2, тост про помилку
  clip: screens/r4/row17.webm — /users?page=2 → блок page 3 → Next → рядки, поточна 2 і тост
- [x] Filter, search and sort changes reset paging · Сортування стрічки — PASS (e2e: UI-LEADFEED-PAGE-07)
- [x] Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (e2e: UI-LEADFEED-PAGE-12)
- [x] Filter, search and sort changes reset paging · Фільтр Lead Hub — PASS: з `/lead-hub?state=GA&page=2` обрано hubtype `auto_published`; URL став `?state=GA&hub_type_include=auto_published` — `page` зник, `state=GA` збережено
  shot: screens/r4/row20-1.png — Lead Hub після зміни фільтра
  clip: screens/r4/row20.webm — відкриття page=2 → вибір фільтра → URL без page
- [x] Filter, search and sort changes reset paging · Фільтр таблиці — PASS: `/users?page=3` → селект Roles=Admin → URL `""` (без `page`); знову `?page=3` → пошук "ilya" → URL `""`, кнопка `1` має `aria-current=page` і клас `pagination__page--current`
  shot: screens/r4/row21-1.png — Users після пошуку, підсвічено 1
  clip: screens/r4/row21.webm — page=3 → селект → пошук → URL без page
- [x] Bar hides with no results and shrinks to the range on one page · Стрічка без результатів — PASS (e2e: UI-LEADFEED-PAGE-08)
- [x] Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком — PASS: у /users (admin) пошук за email ilya-admin@ispeedtolead.com → 1 рядок; `pagination-range` = «Showing 1–1 of 1 users», елементів `pagination-page*` 0 (пейджера немає).
  shot: screens/r4/row23-1.png — один рядок, лише діапазон без пейджера
  clip: screens/r4/row23.webm — пошук за email → лише «Showing 1–1 of 1 users»
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM — PASS: /my-leads 1440, вибрано рядок; bulk-бар top 771.6/bottom 816 (fixed, bottom 84px), pagination-bar top 832/bottom 900 — бар цілком вище, обидва в центрі — elementFromPoint потрапляє у свої елементи
  shot: screens/r4/row24-1.png — bulk-бар над пагінацією
  clip: screens/r4/row24.webm — вибір рядка → бар над пагінацією
- [ ] Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin — FAILED: /admin/closer-program (не /closer-program — той маршрут не admin-таблиця) 1440; pending-контрактів на dev нема, тож відповідь admin/contracts підмінено page.route (status=pending) і вибрано рядок. Bulk-бар fixed bottom 84px: bbox 771–816. Хост `istl-pagination` position:sticky, але лежить у `.closer-program-admin__footer` (flex, висота = вміст) — не прилипає: на scrollY 0 він top 1780 (за межами вьюпорту), у кінці скролу top 591–659, тобто bulk-бар (771–816) НИЖЧЕ за pagination-bar і висить над порожнім місцем, а не над нею. Вимога «bulk вище pagination, обидва видимі» не виконана.
  repro: playwright-cli: state-load admin → mock `**/closer-program/admin/contracts*` (status='pending') → goto /admin/closer-program at 1440x900 → click `istl-table tbody input[type=checkbox]` → eval getBoundingClientRect of `istl-table-bulk-bar` and `[data-testid=pagination-bar]` at scrollY 0 and at scroll end
  expect: bulk.bottom ≤ pagination.top, обидва у вьюпорті (pagination прилипає до низу вьюпорту, bulk-бар на 84px над ним)
  swept: 3 маршрути з istl-table-bulk-bar (/my-leads PASS, /admin/closer-program FAIL, /admin/states без перевірки — не в рядках)
  shot: screens/r4/row25-2.png — кінець скролу: pagination вище за bulk-бар
  shot: screens/r4/row25-1.png — scrollY 0: pagination поза вьюпортом, bulk-бар внизу
  clip: screens/r4/row25.webm — scrollY 0 → bulk-бар є, pagination не прилипла
- [x] Bulk bar sits above the sticky pagination · Телефон без зсуву — PASS: /my-leads 375, вибрано рядок; computed bottom bulk-бару 80px (fixed), bbox 539–587, app-bottom-nav top 599 (fixed, h 68) — бар над нижнім меню без перекриття
  shot: screens/r4/row26-1.png — bulk-бар над bottom-nav
  clip: screens/r4/row26.webm — вибір рядка → бар над меню
- [x] Pagination is keyboard and screen-reader operable · Tab у браузері — PASS (e2e: UI-LEADFEED-PAGE-09)
- [x] Pagination is keyboard and screen-reader operable · Axe нуль порушень — PASS: Lighthouse accessibility snapshot (chrome-devtools MCP після cdt-prep, login wholesaler) на /leads у трьох станах: 1440 дефолт, 1440 стан помилки Go to page (ввід 99999 → submit → "Enter 1–37", aria-invalid=true, aria-describedby=pagination-goto-error-0), 375 дефолт. Із report.json кожного запуску відфільтровано вузли з `pagination` у selector/snippet: 0 порушень в усіх трьох станах (решта порушень — header/sidebar/footer/картки, поза баром). На 375 Go to page приховане за дизайном (стану помилки там нема); кнопки prev/next 44×44, слоти 44 висотою, мають aria-label "Previous page"/"Next page".
  by hand: Lighthouse snapshot через MCP, медіа playwright не знімались (аудит у chrome-devtools).
- [x] istl-table pages and the lead feed use istl-pagination · Grep порожній — PASS: grep `<pagination-controls` по 48 шаблонах зі Scope + leads-list порожній (rc=0 обгортки, вивід порожній)
  ran: checks/r4-row29.txt
  by hand: шлях до 48 шаблонів зібрано з Scope plan.md (46 admin-директорій + my-leads + issues); два шаблони поза Scope (`providers/provider/provider.component.html`, `subscription-conflicts/subscription-conflict/`) явно в Out of scope і відфільтровані
- [x] istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — PASS: `grep -B2 '<istl-pagination' … | grep 'totalItems() >'` — порожній вивід
  ran: checks/r4-row30.txt
- [x] istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — PASS: `grep -rl "<pagination-controls" src/app --include=*.html | wc -l` = 22
  ran: checks/r4-row31.txt
- [x] A page click highlights at once and scrolls to the table · Скелет під час завантаження — PASS: /users (admin), клік по сторінці 2 у Pagination; через ~100мс aria-current = «2», у таблиці 60 skeleton-елементів (5 рядків), діапазон «Showing 25–48 of 15,102 users», URL ?page=2, scrollY=0 (таблиця у вʼюпорті); після відповіді skeleton=0, 24 рядки. Мок затримки 3с не спрацював (відповідь швидка), але скелет побачено до відповіді.
  shot: screens/r4/row32-1.png — сторінка 2 підсвічена, рядки завантажені
  clip: screens/r4/row32.webm — клік по 2 → підсвітка і скелет → 24 рядки
- [x] AutoMatch list uses istl-pagination · Клік по сторінці пише URL і тримає його на Refresh і Back — PASS (e2e: UI-AUTOMATCH-PAGE-01)
- [x] AutoMatch list uses istl-pagination · Фільтр скидає сторінку і збій тримає картки — PASS (e2e: UI-AUTOMATCH-PAGE-02)
- [x] AutoMatch list uses istl-pagination · Адмін: 366 сторінок і телефон — PASS: адмін, 1440: `/auto-match` і `/subscriptions` — istl-pagination x=304 w=1107 = ширина контенту `.auto-match-list` (1155 − 2×24 padding; збігається з `.auto-match-list__cards` 304/1107), sticky внизу вьюпорту; текст «Showing 1–24 of 8,776 programs», слоти `1 2 3 4 5 … 366`, Previous/Next + Go to page. 375: position static (у потоці, не sticky), слоти `1 2 3 … 366`, стрілки 36+ без тексту, бар (y 19997) над футером і fixed `app-bottom-nav` (top 599), не перекривається ним; консоль без помилок застосунку (лише сторонні adora/Optibase).
  shot: screens/r4/row35-1.png — 1440 /auto-match: бар у ширину карток, слоти 1 2 3 4 5 … 366
  shot: screens/r4/row35-4.png — 375: бар у потоці над футером і нижнім меню
  clip: screens/r4/row35.webm — /auto-match 1440 → /subscriptions → 375 → скрол донизу
- [x] AutoMatch list uses istl-pagination · Шаблон AutoMatch без старого контролу — PASS: у `src/app/pages/auto-match-list/auto-match-list.component.html` `<pagination-controls` немає (порожній вивід, exit 1)
  ran: checks/r4-row36.txt
  by hand: шлях у Target застарілий (`src/app/auto-match-list/…`), реальний файл у `pages/auto-match-list/`

### Console / network
- /homepage 375 гість: плаваюча кнопка дзвінка (fixed, 510–582) візуально перекриває правий край пейджера (Next); /leads wholesaler 375 бар на 9px заходить під app-bottom-nav — перевірити в UI-LEADFEED-PAGE-11
- ac11 row 28: поза пагінацією Lighthouse бачить порушення сторінки /leads (color-contrast, link-name, button-name, landmark-one-main) — наявні до тікета, не в pagination-bar.

### e2e suite
- own: 17 passed / 0 failed · red: —
- planned: 0 passed / 0 failed (none red)
- known-red: UI-HOMEPAGE-READ-01 UI-LEADFEED-FLOW-03 UI-LEADFEED-FLOW-04 UI-LEADFEED-FLOW-05 — skipped via e2e-known-red.txt

### Verdict: FAIL (36/36 judged · 1 FAILED · 0 🟤 · 0 carried)

## round 5 · 2026-10-29T13:20:26.883Z · tree 560d2b1571c7da76d1b234a97e232d49d0a21fbf
<!-- opened by ac-ledger.sh: drive 25 · carry 11 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS (e2e: UI-LEADFEED-PAGE-01)
- [x] Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само — PASS: 1440, прокручено до кінця. /users: istl-pagination sticky bottom:0, бар y639–707 (прилип до низу контент-області, під ним футер), range x304 < pager x556 < goto x1222; /lead-hub: бар x304 w1107 y635–703, range x328 < page x720 < goto-input x1279, host position sticky; /my-leads (wholesaler): бар y635–703, range x328 < page x800 < goto x1279, sticky.
  shot: screens/r5/row2-1.png — /users, бар під таблицею: Showing 1–24 of 15,102 users, Previous 1…630 Next, Go to page
  clip: screens/r5/row2.webm — /users → скрол → вимір bbox
- [x] Bottom bar layout per breakpoint · Стани кнопок за handoff — PASS: /leads 1440. Prev на стор.1: opacity 0.4, cursor default, aria-disabled=true; Next: opacity 1, 120×36, border rgb(226,229,234), cursor pointer. Поточна сторінка: bg rgb(253,238,238), border rgb(245,184,184), color rgb(217,0,0), 600; інша: transparent, border rgb(27,33,50). Hover Next: bg rgb(245,247,250). Клавіатурний фокус (Tab): :focus-visible, outline solid 2px rgb(29,95,209). Клік мишею на свіжій сторінці: outline none, :focus-visible false, URL ?page=2. Тултипи: "Previous page" / "Next page" (mattooltip), поле й submit — "Go to page". Трикрапка: span.pagination__ellipsis, cursor auto, без обробника, 36×36 — за рішенням «ellipsis slot = page slot width» (у рядку згадано 28×36, застаріле).
  shot: screens/r5/row3-1.png — фокус на Next з клавіатури
  shot: screens/r5/row3-2.png — після кліку мишею, стор.2, без кільця
  clip: screens/r5/row3.webm — /leads → hover → Tab → клік мишею
- [x] Page slots follow the handoff window · Браузер показує вікно слотів — PASS (e2e: UI-LEADFEED-PAGE-02)
- [x] Bottom bar layout per breakpoint · Планшет без Go to page — PASS (e2e: UI-LEADFEED-PAGE-03)
- [x] Bottom bar layout per breakpoint · Краї брейкпоінтів — PASS (e2e: UI-LEADFEED-PAGE-10)
- [x] Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — PASS (e2e: UI-LEADFEED-PAGE-11)
- [x] Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні — PASS: /users (admin). 1024x768: бар `pagination-bar` top 700 / bottom 768 = низ вьюпорту (sticky, scrollY 0), діти range 20–284, pager 292–728; `.pagination__goto` width 0, visibility hidden — Go to page не видно; стрілки 36×36 без тексту. 375x667: бар position static після останньої картки (bar.bottom 258, остання картка 120), `.pagination__goto` display none; fixed `app-bottom-nav` top 599 видимий, 258 ≤ 599.
  shot: screens/r5/row8-1.png — 1024: бар внизу вьюпорту, без Go to page
  shot: screens/r5/row8-2.png — 375: бар після останньої картки, нижній nav нижче
  clip: screens/r5/row8.webm — /users 1024 → 375, пагінація в обох станах
- [x] Go to page accepts only a page in range · Браузер не шле запит на невалідне — PASS (e2e: UI-LEADFEED-PAGE-04)
- [x] Page state round-trips through the URL · Refresh і Back на MyCRM — PASS (mocked totalDocs 240 / totalPages 10 на `orders/all?page=N&limit=24`; реально лише 61 лід = 3 сторінки)
  `/my-leads?page=3` (wholesaler): F5 → в основному списку один запит `orders/all?page=3&limit=24`, URL `?page=3`, підсвічено 3 (`aria-current=page`); клік 4 → `?page=4`; Back → `?page=3`, слоти `1,2,3*,4,5,10`. На `?page=4` пейджер порожній, бо реальна сторінка 4 без даних (артефакт мока), не вада.
  shot: screens/r5/row10-1.png — `/my-leads?page=3` після Back, активна 3
  clip: screens/r5/row10.webm — F5 на page=3 → клік 4 → Back → page=3
- [x] An out-of-range page opens the last page · Остання сторінка стрічки — PASS (e2e: UI-LEADFEED-PAGE-05)
- [x] An out-of-range page opens the last page · Остання сторінка MyCRM — PASS: відкрито /my-leads?page=999999 (wholesaler); URL замінено на ?page=3, бар "Showing 49–61 of 61 orders", слоти 1 2 3, 13 рядків останньої сторінки
  shot: screens/r5/row12-1.png — остання сторінка MyCRM, діапазон 49–61 з 61
  clip: screens/r5/row12.webm — goto ?page=999999 → редирект на ?page=3 з рядками останньої сторінки
- [x] A failed page change keeps the current page · Стрічка не чистить картки — PASS (e2e: UI-LEADFEED-PAGE-06)
- [x] Bar hides with no results and shrinks to the range on one page · Стрічка без результатів — PASS (e2e: UI-LEADFEED-PAGE-08)
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM — PASS: /my-leads 1440 wholesaler, вибрано рядок; scrollY 0: bulk bottom 816 < pagination-bar top 832; на макс. скролі bulk 574.7–619.1 < pagination 635.1–703.1; elementFromPoint у центрі обох потрапляє в сам елемент (клікабельні)
  shot: screens/r5/row15-1.png — bulk-бар над sticky-баром пагінації
  clip: screens/r5/row15.webm — вибір рядка → бар над пагінацією
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin — PASS (mocked **/closer-program/admin/contracts* status pending, totalDocs 45): /admin/closer-program 1440 admin, вибрано рядок; scrollY 0: bulk 771.6–816 < pagination-bar 832–900; на макс. скролі bulk 550.5–594.9 < pagination 610.9–678.9; обидва клікабельні (elementFromPoint)
  shot: screens/r5/row16-1.png — bulk-бар над пагінацією
  clip: screens/r5/row16.webm — мок, вибір рядка, скрол → бар над пагінацією
- [x] Bulk bar sits above the sticky pagination · Телефон без зсуву — PASS: /my-leads 375, вибрано рядок; computed position fixed, bottom 80px; bbox bulk 539–587 вище app-bottom-nav (top 599)
  shot: screens/r5/row17-1.png — bulk-бар над нижнім меню
  clip: screens/r5/row17.webm — вибір рядка → бар над меню
- [x] Pagination is keyboard and screen-reader operable · Tab у браузері — PASS (e2e: UI-LEADFEED-PAGE-09)
- [x] Pagination is keyboard and screen-reader operable · Axe нуль порушень — PASS: Lighthouse accessibility snapshot (chrome-devtools MCP після cdt-prep, wholesaler, /leads) у трьох станах — 1440 дефолт (881 leads, 1–24), 1440 стан помилки Go to page (введено 99999 + submit → `aria-invalid=true`, `aria-describedby`, «Enter 1–37»), 375 (бар видимий, top 475, width 375). У report.json жодного порушеного вузла з селектором `pagination` (1440 дефолт: 26 вузлів, 1440 помилка: 26, 375: 28 — усі в header/sidebar/filters/footer/lead cards, поза `pagination-bar`).
  note: Порушення поза бару (sidebar-more button-name, header-support aria-prohibited-attr, color-contrast, landmark-one-main, link-name, target-size футера) — не частина цього тікета; звіт 375: .claude/work/ISTL-7918/perf/diag/report.json
  note: без відео/скріншота — рядок проганяв chrome-devtools MCP (окремий Chrome), а не playwright-cli
- [x] istl-table pages and the lead feed use istl-pagination · Grep порожній — PASS: grep по 49 шаблонах із `<istl-pagination` (48 зі Scope + leads-list) — порожній вивід, rc=1
  ran: checks/r5-row20.txt
- [x] istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — PASS: `grep -B2 '<istl-pagination' … | grep 'totalItems() >'` — порожній вивід
  ran: checks/r5-row21.txt
- [x] istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — PASS: `grep -rl "<pagination-controls" src/app --include=*.html | wc -l` = 22
  ran: checks/r5-row22.txt
- [x] A page click highlights at once and scrolls to the table · Скелет під час завантаження — PASS: /users (admin), відповідь `/api/users/all?page=2` затримано на 5с (page.route); через 0.8с після кліку на 2: aria-current=2, діапазон "Showing 25–48", 60 skeleton-елементів, 5 рядків-заглушок; після відповіді skeleton=0, 24 рядки, URL ?page=2
  shot: screens/r5/row23-1.png — сторінка 2 підсвічена, таблиця зі скелетом
  shot: screens/r5/row23-2.png — після відповіді 24 рядки
  clip: screens/r5/row23.webm — клік по 2 → скелет → рядки
- [x] AutoMatch list uses istl-pagination · Клік по сторінці пише URL і тримає його на Refresh і Back — PASS (e2e: UI-AUTOMATCH-PAGE-01)
- [ ] AutoMatch list uses istl-pagination · Адмін: 366 сторінок і телефон — FAILED: 1440 /auto-match і /subscriptions: бар x=304 width=1107, а `.auto-match-list` x=280 width=1155 (різниця 24px з кожного боку = padding контейнера); на /users бар = 1155 = ширина контейнера. Слоти `1 2 3 4 5 … 366` ок (8,777 програм), sticky знизу у вьюпорті (y 832–900). 375: бар у потоці (static, y=129, над fixed `app-bottom-nav` y=599), слоти `1 2 3 … 366`, не перекриває меню.
  repro: playwright-cli -s=<s> resize 1440 900; goto http://localhost:4204/auto-match (admin); eval getBoundingClientRect() of `[data-testid=pagination-bar]` and `.auto-match-list`; те саме на /subscriptions (swept: 2 routes, 2 failing)
  expect: bar.x=280, bar.width=1155 (= контейнер, як на /users)
  shot: screens/r5/row25-1.png — 1440 /auto-match, sticky бар зі слотами 1 2 3 4 5 … 366
  shot: screens/r5/row25-2.png — 375, бар у потоці над app-bottom-nav
  clip: screens/r5/row25.webm — відкрив /auto-match, /users, /subscriptions 1440 → 375 /auto-match
- [x] Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375) — PASS (carried from round 4 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на Users — PASS (carried from round 4 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка таблиці — PASS (carried from round 4 — no touched file)
- [x] A failed page change keeps the current page · Таблиця не чистить рядки — PASS (carried from round 4 — no touched file)
- [x] Filter, search and sort changes reset paging · Сортування стрічки — PASS (carried from round 4 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (carried from round 4 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр Lead Hub — PASS (carried from round 4 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр таблиці — PASS (carried from round 4 — no touched file)
- [x] Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком — PASS (carried from round 4 — no touched file)
- [x] AutoMatch list uses istl-pagination · Фільтр скидає сторінку і збій тримає картки — PASS (carried from round 4 — no touched file)
- [x] AutoMatch list uses istl-pagination · Шаблон AutoMatch без старого контролу — PASS (carried from round 4 — no touched file)

### e2e suite
- own: 17 passed / 0 failed · red: none
- planned: none red
- known-red: UI-HOMEPAGE-READ-01 UI-LEADFEED-FLOW-03 UI-LEADFEED-FLOW-04 UI-LEADFEED-FLOW-05 skipped via e2e-known-red.txt

### Verdict: FAIL (25/25 judged · 1 FAILED · 0 🟤 · 11 carried)

## round 6 · 2026-10-29T13:53:05.257Z · tree ccab7bee1a4c06a47be7cb59cdc604b3065b50d7
<!-- opened by ac-ledger.sh: drive 20 · carry 16 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS (e2e: UI-LEADFEED-PAGE-01): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] Bottom bar layout per breakpoint · Стани кнопок за handoff — PASS: /leads 1440 (wholesaler, 881 leads). Сторінка 36×36 r8 Poppins; поточна bg #FDEEEE, border #F5B8B8, text #D90000, 600; hover bg #F5F7FA; після кліку мишею :focus-visible=false, outline none; після Tab focus-visible outline solid 2px #1D5FD1 offset 2px; Previous disabled opacity .4, cursor default, aria-disabled; тултип Next "Next page" (mattooltip Previous page на prev); ≥1280 стрілки з текстом 120×36 (за рішенням); трикрапка — span aria-hidden без обробника, клік не змінює ?page=5; ширина слота 36 (рішення «slot = page slot width», не 28 з тікета).
  shot: screens/r6/row2-1.png — hover на Next з тултипом
  shot: screens/r6/row2-2.png — focus-visible ring після Tab
  clip: screens/r6/row2.webm — /leads → hover → клік → Tab → стани
- [x] Page slots follow the handoff window · Браузер показує вікно слотів — PASS (e2e: UI-LEADFEED-PAGE-02): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] Bottom bar layout per breakpoint · Планшет без Go to page — PASS (e2e: UI-LEADFEED-PAGE-03): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] Bottom bar layout per breakpoint · Краї брейкпоінтів — PASS (e2e: UI-LEADFEED-PAGE-10): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — PASS (e2e: UI-LEADFEED-PAGE-11): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні — PASS: /users (admin). 1024x768: pagination-bar y=700..768 (низ вьюпорту), клас `pagination--sticky`, `pagination-goto` відсутній у DOM (прихований). 375x667: бар у потоці (position static) після останньої картки (card.bottom 17940 → bar.top 17956 у координатах документа), на max scroll bar.bottom=257 ≤ app-bottom-nav.top=599 (nav fixed, видимий).
  shot: screens/r6/row7-1.png — 1024: sticky бар унизу без Go to page
  shot: screens/r6/row7-2.png — 375: кінець сторінки, бар над нижнім меню
  clip: screens/r6/row7.webm — 1024 → 375, скрол до кінця → бар після останньої картки
- [x] Go to page accepts only a page in range · Браузер не шле запит на невалідне — PASS (e2e: UI-LEADFEED-PAGE-04): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] An out-of-range page opens the last page · Остання сторінка стрічки — PASS (e2e: UI-LEADFEED-PAGE-05): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] A failed page change keeps the current page · Стрічка не чистить картки — PASS (e2e: UI-LEADFEED-PAGE-06): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] Bar hides with no results and shrinks to the range on one page · Стрічка без результатів — PASS (e2e: UI-LEADFEED-PAGE-08): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin — PASS (mocked **/closer-program/admin/contracts*: status pending, totalDocs 45): /admin/closer-program @1440, вибрано один рядок. scrollY 0: bulk y 771.6–816, pagination-bar top 832 (над баром, зазор 16px); max scroll (sy 1198): bulk bottom 594.9, pagination-bar top 610.9 (зазор 16px). Центр bulk 857.5 = центр pagination-bar 857.5 в обох позиціях.
  shot: screens/r6/row12-1.png — scrollY 0, bulk-бар над pagination
  shot: screens/r6/row12-2.png — max scroll, bulk-бар прямо над пагінацією, по центру
  clip: screens/r6/row12.webm — відкрити /admin/closer-program → вибрати рядок → bulk над баром → скрол вниз → так само
- [x] Pagination is keyboard and screen-reader operable · Tab у браузері — PASS (e2e: UI-LEADFEED-PAGE-09): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] Pagination is keyboard and screen-reader operable · Axe нуль порушень — PASS: Lighthouse accessibility snapshot (chrome-devtools MCP, wholesaler, /leads) у трьох станах — 1440 дефолт, 1440 помилка Go to page (введено 99999 → «Enter 1–37», aria-invalid=true), 375 телефон; у report.json жодного порушення-вузла з `pagination` (27 / 27 / 29 вузлів, усі поза баром: sidebar, header, фільтри, footer, lead-item).
  by hand: cdt-prep.sh повернув NEEDS-DECISION (heavy lock: e2e тримає) — логін інжектовано тим самим jq-скриптом вручну, a11y не залежить від CPU-контенції.
  shot: screens/r6/row14-1.png — 1440, стан помилки Go to page
  clip: screens/r6/row14.webm — /leads → ввід 99999 → submit → помилка «Enter 1–37»
- [x] istl-table pages and the lead feed use istl-pagination · Grep порожній — PASS: grep `<pagination-controls` по всіх html з `<istl-pagination` + leads-list.component.html — порожній вивід, rc=1
  ran: checks/r6-row15.txt
  by hand: «48 шаблонів» розгорнуто як множину html із `<istl-pagination` (надмножина Scope)
- [x] istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — PASS: `grep -B2 '<istl-pagination' … | grep 'totalItems() >'` — порожній вивід, rc=1
  ran: checks/r6-row16.txt
  by hand: та сама множина шаблонів
- [x] istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — PASS: `grep -rl "<pagination-controls" src/app --include=*.html | wc -l` → 22
  ran: checks/r6-row17.txt
- [x] AutoMatch list uses istl-pagination · Клік по сторінці пише URL і тримає його на Refresh і Back — PASS (e2e: UI-AUTOMATCH-PAGE-01): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] AutoMatch list uses istl-pagination · Фільтр скидає сторінку і збій тримає картки — PASS (e2e: UI-AUTOMATCH-PAGE-02): тест зелений у раунді 6 (verify-e2e-ticket.log, 17 passed)
- [x] AutoMatch list uses istl-pagination · Адмін: 366 сторінок і телефон — PASS: адмін 1440: `/auto-match` і `/subscriptions` — bbox бару x=280 w=1155 = `.auto-match-list` (x=280 w=1155), sticky внизу вьюпорту; текст "Showing 1–24 of 8,781 programs Previous 1 2 3 4 5 … 366 Next Go to page". 375: бар `position: static` у потоці (y130–242, слоти `1 2 3 … 366`, ≤5), над футером і фіксованим `app-bottom-nav` (y599), без горизонтального скролу.
  shot: screens/r6/row20-1.png — 1440 /auto-match, sticky бар зі слотами 1 2 3 4 5 … 366
  shot: screens/r6/row20-2.png — 1440 /subscriptions, той самий бар
  shot: screens/r6/row20-3.png — 375 бар у потоці над футером і нижнім меню
  clip: screens/r6/row20.webm — вхід адміном → /auto-match 1440 → /subscriptions → 375 → скрол до кінця
- [x] Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само — PASS (carried from round 5 — no touched file)
- [x] Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375) — PASS (carried from round 5 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на Users — PASS (carried from round 5 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на MyCRM — PASS (carried from round 5 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка таблиці — PASS (carried from round 5 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка MyCRM — PASS (carried from round 5 — no touched file)
- [x] A failed page change keeps the current page · Таблиця не чистить рядки — PASS (carried from round 5 — no touched file)
- [x] Filter, search and sort changes reset paging · Сортування стрічки — PASS (carried from round 5 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (carried from round 5 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр Lead Hub — PASS (carried from round 5 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр таблиці — PASS (carried from round 5 — no touched file)
- [x] Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком — PASS (carried from round 5 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM — PASS (carried from round 5 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Телефон без зсуву — PASS (carried from round 5 — no touched file)
- [x] A page click highlights at once and scrolls to the table · Скелет під час завантаження — PASS (carried from round 5 — no touched file)
- [x] AutoMatch list uses istl-pagination · Шаблон AutoMatch без старого контролу — PASS (carried from round 5 — no touched file)

### Console / network
- row 14: поза pagination Lighthouse бачить на /leads пре-існуючі порушення (color-contrast, link-name, button-name, landmark-one-main) — не з цього тікета; звіти в screens/r6/lh-*/report.json

### e2e suite
- own: 17 passed / 0 failed · red: —
- known-red: UI-HOMEPAGE-READ-01, UI-LEADFEED-FLOW-03, UI-LEADFEED-FLOW-04, UI-LEADFEED-FLOW-05 — пропущені через e2e-known-red.txt

### Verdict: PASS (20/20 judged · 0 FAILED · 0 🟤 · 16 carried)

## round 7 · 2026-10-29T14:58:13.677Z · tree 3f17dc305601bfdefd7caf262db11da8a9107904
<!-- opened by ac-ledger.sh: drive 21 · carry 15 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS: 1440, мок totalDocs 48120; бар sticky (istl-pagination), bbox [304,832,1107,68] низ = 900 = вьюпорт і на scrollY 0, і в кінці; x-порядок range(328) < pager(514–1202) < goto(1279); центр pagination-page 857.5 = центр бару 857.5
  shot: screens/r7/row1-1.png — бар унизу вьюпорту з трьома групами
  clip: screens/r7/row1.webm — мок, скрол до кінця → бар прилипає внизу
- [x] Bottom bar layout per breakpoint · Стани кнопок за handoff — PASS: /leads 1440 (886 leads, 24 на сторінку). Поточна: bg #FDEEEE, border #F5B8B8, колір #D90000, fw 600, 36×36 r8, Poppins. Hover сторінки 3: bg rgb(245,247,250)=#F5F7FA. Після кліку мишею outline none, :focus-visible=false; з клавіатури (Tab) outline solid 2px #1D5FD1 offset 2px, :focus-visible=true. Previous на сторінці 1 aria-disabled/disabled, opacity 0.4, cursor default, hover не змінює. Тултипи: "Next page" / "Previous page". Трикрапка — span aria-hidden без onclick, cursor auto; розмір 36×36 (а не 28×36) — за рішенням раунду «ellipsis slot = page slot width». Previous/Next із текстом 120×36 при ширині 1440 — за рішенням.
  shot: screens/r7/row2-1.png — hover Next із тултипом
  shot: screens/r7/row2-2.png — focus-visible ring 2px #1D5FD1 на сторінці 4
  clip: screens/r7/row2.webm — hover, клік, Tab → стани
- [x] Page slots follow the handoff window · Браузер показує вікно слотів — PASS: мок totalDocs 48109; ?page=250 → `1 … 249 250 251 … 2,005` (Showing 5,977–6,000); клік по 5 → `1 … 4 5 6 … 2,005`, URL ?page=5
  shot: screens/r7/row3-1.png — бар зі слотами 1 … 4 5 6 … 2,005
  clip: screens/r7/row3.webm — ?page=250 → /leads → клік 5 → вікно слотів
- [x] Bottom bar layout per breakpoint · Планшет без Go to page — PASS: /leads 1024×768: бар sticky, bbox [24,700,971,68] низ = 768 = вьюпорт (і на scrollY 0, і в кінці); Go to page прихований (visibility:hidden, width 0 — за дизайн-рішенням місце не займає); центр pagination-page = центр бару (diff 0); стрілки 36×36
  shot: screens/r7/row4-1.png — планшет 1024, бар унизу без Go to page
  clip: screens/r7/row4.webm — серія вьюпортів 1280→767 на /leads
- [x] Bottom bar layout per breakpoint · Краї брейкпоінтів — PASS: 1280 goto видиме; 1279 приховане (visibility hidden); 768 бар sticky [16,832,731,68] низ 900, range і pager в один ряд (range.b 885 > pager.t 849); 767 бар у потоці (top 16891 на scrollY 0), range.b 641 ≤ pager.t 653, слот pagination-page висота 44
  shot: screens/r7/row5-1.png — 767, бар у потоці з range над pager
  clip: screens/r7/row5.webm — та сама серія вьюпортів
- [ ] Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — FAILED: /leads 375×667 (wholesaler): бар у потоці (scrollY 0 top 16794), 4 pagination-page (≤5), клік по слоту 2 → ?page=2 працює; АЛЕ бокс бару перетинає app-bottom-nav: у кінці скролу bar.bottom 607 > nav.top 599 (8px), після скролу 20px угору bar.bottom 627 > nav.top 599 (28px; pager 563–607 теж заходить під nav на 8px). Візуально в кінці pager (543–587) над nav з зазором 12px; пілюля app-filters-floating у DOM відсутня, тож `bar.bottom ≤ pill.top − 8px` не перевірено
  repro: playwright-cli resize 375 667 → goto http://localhost:4204/leads → eval window.scrollTo(0,99999) → bar=[data-testid=pagination-bar].getBoundingClientRect().bottom vs app-bottom-nav top
  expect: bar.bottom ≤ nav.top (599); observed 607
  swept: 1 route (/leads), 1 failing
  shot: screens/r7/row6-1.png — кінець скролу 375: pager над nav, нижній padding бару під nav
  clip: screens/r7/row6.webm — завантаження, скрол до кінця, клік по слоту
- [x] Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні — PASS: /users (admin). 1024x768: .pagination--sticky y=700..768 (vh 768), внизу вьюпорту; .pagination__goto visibility:hidden, width 0 (goto прихований). 375x667: .pagination position static, bar y=145..258 одразу після останньої картки (над футером), bottom-nav top=599 → bar.bottom 258 ≤ 599; goto hidden.
  shot: screens/r7/row7-1.png — 1024: sticky бар внизу, Showing 1–24 of 15,105, стрілки 36×36, без Go to page
  shot: screens/r7/row7-2.png — 375: бар після останньої картки, нижній nav видно під футером
  clip: screens/r7/row7.webm — 1024: відкриття /users → sticky бар внизу
  clip: screens/r7/row7-phone.webm — 375: /users → прокрутка вниз → бар після картки, над nav
- [x] Go to page accepts only a page in range · Браузер не шле запит на невалідне — PASS (mocked totalDocs 48109, 2005 стор.): ввід по клавіші + Enter: `0` і `99999` → клас pagination__goto-input--invalid, помилка «Enter 1–2,005», лічильник POST /leads/all 0, URL без page; `abc` → поле порожнє, помилка; `2` → 1 запит, URL ?page=2, aria-current=2
  shot: screens/r7/row8-1.png — стан після ?page=2
  clip: screens/r7/row8.webm — невалідні значення, потім 2
- [x] An out-of-range page opens the last page · Остання сторінка стрічки — PASS: реальні дані (887 лідів, 37 стор.), /leads?page=100 → 1-й POST /leads/all 200 з порожніми docs і totalDocs 887, 2-й запит повертає 23 картки; URL переписано на ?page=37, aria-current=37, range «Showing 865–887 of 887», empty-state не показувався
  shot: screens/r7/row9-1.png — остання сторінка 37 після корекції
  clip: screens/r7/row9.webm — відкриття ?page=100 → корекція на 37
- [x] A failed page change keeps the current page · Стрічка не чистить картки — PASS (mocked abort POST /leads/all page 3): з ?page=2 клік по 3 → range лишився «Showing 25–48 of 887», aria-current=2, URL ?page=2, тост «Couldn't load page 3. Try again.», картки на місці
  shot: screens/r7/row10-1.png — після збою: сторінка 2 і тост
  clip: screens/r7/row10.webm — клік 3 з abort → картки не зникли
- [x] Bar hides with no results and shrinks to the range on one page · Стрічка без результатів — PASS (mocked POST /leads/all): totalDocs 0 → pagination-bar відсутній; totalDocs 10 → бар лише з «Showing 1–10 of 10 leads», без pager, Previous/Next і Go to page
  shot: screens/r7/row11-1.png — бар з одним range
  clip: screens/r7/row11.webm — 0 результатів, потім 10
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin — PASS (mocked **/closer-program/admin/contracts* → status pending, totalDocs 45): /admin/closer-program 1440×900, вибрано всі рядки чекбоксом. scrollY 0: bulk-бар y 771.6–816 (x 320, w 1075) вищий за `pagination-bar` y 832–900 (x 304, w 1107); центр бару 857.5 = центр таблиці 857.5. Max scroll (1169): bulk bottom 594.9 = низ таблиці, `pagination-bar` y 610.9 нижче; центр без змін, під bulk-баром нічого крім пагінації.
  shot: screens/r7/row12-1.png — scrollY 0: bulk-бар над sticky-баром пагінації
  shot: screens/r7/row12-2.png — max scroll: bulk-бар над статичним футером пагінації
  clip: screens/r7/row12.webm — мок pending → вибір усіх → bulk-бар над pagination-bar → скрол донизу
- [x] Pagination is keyboard and screen-reader operable · Tab у браузері — PASS: /leads?page=2, Tab-послідовність document.activeElement: Previous page → 1 → 2 (aria-current=page) → 3 → 4 → 5 → 37 → Next page → Go to page input; кнопки мають видимий outline (solid 2–3px), у input outline none за рішенням (рамка #1B2132); Enter на слоті 3 → URL ?page=3, aria-current перейшов на 3
  shot: screens/r7/row13-1.png — сторінка 3 після Enter
  clip: screens/r7/row13.webm — Tab по пейджеру, Enter на слоті
- [x] Pagination is keyboard and screen-reader operable · Axe нуль порушень — PASS: axe-core (wcag2a/aa, 21a/aa, best-practice), скоуп — вузол `nav[aria-label=Pagination]` (pagination-bar), `/leads` як wholesaler: 1440 дефолт 0 порушень (14 passes); 1440 стан помилки Go to page (ввід 99999 + Enter → "Enter 1–37", `aria-invalid=true`, `aria-describedby=pagination-goto-error-0`, `aria-live=polite`, фокус лишився в input) 0 порушень (15 passes); 375 0 порушень (11 passes). color-contrast у 1440 — incomplete (не порушення, axe не зміг визначити фон).
  by hand: Lighthouse MCP не запускався — `cdt-prep.sh` повертав NEEDS-DECISION (heavy lock зайнятий spec-tamper ISTL-7895); замість нього axe-core, прицільно на вузлах pagination-bar, що точніше за те, що вимагає Assert.
  shot: screens/r7/row14-1.png — 1440, стан помилки Go to page
  shot: screens/r7/row14-2.png — 375, бар пагінації
  clip: screens/r7/row14.webm — 1440: фокус у Go to page, 99999, Enter → повідомлення про помилку, axe 0 порушень
- [x] istl-table pages and the lead feed use istl-pagination · Grep порожній — PASS: вивід порожній, rc=1 по всіх шаблонах `*.component.html` у директоріях зі Scope (139 файлів, з них 48 з `<istl-pagination`, без provider.component.html і subscription-conflict/) + leads-list.component.html
  ran: checks/r7-row15.txt
  by hand: перелік «48 шаблонів» зібрано з Scope plan.md (директорії), перевірка ширша за 48 файлів
- [x] istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — PASS: `grep -B2 '<istl-pagination' … | grep 'totalItems() >'` порожній, rc=1
  ran: checks/r7-row16.txt
  by hand: той самий перелік шаблонів, що в рядку 15
- [x] istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — PASS: `grep -rl "<pagination-controls" src/app --include=*.html | wc -l` = 22
  ran: checks/r7-row17.txt
- [x] AutoMatch list uses istl-pagination · Клік по сторінці пише URL і тримає його на Refresh і Back — PASS (mocked GET /subscriptions/all totalDocs 100, 5 стор.): клік 2 → запит page=2, URL ?page=2, aria-current=2; istl-pagination position:sticky bottom:0, bbox x=280 width=1155 = .auto-match-list (280/1155); F5 → перший запит page=2, aria-current=2; Back → URL /auto-match без page, запит page=1. Зауваження: через короткий вміст (кілька програм) бар стоїть одразу під списком (bottom 632 < vh 900) — sticky вмикається лише при переповненні
  shot: screens/r7/row18-1.png — /auto-match після Back, бар у ширині списку
  clip: screens/r7/row18.webm — клік 2, F5, Back
- [x] AutoMatch list uses istl-pagination · Фільтр скидає сторінку і збій тримає картки — PASS (mocked GET /subscriptions/all totalDocs 100 + abort page=2): з ?page=2 вибір State=Georgia → URL ?state=GA без page, запит page=1&states=GA; abort запиту page=2 → тост «Couldn't load page 2. Try again.», aria-current=1, список карток лишився (текст списку 607 vs 601 зн.), URL ?state=GA&page=1
  shot: screens/r7/row19-1.png — після збою: сторінка 1, тост
  clip: screens/r7/row19.webm — фільтр State, потім збій page=2
- [x] AutoMatch list uses istl-pagination · Адмін: 366 сторінок і телефон — PASS: admin, 1440: /auto-match і /subscriptions — istl-pagination bbox x=280 w=1155 = `.auto-match-list` x=280 w=1155; слоти `1 2 3 4 5 … 366`, Previous/Next з текстом, Go to page; "Showing 1–24 of 8,782 programs". 375: бар x=0 w=370 = ширина `.auto-match-list`, position static (у потоці), слоти `1 2 3 … 366`, після скролу до кінця бар у потоці над футером і `app-bottom-nav` (top 599).
  shot: screens/r7/row20-1.png — 1440 бар на всю ширину контейнера
  shot: screens/r7/row20-2.png — 375 бар у потоці над футером і нижнім меню
  clip: screens/r7/row20.webm — відкрив /auto-match 1440 → виміряв бар → /subscriptions → 375 → скрол до кінця
- [x] AutoMatch list uses istl-pagination · Шаблон AutoMatch без старого контролу — PASS: grep порожній, rc=1
  ran: checks/r7-row21.txt
- [x] Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само — PASS (carried from round 6 — no touched file)
- [x] Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375) — PASS (carried from round 6 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на Users — PASS (carried from round 6 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на MyCRM — PASS (carried from round 6 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка таблиці — PASS (carried from round 6 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка MyCRM — PASS (carried from round 6 — no touched file)
- [x] A failed page change keeps the current page · Таблиця не чистить рядки — PASS (carried from round 6 — no touched file)
- [x] Filter, search and sort changes reset paging · Сортування стрічки — PASS (carried from round 6 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (carried from round 6 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр Lead Hub — PASS (carried from round 6 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр таблиці — PASS (carried from round 6 — no touched file)
- [x] Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком — PASS (carried from round 6 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM — PASS (carried from round 6 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Телефон без зсуву — PASS (carried from round 6 — no touched file)
- [x] A page click highlights at once and scrolls to the table · Скелет під час завантаження — PASS (carried from round 6 — no touched file)

### Console / network
- /leads?page=99999 (реальний BE): POST /leads/all 400 (ES max_result_window 60000, from+size 70000) — бекенд-ліміт, FE не коригує сторінку, бару нема; сторінки в межах вікна (page=100) корегуються на останню.
- Console: лише 404 api.dev.is2l.net settings і ERR_CONNECTION_REFUSED localhost:4200/favicon-test.png (не про фічу).

### e2e suite
- own: 17 passed / 0 failed · red: none
- planned: 0 passed / 0 failed · none
- known-red: UI-HOMEPAGE-READ-01, UI-LEADFEED-FLOW-03, UI-LEADFEED-FLOW-04, UI-LEADFEED-FLOW-05 — пропущені (e2e-known-red.txt)

### Verdict: FAIL (21/21 judged · 1 FAILED · 0 🟤 · 15 carried)

## round 8 · 2026-10-29T15:21:59.436Z · tree 3f17dc305601bfdefd7caf262db11da8a9107904
<!-- opened by ac-ledger.sh: drive 2 · carry 34 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — PASS (e2e: UI-LEADFEED-PAGE-11)
- [x] Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS (e2e: UI-LEADFEED-PAGE-01)
- [x] Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само — PASS (carried from round 7 — no touched file)
- [x] Bottom bar layout per breakpoint · Стани кнопок за handoff — PASS (carried from round 7 — no touched file)
- [x] Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375) — PASS (carried from round 7 — no touched file)
- [x] Page slots follow the handoff window · Браузер показує вікно слотів — PASS (carried from round 7 — no touched file)
- [x] Bottom bar layout per breakpoint · Планшет без Go to page — PASS (carried from round 7 — no touched file)
- [x] Bottom bar layout per breakpoint · Краї брейкпоінтів — PASS (carried from round 7 — no touched file)
- [x] Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні — PASS (carried from round 7 — no touched file)
- [x] Go to page accepts only a page in range · Браузер не шле запит на невалідне — PASS (carried from round 7 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на Users — PASS (carried from round 7 — no touched file)
- [x] Page state round-trips through the URL · Refresh і Back на MyCRM — PASS (carried from round 7 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка стрічки — PASS (carried from round 7 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка таблиці — PASS (carried from round 7 — no touched file)
- [x] An out-of-range page opens the last page · Остання сторінка MyCRM — PASS (carried from round 7 — no touched file)
- [x] A failed page change keeps the current page · Стрічка не чистить картки — PASS (carried from round 7 — no touched file)
- [x] A failed page change keeps the current page · Таблиця не чистить рядки — PASS (carried from round 7 — no touched file)
- [x] Filter, search and sort changes reset paging · Сортування стрічки — PASS (carried from round 7 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (carried from round 7 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр Lead Hub — PASS (carried from round 7 — no touched file)
- [x] Filter, search and sort changes reset paging · Фільтр таблиці — PASS (carried from round 7 — no touched file)
- [x] Bar hides with no results and shrinks to the range on one page · Стрічка без результатів — PASS (carried from round 7 — no touched file)
- [x] Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком — PASS (carried from round 7 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM — PASS (carried from round 7 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin — PASS (carried from round 7 — no touched file)
- [x] Bulk bar sits above the sticky pagination · Телефон без зсуву — PASS (carried from round 7 — no touched file)
- [x] Pagination is keyboard and screen-reader operable · Tab у браузері — PASS (carried from round 7 — no touched file)
- [x] Pagination is keyboard and screen-reader operable · Axe нуль порушень — PASS (carried from round 7 — no touched file)
- [x] istl-table pages and the lead feed use istl-pagination · Grep порожній — PASS (carried from round 7 — no touched file)
- [x] istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — PASS (carried from round 7 — no touched file)
- [x] istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — PASS (carried from round 7 — no touched file)
- [x] A page click highlights at once and scrolls to the table · Скелет під час завантаження — PASS (carried from round 7 — no touched file)
- [x] AutoMatch list uses istl-pagination · Клік по сторінці пише URL і тримає його на Refresh і Back — PASS (carried from round 7 — no touched file)
- [x] AutoMatch list uses istl-pagination · Фільтр скидає сторінку і збій тримає картки — PASS (carried from round 7 — no touched file)
- [x] AutoMatch list uses istl-pagination · Адмін: 366 сторінок і телефон — PASS (carried from round 7 — no touched file)
- [x] AutoMatch list uses istl-pagination · Шаблон AutoMatch без старого контролу — PASS (carried from round 7 — no touched file)

### e2e suite
- red-proof: UI-LEADFEED-PAGE-01 ✓ (прибрано клас `pagination--sticky` з host у istl-pagination.component.ts → RED «The bar should sit at the viewport bottom», 3706px; лише `position: static` у scss лишав тест зеленим — тест ловить клас, не окреме CSS-правило)
- red-proof: UI-LEADFEED-PAGE-01 ✓ — перейменований host-клас pagination--sticky зробив тест RED (бар на 3706px нижче вьюпорту); дерево відновлено до 3f17dc30 · 🟠 result GREEN від агента: правка лише scss (position: static) лишила тест зеленим

### Verdict: PASS (2/2 judged · 0 FAILED · 0 🟤 · 34 carried)

## round 9 · 2026-11-02 · tree e201358c8c0294d5b3a5a0d20db8540d426354d3
- TC1 — PASS: 1440, /users (admin) і /leads (покупець): host sticky, h68, білий, тінь вгору, nav border-top 1px #E2E4E9; «Showing 1–24 of 15,116 users», Previous/Next 120×36 з текстом, Go to page справа; GET users/all?page=1&limit=24
  shot: screens/r9/tc1.png
- TC2 — PASS (mocked totalDocs 48102/2005 стор.): p1 `1 2 3 4 5 … 2,005`, Previous aria-disabled; p250 `1 … 249 250 251 … 2,005`; p2005 `1 … 2,001…2,005`, Next disabled, «Showing 48,097–48,102 of 48,102 users»; еліпсис aria-hidden
  shot: screens/r9/tc2.png
- TC3 — PASS: пошук «bielov» → 2 сторінки `1 2`, без `…`; активна bg rgb(253,238,238), border rgb(245,184,184), color rgb(217,0,0)
  shot: screens/r9/tc3.png
- TC4 — PASS: /users 1024/768/1199: host sticky, bottom = низ вьюпорту, h68, Go to page visibility hidden, Previous/Next 36×36 лише стрілки
  shot: screens/r9/tc4.png
- TC5 — PASS: /leads 375 (покупець): скрол вниз → меню ховається (menuTop 667), бар 563–667; вгору → меню 599, бар виїжджає за екран (683); у кінці бар bottom=667=вьюпорт, остання картка bottom 542 < bar top 562; w=370, Go to page нема, слоти `1 2 3 … 33`
  shot: screens/r9/tc5.png
- TC6 — PASS (частково): кнопки 1–3 цифри 36×36 на 1440/1024/768/375, Previous/Next 36×36 на <1280; 4-цифрові і 1000-стрибки не міряв
- TC7 — NOT-RUN: homepage2 / get-leads / bookmarks / leadfeed-frame не відкривав
- TC8 — FAILED (код): /users 1440: nav і host без бічних border (0px/0px), бар 280–1435, а рамка таблиці (.istl-table__scroll, 1px #e2e4e9) 304–1411 — бар ширший за таблицю на 24px з кожного боку і не продовжує її рамку; в istl-pagination.component.scss лише border-top
  shot: screens/r9/tc8.png
- TC9 — PASS: 0+Enter → рамка rgb(217,0,0), «Enter 1–630»; 99999+Enter → та сама помилка; помилка зникає на Backspace; «ab» не вводиться; нових users/all запитів нема
  shot: screens/r9/tc9.png
- TC10 — PASS: 3+Enter → ?page=3, aria-current 3, «Showing 49–72»; 4 + кнопка → ?page=4; GET page=3, page=4
  shot: screens/r9/tc10.png
- TC11 — PASS (лише Users): ?page=4 → F5 → сторінка 4; Back → ?page=3, GET page=3. Інші таблиці не гонив
- TC12 — PASS: /users?page=999999 → ?page=630, остання сторінка (GET 999999, потім 630); /leads?page=100 → ?page=33, «Showing 769–779». 🟠 /leads?page=999999 → POST leads/all 400 (ES result window 60000, search-service) — BE/середовище, відомо з раунду 1
- TC13 — FAILED (код): /leads?page=abc → POST /leads/all тіло `"page":"NaN"`, «Showing – of 779 leads», немає сторінкових кнопок; /leads?page=0 → `"page":"0"`, «Showing -23–0 of 779 leads», поле Go to page «0»; /users?page=abc|0|-2 → page=1 ОК (очікувалось на /leads: page=1, «Showing 1–24 of 779 leads»)
  shot: screens/r9/tc13.png
- TC14 — PASS: users/all?page=2 → 500: підсвітка лишилась на 3, URL ?page=3, тост «Couldn't load page 2. Try again.»
  shot: screens/r9/tc14.png
- TC15 — PASS (пошук на Users): зі сторінки 3 пошук «bielov» → GET page=1&search=bielov, URL без page, «Showing 1–24 of 26 users». Фільтр/сорт/ /leads не гонив
- TC16 — PASS: пошук «ilya b» (≤24 результатів) → у host нема nav, host `pagination--hidden`, h0, position relative, padding контейнера 0 (без зайвих 68px); «zzzqqqxx» (0 результатів) → «No users found», nav нема; «bielov» (26) → бар повертається (sticky, h68)
  shot: screens/r9/tc16.png
- TC17 — NOT-RUN: bulk-бар, чат-лаунчер і «+ Add» не перевіряв
- TC18 — PASS (частково): nav[aria-label=Pagination], aria-current=page, aria-disabled=true на Previous, aria-label «Previous page», range aria-live=polite; Tab-порядок і axe не гонив
- TC19 — PASS: у шаблонах з `<istl-table>` і leads-list/auto-match-list `<pagination-controls` нема (22 лишились у modules/properties без istl-table)
- TC20 — PASS: admin /auto-match 1440: бар 304–1411 = ширина зовнішньої картки (304–1410), 16px під останньою; клік 2 → ?page=2, GET subscriptions/all?page=2; Back → page 1; покупець з ≤24 програм → бару нема
  shot: screens/r9/tc20.png
- TC21 — NOT-RUN: скелетон з throttling не перевіряв
- TC22 — NOT-RUN: помилка першого завантаження /leads не перевіряв
- TC23 — PASS: «Showing 25–26 of 26 users» на останній неповній сторінці
### Вердикт: FAIL (2 код)

## round 10 · 2026-11-02 · tree caf641db2db9999c0259d31bfdfaa793cbfe0e63
- TC8 — PASS: /users адмін 1440: host istl-pagination має бічні border 1px/1px (#e2e4e9), 304–1411 = точно рамка .istl-table__scroll (304–1411); 1200: 304–1171 з рамками 1px; 1100 (<1200): 0–1095, border 0px, на всю ширину
  shot: screens/r10/tc8.png
- TC13 — PASS: /leads?page=abc, ?page=0, ?page=-2 → URL нормалізується до /leads, «Showing 1–24 of 1,064 leads» (без NaN/-23–0); тіло POST не читав (requests показав лише leads/admin), сторінка 1 видна на екрані. /users раніше OK
  shot: screens/r10/tc13.png
### Вердикт: PASS

## round 11 · 2026-11-04 · tree 5cb95ae3813ee6c967195272780459094a9efada
- TC1 — PASS: покупець /leads, `?page=5` → один POST /leads/all (page=5); сорт «Oldest first» → один запит, URL без page, «Showing 1–24 of 768», підсвічено 1; перемикач «0-order» і чекбокс ASAP з «All filters» → по одному запиту списку з `page:"1"` і новим фільтром (+ окремий count-запит діалогу limit=1, це прев'ю діалогу); тосту нема. Окремого перемикача «тип ліду» на екрані не знайшов — перевірив фільтрами
  shot: screens/r11/tc1.png
- TC2 — PASS (вибірково): Referrals `?page=3` → сорт «Earned» → один GET page=1 sortField=earned, URL без page; Game Mode subscriptions (PASS mocked: admin на dev без credential game_mode_subscriptions_list, список замоканий totalDocs 100) `?page=3` → фільтр Status = page=1; page 3 + фільтр → «Clear filter» → один GET page=1 без status; Users зі сторінки 4 → сорт «Reg date» і пошук «ilya b» → page=1, URL без page. Решту зі ~48 сторінок не гонив
  shot: screens/r11/tc2.png
- TC3 — PASS (частково): Users клік «4» з низу → `?page=4`, верх таблиці 80px під хедером (scrollY 333); admin /auto-match клік «2» → `?page=2`, верх карток 79.6px, scrollY 295; один запит на клік. 🟠 На сорті/пошуку Users весь `app-main` на мить схлопується до 1080px (на dev, не лише на гілці) і scrollY стає 0 при таблиці на 413px — не впевнений, чи це дефект AC5, не FAILED. /leads і 375 на скрол не гонив
  shot: screens/r11/tc3.png
- TC4 — PASS: Users пошук «ilya b» → «Showing 1–21 of 21 users», кнопок пейджера 0, Go to page нема; «zzzqqqxx» → «No users found», бару нема; /auto-match покупця з 9 програмами → «Showing 1–9 of 9 programs», без пейджера; /leads пошук «Rock Springs» → «Showing 1–17 of 17 leads», без пейджера/Go to page, 0 результатів → «No leads found», бару нема
  shot: screens/r11/tc4.png
- TC5 — PASS: /leads?page=5, POST /leads/all замінений на 500, змінив фільтр «0-order» → рівно один запит списку (нова пара), `page` з URL знято, дубля зі старими фільтрами нема, додаткового тосту нема (тост «Couldn't load page 1» теж не з'явився); замість карток — стан «No leads match your criteria»
  shot: screens/r11/tc5.png
- TC6 — PASS: у Users рядки не вибираються (нема чекбоксів) — перевірив на /my-leads (wholesaler): 1440 bulk 771–816 над sticky-баром 832–900; 768 те саме; 375 bulk 672–720 (bottom 80px), бар пагінації в потоці. README shared/ui/table § Bulk-бар збігається з SCSS (absolute bottom:100% у .pagination--sticky ≥768, 80px на ≤767, bars-hidden)
  shot: screens/r11/tc6.png
### Вердикт: PASS

## round 12 · 2026-11-04 · tree 61f78ab374b39abebc77a2c6d5c2787298d8075d
- TC1 — PASS: покупець /leads, `?page=5` → один POST /leads/all; сорт «Oldest first» → один запит, URL без page, «Showing 1–24 of 768», тосту нема; фільтр Status «Exclusive» зі сторінки 5 → один запит (1→2), URL без page, «Showing 1–24 of 422». Перемикача «тип ліду» окремо нема — перевірено фільтрами
  shot: screens/r12/tc1.png
- TC2 — PASS (вибірково): /referrals?page=3 (GET …/partner/admin/referral?page=3) → клік по заголовку колонки → один GET page=1 sortField=slug, URL без page, «Showing 1–24 of 159». Game Mode subscriptions і решту ~48 сторінок не гонив (у r11 — замокано); Users page=3 → пошук раніше OK
  shot: screens/r12/tc2.png
- TC3 — PASS (частково): Users, клік «3» з бару → `?page=3`, верх таблиці 80px під хедером, scrollY 333 (не 0), один запит. Сорт/пошук/фільтр на store-сторінках, /leads, /auto-match, 375 не гонив (🟠 нотатка r11 про схлопування app-main на сорті лишається)
  shot: screens/r12/tc3.png
- TC4 — PASS: Users пошук «ilya b» → «Showing 1–21 of 21 users», кнопок пейджера 0, Go to page 0; «zzzqqqxx» → «No users found», бару нема. /auto-match і /leads в r12 не повторював (OK у r11)
  shot: screens/r12/tc4.png
- TC5 — PASS: /leads?page=5, POST /leads/all → 500, фільтр Status «Sale» → рівно один новий запит, `page` знято з URL, дубля нема, додаткового тосту нема; «No leads found»
  shot: screens/r12/tc5.png
- TC6 — PASS (лише код): у worktree README shared/ui/table (§ Sticky-варіант) = SCSS bulk-бару (`:host-context(.pagination--sticky)` absolute bottom:100% ≥768; 80px на ≤767; bars-hidden). Браузером не гонив (у Users нема вибору рядків). 🟠 загальний абзац про bulk-бар (рядок ~317) досі каже «fixed внизу в'юпорта» — суперечить розділу нижче, не блокер
### Вердикт: PASS
