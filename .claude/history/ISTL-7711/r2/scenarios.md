**Capability: dependency-hygiene** (spec: `.claude/specs/dependency-hygiene/spec.md`)
Already true (living spec — gate context, not re-certified): «Unreachable code is absent from the source tree» (r1, AC1) · «Dead scaffold is decided, not left behind» (micro-survey-widget видалено, subscription-cards dev-only) · «Toolchain stays green after the cleanup» (npm ci/build/lint/suite на дереві r1) · «Bundle does not grow from the cleanup» (initial 1861.6 KB байт-в-байт, чанк firebase/messaging 719 002 B) · «Neighbouring pages keep rendering» — доведено на дереві r1 (чисте видалення); цей раунд міняє дерево (ng update 22.2, zone.js, semver, firebase 12), тому воно MODIFIED і прогониться знову.

## ADDED Requirements
### Requirement: Unused packages are gone
`package.json` SHALL declare neither `zod`, `crypto-js` nor `memoize-one`, and the production bundle SHALL carry no trace of them before or after the removal.
#### Scenario: package.json lists none of the three
- Given крок 3 виконано · When `grep -cE '"(zod|crypto-js|memoize-one)"' package.json` запускається · Then результат 0, `@types/crypto-js` відсутній, lock проходить `npm ci` без `--legacy-peer-deps`
#### Scenario: Bundle has no trace before and after
- Given `audit/dist-before.txt` з незайманого дерева · When `npm run build:prod` на дереві після кроку 3 і grep літералів `ZodError`, `ZodType`, `CryptoJS`, `crypto-js`, `memoize-one`, `memoizeOne` по `dist/stl/browser/*.js` · Then 0 файлів і до, і після — бандл не змінився від видалення

### Requirement: Audit counts are recorded per package step
The ticket SHALL carry `npm audit` counts by severity before the first package change and after each package commit, the recorded trend SHALL meet the thresholds the ticket names, and `npm audit fix` SHALL NOT move the versions of packages the ticket deliberately leaves alone.
#### Scenario: Before and after each step recorded
- Given `audit/before.json` і `audit/after-step{4,5,6,7}.json` · When FE-IMPACT пишеться · Then таблиця critical/high/moderate/low «до → після кроку 4 → 5 → 6 → 7» є в ньому, з датою й деревом
#### Scenario: Semver step lowers high and critical
- Given `audit/after-step7.json` (фінальне дерево; review gate 2026-10-20: поріг читаємо на фінальному дереві) · When підрахунок high і critical · Then high < 11 і critical < 3 (пороги тікета від 2026-09-25), а FE-IMPACT показує шлях 22/5 → 14/1 (крок 5) → 8/1
#### Scenario: prettier-eslint leaves the audit
- Given крок 6 виконано (bump до 17 або видалення — Open question 4) · When `npm audit --json` · Then жоден advisory не називає `prettier-eslint` чи його вкладений `@typescript-eslint/parser` 6.x
#### Scenario: grpc-js and protobufjs leave the audit
- Given firebase 12 у lock · When `npm audit --json` · Then `@grpc/grpc-js` і `protobufjs` відсутні; якщо присутні — у FE-IMPACT записано, через який пакет (`npm ls @grpc/grpc-js`), `overrides` не додаються, і AC5 у цьому PR лишається відкритим (user, plan gate)
#### Scenario: Out-of-scope packages keep their versions
- Given `audit/pinned-before.txt` (`npm ls ckeditor5 @ckeditor/ckeditor5-angular @syncfusion/ej2-angular-kanban @survicate/survicate-web-package ngx-material-timepicker rxjs swiper --depth=0` на незайманому дереві; package.json:52, :66, :67, :71, :92) · When той самий `npm ls` після `npm audit fix` (крок 4 → `pinned-after-step5.txt`) і після firebase 12 (крок 7 → `pinned-after-step7.txt`) · Then версії ідентичні рядок у рядок; якщо `audit fix` щось підняв — зміна відкочена в lock і advisory, яке воно закривало, записане у FE-IMPACT § AC5

### Requirement: Pre-commit lints staged files
The pre-commit hook body (`npx lint-staged`, lint-staged 17) SHALL run `eslint --fix` on staged `.ts` files and `prettier --write` on staged `.html` and `.scss` files, SHALL block the commit on an error `--fix` cannot repair, and SHALL leave unstaged hunks of a partially staged file intact.
#### Scenario: Staged ts and scss get both runners
- Given один staged `.ts` з авто-виправним lint-дефектом і один staged `.scss` з prettier-дефектом · When `npx lint-staged` запускається · Then вивід показує задачі `eslint --fix` і `prettier --write` як виконані, обидва файли переписані, exit 0; після перевірки файли відновлено
#### Scenario: Unfixable eslint error blocks the commit
- Given один staged `.ts` з помилкою рівня `error`, яку `--fix` не виправляє (наприклад, звернення до неоголошеного ідентифікатора) · When `npx lint-staged` запускається · Then exit ≠ 0, у виводі помилка eslint з іменем файлу, файл на диску не змінено; після перевірки файл відновлено
#### Scenario: Partially staged file keeps its unstaged hunk
- Given один `.ts` з двома правками: staged hunk з виправним дефектом і окремий unstaged hunk · When `npx lint-staged` запускається · Then exit 0, staged hunk виправлено, а `git diff` після прогону показує той самий unstaged hunk без змін; після перевірки файл відновлено
#### Scenario: Only scss staged runs prettier alone
- Given staged лише один `.scss` з prettier-дефектом · When `npx lint-staged` запускається · Then у виводі лише задача `prettier --write`, файл переписано, exit 0; після перевірки файл відновлено

### Requirement: Push messaging survives the firebase major
With firebase 12 the authenticated shell SHALL still raise the notification permission prompt on a fresh profile, register the messaging service worker after the permission is granted, send the FCM token to `POST /api/push_tokens`, deliver foreground messages through `onMessage`, and the webview path SHALL post the native `playerID` without requesting an FCM token (`listenPushes()` still initialises the app and messaging there — main.component.ts:438-444, :576).
#### Scenario: Service worker registered after permission is granted
- Given wholesaler логіниться з наданим дозволом notifications і `POST **/api/push_tokens` перехоплений stub-ом 201 · When `/leads` завантажився · Then серед `navigator.serviceWorker.getRegistrations()` є реєстрація зі скриптом `/firebase-messaging-sw.js`, у консолі немає `FirebaseError`, а SW завантажив `www.gstatic.com/firebasejs/<12.x>/firebase-messaging-compat.js`
#### Scenario: Permission prompt on first login
- Given headed Chromium з чистим профілем (стан дозволу notifications — `default`), `ilya-wholesaler@` логіниться · When `/leads` завантажився і shell виконав `requestPermission()` → `getToken` (main.component.ts:415-417, саме він показує запит) · Then браузер показує запит Notification; при Accept — `POST /api/push_tokens` з непорожнім токеном; при Dismiss (закрити запит без відповіді) — `POST /api/push_tokens` не відправлено, консоль без помилок (catch :432)
#### Scenario: Token posted to the backend
- Given headed Chromium як `ilya-wholesaler@` з наданим дозволом · When shell виконує `requestPermission()` (main.component.ts:415-427) · Then `POST /api/push_tokens` несе `{token: <непорожній FCM-токен>, platform: null, device_id: <непорожній>}` і BE відповідає 201 (новий пристрій, pushTokens.js:174), 200 (той самий `user + device_id`, новий токен — :153-165, найімовірніше на збереженому профілі) або 400 `Token already exists` (той самий токен, :149); у доказі записано, яку саме гілку отримано
#### Scenario: Webview playerID posted without an FCM token request
- Given до логіну в `localStorage` встановлено `playerID=<uuid>` і `AppType=android`, `POST **/api/push_tokens` перехоплений · When `/leads` завантажився · Then тіло POST — `{token: <той uuid>, platform: 'android', device_id: <непорожній>}` і жодного запиту до `fcmregistrations.googleapis.com` (main.component.ts:405-413 — гілка без `getToken`; `listenPushes()` з :576 ініціалізує app і messaging, це очікувано)
#### Scenario: Permission not granted leaves no token call
- Given дозвіл notifications відхилено (`denied`) · When `/leads` завантажився · Then `POST /api/push_tokens` не відправлено, консоль без помилок (catch у main.component.ts:432)
#### Scenario: Foreground and background delivery
- Given відкритий `/leads` із зареєстрованим токеном і реальна відправка FCM на цей токен (Firebase console → Send test message, або BE) · When повідомлення приходить у foreground, потім при закритій вкладці · Then у foreground `onMessage` показує `Notification` з `title` (main.component.ts:455-471), у background SW показує системне сповіщення; без відправки — 🟤 SKIPPED (precondition)

### Requirement: Updated SDKs still boot
After the semver updates every runtime SDK the shell starts SHALL still initialise: socket.io connects, GrowthBook features load, Intercom boots, and Uploadcare's uploader renders where a page uses it.
#### Scenario: Leads feed smoke passes on the updated set
- Given wholesaler логіниться · When lead-feed smoke виконується · Then він проходить без змін (картка і Buy видимі)
#### Scenario: Socket, GrowthBook and Intercom on the shell
- Given `ilya-wholesaler@` на `/leads` · When мережа і консоль читаються після settle · Then handshake `/api/socket.io/?EIO=4` відповів 101/200 (web-socket.service.ts:17-18), запит фіч GrowthBook 200 і флаг читається (growthbook.service.ts:211-218), Intercom-віджет завантажився, консоль без помилок
#### Scenario: Uploadcare uploader renders
- Given `ilya-wholesaler@` на `/issue-create` на кроці файлів · When компонент завантаження відкривається · Then `uc-file-uploader` (issue-create-upload-files.component) рендериться і приймає файл без помилок у консолі

## MODIFIED Requirements
### Requirement: Unreachable code is absent from the source tree
The FE source SHALL contain no file that nothing reachable from `main.ts` imports, among the paths the ticket lists as dead, and SHALL keep every live twin of a deleted duplicate.
_Was: `CallRIntegrationComponent` kept its single commented hit in `main.component.ts`, deferred to the firebase round._

#### Scenario: Every removed path has no live reference
- Given the 20 dead folders, the 2 empty files and the 11 dead services/interfaces/classes are deleted · When `src` (specs excluded) is searched for each one's folder name, class name and selector (folder path for the three duplicate pairs) · Then every search returns 0 lines

#### Scenario: Live duplicates keep their imports
- Given the copies `pages/auth/components/signup-step-line/`, `pages/auth/signup/signup-steps/signup-phone/` and `shared/components/upsells-offer/lead-checkout-upsell-lead-item/` are gone · When the twins are searched · Then `signup.component.ts` imports `signup/components/signup-step-line`, `signup-flow-test-a/b/c` import `../../signup-phone/signup-phone.component`, and `upsells-offer.component.ts` + `auth-signup-sidebar.component.html` still use `shared/components/lead-checkout-upsell-lead-item`, whose folders exist

#### Scenario: Projection slot survives the directive
- Given `leads-filters-export.directive.ts` is deleted · When `leads-filters.component.html` is read · Then `<ng-content select="[leads-filters-export]" />` is still present at its line

#### Scenario: Kept event sections still imported
- Given the 13 listed `section-*` folders are deleted · When `event-balance-packages.component.ts` is read · Then it still imports exactly the 9 sections 127, 130–136, 138 and each folder exists

#### Scenario: Comment-only mentions are gone
- Given the five comment blocks are removed · When `src/app` (specs excluded) is searched for `app-provider-payout-breakdown`, `app-auth-fb`, `app-issue-create-refund-banner-ai`, `ExitIntentDialogComponent`, `settings-about.module` · Then 0 hits, and `CallRIntegrationComponent` / `registerCRMPopUp` have 0 hits too — the firebase round removed the deferred comment block from `main.component.ts`

### Requirement: Dead scaffold is decided, not left behind
The source SHALL reference neither `subscription-cards` nor `micro-survey-widget` outside their own folders and outside test fixtures, and the ticket SHALL carry each block's decision with its author/task in the form the ticket's rule demands (Keep → the ticket that wires it up and a deadline before ISTL-7713; Wire up → the feature ticket; Delete → where), the `subscription-cards` code staying untouched on this branch; an unanswered question SHALL leave the criterion open with a record of whom it was asked and when.
_Was: the subscription-cards line recorded only «dev-only, deletion elsewhere» without the author's answer._
#### Scenario: Neither block is referenced
- Given micro-survey-widget is deleted with its `FOCUS_REVEAL` entry (and subscription-cards does not exist on this branch) · When `grep -rln --exclude='*.spec.ts' "subscription-cards\|micro-survey-widget" src/app` runs · Then it lists 0 files; the single match without the exclude — the DOM-test string fixture `src/app/core/services/hide-on-scroll.service.spec.ts:446` — is named in FE-IMPACT § AC2 as a literal, not a component reference
#### Scenario: Decision per block recorded in the ticket
- Given Dmytro Ovcharenko (автор dev-only комітів 83e5c985f / 8adefd445, PRDT-49) відповів · When FE-IMPACT § AC2 читається · Then він називає micro-survey-widget → ISTL-7537 з вердиктом «видалено в r1», а subscription-cards → коміти, автора і його відповідь за правилом ticket.md:125: Keep → номер тікета, що ПІДКЛЮЧИТЬ блок (не PRDT-49, з якого він походить), і дедлайн до ISTL-7713; Wire up → номер окремої feature-задачі; Delete → де саме відбувається видалення (його PR на dev, не цей); код на цій гілці не чіпався
#### Scenario: No answer yet keeps the criterion open
- Given Dmytro не відповів до `/dev-push` · When FE-IMPACT § AC2 читається · Then для subscription-cards записано «питання поставлено Dmytro Ovcharenko <ISO>, канал (коментар у тікеті / Slack)», AC2 позначено відкритим, ніякого вигаданого вердикту; код на цій гілці не чіпався

### Requirement: Toolchain stays green after the cleanup
After the cleanup and after EVERY package commit of the round `npm ci`, `npm run build:prod`, `npm run lint` and the unit suite SHALL all exit 0 on the current tooling majors (eslint 10 with `@eslint/js` resolvable from `eslint.config.js`; vitest 5 when `@angular/build`'s peer range admits it), `postinstall` SHALL apply the timepicker patch on every clean install, and the patched timepicker SHALL still paint above a CDK 22.2 dialog.
_Was: scoped to the round-1 deletion tree on eslint 9 / vitest 4, one run on the final tree._
#### Scenario: Install, build, lint, suite exit 0
- Given the round's tree · When `npm ci`, `npm run build:prod`, `fe-check.sh ISTL-7711 lint suite` run · Then `npm ci` installs every dependency and `postinstall` applied `patches/ngx-material-timepicker+13.1.1.patch` (an rc=1 from `prepare: husky` — EACCES on the read-only `.husky/_/h`, r1 verify.md:33 — is recorded separately and is not a failure); `build:prod`, `lint`, `suite` each exit 0; the build prints no NG8113 for a touched file
#### Scenario: Each package commit stays green
- Given коміти 1, 2 (+2a), 3, 4, 5, 6, 7 раунду · When після кожного з них виконано `npm ci` → `npm run build:prod` → `fe-check.sh ISTL-7711 lint suite` · Then `audit/green-per-commit.md` містить рядок на коміт з rc кожної команди (prepare rc окремою колонкою), усі build/lint/suite = 0, і таблиця перенесена у FE-IMPACT поруч з audit after-stepN
#### Scenario: Patch applies on a clean install
- Given фінальний `package-lock.json` раунду · When `npm ci` у worktree · Then у виводі `postinstall` рядок `patch-package` з `ngx-material-timepicker+13.1.1.patch` і без `ERROR Failed to apply patch`; залежності встановлені; rc=1 лише від `prepare: husky` (EACCES `.husky/_/h`) записується окремо і не рахується збоєм
#### Scenario: Timepicker opens above its dialog after the CDK bump
- Given дерево з @angular/cdk 22.2 (після кроку 4) і `ilya-wholesaler@` відкрив lead-edit appointment modal (`lead-edit-appointment-modal.component.html`; альтернатива — `deal-deadline-dialog` у property-single) · When клік по полю часу, вибір часу, закриття діалогу · Then пікер видимий ПОВЕРХ діалогу (змонтований у `[popover]`-хості діалогу — patch:18-22), вибраний час записався в поле, після закриття діалогу в DOM немає `ngx-material-timepicker-container` (patch:64-68), консоль чиста
#### Scenario: Lint on eslint 10 reports nothing new
- Given eslint 10 у lock, `npm ls @eslint/js` показує встановлену версію (транзитивно або явно в devDependencies — крок 6), `eslint.config.js` без змін окрім, за потреби, рядка імпорту `@eslint/js` · When `npx eslint --print-config src/main.ts`, потім `npm run lint` · Then `print-config` завантажується без `MODULE_NOT_FOUND`, `lint` exit 0 і кількість warning-ів дорівнює `audit/lint-before.txt`
#### Scenario: Suite on vitest 5 keeps every spec file
- Given vitest 5 і `@vitest/coverage-v8` 5 у lock (peer `@angular/build` дозволив) · When `fe-check.sh ISTL-7711 suite` і `npm run test:coverage` · Then та сама кількість spec-файлів, що на дереві до кроку, усі зелені, coverage-репорт `text-summary` друкується; peer не дозволив → 🟤 SKIPPED (gate) і запис «deferred» у FE-IMPACT

### Requirement: Bundle does not grow from the cleanup
The production bundle SHALL be no larger after the cleanup, chunk by chunk, and after firebase 12 the chunk carrying `firebase/messaging` SHALL be no larger than its round-1 size, named with both sizes.
_Was: the firebase/messaging chunk was only named with its size (719 002 B raw / 187 277 B gzip, `chunk-CH1rnZrd2.js` on d559053de)._
#### Scenario: Chunks byte-stable
- Given `perf.sh ISTL-7711 before` on the untouched tree and `after` on the round's tree · When `compare` runs · Then every byte of growth (initial and lazy, all `.js` chunks) is attributed in `perf/attribution.md` — per package and the `(app)` bucket, with numbers in compare.md's units (KiB), both stats.json kept in `perf/` — the unattributed remainder is ≤ 1 KiB, and `perf/attribution.md` records the chunk that lists `node_modules/firebase/messaging` with its size (`compare.md` stays generated by `perf.sh`; review gate 2026-10-20: the growth from the ticket's own updates is accepted and named in FE-IMPACT § AC9)
#### Scenario: Messaging chunk holds or shrinks after firebase 12
- Given `npm run build:stats` на фінальному дереві · When у `dist/stl/browser/stats.json` знайдено чанк з input `node_modules/firebase/messaging` · Then обидва розміри (до/після, на одній базі) записані в `perf/attribution.md` (не в згенерованому `compare.md` — review gate r3), а ріст чанка розкладено по пакетах і `(app)` у `perf/attribution.md` з числами, що сходяться з stats.json (review gate 2026-10-20: ріст прийнято, якщо він атрибутований)

### Requirement: Neighbouring pages keep rendering
After the round's package changes (Angular 22.2 migrations, zone.js, semver updates, firebase 12) the pages the ticket lists SHALL still render and complete their key step: signup (step-line and phone step), issue-create refund flow, admin provider, event-balance-packages, subscription2, premium2 and lead-checkout order-complete upsells.
_Was: proven on the round-1 deletion tree only (pure file removal, no package moved)._
#### Scenario: Signup still reaches the phone step
- Given гість на `/signup` на фінальному дереві · When registration flow виконується · Then step-line показує кроки, крок телефону приймає номер і флоу проходить, як і до раунду
#### Scenario: Listed pages render on the final tree
- Given `ilya-wholesaler@` / admin на локальному serve фінального дерева · When по черзі відкриваються issue-create (refund flow), admin providers/provider, event-balance-packages, subscription2, premium2, lead-checkout order-complete (upsells) · Then кожна сторінка рендериться без помилок у консолі, її ключовий крок (вибір refund, форма провайдера, список пакетів, картки тарифів, upsell-блок) видимий; 🟤 SKIPPED лише для сторінки, яку локальний dev-акаунт не може відкрити (з причиною)
#### Scenario: Signup step-line and phone step
- Given a new user on `/signup` · When the email signup flow runs through the step line and the phone step · Then it reaches `/book-demo` and, after declining, `/leads` with the registered name in the header

#### Scenario: Issue-create refund flow with its upsell offer
- Given `ilya-wholesaler@` on `/issue-create` · When the refund flow is walked to its result · Then the flow renders without the AI-banner slot and the result shows `app-upsells-offer` with the live `app-lead-checkout-upsell-lead-item`, no console error

#### Scenario: Admin provider page
- Given `ilya-admin@` on `/providers` → a provider · When the page settles · Then it renders with no console error and no payout-breakdown remnant

#### Scenario: subscription2 and premium2
- Given `ilya-wholesaler@` · When `/subscription2` and `/premium2` open · Then both render with no console error

#### Scenario: event-balance-packages is unreachable
- Given `main.routes.ts` · When `event-balance-packages` is searched · Then its only hit is inside the commented `/* … */` block at 741–747, so the page cannot be smoked and the row is recorded 🟤 SKIPPED (unrouted page)

#### Scenario: Leads feed with its filters
- Given a logged-in user on `/leads` · When the lead-feed smoke runs · Then it passes unchanged

Also touches: `bundle-budgets` — AC9 reuses `npm run build:stats` / `perf.sh`; none of its requirements changes. `deal-predictor-dialog` — `main.component.ts` is edited only to remove the commented `registerCRMPopUp()` block (:695-7xx); the dialog's disabled trigger is untouched. `header-saved-lists` and `partnership-manager-banner` — the `/bookmarks-leads` route they list stays as is this round (user 2026-10-20); nothing changes. `search-filters` — cites `package.json` for driver.js (spec.md:1821); driver.js stays absent.

## Spec map
### e2e to check
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts` — `UI-LEADFEED-FLOW-01`, `pages/lead-feed/leads-feed.page.ts:18-22` reaches the shell where socket.io, GrowthBook, Intercom and firebase start — must not break (AC11 ★).
- `tests/ISTL/UI/Log in - Log out.spec.ts` — `UI-LOGIN-FLOW-01`, the login lands on `MainComponent` whose `ngOnInit` runs `requestPermission()`/`listenPushes()` (main.component.ts:575-576) — must not break.
- `tests/ISTL/UI/Registration/registration.spec.ts` — `UI-REGISTRATION-FLOW-01`, signup is in AC11's smoke list (step-line + phone step) and ends on the shell — must not break (AC11 row below).

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Dead scaffold is decided · Neither block is referenced | AC2 | ★ check | `grep -rln --exclude='*.spec.ts' "subscription-cards\|micro-survey-widget" src/app` | 0 files; the only unexcluded hit `hide-on-scroll.service.spec.ts:446` named in FE-IMPACT § AC2 as a string fixture — not e2e: a grep | `src/app/**` |
| Dead scaffold is decided · Decision per block recorded in the ticket | AC2 · user — the author's answer (Open question 2) | check | `work/ISTL-7711/ISTL-7711-FE-IMPACT.md` § AC2 | names 83e5c985f / 8adefd445, Dmytro, his verdict in the ticket's form: Keep → wiring ticket number + deadline before ISTL-7713 · Wire up → feature ticket · Delete → where; code untouched | `src/app/**` |
| Dead scaffold is decided · No answer yet keeps the criterion open | AC2 · own — an unanswered question must not become a fabricated verdict | check | `work/ISTL-7711/ISTL-7711-FE-IMPACT.md` § AC2 | «asked Dmytro Ovcharenko <ISO>, channel», AC2 marked open, no verdict invented | `src/app/**` |
| Unused packages are gone · package.json lists none of the three | AC4 | ★ check | `grep -cE '"(zod\|crypto-js\|memoize-one)"' package.json` | 0 — not e2e: a file | `package.json` |
| Unused packages are gone · Bundle has no trace before and after | AC4* — the ticket's gotcha 18: judge by the bundle, not by src | check | `work/ISTL-7711/audit/dist-before.txt` + `npm run build:prod` then `grep -lE 'ZodError\|ZodType\|CryptoJS\|crypto-js\|memoize-one\|memoizeOne' dist/stl/browser/*.js` | 0 files before and after | `package.json`, `src/app/**` |
| Unreachable code is absent · Comment-only mentions are gone | AC1 · own — r2 removed the comment the r1 spec deferred to the firebase round (review gate 2026-10-20) | check | `grep -rn -E 'app-provider-payout-breakdown|app-auth-fb|app-issue-create-refund-banner-ai|ExitIntentDialogComponent|settings-about.module|CallRIntegrationComponent|registerCRMPopUp' src/app --exclude='*.spec.ts'` | 0 lines | `src/app/core/components/main/main.component.ts` |
| Audit counts are recorded · Before and after each step recorded | AC5 | ★ check | `work/ISTL-7711/audit/*.json` + `npm audit --json` on the final tree | five count sets by severity, the last equals the live run — not e2e: npm output | `package-lock.json` |
| Audit counts are recorded · Semver step lowers high and critical | AC5* — «sub-task 58»; review gate 2026-10-20: поріг на фінальному дереві | check | `work/ISTL-7711/audit/after-step7.json` | high < 11, critical < 3 | `package-lock.json` |
| Audit counts are recorded · prettier-eslint leaves the audit | AC5* — «sub-task 59» read as step 6 | check | `npm audit --json` after step 6 | no advisory names `prettier-eslint` | `package-lock.json` |
| Audit counts are recorded · grpc-js and protobufjs leave the audit | AC5* — «sub-task 44» read as step 7 · user — plan gate: без overrides, лише записати | check | `npm audit --json` after step 7; `npm ls @grpc/grpc-js protobufjs` | both absent, or the carrier named | `package-lock.json` |
| Audit counts are recorded · Out-of-scope packages keep their versions | AC5 · own — `npm audit fix` must not touch what the ticket leaves to ISTL-7702 / ISTL-7716 / gotcha 17 | check | `diff work/ISTL-7711/audit/pinned-before.txt work/ISTL-7711/audit/pinned-after-step5.txt` and `…pinned-after-step7.txt` (`npm ls ckeditor5 @ckeditor/ckeditor5-angular @syncfusion/ej2-angular-kanban @survicate/survicate-web-package ngx-material-timepicker rxjs swiper --depth=0`) | empty diff; a moved version is reverted and the advisory it closed named in FE-IMPACT | `package-lock.json`, `package.json` |
| Toolchain stays green · Patch applies on a clean install | AC6 | ★ check | `npm ci` in the worktree on the final lock | deps installed, `postinstall` line `patch-package` + `ngx-material-timepicker+13.1.1.patch` applied, no `Failed to apply patch`; rc=1 only from `prepare: husky` (EACCES `.husky/_/h`, r1 verify.md:33) recorded separately, not a failure — not e2e: an install | `package-lock.json`, `patches/**` |
| Toolchain stays green · Timepicker opens above its dialog after the CDK bump | AC6 · own — the patch's purpose (top-layer dialogs in CDK 22, patch:18-22), not just its application | verify·manual | http://localhost:<port>/leads as `ilya-wholesaler@` → lead edit → appointment modal (`lead-edit-appointment-modal.component.html`); fallback `deal-deadline-dialog` | picker visible above the dialog, chosen time in the field, no `ngx-material-timepicker-container` left after the dialog closes, console clean | `patches/**`, `package.json`, `src/app/pages/leads/lead-edit/lead-edit-appointment-modal/**`, `src/app/modules/properties/pages/property-single/property-single-countdown/deal-deadline-dialog/**` |
| Pre-commit lints staged files · Staged ts and scss get both runners | AC7 | ★ check | stage a `.ts` with a fixable lint defect and a `.scss` with a prettier defect, then `npx lint-staged` (`.husky/pre-commit:1`), then restore | both tasks listed as done, both files rewritten, exit 0 — not e2e: a git hook | `.lintstagedrc.json`, `.husky/**`, `package.json` |
| Pre-commit lints staged files · Unfixable eslint error blocks the commit | AC7* — ticket.md:169 «behaviour with -fix»: the unfixable side | check | stage a `.ts` with an unfixable `error`-level violation, `npx lint-staged`, then restore | exit ≠ 0, eslint error names the file, file on disk unchanged | `.lintstagedrc.json`, `.husky/**`, `package.json` |
| Pre-commit lints staged files · Partially staged file keeps its unstaged hunk | AC7* — lint-staged 17's stash/restore of unstaged hunks | check | one `.ts` with a staged fixable hunk + a separate unstaged hunk, `npx lint-staged`, `git diff`, then restore | exit 0, staged hunk fixed, `git diff` still shows the identical unstaged hunk | `.lintstagedrc.json`, `.husky/**`, `package.json` |
| Pre-commit lints staged files · Only scss staged runs prettier alone | AC7* — the `*.{html,scss}` glob on its own | check | stage only a `.scss` with a prettier defect, `npx lint-staged`, then restore | only `prettier --write` listed, file rewritten, exit 0 | `.lintstagedrc.json`, `.husky/**`, `package.json` |
| Push messaging survives the firebase major · Service worker registered after permission is granted | AC8 | ★ verify·e2e | `new UI-LEADFEED-FLOW-06` · `pages/lead-feed/leads-feed.page.ts` + `pages/login/*` | `context.grantPermissions(['notifications'])`, `page.route('**/api/push_tokens')` → 201; a registration with script `/firebase-messaging-sw.js`, no `FirebaseError` in console, SW fetched `gstatic.com/firebasejs/12.x` | `src/app/core/components/main/**`, `src/firebase-messaging-sw.js`, `package.json` |
| Push messaging survives the firebase major · Permission prompt on first login | AC8* — the «permission prompt» the ticket names (ticket.md:352) starts from `default`, not from a granted state | verify·manual | headed `playwright-cli -s=ISTL-7711-fresh` (clean profile, permission `default`) as `ilya-wholesaler@` on http://localhost:<port>/leads | the browser shows the Notification prompt after login; Accept → `POST /api/push_tokens` with a non-empty token; Dismiss → no POST, console clean | `src/app/core/components/main/**`, `src/app/core/services/push.service.ts` |
| Push messaging survives the firebase major · Webview playerID posted without an FCM token request | AC8* — the native-app path the ticket calls «the webview scenario» | verify·e2e | `new UI-LEADFEED-FLOW-07` · same Page Objects | `localStorage` `playerID`/`AppType` set before login; POST body `{token: playerID, platform: 'android', device_id}`; no `fcmregistrations.googleapis.com` request (app/messaging init from `listenPushes()` :576 is expected) | `src/app/core/components/main/**` |
| Push messaging survives the firebase major · Token posted to the backend | AC8 | verify·manual | headed `playwright-cli -s=ISTL-7711` as `ilya-wholesaler@` on http://localhost:<port>/leads | network: `POST /api/push_tokens` with a non-empty token; response 201 (new device, pushTokens.js:174) or 200 (same `device_id`, new token, :153-165) or 400 `Token already exists` (:149) — the branch hit is recorded | `src/app/core/components/main/**`, `src/app/core/services/push.service.ts` |
| Push messaging survives the firebase major · Permission not granted leaves no token call | AC8 | verify·manual | the same headed session with the permission `denied` | no `POST /api/push_tokens`, console clean | `src/app/core/components/main/**` |
| Push messaging survives the firebase major · Foreground and background delivery | AC8 · user — review gate r3 2026-10-20: доставку перевіряє QA на testing-1 після деплою | verify·manual | 🟤 SKIPPED (precondition: a real FCM send) locally — QA checks foreground + background delivery on testing-1; FE-IMPACT names it | foreground `Notification` with the title; background system notification from the SW | `src/app/core/components/main/**`, `src/firebase-messaging-sw.js` |
| Bundle does not grow · Chunks byte-stable | AC9 — review gate 2026-10-20: ріст прийнято за умови атрибуції | ★ check | `bash .claude/scripts/perf/perf.sh ISTL-7711 compare` → `work/ISTL-7711/perf/compare.md` + `work/ISTL-7711/perf/attribution.md` | all growth attributed per package + (app), remainder ≤ 1 KiB — not e2e: dist sizes | `*` |
| Bundle does not grow · Messaging chunk holds or shrinks after firebase 12 | AC9* — the chunk the ticket asks to record | check | `npm run build:stats`, then the `dist/stl/browser/stats.json` chunk whose inputs include `node_modules/firebase/messaging` | both sizes and the chunk growth attributed in `attribution.md` (review gates 2026-10-20) | `package.json`, `src/app/core/components/main/**` |
| Toolchain stays green · Install, build, lint, suite exit 0 | AC10 | ★ check | `npm ci` · `npm run build:prod` · `fe-check.sh ISTL-7711 lint suite` (the `gate`) | `npm ci`: deps installed + patch applied (husky `prepare` rc=1 recorded separately — known EACCES, r1 round.md:32); build/lint/suite exit 0, no NG8113 in touched files — not e2e: a build | `*` |
| Toolchain stays green · Each package commit stays green | AC10* — ticket.md:356 «green after every PR» read per commit, so a regression binds to one commit | check | `work/ISTL-7711/audit/green-per-commit.md` (one row per commit 1, 2/2a, 3–7: rc of `npm ci` · `build:prod` · `lint` · `suite`, prepare rc its own column) | every build/lint/suite rc = 0; the table is in FE-IMPACT beside the audit counts | `package.json`, `package-lock.json` |
| Toolchain stays green · Lint on eslint 10 reports nothing new | AC10* — the major the user put in scope; `@eslint/js` resolvable (eslint.config.js:2, not in devDependencies today — lock:10579) | check | `npm ls @eslint/js` · `npx eslint --print-config src/main.ts` · `npm run lint` vs `work/ISTL-7711/audit/lint-before.txt` | `@eslint/js` present (transitive or explicit devDependency, same commit); `print-config` loads without `MODULE_NOT_FOUND`; lint exit 0, equal warning count | `eslint.config.js`, `package.json` |
| Toolchain stays green · Suite on vitest 5 keeps every spec file | AC10 · user — vitest 5 in round 2 (research gate 2026-10-20), conditional on the peer (Open question 5) | check | `fe-check.sh ISTL-7711 suite` + `npm run test:coverage` | same spec-file count, all green, `text-summary` printed; peer refuses → 🟤 SKIPPED (gate) | `angular.json`, `package.json` |
| Updated SDKs still boot · Leads feed smoke passes on the updated set | AC11 | ★ verify·e2e | `UI-LEADFEED-FLOW-01` existing · `pages/lead-feed/leads-feed.page.ts` | passes unchanged | `package.json`, `src/app/core/components/main/**` |
| Neighbouring pages keep rendering · Signup still reaches the phone step | AC11 | verify·e2e | `UI-REGISTRATION-FLOW-01` existing · `tests/ISTL/UI/Registration/registration.spec.ts` + its Page Object | passes unchanged on the final tree (step-line + phone step) | `package.json`, `src/app/pages/signup/**`, `src/app/**` |
| Neighbouring pages keep rendering · Listed pages render on the final tree | AC11 | verify·manual | http://localhost:<port> on the final tree as `ilya-wholesaler@` / admin: issue-create (refund flow), admin providers/provider, event-balance-packages, subscription2, premium2, lead-checkout order-complete (upsells) | each page renders, its key step visible, console clean; a page the dev account cannot open → 🟤 SKIPPED with the reason | `package.json`, `src/app/**` |
| Updated SDKs still boot · Socket, GrowthBook and Intercom on the shell | AC11 | verify·manual | http://localhost:<port>/leads as `ilya-wholesaler@` | `/api/socket.io/?EIO=4` 101/200, GrowthBook features 200 + a flag read, Intercom loaded, console clean | `src/app/core/services/web-socket.service.ts`, `src/app/core/services/growthbook.service.ts`, `src/app/core/components/main/**`, `package.json` |
| Updated SDKs still boot · Uploadcare uploader renders | AC11 | verify·manual | http://localhost:<port>/issue-create as `ilya-wholesaler@`, files step | `uc-file-uploader` renders and accepts a file, console clean | `src/app/pages/issue-create/**`, `package.json` |
> No scenario is routed `unit` — Implement writes no RED specs; every scenario proves out in Review's verify (check / e2e / manual).
