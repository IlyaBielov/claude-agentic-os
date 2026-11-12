# План — ISTL-7951
Смуга: S — 4 файли, нового екрана нема: `settings.service.ts` + spec, коментар у `signup-email-verification.service.ts`, один рядок у `settings.component.ts`.
Шляхи FE — від `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7951/`; BE — від `/home/ilya/WebstormProjects/ispeedtolead/ispeedtolead-be/` (локальний checkout стоїть на `dev` — `.git/HEAD`).

## Розуміння
- Гілка вже має (усе в dev, PR #999 і #1007, НЕ перебудовується): крок «Check your inbox» з кодом / посиланням / сокетом, сторінку `/auth/confirm-email`, три флоу, Google без `email_verified`, панель «Email settings → Email validation», «Start again» замість «Email verification id is required», самоперевірку статусу вкладкою. Цей план — одна дельта поверх: AC21 (Sergey Maystrenko 11.11, spec fix; Stanislav Chernov 11.11 — BE на dev уже так).
- Що змінюється для користувача:
  - підтвердження email під час реєстрації є лише тоді, коли налаштування `email_validation_active` має значення `true`; якщо його нема, воно порожнє або будь-яке інше — кроку «Check your inbox» нема, лист не йде, реєстрація й гостьова покупка проходять без підтвердження (сьогодні FE в цих випадках крок показує, а BE його вже не вимагає);
  - діє однаково в main signup, гостьовій покупці, AutoMatch і для Google без `email_verified` — усі читають одне правило;
  - адмін: перемикач «Email validation» показує `deactivated` для всього, крім `true` (відсутнє й порожнє — уже так; зміниться лише для «сміттєвого» значення на кшталт `TRUE` / `1`).
- Чого не робимо:
  - «Start again» (C5) і самоперевірку вкладки (C6) не чіпаємо — зроблено в #1007 (`state.md`: research settled, гейт 11.11 12:18);
  - гостьова покупка «Missing required fields», `/set-password`, coupon-club без email-доказу — не в цьому PR (гейт плану 11.11 12:18);
  - створення налаштування на stage / qa / prod — релізний крок BE (seed-скрипт), не FE; реліз разом з мобілкою (ISTL-7982) — не крок FE;
  - варіанти signup a / b / default — недосяжні (гейт 11.11).
- Суперечності: нема. Sergey 11.11 виправив власний коментар 06.11 («on by default»), Stanislav 11.11 замінив власне 09.11 («when false, skip») — обидва тепер кажуть одне: лише `true`. BE-код це підтверджує (`modules/signup_verification/signupVerification.service.js:32-34`).

## Контракт FE↔BE
| Запит | Приклад запиту | Приклад відповіді | Помилка · порожньо | Доказ |
|---|---|---|---|---|
| `GET /api/settings` — звідки FE читає перемикач | — | `200 [ { "_id": "63aad5da2fe5b6157773e51a", "slug": "email_validation_active", "value": "false", "public": true, … }, … ]` — реальний рядок stl-dev (читання 11.11); BE віддає ЛИШЕ `public: true` | слага в списку нема (не створений АБО `public: false`) → FE: вимкнено · запит упав (8 с × 2 спроби) → кеш порожній → вимкнено (було: увімкнено) | `controllers/settings.js:116-120`; FE `src/app/core/services/settings.service.ts:371-373,439-457` |
| Правило BE, яке FE повторює рядок у рядок | значення налаштування | увімкнено ⇔ рядок є і `value === 'true'` | нема рядка → `null` → вимкнено · `''`, `'TRUE'`, `'1'`, `'on'`, `'false'` → вимкнено. BE читає рядок БЕЗ фільтра `public` | `modules/settings/setting.service.js:4-12`; `modules/signup_verification/signupVerification.service.js:32-34`; тест `…/tests/signupVerification.service.test.js:139-144` |
| `POST /api/auth/registration` без `email_verification_id` | `{ "email": "a@b.com", "phone": "+15551234567", "registration": "6a16…", … }` | вимкнено → проходить: `email_validated: false`, у реєстрації `email_verification: { verification_id: null, email, verified_via: "skipped_disabled", verified_at: null }` | увімкнено → `400 { "message": "Email verification id is required" }` (далі — «Start again», уже є) | `signupVerification.service.js:27-30,89-94`; `controllers/auth.js:711-720` |
| `POST /api/payment/first-time-lead` без `email_verification_id` | `{ "email": "a@b.com", "phone": "…", "registration": "…", … }` | вимкнено → перевірка пропускає (`emailVerificationId: null`) | увімкнено → `400 { "message": "Missing required fields" }` | `signupVerification.service.js:129-134`; `controllers/payment2.js:710-711` |
| Адмін вмикає перемикач там, де рядка нема: `POST /api/settings` | `{ "slug": "email_validation_active", "value": true }` — FE шле лише ці два поля | `201 { "slug": "email_validation_active", "value": "true", "public": false, … }` — BE бере з тіла тільки `slug` і `value`, `public` за схемою `false` | такий рядок BE вважає «увімкнено», а гість у `GET /api/settings` його не отримує → FE за новим правилом «вимкнено» → Open questions №1 | FE `src/app/pages/admin/settings/settings.component.ts:470-484`, `settings.service.ts:391-399`; BE `controllers/settings.js:188-194`; `models/Set.js:12-19` |
| Адмін перемикає наявний рядок: `PATCH /api/settings/:id` | `{ "value": false }` | `$set` тіла як є; `public` не змінюється, якщо не надісланий; надісланий `public: true` зберігається | — | FE `settings.component.ts:471-476`, `settings.service.ts:401-407`; BE `controllers/settings.js:204-226` (`:47-48` — тіло без `value` валідацію проходить) |
| seed-скрипт релізу | `node scripts/seedEmailValidationActiveSetting.js --apply` | створює `value: 'true', public: true`, наявний рядок не чіпає | — | `scripts/seedEmailValidationActiveSetting.js:23-28` |

## Хто ще це використовує
| Що змінюємо | Хто ще читає | Рішення |
|---|---|---|
| `SettingsService.emailValidationActive` (`src/app/core/services/settings.service.ts:80-85`) | `src/app/pages/auth/auth-store.service.ts:151-154` → `allSteps` `:184` (email-флоу) і `:186-190` (Google без `email_verified`) | не чіпаємо код — отримує нове правило, так і треба |
| | `src/app/core/services/signup-email-verification.service.ts:73-76` `isActive()` | код не чіпаємо; коментар «only the literal 'false' skips…» стає неправдою — переписати |
| | через `isActive()`: гостьова покупка `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-account-step/lead-checkout-account-step.component.ts:182`; AutoMatch `src/app/pages/auto-match-subscription/steps/auto-match-subscription-registration-card/auto-match-subscription-registration-card.component.ts:256-260` | не чіпаємо — отримують нове правило |
| | `src/app/core/services/settings.service.spec.ts:389-402` | міняємо — AC21 |
| | фейки: `auth-store.service.spec.ts:38-39,57` (власний сигнал), `signup-email-verification.service.spec.ts:30` (`() => true`), `…registration-card.component.spec.ts:48`, `lead-checkout-account-step.component.spec.ts:44` (`isActive: () => true`) | не чіпаємо — справжнього правила не читають |
| | `getSettingsCacheValue('email_validation_active')` | читачів нема (grep) |
| контрол форми адмінки `email_validation_active` (`src/app/pages/admin/settings/settings.store.ts:179`, початково `null`) | `email-settings/email-settings.component.html:7-11,17` (підпис `active` / `deactivated`, перемикач) | шаблон не чіпаємо — читає значення контролу |
| | `settings.component.ts:194-201` `assignForm()` — спільний цикл для всіх налаштувань | цикл не чіпаємо; після нього один рядок лише для цього контролу |
| | збереження `settings.component.ts:330-343,439,470-484` | не чіпаємо (хіба що гейт обере варіант (а) з Open questions №1) |

## Кроки
### AC21 (Sergey 11.11; він же AC18 «вимкнено») — підтвердження лише при `true`
- `src/app/core/services/settings.service.ts:80-85` — `emailValidationActive` = `…find(set => set.slug === 'email_validation_active')?.value === 'true'` (порт BE `setting.service.js:11` + `signupVerification.service.js:33-34`; той самий запис, що `buyoutEnabled` `:77-79`). Коментар `:80-81` замінити одним рядком: увімкнено лише при `'true'`, відсутнє = вимкнено, як на BE.
- `src/app/core/services/signup-email-verification.service.ts:73` — коментар під нове правило (код `:74-76` без змін).
- `src/app/core/services/settings.service.spec.ts:389-402` — таблицю розширити, тест «keeps the step when the slug is absent» перевернути (див. § Тести).
- `src/app/pages/admin/settings/settings.component.ts` `assignForm()` — після циклу `:195-201`: `this.form.controls.email_validation_active.setValue(this.settingsService.emailValidationActive())`. Кеш перед цим уже заповнений адмінським списком (`:183`), тож підпис і перемикач рахуються тим самим правилом; `setValue` контрол брудним не робить — зайвого збереження нема. Сьогодні: рядка нема → `null` → `deactivated` (уже відповідає AC21), `'TRUE'` / `'1'` → рядок truthy → `active` (не відповідає).
- Стани: порожньо — слага нема / `''` / `'TRUE'` / `'1'` → main signup: email → phone без «Check your inbox»; гостьова покупка — одразу перевірка телефону; AutoMatch — без діалогу; `send-code` не йде, `email_verification_id` у запиті нема · завантаження — `/auth/signup`, `/get-leads`, `/get-leads-signup`, `/auto-match-signup` і стрічка лідів чекають налаштування резолвером (`src/app/pages/auth/auth.routes.ts:19-22`; `src/app/app-routing.module.ts:19,42,50,222`) — значення відоме до екрана; гостьова покупка й AutoMatch читають його в момент кліку · помилка BE — `GET /api/settings` упав → резолвер пускає з порожнім кешем (`settings.service.ts:448-454`) → тепер «вимкнено»: якщо BE при цьому увімкнений — main signup на останньому кроці покаже «Start again» (уже є), повне перезавантаження читає налаштування знову; AutoMatch — текст під формою і повторне читання налаштувань (уже є); гостьова покупка — «Missing required fields» (не в цьому PR, гейт 11.11) · мобілка — не стосується, верстка не змінюється · роль/флаг/гість — гість; Google з `email_verified: true` — кроку нема за будь-якого значення; Google без нього — крок лише при `'true'` (`auth-store.service.ts:186-190`); рядок з `public: false` для гостя = відсутній → Open questions №1; адмін з `settings_managing` — підпис `deactivated` для всього, крім `'true'` · повернення на крок — перемикач змінили, поки сторінка відкрита: FE тримає прочитане при завантаженні (Sergey 06.11: «The FE may still show the step to a user who loaded the page before the switch»); увімкнули посеред проходу → «Start again» (уже є) · клавіатура — не стосується.

### AC1 / AC19 — з `true` крок «Check your inbox» лишається
- Коду не міняємо: при `'true'` `emailValidationActive` дає `true`, як і раніше; доведення — unit «`'true'` → `true`» і QA TC4.
- Стани: як у кроці AC21 вище, гілка `'true'` — після email «Check your inbox», далі телефон; помилки й завантаження без змін (#1007).

### AC21 · адмінка — створене з адмінки налаштування видиме сайту (гейт плану 11.11: варіант (а))
- `src/app/pages/admin/settings/settings.component.ts:470-484` — для слага `email_validation_active`: при зміні наявного рядка в `PATCH` слати ще `public: true`; при створенні (`POST`, рядка нема) — після відповіді дослати `PATCH { "public": true }` за `_id` з відповіді; упав другий запит → наявна помилка збереження, рядок лишається непублічним до наступного Save. Інші слаги не чіпаємо.
- Стани: порожньо — рядка нема → `POST` + `PATCH public` · рядок є → один `PATCH` з `public: true` · помилка BE — наявний діалог помилки збереження · завантаження / мобілка / клавіатура — без змін (наявна панель).

## Тексти з тікета
| AC | Де на екрані | Дослівно |
|---|---|---|
| AC21 | адмінка `/settings` → «Email settings» → заголовок панелі «Email validation», для всього, крім `true` | `deactivated` |
| AC21 | там само, для `true` | `active` |
(нових текстів нема; обидва підписи вже є — `email-settings.component.html:8,10`)

## Дизайн
UI не змінюється: нових елементів і стилів нема. Наявний крок «Check your inbox» з'являється або ні за значенням налаштування; наявний підпис в адмінці рахується тим самим правилом. `design.md` у `work/ISTL-7951/` нема (лишився в архіві r2) — для цієї дельти не потрібен.
- Ширини: не стосується.

## Тести
- AC18 · AC21 ★ unit: `src/app/core/services/settings.service.spec.ts` (`Email validation kill switch`) — `'true'` → `true`; `'false'`, `''`, `'TRUE'`, `'1'`, `'on'` → `false` (той самий набір, що в тесті BE `signupVerification.service.test.js:140`); слага нема → `false` (перевернутий «keeps the step when the slug is absent»); кеш ще не завантажений → `false`. QA: `GET **/api/settings` підмінено (без слага; потім з `value: ""`) → `/auth/signup`: після email одразу крок телефону, запиту `send-code` нема, у `POST /api/auth/registration` нема `email_verification_id`; гостьова покупка й AutoMatch з тією ж підміною — без «Check your inbox». На dev зараз значення `'false'` (stl-dev, читання 11.11), тому «відсутнє» показується підміною.
- AC1 · AC19 «з увімкненим усе працює як описано» (лишається) ★ unit: той самий spec — `'true'` → `true`; `src/app/pages/auth/auth-store.service.spec.ts:93-103` «puts the phone step right after the email confirmation» зелений без змін. QA: підміна `GET **/api/settings` зі слагом `"true"` → після email «Check your inbox».
- AC21, адмінка: збереження з адмінки шле `public: true` (TC6) ★ QA: перехоплені `POST /api/settings` і `PATCH /api/settings/*` — тіло з `public: true`.
- AC21, адмінка ★ QA: `GET **/api/settings/admin` підмінено — слага нема, потім `value: "TRUE"` → у «Email settings» підпис `deactivated`, перемикач вимкнений; `value: "true"` → `active`. Spec-а в `settings.component` нема — заводити його заради одного рядка не варто.

## Рішення
- Правило — в одному місці (`SettingsService.emailValidationActive`), порт умови BE; три флоу й Google отримують його без змін у власному коді.
- Адмінка бере те саме обчислене значення, а не свою копію умови — підпис не розійдеться з правилом.
- «Відсутнє» в QA показуємо підміною `GET /api/settings`: на dev налаштування є, а вимикати чи видаляти спільне налаштування заради кейсу не можна.
- `ispeedtolead-be#982` у панелі Jira OPEN, але правило «missing = off» і seed-скрипт є в локальному `dev` BE (`signupVerification.service.js:32-34`, `scripts/seedEmailValidationActiveSetting.js`) — не питання людині (`state.md`, research settled).

## Measurement
measure: not needed — одне порівняння в наявному `computed` і один рядок в адмінці; імпортів і шляху першого завантаження не чіпає.

## Open questions
- вирішено: Stanislav Chernov 11.11 («Or create it in Admin → Email settings → Email validation») vs код BE — створений з адмінки рядок непублічний; це №1 нижче.
- №1 — ВИРІШЕНО на гейті плану 11.11: (а) FE, крок «AC21 · адмінка» вище.
- (історія) №1 (обсяг / BE). Stanislav 11.11 пише, що налаштування на stage / qa / prod можна створити й через адмінку («Or create it in Admin → Email settings → Email validation»). За кодом так створений рядок непублічний: адмінка шле лише `slug` і `value` (`src/app/pages/admin/settings/settings.component.ts:477-480`), BE зберігає `public: false` (`controllers/settings.js:188-194`, `models/Set.js:16-19`). BE такий рядок читає (перевірка увімкнена — `setting.service.js:6`), а гість у `GET /api/settings` його не отримує (`controllers/settings.js:118`). Після нашої зміни FE вважатиме перевірку вимкненою → кожна email-реєстрація закінчується «We need to verify your email… Start again» по колу, гостьова покупка — «Missing required fields»; Google з підтвердженим email проходить. Зі старим правилом це ховалось (відсутнє = увімкнено). На dev рядок публічний, seed-скрипт теж створює публічний — проблема лише в шляху через адмінку. Що робимо: (а) рекомендую — FE в цій дельті (+1 місце в тому ж `settings.component.ts:470-484`): для цього слага при зміні слати ще `public: true`, а після створення дослати `PATCH { "public": true }` за `_id` з відповіді; якщо другий запит упаде, рядок лишиться непублічним до наступного збереження — адмін побачить помилку збереження; (б) просимо Stanislav, щоб `POST /api/settings` робив цей слаг публічним, FE нічого не додає й чекає BE; (в) нічого не міняємо, на релізі лише seed-скрипт, а Stanislav і Sergey отримують попередження, що вмикання через адмінку на середовищі без рядка зупиняє реєстрації.
