## round 1 · 2026-11-11 · tree 2df32d4917aa112ae870d4d9cc3ff941a0d2f8dd
Усі не-GET підмінені `page.route` (settings GET з `email_validation_active: "true"`, send-code, verify-code, auth/email, registrations/*, glogin, PATCH settings); на dev нічого не писалось.
- TC1 — PASS (mocked send-code/verify-code): після коду 123456 тост «Email confirmed — let's set up your feed.» знизу по центру (bottom 24px), темна плашка з світлим текстом, одна галочка, без смуги прогресу, крок «Add phone number» (Step 3 of 7); verify-code `{email, code}` → 200
  shot: screens/r1/tc1.png
- TC2 — PASS (mocked socket-подія): сокет відправив `signup_email/subscribe {registrationId}`; після доставленої події `signup_email/verified` — той самий тост і «Add phone number»; verify-code не йшов (заповнення клітинок окремо не знято — перехід миттєвий)
  shot: screens/r1/tc2.png
- TC3 — PASS (mocked): нова вкладка за ~27 с з тим самим email → «Check your inbox», «Resend link in 0:33» (відлік від першого листа, не 1:00), червоної помилки нема, нового send-code нема
  shot: screens/r1/tc3.png
- TC4 — PASS (mocked, ❓ суперечність Danylo/Stanislav — прочитання за планом): нова вкладка після 62 с → «Check your inbox», «Resend link» доступний, send-code НЕ йде; код 123456 → verify-code 200, тост і «Add phone number»
  shot: screens/r1/tc4.png (до коду: tc4a.png)
- TC6 — PASS (mocked): повторне відкриття /auth/signup тієї самої вкладки (stl-registration-id qa7951reg1) і той самий email → «Check your inbox» (Step 2 of 7), новий POST send-code `{email, brand:"ispeedtolead", registration_id:"qa7951reg1"}`, відлік 0:58
  shot: screens/r1/tc6.png
- TC7 — PASS (mocked): Back до Email → Continue з тим самим email → одразу «Add phone number»; нового send-code / verify-code нема
  shot: screens/r1/tc7.png
- TC8 — PASS (mocked auth/phone 403, номер (202) 555-0123): після коду під «Phone Number» «User with this phone number already exists.», у полі `+1(202) 555-0123`, Full Name і Email на місці; POST /api/auth/phone `{phone:"+12025550123"}` → 403; first-time-lead не йшов
  shot: screens/r1/tc8.png
- TC9 — NOT-RUN: AutoMatch до картки «Create your account» веде через 4 кроки і Stripe-поля картки в iframe; пройдено не було
- TC10 — PASS (mocked PATCH, адмін): «Email settings» → «Email validation deactivated», switch «Active»; після кліку «Email validation active»; у «SMS settings» лишилась лише «Phone validation»; Save → PATCH /api/settings/63aad5da2fe5b6157773e51a `{"value":true}`; у БД `value: "false"` (запис перехоплено)
  shot: screens/r1/tc10.png
  Відкрита точка імплементера: той самий Save шле ще три PATCH — 69a0121d…c94 (`discount_percentage:51`), 69a00ed6…7af (`50`), 69a0121d…c96 (`52`). Це `cancellation-flow-settings` (поле `discount_percentage`) через загальну кнопку Save сторінки; diff не торкається ні цього компонента, ні `settings.store.ts` — тобто код дельти цього не спричиняє (три Cancellation-flow панелі зберігаються разом з будь-якою зміною). На main не перевіряв окремо.
- TC11 — PASS (mocked glogin `mustRegister`, токен з `email_verified: true`): «Check your inbox» нема, Step 1 of 5 без email-confirm, send-code не йшов; POST /api/auth/registration має `gtoken` і не має `email_verification_id`
  shot: screens/r1/tc11.png
- TC12 — FAILED (код): токен `email_verified:false` доставлено в `AuthGoogleComponent.googleLogin(token)` з `googleUser()` = null (шлях One Tap, як описує кейс) → «Check your inbox» для email з токена, send-code `{email:"qa-istl-7951-12@example.com", brand, registration_id}`, код → verify-code 200, тост, але POST /api/auth/registration НЕ має `email_verification_id` (є `gtoken`) → BE дасть 400 «Email verification id is required». Причина: `signup-referral.component.ts` `getSocialData()` кладе в registerData `{key:'email', value: google?.user?.info?.email ?? ''}` = `''`, а нова `signupEmail` (`auth-store.service.ts`) бере `registerData.email ?? emailзТокена` — `??` не ловить `''`, `signupEmail()` = '' → `isEmailVerified()` false (перевірено: vid=V1, vfor=email, se=''). Той самий сценарій з наповненим `googleUser` (info.email) → `email_verification_id:"V1"` іде.
  shot: screens/r1/tc12.png (тост + наступний крок)
### Вердикт: FAIL (1 код)
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема

## round 2 · 2026-11-11 · tree 92a3549cf9fdea8584565a633478aa870852dd2f
Усі не-GET до api.dev.is2l.net підмінені `page.route` (GET /api/settings з `email_validation_active: "true"` для гостя, send-code з відліком 60 с і 429 `can_resend_at`, verify-code, auth/email, glogin, auth/registration → 400, registrations/*, PATCH settings); на dev нічого не писалось.
- TC1 — PASS (mocked): після коду 123456 тост «Email confirmed — let's set up your feed.» знизу по центру (відступ від низу 24px), білий текст на темній плашці, одна галочка, без смуги прогресу; під ним «Add phone number» (Step 3 of 7); verify-code `{email, code}` → 200
  shot: screens/r2/tc1.png
- TC2 — PASS (mocked socket): подія `signup_email/verified` доставлена в слухач сокета → той самий тост і «Add phone number»; verify-code не йшов. Відправку `signup_email/subscribe` у цьому раунді окремо не знімав (у r1 була)
  shot: screens/r2/tc2.png
- TC3 — PASS (mocked): нова вкладка до 60 с → «Check your inbox», «Resend link in 0:41» (від першого листа), червоної помилки нема, нового send-code нема
  shot: screens/r2/tc3.png
- TC4 — PASS (mocked, ❓ суперечність Danylo/Stanislav — прочитання за планом): нова вкладка наприкінці відліку («Resend link in 0:01» у момент знімка) → нового send-code нема, без червоної помилки; код 123456 → verify-code 200, тост і «Add phone number». Кнопку «Resend link» після кінця відліку окремо не знімав
  shot: screens/r2/tc4.png (до коду: tc4a.png)
- TC6 — PASS (mocked): після підтвердження email → /auth/signup у тій самій вкладці → той самий email → «Check your inbox» (Step 2 of 7); новий send-code `{email, brand:"ispeedtolead", registration_id:"qa7951regdoc"}` (раніше 60 с — 429, екран той самий з відліком 0:05 без червоної помилки; після 60 с — 200, відлік 0:58)
  shot: screens/r2/tc6.png
- TC7 — PASS (mocked): Back → Continue з тим самим email → одразу «Add phone number»; send-code / verify-code не йшли (лічильник 2 → 2)
  shot: screens/r2/tc7.png
- TC8 — PASS (mocked auth/phone 403, номер (202) 555-0123): під «Phone Number» «User with this phone number already exists.», у полі `+1(202) 555-0123`, Full Name і Email на місці; POST /api/auth/phone `{phone:"+12025550123"}` → 403; first-time-lead не йшов
  shot: screens/r2/tc8.png
- TC9 — PASS (mocked): AutoMatch пройдено до «Create your account» (Alabama/Autauga → параметри → ціна → картка 4242… у Stripe-iframe вводиться через клік у поле + type, адреса США); «Create account» → діалог «Check your inbox» (відлік 0:57), Escape, повторний «Create account» → діалог знову, «Resend link in 0:44» (відлік першого листа), червоної помилки нема, другого send-code нема (один POST). Картка лише в полях Stripe, до BE нічого не пішло
  shot: screens/r2/tc9.png (перший діалог: tc9a.png)
- TC10 — PASS (mocked PATCH, адмін): «Email settings» → підпанель «Email validation deactivated» (за БД `false`), switch «Active»; після кліку «Email validation active»; у «SMS settings» лишилась «Phone validation»; Save → PATCH /api/settings/63aad5da2fe5b6157773e51a `{"value":true}`; у БД `value: "false"` (запис перехоплено). Відкрита точка з r1 лишається: той самий Save шле ще три PATCH cancellation-flow settings (69a0121d…c94, 69a00ed6…7af, 69a0121d…c96) — це поведінка загального Save, дельта цього не торкається
  shot: screens/r2/tc10.png
- TC11 — PASS (mocked glogin `mustRegister`, токен `email_verified: true`): «Check your inbox» нема (Step 1 of 5), send-code не йшов, POST /api/auth/registration має `gtoken` і не має `email_verification_id`
  shot: screens/r2/tc11.png
- TC12 — PASS (mocked): токен `email_verified:false` з email `qa-istl-7951-12@example.com` доставлено в `AuthGoogleComponent.googleLogin(token)` (`googleUser()` = null) → «Check your inbox» для цього email, send-code `{email:"qa-istl-7951-12@example.com", brand:"ispeedtolead", registration_id}`, код 123456 → тост «Email confirmed» і далі кроки (Referral → телефон → роль → угоди → бюджет); POST /api/auth/registration (підмінений 400) має `gtoken` + `email_verification_id:"V1"` + `registration`. Фікс `signupEmail` (токен має пріоритет над порожнім typed) працює
  shot: screens/r2/tc12.png
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема

## round 3 · 2026-11-11 · tree 46534ca923dacaed86921eaafc301ec4ee85a6b9
Усі не-GET до api.dev.is2l.net підмінені `page.route` (GET /api/settings з `email_validation_active` за кейсом, send-code з відліком 60 с і 429 `can_resend_at`, verify-code, auth/email, auth/phone, glogin `mustRegister`, auth/registration → 400, registrations/*, PATCH settings); на dev нічого не писалось. Нові TC13–TC15 (C5) і регресія TC1–TC4, TC6–TC12.
- TC13 — PASS (mocked): GET settings `false`, 6 кроків signup, на Step 6 of 6 вибір бюджету → POST /api/auth/registration (email `qa-istl-7951-13@example.com`, без `email_verification_id`) → 400 «Email verification id is required» → діалог з текстом «We need to verify your email. Please start the registration again.» і кнопкою «Start again»; сирого повідомлення BE і «OK» нема; повторного POST registration не було
  shot: screens/r3/tc13.png
- TC14 — PASS (mocked): після 400 наступний GET /api/settings → `"true"`; «Start again» → перший крок («Welcome to iSpeedToLead», поле Email порожнє, без Step 6 of 6), попапа нема; email → «Check your inbox» (Step 2 of 7, «Resend link in 0:58»), send-code `{email, brand:"ispeedtolead", registration_id:"qa7951regdoc"}`; код 123456 → verify-code → тост «Email confirmed — let's set up your feed.» знизу і «Add phone number» (Step 3 of 7; телефон порожній — решта введеного скидається); далі POST /api/auth/registration має `email_verification_id:"V13"` + `registration:"qa7951regdoc"`
  shot: screens/r3/tc14b.png (інбокс), tc14c.png (тост), tc14d.png
- TC15 — PASS (mocked): AutoMatch, «Create account» → під формою «We need to verify your email. Click “Create account” again.», сирого «Email verification id is required» нема, поля заповнені, після 400 іде новий GET /api/settings (`true`); наступний «Create account» → діалог «Check your inbox» для `qa-istl-7951-15@example.com`, send-code `{email, brand, registration_id}`. Примітка: мій мок віддав на перший refresh ще `false`, тому до діалогу знадобилось три кліки, а не два; на другому кліку refresh уже дав `true` і діалог відкрився на третьому — логіка «refresh → наступний клік» тримається
  shot: screens/r3/tc15a.png, tc15b.png, tc15c.png
- TC1 — PASS (mocked): код 123456 → тост «Email confirmed — let's set up your feed.» знизу (y≈1012 при висоті 1080), «Add phone number» (Step 3 of 7); verify-code `{email, code}`
  shot: screens/r3/tc1.png
- TC2 — PASS (mocked socket): подія `signup_email/verified` у слухач сокета → той самий тост і «Add phone number»; verify-code не йшов (`signup_email/subscribe` окремо не знімав)
  shot: screens/r3/tc2.png
- TC3 — PASS (mocked): нова вкладка до 60 с з тим самим email → «Check your inbox», «Resend link in 0:53» (від листа 1, не 1:00), без червоної помилки, нового send-code нема
  shot: screens/r3/tc3.png
- TC4 — PASS (mocked, ❓ суперечність Danylo/Stanislav — прочитання за планом): нова вкладка після 60 с → «Resend link» доступний, червоної помилки нема, send-code не йшов; код 123456 → verify-code 200 → «Add phone number»
  shot: screens/r3/tc4a.png, tc4.png
- TC6 — PASS (mocked): після підтвердження → /auth/signup у тій самій вкладці → той самий email → «Check your inbox» (Step 2 of 7, «Resend link in 0:59»), новий send-code з тим самим `registration_id`
  shot: screens/r3/tc6.png
- TC7 — PASS (mocked): Back → Continue з тим самим email → одразу «Add phone number», send-code / verify-code не йшли
  shot: screens/r3/tc7.png
- TC8 — PASS (mocked auth/phone 403, (202) 555-0123): після коду під «Phone Number» «User with this phone number already exists.», у полі `+1(202) 555-0123`, Full Name і Email на місці; POST /api/auth/phone `{phone:"+12025550123"}` → 403; payment не йшов
  shot: screens/r3/tc8.png
- TC9 — PASS (mocked): AutoMatch «Create account» → діалог «Check your inbox» («Resend link in 0:58»), Escape, повторний «Create account» (мок 429 на випадок send-code) → діалог, «Resend link in 0:54», червоної помилки нема, другого send-code нема
  shot: screens/r3/tc9a.png, tc9.png
- TC10 — PASS (mocked PATCH, адмін): «Email settings» → «Email validation deactivated», switch «Active», після кліку «Email validation active»; в «SMS settings» лишилась лише «Phone validation»; Save → PATCH /api/settings/63aad5da2fe5b6157773e51a `{"value":true}` (+ три PATCH cancellation-flow settings від загального Save, як у r1/r2); у БД `value: "false"`
  shot: screens/r3/tc10.png
- TC11 — PASS (mocked glogin `mustRegister`, токен `email_verified:true`): «Check your inbox» нема (Step 1 of 5), send-code не йшов, POST /api/auth/registration має `gtoken`, без `email_verification_id`
  shot: screens/r3/tc11.png
- TC12 — PASS (mocked): токен `email_verified:false`, email `qa-istl-7951-12@example.com` → «Check your inbox» (Step 1 of 6), send-code `{email, brand, registration_id}`, код 123456 → далі кроки; POST /api/auth/registration має `gtoken` + `email_verification_id:"V13"` + `registration`
  shot: screens/r3/tc12.png
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема

## round 4 · 2026-11-11 · tree d4e831197da89008e8047a7c5cedc61ca7471a51
Усі не-GET до api.dev.is2l.net підмінені `page.route` (settings `email_validation_active` за кейсом, send-code, verify-code, auth/email, auth/phone, registrations/*, auth/registration, glogin `mustRegister`, Stripe payment_methods); GET …/email/status завжди підмінений; на dev нічого не писалось.
- TC16 — PASS (mocked): «Check your inbox» (Step 2 of 7); hidden → GET не йде; visible → рівно один GET /api/v2/user/signup/email/status?registration_id=6a0000000000000000007951, без коду і без socket-події тост «Email confirmed — let's set up your feed.» знизу і «Add phone number» (Step 3 of 7); verify-code не йшов, send-code один; далі POST /api/auth/registration з `email_verification_id:"6a00000000000000000079a1"` + `registration:"6a0000000000000000007951"`
  shot: screens/r4/tc16b.png
- TC17 — PASS (mocked): гостьова покупка, «Check your inbox» (Step 1 of 3); до перепідключення GET status 0; `setOffline` 6 с → рівно один GET …/status, далі POST /api/auth/phone `{"phone":"+12025550123"}` і крок «Complete your purchase» (Step 2 of 3, поля картки); first-time-lead не йшов, verify-code не йшов. Незбереження Full Name/Email/Phone після переходу окремо не перевіряв (крок оплати їх не показує)
  shot: screens/r4/tc17.png (tc17a.png — до)
- TC18 — PASS (mocked): (а) not verified, (б) чужий email, (в) 429 — по одному GET на кожен visible (разом 3), лишається «Check your inbox» (Step 2 of 7), без тосту і червоної помилки; 30 с без подій — GET лишилось 3, відлік іде далі; код 123456 → verify-code `{email, code}` → Step 3 of 7; на «Add phone number» hidden → visible і offline/online → GET не додались (3), `…79a3` ніде не надсилався
  shot: screens/r4/tc18.png (tc18_no/other/429/idle/code.png)
- TC1 — PASS (mocked): код 123456 → тост «Email confirmed — let's set up your feed.» знизу, Step 3 of 7; verify-code `{email, code}`
  shot: screens/r4/tc1.png
- TC2 — PASS (mocked socket через routeWebSocket): подія `signup_email/verified` → той самий тост і Step 3 of 7; verify-code не йшов; кадр subscribe окремо не знімав
  shot: screens/r4/tc2.png
- TC3 — PASS (mocked): нова вкладка до 60 с → «Check your inbox», «Resend link in 0:32» (не 1:00), без червоної помилки, send-code лише перший
  shot: screens/r4/tc3.png
- TC4 — PASS (mocked, ❓ суперечність — прочитання за планом): нова вкладка після 60 с → «Resend link» доступний, send-code не йшов, код → verify-code 200 → Step 3 of 7
  shot: screens/r4/tc4a.png, tc4.png
- TC6 — PASS (mocked): після підтвердження і 62 с /auth/signup у тій самій вкладці → той самий email → «Check your inbox» (Step 2 of 7, «Resend link in 0:57»), новий send-code з тим самим `registration_id`
  shot: screens/r4/tc6.png
- TC7 — PASS (mocked): Back → Continue з тим самим email → «Add phone number», send-code / verify-code 0
  shot: screens/r4/tc7.png
- TC8 — PASS (mocked auth/phone 403, (202) 555-0123): під «Phone Number» «User with this phone number already exists.», у полі `+1(202) 555-0123`, Full Name і Email на місці; POST /api/auth/phone `{"phone":"+12025550123"}`; first-time-lead не йшов
  shot: screens/r4/tc8.png
- TC9 — PASS (mocked): AutoMatch «Create account» → діалог «Check your inbox»; Escape; повторний «Create account» (мок 429 з can_resend_at) → діалог, «Resend link in 0:31», червоної помилки нема, другого send-code нема
  shot: screens/r4/tc9.png, tc9a.png
- TC10 — PASS (mocked PATCH, адмін): «SMS settings» без «Email validation» (лишились Phone numbers, Phone validation, SMS limit, SMS responses); «Email settings» → «Email validation deactivated», switch «Active», після кліку «Email validation active»; Save → PATCH /api/settings/63aad5da2fe5b6157773e51a `{"value":true}` (+ три PATCH cancellation-flow settings від загального Save, як у r3); у БД `value: "false"`
  shot: screens/r4/tc10.png
- TC11 — PASS (mocked glogin, токен `email_verified:true`): Step 1 of 5, «Check your inbox» нема, send-code 0, POST /api/auth/registration має `gtoken`, без `email_verification_id`
  shot: screens/r4/tc11.png
- TC12 — PASS (mocked, токен `email_verified:false`): «Check your inbox» (Step 1 of 6) для `qa-istl-7951-12@example.com`, send-code `{email, brand, registration_id}`, код → verify-code, POST /api/auth/registration має `gtoken` + `email_verification_id:"V13"` + `registration`
  shot: screens/r4/tc12.png
- TC13 — PASS (mocked): Step 6 of 6 → 400 → діалог «We need to verify your email. Please start the registration again.» + «Start again», сирого тексту BE нема; POST registration без `email_verification_id`, один
  shot: screens/r4/tc13.png
- TC14 — PASS (mocked): «Start again» → «Welcome to iSpeedToLead», попапа нема; email → «Check your inbox» (Step 2 of 7, «Resend link in 0:58»); код → Step 3 of 7; POST registration з `email_verification_id:"V13"` + `registration`
  shot: screens/r4/tc14a.png, tc14b.png, tc14c.png
- TC15 — PASS (mocked): AutoMatch «Create account» → під формою «We need to verify your email. Click “Create account” again.», поля заповнені, POST registration без `email_verification_id`, потім новий GET /api/settings; другий клік → діалог «Check your inbox» для `qa-istl-7951-15@example.com`, send-code `{email, brand, registration_id}`
  shot: screens/r4/tc15a.png, tc15b.png
### Вердикт: PASS
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема
