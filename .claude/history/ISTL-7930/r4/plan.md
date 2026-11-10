# План — ISTL-7930 (r4, повернення R2)
Смуга: S — 3 файли, нового екрана нема; гілка вже несе фічу (3 коміти в dev), плануємо лише дельту

## Розуміння
- Що змінюється для користувача: старе посилання `/my-leads?page=1&lead_status=sale` (або `exclusive`) більше не лишає слідів — у панелі фільтрів нема чипа «Sale», «Selected (1)» і бейджа 1 на All filters; фільтр Lead type стоїть на All, таблиця показує обидва типи (як і зараз). Після першої дії на сторінці (сторінка 2, фільтр, вибір типу) `lead_status` зникає і з адреси, тож вибір Exclusive на старому посиланні не лишає в адресі чужого `sale`.
- Що гілка вже має (b268e7487 · 721db4c31 · a02fe387a, усі в dev): фільтр у заголовку Lead type, чип у тулбарі, кнопка в картковому режимі, `lead_status` прибрано з `filters` сторінки — у запит він іде лише з сигналу `leadTypeFilter` (`my-leads.component.ts:538-542`). Цього не чіпаємо.
- Чого не робимо: не застосовуємо `?lead_status=` з URL до таблиці (AC9 «вибір не зберігається», FE-Impact r1/r3: «old bookmarks … ignored», Danylo 09.11 чекає саме ігнорування); не переписуємо адресу при самому відкритті сторінки (ключ іде з адреси при першій навігації); не переводимо `ORDERS_CONFIG` на allow-list `urlKeys` (зачепило б усі панельні фільтри MyCRM — не для повернення); не чіпаємо `hydrateUrlFilters` (спільні двері всіх хостів).
- Суперечності: нема. Danylo Lozenko 09.11 (коментар + DM) і FE-Impact 06.11 кажуть одне — «ігнорується без слідів»; AC9 тікета те саме; Vladimir Timonin 03.11 — лише BE-контракт, URL не стосується. Відкрите питання дослідження («застосувати URL до таблиці чи ігнорувати») закриває тікет: AC9 + обіцянка імпакту, яку QA й перевіряв.

## Контракт FE↔BE
| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| `GET /api/orders/all` (без змін у цьому раунді — фікс лише прибирає фантомний читач URL) | `GET /api/orders/all?page=1&limit=24&user=<id>` — без `lead_status`, бо `withLeadType()` додає ключ лише коли тип вибрано | `200 { docs: [ …Exclusive і Sale упереміш… ], totalDocs: 17750, page: 1 }` — BE не фільтрує по типу: `leadStatuses.length === 0` → у `query` ключа нема | порожньо — `200 { docs: [], totalDocs: 0 }` (звичайний порожній стан сторінки, без «No leads match this filter» — чип і фільтр не активні) · помилка 5xx — звичайна обробка сторінки, не змінюється | `ispeedtolead-be/controllers/orders.js:238-242` (`queryValueList(req.query.lead_status)` → `$in` лише за непорожнього списку); `modules/orders/tests/ordersLeadTypeFilter.test.js:49-51` (`{}` / `''` → без `lead_status`); FE `my-leads.component.ts:538-542` |
| Той самий `GET /api/orders/all?…&lead_status=exclusive` після вибору Exclusive на старому посиланні з `sale` | `…&page=1&lead_status=exclusive` — з сигналу, не з URL | `200 { docs: [ лише Exclusive Lead ], totalDocs: <n> }` | — | `orders.js:239-241`; `tests/ordersLeadTypeFilter.test.js:38` |
Нових запитів нема. `/api/orders/kanban` і `/count` — не чіпаємо (панель на них не впливає через URL).

## Хто ще це використовує
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| `ORDERS_CONFIG.ignoredQueryParams` (`search-filters-schema.constant.ts:323`) | `hydrateUrlFilters` — `search-filters.utils.ts:843` (deny-list гідрації) | міняємо — це і є фікс: `lead_status` у deny-list → панель його не гідрує |
| | `pageOwnedUrlParams` — `search-filters.utils.ts:870` (несе ignored-ключі через записи модуля в URL) | не чіпаємо, бо викликається лише з `handleRoute` (`search-filters.component.ts:522`), який виходить на `:518` при `skipUrlSync` — а `/my-leads` ставить `[skipUrlSync]="true"` (`my-leads.component.html:15`); інших хостів `entity="orders"` нема (grep: лише `my-leads.component.html:14`) |
| | `search-filters.utils.spec.ts:542-558` («drop only the ignoredQueryParams keys») | міняємо — додаємо `lead_status: 'sale'` у вхід, очікування лишається `['foo']` |
| | `search-filters.store.spec.ts:1155-1166` (orders-конфіг) | не чіпаємо, бо `ignoredQueryParams` для orders там не перевіряється |
| `hydrateFromQueryParams` — набір ключів, що не потрапляють у `queryParams` (`my-leads.component.ts:849-855`) | `setQueryParams` `:914` · підписка Back/Forward `:952-965` · `applyToolbarToggle` `:1520` | міняємо — усі три проходять через один метод і разом перестають нести `lead_status` |
| | читачі сигналу `queryParams` при навігації: `onPageChange` `:513-517`, сорт `:1028`, `user` `:1189-1207`, `onLeadTypeChange` `:1476-1479`, `:1700`, `:1781` | міняємо (побічно): ключа в сигналі більше нема → жодна навігація не переписує `lead_status` у адресу; `onFiltersChanged` `:611-626` і так будує адресу заново з `mapped` — вже без ключа |
| | `normalizeParams` `:953` (ехо власної навігації vs зовнішня зміна) | не чіпаємо, бо після власної навігації адреса теж без ключа — ехо збігається; Back на старий URL — справжня зовнішня зміна, гідрація повторно відкидає ключ |
| Читачі `queryParams` на маршруті `/my-leads` (L-128: за іменем і без) | `search-filters.component.ts:434` (панель, узагальнено) | міняємо — через deny-list вище |
| | `chat.component.ts:254-474` (`order`, `newChat`, `id`, `user`, `va` — лише іменовані ключі) | не чіпаємо, бо `lead_status` не читає |
| | `order-data.component.ts:183-186` (переписує дерево адреси без `open_order`/`open_chat`) | не чіпаємо, бо нічого не гідрує; стале `lead_status` в адресі переживе лише до першої навігації сторінки |
| `lead_status` у `leads-filters.component.ts` (legacy-панель) | — | не чіпаємо, бо на `/my-leads` її нема (шаблон рендерить `app-search-filters`) |

## Кроки
### AC9 — старе посилання з `?lead_status=` не лишає слідів (повернення R2)
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:321-323` — `ignoredQueryParams: ['is_archived', 'hide_refunded', 'open_order', 'open_chat', 'lead_status']`; коментар над ним доповнити одним WHY-рядком: `lead_status` — ефемерний фільтр Lead type (сигнал сторінки), старі посилання його не вмикають.
- `src/app/modules/search-filters/utils/search-filters.utils.spec.ts:542-558` — до входу тесту додати `lead_status: 'sale'`; очікування `Object.keys(result)` → `['foo']` без змін.
- `src/app/pages/my-leads/my-leads.component.ts:847-855` — набір `dialogParams` розширити на `lead_status` (перейменувати, напр. `droppedParams`, з WHY: ключ не має потрапляти в `queryParams`, бо кожна навігація пише сигнал в адресу — `:513-517`, `:1476-1479`, а значення фільтра живе в `leadTypeFilter`). `filters`/запит не торкається — `lead_status` там уже нема (`:839`, `:875-876`).
- Стани: порожньо — акаунт без замовлень + старе посилання: звичайний порожній стан, чипа й «No leads match this filter» нема (фільтр не активний) · завантаження — як зараз · помилка BE — як зараз (без змін) · мобілка — та сама панель (`topBarMobileFields`, бейдж All filters) гідрує через ті самі двері → теж без чипа/бейджа; картковий режим — кнопка Lead type неактивна · роль — адмін: Orders list рендерить той самий `MyLeadsModule` (`main.routes.ts:72-75`, `checkCredentials('orders_list')` `:945`) → та сама поведінка; гість — не стосується (маршрут за `liveOnlyGuard`/авторизацією) · повернення на крок — Back на старий URL: підписка `:952` → `hydrateFromQueryParams` знову відкидає ключ; панель не стежить за URL (`followUrl` виходить на `:490`), а сторінка пересіює стор зі своїх `filters` (`:974-976`) → чипа нема · клавіатура — не стосується.

## Дизайн
UI не змінюється — фікс прибирає фантомний чип «Selected (1): Sale» і бейдж 1 (скрін Danylo `attachments/34448_image-20261109-095152.png`); нових елементів нема. `design.md` для цього раунду не потрібен.

## Тести
- AC9 ★ unit: `search-filters.utils.spec.ts:542` — orders-конфіг відкидає `lead_status` разом з іншими ignored-ключами і лишає `foo` (доводить, що deny-list працює, а інші панельні ключі далі гідруються) | QA: TC регресійний з `retro-1.md` § «Регресійний QA-кейс для фіксу» — обов'язковий, P1, AC9: нова вкладка `/my-leads?page=1&lead_status=sale`, потім `exclusive`, потім `…&lead_status=sale&state=<штат>` і зняти чип штату; екран — без чипа Sale/Exclusive, «Selected (n)»/бейдж рахують лише штат, Lead type = All, у таблиці обидва типи; запит — `GET /api/orders/all` без `lead_status`, `totalDocs` як для `/my-leads?page=1`; після зняття штату в адресі нема `lead_status`. Хто: покупець з обома типами; окремо адмін.
- AC9 ★ QA (доповнення, P2): на `/my-leads?page=1&lead_status=sale` натиснути сторінку 2 — адреса `?page=2` без `lead_status`; вибрати Exclusive — запит `lead_status=exclusive`, адреса без `sale`, чип «Lead type: Exclusive».
- AC9 ★ QA (регресія deny-list, P2): `/my-leads?page=1&state=GA` — чип штату є, бейдж 1, запит зі `state=GA` (звичайна гідрація панелі не зламалась).
- Для `hydrateFromQueryParams` unit-тесту нема: файла `my-leads.component.spec.ts` не існує (лише `my-leads-filters.utils.spec.ts`, `my-leads-counters.service.spec.ts`), приватний метод 1900-рядкового legacy-компонента — доводить QA-кейс.

## Рішення
- Deny-list панелі (`ignoredQueryParams`), а не `retiredUrlKeys`: `hydrateUrlFilters` (`:839-852`) `retiredUrlKeys` не читає — для хоста без `urlKeys` він нічого не блокує; правити спільні двері заради одного ключа не варто. `pageOwnedUrlParams` для orders не спрацьовує (`skipUrlSync`), тож побічного ефекту «нести ключ далі» нема.
- Другий читач — сам `queryParams` сторінки: без правки `:849-855` ключ з адреси переживав би в адресі кожну сторінку/сорт і вибір типу (`:1476-1479` писав би `sale` поруч із запитом `exclusive`). Тому обидва місця, один коміт поверх `feature/ISTL-7930-add-lead-type-filter-orders` (git.md: CONTINUE), потім знову PR → dev і `/dev-merge`.
- Адресу при відкритті не переписуємо: зайва навігація/replaceState на mount — ризик дубля запиту; ключ зникає з першою дією, що й перевіряє регресійний кейс.
- Після фіксу оновити `ISTL-7930-FE-IMPACT.md` на `/dev-push` (документ «living»): рядок «Old bookmarks … ignored» тепер правдивий, додати оновлення 09.11.

## Measurement
measure: not needed — логіка в одному lazy-модулі (`MyLeadsModule`) і константі панелі; перший завантажувальний шлях не торкається.

## Open questions
- нема — очікування Danylo 09.11 = AC9 = обіцянка FE-Impact; спосіб фіксу — рішення планера.
