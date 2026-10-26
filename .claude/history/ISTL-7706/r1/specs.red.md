# ISTL-7706 — RED run (certify)

## Round 2 — 2026-10-13, base origin/main 1949e62c0 (release_18.20.0)

**Combined run** 2026-10-13T09:47 · `fe-check.sh ISTL-7706 test` over 6 spec files (warm runner) · Test Files 5 failed | 1 passed (6) · **Tests 13 failed | 62 passed (75)** · RESULT: FAIL (test).
All 13 reds fail on an assertion or a missing member — none on compile/import/setup. Greens are paired negatives, kept-behavior controls and main's own pre-existing tests (filters-more, issues) untouched.
Why a second round: origin/main moved +74 commits; `filters-more.component.spec.ts` (reworked by ISTL-7691/7683) and `issues.component.spec.ts` (new on main, ISTL-7691) were re-authored INTO main's versions by 2 spec-authors in parallel; the other 4 files are round 1's, unchanged (round-1 copies of the two re-authored files: `git stash@{0}` in the worktree).

### src/app/core/services/providers.service.spec.ts (NEW, HttpTestingController) — unchanged from round 1
- Concurrent consumers share one request — 🔴 `TypeError: service.getAllCached is not a function`
- A later consumer reads the cache — 🔴 same
- A failed fetch is not cached — 🔴 same

### src/app/core/services/web-socket.service.spec.ts (NEW, fake SOCKET_IO factory) — unchanged from round 1
- Websocket-only on start — 🔴 `AssertionError: web-socket.service.ts must export a SOCKET_IO InjectionToken: expected undefined to be defined`
- First connect_error enables polling — 🔴 same
- Later errors do not re-apply the fallback — 🔴 same
- Unsubscribe removes the handler — 🔴 same (needs the fake socket; assertions hold against current behavior → green once SOCKET_IO exists)

### src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts (main's reworked file + 1 describe, +69/−1)
New `describe('Provider options come from the session cache')` appended inside `describe('FiltersMoreComponent')`; main's `renderFiltersMore(user, extraProviders)` reused, a local `CachedProvidersServiceFake` typed `Mocked<Pick<ProvidersService,'getAll'>> & { getAllCached: Mock<() => Observable<IProvider[]>> }` passed via `extraProviders`; imports gain `Observable` and `type Mock`. No main test touched.
- The modal reads the cache only for leads_list holders (holder) — 🔴 `expected "vi.fn()" to be called 1 times, but got 0 times` (component still calls `getAll` at `filters-more.component.ts:864`)
- same (non-holder) — 🟢 paired negative
- main's 28 pre-existing tests — 🟢

### src/app/pages/issues/issues.component.spec.ts (main's new file + 1 describe)
Appended `describe('Requirement: My Tickets keeps one socket listener set across visits')`; reuses main's `createComponent` (`TestBed.runInInjectionContext`, no fixture) with its `webSocketService` / `credentials` overrides; `createSocketFake()` returns per-event Observables that COUNT live subscriptions; "leaving" = `TestBed.resetTestingModule()` (destroys the module `DestroyRef` that `takeUntilDestroyed` watches). rxjs import gains `Observable`.
- One silent refetch per event (★) — 🔴 `expected 2 to be 1` (second visit stacks a second live listener per event; the `getAll` +1-with-current-filters assertion alone would pass)
- Leaving the page releases the listeners — 🔴 `expected 1 to be +0` (listeners survive destroy)
- No listeners without issues_list — 🟢 control (`ngOnInit` already gates `unviewedIssues()` on `issues_list`)
- main's pre-existing tests — 🟢

### src/app/shared/components/leads-filters/leads-filters.component.spec.ts (existing, updated) — unchanged from round 1
- The legacy filters component reads the cache (holder) — 🔴 `expected "vi.fn()" to be called 1 times, but got 0 times`
- same (non-holder) — 🟢 paired negative
- The legacy filters component releases its provider subscription — 🔴 `expected false to be true`
- Legacy filters init no longer refreshes the user — 🔴 `expected "vi.fn()" to not be called at all, but actually been called 1 times`

### src/app/core/components/header/header-messenger/header-messenger.component.spec.ts (NEW) — unchanged from round 1, now ALL GREEN
Plan step 8 is already on main (ISTL-7697 `f0b7cec2f`: signal + `takeUntilDestroyed` on both `listen()`s). The 4 scenarios (initial count · socket events drive the badge · destroy releases the chat listeners · no credential, no subscription) pass on the new base → they are controls of kept behavior, no feature code for step 8.

## Round 1 — 2026-10-08, base b6f69e7cb (superseded)
`fe-check.sh ISTL-7706 tsc test` over 6 spec files · tsc clean · Tests 16 failed | 27 passed (43). The 3 extra reds vs round 2 were the header-messenger ones (now green on main) — 16 → 13. Details in `git stash@{0}` and the round-1 `specs.red/` copies (replaced by the round-2 snapshot).

## Round 2 — AC7 (count endpoint) · combined red run 2026-10-14

`fe-check.sh ISTL-7706 test` on 3 new files → **14 red / 9 green**, 0 setup errors (warm runner, lint clean after --fix).

### src/app/core/services/orders.service.spec.ts — 2 red / 3 green
- 🔴 EST timezone date range → count sends the same `date_start`/`date_end` as the list — `expected '1768046400000' to be '1768075200000'` (getCount skips `dateTimezone`)
- 🔴 search trimmed like the list — `expected '  smith  ' to be 'smith'`
- 🟢 null timezone → raw ms (guard) · 🟢 nulls dropped, buckets as comma strings (guard) · 🟢 no paging/sort keys (guard)

