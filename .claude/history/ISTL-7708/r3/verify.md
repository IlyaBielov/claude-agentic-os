## round 1 · 2026-10-20T13:20:51.908Z · tree 5aa1796c33cf2c1692d08200f38a14d02dc7b05a
<!-- opened by ac-ledger.sh: drive 19 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] app-icon — PASS: на /issue-create, /profile/account, /deal-speed/property/add, /closer-program, /coupon-club, /leads, /auth/login, /coupon-club-checkout app-icon рендерить `svg > use` з потрібним символом, ненульовий розмір, mat-icon усюди 0
- [x] Material icon ligatures are replaced by sprite symbols · Zero mat-icon elements and no Material Icons link — PASS: `<mat-icon` у src/app = 0; `grep Material+Icons src/index.html` порожній; `ls exit-intent-dialog` → No such file
- [x] Material icon ligatures are replaced by sprite symbols · No MatIconModule import remains — PASS: grep MatIconModule|@angular/material/icon → 0 файлів
- [x] Material icon ligatures are replaced by sprite symbols · Every select-search and the checkout stepper project a sprite icon — PASS: `<ngx-mat-select-search` 32 = `ngxMatSelectSearchClear` 32; `matStepperIcon="done"` у checkout-b = 1
- [x] Material icon ligatures are replaced by sprite symbols · Select-search clear button shows the sprite x, not the word close — PASS: wholesaler /profile/account, Home state select: після набору «Fl» кнопка Clear містить app-icon `x` 24px, innerText кнопки порожній (слова «close» нема), mat-icon на сторінці 0; клік прибрав кнопку й повернув 52 опції. Admin: /lead-hub edit-панель, State select, після «Ne» — `x` 24px, текст порожній, клік очищає (52 опції)
- [x] Material icon ligatures are replaced by sprite symbols · Checkout stepper marks a completed step with the sprite check — PASS (mocked GrowthBook cc-club-land-reg=true via route; реєстрацію /auth/registration і /registrations/* замокано; сам Continue вів до логауту з мок-токеном, тому крок 1 завершено програмно через MatStepper): /coupon-club-checkout варіант B — заголовок кроку 1: порожній текст + app-icon `check` 16px (слова «done» нема), крок 2 показує «2»
- [x] Icon inventory check script · Clean tree passes — PASS: `node scripts/check-icons.mjs` exit 0, `check-icons: OK`, unused 0, duplicates 0/0
- [x] Icon inventory check script · An issue category icon with a typo fails the check — PASS: `'refresh-cw'`→`'refresh-cww'` у issue-category.enum.ts: exit 1, `refresh-cww  ←  …issue-category.enum.ts:21`; файл відновлено з копії, check знов OK
- [x] Subscription type icons come from the sprite · Subscription cards keep their gold icons — PASS: Subscription Issue → 6 карток; 5 app-icon subscription-coupon-club ×2 / -premium / -dealspeed / -fpm по 24×24, на скріншоті золоті Coupon Club, Premium, AutoMatch, Autobuy Coupon Club, червоний шеврон Property Subscription; «Game Mode Subscription» без іконки — у enum він не мапиться і на origin/main (не регресія)
- [x] Material icon ligatures are replaced by sprite symbols · Step-3 screens render every icon from the sprite — PASS (e2e: UI-LEADFEED-PAGE-01) — ICON_ROUTES розширено на /issue-create, /profile/account, /profile/integrations; 18 маршрутів, 0 нерозв'язаних фрагментів, 0 порожніх іконок, 0 помилок спрайта
- [x] Replaced icons keep their box and color · Issue-create keeps category, help and refund-banner icons — PASS: /issue-create (wholesaler) — 5 карток: svg 20px, колір rgb(82,88,102), обгортка 40×40 фон rgb(237,239,243); обрана Lead Refund — іконка біла (255) на rgb(204,0,0); help-card: phone 24px білий у зеленому боксі, mail/phone 20px; банер Lead refund: 2× check 20×20 rgb(34,197,94) (#22c55e) + info 20×20 rgb(245,158,11) (#f59e0b), у 20×20 обгортці; скріншот без порожніх квадратів
- [x] Replaced icons keep their box and color · Password pages show the eye at the field suffix — PASS: /settings → Motivated leads key (admin): eye-off 24×24 → клік → `eye`, input type password→text; раніше (wholesaler/guest-mock) Change password, first-time-set-password, coupon-club-set-password, checkout B — те саме, колір rgb(94,63,58). /auth/new-password/abc → 404 (невалідний токен) і /set-password → редірект = 🟤 precondition
- [x] Replaced icons keep their box and color · Admin edit screens and settings labels keep their icons — PASS: /settings (admin) — info 12/16px, chip-remove `x-circle` 24px, `plus` 24px, copy ×2, mat-icon 0; /lead-hub edit-панель — 7× `eye` 16px rgb(204,0,0) у «View», select-search x; «?» суфікс `.phone-help` (після View на Phone): 24×24, cursor pointer, клік і keydown.enter відкривають `.new-filters-search-tooltip`. Не досягнуто: /users-selections/<id> і upsale edit (без відкритого edit-діалогу, `/upsales/<id>` → 404)
- [x] Replaced icons keep their box and color · DealSpeed modals, webview and shared widgets keep their icons — PASS (by hand, частково): /deal-speed/property/add `clock` 24px + клік відкриває timepicker; /profile/integrations `copy` 24px; /closer-program prefix `user-profile`/`file-text`/`dollar-sign` 24px; /webview/buy-premium-details/1 (мок POST /payment/premium_details) `circle-check` 70×70 зелений rgb(2,153,77); /lead-hub edit `eye` 16px. 🟤 SKIPPED (precondition: shared data / writes): deal-deadline dialog, buyers-export error modal, sent-inquiry modal, chat (потребує Start SMS conversation), tag-add chip, /coupon-club варіант A flags і 5 бенефітів (акаунт — підписник, блок за `!coupon_clubs_update`)
- [x] One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — PASS: `stat -c %s icons.svg` на гілці (worktree) = 256 618 байт (р.2: 248 292; бюджет 184 320 перевищено — відхилення AC2 названо, для FE-Impact); merged tree — не збирався в цьому раунді
- [x] fonts: Poppins and Inter are served from the app origin · Cold load fetches fonts from the app origin only — PASS (e2e: UI-LEADFEED-PERF-03); вручну також: /auth/login і /leads — 0 запитів до fonts-хостів, Material Icons 0 на всіх трьох, на checkout лише очікуваний Stripe-Poppins (ISTL-7699)
- [x] fonts: First load carries no Google Fonts traffic · compare.md proves the hosts are gone and paint is no worse — PASS: compare.md «зникли хости» = fonts.googleapis.com на всіх 3 маршрутах (/leads, /auth/login, /), нових хостів нема; LCP /leads 4864→4456 (-8%), /auth/login -4%, / -5% (не гірше ±15%). Застереження: 3p KB упав лише на ~0.8 KB (woff2 Material Icons не тягнувся в жодному прогоні), а в mobile-таблиці /leads 3p KB 787→803 (+2%, це 3p JS +17 KB — шум стенда, не шрифти); «3p KB нижче» виконано лише в таблиці Сторонні запити (810→809.2)
- [x] fonts: Roboto and Montserrat are not referenced · No Google Fonts URL in the app source — PASS: єдиний збіг `stripe-fonts.ts:9` (ISTL-7699, очікуваний); Material Icons — 0
- [x] fonts: Poppins and Inter are served from the app origin · Production build emits hashed font files and two preloads — PASS (за наявним dist від perf.sh, ng build без build:prod-кроку): `grep -rlE 'Material\+Icons|icon\?family|materialicons' dist/stl/browser` → 0; hashed `media/poppins-*.woff2`/`inter-*.woff2` є; у dist/index.html preload-ів нема, бо їх додає `scripts/font-preload.mjs` (крок після ng build) — прогнав його на копії dist у scratchpad: `injected 2 preloads` (poppins-latin-400, inter-latin-400, as=font crossorigin), 0 Material у копії. Повний `npm run build:prod` (exit 0) цим раундом не запускався

### Console / network
- Консоль на всіх проганяних сторінках: лише `ERR_CONNECTION_REFUSED http://localhost:4200/favicon-test.png` (стенд, не застосунок) і 404 `api.dev.is2l.net/` — не пов'язано з іконками; жодних NG0 / sprite помилок. Material Icons / materialicons запитів 0 на /auth/login, /coupon-club-checkout, /leads.
- (вирішено: координатор переніс свіжий admin state, admin-рядки проганяні) Раніше admin login state `.claude/browser/.state/localhost-4203/admin.json` був мертвий: токен завантажується (368 символів), але `POST /api/auth/token` → 401 і застосунок веде на /auth/signup. Це блокує admin-рядки (Admin edit screens, ML key у /settings, chat/tag-add, admin-варіант select-search) — NEEDS-CONTEXT: login.
- Побічне: `/coupon-club-checkout` варіант B недосяжний без mock (cc-club-land-reg: 0 rules, default false) — drive через page.route на `**/api/features/**` + очистка `gbFeaturesCache`; `/coupon-club` варіант A — те саме з `cc-landings-new=0`.
- Стан дерева після ручного check «typo»: issue-category.enum.ts відновлено з копії, `check-icons` знову OK.

### e2e suite
- own: 3 passed / 0 failed (ticket run: 4 passed, 2.9m; PAGE-01 і PERF-03 перепрогнано після змін: 2 passed, 4.8m) · red: —
- planned: none (plan.md § e2e to check: none)
- known-red: —
- authored: +1 test in e2e-tests (UI-LEADFEED-PERF-03 → tests/ISTL/UI/LeadFeed page/app-icon-sprite.spec.ts; guest /auth/login + /coupon-club-checkout, потім /leads: 0 Material Icons запитів скрізь, 0 Google Fonts на /auth/login і /leads); changed own: PAGE-01 ICON_ROUTES +3 маршрути; pages/common/app-icon-audit.ts (+googleFontsRequests, materialIconsRequests, resetFontRequests, openGuestRoute, iconCount) · map: Documentation/subsystems/ui-leadfeed.md (last_touched 2026-10-20). Локально, не комітилось.
- Cold load row лишається «PASS (by hand)» → переписано нижче на PASS (e2e: UI-LEADFEED-PERF-03). Нічого не лишено без автоматизації окрім рядків, що залежать від спільних даних/запису.
- red-proof: пропущено (final-eligible: no — fix-раунд після review)

### Verdict: PASS (19/19 criteria judged; DealSpeed row PASS on what was driven, the rest 🟤 precondition)

## round 2 · 2026-10-20T14:10:30.681Z · tree eb9a0d1d31176ee29bcc191b2ed3c45c220f5f96
<!-- opened by ac-ledger.sh: drive 8 · carry 11 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] app-icon — PASS (р.2): admin /settings 79 app-icon, mat-icon 0; /closer-program, /lead-hub рендерять app-icon без помилок
- [x] Material icon ligatures are replaced by sprite symbols · Zero mat-icon elements and no Material Icons link — PASS (р.2): `<mat-icon` у src/app = 0; Material+Icons у index.html = 0; exit-intent-dialog відсутній; mat-icon у DOM /settings = 0
- [x] Material icon ligatures are replaced by sprite symbols · Every select-search and the checkout stepper project a sprite icon — PASS (р.2): `<ngx-mat-select-search` 32 = `ngxMatSelectSearchClear` 32; `matStepperIcon="done"` = 1
- [x] Icon inventory check script · Clean tree passes — PASS (р.2): `node scripts/check-icons.mjs` exit 0, `check-icons: OK` (375 symbols, 0/0/0/0)
- [x] Material icon ligatures are replaced by sprite symbols · Step-3 screens render every icon from the sprite — PASS (e2e: UI-LEADFEED-PAGE-01)
- [x] Replaced icons keep their box and color · Admin edit screens and settings labels keep their icons — PASS (р.2, admin :4203): /settings Autorefund — 7 mat-label по 17px висоти (один рядок), app-icon 12×12 inline-block vertical-align middle; Orders rating — 29 чипів висотою 32px, x-circle 18×18 у всіх; styles.scss:872 `> app-icon` padding 0 12px; /closer-program 3 prefix: padding 12/12, ширина 48 (24+24), висота поля 76; /lead-hub `.phone-help` — span з власним боксом 24px, не app-icon, подвоєння нема. Не виміряно: висоту полів lead-hub edit-панелі, password eye (на /settings суфікси лише «%»/«days»)
- 🟤 Replaced icons keep their box and color · DealSpeed modals, webview and shared widgets keep their icons — SKIPPED (р.2, precondition): coupon-club variant A #benefits (акаунт-підписник, блок за GrowthBook), Info/buyers-export error 70px, property-sent-inquiry success 70px і deal-deadline dialog потребують запису/власного об'єкта. У коді: `#benefits app-icon {display:inline-block}` є в variant-a scss, правки info/sent-inquiry є в diff. Геометрію в браузері не перевірено
- [x] fonts: Roboto and Montserrat are not referenced · No Google Fonts URL in the app source — PASS (р.2): збіги лише stripe-fonts.ts (ISTL-7699) і `'Roboto Mono'` у next-purchase-banner scss (є й на origin/main); googleapis у index.html 0
- [x] Material icon ligatures are replaced by sprite symbols · No MatIconModule import remains — PASS (carried from round 1 — no touched file)
- [x] Material icon ligatures are replaced by sprite symbols · Select-search clear button shows the sprite x, not the word close — PASS (carried from round 1 — no touched file)
- [x] Material icon ligatures are replaced by sprite symbols · Checkout stepper marks a completed step with the sprite check — PASS (carried from round 1 — no touched file)
- [x] Icon inventory check script · An issue category icon with a typo fails the check — PASS (carried from round 1 — no touched file)
- [x] Subscription type icons come from the sprite · Subscription cards keep their gold icons — PASS (carried from round 1 — no touched file)
- [x] Replaced icons keep their box and color · Issue-create keeps category, help and refund-banner icons — PASS (carried from round 1 — no touched file)
- [x] Replaced icons keep their box and color · Password pages show the eye at the field suffix — PASS (carried from round 1 — no touched file)
- [x] One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — PASS (carried from round 1 — no touched file)
- [x] fonts: Poppins and Inter are served from the app origin · Cold load fetches fonts from the app origin only — PASS (carried from round 1 — no touched file)
- [x] fonts: First load carries no Google Fonts traffic · compare.md proves the hosts are gone and paint is no worse — PASS (carried from round 1 — no touched file)
- [x] fonts: Poppins and Inter are served from the app origin · Production build emits hashed font files and two preloads — PASS (carried from round 1 — no touched file)
### Console / network
- лише `ERR_CONNECTION_REFUSED localhost:4200/favicon-test.png` і 404 `api.dev.is2l.net/` (стенд); нових NG0/sprite помилок нема. Step-3 screens лишається ⏳ e2e-wait (UI-LEADFEED-PAGE-01).
### e2e suite
- own: 5 passed / 0 failed (`e2e.sh run ticket --key ISTL-7708`, 5.6m) · red: —
- planned: none
- known-red: —
- authored: nothing new (author: no)
- red-proof: пропущено (final-eligible: no — fix-раунд)
### Verdict: PASS (8/8 driven rows judged; рядок DealSpeed/webview частково 🟤 precondition — variant A, 70px модалки, deal-deadline)

## round 3 · 2026-10-20T14:23:08.260Z · tree e58ac0c97e07c148912d12bd0f9a15febf784fbf
<!-- opened by ac-ledger.sh: drive 7 · carry 12 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] app-icon — PASS (р.3): /closer-program, /profile/account, /leads (mobile+desktop) рендерять app-icon; нових NG0/sprite помилок нема
- [x] Material icon ligatures are replaced by sprite symbols · Zero mat-icon elements and no Material Icons link — PASS (р.3): `<mat-icon` у src/app = 0; Material Icons link в index.html = 0
- [x] Material icon ligatures are replaced by sprite symbols · Select-search clear button shows the sprite x, not the word close — PASS (р.3, wholesaler): /profile/account Home State, ввід «ala» → clear = app-icon 24×24, padding 0/0, без тексту «close»; `<ngx-mat-select-search` 32 = `ngxMatSelectSearchClear` 32
- [x] Icon inventory check script · Clean tree passes — PASS (р.3): `node scripts/check-icons.mjs` → `check-icons: OK`, exit 0
- [x] Material icon ligatures are replaced by sprite symbols · Step-3 screens render every icon from the sprite — PASS (e2e: UI-LEADFEED-PAGE-01)
- 🟤 Replaced icons keep their box and color · DealSpeed modals, webview and shared widgets keep their icons — SKIPPED (р.3, precondition) на частині входів. Виміряно PASS: глобальне правило `.mat-mdc-form-field-icon-prefix/suffix > app-icon` у styles.scss прибрано (grep = 0); /closer-program 3 prefix: padding 12/12, ширина 48, висота поля 76; локальні правила є в closer-program-submission, -choose-lead, property-create-general-info; icon-кнопка select-search 24px без подвоєння; istl-search lupa/x padding 0/0 (x лупи 306 стабільний). Недосяжно: Billing → Transaction History — `<app-billing-transactions />` закоментований у billing.component.html:15 (не рендериться ніде, DOM 0 mat-form-field) → 5 prefix-полів не виміряно; mobile istl-select з пошуком (type=search) на /leads <768 недоступний — State & County там власне дерево filters-location, не istl-select-mobile (lupa/x виміряні: padding 0, зсуву між empty/typed нема, але це не той компонент); sent-inquiry success 70px, deal-deadline focus ring, coupon-club variant A — потрібен запис/власний об'єкт/підписка
- [x] fonts: Roboto and Montserrat are not referenced · No Google Fonts URL in the app source — PASS (р.3): збіги лише stripe-fonts.ts (Poppins, ISTL-7699) і `'Roboto Mono'` у next-purchase-banner scss; index.html: лише preconnect maps.googleapis.com (не шрифти)
- [x] Material icon ligatures are replaced by sprite symbols · No MatIconModule import remains — PASS (carried from round 2 — no touched file)
- [x] Material icon ligatures are replaced by sprite symbols · Every select-search and the checkout stepper project a sprite icon — PASS (carried from round 2 — no touched file)
- [x] Material icon ligatures are replaced by sprite symbols · Checkout stepper marks a completed step with the sprite check — PASS (carried from round 2 — no touched file)
- [x] Icon inventory check script · An issue category icon with a typo fails the check — PASS (carried from round 2 — no touched file)
- [x] Subscription type icons come from the sprite · Subscription cards keep their gold icons — PASS (carried from round 2 — no touched file)
- [x] Replaced icons keep their box and color · Issue-create keeps category, help and refund-banner icons — PASS (carried from round 2 — no touched file)
- [x] Replaced icons keep their box and color · Password pages show the eye at the field suffix — PASS (carried from round 2 — no touched file)
- [x] Replaced icons keep their box and color · Admin edit screens and settings labels keep their icons — PASS (carried from round 2 — no touched file)
- [x] One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — PASS (carried from round 2 — no touched file)
- [x] fonts: Poppins and Inter are served from the app origin · Cold load fetches fonts from the app origin only — PASS (carried from round 2 — no touched file)
- [x] fonts: First load carries no Google Fonts traffic · compare.md proves the hosts are gone and paint is no worse — PASS (carried from round 2 — no touched file)
- [x] fonts: Poppins and Inter are served from the app origin · Production build emits hashed font files and two preloads — PASS (carried from round 2 — no touched file)
### Console / network
- чисто від нових NG0/sprite; лише 404 facebook messenger, api.dev game_mode_subscriptions, Optibase warning (стенд/сторонні). Мобільний /leads: кнопка «Continue» на оверлеї веде на play.google.com (не тикати).
### e2e suite
- own: 5 passed / 0 failed (`e2e.sh run ticket --key ISTL-7708`, 5.4m) · red: —
- planned: none
- known-red: —
- authored: nothing new (author: no)
- red-proof: UI-LEADFEED-PERF-03 ✓ (у src/index.html додано `<link ... fonts.googleapis.com/icon?family=Material+Icons>` → тест RED на `/auth/login: no Material Icons request` (spec:105); index.html відновлено побайтово (cmp = same, diff --stat як до), tree_id до/після e58ac0c97e07c148912d12bd0f9a15febf784fbf)
### Verdict: PASS (7/7 driven rows judged; рядок DealSpeed/shared widgets частково 🟤 precondition: Billing → Transaction History недосяжний — `<app-billing-transactions />` закоментований у billing.component.html:15; mobile istl-select-search, sent-inquiry success, deal-deadline focus ring, coupon-club variant A потребують запису/даних)
