
## round 1 · 2026-11-10 · tree 6d4f24e7102b8a30494dedd9025478b9bdcf24c5
Мок: PR #994 не в dev — GET /subscriptions/id/:id, PATCH …/warm-transfer, PATCH /subscriptions/:id і PATCH /settings/:id (та рядок warm_transfer_quota_timeout_minutes у GET /settings/admin) через page.route; жодного запису в dev не пішло. Рядки «БД» не перевірялись (запис мокнуто) — перевірено лише те, що FE відправив.
- TC1 — FAILED (код): тогл «Limit regular sales» ввімкнув, Save → PATCH …/warm-transfer одним запитом: {enabled, topup_only, phone, regular_limit_enabled: true, regular_limit: 0 (число)}; поле зі значенням 0 з'явилось, поки тогл вимкнений — поля нема. Але підказка під полем: «How many regular leads this program takes between warm transfers. 0 = warm transfer only.» (очікувалось з тікета: «0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer or the timeout passes.»). Після PATCH-WT іде ще PATCH /subscriptions/:id з рештою полів (існуюча поведінка).
  shot: screens/r1/tc1.png
- TC2 — PASS (mocked BE): 3 → PATCH з regular_limit_enabled: true, regular_limit: 3 (число); після reload тогл увімкнений, у полі 3, «0 of 3 regular leads since the last warm transfer».
  shot: screens/r1/tc2.png
- TC3 — PASS: -1, 1.5, порожнє, «abc» (number-input дає порожнє) → «Enter a whole number, 0 or more.» під полем + діалог «Form invalid. Check the warm transfer regular-sales limit»; жодного PATCH.
  shot: screens/r1/tc3.png
- TC4 — PASS (mocked BE): вимкнув тогл при 4, Save → PATCH {regular_limit_enabled: false} (regular_limit не йде — допустимо за кейсом); після повторного вмикання в полі 4.
  shot: screens/r1/tc4.png
- TC5 — PASS (mocked): «1 of 2 regular leads since the last warm transfer», рядка паузи нема.
  shot: screens/r1/tc5.png
- TC6 — PASS (mocked): «2 of 2 regular leads since the last warm transfer» + «Regular leads paused until a warm transfer or 11.06.2026, 4:20 PM» (формат MM.dd.yyyy, h:mm a, зона профілю; epoch 1794000000000 = 21:20Z → 4:20 PM EST).
  shot: screens/r1/tc6.png
- TC7 — PASS (mocked, з відхиленням від кейсу): лише «Regular leads paused until a warm transfer», без «Invalid Date»/«null». Рядка «0 of 0 regular leads…» нема — це рішення плану (plan.md: при ліміті 0 лише рядок паузи), кейс очікував обидва рядки; не рахую кодовим дефектом.
  shot: screens/r1/tc7.png
- TC8 — PASS (mocked, з тим самим відхиленням): тогл + 0 + Save → PATCH 200, без reload показано «Regular leads paused until a warm transfer» (з відповіді PATCH); рядка «0 of 0…» нема (план).
  shot: screens/r1/tc8.png
- TC9 — PASS: WT вимкнено (limit увімкнений у даних) — тогла, поля, рядків нема; увімкнув WT → тогл увімкнений, у полі 3; вимкнув назад → зник. Окремого PATCH при вимкненому WT не перевіряв (форма не змінювалась).
  shot: screens/r1/tc9.png
- TC10 — PASS (mocked settings row): /settings → AutoMatch → Warm transfer: поле «Regular-sales limit timeout, minutes» поруч із Price; 4320 → PATCH /api/settings/<id> з {value: 4320} (число, не рядок — рядком робить BE); після reload 4320.
  shot: screens/r1/tc10.png
- TC11 — PASS (mocked): 0, -5, 1.5, порожнє, «abc» → помилка «Enter a whole number of minutes above 0» біля поля + діалог, PATCH не йде. Мок 400 «warm_transfer_quota_timeout_minutes: must be a whole number of minutes above 0» → показано під полем і в діалозі; у полі лишається введене 90 до reload, після reload 4320 (кейс: «лишається попереднє» — неоднозначно, не FAILED).
  shot: screens/r1/tc11.png
- TC12 — BLOCKED (дані): на dev нема замовлення/ліда з skip reason warm_transfer_quota; за критиком причина на замовлення не пишеться, а warm-transfer-admin-details читає order.warm_transfer.reason — у браузері показати нічого.
- TC13 — PASS: fe-check test для warm-transfer-program-fields і warm-transfer-settings спеків на цьому дереві — PASS; спеки покривають -1, 1.5, порожнє, 0, N (12), вимкнений ліміт; таймаут 0, -5, 1.5, порожнє.
- TC14 — BLOCKED (дані): у company-owner/wholesaler нема програми AutoMatch (/auto-match → landing); відсікання полів робить BE PR #994, якого нема на dev. Компонент полів є лише в subscription2-admin.
- TC15 — PASS (mocked 403): PATCH …/warm-transfer → 403 → діалог з помилкою, значення в полі лишається, PATCH /subscriptions/:id не йде.
  shot: screens/r1/tc15.png
- TC16 — PASS (mocked 500): ввів 3 → PATCH 500 → діалог з помилкою; форма лишається з 3; основний PATCH не йде.
  shot: screens/r1/tc16.png
- TC17 — PASS (mocked): regular_limit_state = null → лічильника й паузи нема, без «undefined»/«Invalid Date»; тогл і число (3) як збережено.
  shot: screens/r1/tc17.png
- TC18 — PASS (mocked): WT вимкнено, ліміт 3 → увімкнув WT, Save → PATCH {enabled: true, …, regular_limit_enabled: true, regular_limit: 3}; після відповіді «0 of 3 regular leads since the last warm transfer» (count 0 з мок-відповіді).
  shot: screens/r1/tc18.png
- TC19 — BLOCKED (середовище): це перевірка BE PR #994, на dev його нема.
### Вердикт: FAIL (1 код)

## round 2 · 2026-11-10 · tree b62f4dc428541a4cc163d6f2fe5b5f5610eee5bc
Мок: PR #994 не в dev — GET /subscriptions/id/:id (поля ліміту й regular_limit_state), PATCH …/warm-transfer, PATCH /subscriptions/:id, PATCH /settings/:id та рядок warm_transfer_quota_timeout_minutes у GET /settings/admin через page.route; запису в dev не було. Рядки «БД» не перевірялись (запис мокнуто) — перевірено лише те, що FE відправив.
- TC1 — PASS (mocked BE): тогл вимкнений — поля нема; ввімкнув → поле зі значенням 0; підказка тепер дослівно з тікета «0 — warm-transfer leads only. N — after N regular leads, regular leads pause until the program gets a warm transfer or the timeout passes.» (R1 виправлено). Save → PATCH …/warm-transfer {enabled, topup_only, phone, regular_limit_enabled: true, regular_limit: 0 (число)}; далі йде ще PATCH /subscriptions/:id (існуюча поведінка).
  shot: screens/r2/tc1.png
- TC2 — PASS (mocked BE): 3 → PATCH з regular_limit_enabled: true, regular_limit: 3 (число); після відповіді «0 of 3 regular leads since the last warm transfer».
  shot: screens/r2/tc2.png
- TC3 — PASS: -1, 1.5, порожнє, «abc» → «Enter a whole number, 0 or more.» під полем + діалог «Form invalid…»; PATCH не йде.
  shot: screens/r2/tc3.png
- TC4 — PASS (mocked BE): вимкнув тогл при 4 → PATCH {regular_limit_enabled: false} (regular_limit не йде, допустимо); після повторного вмикання в полі 4.
  shot: screens/r2/tc4.png
- TC5 — PASS (mocked): «1 of 2 regular leads since the last warm transfer», рядка паузи нема.
  shot: screens/r2/tc5.png
- TC6 — PASS (mocked): «2 of 2 regular leads…» + «Regular leads paused until a warm transfer or 11.06.2026, 4:20 PM» (формат і зона як у r1).
  shot: screens/r2/tc6.png
- TC7 — PASS (mocked, відхилення від кейсу як у r1): лише «Regular leads paused until a warm transfer», без «Invalid Date»/«null»; рядка «0 of 0…» нема — рішення плану, не код-дефект.
  shot: screens/r2/tc7.png
- TC8 — PASS (mocked, те саме відхилення): тогл + 0 + Save → без reload показано «Regular leads paused until a warm transfer» з відповіді PATCH.
  shot: screens/r2/tc8.png
- TC9 — PASS: WT вимкнено → тогла й поля нема; увімкнув WT → тогл увімкнений, у полі 3; вимкнув назад → зник.
  shot: screens/r2/tc9.png
- TC10 — PASS (mocked settings row): /settings → AutoMatch → Warm transfer: поле «Regular-sales limit timeout, minutes»; зміна значення → PATCH /settings/<id> {value: 5000} (число, рядком його робить BE).
  shot: screens/r2/tc10.png
- TC11 — PASS (mocked): 0, -5, 1.5, порожнє, «abc» → «Enter a whole number of minutes above 0» + діалог, PATCH не йде. Мок 400 → «warm_transfer_quota_timeout_minutes: must be a whole number of minutes above 0» біля поля; у полі лишається введене до reload (неоднозначно, не FAILED).
  shot: screens/r2/tc11.png
- TC12 — BLOCKED (дані): на dev нема замовлення/ліда зі skip reason warm_transfer_quota; причина на замовлення не пишеться (критик).
- TC13 — PASS: fe-check test для спеків warm-transfer-program-fields і warm-transfer-settings на дереві b62f4dc42 — PASS.
- TC14 — BLOCKED (дані): у company-owner/wholesaler нема програми AutoMatch з warm transfer; відсікання робить BE PR #994.
- TC15 — PASS (mocked 403): PATCH …/warm-transfer 403 → діалог з помилкою, значення 3 лишається, PATCH /subscriptions/:id не йде.
  shot: screens/r2/tc15.png
- TC16 — PASS (mocked 500): ввів 3 → PATCH 500 → діалог з помилкою; форма лишається з 3; основний PATCH не йде.
  shot: screens/r2/tc16.png
- TC17 — PASS (mocked): regular_limit_state = null → лічильника й паузи нема, без «undefined»/«Invalid Date»; тогл і число 3 як збережено.
  shot: screens/r2/tc17.png
- TC18 — PASS (mocked): WT вимкнено, ліміт 3 → увімкнув WT, Save → PATCH {enabled: true, regular_limit_enabled: true, regular_limit: 3}; «0 of 3 regular leads since the last warm transfer».
  shot: screens/r2/tc18.png
- TC19 — BLOCKED (середовище): перевірка BE PR #994, на dev його нема.
### Вердикт: PASS

## round 3 · 2026-11-11 · tree 93333f1dfa5b8a4286f0ead2498569e55865dd0c
- TC1 — PASS (mocked WT PATCH): тогл → number-поле зі значенням 0 і підказкою дослівно; Save → PATCH …/warm-transfer {enabled:true, topup_only:false, phone:"+18135550142", regular_limit_enabled:true, regular_limit:0} (число). УВАГА: основний PATCH /subscriptions/6af…7896 у цьому прогоні не було замокано і він пішов у справжній BE (200): тіло без полів ліміту, значення форми як були (providers [], tags [], only_phone_verified true, custom_rate 1…); у БД змінився лише date_updated, warm_transfer без regular_limit_*. Далі всі прогони мокали обидва PATCH.
  shot: screens/r3/tc1.png
- TC2 — PASS (mocked): ввів 3 → PATCH {regular_limit_enabled:true, regular_limit:3} числом; після відповідей «0 of 3 regular leads since the last warm transfer». Reload-GET окремо не перевіряв (мок GET той самий).
  shot: screens/r3/tc2.png
- TC3 — PASS: -1, 1.5, порожнє → «Enter a whole number, 0 or more.» під полем, PATCH не йде (лічильник не змінився); «abc» у number-полі вводом не береться. 0 приймається (PATCH).
  shot: screens/r3/tc3_-1.png
- TC4 — PASS (mocked): ліміт 4, вимкнув → поле зникає, PATCH {regular_limit_enabled:false} (regular_limit не йде — допустимо); знову увімкнув → у полі 4.
  shot: screens/r3/tc4.png
- TC5 — PASS (mocked): «1 of 2 regular leads since the last warm transfer», рядка паузи нема.
  shot: screens/r3/t5.png
- TC6 — PASS (mocked): «2 of 2 …» + «Regular leads paused until a warm transfer or 11.06.2026, 4:20 PM»; без Invalid Date/NaN.
  shot: screens/r3/t6.png
- TC7 — PASS (mocked): ліміт 0 → лише «Regular leads paused until a warm transfer»; «0 of 0» нема, без «or …»/null/Invalid Date (рішення гейту 11.11).
  shot: screens/r3/t7.png
- TC9 — PASS (mocked): після Save з відповіддю WT зі state і основною відповіддю без state «0 of 3 …» лишається без reload.
  shot: screens/r3/tc2.png
- TC10 — PASS (mocked GET): WT off → ні тогла, ні поля, ні рядків стану; увімкнув WT → тогл увімкнений, у полі 3; вимкнув → зникло; PATCH не йшов.
  shot: screens/r3/tc10.png
- TC11 — PASS (mocked PATCH): /settings → AutoMatch → Warm transfer: поле «Regular-sales limit timeout, minutes» = 4320; 5000 → PATCH /settings/6af32d6a81cf14198cb7bc35 {value:5000}. Дельта раунду: .warm-transfer-settings__row має row-gap 20px; третє поле на y=908 = низ першого ряду (762+126) + 20.
  shot: screens/r3/tc11.png
- TC12 — PASS: 0, -5, 1.5, порожнє → «Enter a whole number of minutes above 0», PATCH не йде. Мок-400 цього раунду не повторював (r2: повідомлення BE видно).
  shot: screens/r3/tc11b.png
- TC13 — PASS: spec warm-transfer.utils.spec.ts (skipReasonLabel('warm_transfer_quota') = «Regular sales limit used up», не в мітках фільтра) — fe-check test PASS на дереві 93333f1df.
- TC14 — PASS: спеки warm-transfer-program-fields і warm-transfer-settings у тому ж fe-check test (PASS, з кешу того ж дерева).
- TC17 — PASS (обмежено): ilya-wholesaler@, своя програма #6 — на сторінці ні «Limit regular sales», ні полів, ні рядків стану; GET як власник 200, regular_limit_state нема. Програма без WT, тож warm_transfer-полів власнику не показати.
  shot: screens/r3/tc17.png
- TC18 — PASS (mocked): regular_limit_state null + ліміт 3 → рядків стану нема, без undefined/Invalid Date; тогл увімкнений, у полі 3.
  shot: screens/r3/t18.png
- TC15, TC16, TC19, TC20 — NOT-RUN (P2; r2 їх проходив на попередньому дереві, у r3 лише дельта row-gap)
- TC21 — BLOCKED (дані): /orders на цій збірці віддає 404 для адміна; фільтр перевірено лише специфікацією (значення нема у WARM_TRANSFER_FILTER).
  shot: screens/r3/tc21.png
### Вердикт: PASS
Записи на dev: 1 незаплановане (TC1: основний PATCH /subscriptions/6af0000000000000000b7896 пішов без мока, змінився лише date_updated; значення ті самі) · у ledger рядків нема · лишилось: нема

## round 4 · 2026-11-11 · tree 610b8b33f983cbf8b9b98a11ad9cbfd3f538b772
Дельта D1 (відступ рядків стану ліміту): прогнано TC5, TC6, TC7, TC9, TC18; GET програми підмінено через page.route, збережень нема.
- TC5 — PASS: «1 of 2 regular leads since the last warm transfer», рядка паузи нема; текст рядка починається з x=478.5 — там само, де підказка поля (x=478.5), відступ зверху 8px (підказка закінчується 1816.9, рядок з 1824.9), padding-left 16px
  shot: screens/r4/tc5.png
- TC6 — PASS: «2 of 2 …» і «Regular leads paused until a warm transfer or 11.06.2026, 4:20 PM», без Invalid Date/NaN; обидва рядки на лівому краї підказки, 8px під нею, між рядками 4px (22px крок)
  shot: screens/r4/tc6.png
- TC7 — PASS: лише «Regular leads paused until a warm transfer», без «0 of 0» і «or …»; ті самі відступи
  shot: screens/r4/tc7.png
- TC9 — PASS (mocked PATCH не гнано): у цьому раунді змінено лише стилі; розкладка стану ліміту перевірена на GET-моку (TC5–TC7); PATCH-потік не змінювався (r3 PASS), запитів PATCH цього раунду 0
- TC18 — PASS: при regular_limit_state: null рядків стану нема, без undefined/null/Invalid Date; тогл увімкнений, у полі 3
  shot: screens/r4/tc18.png
Примітка: у консолі 404 api.dev.is2l.net/ та 400 /subscriptions/leads-per-month і ERR_CONNECTION_REFUSED localhost:4200/favicon — не з дій кейсів.
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема
