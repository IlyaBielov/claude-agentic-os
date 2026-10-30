# Capability: Route preloading
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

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

_Provenance:_ ISTL-7710 · `flag-based-preloading.strategy.spec.ts` · unit

### Requirement: Idle start
The strategy SHALL start the queued loads only after the browser reports idle, no later than `IDLE_TIMEOUT_MS` (5 s) after the first route of a pass was queued, using `runWhenIdle` (timer fallback where `requestIdleCallback` is missing), AND only once the app has no in-flight HttpClient request — waiting for that at most `HTTP_QUIET_CAP_MS` (10 s) after idle.

#### Scenario: Nothing loads before idle
- Given two tier-1 routes offered on a 4g connection and `requestIdleCallback` stubbed to capture its callback with `{ timeout: 5000 }` · When no idle callback has fired · Then no `load` has been called · When the captured idle callback fires · Then both loads start

#### Scenario: Loads wait for in-flight HTTP requests to settle
- Given two tier-1 routes offered on a 4g connection, one HttpClient request in flight, and the idle callback fired · When the request is still pending · Then no `load` has been called · When the request completes · Then both loads start

#### Scenario: Loads start anyway after the HTTP-quiet cap
- Given a tier-1 route offered, the idle callback fired and an HttpClient request that never completes · When `HTTP_QUIET_CAP_MS` (10 s) elapses on fake timers · Then the `load` is called

_Provenance:_ ISTL-7710 · `flag-based-preloading.strategy.spec.ts` · unit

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

_Provenance:_ ISTL-7710 · `flag-based-preloading.strategy.spec.ts` · unit · ISTL-7710 · `UI-LEADFEED-PERF-08` · e2e · ISTL-7710 · verify · running app, DevTools Network «Slow 3G» (reports `slow-2g`)

### Requirement: Role-gated admin preloading
The strategy SHALL preload a route carrying `data.roles` that includes `'admin'` only when `UserStore.isAdmin()` is true; for an admin such a route takes its `data.preload` tier like any other.

#### Scenario: Non-admin never loads an admin-marked route
- Given `isAdmin()` is false and a route with `data: { preload: 1, roles: ['admin'] }` · When it is offered and idle fires · Then its `load` is not called and the observable completes immediately

#### Scenario: Admin loads admin-marked routes in tier order
- Given `isAdmin()` is true, one admin tier-1 route and one plain tier-2 route · When idle fires · Then the admin route's `load` is called before the tier-2 load

#### Scenario: Admin's preloaded Users page opens without a chunk request
- Given an admin logged in on `/leads` whose background preload burst has finished (no same-origin `*.js` request for 2 s after at least one was seen) · When they click the sidebar item «Users → All» · Then the URL becomes `/users`, the users table renders, and no same-origin `*.js` request is issued between the click and the render

_Provenance:_ ISTL-7710 · `flag-based-preloading.strategy.spec.ts` · unit · ISTL-7710 · `UI-LEADFEED-PERF-09` · e2e

### Requirement: Guests preload nothing
The strategy SHALL load nothing while no user is signed in (`UserStore` holds no user); routes it skipped stay unloaded, so the router offers them again on the next navigation pass after sign-in.

#### Scenario: No signed-in user, nothing is loaded
- Given `UserStore` with no user and tier-1/tier-2 routes offered on 4g · When idle fires · Then no `load` is called and every returned observable completes at once · When a user signs in and the same routes are offered again in the next pass and idle fires · Then the tier-1 loads start

#### Scenario: Guest on the login page downloads no route chunks in the background
- Given a guest with an empty HTTP cache · When they open `/auth/login` and 8 s pass after the form is visible · Then no request for a route chunk the login page does not itself use is issued (compared against the same page with preloading out of the picture — Data Saver run), and no request goes to `cdn.syncfusion.com`

_Provenance:_ ISTL-7710 · `flag-based-preloading.strategy.spec.ts` · unit · ISTL-7710 · `UI-LEADFEED-PERF-13` · e2e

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

_Provenance:_ ISTL-7710 · `UI-LEADFEED-PERF-07` · e2e · ISTL-7710 · check · `bash .claude/scripts/perf/perf.sh ISTL-7710 compare` · ISTL-7710 · check · `grep -rn "preload:" src/app` · ISTL-7710 · check · `npm run build:stats`

### Requirement: Preloader survives a failed chunk load
The strategy SHALL swallow an error from a chunk load so that the remaining queued loads and later navigation passes still run.

#### Scenario: One failing load does not stop the queue
- Given two tier-1 routes where the first `load` errors · When idle fires · Then the first observable completes without error, the second `load` is still called, and the strategy accepts a new pass afterwards

_Provenance:_ ISTL-7710 · `flag-based-preloading.strategy.spec.ts` · unit

### Requirement: Preloaded route transition needs no JS request
Navigating from `/leads` to a tier-1 route after the background preload finished SHALL issue no JavaScript chunk request.

#### Scenario: Leads to MyCRM without a chunk request
- Given a wholesaler on `/leads` whose background preload burst has finished (at least one same-origin `*.js` request seen after `load`, then none for 2 s) · When they click the sidebar item «MyCRM» · Then the URL becomes `/my-leads`, the MyCRM page content renders, and no same-origin `*.js` request is issued between the click and the render

_Provenance:_ ISTL-7710 · `UI-LEADFEED-PERF-10` · e2e

### Requirement: Kanban code and theme load only with the board view
The MyCRM board (Syncfusion Kanban) SHALL be split out of the `my-leads` chunk behind `@defer (when currentViewType() === 'board')`, and its theme stylesheet (`cdn.syncfusion.com/…/tailwind3.css`) SHALL be appended only when the Kanban component is created — never when a chunk is merely loaded.

#### Scenario: Preloading MyCRM fetches no Syncfusion theme
- Given a wholesaler on `/leads` whose background preload burst has finished · When 2 s pass with no further chunk request · Then no request to `cdn.syncfusion.com` has been issued

#### Scenario: Board view loads the Kanban and its theme once
- Given a wholesaler on `/my-leads` in list view with at least one order · When they switch to the board view · Then a same-origin chunk request and one `cdn.syncfusion.com/…/tailwind3.css` request are issued and the board renders its columns · When they switch to list and back to board · Then no second theme request is issued

#### Scenario: The my-leads chunk carries no Syncfusion code
- Given the production build with named chunks (`npm run build:stats`) · When the static-import closure of `my-leads.module` is listed · Then no `@syncfusion/*` input is in it, and the Kanban lives in a separate deferred chunk

_Provenance:_ ISTL-7710 · `UI-LEADFEED-PERF-10` · e2e · ISTL-7710 · verify · running app @ `/my-leads` → Board — not e2e: the suite has no fixture giving its user an order without a payment or a shared-data write · ISTL-7710 · check · `npm run build:stats`

### Requirement: Preload on intent
A `routerLink` inside the shell navigation (sidebar, sidebar submenu, header) SHALL, on `pointerenter`, `touchstart` (registered as a passive listener) or `focus`, load the chunk of the first not-yet-loaded lazy route on its target path, once per route; it SHALL load nothing when the link has no target, when no route matches, when the route is already loaded, or when Data Saver / 2g is reported.

_Was: the same, triggered on `pointerenter` or `focus` only — no `touchstart`, so a touch on a menu link preloaded nothing (QA TC-REQ-16.1)._

#### Scenario: Hover loads the chunk before the click, once
- Given a wholesaler on `/leads` and a sidebar item that is a `routerLink` and whose route carries no preload flag («DealSpeed», or «Coupon Club» for a non-member — «Auto Coupon Club» for a member is a `div role=button` with no `routerLink`, a recorded exception, verify gate 2026-10-14) · When the pointer enters the item · Then a same-origin `*.js` request is issued within 2 s, before any click · When the pointer leaves and enters again · Then no further `*.js` request is issued within 2 s · When the item is clicked · Then the URL changes to the item's route and no `*.js` request is issued between the click and the render

#### Scenario: Hover under Data Saver loads nothing
- Given the same user with `navigator.connection.saveData = true` · When the pointer enters that item · Then no same-origin `*.js` request is issued within 2 s

#### Scenario: Keyboard focus triggers the same preload
- Given a wholesaler on `/leads` · When Tab is pressed until that sidebar link is `document.activeElement` · Then a same-origin `*.js` request is issued within 2 s, before any Enter or click

#### Scenario: Дотик до пункту меню тягне чанк до кліку, один раз
- Given wholesaler на `/leads`, фоновий burst завершився (≥ 1 same-origin `*.js` після `load`, далі 2 с тиші), пункт sidebar «DealSpeed» (той самий, що в hover-сценарії) · When на пункті спрацьовує лише `touchstart` (без touchend/click) · Then протягом 2 с іде same-origin `*.js` запит, URL лишається `/leads`, навігації нема · When на тому ж пункті знову `touchstart`, а потім `pointerenter` · Then за 2 с жодного нового `*.js` запиту (один раз на маршрут — `strategy.ts:82`)

#### Scenario: Дотик під Data Saver нічого не вантажить
- Given той самий користувач із `navigator.connection.saveData = true` (init script), картка на `/leads` видима, burst тихий · When на пункті «DealSpeed» спрацьовує `touchstart` · Then за 2 с жодного same-origin `*.js` запиту (гейт `strategy.ts:83`)

#### Scenario: Directive forwards pointerenter and focus to the strategy
- Given a host template `<a routerLink="/foo/1">` under an `ActivatedRoute` whose `routeConfig.children` holds `{ path: 'foo/:id', loadComponent }` and `{ path: 'bar', loadChildren }` · When `pointerenter` is dispatched on the anchor · Then `preloadRoute` is called once with the `foo/:id` route object · When `focus` is dispatched · Then it is called again with the same route

#### Scenario: Директива передає touchstart у стратегію через passive-слухач
- Given той самий host-шаблон `<a routerLink="/foo/1">control</a><a [routerLink]="link">go</a>` і шпигун на `EventTarget.prototype.addEventListener`, встановлений до рендера · When на `control` диспатчиться `new Event('touchstart')` · Then `preloadRoute` викликано один раз із об'єктом маршруту `foo/:id` · When `touchstart` диспатчиться на `go` з `[routerLink]="null"` · Then кількість викликів не зростає · Then серед викликів `addEventListener` є `('touchstart', <fn>, { passive: true })` на елементі лінка

#### Scenario: Directive stays silent without a target
- Given `<a [routerLink]="null">` (a parent menu item) and, as a second case, `<a routerLink="/nowhere">` with no matching route · When `pointerenter` is dispatched · Then `preloadRoute` is not called

#### Scenario: Matcher picks the first unloaded lazy route on the path
- Given routes `[{ path: '' }, { path: 'profile', loadChildren }, { path: 'leads/details/:id', loadChildren }, { path: '**', loadComponent }]` · When `matchRoute` is asked for `/profile/integrations`, `/leads/details/42`, `/leads` and `/https:/x` · Then it returns `profile`, `leads/details/:id`, `null` and `null` respectively — the empty and `**` paths never match

#### Scenario: preloadRoute honours the network gate but not the tier gate
- Given a route recorded in the registry without any flag · When `preloadRoute` is called under `effectiveType: '3g'` · Then its `load` is called at once (no idle wait) · When it is called under `saveData: true` for another recorded route · Then `load` is not called · When it is called for a route the preloader never offered (already loaded) · Then nothing happens

_Provenance:_ ISTL-7710 · `flag-based-preloading.strategy.spec.ts` · unit · ISTL-7710 · `match-route.spec.ts` · unit · ISTL-7710 · `preload-on-intent.directive.spec.ts` · unit · ISTL-7710 · `UI-LEADFEED-PERF-08` · e2e · ISTL-7710 · `UI-LEADFEED-PERF-11` · e2e · ISTL-7710 · `UI-LEADFEED-PERF-12` · e2e · ISTL-7710 · verify · running app @ `/leads`, sidebar + header focus path · ISTL-7710 · `UI-LEADFEED-PERF-14` · e2e
