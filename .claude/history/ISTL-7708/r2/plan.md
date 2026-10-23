## Plan: ISTL-7708 · раунд 2 — крок 2: `app-svg-icons` → `app-icon`, видалення svg-icons (AC5)

### Scope
- Files to modify (worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/`):
  - `src/assets/icons/icons.svg` — нові символи з шаблону svg-icons (svgo разово через `npx svgo@3`, user-context 2026-10-14); символи полів ліда — під префіксом `lead-<поле-kebab>` / `lead-<поле-kebab>-premium`, бо `bedrooms` і `bathrooms` у спрайті вже є з іншим малюнком (`filters-more.component.html:510,527`)
  - `scripts/check-icons.mjs` — `comping.component.ts` виходить з `NON_SPRITE_CONFIG_FILES` (:57-63); ключ `premiumIcon` у `CONFIG_ICON_KEY` (:53); регекс лишається kebab-only
  - `src/app/shared/components/notices/notice/notice.component.html` (:8,11,14,17,130) · `notice.module.ts` (:8,15) · `notice.component.scss` (:190-211)
  - `src/app/pages/comping/comping-get/comping-get.component.html` (:120,139,157,176,194,213) · `comping-get.module.ts` (:11,23)
  - `src/app/pages/comping/comping-service/comping-service.component.html` (:4) · `comping-service.module.ts` (:4,9)
  - `src/app/shared/components/lead-components/lead-details-old/lead-detail/lead-detail.component.{html,ts}` (:8 / :4,8) + новий `lead-detail.icons.ts` + новий `lead-detail.component.spec.ts` — за відповіддю на Open question 1
  - `src/app/shared/components/leads-filters/leads-filters.component.{html,ts}` (:748-750,840 / новий метод `leadParamIcon`) · `leads-filters.module.ts` (:26,42) — мертвий компонент (`LeadsFiltersModule` ніхто не імпортує: grep `src/app` → лише власний файл), заміна механічна + винесення виразу з шаблону (check-icons читає кожен літерал зв'язаного `[name]`, `scripts/check-icons.mjs:83-86`)
  - `src/app/modules/search-filters/components/filters/filters.component.ts` (:15,65) — зайвий імпорт `SvgIconsModule`, у шаблоні `app-svg-icons` нема
  - `src/app/pages/premium2/premium-welcome/` — мертвий; на origin/dev уже видалений ISTL-7711 (`984b3c1bf`), у main (база гілки) ще є: видалити папку (Open question 2, варіант а) або механічна заміна html/ts/scss (:14 / :7,13 / :41,46,77) (варіант б)
  - `src/app/pages/subscription2/subscription2-notification/subscription2-notification.component.html` (:2 — тег усередині HTML-коментаря; весь шаблон закоментований)
  - `src/app/shared/components/stl-select/stl-select.component.scss` (:41) · `src/app/pages/leads/leads-list/leads-list.component.scss` (:593-606) · `src/app/modules/properties/pages/subscription-elite/subscription-elite-single/subscription-elite-welcome/subscription-elite-welcome.component.scss` (:41-51,77-81) · `src/app/modules/game-mode/models/game-mode.constants.ts` (:32-33 — коментар)
  - Видалити: `src/app/shared/components/svg-icons/` (component.ts, component.html 1833 рядки, module.ts, порожній scss)
  - Новий unit-spec: `src/app/shared/components/notices/notice/notice.component.spec.ts`
  - OS (не FE-репо, виконує main loop до `perf.sh before`): `.claude/scripts/perf/bundle.mjs` + `compare.mjs` — таблиця «Lazy chunk files · Names» з build.log у `bundle.json`/`compare.md`, бо сьогодні там лише initial/lazy-підсумки (`bundle.mjs:23-27`), а build.log видаляється (`perf.sh:106-112`)
  - e2e (worktree `e2e-tests/.worktrees/ISTL-7708/`): новий `pages/comping/comping.page.ts` + spec під `tests/ISTL/UI/…`; `pages/lead-feed/leads-feed.page.ts` — додатковий локатор іконок старої картки + гостьовий spec `UI-LEADFEED-PAGE-NN`
- Files to read for context: `src/app/shared/ui/icon/icon.component.{ts,html,scss,spec.ts}` · `src/app/modules/game-mode/components/game-mode-lead-card/game-mode-lead-card.component.{html,ts}` · `src/app/modules/game-mode/models/game-mode.constants.ts` (:19-37 `DETAIL_ICON_FIELD`) · `src/app/shared/components/lead-components/lead-details-old/lead-details-old.component.html` (:43-53) · `src/app/pages/leads/leads-list/lead-card-old/lead-card-old.component.html` (:114-115) · `src/app/pages/leads/leads-list/leads-list.component.{ts,html}` (:203-206 / :44-57) · `src/app/shared/components/upsells-offer/lead-checkout-upsell-lead-item/components/upsell-lead-params/upsell-lead-params.component.ts` · `src/app/pages/comping/comping.component.{ts,html}` (:28-67 `icon: 'comping-service-1'`; html :10-21 — `services1` до Start, `services2` після) · `src/app/shared/components/stl-input/stl-input.component.html` (:12 `ng-content select="[stl-input-icon]"`) · `src/app/core/components/main/main.component.ts` (:73,90 `NoticesModule` у shell) · `src/app/app-routing.module.ts` (:17 `loadChildren: main.routes` — shell лінивий) · `src/app/modules/search-filters/components/filters-more/filters-more.component.html` (:510,527 — `name="bedrooms"`/`"bathrooms"` [size]=18) · `.claude/specs/icon-system/spec.md`
- Acceptance criteria:
  - AC1 «Жодного file= в app-icon, один файл в assets/icons» → already true: living spec «No per-file sprite references in the app» (check-рядки, р.1, PR #922)
  - AC2 «Спрайт 120–180 КБ» → later: на гілці після р.1 спрайт 179 359 Б / 305 символів (у межах), на origin/dev — 196 413 Б / 330 символів після ISTL-7702 (`a9190e7b2`) і ISTL-7740 (`97a5e8b93`); цей раунд додає символи — остаточний розмір і стеля вирішуються після кроків 3–5 (FA/mat-icon додають і прибирають символи); обидва числа фіксуються рядком `own` і у FE-Impact (Open question 4)
  - AC3 «Один запит icons.svg на сесію, жодної порожньої іконки» → already true: living spec «One sprite request per session»; «Game Mode page shows no empty icon» передоводиться в цьому раунді як evidence під AC5 (lead-detail тепер зі спрайта)
  - AC4 «Скрипт: кожен name= має символ, кожен символ використаний» → this round: `scripts/check-icons.mjs` змінюється (виключення comping знято, ключ `premiumIcon`), `★ check`
  - AC5 «app-svg-icons і SvgIconsComponent зникли, папки нема» → this round: 7 споживачів + 5 SCSS/коментар, папка видалена, `★ check`
  - AC6 «mat-icon = 0, Material Icons link прибрано» → later: крок 3, наступний раунд (research gate 2026-10-20: крок 2 окремо)
  - AC7 «Lighthouse без fonts.googleapis.com/icon» → later: крок 3
  - AC8 «FontAwesome прибрано повністю» → later: кроки 4–5 (user: прибрати повністю, разом із *-old карткою)
  - AC9 «Network без all.min.css / fa-solid-900.woff2» → later: крок 5
  - AC10 «Мапа fa-* → символ закомічена» → later: крок 4
  - AC11 «Чанки leads-filters, comping, subscription2 менші, різниця в тікеті» → this round: саме крок 2 виносить 1833-рядковий шаблон із чанків; `MainComponent` лінивий (`app-routing.module.ts:17` `loadChildren: main.routes`, `main.routes.ts:12,19`), тож svg-icons (через `NoticesModule`, `main.component.ts:90`) живе в лінивому чанку main.routes, а не в initial; вимірюємо `perf.sh bundle` по чанках: main.routes (реальний виграш), comping, leads-filters (чанка нема — модуль без імпортерів), subscription2 (без svg-icons, `subscription2-notification.module.ts:8`), initial — контроль; усі три чанки репортера звітуються, відсутні/незмінні — з причиною
  - AC12 «Lint-правило на <svg> і file=, правило в CLAUDE.md» → later: крок 6 (user: warn)
  - AC13 «Smoke по ключових сторінках» → later: повний прохід після кроків 3–5; екрани цього раунду (notice, comping, Game Mode / стара картка) — під AC5 як `· own`
  - AC14 «lint, npm test, build:prod зелені» → every commit: `fe-check.sh ISTL-7708 gate` наприкінці Implement (NG8113 у змінених файлах = 0)
- Out of scope: mat-icon / Material Icons link (крок 3), FontAwesome (кроки 4–5, включно з *-old карткою), lint-правило і CLAUDE.md (крок 6), 203 inline `<svg>` у шаблонах (у т.ч. facebook-svg у `notice.component.html:20-44` і deal-predictor-svg у `leads-filters.component.html:796-811`), будь-яка переробка старої картки понад те, що потрібно для іконок (Open question 1), `exit-intent-dialog` і зміст `premium-welcome` (ISTL-7711), іконки `bedrooms`/`bathrooms` у filters-more (не чіпаємо — лишаються під своїми id), rebase на main (гілка в dev).

### Steps
#### Foundation
1. Перенести в `src/assets/icons/icons.svg` символи з `svg-icons.component.html` — `path` — без них жоден споживач не має що показати. Перелік: `success` (:1080), `norm` (:1092), `warn` (:1104), `error` (:1116), `close-icon` (:1128, `fill="#828D9E"` → `currentColor`, щоб зберегти hover), `comping-service-1` (:1524), `input-radar` (:1549), `input-sale-date-range` (:1579), `input-bedrooms` (:1619), `input-bathrooms` (:1638), `input-square` (:1667), `input-year` (:1687) — ці id у спрайті відсутні (grep `symbol id=` → нема). Поля ліда — під id `lead-<поле-kebab>` (сіра гілка `!premium()`) і `lead-<поле-kebab>-premium` (гілка `&& premium()`): `sell_fast` → `lead-sell-fast`, `lot_size` → `lead-lot-size` / `lead-lot-size-premium`, `bedrooms` → `lead-bedrooms` / `lead-bedrooms-premium` — бо `bedrooms`/`bathrooms` у спрайті вже є з іншим малюнком і їх показує живий More Filters (`filters-more.component.html:510,527`), а `CONFIG_ICON_KEY` приймає лише kebab-case (`check-icons.mjs:53`). Склад — за Open question 1: варіант (б) — усі 33 поля з `@if`-гілок (:1-1822) + 18 premium = 51 символ, варіант (в) — 17 сірих + 12 premium = 29. Кожен символ з `viewBox`; `npx svgo@3` разово (user-context 2026-10-14); `node scripts/check-icons.mjs` після кроку 2 — 0 дублів (c). Перед svgo зафіксувати `stat -c %s` до/після для `own`-рядка AC2 (на гілці зараз 179 359 Б).
#### AC4 — Скрипт перевірки name ↔ символ
2. `scripts/check-icons.mjs`: прибрати `'comping.component.ts'` з `NON_SPRITE_CONFIG_FILES` (:62 — коментар «a legacy svg-icons switch» більше не правдивий) і додати `premiumIcon` до `CONFIG_ICON_KEY` (:53: `(?:icon|iconName|inputIcon|premiumIcon)`), регекс значень лишити kebab-only — `path` — щоб `icon: 'comping-service-1'` і значення мапи lead-detail (`icon: 'lead-sell-fast'`, `premiumIcon: 'lead-lot-size-premium'`) перевірялися як посилання (unresolved → exit 1), а не лише «used if exists» (:98-100); snake_case-ключі мапи (`sell_fast:`) — ключі об'єкта, не значення, регекс їх не читає.
#### AC5 — app-svg-icons і SvgIconsComponent зникли
3. `notice.component.html`: 4 типи (:8,11,14,17) → `<app-icon name="success|norm|warn|error" [size]="48" />` (viewBox 49×48 → квадрат 48), close (:130) → `<app-icon name="close-icon" [size]="15" />`; `notice.module.ts`: `SvgIconsModule` → `IconComponent` (`@ui/icon/icon.component`); `notice.component.scss`: :190-208 → `.notice__buttons-close-icon { color: #828D9E; cursor: pointer; transition: color .3s } .notice__buttons-close-icon:hover { color: var(--color-accent) }`, видалити `.notice-dollar` (:209-211 — у шаблоні нема `notice_coupon`) — `path` — живий shell-споживач (`main.component.html:33`).
4. `comping-get.component.html` ×6 → `<app-icon name="input-…" [size]="23" stl-input-icon />` (атрибут проєкції `[stl-input-icon]` лишається, `stl-input.component.html:12`); `comping-get.module.ts`: `SvgIconsModule` → `IconComponent` — `path` — живий `/comping` (`main.routes.ts:817`).
5. `comping-service.component.html:4` → `<app-icon [name]="service?.icon" [size]="28" />`; `comping-service.module.ts` → `IconComponent`; `comping.component.ts` не чіпати (`icon: 'comping-service-1'` тепер перевіряє check-icons) — `path`.
6. `lead-detail` (за Open question 1, варіант б/в): новий `lead-detail.icons.ts` — `LEAD_DETAIL_ICON: Record<string, { icon: string; premiumIcon?: string }>` з літералами, ключ = поле (snake_case, як приходить у `detail.field`), значення = kebab-id спрайта (`bedrooms: { icon: 'lead-bedrooms', premiumIcon: 'lead-bedrooms-premium' }`, `goal: { icon: 'lead-goal' }`); `lead-detail.component.ts`: `imports: [IconComponent, LeadParamsABTextPipe]`, `iconName = computed(() => { const e = LEAD_DETAIL_ICON[this.detail().field]; return e ? ((this.isPremium() || this.isHiddenPremium()) && e.premiumIcon ? e.premiumIcon : e.icon) : null; })`; html: `@if (iconName(); as name) { <app-icon [name]="name" [size]="25" /> }` (сьогодні `.lead-detail__icon` 25px, `lead-detail.component.scss:12-21`). Варіант (а): лише `<app-icon [name]="detail().field" />` і заміна імпорту — тоді жодне поле не резолвиться (id спрайта тепер `lead-*`) — `path` — монтується в Game Mode (`game-mode-lead-card.component.html:25,32`; `DETAIL_ICON_FIELD` подає snake_case-поля, `game-mode.constants.ts:19-37`, `game-mode-lead-card.component.ts:95`), старій картці (`lead-details-old.component.html:27-91` ← `lead-card-old.component.html:115,486,766` ← `leads-list.component.html:57` при `!showNewCard()`, гість — завжди, `leads-list.component.ts:203-206`) і апселі (`upsell-lead-params.component.ts:8`, обидві копії; чекаут `upsells-offer.component.html:61`, сайдбар signup `auth-signup-sidebar.component.html:26,32`).
7. `leads-filters`: у `leads-filters.component.ts` додати чистий метод `leadParamIcon(field?: string): string | undefined { return LEAD_DETAIL_ICON[field === 'lot_size_range' ? 'lot_size' : field]?.icon; }` (мапер без стану через ту саму мапу; `leadParam` — змінна `@for`, тому `computed()` тут неможливий); `leads-filters.component.html:748-750` → `<app-icon [name]="leadParamIcon(leadParam?.field)" />`, :840 → `<app-icon name="lead-year" />` (статичний `name="year"` став би unresolved — у спрайті `year` нема); `leads-filters.module.ts` → `IconComponent` — `path` — `check-icons` записує КОЖЕН літерал зв'язаного `[name]` як посилання (`scripts/check-icons.mjs:83-86`), тож `'lot_size_range'` у шаблоні дав би unresolved → exit 1 і зламав би AC4; літерал у `.ts` скрипт не вважає посиланням (`:92-100` — `CONFIG_ICON_KEY` не збігається, `stringLiterals(text)` лише помічає used, якщо id існує). Мертвий компонент (жодного імпортера) — компіляція + AC5-grep + check-icons.
8. `filters.component.ts`: прибрати імпорт :15 і запис :65 — `path` — у шаблоні `app-svg-icons` нема (grep), імпорт зайвий.
9. `premium-welcome` (Open question 2): варіант (а) — `git rm -r src/app/pages/premium2/premium-welcome/` (ті самі файли, що видалив `984b3c1bf` на dev; grep `PremiumWelcomeComponent|app-premium-welcome` у `src` → лише власні файли, імпортерів нема); варіант (б) — html :14 → `<app-icon [name]="detail.field" />`, ts → `IconComponent`, scss `app-svg-icons` → `app-icon` (:41,46,77) — `path` — мертвий, без папки svg-icons не компілюється.
10. `subscription2-notification.component.html:2`: усередині коментаря `app-svg-icons` → `app-icon` (AC5-grep читає коментарі теж) — `path`.
11. SCSS/коментар без живих вузлів: `stl-select.component.scss:41` → `app-icon` (слот `appStlSelectIcon` далі приймає app-icon з leads-filters); `leads-list.component.scss:593-606` видалити (у `leads-list.component.html` нема `app-svg-icons`, `bookmarks-lead` ніде не рендериться); `subscription-elite-welcome.component.scss:41-51,77-81` видалити (у html нема `.premium-welcome__detail`); `game-mode.constants.ts:32-33` коментар → «fields whose lead-detail map entry has a premium drawing» — `path` — AC5-grep рахує й ці файли.
12. Видалити `src/app/shared/components/svg-icons/` (4 файли) — `path` — AC5 «the svg-icons folder no longer exists».
13. Unit-specs за spec map: `notice.component.spec.ts` (новий; `declarations: [NoticeComponent]`, `imports: [IconComponent, MatButtonModule, RouterTestingModule]`, фейки `UsersService`/`AuthService`/`NoticesService`/`SettingsService` як typed `{}`, `MatDialog` `Mocked<Pick<'open'>>`, `UserStore` з `user` signal) і `lead-detail.component.spec.ts` (новий, реальний `IconComponent`, helper `useHref` як у `icon.component.spec.ts:7-15`; окремий `describe` на покриття `DETAIL_ICON_FIELD` мапою) — пише spec-author у Red.
#### AC11 — Чанки менші, різниця в тікеті
14. OS (main loop, до `perf.sh before`): `.claude/scripts/perf/bundle.mjs` — розібрати в `build.log` таблицю «Lazy chunk files | Names | Raw size | Estimated transfer size» у `lazyChunks: [{ file, names, rawKB, gzipKB }]` (gzip рахувати з dist, як для initial); `compare.mjs` — таблиця лінивих чанків за `names` до/після — `.claude/scripts/perf/` — сьогодні `compare.md` має лише initial/lazy-підсумки (`bundle.mjs:23-27`), а AC11 просить числа по чанках; `measurement.md`: відсутня метрика розширює `scripts/perf/`, а не ручний harness.
15. `perf.sh ISTL-7708 before --only bundle` до старту (фаза Implement) і `after`/`compare` на Review; `compare.md` → FE-Impact з рядками по чанках main.routes, comping, leads-filters (нема), subscription2 (без змін), initial (контроль) — `work/ISTL-7708/perf/` — AC11 вимагає числа до/після; у `before` також видно, в якому чанку (Names) лежить `SvgIconsComponent` — це пояснення для comping.
#### e2e
16. У `e2e-tests/.worktrees/ISTL-7708/`: (1) `pages/comping/comping.page.ts` (Page Object `(page, isMobile)`: `goto('/comping')`, `startButton`, `serviceIcons` = `app-comping-services app-comping-service app-icon svg`, `fieldIcons` = `app-stl-input app-icon svg`) і spec `UI-<DOMAIN>-PAGE-NN` (Open question 3): свіжий `generateNewUser` + `registerUser` → `/comping` → about-екран: 3 картки `services1` з `#comping-service-1` (`comping.component.html:10-12`, `comping.component.ts:33-47`) → Start (пише `date_visit_comping` лише свого юзера) → форма: 6 полів `#input-*` (svg 23×23) + 3 картки `services2` з `#comping-service-1` (svg 28×28; `comping.component.html:14-21`, `comping.component.ts:51-66`), `getBBox().width > 0`, 0 запитів `/assets/icons/`; (2) `pages/lead-feed/leads-feed.page.ts` — додатковий локатор `oldCardDetailIcons` = `app-lead-card app-lead-detail app-icon svg` (тільки додавання) і гостьовий spec `UI-LEADFEED-PAGE-NN` (`@unauth`, як `homepage-ui-elements.spec.ts:7`): `goto('/leads')` без логіну (`liveOnlyGuard`, `main.routes.ts:48-49`), стара картка завжди (`leads-list.component.ts:203-206`), читає `use[href]` усіх іконок деталей на першій видимій картці; Subsystem Map reconciled у тому ж коміті.

### Decisions
- Розміри `[size]`: 48 (notice), 15 (close), 23 (input-*), 28 (comping-service), 25 (lead-detail) — за `width` оригінальних `<svg>`; `app-icon` квадратний, неквадратні viewBox (22×16 bedrooms, 22×21 bathrooms, 28×29 comping) центруються в квадраті замість `height:auto` — зсув ≤ 2px · альтернатива `size` input з парою width/height змінила б `app-icon` (living spec «Size drives the svg box») — не в цьому раунді.
- Id символів полів ліда — `lead-<поле-kebab>` / `lead-<поле-kebab>-premium` для всієї родини (51 id), а не голі назви полів і не `<id>-svg-icons` лише для дублів — chose префікс over правило р.1 `<id>-<source-stem>` (research.md:41, для дублів між старими спрайтами): тут колізія лише в `bedrooms`/`bathrooms` (живий More Filters, `filters-more.component.html:510,527`), але snake_case-id (`sell_fast`, `owned_years`…) `CONFIG_ICON_KEY` не перевіряє (`check-icons.mjs:53` — kebab-only), тож одна родина з одним префіксом дає унікальність і перевірку кожного значення мапи · B: `bedrooms-svg-icons` + snake_case для решти — два стилі імен у одній мапі, 40+ значень поза перевіркою (a) — друкарська помилка в них не ловиться, бо ті самі літерали вже «used» через game-mode (`game-mode.constants.ts:20-37`, `check-icons.mjs:98-100`). Ім'я префікса показано в Open question 1 — якщо людина хоче інший, це лише заміна рядка в мапі й у спрайті.
- `CONFIG_ICON_KEY` не розширюється на `_`: kebab-only лишається, бо snake_case-значення `icon:` — це mat-icon-назви й FontAwesome (коментар `check-icons.mjs:52`), і розширення дало б хибні unresolved у чужих файлах · B: розширити регекс — зламає AC4 на файлах кроку 3.
- `close-icon`: fill → `currentColor`, hover через `color` на `.notice__buttons-close-icon` — chose це over залишити `#828D9E` у символі: `::ng-deep … svg:hover path { fill }` (`notice.component.scss:205-208`) не дістає shadow-дерева `<use>`, hover-акцент інакше зникає · B: втрата hover-кольору, на 2 рядки менше.
- `leads-filters` `lot_size_range → lot_size`: метод `leadParamIcon` у класі через `LEAD_DETAIL_ICON`, а не зміна парсера check-icons — chose метод over «парсер бере лише результатні гілки тернарника»: парсер лишається простим і суворим (кожен літерал у `[name]` — посилання), шаблон стає тонким (`component-patterns.md` § Keep templates thin), мертвий компонент і стара картка діляться однією мапою · B: парсер із розбором тернарників — складніший скрипт і лазівка для операндів порівняння в інших шаблонах.
- Мертві SCSS-правила (`leads-list.component.scss:593-606`, `subscription-elite-welcome.component.scss:41-51,77-81`, `.notice-dollar`) видаляються, а не перейменовуються — жоден вузол їх не матчить (grep html) · B: перейменувати на `app-icon` — мертвий код з новою назвою.
- `stl-select.component.scss:41` перейменовується, не видаляється — слот `appStlSelectIcon` і далі хостить `app-icon` (leads-filters), а правило задає flex/100% · B: видалити — іконка в слоті без розтягування, якщо leads-filters колись оживе.
- `subscription2-notification.component.html`: тег у коментарі замінюється, коментар не видаляється — мінімальний diff, AC5-grep задоволений · B: видалити закоментований шаблон — чужий мертвий код.
- AC11 — звітуємо всі три чанки, які назвав репортер, плюс main.routes і initial: leads-filters — «чанка нема» (`LeadsFiltersModule` без імпортерів, grep `src/app` → лише `leads-filters.module.ts`), subscription2 — «без змін» (`subscription2-notification.module.ts:8` імпортує лише `CommonModule`, svg-icons там не було, тег — у закоментованому шаблоні), comping — число до/після (може бути в межах шуму: `SvgIconsComponent` імпортують і лінивий main.routes через `NoticesModule`, і comping, вкладений у main.routes, `main.routes.ts:817-819`, тож бандлер, імовірно, тримає шаблон у батьківському чанку — `before` покаже, у якому чанку він лежить), main.routes — реальний виграш (шаблон 1833 рядки виходить саме звідти), initial — контроль (shell лінивий, `app-routing.module.ts:17`, initial не має змінитися) · B: initial + comping, як у плані р.2-чернетки — хибна передумова про eager shell і звуження формулювання репортера.
- Числа по чанках беремо з `perf.sh bundle`, розширивши `bundle.mjs`/`compare.mjs` (крок 14, OS), а не з ручного `ng build --stats-json` — агенти збирають лише через `fe-check.sh`/`perf.sh` (CLAUDE.md), `measurement.md` велить розширювати `scripts/perf/` · B: читати dev-config `build.log` від `fe-check.sh build` (`fe-check.sh:539`) — не production-розміри, не порівнянні з р.1.
- AC5 ★ — `check`, не e2e: відсутність селектора в дереві бачить лише grep; рендер замінених іконок — `· own` рядки (unit + e2e comping + e2e стара картка гостем + manual Game Mode).
- Стара картка — `verify·e2e` як гість, не manual: гість отримує стару картку завжди (`leads-list.component.ts:203-206` «guests always get the old card»), `/leads` відкритий без логіну (`liveOnlyGuard`, `main.routes.ts:48-49`), `app-lead-details` рендериться для кожного не-soldout ліда (`lead-card-old.component.html:114-115`), деталі — `app-lead-detail` (`lead-details-old.component.html:43-47`, приховані premium `:50-53` з `isHiddenPremium`); Then не називає конкретні поля (shared data), лише «кожен фрагмент резолвиться і непорожній». Апсел чекауту лишається `verify·manual`: монтується лише всередині чекауту ліда (`upsells-offer.component.html:61`) або в сайдбарі signup з лідами із shared data (`auth-signup-sidebar.component.html:22-33`) · B: e2e через Guest Buy чекаут — платіжний флоу заради однієї іконки.
- Comping e2e перевіряє картки у два кроки (3 до Start, 3 після), а не «6 на about-екрані» — так рендерить `comping.component.html:10-21` (`services1` / `services2`) · B: лише після Start (3 картки + 6 полів) — не покриває about-екран, перший екран користувача.
- Notice-типи доводяться unit-ами, не e2e: нотиси приходять з BE per-user (`NoticesService`, `main.component.html:33`), детерміновано без мока не викликаються; e2e-мок `page.route` у чужому репо не плануємо · B: e2e з `page.route` — залежить від правил e2e-repo щодо моків.
- `premiumIcon`/`icon` як ключі мапи lead-detail зі значеннями в kebab-case — щоб check-icons перевіряв обидва як посилання (`CONFIG_ICON_KEY`), а не лише «used» · B: `{ basic, premium }` — друкарська помилка в premium-назві не ловиться.
- AC13 → later, екрани раунду під AC5 `· own` — ac-status не має ставити галочку AC13, поки password/issue-create/admin не зроблені.
- e2e to check — лише `lead-feed-smoke` (стара картка монтує змінений `app-lead-detail`, shell — `app-notices`; Page Object `leads-feed.page.ts` отримує додатковий локатор); auto-match/coupon-club/homepage ділять сторінку, але не торкаються зміненого.

### Risks
- Спрайт росте: на гілці 179 359 Б (305 символів) + ~40–70 КБ за варіантом (б) (оцінка за 1833 рядками; варіант (в) ≈ удвічі менше); на dev — 196 413 Б (330 символів, ISTL-7702 `a9190e7b2` + ISTL-7740 `97a5e8b93`), тобто після merge-to-dev ≈ 235–265 КБ → AC2 порушується → `own`-рядок записує обидва числа (гілка і merged tree), FE-Impact — відхилення; svgo через `npx svgo@3`.
- `icons.svg` однорядковий (`wc -l` = 0): будь-яка паралельна зміна на dev — конфлікт на весь файл при `merge-to-dev.sh` (exit 3, `.worktrees/.merge/ISTL-7708.conflicts/`); розв'язок — об'єднання символів (наші 51–63 + 26 з 7702/7740), потім `node scripts/check-icons.mjs` на merged tree — 0 дублів.
- Hot (origin/dev vs main): `leads-list.component.scss` (hot:613 — ми видаляємо :593-606 → конфлікт регіону можливий, `merge-to-dev.sh`), `premium-welcome.component.{html,scss,ts}` (видалені на dev `984b3c1bf` — варіант (а) OQ2 знімає конфлікт, варіант (б) дає modify/delete, беремо dev-бік), `game-mode-lead-card.component.html` (hot:101 — не чіпаємо, але монтує наш lead-detail), `filters.component.html` (hot:139 — чіпаємо лише `.ts`), `check-icons.mjs` (hot — наш же файл р.1).
- DB (`stl-dev.leads`, 300 останніх visible/published): поля `goal, listed, zip, multifamily, sell_fast, year` ×300, `repairs` 298, `occupied`/`square` 291, `owned_years` 287, `bedrooms`/`bathrooms` 224, `lot_size` 8, `asking_price` 4, `owner` 4 — прод може нести поля, яких на dev нема (`arv`, `mortgage`, `move_date`…) → варіант (в) ризикує порожньою іконкою в проді; `lead_params` на dev — 1 документ (`multifamily`), його `icon`-рядок BE lead-detail не читає.
- Game Mode — лише `ilya-wholesaler@` (shared dev data, Game Mode ON) → рядок `verify·manual`; стара картка для залогіненого — за `growthBookService.leadRedesign()`, але гість бачить її завжди (`leads-list.component.ts:203-206`) → e2e як гість; які саме поля покаже перша картка — shared data, тому Then лише «всі фрагменти резолвляться».
- `check-icons` «unused»: premium-символи використані лише через літерали мапи (`stringLiterals`, `check-icons.mjs:98-100`) — якщо мапа неповна, скрипт падає на (b); це бажано, але Implement має тримати мапу і спрайт синхронними. Значення `DETAIL_ICON_FIELD` (`game-mode.constants.ts:19-37`) тепер не збігаються з id спрайта — вони ключі мапи; поле без запису → порожня іконка в Game Mode, звідси unit-рядок на покриття мапи.
- `check-icons` і зв'язані `[name]`: будь-який літерал у виразі `[name]="…"` стає посиланням (`check-icons.mjs:83-86`) — Implement не додає нових тернарників/порівнянь у `[name]` (leads-filters — через метод, lead-detail — через `computed()`), інакше AC4 падає з unresolved.
- `IconComponent` усередині NgModule `imports` (Notice/CompingGet/CompingService/LeadsFilters) — standalone в NgModule дозволено; `IconComponent` вже так живе в `filters.component.ts:62`.
- `ILeadFormField.field` без типу-юніону (`leads.service.ts:212-218`) — мапа індексується `string`, невідоме поле → `null` → іконки нема (як сьогодні, коли `@if`-ланцюг не збігається).
- comping-чанк може не зменшитися (шаблон у батьківському main.routes) — тоді `compare.md` пояснює, де лежав `SvgIconsComponent` у `before` (колонка Names), і FE-Impact пише «без змін, причина», а не «менший»; `perf.sh` зараз не має чисел по чанках — крок 14 робиться до `before`, інакше `before` доведеться знімати двічі.

### Measurement
measure: needed — AC11 вимагає чисел до/після по чанках; `SvgIconsComponent` живе в лінивому чанку main.routes (`MainComponent` — `app-routing.module.ts:17` `loadChildren`, `main.routes.ts:12,19`; `NoticesModule` `main.component.ts:90`) і в comping (`comping-get.module.ts:23`, `comping-service.module.ts:9`), не в initial
modules: bundle (ліниві чанки за Names після кроку 14: main.routes, comping; leads-filters — відсутній; subscription2; initial — контроль)
routes: n/a — лише bundle, без vitals/net (зміна не торкається main-thread чи 3p-скриптів); контроль — initial bundle, який не має зрушити
expect: lazy total −10…−25 КБ gz, майже весь виграш у чанку main.routes (скомпільований шаблон ~70 svg); comping — у межах шуму або невелике зменшення (шаблон, імовірно, у батьківському чанку — `before` покаже); initial — без змін; leads-filters — чанка нема в обох stats; subscription2 — у межах шуму

### BDD Scenarios + Spec map

Сценарії і spec map → work/ISTL-7708/scenarios.md


### Open questions (block implementation until answered)
- [x] Dmytro Ovcharenko (reporter) · lead-detail: ваше правило «In lead-detail-old do a mechanical replacement only, so the component keeps compiling — do not touch the old card beyond that» (Dmytro Ovcharenko, 2026-09-29, ticket.md:81) і «Only 8 names are actually used» (ticket.md:40). Код показує інше: `app-lead-detail` монтує не лише стара картка (`leads-list.component.html:57`; гість бачить її завжди, `leads-list.component.ts:203-206`), а й живий Game Mode (`game-mode-lead-card.component.html:25,32`, усі користувачі в Game Mode; living spec «Game Mode page shows no empty icon») і апсел чекауту/сайдбар signup (`upsell-lead-params.component.ts:8`), а назви приходять динамічно (`[name]="detail().field"`, `[premium]`): малюнків полів у спрайті нема (`year`, `goal`, `sell_fast`… — grep `icons.svg` → 0), а `bedrooms`/`bathrooms` там уже є, але з іншим 18px-малюнком для More Filters (`filters-more.component.html:510,527`) — тому символи полів ліда отримують id `lead-<поле>` / `lead-<поле>-premium`, щоб More Filters лишився як є, а назви були kebab-case для check-icons (`check-icons.mjs:53`). Приклад: Game Mode, права колонка «Bedrooms / Year Built» — сьогодні коричневі іконки; (а) механічно, як написано → порожні 25px-квадрати в Game Mode, старій картці й апселі до кроку 5 (жодна назва поля не збігається з id спрайта); (б) рекомендую: усі малюнки, які ці споживачі можуть запросити (33 сірих + 18 premium = 51 символ `lead-*`), мапа `LEAD_DETAIL_ICON` + `iconName = computed()` у lead-detail (≈6 рядків понад механічну заміну, стара картка візуально як сьогодні), спрайт +≈40–70 КБ понад AC2; (в) лише поля з dev-DB (15 у 300 останніх лідів) + Game Mode = 29 символів — менший спрайт, але поле, якого на dev нема, у проді лишиться без іконки. → **plan gate: (б) усі 51 символ `lead-*`**
- [x] Dmytro Ovcharenko (reporter) · premium-welcome: ваше правило «premium2/premium-welcome — dead, removed by ISTL-7711; do not rework it here» (ticket.md:151). ISTL-7711 уже на origin/dev і видалив папку `src/app/pages/premium2/premium-welcome/` (`984b3c1bf [ISTL-7711] refactor(cleanup): delete unreachable components`); гілка 7708 іде від main, де папка ще є і без svg-icons не компілюється; у гілці її ніхто не імпортує (grep `PremiumWelcomeComponent|app-premium-welcome` → лише власні файли). (а) рекомендую: видалити ту саму папку і в 7708 — кінцевий стан той самий, що на dev, merge-to-dev без modify/delete-конфлікту, жодного «rework» (приклад: на dev після мержу папки нема в обох випадках); (б) механічна заміна 6 рядків html/ts/scss — на merge-to-dev modify/delete-конфлікт, береться dev-бік, тобто заміна викидається; (в) не чіпати — AC5 не закривається (папка не компілюється). → **plan gate: (а) видалити папку, як на dev**
- [x] Домен e2e-тесту для `/comping` (Hard rule 6): у реєстрі (`e2e-tests/scripts/test-id-registry.json`) є домени `LEADFEED`, `GUESTBUY` і група `PAGE`, домену `COMPING` нема; рекомендую `UI-LEADFEED-PAGE-NN` (як UI-LEADFEED-PAGE-01 р.1, ваше рішення 2026-10-14) чи назвати новий домен `COMPING`? Гостьовий тест старої картки — `UI-LEADFEED-PAGE-NN` без нової лексики. → **plan gate: `UI-LEADFEED-PAGE-NN`**
- [x] Dmytro Ovcharenko (reporter) · AC2: ваше правило «ls -l src/assets/icons — the whole set is 120–180 KB» (ticket.md:318, 2026-09-29). Факти: спрайт гілки після р.1 — 179 359 Б (305 символів, у межах); на origin/dev — 196 413 Б (330 символів) через символи ISTL-7702/7740, не через цей тікет; після кроку 2 dev матиме ≈196 413 + 40–70 КБ (варіант б) ≈ 235–265 КБ, або ≈ +20–35 КБ за варіантом (в). (а) рекомендую: правило 120–180 КБ лишається, living spec не змінює межу, раунд записує обидва числа (гілка і merged tree) і фіксує перевищення як відхилення у FE-Impact, доки кроки 3–5 (мінус FA/mat-icon-символи, svgo) не повернуть розмір у межі — приклад: у тікеті рядок «icons.svg: гілка 2xx xxx Б, dev після мержу 2xx xxx Б, норма 180 КБ — порушено до кроку 5»; (б) прийняти нову стелю 256 КБ (262 144 Б) у living spec — перевірка «≤ 262 144» проходить уже зараз, але правило AC2 переписується. → **plan gate: (а) лишити 180 КБ, відхилення в FE-Impact**

## Brief

- **Orientation:** `work/ISTL-7708/research.md` — `digest` (що людина схвалила на Research) · `user-context` (рішення: крок 2 окремо · FA повністю пізніше · lint warn). Раунд 1 — `.claude/history/ISTL-7708/r1/`.
- **Binding rules:** `rules/angular-conventions.md` · `rules/typescript.md` · `rules/async-signals.md` · `rules/forms-data.md` · `rules/component-patterns.md` · `rules/accessibility.md` · `rules/naming-structure.md` · `rules/scss-bem.md` · `rules/figma.md` · `rules/domain-knowledge.md` (lead-detail) · `rules/e2e-repo.md` · `rules/measurement.md` · `rules/os-internals.md` (крок 14, `.claude/scripts/perf/`) · `rules/verify-design.md` · `rules/tdd-bdd.md`.

### Index

Scope: step 1 is merged (PR #922), so this map covers steps 2–6 against the worktree. Index rows are from origin/main; line numbers were confirmed in the worktree. The ticket's FA and mat-icon totals were not re-counted here.

**Step 2: app-svg-icons (in scope this round)**
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/svg-icons/svg-icons.component.ts:10 — SvgIconsComponent, selector `app-svg-icons`, to delete
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/svg-icons/svg-icons.component.html:1 — 1833-line template, ~70 `@if (name() === …)` branches
- same html: :1080 success, :1092 norm, :1104 warn, :1116 error, :1128 close-icon, :1549 input-radar, :1579 input-sale-date-range, :1619 input-bedrooms, :1638 input-bathrooms, :1667 input-square, :1687 input-year, :446/:465 year (premium variants)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/svg-icons/svg-icons.module.ts:6 — SvgIconsModule, to delete
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/svg-icons/svg-icons.component.scss — styles, to delete
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/leads-filters/leads-filters.component.html:748 — app-svg-icons (multi-line, field icons)
- same html:840 — `<app-svg-icons name="year" />`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/leads-filters/leads-filters.module.ts:26,42 — SvgIconsModule import and array entry
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/notices/notice/notice.component.html:8,11,14,17,130 — success / norm / warn / error / close-icon (the ticket's list of 8 names omits norm, warn, error, close-icon)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/notices/notice/notice.module.ts:8,15 — SvgIconsModule import
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/notices/notice/notice.component.scss:190–209 — `::ng-deep app-svg-icons` selectors
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/subscription2/subscription2-notification/subscription2-notification.component.html:2 — name="success"
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/comping/comping-get/comping-get.component.html:120,139,157,176,194,213 — input-radar, input-bedrooms, input-bathrooms, input-square, input-sale-date-range, input-year (all `stl-input-icon`)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/comping/comping-get/comping-get.module.ts:11,23 — SvgIconsModule import
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/comping/comping-service/comping-service.component.html:4 — `[name]="service?.icon"` (dynamic, names not enumerated)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/comping/comping-service/comping-service.module.ts:4,9 — SvgIconsModule import
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/lead-components/lead-details-old/lead-detail/lead-detail.component.html:8 — `[name]="detail().field"`, old card, mechanical swap only
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/lead-components/lead-details-old/lead-detail/lead-detail.component.ts:4,8 — SvgIconsModule import
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/premium2/premium-welcome/premium-welcome.component.html:14 — dynamic `[name]="detail.field"`, dead, out of scope
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/premium2/premium-welcome/premium-welcome.component.ts:7,13 — SvgIconsModule import
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/search-filters/components/filters/filters.component.ts:15,65 — SvgIconsModule imported, no app-svg-icons in its template per grep, so likely an unused import (NG8113 candidate)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/stl-select/stl-select.component.scss:41 — `::ng-deep app-svg-icons`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/leads/leads-list/leads-list.component.scss:593–603 — `::ng-deep app-svg-icons` bookmark rules
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/subscription-elite/subscription-elite-single/subscription-elite-welcome/subscription-elite-welcome.component.scss:41,46,77 — app-svg-icons selectors
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/premium2/premium-welcome/premium-welcome.component.scss:41,46,77 — app-svg-icons selectors, dead component
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/game-mode/models/game-mode.constants.ts:33 — comment mentioning app-svg-icons (comment only)

**Current icon target (done in step 1)**
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/icon.component.ts:5–15 — IconComponent `app-icon`; `name` and `size` inputs; `url = spriteUrl#name`; no `file` input
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/icon.component.html and .scss — template and styles
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/icon.component.spec.ts — spec
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/svg-url.d.ts — typing for the sprite import
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/assets/icons/icons.svg — the single sprite (196 KB per research)
- IconComponent is imported by dozens of standalone components; the full list is `claude-db.sh uses IconComponent`

**Step 3: mat-icon and Material Icons link**
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/index.html:71 — Material Icons `<link>` (ticket said :79; shifted)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/chat/chat.component.html:1 — `<mat-icon>`; chat.module.ts:2 imports MatIconModule
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/clipboard-copy-button/clipboard-copy-button.component.html:1 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/modals/info/info.component.html:2 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/modals/exit-intent-dialog/exit-intent-dialog.component.html:2 — `<mat-icon>`, dead, to delete
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/tag-add/tag-add.component.html:1 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/leads-filters/leads-filters.component.html:1 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/auth/new-password/new-password.component.html:2 — `<mat-icon>` (password eye toggle)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/set-password/set-password.component.html:1 and first-time-set-password/first-time-set-password.component.html:1 and coupon-club-set-password/coupon-club-set-password.component.html:1 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/profile/pages/account/components/account-password/change-password/change-password.component.html:1 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/issue-create/components/issue-create-select-category/issue-create-select-category.component.html:1 — `<mat-icon>` with dynamic category icon
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/issue-create/components/issue-create-help-card/issue-create-help-card.component.html:3 and issue-create-refund-banner/issue-create-refund-banner.component.html:3 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/coupon-club/legacy/variant-a/coupon-club-variant-a.component.html:8 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/coupon-club-checkout/components/coupon-club-checkout-b/coupon-club-checkout-b.component.html:1 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/profile/pages/integrations/zapier/zapier.component.html:2 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/webview/buy-premium-details/buy-premium-details.component.html:2 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/closer-program/closer-program-config/closer-program-submission/closer-program-submission.component.html:2 and closer-program-choose-lead/closer-program-choose-lead.component.html:1 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/admin/settings/autorefund-settings/autorefund-settings.component.html:8 — `<mat-icon>` (admin)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/admin/users-selections/users-selection/users-selection.component.html:5 — `<mat-icon>` (admin, on the ISTL-7705 leak list)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/admin/settings/orders-settings/orders-settings-rating/orders-settings-rating.component.html:2, admin/settings/motivated-leads-settings/motivated-leads-settings.component.html:1, admin/upsales-list/upsale-edit/upsale-edit.component.html:2, admin/lead-hub/lead-hub-edit/lead-hub-edit.component.html:1 — `<mat-icon>` (admin)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/property-single/property-single-countdown/deal-deadline-dialog/deal-deadline-dialog.component.html:3 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/components/deal-marketplace-filter/deal-marketplace-filter.component.html:1, property-sent-inquiry-modal/property-sent-inquiry-modal.component.html:1, buyers-modal/buyer-exports-modal/bayers-export-modal-error/bayers-export-modal-error.component.html:1, prorepties-list/property-create/property-create-general-info/property-create-general-info.component.html:1 — `<mat-icon>`
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/notifications/components/notification/notification.component.ts:2 and notification-container.component.ts:2 — MatIconModule imports with no template hit (candidates to drop)
- issue-create-store (`SUBSCRIPTION_TYPE_ICONS`) at /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/issue-create/enums/subscription-type.enum.ts (index const row) — dynamic mat-icon names, not yet re-read

**Step 4 and 5: FontAwesome**
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/index.html:78 — `assets/fontawesome/css/all.min.css` link (ticket said :84–89)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/styles.scss:461 — `content: '\f10d'` (blockquote:before)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/styles.scss:1765 — `content: '\f058'` (subscription-description li:before)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/styles.scss:1132,1136 — `.fa-sort-down` / `.fa-sort-up` in `.table__sort`; not in the ticket's list
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/learning/learning.component.scss:35 — `content: "\f00c"` (learning-start__adv li:before)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/assets/fontawesome — self-hosted font, css and webfonts (ticket: 76 KB)
- FA classes: ticket says 569 uses in 158 files, including 92 pages/admin files and the 6 `*-old` lead-card files; not re-counted here

**Step 6: lint and conventions**
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/eslint.config.js — no `<svg>` or `file=` rule yet (per ticket; not re-checked)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/CLAUDE.md — Gotcha 18 covers @fortawesome; icon convention to add under Component Conventions (not re-read)
- Inline `<svg>` in templates: 203 across 85 html files per ticket (not re-counted)

### Тести поруч

#### Unit

Spec map for steps 2–6 in the ISTL-7708 worktree. Five source files have specs; the rest have none. Specs were read for titles and fakes only, and specs that render templates are noted where that matters.

### 1. IconComponent (step 1 target)
**Source:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/icon.component.ts`
**Spec:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/icon.component.spec.ts`
- :17 `IconComponent` → :19 given name `wallet` → `<use>` href ends `icons…svg#wallet`
- :27 given name `wallet` → href has no `?ts=`/`?v=` and the sprite stem is `icons*.svg`
- :41 given a `file` input is set → throws NG0303 (`errorOnUnknownProperties` at :42)
- :51 given no size → svg width/height `24`
- :60 given `size: 16` → svg width/height `16`
- :71 given rendered → svg `aria-hidden="true"`, `focusable="false"`
- Fakes: none. Real component via `render` from `@testing-library/angular` (:2, :20). Local helper `useHref` at :7-15.
- Living specs citing it: none.

### 2. FiltersComponent (SvgIconsModule import at ts:15, :65; no `app-svg-icons` in its template)
**Source:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/search-filters/components/filters/filters.component.ts`
**Spec:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/search-filters/components/filters/filters.component.spec.ts` (root describe :407)
- Fakes: `FakeIstlSelectComponent` :51-90 (CVA stub for `istl-select`); `FakeFiltersMoreComponent` :92-108 (`app-filters-more`); `makeStore()` :172-199 (typed `Pick<SearchFiltersStore>`); `CitiesServiceFake` :129-131; `UserStoreFakeForRealStore` :113-117 and `GrowthBookServiceFakeForRealStore` :122-127 (comments at :110-121 say the real store is used in the badge block).
- :409 cache incomplete → fetches the full county list, not the poisoned cache
- :432 cache complete → options built from cache, no request
- :453 saved restore with raw `county_slugs` string → unioned into state-narrowed options
- :477 full county fetch fails → no throw, options unchanged
- :524 selected filter → "All filters" badge carries the count
- :535 nothing selected → no badge element
- :545 desktop and mobile grids → same badge number
- :560 each "All filters" button → wrapped in `filters-more-control`
- :574 badge → sibling of button, not descendant
- :596 aria-label → "All filters" at zero, "All filters, N selected" otherwise
- :616 buyer orders → Status chip dropped from top bar; :623 also from mobile row
- :631 admin orders → Status chip kept
- :662 county keyed by id, single-select → option value is id
- :693 county keyed by slug, multi-select → option value is slug
- :726 ZIP mode off, State parked → State select shown again in both grids
- :760 ZIP mode on → State hidden, Status kept; restored when mode is off
- :780 mode off → State kept
- :802 issues entity → fetches issue entities once; Product Category value=name
- :843 leads entity → never fetches issue entities
- :870 lead-hub → fetches hub types once
- :912 non-lead-hub → never fetches hub types
- :930 deep-linked hub type outside list → survives in options
- :977 no `issues_list` credential → no All filters button on either bar
- :990 phone without credential → all desktop quick filters in mobile bar
- :1007 `issues_list` admin → desktop and mobile All filters buttons render
- Living specs citing it: `.claude/specs/search-filters/spec.md` :92, :878, :943, :1246, :1303, :1356, :1376, :1451, :1532

### 3. LeadsFiltersComponent (SvgIconsModule at module.ts :26, :42; template :1, :748, :840)
**Source:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/leads-filters/leads-filters.component.ts`
**Spec:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/leads-filters/leads-filters.component.spec.ts`
- :122 describe; :124 given `getCounty()` over an incomplete cache → warms via `getCountiesAndSetCache`, never `getCounties` (:140-141)
- :146 given `onSearch()` over an incomplete cache → warms via full fetch before `onFilterBy` (title read; body :147+ not read)
- Fakes: `createComponent` :72-120 does `new LeadsFiltersComponent(...)` inside `TestBed.runInInjectionContext`. `CitiesServiceFake` :23-28 (`Mocked<Pick<…>>`). Nine other collaborators are `{} as EmptyFake<T>` :86-100. `SettingsService.getEnumsCache` :73-75. `ScrollService.saveScrollPosition` :94.
- No template is rendered, so html and module changes are not exercised by this spec.
- Living specs citing it: `.claude/specs/search-filters/spec.md:878` (ISTL-7527)

### 4. LeadHubEditComponent (mat-icon at html:1)
**Spec:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/admin/lead-hub/lead-hub-edit/lead-hub-edit.component.spec.ts`
- :113 describe "Postpone (ISTL-7628)"
- :119 given invalid form → highlights form, sends nothing
- :133 confirm → asks with the form's state, not the stored lead's
- :146 confirm → saves form, postpones with reviewer choices, emits queued lead
- :167 confirm declined → no save, no postpone
- :179 backend 200 with rejected lead → stays open as rejected, not reported postponed
- :198 request fails → shows backend message, releases loaders
- :216 non-JSON error body → generic message
- :228 save fails → stops before postpone
- Fakes: template replaced with `''` (:77). `LeadsService` `Mocked<Pick<'update'|'postpone'>>` (:29, :44-47). `SettingsService` (:30-31, :48-54). `MatDialog.open` → `afterClosed` of `confirm` (:55-57). `Router.navigate` (:58). `UserStore` signal (:59-60). Categories, Cities, Messenger, Orders, Dialog as `{}` (:70-74).
- The template is not rendered, so the mat-icon at html:1 is not exercised.
- Living specs citing it: none.

### 5. CloserProgramChooseLeadComponent (mat-icon at html:1)
**Spec:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/closer-program/closer-program-config/closer-program-choose-lead/closer-program-choose-lead.component.spec.ts`
- :102 describe "Selected lead label survives virtual-scroll unload"; :104 given 13 orders and `selectOrder(index 11)` → combobox shows "Synthetic Lead 11", not the placeholder
- :129 describe "Reopen scrolls to the selected lead"; :131 given selection at index 11 → viewport scrolls to index 11 (body :131-140+)
- Fakes: `CloserProgramService` `Mocked<Pick<'getEligibleOrders'>>` (:20, :74-80). Real `CloserProgramStore` provided (:78). `DialogService` as `{}` (:83). `SettingsService.getSettingsCacheValue` (:86-91). `Element.prototype.scrollTo` stubbed (:96-100).
- Renders the real template via `render` (:75), so the mat-icon at html:1 is in the rendered tree.
- Living specs citing it: `.claude/specs/choose-lead-select/spec.md:27`, `:47` (ISTL-7629)

### 6. IssueCreateStore (SUBSCRIPTION_TYPE_ICONS lookup)
**Source:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/issue-create/issue-create.store.ts:116`; constant at `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/issue-create/enums/subscription-type.enum.ts:15`
- none. No store spec. The issue-create specs are `components/issue-create-choose-lead/…spec.ts` and `features/orders.feature.spec.ts`.

### 7. No unit spec (`none`)
Each file's spec pattern matched nothing.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/svg-icons/` (ts, html, module.ts, scss): none
- `…/shared/components/notices/notice/` (html, module.ts, scss): none
- `…/pages/subscription2/subscription2-notification/subscription2-notification.component.html`: none
- `…/pages/comping/comping-get/` (html, module.ts): none
- `…/pages/comping/comping-service/` (html, module.ts): none
- `…/shared/components/lead-components/lead-details-old/lead-detail/` (ts, html): none
- `…/pages/premium2/premium-welcome/` (ts, html, scss): none
- `…/shared/components/stl-select/stl-select.component.scss`: none
- `…/pages/leads/leads-list/leads-list.component.scss`: none (only the nested `partnership-manager-banner` spec exists)
- `…/subscription-elite-welcome/…scss`: none
- `…/modules/game-mode/models/game-mode.constants.ts`: none
- `…/shared/components/chat/` (html, module.ts): none
- `…/shared/components/clipboard-copy-button/…html`: none
- `…/shared/components/modals/info/info.component.html`: none
- `…/shared/components/modals/exit-intent-dialog/…html`: none
- `…/shared/components/tag-add/tag-add.component.html`: none
- `…/pages/auth/new-password/new-password.component.html`: none
- `…/pages/set-password/`, `…/first-time-set-password/`, `…/coupon-club-set-password/` (html): none
- `…/pages/profile/pages/account/components/account-password/change-password/…html`: none
- `…/pages/issue-create/components/` select-category, help-card, refund-banner (html): none
- `…/pages/coupon-club/legacy/variant-a/…html`: none
- `…/pages/coupon-club-checkout/components/coupon-club-checkout-b/…html`: none
- `…/pages/profile/pages/integrations/zapier/zapier.component.html`: none
- `…/pages/webview/buy-premium-details/…html`: none
- `…/pages/closer-program/closer-program-config/closer-program-submission/…html`: none
- `…/pages/admin/settings/autorefund-settings/`, `orders-settings-rating/`, `motivated-leads-settings/` (html): none
- `…/pages/admin/upsales-list/upsale-edit/…html`: none
- `…/pages/admin/users-selections/users-selection/…html`: none
- `…/modules/properties/pages/property-single/property-single-countdown/deal-deadline-dialog/…html`: none
- `…/modules/properties/components/deal-marketplace-filter/`, `property-sent-inquiry-modal/`, `buyers-modal/buyer-exports-modal/bayers-export-modal-error/`, `prorepties-list/property-create/property-create-general-info/` (html): none
- `…/modules/notifications/components/notification/notification.component.ts` and `notification-container.component.ts`: none

### 8. Specs outside the map that pin icon markup (cross-cutting, for step 2)
- `…/core/components/sidebar/sidebar-menu/sidebar-menu.component.spec.ts:118-121`: asserts the `svg use` href matches `icons…svg#issue-create`. Cited by `.claude/specs/sidebar-support-menu/spec.md:16`, `:34`, `:49`, `:59`, `:69`.
- `…/pages/leads/leads-list/partnership-manager-banner/partnership-manager-banner.component.spec.ts:123-140`: `app-icon` hosts render settings, file-text and target from the sprite. Cited by `.claude/specs/partnership-manager-banner/spec.md` (ISTL-7546, multiple).
- `…/modules/search-filters/search-filters.component.spec.ts:96-100, :187`: `FakeIconComponent` replaces `IconComponent`.
- `…/pages/game-mode/game-mode-crm/game-mode-crm.component.spec.ts:279`: `app-icon` stub.

#### e2e

**Bases:** e2e = `/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/` (rows are relative to it); FE = `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/` (FE rows are absolute-relative to it).

**Selector → e2e reach (ticket's FE surfaces)**
- `app-icon[name=password-straightness-good|bad]`: read at `pages/common/app-password-straightness.ts:31,36`. No FE file renders a password-straightness component (`git grep straightness-` in FE src is empty). Used by `pages/registration/step-2-create-password.step.ts:20`, reached by `tests/ISTL/UI/Registration/registration.spec.ts:33` (UI-REGISTRATION-FLOW-01). The straightness getters are never called by a spec, so this selector targets nothing.
- Shared `button.input__eye` (FE `src/app/shared/ui/input/input.component.html:24`, icons `show-password`/`hide-password` at :26,:29): `pages/common/app-input.ts:23,26-39`. Login field `pages/login/login.page.ts:28` → `tests/ISTL/UI/Log in - Log out.spec.ts:26,35,80` (visible, fill, validation). No spec toggles the eye.
- `mat-icon` visibility toggle in `src/app/pages/auth/new-password/new-password.component.html:934,956`: no test reaches it (no auth/new-password page object).
- `app-subscription2-view` (FE `src/app/pages/subscription2/subscription2-view/subscription2-view.component.ts:37`): `pages/auto-match/auto-match.page.ts:38,40` → `tests/ISTL/UI/Auto-Match/auto-match-smoke.spec.ts:16` (UI-AUTOMATCH-FLOW-01): login, open Auto-Match, run wizard (state/county, lead params, budget), pay with test Visa, asserts active program card or view visible (:39-42).
- `app-subscription2-notification` (name="success"): no test reaches it.
- `app-coupon-club`, `app-coupon-club-success` (FE `coupon-club-success.component.html:59` "Maybe later"): `pages/coupon-club/coupon-club.page.ts:22,26,27,34` → `tests/ISTL/UI/Coupon Club/coupon-club-smoke.spec.ts:16` (UI-COUPON_CLUB-FLOW-01): monthly plan purchase, asserts success dialog and "Maybe later" visible (:35-38). Which variant renders at `/coupon-club` is not checked, so the `mat-icon` sites in variant-a and checkout-b are unconfirmed.
- Leads list filters: `app-search-filters>section` (`pages/shared-sections/leads-list/leads-list.section.ts:14`), `app-filters-search`, `app-filters`, `app-filters-bottom` (`search-filters.section.ts:13-15`); `istl-select[formcontrolname="status"]` (:56), `istl-select[placeholder="Sort by"]` (:80). FE owners: `src/app/modules/search-filters/search-filters.component.ts:50`, `components/filters/filters.component.ts:58`, `components/filters-bottom/filters-bottom.component.ts:36`. Reached by UI-HOMEPAGE-READ-01 (`tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:7`, soft visibility asserts at :36-50).
- Ticket's `app-leads-filters` (leads-filters.component.html:748,840 app-svg-icons): `LeadsFiltersModule` has 0 references in claude-db, so no route renders it. No test reaches it.
- Lead cards: `app-lead-card, app-lead-item` (`pages/lead-feed/leads-feed.page.ts:21`); `app-lead-status>div.lead-status`, `app-lead-date p.lead-date__value`, `app-lead-buy-button>*`, `app-lead-city>h2` (`pages/shared-sections/leads-list/leads.section.ts:30-33`). FE: `src/app/pages/leads/leads-list/lead-card-old/lead-card-old.component.ts:86`, `.../lead-item/lead-item.component.ts:54`. Reached by UI-HOMEPAGE-READ-01 (`homepage-ui-elements.spec.ts:66-70`) and UI-LEADFEED-FLOW-01 (`tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16`, card and Buy visible at :36,:38).
- `app-lead-detail` (ticket's `lead-detail.component.html:8`): no e2e selector. Whether a test reaches it through `lead-card-old` is not checked.
- Lead checkout set-password: `app-lead-checkout-set-password-step`, `app-input[label="Password"]` (`pages/lead-feed/lead-checkout.dialog.ts:59,61`) → `tests/ISTL/UI/Guest Buy/guest-buy-smoke.spec.ts:17` (UI-GUESTBUY-FLOW-01, `setPasswordAndContinue` at :54). Lands in the app after setting a password (:57).
- `i.fa-times` (`pages/users/user-edit.dialog.ts:13`): FE counterpart `src/app/pages/admin/users/users-edit/users-edit.component.html:10`. `UserEditDialog` is only built in `pages/users/users.page.ts:16`; no spec uses it. No test reaches it.
- No test reaches: notice, comping-get (`stl-input-icon`), comping-service, issue-create, closer-program, set-password, first-time/change-password, zapier, chat, tag-add, clipboard, premium-welcome, admin pages. Greps for each return nothing.
- No `data-testid`, `getByTestId` or `data-test*` appears anywhere in `pages/`. Locators are tags, roles, labels and text.

**Test-id vocabulary** (`scripts/test-id-registry.json`)
- Grammar: line 2, `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.
- Domains :3-31. Fits: LEADFEED :25, LEAD_SRCH :9, LEAD_SAVED_FILTER :13, COUPON_CLUB :17, AUTOMATCH :29, GUESTBUY :30, LOGIN :27, REGISTRATION :26, HOMEPAGE :28, AUTH :19, SUBSCRIPTION :22.
- Groups :32-46. Fits: FLOW :45, PAGE :41, READ :34, SEARCH :39, FILTER :40, ACTION :38, SEC :42.
- Existing UI ids: GUESTBUY :383; COUPON_CLUB :1883; LEADFEED :1895, :1901; AUTOMATCH :1907; REGISTRATION :1913; LOGIN :1919, :1925, :1931. The homepage id UI-HOMEPAGE-READ-01 is in the spec, not the registry list shown.

**API-client builders** (`utils/clients/http/ispeedtolead/routes/api/`)
- Coupon clubs: `coupon-clubs/coupon-clubs.ts:55` startCouponClub (impl :128), :45 createCouponClub. Body `coupon-clubs/requests.ts:17` CreateCouponClubBody (card, plan, active?). `requests.ts:24-28` UpdateCouponClubBody carries both `card` and `stripe_card`.
- Registration: `auth/registration/registration.ts:27` registerUser; body `auth/registration/requests.ts:1-8` (phone, email, password, name, surname, ph_consent). Helper `utils/helpers/playwright-api-client.helper.ts:66`.
- Subscriptions: `subscriptions/subscriptions.ts:62` createSubscription, :94 startSubscription, :51 getMySubscriptions. Body `subscriptions/requests.ts:43` CreateSubscriptionBody.
- User filters: `user-filters/user-filters.ts:60` createUserFilter, :67 updateUserFilterById. Body `user-filters/requests.ts:29` CreateUserFilterBody.
- Leads: `leads/leads.ts:62-66` getAllLeads, getPublicLeads, getLeadById. No create-lead builder; leads are seeded through the Mongo client (`utils/clients/database/mongo/services/`).
- Not checked: which body fields the FE sends that these types lack. Mongo seeding was not traced.

