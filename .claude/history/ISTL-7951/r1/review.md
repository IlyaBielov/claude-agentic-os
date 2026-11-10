## round 1 · tree 521381efee895fe92304acce478564b2f2927827 · two lenses

## Review: ISTL-7951 — головна реєстрація, гостьова покупка, AutoMatch, сторінка /auth/confirm-email, тумблер
Повний раунд. Комітів на гілці нема, усе в незакоміченій робочій копії, плюс untracked `signup-email.component.spec.ts`. Мій фокус: логіка, контракт FE↔BE, RxJS і стан. Контракт BE звіряв з `istl-monorepo origin/dev` (923ad3d9) і з `ispeedtolead-be` (`signupVerification.service.js`).

### Blocking
- `src/app/pages/auth/auth-store.service.ts:507` (+ `lead-checkout-account-step.component.ts:137`) — FE тримає підтвердження email A і після того, як BE його анулював. BE на кожен send-code анулює всі невикористані рядки цього email **або цієї реєстрації**, і підтверджені теж (`invalidateUnconsumedExcept`, `$or: [{ email }, { registration_id }]`). Підтвердження приймається лише з `invalidated: false`. FE при листі на іншу адресу не скидає `emailVerifiedFor`/`emailVerificationId`. — відтворення: a@x.com → код → «Create your account» → Back → b@x.com → Continue (лист на b) → Back → a@x.com → Continue → крок пропущено → … → `auth/registration` → 400 «Email verification not valid». Повтор нічого не дає: для a крок пропускається завжди, стан лежить у sessionStorage. У гостьовій покупці так само через `saved.email_verification_id`. — fix: у `markEmailCodeSent` при іншому email скидати підтвердження. У lead-checkout чистити `guestFormData.email_verification_id`, коли лист пішов на інший email.
- `src/app/pages/auth/signup/signup-email/signup-email.component.ts:107` — `onSubmit` без перевірки `formLoad()`. Повторний Enter у полі запускає другий ланцюжок `checkEmail → registrations/create → nextStep`, і `currentStep` перестрибує «Check your inbox». Реєстрація потім іде без `email_verification_id`. Наслідок залежить від `phone_validation_active`: або `email_validated: false` (підтвердження email обійдено), або 400 «SMS verification id is required» в останній момент. — відтворення: Slow 3G, ввести email, двічі натиснути Enter під час спінера → одразу «Create your account». — fix: `if (this.formLoad()) return;`, як у `lead-checkout-account-step.onSubmit`.

### Notes (not blocking)
- `auto-match-subscription.store.ts:712` — `registration` береться з `localStorage.getItem(...)` без try/catch, хоча компонент картки свідомо захищається від заблокованого localStorage. Якщо сховище кидає помилку, `submitGuestFlow` впаде; якщо `getItem` дає null, BE відхилить підтвердження. Надійніше передати `registrationId` із компонента в `submitGuestFlow` разом з `emailVerificationId`.
- AutoMatch: кожен Submit відкриває діалог і шле новий лист, бо підтвердження ніде не запам'ятовується. Якщо `submitGuestFlow` впав до створення користувача (картка, 5xx), повторна спроба вимагає ще один лист, а BE дає лише 5 листів на годину. Це UX, не помилка контракту.
- `signup-email-confirm.component.html:5` — `initialCanResendAt` передається з `store.canResendAt()` і тоді, коли `alreadySent === false`, тобто від попередньої адреси. Якщо send-code для нової адреси впаде з cooldown, відлік покаже чужий час. Варто передавати `null`, коли `!alreadySent`.
- `otp-code-input.component.ts:34` — якщо ввести цифру в клітинку, де вже є цифра, `typed.length > 1` і спрацьовує `fill`: стара цифра лишається на місці, нова йде в наступну клітинку. Користувач очікує заміну.
- `email-confirm-flow.component.ts:163` — `clearCode()` → `focusCell(0)` викликається, поки клітинки ще `disabled` (CD не встиг оновити `[disabled]` після `status.set('waiting')`), тож фокус після невірного коду не ставиться.
- `register()` дописує `email_verification_id` у `registerData` і назад не прибирає. Якщо реєстрація впала, а тумблер потім вимкнули, старе значення піде знову. На BE при вимкненому тумблері це просто `skipped`, тож нешкідливо.
- Підтвердження в sessionStorage не має строку, а BE приймає його лише 24 год (`claimWindowMs`). Вкладка, відкрита понад добу, отримає 400 на кінці, і крок пропускатиметься. Рідкісний випадок, але скидання за віком було б надійнішим.
- AC6 тікета («A repeat click on a confirmed link shows success again») розходиться з реалізацією: на `LINK_USED` FE показує «already confirmed + Log in». План свідомо пішов за кодом BE, але для AC це розбіжність, яку варто явно погодити.

### Verified OK
- Порядок кроків: у гілці `c` `['email', 'email-confirm', 'account-main-info', 'phone', …]`. Для Google і при `email_validation_active === 'false'` кроку нема. Пропуск підтвердженого кроку працює в обидва боки, «Change it» → `resetEmailVerification` + `goToStep('email')`.
- `registrations/create` іде до send-code: `addRegisterData` кладе email до `create`, а помилка `create` дає `null`, повідомлення і залишає користувача на кроці. Вкладених subscribe нема (один `switchMap`).
- Контракт: send-code `{ email (lowercase), brand ('ispeedtolead'|'dealspeed' — є в `FrontBrand`), registration_id }`; verify-code `{ email, code }`; confirm-link `{ token }`. Помилки нормалізуються в `{ statusCode, message, code }` і відповідають AppErrorException. Сокет: `signup_email/subscribe|unsubscribe { registrationId }`, `signup_email/verified` фільтрується за email, повторна підписка після reconnect через `connected()` (емітить і коли сокет уже підключений).
- `auth/registration`: `email_verification_id` іде лише при `isEmailVerified()`, `registration` береться з `stl-registration-id` (той самий id, що в send-code), `sms_verification` більше не шлеться. first-time-lead: `email_verification_id` + `registration` = id від `abandonedCheckout`, той самий, що в send-code. AutoMatch: прибрано bypass-токен, додано `email_verification_id` + `registration`.
- RxJS: `watchVerified` відписує обидві підписки й емітить unsubscribe, усі запити під `takeUntilDestroyed`, `finish` захищений `done` від подвійного переходу, коли одночасно прийшли код і сокет. `createRegistration` в AutoMatch ділиться через `shareReplay(1)` + `pendingCreate$`, без подвійного POST.
- Відновлення після перезавантаження: sessionStorage зберігається з прив'язкою до `registrationId` з localStorage. Той самий email після reload не шле новий лист, а `canResendAt` відновлюється.
- Тумблер: `emailValidationActive` = `!== 'false'`, як на BE. Сторінка `/auth/signup` має `settingsResolver`, тож значення є до першого кроку. В адмінці додано контрол і панель, без прив'язки до `sms_enabled`.
- `/auth/confirm-email`: без token → invalid; відомі коди мають свої тексти; 429/5xx/мережа → «Something went wrong» + Try again. `innerHTML` нема, `mailto:` і `href` провайдерів — константи.
- Profile → Account: блок «verify your phone» прибрано (AC16).

## Review: ISTL-7951 — email confirmation at signup (повний раунд, лінза: UI-стани / екрани AC / доступність / правила)

Комітів поверх `origin/main` немає. Зміни лежать у staged і unstaged плюс один untracked файл (`signup-email.component.spec.ts`), рев'ю охоплює їх усі. `fix-list.md` не має відкритих пунктів (два порожні заголовки `## plan`), тож перевіряти по fix-раунду нічого.

### Blocking
- `src/app/pages/auth/auth.routes.ts:24` — `/auth/confirm-email` стоїть під `isGuestGuard` (`app-routing.module.ts:27-30`), хоча в коментарі «public, no guard». Залогінений браузер одразу перекидає на `/leads`, confirm-link не надсилається, вкладка реєстрації далі не переходить (AC3/AC4) — відтворення: залогінитися на dev → відкрити `/auth/confirm-email?token=abc` → редирект на `/leads`, у Network немає POST confirm-link — fix: окремий top-level маршрут перед `auth` без guard або виняток для цього URL в `isGuestGuard`.
- `src/app/pages/auth/confirm-email/confirm-email.component.ts:24` — для `LINK_REPLACED` текст не з тікета («…Open the latest email from us and click the button again.» замість «…Use the link from the latest email.»). Друге речення збігається з `LINK_INVALID`, тож TC на точний текст (qa-cases:52) впаде — відтворення: page.route confirm-link → `400 {code:'LINK_REPLACED'}` — fix: взяти дослівний текст із таблиці тікета, додати перевірку в spec.
- `src/app/shared/components/email-confirm-flow/email-confirm-flow.component.ts:163` (і `:79`, `otp-code-input.component.ts:63`) — фокус з клітинок губиться. Поки йде перевірка, клітинки `disabled`, тому `clearCode()` → `focusCell(0)` синхронно після `status.set('waiting')` потрапляє на ще disabled input. Після «Invalid code» нові цифри з клавіатури нікуди не вводяться. Автофокус при вході на крок теж не спрацьовує, бо статус `'sending'` — відтворення: verify-code мок → `VERIFICATION_CODE_INVALID`, ввести 6 цифр, потім ще одну цифру → її не видно, `activeElement` = body — fix: повертати фокус, коли `disabled` змінюється з true на false (effect / afterRenderEffect), або на час перевірки ставити `readonly` замість `disabled`.
- `…/email-confirm-dialog/email-confirm-dialog.component.ts:26` — `styles:` у `@Component` (заборонено `code-component-patterns.md:31`) — fix: винести в `.scss` з BEM-блоком.

### Notes (not blocking)
- `email-confirm-flow.component.ts` `ngOnInit`: тікет каже, що за подією сокета треба «fill the code boxes» і тільки потім показати тост. Тут вкладка переходить далі одразу, клітинки не заповнюються. Візуально різниці майже немає, бо крок зникає.
- `email-confirm-flow.component.ts` `onSendError` (`ResendCooldown`): якщо перший send після «Change it» на той самий email у межах 60 с отримує 429, то `canResendAt` лишається `null`. Тоді «Resend link» видно одразу поряд із «Please wait a moment…», а натискання знову дає 429. Варто брати кулдаун з тіла помилки або виставляти `Date.now() + 60s`.
- `email-confirm-panel.component.html`: поки статус `'sending'`, уже написано «We sent a confirmation email to …». Текст випереджає подію; при `failed` він ховається, тож це дрібниця.
- `onVerifyError` чистить клітинки при `codeError=true`, і людина бачить червоні порожні клітинки, а не свій неправильний код. Треба звірити з макетом.
- `sms-settings.component.html` (новий тумблер): коли слагу `email_validation_active` немає, адмінка показує «deactivated», а FE/BE в такому разі вважають перевірку увімкненою. На dev слаг є, на prod його має засіяти реліз-чекліст. Щоб не плутати адміна, варто ставити дефолт контролу `true`. Тумблер я не перемикав (як і просила людина).
- `signup-header.component.html` для `email-confirm` рендерить порожній `<p class="signup-header__text">` (`text: ''`). Варто глянути, чи не з'являється зайвий відступ.
- `SUPPORT_EMAIL = 'support@ispeedtolead.net'` захардкожено: на білому лейблі DealSpeed opt-out стан веде на пошту iSpeedToLead.
- AutoMatch: `submitGuestFlow` бере `registration` з `localStorage`, а не з `this.registrationId()`. Якщо localStorage недоступний, буде 400 «Email verification not valid». Діалог без `mat-dialog-title`/`aria-labelledby`, `autoFocus: false`, а через disabled-клітинки фокус у модалку не заходить. Якщо реєстрація впала, повторна спроба відкриває діалог і шле новий лист.
- Лічильник «Step 2 of 7» замість 6 у макеті — це свідоме рішення плану (Sergey 09.11).

### Verified OK
- Порядок кроків: `withEmailConfirmStep` ставить `email-confirm` одразу після `email` лише в `longSteps`. У Google-гілці кроку немає (AC14), при `'false'` його теж немає (AC18). Порожній або відсутній слаг вважається «увімкнено», як на BE.
- Крок email: `checkEmail` → `addRegisterData` → `ensureRegistrationId` → `nextStep` в одному `switchMap`, без вкладених subscribe. Спінер тримається до кінця ланцюжка. Якщо `create` впав, з'являється «Something went wrong. Please try again.» і користувач лишається на кроці. Коли кроку немає, `nextStep` викликається одразу.
- `registrations/create` йде до send-code, `form.email` уже в `registerData`. `register()` додає `email_verification_id` лише при `isEmailVerified`, `registration` бере з `setAdditionalInfo`, `sms_verification` більше не шле.
- Back і Forward: `skipConfirmedEmailStep` в обидва боки. «Change it» скидає доказ і повертає на email. Для того самого email `alreadySent` не шле лист повторно, для іншого шле новий. sessionStorage відновлюється лише тоді, коли збігається `stl-registration-id`.
- `@if` для `app-signup-email-confirm`: компонент створюється при вході на крок, сокет підписується й відписується разом із ним. `watchVerified` заходить у кімнату заново після кожного connect, `connected()` спрацьовує одразу, якщо сокет уже підключений. Подію з чужим email ігнорує. `done` не дає двічі викликати `verified`.
- Стани панелі: sending / waiting / verifying / failed (Retry + Change it) / optedOut (`role="alert"`, mailto support, Change email). Відлік від `can_resend_at`, ліміт надсилань блокує Resend, після `AttemptsExceeded` Resend доступний одразу. Усі кнопки `type="button"`, Enter у клітинці не відправляє `main-reg-form`. Є `autocomplete="one-time-code"`, `inputmode="numeric"`, `aria-label` на клітинках і `data-testid`.
- Сторінка `/auth/confirm-email`: discriminated union loading / success / error / network. Без токена показує текст invalid і не робить запиту. Невідомий код або `LINK_RATE_LIMITED` чи 5xx → «Something went wrong.» + Try again. `LINK_USED` → Log in. POST іде лише з `ngOnInit`. Є `aria-live`.
- Тост: `MatSnackBar` (оголошується через LiveAnnouncer), текст збігається з тікетом.
- Гостьова покупка: реєстрація створюється через `abandonedCheckout.track` до листа (source `lead_checkout` через `init`). Повернення з payment з тим самим email перевикористовує доказ, при вимкненому тумблері кроку немає. `email_verification_id` і `registration` потрапляють у first-time-lead.
- Profile → Account: блокування збереження через непідтверджений телефон прибране (AC16).
- `signup-phone`: SMS-гілку прибрано, `checkPhone` і обробка помилок лишилися.
## round 2 · tree 63079cf616093df0030394f87a4539170f329bb9 · fix delta

## Review: ISTL-7951 — fix round 1 (delta 521381e..63079cf)

### Fix-round check
- TC7 — fixed: для `LINK_REPLACED` тепер дослівно «This link is no longer valid — we've sent a newer one. Use the link from the latest email.», як у ticket.md:58 і qa-cases.md:52. Юніт перевіряє точний текст.
- R1 — fixed: `auth-store.service.ts:507` `markEmailCodeSent` скидає `emailVerifiedFor` і `emailVerificationId`, коли `email !== emailVerifiedFor()`, і зберігає це в sessionStorage. Сценарій «a → b → a» тепер знову показує «Check your inbox» для a: `alreadySent` дорівнює false, бо `emailSentFor` = b, тож лист іде заново. У гостьовій покупці `startEmailConfirm` прибирає `email_verification_id` з `guestFormData` ще до нового листа. Юніти на store додано.
- R2 — fixed: `signup-email.component.ts:108` має `if (this.formLoad()) return;`, юніт додано.
- R3 — fixed: `is-guest.guard.ts:18` пропускає `/auth/confirm-email` (шлях без query) для залогіненого користувача. Інші гостьові маршрути, наприклад `/auth/login`, і далі ведуть на `/leads`, це покрито тестом. `AuthComponent.ngOnInit` на цьому маршруті не редиректить.
- R4 — fixed: той самий рядок, що й у TC7.
- R5 — fixed: `otp-code-input.component.ts:37-45` — коли `disabled` переходить з true на false, `afterNextRender` ставить фокус у клітинку 0. Порядок перевірено: при `sendOnInit` статус `'sending'` ставиться в `ngOnInit` батька ще до першого CD дочірнього компонента, тому effect бачить true і потім false. Отже, фокус повертається і після входу на крок, і після «Invalid code», і після Resend. `app-otp-code-input` використовується лише в `email-confirm-panel`, тож фокус не крадеться на інших екранах.
- R6 — fixed: `styles:` прибрано, стилі лежать в `email-confirm-dialog.component.scss` (BEM `auto-match-email-confirm-dialog`) і підключені через `styleUrl`.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/pages/auth/auth-store.service.ts:507`: підтвердження скидається лише після успішної відповіді send-code, коли спрацьовує `codeSent`. BE анулює підтвердження a вже тоді, коли обробляє запит. Тому лишаються два вузькі випадки. Перший: на «Check your inbox» для b натиснути Back, поки ще видно «Sending…» (повільна мережа). `takeUntilDestroyed` скасовує підписку, `markEmailCodeSent` не викликається. Другий: send-code для b повертає 5xx уже після анулювання на BE. В обох випадках, якщо повернути a, крок буде пропущено, а `auth/registration` отримає 400 «Email verification not valid». Глухого кута тут немає: зміна адреси на іншу й назад усе лагодить. Надійніше скидати підтвердження вже під час Continue на кроці email, коли введена адреса відрізняється від `emailVerifiedFor()`, тобто до запиту, а не після нього.
- `src/app/pages/auth/auth-store.service.spec.ts`, тест «keeps the proof when the letter goes to the confirmed address again»: за описом BE (`invalidateUnconsumedExcept` по `email` OR `registration_id`) новий лист на вже підтверджену адресу теж анулює її підтвердження, тож тест закріплює поведінку, яка розходиться з BE. Через UI цей шлях зараз недосяжний: крок для підтвердженої адреси пропускається, а `alreadySent` блокує повторну відправку. Тому це лише нотатка.
- `src/app/shared/components/otp-code-input/otp-code-input.component.ts`: юніт-тесту на повернення фокуса немає. Синхронний `focusCell(0)` у `clear()` спрацьовує, поки клітинки ще disabled, і нічого не робить. Шкоди від нього немає, лише зайвий код.
- `lead-checkout-account-step.component.ts:139`: порівняння `saved.email === this.form.controls.email.value` чутливе до регістру й пробілів. Це було й до цього раунду, дельта його не змінює.

### Verified OK
- Повний текст дельти (13 файлів) звірено з кожним пунктом `## round 1` у fix-list.md.
- Тексти помилок звірено з ticket.md:58 і qa-cases.md:52.
- Регістр email узгоджений: `signupEmail` уже в нижньому регістрі, а `markEmailCodeSent` і `markEmailVerified` отримують одне й те саме значення.
- Гостьова покупка: після скидання `email_verification_id` вхід «Already confirmed» в `onSubmit` не спрацює для старої адреси, тож новий лист і нове підтвердження йдуть як треба.
- Маршрут `/auth/confirm-email` для залогіненого користувача відкривається: від `isGuestGuard` іде return true, `AuthComponent` не редиректить.
- Запуск `ng test --no-watch` на 4 змінених spec-файлах (guard, auth-store, confirm-email, signup-email): 33 з 33 тестів пройшли.
## round 3 · tree 63079cf616093df0030394f87a4539170f329bb9 · two lenses

## Review: ISTL-7951 — повторна перевірка після PARTIAL (повний раунд; лінза: логіка, контракт FE↔BE, RxJS і стан)

На гілці немає комітів поверх `origin/main`, тож `diff origin/main...HEAD` порожній. Усі зміни лежать у робочій копії (45 файлів) плюс 3 untracked (`is-guest.guard.spec.ts`, `signup-email.component.spec.ts`, `email-confirm-dialog.component.scss`). Відстежувані файли збігаються з деревом round 2 (`63079cf`), коду після фікс-раунду не додавалося. Контракт звіряв із `ispeedtolead-be` dev (`signupVerification.service.js`, `controllers/auth.js`) та `istl-monorepo` dev (DTO send-code і claim, `signup-email-verification.service.ts`) через `gh api`.

### Fix-round check
Останній `## round 1` у fix-list.md закритий, нижче перевірка в коді поточного дерева.
- TC7 / R4 — fixed: `confirm-email.component.ts:24-25` для `LINK_REPLACED` дослівно показує текст із ticket.md:58.
- R1 — fixed: `auth-store.service.ts` `markEmailCodeSent` скидає `emailVerifiedFor`/`emailVerificationId`, коли лист пішов на іншу адресу. `lead-checkout-account-step.startEmailConfirm` прибирає `email_verification_id` з `guestFormData` до нового листа.
- R2 — fixed: `signup-email.component.ts:108` `if (this.formLoad()) return;`.
- R3 — fixed: `is-guest.guard.ts:18` пропускає `/auth/confirm-email`. SSR у проєкті немає (у `angular.json` немає server-білду), тож POST confirm-link іде лише з браузера, а не на GET-префетч.
- R5 — fixed: effect у `otp-code-input.component.ts` повертає фокус, коли `disabled` змінюється з true на false.
- R6 — fixed: `styleUrl` + `.scss`, `styles:` немає.

### Blocking
- `auto-match-subscription-registration-card.component.ts:245` — гостьовий AutoMatch просить існуючого користувача підтвердити email, а AC17 це забороняє. BE перевіряє дублікати ДО перевірки доказу (`auth.js:681-705`), тож для зайнятої адреси лист не потрібен. — відтворення: /auto-match-signup → email і пароль існуючого акаунта + картка → Submit → відкривається «Check your inbox», іде send-code, власнику акаунта приходить лист. До зміни було register → 409 → login → конфіг застосовано. — fix: перед діалогом `usersService.checkEmail(email)`; якщо адреса зайнята, `finishSubmit(guest)` без доказу, далі спрацює наявна гілка 409 → login. (План r1:80 свідомо пішов іншим шляхом, тож розбіжність з AC17 треба або виправити, або явно погодити.)

### Notes (not blocking)
- `lead-checkout-account-step.component.ts` `startEmailConfirm`: гостьова покупка теж шле лист існуючому користувачу і лише на кроці оплати отримує 409 «already exists, log in». До зміни там був SMS, тож це не регресія порівняно з минулим, але `checkEmail` до листа одразу показав би «log in» і не витрачав би лист.
- `auto-match-subscription.store.ts:712`: `localStorage.getItem(...)` викликається всередині `switchMap` у `rxMethod` без try/catch. Якщо сховище заблоковане й кидає виняток, помилка вбиває потік `submitGuestFlow`, і наступні Submit нічого не роблять. Компонент картки від цього захищається, тож надійніше передати `registrationId` у `submitGuestFlow` разом з `emailVerificationId`.
- AutoMatch: підтвердження ніде не зберігається. Якщо `auth/registration` впав (наприклад, 409 «User with this phone number already exist», а BE тепер рахує будь-якого власника номера) або впав `stripe.createToken`, кожен повторний Submit шле новий лист. Після 5 листів на годину спрацює `VERIFICATION_SEND_LIMIT`.
- AutoMatch: діалог відкривається з `autoFocus: false`. Поки статус `'sending'`, фокус лишається на кнопці Submit під оверлеєм, і Enter/Space відкриють другий діалог із другим send-code, який анулює перший. Вікно вузьке (до відповіді send-code), але `if (this.dialog.openDialogs.length) return;` або прапорець у `onSubmit` його закриють.
- `auth-store.service.ts` `markEmailCodeSent`: підтвердження скидається лише після успішного send-code. Якщо натиснути Back під час «Sending…» або отримати 5xx після того, як BE уже анулював доказ, крок для старої адреси буде пропущено, і `auth/registration` поверне 400. Глухого кута немає: зміна адреси на іншу й назад усе лагодить. Надійніше скидати доказ на Continue кроку email, коли адреса відрізняється від `emailVerifiedFor()`.
- Тумблер увімкнули ПІСЛЯ того, як сторінка завантажила `'false'` (настройки кешуються до перезавантаження). Тоді FE пропускає крок, а BE іде за legacy SMS-правилом: при `phone_validation_active=true` повертає 400 «SMS verification id is required» на останньому кроці. Тікет описує лише зворотний напрям (TC25), тож це питання до BE і продукту.
- `email-confirm-flow.component.ts` `onSendError(ResendCooldown)`: якщо перший лист отримав 429, `canResendAt` лишається `null`, і «Resend link» видно одразу. `signup-email-confirm.component.html:5` передає `store.canResendAt()` від попередньої адреси навіть тоді, коли `alreadySent === false`. Обидва пункти перенесено з попередніх раундів.
- Старі варіанти `signup-steps/signup-phone` (a/b) досі шлють SMS, але `initABTest` жорстко ставить `'c'`, тож користувач їх не бачить.

### Verified OK
- Контракт: send-code `{ email, brand, registration_id }`, verify-code `{ email, code }`, confirm-link `{ token }`. Регістр email узгоджений, бо DTO monorepo мають `@ToLowerCase() @Trim()`, а BE `verifyRegistration` нормалізує email. Помилки нормалізуються в `{ statusCode, message, code }`.
- `auth/registration`: `email_verification_id` іде лише при `isEmailVerified()`, `registration` береться зі `stl-registration-id` (той самий id, що в send-code), `sms_verification` не шлеться. При вимкненому тумблері BE повертає `skipped`, а доказ, що не пройшов перевірку, теж не блокує.
- TC2 у коді: гостьова покупка: `abandonedCheckout.track` (source `lead_checkout`, той самий інстанс сервісу, що й у store) → `registrationId` → панель «Check your inbox — your leads are waiting.» → `first-time-lead` з `email_verification_id` + `registration: abandonedId`. AutoMatch: `ensureRegistrationId` (`shareReplay` + `pendingCreate$` без подвійного POST) → діалог → `register` з `email_verification_id` + `registration`. SMS-коду ніде немає. get-leads-signup веде на `/auth/signup`, тобто це той самий потік, що й головна реєстрація.
- TC22 у коді: `emailValidationActive` має значення `!== 'false'`, як на BE. Головна реєстрація: кроку немає в `allSteps`, а `ensureRegistrationId` не чекаємо. Гостьова покупка: одразу payment без id, BE `checkGuestEmailVerification` → ok. AutoMatch: `finishSubmit` без id (`email_verification_id: null`), BE → skipped. На `/get-leads`, `/auto-match-signup` і `/auth/signup` стоїть `settingsResolver`, тож значення відоме до першого кроку.
- TC32 у коді: крок телефону тепер лише `checkPhone` → `nextStep(data)`. Немає `code`, `sendPhone`, `sms_verification`, `isPhoneVerificationSuccess`.
- Головна реєстрація: порядок email → email-confirm → account-main-info → phone…, `registrations/create` іде до send-code, один `switchMap` без вкладених subscribe, `skipConfirmedEmailStep` в обидва боки, «Change it» → reset + `goToStep('email')`, sessionStorage відновлюється лише при збігу `stl-registration-id` і очищається після успіху.
- RxJS: `watchVerified` підписується до send, після reconnect заходить у кімнату знову, на відписці емітить `signup_email/unsubscribe`. `done` не дає двічі викликати `verified`, коли одночасно прийшли код і сокет. Усі запити під `takeUntilDestroyed`. Подія з чужим email ігнорується.
- `/auth/confirm-email`: без token показує invalid і не робить запиту, відомі коди мають свої тексти, 429/5xx/мережа → «Something went wrong.» + Try again, `innerHTML` немає.

## Review: ISTL-7951 — повторна перевірка після PARTIAL (лінза: UI-стани / екрани AC / доступність / правила)

Дерево зараз `63079cf616093df0030394f87a4539170f329bb9`. Це те саме дерево, яке перевіряли в round 2: після фікс-раунду код не змінювався. Цього разу я переглянув усю зміну, а не лише дельту. Найбільше уваги дав гостьовій покупці й AutoMatch, бо браузером їх ще не проходили (TC2, TC22, TC25), а також кроку телефону (TC32).

### Fix-round check
- TC7: виправлено. `confirm-email.component.ts:23-24` показує для `LINK_REPLACED` дослівний текст із ticket.md:58.
- R1: виправлено. `auth-store.service.ts` `markEmailCodeSent` скидає `emailVerifiedFor`/`emailVerificationId`, коли лист іде на іншу адресу. `lead-checkout-account-step.component.ts:148-151` прибирає `email_verification_id` перед новим листом.
- R2: виправлено. `signup-email.component.ts` `onSubmit` починається з `if (this.formLoad()) return;`.
- R3: виправлено. `is-guest.guard.ts:18` пропускає `/auth/confirm-email`.
- R4: виправлено. Причина та сама, що в TC7.
- R5: виправлено. `otp-code-input.component.ts:37-45`: коли `disabled` переходить з true на false, фокус ставиться в клітинку 0.
- R6: виправлено. У діалозі AutoMatch тепер `styleUrl` → `email-confirm-dialog.component.scss`, без `styles:`.

### Blocking
Немає. Жодної вади з відтворенням, де користувач або BE отримує неправильний результат, я не знайшов.

### Notes (not blocking)
- `src/app/pages/auth/auth-store.service.ts:637-641`. Коли `auth/registration` повертає 400 «Email verification not valid», користувач бачить лише модалку з помилкою. Крок «Check your inbox» для цієї адреси й далі пропускається в обидва боки (`skipConfirmedEmailStep`), бо `isEmailVerified()` лишається true, у тому числі після перезавантаження (sessionStorage). Як потрапити в цей стан. Вкладка 1: підтвердити a@x. Вкладка 2 у тому ж браузері (спільний `stl-registration-id`): ввести a@x → Continue → новий send-code, і BE анулює підтвердження вкладки 1. Вкладка 1 доходить до кінця і отримує 400. Вийти можна лише так: змінити email на інший і повернути. Тікет каже «latest send wins», тож сам 400 очікуваний, але відновитися незручно. Пропозиція: на цій відповіді викликати `resetEmailVerification()` і повертати користувача на `email-confirm`. Це той самий клас ситуацій, що й залишкові випадки з нотаток round 2.
- `auto-match-subscription-registration-card.component.ts:258-279`. Підтвердження в AutoMatch нікуди не зберігається. Якщо після діалогу `register` або Stripe повертає помилку (не 409), кожне наступне «Create account» знову відкриває діалог і шле новий лист, а BE анулює попереднє підтвердження. Якщо повтор потрапляє в 60 с кулдауну, send-code повертає 429 `VERIFICATION_RESEND_COOLDOWN` і з'являється «Please wait a moment before requesting another email.». При цьому `canResendAt` дорівнює null, тож «Resend link» доступний одразу, і кожен клік знову дає 429. Глухого кута немає: після 60 с усе працює. Краще тримати `verificationId` для незмінного email, як це вже зроблено в lead-checkout (`saved.email_verification_id`).
- `email-confirm-flow.component.ts:140-143`. Те саме і в основній реєстрації: «Change it» → той самий email → Continue протягом 60 с. Помилка кулдауну не ставить відлік, і кнопка «Resend link» видима, хоча BE її відхилить. Якщо BE віддає в тілі 429 `can_resend_at`, варто взяти його. Якщо ні, поставити `Date.now() + 60s`.
- `auto-match-subscription-registration-card.component.ts:255`. Поки `ensureRegistrationId()` чекає `registrations/create`, немає індикатора завантаження (`store.isLoading` ще false). Якщо створення запису на першому натисканні клавіші впало і запис ще не існує, подвійний клік «Create account» відкриває два діалоги на тому самому `pendingCreate$` і шле два send-code. Вузький випадок.
- `email-confirm-dialog.component.ts:15-17`. Діалог не має доступної назви. Заголовок `<h2>` написаний без `mat-dialog-title`/`aria-labelledby`, тож скрінрідер оголошує безіменний `role="dialog"`. Крім того, клік по фону закриває діалог мовчки, і стан листа губиться (`disableClose` не задано). Варто додати `mat-dialog-title` або `ariaLabelledBy` в конфіг.
- `otp-code-input.component.scss:20-23,31-33`. Фокус показується лише через `border-color: #d90000` при `outline: none`. У стані помилки (`otp--error`) червоні всі клітинки, і `codeError` не скидається, поки триває введення. Тому після «Invalid code» клавіатурний користувач не бачить, у якій клітинці фокус. Це порушення `code-accessibility.md` («visible focus ring»). Пропозиція: `:focus-visible` з `outline` або `box-shadow`.
- `email-confirm-flow.component.ts:87-91`. Тікет (крок 5) каже, що на подію `signup_email/verified` вкладка «fills the code boxes». Зараз `finish()` одразу передає керування далі, клітинки не заповнюються. Тост і перехід є, тож AC3 виконано. Це розбіжність з описом.
- `lead-checkout-account-step.component.html:1-11` / `onChangeEmail`. Після «Change it» компонент панелі знищується, а фокус нікуди не повертається (опиняється на `body`). Варто переводити фокус у поле Email.
- `abandoned-checkout.service.ts` (до тікета, але тепер стало критичніше). `track()` з протухлим `stl-lead-registration-id` повертає старий id навіть тоді, коли PATCH упав. Якщо BE відхиляє такий `registration_id`, send-code дає 400 без `code`, і на кроці з'являється «Something went wrong» + Retry, а кожен Retry дає те саме. Відтворення на dev я не склав, тому це лише нотатка.
- Хардкод кольорів у новому SCSS (`email-confirm-panel.component.scss`, `otp-code-input.component.scss`, `confirm-email.component.scss`, `styles.scss` `.signup-toast`): `#475467`, `#667085`, `#d90000`, `#2bc48a`, `#14142b`. Їх варто прогнати через `design-tokens.sh audit`. Це стиль, на поведінку не впливає.
- Процес: `email-confirm-dialog.component.scss`, `is-guest.guard.spec.ts` і `signup-email.component.spec.ts` лежать як `??` (untracked), а решта нових файлів як intent-to-add. На scss посилається `styleUrl`. Якщо коміт зроблять через `git commit -a` без `git add -A`, збірка впаде. Перед push це треба перевірити.

### Що чекати в кейсах, які ще не проганялися (з коду)
- **TC2, гостьова покупка.** Continue на «Create your account» → `registrations/create` або `update` (source `lead_checkout`, `init` у `lead-checkout.component.ts:161`) → форма змінюється на заголовок «Check your inbox — your leads are waiting.» з панеллю → `send-code {email, brand, registration_id}`. Після коду або події сокета відкривається крок payment. `first-time-lead` отримує `email_verification_id` + `registration` (`lead-checkout.store.ts:1269-1272`). Back з payment з тим самим email веде одразу на payment без листа.
- **TC2, AutoMatch.** «Create account» → модальний діалог «Check your inbox…» ще до Stripe-токена. Після підтвердження йде `register` з `email_verification_id` і `registration` = `stl-am-registration-id`. Backdoor-токена SMS більше немає.
- **TC22 / TC25.** При `email_validation_active: 'false'` у моку GET /api/settings кроку нема в жодному потоці. Гостьова покупка йде одразу на payment без `email_verification_id`. В AutoMatch діалогу немає, а `email_verification_id: null` відфільтровує `usersService.register` (falsy-значення не шлються). BE (`signupVerification.service.js` origin/dev) при вимкненому тумблері пише `skipped_disabled`, і це збігається з кейсом. Налаштування читаються один раз на старті, тож якщо тумблер вимкнули після завантаження сторінки (TC25), FE і далі показує крок. Якщо при цьому доказ невалідний, BE все одно приймає реєстрацію (`skipped`).
- **TC32.** Крок телефону шле лише `POST /api/auth/phone` і переходить далі. `sms_verification` ніде не шлеться, а `register` додає `email_verification_id` лише при `isEmailVerified()`.

### Verified OK
- Дерево `63079cf` збігається з round 2: усі 7 пунктів фікс-раунду лишаються виправленими.
- Контракт: `registrations/create` йде до send-code в усіх трьох потоках. `registration_id` у send-code той самий, що й `registration` у `auth/registration`, `first-time-lead` і AutoMatch `register`. BE на origin/dev нормалізує email (`trim().toLowerCase()`), тож різний регістр у гостьовій покупці збою не дає.
- Стани панелі: `sending` / `waiting` / `verifying` / `optedOut` / `failed`. Є Retry і Change it, помилки з `role="alert"`, статус з `aria-live="polite"`. Клітинки мають `aria-label` і `autocomplete="one-time-code"`, тост іде через MatSnackBar (LiveAnnouncer).
- `/auth/confirm-email`: loader, success, 4 коди помилок, без токена, network/429 з «Try again». Для `LINK_USED` є «Log in». Стан описано дискримінованим union, `@switch` іде за `kind`.
- RxJS: вкладених subscribe у новому коді немає, усі підписки через `takeUntilDestroyed`. `watchVerified` при відписці шле `signup_email/unsubscribe`. Помилки send/verify обробляються, вхідний потік не вбивають.
- Правила: Tailwind і template-driven форм немає, `OnPush` скрізь, `input()`/`output()`, `@if`/`@for` з `track`, `styles:` прибрано. Profile → Account більше не блокує збереження через неперевірений телефон (AC16).
## round 4 · tree edc03daf42e75efa2e10603e3052395d3332a424 · fix delta

## Review: ISTL-7951 — fix round 2 (delta 63079cf → edc03da, guest AutoMatch submit)

The delta changes one file: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7951/src/app/pages/auto-match-subscription/steps/auto-match-subscription-registration-card/auto-match-subscription-registration-card.component.ts`.

### Fix-round check
- **R1 — fixed.** У `onSubmit` при увімкненому тумблері спершу йде `isEmailTaken(raw.email)`, тобто `usersService.checkEmail` → `POST /api/auth/email`.
  - **Адреса зайнята** (`!res.code && res.err_type === 1`). Одразу викликається `finishSubmit(guest)`. Діалог не відкривається, `send-code` не йде, `registrations/create` не чекаємо, `email_verification_id` іде як `null`. BE (`ispeedtolead-be origin/dev controllers/auth.js:681-705`) перевіряє дублікати email/телефону ДО `verifyRegistration`, тож відповідає `409 'User already exists'`. Далі спрацьовує наявна гілка в `auto-match-subscription.store.ts:721-724`: login → existingAccountFlow$. Так виконується AC17 («nobody asks them to confirm their email»).
  - **Адреса нова** (`code: 1`). Шлях не змінився: `ensureRegistrationId()` → діалог «Check your inbox» → `finishSubmit(guest, verificationId)`.
  - **Формат відповіді BE.** `checkEmail` (`controllers/auth.js:1077-1106`) для зайнятої адреси повертає `200 { code: 0, err_type: 1 }`, для вільної `200 { code: 1 }`. Невалідний email або відсутній MX дають `400` без `err_type`. Умова в `isEmailTaken` збігається з цим контрактом.
  - **Чого бракує.** Юніт, який вимагав пункт fix-list («для зайнятої адреси діалог не відкривається і send-code не йде»), не додано: spec для цього компонента взагалі нема. Це нотатка, бо поведінку має підтвердити QA-кейс із моками, про які просила людина.

### Blocking
Нема.

### Notes (not blocking)
- **Подвійний клік на «Create account» тепер може відкрити два діалоги** (`auto-match-subscription-registration-card.component.ts:257`).
  - Чому: `onSubmit` захищений лише `store.isLoading()`, а цей прапорець стає true тільки всередині `submitGuestFlow`. Раніше при вже створеній реєстрації діалог відкривався синхронно, і його backdrop перехоплював другий клік. Тепер перед діалогом завжди йде асинхронний `checkEmail`, а на BE це ще й MX-lookup, тож вікно для повтору є завжди.
  - Відтворення (нова адреса, повільна мережа): двічі швидко клікнути «Create account» → два `POST /api/auth/email` → два діалоги «Check your inbox» один над одним і два `send-code`. Другий, найімовірніше, отримає 429 cooldown, і верхній діалог покаже «Please wait a moment…».
  - Для зайнятої адреси наслідків нема: два `submitGuestFlow` гасить `switchMap`.
  - Fix: локальний сигнал `submitting`, який ставиться перед `isEmailTaken` і знімається в `finalize`, плюс `[disabled]` кнопки за ним.
- **Будь-яка помилка `checkEmail` вважається вільною адресою** (`:284-288`): 5xx, мережа, `400 Email is not valid`. Для існуючого користувача при збої `/auth/email` знову з'явиться діалог підтвердження. Це безпечно (доказ просто зайвий), але AC17 у цьому вузькому випадку не виконується. Варто зважити, чи не краще при не-HTTP-200 одразу йти в `finishSubmit` і дати BE відповісти 409.
- **Коментар до `isEmailTaken` неточний** («either in the body or as an error»): BE ніколи не повертає `err_type` у відповіді з помилкою. Гілка `catchError(... err_type === 1)` нешкідлива, але фактично завжди дає `false`.
- **Регресійний юніт.** Варто все ж додати spec для `onSubmit` з трьома випадками: зайнята адреса → `submitGuestFlow` без `emailVerificationId`, `dialog.open` не викликано; вільна адреса → `dialog.open`; тумблер off → без `checkEmail`.

### Verified OK
- RxJS: один ланцюжок `switchMap → take(1) → takeUntilDestroyed`, без вкладених subscribe. Помилку `checkEmail` перехоплює `catchError` всередині, тож потік не помирає. `ensureRegistrationId` і далі повертає `null` при збої create, і користувач бачить «Something went wrong. Please try again.».
- При вимкненому тумблері (`!emailVerification.isActive()`) `checkEmail` не викликається, поведінка як раніше (AC18/TC22).
- Store порівнює email з 409 з `guestEmail`, а його оновлює `valueChanges` поля email, тож гілка логіну для зайнятої адреси бачить ту саму адресу. `register` для зайнятої адреси несе `registration` з localStorage і `email_verification_id: null`. BE відповідає 409 ще до перевірки доказу, тож доказ не «спалюється».
- Регістр і пробіли: `checkEmail` отримує `email.trim()`, BE шукає case-insensitive, store шле `trim().toLowerCase()`.
- `check.md` round 4 для tree edc03da: tsc, lint, suite і build — PASS.
- Безпеки дельта не торкається: нема `innerHTML`, URL чи секретів.
## round 5 · tree 96528800e01c494da804a162c7498759ea656412 · reviewer

## Review: ISTL-7951 r3. Телефон і SMS одразу після «Check your inbox», обидва докази в registration / first-time-lead / AutoMatch

Повний раунд: `origin/main...HEAD` (комітів нема), незакомічена зміна і три untracked-файли. Узгоджено з людиною: блоку Profile → Account (AC16, verify-phone) немає, і дефектом це не вважаю.

### Blocking
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-account-step/lead-checkout-account-step.component.ts:267` (і `:87`). **Гостьова покупка: зміна email у SMS-стані веде на payment без підтвердження нової адреси.**
  - Відтворення: Continue → підтвердити a@x.com кодом (мок) → з'являється поле SMS-коду → змінити Email на b@x.com → ввести SMS-код (мок) → Confirm → payment.
  - Що виходить: `currentProofs()` відкидає `email_verification_id`, бо `saved.email !== raw.email`. `first-time-lead` іде лише з `sms_verification`, і BE (origin/dev `checkGuestEmailVerification`) повертає 400 «Missing required fields» уже після введення картки. Порушено AC1.
  - Fix: у `email.valueChanges` повертати `stage` з `'sms'` у `'form'` (як це вже зроблено для телефону), коли email відрізняється від збереженого. Або вимикати поле email на час SMS-стану.

