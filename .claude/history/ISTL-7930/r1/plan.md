# План — ISTL-7930
Смуга: M — 8 файлів (3 нові для дочірнього компонента, 5 існуючих), нового екрана немає

## Розуміння
- Що змінюється для користувача: у заголовку колонки Lead type таблиці MyCRM з'являється іконка-воронка; клік відкриває меню «All lead types / Exclusive / Sale» (один вибір, за замовчуванням All). Вибір типу одразу перезавантажує список з усіх замовлень користувача (сервер фільтрує до пагінації, повернені включені), меню закривається, іконка підсвічується, над таблицею чип «Lead type: Exclusive|Sale» з «×». Нема збігів — у таблиці «No leads match this filter.» з кнопкою «Clear filter». Вибір живе лише в пам'яті сторінки: перезавантаження → All. Колонку сховали в Customize Columns → фільтр зникає, показано всі ліди. На телефоні (картковий режим <768px) над картками — кнопка «Lead type» з тим самим меню. Перемкнулися на Board → фільтр скидається на All.
- Той самий компонент обслуговує і адмінський Orders (`checkCredentials('orders_list')`) — фільтр з'явиться і там; BE для адміна фільтрує так само (#978).
- Чого не робимо: не чіпаємо панель Search filters і URL (`lead_status` не пишемо в query params і не зберігаємо в column preferences); не додаємо загальний «No orders found» у list view (його там і зараз нема — лише в board, `my-leads.component.html:754-756`); не додаємо опцію для legacy-значень (`raw`, `active`) — вони видимі лише під All (Timonin 03.11).
- Суперечності: нема. Опис (Natalia 30.10) і коментар BE (Timonin 03.11) збігаються; Slack DM 04.11 — лише «бекенд на Dev».
- Дані dev (`stl-dev.orders` для `ilya-wholesaler@`, read-only): sale 32 (з них 1 refund), exclusive 18 (з них 2 refund), legacy `active` 17, raw 1 — є чим довести AC4–AC6 і випадок «лише під All».

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `GET /api/orders/all?lead_status=exclusive\|sale` (+page, limit, sortField…) | шле `lead_status` ЛИШЕ коли обрано тип; для All — параметра нема (не порожній рядок) | `_query()` кладе `query.lead_status = req.query.lead_status` → фільтр до paginate; `totalDocs` = лише збіги; refund включені (status не чіпається); #978 звужує до plain-значень | `ispeedtolead-be/controllers/orders.js:223-226` (локальний checkout ще до #978 — файл тесту `ordersLeadTypeFilter.test.js` відсутній; нова поведінка — PR #978, Timonin 03.11), виклик `_query` у `getAll` `:955` |
| той самий `/orders/all?limit=1&jv_statuses=new` — лічильник «N New» | FE передає ті ж `leadFilters` → бейдж описує той самий набір | той самий `_query` | `my-leads-counters.service.ts:68-76,92`; `my-leads.component.ts:680` |
| `/orders/all?limit=1` — проба «Show N results» у More Filters | треба додати `lead_status`, інакше число в модалці не збіжиться з таблицею | той самий `_query` | `my-leads.component.ts:643-658` |
| `GET /api/orders/kanban` | **не шлемо** `lead_status` — фільтр прив'язаний до колонки, у board її нема | `getAllKanban` теж через `_query` (прийняв би) | `controllers/orders.js:1036,1169` |
| `GET /api/orders/count` | сторінка його не викликає (жодного `getCount` у `pages/my-leads`) | — | grep `getCount` → лише `orders.service.ts:532` |
| відповідь `docs[].lead_status` | колонка показує через `leadStatus` pipe (`settings.leadAllStatuses`), невідоме значення (`active`) — як є | — | `my-leads.component.html:319-323`, `lead-status.pipe.ts:14-18` |
| URL / column preferences | `lead_status` НЕ потрапляє ні в `queryParams`, ні в `columnPreferences.save` | — | AC9; `my-leads.component.ts:596-611,1445-1448` |

Пастка контракту: ключ `lead_status: null` уже є в ініціалізаторі `filters` (`my-leads.component.ts:212`) → `hydrateFromQueryParams` (`:855-871`) читає його з URL і скидає на кожній навігації, а `onFiltersChanged` (`:597-606`) записав би його в URL. Тому ключ з ініціалізатора прибираємо, а значення тримаємо в окремому сигналі й домішуємо лише в момент запиту.

