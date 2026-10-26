## Plan: ISTL-7711 · раунд 2 — кроки 3–7 (bookmarks-leads, npm-пакети, semver, тулінг-мажори, firebase 12)

### Scope
- Files to modify (worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7711`, гілка `feature/ISTL-7711-dead-code-dependencies-unreachable-files`, поверх r1 — один PR → dev, окремі коміти, user 2026-10-20):
  - `package.json` + `package-lock.json` — крок 4 (−zod, −crypto-js, −memoize-one: рядки 103, 72, 86) · крок 5 (semver non-Angular; @angular/* 22.2 через `ng update` — Open question 3; `npm audit fix` без `--force`, з контролем версій out-of-scope пакетів) · крок 6 (lint-staged 15→17 :136; prettier-eslint 16→17 :139 — Open question 4; eslint 9→10 :131 — плюс `@eslint/js` явно в devDependencies, якщо eslint 10 не приносить його транзитивно: `eslint.config.js:2` робить `require('@eslint/js')`, а в `package.json:128-144` його немає, сьогодні він приходить лише як залежність eslint 9 (`package-lock.json:10579`); vitest/@vitest/coverage-v8 4→5 :145/:127 — Open question 5) · крок 7 (firebase 11→12 :79)
  - `src/firebase-messaging-sw.js:1-2` — CDN compat 9.1.3 → compat-білд встановленої 12.x (правило тікета ticket.md:179: compat-імпорти → modular або CDN v12)
  - `src/app/core/components/main/main.component.ts:695-7xx` — закоментований `registerCRMPopUp()` з `CallRIntegrationComponent` (:701), який living spec dependency-hygiene:23 відклав «до firebase-раунду»; імпорти :42-43 лишаються modular, міняються лише якщо v12 змінив сигнатури (tsc — сторож)
  - умовно: `.lintstagedrc.json` (лише якщо lint-staged 17 не читає JSON-конфіг — очікую, що читає) · `eslint.config.js` (вже flat config — змін не очікую, крім випадку, коли eslint 10 змінив шлях до `@eslint/js` — тоді один рядок імпорту) · `angular.json:617-644` (vitest-runner options — змін не очікую)
  - артефакти (не код): `work/ISTL-7711/audit/{before,after-step4,after-step5,after-step6,after-step7}.json` + `dist-before.txt` + `lint-before.txt` + `pinned-{before,after-step5,after-step7}.txt` (`npm ls --depth=0` out-of-scope пакетів) + `green-per-commit.md` (коміт → rc `npm ci`/`build:prod`/`lint`/`suite`) — числа йдуть у FE-IMPACT (user 2026-10-20)
- Files to read for context: `main.component.ts:403-471` (requestPermission / listenPushes / ensureFirebaseApp / showCustomNotif; `listenPushes()` викликається безумовно з :576 і ініціалізує app + messaging і у webview — :438-444), `:567-580` (виклики в ngOnInit), `src/app/core/services/push.service.ts:65-71` (`POST /push_tokens {token, platform: null, device_id}`), `ispeedtolead-be/controllers/pushTokens.js:139-179` (:144 platform → 'web'; :149 400 `Token already exists`; :153-165 той самий `user + device_id` → оновлення токена і 200; :174 201), `src/environments/firebase.ts` (vapidKey), `angular.json:45` (SW як asset), `.husky/pre-commit:1` (`npx lint-staged`), `.lintstagedrc.json`, `patches/ngx-material-timepicker+13.1.1.patch` (:18-22 монтування пікера в `[popover]`-хост діалогу CDK 22, :64-68 `ngOnDestroy → close()`), споживачі таймпікера в діалогах: `src/app/pages/leads/lead-edit/lead-edit-appointment-modal/lead-edit-appointment-modal.component.html`, `src/app/modules/properties/pages/property-single/property-single-countdown/deal-deadline-dialog/deal-deadline-dialog.component.html`; `eslint.config.js:2`; peer-и в `node_modules/{angular-eslint,typescript-eslint,eslint-plugin-prettier,eslint-config-prettier,@angular/build,prettier-eslint}/package.json`, `package-lock.json:794,909` (zod транзитивно через @angular/cli та @angular/forms), `:4197` (@grpc/grpc-js ~1.9.0 через @firebase/firestore), `:10579` (`@eslint/js` 9.39.4 як залежність eslint 9), `.claude/history/ISTL-7711/r1/perf/compare.md:17` (базлайн чанка з firebase/messaging), r1 `verify.md:33` і `round.md:32` (`npm ci` rc=1 на `prepare: husky` — EACCES copyfile → read-only `.husky/_/h`; прийнято як середовище на r1-гейті).
- Acceptance criteria:
  - AC1 «Видалені шляхи: 0 живих збігів у src» → already true: раунд 1 (PR #937), living spec dependency-hygiene «Unreachable code is absent from the source tree» (spec.md:7-25)
  - AC2 «subscription-cards і micro-survey-widget: рішення записано» → this round: micro-survey-widget видалено в r1 (spec.md:27-36); для subscription-cards код не чіпаємо (user), лишається записати відповідь автора (Dmytro, dev-only коміти 83e5c985f / 8adefd445, PRDT-49 — r1 plan § Brief) у FE-IMPACT § AC2 за правилом тікета ticket.md:125 (Keep → номер тікета, що підключить блок, і дедлайн до ISTL-7713; Wire up → номер feature-задачі) — Open question 2; без відповіді AC2 лишається відкритим із записом «кому й коли поставлено»
  - AC3 «/bookmarks-leads: підтвердження продукту, 404 після видалення» → later: маршрут `main.routes.ts:635-641` не чіпаємо (user 2026-10-20); питання продукту + Amplitude за 90 днів — Open question 1; «мертвий» → ще один раунд на цій гілці (r1 plan крок 8), «живий» → крок закривається коментарем без FE-змін
  - AC4 «zod, crypto-js, memoize-one зникли з package.json і dist» → this round: крок 3 (`npm uninstall`), dist-grep до/після
  - AC5 «npm audit до/після для кожного package.json-коміту» → this round: Foundation крок 1 + після кожного з кроків 4–7 → FE-IMPACT; пороги за змістом підзадач (58 → semver, 59 → prettier-eslint, 44 → firebase — Decision 5); версії out-of-scope пакетів під контролем до/після `audit fix`
  - AC6 «Патч ngx-material-timepicker застосовується при npm ci» → this round: `npm ci` на фінальному lock, рядок `patch-package` у виводі `postinstall` (package.json:34); плюс ручна перевірка, що пікер у діалозі після CDK 22.2 і далі малюється поверх діалогу (це і є мета патча)
  - AC7 «Pre-commit запускає eslint і prettier» → this round: крок 6 (lint-staged 17) + прогін тіла хука `npx lint-staged` на staged `.ts` + `.scss` — позитивний, негативний (невиправна помилка блокує), частково staged файл, коміт лише з `.scss`; справжній хук спрацює на комітах у `/dev-push`
  - AC8 «Push-сповіщення працюють після firebase 12» → this round: крок 7; локально доказово: запит дозволу з чистого профілю (default → Accept / Dismiss), реєстрація SW, POST токена (201 / 200 / 400 за гілкою BE), webview-шлях (`playerID`, main.component.ts:405-413); доставка повідомлення потребує реальної відправки FCM — Open question 6; testing-1 після деплою — QA
  - AC9 «Чанки не більші; чанк з firebase/messaging записано» → this round: `perf.sh` before/after + `build:stats`; базлайн r1: `chunk-CH1rnZrd2.js` raw 719 002 B / gzip 187 277 B (дерево d559053de)
  - AC10 «npm ci, build:prod, lint, test зелені» → this round: ★ check на фінальному дереві (lint на eslint 10, suite на vitest 5 — якщо peer дозволить) + той самий прогін після кожного пакетного коміту (таблиця коміт → rc у FE-IMPACT)
  - AC11 «Smoke сторінок і SDK після оновлень» → this round: lead-feed smoke (`UI-LEADFEED-FLOW-01`) + signup (`UI-REGISTRATION-FLOW-01`) + ручний smoke сторінок зі списку тікета (issue-create refund, admin provider, event-balance-packages, subscription2, premium2, order-complete upsells) на фінальному дереві — доказ r1 «Neighbouring pages keep rendering» до цього дерева не застосовний (ng update 22.2, zone.js, semver) + SDK-boot на локальному serve (socket.io-client, GrowthBook, Intercom, Uploadcare); driver.js — не залежність від ISTL-7700 (search-filters spec.md:1821-1829); Amplitude не бампимо (Decision 3); testing-1 після деплою — QA
- Out of scope: маршрут `/bookmarks-leads` і `UsersBookmarksComponent` (user; також живий для `saved-leads`/`saved-properties` — main.routes.ts:647, :655) · код `subscription-cards` (user; його немає в цьому дереві) · `auto-match-signup`, `lead-save-old`, `guarantee-details`, `*-old` (ISTL-7712) · `ckeditor5`, `@ckeditor/ckeditor5-angular`, `@syncfusion/*`, `@survicate` 28, `rxjs`, `swiper` і `@fortawesome/*` (ISTL-7702), `ngx-material-timepicker` major (ISTL-7716), TypeScript 7, `@amplitude/*` bump · фікстура `<app-micro-survey-widget>` у `hide-on-scroll.service.spec.ts:446` (рядковий літерал DOM-тесту, не посилання на компонент — лишається, названа у FE-IMPACT § AC2) · BE-бік FCM (firebase-admin) · preloading (ISTL-7710) · `styles.scss` (ISTL-7717) · `hammerjs` (ISTL-7702 на dev).

### Steps
#### Foundation
1. Зафіксувати «до» на незайманому дереві — `work/ISTL-7711/audit/before.json`, `audit/dist-before.txt`, `audit/lint-before.txt`, `audit/pinned-before.txt` — `npm audit --json` (підрахунок critical/high/moderate/low); `npm run build:prod`, потім `grep -lE 'ZodError\|ZodType\|CryptoJS\|crypto-js\|memoize-one\|memoizeOne' dist/stl/browser/*.js` (очікую 0 файлів; саме літерали, бо голий `zod` сьогодні збігається з base64 у SVG-ассетах `src/assets/img/*.svg`); `npm run lint` — кількість warning-ів як еталон для AC10*; `npm ls ckeditor5 @ckeditor/ckeditor5-angular @syncfusion/ej2-angular-kanban @survicate/survicate-web-package ngx-material-timepicker rxjs swiper --depth=0` → `pinned-before.txt` (еталон для сценарію «Out-of-scope packages keep their versions»). `perf.sh ISTL-7711 before` — крок 1 `/dev-implement`, не тут. **Протокол після кожного пакетного коміту (коміти 1, 2/2a, 3–7):** `npm ci` → `npm run build:prod` → `fe-check.sh ISTL-7711 lint suite`, rc кожного записується рядком у `audit/green-per-commit.md` поруч з `audit/after-stepN.json` (сценарій «Each package commit stays green»); `npm ci` тут судиться за двома ознаками — залежності встановлені і рядок `patch-package` у виводі `postinstall`; відомий rc=1 на `prepare: husky` (EACCES copyfile → read-only `.husky/_/h`, r1 verify.md:33, прийнято на r1-гейті round.md:32) записується окремою колонкою «prepare rc» і НЕ розбирається як peer-конфлікт.
#### AC2 — subscription-cards і micro-survey-widget: рішення записано
2. Коду не чіпати — лише перепрогнати `grep -rln --exclude='*.spec.ts' "subscription-cards\|micro-survey-widget" src/app` на цьому дереві (0 файлів; єдиний збіг без `--exclude` — фікстура `hide-on-scroll.service.spec.ts:446`, рядковий літерал, названий у FE-IMPACT § AC2) і підготувати текст для FE-IMPACT § AC2 з відповіддю Dmytro за правилом ticket.md:125 (Keep → номер тікета, що підключить блок, і дедлайн до ISTL-7713; Wire up → номер feature-задачі; Delete → де саме видаляється) — Open question 2; без відповіді на момент `/dev-push` — у FE-IMPACT § AC2 «питання поставлено <кому> <ISO>, AC2 відкритий» — пишеться у `/dev-push`.
#### AC4 — zod, crypto-js, memoize-one зникли з package.json і dist
3. `npm uninstall zod crypto-js memoize-one` — `package.json`, `package-lock.json` — `@types/crypto-js` немає; `node_modules/zod` лишиться транзитивно (@angular/cli lock:794, @angular/forms lock:909) — це не AC4 (Decision 6); без `--legacy-peer-deps`. Коміт 1 `[ISTL-7711] chore(deps): remove unused zod, crypto-js and memoize-one`. Потім `npm audit --json` → `audit/after-step4.json`; протокол зеленого коміту (крок 1).
#### AC5 — npm audit до/після для кожного package.json-коміту
4. Semver-оновлення — `package.json`, `package-lock.json` — `npm update` з явним списком non-Angular пакетів тікета (dompurify, @uploadcare/file-uploader, @growthbook/growthbook, @types/google.maps, socket.io-client, prettier, jsdom, moment, @intercom/messenger-js-sdk, browserslist, caniuse-lite; `typescript-eslint` і `angular-eslint` закріплені exact — `npm i -D typescript-eslint@8.70.1` окремо; `zone.js` `~0.15.0` → 0.16 лише якщо peer `@angular/core` 22.2 дозволяє); @angular/* → 22.2.x через `npx ng update @angular/core@22.2 @angular/cli@22.2 @angular/cdk@22.2 @angular/material@22.2` своїм комітом (Open question 3 — без нього виключити @angular/* зі списку, бо `^22.1.6` інакше піднімається сам); `@amplitude/*` не чіпати (Decision 3); `npm audit fix` без `--force`; одразу після нього `npm ls <out-of-scope список з кроку 1> --depth=0` → `audit/pinned-after-step5.txt` і `diff` з `pinned-before.txt` — будь-який зсув версії ckeditor5 / @ckeditor/ckeditor5-angular / @syncfusion/* / @survicate / ngx-material-timepicker / rxjs / swiper відкочується (`npm i <pkg>@<стара версія> --save-exact` не потрібен — повернути рядок lock через `npm i` з незмінним range і записати advisory, яке `audit fix` хотів закрити, у FE-IMPACT § AC5); `npm audit --json` → `audit/after-step5.json` (очікування AC5: high < 11, critical < 3). Коміт 2 (+ коміт 2a для ng update); протокол зеленого коміту після кожного.
#### AC6 — Патч ngx-material-timepicker застосовується при npm ci
5. Перевірка без коду — у worktree після кроку 4: `npm ci` (плейн) → у виводі `postinstall` рядок `patch-package` з `ngx-material-timepicker+13.1.1.patch`; вердикт за двома ознаками (залежності встановлені + рядок патча), бо rc=1 на `prepare: husky` (EACCES, read-only `.husky/_/h`) — відоме середовище r1 (verify.md:33, round.md:32), записується окремо і не є збоєм AC6; якщо плейн `npm ci` падає ДО postinstall на peer-конфлікті, якого цей раунд не вносив — назвати пакет і повторити `npm ci --force` (команда CI і `worktree-setup.sh:313`; Decision 7). Потім ручна перевірка мети патча на дереві з @angular/cdk 22.2: відкрити `lead-edit-appointment-modal` (lead edit на `/leads`, або `deal-deadline-dialog` у property-single), клікнути поле часу — пікер поверх діалогу, вибраний час у полі, після закриття діалогу в DOM немає `ngx-material-timepicker-container`, консоль чиста. Після `npm ci` — рестарт serve і warm-runner (`fe-check.sh ISTL-7711 cold`).
#### AC7 — Pre-commit запускає eslint і prettier
6. `npm i -D lint-staged@17` — `package.json`, `.lintstagedrc.json` (без змін: JSON-конфіг читається, задачі `*.ts → eslint --fix`, `*.{html,scss} → prettier --write` лишаються) — engines ok (node ^22.22); прогін тіла хука (`.husky/pre-commit:1` = `npx lint-staged`) у чотирьох варіантах, кожен з відновленням (`git checkout --` + `git reset`): (а) staged `.ts` з авто-виправним дефектом + staged `.scss` з prettier-дефектом → обидва переписані, exit 0; (б) staged `.ts` з невиправною помилкою (напр. `no-undef` / невикористана змінна під `error`) → exit ≠ 0, файл не змінено; (в) частково staged `.ts` (staged hunk виправний, unstaged hunk окремо) → після прогону `git diff` показує той самий unstaged hunk; (г) staged лише `.scss` → лише `prettier --write`, exit 0. Коміт 3. Далі тулінг-мажори, кожен своїм комітом: `prettier-eslint@17` (Open question 4; його немає ні в `eslint.config.js`, ні в скриптах — лише package.json:139) → коміт 4; `eslint@10` (peer-и ок: angular-eslint 22.5.0 `^9||^10`, typescript-eslint 8.70.0 `^8.57||^9||^10`, eslint-plugin-prettier 5.5.5 `>=8`, eslint-config-prettier 10.1.8 `>=7`; flat config уже) — одразу після встановлення `npm ls @eslint/js`: якщо eslint 10 не приносить його транзитивно, `npm i -D @eslint/js@<major, що відповідає eslint 10>` у тому ж коміті (`eslint.config.js:2` вимагає його), потім `npx eslint --print-config src/main.ts` — завантажується без `MODULE_NOT_FOUND` → коміт 5; `vitest@5` + `@vitest/coverage-v8@5` тільки якщо peer `@angular/build` після 22.2 дозволяє (сьогодні 22.1.8: `vitest ^4.0.8`, node_modules/@angular/build/package.json:73) → коміт 6 або запис «deferred» (Open question 5). `npm audit --json` → `audit/after-step6.json` (очікування: prettier-eslint зник зі списку); протокол зеленого коміту після кожного.
#### AC8 — Push-сповіщення працюють після firebase 12
7. `npm i firebase@12` — `package.json`, `package-lock.json` — прочитати release notes v12.0.0 (github firebase/firebase-js-sdk releases; CHANGELOG у пакеті немає) щодо `getMessaging`, `getToken({vapidKey})`, `onMessage`, `MessagePayload`, `initializeApp`, `getApps` — змін сигнатур не очікую, tsc доведе; `src/firebase-messaging-sw.js:1-2` → `https://www.gstatic.com/firebasejs/<встановлена 12.x>/firebase-app-compat.js` і `…/firebase-messaging-compat.js`, обидва URL мають відповісти 200 до коміту (Decision 2); прибрати закоментований блок `registerCRMPopUp()` у `main.component.ts:695-7xx` (останній коментар з `CallRIntegrationComponent`, dependency-hygiene spec.md:23); `npm ls <out-of-scope список> --depth=0` → `audit/pinned-after-step7.txt` (firebase 12 не має рухати їх); `npm audit --json` → `audit/after-step7.json` (очікування: `@grpc/grpc-js`, `protobufjs` зникли — сьогодні через @firebase/firestore, lock:4197). Коміт 7; протокол зеленого коміту.
#### e2e
8. Нові тести в e2e-worktree — `tests/ISTL/UI/LeadFeed page/push-messaging.spec.ts` — `new UI-LEADFEED-FLOW-06` (SW зареєстровано після дозволу) і `new UI-LEADFEED-FLOW-07` (webview-шлях без запиту FCM-токена), через `LoginPage` + `LeadsFeedPage` (`pages/lead-feed/leads-feed.page.ts:18-22`), `context.grantPermissions(['notifications'])`, `page.route('**/api/push_tokens')` → stub 201, щоб seed-акаунт wholesaler не отримав запису в `push_tokens` (e2e-repo § Data); хелпер для `navigator.serviceWorker.getRegistrations()` — у Page Object, не в спеку. Існуючі: `UI-LEADFEED-FLOW-01`, `UI-LOGIN-FLOW-01`, `UI-REGISTRATION-FLOW-01` — за іменем.

### Decisions
- AC8 ★ доводить реєстрацію messaging-SW і чистоту консолі, а не FCM-токен — chose SW-реєстрацію over POST токена: headless Chromium не має гарантованого push-сервісу (`PushManager.subscribe` може відхилити), а SW `firebase/messaging` реєструє до subscribe детерміновано · B дав би flaky-тест; POST токена і сам prompt — manual-доказ у headed-режимі.
- `firebase-messaging-sw.js` переводиться на CDN compat-білд 12.x — chose CDN v12 over переписування SW на modular ESM: SW — plain asset (`angular.json:45`) без бандлінгу; обидва варіанти дозволяє правило тікета ticket.md:179 · B потребує build-пайплайну для SW; якщо compat-URL 12.x відповідає 404 — лишити 9.1.3 і записати (сторінка і SW не зобов'язані мати одну версію — так працює сьогодні з 11.10).
- `@amplitude/*` не бампимо — chose «leave as is» over окремий коміт (обидва дозволяє ticket.md:156-161): exact-pin ISTL-7639 має причину · B додав би рядок Amplitude у AC11-smoke.
- Доставка FCM-повідомлення (foreground/background) — manual-доказ з передумовою «реальна відправка» (Firebase console → Send test message на токен або BE-тригер); на verify відправку робить Ilya (user, plan gate 2026-10-20) — ряд PASS/FAILED тут — chose це over e2e: Then недосяжний детерміновано (verify-design § no-verdict).
- Номери підзадач в AC5 (58/59/44) не збігаються з лінками (research § 3.2) — читаємо за змістом: 58 → крок 5 (audit fix), 59 → крок 6 (prettier-eslint), 44 → крок 7 (firebase) · B — спитати Dmytro про нумерацію, що нічого не змінює у перевірках.
- `node_modules/zod` лишається (транзитивно @angular/cli lock:794, @angular/forms lock:909) — chose «не чіпати» over `overrides`: AC4 рахує `package.json` і dist, не lock · B ламає `ng` CLI.
- `npm ci` плейн першим; `npm ci --force` (команда CI, `worktree-setup.sh:313`, r1 verify.md:42) лише на peer-конфлікт, якого раунд не вносив, з назвою пакета в доказі — chose це over одразу `--force`: правило тікета (ticket.md:148) забороняє `--legacy-peer-deps` і вимагає, щоб lock проходив `npm ci`; конфлікт, внесений цим раундом, — виправляти, ніколи не форсити.
- rc=1 від `prepare: husky` (EACCES на read-only `.husky/_/h`) — chose «записати окремо, судити `npm ci` за встановленими deps + рядком `patch-package`» over «виправляти права / перепитувати»: прийнято як середовище на r1-гейті (round.md:32, retro-1 E18/E19), CI цього не бачить · B — ще один гейт про те саме.
- AC9 «unchanged or smaller» для lazy-чанків — chose per-library атрибуцію over відкат: semver-оновлення (dompurify, socket.io-client, uploadcare) можуть додати байти; в `compare.md` кожен чанк, що виріс понад шум, називається з бібліотекою, рішення «пінити назад чи ні» — на verify-гейті · B (пінити заздалегідь) заперечує крок 5.
- Нові e2e тільки для AC8 (2 тести) — chose over e2e для AC11-SDK: socket/GrowthBook/Intercom — мережеві докази на спільних 3p-хостах, Uploadcare — реальний upload; усе це manual-evidence під існуючим ★ `UI-LEADFEED-FLOW-01` · B — 4 тести, що залежать від зовнішніх сервісів.
- AC11 smoke сторінок перевіряється на фінальному дереві, не лише після кроку 4 — chose «усі сторінки зі списку тікета на фінальному дереві» over «лише після ng update / zone.js»: і firebase 12 (shell), і semver (uploadcare, socket) теж торкаються цих сторінок, а один прогін дешевший за два · `UI-REGISTRATION-FLOW-01` іде як `verify·e2e`, не ★ — у AC11 один ★ (`UI-LEADFEED-FLOW-01`), hard rule 6.
- Фікстура `<app-micro-survey-widget>` у `hide-on-scroll.service.spec.ts:446` лишається — chose «grep з `--exclude='*.spec.ts'` + назвати її у FE-IMPACT» over перейменування у спеку: це рядковий літерал DOM-тесту, не імпорт компонента; AC1 рахує так само · B — зайвий дотик до спеки, що не стосується AC2.
- Webview-шлях описується як «без запиту FCM-токена», не «без firebase» — `listenPushes()` викликається безумовно (main.component.ts:576) і ініціалізує app + messaging і у webview (:438-444); відсутній лише `getToken` (:415-417 у гілці else). Доказ — відсутність запиту до `fcmregistrations.googleapis.com`.

### Risks
- `package.json`, `package-lock.json`, `angular.json`, `eslint.config.js` змінені на origin/dev і відсутні в main (ISTL-7699 @fontsource, ISTL-7701 eslint-plugin-rxjs-x, ISTL-7702 swiper/@fortawesome) → PR → dev гарантовано конфліктує в `package.json` і lock; rebase на origin/main заборонений (r1 уже в dev) → `merge-to-dev.sh`: `package.json` зводиться вручну в merge-коміті, lock регенерується (`npm install` на зведеному `package.json`, потім `npm ci`), peer `eslint-plugin-rxjs-x` на eslint 10 перевіряється саме там.
- Headless push-сервіс: `getToken` може відхилити в headless → ★ AC8 не спирається на токен; POST токена і prompt — headed через `playwright-cli` як `ilya-wholesaler@` (запис `push_tokens` на власний тест-акаунт, не на seed e2e); на збереженому профілі BE найімовірніше відповість 200 (той самий `device_id`, pushTokens.js:153-165) — це PASS, не FAILED.
- Dist-grep на `zod` дає хибні збіги (base64 у SVG, хешовані імена) → ключі-літерали (`ZodError`, `ZodType`, `CryptoJS`, `crypto-js`, `memoize-one`, `memoizeOne`) і лише `dist/stl/browser/*.js`; ненульовий збіг розбирається до літерала, а не рахується.
- `ng update` 22.2 може прогнати міграції по багатьох файлах → окремий коміт «тільки міграції», рев'ю бачить їх окремо; `npm audit fix` рухає транзитивні версії в межах semver → lock-only, перевіряється `npm ci` і `pinned-*.txt`.
- eslint 10 може прибрати `@eslint/js` зі своїх залежностей або перейменувати експорт → `npm ls @eslint/js` + `eslint --print-config` у кроці 6; без цього `npm run lint` і хук lint-staged падають з `MODULE_NOT_FOUND`.
- Після кожного `npm ci`/`npm i` у worktree: рестарт serve (ENOSPC/stale bundle — serve traps) і warm-runner (`fe-check.sh cold`), інакше `ac <n>` і e2e бачать старе дерево (r1 verify.md:58 — vite-error-overlay після `npm ci --force`).
- `perf.sh` не записує lazy-чанк з `firebase/messaging` (r1 retro тертя 2) → AC9 ★ явно називає `npm run build:stats` + пошук у `dist/stl/browser/stats.json` чанка з input `node_modules/firebase/messaging`; хеш у назві зміниться — порівнюється за вмістом.
- Збережені логіни `wholesaler`/`admin` у `.claude/browser/.state/` могли померти (ISTL-7706 r4) → `perf.sh` відхилить `/leads`; пересохранити перед `before`. Для сценарію «Permission prompt on first login» потрібен ЧИСТИЙ профіль (без збереженого стану дозволу) — окремий `playwright-cli -s=ISTL-7711-fresh` контекст.
- firebase 12 може й далі тягнути `@grpc/grpc-js` через `@firebase/firestore` (новіша 1.13+ без advisory) → якщо `npm audit` після кроку 7 ще називає їх, AC5* записує факт і пакет-джерело; `overrides` НЕ додаємо (user, plan gate 2026-10-20): факт записується у FE-IMPACT, AC5 у цьому PR лишається відкритим.
- DB: не консультувалась — жоден сценарій не залежить від форми даних (пакети, тулінг, SW); `push_tokens` описує BE-контракт (controllers/pushTokens.js:139-179), не fixture.

### Measurement
measure: needed — крок 4–7 міняють залежності в `package.json` (firebase major, 3 видалення, semver), крок 7 чіпає shell-компонент; AC4 «dist не змінився», AC9 «чанки не більші»
modules: bundle, net
routes: wholesaler /leads, guest /auth/login (control)
expect: після кроку 4 initial Δ = 0 (мертві пакети нічого не шиплять); після firebase 12 чанк з `node_modules/firebase/messaging` −20–50 KB raw проти базлайну 719 002 B (r1 compare.md:17); lazy total ≤ before з поправкою на semver-оновлення (кожне зростання атрибутується); net на /leads: хост `www.gstatic.com/firebasejs/12.x` замість `9.1.3` із SW, жодного нового 3p-хоста.

### BDD Scenarios + Spec map

Сценарії і spec map → work/ISTL-7711/scenarios.md

### Open questions (block implementation until answered)
- [x] /bookmarks-leads → продукт (PM): «Чи є зовнішні лінки на `/bookmarks-leads` — email-кампанії, support-статті, Intercom? Перегляди шляху за 90 днів в Amplitude/GA?» — Рекомендую: надіслати зараз коментарем у тікеті (+ Slack), AC3 лишається `later`, маршрут не чіпаємо; як доказ можу витягти Datadog RUM (`@view.url_path:/bookmarks-leads`, в межах retention) і додати до питання. Альтернатива: не питати й лишити крок 3 відкритим до наступного раунду — тоді AC3 цього тікета не закривається взагалі. — **Відповідь (plan gate 2026-10-20): надіслати PM + Datadog RUM; маршрут не чіпаємо.**
- [x] subscription-cards → Dmytro Ovcharenko (автор dev-only комітів 83e5c985f / 8adefd445, PRDT-49, 2026-03-12): за правилом тікета (ticket.md:125, Dmytro, 2026-09-25: «"Keep" → record in the task/PR the ticket number that will wire it up; deadline — before ISTL-7713») — «Підключити (назвіть номер feature-тікета), лишити (назвіть номер тікета, що ПІДКЛЮЧИТЬ блок, і підтвердіть дедлайн до ISTL-7713 — PRDT-49 є походженням блоку, не тікетом підключення), чи видалити у своїй гілці на dev?» — Рекомендую: спитати зараз коментарем у тікеті + Slack, записати відповідь дослівно у FE-IMPACT § AC2; код на цій гілці не чіпаємо (user). Без відповіді до `/dev-push` — FE-IMPACT фіксує «кому й коли поставлено», AC2 лишається відкритим (не закривається «на око»). Приклад: при «видалити» AC2 для subscription-cards закриває його PR на dev, не цей; при «лишити» без номера тікета — AC2 відкритий. — **Відповідь (plan gate 2026-10-20): спитати Dmytro про PRDT-49 (блоку на dev немає).**
- [x] @angular/* 22.1.6 → 22.2.x через `npx ng update` у цьому ж PR? — Рекомендую: так, окремим комітом (ticket.md:154 дозволяє «same PR»; `npm update` інакше сам підніме caret-и `^22.1.6` до 22.2 без міграцій). Альтернатива: виключити @angular/* зі списку `npm update` і лишити 22.1.x — тоді «окремий PR» з r1-гейту лишається в силі, а peer `@angular/build` для vitest 5 не змінюється. — **Відповідь (plan gate 2026-10-20): так, окремим комітом.**
- [x] prettier-eslint → Dmytro Ovcharenko: ваше правило (2026-09-29, ticket.md:171 «prettier-eslint@17 — separate commit, if it closes the high in the audit and does not break eslint-plugin-prettier») — рекомендую його: `npm i -D prettier-eslint@17` окремим комітом, перевірка `npm run lint` зелений. Альтернатива плану: `npm uninstall prettier-eslint` — у репо його ніхто не використовує (ні `eslint.config.js`, ні скрипти; лише package.json:139), `eslint-plugin-prettier` від нього не залежить; закриває high назавжди, але редакторська інтеграція, якщо хтось нею користується, його втратить. — **Відповідь (plan gate 2026-10-20): оновити до 17 окремим комітом.**
- [x] vitest 5 за умовою peer-а: `@angular/build` 22.1.8 дозволяє лише `vitest ^4.0.8` (node_modules/@angular/build/package.json:73); якщо після 22.2 peer і далі без `^5`, встановлення потребує `--force`/`--legacy-peer-deps`, що ламає правило Dmytro «lock має проходити npm ci» (ticket.md:148). — Рекомендую: брати vitest 5 + @vitest/coverage-v8 5 лише коли peer дозволяє; інакше записати «deferred — @angular/build peer» у FE-IMPACT і спробувати на наступному Angular minor. Альтернатива: форсити — не рекомендую (CI на `npm ci --force` пройде, але lock стане нечесним). — **Відповідь (plan gate 2026-10-20): лише якщо peer пускає, інакше deferred.**
- [x] Доставка FCM (AC8 foreground/background): запустиш під час verify реальну відправку (Firebase console → Cloud Messaging → «Send test message» на токен з `POST /api/push_tokens`), чи доставка лишається QA на testing-1 після деплою? — Рекомендую: QA на testing-1; локально доводимо prompt з чистого профілю, дозвіл, реєстрацію SW, POST токена і webview-шлях, рядок доставки — 🟤 SKIPPED (precondition). Альтернатива: відправка з консолі під час verify — тоді ряд стає PASS/FAILED тут. — **Відповідь (plan gate 2026-10-20): Ilya відправляє test message на verify.**

## Brief
**Orientation:** `work/ISTL-7711/research.md` — `digest` (що людина затвердила на Research) · `user-context` (рішення гейтів, обов'язкові); сценарії — `work/ISTL-7711/scenarios.md`; докази критика — `work/ISTL-7711/plan-critic.md`.
**Binding rules:** `rules/tdd-bdd.md` · `rules/verify-design.md` · `rules/measurement.md` (package.json / angular.json) · `rules/angular-conventions.md` · `rules/typescript.md` · `rules/async-signals.md` · `rules/forms-data.md` · `rules/naming-structure.md` (main.component.ts) · `rules/component-patterns.md` · `rules/accessibility.md` (main.component.ts) · `rules/e2e-repo.md` (UI-LEADFEED-FLOW-06/07).

### Index
- `src/app/core/components/main/main.routes.ts:635` — `path: 'bookmarks-leads'` route (step 3). Confirmed in the worktree. The ticket's `main-routing.module.ts:620` is stale; that file has no `bookmarks-leads` hit.
- `src/app/core/components/main/main.routes.ts:639` — `bookmarks-leads` lazy-loads `UsersBookmarksComponent`.
- `src/app/core/components/main/main.routes.ts:647` — `saved-leads` also renders `UsersBookmarksComponent`, so removing the route must not delete the component.
- `src/app/core/components/main/main.routes.ts:655` — `saved-properties` also renders `UsersBookmarksComponent`.
- `src/app/pages/users-bookmarks/users-bookmarks.component.ts:13` — `UsersBookmarksComponent`, an empty class stub. `uses` shows 3 route renders and no injectors.
- `src/app/core/components/main/main.component.ts:42` — `import { getApps, initializeApp } from 'firebase/app'` (step 7).
- `src/app/core/components/main/main.component.ts:43` — `import { getMessaging, getToken, MessagePayload, onMessage } from 'firebase/messaging'` (step 7).
- `src/firebase-messaging-sw.js:1` — `importScripts` of `firebase-app-compat.js` from the gstatic CDN, firebase 9.1.3 (step 7, not an npm import).
- `src/firebase-messaging-sw.js:2` — `importScripts` of `firebase-messaging-compat.js` from the gstatic CDN, firebase 9.1.3 (step 7).
- `src/environments/firebase.ts` — `const firebase` config (index hit only, not read; possible step 7 touchpoint).
- `package.json:72` — `"crypto-js": "^4.2.0"` (step 4).
- `package.json:86` — `"memoize-one": "^6.0.0"` (step 4).
- `package.json:103` — `"zod": "^3.23.8"` (step 4).
- `src/app` and `scripts/` — no `from 'zod' | 'crypto-js' | 'memoize-one'` import lines (the ticket's gotcha 18 asks for a bundle check).
- `.lintstagedrc.json` — the only lint-staged config present in the worktree (step 6). The ticket's `.lintstagedrc` name does not match.
- `src/app/pages/coupon-club/components/micro-survey-widget/micro-survey-widget.component.ts` — `MicroSurveyWidgetComponent` and `Reaction` type, on origin/main (index). Research says PR #937 removed this folder on dev; worktree not checked for it.
- `subscription-cards` — no hits in the index or in worktree `src` (grep `-l`). Nothing to locate; the folder is absent from this tree.
- Styles — no style file is touched by steps 3–7. The ticket's `styles.scss` work is ISTL-7717, out of scope here.
- Not checked: `uses` for `MainComponent` and the rest of `main.component.ts`, and whether `main-routing.module.ts` is affected by the step 3 removal.

### Тести поруч
### `src/app/core/components/main/main.routes.ts` (`bookmarks-leads` :635, lazy `UsersBookmarksComponent` :639, `saved-leads` :647, `saved-properties` :655)

- Spec: `src/app/core/components/main/main.routes.spec.ts`
- No spec mentions `bookmarks-leads`, `saved-leads` or `saved-properties`. The spec only covers the `lead-hub` route.
- `main.routes.spec.ts:14` imports `MAIN_ROUTES`. `:22` finds the `lead-hub` child of `MAIN_ROUTES[0]`.
- `main.routes.spec.ts:17-19` `UserStoreFake` (`user: () => IUser | null`), provided at `:38`.
- `main.routes.spec.ts:32-34` `authFake: Pick<AuthService, 'authReady'>`, provided at `:39`.
- `main.routes.spec.ts:37` `provideRouter([])`.
- `main.routes.spec.ts:28-50` `runLeadHubGuard(credentials)` runs the real `canActivate` guard in `TestBed.runInInjectionContext`.
  - `:52` describe "Requirement: QualityHub route is gated by the leads_create credential"
  - `:56` it "should require leads_create and name /leads as the landing" → `lead-hub` `data` is `{credential:'leads_create', credentialRedirect:'/leads'}`
  - `:65` it "should redirect to /leads" → no `leads_create` credential gives a UrlTree serialized as `/leads`
  - `:73` it "should let it through" → `leads_create` credential gives `true`
- Living spec citing it: `.claude/specs/lead-hub-filters/spec.md:145`

### `src/app/pages/users-bookmarks/users-bookmarks.component.ts` (`UsersBookmarksComponent` :13)

- Spec: none. No `users-bookmarks/*.spec.ts` in the worktree.
- No spec anywhere under `src` mentions `bookmark`, `UsersBookmarks` or `bookmarks-leads`.
- Living specs: none cite it.

### `src/app/core/components/main/main.component.ts` (firebase imports :42-43, `MainComponent`)

- Spec: none. The `core/components/main/` folder has only `main.routes.spec.ts`.
- No spec under `src` mentions `firebase`, `getMessaging`, `getToken` or `onMessage`.
- Living specs: none cite it.

### `src/firebase-messaging-sw.js` (`importScripts` :1-2)

- Spec: none. It is a service worker script, and no spec references it.

### `src/environments/firebase.ts` (`const firebase` config)

- Spec: none. No `src/environments/*.spec.ts` exists.

### `src/app/pages/coupon-club/components/micro-survey-widget/micro-survey-widget.component.ts`

- Spec: none in the folder.
- Only reference: `src/app/core/services/hide-on-scroll.service.spec.ts:446` uses the literal `<app-micro-survey-widget>` as a DOM fixture string.
  - `:442` describe "Scenario: Keyboard focus inside a removed widget leaves the bars hidden", inside the `keyboard focus` describe at `:362`.
  - `:443` describe "When a button inside a stray micro survey widget gets keyboard focus"
  - `:444` it "should keep the bars hidden" → focus on a button inside a stray widget does not reveal the bars.
  - Sibling describes `:401`, `:413`, `:433` cover keyboard focus on bar controls.
- Living specs: none checked for this symbol.

### `package.json` (`crypto-js` :72, `memoize-one` :86, `zod` :103) and `.lintstagedrc.json`

- Spec: none. Config files, no unit spec.
- No `src` or `scripts` spec imports `zod`, `crypto-js` or `memoize-one`.

### Not checked

- `MainComponent` `uses` and the rest of `main.component.ts`: no spec exists, so no unit tests to map.
- `main-routing.module.ts`: not checked for the step 3 removal.
- Stores or services: none of the touched files is a store or service, so no sibling-method spec applies.

## E2E coverage for ISTL-7711 (bookmarks routes, MainComponent, firebase, survey)

**Verified:** no test reaches the three bookmark routes, `app-users-bookmarks`, `app-bookmarks`, the firebase or messaging code, or `MicroSurveyWidgetComponent`. Coverage is only indirect, through the shell and the leads list.

### Selectors and routes the ticket's files render
| Item | e2e hit | Result |
|---|---|---|
| route `bookmarks-leads`, `saved-leads`, `saved-properties` (main.routes.ts:635/647/655) | none in pages/tests/utils | no test reaches |
| `UsersBookmarksComponent` / `app-users-bookmarks` (index: `app-users-bookmarks`) | none | no test reaches |
| `BookmarksComponent` / `app-bookmarks` (shared/components/bookmarks, renders LeadsListComponent) | none | no test reaches |
| `MainComponent` / `app-main` | none | no test reaches |
| `MicroSurveyWidgetComponent` | none; 0 refs in index | no test reaches |
| firebase / messaging (main.component.ts:42-43, sw.js) | none | no test reaches |

### Page Objects that locate shell and leads-list nodes
- `pages/base.page.ts:14` — BasePage builds `new MainMenu(...)`, so every page that extends BasePage reaches `app-sidebar`.
- `pages/main-menu/main.menu.ts:23` — `//app-sidebar` (MainComponent renders SidebarComponent).
- `pages/main-menu/main.menu.ts:39` — sidebar item by span text `//app-sidebar-menu-item[descendant::span[contains(text(), "<option>")]]`.
- `pages/main-menu/menu-options-user.ts:1-22` — sidebar labels: LeadFeed, Fixed Price Mode, Lead Outlet, MyCRM, Premium Mode, Coupon Club, …; no "Saved", "Bookmarks" or "Favorites" label.
- `pages/main-menu/sub-menu.ts:9` — `app-sidebar-menu-child`.
- `pages/header/header.menu.ts:9` — `app-header`.
- `pages/header/header-user.menu.ts:14` — `app-header-user`.
- `pages/shared-sections/leads-list/leads-list.section.ts:12` — `app-leads-list` (the section that BookmarksComponent's list would render).
- `pages/shared-sections/leads-list/leads.section.ts:11,15` — `app-lead-card`.
- `pages/lead-feed/leads-feed.page.ts:21` — `app-lead-card, app-lead-item`.
- Test ids: no `getByTestId` / `data-testid` / `data-test` in `pages/main-menu`, `pages/header` or `pages/shared-sections/leads-list` (grep empty).

### UI specs that use those Page Objects (`tests/ISTL/UI/**`, only 8 files exist)
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16` — UI-LEADFEED-FLOW-01: login, land on `/leads`, a lead card and a Buy control are visible. Uses LeadsFeedPage (leads-feed.page.ts:21).
- `lead-feed-smoke.spec.ts:42` — UI-LEADFEED-FLOW-02: exclusive Buy opens checkout, the payment step and Stripe host are visible, Pay is enabled.
- `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:7` — UI-HOMEPAGE-READ-01: unauthenticated `/homepage` shows header login/register/demo buttons with hrefs, banner, search and filters, the 21-day banner, at least one lead card with Buy, and footer links. Uses HomePage → leads-list section (`app-leads-list`) and HeaderMenu.
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:231,262,292` — UI-LEADFEED-FLOW-03/04/05: refused or failing payment messages in lead checkout. Test bodies not read; reaches the feed through LeadFeed.
- `tests/ISTL/UI/Log in - Log out.spec.ts:16,50,67` — UI-LOGIN-FLOW-01/02/03: login and logout, invalid email, wrong password. Bodies not read; the sidebar "Log Out" entry (menu-options-user.ts:21) is the likely shell touchpoint.
- Not read, not confirmed to reach the shell: `auto-match-smoke`, `coupon-club-smoke`, `guest-buy-smoke`, `registration.spec.ts`.

### Test-id vocabulary (`e2e-tests/scripts/test-id-registry.json`)
- Grammar: `:3`. Domains: `LEAD` :8, `LEAD_SAVED_FILTER` :14, `LEADFEED` :26, `HOMEPAGE` :29, `LOGIN` :28, `AUTH` :20, `REGISTRATION` :27, `AUTOMATCH` :30.
- Groups: `CREATE` :34, `READ` :35, `LIST` :36, `UPDATE` :37, `DELETE` :38, `FILTER` :41, `PAGE` :42, `FLOW` :46.
- Fit for a bookmarks test: `LEAD` + `LIST` or `READ`. `LEAD_SAVED_FILTER` is the nearest "saved" domain but covers saved filters, not bookmarks.
- Existing entries: `UI-LEADFEED-FLOW-01` :1895, `UI-LEADFEED-FLOW-02` :1901, `UI-LOGIN-FLOW-01` :1919. No `UI-HOMEPAGE-*` entry is registered (grep empty).

### API client for arranging data
- `utils/clients/http/ispeedtolead/routes/api/leads/requests.ts:81` — `bookmark?: boolean` is a query filter in `LeadsQueryParams` (declared :10).
- `requests.ts:190` — `GetAllLeadsRequest`; `leads.ts:102-107` — `getAllLeads` → `GET /api/leads/all`. This is the only bookmark-aware call.
- No bookmark write method exists: grep for `bookmark` hits only `requests.ts:81`. A test cannot create or remove a bookmark through the client today; the body and endpoint are missing.
- `utils/clients/http/ispeedtolead/routes/api/user-filters/user-filters.ts:34,55,70` — saved-filter methods (`/api/user_filters`). These are saved searches, not bookmarks, and are not a substitute.
