# QA-кейси — ISTL-7939
Джерела: опис (How it works, Scope FE, Out of scope) · AC1–AC16 · коментар C1 Oleksii Tupota 2026-11-10 · макетів нема (design.md: за зразком warm-transfer-program-fields; before: design/shots/before/program-wt--default--1280.png) · BE origin/dev (PR #994 змерджено, b91e15ff1) · gate-нотатки 2026-11-10 (рівень — програма; AC15 — лише назва в словнику)
Поза скоупом FE: AC1–AC10 і AC11 у частині «the limit is ignored» (рішення продажу) — опис § Scope BE (autobuy.service.js), research digest «BE PR #994 змерджено в dev; лишився FE» · AC12 «every change is in the admin log» — опис § Scope BE (warm_transfer.program.js пише лог) · AC16 BE-частина — там же · C1 відкриті питання 1–6 (що рахується / скидає лічильник) — поведінка BE, FE лише показує regular_limit_state
Репетиція: 3 з 3 спробуваних P1 пройдено до дії (TC1, TC10, TC11); TC2–TC9 і TC12 стоять на тих самих маршруті й контролах, але потрібні стани ліміту, яких на dev нема (мок GET); TC13–TC14 — Vitest. Serve :4201 віддає гілку фічі (worktree, e419fed51), а не старий код → рядків `База:` нема. Логіни прийшли як «[object Object]» — вхід через .claude/browser/.state/localhost-4201/admin.json; гард записів мусить пропускати POST /api/auth/token, інакше застосунок розлогінює. На dev нема: програми з regular_limit_enabled = true, ліда/замовлення зі skip reason warm_transfer_quota, адміна без subscriptions_update.

Усі збереження тут — від адміна (програма чужого покупця) або в спільний рядок settings: за flow-dev-db § Writes вони мокаються, тому рядок «БД» каже, що записав би справжній BE (джерело — код BE), а verify перевіряє тіло запиту.

## TC1 · P1 · AC12 — Тогл «Limit regular sales» показує поле з 0 і підказкою з тікета; Save шле обидва поля одним PATCH
- Хто: ilya-admin@ (admin, `subscriptions_update` є); програма 6af0000000000000000b7896 «ISTL-7896 backend-test B (temp)» — warm transfer увімкнено, phone +18135550142, полів regular_limit_* у документі нема
- Кроки: до дії тогл вимкнено, поля «Regular leads between warm transfers» нема · 1. /auto-match/6af0000000000000000b7896 2. блок «Admin settings» → увімкнути switch «Limit regular sales» 3. Save (PATCH …/warm-transfer мок 200: тіло програми з regular_limit_enabled: true, regular_limit: 0 і regular_limit_state { limit: 0, count: 0, paused: true, paused_until: null })
- Екран: після кроку 2 — number-поле «Regular leads between warm transfers» зі значенням 0, під ним дослівно «0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer or the timeout passes.»; поки тогл вимкнено — поля й підказки нема
- Запит: рівно один PATCH /api/subscriptions/6af0000000000000000b7896/warm-transfer з { enabled: true, phone: "+18135550142", topup_only: false, regular_limit_enabled: true, regular_limit: 0 } — regular_limit числом, не рядком (BE: `Number.isInteger`, інакше 400); у PATCH /api/subscriptions/6af0000000000000000b7896 полів ліміту не треба (BE їх і так викидає — stripFromBody)
- БД: — (відповідь підмінена); справжній BE записав би subscriptions.warm_transfer.regular_limit_enabled = true, regular_limit = 0, regular_limit_since = час збереження
- Джерело: AC12 · опис § Scope FE (текст підказки) · BE modules/warm_transfer/warm_transfer.program.js:37-40, :94-96
- Запис: нема — відповідь підмінена (адмін, чужа програма — flow-dev-db § Writes)

## TC2 · P1 · AC12 — Ціле N > 0 зберігається числом і читається назад після перезавантаження
- Хто: ilya-admin@; програма 6af0000000000000000b7896 (WT on)
- Кроки: до дії ліміт вимкнено · 1. Увімкнути «Limit regular sales» 2. Ввести 3 3. Save (мок PATCH …/warm-transfer 200 з regular_limit_enabled: true, regular_limit: 3, regular_limit_state { limit: 3, count: 0, paused: false, paused_until: null }) 4. Перезавантажити (мок GET /api/subscriptions/id/6af0000000000000000b7896 з тими ж полями)
- Екран: після перезавантаження тогл увімкнений, у полі 3, «0 of 3 regular leads since the last warm transfer»
- Запит: PATCH /api/subscriptions/6af0000000000000000b7896/warm-transfer з regular_limit_enabled: true, regular_limit: 3 (число); GET /api/subscriptions/id/6af0000000000000000b7896 → warm_transfer.regular_limit = 3, regular_limit_state
- БД: — (відповідь підмінена); справжній BE: warm_transfer.regular_limit = 3, regular_limit_since оновлено (число змінилось)
- Джерело: AC12 · AC13 · BE warm_transfer.program.js:94-96, warm_transfer.quota.js:97-100
- Запис: нема — відповідь підмінена

## TC3 · P1 · AC12 — -1, 1.5, порожнє і текст не зберігаються: помилка під полем, запиту нема
- Хто: ilya-admin@; програма 6af0000000000000000b7896
- Кроки: 1. Увімкнути «Limit regular sales» 2. По черзі: ввести -1 → Save; 1.5 → Save; очистити поле → Save; ввести «abc» → Save
- Екран: для кожного значення — помилка під полем «Regular leads between warm transfers»; збережені значення не змінюються
- Запит: PATCH …/warm-transfer і PATCH /api/subscriptions/:id не відправляються жодного разу
- БД: —
- Джерело: AC12 «-1, 1.5, empty or text can't be saved (field error on FE …)»
- Запис: нема

## TC4 · P1 · AC12 — Вимкнення тогла лишає число
- Хто: ilya-admin@; програма 6af0000000000000000b7896 з мок-GET warm_transfer.regular_limit_enabled = true, regular_limit = 4 — на dev нема: програми з увімкненим лімітом
- Кроки: до дії тогл увімкнений, у полі 4 · 1. Вимкнути «Limit regular sales» 2. Save (мок 200 з regular_limit_enabled: false, regular_limit: 4, regular_limit_state: null) 3. Знову увімкнути тогл
- Екран: після кроку 1 поле зникає; після кроку 3 у полі 4, не 0
- Запит: PATCH …/warm-transfer з regular_limit_enabled: false; regular_limit або 4, або відсутній (BE тоді лишає збережене)
- БД: — (відповідь підмінена); справжній BE: regular_limit_enabled = false, regular_limit = 4
- Джерело: AC12 «turning it off keeps the number» · опис § How it works · BE warm_transfer.program.js:38
- Запис: нема — відповідь підмінена

## TC5 · P1 · AC13 — Лічильник «X of N» без паузи
- Хто: ilya-admin@; мок GET /api/subscriptions/id/6af0000000000000000b7896 з regular_limit_enabled: true, regular_limit: 2, regular_limit_state { limit: 2, count: 1, paused: false, paused_until: null } — на dev нема: програми з лімітом і регулярними ордерами
- Кроки: відкрити /auto-match/6af0000000000000000b7896
- Екран: «1 of 2 regular leads since the last warm transfer»; рядка «Regular leads paused until …» нема
- Запит: GET /api/subscriptions/id/6af0000000000000000b7896 → regular_limit_state { limit, count, paused, paused_until }
- БД: —
- Джерело: AC13 · опис § Scope FE · BE warm_transfer.quota.js:104-109, autobuy.controller.js:519
- Запис: нема

## TC6 · P1 · AC13 — Пауза N > 0 з датою
- Хто: ilya-admin@; мок regular_limit_state { limit: 2, count: 2, paused: true, paused_until: 1794000000000 } — на dev нема
- Кроки: відкрити /auto-match/6af0000000000000000b7896
- Екран: «2 of 2 regular leads since the last warm transfer» і «Regular leads paused until a warm transfer or <date, time>», де дата й час = paused_until (epoch мс) у форматі дат, уже вживаному на сторінці програми; без «Invalid Date» / «NaN»
- Запит: GET /api/subscriptions/id/6af0000000000000000b7896
- БД: —
- Джерело: AC13 · опис § Scope FE · research gate 2026-11-10 (формат дати сторінки) · BE warm_transfer.quota.js:57-58 (paused_until = використано + таймаут)
- Запис: нема

## TC7 · P1 · AC13, AC8 — Ліміт 0: пауза без дати (рішення гейту плану 11.11 — як Олексій)
- Хто: ilya-admin@; мок regular_limit_enabled: true, regular_limit: 0, regular_limit_state { limit: 0, count: 0, paused: true, paused_until: null } — саме це віддає BE dev для ліміту 0; програми з лімітом на dev нема
- Кроки: відкрити /auto-match/6af0000000000000000b7896
- Екран: лише «Regular leads paused until a warm transfer» (рядка «0 of 0 …» нема) — без «or …», без «Invalid Date» / «null» / «01.01.1970»
- Запит: GET /api/subscriptions/id/6af0000000000000000b7896 → regular_limit_state.paused_until = null
- БД: —
- Джерело: гейт плану 2026-11-11 «Робити як Олексій сказав» · C1 · Oleksii Tupota 2026-11-10 («limit 0 … the timeout does not apply») · BE warm_transfer.quota.js:49 · AC13 · опис § Scope FE (рядок «X of N»)
- Запис: нема

## TC9 · P1 · AC13 — Після Save стан ліміту з відповіді PATCH …/warm-transfer не губиться після другої відповіді
- Хто: ilya-admin@; програма 6af0000000000000000b7896, ліміт вимкнено
- Кроки: 1. Увімкнути «Limit regular sales», ввести 2 2. Save; мок PATCH …/warm-transfer 200 з regular_limit_state { limit: 2, count: 0, paused: false, paused_until: null }; мок PATCH /api/subscriptions/6af0000000000000000b7896 200 з документом програми БЕЗ regular_limit_state (так відповідає BE адміну)
- Екран: без перезавантаження «0 of 2 regular leads since the last warm transfer» видно і після обох відповідей
- Запит: PATCH …/warm-transfer → 200 з regular_limit_state; PATCH /api/subscriptions/:id → 200 без regular_limit_state
- БД: — (відповіді підмінені)
- Джерело: AC13 · BE warm_transfer.program.js:113 (state у відповіді WT) · autobuy.controller.js:1307-1311 (адміну — документ без regular_limit_state)
- Запис: нема — відповідь підмінена

## TC10 · P1 · AC11 — Warm transfer вимкнено: тогла, поля й рядків стану нема
- Хто: ilya-admin@; програма ilya-wholesaler@ AutoMatch #6 6a70673c41cb740c7644ffbb (warm_transfer нема — WT off); для другої половини мок GET тієї ж програми з warm_transfer { enabled: false, regular_limit_enabled: true, regular_limit: 3 }
- Кроки: 1. /auto-match/6a70673c41cb740c7644ffbb 2. Увімкнути «Enable warm transfers» 3. Вимкнути його назад (без Save)
- Екран: на кроці 1 і 3 — ні «Limit regular sales», ні поля, ні «… of … regular leads», ні «paused until»; на кроці 2 тогл з'являється (на мок-даних — увімкнений, у полі 3)
- Запит: лише GET /api/subscriptions/id/6a70673c41cb740c7644ffbb; PATCH нема
- БД: —
- Джерело: AC11 «the toggle is hidden» · опис § How it works · BE warm_transfer.quota.js:16 (ліміт діє лише з enabled), :105 (state = null)
- Запис: нема

## TC11 · P1 · AC14 — Налаштування: «Regular-sales limit timeout, minutes» показує значення з dev і зберігає ціле > 0
- Хто: ilya-admin@; рядок settings 6af32d6a81cf14198cb7bc35 slug warm_transfer_quota_timeout_minutes = "4320" на dev
- Кроки: 1. /settings → панель «AutoMatch» → «Warm transfer» 2. Поле «Regular-sales limit timeout, minutes» = 4320 3. Ввести 5000 4. Save (мок PATCH 200 з { value: "5000" })
- Екран: поле поруч із «Price» / «Caller ID», після кроку 2 — 4320; після Save — 5000, без помилки
- Запит: PATCH /api/settings/6af32d6a81cf14198cb7bc35 з { value: 5000 } (рядком "5000" його робить BE)
- БД: — (відповідь підмінена); справжній BE: settings{slug: 'warm_transfer_quota_timeout_minutes'}.value = "5000"
- Джерело: AC14 · опис § Scope FE · BE modules/warm_transfer/warm_transfer.settings.js:30-34
- Запис: нема — відповідь підмінена (спільний рядок settings — flow-dev-db § Writes)

## TC12 · P1 · AC14 — Таймаут 0, від'ємний, дробовий, порожній не зберігається
- Хто: ilya-admin@; той самий рядок settings = "4320"
- Кроки: /settings → «AutoMatch» → «Warm transfer»; по черзі 0 → Save; -5 → Save; 1.5 → Save; очистити → Save; далі мок PATCH /api/settings/6af32d6a81cf14198cb7bc35 → 400 «warm_transfer_quota_timeout_minutes: must be a whole number of minutes above 0» для значення, яке FE пропустить
- Екран: для кожного — помилка біля поля, збережене 4320 не змінюється (після перезавантаження 4320); на мок-400 — повідомлення BE видно
- Запит: PATCH /api/settings/6af32d6a81cf14198cb7bc35 не відправляється для 0, -5, 1.5, порожнього
- БД: settings.value лишається "4320"
- Джерело: AC14 · BE warm_transfer.settings.js:32
- Запис: нема

## TC13 · P1 · AC15 — Skip reason warm_transfer_quota має людську назву
- Хто: — ; на dev нема: ліда зі skip reason warm_transfer_quota (leads.autobuy_fail_description ~ warm_transfer_quota — 0), а на замовлення BE її не пише (минулого разу BLOCKED (дані)) — тому перевірка на рівні словника
- Кроки: Vitest для warm-transfer.utils / warm-transfer.copy: skipReasonLabel('warm_transfer_quota')
- Екран: — (план-гейт 2026-11-10: лише назва в словнику, сторінку ліда й таблицю раундів не чіпаємо)
- Запит: —
- БД: —
- Джерело: AC15 · план-гейт 2026-11-10 (user-context: «Regular sales limit used up») · BE modules/warm_transfer/warm_transfer.enums.js:43
- Очікуване: «Regular sales limit used up», не сирий «warm_transfer_quota»; мітки v1 без змін
- Запис: нема

## TC14 · P1 · AC16 — Vitest FE: валідація поля ліміту і поле таймауту
- Хто: розробник
- Кроки: Vitest для warm-transfer-program-fields і warm-transfer-settings
- Екран: —
- Запит: —
- БД: —
- Джерело: AC16 (FE-частина)
- Очікуване: тести є і проходять: ліміт — -1, 1.5, порожнє, текст відхилено; 0 і N прийнято; таймаут — 0, від'ємне, дробове, порожнє відхилено, ціле > 0 прийнято
- Запис: нема

## TC15 · P2 · AC12 — 400 від BE на ліміті: повідомлення біля поля, звичайні поля програми не записані
- Хто: ilya-admin@; програма 6af0000000000000000b7896
- Кроки: 1. Перемкнути «Receive leads on weekends» 2. Увімкнути «Limit regular sales», ввести 2 3. Save; мок PATCH …/warm-transfer → 400 { status: 400, type: "warm_transfer_regular_limit_invalid", field: "regular_limit", message: "Enter a whole number, 0 or more." }
- Екран: «Enter a whole number, 0 or more.» біля «Regular leads between warm transfers»; форма лишається з введеним; ніщо не показано як збережене
- Запит: PATCH …/warm-transfer → 400; PATCH /api/subscriptions/6af0000000000000000b7896 після нього НЕ відправляється
- БД: — (нічого не змінено: BE «Nothing was stored»)
- Джерело: повернення ISTL-7895 R4 · AC12 «400 on BE» · BE warm_transfer.program.js:40, autobuy.routes.js:1003
- Запис: нема — відповідь підмінена

## TC16 · P2 · AC12 — Вимкнений тогл після зміни числа: після перезавантаження форма показує те, що пішло на BE
- Хто: ilya-admin@; мок GET програми 6af0000000000000000b7896 з regular_limit_enabled: true, regular_limit: 4 — на dev нема
- Кроки: 1. Змінити число на 6 2. Вимкнути «Limit regular sales» 3. Save (мок 200: regular_limit_enabled false, regular_limit = значення з тіла запиту, а коли його нема — 4) 4. Перезавантажити (мок GET = відповідь PATCH) 5. Увімкнути тогл
- Екран: у полі те число, яке реально пішло в PATCH (6, якщо FE його надіслав; 4, якщо ні) — не «6 на екрані, 4 у БД»
- Запит: PATCH …/warm-transfer з regular_limit_enabled: false і regular_limit узгодженим з тим, що форма покаже після перезавантаження
- БД: — (відповідь підмінена); справжній BE: regular_limit = body.regular_limit або попереднє 4
- Джерело: повернення ISTL-7895 R3 · AC12 «turning it off keeps the number» · BE warm_transfer.program.js:38
- Запис: нема — відповідь підмінена

## TC17 · P2 · Out of scope «Showing the limit to the buyer» — власник не бачить і не отримує полів ліміту
- Хто: ilya-wholesaler@, своя програма AutoMatch #6 6a70673c41cb740c7644ffbb (минулого разу BLOCKED (дані): «/auto-match → landing» — тоді читати GET напряму з токеном власника)
- Кроки: увійти як ilya-wholesaler@, відкрити свою програму #6
- Екран: ні «Limit regular sales», ні «Regular leads between warm transfers», ні рядків стану
- Запит: GET /api/subscriptions/id/6a70673c41cb740c7644ffbb як власник: нема regular_limit_state, у warm_transfer нема regular_limit_enabled / regular_limit / regular_limit_since / regular_limit_reset_at
- БД: —
- Джерело: повернення ISTL-7895 R2 · опис § Out of scope · BE autobuy.controller.js:173 (OWNER_HIDDEN_PATHS), :519 (state лише адміну)
- Запис: нема

## TC18 · P2 · AC13 — regular_limit_state = null: рядків стану нема, без «undefined»
- Хто: ilya-admin@; програма 6af0000000000000000b7896 — справжній dev віддає regular_limit_state: null; другий прогін — мок з regular_limit_enabled: true, regular_limit: 3, regular_limit_state: null (BE не прочитав стан)
- Кроки: відкрити /auto-match/6af0000000000000000b7896
- Екран: немає «… of … regular leads» і «paused until»; немає «undefined», «null», «Invalid Date»; тогл і число як у відповіді (на мок-даних — увімкнений, 3)
- Запит: GET /api/subscriptions/id/6af0000000000000000b7896 → regular_limit_state: null
- БД: —
- Джерело: AC13 · BE warm_transfer.quota.js:105, :112-115, autobuy.routes.js:143 («null without the limit»)
- Запис: нема

## TC19 · P2 · AC12 — Адмін без subscriptions_update: 403, нічого не збережено
- Хто: адмін без `subscriptions_update` — на dev нема (ilya-admin@ його має) → мок PATCH …/warm-transfer 403
- Кроки: 1. /auto-match/6af0000000000000000b7896 2. Увімкнути «Limit regular sales», ввести 2 3. Save
- Екран: збереження не показано як успішне; у формі лишається введене
- Запит: PATCH …/warm-transfer → 403; PATCH /api/subscriptions/:id після нього не йде
- БД: —
- Джерело: опис («same admin check», «existing subscriptions_update permission») · BE warm_transfer.program.js:25-27
- Запис: нема — відповідь підмінена

## TC20 · P2 · AC12 — Повторне увімкнення warm transfer при увімкненому ліміті починає відлік з 0
- Хто: ilya-admin@; мок GET програми 6af0000000000000000b7896 з warm_transfer.enabled = false, regular_limit_enabled: true, regular_limit: 3 — на dev нема
- Кроки: 1. Увімкнути «Enable warm transfers» 2. Save (мок 200 з regular_limit_state { limit: 3, count: 0, paused: false, paused_until: null })
- Екран: «Limit regular sales» увімкнений, у полі 3, «0 of 3 regular leads since the last warm transfer»
- Запит: PATCH …/warm-transfer з enabled: true, regular_limit_enabled: true, regular_limit: 3
- БД: — (відповідь підмінена); справжній BE: regular_limit_since = час збереження
- Джерело: BE warm_transfer.quota.js:97-100, autobuy.routes.js:966 («warm transfer switched back on while it is on»)
- Запис: нема — відповідь підмінена

## TC21 · P2 · AC15 — Фільтр Warm transfer на /orders не пропонує warm_transfer_quota (вирішено: гейт плану 10.11)
- Хто: ilya-admin@
- Кроки: /orders → фільтр «Warm transfer» → відкрити список значень
- Екран: значення «Regular sales limit used up» у списку нема; решта значень v1 без змін
- Запит: — (якщо значення все ж є і його обрати: GET /api/orders?…&warm_transfer=warm_transfer_quota — BE його не знає й повертає всі замовлення без фільтра)
- БД: —
- Джерело: BE modules/warm_transfer/warm_transfer.enums.js:43 («never stored on an order»), :19-24, controllers/orders.js:396-397 · AC15
- Запис: нема

## Питання
- вирішено (гейт плану 2026-11-11 «Робити як Олексій сказав»; TC8 прибрано): Sergey Maystrenko (опис, AC8 — таймаут відновлює регулярні ліди) vs Oleksii Tupota (C1, 2026-11-10 — при ліміті 0 таймаут не діє, пауза до зарахованого warm transfer; BE dev так і працює) — TC7 і TC8 написано під обидва прочитання
- вирішено (гейт плану 2026-11-10 «Лише назва в словнику»): тікет («label … wherever v1 shows warm-transfer skip reasons» — v1 показує їх і у фільтрі /orders) vs BE (warm_transfer_quota на замовлення не пишеться, фільтр замовлень її ігнорує) — TC21 написано за BE
- вирішено (гейт плану 2026-11-10 «Роби як каже Сергій»): Ivan (per-buyer, окремий пермішен) vs Serhii (per-program, `subscriptions_update`, 02.11) — план-гейт 2026-11-10 узяв Serhii; з Ivan не узгоджено
- вирішено (гейт плану 2026-11-11 «Один рядок паузи»; TC7 — без «0 of 0»): program-wt — ліміт 0 — шаблон опису дає рядок «0 of 0 regular leads since the last warm transfer», але чи показувати його при 0 тікет окремо не каже (минула реалізація його ховала); TC7 очікує за шаблоном
- ❓ стан: program-wt — текст і момент показу помилки валідації числа (blur / Save) — тікет каже лише «field error on FE», макета нема
- ❓ стан: program-wt — помилка BE 500 / мережа на збереженні — тікет і BE не кажуть, що показати
- ❓ стан: program-wt і settings-wt — завантаження, вузький екран, клавіатура для нових контролів — джерела мовчать, макета нема
