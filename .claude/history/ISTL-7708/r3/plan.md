## Plan: ISTL-7708 · раунд 3 — крок 3: `<mat-icon>` → `<app-icon>`, без Material Icons `<link>`

### Scope
- Files to modify:
  - `src/assets/icons/icons.svg` — +4 символи: `eye-off` (Material Symbols Rounded, Filled — та сама родина, що наявний `eye`), `dollar-sign`, `arrow-up`, `compass` (Lucide), svgo, `viewBox="0 0 24 24"`, `currentColor`
  - `scripts/check-icons.mjs:55-62` — прибрати `issue-category.enum.ts` з `NON_SPRITE_CONFIG_FILES`, оновити коментар :52
  - `src/app/shared/ui/icon/password-eye-icon.ts` (новий) — мапа `PASSWORD_EYE_ICON` + `passwordEyeIcon(hidden)`
  - `src/index.html:70-71` — видалити `<link href="https://fonts.googleapis.com/icon?family=Material+Icons">` і коментар про нього
  - 30 шаблонів із `<mat-icon>` (повний список у кроках 6–10) + їхні `.ts` / `.module.ts` (36 місць імпорту `MatIconModule`) — `IconComponent` з `@ui/icon/icon.component`
  - 25 шаблонів із `<ngx-mat-select-search>` (32 елементи; список у кроці 11) — проєкція `<app-icon ngxMatSelectSearchClear name="x" />` + `IconComponent` у їхніх хостах; `top-up-balance-list-add.component.ts:28,44` додатково `MatSelectSearchClearDirective`
  - `src/app/pages/coupon-club-checkout/components/coupon-club-checkout-b/coupon-club-checkout-b.component.html:2` — `<ng-template matStepperIcon="done">` зі спрайтовим `check`
  - 9 SCSS із селекторами `mat-icon` / `.mat-icon`: `bayers-export-modal-error.component.scss:4`, `deal-deadline-dialog.component.scss:108-122`, `coupon-club-variant-a.component.scss:292,498-502,530-532`, `issue-create-help-card.component.scss:24-28,70-75`, `issue-create-refund-banner.component.scss:27-40`, `issue-create-select-category.component.scss:47-49,67-72`, `buy-premium-details.component.scss:12-17`, `info.component.scss:12-17`, `tag-add.component.scss:9-16`
  - `src/app/pages/issue-create/enums/issue-category.enum.ts:21,27,33,39,45` — імена символів спрайта
  - `src/app/pages/profile/pages/account/components/account-password/change-password/change-password.component.ts:60` — `hidePassword` стає `signal(true)`
  - видалити `src/app/shared/components/modals/exit-intent-dialog/` (мертвий, на dev уже видалений — `dependency-hygiene/spec.md:23`)
  - нові spec: `src/app/shared/ui/icon/password-eye-icon.spec.ts`, `…/change-password/change-password.component.spec.ts`, `…/issue-create-select-category/issue-create-select-category.component.spec.ts`, `src/app/shared/components/modals/info/info.component.spec.ts`
  - e2e (локально, не комітиться — review gate 2026-10-14): `e2e-tests/.worktrees/ISTL-7708/tests/ISTL/UI/LeadFeed page/app-icon-sprite.spec.ts` (+ `UI-LEADFEED-PERF-03`, розширений `ICON_ROUTES` для PAGE-01), `e2e-tests/.worktrees/ISTL-7708/pages/common/app-icon-audit.ts` (+ запис запитів до Google Fonts)
