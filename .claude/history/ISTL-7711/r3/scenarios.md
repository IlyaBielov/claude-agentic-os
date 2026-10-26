**Capability: dependency-hygiene** (spec: `.claude/specs/dependency-hygiene/spec.md`)
Already true (living spec — gate context, not re-certified): 10 вимог раундів 1–2 — мертві файли прибрано, пакети й тулінг оновлено, firebase 12, сусідні сторінки рендеряться; spec.md:112 ще каже, що `/bookmarks-leads` «stays as is this round» (r2).

## ADDED Requirements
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

**Capability: header-saved-lists** (spec: `.claude/specs/header-saved-lists/spec.md`)
Already true (living spec — gate context, not re-certified): іконка, слот і приховування entry для admin у хедері (ISTL-7381/7400); сторінки `/saved-leads`, `/saved-properties` недоступні admin (редирект на `/404`).

## MODIFIED Requirements
### Requirement: Saved-lists pages inaccessible to admin
The saved-lists page routes (`/saved-leads`, `/saved-properties`) SHALL redirect a user with role `admin` to the 404 page instead of activating; `/bookmarks-leads` is no longer a route and lands every visitor on the wildcard 404 page.
_Was: the list named `/bookmarks-leads` as a third saved-lists route guarded by `nonAdminGuard`; ISTL-7711 r3 removed that route (product: Sergey Maystrenko 2026-10-26, Datadog RUM 0 views/30 days)._

#### Scenario: Admin direct navigation is blocked
- Given a signed-in user with role `admin`
- When they navigate directly to `/saved-leads` by URL
- Then the route does not activate and they land on `/404`

#### Scenario: Non-admin navigation is unaffected
- Given a signed-in user with role `wholesaler` (or `buyer`)
- When they navigate to `/saved-leads` (`/saved-properties`)
- Then the bookmarks page activates as it does today

#### Scenario: Saved leads page still renders after the route removal
- Given `ilya-wholesaler@` залогінений · When він відкриває `/saved-leads` · Then сторінка активується: кнопка «Back», заголовок «My list» і `app-leads-list` видимі, консоль без помилок

## Spec map
Also touches: partnership-manager-banner — сценарій «Not rendered for a host that does not opt in» (spec.md:26) називає `/bookmarks-leads` серед хостів-прикладів; поведінка банера не змінюється, хост просто зникає, жодна вимога не модифікується.
Also touches: lead-hub-filters — `main.routes.spec.ts` цитується його provenance (spec.md:145); блок lead-hub у спеці (:52-79) не змінюється, додається окремий describe; жодна вимога не модифікується.

### e2e to check: none
(жоден спек у `tests/ISTL/UI/**` не досягає `bookmarks-leads`, `saved-leads`, `saved-properties`, `app-users-bookmarks` чи `app-bookmarks` — факт e2e-скаута; `lead-feed-smoke` лише ділить shell і не торкається видаленого запису.)

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Dead route bookmarks-leads is gone · Old URL lands on the 404 page | AC3 | ★ verify·e2e | `new UI-LEAD-PAGE-01` · `pages/not-found/not-found.page.ts` (new) + `pages/login/login.page.ts` | login as wholesaler → `page.goto('/bookmarks-leads')` → wait `GET **/affiliations/code/bookmarks-leads` → heading «404» + «Sorry, page not found» visible, `toHaveURL(/\/bookmarks-leads$/)`, no console error | `src/app/core/components/main/main.routes.ts`, `src/app/app-routing.module.ts`, `src/app/shared/components/not-found/**` |
| Dead route bookmarks-leads is gone · Route table has no bookmarks-leads entry | AC3* — доказ на таблиці маршрутів, RED до зміни | unit | `src/app/core/components/main/main.routes.spec.ts` (new describe `Requirement: Dead route bookmarks-leads is gone`) | `mainChild('bookmarks-leads')` → `toBeUndefined()`; `mainChild('saved-leads')`/`('saved-properties')` defined, `canActivate` `toContain(nonAdminGuard)` | `src/app/core/components/main/main.routes.ts`, `src/app/core/guards/non-admin.guard.ts` |
| Dead route bookmarks-leads is gone · Guest on the old URL sees the 404 page too | AC3* — наше читання: для гостя стара URL поводиться як будь-яка невідома, без редиректу на signup (auth.guard.ts:139 більше не досягається) | verify·e2e | `new UI-LEAD-PAGE-02` · `pages/not-found/not-found.page.ts` | fresh context, no login → `page.goto('/bookmarks-leads')` → heading «404» visible, URL not `/auth/signup`, stays `/bookmarks-leads` | `src/app/core/components/main/main.routes.ts`, `src/app/app-routing.module.ts`, `src/app/core/guards/auth.guard.ts` |
| Dead route bookmarks-leads is gone · Bundle carries no route string and keeps the shared page chunk | AC3* — «no chunk for the former page» читаємо як «бандл без маршруту», чанк спільний із saved-* (Decision 1) | check | `npm run build:prod` + `grep -l 'bookmarks-leads' dist/stl/browser/*.js` + `grep -l 'bookmarks__title' dist/stl/browser/*.js` | build exit 0; перший grep → 0 файлів; другий → рівно 1 файл — not e2e: вміст dist не бачить браузер | `src/app/core/components/main/main.routes.ts`, `src/app/pages/users-bookmarks/**` |
| Dead route bookmarks-leads is gone · Source has no live reference | AC3 · own — правило тікета ticket.md:338 (grep без spec) застосоване до маршруту | check | `grep -rn 'bookmarks-leads' src --exclude='*.spec.ts'` | 0 рядків | `src/**` |
| Saved-lists pages inaccessible to admin · Saved leads page still renders after the route removal | AC3 · own — сусідній маршрут на тому ж компоненті не повинен постраждати (позитивний контроль у тому ж прогоні) | verify·e2e | `new UI-LEAD-PAGE-03` · `pages/users-bookmarks/users-bookmarks.page.ts` (new) + `pages/shared-sections/leads-list/leads-list.section.ts:12` | login as wholesaler → `page.goto('/saved-leads')` → «Back» link, heading «My list», `app-leads-list` visible, no console error | `src/app/core/components/main/main.routes.ts`, `src/app/pages/users-bookmarks/**`, `src/app/shared/components/bookmarks/**` |
| Saved-lists pages inaccessible to admin · Admin direct navigation is blocked | AC3 · own — `nonAdminGuard` на `saved-*` лишається після видалення сусіда | unit | `src/app/core/components/main/main.routes.spec.ts` (same describe, `Scenario: Route table has no bookmarks-leads entry`, assertion on `canActivate`) | `saved-leads` and `saved-properties` `canActivate` `toContain(nonAdminGuard)` | `src/app/core/components/main/main.routes.ts`, `src/app/core/guards/non-admin.guard.ts` |
