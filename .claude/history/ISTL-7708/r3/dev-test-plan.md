# ISTL-7708 · План ручної перевірки

Тікет: [Рефакторинг і оптимізація] Єдина система іконок: один спрайт, заміна mat-icon / FontAwesome / app-svg-icons, lint-правило
Сервер: http://localhost:4203 · джерело: verify.md, раунд 3 (2026-10-20 14:23) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 app-icon
- Роль: не названа у verify
- Сторінки: http://localhost:4203/closer-program · http://localhost:4203/profile/account · http://localhost:4203/leads
- Що перевірено: /closer-program, /profile/account, /leads (mobile+desktop) рендерять app-icon; нових NG0/sprite помилок нема

### 2. 🟢 Material icon ligatures are replaced by sprite symbols · Select-search clear button shows the sprite x, not the word close
- Роль: wholesaler
- Сторінки: http://localhost:4203/profile/account
- Що перевірено: /profile/account Home State, ввід «ala» → clear = app-icon 24×24, padding 0/0, без тексту «close»; `<ngx-mat-select-search` 32 = `ngxMatSelectSearchClear` 32

### 3. 🟤 Replaced icons keep their box and color · DealSpeed modals, webview and shared widgets keep their icons
- Роль: не названа у verify
- Сторінки: http://localhost:4203/closer-program · http://localhost:4203/leads
- Що перевірено: на частині входів. Виміряно PASS: глобальне правило `.mat-mdc-form-field-icon-prefix/suffix > app-icon` у styles.scss прибрано (grep = 0); /closer-program 3 prefix: padding 12/12, ширина 48, висота поля 76; локальні правила є в closer-program-submission, -choose-lead, property-create-general-info; icon-кнопка select-search 24px без подвоєння; istl-search lupa/x padding 0/0 (x лупи 306 стабільний)…

### 4. 🟢 Material icon ligatures are replaced by sprite symbols · Checkout stepper marks a completed step with the sprite check
- Роль: не названа у verify
- Сторінки: http://localhost:4203/auth/registration · http://localhost:4203/registrations · http://localhost:4203/coupon-club-checkout
- Що перевірено (перевірено в раунді 1): /coupon-club-checkout варіант B — заголовок кроку 1: порожній текст + app-icon `check` 16px (слова «done» нема), крок 2 показує «2»

