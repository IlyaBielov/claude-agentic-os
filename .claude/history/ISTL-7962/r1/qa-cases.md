# QA-кейси — ISTL-7962
Джерела: опис · AC1–AC9 · коментар Vladimir Timonin 10.11 (C1–C4) · gate людини 11.11 (сторінка підписки лишається платним / тріалу, ховається лише для тих, у кого доступ тільки безкоштовний) · BE на dev: ispeedtolead-be origin/dev `controllers/auth.js:64-70` (authUser), `modules/game_mode_subscriptions/game_mode_subscriptions.service.js:106` (hasIncludedGameModeAccess), `game_mode_subscriptions.controller.js:595,791` (400 на start / upgrade) · istl-monorepo origin/dev `apps/user-service/src/modules/game-mode/game-mode.service.ts:98-145` (enter), `:39-73` (go-live) · макетів нема (лише «до»: design/shots/before/gms-landing--default--1280.png, --390.png, leads-header--default--1280.png)
Поза скоупом FE: AC3, AC4 — яка програма AutoMatch рахується активною, рахує BE (`hasIncludedGameModeAccess` / `activeProgramQuery`), FE лише читає `user.game_mode_included` (research digest: «FE бере рішення з поля game_mode_included»); що FE показує за цим прапорцем — TC5, TC7 · AC7 — білінг платних підписок (BE не чіпає їх, коментар Vladimir Timonin 10.11); FE-частина — TC8 · C4 — checkToken після зміни членства: «Recommended, not required by the ticket» (коментар Vladimir Timonin 10.11 п.7), рішення плану
Репетиція: 3 з 8 P1 пройдено до перевірки (TC1, TC6, TC7), TC5 — до стартового стану; TC2, TC3 — на старому коді банера нема, далі кроки не пройти; TC4, TC8 — на dev нема даних, моки · реальний `POST /api/auth/token?platform=web` на dev уже віддає `user.game_mode_included: true` для ilya-wholesaler@ і `false` для ilya-company-owner@ (запит пропущено крізь блок записів — він лише читає)

## TC1 · P1 · AC1 — Coupon Club без платного Game Mode бачить банер «Enter Game Mode»
- Хто: ilya-wholesaler@ — `coupon_club_end` = 2026-12-09, `game_mode_end` нема, `game_mode_enabled: false`, `game_mode_exited_at` = 2026-09-16, документа в `game_mode_subscriptions` нема (GET /api/game_mode_subscriptions/user → 404)
- Кроки: стан до дії: на старому коді банера в шапці нема · 1. Увійти, відкрити /leads на 1280. 2. Подивитись шапку. 3. Ширина 390: відкрити бокове меню.
- Екран: 1280 — у шапці кнопка «Enter Game Mode · PRACTICE» (`[data-testid=enter-game-mode-banner-topbar]`); 390 — у боковому меню «Enter Game Mode / Practice with demo leads» (`[data-testid=enter-game-mode-banner-menu]`). Пункт меню Game Mode у сайдбарі з'являється після входу в режим (TC2), до входу його нема.
- Запит: POST /api/auth/token?platform=web → 200, `user.game_mode_included: true`, `user.coupon_club_end: 1796835425000`, `user.game_mode_end: null`
- БД: —
- Джерело: AC1 · опис FE «hasGameModeAccess also accepts game_mode_included… turns on the "Enter Game Mode" banner» · коментар Vladimir Timonin 10.11 п.1 · BE `controllers/auth.js:64-70`
- Запис: нема

## TC2 · P1 · AC1, AC8 — вхід у Game Mode з банера без оплати, доступ не губиться після відповіді enter
- Хто: ilya-wholesaler@ (як у TC1, included через Coupon Club)
- Кроки: стан до дії: /leads, банер «Enter Game Mode · PRACTICE» у шапці (TC1) · 1. Натиснути банер. 2. Дочекатись відповіді enter. 3. Перейти по пункту меню Game Mode в сайдбарі (`/game-mode/my-crm`), потім назад на `/game-mode`. 4. Перезавантажити сторінку.
- Екран: відкривається `/game-mode` (сторінка режиму, не лендинг /game-mode-subscription), сайдбар у стані Game Mode (картка «Turn off anytime to exit Game Mode and go live.» і меню режиму); після кроків 3–4 користувач лишається в режимі, редіректу на /game-mode-subscription чи /leads нема; банера в шапці нема (він лише для тих, хто ще не в режимі); жодного вікна оплати.
- Запит: POST user/game-mode/enter (v2, user-service), тіло `{}` → 200 UserDto з `game_mode_enabled: true`, `game_mode_exited_at: null`; у відповіді `game_mode_included` нема — FE не мусить його загубити (C1); після перезавантаження POST /api/auth/token → `game_mode_included: true`. Запитів до /api/game_mode_subscriptions (create / start) нема.
- БД: users(ilya-wholesaler@).game_mode_enabled = true, .game_mode_exited_at = null; `game_mode_end` не з'явився; поля `game_mode_included` у документі нема; `game_mode_subscriptions` для користувача — 0 документів
- Джерело: AC1 · AC8 · AC9 · C1 (коментар Vladimir Timonin 10.11 п.2: «Without this, a Coupon Club or AutoMatch user loses access right after entering Game Mode») · monorepo `game-mode.service.ts:98-145`
- Запис: змінює users(ilya-wholesaler@).game_mode_enabled false → true, game_mode_exited_at 2026-09-16 → null → повернення: TC3 («Turn off» у картці Game Mode, POST go-live); `game_mode_exited_at` після повернення — новий час, не 2026-09-16 (той самий стан «вийшов із режиму»)

## TC3 · P1 · AC1 — вихід «go live» для included і банер знову доступний
- Хто: ilya-wholesaler@ одразу після TC2 (у режимі Game Mode)
- Кроки: стан до дії: /game-mode, сайдбар у стані Game Mode · 1. У картці Game Mode в сайдбарі натиснути перемикач «Turn off» (підтвердження нема). 2. Перейти на /leads.
- Екран: сайдбар повертається до звичайного меню; на /leads у шапці знову кнопка «Enter Game Mode · PRACTICE» (доступ лишився, користувач не в режимі); жодного вікна оплати.
- Запит: POST user/game-mode/go-live (v2) → 200 UserDto з `game_mode_enabled: false`, `game_mode_exited_at` = зараз; наступний POST /api/auth/token (якщо є) → `game_mode_included: true`
- БД: users(ilya-wholesaler@).game_mode_enabled = false, .game_mode_exited_at = час кроку 1; `game_mode_end` не з'явився
- Джерело: AC1 («They can enter Game Mode and go live, with no charge») · monorepo `game-mode.service.ts:39-73`
- Запис: змінює users(ilya-wholesaler@).game_mode_enabled / game_mode_exited_at → повернення: цей кейс сам і є поверненням стану після TC2 (game_mode_enabled знову false), після нього прибирати нічого

## TC4 · P1 · AC2 — активна програма AutoMatch дає той самий доступ і нотатку included замість лендингу
- Хто: ilya-company-owner@ (Coupon Club нема, `game_mode_end` нема, єдина програма 6899d47df2c4df2ce944855c на паузі) — на dev нема: акаунта з активною програмою AutoMatch (усі програми ilya-* на паузі; resume програми = автопокупка лідів, гроші). Мок: відповідь POST /api/auth/token з реального BE, у `user` підмінено `game_mode_included: true` (`coupon_club_end` лишається null); POST user/game-mode/enter → 200 `{ …user, game_mode_enabled: true, game_mode_exited_at: null }` без `game_mode_included` (реальний BE дав би 403)
- Кроки: стан до дії: без мока — банера нема, /game-mode-subscription показує лендинг (як TC7) · 1. Відкрити /leads на 1280. 2. Натиснути «Enter Game Mode · PRACTICE». 3. Відкрити /game-mode-subscription.
- Екран: 1 — банер у шапці є; 2 — відкривається `/game-mode`, користувач лишається в режимі; 3 — лендингу з «Try Game Mode now» і «Start free trial» нема, є нотатка included з формулюванням тікета (Game Mode входить у Coupon Club or AutoMatch) — той самий текст, що в TC6, без вибору слова за `coupon_club_end`
- Запит: POST /api/auth/token → `game_mode_included: true`, `coupon_club_end: null`; POST user/game-mode/enter → 200; POST /api/game_mode_subscriptions (create) не йде
- БД: — (відповіді підмінені)
- Джерело: AC2 · AC6 · опис «a note that Game Mode is included with their Coupon Club or AutoMatch» · рішення людини: state.md «plan settled — нотатка: робимо з формулюванням тікета в одній константі» (10.11, підтверджено research settled 11.11); порада Vladimir Timonin 10.11 п.3 вибирати слово за `coupon_club_end` не взята
- Запис: нема — відповідь підмінена

## TC5 · P1 · AC5 — членство скінчилось: банер зникає, /game-mode виводить геть
- Хто: ilya-wholesaler@ — справжній стан included (TC1); кінець Coupon Club на dev без прямого запису не зробити → мок: після кроку 1 відповідь POST /api/auth/token підмінено: `game_mode_included: false`, `coupon_club_end: 1762819200000` (2025-11-11, минуле), `game_mode_end: null`; для кроку 4 — додатково `game_mode_enabled: true`, `game_mode_exited_at: null` (користувач був у режимі)
- Кроки: стан до дії: /leads, банер «Enter Game Mode · PRACTICE» видно (на старому коді його нема — кейс не проходить на старому коді) · 1. Побачити банер. 2. Увімкнути мок, перезавантажити /leads. 3. Відкрити /game-mode в адресному рядку. 4. З моком «був у режимі» відкрити /game-mode, потім перейти на /leads.
- Екран: 2 — банера нема; 3 — редірект з /game-mode на /game-mode-subscription з лендингом купівлі («Try Game Mode now» — поточний флоу для того, хто без доступу); 4 — сторінка режиму не відкривається, сайдбар у звичайному стані, не в Game Mode
- Запит: POST /api/auth/token → `game_mode_included: false`; POST user/game-mode/enter не йде
- БД: —
- Джерело: AC5 · AC4 (пауза останньої програми — той самий прапорець `false`) · опис FE «a user in Game Mode is taken out of it by the existing guard on the next navigation or user refresh»
- Запис: нема — відповідь підмінена

## TC6 · P1 · AC6 — лише безкоштовний доступ: замість лендингу купівлі нотатка included
- Хто: ilya-wholesaler@ (included через Coupon Club, платної підписки / тріалу нема, GET /api/game_mode_subscriptions/user → 404)
- Кроки: стан до дії: на старому коді /game-mode-subscription показує лендинг із двома «Try Game Mode now» і «Start free trial» · 1. Відкрити /game-mode-subscription на 1280. 2. Те саме на 390.
- Екран: лендингу (`app-gms-landing`: hero з «Try Game Mode now», план зі «Start free trial», FAQ, фінальний CTA) нема на обох ширинах, як і будь-якої кнопки купівлі; є нотатка included з формулюванням тікета (Game Mode входить у Coupon Club or AutoMatch — одна константа, без вибору за `coupon_club_end`, рішення людини в state.md «plan settled — нотатка» 10.11). Порівняти з design/shots/before/gms-landing--default--1280.png і --390.png — там лендинг, тут його немає.
- Запит: POST /api/auth/token → `game_mode_included: true`; GET /api/game_mode_subscriptions/user → 404 «Game Mode subscription not found»; POST /api/game_mode_subscriptions (create), /start/:id, /upgrade/:id не йдуть
- БД: `game_mode_subscriptions` для ilya-wholesaler@ — 0 документів
- Джерело: AC6 · опис FE «Users with included access don't see the "buy Game Mode" CTA or the purchase landing (/game-mode-subscription). Instead they see a note…» · gate 11.11 «ховаємо її лише тим, у кого доступ тільки безкоштовний» · опис «No Stripe subscription or game_mode_subscriptions document is created for it»
- Запис: нема

## TC7 · P1 · AC6 — без included-доступу купівельний флоу без змін
- Хто: ilya-company-owner@ — Coupon Club нема, `game_mode_end` нема, єдина програма AutoMatch на паузі (бюджет 1000, картка, ціна, 1 штат) → `game_mode_included: false` на dev
- Кроки: 1. Відкрити /leads на 1280. 2. Відкрити /game-mode-subscription (1280, потім 390). 3. Відкрити /game-mode.
- Екран: 1 — банера «Enter Game Mode» нема; 2 — лендинг як на design/shots/before/gms-landing--default--1280.png і --390.png: «Try Game Mode now» (2 шт.), план зі «Start free trial», без нотатки про included; 3 — редірект на /game-mode-subscription
- Запит: POST /api/auth/token → `game_mode_included: false`; GET /api/game_mode_subscriptions/user → 404
- БД: —
- Джерело: AC6 («A user without it still sees the current purchase flow unchanged») · AC3 (програма на паузі доступу не дає — прапорець від BE `false`)
- Запис: нема
- База: вже так — кейс не відрізняє «зроблено» від «не зроблено»

## TC8 · P1 · AC7 — платна підписка / тріал + included: сторінка підписки лишається, скасувати можна
- Хто: ilya-wholesaler@ (Coupon Club, `game_mode_included: true`) — на dev нема: акаунта з Coupon Club і активною платною підпискою / тріалом Game Mode одночасно (ilya-wholesaler13/14/17/23/123 мають активну місячну підписку до 2027-09-17 без Coupon Club, їхнього логіна в .state нема). Мок: POST /api/auth/token — `game_mode_end: 1821204909300`, `game_mode_included: true`; GET /api/game_mode_subscriptions/user → 200 `{ _id: "qa-ISTL-7962-gms", active: true, plan: "trial", trial_end: 1821204909300, date_end: 1821204909300, stripe_subscription: "sub_qa", cost: 40 }`; POST /api/game_mode_subscriptions/stop/qa-ISTL-7962-gms → 200
- Кроки: 1. Відкрити /game-mode-subscription. 2. Profile → Account → Subscriptions: блок «Game Mode subscription». 3. На /game-mode-subscription натиснути «Cancel subscription», підтвердити.
- Екран: 1 — сторінка відкривається з «Subscription details» («Free trial», скільки днів лишилось) і кнопкою «Cancel subscription», як зараз; лендингу немає; 2 — кнопка «Open Game Mode Subscription settings» веде на /game-mode-subscription; 3 — скасування проходить як зараз
- Запит: GET /api/game_mode_subscriptions/user; POST /api/game_mode_subscriptions/stop/qa-ISTL-7962-gms, тіло `{}`: власник підтверджує в діалозі «так / ні» без причини, як у поточному коді (причину шле лише адмінський перегляд)
- БД: — (відповіді підмінені; справжній stop — Stripe)
- Джерело: C3 (коментар Vladimir Timonin 10.11 п.4 «Keep cancellation reachable») · gate 11.11 «сторінка підписки Game Mode лишається доступною тим, хто має активну платну підписку або тріал (скасовують там, як зараз)» · AC7 · опис «users can cancel themselves» · BE `POST /api/game_mode_subscriptions/stop/:id`
- Запис: нема — відповідь підмінена

## TC9 · P2 · AC6 — included з давньою неактивною підпискою: «Activate» і план купівлі не показуються
- Хто: ilya-wholesaler@ (included через Coupon Club) — на dev нема: документа `game_mode_subscriptions` з минулим `date_end` для цього акаунта. Мок: GET /api/game_mode_subscriptions/user → 200 `{ _id: "qa-ISTL-7962-old", active: false, plan: "month", date_end: 1760000000000 }` (2025-10-09)
- Кроки: стан до дії: на старому коді така підписка дає «Subscription details» з «Your subscription is not active. Click activate and choose a plan.», кнопкою «Activate» і блоком плану · 1. Відкрити /game-mode-subscription.
- Екран: кнопки «Activate» і блоку плану («Start free trial») нема; є нотатка included з формулюванням тікета (Game Mode входить у Coupon Club or AutoMatch, той самий текст, що в TC6) (активної платної підписки чи тріалу нема — доступ лише безкоштовний)
- Запит: GET /api/game_mode_subscriptions/user; POST /api/game_mode_subscriptions/start/:id не йде
- БД: —
- Джерело: AC6 · gate 11.11 («ховаємо її лише тим, у кого доступ тільки безкоштовний»)
- Запис: нема — відповідь підмінена

## TC10 · P2 · AC6 — купівля з відкритої раніше сторінки: 400 game_mode_included дає нотатку, не помилку
- Хто: ilya-wholesaler@ — сторінку відкрито до появи доступу: мок POST /api/auth/token з `game_mode_included: false`, `coupon_club_end: null`; POST /api/game_mode_subscriptions → 200 `{ _id: "qa-ISTL-7962-gms", active: false }` (справжній create створив би документ); вибір картки (якщо відкриється діалог) — запис картки на підписку підмінено 200; POST /api/game_mode_subscriptions/start/qa-ISTL-7962-gms → 400 `{ "message": "Game Mode is included with your Coupon Club or AutoMatch membership.", "type": "game_mode_included" }`
- Кроки: стан до дії: /game-mode-subscription з лендингом · 1. «Try Game Mode now» → прокрутка до плану. 2. «Start free trial». 3. Якщо відкрився вибір картки — вибрати наявну. 4. Дочекатись відповіді start.
- Екран: вікна помилки з текстом BE нема (старий код показує його як помилку оплати); замість цього — нотатка «Game Mode входить у вашу Coupon Club / AutoMatch»; кнопка не крутиться далі
- Запит: POST /api/game_mode_subscriptions/start/qa-ISTL-7962-gms → 400 `type: "game_mode_included"`
- БД: — (нічого не списано, відповіді підмінені)
- Джерело: C2 (коментар Vladimir Timonin 10.11 п.5 «Handle 400 type: 'game_mode_included' from start / upgrade… Show the "included" note instead of an error») · BE `game_mode_subscriptions.controller.js:595-597`, `:791-793`
- Запис: нема — відповідь підмінена

## TC11 · P2 · AC8 — enter: помилка сервера не веде на покупку, 403 веде як зараз
- Хто: ilya-wholesaler@ (included, банер у шапці — TC1). Мок POST user/game-mode/enter: а) 503; б) 403 `{ "message": "Game mode subscription required" }`
- Кроки: стан до дії: /leads, банер «Enter Game Mode · PRACTICE» · 1. З моком а) натиснути банер. 2. З моком б) натиснути банер ще раз.
- Екран: а) повідомлення про помилку або кнопка повтору; URL лишається /leads, переходу на /game-mode-subscription нема, кнопка не застрягає в завантаженні; б) перехід на /game-mode-subscription, як сьогодні
- Запит: POST user/game-mode/enter → 503 / 403
- БД: —
- Джерело: C2 (коментар Vladimir Timonin 10.11 п.6 «enter: a 403 goes to the purchase page as today. A 5xx shows an error or a retry and does not redirect to purchase») · AC8 · monorepo: subscription-service недоступний → 5xx, не 403 (коментар Vladimir Timonin 10.11, monorepo)
- Запис: нема — відповідь підмінена

## Питання
- ❓ стан: /game-mode-subscription — лише безкоштовний доступ — тікет «бачать нотатку» замість лендингу, gate 11.11 «ховаємо сторінку»: нотатка живе на цій сторінці на місці лендингу чи сторінка веде деінде (куди) — ні тікет, ні gate не кажуть, макета нема
- ❓ стан: нотатка included (TC4, TC6, TC9, TC10) — текст і вигляд на 1280 / 390: автор (Sergey Maystrenko) не відповів, макета нема; кейси перевіряють лише наявність нотатки, слово Coupon Club / AutoMatch і відсутність CTA
- ❓ стан: /game-mode-subscription — тріал + included — кнопка «Start paid plan now» (upgrade — це купівля, BE відповість 400 game_mode_included): ховати її за AC6 чи лишити й показати нотатку на 400 за C2 — тікет і gate не кажуть
- ❓ стан: /game-mode-subscription — 400 game_mode_included (TC10) — чи має після нотатки з'явитися банер «Enter Game Mode» без перезавантаження (оновлення user) — коментар каже лише «Show the "included" note»
