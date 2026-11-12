
## round 1 · 2026-11-10 · tree a39243b94ca84f650d812b953bf951bb336b301b
Примітка: список користувачів — `/users` (не `/admin/users`); «Edit user» — діалог по кнопці Details. У консолі лише наявні помилки `localhost:4200/favicon-test.png` (не від фічі).
- TC1 — PASS: /users, пошук asderfds@gmail.com (game_mode_end 1796287485000 у майбутньому) → у рядку `user-label premium-label` з `app-icon closer-academy` (svg з use #closer-academy, 14px); GET /api/users/all?…&search=… 200, у відповіді `game_mode_end` 1796287485000
  shot: screens/r1/tc1.png
- TC2 — PASS: hover на іконку → тултіп «Game Mode subscriber»
  shot: screens/r1/tc2.png
- TC3 — PASS: testclock@ispeedtolead.com (game_mode_end 1793271747000 у минулому) і ilya-buyer (без поля) → іконок Game Mode немає, інших іконок теж немає, порожнього місця нема; у відповіді поле минуле/відсутнє
  shot: screens/r1/tc3.png
- TC4 — PASS: 123123123asdasd@ispeedtolead.com (game_mode_trial_end = game_mode_end, майбутнє) → та сама одна іконка «Game Mode subscriber», окремого trial-значка нема
  shot: screens/r1/tc4.png
- TC5 — PASS: /transactions (asderfds, stripegame2 — 3 і 15 рядків, усі з іконкою і тултіпом) і /premium-details-orders (13 з 23 з іконкою). /upsale-orders — у списку нема GM-користувачів; окремих сторінок Orders/Refunds у роутах адмінки нема
  shot: screens/r1/tc5.png
- TC6 — BLOCKED (дані: у інтерфейсі ilya-wholesaler немає жодного екрана зі спільним user-name — /my-leads, /issues дають 0 app-user-name); у шаблоні іконки під `currentUser()?.role === 'admin'`, у недоступному для перевірки в браузері стані
  shot: screens/r1/tc6.png
- TC7 — PASS: 02test@gmail.com (Premium + Coupon Club + Game Mode) → три іконки в одному рядку (top 1206–1207), 14×14 / ~13–15 px, порядок Premium · CC · Game Mode; на 375 px ті самі три в одному рядку, scrollWidth 370 ≤ 375, горизонтального скролу нема; Orders-список окремо не перевірявся
  shot: screens/r1/tc7.png, screens/r1/tc7-375.png
- TC8 — PASS: Details → діалог; у рядку «Game Mode:» `app-icon` closer-academy, ліва позиція 613 як у Premium/Coupon Club, `.fa-gamepad` = 0; GET /api/users/id/<id> 200
  shot: screens/r1/tc8.png
- TC9 — BLOCKED (дані: ilya-admin не має credential `game_mode_subscriptions_update`, тож «Extend» у рядку Game Mode не показується, ні в цього, ні в користувача з підпискою — неповʼязано зі змінами); решта: ilya-buyer без game_mode_end → іконка в рядку є, дати нема
  shot: screens/r1/tc9.png
- TC10 — BLOCKED (дані: нема користувача з game_mode_end біля поточного моменту, у БД не пишу); логіка = `hasGameModeAccess` через pipe; минуле (testclock) → без іконки, майбутнє → з іконкою
### Вердикт: PASS

## round 2 · 2026-11-12T09:10Z · tree 21dd660fe3b1c2c8c287b7a21a6ee26d27fd672d
Примітка: раунд після rebase на origin/main і правки людини (іконка Game Mode червона, на одній лінії з коронкою). Перевірено дельту та кейси, яких вона торкається (TC1, TC2, TC3, TC7, TC8); решта кейсів — стилі їх не змінюють, у цьому раунді не перезапускались (результат r1 PASS / BLOCKED лишається).
- TC1 — PASS: /users, 02test@gmail.com → `user-label game-mode-label` з `app-icon closer-academy`; колір іконки rgb(204,0,0) = колір імені = --color-accent (#cc0000); центри гліфів корона / Coupon Club / Game Mode однакові (cy 488 / 488 / 488); app-icon inline-block, vertical-align -3px; GET /api/users/all?…&search=02test@gmail.com 200
  shot: screens/r2/tc1.png, screens/r2/tc1-zoom.png
- TC2 — PASS: hover на іконку → тултіп «Game Mode subscriber»
  shot: screens/r2/tc2.png
- TC3 — PASS: ilya-buyer → 0 іконок Game Mode і 0 user-label
  shot: screens/r2/tc3.png
- TC4 — NOT-RUN у r2 (стилі не торкаються; r1 PASS)
- TC5 — NOT-RUN у r2 (r1 PASS)
- TC6 — BLOCKED (дані): як у r1, екрана зі спільним user-name для не-адміна нема; у r2 не перезапускався
- TC7 — PASS: 375 px, три іконки в одному рядку, центри 1215.4 / 1215.4 / 1215.4, scrollWidth 370 ≤ 375
  shot: screens/r2/tc7-375.png
- TC8 — PASS: Details → у рядку «Game Mode:» іконка лишилась як була (premium-label, жовта rgb(255,202,0), без game-mode-label), `.fa-gamepad` = 0; червоною не стала
  shot: screens/r2/tc8.png
- TC9 — BLOCKED (дані): як у r1 (нема credential для «Extend»); не перезапускався
- TC10 — BLOCKED (дані): як у r1
Консоль: лише сторонні помилки (adora-cdn, Optibase, 404 api root), не від фічі.
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема
