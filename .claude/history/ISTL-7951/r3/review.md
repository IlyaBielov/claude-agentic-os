## round 1 · tree 1f27afdd17fc854846dcc2b1beeda207d2e9643b · reviewer

## Огляд: ISTL-7951, дельта AC21 (підтвердження email лише при `'true'`) і публічність налаштування з адмінки

Дивився незакомічену дельту з 4 файлів (`git diff`) і те, як вона працює разом з уже наявним кодом гілки (`origin/main...HEAD`: main signup, гостьова покупка, AutoMatch, Google, панель адмінки). Код гілки з PR #999 і #1007 за планом не перебудовувався, тож його я перевіряв лише в місцях, які читають нове правило. Невідстежених файлів нема.

### Блокує
- `src/app/pages/admin/settings/settings.component.ts:492` — збереження розбите на два запити, і якщо другий падає, повторне Save стан не виправляє:
  - **Що відбувається.** Спочатку йде POST, потім PATCH `{public:true}`. Якщо POST пройшов, а PATCH упав, рядок уже є в БД (`value:'true'`, `public:false`). Але `outputData` після збереження ніхто не очищає, і для цього слага там так і лишається `method:'add'` з `_id:null`.
  - **Що буде на повторному Save.** Знову йде POST. Слаг у моделі `unique: true`, тому BE відповідає 500 E11000, адмін знову бачить модалку відмови, а `public` лишається `false`.
  - **Наслідок для користувачів.** Перемикач показує «active», BE перевірку вимагає, а гість цього рядка в `GET /api/settings` не отримує. За новим правилом FE вважає перевірку вимкненою. У main signup це дає «Email verification id is required», а далі «Start again» по колу; у гостьовій покупці — «Missing required fields».
  - **Чому це важливо.** План обіцяв, що рядок лишається непублічним лише «до наступного Save», а тікет (рядок 658) прямо називає створення через адмінку способом увімкнути налаштування. Обійти можна, тільки якщо вимкнути й знову ввімкнути перемикач: тоді `onChangeSetting` перераховує пункт на `edit`.
  - **Відтворення.** Середовище без рядка. Увімкнути перемикач, заблокувати `PATCH /api/settings/*`, натиснути Save. Потім розблокувати PATCH і натиснути Save ще раз, нічого не чіпаючи: 500 duplicate key.
  - **Fix.** Одразу після успішного POST переписати пункт `outputData` на `{method:'edit', _id: created._id}`. Інший варіант: визначати метод за `this.settings()` у момент відправки.

### Нотатки (не блокує)
- `settings.component.ts:356-371`, `:526` — повторне Save без змін знову шле POST уже створених слагів. Так само буває, коли перемикач клацнули до того, як `updateSettings()` повернувся. Це було й до дельти і стосується всіх слагів, не лише цього.
- Рядок `email_validation_active` зі значенням `'true'` і `public:false`, створений через панель до цієї дельти (панель на dev з #999), сам публічним не стане. Він стане публічним лише після будь-якого збереження цього перемикача. На dev рядок публічний (seed), тож це питання релізу на stage, qa і prod, а не FE.
- `settings.service.ts:82` — коли `GET /api/settings` падає, кеш порожній і тепер це означає «вимкнено». Якщо BE увімкнений, main signup дійде до «Start again». План цей стан прийняв (правило Sergey 11.11), а сторінки з гостьовою покупкою мають warm-start `ensureLoaded()` в `app.component.ts:283`.
- `implement.md`: екран адмінки (TC6) агент не дивився. Тіла `POST` і `PATCH` з `public: true` лишаються для verify.

### Пастки з архіву
- ISTL-7895 r2 (`:474`, POST без value): закрито. Після `assignForm` у контролі завжди boolean з `emailValidationActive()`, і навіть до завантаження перемикач дає `true` або `false`, тож `null` у `create` не потрапляє. PATCH `{public:true}` без `value` проходить валідацію BE: `validateSettingValue` при `value === undefined` повертає `null`.
- ISTL-7895 r1 (`:193`, фікстурний слаг у формі): `withMockSettings` у коді нема. Цикл `assignForm` не змінений, новий рядок пише лише в контрол `email_validation_active`.
- ISTL-7895 r1 (drift prettier): у дельті 4 файли плану, `.scss` не зачеплені.
- ISTL-7895 r2 (spec warm-transfer): не зачеплений.

### Перевірено, все гаразд
- Правило `?.value === 'true'` дослівно повторює BE (`setting.service.js:11`, `signupVerification.service.js:33-34`). Його читають `auth-store.service.ts:153` (main signup і Google без `email_verified`), `lead-checkout-account-step.component.ts:182` і `auto-match-subscription-registration-card.component.ts:257`, тож усі три флоу отримують нове правило без змін у власному коді.
- Spec покриває `'true'`, `'false'`, `''`, `'TRUE'`, `'1'`, `'on'`, відсутній слаг і незавантажений кеш (AC18, AC19, AC21). Зміна, про яку прямо просить тікет (рядок 632), виконана: тест «keeps the step when the slug is absent» перевернутий.
- Адмінка: `setValue(emailValidationActive())` після циклу контрол не бруднить, тож зайвого збереження нема. Підпис і перемикач рахуються тим самим правилом: `deactivated` для всього, крім `'true'` (AC21). Кеш у цей момент заповнений адмінським списком, а якщо його завантаження впало — публічним.
- PATCH при редагуванні шле `public: true` разом з `value`, і BE зберігає це через `$set`. Відповідь POST — сам документ з `_id` (`controllers/settings.js:188-194`). У гілці створення `switchMap` — одна підписка, без вкладених `subscribe`.
- Коментар у `signup-email-verification.service.ts:73` відповідає новому правилу. `fe-check` (tsc, lint, suite, build) — PASS.
## round 2 · tree b405e58ab976c0427c8c9356954f5640d1c14885 · fix delta

## Review: ISTL-7951, fix round 1 (delta 1f27afdd..b405e58a)

Блокуючих проблем немає. R1 виправлено, нових проблем дельта не приносить.

### Fix-round check
- R1 — fixed. У `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7951/src/app/pages/admin/settings/settings.component.ts:491-497` для `email_validation_active` POST чи PATCH тепер вирішує збережений рядок у `settings()`, а не `d.method` з черги. Рядок туди потрапляє двома шляхами:
  - `tap` одразу після успішного POST (`:502-506`), тобто ще до PATCH `{public:true}`;
  - `updateSettings()` після кожного збереження: відповідь адмінського списку вже містить створений рядок.

  Сценарій з fix-list:
  1. Перший Save шле POST (201), потім PATCH `{public:true}`, який падає (500) і показує модалку.
  2. Повторний Save без змін: `d.method` у `outputData` досі `'add'`, але `stored` знайдено. Тому йде `update(editData, stored._id)`, а `editData` для цього слага містить `{value, public:true}` (`:482-484`).
  3. POST-дубліката і E11000 немає, а `public` стає true.

  Повторна постановка в чергу (`onChangeSetting`, `:349-372`) читає `settings()` після оновлення і так само дає `edit` з правильним `_id`.
- Пастки з implement.md:
  - POST без value: перемикач завжди boolean, PATCH `public` надсилається лише після успішного POST (`switchMap`). Підтверджено.
  - Цикл `assignForm` дельта не чіпає.
  - Дельта змінює один файл (+19/−8), стороннього форматування немає.

### Blocking
Немає.

### Notes (not blocking)
- `settings.component.ts:491-494`: перевірку за `stored` обмежено слагом `email_validation_active`. Решта слагів, які створюються через POST, мають ту саму давню вразливість: якщо після POST повторити Save до оновлення списку, піде дубль POST. Вона була до цього тікета, дельта її не зачіпає.
- `settings.component.ts:502-506`: запис у `settings()` через `tap` насправді перекривається `updateSettings()` (`:541`), який після збереження виконується завжди. Він допомагає лише тоді, коли сам GET адмінського списку впаде. Тоді лишається й давня проблема: `updateSettings()` не має обробника помилок, і `isLoading` залишається true. Це теж поза дельтою.
- Unit-тесту на гілку «рядок уже є → PATCH, а не POST» немає. Implement.md залишає це на verify (TC6, через логін адміна). Доказом R1 є лише скріншот реалізатора `screens/impl/r1-after.png`, який я не перевіряв.
- У `settings()` немає `effect`/`computed`-читачів, які перезбирали б форму. Тож оновлення сигналу посеред збереження форму не скидає.

### Verified OK
- Тіло повторного запиту відповідає рядку контракту плану `PATCH /api/settings/:id`: `{value, public:true}` на `_id` збереженого рядка.
- Перший Save, коли рядка немає, працює як раніше: POST `{slug, value}`, потім PATCH `{public:true}`; помилка будь-якого з двох запитів додає слаг у `rejected` і показує модалку.
- Наявний рядок (`d.method === 'edit'`): `stored?._id ?? d._id` дає той самий id.
- Імпорт `tap` додано, вкладених subscribe немає.