- Files to read for context: `src/app/shared/ui/icon/icon.component.{ts,html,scss}`, `src/app/shared/ui/input/input.component.html:26-29` (власний eye `show-password`/`hide-password`), `src/theme/stl-material-buttons.scss:122-128`, `src/styles.scss:1973-1978` (`.color-red`/`.color-green`), `node_modules/ngx-mat-select-search/fesm2022/ngx-mat-select-search.mjs:617` (шаблон кнопки Clear: `@if(clearIcon) <ng-content select="[ngxMatSelectSearchClear]">` інакше `<mat-icon>{{closeIcon}}</mat-icon>`), `node_modules/@angular/material/fesm2022/stepper.mjs:131-142,190` (`<mat-icon>{{_getDefaultTextForState(state)}}</mat-icon>` → `done`), `.claude/specs/icon-system/spec.md`, `.claude/specs/fonts/spec.md:7-18,37-48,122-130`, `.claude/specs/dependency-hygiene/spec.md:22-25`
- Acceptance criteria:
  - AC1 «Нуль file= на app-icon, один файл спрайта» → already true: раунд 1 (`icon-system/spec.md:32-44`, check-греп)
  - AC2 «Спрайт 120–180 КБ» → later: крок 6 (svgo + невикористані символи); норма лишається, перевищення — відхилення у FE-Impact (plan gate 2026-10-20); цей раунд додає ~1,2 КБ і записує розмір (рядок «Sprite size is recorded…»)
  - AC3 «Один запит icons.svg на сесію, без порожніх іконок» → already true: раунд 1 (`icon-system/spec.md:95-110`, локальні PERF-01/02); нові символи цього раунду доводяться під AC6 (check-icons + PAGE-01)
  - AC4 «Скрипт: кожне name= має символ, кожен символ вжито» → already true: раунд 1 (`scripts/check-icons.mjs`); цей раунд розширює його на `issue-category.enum.ts` (MODIFIED)
  - AC5 «Нуль app-svg-icons, папки нема» → already true: раунд 2 (`icon-system/spec.md:123-147`)
  - AC6 «Нуль <mat-icon> у src/app і нуль Material+Icons в index.html» → this round: 30 шаблонів + 36 імпортів + `index.html:71`, видалення `exit-intent-dialog/`; плюс лігатури, які рендерять бібліотеки без шрифту (ngx-mat-select-search Clear, MatStepper `done`) — проєкція зі спрайта
  - AC7 «/leads без fonts.googleapis.com/icon, без render-blocking Material Icons» → this round: наслідок кроку 16; доказ — локальний `UI-LEADFEED-PERF-03` + `perf.sh compare` (net/vitals)
  - AC8 «Нуль FA-класів поза -old, без assets/fontawesome» → later: кроки 4–5 (research gate 2026-10-20)
  - AC9 «Network без all.min.css / fa-solid-900.woff2» → later: крок 5
  - AC10 «Мапа fa-* → символ закомічена» → later: крок 4
  - AC11 «Чанки leads-filters, comping, subscription2 менші» → already true: раунд 2 (`icon-system/spec.md:212-221`, FE-Impact PR #938)
  - AC12 «Lint-правило на <svg> і file=, запис у CLAUDE.md» → later: крок 6 (рівень warn — research gate 2026-10-20)
  - AC13 «Смоук ключових сторінок: усі іконки з app-icon» → later: фінальний смоук після кроку 5; екрани кроку 3 (password, issue-create, clipboard-copy, property-create, admin settings, select-search, checkout B) доводяться зараз під AC6
  - AC14 «lint, test, build:prod зелені» → every commit: `fe-check.sh ISTL-7708 gate` наприкінці Implement
- Out of scope: FontAwesome (569 класів, `assets/fontawesome`, `index.html:74-81`) — кроки 4–5; lint-правило і CLAUDE.md — крок 6; `*-old` картка; `mat-icon-button` (клас кнопки, ~60 шаблонів — не ціль); 203 inline `<svg>`; коментар `ExitIntentDialogComponent` у `signup.component.ts:104-105` (на dev уже прибраний ISTL-7711, мерж візьме dev); `.autorefund-tooltip-icon`-тултіпи лишаються на `matTooltip` без змін; `@angular/material/icon` лишається в бандлі — його імпортують `ngx-mat-select-search` (`.mjs:634`) і `@angular/material/stepper` (`stepper.mjs:190`), обидва вжиті в `src/app`; стани степера `edit`/`error` (обидва кроки `[editable]="false"`, `showError` вимкнений) не рендеряться — шаблон для них не додається.

### Steps
#### Foundation
1. Додати 4 символи до `src/assets/icons/icons.svg` в кінець файлу: `eye-off` — Material Symbols Rounded, Filled, 24px «visibility_off» (та сама родина, що наявний `eye`: `<path fill="currentColor" d="M12 16q1.875 0 3.188-1.312…">`, заливний гліф Material Symbols, не Lucide); `dollar-sign`, `arrow-up`, `compass` — Lucide, `stroke="currentColor"`; усе через `npx svgo@3` разово (plan gate 2026-10-14) — `src/assets/icons/icons.svg` — єдині лігатури без аналога у спрайті (`visibility_off`, `attach_money` ×2, `arrow_upward`, `explore_nearby`); решта 17 імен + 5 з enum мапляться на наявні символи (крок 2).
2. Мапа лігатура → символ (застосовується у кроках 6–12, без окремого файла — крок 3 тікета мапу не комітить, AC10 стосується FA): `close`/`clear` → `x` · `check_circle` → `circle-check` · `info_outline` → `info` · `check` → `check` · `content_copy` → `copy` · `schedule` → `clock` · `phone` → `phone` · `mail` → `mail` · `cancel` → `x-circle` · `attach_money` → `dollar-sign` · `visibility`/`visibility_off` → `eye`/`eye-off` · `person_outline` → `user-profile` · `description` → `file-text` · `arrow_upward` → `arrow-up` · `explore_nearby` → `compass` · `settings` → `settings` · `verified_user` → `shield-check` · `add_circle` → `plus` · бібліотечні: ngx-mat-select-search `close` → `x`, MatStepper `done` → `check` · enum: `autorenew` → `refresh-cw`, `inventory_2` → `archive`, `credit_card` → `credit-card`, `settings` → `settings`, `help_outline` → `circle-question-mark` — усі цілі є в спрайті (греп `<symbol id=`), окрім 4 з кроку 1.
3. `src/app/shared/ui/icon/password-eye-icon.ts` (новий): `export const PASSWORD_EYE_ICON = { hidden: 'eye-off', visible: 'eye' } as const; export type PasswordEyeIcon = (typeof PASSWORD_EYE_ICON)[keyof typeof PASSWORD_EYE_ICON]; export const passwordEyeIcon = (hidden: boolean): PasswordEyeIcon => hidden ? PASSWORD_EYE_ICON.hidden : PASSWORD_EYE_ICON.visible` — `src/app/shared/ui/icon/` — одна мапа для 8 полів (user-context 2026-10-20: «name map like LEAD_DETAIL_ICON»); тип виводиться з мапи, літерали лише в ній; друкарську помилку у значенні ловить unit-рядок helper'а (точні значення) і spec change-password (`#eye-off` у href) — `check-icons.mjs` її не ловить: ключі `hidden`/`visible` не входять до `CONFIG_ICON_KEY` (:53), а будь-який збіжний літерал у `src/app` зараховується як вжиток (:97-99).
4. `scripts/check-icons.mjs:57-62` — прибрати `'issue-category.enum.ts'` із `NON_SPRITE_CONFIG_FILES`, у коментарі :52 прибрати «mat-icon names (snake_case)» — `scripts/check-icons.mjs` — після кроку 10 `icon:` у enum стають id спрайта, друкарська помилка мусить падати під (a).
5. Видалити `src/app/shared/components/modals/exit-intent-dialog/` (3 файли; імпортерів нема — єдина згадка класу поза папкою закоментована, `signup.component.ts:104`) — на dev папки вже нема (`dependency-hygiene/spec.md:23`: 0 хітів `ExitIntentDialogComponent` у `src/app`), як `premium-welcome` у раунді 2 (plan gate 2026-10-20); без цього AC6-греп дає 2.

#### AC6 — Нуль <mat-icon> у src/app і нуль Material+Icons в index.html
6. Статичні лігатури → `<app-icon name="…" />` за мапою кроку 2 у 23 шаблонах: `bayers-export-modal-error.component.html:3` (`info`, `[size]="70"`, клас `color-red` лишається — `styles.scss:1973`), `deal-marketplace-filter.component.html:56` (`x`), `property-sent-inquiry-modal.component.html:85` (`circle-check`), `property-create-general-info.component.html:468` (`<app-icon matSuffix name="clock" (click)="timePicker.open()">`), `autorefund-settings.component.html:4-10,18-24,32-38,50-56,64-70,82-88,95-101,111-117` (`info`, клас `autorefund-tooltip-icon` + `matTooltip` лишаються на хості), `orders-settings-rating.component.html:26,50` (`x-circle`, `plus`), `upsale-edit.component.html:259,294` (`x`), `users-selection.component.html:313,333,360,405,430` (`x`), `closer-program-choose-lead.component.html:3` (`matPrefix`, `user-profile`), `closer-program-submission.component.html:13,25` (`matPrefix`, `file-text`, `dollar-sign`), `coupon-club-variant-a.component.html:41,47,53` (`circle-check`; атрибут `color="red"` відкинути — палітри `red` у темі нема, він нічого не робив), `:95,104,113,122,131` (`dollar-sign`, `arrow-up`, `compass`, `settings`, `shield-check`, `[size]="50"` за `scss:498-502`), `issue-create-help-card.component.html:3,12,19` (`phone`, `mail`, `phone`; 24 і 20 за scss), `issue-create-refund-banner.component.html:4,14,26` (`check`, `check`, `info`, `[size]="20"`), `zapier.component.html:48,58` (`copy`), `buy-premium-details.component.html:8,12` (`circle-check`, `info`, `[size]="70"`), `chat.component.html:46` (`x`), `clipboard-copy-button.component.html:2` (`copy`), `leads-filters.component.html:85` (`x`), `info.component.html:5,8` (`info`, `circle-check`, `[size]="70"`), `tag-add.component.html:11` (`x-circle`, `[size]="18"`), `deal-deadline-dialog.component.html:36-42,71,75-81` (`clock` `[size]="20"` matPrefix; `x` `[size]="16"` matSuffix, клас `deal-deadline-dialog__form-field-clear` і `(click)` лишаються) — AC6 — кожна з 60 лігатур стає символом спрайта.
7. `lead-hub-edit.component.html:326-334`: прибрати обгортку `<mat-icon matSuffix>`, `matSuffix` переходить на `<span class="phone-help" …>?</span>` (обробники, `tabindex` без змін) — там лігатури не було, був текст «?» у Material-боксі; `.phone-help` (`scss:162-168`) уже задає 24×24.
8. Динамічне око (8 полів): у `new-password.component.ts`, `set-password.component.ts`, `first-time-set-password.component.ts`, `coupon-club-set-password.component.ts`, `coupon-club-checkout-b.component.ts`, `motivated-leads-settings.component.ts` додати `readonly eyeIcon = computed(() => passwordEyeIcon(this.hidePassword()))` (для ML-ключа — `this.hideMlKey()`), у шаблонах `new-password.component.html:934,956`, `set-password.component.html:65`, `first-time-set-password.component.html:17`, `coupon-club-set-password.component.html:17`, `coupon-club-checkout-b.component.html:53`, `motivated-leads-settings.component.html:21` — `<app-icon [name]="eyeIcon()" />` — логіка поза шаблоном (`component-patterns.md` § Keep templates thin), символи ті самі, що в тікеті (`eye-off`/`eye`, ticket.md:89).
9. `change-password.component.ts:60` — `hidePassword = true` → `readonly hidePassword = signal(true)`; `change-password.component.html:32,38,40,42` — `hidePassword()`, `(click)="hidePassword.set(!hidePassword())"`, `<app-icon [name]="eyeIcon()" />` з тим самим `computed` — єдине з 8 полів на plain-полі; без сигналу `computed` не збудувати.
10. `issue-category.enum.ts:21,27,33,39,45` — `icon:` → `refresh-cw`, `archive`, `credit-card`, `settings`, `circle-question-mark`; `issue-create-select-category.component.html:16` — `<app-icon [name]="category.icon" [size]="20" />` — enum і є мапою категорій; після кроку 4 скрипт її перевіряє.
11. Кнопка Clear у `ngx-mat-select-search` (бібліотека рендерить `<mat-icon>{{closeIcon}}</mat-icon>`, `closeIcon='close'` — `.mjs:187,617`; без шрифту після кроку 16 користувач бачив би слово «close»): у кожен із 32 елементів `<ngx-mat-select-search …>` спроєктувати `<app-icon ngxMatSelectSearchClear name="x" />` (бібліотека бере `@ContentChild(MatSelectSearchClearDirective)` і рендерить проєкцію замість `<mat-icon>`): `lead-edit.component.html:106`, `issue-create-choose-lead.component.html:26`, `closer-program-choose-lead.component.html:31`, `set-affiliate.component.html:10`, `subscription2-admin.component.html:47`, `dashboard-sms-status-add-user.component.html:10`, `coupon-lead-parameter.component.html:16`, `top-up-balance-list-add.component.html:101`, `users-selection.component.html:498`, `provider-pings.component.html:13`, `lead-hub-edit.component.html:441,476`, `autobuy-coupon-club-list.component.html:65`, `lead-hub-edit-notes.component.html:9`, `account-personal-info.component.html:75,97`, `another-provider.component.html:15`, `provider.component.html:557,939,963,1223,1247`, `category.component.html:334`, admin `globals-coupon-edit.component.html:41`, `coupons-list-to-remove-edit.component.html:14`, `update-state-city.component.html:31,51`, `coupon-club-global.component.html:17`, `user-selections-select.component.html:15`, shared `globals-coupon-edit.component.html:41`, `select-user-selection.component.html:6`, `set-user.component.html:10`; у хостах додати `IconComponent` (module-хости: `lead-edit.module.ts`, `subscription2-admin.module.ts`, `coupon-lead-parameter.module.ts`, `lead-hub-edit.module.ts`, `lead-hub-edit-notes.module.ts`, `category.module.ts`, `update-state-city.module.ts`, `user-selections-select.module.ts`; решта standalone); `NgxMatSelectSearchModule` експортує директиву (`.mjs:722`), `top-up-balance-list-add.component.ts:28,44` імпортує лише `MatSelectSearchComponent` → додати `MatSelectSearchClearDirective` — AC6 — те саме «x» 24px у тій самій `mat-icon-button`, що й до зміни; `hideClearSearchButton` глобально відкинуто (прибрав би кнопку в користувача).
12. `coupon-club-checkout-b.component.html:2` — всередині `<mat-horizontal-stepper>` додати `<ng-template matStepperIcon="done"><app-icon name="check" [size]="16" /></ng-template>` (`MatStepperIcon` входить до вже імпортованого `MatStepperModule`) — крок «Your info» `[completed] + [editable]="false"` (:3) дає стан `done` → бібліотека рендерить `<mat-icon>done</mat-icon>` (`stepper.mjs:141,190`), без шрифту це слово «done» у кружечку хедера; `edit` не настає (обидва кроки `[editable]="false"`, :3,:106), `error` — `showError` вимкнений.
13. Імпорти: `MatIconModule` → `IconComponent` (`@ui/icon/icon.component`) у 26 standalone-компонентах і 10 NgModule (`upsale-edit.module.ts:7,34`; `lead-hub-edit.module.ts:7,52` → замінити на `IconComponent` для кроку 11 (у шаблоні лишається `app-clipboard-copy-button`, сам standalone); `deal-marketplace-filter.module.ts:5,30`, `property-create.module.ts:4,52`, `property-sent-inquiry-modal.module.ts:4,23`, `buyer-exports-modal.module.ts:4,23`, `leads-filters.module.ts:8,37`, `tag-add.module.ts:5,19`, `chat.module.ts:5,27`, `info.module.ts:5,18`); у `notification.component.ts:3,9`, `notification-container.component.ts:6,16`, `affiliation2-admin.component.ts:11,38` — лише прибрати (у шаблонах `<mat-icon>` нема, тільки `mat-icon-button`); у `provider.component.ts:33,119`, `provider-pings.component.ts:15,68` — замінити на `IconComponent` (крок 11 проєктує іконку в їхні select-search); `matSuffix`/`matPrefix`/`matTooltip` — директиви MatFormField/MatTooltip, уже імпортовані там, де вжиті — ticket.md:91; невикористаний імпорт = NG8113 (`angular-conventions.md`).
14. SCSS: правила на `mat-icon`/`.mat-icon`, що задають лише `font-size/width/height/line-height`, видалити (розмір тепер `[size]`); правила з `color`/`margin`/`display:none` перевести без tag-селектора: де іконку вже обгортає BEM-елемент (`category-card__icon` → `color: var(--text-sub-500)` на обгортці, `&--selected .category-card__icon { color: var(--color-white) }`; `refund-info__icon--green/--orange` → `color` на модифікаторі обгортки — `app-icon` малює `currentColor`), колір іде на обгортку; де обгортки нема (`variant-a:292,530-532`, `help-card:70-75`, `deal-deadline:112,119-121`) — клас елемента на хості `<app-icon class="…__icon">` (BEM-елемент блоку файла, `scss-bem.md`); ланцюжок `tag-add.component.scss:5-16` (`mat-chip-list … mat-icon`, елементів у шаблоні вже нема — `mat-chip-grid`) видалити — мертві селектори після зникнення елемента вводять в оману.
15. `::ng-deep` у `deal-deadline-dialog.component.scss:108,115` лишається всередині блоку `.deal-deadline-dialog__form-field` (правило дозволяє), ціль — клас хоста замість `.mat-icon`.
16. `src/index.html:70-71` — видалити `<link … Material+Icons>` і рядок-коментар «only Material Icons remains here» (блок «2. Critical CSS» стає порожнім — прибрати заголовок) — ticket.md:93; ISTL-7699 змержено (PR #885), ISTL-7698 Done.
16a. Підписки (plan gate 2026-10-20 — user: Перенести в спрайт): 4 inline-SVG з `src/app/pages/issue-create/enums/subscription-type.enum.ts:7-13` → символи `subscription-fpm`, `subscription-coupon-club`, `subscription-premium`, `subscription-dealspeed` у `icons.svg` (власний `viewBox` кожного, градієнти з унікальними id `subscription-*-…`, щоб не зіткнутися з наявними; кольори не на `currentColor` — золото лишається), svgo разово; `SUBSCRIPTION_TYPE_ICONS` тримає імена символів (`subscriptions` → `subscription-fpm`, `autobuy_coupon_clubs`/`coupon_clubs` → `subscription-coupon-club`, `premiums` → `subscription-premium`, `property_subscriptions` → `subscription-dealspeed`); `issue-create.store.ts:116` лишає `?? ''` → шаблон рендерить `@if (type.icon) { <app-icon [name]="type.icon" [size]="24" /> }` у `.subscription__card-icon` замість `[innerHTML]="trustHtml(type.icon)"`; `trustHtml` і `DomSanitizer` у компоненті прибрати, якщо більше не вжиті; `scripts/check-icons.mjs` має бачити значення `SUBSCRIPTION_TYPE_ICONS` (як `issue-category.enum.ts`) — невідоме ім'я падає.
17. `fe-check.sh ISTL-7708 ac 6` — unit-рядки AC6 (кроки 3, 9, 10, `info`), далі `gate`.

#### AC7 — /leads без fonts.googleapis.com/icon, без render-blocking Material Icons
18. Коду понад крок 16 немає: доказ — `UI-LEADFEED-PERF-03` (крок 19) і `perf.sh ISTL-7708 after` + `compare` на Review (§ Measurement); `before` береться на незайманому дереві до Implement.

#### e2e
19. Локально в `e2e-tests/.worktrees/ISTL-7708` (не комітити — review gate 2026-10-14): `pages/common/app-icon-audit.ts:24-47` — додати запис `googleFontsRequests: string[]` (`/fonts\.(googleapis|gstatic)\.com/` у `page.on('request')`); `app-icon-sprite.spec.ts` — новий `UI-LEADFEED-PERF-03 No Google Fonts request on login, checkout and the feed` (гість `/auth/login`, гість `/coupon-club-checkout` + `collectUnresolvedFragments() = []`, вхід admin-wholesaler → `/leads`; `googleFontsRequests = []`), і `ICON_ROUTES:7-12` + `/issue-create`, `/profile/account`, `/profile/integrations` для PAGE-01.

### Decisions
- Символи: 4 нові (`eye-off`, `dollar-sign`, `arrow-up`, `compass`), решта — наявні; `person_outline` → `user-profile`, `inventory_2` → `archive`, `add_circle` → `plus`, `cancel` → `x-circle` — обрав повторне використання замість Lucide `user`/`package`/`circle-plus`: user-context 2026-10-20 «нові символи лише коли жоден не підходить» · альтернатива додає ~1 КБ до спрайта понад AC2.
- Око: пара `eye`/`eye-off` (тікет :89), а не власні `show-password`/`hide-password` з `app-input` (`input.component.html:26-29`, `hide-password` із зашитим `fill="#A3ACC2"`) — обрав символи репортера над однаковістю з `app-input`: лігатура успадковувала колір кнопки, обидва символи малюють `currentColor` · альтернатива зафарбувала б око у сірий на всіх 8 полях. Стиль `eye-off`: наявний `eye` — заливний Material Symbols (не Lucide: `<path fill="currentColor" d="M12 16q1.875…">`), тому `eye-off` береться у тій самій родині (Material Symbols Rounded, Filled «visibility_off») — перемикач чергує два гліфи одного стилю, і це той самий малюнок, що користувач бачить сьогодні з лігатур `visibility`/`visibility_off` · Lucide-пара `eye`/`eye-off` потребувала б другого «eye» у спрайті (`eye` уже вжитий для sensitive-data) — +1 символ понад AC2 і два стилі ока в застосунку.
- Мапа + `computed()` замість інлайн-тернарника з тікета (`[name]="hidePassword() ? 'eye-off' : 'eye'"`) — обрав `PASSWORD_EYE_ICON`/`passwordEyeIcon` (user-context: name map; `component-patterns.md` без логіки в шаблоні; unit-шов) · інлайн дав би 8 копій і жодного unit-рядка; видимий результат той самий. Захист від друкарської помилки у мапі — unit-рядок helper'а з точними значеннями + spec change-password (`#eye-off`), не `check-icons.mjs`: скрипт зараховує збіжний літерал будь-де в `src/app` як вжиток (:97-99) і не читає ключі `hidden`/`visible` (:53), тож «typo → exit 1» він не доводить — такого check-рядка нема.
- `ngx-mat-select-search` Clear: проєкція `<app-icon ngxMatSelectSearchClear name="x" />` у 32 елементах — обрав над глобальним `provideMatSelectSearchOptions({ hideClearSearchButton: true })`: користувач бачить ту саму кнопку з тим самим «x» у 25 адмінських/профільних селектах · глобальна опція прибрала б кнопку Clear (зміна поведінки поза тікетом), а `closeSvgIcon` іде через `MatIconRegistry`, не через спрайт.
- Степер checkout B: лише `matStepperIcon="done"` → `check` 16px — обрав над повним набором (`edit`, `error`): обидва кроки `[editable]="false"` (:3,:106), `showError` вимкнений — інші стани не рендеряться · повний набір додав би два мертві шаблони.
- `exit-intent-dialog/` видалити, не переписувати — прецедент `premium-welcome` (plan gate 2026-10-20) і `dependency-hygiene/spec.md:23` (на dev класу нема) · механічна заміна створила б modify/delete-конфлікт при мержі.
- `lead-hub-edit:326` — обгортка `<mat-icon>` навколо `<span>?</span>` прибирається, `matSuffix` на span — обрав над `<app-icon name="circle-question-mark">`: користувач бачить той самий «?» у тому самому 24px-боксі (`.phone-help`).
- SCSS: розмір через `[size]`, колір через наявну BEM-обгортку (`currentColor`) або BEM-клас хоста; мертвий ланцюжок у `tag-add.component.scss` видалено — обрав над перейменуванням `mat-icon` → `app-icon` у селекторах (tag-селектор заборонений `scss-bem.md`).
- `★` AC6 — `check` (греп по джерелах, браузер його не бачить); `★` AC7 — `verify·e2e` локальний `UI-LEADFEED-PERF-03`, ніколи не комітиться (review gate 2026-10-14); id у домені LEADFEED/PERF (plan gate 2026-10-14).
- Екрани AC13 кроку 3 — під AC6 як `· own` (user-context: раунд = AC6, AC7, AC14), AC13 лишається `later`.
- `MatIconModule` прибирається і там, де `<mat-icon>` у шаблоні не було (`affiliation2-admin`, `notification*`) — ticket.md:91 «38 ts files»; мотив — невикористаний імпорт (NG8113, `angular-conventions.md`), не розмір бандла: `@angular/material/icon` однаково лишається через `ngx-mat-select-search` (`.mjs:634`) і `@angular/material/stepper`.
- `SUBSCRIPTION_TYPE_ICONS` → 4 символи спрайта, `<app-icon>` замість `[innerHTML]` (plan gate 2026-10-20 — user: Перенести в спрайт), спрайт +~5 КБ — відхилення AC2 записується у FE-Impact.

### Risks
- `icons.svg` на dev має символи 7702/7740, яких немає на гілці (freshness: `src/assets/icons/icons.svg`); наші 4 символи в кінці файла → конфлікт при мержі, як у раунді 2 → розв'язати в merge-коміті `merge-to-dev.sh` (research.md:170), після мержу `node scripts/check-icons.mjs` на merged tree.
- `scripts/check-icons.mjs` конфліктує напевно: dev додав `!path.endsWith('.spec.ts')` у :63 (`git diff HEAD origin/dev -- scripts/check-icons.mjs`), крок 4 править :57-62 поруч → у merge-коміті лишити обидва (вилучений enum + виключення spec-файлів), потім `node scripts/check-icons.mjs` на merged tree. Так само змінені на dev `lead-hub-edit.module.ts`, `upsale-edit.module.ts`, `users-selection.component.ts`, `affiliation2-admin.component.ts`, `provider.component.ts`, `provider-pings.component.ts` — наші hunks там лише імпорти (кроки 11, 13) → merge-коміт, `--take-dev` для решти файла; `leads-filters.*`, `exit-intent` у freshness — наші ж коміти раундів 1–2 (гілка вже в dev); перевірити merge dry-run на Push.
- `exit-intent-dialog.component.{html,ts}` на dev «змінені» — за `dependency-hygiene/spec.md:23` це видалення; якщо dev їх зберіг, мерж візьме версію dev і AC6-греп на merged tree покаже 2 → перевірити `grep -rEo '<mat-icon\b'` на merged tree у `ship-preflight`.
- Lucide-контури замість заливних Material-гліфів (`circle-check` 70px у info-модалці — штрих ~6px; `x-circle` заливний) — зміна вигляду за задумом тікета («most exist in Lucide») → рядки verify·manual фіксують бокс і колір, не форму гліфа; око — виняток, обидва гліфи Material Symbols (Decision «Око»).
- Хост `app-icon` — `display: inline` (custom element) зі `svg { display: block }` усередині; `mat-icon` був `inline-block` — у `<mat-label>` (autorefund), у `mat-icon-button` (Clear у select-search) і в `.mat-step-icon` можливий зсув базової лінії на 1–2px → рядки verify·manual; за потреби `display: inline-flex` на класі хоста.
- `@angular/material/icon` лишається в бандлі: його імпортують `ngx-mat-select-search` (`.mjs:18,634`) і `@angular/material/stepper` (`stepper.mjs:190`), обидва вжиті в `src/app` (`ngx-material-timepicker` його не тягне — у пакеті нема `material/icon`) → Measurement про bundle обіцяє лише «initial у межах шуму», не зникнення модуля.
- Бібліотека може оновитись і змінити шаблон кнопки Clear (`@ContentChild` зникне) → рядок check «кожен select-search має проєкцію» + verify·manual на `/lead-hub/<id>` ловлять слово «close» на екрані.
- Спрайт росте до ~249,5 КБ (248 292 + ~1,2 КБ) — відхилення AC2 збільшується → записати у FE-Impact (рядок «Sprite size is recorded…»), AC2 закривається кроком 6.
- Сторінки з токеном (`/auth/new-password/:token`, `/first-time-set-password/:token`, `/coupon-club-set-password/:token`) можуть редіректити на невалідний токен → рядок на недосяжній сторінці — `🟤 SKIPPED (precondition)`, не FAILED; `/set-password`, `/coupon-club-checkout` (гість) і `/profile/account` покривають той самий шаблон ока.
- `/coupon-club-checkout` варіант B іде через GrowthBook (`gb.sh`, memory «GrowthBook pin») → для рядка степера і ока варіанта B закріпити варіант B; варіант A недосяжний → `🟤 SKIPPED (flag)`, не FAILED.
- Кількість символів у «Clean tree passes» (372) — від 368 за FE-Impact раунду 2; істина — вивід скрипта на гілці до кроку 1 + 4.

### Measurement
measure: needed — `index.html` втрачає render-blocking `<link>` на fonts.googleapis.com на першому екрані кожного маршруту; `MatIconModule` зникає з ~36 файлів
modules: bundle, vitals, net
routes: wholesaler /leads, guest /auth/login, guest / (контроль дрейфу: `index.html` спільний для всіх маршрутів, повністю незачепленого нема — на `/` очікується лише net-зміна)
expect: net — 0 запитів до `fonts.googleapis.com` / `fonts.gstatic.com` на кожному маршруті (до: 2 — CSS + woff2 Material Icons), 3p KB −50…−130 КБ (оцінка тікета); vitals — `/leads` FCP/LCP не гірше (±15 % шум), «render-blocking» без Material Icons; bundle — initial у межах шуму, ліниві чанки 30 компонентів на сотні байт менші; `@angular/material/icon` у stats лишається (імпортери `ngx-mat-select-search`, `@angular/material/stepper`) — не очікую його зникнення

### BDD Scenarios + Spec map

Сценарії і spec map → work/ISTL-7708/scenarios.md

### Open questions (block implementation until answered)
- [x] SUBSCRIPTION_TYPE_ICONS — plan gate 2026-10-20: перенести в спрайт (крок 16a).
## Brief

Orientation: `work/ISTL-7708/research.md` — `digest` = що людина затвердила на Research · `user-context` = чинні рішення (раунд 3 = лише крок 3).

Binding rules: `.claude/rules/tdd-bdd.md` · `verify-design.md` · `angular-conventions.md` · `typescript.md` · `async-signals.md` · `forms-data.md` · `naming-structure.md` · `component-patterns.md` · `accessibility.md` · `figma.md` · `scss-bem.md` · `domain-knowledge.md` (checkout / coupon / subscription / premium / lead файли) · `measurement.md` (`src/index.html`) · `e2e-repo.md` (локальні e2e у `e2e-tests/.worktrees/ISTL-7708`).

### Index
Scope is step 3 of the ticket (mat-icon to app-icon, Material Icons link removal), per the research gate. The index covers origin/main, and every row below was confirmed in the worktree.

**Icon component (target of the replacement)**
- `src/app/shared/ui/icon/icon.component.ts:5` — `app-icon`, `name` input, `url` = `icons.svg#name`. Imported by 401 references (200 imports, 201 template); `claude-db.sh uses IconComponent` lists them.

**Material Icons link (AC6/AC7)**
- `src/index.html:71` — `<link href="https://fonts.googleapis.com/icon?family=Material+Icons">`, with the comment on line 70. The ticket says :79, so the line has drifted.
- No SCSS or TS mentions of `'Material Icons'` in the worktree (confirmed 0).

**`<mat-icon>` template hits (31 files, 63 tags; the ticket says 32 files and 65)**
- `src/app/modules/properties/components/buyers-modal/buyer-exports-modal/bayers-export-modal-error/bayers-export-modal-error.component.html:3` — info_outline
- `src/app/modules/properties/components/deal-marketplace-filter/deal-marketplace-filter.component.html:56` — close
- `src/app/modules/properties/components/property-sent-inquiry-modal/property-sent-inquiry-modal.component.html:85` — check_circle
- `src/app/modules/properties/pages/property-single/property-single-countdown/deal-deadline-dialog/deal-deadline-dialog.component.html:36,71,75` — schedule and the clear icons; contains the `::ng-deep .mat-icon` rules
- `src/app/modules/properties/pages/prorepties-list/property-create/property-create-general-info/property-create-general-info.component.html:468` — schedule, matSuffix
- `src/app/pages/admin/lead-hub/lead-hub-edit/lead-hub-edit.component.html:326` — matSuffix
- `src/app/pages/admin/settings/autorefund-settings/autorefund-settings.component.html:4,18,32,50,64,82,95,111` — 8 tags
- `src/app/pages/admin/settings/motivated-leads-settings/motivated-leads-settings.component.html:21` — visibility_off/visibility
- `src/app/pages/admin/settings/orders-settings/orders-settings-rating/orders-settings-rating.component.html:26,50` — cancel, add_circle
- `src/app/pages/admin/upsales-list/upsale-edit/upsale-edit.component.html:259,294` — close
- `src/app/pages/admin/users-selections/users-selection/users-selection.component.html:313,333,360,405,430` — close
- `src/app/pages/auth/new-password/new-password.component.html:934,956` — password eye toggle
- `src/app/pages/closer-program/closer-program-config/closer-program-choose-lead/closer-program-choose-lead.component.html:3` — person_outline, matPrefix
- `src/app/pages/closer-program/closer-program-config/closer-program-submission/closer-program-submission.component.html:13,25` — description, attach_money
- `src/app/pages/coupon-club-checkout/components/coupon-club-checkout-b/coupon-club-checkout-b.component.html:53` — password eye toggle
- `src/app/pages/coupon-club-set-password/coupon-club-set-password.component.html:17` — password eye toggle
- `src/app/pages/coupon-club/legacy/variant-a/coupon-club-variant-a.component.html:41,47,53,95,104,113,122,131` — check_circle, attach_money, arrow_upward, explore_nearby, settings, verified_user
- `src/app/pages/first-time-set-password/first-time-set-password.component.html:17` — password eye toggle
- `src/app/pages/issue-create/components/issue-create-help-card/issue-create-help-card.component.html:3,12,19` — phone, mail, phone
- `src/app/pages/issue-create/components/issue-create-refund-banner/issue-create-refund-banner.component.html:4,14,26` — check, check, info_outline
- `src/app/pages/issue-create/components/issue-create-select-category/issue-create-select-category.component.html:16` — `{{ category.icon }}` (dynamic)
- `src/app/pages/profile/pages/account/components/account-password/change-password/change-password.component.html:42` — eye toggle, `hidePassword` without `()`
- `src/app/pages/profile/pages/integrations/zapier/zapier.component.html:48,58` — content_copy
- `src/app/pages/set-password/set-password.component.html:65` — eye toggle
- `src/app/pages/webview/buy-premium-details/buy-premium-details.component.html:8,12` — check_circle, info_outline
- `src/app/shared/components/chat/chat.component.html:46` — close
- `src/app/shared/components/clipboard-copy-button/clipboard-copy-button.component.html:2` — content_copy
- `src/app/shared/components/leads-filters/leads-filters.component.html:85` — close
- `src/app/shared/components/modals/exit-intent-dialog/exit-intent-dialog.component.html:3,20` — close, check (ticket says dead, out of scope)
- `src/app/shared/components/modals/info/info.component.html:5,8` — info_outline, check_circle
- `src/app/shared/components/tag-add/tag-add.component.html:11` — cancel

**Dynamic icon-name sources**
- `src/app/pages/issue-create/enums/issue-category.enum.ts:21,27,33,39,45` — `icon:` autorenew, inventory_2, credit_card, settings, help_outline, feeding the `category.icon` ligature.
- `src/app/pages/issue-create/enums/subscription-type.enum.ts:15-21` — `SUBSCRIPTION_TYPE_ICONS` holds inline SVG markup, not ligature names. This contradicts the ticket's claim.
- `src/app/pages/issue-create/issue-create.store.ts:116` — assigns `SUBSCRIPTION_TYPE_ICONS[entity.name]` to `icon`.
- `src/app/pages/issue-create/components/issue-create-select-subscription/issue-create-select-subscription.component.html:13` — renders that `icon` via `[innerHTML]`, not `<mat-icon>`.

**Component SCSS that targets mat-icon**
- `src/app/modules/properties/components/buyers-modal/buyer-exports-modal/bayers-export-modal-error/bayers-export-modal-error.component.scss:4`
- `src/app/modules/properties/pages/property-single/property-single-countdown/deal-deadline-dialog/deal-deadline-dialog.component.scss:108,115` — `::ng-deep .mat-icon`
- `src/app/pages/coupon-club/legacy/variant-a/coupon-club-variant-a.component.scss:292,498,530`
- `src/app/pages/issue-create/components/issue-create-help-card/issue-create-help-card.component.scss:24,70`
- `src/app/pages/issue-create/components/issue-create-refund-banner/issue-create-refund-banner.component.scss:27,34,38`
- `src/app/pages/issue-create/components/issue-create-select-category/issue-create-select-category.component.scss:47,67`
- `src/app/pages/webview/buy-premium-details/buy-premium-details.component.scss:12`
- `src/app/shared/components/modals/info/info.component.scss:12`
- `src/app/shared/components/tag-add/tag-add.component.scss:9` — `::ng-deep mat-icon`, nested inside `mat-chip`

**MatIconModule imports without a `<mat-icon>` template hit (removal candidates)**
- `src/app/modules/notifications/components/notification/notification.component.ts:3,9`
- `src/app/modules/notifications/notification-container.component.ts:6,16`

**Other**
- `src/app/pages/admin/providers/provider/provider.component.ts:33,119` and `src/app/pages/admin/provider-pings/provider-pings.component.ts:15,68` import MatIconModule. No `<mat-icon>` hit was found in their templates, so they are likely candidates as well.
- `mat-icon-button` (a button class, not the icon element) appears in about 60 templates. It is not a step-3 target by itself.
### Тести поруч

#### unit
**Unit-spec map for the ISTL-7708 step-3 sources** (worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708`; spec lookup done per source directory)

Spec presence: 5 touched sources have a colocated spec. All other touched sources have none in their directory (`none`). No spec in this set references `mat-icon`, `MatIcon`, or `Material Icons`.

### icon.component.ts (`src/app/shared/ui/icon/icon.component.ts`)
Spec: `src/app/shared/ui/icon/icon.component.spec.ts`
- `:17` describe `IconComponent`
- `:19` given name `wallet` → `use` href matches `icons…svg#wallet`
- `:27` given name `wallet` → no `?ts=`/`?v=`, no lucide/header/automatch sprite stem
- `:41` given a `file` input set → throws NG0303 (`errorOnUnknownProperties: true`, line 42)
- `:51` given no size → svg width/height 24
- `:60` given `size: 16` → svg width/height 16
- `:71` given a render → svg `aria-hidden="true"`, `focusable="false"`
- Fakes: none. The real component is rendered via `render()` from `@testing-library/angular` (`:2`), and `TestBed` is used directly at `:42-44`.

### leads-filters.component.ts (`src/app/shared/components/leads-filters/leads-filters.component.ts`)
Spec: `src/app/shared/components/leads-filters/leads-filters.component.spec.ts`
- `:124` describe `LeadsFiltersComponent`
- `:126` given an incomplete county cache on `getCounty` → warms via full fetch, never `getCounties()`
- `:148` given an incomplete cache on `onSearch` → warms via full fetch before `onFilterBy`
- `:174` given a filter field missing from `LEAD_DETAIL_ICON` → no `app-icon`, no `use` at `#undefined` (asserts `querySelector('app-icon')` null at `:212`). This test already names the icon element the ticket touches.
- Fakes: providers at `:80-102` (`Mocked<Pick<SettingsService,'getEnumsCache'>>` at `:75`, `CitiesServiceFake` type at `:25`, `EmptyFake<T>` for the rest). A second TestBed setup at `:183-205` for the `:174` case.

### closer-program-choose-lead.component.ts (`src/app/pages/closer-program/closer-program-config/closer-program-choose-lead/closer-program-choose-lead.component.ts`)
Spec: `src/app/pages/closer-program/closer-program-config/closer-program-choose-lead/closer-program-choose-lead.component.spec.ts`
- `:102` describe "Selected lead label survives virtual-scroll unload"
- `:104` given the selected order beyond the render window → shows the order label, not the "Select lead..." placeholder
- `:129` describe "Reopen scrolls to the selected lead"
- `:131` given a selection at index 11 on reopen → viewport scrolls to index 11
- Fakes: `CloserProgramServiceFake = Mocked<Pick<…,'getEligibleOrders'>>` (`:20`), providers `:77-89`, `DialogService` as `{}` (`:83`), `getSettingsCacheValue` stub (`:87`). `flushDeferredSelection` helper at `:29-32`.

### provider-pings.component.ts (`src/app/pages/admin/provider-pings/provider-pings.component.ts`)
Spec: `src/app/pages/admin/provider-pings/provider-pings.component.spec.ts`
- `:88` describe `ProviderPingsComponent`
- `:92` given Reject-code select opened → offers "Any" plus all 9 codes
- `:116` given the control → keyboard-focusable, label associated for screen readers
- `:132` given a reject code selected → refetches the pings filtered by that code
- Fakes: `PingsServiceFake` (`:19`), `ProvidersServiceFake` (`:22`), providers `:70-81` (`PingsService`, `ProvidersService`, `DialogService`). Libraries: `render`/`screen` from `@testing-library/angular` (`:7`), `userEvent` (`:8`).

### provider-pings.store.ts (not a touched source; the store spec is listed only as a sibling)
Spec: `src/app/pages/admin/provider-pings/provider-pings.store.spec.ts` (`:33` providers `[ProviderPingsStore, {PingsService → fake}]`, `:10` `PingsServiceFake`)

### issue-create.store.ts (`src/app/pages/issue-create/issue-create.store.ts`)
- Spec: **none** in the worktree. `issue-create.store.spec.ts` is not tracked here, though `.claude/specs/company-lead-refund/spec.md:95` cites it.
- Nearest sibling-method coverage: `src/app/pages/issue-create/features/orders.feature.spec.ts`
  - `:75` describe "Selected lead index derivation"
  - `:114` describe "Search keeps the current list until results arrive" → `:116` search in flight (`getAll` with the search term, pagination reset)
  - `:146` search response replaces the list
  - `:166` search error keeps the previous list
  - `:184` "Characterization — known bug: loadOrders ignores the active search term"

### Touched sources with no spec in their directory (`none`)
- `src/app/modules/properties/components/buyers-modal/buyer-exports-modal/bayers-export-modal-error/bayers-export-modal-error.component.ts`
- `src/app/modules/properties/components/deal-marketplace-filter/deal-marketplace-filter.component.ts`
- `src/app/modules/properties/components/property-sent-inquiry-modal/property-sent-inquiry-modal.component.ts`
- `src/app/modules/properties/pages/property-single/property-single-countdown/deal-deadline-dialog/deal-deadline-dialog.component.ts`
- `src/app/modules/properties/pages/prorepties-list/property-create/property-create-general-info/property-create-general-info.component.ts`
- `src/app/pages/admin/settings/autorefund-settings/autorefund-settings.component.ts`
- `src/app/pages/admin/settings/motivated-leads-settings/motivated-leads-settings.component.ts`
- `src/app/pages/admin/settings/orders-settings/orders-settings-rating/orders-settings-rating.component.ts`
- `src/app/pages/admin/upsales-list/upsale-edit/upsale-edit.component.ts`
- `src/app/pages/admin/users-selections/users-selection/users-selection.component.ts`
- `src/app/pages/auth/new-password/new-password.component.ts`
- `src/app/pages/closer-program/closer-program-config/closer-program-submission/closer-program-submission.component.ts`
- `src/app/pages/coupon-club-checkout/components/coupon-club-checkout-b/coupon-club-checkout-b.component.ts`
- `src/app/pages/coupon-club-set-password/coupon-club-set-password.component.ts`
- `src/app/pages/coupon-club/legacy/variant-a/coupon-club-variant-a.component.ts`
- `src/app/pages/first-time-set-password/first-time-set-password.component.ts`
- `src/app/pages/issue-create/components/issue-create-help-card/issue-create-help-card.component.ts`
- `src/app/pages/issue-create/components/issue-create-refund-banner/issue-create-refund-banner.component.ts`
- `src/app/pages/issue-create/components/issue-create-select-category/issue-create-select-category.component.ts`
- `src/app/pages/issue-create/components/issue-create-select-subscription/issue-create-select-subscription.component.ts`
- `src/app/pages/issue-create/enums/issue-category.enum.ts`
- `src/app/pages/issue-create/enums/subscription-type.enum.ts`
- `src/app/pages/profile/pages/account/components/account-password/change-password/change-password.component.ts`
- `src/app/pages/profile/pages/integrations/zapier/zapier.component.ts`
- `src/app/pages/set-password/set-password.component.ts`
- `src/app/pages/webview/buy-premium-details/buy-premium-details.component.ts`
- `src/app/shared/components/chat/chat.component.ts`
- `src/app/shared/components/clipboard-copy-button/clipboard-copy-button.component.ts`
- `src/app/shared/components/modals/exit-intent-dialog/exit-intent-dialog.component.ts`
- `src/app/shared/components/modals/info/info.component.ts`
- `src/app/shared/components/tag-add/tag-add.component.ts`
- `src/app/modules/notifications/components/notification/notification.component.ts`
- `src/app/modules/notifications/notification-container.component.ts`
- `src/app/pages/admin/providers/provider/provider.component.ts`
- `src/app/pages/admin/lead-hub/lead-hub-edit/lead-hub-edit.component.ts`: has a spec (see below), but its `describe`s do not touch icons

### lead-hub-edit.component.ts (has a spec, not an icon target in the spec)
Spec: `src/app/pages/admin/lead-hub/lead-hub-edit/lead-hub-edit.component.spec.ts`
- `:113` describe "Postpone (ISTL-7628)"; `:119` invalid form → nothing sent; `:133`/`:146`/`:167` confirm/postpone/decline paths; `:179` 200 with rejected lead; `:198`/`:216`/`:228` request failure paths
- Fakes: `LeadsMock`/`SettingsMock` (`:29-30`), `MatDialog`/`Router`/`UserStore` providers (`:64-74`)

### Living specs citing the touched specs (`.claude/specs`)
- `icon.component.spec.ts`: `.claude/specs/icon-system/spec.md:19`, `:30`
- `leads-filters.component.spec.ts`: `.claude/specs/icon-system/spec.md:147`; `.claude/specs/search-filters/spec.md:878`
- `closer-program-choose-lead.component.spec.ts`: `.claude/specs/choose-lead-select/spec.md:27`, `:47`
- `orders.feature.spec.ts`: `.claude/specs/choose-lead-select/spec.md:72`, `:107`
- `provider-pings.component.spec.ts`: `.claude/specs/admin-provider-pings/spec.md:30`, `:50`
- `provider-pings.store.spec.ts`: `.claude/specs/admin-provider-pings/spec.md:50`
- `lead-hub-edit.component.spec.ts`: no citation found
#### e2e
## E2E reach for ISTL-7708 step 3 (read-only)

Verified: no UI spec drives any ticket-touched component directly. The only ticket component mounted on every logged-in page is `app-notification-container`, and no test selects it. The e2e repo has zero `getByTestId`, `data-testid` or `data-test` uses under `pages`, `tests` and `utils`. Locators are role, text, `app-*` or class based.

### Selector reach
- `app-notification-container`: mounted by `MainComponent` (`/home/ilya/WebstormProjects/ispeedtolead/.claude/...` index: `src/app/core/components/main/main.component.ts`). No test reaches it; no toast assertion exists.
- `app-coupon-club-variant-a`: rendered only by `CouponClubShellComponent` (`src/app/pages/coupon-club/coupon-club-shell.component.ts`, route `/coupon-club` at `src/app/core/components/main/main.routes.ts:795`). The smoke locates `app-coupon-club` instead (`/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/pages/coupon-club/coupon-club.page.ts:22`). No test pins variant A; the choice is runtime and not verified.
- Password eye toggles (`app-new-password`, `app-set-password`, `app-first-time-set-password`, `app-change-password`, `app-coupon-club-set-password`, `app-coupon-club-checkout-b`): no test reaches them. The e2e's `button.input__eye` locator (`/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/pages/common/app-input.ts:23`) belongs to `app-input`, which is not in the ticket list. `showPassword`/`hidePassword` (`app-input.ts:30-40`) have no callers.
- `app-icon` (the replacement target): the e2e reads it only via `/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/pages/common/app-password-straightness.ts:26` and `:31`/`:36`, checking `name` = `password-straightness-good` / `-bad`. `isGood`/`isBad` have no callers, so the name contract is latent. Registration step 2 (`pages/registration/step-2-create-password.step.ts:20`) builds the object and asserts nothing with it.
- `app-leads-filters` (`src/app/shared/components/leads-filters/`): no test. `LeadsFiltersModule` has 0 importers in the index.
- `app-info` (`src/app/shared/components/modals/info/info.component.ts:18`): no test selector. `InfoModule` has 66 importers.
- `app-issue-create*`, `app-closer-program*`, `app-lead-hub-edit`, `app-upsale-edit`, `app-users-selection`, `app-*-settings` (autorefund, orders-rating, motivated-leads), `app-tag-add`, `app-clipboard-copy-button`, `app-chat`, `app-buy-premium-details`, `app-deal-deadline-dialog`, `app-property-create-general-info`, `app-property-sent-inquiry-modal`, `app-dealmarketplace-filter`, `app-bayers-export-modal-error`, `app-zapier`: no test reaches it.
- Icon ligature text: a grep for `mat-icon`, `app-icon`, `eye`, `visibility` finds only `app-password-straightness.ts:26` and `app-input.ts:23`. No spec asserts on icon names.
- Reached but outside the ticket list: `app-lead-checkout` (`/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/pages/lead-feed/lead-checkout.dialog.ts:31`) and `app-lead-checkout-set-password-step` (`:59`), used by the LeadFeed and GuestBuy specs. `app-search-filters` (`pages/shared-sections/leads-list/leads-list.section.ts:14`) is a different component from the ticket's `leads-filters`.

### UI specs (titles give the path and assertion; spec bodies were not all read)
- `/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/tests/ISTL/UI/Log in - Log out.spec.ts:16` UI-LOGIN-FLOW-01: login form fields visible, login redirects to `/leads`, logout returns to `/auth/login`. Uses `pages/login/login.page.ts:28`.
- Same file `:50` UI-LOGIN-FLOW-02: invalid email shows "Please enter a valid email."
- Same file `:67` UI-LOGIN-FLOW-03: wrong password shows "Invalid credentials".
- `tests/ISTL/UI/Coupon Club/coupon-club-smoke.spec.ts:16` UI-COUPON_CLUB-FLOW-01: registers a user via API (`:24-27`), logs in, opens `/coupon-club`, clicks "Start monthly plan" (`pages/coupon-club/coupon-club.page.ts:23`), saves a card (`:25`). Asserts `app-coupon-club-success` is visible with "Maybe later" (`:26-27`).
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16` UI-LEADFEED-FLOW-01: after login the feed shows a card and "Buy lead now" (`pages/lead-feed/leads-feed.page.ts:21-22`).
- Same file `:42` UI-LEADFEED-FLOW-02: exclusive Buy opens checkout and reaches payment.
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:231` UI-LEADFEED-FLOW-03: refused charge shows the processor message. `:262` FLOW-04: payment failure stays readable. `:292` FLOW-05: Pay is usable again after a refusal.
- `tests/ISTL/UI/Guest Buy/guest-buy-smoke.spec.ts:17` UI-GUESTBUY-FLOW-01: guest checkout goes account, then payment, then completes with a test card.
- `tests/ISTL/UI/Registration/registration.spec.ts:33` UI-REGISTRATION-FLOW-01: email signup completes. `:65` FLOW-02: a disqualified user skips the demo and lands on the leads feed.
- `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:7` UI-HOMEPAGE-READ-01: header and search-filter sections visible (`:16`, `:35-48`).
- `tests/ISTL/UI/Auto-Match/auto-match-smoke.spec.ts:16` UI-AUTOMATCH-FLOW-01: auto-match launched with a test card. No ticket component.

### Test-id vocabulary
- `/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/scripts/test-id-registry.json:3` grammar `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.
- Domains that fit the screens: `AUTH` (:20), `LOGIN` (:28), `REGISTRATION` (:27), `LEADFEED` (:26), `COUPON_CLUB` (:18), `PAYMENT` (:22), `SUBSCRIPTION` (:23), `HOMEPAGE` (:29), `GUESTBUY` (:31), `LEAD` (:8).
- No domain exists for issue-create/refund, closer program, lead hub, upsale, users-selections, admin settings or properties/DealSpeed. A new one is a vocabulary change.
- Groups: `FLOW` (:46) is what every UI flow uses; `READ` (:35) is used by HOMEPAGE. Others: `ACTION` (:39), `PAGE` (:42), `SEC` (:43), `CREATE` (:34), `LIST` (:36), `UPDATE` (:37), `DELETE` (:38), `SEARCH` (:40), `FILTER` (:41), `CONC` (:44), `PERF` (:45).

### API clients a test would use for data
- Users: `/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/utils/clients/http/ispeedtolead/routes/api/users/users.ts:91` `editUserById`. Body `UpdateUserBody` (`routes/api/users/requests.ts:7-19`) has no password, name, email or phone fields.
- Registration: `routes/api/auth/registration/registration.ts:27` `registerUser`. Body `RegistrationBody` (`routes/api/auth/registration/requests.ts:1-8`) has phone, email, password, name, surname and ph_consent only. No referral code or company-website field, though the signup UI collects both (`pages/registration/step-4-have-referral-code.step.ts:17`, `step-7-do-you-have-company-website.step.ts:23`).
- Email check: `routes/api/auth/email/email.ts:27` `checkEmailAvailability`.
- Coupon club: `routes/api/coupon-clubs/coupon-clubs.ts:45` `createCouponClub` (body `CreateCouponClubBody`, `requests.ts:17-22`: card, plan, active only); `:40` `getMyCouponClub`; `:55` `startCouponClub` (body is `plan` only, `requests.ts:73-75`); `:70` `deleteCouponClub`.
- Admin settings: `routes/api/settings/settings.ts:98` `updateAdminSettingById`. Body `UpdateAdminSettingBody` (`routes/api/settings/requests.ts:7-9`) is `{ value?: boolean | string }`, with no slug or name field. The setting is addressed by `settingId` (`requests.ts:26`). Read by slug at `settings.ts:86` `getPublicSettingBySlug`.
- DealSpeed (property subscriptions): `routes/api/property-subscriptions/property-subscriptions.ts:43` create, `:54` update, `:65` start, `:76` getMy. Create body is `[key: string]: unknown` (`requests.ts:9-11`, untyped). Update body is `{ stripe_card? }` (`:13-15`). Start body is `{ plan: 'month' | 'trial' }` (`:17-19`).
- No request builder for issue/refund, closer program, lead hub, upsale list, users-selections or notifications.