# Capability: Dependency hygiene
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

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

_Provenance:_ ISTL-7711 · check · `grep -c 'sections/section-' src/app/pages/event-balance-packages/event-balance-packages.component.ts` · ISTL-7711 · check · `grep -n 'select="\[leads-filters-export\]"' src/app/shared/components/leads-filters/leads-filters.component.html` · ISTL-7711 · check · `grep -n 'signup/components/signup-step-line' src/app/pages/auth/signup/signup.component.ts` · ISTL-7711 · check · `grep -rn -E '<folder>|<Class>|<selector>' src --exclude='*.spec.ts'` · ISTL-7711 · check · `grep -rn -E 'app-provider-payout-breakdown|app-auth-fb|app-issue-create-refund-banner-ai|ExitIntentDialogComponent|settings-about.module' src/app --exclude='*.spec.ts'` · ISTL-7711 · check · `grep -rn -E 'app-provider-payout-breakdown|app-auth-fb|app-issue-create-refund-banner-ai|ExitIntentDialogComponent|settings-about.module|CallRIntegrationComponent|registerCRMPopUp' src/app --exclude='*.spec.ts'`

### Requirement: Dead scaffold is decided, not left behind
The source SHALL reference neither `subscription-cards` nor `micro-survey-widget` outside their own folders and outside test fixtures, and the ticket SHALL carry each block's decision with its author/task in the form the ticket's rule demands (Keep → the ticket that wires it up and a deadline before ISTL-7713; Wire up → the feature ticket; Delete → where), the `subscription-cards` code staying untouched on this branch; an unanswered question SHALL leave the criterion open with a record of whom it was asked and when.

_Was: the subscription-cards line recorded only «dev-only, deletion elsewhere» without the author's answer._

#### Scenario: Neither block is referenced
- Given micro-survey-widget is deleted with its `FOCUS_REVEAL` entry (and subscription-cards does not exist on this branch) · When `grep -rln --exclude='*.spec.ts' "subscription-cards\|micro-survey-widget" src/app` runs · Then it lists 0 files; the single match without the exclude — the DOM-test string fixture `src/app/core/services/hide-on-scroll.service.spec.ts:446` — is named in FE-IMPACT § AC2 as a literal, not a component reference

#### Scenario: Decision per block recorded in the ticket
- Given Dmytro Ovcharenko (автор dev-only комітів 83e5c985f / 8adefd445, PRDT-49) відповів · When FE-IMPACT § AC2 читається · Then він називає micro-survey-widget → ISTL-7537 з вердиктом «видалено в r1», а subscription-cards → коміти, автора і його відповідь за правилом ticket.md:125: Keep → номер тікета, що ПІДКЛЮЧИТЬ блок (не PRDT-49, з якого він походить), і дедлайн до ISTL-7713; Wire up → номер окремої feature-задачі; Delete → де саме відбувається видалення (його PR на dev, не цей); код на цій гілці не чіпався

#### Scenario: No answer yet keeps the criterion open
- Given Dmytro не відповів до `/dev-push` · When FE-IMPACT § AC2 читається · Then для subscription-cards записано «питання поставлено Dmytro Ovcharenko <ISO>, канал (коментар у тікеті / Slack)», AC2 позначено відкритим, ніякого вигаданого вердикту; код на цій гілці не чіпався

_Provenance:_ ISTL-7711 · check · `grep -rln "subscription-cards|micro-survey-widget" src/app` · ISTL-7711 · check · `work/ISTL-7711/ISTL-7711-FE-IMPACT.md` § AC2 · ISTL-7711 · check · `grep -rln --exclude='*.spec.ts' "subscription-cards|micro-survey-widget" src/app`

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

_Provenance:_ ISTL-7711 · check · `npm ci` · ISTL-7711 · verify · http://localhost:<port>/leads as `ilya-wholesaler@` → lead edit → appointment modal ; fallback `deal-deadline-dialog` · ISTL-7711 · check · `fe-check.sh ISTL-7711 suite` · ISTL-7711 · check · `npm ls @eslint/js`

### Requirement: Bundle does not grow from the cleanup
The production bundle SHALL be no larger after the cleanup, chunk by chunk, and after firebase 12 the chunk carrying `firebase/messaging` SHALL be no larger than its round-1 size, named with both sizes.

_Was: the firebase/messaging chunk was only named with its size (719 002 B raw / 187 277 B gzip, `chunk-CH1rnZrd2.js` on d559053de)._

#### Scenario: Chunks byte-stable
- Given `perf.sh ISTL-7711 before` on the untouched tree and `after` on the round's tree · When `compare` runs · Then every byte of growth (initial and lazy, all `.js` chunks) is attributed in `perf/attribution.md` — per package and the `(app)` bucket, with numbers in compare.md's units (KiB), both stats.json kept in `perf/` — the unattributed remainder is ≤ 1 KiB, and `perf/attribution.md` records the chunk that lists `node_modules/firebase/messaging` with its size (`compare.md` stays generated by `perf.sh`; review gate 2026-10-20: the growth from the ticket's own updates is accepted and named in FE-IMPACT § AC9)

#### Scenario: Messaging chunk holds or shrinks after firebase 12
- Given `npm run build:stats` на фінальному дереві · When у `dist/stl/browser/stats.json` знайдено чанк з input `node_modules/firebase/messaging` · Then обидва розміри (до/після, на одній базі) записані в `perf/attribution.md` (не в згенерованому `compare.md` — review gate r3), а ріст чанка розкладено по пакетах і `(app)` у `perf/attribution.md` з числами, що сходяться з stats.json (review gate 2026-10-20: ріст прийнято, якщо він атрибутований)

_Provenance:_ ISTL-7711 · check · `bash .claude/scripts/perf/perf.sh ISTL-7711 compare` · ISTL-7711 · check · `npm run build:stats`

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

_Provenance:_ ISTL-7711 · `UI-LEADFEED-FLOW-01` · e2e · ISTL-7711 · `UI-REGISTRATION-FLOW-01` · e2e · ISTL-7711 · verify · running app http://localhost:4207/issue-create as `ilya-wholesaler@`, http://localhost:4207/providers → a provider as `ilya-admin@`, http://localhost:4207/autobuy-coupon-club · /premium/:id as `ilya-wholesaler@` · ISTL-7711 · check · `grep -n 'event-balance-packages' src/app/core/components/main/main.routes.ts` · ISTL-7711 · verify · http://localhost:<port> on the final tree as `ilya-wholesaler@` / admin: issue-create , admin providers/provider, event-balance-packages, subscription2, premium2, lead-checkout order-complete

### Requirement: Unused packages are gone
`package.json` SHALL declare neither `zod`, `crypto-js` nor `memoize-one`, and the production bundle SHALL carry no trace of them before or after the removal.

#### Scenario: package.json lists none of the three
- Given крок 3 виконано · When `grep -cE '"(zod|crypto-js|memoize-one)"' package.json` запускається · Then результат 0, `@types/crypto-js` відсутній, lock проходить `npm ci` без `--legacy-peer-deps`

#### Scenario: Bundle has no trace before and after
- Given `audit/dist-before.txt` з незайманого дерева · When `npm run build:prod` на дереві після кроку 3 і grep літералів `ZodError`, `ZodType`, `CryptoJS`, `crypto-js`, `memoize-one`, `memoizeOne` по `dist/stl/browser/*.js` · Then 0 файлів і до, і після — бандл не змінився від видалення

_Provenance:_ ISTL-7711 · check · `grep -cE '"(zod|crypto-js|memoize-one)"' package.json` · ISTL-7711 · check · `npm run build:prod`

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

_Provenance:_ ISTL-7711 · check · `diff work/ISTL-7711/audit/pinned-before.txt work/ISTL-7711/audit/pinned-after-step5.txt` · ISTL-7711 · check · `npm audit --json` · ISTL-7711 · check · `work/ISTL-7711/audit/after-step7.json`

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

_Provenance:_ ISTL-7711 · check · `npx lint-staged`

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

_Provenance:_ ISTL-7711 · `UI-LEADFEED-FLOW-06` · e2e · ISTL-7711 · `UI-LEADFEED-FLOW-07` · e2e · ISTL-7711 · verify · headed `playwright-cli -s=ISTL-7711-fresh` as `ilya-wholesaler@` on http://localhost:<port>/leads, headed `playwright-cli -s=ISTL-7711` as `ilya-wholesaler@` on http://localhost:<port>/leads, the same headed session with the permission `denied`, 🟤 SKIPPED (precondition: a real FCM send) locally — QA checks foreground + background delivery on testing-1; FE-IMPACT names it

### Requirement: Updated SDKs still boot
After the semver updates every runtime SDK the shell starts SHALL still initialise: socket.io connects, GrowthBook features load, Intercom boots, and Uploadcare's uploader renders where a page uses it.

#### Scenario: Leads feed smoke passes on the updated set
- Given wholesaler логіниться · When lead-feed smoke виконується · Then він проходить без змін (картка і Buy видимі)

#### Scenario: Socket, GrowthBook and Intercom on the shell
- Given `ilya-wholesaler@` на `/leads` · When мережа і консоль читаються після settle · Then handshake `/api/socket.io/?EIO=4` відповів 101/200 (web-socket.service.ts:17-18), запит фіч GrowthBook 200 і флаг читається (growthbook.service.ts:211-218), Intercom-віджет завантажився, консоль без помилок

#### Scenario: Uploadcare uploader renders
- Given `ilya-wholesaler@` на `/issue-create` на кроці файлів · When компонент завантаження відкривається · Then `uc-file-uploader` (issue-create-upload-files.component) рендериться і приймає файл без помилок у консолі

_Provenance:_ ISTL-7711 · `UI-LEADFEED-FLOW-01` · e2e · ISTL-7711 · verify · http://localhost:<port>/leads as `ilya-wholesaler@`, http://localhost:<port>/issue-create as `ilya-wholesaler@`, files step

### Requirement: Dead route bookmarks-leads is gone
The authenticated shell's route table SHALL declare no `bookmarks-leads` path, so the old URL falls through to the application's wildcard 404 page, while `saved-leads` and `saved-properties` keep rendering the same bookmarks page behind `nonAdminGuard`.

#### Scenario: Route table has no bookmarks-leads entry
- Given `MAIN_ROUTES` з `main.routes.ts` · When серед `MAIN_ROUTES[0].children` шукається `path === 'bookmarks-leads'` · Then запису немає (`undefined`), а `saved-leads` і `saved-properties` присутні, кожен з `canActivate`, що містить `nonAdminGuard`

#### Scenario: Old URL lands on the 404 page
- Given `ilya-wholesaler@` залогінений · When він відкриває `/bookmarks-leads` напряму · Then після відповіді `GET /affiliations/code/bookmarks-leads` (без збігу) рендериться сторінка 404 wildcard-маршруту `**` (app-routing.module.ts:251): заголовок «404», «Sorry, page not found», кнопка «Back to home»; URL лишається `/bookmarks-leads`, консоль без помилок

#### Scenario: Guest on the old URL sees the 404 page too
- Given незалогінений відвідувач · When він відкриває `/bookmarks-leads` · Then рендериться та сама сторінка 404 без редиректу на `/auth/signup` (guard батьківського `''` не виконується для незбіглої гілки), URL лишається `/bookmarks-leads`

#### Scenario: Bundle carries no route string and keeps the shared page chunk
- Given `npm run build:prod` на дереві раунду · When `dist/stl/browser/*.js` шукається на `bookmarks-leads`, потім на `bookmarks__title` · Then перший пошук дає 0 файлів, другий — рівно 1 (чанк `UsersBookmarksComponent`, спільний для `saved-*`, лишається — записаний відступ від «no chunk for the former page», FE-IMPACT § AC3)

#### Scenario: Source has no live reference
- Given маршрут видалено · When `src` (spec-файли виключено) шукається на `bookmarks-leads` · Then 0 рядків; `nonAdminGuard` і `UsersBookmarksComponent` і далі вживаються маршрутами `saved-*`

_Provenance:_ ISTL-7711 · `main.routes.spec.ts` · unit · ISTL-7711 · `UI-LEAD-PAGE-01` · e2e · ISTL-7711 · `UI-LEAD-PAGE-02` · e2e · ISTL-7711 · check · `grep -rn 'bookmarks-leads' src --exclude='*.spec.ts'` · ISTL-7711 · check · `npm run build:prod`
