## round 1 · tree 2df32d4917aa112ae870d4d9cc3ff941a0d2f8dd · reviewer

## Review: ISTL-7951 round 2 (незакомічена дельта поверх 7a5540449)

### Fix-round check
`fix-list.md` має лише заголовок `## plan` без пунктів: раунд іде з повернення QA і рішень на план-гейті 2026-11-11, а не з fix-list. Перевіряв кроки плану D1–D5, AC16, C4 і AM.

### Blocking
- `src/app/pages/auth/auth-store.service.ts:231` — AC16: `signupEmail` ставить email з `registerData` вище за email з Google-токена. Як відтворити: ввести a@… на кроці email → Continue → на «Check your inbox» натиснути «Change it» → Google з акаунтом b@… без `email_verified`. «Check your inbox» показує a@… і шле лист на a@…. Потім `signup-account-main-info.component.ts:162` перезаписує `registerData.email` на b@…, тож `isEmailVerified()` стає false. `register()` іде без `email_verification_id`, і BE відповідає 400 «Email verification id is required» — саме те, що AC16 мав прибрати. Fix: при `googleInfo()` спершу брати email з токена і додати unit-тест на цей випадок.

### Відкрите питання імплементера: PATCH на два інші слаги
Ці PATCH іде не від дельти, вони були й до неї. Дельта в admin/settings зробила тільки три речі: перенесла шаблон перемикача в новий `EmailSettingsComponent` з тим самим контролом `email_validation_active`, додала панель у `settings.component.html` і import у `.ts`. Логіки збереження й `markAsDirty` ніде не додано.
Найімовірніше джерело — `src/app/pages/admin/settings/shared/cancellation-flow-settings/cancellation-flow-settings.component.ts:50-69`, файл востаннє змінювався в `c7e6e1d27` на main. При завантаженні `settings.component.ts:197` кличе `setValue` для кожного слага. Перше `valueChanges` поля дає `patchValue` у `cancellationForm`, а підписка `cancellationForm.valueChanges` робить `setValue` + `markAsDirty()` поля. Тому `cancellation_flow_coupon_club`, `cancellation_flow_premium` і `cancellation_flow_property` стають dirty одразу після відкриття сторінки, і кожен Save шле їх знову: PATCH для наявного слага, POST для відсутнього. Цих панелей три, а запитів було два — значить, одного слага, швидше за все, нема в БД (тоді на нього йде POST) або цей компонент не відрендерився. Що `69a00ed6…` / `69a0121d…` — саме ці `_id`, я не звіряв з БД: це висновок з коду. Схожий шаблон є в `registration-settings.component.ts:61-71` (`demo_call_links`), але там на завантаженні стоїть `emitEvent: false`, тож це не воно.

### Notes (not blocking)
- `src/app/pages/auth/signup/signup-email-confirm/signup-email-confirm.component.ts:44` — у Google-флоу `ensureRegistrationId()` створює реєстрацію з порожнім `registerData`. Чи BE приймає таке тіло `POST registrations`, не перевірено ні тестом, ні в браузері. Якщо BE поверне помилку, людина побачить Retry і не зможе піти далі. Підписка без `takeUntilDestroyed` — одноразовий HTTP, витоку нема.
- `src/app/pages/admin/settings/email-settings/email-settings.component.html` — `.settings__header` (жирний заголовок) живе в emulated-стилях `settings.component.scss` і в дочірній компонент не потрапляє. Заголовок «Email validation» буде звичайної ваги — так само, як вкладені панелі в «SMS settings». Це косметика, перемикач працює.
- `src/app/shared/components/email-confirm-flow/email-confirm-flow.component.ts:86` — на шляху «живий лист» `codeSent` не емітиться, тож `markEmailCodeSent` у signup не викликається. Наслідків нема: доказу іншої адреси в цей момент і так нема (його скидає «Change it» / `setInitialStore`).
- implement.md: у git лишився помилковий `stash@{0}` від імплементера — прибрати вручну.
- D2/D3/D4, AM і AC16 доведені лише unit-тестами. Сценарії з новою вкладкою (TC3/TC4/TC6) у браузері не проганялись, їх ганяє verify.

### Verified OK
- D1 `src/styles.scss:2643-2672`: усе під `.mat-mdc-snack-bar-container.signup-toast` / `.signup-toast …`. Глобальну тему снекбарів і правила Material-іконок не чіпали (ISTL-7708 r3 не повторено). Червону смугу знято через `::before { content: none }`, галочка тепер на внутрішньому `.mdc-snackbar__label`. `position: fixed` діє лише на контейнері цього тосту.
- D2: пам'ять листа в `localStorage` за парою (registrationId, email у trim + lowercase) з TTL 30 хв. Запис робиться лише після успішного `send-code` і стирається у `finish()` (код або сокет). Битий запис дає `null`. `stl-registration-id` живе в localStorage, тож нова вкладка signup отримує той самий id. Входи `sendOnInit` / `initialCanResendAt` прибрано разом з прив'язками.
- D3: 429 `VERIFICATION_RESEND_COOLDOWN` тепер дає статус `waiting` і `canResendAt` з тіла або +60 с, без тексту помилки. `normalizeError` бере `can_resend_at`. На 429 лист не запам'ятовується.
- D4: відновлення з sessionStorage прибрано повністю: `EMAIL_VERIFICATION_KEY`, persist/restore і рядок у `register()`. `setInitialStore()` скидає доказ, `skipConfirmedEmailStep` не змінено. Невикористаних ін'єкцій нема (ISTL-7711 не повторено): `sessionStorageService` і `isPlatformBrowser` ще використовуються.
- D5: `<form>` тепер завжди в DOM з `--hidden` (`display: none`), панель листа рендериться окремим `@if`. Сигнатури `.ts` не змінено, у спек додано лише `provideNgxMask()`.
- AC15/AC16: `token` — це справді Google ID JWT (`auth-google.component.ts:69`). `email_verified === true` перенесено з BE. Нечитабельний токен вважається непідтвердженим. Перемикач off — кроку нема. Google «Change it» скидає `googleInfo`/`googleInit`, а `goToStep('email')` знаходить крок у `longSteps`.
- AM: доказ звіряється з email (lowercase) і `registrationId()`. Скидається лише на 400 з повідомленням, що починається на «Email verification»; 409 і 503 доказ лишають, як у контракті BE. Повторний submit не проходить через `isEmailTaken`, і це коректно: доказ буває лише для незайнятої адреси.
- C4: панель «Email settings» стоїть між «Early bird discount» і «Game Mode», з «SMS settings» блок прибрано. Контрол і збереження ті самі, `data-testid` збережено. `settings.component.ts:474` не змінювався (ISTL-7895 r2 не повторено). Prettier-дрейфу `.scss` в admin/settings нема (ISTL-7895 r1 не повторено).
- Gate `check.md` round 2 на дереві 2df32d491: tsc, lint, suite і build — PASS.
## round 2 · tree 92a3549cf9fdea8584565a633478aa870852dd2f · fix delta

## Review: ISTL-7951, фікс-раунд 1 (дельта 2df32d49..92a3549c)

Дельта зачіпає лише `src/app/pages/auth/auth-store.service.ts` (`signupEmail`) і його spec. Робоче дерево збігається з `92a3549c`: окрім цього є тільки неприбрані untracked-файли `email-settings/`, вони з попереднього раунду.

### Fix-round check
- **TC12: виправлено в коді й у unit-тесті.**
  - Причина була в `??`: він не ловив порожній рядок `email: ''` з `getSocialData` (`signup-account-main-info.component.ts:162`).
  - Тепер для Google береться `readGoogleTokenPayload(token).email`. `isEmailVerified()` не змінюється після кроку `account-main-info`, а `register()` (`auth-store.service.ts:614-616`) кладе `email_verification_id` у `registerData`.
  - Новий тест «sends the proof of a Google email although the Google steps wrote an empty email» перевіряє payload, переданий у `usersService.register`.
  - Тіло мокнутого POST `/api/auth/registration` у браузері implementer не перевіряв, він сам це пише. Прогнати TC12 до кінця має verify; рев'ю тут може підтвердити тільки код і unit-тест.
