# ISTL-7918 · План ручної перевірки

Тікет: Нова пагінація для istl-table сторінок і стрічки лідів
Сервер: http://localhost:4204 · джерело: verify.md, раунд 8 (2026-10-29 15:21) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 Bottom bar layout per breakpoint · Users Lead Hub і MyCRM sticky так само
- Роль: wholesaler
- Сторінки: http://localhost:4204/users · http://localhost:4204/lead-hub · http://localhost:4204/my-leads
- Що перевірено (перевірено в раунді 5): 1440, прокручено до кінця. /users: istl-pagination sticky bottom:0, бар y639–707 (прилип до низу контент-області, під ним футер), range x304 < pager x556 < goto x1222; /lead-hub: бар x304 w1107 y635–703, range x328 < page x720 < goto-input x1279, host position sticky; /my-leads (wholesaler): бар y635–703, range x328 < page x800 < goto x1279, sticky.

### 2. 🟢 Bottom bar layout per breakpoint · Стани кнопок за handoff
- Роль: не названа у verify
- Сторінки: http://localhost:4204/leads
- Що перевірено (перевірено в раунді 7): /leads 1440 (886 leads, 24 на сторінку). Поточна: bg #FDEEEE, border #F5B8B8, колір #D90000, fw 600, 36×36 r8, Poppins. Hover сторінки 3: bg rgb(245,247,250)=#F5F7FA. Після кліку мишею outline none, :focus-visible=false; з клавіатури (Tab) outline solid 2px #1D5FD1 offset 2px, :focus-visible=true. Previous на сторінці 1 aria-disabled/disabled, opacity 0.4, cursor default, hover не змінює. Тултипи…

### 3. 🟢 Bottom bar layout per breakpoint · Вбудована стрічка без sticky (375)
- Роль: гість, wholesaler
- Сторінки: http://localhost:4204/homepage · http://localhost:4204/leads
- Що перевірено (перевірено в раунді 4): гість /homepage 375×667, прокручено до кінця; `istl-pagination` position relative, бар static, bbox top 468 > bottom останньої картки 448 (бар у потоці після карток), ширина 370 = на всю ширину; `app-bottom-nav` для гостя не рендериться (null), тож умову «над nav» для гостя перевірити нічим; на /leads wholesaler 375 бар [495–608] проти nav top 599 — перетин 9px на межі, не мій рядок (це UI-LEADFE…

### 4. 🟢 Bottom bar layout per breakpoint · Планшет без Go to page
- Роль: не названа у verify
- Сторінки: http://localhost:4204/leads
- Що перевірено (перевірено в раунді 7): /leads 1024×768: бар sticky, bbox [24,700,971,68] низ = 768 = вьюпорт (і на scrollY 0, і в кінці); Go to page прихований (visibility:hidden, width 0 — за дизайн-рішенням місце не займає); центр pagination-page = центр бару (diff 0); стрілки 36×36

### 5. 🟢 Bottom bar layout per breakpoint · Таблиця на планшеті й телефоні
- Роль: admin
- Сторінки: http://localhost:4204/users
- Що перевірено (перевірено в раунді 7): /users (admin). 1024x768: .pagination--sticky y=700..768 (vh 768), внизу вьюпорту; .pagination__goto visibility:hidden, width 0 (goto прихований). 375x667: .pagination position static, bar y=145..258 одразу після останньої картки (над футером), bottom-nav top=599 → bar.bottom 258 ≤ 599; goto hidden.

### 6. 🟢 Go to page accepts only a page in range · Браузер не шле запит на невалідне
- Роль: не названа у verify
- Сторінки: http://localhost:4204/leads/all
- Що перевірено (перевірено в раунді 7): ввід по клавіші + Enter: `0` і `99999` → клас pagination__goto-input--invalid, помилка «Enter 1–2,005», лічильник POST /leads/all 0, URL без page; `abc` → поле порожнє, помилка; `2` → 1 запит, URL ?page=2, aria-current=2

### 7. 🟢 Page state round-trips through the URL · Refresh і Back на Users
- Роль: admin
- Сторінки: http://localhost:4204/users · http://localhost:4204/users/all
- Що перевірено (перевірено в раунді 4): `/users?page=3` (admin), F5 → один `GET /users/all?page=3&limit=24`, підсвічено 3; клік 4 → `?page=4`, Back → `?page=3`, підсвічено 3 (`aria-current=page`).

### 8. 🟢 An out-of-range page opens the last page · Остання сторінка стрічки
- Роль: не названа у verify
- Сторінки: http://localhost:4204/leads · http://localhost:4204/leads/all
- Що перевірено (перевірено в раунді 7): реальні дані (887 лідів, 37 стор.), /leads?page=100 → 1-й POST /leads/all 200 з порожніми docs і totalDocs 887, 2-й запит повертає 23 картки; URL переписано на ?page=37, aria-current=37, range «Showing 865–887 of 887», empty-state не показувався

### 9. 🟢 An out-of-range page opens the last page · Остання сторінка таблиці
- Роль: admin
- Сторінки: http://localhost:4204/users
- Що перевірено (перевірено в раунді 4): admin, `/users?page=999999` → URL замінено на `?page=630`, 6 рядків, діапазон 15,097–15,102 of 15,102, підсвічено 630 (aria-current)

### 10. 🟢 An out-of-range page opens the last page · Остання сторінка MyCRM
- Роль: wholesaler
- Сторінки: http://localhost:4204/my-leads
- Що перевірено (перевірено в раунді 5): відкрито /my-leads?page=999999 (wholesaler); URL замінено на ?page=3, бар "Showing 49–61 of 61 orders", слоти 1 2 3, 13 рядків останньої сторінки

### 11. 🟢 A failed page change keeps the current page · Стрічка не чистить картки
- Роль: не названа у verify
- Сторінки: http://localhost:4204/leads/all
- Що перевірено (перевірено в раунді 7): з ?page=2 клік по 3 → range лишився «Showing 25–48 of 887», aria-current=2, URL ?page=2, тост «Couldn't load page 3. Try again.», картки на місці

### 12. 🟢 A failed page change keeps the current page · Таблиця не чистить рядки
- Роль: admin
- Сторінки: http://localhost:4204/users
- Що перевірено (перевірено в раунді 4): /users?page=2 (admin), запит `api/users/all?page=3` перервано (route abort через run-code); клік Next page → рядки лишились ті самі (Vincenzo Crist, Dane Wisozk…), підсвічено 2, тост «Couldn't load page 3. Try again.», URL `?page=2`.

### 13. 🟢 Filter, search and sort changes reset paging · Фільтр Lead Hub
- Роль: не названа у verify
- Сторінки: http://localhost:4204/lead-hub
- Що перевірено (перевірено в раунді 4): з `/lead-hub?state=GA&page=2` обрано hubtype `auto_published`; URL став `?state=GA&hub_type_include=auto_published` — `page` зник, `state=GA` збережено

### 14. 🟢 Filter, search and sort changes reset paging · Фільтр таблиці
- Роль: admin
- Сторінки: http://localhost:4204/users
- Що перевірено (перевірено в раунді 4): `/users?page=3` → селект Roles=Admin → URL `""` (без `page`); знову `?page=3` → пошук "ilya" → URL `""`, кнопка `1` має `aria-current=page` і клас `pagination__page--current`

### 15. 🟢 Bar hides with no results and shrinks to the range on one page · Стрічка без результатів
- Роль: не названа у verify
- Сторінки: http://localhost:4204/leads/all
- Що перевірено (перевірено в раунді 7): totalDocs 0 → pagination-bar відсутній; totalDocs 10 → бар лише з «Showing 1–10 of 10 leads», без pager, Previous/Next і Go to page

### 16. 🟢 Bar hides with no results and shrinks to the range on one page · Таблиця з одним рядком
- Роль: admin
- Сторінки: http://localhost:4204/users
- Що перевірено (перевірено в раунді 4): у /users (admin) пошук за email ilya-admin@ispeedtolead.com → 1 рядок; `pagination-range` = «Showing 1–1 of 1 users», елементів `pagination-page*` 0 (пейджера немає).

### 17. 🟢 Bulk bar sits above the sticky pagination · Вибрані рядки на MyCRM
- Роль: wholesaler
- Сторінки: http://localhost:4204/my-leads
- Що перевірено (перевірено в раунді 5): /my-leads 1440 wholesaler, вибрано рядок; scrollY 0: bulk bottom 816 < pagination-bar top 832; на макс. скролі bulk 574.7–619.1 < pagination 635.1–703.1; elementFromPoint у центрі обох потрапляє в сам елемент (клікабельні)

### 18. 🟢 Bulk bar sits above the sticky pagination · Вибрані рядки на Closer Program admin
- Роль: admin
- Сторінки: http://localhost:4204/admin/closer-program
- Що перевірено (перевірено в раунді 7): /admin/closer-program 1440×900, вибрано всі рядки чекбоксом. scrollY 0: bulk-бар y 771.6–816 (x 320, w 1075) вищий за `pagination-bar` y 832–900 (x 304, w 1107); центр бару 857.5 = центр таблиці 857.5. Max scroll (1169): bulk bottom 594.9 = низ таблиці, `pagination-bar` y 610.9 нижче; центр без змін, під bulk-баром нічого крім пагінації.

### 19. 🟢 Bulk bar sits above the sticky pagination · Телефон без зсуву
- Роль: не названа у verify
- Сторінки: http://localhost:4204/my-leads
- Що перевірено (перевірено в раунді 5): /my-leads 375, вибрано рядок; computed position fixed, bottom 80px; bbox bulk 539–587 вище app-bottom-nav (top 599)

### 20. 🟢 Pagination is keyboard and screen-reader operable · Tab у браузері
- Роль: не названа у verify
- Сторінки: http://localhost:4204/leads
- Що перевірено (перевірено в раунді 7): /leads?page=2, Tab-послідовність document.activeElement: Previous page → 1 → 2 (aria-current=page) → 3 → 4 → 5 → 37 → Next page → Go to page input; кнопки мають видимий outline (solid 2–3px), у input outline none за рішенням (рамка #1B2132); Enter на слоті 3 → URL ?page=3, aria-current перейшов на 3

### 21. 🟢 Pagination is keyboard and screen-reader operable · Axe нуль порушень
- Роль: wholesaler
- Сторінки: http://localhost:4204/leads
- Що перевірено (перевірено в раунді 7): axe-core (wcag2a/aa, 21a/aa, best-practice), скоуп — вузол `nav[aria-label=Pagination]` (pagination-bar), `/leads` як wholesaler: 1440 дефолт 0 порушень (14 passes); 1440 стан помилки Go to page (ввід 99999 + Enter → "Enter 1–37", `aria-invalid=true`, `aria-describedby=pagination-goto-error-0`, `aria-live=polite`, фокус лишився в input) 0 порушень (15 passes); 375 0 порушень (11 passes). color-co…

### 22. 🟢 A page click highlights at once and scrolls to the table · Скелет під час завантаження
- Роль: admin
- Сторінки: http://localhost:4204/users
- Що перевірено (перевірено в раунді 5): /users (admin), відповідь `/api/users/all?page=2` затримано на 5с (page.route); через 0.8с після кліку на 2: aria-current=2, діапазон "Showing 25–48", 60 skeleton-елементів, 5 рядків-заглушок; після відповіді skeleton=0, 24 рядки, URL ?page=2

### 23. 🟢 AutoMatch list uses istl-pagination · Клік по сторінці пише URL і тримає його на Refresh і Back
- Роль: не названа у verify
- Сторінки: http://localhost:4204/subscriptions/all · http://localhost:4204/auto-match
- Що перевірено (перевірено в раунді 7): клік 2 → запит page=2, URL ?page=2, aria-current=2; istl-pagination position:sticky bottom:0, bbox x=280 width=1155 = .auto-match-list (280/1155); F5 → перший запит page=2, aria-current=2; Back → URL /auto-match без page, запит page=1. Зауваження: через короткий вміст (кілька програм) бар стоїть одразу під списком (bottom 632 < vh 900) — sticky вмикається лише при переповненні

### 24. 🟢 AutoMatch list uses istl-pagination · Фільтр скидає сторінку і збій тримає картки
- Роль: не названа у verify
- Сторінки: http://localhost:4204/subscriptions/all
- Що перевірено (перевірено в раунді 7): з ?page=2 вибір State=Georgia → URL ?state=GA без page, запит page=1&states=GA; abort запиту page=2 → тост «Couldn't load page 2. Try again.», aria-current=1, список карток лишився (текст списку 607 vs 601 зн.), URL ?state=GA&page=1

### 25. 🟢 AutoMatch list uses istl-pagination · Адмін: 366 сторінок і телефон
- Роль: admin
- Сторінки: http://localhost:4204/auto-match · http://localhost:4204/subscriptions
- Що перевірено (перевірено в раунді 7): admin, 1440: /auto-match і /subscriptions — istl-pagination bbox x=280 w=1155 = `.auto-match-list` x=280 w=1155; слоти `1 2 3 4 5 … 366`, Previous/Next з текстом, Go to page; "Showing 1–24 of 8,782 programs". 375: бар x=0 w=370 = ширина `.auto-match-list`, position static (у потоці), слоти `1 2 3 … 366`, після скролу до кінця бар у потоці над футером і `app-bottom-nav` (top 599).

## Без сторінки (код, скрипти, збірка)

- 🟢 Bottom bar layout per breakpoint · Телефон у потоці над нижнім меню і пілюлею — PASS (e2e: UI-LEADFEED-PAGE-11)
- 🟢 Bottom bar layout per breakpoint · Десктоп три групи sticky — PASS (e2e: UI-LEADFEED-PAGE-01)
- 🟢 Page slots follow the handoff window · Браузер показує вікно слотів — мок totalDocs 48109; ?page=250 → `1 … 249 250 251 … 2,005` (Showing 5,977–6,000); клік по 5 → `1 … 4 5 6 … 2,005`, URL ?page=5 (перевірено в раунді 7)
- 🟢 Bottom bar layout per breakpoint · Краї брейкпоінтів — 1280 goto видиме; 1279 приховане (visibility hidden); 768 бар sticky [16,832,731,68] низ 900, range і pager в один ряд (range.b 885 > pager.t 849); 767 бар у потоці (top 16891 на scrollY 0), range.b 641 ≤ pager.t 653, с… (перевірено в раунді 7)
- 🟢 Page state round-trips through the URL · Refresh і Back на MyCRM — PASS (mocked totalDocs 240 / totalPages 10 на `orders/all?page=N&limit=24`; реально лише 61 лід = 3 сторінки) (перевірено в раунді 5)
- 🟢 Filter, search and sort changes reset paging · Сортування стрічки — PASS (e2e: UI-LEADFEED-PAGE-07) (перевірено в раунді 4)
- 🟢 Filter, search and sort changes reset paging · Фільтр lead type і пошук стрічки — PASS (e2e: UI-LEADFEED-PAGE-12) (перевірено в раунді 4)
- 🟢 istl-table pages and the lead feed use istl-pagination · Grep порожній — вивід порожній, rc=1 по всіх шаблонах `*.component.html` у директоріях зі Scope (139 файлів, з них 48 з `<istl-pagination`, без provider.component.html і subscription-conflict/) + leads-list.component.html (перевірено в раунді 7)
- 🟢 istl-table pages and the lead feed use istl-pagination · Зовнішній guard прибрано — `grep -B2 '<istl-pagination' … | grep 'totalItems() >'` порожній, rc=1 (перевірено в раунді 7)
- 🟢 istl-table pages and the lead feed use istl-pagination · Старі шаблони не зачеплені — `grep -rl "<pagination-controls" src/app --include=*.html | wc -l` = 22 (перевірено в раунді 7)
- 🟢 AutoMatch list uses istl-pagination · Шаблон AutoMatch без старого контролу — grep порожній, rc=1 (перевірено в раунді 7)
