# QA-кейси — ISTL-7951
Джерела: опис · AC1, AC2, AC10, AC11 · AC18–AC21 (kill switch, коментар 37848) · коментарі C1 Sergey 06.11 (kill switch) · C2 Stanislav 09.11 (контракт send-code / verify-code) · C3 Danylo Lozenko 10.11 (7 FE-зауважень) · C4 Sergey 11.11 (spec fix: увімкнено лише при `true`, AC21) + Stanislav Chernov 11.11 (BE на dev рахує лише `'true'`; реліз — seed або «create it in Admin → Email settings → Email validation») · C5 Danylo Lozenko 11.11 («start again») · ретро `.claude/history/ISTL-7951/retro-1.md` § Регресійний QA-кейс · повернення ISTL-7911 R1 · BE ispeedtolead-be origin/dev `6255df21e` (`dfad97d87`) · макета нема (pen.dev без PNG)
Поза скоупом FE: C4 release note — створити налаштування `true` на stage / qa / prod (`scripts/seedEmailValidationActiveSetting.js`, Stanislav 11.11) — реліз BE · реліз разом з мобілкою — ISTL-7982 (Yevhen 09.11)
Не змінюється в раунді 3: AC3–AC9, AC12–AC17 — кейси r1 / r2 (`.claude/history/ISTL-7951/r1|r2/qa-cases.md`); тут лише правило `email_validation_active` (C4) і те, що від нього залежить
Репетиція: 2 з 4 P1 пройдено до дії (TC1, TC3; TC4 — шлях до «Check your inbox» той самий, що в TC1, окремо з `"true"` не проганявся) + P2 TC2, TC6 · старий код: відсутній slug → «Check your inbox — your leads are waiting.» (Step 2 of 7) і POST send-code `{ email, brand: "ispeedtolead", registration_id }`; значення `""` у гостьовій покупці → «Check your inbox» на Step 1 of 3; адмінка зі значенням `"TRUE"` → «Email validation active» — усе це проти AC21, тому `База:` у TC1–TC3 нема · TC6: відсутній slug в адмінці → «Email validation deactivated» уже на старому коді · переписано: адмінка — `/settings` → кнопка «Email settings» → «Email validation …» → switch «Active»; гостьова покупка — `/get-leads` → «Buy lead» → діалог «Checkout» · для логіну адміна потрібне справжнє POST /api/auth/token (інакше редірект на /auth/signup); POST /api/leads/first-time|public — справжні читання · на dev: settings `63aad5da2fe5b6157773e51a` `email_validation_active = "false"`, `public: true`; `phone_validation_active = "false"`; `sms_enabled = "true"`

Спільне для signup-кейсів: спільний рядок settings на dev не чіпати — стан налаштування задає підміна відповіді GET /api/settings (`page.route`: прибрати slug / замінити `value`); POST /api/auth/email → 200 `{ code: 200, message: "" }`, POST /api/registrations/create → `{ _id: "6a0000000000000000007951" }`, PATCH /api/registrations/update/:id, POST /api/auth/phone, send-code, verify-code, POST /api/auth/registration — підмінені, тіла запитів читаються. Email — `qa-istl-7951-r3-<n>@example.com`, новий на кейс. Налаштування читаються раз на завантаження застосунку — після зміни підміни потрібне повне перезавантаження сторінки.

## TC1 · P1 · C4 · AC18 · AC21 — Налаштування нема в settings: signup без «Check your inbox», одразу телефон
- Хто: гість, новий email; на dev нема: стану «slug відсутній» (на dev `"false"`) — GET /api/settings підмінено без `email_validation_active`
- Кроки: стан до дії — старий код на цьому стані показує «Check your inbox» · 1. http://localhost:4203/auth/signup → Email `qa-istl-7951-r3-1@example.com` → Continue
- Екран: «Add phone number» (Step 2 of 6), НЕ «Check your inbox — your leads are waiting.» (Step 2 of 7); поля коду з 6 клітинок і «Resend link in …» нема
- Запит: GET /api/settings (підмінений) — у списку нема `email_validation_active`; POST /api/auth/email і POST /api/registrations/create — як раніше; POST /api/v2/user/signup/email/send-code — жодного
- БД: — (registrations/create підмінений; лист не йде)
- Джерело: C4 Sergey 11.11 («A missing setting, an empty value or any other value means off: no "Check your inbox" step»; «FE … needs to check for 'true'») · AC21 · Stanislav 11.11 («show "Check your inbox" only when the setting is 'true'») · BE ispeedtolead-be origin/dev `modules/settings/setting.service.js:9-12` (`setting ? setting.value === 'true' : null`), `modules/signup_verification/signupVerification.service.js:33-34`
- Запис: нема — відповіді підмінені

## TC2 · P2 · C1 · AC21 — Гостьова покупка, значення порожнє: «Check your inbox» нема, далі оплата; крок видно на вузькому екрані
- Хто: гість; `phone_validation_active = "false"` на dev (справжнє); на dev нема: значення `""` — GET /api/settings підмінено `email_validation_active: ""`; POST /api/leads/first-time і /api/leads/public — справжні читання
- Кроки: стан до дії — старий код на цьому стані показує «Check your inbox» у Checkout · вікно 990×800 · 1. http://localhost:4203/get-leads → перша картка «Buy lead» → діалог «Checkout», «Create your account» (Step 1 of 3) 2. Full Name `QA Tester`, Email `qa-istl-7951-r3-2@example.com`, Phone Number `(202) 555-0123`, галочка згоди → Continue
- Екран: НЕ «Check your inbox — your leads are waiting.»; наступний крок — «Payment» (Step 2 of 3); підпис «Step … of 3» видно при ширині 990
- Запит: POST /api/v2/user/signup/email/send-code — жодного; Stripe / POST /api/payment/* не викликаємо (до оплати не доходимо)
- БД: — (registrations/create підмінений)
- Джерело: C1 Sergey 06.11 («every signup flow (main signup, get-leads-signup, auto-match-signup, guest first-lead purchase) skips the "Check your inbox" step») · C4 Sergey 11.11 («an empty value or any other value means off») · AC21 · повернення ISTL-7911 R1 (Step 1 of 2 сховано ≤991px у гостьовій покупці)
- Запис: гроші/назовні — покупка: до оплати не доходимо; send-code, registrations, auth/phone підмінені

## TC3 · P1 · C4 · AC21 — Адмінка: значення не `true` (`"TRUE"`) показано як «deactivated»
- Хто: адмін `ilya-admin@ispeedtolead.com` (`.claude/browser/.state/localhost-4203/admin.json`); на dev нема: значення `"TRUE"` — GET /api/settings/admin підмінено `email_validation_active: "TRUE"` (решта рядка справжня, `_id 63aad5da2fe5b6157773e51a`)
- Кроки: стан до дії — старий код показує «Email validation active» · 1. http://localhost:4203/settings 2. кнопка «Email settings» 3. «Email validation …» → розгорнути
- Екран: заголовок «Email validation deactivated» (червоне «deactivated»), switch «Active» вимкнений
- Запит: GET /api/settings/admin (підмінений) — `{ slug: "email_validation_active", value: "TRUE" }`; запису нема
- БД: — (читання; рядок лишається `value: "false"`)
- Джерело: C4 Sergey 11.11 («New AC 21: with the setting missing or not true … the admin toggle shows it as deactivated») · AC21 · BE `modules/settings/setting.service.js:11` (`"TRUE"` ≠ `'true'` → на BE вимкнено)
- Запис: нема — лише читання, відповідь підмінена

## TC4 · P1 · C2 · C3 · AC1 · AC19 — Значення `"true"`: крок є; нова вкладка до 60 с без нового листа; повторний signup у тій самій вкладці знову просить підтвердження
- Хто: гість, новий email A = `qa-istl-7951-r3-4@example.com`; на dev нема: увімкненого перемикача — GET /api/settings підмінено `email_validation_active: "true"`; send-code: перший → 200 `{ can_resend_at: T+60 с }`, повторний → 429 `{ can_resend_at: T+60 с, statusCode: 429, message: "Please wait a moment before requesting another code", code: "VERIFICATION_RESEND_COOLDOWN" }`; verify-code `{ code: "123456" }` → 200 `{ verification_id: "V1" }`
- Кроки: 1. http://localhost:4203/auth/signup → email A → Continue 2. до 60 с: нова вкладка http://localhost:4203/auth/signup → email A → Continue 3. ввести `123456` 4. у тій самій вкладці знову http://localhost:4203/auth/signup → email A → Continue (send-code → 200)
- Екран: крок 1 — «Check your inbox — your leads are waiting.» (Step 2 of 7), «Resend link in 0:5x»; крок 2 — те саме, без червоної помилки cooldown, кнопки Resend нема до кінця відліку; крок 3 — тост «Email confirmed — let's set up your feed.» знизу, «Add phone number» (Step 3 of 7); крок 4 — знову «Check your inbox»
- Запит: крок 1 — POST /api/v2/user/signup/email/send-code `{ email: A, brand: "ispeedtolead", registration_id: "6a0000000000000000007951" }`; крок 2 — нового send-code нема або 429 і відлік з `can_resend_at`; крок 3 — POST …/verify-code `{ email: A, code: "123456" }` → 200; крок 4 — новий send-code `{ email: A, registration_id }`, `V1` далі не надсилається
- БД: — (на справжньому BE: `signup_email_verifications` для A — один рядок, `verified_via: 'code'`; тут підмінено)
- Джерело: retro-1 § Регресійний QA-кейс для фіксу · C2 Stanislav 09.11 (send-code / verify-code, 30 хв, новий send інвалідовує старі) · C3 Danylo 10.11 п.1–4 · C4 («email confirmation is on only when email_validation_active has the value true») · AC1, AC2, AC10, AC11
- Запис: гроші/назовні — send-code шле лист → send-code / verify-code / registrations підмінені

## TC5 · P2 · C5 — Вимкнено на старті, BE відповів 400 «Email verification id is required»: зрозумілий текст і «Start again»
- Хто: гість, новий email; `email_validation_active = "false"` на dev (справжнє; або GET /api/settings підмінено `"false"`); «адмін увімкнув посеред signup» — POST /api/auth/registration підмінено 400 `{ message: "Email verification id is required" }`
- Кроки: 1. http://localhost:4203/auth/signup → Email `qa-istl-7951-r3-5@example.com` → Continue 2. «Add phone number» (Step 2 of 6): `(202) 555-0123`, згода → «Agree and continue» 3. «Create your account»: Full Name `QA Tester`, Password `QaTest7951!` → Continue 4. «Choose your role» → «Wholesaler/Flipper» 5. «0, haven't closed yet» 6. «What's your monthly budget for leads?» (Step 6 of 6) → «$200 - $1,000»
- Екран: діалог з текстом «We need to verify your email. Please start the registration again.» і кнопкою «Start again»; сирого «Email verification id is required» і кнопки «OK» нема
- Запит: один POST /api/auth/registration з `email: "qa-istl-7951-r3-5@example.com"`, без `email_verification_id` → 400; повторного POST /api/auth/registration FE сам не шле
- БД: — (відповідь підмінена; на справжньому BE 400 до створення user — ispeedtolead-be origin/dev `modules/signup_verification/signupVerification.service.js:91`)
- Джерело: C5 Danylo Lozenko 11.11 · Stanislav 11.11 («the registration still answers 400 {"message": "Email verification id is required"}») · гейт плану r2 11.11 (текст і «Start again»)
- Запис: нема — відповіді підмінені

## TC6 · P2 · C4 · AC21 — Адмінка: налаштування нема → «deactivated»; увімкнення створює рядок, який signup бачить
- Хто: адмін `ilya-admin@ispeedtolead.com`; на dev нема: відсутнього рядка — GET /api/settings/admin підмінено без `email_validation_active`; POST /api/settings і PATCH /api/settings/* перехоплюються `page.route`, тіло читається, відповідь підмінена (201 `{ _id: "6a00000000000000000079b1", slug: "email_validation_active", value: "true", public: <що піде> }`)
- Кроки: стан до дії — http://localhost:4203/settings → «Email settings» → «Email validation deactivated» · 1. switch «Active» → увімкнути 2. «Save»
- Екран: до дії — «Email validation deactivated», switch вимкнений; після Save — «Email validation active», без діалогу «The server rejected these settings…»
- Запит: POST /api/settings `{ slug: "email_validation_active", value: true }` (метод `add` — рядка нема), потім PATCH /api/settings/6a00000000000000000079b1 `{ public: true }` (гейт плану 11.11, варіант (а)); щоб signup побачив рядок, він має бути `public: true` (публічний GET /api/settings віддає лише `public: true` — BE `controllers/settings.js:118`; seed створює `value: 'true', public: true`), а BE create зберігає лише `slug` і `value` (`controllers/settings.js:190-193`, `models/Set.js` `public` default `false`) — вирішено на гейті плану 11.11
- БД: — (запис перехоплено; на справжньому BE очікується `settings { slug: "email_validation_active", value: "true", public: true }`)
- Джерело: C4 Sergey 11.11 (AC21 «the admin toggle shows it as deactivated») · Stanislav Chernov 11.11 («Or create it in Admin → Email settings → Email validation»; seed `public: true`) · BE ispeedtolead-be origin/dev `controllers/settings.js:116-130`, `:179-201`
- Запис: гроші/назовні — спільний рядок settings → POST / PATCH перехоплені, відповідь підмінена
- База: на старому коді PATCH з `public: true` нема — кейс відрізняє

## Питання
- вирішено (гейт плану 11.11, FE досилає `public: true`): Stanislav Chernov 11.11 («Or create it in Admin → Email settings → Email validation») vs BE origin/dev — адмінський POST /api/settings зберігає лише `slug` і `value` (`controllers/settings.js:190-193`, `public` default `false`), а signup читає публічний GET /api/settings (`Set.find({ public: true })`, `:118`); BE читає рядок без огляду на `public` (`modules/settings/setting.service.js:5`) → створений з адмінки рядок `true` вмикає перевірку на BE, FE її не бачить і пропускає крок → кожна реєстрація впирається в 400 і «Start again» (TC6): FE має дослати `public: true` (PATCH, як для warm-transfer slug-ів) чи це правка BE / лише seed
- ❓ стан: /auth/signup, гостьова покупка — GET /api/settings впав (5xx / timeout, `ensureLoaded` віддає порожній кеш): з правилом `=== 'true'` крок зникне, а BE з `true` вимагатиме доказ — тікет мовчить, чи це «налаштування відсутнє» (AC21)
- ❓ стан: AutoMatch (/auto-match-signup) при відсутньому / не `true` налаштуванні — C1 називає флоу, але кейсу тут нема: діалог «Check your inbox» там іде через Stripe-iframe (r2 TC9), а репетиції шляху без оплати нема
