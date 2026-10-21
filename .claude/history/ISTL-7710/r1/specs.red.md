# ISTL-7710 — RED baseline
run: 2026-10-14T15:37:00+03:00 · fe-check test (warm runner) · 3 files · 25 tests · 21 red / 4 green

Authors: 3 spec-authors in parallel (strategy · matcher · directive). Skeletons without logic were added so the specs compile and never need an edit at Implement: `match-route.ts` (`matchRoute` throws 'not implemented'), `preload-on-intent.directive.ts` (empty class, selector `[routerLink]`).

## src/app/core/preloading/flag-based-preloading.strategy.spec.ts — 17 tests · 13 red
- 🔴 FlagBasedPreloadingStrategy When routes are offered without a numeric flag should skip unflagged and legacy-flagged routes and complete at once — `AssertionError: expected "vi.fn()" to not be called at all, but actually been called 1 times`
- 🔴 FlagBasedPreloadingStrategy When routes of both tiers are offered in one pass should start tier 1 loads before tier 2 — `AssertionError: expected "vi.fn()" to be called once, but got 0 times`
- 🔴 FlagBasedPreloadingStrategy When three tier-1 routes are pending should keep at most two loads in flight and start the third when one completes — `AssertionError: expected [] to have a length of 2 but got +0`
- 🔴 FlagBasedPreloadingStrategy When a preloaded route is offered or requested again should not call load a second time — `AssertionError: expected "vi.fn()" to be called once, but got 0 times`
- 🔴 FlagBasedPreloadingStrategy When the browser is not yet idle should load nothing until the idle callback fires, with the 5 s upper bound — `AssertionError: expected "vi.fn()" to be called with arguments: [ Any<Function>, { timeout: 5000 } ]`
- 🔴 FlagBasedPreloadingStrategy When the connection is 3g should load tier 1 only and complete tier 2 without loading — `AssertionError: expected "vi.fn()" to be called once, but got 0 times`
- 🔴 FlagBasedPreloadingStrategy When the connection is 4g or the Connection API is absent should load both tiers on 4g — `AssertionError: expected "vi.fn()" to be called once, but got 0 times`
- 🔴 FlagBasedPreloadingStrategy When the connection is 4g or the Connection API is absent should load both tiers on no Connection API — `AssertionError: expected "vi.fn()" to be called once, but got 0 times`
- 🔴 FlagBasedPreloadingStrategy When an admin is offered admin-marked and plain routes should load the admin tier-1 route before the tier-2 route — `AssertionError: expected [] to deeply equal [ 'admin', 'tier2' ]`
- 🔴 FlagBasedPreloadingStrategy When one load fails should swallow the error, still run the queue and accept a later pass — `AssertionError: expected "vi.fn()" to be called once, but got 0 times`
- 🔴 FlagBasedPreloadingStrategy When preloadRoute is called should load a recorded unflagged route at once under 3g, without waiting for idle — `TypeError: strategy.preloadRoute is not a function`
- 🔴 FlagBasedPreloadingStrategy When preloadRoute is called should load nothing under Data Saver — `TypeError: strategy.preloadRoute is not a function`
- 🔴 FlagBasedPreloadingStrategy When preloadRoute is called should do nothing for a route the preloader never offered — `AssertionError: expected [Function] to not throw an error but 'TypeError: strategy.preloadRoute is n…' was thrown`
- 🟢 Data Saver or 2g skips everything ×3 (saveData · 2g · slow-2g) — negative control, paired with the red 3g/4g positives
- 🟢 Non-admin never loads an admin-marked route — negative control, paired with the red admin-order positive

## src/app/core/preloading/match-route.spec.ts — 5 tests · 5 red
- 🔴 matchRoute When the path starts with a lazy route prefix should return the profile route for /profile/integrations — `Error: matchRoute: not implemented`
- 🔴 matchRoute When the path starts with a lazy route prefix should return the parametrised route for /leads/details/42 — `Error: matchRoute: not implemented`
- 🔴 matchRoute When no lazy route covers the path should return null for /leads — `Error: matchRoute: not implemented`
- 🔴 matchRoute When no lazy route covers the path should return null for an external-looking /https:/x — `Error: matchRoute: not implemented`
- 🔴 matchRoute When only the empty and wildcard paths remain should never match them — `Error: matchRoute: not implemented`

## src/app/shared/directives/preload-on-intent.directive.spec.ts — 3 tests · 3 red
- 🔴 PreloadOnIntentDirective When pointerenter and focus are dispatched on a link to a lazy route should call preloadRoute with the foo/:id route on pointerenter and again on focus — `AssertionError: expected "vi.fn()" to be called 1 times, but got 0 times`
- 🔴 PreloadOnIntentDirective When the link has no target should not call preloadRoute for a null routerLink — `AssertionError: expected "vi.fn()" to be called 1 times, but got 0 times`
- 🔴 PreloadOnIntentDirective When the link has no target should not call preloadRoute for a link that matches no route — `AssertionError: expected "vi.fn()" to be called 1 times, but got 0 times`

Red reasons: assertion (load not called / wrong order / 0 calls), `preloadRoute is not a function` (missing method at runtime), `matchRoute: not implemented` (stub). No setup, import or compile error.

## fix round 1 — 2026-10-14T14:03:34Z
Spec: src/app/core/preloading/flag-based-preloading.strategy.spec.ts (21 tests: 18 green, 3 new red)
- 🔴 Idle start › should make loads wait for in-flight HTTP requests to settle — `expected "vi.fn()" to not be called at all, but actually been called 1 times`
- 🔴 Idle start › should start loads anyway after the HTTP-quiet cap — same assertion (load called at idle, before the cap)
- 🔴 When no user is signed in › should load nothing and complete at once, then load tier 1 once a user signs in — same assertion
Names the implementer must create (read off the strategy module namespace, so export them FROM flag-based-preloading.strategy.ts — may be re-exports of a separate file):
- `HTTP_QUIET_CAP_MS = 10_000` (exported const)
- `pendingHttpInterceptor`: exported functional `HttpInterceptorFn` counting in-flight requests (counter injectable of the implementer's choice); register in app.module via `provideHttpClient(withXhr(), withInterceptorsFromDi(), withInterceptors([pendingHttpInterceptor]))`. Spec wires it with real HttpClient + HttpTestingController; after flush the strategy must resume within microtasks/0 ms timers.
- Guest gate reads `userStore.user()` (null → load nothing, complete at once).
Setup change: shared setup now provides UserStore stub `{ isAdmin, user }` (default user signed in) + provideHttpClient/Testing; no existing assertion edited.
