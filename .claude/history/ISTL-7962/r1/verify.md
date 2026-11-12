
## round 1 · 2026-11-11 · tree be04be8433cf3323a699a76f2a9b5782fb1df69a
- TC1 — PASS: ilya-wholesaler@, /leads 1280 — у шапці «Enter Game Mode / PRACTICE» (enter-game-mode-banner-topbar); 390 — у відкритому меню картка «Enter Game Mode / Practice with demo leads» (…-menu); POST /api/auth/token → 200, game_mode_included true, coupon_club_end 1796835425000, game_mode_end null
  shot: screens/r1/tc1.png, screens/r1/tc1-390.png
- TC2 — PASS: клік по банеру → POST /api/v2/user/game-mode/enter 200 (game_mode_enabled true, exited_at null, без game_mode_included); /game-mode, пункти MyCRM → /game-mode/my-crm → /game-mode, після reload лишились у /game-mode, банера нема, картка «Turn off anytime…»; новий POST /api/auth/token → game_mode_included true; запитів до /game_mode_subscriptions нема. БД: game_mode_enabled true, exited_at null, game_mode_end нема, підписок 0. Запис W1 (дозволено кейсом)
  shot: screens/r1/tc2.png
- TC3 — PASS: «Turn off Game Mode» → /leads, банер знову є. БД: game_mode_enabled false, exited_at 1794387183822 (новий час), game_mode_end нема. Запит go-live у списку запитів не побачив (після goto список скинувся) — підтверджено станом БД. W1 закрито
  shot: screens/r1/tc3.png
- TC4 — PASS (mocked token з game_mode_included true + enter 200): банер є, клік → /game-mode; /game-mode-subscription без лендингу і CTA, є нотатка «Game Mode is included with your Coupon Club or AutoMatch membership»; create не йшов
  shot: screens/r1/tc4.png
- TC5 — PASS (mocked token included false, минулий coupon_club_end): банера нема; /game-mode → /game-mode-subscription з лендингом; з game_mode_enabled true — /game-mode → редірект на /game-mode-subscription, на /leads без «Turn off»/банера; enter не йшов
  shot: screens/r1/tc5.png, screens/r1/tc5-4.png
- TC6 — PASS: ilya-wholesaler@, /game-mode-subscription 1280 і 390 — лендингу і «Try Game Mode now»/«Start free trial» нема, є нотатка included; GET /user → 404; create/start/upgrade не йшли
  shot: screens/r1/tc6.png, screens/r1/tc6-390.png
- TC7 — PASS (було й до змін): ilya-company-owner@, token included false; банера нема; /game-mode-subscription — лендинг, «Try Game Mode now» ×2, «Start free trial», без нотатки; /game-mode → /game-mode-subscription; GET /user 404
  shot: screens/r1/tc7.png
- TC8 — PASS (mocked token game_mode_end + GET /user trial + stop): сторінка «Subscription details», «Free trial / 5-day trial», «Cancel subscription», лендингу нема; Profile → Account: «Open Game Mode Subscription settings» → /game-mode-subscription; Cancel → «Yes» → POST /stop/qa-ISTL-7962-gms, тіло {}, 200. Увага: у деталях тріалу також видно нотатку «Game Mode is included with your Coupon Club or AutoMatch membership» — рішення людини 11.11 каже, що нотатку бачать лише ті, у кого доступ тільки безкоштовний; кейс цього не фіксує, тому не FAILED, але варто глянути
  shot: screens/r1/tc8.png
- TC9 — PASS (mocked GET /user неактивна підписка): «Activate» і «Start free trial» нема, є нотатка included; start не йшов
  shot: screens/r1/tc9.png
- TC10 — PASS (mocked token, create, PATCH картки, start 400 game_mode_included): після вибору картки діалог закрито, помилки оплати нема, показано нотатку included; POST /start/qa-ISTL-7962-gms → 400. Перший прогін без мока PATCH: PATCH до qa-ISTL-7962-* пішов у справжній BE (302, документа з таким id нема — нічого не записано), повторено з моком
  shot: screens/r1/tc10.png
- TC11 — PASS (mocked enter 503 / 403): 503 — тост «Game mode is unavailable», URL лишився /leads; 403 — перехід на /game-mode-subscription
  shot: screens/r1/tc11a.png
### Вердикт: PASS
Записи на dev: 1 зроблено · 1 прибрано · лишилось: нема