- **R1: виправлено.**
  - Коли `googleInfo()` заданий, адресу, набрану до Google (`a@…`), більше не беруть.
  - «Check your inbox» показує Google-адресу і шле лист на неї (`SignupEmailConfirmComponent.email = store.signupEmail`). `markEmailVerified` записує ту саму адресу, з якою потім звіряє `isEmailVerified`.
  - Тест «takes the Google email from the token, not from an address typed before Google» перевіряє також lowercase (`B@Example.com` → `b@example.com`).

### Blocking
Немає.

### Notes (not blocking)
- `src/app/pages/auth/auth-store.service.ts:236-239` — якщо Google-токен не розбирається (зламаний JWT), запасним варіантом лишається набрана адреса, тож сценарій R1 теоретично можливий. Із справжнім Google-токеном цього не буває, і BE таку реєстрацію однаково відхилить.
- Набраний до Google `email` у `registerData` лишається. Implementer це обґрунтував: `signupEmail` його ігнорує, а для повернення в звичайний флоу ця адреса потрібна. Я перевірив повернення: після `backStep` на крок 0 або «Change it» `googleInfo` скидається, `signupEmail` знову бере набрану адресу, і доказ для `a@…` (якщо він був) знову діє. Регресії не бачу.
- TC9 (AutoMatch / Stripe iframe) — це завдання verify, а не рев'ю коду. Дельта AutoMatch не чіпає.
- `stash@{0}` у worktree лишився з першого проходу (implement.md). Його треба прибрати вручну, на код це не впливає.

### Verified OK
- Звичайний (не Google) флоу: `googleInfo()` = null → береться `typed`. Для порожнього рядка поведінка та сама, що до фіксу (`''`).
- Google з `email_verified: true`: кроку підтвердження нема (`allSteps`, гілка `c`). `signupEmail` тепер береться з токена, і на флоу це не впливає.
- `skipConfirmedEmailStep` і `isEmailVerified` в обидва боки працюють зі стабільною для Google адресою.
- `npx ng test --no-watch --include src/app/pages/auth/auth-store.service.spec.ts` на дереві 92a3549c: 25/25 PASS.
- Безпеки дельта не стосується: ні `innerHTML`, ні URL; JWT payload тільки читається, підпис не перевіряється. Справжню перевірку токена робить BE.
## round 3 · tree 46534ca923dacaed86921eaafc301ec4ee85a6b9 · reviewer

## Review: ISTL-7951, переплан C5 (робоче дерево проти `92a3549c` і повна зміна проти `origin/main`)

Блокерів немає.

**Обсяг дельти.** Від `92a3549c` змінилися лише 4 файли:
- `src/app/pages/auth/auth-store.service.ts` і його spec;
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts` і його spec.

Неприбрані untracked-файли `src/app/pages/admin/settings/email-settings/email-settings.component.{ts,html}` побайтово збігаються з деревом `92a3549c`. Решта зміни вже мала рев'ю PASS і з того часу не змінювалась.

### Fix-round check
Для C5 відкритого раунду фіксу немає: останній `## round` у `fix-list.md` (R1, TC12) закрито раніше, а рев'ю `92a3549c` дало PASS. C5 — новий крок переплану, тож тут рев'ю дельти, а не перевірка фіксів.

### Blocking
Немає.

### Notes (not blocking)
- **Кнопка «Start again» запускає дві навігації.** Це `src/app/pages/auth/auth-store.service.ts:658-677` разом з `info.component.html:43-52`.
  - `InfoComponent` рендерить кнопку з `[routerLink]="data.redirect"` і `mat-dialog-close`. Тому клік спершу запускає SPA-навігацію на `/auth/signup`, а вже після `afterClosed` іде `location.assign('/auth/signup')`.
  - Повне завантаження однаково настає, і після нього свіжий `GET /api/settings`, порожня форма і той самий `stl-registration-id`. Для користувача ефект правильний.
  - Варто знати: query-параметри поточної адреси (`guide`, `is-auto-test`, UTM) після рестарту губляться. План так і вирішив («повне завантаження `/auth/signup`»).
