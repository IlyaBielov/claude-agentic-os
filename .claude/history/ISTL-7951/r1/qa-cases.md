# QA-кейси — ISTL-7951
Джерела: опис (редакція Sergey 09.11 12:30) · AC1–AC16 з опису + AC18–20 (додані коментарем Sergey 06.11: kill switch email_validation_active) · коментарі Stanislav 04.11, Sergey 06.11, Stanislav 09.11 · Slack Sergey/Stanislav 09.11 · макети design/target-check-inbox-1280.png, design/target-email-1280.png (target-role-confirmed-1280.png застарів: після підтвердження тепер телефон, не роль)

Порядок кроків (обов'язково): email → «Check your inbox» → телефон (+ SMS-код, якщо phone_validation_active on) → решта кроків як сьогодні. Google: без email-кроку, телефон на старому місці. SMS-логіка (phone_validation_active, її backdoor key) не змінюється.
Спільне: новий користувач на dev, email_validation_active = true, phone_validation_active = true (якщо не сказано інакше; для SMS на dev потрібен backdoor key або тестовий номер — інакше кейс BLOCKED (дані)). Шлях API: /api/v2/user/signup/email/{send-code,verify-code,confirm-link}. Доступ до БД лише на читання.

## TC1 · P1 · AC1, AC6 — Main signup: «Check your inbox» одразу після email, телефон після підтвердження
- Хто: гість, новий email
- Кроки: 1. Відкрити https://app.dev/auth/signup 2. Пройти кроки до email, ввести новий email, далі (телефон ще не вводився) 3. Спробувати перейти далі без коду (Back/URL/кнопки)
- Екран: «Check your inbox», «Waiting for you to click the link…», Resend з відліком, «Change it», «Open Gmail», hint «Can't find it? Check Spam or Promotions.»; до телефону не пройти; лист із кнопкою «Confirm email» і 6-значним кодом
- Запит: POST /api/registrations/create (до send-code, FE чекає відповіді) → POST /api/v2/user/signup/email/send-code { email, registration_id } ; signup_email/subscribe { registrationId }
- БД: registrations — документ створено; signup_email_verifications — pending-рядок з registration_id і link_token_hash

## TC2 · P1 · AC6 — Телефон і SMS-код після підтвердження, у всіх варіантах auth-store (default, a, b, c)
- Хто: гість, phone_validation_active = true; повторити для кожного варіанта кроків (default, a, b, c)
- Кроки: 1. Підтвердити email кодом 2. Ввести телефон 3. Ввести SMS-код (або backdoor key) 4. Пройти решту кроків до кінця
- Екран: після email-підтвердження одразу крок телефону; після нього SMS-код як сьогодні; телефонного кроку на старому місці нема ні в одному варіанті
- Запит: POST /api/sms_verifications (send-code/verify, як сьогодні) → POST /api/auth/registration { email_verification_id, registration, sms_verification, … } — обидва докази разом
- БД: users.email_validated = true; users.phone_validated = true; registrations.email_verification = { verification_id, email, verified_via: 'code', verified_at }

## TC3 · P1 · AC6 — phone_validation_active = false: телефон без SMS-коду
- Хто: гість; налаштування phone_validation_active off (потрібна адмін-зміна на dev, лише за згоди власника середовища)
- Кроки: 1. Підтвердити email 2. Ввести телефон 3. Далі
- Екран: після телефону одразу наступний крок, SMS-коду нема
- Запит: не йде запит до /api/sms_verifications; POST /api/auth/registration з email_verification_id + registration, без sms_verification
- БД: users.email_validated = true

## TC4 · P1 · AC1, AC6 — get-leads-signup, auto-match-signup, гостьова first-lead покупка
- Хто: гість; повторити для кожного з трьох потоків
- Кроки: 1. Відкрити потік (/get-leads-signup, /auto-match-signup, сторінку покупки першого ліда як гість) 2. Ввести email 3. Підтвердити кодом 4. Ввести телефон і SMS-код 5. Завершити
- Екран: «Check your inbox» одразу після email, потім телефон (+SMS), потім решта; на старому місці телефону його нема
- Запит: registrations/create → send-code; фінал: POST /api/auth/registration (signup-потоки) або payment2 buyFirstTimeLead (гість) з email_verification_id + registration + sms_verification
- БД: гість — registrations.source = 'lead_checkout' створено до send-code; users.email_validated = true; registrations.email_verification заповнено

## TC5 · P1 · AC2 — Правильний код: перехід на телефон, тост
- Хто: гість на «Check your inbox»
- Кроки: 1. Ввести 6-значний код з листа
- Екран: тост «Email confirmed — let's set up your feed.», крок телефону
- Запит: POST /api/v2/user/signup/email/verify-code { email, code } → { verification_id }
- БД: signup_email_verifications.verified (verified_via: 'code'); після реєстрації users.email_validated = true

## TC6 · P1 · AC3, AC4 — Клік «Confirm email»: сторінка з галкою, вкладка реєстрації сама йде на телефон; інший пристрій
- Хто: гість; вкладка A чекає на «Check your inbox»; лист відкривається в іншому браузері/пристрої
- Кроки: 1. У листі натиснути «Confirm email» → /auth/confirm-email?token=… 2. Повернутися у вкладку A, не вводячи код
- Екран: сторінка: loader → велика зелена галка «Email confirmed. Go back to the signup tab to continue — it has already moved on.»; вкладка A: коробки коду заповнені, тост, крок телефону
- Запит: POST /api/v2/user/signup/email/confirm-link { token } → { status: 'verified', email }; сокет signup_email/verified { email, verification_id } у кімнату signup_email/<registrationId>
- БД: signup_email_verifications.verified_via = 'link'

## TC7 · P1 · AC5 — Після кліку по лінку код з того ж листа теж працює
- Хто: гість, лінк уже клікнуто, вкладка закрита/без сокета (відкрити заново з тим самим stl-registration-id)
- Кроки: 1. Ввести код з листа на «Check your inbox»
- Екран: тост, крок телефону
- Запит: POST verify-code → той самий verification_id, що в події
- БД: нового рядка нема

## TC8 · P1 · AC7 — Сторінка лінка: окреме повідомлення для кожного стану
- Хто: гість; лінки: прострочений (>30 хв), замінений Resend/зміною email, використаний реєстрацією, сміттєвий токен
- Кроки: 1. Відкрити кожен лінк
- Екран: expired — «This link has expired. Go back to the signup page and click Resend to get a new one.»; replaced — «This link is no longer valid — we've sent a newer one. Use the link from the latest email.»; used — «This email is already confirmed. Log in to continue.» + кнопка Log in; invalid — «This link is invalid. Open the latest email from us and click the button again.»
- Запит: POST confirm-link { token } → помилка LINK_EXPIRED | LINK_REPLACED | LINK_USED | LINK_INVALID
- БД: —

## TC9 · P1 · AC7 — Повторний клік по підтвердженому лінку: знову успіх
- Хто: гість; лінк уже клікнуто, реєстрація ще не завершена
- Кроки: 1. Клікнути лінк двічі
- Екран: обидва рази зелена галка
- Запит: POST confirm-link → { status: 'verified', email } обидва рази
- БД: один рядок, без змін

## TC10 · P2 · AC7 — Мережева помилка / 5xx на сторінці лінка
- Хто: гість; запит confirm-link падає (мок)
- Кроки: 1. Відкрити лінк 2. Натиснути «Try again»
- Екран: «Something went wrong.» + «Try again»; повторна спроба шле запит знову
- Запит: POST confirm-link повторно
- БД: —

## TC11 · P1 · AC8 — Неправильний код і ліміт спроб
- Хто: гість на «Check your inbox»
- Кроки: 1. Ввести неправильний код 2. Повторювати до ліміту 3. Ввести правильний код старого листа
- Екран: помилка, далі не пускає; після ліміту — вимога запросити новий код
- Запит: POST verify-code → помилка; після ліміту — відхилення і правильного коду
- БД: рядок не verified

## TC12 · P1 · AC9 — Код і лінк >30 хв, використані або замінені відхиляються
- Хто: гість; потрібен прострочений/використаний рядок (на dev лише через мок або очікування 30 хв — інакше BLOCKED (дані))
- Кроки: 1. Ввести код / відкрити лінк кожного виду
- Екран: код — помилка VERIFICATION_CODE_EXPIRED/…; лінк — стани з TC8
- Запит: verify-code / confirm-link → відмова
- БД: —

## TC13 · P1 · AC10 — Resend: недоступний до кінця відліку, після Resend працює лише новий код/лінк
- Хто: гість на «Check your inbox»
- Кроки: 1. Подивитися на Resend під час відліку 2. Дочекатися кінця, натиснути Resend 3. Ввести старий код, клікнути старий лінк, потім новий
- Екран: Resend неактивний з відліком; після відліку активний; старе відхилене, нове працює
- Запит: POST send-code (лише після відліку) { email, registration_id }
- БД: попередній рядок invalidated, новий pending

## TC14 · P1 · AC11 — «Change it» і зміна email
- Хто: гість, email A підтверджено (код або лінк), потім повернувся
- Кроки: 1. Натиснути «Change it» (або Back з телефону) 2. Змінити email на B 3. Клікнути лінк/ввести код листа A 4. Спробувати зареєструватися без підтвердження B
- Екран: повернення на крок email; після зміни знову «Check your inbox»; лінк A — «replaced»; код A відхилено; сокет-подія з email A ігнорується
- Запит: новий send-code для B; POST /api/auth/registration зі старим verification_id → 400
- БД: users — користувача не створено

## TC15 · P2 · AC11 — Назад/вперед без зміни email: нового листа немає
- Хто: гість, email підтверджено
- Кроки: 1. З телефону Back на email 2. Далі без зміни
- Екран: збережене підтвердження використано (за описом: «no new send»)
- Запит: не йде POST send-code
- БД: —

## TC16 · P1 · AC12 — Opt-out email: лист не шлеться, помилка з посиланням на support
- Хто: гість; email з optout_emails (потрібен такий запис на dev, інакше BLOCKED (дані))
- Кроки: 1. Ввести цей email 2. Далі
- Екран: «We can't send emails to this address» + посилання на support; на телефон не пройти
- Запит: POST send-code → помилка EMAIL_OPTED_OUT
- БД: signup_email_verifications — рядка нема, лист не надіслано

## TC17 · P1 · AC13 — Без валідного id або з id чужої реєстрації — 400, користувача нема
- Хто: гість; запит ззовні FE (curl/мок), email_validation_active on
- Кроки: 1. POST /api/auth/registration без email_verification_id 2. З id іншої реєстрації 3. Те саме для гостьової покупки
- Екран: помилка реєстрації
- Запит: POST /api/auth/registration; buyFirstTimeLead — очікується 400. Примітка: Stanislav 09.11 — перехідний період, без id діє старе SMS-правило (400 лише при phone_validation_active on); строго стане після релізу FE
- БД: users — не створено

## TC18 · P1 · AC14 — email_verification у registrations; клієнт не може задати
- Хто: гість після успішної реєстрації; для другої частини — запит ззовні
- Кроки: 1. Завершити реєстрацію 2. POST /api/registrations/create і PATCH /api/registrations/update/:id з email_verification у тілі
- Екран: —
- Запит: POST /registrations/create, PATCH /registrations/update/:id — поле email_verification ігнорується
- БД: registrations.email_verification = { verification_id, email, verified_via, verified_at } від BE; значення з клієнта не збережено

## TC19 · P1 · AC15 — Google signup: без коду, телефон на старому місці
- Хто: гість через Google
- Кроки: 1. Зареєструватися через Google
- Екран: жодного «Check your inbox»; телефон там, де був до змін
- Запит: не йде send-code
- БД: users.email_validated = true

## TC20 · P1 · AC16 — Існуючі користувачі без змін
- Хто: існуючий користувач без email_validated
- Кроки: 1. Увійти 2. Купити лід
- Екран: ніхто не просить підтвердити email
- Запит: без signup/email/*
- БД: users.email_validated не змінюється

## TC21 · P1 · AC18 — email_validation_active = false: потоки без email-кроку, SMS лишається
- Хто: гість; налаштування off (зміна адмінкою на dev за згоди)
- Кроки: 1. Пройти main signup, get-leads, auto-match, гостьову покупку
- Екран: без «Check your inbox»; телефон + SMS-код за phone_validation_active як сьогодні
- Запит: не йде send-code; POST registration без email_verification_id
- БД: users.email_validated = false; registrations.email_verification = { verified_via: 'skipped_disabled', verified_at: null }

## TC22 · P1 · AC20 — Перемикання тумблера в Admin → Settings → SMS settings діє без деплою
- Хто: адмін
- Кроки: 1. Вимкнути email_validation_active, перевірити новий signup 2. Увімкнути, перевірити знову
- Екран: тумблер поруч із phone_validation_active; поведінка змінюється без деплою
- Запит: збереження налаштування в адмінці
- БД: settings.email_validation_active = false/true

## TC23 · P2 · AC3 — Сокет: подія для іншого email ігнорується; unsubscribe при виході
- Хто: гість на «Check your inbox»
- Кроки: 1. Надіслати/спровокувати signup_email/verified з іншим email 2. Піти з кроку
- Екран: нічого не змінюється, перехід не відбувається
- Запит: signup_email/unsubscribe { registrationId } при виході
- БД: —

## TC24 · P2 · AC3 — /auth/confirm-email у white-label DealSpeed без логіну
- Хто: гість; DealSpeed-білд
- Кроки: 1. Відкрити лінк з листа
- Екран: сторінка доступна без логіну, стани як у TC8
- Запит: POST confirm-link
- БД: —

## TC25 · P2 · AC6 — Зворотній перехід з телефону на email і назад
- Хто: гість із підтвердженим email, на кроці SMS-коду
- Кроки: 1. Назад до телефону, до email 2. Далі
- Екран: порядок кроків email → inbox → телефон коректний, прогрес правильний
- Запит: нового send-code нема, якщо email не змінено
- БД: —

## TC26 · P1 · AC6 — Гостьова покупка при phone_validation_active = false: email → inbox → телефон → оплата без SMS
- Хто: гість; тумблер phone_validation_active = false, email_validation_active = true (так зараз на dev, за Stanislav 09.11); ліди для першої покупки є
- Кроки: 1. Відкрити лід гостем → «Buy» → «Create your account» 2. Ввести ім'я, вільний email, вільний валідний телефон → Continue 3. «Check your inbox» → ввести код з листа 4. Далі → оплата → Pay
- Екран: після підтвердження email поля коду SMS нема, одразу payment; після Pay — успіх покупки
- Запит: POST /api/v2/user/signup/email/send-code і verify-code; sms_verifications/send НЕ йде; POST /api/payment/first-time-lead з email_verification_id і БЕЗ sms_verification
- БД: users.email_validated = true; users.phone_validated = false

## TC27 · P1 · AC6 — Гостьова покупка при phone_validation_active = false: номер перевіряється як у реєстрації без коду (лише «зайнятий»)
- Хто: гість; phone_validation_active = false; номер, зайнятий існуючим акаунтом (у dev БД не писати)
- Кроки: 1. Пройти email-підтвердження 2. Ввести зайнятий номер
- Екран: текст BE «User with this phone number already exists.» під полем телефону, як у signup-phone; до оплати не пускає (VoIP / opt-out без SMS не перевіряються — як у реєстрації без коду)
- Запит: POST /api/auth/phone { phone } → 403; first-time-lead не йде
- БД: —

## TC28 · P1 · AC6 — Гостьова покупка при phone_validation_active = true: SMS-код лишається
- Хто: гість; phone_validation_active = true, email_validation_active = true
- Кроки: 1. Той самий шлях, що TC26 2. Після email-підтвердження ввести SMS-код
- Екран: поле Code, після коду payment
- Запит: sms_verifications/send і /code; first-time-lead з sms_verification (і email_verification_id)
- БД: users.phone_validated за результатом BE (з email_verification_id BE повертає phoneValidated: false, див. ❓ критик TC2)

## TC29 · P1 · AC6 — Гостьовий AutoMatch: подвійний submit «Create account» не відкриває два діалоги
- Хто: гість; /auto-match-signup, картка реєстрації заповнена новим email; Network: Slow 3G
- Кроки: 1. Двічі швидко клікнути «Create account» (або двічі Enter у полі) під час checkEmail / створення registrationId 2. Спробувати клікнути ще раз, поки відкритий діалог «Check your inbox»
- Екран: кнопка disabled від першого кліку до закриття діалогу чи помилки; діалог один, без помилки кулдауну «Please wait a moment before requesting another email.»; після закриття діалогу чи помилки кнопка знову активна
- Запит: один POST /api/auth/email і один POST /api/v2/user/signup/email/send-code
- БД: —

## Питання
- ❓ суперечність: Stanislav (коментар 09.11: «sms_verification is no longer needed») vs Sergey (опис 09.11 12:30: SMS як сьогодні, email_verification_id + registration на додачу до SMS) — що FE шле на реєстрації при phone_validation_active on; кейси TC2/TC4 написані за описом (обидва докази), чекаємо Stanislav
- ❓ стан: Check your inbox — мобільна ширина (390) — макета мобільного вигляду нема
- ❓ стан: Check your inbox — «Open Gmail» для не-Gmail адреси — тікет не каже, що показувати
- ❓ стан: Check your inbox — помилка мережі/5xx на send-code (не opt-out) і ліміт відправок — тексти не задані
- ❓ стан: Check your inbox — email_validation_active вимкнули після завантаження сторінки — тікет описує лише відповідь BE, не те, що бачить FE
- ❓ стан: Admin → Settings → SMS settings — тумблер при sms_enabled = false — макета нема
- ❓ стан: /auth/confirm-email — лінк без токена або з активною сесією — тікет мовчить
- ❓ критик: TC2 — БД: … users.phone_validated = true спростовано — ispeedtolead-be origin/dev `modules/signup_verification/signupVerification.service.js:93-104` + `:60-62`: коли є `email_verification_id`, `sms_verification` не перевіряється і повертається `phoneValidated: false`. `controllers/auth.js:844-845` записує саме це значення в `users.phone_validated`. Тест `tests/signupVerification.service.test.js` (`sms_verification: 'ignored'` → `phoneValidated: false`) це підтверджує. Тому з обома доказами буде `false`.
- ❓ критик: TC2 — повторити для кожного варіанта кроків (default, a, b, c) спростовано — FE `src/app/pages/auth/auth-store.service.ts:915`: `this.activeVariant.set('c')` безумовно, вибір варіанта закоментовано (:905-914). Гілки `a`/`b`/`default` у `allSteps()` (:132-170) недосяжні, і кроку `email-confirm` у них немає. Пройти ці варіанти в UI не можна.
- ❓ критик: TC2 — Запит: POST /api/sms_verifications (send-code/verify, як сьогодні) спростовано — ispeedtolead-be origin/dev `routes/smsVerifications.js:14,50`: ендпоінти `POST /api/sms_verifications/send` і `POST /api/sms_verifications/code`. Ні `/api/sms_verifications`, ні `…/send-code`, ні `…/verify` немає. FE викликає `/sms_verifications/send` і `/sms_verifications/code` (`auth.service.ts:70,80`).
- ❓ критик: TC4 — auto-match-signup: «Check your inbox» одразу після email, потім телефон (+SMS); кроки «Ввести телефон і SMS-код» спростовано — `/auto-match-signup` (`app-routing.module.ts:216`) — це картка AutoMatch з однією формою name/email/phone/password/card (`auto-match-subscription-registration-card.component.html:13,35,52,75`). Діалог «Check your inbox» відкривається лише на сабміті (`…registration-card.component.ts:251-279,291-310`). Кроку SMS-коду немає ні у worktree, ні на `origin/main`: там замість коду шлеться bypass-токен (`origin/main auto-match-subscription.store.ts:99-101,714`).
- ❓ критик: TC21 — Телефон + SMS-код за phone_validation_active як сьогодні; БД: registrations.email_verification = { verified_via: 'skipped_disabled', verified_at: null } спростовано — Якщо email вимкнено, а `sms_verification` надіслано (за «Спільне» phone_validation_active = true), `signupVerification.service.js:109` не спрацьовує, і запит іде в `verifyLegacySms` (:113 → :79-80). Той повертає `accept` без `emailVerification` (null), а `controllers/auth.js:993` пише знімок лише коли він є. Тобто `registrations.email_verification` не записується. Для гостя так само: `payment2.js:710` іде в SMS-гілку, `stripe.js:238` пропускає знімок при `smsVerificationId`. Знімок `skipped_disabled` буває лише без SMS-id.
- ❓ суперечність: Stanislav (коментар 09.11, id 37898: гостьовий checkout іде за phone_validation_active) vs опис 09.11 12:30 (SMS у гості як сьогодні) — TC26/TC28 написані за коментарем Stanislav і рішенням людини
