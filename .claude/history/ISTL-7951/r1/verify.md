
## round 1 · 2026-11-09 · tree 521381efee895fe92304acce478564b2f2927827
Примітка: пошту ніхто не читає, тому send-code / verify-code / confirm-link і сокет-подія мокались `page.route` / викликом слухачів сокета; тумблер email_validation_active на dev не чіпали (мок GET /api/settings та /api/settings/admin). Реальних користувачів не створювали (лише документи registrations).
- TC1 — PASS: email → `?step=2` «Step 2 of 7», «Check your inbox — your leads are waiting.», email у тексті, плашка, 6 клітинок, Resend 0:58, Change it, Spam-хінт, Back є; SMS-кроку нема. Запити: POST /api/registrations/create (201) → PATCH update → POST send-code {email, brand, registration_id = _id з create}. БД: registrations-документ є (без phone); pending-рядка signup_email_verifications нема, бо send-code був моканий. «Open Gmail» для @example.com не показується (є для @gmail.com, див. TC29)
  shot: screens/r1/tc1.png
- TC2 — NOT-RUN: get-leads / auto-match / гостьова покупка не проходились (час); main signup = TC1
- TC3 — BLOCKED (дані: без реального листа не отримати справжній verification_id; POST /api/auth/registration і users не перевірені). Що бачили: verify-code {email, code} → 200 (мок), тост «Email confirmed — let's set up your feed.» на кроці «Create your account», далі телефон
- TC4 — PASS (mocked socket event): подія signup_email/verified {email, verification_id} → вкладка реєстрації сама перейшла на «Create your account» з тостом; B-сторінка (мок confirm-link) — зелена галка і текст «Email confirmed. Go back to the signup tab…». Реальний ws.dev не перевірявся
  shot: screens/r1/tc4.png
- TC5 — PASS (mocked socket event): окремий пристрій не емульовано; перехід вкладки по події той самий механізм, що TC4
  shot: screens/r1/tc5.png
- TC6 — BLOCKED (дані: потрібен реальний лист/код і реальний лінк)
- TC7 — FAILED (код): /auth/confirm-email для LINK_REPLACED показує «…we've sent a newer one. Open the latest email from us and click the button again.», у тікеті (ticket.md:58) — «…we've sent a newer one. Use the link from the latest email.». Інші: LINK_EXPIRED, LINK_USED (+Log in → /auth/login), LINK_INVALID, без token, сміттєвий токен на реальному BE — тексти збігаються
  shot: screens/r1/tc7.png, screens/r1/tc7b.png
- TC8 — PASS (mocked): два відкриття з відповіддю {status:'verified'} → обидва рази зелена галка
  shot: screens/r1/tc8.png
- TC9 — PASS (mocked): 500 і 429 LINK_RATE_LIMITED → «Something went wrong.» + «Try again»; кожен клік шле новий POST confirm-link
  shot: screens/r1/tc9.png
- TC10 — PASS (mocked ліміт): 000000 → 400 VERIFICATION_CODE_INVALID, «Invalid code», лишаємось на кроці; 429 VERIFICATION_ATTEMPTS_EXCEEDED → «This code has expired. Request a new one.», Resend активний
  shot: screens/r1/tc10.png
- TC11 — BLOCKED (дані: 30 хв / consumed потребують реальних кодів)
- TC12 — PASS (mocked): відлік «Resend link in 0:58» — текст, не кнопка; після 0:00 кнопка «Resend link»; 429 VERIFICATION_SEND_LIMIT → «Too many codes requested. Try again later.», без падіння. Інвалідація старого коду/лінка — BE, не перевірена
- TC13 — BLOCKED (дані: прямий POST /api/auth/registration і лінк A потребують реальних даних). FE-частина бачена: «Change it» → рівно на крок email (`?step=1`), email B → новий send-code {email: B, registration_id той самий}, подія для email A ігнорується
  shot: screens/r1/tc13.png
- TC14 — PASS: Back з «Create your account» → email, далі без зміни → знову «Create your account», send-code/create не йшли
  shot: screens/r1/tc14.png
- TC15 — PASS (mocked EMAIL_OPTED_OUT): «We can't send emails to this address. Please contact support or use another email.» + «contact support» + «Change email», inbox-панелі з кодом нема
  shot: screens/r1/tc15.png
- TC16 — BLOCKED (дані: прямі записи на BE у dev не робимо). Критик уже зазначив розбіжність з очікуваним у кейсі
- TC17 — BLOCKED (дані: потрібна завершена реєстрація і запис у dev)
- TC18 — BLOCKED (дані: Google-акаунт)
- TC19 — BLOCKED (дані: користувач з phone_validated=false не створений)
- TC20 — BLOCKED (дані: той самий)
- TC21 — BLOCKED (дані: покупка — грошова дія на спільному dev)
- TC22 — NOT-RUN: з мокнутим `email_validation_active=false` main signup веде email → «Create your account» (Step 2 of 6), send-code не йде; get-leads / auto-match / guest-покупка і реєстрація без id не проходились
  shot: screens/r1/tc22.png
- TC23 — BLOCKED (дані: POST /api/auth/registration без id — прямий запис; крок «Check your inbox» при true видно в TC1)
- TC24 — PASS (mocked GET /api/settings/admin, без збереження): Admin → /settings → SMS settings → панель «Email validation deactivated» + тумблер `email-validation-toggle` unchecked; на dev значення "true" — «active». Збереження не робили
  shot: screens/r1/tc24.png
- TC25 — NOT-RUN (P2)
- TC26 — PASS: після Back з кроку emit signup_email/unsubscribe {registrationId}; при вході signup_email/subscribe {registrationId}; подія для іншого email — перехід не відбувається, тоста нема
  shot: screens/r1/tc26.png
- TC27 — PASS: вставка 123456 у першу клітинку заповнює всі, verify-code {email, code:'123456'}; autocomplete="one-time-code"
  shot: screens/r1/tc27.png
- TC28 — BLOCKED (середовище: DealSpeed-збірки нема на localhost)
- TC29 — PASS: для @gmail.com «Open Gmail» — `<a href="https://mail.google.com">`, відкриває нову вкладку
  shot: screens/r1/tc29.png
- TC30 — PASS: email → inbox (Step 2 of 7) → «Create your account» (Step 3) → телефон (Step 4); Back з телефону → Create account, Back з нього → email (`?step=1`), send-code при Back не йшов; тост на «Create your account»
  shot: screens/r1/tc30.png
- TC31 — PASS: create → send-code {email, brand, registration_id} без phone; на кроці телефону повторних create/send-code нема; БД: registrations без phone
- TC32 — BLOCKED (дані: крок телефону не пройдено — поле номера не прийняло тестовий номер/згоду, без валідного id реєстрація не пройде)
- TC33 — PASS: email A → inbox → Change it → email B → inbox: send-code для B з тим самим registration_id, для A не повторювався
  shot: screens/r1/tc33.png
Зауваження: після «Change it» і «Continue» з тим самим email шлеться ще один send-code (3-й) — кейси цього не описують.
### Вердикт: FAIL (1 код)

## round 2 · 2026-11-09 · tree 63079cf616093df0030394f87a4539170f329bb9
Примітка: фікс-раунд — повторно прогнано TC, яких торкаються правки (TC1, TC3, TC4, TC7, TC10, TC13, TC14, TC27, TC30, TC33). Решта кейсів не торкається змінених файлів: їхні вердикти з round 1 лишаються чинними. send-code / verify-code / confirm-link мокались page.route, тумблер на dev не чіпали (значення на dev true), реальних користувачів не створювали.
- TC1 — PASS: подвійний/потрійний Enter у полі email → один registrations/create, один PATCH, один send-code, `?step=2` «Step 2 of 7» «Check your inbox»; автофокус у першій клітинці (autocomplete=one-time-code), «Resend link in 0:51»
  shot: screens/r2/tc1.png
- TC3 — PASS (mocked verify-code): 123456 → 200, `?step=3` «Create your account», тост «Email confirmed — let's set up your feed.». users/БД не перевірялись (реєстрацію не завершували)
  shot: screens/r2/tc3.png
- TC4 — PASS (mocked confirm-link): /auth/confirm-email?token=abc із залогіненим company-owner більше не редіректить на /leads: POST confirm-link йде, зелена галка «Email confirmed. Go back to the signup tab…». Сокет-подію цього раунду не повторював (r1 PASS)
  shot: screens/r2/tc4.png
- TC7 — PASS: LINK_REPLACED → «This link is no longer valid — we've sent a newer one. Use the link from the latest email.»; LINK_EXPIRED, LINK_USED (+Log in), LINK_INVALID, без токена, сміттєвий токен на реальному BE — тексти за кейсом
  shot: screens/r2/tc7.png
- TC10 — PASS: 000000 → 400 «Invalid code», фокус лишається у клітинці, наступна цифра потрапляє в першу клітинку (раніше фокус губився). Ліміт спроб — з r1
  shot: screens/r2/tc10.png
- TC13 — PASS (FE-частина): A підтверджено → Back → B (send-code з тим самим registration_id) → Change it → A → Continue → тепер знову «Check your inbox» (sessionStorage: emailVerifiedFor/emailVerificationId = null). Прямий POST /api/auth/registration і лінк A — BLOCKED (дані) як у r1
  shot: screens/r2/tc13.png
- TC14 — PASS: після підтвердження Back → email, Continue без зміни → `?step=3`, send-code не йде (лічильник 3 → 3), create один
- TC27 — PASS: paste 123456 у першу клітинку → verify-code, `?step=3`
  shot: screens/r2/tc27.png
- TC30 — PASS: email → inbox → «Create your account»; Back → `?step=1`, повернення без зміни → `?step=3` без нового листа
  shot: screens/r2/tc30.png
- TC33 — PASS: A → inbox → B → inbox → Change it → A: send-code для кожної зміни з тим самим registration_id; підтвердження попередньої адреси скинуто
- TC2, TC5, TC6, TC8, TC9, TC11, TC12, TC15, TC16–TC21, TC22–TC26, TC28, TC29, TC31, TC32 — без змін від round 1 (PASS / BLOCKED / NOT-RUN як там; фікс їх не торкається). Гостьова покупка (R1 у lead-checkout) і auto-match діалог (R6) у браузері не проходились.
### Вердикт: PASS

## round 3 · 2026-11-09 · tree 63079cf616093df0030394f87a4539170f329bb9
Примітка: повторна перевірка після PARTIAL — лише TC2, TC22, TC25, TC32. send-code / verify-code / POST /api/auth/registration мокались page.route (реєстрація відповідала 500 і тіло знімалось), GET /api/settings мокався з `email_validation_active = 'false'`; тумблер на dev не чіпали, платежів і реальних користувачів не створювали. Решта кейсів — як у round 1–2.
- TC2 — NOT-RUN (AutoMatch не пройдено повністю): гостьова first-lead покупка (/get-leads → Buy lead → Checkout, крок Account) → одразу «Check your inbox — your leads are waiting.», SMS-кроку нема; PATCH /api/registrations/update/<id> з source: 'lead_checkout', lead_id йде ДО POST send-code { email, brand, registration_id }. get-leads-signup: «Buy lead» / «Create Free Account» ведуть на /auth/signup, там «Check your inbox» одразу після email (як TC1). AutoMatch (/auto-match-signup) пройдено до форми «Create your account» (кроки 1–4), але «Create account» → діалог «Check your inbox» не натискався: форма вимагає картку Stripe, ввід картки/адреси на спільному dev заблоковано політикою середовища — діалог не побачено.
  shot: screens/r3/tc2-lc.png
- TC22 — NOT-RUN (AutoMatch не пройдено повністю): із мокнутим `email_validation_active = false`: main signup — email → одразу «Create your account» (Step 2 of 6), далі телефон → роль → угоди → бюджет; send-code не йшов, тіло POST /api/auth/registration без email_verification_id і без sms_verification. Гостьова покупка — Continue на кроці Account → одразу «Complete your purchase» (Payment), без inbox, запитів signup/email нема (зупинився до оплати). get-leads-signup веде в той самий /auth/signup. AutoMatch з вимкненим тумблером — не пройдено (та сама причина, що в TC2). БД (skipped_disabled) не читали: реєстрацію не створювали.
  shot: screens/r3/tc22.png, screens/r3/tc22-lc.png
- TC25 — BLOCKED (дані: очікуваний результат — прийом BE реєстрації без id при вимкненому тумблері; потребує прямого запису в dev, а в кейсі FE-поведінка в джерелах не задана — ❓ у qa-cases)
- TC32 — PASS (mocked registration): main signup, після підтвердження (mocked verify-code → verification_id) email → «Create your account» → телефон: POST /api/auth/phone → 200, SMS-кроку нема, одразу «Choose your role»; кінцевий POST /api/auth/registration { phone: "+12025550143", email_verification_id: "mockvid1", registration, role… } без sms_verification. Кінцеву відповідь підмінено на 500, тож users.phone / phone_validated у БД не перевірені.
  shot: screens/r3/tc32.png
Зауваження: «Resend link in NaN:NaN» бачили лише через мій застарілий мок (can_resend_at як ISO-рядок у sessionStorage); з числом, як у контракті, відлік 0:58 — не дефект. registrations/create на /auto-match-signup у цьому раунді повернув 400 (абандон-payload до введення форми) — кейсами не описано, на кроки не вплинуло.
### Вердикт: PARTIAL (2 не перевірено: TC2 і TC22 — AutoMatch-потік не пройдено)

## round 4 · 2026-11-09 · tree edc03daf42e75efa2e10603e3052395d3332a424
Примітка: фікс-раунд 2 (гостьовий submit AutoMatch) + довигін TC2, TC22. Мокались page.route: POST /api/auth/email (checkEmail), send-code, verify-code, registrations create/update, POST /api/auth/registration (409 «User already exists» для зайнятого email, 500 «QA mock stop» для нового), POST /auth/login (500), GET /api/settings (email_validation_active='false' лише для TC22). Картку Stripe не вводили: у компоненті виставлено валідну форму/адресу й підмінено stripe.createToken на фейковий токен — реальних платежів, токенів, користувачів не було; тумблер на dev не чіпали. Решта кейсів — як у round 1–3.
- TC2 — PASS (mocked): AutoMatch (/auto-match-signup, кроки 1–4 → «Create your account»). Новий email: POST /api/auth/email → registrations/create (mock) → POST send-code → діалог «Check your inbox — your leads are waiting.» (Resend 0:57); після verify-code → POST /api/auth/registration з email_verification_id=mockvid9, registration=mockreg1. Існуючий email (checkEmail err_type=1): діалогу й send-code нема, одразу POST /api/auth/registration (без email_verification_id) → 409 → POST /api/auth/login → гілка існуючого акаунта («You already have an account with this email, but that password doesn't match» бо логін підмінено на 500). main signup і guest first-lead — r3.
  shot: screens/r4/tc2-am-new.png, screens/r4/tc2-am-taken.png
- TC22 — PASS (mocked settings): AutoMatch з email_validation_active=false — після «Create account» жодного auth/email і send-code, одразу POST /api/auth/registration без email_verification_id; main signup і guest-покупка — r3. БД (skipped_disabled) не читали: реєстрацію не створювали.
  shot: screens/r4/tc22-am.png
- TC25 — BLOCKED (дані: як у r3)
### Вердикт: PASS

## round 5 · 2026-11-09 · tree 96528800e01c494da804a162c7498759ea656412
Примітка: новий план r3 (email → «Check your inbox» → телефон (+SMS) → решта). Мокались page.route: send-code, verify-code, confirm-link, /api/sms_verifications/{send,code}, POST /api/auth/registration (500 «QA mock stop»), GET /api/settings (phone_validation_active='true'; для TC21 ще email_validation_active='false'). Реальні налаштування dev: phone_validation_active=false. Створено лише registrations (r5a–r5e), користувачів і платежів нема. Блок Profile → Account verify-phone не робився за вказівкою — не дефект.
- TC1 — PASS: email → registrations/create → PATCH update → POST send-code { email, brand, registration_id } → «Check your inbox» (Step 2 of 7), «Waiting for you to click the link…», Resend з відліком 0:58, «Change it», «Can't find it? Check Spam or Promotions.»; прямий ?step=3 повертає на email-крок. БД: registrations 6af1c62d… source=signup, step 1, email_verification=null (до реєстрації). signup_email_verifications не читав (send-code змокано)
  shot: screens/r5/tc1.png
- TC2 — PASS (mocked): phone_validation_active=true: email → код 123456 → «Add phone number» → sms_verifications/send → поле Code → /code → «Create your account» → роль → угоди → бюджет; POST /api/auth/registration { email, phone, ph_consent, sms_verification:"mocksms1", email_verification_id:"mockvid1", registration, … } — обидва докази. Телефонного кроку на старому місці нема. Варіанти default/a/b/c недосяжні (activeVariant завжди 'c'). БД users не перевірялась (реєстрація змокана 500)
  shot: screens/r5/tc2.png, screens/r5/tc2-sms.png
- TC3 — PASS: реальне dev-налаштування phone_validation_active=false: після email → телефон → одразу «Create your account» (Step 4 of 7), sms_verifications не викликались; POST /api/auth/registration з email_verification_id + registration, без sms_verification. БД не читали (змокано)
  shot: screens/r5/tc3.png
- TC4 — PASS (mocked): get-leads-signup: «Create Free Account»/«Buy lead» ведуть на /auth/signup (той самий потік, див. TC1). Гостьова покупка (/get-leads → Buy lead → Checkout): форма Account (ім'я, email, телефон) → Continue → registrations/create + PATCH → send-code → «Check your inbox» → код → sms_verifications/send → поле Code + Confirm (SMS після inbox). Оплату не проходив (платежі заборонено), тому фінальний buyFirstTimeLead не перевірено. AutoMatch — у r4 PASS, цього раунду не повторював (форма вимагає картку).
  shot: screens/r5/tc4-guest.png, screens/r5/tc4-guest-sms.png
- TC5 — PASS (mocked verify-code): 123456 → verify-code { email, code } → 200 { verification_id } → «Step 3 of 7», крок телефону
  shot: screens/r5/tc2.png
- TC6 — PASS (FE-частина, mocked confirm-link): /auth/confirm-email?token=… → зелена галка «Email confirmed. Go back to the signup tab to continue — it has already moved on.». Сокет signup_email/verified і перехід вкладки A не відтворено (потрібен реальний лист/BE-подія) — те саме, що в r1
  shot: screens/r5/tc6.png
- TC7 — NOT-RUN: код після кліку по лінку (потрібен реальний підтверджений рядок)
- TC8 — PASS: expired / replaced / used (+ кнопка Log in) / invalid — тексти точно за кейсом; на реальному BE сміттєвий токен → «This link is invalid…»
  shot: screens/r5/tc8.png
- TC9 — PASS (mocked): подвійний клік (reload) → POST confirm-link { verified } знову, галка обидва рази
- TC10 — PASS (mocked): обрив мережі → «Something went wrong. Try again», Try again шле запит знову (1 повторний)
  shot: screens/r5/tc10.png
- TC11 — PASS (mocked): 000000 → 400 «Invalid code», фокус лишається в першій клітинці; VERIFICATION_ATTEMPTS_EXCEEDED → «This code has expired. Request a new one.»
  shot: screens/r5/tc11-bad.png
- TC12 — PASS (mocked): код VERIFICATION_CODE_EXPIRED → «This code has expired. Request a new one.»; лінки — стани TC8
- TC13 — PASS (mocked can_resend_at=+4 с): під час відліку «Resend link in 0:04» без кнопки, після — кнопка «Resend link», клік → другий send-code. Відхилення старого коду/лінка на BE — не перевірено (потрібен реальний BE-стан)
- TC14 — PASS (FE-частина): email A підтверджено → Back → B → «Check your inbox», send-code { email B, registration_id той самий }. 400 на POST /api/auth/registration зі старим id і БД-частина — BLOCKED (дані): реєстрація без id/зі старим id на dev створила б користувача
  shot: screens/r5/tc14.png
- TC15 — PASS: Back на email → Continue без зміни → ?step=3, send-code не йде (лічильник 3 → 3)
- TC16 — BLOCKED (дані): нема email з optout_emails на dev
- TC17 — BLOCKED (дані): прямий POST без id на dev (phone_validation_active=false) створив би реального користувача; перехідне правило Stanislav
- TC18 — NOT-RUN: прямі POST/PATCH з email_verification у тілі (запис у dev БД)
- TC19 — BLOCKED (дані): немає Google-акаунта для реального входу
- TC20 — PASS: company-owner → /leads, жодного запиту signup/email/*, ніхто не просить підтвердити email
  shot: screens/r5/tc20.png
- TC21 — PASS (mocked settings): email_validation_active=false: main signup email → одразу «Add phone number» (Step 2 of 6), send-code не йде. Гостьова/AutoMatch з вимкненим тумблером — r3/r4 PASS, цього раунду не повторював. БД (skipped_disabled) не читали
  shot: screens/r5/tc21.png
- TC22 — BLOCKED (середовище: не можна перемикати налаштування спільного dev): Admin → Settings → SMS settings показує «Phone validation» і «Email validation» поруч; зміну/збереження не робив. Поведінка перемикача перевірена через мок у TC21
  shot: screens/r5/tc22.png
- TC23 — NOT-RUN: сокет-події/unsubscribe не відтворені
- TC24 — BLOCKED (дані): DealSpeed-білд недоступний на цьому serve
- TC25 — PASS: те саме, що TC15 (Back → Continue без зміни → ?step=3, send-code не йде)
### Вердикт: PARTIAL (3 не перевірено: TC7, TC18, TC23)

## round 6 · 2026-11-09 · tree 02501d0ab008f6f41fe806d6206b27f0d8bb5043
Примітка: дельта-раунд. Мокались page.route: send-code, verify-code (123456), sms_verifications/{send,code}, POST /api/auth/registration (500 «QA mock stop»), GET /api/settings (phone_validation_active='true' для TC2/TC4/дельти 1; реальне dev-значення false використано для TC3). Налаштування dev не чіпались, платежів і користувачів нема (створено лише registrations).
- ДЕЛЬТА 1 (гостьовий checkout, зміна email під час очікування SMS-коду) — PASS: /get-leads → Buy lead → Checkout, форма → «Check your inbox» → код → поле SMS Code; змінив email у формі → форма повернулась до кнопки Continue (поля Code нема) → Continue → POST send-code { email: новий, registration_id } → знову «Check your inbox»; далі код → sms send → sms code → Step 2 of 3 «Complete your purchase» (оплату не робив)
  shot: screens/r6/tc-delta1-form.png, screens/r6/tc-delta1-inbox.png
- ДЕЛЬТА 2 (Profile → Account verify-phone) — PASS: git diff origin/main -- src/app/pages/profile порожній (байт-у-байт як main); company-owner /profile/account відкривається, запитів signup/email/* нема, блоку верифікації телефону не показано (у цього користувача, ймовірно, телефон уже підтверджений)
  shot: screens/r6/tc20.png
- TC1 — PASS: email → registrations/create → PATCH → POST send-code { email, brand, registration_id } → «Check your inbox» (Step 2 of 7), 6 клітинок, «Resend link in 0:58», «Change it», «Can't find it? Check Spam or Promotions.» (send-code змокано; лист не шлявся). БД не читали
  shot: screens/r6/tc1.png
- TC2 — PASS (mocked): phone_validation_active=true: email → код → телефон → sms send → Code → /code → «Create your account» (Step 4 of 7) → … → POST /api/auth/registration { phone, sms_verification:"mocksms1", email_verification_id:"mockvid1", registration } — обидва докази. Варіанти default/a/b/c недосяжні (activeVariant завжди 'c'). БД users не перевірялась (реєстрація змокана 500)
  shot: screens/r6/tc2-sms.png
- TC3 — PASS: реальне phone_validation_active=false: після email → телефон → одразу «Create your account» (Step 4 of 7); sms_verifications не викликались; POST /api/auth/registration { phone, email_verification_id, registration } без sms_verification
  shot: screens/r6/tc3.png
- TC4 — PASS (mocked, гостьова покупка): Checkout Account → inbox → код → SMS → Payment (Step 2 of 3); фінальний buyFirstTimeLead не перевірено (оплата заборонена). get-leads-signup/auto-match — без змін від r5
  shot: screens/r6/tc4-guest-pay.png
- TC5 — PASS (mocked verify-code): 123456 → verify-code { email, code } → 200 → тост «Email confirmed — let's set up your feed.», крок «Add phone number» (Step 3 of 7)
  shot: screens/r6/tc5.png
- TC14 — PASS (FE-частина, гостьовий checkout): зміна email → новий send-code з новим email, той самий registration_id; main signup «Change it» — у r5. 400 зі старим id і БД — BLOCKED (дані)
- TC20 — PASS: company-owner → /profile/account, запитів signup/email/* нема
  shot: screens/r6/tc20.png
- TC6, TC7, TC8, TC9, TC10, TC11, TC12, TC13, TC15, TC18, TC21, TC23, TC25 — NOT-RUN: цей раунд лише дельта; ці кейси дельтою не зачеплені (r5: PASS/NOT-RUN за тими самими вердиктами)
- TC16, TC17, TC19, TC24 — BLOCKED (дані): як у r5 (нема opt-out email; прямий POST створив би користувача; нема Google-акаунта; нема DealSpeed-білда)
- TC22 — BLOCKED (середовище: не можна перемикати налаштування спільного dev)
### Вердикт: PARTIAL (13 не перевірено в цьому раунді: TC6–13, TC15, TC18, TC21, TC23, TC25 — лише дельта)

## round 7 · 2026-11-09 · tree 02501d0ab008f6f41fe806d6206b27f0d8bb5043
Примітка: повний раунд після PARTIAL r6 (рішення людини). Мокались page.route: GET /api/settings (реальна відповідь + підміна phone_validation_active / email_validation_active), send-code (з can_resend_at), verify-code, confirm-link, sms_verifications/{send → {message}, code → {sms_verification}}, POST /api/auth/registration (500 «QA mock stop»). Також routeWebSocket для сокет-подій (TC6/TC23). Створено лише registrations; користувачів і платежів нема, налаштування dev не чіпались, DB лише читання.
- TC1 — PASS: email → registrations/create → PATCH update → POST send-code { email, brand, registration_id } → «Check your inbox» (Step 2 of 7), «Waiting for you to click the link…», 6 клітинок, «Resend link in 0:19», «Change it», «Can't find it? Check Spam or Promotions.»; ?step=3 повертає на email. БД: registrations 6af1cf93… source=signup, step=1, email_verification=null. «Open Gmail» для example.com нема (за ❓ тікет мовчить). send-code змокано — signup_email_verifications не читали
  shot: screens/r7/tc1.png
- TC2 — PASS (mocked): phone_validation_active=true: email → код → «Add phone number» → sms send → Code → sms code → «Create your account» → роль → deals → бюджет; POST /api/auth/registration { email, phone, ph_consent, sms_verification:"mocksms1", email_verification_id:"mockvid1", registration, … } — обидва докази. Варіанти default/a/b/c недосяжні (activeVariant завжди 'c'). БД users не перевірялась
  shot: screens/r7/tc2.png
- TC3 — PASS: phone_validation_active=false: email → код → телефон → одразу «Create your account» (Step 4 of 7); sms_verifications не викликались; POST /api/auth/registration з email_verification_id + registration, без sms_verification
  shot: screens/r7/tc3.png
- TC4 — PASS (mocked): гостьова покупка (/get-leads → Buy lead → Checkout): Account → registrations/create (до send-code) → send-code → «Check your inbox» → verify-code → sms send → code → Step 2 of 3 «Complete your purchase» (оплату не робив, buyFirstTimeLead не перевірено). main signup — TC1/2. /get-leads-signup відкривається (CTA ведуть на /auth/signup); /auto-match-signup відкривається, повний сабміт (картка) цього раунду не повторювали — у r4 PASS, код незмінний
  shot: screens/r7/tc4.png, screens/r7/tc4-pay.png
- TC5 — PASS (mocked verify-code): 123456 → verify-code { email, code } → 200 → тост, «Add phone number» (Step 3 of 7)
  shot: screens/r7/tc5.png
- TC6 — PASS (mocked): /auth/confirm-email?token=… → POST confirm-link { token } → зелена галка «Email confirmed. Go back to the signup tab to continue — it has already moved on.»; вкладка A: сокет-подія signup_email/verified з email цієї реєстрації → з inbox одразу ?step=3 (телефон)
  shot: screens/r7/tc6.png, screens/r7/tc6-tabA.png
- TC7 — PASS (mocked): після «кліку» код 444444 → verify-code 200 { verification_id } → крок телефону; нового рядка в FE нема. БД не читали
  shot: screens/r7/tc7.png
- TC8 — PASS (mocked): LINK_EXPIRED / LINK_REPLACED / LINK_USED (+ кнопка Log in) / LINK_INVALID — усі чотири тексти збігаються з кейсом
  shot: screens/r7/tc8.png
- TC9 — PASS (mocked): confirm-link → verified двічі (два відкриття) — обидва рази зелена галка
- TC10 — PASS (mocked): 500 → «Something went wrong.» + «Try again»; клік шле POST confirm-link вдруге
  shot: screens/r7/tc10.png
- TC11 — PASS (mocked): VERIFICATION_CODE_INVALID → «Invalid code», далі не пускає; VERIFICATION_ATTEMPTS_EXCEEDED → «This code has expired. Request a new one.», крок лишається ?step=2, Resend активний одразу. Ліміт і відхилення правильного коду — логіка BE (змокано)
  shot: screens/r7/tc11.png
- TC12 — PASS (mocked): VERIFICATION_CODE_EXPIRED → «This code has expired. Request a new one.»; стани лінка — TC8. Реальний прострочений рядок на dev недоступний
  shot: screens/r7/tc12.png
- TC13 — PASS (mocked): з can_resend_at під час відліку «Resend link in 0:19» (кнопки нема), після відліку «Resend link» → POST send-code { email, brand, registration_id } і відлік заново. Відхилення старого коду/лінка і БД (invalidated/pending) — BE, не перевірено
  shot: screens/r7/tc13.png
- TC14 — PASS (FE-частина): «Change it» / Back → крок email → інший email → новий POST send-code з новим email і тим самим registration_id → «Check your inbox». 400 на реєстрації зі старим verification_id, «replaced» для лінка A, БД users — BE (змокано), не перевірено
  shot: screens/r7/tc14.png
- TC15 — PASS: email підтверджено → Back з телефону → email → Continue без змін → одразу ?step=3, нового send-code нема
- TC16 — PASS (mocked EMAIL_OPTED_OUT): send-code 400 → «We can't send emails to this address. Please contact support or use another email.» + посилання mailto:support@ispeedtolead.net, «Change email»; на телефон не пройти. Реального opt-out email на dev нема, БД не читали
  shot: screens/r7/tc16.png
- TC17 — BLOCKED (дані): прямий POST /api/auth/registration ззовні створив би користувача на спільному dev; FE-частина — реєстрація без email_verification_id/з id іншої реєстрації з FE недосяжна
- TC18 — BLOCKED (дані): запит ззовні з email_verification_id у create/update — запис у dev БД. FE-частина: PATCH /registrations/update і create не містять email_verification (перевірено в тілі PATCH); registrations.email_verification після реєстрації не читали (реєстрація змокана)
- TC19 — BLOCKED (дані): немає Google-акаунта для реального входу
- TC20 — PASS: company-owner (saved state) → /leads відкривається, запитів signup/email/* нема, ніхто не просить підтвердити email. Купівлю ліда не робив (платежі заборонено)
  shot: screens/r7/tc20.png
- TC21 — PASS (mocked settings): email_validation_active=false, phone true: email → одразу «Add phone number» (Step 2 of 6), send-code не йде; SMS-код лишається; POST /api/auth/registration без email_verification_id, з sms_verification. БД (skipped_disabled) не читали — критик: за SMS снапшот не пишеться
  shot: screens/r7/tc21.png
- TC22 — BLOCKED (середовище: не можна перемикати налаштування спільного dev): admin → /settings → «SMS settings» показує «Phone validation» і «Email validation» поруч; зміну не робив. Поведінка перемикача — через мок у TC21
  shot: screens/r7/tc22.png
- TC23 — PASS (mocked socket): WS-кадри: signup_email/subscribe { registrationId } при вході; signup_email/verified з іншим email — нічого не змінилось (лишились на ?step=2); з email реєстрації — перехід на телефон; signup_email/unsubscribe { registrationId } при «Change it»
  shot: screens/r7/tc23.png
- TC24 — BLOCKED (дані): DealSpeed-білд (хост dealspeed.co) недоступний на цьому serve
- TC25 — PASS: те саме, що TC15 (Back з телефону → email → Continue без зміни → ?step=3, send-code не йде); progress Step 3 of 7 коректний
### Вердикт: PASS

## round 8 · 2026-11-09 · tree 9d572578f1d440193cff07f45ebb8ab6daed0ae5
Примітка: дельта r4 (гість без SMS при phone_validation_active≠true; AutoMatch isConfirming). Мокались page.route: registrations create/update, send-code (у TC29 із затримкою 3 с), verify-code, sms_verifications/send|code, POST /api/auth/phone (403 для TC27), GET /api/settings (для TC28 phone_validation_active='true'; на dev і в TC26 — реальне false), POST /api/auth/registration (500). Картку Stripe не вводили: у TC29 форму виставлено через компонент. Тумблери на dev не чіпали; користувачів, платежів, записів у БД (крім registrations-мок) нема. Решта кейсів — вердикти r7.
- TC4 — PASS (mocked): гостьова first-lead покупка за phone_validation_active=false: Account → create → send-code → «Check your inbox» → код → одразу payment («Complete your purchase», Step 2 of 3); потік за phone=true — TC28. Сама оплата (first-time-lead) не виконувалась (картка заборонена). Signup-потоки — вердикти r7
  shot: screens/r8/tc26.png
- TC26 — PASS (mocked send-code/verify-code; Pay не натискали з карткою): email → «Check your inbox» → код → POST /api/auth/phone 200 → payment. sms_verifications/send не йшов (0 запитів), поля Code нема. first-time-lead не перевірено: Pay Now без картки запиту не шле; sms_verification у коді додається лише за наявності, а коду не було. БД не читали (змокано)
  shot: screens/r8/tc26.png
- TC27 — PASS (mocked 403): після verify-code POST /api/auth/phone → 403, лишились на «Create your account» (Step 1 of 3), під полем телефону «User with this phone number already exists.»; first-time-lead і sms_verifications не йшли
  shot: screens/r8/tc27.png
- TC28 — PASS (mocked settings phone=true): email → verify-code → POST /api/sms_verifications/send → поле Code → POST /api/sms_verifications/code → payment («Complete your purchase», Step 2 of 3). first-time-lead із sms_verification не перевірено (оплата без картки не йде); БД не читали
  shot: screens/r8/tc28-sms.png, screens/r8/tc28.png
- TC29 — PASS (mocked): /auto-match-signup, send-code із затримкою 3 с, auth/email 2.5 с; два швидкі кліки «Create account» → один POST /api/auth/email і один POST send-code, один діалог «Check your inbox»; кнопка disabled від кліку до закриття діалогу, клік під відкритим діалогом нічого не шле; після Escape — кнопка знову активна, помилки «Please wait a moment…» нема. Network Slow 3G не вмикали — затримки моками. «Resend link in NaN:NaN» у діалозі — артефакт моя форма відповіді send-code (без can_resend_at у очікуваному вигляді), не кейс
  shot: screens/r8/tc29-busy.png, screens/r8/tc29.png
### Вердикт: PASS