### src/app/pages/my-leads/my-leads.component.spec.ts — 5 red / 3 green
- 🔴 personal account: one `getCount(requestFilters, search)` — called 0 times
- 🔴 personal account: no one-document `getAll(…, 1)` — called once today
- 🔴 personal account: draft count = 112452 — got 0
- 🔴 failed count: answered with no number — `getCount` called 0 times
- 🔴 failed count: loading stops — `getCount` called 0 times (guard keeps it from passing vacuously)
- 🟢 company account keeps the list probe ×3 (paired negative: `getAll(1, sort, filters, search, 1)`, no `getCount`, totalDocs → draft count)
- Setup notes: shallow `declarations` + `overrideComponent` template ''; `vi.mock('@syncfusion/ej2-angular-kanban')` (CommonJS bundle the runner cannot load; the template never renders it); `OrderNotesStore` fake typed `Pick<InstanceType<typeof OrderNotesStore>, …>`.

### src/app/pages/leads/leads-list/leads-list.component.spec.ts — 7 red / 3 green
- 🔴 wholesaler: one `getCount` with `{ state: 'AZ', company: null, removed: false }` + `'roof'` — called 0 times
- 🔴 wholesaler: no one-document list request — `getAll` called once today
- 🔴 wholesaler: draft count 42 — got 7 (the list probe's totalDocs)
- 🔴 admin: count body without `removed` — `getCount` called 0 times
- 🔴 company: count body carries `company: 'c1'` — `getCount` called 0 times
- 🔴 failed count: answered with no number — `getCount` called 0 times
- 🔴 failed count: loading stops — `getCount` called 0 times
- 🟢 guest funnel keeps `getFirstTimeLeads(1, sort, 1, filters, 'roof')` ×2 · 🟢 signed-out keeps `getPublic(…)` (paired negatives)
- Setup notes: `ngOnInit` stubbed via `vi.spyOn(prototype)` (restored in afterEach) so one `detectChanges()` flushes the view effect without scroll/websocket/DOM work; real root `SearchFiltersStore`, fake timers +300 ms.

## round 1 · 2026-10-19T17:21:43+03:00
- AC5 · web-socket.service.spec.ts · «Later errors do not re-apply the fallback» (+ existing blocks wrapped in Scenario describes): connect then connect_error keeps transports ['websocket'] · RED: got ['polling','websocket'] (assertion).
- AC7 · my-leads.component.spec.ts · «Count request maps the number»: getCount called with (…, null, { shiftDates: true }) · guard, green on main (code already passes it); proven red by mutation dropping the third argument (reverted). Existing blocks wrapped in Scenario describes (Company account keeps the list probe, A failed count leaves the label countless).

## round 3 · 2026-10-20T00:00:00+03:00
- AC5 · src/app/core/services/web-socket.service.spec.ts — the obsolete blocks (websocket-only constructor, first-error fallback, later-errors) replaced per plan step 3-4 by:
  - «Websocket first with polling behind it» · RED: `expected ['websocket'] to deeply equal ['websocket','polling']` (assertion; also checks `tryAllTransports`).
  - «A websocket that times out falls back to polling» · RED: got `[['polling','websocket']]`, want `[['polling']]`.
  - «Other errors and later drops keep the transport list»: non-timeout error · RED: got a reassignment, want `[]`; connect then timeout · guard, green (everConnected already blocks it).
- AC7 · src/app/pages/my-leads/my-leads.component.spec.ts — `user` signal hoisted in the setup (credentials per scenario); new blocks:
  - «DealPredictor sort keeps the list probe» (2 its) · RED: `getAll` called 0 times / `getCount` called once.
  - «An orders_list search keeps the list probe» · RED: `getAll` called 0 times.
  - «An orders_list draft without a search is counted» · guard, green on current code.
  - «A search without orders_list is counted» (search + whitespace) · guard, green on current code.
- Run: 6 red / 14 green over the 2 files; `ac 5` and `ac 7` both FAIL on assertions. No stubs.

## round 3 · 2026-10-20T11:05:53+03:00
Rewrite of review-flagged specs (strengthening / typing only; no stubs).
- providers.service.spec.ts (AC1): full typed IProvider / IProvidersResponse fixtures, no casts. Green (fixture refactor; compile-only red on main).
- filters-more.component.spec.ts (AC1): `cached` reuses the hoisted `providerFixture`. Green (same).
- web-socket.service.spec.ts (AC5): typed UserStoreFake interface, no `as never`; title renamed «should switch the transports to polling-only». Green.
- header-messenger.component.spec.ts (AC6): `({ credentials })` typed IUser, no unknown cast. Green, guard (control, passes on main).
- my-leads.component.spec.ts (AC7): casts dropped; new «Scenario: A failed list probe leaves the label countless» (company set, getAll throws → getDraftCount null, loading false). guard: green, catchError already covers it.
- orders.service.spec.ts (AC7): typed UserStoreFake; new spec that a /orders/count 500 reaches the subscriber. guard: green.

## round 4 · 2026-10-20T12:00:00+03:00
Review-flagged AC7 specs strengthened (no stubs, no new scenarios; all green by design).
- my-leads.component.spec.ts · «A failed list probe leaves the label countless»: getAll throwError moved into the it after createPage() (initial load no longer fails); added `getHasDraftCountAnswer() === true`. Green.
- orders.service.spec.ts · «When /orders/count answers 500»: `failure: HttpErrorResponse | undefined`, typed error callback, no cast. Green.