## Кроки
### AC1–AC3 — іконка, меню з трьома опціями, вибір одразу застосовується і закриває меню
- `src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.ts` (новий, standalone, presentational) — `value = input<LeadTypeFilter>(null)`, `valueChange = output<LeadTypeFilter>()`; `type LeadTypeFilter = 'exclusive' | 'sale' | null`; опції як `const` object `as const`.
- `.../lead-type-filter.component.html` — текст «Lead type» + `<button type="button" aria-label="Filter by lead type" aria-haspopup="menu" [matMenuTriggerFor]="menu" data-testid="lead-type-filter-trigger">` з `<app-icon file="lucide-icons" name="filter" [size]="14" />` (`src/assets/icons/lucide-icons.svg:216`); `<mat-menu>` із заголовком «Filter by lead type» (як на скріншоті #1) і трьома `mat-menu-item` `role="menuitemradio"` `[attr.aria-checked]` — за зразком `shared/ui/table/components/istl-table-sort-menu/istl-table-sort-menu.component.html:1-45` (mat-menu-item закриває меню сам). `data-testid="lead-type-filter-option-all|exclusive|sale"`.
- `.../lead-type-filter.component.scss` — блок `.lead-type-filter`, елементи `__trigger`, `__panel`, `__option`; модифікатор `__trigger--active` (підсвічена іконка, AC7); px only.
- `src/app/pages/my-leads/my-leads.component.html:319-323` — у колонку `lead-type` додати `<ng-template istlHeaderCellDef><app-lead-type-filter [value]="leadTypeFilter()" (valueChange)="onLeadTypeChange($event)" /></ng-template>` (колонка не sortable, тому шаблон рендериться без кнопки сортування — `istl-table.component.html:58-63`).
- `src/app/pages/my-leads/my-leads.module.ts:56-107` — імпорт `LeadTypeFilterComponent` і `ChipComponent` (`@ui/buttons/chip/chip.component`).

### AC4–AC6 — фільтр на сервері по всіх замовленнях, те саме значення, що в колонці, refund включені
- `src/app/pages/my-leads/my-leads.component.ts:212` — прибрати `lead_status: null` з `filters` (причина — пастка вище).
- `my-leads.component.ts` — `readonly leadTypeFilter = signal<LeadTypeFilter>(null)`; `onLeadTypeChange(value)`: set, `clearSelection()`, сторінка 1 (`paginate` + `queryParams.update(page: 1)` + `location.replaceState`, як `applyToolbarToggle` `:1473-1489`, але без ключа в URL), `getOrders()`.
- `my-leads.component.ts:676` — `const leadFilters = this.joinBucketArrays(this.withLeadType(this.filters))`, де `withLeadType` додає `lead_status` лише коли сигнал не null (інакше ключа нема → BE «всі типи»). Те саме у `probeDraftCount` `:651`.
- BE нічого не змінює: `_query` (`controllers/orders.js:223-226`) фільтрує до пагінації, refund не виключає.

### AC7 — підсвічена іконка і чип «Lead type: <тип>» над таблицею, «×» або All повертає все
- `my-leads.component.html` — між `.my-leads__toolbar` (`:23-77`) і `<istl-table>` (`:80`): `@if (leadTypeChipLabel(); as label) { <div class="my-leads__active-filters"><app-chip [label]="label" (remove)="clearLeadType()" data-testid="lead-type-filter-chip" /></div> }`; `leadTypeChipLabel = computed(() => …'Lead type: Exclusive' | 'Lead type: Sale' | null)`.
- `lead-type-filter.component.html` — `[class.lead-type-filter__trigger--active]="value() !== null"`.
- `my-leads.component.ts` — `clearLeadType()` = `onLeadTypeChange(null)`.
- `src/app/pages/my-leads/my-leads.component.scss` — `&__active-filters` (flex, gap 8px, margin-bottom 12px).

### AC8 — «No leads match this filter.» + «Clear filter»
- `my-leads.component.html` — усередині `<istl-table>`: `<div istlEmpty>` (слот `istl-table.component.html:220-224`, зразок `pages/issues/issues.component.html:212`) з `@if (leadTypeFilter())` → `<p>No leads match this filter.</p><button type="button" class="my-leads__clear-filter" data-testid="lead-type-filter-clear" (click)="clearLeadType()">Clear filter</button>`; без фільтра слот порожній (як зараз).
- `my-leads.component.scss` — `&__empty-filter`, `&__clear-filter` (вторинна кнопка, та ж висота, що в toolbar-кнопок).

### AC1–AC3 (телефон) — кнопка «Lead type» над картками
- Рішення людини 05.11: на <768px (картки без `<thead>`) над списком — окрема кнопка «Lead type» з воронкою, що відкриває те саме меню (All / Exclusive / Sale), підсвічена при активному фільтрі; чип лишається.
- `lead-type-filter.component` — вхід `variant = input<'header' | 'button'>('header')`: `button` рендерить кнопку з текстом «Lead type» + іконкою (висота як у кнопок toolbar), той самий `mat-menu`; `data-testid="lead-type-filter-mobile-trigger"`.
- `my-leads.component.html` — у `.my-leads__toolbar` (`:23-77`) `<app-lead-type-filter variant="button" class="my-leads__lead-type-mobile" …/>`, лише в list view і коли колонку Lead type не сховано (AC10); `my-leads.component.scss` — показ лише `@media (max-width: 767px)`, на десктопі `display: none`.

### AC9 — вибір не зберігається
- Забезпечено кроками AC4: сигнал живе в компоненті, в URL і в `columnPreferences` не пишеться; `hydrateFromQueryParams` ключа більше не бачить. Окремого коду нема.

### AC10 — колонку сховали → фільтр схований, показано всі ліди
- `my-leads.component.ts:1445-1448` `onHiddenColumnsChange` — якщо `hiddenColumns?.includes('lead-type')` і фільтр активний → `onLeadTypeChange(null)` (тригер зникає сам разом із заголовком — `istl-table.component.ts:120-131`; чип і запит скидаємо тут). Те саме у `loadHiddenColumns` `:1434-1443` — на момент приходу preferences фільтр ще null, тож лише страховка.
- `onViewChange` (перемикання list → board): скинути фільтр так само (див. Open questions, рекомендований варіант).

## Тести
- AC1 ★ unit: `src/app/pages/my-leads/lead-type-filter/lead-type-filter.component.spec.ts` — три опції, вибір емітить один раз і виставляє `aria-checked`, `--active` лише при value ≠ null | QA: TC на відкриття меню
- AC2 ★ QA: перший рендер — All відмічено, запит без `lead_status`
- AC3 ★ QA: вибір Sale → один `GET /orders/all?…lead_status=sale`, меню закрите, таблиця лише Sale Lead
- AC4 ★ QA: `totalDocs` у відповіді = кількість Sale в БД (32 для `ilya-wholesaler@` з архівом/без — звірити з `is_archived`), пагінація по відфільтрованому
- AC5 ★ QA: під Exclusive кожен рядок колонки — Exclusive Lead; рядки з `active`/`raw` лише під All
- AC6 ★ QA: під Exclusive видно 2 refund-замовлення (рядок disabled, як зараз)
- AC7 ★ QA: іконка підсвічена + чип «Lead type: Exclusive»; «×» → запит без `lead_status`, All відмічено
- AC8 ★ QA: Sale + «Hide refunded»/пошук без збігів → «No leads match this filter.» + «Clear filter» повертає всі
- AC9 ★ QA: reload з активним фільтром → All, URL без `lead_status`
- AC10 ★ QA: Customize Columns → зняти Lead type → чип зник, запит без `lead_status`; повернути колонку → All

## Рішення
- Фільтр — окремий presentational компонент у заголовку через `istlHeaderCellDef` (вже в модулі, `my-leads.module.ts:27`) на `mat-menu` (`MatMenuModule` вже імпортовано `:59`), а не ще один блок у 770-рядковому `my-leads.component.html`.
- Стан — сигнал компонента сторінки (ефемерний view-state, AC9 забороняє зберігати) і домішування `lead_status` у момент запиту; ключ прибрано з `filters`, щоб URL-гідрація/запис його не чіпали.
- Для All параметр не шлемо взагалі — BE трактує відсутність як «усі» (Timonin 03.11), і порожній рядок у `EMPTY_FILTER` (`orders.service.ts:510`) усе одно був би відкинутий.
- Лічильник New і проба «Show N results» дістають той самий `lead_status`, щоб усі числа на сторінці описували один набір.
- Сховали колонку / перейшли в board → фільтр скидається (один source of truth, без «привидного» фільтра, який повертається при показі колонки).

## Measurement
measure: not needed — логіка всередині одного lazy-модуля `MyLeadsModule`, first-load path не чіпаємо

## Рішення людини (план-гейт 05.11)
- Телефон: окрема кнопка «Lead type» над картками (крок «AC1–AC3 (телефон)»).
- List → Board з активним фільтром: скидаємо на All (`onViewChange`), у `/orders/kanban` `lead_status` не шлемо.