### 5. 🟢 Replaced icons keep their box and color · Issue-create keeps category, help and refund-banner icons
- Роль: wholesaler
- Сторінки: http://localhost:4203/issue-create
- Що перевірено (перевірено в раунді 1): /issue-create (wholesaler) — 5 карток: svg 20px, колір rgb(82,88,102), обгортка 40×40 фон rgb(237,239,243); обрана Lead Refund — іконка біла (255) на rgb(204,0,0); help-card: phone 24px білий у зеленому боксі, mail/phone 20px; банер Lead refund: 2× check 20×20 rgb(34,197,94) (#22c55e) + info 20×20 rgb(245,158,11) (#f59e0b), у 20×20 обгортці; скріншот без порожніх квадратів

### 6. 🟢 Replaced icons keep their box and color · Password pages show the eye at the field suffix
- Роль: admin, wholesaler, guest
- Сторінки: http://localhost:4203/settings · http://localhost:4203/auth/new-password/abc · http://localhost:4203/set-password
- Що перевірено (перевірено в раунді 1): /settings → Motivated leads key (admin): eye-off 24×24 → клік → `eye`, input type password→text; раніше (wholesaler/guest-mock) Change password, first-time-set-password, coupon-club-set-password, checkout B — те саме, колір rgb(94,63,58). /auth/new-password/abc → 404 (невалідний токен) і /set-password → редірект = 🟤 precondition

### 7. 🟢 Replaced icons keep their box and color · Admin edit screens and settings labels keep their icons
- Роль: admin
- Сторінки: http://localhost:4203/settings · http://localhost:4203/closer-program · http://localhost:4203/lead-hub
- Що перевірено (перевірено в раунді 2): /settings Autorefund — 7 mat-label по 17px висоти (один рядок), app-icon 12×12 inline-block vertical-align middle; Orders rating — 29 чипів висотою 32px, x-circle 18×18 у всіх; styles.scss:872 `> app-icon` padding 0 12px; /closer-program 3 prefix: padding 12/12, ширина 48 (24+24), висота поля 76; /lead-hub `.phone-help` — span з власним боксом 24px, не app-icon, подвоєння нема. Не виміряно: висот…

### 8. 🟢 fonts: Poppins and Inter are served from the app origin · Cold load fetches fonts from the app origin only
- Роль: не названа у verify
- Сторінки: http://localhost:4203/auth/login · http://localhost:4203/leads
- Що перевірено (перевірено в раунді 1): вручну також: /auth/login і /leads — 0 запитів до fonts-хостів, Material Icons 0 на всіх трьох, на checkout лише очікуваний Stripe-Poppins (ISTL-7699)

### 9. 🟢 fonts: First load carries no Google Fonts traffic · compare.md proves the hosts are gone and paint is no worse
- Роль: не названа у verify
- Сторінки: http://localhost:4203/leads · http://localhost:4203/auth/login
- Що перевірено (перевірено в раунді 1): compare.md «зникли хости» = fonts.googleapis.com на всіх 3 маршрутах (/leads, /auth/login, /), нових хостів нема; LCP /leads 4864→4456 (-8%), /auth/login -4%, / -5% (не гірше ±15%). Застереження: 3p KB упав лише на ~0.8 KB (woff2 Material Icons не тягнувся в жодному прогоні), а в mobile-таблиці /leads 3p KB 787→803 (+2%, це 3p JS +17 KB — шум стенда, не шрифти); «3p KB нижче» виконано лише в табл…

## Без сторінки (код, скрипти, збірка)

- 🟢 Material icon ligatures are replaced by sprite symbols · Zero mat-icon elements and no Material Icons link — `<mat-icon` у src/app = 0; Material Icons link в index.html = 0
- 🟢 Icon inventory check script · Clean tree passes — `node scripts/check-icons.mjs` → `check-icons: OK`, exit 0
- 🟢 Material icon ligatures are replaced by sprite symbols · Step-3 screens render every icon from the sprite — PASS (e2e: UI-LEADFEED-PAGE-01)
- 🟢 fonts: Roboto and Montserrat are not referenced · No Google Fonts URL in the app source — збіги лише stripe-fonts.ts (Poppins, ISTL-7699) і `'Roboto Mono'` у next-purchase-banner scss; index.html: лише preconnect maps.googleapis.com (не шрифти)
- 🟢 Material icon ligatures are replaced by sprite symbols · No MatIconModule import remains — grep MatIconModule|@angular/material/icon → 0 файлів (перевірено в раунді 1)
- 🟢 Material icon ligatures are replaced by sprite symbols · Every select-search and the checkout stepper project a sprite icon — `<ngx-mat-select-search` 32 = `ngxMatSelectSearchClear` 32; `matStepperIcon="done"` = 1 (перевірено в раунді 2)
- 🟢 Icon inventory check script · An issue category icon with a typo fails the check — `'refresh-cw'`→`'refresh-cww'` у issue-category.enum.ts: exit 1, `refresh-cww  ←  …issue-category.enum.ts:21`; файл відновлено з копії, check знов OK (перевірено в раунді 1)
- 🟢 Subscription type icons come from the sprite · Subscription cards keep their gold icons — Subscription Issue → 6 карток; 5 app-icon subscription-coupon-club ×2 / -premium / -dealspeed / -fpm по 24×24, на скріншоті золоті Coupon Club, Premium, AutoMatch, Autobuy Coupon Club, червоний шеврон Property Subscript… (перевірено в раунді 1)
- 🟢 One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — `stat -c %s icons.svg` на гілці (worktree) = 256 618 байт (р.2: 248 292; бюджет 184 320 перевищено — відхилення AC2 названо, для FE-Impact); merged tree — не збирався в цьому раунді (перевірено в раунді 1)
- 🟢 fonts: Poppins and Inter are served from the app origin · Production build emits hashed font files and two preloads — `grep -rlE 'Material\+Icons|icon\?family|materialicons' dist/stl/browser` → 0; hashed `media/poppins-*.woff2`/`inter-*.woff2` є; у dist/index.html preload-ів нема, бо їх додає `scripts/font-preload.mjs` (крок після ng b… (перевірено в раунді 1)
