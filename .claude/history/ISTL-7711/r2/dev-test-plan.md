# ISTL-7711 · План ручної перевірки

Тікет: [Refactor&Optimization] Мертвий код і залежності: недосяжні файли, невикористані npm-пакети, semver-оновлення, мажори тулінгу, firebase 12, bookmarks-leads, непідключений новий код
Сервер: http://localhost:4207 · джерело: verify.md, раунд 7 (2026-10-26 08:12) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟤 Dead scaffold is decided · Decision per block recorded in the ticket
- Роль: не названа у verify
- Сторінки: http://localhost:4207/dev-push
- Що перевірено: FE-IMPACT:76 «Still open: AC2 … no answer yet»; запис з'явиться на /dev-push

### 2. 🟢 Neighbouring pages keep rendering · Listed pages render on the final tree
- Роль: wholesaler, admin
- Сторінки: http://localhost:4207/packages · http://localhost:4207/autobuy-coupon-club · http://localhost:4207/leads
- Що перевірено: /packages — «Add funds» є; /autobuy-coupon-club — «Auto Coupon Club» є; /leads рендериться; NG0/TypeError/FirebaseError у консолі 0 (лише 404 api.dev settings/custom_html_banner_active і favicon-test.png на :4200 — не від цього тікета). 🟤 не відкрито: issue-create refund, admin provider, order-complete (як у round 6)

### 3. 🟢 Push messaging survives the firebase major · Permission not granted leaves no token call
- Роль: не названа у verify
- Сторінки: http://localhost:4207/leads
- Що перевірено (перевірено в раунді 1): сесія -s=ISTL-7711, Notification.permission=denied, /leads (двічі, reload) → у requests жодного push_tokens / fcmregistrations / firebaseinstallations, у консолі немає FirebaseError / unhandled

### 4. 🟢 Updated SDKs still boot · Socket, GrowthBook and Intercom on the shell
- Роль: не названа у verify
- Сторінки: http://localhost:4207/leads · http://localhost:4207/sub
- Що перевірено (перевірено в раунді 4): /leads: wss://ws.dev.is2l.net/api/socket.io відкрито, cdn.growthbook.io/api/features + /sub → 200, Intercom wss + контейнер у DOM; помилок NG0/TypeError/pageerror 0 (лише базові favicon-test :4200)

### 5. 🟢 Updated SDKs still boot · Uploadcare uploader renders
- Роль: не названа у verify
- Сторінки: http://localhost:4207/issue-create
- Що перевірено (перевірено в раунді 4): /issue-create → General Question → 3 uc-* елементи, помилок uploadcare 0; прийом файлу не доведено (shadow DOM, filechooser не спрацював)

### 6. 🟤 Toolchain stays green · Each package commit stays green
- Роль: не названа у verify
- Сторінки: http://localhost:4207/dev-push
- Що перевірено (перевірено в раунді 4): покрокових комітів ще нема (відкладено на /dev-push)

## Без сторінки (код, скрипти, збірка)

- 🟢 Dead scaffold is decided · Neither block is referenced — `grep -rln --exclude='*.spec.ts' "subscription-cards\|micro-survey-widget" src/app` у worktree (tree d7f4c6e) → 0 файлів
- 🟢 Dead scaffold is decided · No answer yet keeps the criterion open — ISTL-7711-FE-IMPACT.md:76 лишає AC2 «Still open» (subscription-cards лише на dev, Dmytro запитаний 2026-10-20, відповіді нема); micro-survey-widget видалено, посилань 0
- 🟢 Unused packages are gone · Bundle has no trace before and after — grep ZodError|ZodType|CryptoJS|crypto-js|memoize-one|memoizeOne по dist/stl/browser/*.js (482 файли, збірка 10:08 на tree d7f4c6e) → 0 файлів; «до» — статична перевірка HEAD (0)
- 🟢 Bundle does not grow · Chunks byte-stable — dist на tree d7f4c6e — main-56PFO5NC.js 808 557 B = 789.6 KiB проти 789.1 у perf/after (+0.5 KiB); Σ .js 17 089.0 KiB проти 17 085.4 у perf/after (до dedupe-idb; той крок знизив ще −3.7) → різниця +3.6 KiB. ⚠ нового per…
- 🟢 Toolchain stays green · Install, build, lint, suite exit 0 — check.md round 12 і 13 на tree d7f4c6e — tsc/lint/suite/build PASS (round 13 cached); fix PASS; suite мною не перегонялась; npm ci не гнано
- 🟢 Neighbouring pages keep rendering · Signup still reaches the phone step — PASS (e2e: UI-REGISTRATION-FLOW-01)
- 🟢 Push messaging survives the firebase major · Service worker registered after permission is granted — PASS (e2e: UI-LEADFEED-FLOW-06)
- 🟢 Unused packages are gone · package.json lists none of the three — grep -cE zod|crypto-js|memoize-one → 0, @types/crypto-js → 0; `npm ci --dry-run` на новому lock розв'язується без ERESOLVE (див. «Patch applies») (перевірено в раунді 4)
- 🟢 Unreachable code is absent · Comment-only mentions are gone — grep по 7 літералах у src/app без *.spec.ts → 0 рядків (перевірено в раунді 2)
- 🟢 Audit counts are recorded · Before and after each step recorded — останній рядок таблиці «re-check 2026-10-26, same lock» = high 5 / critical 1 / total 68 дорівнює live (audit/after-merge-check.json: high 5, critical 1, total 68, low 1); нотатка називає зсунуті advisories (braces, mic… (перевірено в раунді 6)
- 🟢 Audit counts are recorded · Semver step lowers high and critical — живий `npm audit --json --package-lock-only` на cfb570ec3 (audit/after-round4.json): high 8 (< 11), critical 1 (< 3), moderate 61, total 70 — override idb не змінив підрахунок (перевірено в раунді 4)
- 🟢 Audit counts are recorded · prettier-eslint leaves the audit — after-round4.json — prettier-eslint відсутній серед vulnerabilities; `npm ls` раніше: prettier-eslint@17.1.2 → @typescript-eslint/parser@8.70.1 (перевірено в раунді 4)
- 🟢 Audit counts are recorded · grpc-js and protobufjs leave the audit — live audit — protobufjs відсутній; @grpc/grpc-js лишається (high), носій названий: `npm ls` → firebase@12.19.0 → @firebase/firestore@4.17.2 → @grpc/grpc-js@1.9.16 (protobufjs@7.6.6 є лише транзитивно через @grpc/proto-l… (перевірено в раунді 6)
- 🟢 Audit counts are recorded · Out-of-scope packages keep their versions — живий `npm ls` 7 пакетів (ckeditor5 46.1.1, ckeditor5-angular 10.1.0, kanban 31.2.12, survicate 27.1.16-npm, timepicker 13.1.1, rxjs 7.8.2, swiper 11.2.5) діфиться з audit/pinned-before.txt → ідентичний на новому lock (перевірено в раунді 4)
- 🟢 Toolchain stays green · Patch applies on a clean install — `npm ci --dry-run` на новому lock: lock валідний, ліфсайкл postinstall → «patch-package … ngx-material-timepicker@13.1.1 ✔», потім `prepare: husky` EACCES (відомий env, не збій). НЕ доведено: реального перевстановлення … (перевірено в раунді 4)
- 🟢 Pre-commit lints staged files · Staged ts and scss get both runners — `npx lint-staged` на staged a.ts (var a) + a.scss → «✔ prettier --write», «✔ eslint --fix», a.ts → const a; тимчасові файли видалено (перевірено в раунді 4)
- 🟢 Pre-commit lints staged files · Unfixable eslint error blocks the commit — staged c.ts (`function f(a)`) → «✖ eslint --fix», «Reverting to original state», rc=1, файл не змінено (перевірено в раунді 4)
- 🟢 Pre-commit lints staged files · Partially staged file keeps its unstaged hunk — rc 0, staged став `const a`, `git diff` лишає «// UNSTAGED-HUNK» (перевірено в раунді 4)
- 🟢 Pre-commit lints staged files · Only scss staged runs prettier alone — лише «prettier --write» (без eslint), rc 0; zz-файлів у git status 0 (перевірено в раунді 4)
- 🟢 Push messaging survives the firebase major · Webview playerID posted without an FCM token request — PASS (e2e: UI-LEADFEED-FLOW-07) (перевірено в раунді 1)
- 🟢 Push messaging survives the firebase major · Token posted to the backend — headed persistent Chromium, wholesaler, notifications=granted → POST firebaseinstallations 200 → POST fcmregistrations 200 → POST https://api.dev.is2l.net/api/push_tokens {token:'fW_jc_uAY6yL…:APA91b…', platform:null, d… (перевірено в раунді 1)
- 🟢 Bundle does not grow · Messaging chunk holds or shrinks after firebase 12 — attribution.md:10 — main.routes-oux3gHTE.js 720 906 B → main.routes-BbQ3k4cP.js 906 035 B (+185 129 B), на одній базі; розклад чанка перерахований зі stats (до і після dedupe): Σ входів 856 140 → 1 082 027 B = (app) +16… (перевірено в раунді 4)
- 🟢 Toolchain stays green · Lint on eslint 10 reports nothing new — @eslint/js 10.0.1, `eslint --print-config src/main.ts` ок, lint PASS у check.md r8/9 на цьому дереві (еталон warning-ів не знімався) (перевірено в раунді 4)
- 🟢 Toolchain stays green · Suite on vitest 5 keeps every spec file — vitest 5.0.5; spec-файлів 148 (як на HEAD), suite.log «Test Files 148 passed (148) · Tests 1660 passed» (перевірено в раунді 4)
- 🟢 Updated SDKs still boot · Leads feed smoke passes on the updated set — PASS (e2e: UI-LEADFEED-FLOW-01) (перевірено в раунді 4)
- 🟤 Toolchain stays green · Timepicker opens above its dialog after the CDK bump — lead-edit — 404 для wholesaler, admin-стан мертвий; deal-deadline — 404. Патч застосовується (patch-package ✔) (перевірено в раунді 4)
- 🟤 Push messaging survives the firebase major · Permission prompt on first login — Accept/Dismiss неможливо натиснути; суміжні гілки доведено окремими рядками (granted → getToken → POST; denied → жодного виклику) (перевірено в раунді 1)
- 🟤 Push messaging survives the firebase major · Foreground and background delivery — SKIPPED (precondition: реальна відправка FCM; перенесено на QA на testing-1 — review gate r3, user) (перевірено в раунді 4)
