**Capability: route-preloading** (spec: `.claude/specs/route-preloading/spec.md` · _new_)
Already true (living spec — gate context, not re-certified): none — new capability. `app-routing.module.ts:262` runs `NoPreloading`; the existing `FlagBasedPreloadingStrategy` (`flag-based-preloading.strategy.ts:6-12`) loads `data.preload === true` routes but is wired nowhere (0 references).
Also touches: bundle-budgets — the directive adds ≈ 2–3 KB to the initial chunk; no requirement of that spec changes (initial stays far under 2500kb).

## ADDED Requirements
### Requirement: Tiered flag preloading
The router preloading strategy SHALL preload only lazy routes whose `data.preload` is `1` or `2`, loading every tier-1 route before any tier-2 route, with at most two route loads (each `loadChildren`/`loadComponent` call, however many chunk files it fetches) in flight at a time across the whole strategy; a route without a numeric flag (absent, `true`, `0`, a string) is never preloaded.
#### Scenario: Unflagged and legacy-flagged routes are skipped
- Given routes offered with `data.preload` absent, `true`, `0` and `'1'` · When the strategy is asked to preload them and the idle callback fires · Then none of their `load` functions is called and each returned observable completes at once
#### Scenario: Tier 1 loads before tier 2
- Given one pass offers routes with tiers `2, 1, 2, 1` on a 4g connection · When the idle callback fires · Then the two tier-1 loads start first and the first tier-2 load starts only after a tier-1 load completes
#### Scenario: At most two loads in flight
- Given three tier-1 routes whose loads are still pending · When the idle callback fires · Then exactly two `load` functions have been called, and the third is called only when one of the two completes
#### Scenario: A preloaded route is not loaded twice
- Given a tier-1 route whose load has started · When the strategy is offered the same route again (next navigation pass) or `preloadRoute` is called for it · Then `load` is not called a second time

### Requirement: Idle start
The strategy SHALL start the queued loads only after the browser reports idle, no later than `IDLE_TIMEOUT_MS` (5 s) after the first route of a pass was queued, using `runWhenIdle` (timer fallback where `requestIdleCallback` is missing), AND only once the app has no in-flight HttpClient request — waiting for that at most `HTTP_QUIET_CAP_MS` (10 s) after idle.
#### Scenario: Nothing loads before idle
- Given two tier-1 routes offered on a 4g connection and `requestIdleCallback` stubbed to capture its callback with `{ timeout: 5000 }` · When no idle callback has fired · Then no `load` has been called · When the captured idle callback fires · Then both loads start

#### Scenario: Loads wait for in-flight HTTP requests to settle
- Given two tier-1 routes offered on a 4g connection, one HttpClient request in flight, and the idle callback fired · When the request is still pending · Then no `load` has been called · When the request completes · Then both loads start
#### Scenario: Loads start anyway after the HTTP-quiet cap
- Given a tier-1 route offered, the idle callback fired and an HttpClient request that never completes · When `HTTP_QUIET_CAP_MS` (10 s) elapses on fake timers · Then the `load` is called

### Requirement: Network-aware preloading
The strategy SHALL not preload at all when `navigator.connection.saveData` is true or `effectiveType` is `slow-2g` or `2g`, SHALL preload tier 1 only on `3g`, and SHALL preload both tiers on `4g` or when the Connection API is absent.
#### Scenario: Data Saver or 2g skips everything
- Given a connection with `saveData: true` (and, as a second case, `effectiveType: '2g'` / `'slow-2g'`) · When tier-1 and tier-2 routes are offered and idle fires · Then no `load` is called and every returned observable completes immediately
#### Scenario: 3g loads tier 1 only
- Given `effectiveType: '3g'` · When a tier-1 and a tier-2 route are offered and idle fires · Then only the tier-1 `load` is called; the tier-2 observable completes without loading
#### Scenario: 4g or no Connection API loads both tiers
- Given `effectiveType: '4g'` (and, as a second case, `navigator.connection` undefined) · When a tier-1 and a tier-2 route are offered and idle fires · Then both `load` functions are called
#### Scenario: Data Saver on the feed makes zero background requests
- Given a wholesaler whose browser reports `navigator.connection.saveData = true` (init script) · When they log in, land on `/leads` and 8 s pass after `load` · Then no same-origin `*.js` request is issued after `load`, and the feed still renders its first lead card

### Requirement: Role-gated admin preloading
The strategy SHALL preload a route carrying `data.roles` that includes `'admin'` only when `UserStore.isAdmin()` is true; for an admin such a route takes its `data.preload` tier like any other.
#### Scenario: Non-admin never loads an admin-marked route
- Given `isAdmin()` is false and a route with `data: { preload: 1, roles: ['admin'] }` · When it is offered and idle fires · Then its `load` is not called and the observable completes immediately
#### Scenario: Admin loads admin-marked routes in tier order
- Given `isAdmin()` is true, one admin tier-1 route and one plain tier-2 route · When idle fires · Then the admin route's `load` is called before the tier-2 load
#### Scenario: Admin's preloaded Users page opens without a chunk request
- Given an admin logged in on `/leads` whose background preload burst has finished (no same-origin `*.js` request for 2 s after at least one was seen) · When they click the sidebar item «Users → All» · Then the URL becomes `/users`, the users table renders, and no same-origin `*.js` request is issued between the click and the render

### Requirement: Guests preload nothing
The strategy SHALL load nothing while no user is signed in (`UserStore` holds no user); routes it skipped stay unloaded, so the router offers them again on the next navigation pass after sign-in.
#### Scenario: No signed-in user, nothing is loaded
- Given `UserStore` with no user and tier-1/tier-2 routes offered on 4g · When idle fires · Then no `load` is called and every returned observable completes at once · When a user signs in and the same routes are offered again in the next pass and idle fires · Then the tier-1 loads start
#### Scenario: Guest on the login page downloads no route chunks in the background
- Given a guest with an empty HTTP cache · When they open `/auth/login` and 8 s pass after the form is visible · Then no request for a route chunk the login page does not itself use is issued (compared against the same page with preloading out of the picture — Data Saver run), and no request goes to `cdn.syncfusion.com`

### Requirement: Background preloading on the leads feed
After start on `/leads` the app SHALL, for a regular user, request only the tier-1/tier-2 chunks in the background — beginning once the browser is idle and no HttpClient request is in flight (capped at 10 s), at most two at a time, totalling at most about 1 MB — without running any route guard or resolver (the preloader calls only `loadChildren` / `loadComponent`, `_router_module-chunk.mjs:1085-1105`).
#### Scenario: Regular user's background traffic on the feed
- Given a wholesaler with an empty HTTP cache · When they log in and land on `/leads` · Then every background route-chunk request starts only after the feed's own HttpClient requests have settled (fix round 5 — user: «Поправити тест»), the URL stays `/leads` throughout (no guard redirect) and the console shows no new error
#### Scenario: Background chunk weight fits the AC1 budget
- Given the production build of the worktree with named chunks (`npm run build:stats`) · When the lazy JS chunks reachable from the non-admin flagged routes (`my-leads`, `profile`, `saved-leads`, `packages`, `auto-match`, properties tier 2) are summed as gzip transfer size, excluding chunks already in the initial bundle AND in the `/leads` closure the user already has · Then the total is at most 1 MB gzip (no floor — verify gate 2026-10-14) — above 1 MB, tier 2 is removed in this round (plan gate 2026-10-14) and the flag inventory updated
#### Scenario: Flag inventory matches the tier lists
- Given the worktree after the change · When `grep -rn "preload:" src/app` and `grep -rn "preload: true" src/app` run · Then the first lists exactly: main.routes `leads 1`, `my-leads 1`, `profile 1`, `saved-leads 1`, `packages 2`, `auto-match 2`, `dashboard 1 + roles admin`, `lead-hub 1 + roles admin`, `users 1 + roles admin`; `properties-routing.module.ts` `2`; `pages-routing.module.ts` `properties 2` — and the second returns 0 hits
#### Scenario: Preloading does not regress the feed's own load
- Given `work/ISTL-7710/perf/before` taken on the untouched tree · When `perf.sh ISTL-7710 after` and `compare` run · Then `compare.md` shows the initial bundle unchanged (≤ +5 KB), `/leads` LCP and TBT for wholesaler and admin within noise (±15 %), and guest `/auth/login` unchanged on every module