### Notes (not blocking)
- `src/app/pages/auth/signup/signup-phone/signup-phone.component.ts:366`. Файл повернуто з main без змін. На невалідному сабміті він викликає `this.form().markAllAsTouched()` на всій формі сторінки. Раніше телефон стояв ПІСЛЯ «Create your account», тож name/password уже були заповнені.
  - Тепер так: на кроці 3 натиснути «Agree and continue» з порожнім телефоном → ввести телефон і код → на «Create your account» одразу видно «This field is required» під ім'ям і паролем, хоча користувач їх ще не торкався.
  - Fix: позначати touched лише `phone`, `agreements` і `code`. Це косметика, тому не блокує.
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:718`. `registration` береться з `localStorage.getItem('stl-am-registration-id')`. Якщо localStorage заблоковано (private mode), картка ловить помилку мовчки, і в `register` піде `registration: null` разом з `email_verification_id`. BE на це відповість 400 «Email verification not valid». Це вузький випадок. Надійніше передавати `registrationId` з картки в `submitGuestFlow`, як уже передається `emailVerificationId`.
- `lead-checkout-account-step.component.ts`. Spec для гостьового кроку немає, тому порядок email → SMS → payment і повторний Continue з обома доказами доводить лише QA. Варто додати хоча б юніт на `currentProofs` / `continueToPhone`.
- Нотатки попередніх раундів, які лишаються актуальними. Після 400 «Email verification not valid» крок inbox так і пропускається. В AutoMatch доказ не зберігається, тож після помилки Stripe приходить новий лист. Після помилки кулдауну Resend доступний одразу. У діалозі AutoMatch немає `mat-dialog-title`. Untracked `email-confirm-dialog.component.scss`, `is-guest.guard.spec.ts` і `signup-email.component.spec.ts` треба додати в коміт (`git add -A`), інакше збірка без scss впаде.
- Варіанти `a`, `b` і `default` у `allSteps()` не змінено: телефон там на старому місці і кроку inbox немає. Так вирішено в plan r1 (`activeVariant` завжди `'c'`), але AC6 «in any variant» формально покрито лише для `c`.
- Очікування на dev: при `email_verification_id` у запиті BE origin/dev (локальна копія `e30c138`) перевіряє SMS (`verifySignupSms`) і потім споживає email-доказ. Те, що в `users` буде `phone_validated: false`, людина вже прийняла, тож у кейсах це не FAIL.

### Verified OK
- **AC6, порядок кроків.** Гілка `c`: `['email','email-confirm','phone','account-main-info',…]`. Коли тумблер вимкнено: `['email','phone','account-main-info',…]`. Для Google `shortSteps` не змінено, телефон іде після account-main-info (AC15). `'phone'` у списку рівно один раз, і spec це перевіряє.
- **Крок телефону.** `signup-phone` дослівно як на `origin/main` (`git diff` порожній). `phone_validation_active === 'true'` → `sendPhone` → код → `sendCode` → `nextStep([phone, sms_verification])`. Інакше `checkPhone`. Сигнал `isPhoneVerificationSuccess` у store повернуто.
- **AC2/AC3, тост і авто-перехід.** `onVerified` → snackBar → `nextStep()` → крок телефону. Back з телефону через `skipConfirmedEmailStep(-1)` веде на email, без нового листа. Повторний Continue з тим самим email знову пропускає inbox.
- **Контракт `POST /api/auth/registration` (головна).** `registerData` містить `sms_verification` з кроку телефону, `register()` додає `email_verification_id` (лише коли `isEmailVerified()`), а `setAdditionalInfo` додає `registration` з `stl-registration-id`. Це той самий id, що пішов у send-code. Spec «sends the email proof, the registration id and the sms proof» це покриває.
- **Контракт `first-time-lead` (гість).** `IGuestFormData` і `IBuyFirstTimeLeadBody` мають обидва id, body шле кожен, коли він є, плюс `registration: abandonedId`. `AbandonedCheckoutService.track` повертає той самий збережений id, що пішов у send-code. `sendPhone` з `is_guest: true` як на main. Back з payment з тим самим email і телефоном → одразу payment. Новий телефон → лише новий SMS. Новий email у стані form → лише новий лист.
- **AutoMatch.** `SMS_VERIFICATION_BYPASS_TOKEN` знову в `registerPayload` поруч з `email_verification_id` і `registration`.
- **Скидання стану.** Зміна телефону в SMS-стані гостя повертає в `form` і скидає код. Помилки send/verify SMS показуються під полями текстом BE, `lastTry` передається в `app-phone-timer`.
- **RxJS.** Нових вкладених subscribe немає, усе під `takeUntilDestroyed`. `createRegistration` через `catchError` → `null`, тож потік помилкою не вбивається.
- **Безпека і правила.** Нового `innerHTML`, небезпечних URL чи секретів немає (bypass-токен був на main). Tailwind і template-driven форм немає. Стан гостьового кроку описано union `'form' | 'email' | 'sms'`.
- **Гейт.** `check.md` round 5 (tree `9652880`): tsc, lint, suite і build — PASS.
## round 6 · tree 02501d0ab008f6f41fe806d6206b27f0d8bb5043 · fix delta

## Review: ISTL-7951 — фікс-раунд 3 (дельта 96528800…02501d0a)

Блокерів немає. Дельта закриває R1 з раунду 3, а блок перевірки телефону в Profile → Account повернуто точно до стану origin/main.

### Fix-round check
- R1 (round 3, гостьова покупка: зміна email у стані SMS) — **fixed**.
  - Підписка `form.controls.email.valueChanges` у `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7951/src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-account-step/lead-checkout-account-step.component.ts:89-95` тепер викликає `resetCodeStage()`, коли `stage() === 'sms'` і email відрізняється від `store.guestFormData()?.email`. Цей метод повертає `stage` у `'form'`, чистить `code` і його валідатори та `codeErrorMessage`.
  - `saved.email` — це саме підтверджена адреса: `continueToPhone` → `saveGuestForm(raw)` спрацьовує раніше, ніж форма переходить у стан SMS.
  - Наступний Continue для b@x.com іде так: `currentProofs()` не має `email_verification_id`, бо `saved.email !== raw.email` → `startEmailConfirm()` → прибирає старий `email_verification_id` → track → `stage = 'email'`, тобто знову «Check your inbox». На payment користувач без підтвердження більше не потрапляє.
  - Якщо повернути адресу a@x.com, стадія вже `'form'`. Тоді Continue бере доказ для a, і SMS надсилається ще раз. Це коректно.
  - Юніт `lead-checkout-account-step.component.spec.ts` перевіряє обидва випадки: зміна email скидає стан, а та сама адреса стан SMS зберігає.
- Вимога людини (2), блок перевірки телефону в Profile → Account — **fixed**. `git diff origin/main 02501d0a -- src/app/pages/profile/pages/account/components/account-personal-info/` порожній. `SettingsService`, `getSetting` і перевірку `phone_validated && phone_validation_active === 'true'` у `formSubmit` повернуто точно як в origin/main.

### Blocking
Немає.

### Notes (not blocking)
- `lead-checkout-account-step.component.ts:101-103`: якщо в стані SMS змінити email, SMS на той самий телефон після нового підтвердження піде ще раз. Це зайва SMS, яка може впертися в ліміт повторів, але так само вже працює гілка зміни телефону. Не дефект.
- Рядок у `ngAfterViewInit` (`patchValue` зі збереженою адресою) виконується, коли стадія ще `'form'`, тож нова гілка там не спрацьовує. Перевірено, конфлікту немає.

### Verified OK
- Новий `resetCodeStage()` прибрав дубль коду з гілки телефону. Поведінка там та сама, плюс тепер чиститься `codeErrorMessage`, що раніше вже робила сама підписка.
- Стадія — це signal, тому OnPush перемальовує форму після скидання без `detectChanges`.
- Підписки й надалі мають `takeUntilDestroyed`, вкладених subscribe немає.
- Спек мокає `AbandonedCheckoutService.track` синхронним `of('reg-1')` і перевіряє, що `setActiveStep('payment')` не викликається, а `email_verification_id` прибрано зі `guestFormData`.
- Порядок кроків email → «Check your inbox» → телефон/SMS → payment у гостьовій покупці зберігся. Google-флоу дельта не зачіпає.
## round 7 · tree 02501d0ab008f6f41fe806d6206b27f0d8bb5043 · reviewer

## Review: ISTL-7951 — повний раунд (worktree, усі зміни незакомічені, 40 файлів + 4 untracked spec)

### Fix-round check (fix round only)
- R1 (round 3, гостьова покупка: зміна email у стані SMS) — fixed. `lead-checkout-account-step.component.ts`: якщо в `email.valueChanges` при `stage()==='sms'` прийшла інша адреса, викликається `resetCodeStage()`, і тоді `currentProofs()` відкидає старий `email_verification_id`. Наступний Continue відкриває «Check your inbox» знову. Spec є.

### Blocking
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-registration-card/auto-match-subscription-registration-card.component.ts:202` — у гостьовому AutoMatch немає захисту від повторного submit на час `checkEmail` → `ensureRegistrationId` → діалог. `store.isLoading()` піднімається лише в `submitGuestFlow`, тобто вже після діалогу, тож кнопка «Create account» увесь цей час активна. — відтворення: /auto-match-signup гостем, Slow 3G, двічі клацнути «Create account» (або двічі Enter). Йдуть два `POST /api/auth/email` і два `send-code`, другий отримує 429. На екрані два діалоги «Check your inbox», у верхньому помилка «Please wait a moment…». Після введення коду нижній діалог лишається відкритим, а реєстрація тим часом іде у фоні. — fix: сигнал `isConfirming` на весь шлях до закриття діалогу; перевіряти його в `onSubmit` поруч з `isLoading()` і вимикати ним кнопку; додати юніт.

### Notes (not blocking)
- `auto-match-subscription-registration-card.component.ts:256-277` — якщо підтвердити email, а потім отримати помилку Stripe `createToken` або помилку `auth/registration` (наприклад, 400 по телефону), повторний «Create account» знову відкриває діалог і шле новий лист. Щойно отримане підтвердження не перевикористовується, і користувач підтверджує email вдруге. Можна тримати `verificationId` для пари (email, registrationId) і не відкривати діалог повторно.
- `email-confirm-flow.component.ts:85-91` — коли приходить подія `signup_email/verified`, клітинки коду не заповнюються, крок просто перемикається (тікет: «fills the code boxes»). Це лише косметика.
- `auth-store.service.ts:552-566` — стан листа зберігається в sessionStorage. Якщо вкладку закрили, а потім заново ввели той самий email, піде новий лист, і BE анулює код зі старого (а після кулдауну, 60 с, і посилання). Тікет у fallback згадує й закриту вкладку. Новий лист приходить, тож глухого кута нема.
- `email-confirm-flow.component.ts:140-143` — сценарій «Change it» → той самий email → Continue протягом 60 с: BE відповідає 429 COOLDOWN, а відлік не ставиться, і «Resend link» видно, хоча BE його відхилить (уже відмічено в попередньому рев'ю).
- `email-confirm-panel.component.ts:16` — `support@ispeedtolead.net` у mailto, зокрема й на DealSpeed. Варто уточнити, чи потрібна окрема адреса для white-label.
- `confirm-email.component.html` — `h2` має `tabindex="-1"`, але після зміни стану фокус на нього не переводиться. Є `aria-live`, тож для доступності це некритично.
- Чи стоятиме `phone_validated: true`, коли надіслано обидва докази, залежить від BE 7f9ccb749. FE шле `sms_verification` + `email_verification_id` + `registration` у всіх трьох потоках, а БД ще жоден раунд не перевіряв (реєстрацію мокали).

### Verified OK
- Контракт FE↔BE (план r3 + відповідь Stanislav 09.11 про 7f9ccb749):
  - головна реєстрація: `sms_verification` з кроку телефону потрапляє в `registerData`; `email_verification_id` додається лише при `isEmailVerified()`; `registration` береться з `setAdditionalInfo`.
  - гостьова покупка: `first-time-lead` отримує `email_verification_id` + `sms_verification` + `registration`, причому це той самий abandoned id, до якого прив'язаний лист.
  - AutoMatch: `email_verification_id` + `registration` (`stl-am-registration-id`) + bypass-токен.
  - при вимкненому `email_validation_active` email-id не шлеться в жодному потоці.
- Порядок кроків у варіанті `c`: `email → email-confirm → phone → account-main-info → …`; при вимкненому тумблері `email → phone → …`; у Google телефон лишається на старому місці. `skipConfirmedEmailStep` пропускає крок в обидва боки, якщо email уже підтверджено.
- `registrations/create` завершується до `send-code` у всіх трьох потоках. Повторний Enter на кроці email заблоковано через `formLoad`.
- Лист на іншу адресу скидає попереднє підтвердження (`markEmailCodeSent`, `startEmailConfirm`). Зміна email чи телефону в гостьовій покупці скидає лише відповідний доказ.
- `signup-phone` і `account-personal-info` збігаються з `origin/main` байт у байт (SMS-гілку і модалку Profile повернуто).
- Сторінка `/auth/confirm-email`: `isGuestGuard` пропускає залогіненого. Підтвердження йде лише POST при завантаженні сторінки. Тексти для expired / replaced / used (+ Log in) / invalid / network дослівно як у тікеті. Повтор показує success.
- Сокет: subscribe виконується після кожного reconnect, unsubscribe при виході з кроку, подія для чужого email ігнорується, `finish` захищений від повторного виклику.
- OTP: `autocomplete="one-time-code"`, вставка коду, фокус повертається, коли клітинки знову стають enabled.
- Адмін-тумблер `email_validation_active` у SMS settings. Відсутній слаг вважається «увімкнено», як на BE.
- Безпеки: `innerHTML` нема, URL статичні, секретів нема (bypass-токен був на main і раніше). Заборонених патернів нема: Tailwind, template-driven форм і `styles:` не знайдено. fe-check round 7: tsc, lint, suite, build — PASS.

### Як протестувати (план з лінками)
Гілку ще не задеплоєно, тому тестувати локально з бекендом dev: `npm run start-local-dev` у `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7951` → http://localhost:4200. Посилання з листа веде на фронт dev (https://dev.is2l.net/auth/confirm-email?token=…), де нової сторінки ще нема. Тому `token` з листа треба вставити в http://localhost:4200/auth/confirm-email?token=<token>. Кейси описано в `/home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7951/qa-cases.md` (TC1–TC25).
1. Головна реєстрація: http://localhost:4200/auth/signup → новий email → «Check your inbox» (Step 2) → код з листа → тост і крок телефону → SMS-код, якщо `phone_validation_active` увімкнено → решта кроків. У Network перевірити, що `POST /api/auth/registration` містить `email_verification_id`, `registration` і `sms_verification`; у БД (read-only) — `users.email_validated/phone_validated` та `registrations.email_verification`. (TC1, TC2, TC3, TC5)
2. Підтвердження посиланням: вкладка A чекає на «Check your inbox», а в іншому браузері відкрити http://localhost:4200/auth/confirm-email?token=<token>. Має з'явитися зелена галка, а вкладка A сама перейти на телефон. Потім той самий токен ще раз — знову success. Також перевірити прострочений, замінений і сміттєвий токен. (TC6, TC8, TC9)
3. Код після кліку по посиланню (вкладка без сокета): ввести код з того самого листа, має пройти. (TC7)
4. Неправильний код, ліміт спроб, Resend і відлік, «Change it» → інший email (новий лист, старий код відхиляється). (TC11, TC13, TC14, TC15)
5. Гостьова покупка першого ліда: http://localhost:4200/get-leads → Buy lead → Checkout → Account → «Check your inbox» → код → SMS → Payment. Body `first-time-lead` має містити обидва id і `registration`. (TC4)
6. get-leads-signup: http://localhost:4200/get-leads-signup → веде в той самий /auth/signup. (TC4)
7. AutoMatch: http://localhost:4200/auto-match-signup → новий email → діалог «Check your inbox» → код → `auth/registration`; існуючий email — без листа, 409, далі логін. Окремо перевірити подвійний клік «Create account» (блокер вище). (TC4)
8. Тумблер: http://localhost:4200/settings → SMS settings → «Email validation». Якщо змінювати його на спільному dev не можна, мокнути `GET /api/settings`. Без тумблера: `email → phone → …`, листа нема. (TC21, TC22)
9. Existing user / Profile: залогінитися → http://localhost:4200/profile/account, email ніхто не просить підтвердити; на акаунті з непідтвердженим телефоном модалка «verify your phone» при увімкненому `phone_validation_active` (як на main). (TC20)
10. Google-реєстрація: без email-кроку, телефон на старому місці. (TC19 — потрібен Google-акаунт)
## round 8 · tree 9d572578f1d440193cff07f45ebb8ab6daed0ae5 · fix delta

## Review: ISTL-7951 — фікс-раунд, дельта r4 (02501d0 → 9d57257)

### Fix-round check (fix round only)
- R1 (round 4, AutoMatch, подвійний submit) — fixed. `auto-match-subscription-registration-card.component.ts`: `isConfirming` вмикається до `isEmailTaken`, `onSubmit` починається з `if (this.isBusy()) return;`, а в html `[disabled]="isBusy()"` стоїть на «Create account» і на «Back». Прапорець скидається в кожній кінцевій гілці: `taken` (після `finishSubmit`; `submitGuestFlow` синхронно ставить `isLoading: true`, тож кнопка між цими двома кроками не вмикається), `!registrationId` і `afterClosed` (з кодом і без). Застрягнути у true він не може: `isEmailTaken` має `catchError`, `createRegistration` теж має `catchError(() => of(null))`.
- Дельта-план r4, AC6 гість (без SMS, якщо `phone_validation_active !== 'true'`) — implemented. `continueToPhone` → `checkPhoneWithoutCode()` → `authService.checkPhone([{ key: 'phone', value: normalizedPhone() }])`. На `next` вимикає `formLoad` і переходить на `payment`. На помилку показує 422 → «Please enter a valid US phone number.», 400 → «Please enter a phone number.», інакше текст BE (403 «User with this phone number already exists.») під полем. Мапінг такий самий, як у `signup-phone.component.ts:252-258`. Якщо тумблер `'true'`, лишається `sendPhoneRequest` і стан `'sms'`, без змін.

### Blocking
Немає.

### Notes (not blocking)
- `lead-checkout-account-step.component.ts:265` — поки летить `checkPhone`, поле телефону можна редагувати, а відповідь не скасовується. Тоді на payment піде номер, збережений у `saveGuestForm` до перевірки, тобто перевірений, а не той, що тепер у полі. Розбіжність лише візуальна: після Back з payment форма відновиться зі збереженого номера. Вікно — один швидкий запит.
- `lead-checkout-account-step.component.ts:269` — `next` не дивиться на тіло відповіді. Це нормально, бо BE на зайнятий номер відповідає 403, а не 200 з `code: 0` (план, таблиця контракту). Signup-phone додатково перевіряє `if (res)`, але для цього маршруту це не потрібно.
- `auto-match-subscription-registration-card.component.spec.ts:57` — `as unknown as {…}` для доступу до приватного `registrationId`. Це лише тест, на поведінку не впливає.

### Verified OK
- Обидва змінені спеки проходять: `ng test --include …registration-card.component.spec.ts --include …lead-checkout-account-step.component.spec.ts` → 2 файли, 7 тестів, усі PASS.
- Контракт: без тумблера в `first-time-lead` не йде `sms_verification`, тіло в `lead-checkout.store.ts:1274-1276` додає його лише за наявності. Номер іде у форматі `+1XXXXXXXXXX` (12 символів), як вимагає BE `/auth/phone`.
- Back з payment і Continue з тими ж даними: `currentProofs()` зберігає `email_verification_id`, `checkPhone` іде повторно (дешево), листа немає. Якщо змінити телефон після 403, помилка очищається (`phone.valueChanges`) і Continue перевіряє номер знову.
- Тумблер читається в момент Continue (`getSettingsCacheValue`), а не в `ngOnInit`, тож перемикання в адмінці діє без перезавантаження, як у signup-phone. Умова `=== 'true'` збігається з BE.
- Підписки мають `takeUntilDestroyed`, вкладених subscribe немає. Повторний Enter під час `checkPhone` відсікає `if (this.formLoad()) return`.
- Гілка AutoMatch без email-тумблера (`!emailVerification.isActive()`) прапорець не чіпає, як у плані. Закриття діалогу Esc або кліком по backdrop дає `undefined` і знову вмикає кнопку.
- Заборонених патернів у дельті немає: ні `styles:`, ні Tailwind, ні template-driven forms, ні `any` у новому коді.

Блокерів немає.