- **`closeOnNavigation` у MatDialog увімкнений за замовчуванням.** Якщо при відкритому попапі натиснути «Назад» у браузері, діалог закриється, і `afterClosed` все одно запустить рестарт. Це відповідає плану: «будь-яке закриття = рестарт».
- **Гонка в AutoMatch під час оновлення налаштувань** (`src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:766-771`).
  - Після 400 `isLoading` уже `false`, а `GET /api/settings` ще в дорозі.
  - Якщо людина встигне вдруге натиснути «Create account» раніше за відповідь, `isActive()` ще читає старий кеш і повертає `false`. `switchMap` у `submitGuestFlow` скасовує оновлення, і BE знову дає 400.
  - Потік сам відновлюється: той самий текст, нове оновлення, наступний клік відкриває «Check your inbox». Картку не списано: Stripe-токен створено, але не використано. На практиці вікно — десятки мілісекунд.
- **Дві однойменні константи з різними значеннями.**
  - `EMAIL_PROOF_MISSING_TEXT` експортується з двох модулів: `auth-store.service.ts` і `auto-match-subscription.store.ts`.
  - Рядок BE `'Email verification id is required'` теж оголошено двічі.
  - Це лише питання іменування, на поведінку не впливає.
- **Стара гілка помилки впаде на тілі без `error`.** У `src/app/pages/auth/auth-store.service.ts:652` лишився `showErrorModal(error.error.message)`: якщо тіла помилки нема (мережа), впаде на `undefined`. Цей рядок був до тікета, а нова перевірка `isEmailProofMissing` безпечна: `error?.status`, `error.error?.message`.

### Verified OK
**Контракт C5.**
- Помилку розпізнано за `status === 400` і точним рядком `Email verification id is required`.
- Будь-який інший 400 (зокрема `Email verification not valid`), а також 409, 503 і помилки без тіла йдуть старою гілкою: попап з текстом BE, `registrationFailed = true`, «Continue».

**Main signup** (`register()` → `askToStartSignupAgain`).
- Попап `InfoComponent` показує текст C5-1 дослівно і кнопку C5-2 «Start again».
- Попап має `error: true`, тобто червону іконку як раніше, і `disableClose: true`, тож Esc і клік поза ним не діють.
- `registrationFailed` не ставиться, тому «Continue» у `signup-budget` і `signup-demo-choice` не з'являється. `isLoading` скидається до `false`.
- Підписка на `afterClosed()` іде з `take(1)`, витоку немає.
- `location.assign` викликається через `inject(DOCUMENT).defaultView`, як вимагає `code-angular-conventions.md`, і на SSR нічого не робить.
- `stl-registration-id` після 400 не видаляється (видаляється лише при успіху). Тому після рестарту `send-code` і `registration` ідуть з тим самим id, як очікує TC14.

**AutoMatch.**
- На цей 400 під формою з'являється текст C5-3 «We need to verify your email. Click “Create account” again.».
- `guestEmailProof` скидається (`proofRejected` теж дає `true`).
- `getSettings()` через `tap(setSettingsCache)` оновлює `settingsSignal`. Отже наступний `isActive()` (`emailValidationActive` computed) читає свіже значення, і наступний «Create account» відкриває «Check your inbox».
- Якщо оновлення налаштувань падає, спрацьовує `catchError → EMPTY`: стрім `rxMethod` не вмирає, текст лишається той самий.
- `SettingsService` уже був імпортований у store, нових залежностей немає.

**Інше.**
- Безпека: текст попапа — константа, `innerHTML` через `sanitizeHtml` не змінювався, нових URL з даних немає.
- Unit-тести: `npx ng test --no-watch` на обох spec — 65/65 PASS. Тести C5 перевіряють текст, кнопку, `disableClose`, `registrationFailed=false`, виклик `assign('/auth/signup')`, а також що 409 і `Email verification not valid` іде старою гілкою.
- Регресії в решті зміни немає: файли поза C5 ідентичні дереву `92a3549c`, яке пройшло рев'ю з PASS і verify 11/11.
## round 4 · tree d4e831197da89008e8047a7c5cedc61ca7471a51 · reviewer

## Review: ISTL-7951, re-plan 2: C6 («Check your inbox» checks the status itself on return to the tab or after a socket reconnect)

The C6 delta has no blocking findings.

I reviewed the uncommitted diff on top of `c419bef62` (5 files: model, service + spec, `EmailConfirmFlowComponent` + spec). The committed part `origin/main...HEAD` (51 files) already passed review and verify 14/14. Over the whole branch I only grepped for `innerHTML` / `bypassSecurity` / `window.` / `ngModel`: none found. `git status --porcelain` shows no untracked files.

### Blocking
None.

### Notes (not blocking)
- `src/app/core/services/signup-email-verification.service.ts` (`reconnected()`, `skip(1)`): the first emission of `connected()` is always skipped. If the component mounts while the socket is down (it dropped earlier and is mid-reconnect), `connected()` has no synchronous emission. So the first `connect` is really a reconnect, but it gets skipped and no check is made. The `visibilitychange` trigger covers this, and the plan describes exactly this design, so it is a note only.
- `src/app/shared/components/email-confirm-flow/email-confirm-flow.component.ts` (`checkWhenBack`): `finish()` does not change `status`, so it stays `'waiting'`. In the AutoMatch dialog, while it is closing, a `visibilitychange` can still send one extra GET. The `done` flag drops the result, so there is no duplicate `verified`, only an extra request inside the dialog close animation.
- `email-confirm-flow.component.ts`: the email comparison (lowercase, trim) sits in the component. That is a small piece of domain logic outside the service, but it repeats the existing comparison for the socket event at `:82`. Not a regression.

### Verified OK
- **Contract (plan.md, C6 row):**
  - The request is `GET {baseUrlV2}/user/signup/email/status` with `params.registration_id` and no body.
  - Any error (400, 429, 5xx, network) goes through `catchError` and becomes `{verified:false,email:null,verification_id:null}`. So the long-lived stream in the component does not die, and there are no retries or timer.
  - A `null` body also maps to «not verified».
  - The interceptors (`UnauthorizedInterceptor` only logs out on 401 for a logged-in user; `auth.interceptor`) show no global toast. So, as the plan requires, no error text reaches the screen.
- **Triggers:**
  - `fromEvent(inject(DOCUMENT),'visibilitychange')` only fires when `visibilityState==='visible'`, and `reconnected()` fires from the second `connect` on. No direct `window` / `document` access.
  - Nothing is sent on open: `ngOnInit` does not call `checkStatus`, which matches D2 / D4.
- **Only while waiting:** `filter(status()==='waiting')` covers this. In `sending`, `verifying`, `optedOut` and `failed` nothing is sent.
- **Races:**
  - `switchMap` makes the latest trigger win.
  - `takeUntil(letterSent)`: `send()` calls `letterSent.next()` before `status.set('sending')`, so an answer to a check still in flight after a new letter is dropped. This includes a 429 cooldown on Resend.
  - When the code and the status answer arrive together, `finish()` passes only the first because of `done`, so `verified` fires once.
- **Teardown:** `takeUntilDestroyed(destroyRef)` covers the document listener and `connected()` (its unsubscribe calls `socket.off`). All three owners destroy the component on leaving the step:
  - signup: `nextStep()` / `goToStep`
  - lead checkout: `@if (stage()==='email')`
  - AutoMatch: `dialogRef.close`
- **Same-email match:** `res.email` must equal the form email (lowercase, trim) and `verification_id` must be present. Then the flow continues through the same `finish()` and `verified` output as the socket event, with the D1 toast and `nextStep()` in signup.
- **Rules:** inputs and outputs use signals, OnPush, `inject()`, typed `ISignupEmailStatus` and explicit return types on public methods. No `any` in new signatures beyond the base `ApiService.get` result.
- **Tests:** specs cover the hidden tab, reconnect, the `sending` state, an answer after `send()`, destroy, another email, and 429 / 400 / 503 → not verified. The flow spec restores `visibilityState` in `afterEach`. `fe-check ISTL-7951 tsc test` on these two specs passes (tree `d4e831197`).
- **implement.md `### Пастки` (C6):** both claims (subscription teardown and cancelling the check on a new letter; any error = «not verified») match the code. There are no «НЕ ЗРОБЛЕНО» items.