### Requirement: Preloader survives a failed chunk load
The strategy SHALL swallow an error from a chunk load so that the remaining queued loads and later navigation passes still run.
#### Scenario: One failing load does not stop the queue
- Given two tier-1 routes where the first `load` errors · When idle fires · Then the first observable completes without error, the second `load` is still called, and the strategy accepts a new pass afterwards

### Requirement: Preloaded route transition needs no JS request
Navigating from `/leads` to a tier-1 route after the background preload finished SHALL issue no JavaScript chunk request.
#### Scenario: Leads to MyCRM without a chunk request
- Given a wholesaler on `/leads` whose background preload burst has finished (at least one same-origin `*.js` request seen after `load`, then none for 2 s) · When they click the sidebar item «MyCRM» · Then the URL becomes `/my-leads`, the MyCRM page content renders, and no same-origin `*.js` request is issued between the click and the render

### Requirement: Kanban code and theme load only with the board view
The MyCRM board (Syncfusion Kanban) SHALL be split out of the `my-leads` chunk behind `@defer (when currentViewType() === 'board')`, and its theme stylesheet (`cdn.syncfusion.com/…/tailwind3.css`) SHALL be appended only when the Kanban component is created — never when a chunk is merely loaded.
#### Scenario: Preloading MyCRM fetches no Syncfusion theme
- Given a wholesaler on `/leads` whose background preload burst has finished · When 2 s pass with no further chunk request · Then no request to `cdn.syncfusion.com` has been issued
#### Scenario: Board view loads the Kanban and its theme once
- Given a wholesaler on `/my-leads` in list view with at least one order · When they switch to the board view · Then a same-origin chunk request and one `cdn.syncfusion.com/…/tailwind3.css` request are issued and the board renders its columns · When they switch to list and back to board · Then no second theme request is issued
#### Scenario: The my-leads chunk carries no Syncfusion code
- Given the production build with named chunks (`npm run build:stats`) · When the static-import closure of `my-leads.module` is listed · Then no `@syncfusion/*` input is in it, and the Kanban lives in a separate deferred chunk

### Requirement: Preload on intent
A `routerLink` inside the shell navigation (sidebar, sidebar submenu, header) SHALL, on `pointerenter` or `focus`, load the chunk of the first not-yet-loaded lazy route on its target path, once per route; it SHALL load nothing when the link has no target, when no route matches, when the route is already loaded, or when Data Saver / 2g is reported.
#### Scenario: Hover loads the chunk before the click, once
- Given a wholesaler on `/leads` and a sidebar item that is a `routerLink` and whose route carries no preload flag («DealSpeed», or «Coupon Club» for a non-member — «Auto Coupon Club» for a member is a `div role=button` with no `routerLink`, a recorded exception, verify gate 2026-10-14) · When the pointer enters the item · Then a same-origin `*.js` request is issued within 2 s, before any click · When the pointer leaves and enters again · Then no further `*.js` request is issued within 2 s · When the item is clicked · Then the URL changes to the item's route and no `*.js` request is issued between the click and the render
#### Scenario: Hover under Data Saver loads nothing
- Given the same user with `navigator.connection.saveData = true` · When the pointer enters that item · Then no same-origin `*.js` request is issued within 2 s
#### Scenario: Keyboard focus triggers the same preload
- Given a wholesaler on `/leads` · When Tab is pressed until that sidebar link is `document.activeElement` · Then a same-origin `*.js` request is issued within 2 s, before any Enter or click
#### Scenario: Directive forwards pointerenter and focus to the strategy
- Given a host template `<a routerLink="/foo/1">` under an `ActivatedRoute` whose `routeConfig.children` holds `{ path: 'foo/:id', loadComponent }` and `{ path: 'bar', loadChildren }` · When `pointerenter` is dispatched on the anchor · Then `preloadRoute` is called once with the `foo/:id` route object · When `focus` is dispatched · Then it is called again with the same route
#### Scenario: Directive stays silent without a target
- Given `<a [routerLink]="null">` (a parent menu item) and, as a second case, `<a routerLink="/nowhere">` with no matching route · When `pointerenter` is dispatched · Then `preloadRoute` is not called
#### Scenario: Matcher picks the first unloaded lazy route on the path
- Given routes `[{ path: '' }, { path: 'profile', loadChildren }, { path: 'leads/details/:id', loadChildren }, { path: '**', loadComponent }]` · When `matchRoute` is asked for `/profile/integrations`, `/leads/details/42`, `/leads` and `/https:/x` · Then it returns `profile`, `leads/details/:id`, `null` and `null` respectively — the empty and `**` paths never match
#### Scenario: preloadRoute honours the network gate but not the tier gate
- Given a route recorded in the registry without any flag · When `preloadRoute` is called under `effectiveType: '3g'` · Then its `load` is called at once (no idle wait) · When it is called under `saveData: true` for another recorded route · Then `load` is not called · When it is called for a route the preloader never offered (already loaded) · Then nothing happens

## Spec map
Route per scenario; `unit` rows go RED at step 4.

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Idle start · Loads wait for in-flight HTTP requests to settle | AC1 — verify gate 2026-10-14: start after the feed's requests | unit | `flag-based-preloading.strategy.spec.ts` (service) | no `load` while a request is pending; both after it completes | `src/app/core/preloading/**` |
| Idle start · Loads start anyway after the HTTP-quiet cap | AC1 — verify gate 2026-10-14 | unit | `flag-based-preloading.strategy.spec.ts` (service) | fake timers: `load` called after 10 s | `src/app/core/preloading/**` |
| Guests preload nothing · No signed-in user, nothing is loaded | AC1 — verify gate 2026-10-14: guests downloaded ~170 chunks | unit | `flag-based-preloading.strategy.spec.ts` (service) | no `load` without a user; tier-1 loads on the next pass after sign-in | `src/app/core/preloading/**`, `src/app/core/store/user.store.ts` |
| Guests preload nothing · Guest on the login page downloads no route chunks in the background | AC1 — verify gate 2026-10-14 | verify·e2e | `new UI-LEADFEED-PERF-13` · `pages/login/login.page.ts` + network-recorder helper | no route-chunk request beyond the Data Saver baseline for 8 s; 0 `cdn.syncfusion.com` | `src/app/core/preloading/**` |
| Kanban code and theme load only with the board view · Preloading MyCRM fetches no Syncfusion theme | AC1 — verify gate 2026-10-14: +467 KB CSS on every route | verify·e2e | `UI-LEADFEED-PERF-10` (extend: after the burst, 0 `cdn.syncfusion.com`) | 0 requests to `cdn.syncfusion.com` | `src/app/pages/my-leads/order-kanban/**`, `src/app/pages/my-leads/my-leads.component.*` |
| Kanban code and theme load only with the board view · Board view loads the Kanban and its theme once | AC1 · user — verify gate 2026-10-14: @defer Kanban | verify·manual | running app @ `/my-leads` → Board — not e2e: the suite has no fixture giving its user an order without a payment or a shared-data write (user, verify gate 2026-10-14) | chunk + 1 theme request on first board switch; none on the second; columns render | `src/app/pages/my-leads/order-kanban/**`, `src/app/pages/my-leads/my-leads.component.*` |
| Kanban code and theme load only with the board view · The my-leads chunk carries no Syncfusion code | AC1 · user — verify gate 2026-10-14: @defer Kanban | check | `npm run build:stats` → `stats.json`: inputs of the `my-leads.module` static closure | 0 `@syncfusion/*` inputs; Kanban in its own chunk | `src/app/pages/my-leads/**` |
| Background preloading on the leads feed · Regular user's background traffic on the feed | AC1 | ★ verify·e2e | `new UI-LEADFEED-PERF-07` · `pages/login/login.page.ts`, `pages/lead-feed/leads-feed.page.ts` + network-recorder helper | same-origin `*.js` requests after `load`: first after lead card visible, URL stays `/leads`, no console error — bytes and per-request in-flight are NOT asserted on the dev serve (≤ 2 route loads is unit-proven, verify gate 2026-10-14) | `src/app/core/preloading/**`, `src/app/app-routing.module.ts`, `src/app/core/components/main/main.routes.ts` |
| Tiered flag preloading · Unflagged and legacy-flagged routes are skipped | AC1 | unit | `src/app/core/preloading/flag-based-preloading.strategy.spec.ts` (service) | `load` never called; observable completes | `src/app/core/preloading/**` |
| Tiered flag preloading · Tier 1 loads before tier 2 | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | call order of `load` fakes | `src/app/core/preloading/**` |
| Tiered flag preloading · At most two loads in flight | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | 2 calls, 3rd after a Subject completes | `src/app/core/preloading/**` |
| Tiered flag preloading · A preloaded route is not loaded twice | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | `load` called once across re-offer + `preloadRoute` | `src/app/core/preloading/**` |
| Idle start · Nothing loads before idle | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | stubbed `requestIdleCallback` (`{ timeout: 5000 }`), loads start on its callback | `src/app/core/preloading/**`, `src/app/shared/utils/run-when-idle/**` |
| Network-aware preloading · Data Saver or 2g skips everything | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | DOCUMENT stub `connection`; no `load` | `src/app/core/preloading/**` |
| Network-aware preloading · 3g loads tier 1 only | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | tier-1 `load` only | `src/app/core/preloading/**` |
| Network-aware preloading · 4g or no Connection API loads both tiers | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | both `load`s called (positive control) | `src/app/core/preloading/**` |
| Network-aware preloading · Data Saver on the feed makes zero background requests | AC1 | verify·e2e | `new UI-LEADFEED-PERF-08` · `pages/lead-feed/leads-feed.page.ts` + init script `navigator.connection` | 0 same-origin `*.js` after `load` for 8 s; feed renders | `src/app/core/preloading/**` |
| Network-aware preloading · DevTools «Slow 3G» preset also makes zero requests | AC1 | verify·manual | running app, DevTools Network «Slow 3G» (reports `slow-2g`) | Network panel: no chunk after idle | `src/app/core/preloading/**` |
| Role-gated admin preloading · Non-admin never loads an admin-marked route | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | `UserStore` stub `isAdmin: signal(false)`; no `load` | `src/app/core/preloading/**`, `src/app/core/store/user.store.ts` |
| Role-gated admin preloading · Admin loads admin-marked routes in tier order | AC1 | unit | `flag-based-preloading.strategy.spec.ts` (service) | `isAdmin: signal(true)`; admin `load` before tier-2 | `src/app/core/preloading/**`, `src/app/core/store/user.store.ts` |
| Role-gated admin preloading · Admin's preloaded Users page opens without a chunk request | AC1 | verify·e2e | `new UI-LEADFEED-PERF-09` · `pages/main-menu/main.menu.ts`, `pages/users/users.page.ts` (admin login `provideAdminWholesalerUser`; local account may be absent → hand-driven as `ilya-admin@`) | no same-origin `*.js` between click and `/users` render | `src/app/core/preloading/**`, `src/app/core/components/main/main.routes.ts` |
| Background preloading on the leads feed · Background chunk weight fits the AC1 budget | AC1 — plan gate 2026-10-14: bytes from the prod build, not the dev serve | check | `npm run build:stats` in the worktree → gzip sum of the flagged non-admin routes' lazy chunks from `stats.json`, minus the initial bundle and the `/leads` closure (verify gate 2026-10-14) | 0.5 MB ≤ Σgz ≤ 1 MB; > 1 MB → drop tier 2 | `src/app/core/components/main/main.routes.ts`, `src/app/modules/properties/**-routing.module.ts` |
| Background preloading on the leads feed · Flag inventory matches the tier lists | AC1* — our tier lists, decided at this gate | check | `grep -rn "preload:" src/app` · `grep -rn "preload: true" src/app` | exact 11-route list · 0 hits | `src/app/core/components/main/main.routes.ts`, `src/app/modules/properties/**-routing.module.ts` |
| Preloader survives a failed chunk load · One failing load does not stop the queue | AC1 · own — a thrown load kills the app-wide RouterPreloader subscription | unit | `flag-based-preloading.strategy.spec.ts` (service) | erroring `load` → complete, 2nd `load` still called | `src/app/core/preloading/**` |
| Background preloading on the leads feed · Preloading does not regress the feed's own load | AC1 · own — TBT/LCP regression guard for the idle-time work | check | `bash .claude/scripts/perf/perf.sh ISTL-7710 compare` → `work/ISTL-7710/perf/compare.md` | initial ≤ +5 KB; /leads LCP·TBT within ±15 %; guest control unchanged | `*` |
| Preloaded route transition needs no JS request · Leads to MyCRM without a chunk request | AC2 | ★ verify·e2e | `new UI-LEADFEED-PERF-10` · `pages/main-menu/main.menu.ts` (`navigateTo('MyCRM')`) | burst finished → click → `/my-leads` rendered, 0 same-origin `*.js` | `src/app/core/preloading/**`, `src/app/core/components/main/main.routes.ts` |
| Preload on intent · Hover loads the chunk before the click, once | AC3 | ★ verify·e2e | `new UI-LEADFEED-PERF-11` · `pages/main-menu/main.menu.ts` (a `routerLink` item: «DealSpeed» / «Coupon Club» for a non-member — verify gate 2026-10-14) | hover → `*.js` ≤ 2 s; re-hover → none in 2 s; click → URL change, no `*.js` | `src/app/shared/directives/preload-on-intent.*`, `src/app/core/preloading/**`, `src/app/core/components/sidebar/**` |
| Preload on intent · Hover under Data Saver loads nothing | AC3 | verify·e2e | `UI-LEADFEED-PERF-08` (same test, second step) | no `*.js` within 2 s of hover | `src/app/shared/directives/preload-on-intent.*`, `src/app/core/preloading/**` |
| Preload on intent · Directive forwards pointerenter and focus to the strategy | AC3 | unit | `src/app/shared/directives/preload-on-intent.directive.spec.ts` (directive) | `preloadRoute` called with the `foo/:id` Route on each event | `src/app/shared/directives/preload-on-intent.*` |
| Preload on intent · Directive stays silent without a target | AC3 | unit | `preload-on-intent.directive.spec.ts` (directive) | `preloadRoute` not called for `null` / unmatched | `src/app/shared/directives/preload-on-intent.*` |
| Preload on intent · Matcher picks the first unloaded lazy route on the path | AC3 | unit | `src/app/core/preloading/match-route.spec.ts` (function) | return values for 4 URLs | `src/app/core/preloading/**` |
| Preload on intent · preloadRoute honours the network gate but not the tier gate | AC3 | unit | `flag-based-preloading.strategy.spec.ts` (service) | immediate `load` on 3g; none on saveData; no-op for unregistered | `src/app/core/preloading/**` |
| Preload on intent · Keyboard focus triggers the same preload | AC4 | ★ verify·e2e | `new UI-LEADFEED-PERF-12` · `pages/main-menu/main.menu.ts` + `page.keyboard.press('Tab')` loop | `document.activeElement` = the link → `*.js` ≤ 2 s, no click | `src/app/shared/directives/preload-on-intent.*`, `src/app/core/components/sidebar/**` |
| Preload on intent · AXE reports no new errors on the shell navigation | AC4 | verify·manual | running app @ `/leads`, sidebar + header focus path (axe is in neither repo; the diff adds no DOM/ARIA, only listeners) | focus ring visible, tab order unchanged, a11y pass of the shell clean | `src/app/shared/directives/preload-on-intent.*`, `src/app/core/components/{sidebar,sidebar-submenu,header-new}/**` |
| Lint and unit suite green, strategy spec present | AC6 | ★ check | `bash .claude/scripts/fe-check.sh ISTL-7710 lint suite` + `ls src/app/core/preloading/flag-based-preloading.strategy.spec.ts` | `RESULT: PASS` · file exists — not e2e: no browser sees lint/test output | `*` |
| Shell navigation still works with the directive attached | own — regression of existing menu/header journeys (`e2e.sh run affected`) | verify·e2e | existing `UI-LEADFEED-FLOW-01`, `UI-LOGIN-FLOW-01`, `UI-COUPON_CLUB-FLOW-01`, `UI-AUTOMATCH-FLOW-01` | green, unchanged | `src/app/core/components/{sidebar,sidebar-submenu,header-new,header/header-premium,header/head-premium-days-left}/**` |

AC5 has no rows this round (fate: later — team-lead decision). 16 scenarios routed `unit` → the Specs step runs.
