## Plan: ISTL-7711 · раунд 3 — AC3: прибрати маршрут `/bookmarks-leads`

### Scope
- Files to modify (worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7711`, гілка `feature/ISTL-7711-dead-code-dependencies-unreachable-files`, фікс-коміти поверх r1/r2 — без rebase, research.md:63):
  - `src/app/core/components/main/main.routes.ts:634-641` — видалити блок `path: 'bookmarks-leads'` (7 рядків + дужка). Імпорт `nonAdminGuard` (:7) лишається — його використовують `saved-properties` (:644) і `saved-leads` (:652).
  - `src/app/core/components/main/main.routes.spec.ts` — новий describe-блок наприкінці файлу (RED-спека на таблицю маршрутів); існуючі `leadHubRoute` / `runLeadHubGuard` (:21-50) не чіпати.
  - e2e-worktree `e2e-tests/.worktrees/ISTL-7711/`: новий спек `tests/ISTL/UI/Saved Leads page/saved-leads-routes.spec.ts` + Page Objects `pages/not-found/not-found.page.ts`, `pages/users-bookmarks/users-bookmarks.page.ts` (крок 4).
- Files to read for context: `src/app/app-routing.module.ts:14-20` (батьківський `''` з `loadChildren` → `MAIN_ROUTES`, `canActivate: [authGuard, autoRegisterOnboardingGuard]`) і `:245-254` (`404` та wildcard `**` → `NotFoundComponent`); `src/app/core/guards/non-admin.guard.ts:8-17` (admin → `UrlTree('/404')`); `src/app/core/guards/auth.guard.ts:66-75, :116-140` (гість → `/auth/signup` зі збереженим `stl-pathname`); `src/app/shared/components/not-found/not-found.component.ts:34-59` (перший сегмент URL перевіряється як промокод через `GET /affiliations/code/<code>`, affiliations.service.ts:81-82; спінер до відповіді) і `.html:21-25` (`h2` «404», «Sorry, page not found», «Back to home»); `src/app/pages/users-bookmarks/users-bookmarks.component.html:1-7` («Back», `h2` «My list», `<app-bookmarks />`); споживачі шляхів `saved-*`: `leads-list.component.ts:1198-1207`, `lead-first-line-old.component.ts:63-69`, `header/header-likes/header-likes.component.html:2`, `header-new/header-likes/header-likes.component.html:2`; living specs `header-saved-lists/spec.md:70-84`, `dependency-hygiene/spec.md:83-114`, `partnership-manager-banner/spec.md:25-28`.
- Acceptance criteria:
  - AC1 «Видалені шляхи: 0 живих збігів у src» → already true: раунд 1 (PR #937), living spec dependency-hygiene «Unreachable code is absent from the source tree».
  - AC2 «subscription-cards і micro-survey-widget: рішення записано» → already true: раунд 2, FE-IMPACT § AC2 (spec «Dead scaffold is decided, not left behind»).
  - AC3 «/bookmarks-leads прибрано: стара URL показує 404» → this round: підтвердження продукту є (Sergey Maystrenko, Slack DM 2026-10-26 «якщо немає у нас посилань, то прибирай»; Datadog RUM 0 переглядів за 30 днів — research.md:63); видалення блоку `main.routes.ts:634-641`; RED-спека на таблицю маршрутів; e2e: стара URL → сторінка 404, `/saved-leads` живий; check: dist без рядка `bookmarks-leads`.
  - AC4 «zod, crypto-js, memoize-one зникли» → already true: раунд 2 (spec «Unused packages are gone»).
  - AC5 «npm audit до/після по кроках» → already true: раунд 2 (spec «Audit counts are recorded per package step»); цей раунд `package.json` не чіпає (ticket.md:54).
  - AC6 «Патч timepicker застосовується на npm ci» → already true: раунд 2.
  - AC7 «Pre-commit запускає eslint і prettier» → already true: раунд 2 (spec «Pre-commit lints staged files»); справжній хук спрацює на коміті цього раунду в `/dev-push`.
  - AC8 «Push-сповіщення після firebase 12» → already true: раунд 2 (`UI-LEADFEED-FLOW-06/07`); доставку перевіряє QA на testing-1 (review gate r3).
  - AC9 «Чанки не більші» → already true: видалення маршруту не прибирає жодного чанка — `UsersBookmarksComponent` і далі лениво вантажиться для `saved-properties` / `saved-leads` (main.routes.ts:646-647, :654-655), тобто той самий `import()` лишається; базлайн бандла проти origin/main перевіряє Review сам (`perf/baseline.sh`, measurement.md).
  - AC10 «npm ci, build:prod, lint, test зелені» → every commit: `fe-check.sh ISTL-7711 gate` у Check-стадії Implement.
  - AC11 «Smoke сторінок і SDK» → already true: раунд 2 (spec «Neighbouring pages keep rendering», «Updated SDKs still boot»).
- Out of scope: `UsersBookmarksComponent` і папка `src/app/pages/users-bookmarks/` (живі для `saved-*`, user 2026-10-26) · маршрути `/saved-leads`, `/saved-properties` і `nonAdminGuard` · `NotFoundComponent` (жодного нового `data-testid` — Decision) · `app-routing.module.ts` (wildcard уже є) · dev-зміни в `main.routes.ts` / `main.routes.spec.ts` (ISTL-7710 preloading, ISTL-7691 lead-hub — зводяться в merge-коміті) · усе з Out of scope r2 (package.json, `*-old`, ckeditor5, TS7, styles.scss).

### Steps
#### AC3 — /bookmarks-leads прибрано: стара URL показує 404
1. RED-спека — `src/app/core/components/main/main.routes.spec.ts` — новий helper `mainChild(path: string): Route | undefined` (пошук у `MAIN_ROUTES[0].children`, як `leadHubRoute` :21-26, але без throw) і describe `Requirement: Dead route bookmarks-leads is gone` з двома `describe('Scenario: …')`: (а) `mainChild('bookmarks-leads')` → `undefined` (червоний до зміни — це і є доказ AC3 на таблиці); (б) `mainChild('saved-leads')` і `mainChild('saved-properties')` обидва існують і `canActivate` кожного містить `nonAdminGuard` (імпорт з `@core/guards/non-admin.guard`, порівняння за ідентичністю — зелений від початку, це `own`-сторож від зайвого видалення). Існуючий блок lead-hub (:52-79) не змінюється — так менше точок конфлікту з dev.
2. Видалити маршрут — `src/app/core/components/main/main.routes.ts:634-641` — лише цей об'єкт; після видалення `grep -n 'bookmarks-leads' src -r --exclude='*.spec.ts'` → 0; `nonAdminGuard` лишається імпортованим і вживаним (:644, :652). `fe-check.sh ISTL-7711 ac 3` → зелений.
3. Перевірка бандла (Review, check-рядки) — `npm run build:prod`, потім `grep -l 'bookmarks-leads' dist/stl/browser/*.js` → 0 файлів (рядок маршруту зник із бандла) і `grep -l 'bookmarks__title' dist/stl/browser/*.js` → рівно 1 файл (спільний чанк сторінки «My list» лишився — він потрібен `saved-*`; це і є записаний відступ від буквального «dist contains no chunk for the former page», Decision 1).
#### e2e
4. Нові тести в e2e-worktree — `tests/ISTL/UI/Saved Leads page/saved-leads-routes.spec.ts` — три тести `new UI-LEAD-PAGE-01/02/03` (домен `LEAD` і група `PAGE` є в `scripts/test-id-registry.json:8, :42`; `UI-LEAD-*` ще не вживається — нумерація з 01): (01) wholesaler після логіну відкриває `/bookmarks-leads` → сторінка 404; (02) гість відкриває `/bookmarks-leads` → сторінка 404, не `/auth/signup`; (03) wholesaler відкриває `/saved-leads` → «My list» + `app-leads-list`. Page Objects: `pages/not-found/not-found.page.ts` (`getByRole('heading', { name: '404' })`, текст «Sorry, page not found», лінк «Back to home») і `pages/users-bookmarks/users-bookmarks.page.ts` (`h2` «My list», лінк «Back», `LeadsListSection` з `pages/shared-sections/leads-list/leads-list.section.ts:12`); логін через `LoginPage` (`pages/login/login.page.ts`) і `UserDataProvider.provideWholesalerUser()` як у `lead-feed-smoke.spec.ts:16-26`; у 404-тесті дочекатися відповіді `GET **/affiliations/code/bookmarks-leads` (not-found.component.ts:43-58 — до неї спінер). Subsystem Map за правилами їхнього репо (e2e-repo.md § Whose rules win where), коміт лише у `/dev-push`.

### Decisions
- «dist contains no chunk for the former page» (ticket.md:342) читаємо як «бандл не містить маршруту `bookmarks-leads`», а чанк `UsersBookmarksComponent` лишається — chose це over видалення компонента: Dmytro сам обумовив видалення тим, що «becomes unreachable afterwards» (ticket.md:138), а компонент досяжний через `saved-properties` / `saved-leads` (main.routes.ts:646-647, :654-655) і залишений рішенням гейту 2026-10-26 (research.md:63) · B зламав би дві живі сторінки; відступ від букви AC3 і від «one lazy chunk fewer» (ticket.md:45) записується у FE-IMPACT § AC3 так само, як r2 записав відступ по AC9.
- ★ AC3 — `verify·e2e`, не unit на таблиці маршрутів, як пропонувала панель — chose e2e over `★ unit`: 404 для старої URL бачить браузер (verify-design § One headline test: DOM спостережуваний → e2e), unit-рядок на `MAIN_ROUTES` лишається сабкритерієм і RED-спекою · B дав би ★ без доказу, що wildcard `**` справді ловить URL.
- Куди падає стара URL: без дочірнього збігу в `MAIN_ROUTES` роутер відкочується до `path: '**'` у `app-routing.module.ts:251` і рендерить `NotFoundComponent` на місці, URL лишається `/bookmarks-leads` (на відміну від `nonAdminGuard`, який веде на `/404` — non-admin.guard.ts:13); guard-и батьківського `''` (authGuard) для незбіглої гілки не виконуються, тому гість теж бачить 404, а не редирект на `/auth/signup` (auth.guard.ts:139) — це сабкритерій AC3*, не відкрите питання: так сьогодні поводиться будь-яка невідома URL.
- Сторінка 404 перевіряє перший сегмент як промокод (`GET /affiliations/code/bookmarks-leads`, not-found.component.ts:35-50) — у `stl-dev.affiliations` кода `bookmarks-leads` немає (count 0, 2026-10-26), тож редиректу на `/` не буде; e2e чекає цю відповідь, а не спінер.
- Жодного нового `data-testid` у `NotFoundComponent` / `UsersBookmarksComponent` — chose role/heading-локатори в Page Object over хук у FE: diff лишається видаленням 7 рядків + спека; обидва компоненти поза скоупом тікета · B додав би дотик до двох компонентів заради тесту.
- `dependency-hygiene` spec.md:112 («`/bookmarks-leads` … stays as is this round (user 2026-10-20)») — речення в блоці «Neighbouring pages keep rendering» застаріває, але поведінка вимоги не змінюється — chose ADDED нової вимоги в `dependency-hygiene` + MODIFIED у `header-saved-lists` over MODIFIED «Neighbouring pages keep rendering» (довелося б переписати 8 сценаріїв заради одного перехресного речення); це речення датоване r2 і читається як історія.
- Один spec-файл e2e на три тести, без `e2e to check` — chose це over включення `lead-feed-smoke`: видалення одного запису таблиці не змінює матчинг `/leads`; жоден існуючий тест не досягає `bookmarks-leads` / `saved-*` / `app-users-bookmarks` (факти e2e-скаута).

### Risks
- `main.routes.ts` і `main.routes.spec.ts` гарячі на origin/dev (ISTL-7710 preloading, ISTL-7691 lead-hub) → наш diff: видалення :634-641 і додавання describe наприкінці спеки; конфлікт можливий лише якщо dev торкнувся сусідніх рядків — зводиться в merge-коміті `merge-to-dev.sh`, rebase заборонений.
- NotFoundComponent показує спінер до відповіді `/affiliations/code/<code>` → e2e-тести 404 чекають саме відповідь (route wait), інакше `h2` «404» ще не в DOM.
- Збережений логін wholesaler у `.claude/browser/.state/` міг померти (ISTL-7706 r4) → перед verify пересохранити; e2e логіниться сам через `LoginPage`.
- `ilya-wholesaler@` міг бути в Game Mode (dev-db.md § Known dev data) → `/leads` редиректить на `/game-mode`; для цього плану не критично (сторінки `/bookmarks-leads` і `/saved-leads`), але `UI-LEAD-PAGE-03` рахує лише видимість `app-leads-list`, не картки.
- DB: `stl-dev.affiliations` без кода `bookmarks-leads` (count 0) — жоден сценарій не залежить від даних користувача; e2e нічого не пише.

### Measurement
measure: n/a — прибрано один запис таблиці маршрутів, жодного чанка не зникає (компонент спільний із `saved-*`); базлайн бандла проти origin/main Review перевіряє сам.

### BDD Scenarios + Spec map

Сценарії і spec map → work/ISTL-7711/scenarios.md

### Open questions (block implementation until answered)
- none — рішення продукту (Sergey Maystrenko 2026-10-26, research.md:63) закриває «Do not remove without confirmation» (ticket.md:290) і питання з r2; що лишити (`saved-*`, `UsersBookmarksComponent`) — там само. Відступ від букви «no chunk for the former page» випливає з того самого рішення і з умови Dmytro «becomes unreachable afterwards» (ticket.md:138) — записується у FE-IMPACT § AC3, не питається.

## Brief
- Orientation: `work/ISTL-7711/research.md` — `digest` = what the human approved at Research · `user-context` = standing decisions (останній запис 2026-10-26 — AC3 /bookmarks-leads прибрати).
- Binding rules: `.claude/rules/tdd-bdd.md` · `angular-conventions.md` · `typescript.md` · `async-signals.md` · `forms-data.md` · `naming-structure.md` · `measurement.md` (`*.routes.ts`) · `verify-design.md` · `e2e-repo.md` (e2e-worktree).

### Index
src/app/core/components/main/main.routes.ts:634-641 — route `bookmarks-leads` (nonAdminGuard, loadComponent UsersBookmarksComponent) — the ONLY reference to /bookmarks-leads in src/ (git grep)
src/app/core/components/main/main.routes.ts:642-657 — `saved-properties` and `saved-leads` routes → the same UsersBookmarksComponent (stay)
src/app/pages/users-bookmarks/users-bookmarks.component.ts — the component (stays, used by saved-*)
src/app/core/components/main/main.routes.spec.ts — route spec (dev changed it: hot)

### Тести поруч
### main.routes.ts:634-641 (`bookmarks-leads`, nonAdminGuard, UsersBookmarksComponent)
- Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7711/src/app/core/components/main/main.routes.spec.ts`
- No describe/it exercises `bookmarks-leads`. `grep 'bookmarks\|saved-'` in the spec returns nothing.
- Reusable harness, currently hardwired to `lead-hub`:
  - `main.routes.spec.ts:21-26` `leadHubRoute()` finds the child by `path === 'lead-hub'` and throws if missing.
  - `main.routes.spec.ts:28-50` `runLeadHubGuard(credentials)` runs `route.canActivate[0]` in `TestBed.runInInjectionContext`.
  - `main.routes.spec.ts:17-19` `UserStoreFake` (`user: () => IUser | null`), a typed subset, not `any`.
  - `main.routes.spec.ts:32-34` `Pick<AuthService,'authReady'>` fake.
  - `main.routes.spec.ts:37` `provideRouter([])`.
- Existing describes that pin lead-hub behavior:
  - `main.routes.spec.ts:52` Requirement: QualityHub route gated by leads_create.
  - `main.routes.spec.ts:56` given lead-hub declared → data is `{credential:'leads_create', credentialRedirect:'/leads'}`.
  - `main.routes.spec.ts:65` given client without leads_create → `serializeUrl(result)` is `/leads` (`:68`).
  - `main.routes.spec.ts:73` given leads_create → guard returns `true` (`:76`).

### main.routes.ts:642-657 (`saved-properties`, `saved-leads` → UsersBookmarksComponent)
- Spec: `main.routes.spec.ts` (same file as above). No describe/it covers either route.
- Lazy `import('src/app/pages/users-bookmarks/users-bookmarks.component')` at `main.routes.ts:646-647` and `:654-655`.
- Consumers of these URLs in src, not unit-tested by this spec:
  - `src/app/pages/leads/leads-list/leads-list.component.ts:1200-1201` (reads `route.snapshot.url[0].path`)
  - `src/app/shared/components/lead-components/lead-first-line-old/lead-first-line-old.component.ts:65-66`, `:172`
  - `src/app/core/components/header/header-likes/header-likes.component.html:2` and `header-new/header-likes/header-likes.component.html:2` (routerLink)

### src/app/pages/users-bookmarks/users-bookmarks.component.ts:13 (`UsersBookmarksComponent`, empty class body)
- Spec: none. `ls-files src/app/pages/users-bookmarks/*` lists only `.ts`, `.html`, `.scss`.
- The component has no logic; the template is `users-bookmarks.component.html` and styles are `users-bookmarks.component.scss`.

### Living specs citing spec files
- `main.routes.spec.ts` is cited by `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/lead-hub-filters/spec.md:145` (provenance line, ISTL-7691).
- No living spec cites `users-bookmarks` or the bookmarks/saved routes.

### Summary
- The only `bookmarks-leads` reference in src is `main.routes.ts:635`. No unit spec pins it, and no spec pins `saved-*` routes either.
- `main.routes.spec.ts` is the only route spec and the guard harness there is reusable, but it has no fixture for route lookup by a different path.

**Result: no UI test reaches `bookmarks-leads`, `saved-leads`, `saved-properties`, or `app-users-bookmarks`.** The only related coverage is a lead-feed page object that the bookmarks page renders as a child.

**FE chain (read-only)**
- `src/app/core/components/main/main.routes.ts:634-657`: `bookmarks-leads`, `saved-properties`, `saved-leads` all load `UsersBookmarksComponent`.
- `src/app/pages/users-bookmarks/users-bookmarks.component.ts:7`: selector `app-users-bookmarks`.
- `src/app/pages/users-bookmarks/users-bookmarks.component.html:2-6`: `a` "Back" (routerLink `/leads`), `h2` "My list", `<app-bookmarks />`. No `data-testid` anywhere in the template.
- `src/app/shared/components/bookmarks/bookmarks.component.ts:7,14-21`: selector `app-bookmarks`, `leadListOptions` = `{ showFilters: false, filters: { bookmark: true } }`.
- `src/app/shared/components/bookmarks/bookmarks.component.html:1`: renders `app-leads-list`.
- `src/app/core/components/header/header-likes/header-likes.component.html:2` and `src/app/core/components/header-new/header-likes/header-likes.component.html:2`: link to `/saved-properties` or `/saved-leads`.

**Page Objects**
- `app-users-bookmarks`, `app-bookmarks`, "My list", "Back", and the saved-route links: no test reaches them.
- `app-leads-list` (rendered inside `app-bookmarks`): `pages/shared-sections/leads-list/leads-list.section.ts:12`, locator `app-leads-list`. Its children are `div.leads2` (`:16`), `app-search-filters>section` (`:14`), and `app-guarantee-bonner>div` (`:15`).
- `app-lead-card`: `pages/shared-sections/leads-list/leads.section.ts:11` (count) and `:15` (first card).
- Header likes link: no test reaches it.

**UI specs that use the leads-list Page Object (none navigate to the bookmark route)**
- `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts` (home page feed).
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts` (`/get-leads` feed).
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts` (feed plus checkout).
- Behaviour today on the bookmark route: no spec pins it.

**Test-id vocabulary** (`scripts/test-id-registry.json`)
- `:8` `LEAD`, `:14` `LEAD_SAVED_FILTER`, `:26` `LEADFEED`. No bookmark or saved-lead domain exists.
- `data/admin-credentials.ts:17` has `BookmarksList = 'bookmarks_list'`. This is a credential role, not a UI id.

**API clients**
- No bookmark request builder exists. The only `bookmark` hit in `utils/clients/**` is `utils/clients/http/ispeedtolead/routes/api/leads/requests.ts:81` (`bookmark?: boolean` list filter).
- `utils/clients/http/ispeedtolead/routes/api/user-filters/user-filters.ts:92` (GET `/api/user_filters/user`), `:129` (POST create), `:145` (PATCH), `:153` (DELETE). Body types are in `user-filters/requests.ts:27` (create) and `:38` (update). These are saved searches, not the bookmarks list. I did not compare their body fields.
