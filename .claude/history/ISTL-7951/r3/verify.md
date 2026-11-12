
## round 1 · 2026-11-11 · tree 1f27afdd17fc854846dcc2b1beeda207d2e9643b
- TC1 — PASS (mocked GET /api/settings без slug, auth/email, registrations/create): Continue з email qa-istl-7951-r3-1 → «Add phone number» (Step 2 of 6), send-code не йшов
  shot: screens/r1/tc1.png
- TC2 — PASS (mocked settings `""`, auth/email, registrations, auth/phone): вікно 990×800, Continue у Checkout → «Payment» / «Complete your purchase», без «Check your inbox», send-code не йшов; крок-індикатор 1·2·3 видно на 990 (як кружечки, не рядок «Step n of 3»)
  shot: screens/r1/tc2.png (до: screens/r1/tc2-before.png)
- TC3 — PASS (mocked GET /api/settings/admin `"TRUE"`): «Email validation deactivated» (червоне), switch «Active» вимкнений
  shot: screens/r1/tc3.png
- TC4 — PASS (mocked settings `true`, send-code, verify-code): крок 1 «Check your inbox» (Step 2 of 7) + send-code {email, brand, registration_id}; нова вкладка до 60 с — send-code не йшов, відлік продовжується (0:50), без помилки; 123456 → verify-code {email, code} → тост «Email confirmed — let's set up your feed.», «Add phone number» Step 3 of 7; повторний signup у вкладці → новий send-code {email, registration_id} без verification_id, знову «Check your inbox» (мок віддав 429 через лічильник, відлік 0:25, без червоної помилки)
  shot: screens/r1/tc4.png
- TC5 — PASS (mocked POST /api/auth/registration 400): діалог «We need to verify your email. Please start the registration again.» + «Start again», сирого тексту й «OK» нема; один POST /api/auth/registration без email_verification_id (email у прогоні qa-istl-7951-r3-1)
  shot: screens/r1/tc5.png
- TC6 — PASS (mocked GET settings/admin без slug, POST/PATCH settings): до дії «deactivated»; після switch+Save — «Email validation active», без діалогу відмови; POST /api/settings `{slug:"email_validation_active", value:true}` → PATCH /api/settings/6a00000000000000000079b1 `{public:true}`. Примітка: мій мок-обробник кинув помилку на трьох інших PATCH (cancellation_flow_*) — у БД date_updated не змінились, запису нема; спінер на Save у знімку — наслідок цього, не коду
  shot: screens/r1/tc6.png
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема

## round 2 · 2026-11-11 · tree b405e58ab976c0427c8c9356954f5640d1c14885
- TC1 — PASS (mocked GET /api/settings без slug, auth/email, registrations/create): Continue з email qa-istl-7951-r3-1 → «Add phone number» (Step 2 of 6); send-code не йшов
  shot: screens/r2/tc1.png
- TC2 — PASS (mocked settings `""`, auth/email, registrations, auth/phone): вікно 990×800, Continue у Checkout → «Payment» / «Complete your purchase», send-code не йшов; індикатор кроків 1·2·3 видно на 990 (кружечки, не рядок «Step n of 3»)
  shot: screens/r2/tc2.png
- TC3 — PASS (mocked GET /api/settings/admin `"TRUE"`): «Email validation deactivated» (червоне), switch «Active» вимкнений
  shot: screens/r2/tc3.png
- TC4 — PASS (mocked settings `true`, send-code, verify-code): крок 1 «Check your inbox» (Step 2 of 7) + send-code {email, brand, registration_id}; нова вкладка до 60 с — send-code не йшов, «Resend link in 0:51», без помилки; 123456 → verify-code {email, code} → тост «Email confirmed — let's set up your feed.», «Add phone number» Step 3 of 7; повторний signup у вкладці → новий send-code {email, brand, registration_id} без verification_id, знову «Check your inbox». Примітка: мій перший мок віддав can_resend_at як ISO-рядок (FE чекає число мс) → «NaN:NaN»; це помилка моку, не коду, прогін повторено з числом
  shot: screens/r2/tc4.png (кроки: tc4-step1/2/3.png)
- TC5 — PASS (mocked POST /api/auth/registration 400): діалог «We need to verify your email. Please start the registration again.» + «Start again», сирого тексту й «OK» нема; один POST /api/auth/registration з email qa-istl-7951-r3-5, без email_verification_id
  shot: screens/r2/tc5.png
- TC6 — PASS (mocked GET settings/admin без slug, POST/PATCH settings): до дії «deactivated»; switch + Save → «Email validation active», без діалогу відмови; POST /api/settings `{slug:"email_validation_active", value:true}` → PATCH /api/settings/6a00000000000000000079b1 `{public:true}`. Ще три PATCH cancellation_flow_* ідуть зі Save сторінки — теж перехоплені. БД: рядок email_validation_active лишився без змін (читання)
  shot: screens/r2/tc6.png
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема
