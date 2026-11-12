---
key: ISTL-7930
retro: 1
returns: R1, R2
round: r1
date: 2026-11-09T12:30:00+02:00
verdict: ours
---
# ISTL-7930 · ретро 1 — старе посилання з `?lead_status=` показує в панелі фільтр, якого таблиця не застосовує

## Що повернули
- R1 · dm · Ilya Bielov · 2026-11-06 10:00 — мобільна кнопка «Lead type» з активним фільтром: очікувались білі текст та іконка на синьому, а вони темно-сірі. **Уже закрито раундом r3**: r3 почався о 10:05 саме з цього повернення (`r3/qa-cases.md` — «Джерела: повернення QA … скріншот screens/qa-return-lead-type-button.png»), фікс a02fe387a (`--bg-white-0` → `--color-white`), `r3/verify.md` TC1 — «PASS: /my-leads, 360px, Exclusive → … color rgb(255,255,255)», PR #992 змержено в dev 10:29 (377dd1b873ed). Повернення датоване до мержу r3 → це відповідь r3, не відкрита втеча; позначити як answered by r3.
- R2 · jira · Danylo Lozenko (QA) · 2026-11-09 09:52 — відкрити `/my-leads?page=1&lead_status=sale`: очікувалось (за FE-Impact) «параметр ігнорується без слідів»; насправді чип «Selected (1): Sale», бейдж 1 на All filters, а таблиця без фільтра — 17 750 замовлень, Exclusive Lead і Sale Lead вперемішку (скрін під адміном). DM того ж дня «не могу найти лид тайп на деве» — на скріні воронка в заголовку Lead type є; окремого дефекту з цього не виходить, рахую як частину R2.

## Чиє це
Наше. На `origin/main` ключ `lead_status: null` був в ініціалізаторі `filters` сторінки, тож `hydrateFromQueryParams` брав `?lead_status=sale` з URL і в запит, і панель `<app-search-filters entity="orders">` показувала той самий чип — таблиця й панель збігались. Коміт b268e7487 (r1, PR #987) прибрав ключ із `filters` (`git diff origin/main...HEAD -- my-leads.component.ts`: `-    lead_status: null,`), а другий читач URL лишився: `ORDERS_CONFIG` (`modules/search-filters/constants/search-filters-schema.constant.ts:230-326`) не має `urlKeys`, тож `hydrateUrlFilters` (`search-filters.utils.ts:828-855`) працює за denylist і бере кожен параметр, якого нема в `ignoredQueryParams: ['is_archived', 'hide_refunded', 'open_order', 'open_chat']` — `lead_status` туди не входить. Панель гідрує `lead_status=sale` → чип і бейдж; `toOrderFilters` цей ключ не мапить → у запиті його нема. Відтворюється на dev HEAD 642a09ef1 (той самий конфіг, r3 в dev).

## Втеча 1 · plan · прибрали ключ з одного читача URL, другий — панель фільтрів — не знайшли
- де мали зловити: план r1 — планер сам виніс «пастку контракту» про гідрацію `lead_status` з URL, але читачем назвав лише `hydrateFromQueryParams` сторінки; у тому ж шаблоні рядком вище таблиці стоїть `<app-search-filters entity="orders" [skipUrlSync]="true">` (`my-leads.component.html:13`), який читає `route.queryParams` (`search-filters.component.ts:189,434`).
- доказ: `r1/plan.md` — «Пастка контракту: ключ `lead_status: null` уже є в ініціалізаторі `filters` … → `hydrateFromQueryParams` (`:855-871`) читає його з URL … Тому ключ з ініціалізатора прибираємо»; `r1/plan.md` § Розуміння — «Чого не робимо: не чіпаємо панель Search filters і URL»; рядок контракту «URL / column preferences | `lead_status` НЕ потрапляє ні в `queryParams`…» з доказом лише `my-leads.component.ts:596-611,1445-1448`. QA-кейсу на старе посилання з `?lead_status=` нема (`r1/qa-cases.md` TC11 — лише F5 з фільтром, коли в URL ключа ніколи не було).
- чому пропустили: читача URL-ключа шукали за назвою ключа. Панель search-filters для orders читає URL узагальнено (усе, чого нема в denylist), тож grep `lead_status` її не показує. Далі хибне твердження пішло ланцюгом без `file:line`: рев'ю r1 — «`toOrderFilters` і панель search-filters для orders `lead_status` не керують, тож конфлікту немає» (`r1/review.md:27`) і «старі закладки … мовчки ігнорується» (`:16`); FE-Impact r1/r3 — «Old bookmarks with `?lead_status=` in the URL are now ignored». QA перевірив саме цю обіцянку. Кейси пише агент, сліпий до плану, — про старий ключ він знати не міг.
- тип: gap — правило «Who else uses it — by grep» (`.claude/agents/planner.md:61-65`) уже називає «a URL key», але grep за назвою не знаходить читача без назви.
- урок: читачі URL-ключа — кожен компонент на маршруті, що читає `queryParams`, а не лише ті, де ключ названо
- зміна: replace · `.claude/agents/planner.md` § Do 5 «Who else uses it — by grep» — історію з номерами тікетів замінити уточненням, як шукати читачів URL-ключа; історія — в `.claude/rationale/planner.md` § L-128 · −1 B
  ```diff
  -   Steps) or «не чіпаємо, бо …». A behavior every page must get: every page's handler of that action. The
  -   costliest bug class here: 7708 — 19 items, 7918 — 10 rounds.
  +   Steps) or «не чіпаємо, бо …». A behavior every page must get: every page's handler of that action. A URL
  +   key: every `queryParams` reader on its route, by name or not. (L-128)
  ```
  (прибрано 68 B «The costliest bug class here: 7708 — 19 items, 7918 — 10 rounds.», додано 67 B; маркер `(L-128)` — за правилом § Lessons, його байти не рахую в правило)
  rationale (`.claude/rationale/planner.md`, новий `## L-128`): ISTL-7930 r1 прибрав `lead_status` з `filters` сторінки, бо його читав `hydrateFromQueryParams`; панель `app-search-filters` (orders, без `urlKeys`) читала той самий параметр за denylist і далі показувала «Selected (1): Sale» при незафільтрованій таблиці. Grep за назвою ключа її не знаходить. Рядок про 7708/7918 перенесено сюди.
- спрацювало б: так — з цим рядком планер, що вже розбирав гідрацію `lead_status`, мусив би дати в таблиці `Хто ще це використовує` рядок для `app-search-filters` на `/my-leads` і вирішити «міняємо» (`ignoredQueryParams` / прибрати з URL) або «не чіпаємо, бо…»; будь-яке рішення робить розбіжність видимою на гейті плану. Впевненість середня: рішення все одно приймає планер.
- існуючий урок: L-005 (2026-10-12, «When code starts WRITING query params it only read before…») — про протилежний напрям (почали писати в URL), тут перестали читати; не мав спрацювати. L-125 (2026-11-04) — inventory by grep; спрацював частково: grep за назвою знайшов одного читача з двох. Ця зміна уточнює саме його рядок, не дублює.

## Регресійний QA-кейс для фіксу
- `## TC<n> · P1 · AC9 — Старе посилання з ?lead_status= не лишає слідів`
- Хто: покупець з ордерами обох типів; окремо адмін (Orders list рендерить той самий `MyLeadsModule`)
- Кроки: 1. У новій вкладці відкрити `/my-leads?page=1&lead_status=sale`. 2. Те саме з `lead_status=exclusive`. 3. Відкрити `/my-leads?page=1&lead_status=sale&state=<штат з даних>` і зняти чип штату «×».
- Екран: у панелі нема чипа «Sale»/«Exclusive», «Selected (n)» і бейдж на All filters рахують лише штат (крок 3) або відсутні; фільтр Lead type — All, чипа «Lead type: …» нема; у таблиці обидва типи; після кроку 3 в адресі нема `lead_status`.
- Запит: `GET /api/orders/all` без `lead_status`; `totalDocs` той самий, що для `/my-leads?page=1`.
- БД: —
