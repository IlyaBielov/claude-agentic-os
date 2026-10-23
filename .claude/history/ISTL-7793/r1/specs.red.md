# ISTL-7793 — RED baseline (2026-10-08T15:01:39+03:00)

## Combined red run (main loop, fe-check tsc test, 6 spec files)

- tsc: clean (2 configs)
- test: Test Files 6 failed (6) · Tests 28 failed | 22 passed | 11 skipped (61) — 76 s
- red = 28 failed + 11 skipped behind the automatch-geo beforeAll (module missing) = 39 new tests red; 22 green = regression guards (6 status, 2 isSubscriptionActive) + the admin-mode no-load guard + the existing wizard component/store specs
- no setup / compile error in any file

## Dynamic-import probe (main loop)

Temporary stubs for `automatch-geo.ts` and `auto-match-subscription-target-area.utils.ts` (wrong return values) were created, the two specs run, then the stubs deleted: 9 failed | 7 passed, every failure an AssertionError (e.g. `expected [ 'PROBE' ] to deeply equal [ 'AZ' ]`) — the dynamic import resolves once the module exists, so these specs go green on implementation, not on a resolution quirk. Worktree back to specs only.

## Slice 1 — automatch-geo.spec.ts · automatch-status.spec.ts (author 1)

Not-yet-existing symbols: `automatch-geo` via runtime dynamic import (`import(/* @vite-ignore */ './automatch-geo')`) in `beforeAll`, asserting `hasUsableGeo` is a function; `deriveActionRequiredReason` read off `import * as statusModule` through a helper asserting the export is a function.

Author's run: Test Files 2 failed · Tests 7 failed | 6 passed | 11 skipped.

automatch-geo.spec.ts — suite red in beforeAll: `Cannot find module '/src/app/shared/utils/automatch-geo'`; 11 tests (states only, ZIPs only, top cities ×3, counties alone, blank/padded ×4, missing lists) skipped behind it.

automatch-status.spec.ts:
- no target area → expected 'cancelled' to be 'action-required'
- counties only → expected 'cancelled' to be 'action-required'
- blank entries only → expected 'active' to be 'action-required'
- outranks budget-reached → expected 'budget-reached' to be 'action-required' (decision A)
- payment error keeps reason → missing export deriveActionRequiredReason (expected 'undefined' to be 'function')
- disabled reason (extra, not in scenarios) → same missing-export assertion
- inactive blank-only geo → expected 'cancelled' to be 'draft'
- green regression guards (6): usable geo → active / budget-low / budget-reached; inactive → draft / paused / cancelled

Caveats: dynamic import resolves root-relative — not proven it resolves once the file exists; signatures assumed `hasUsableGeo(program)` / `deriveActionRequiredReason(program)`.

## Slice 2 — automatch-program-card.component.spec.ts (author 2)

Harness: card `imports` replaced via `TestBed.overrideComponent(…, { set })`; stubs for `checkCredentials`, `app-user-name`, `app-icon`, `istl-toggle`; real `AmsButtonOutlineDirective`, `CurrencyPipe`, `DatePipe`, `MatProgressSpinnerModule`. A `HostComponent` binds `(addTargetAreaClick)`, `(fixPaymentClick)`, `(editClick)` by event name to `vi.fn()` — compiles today, no tsc errors in this file.

| Scenario | Test | Red reason |
|---|---|---|
| No-target-area card | should show the Action Required badge | `Unable to find an element with the text: Action Required` — active no-geo program derives `cancelled` today |
| No-target-area card | should explain the missing target area in the issue box | `Unable to find … [data-testid="automatch-issue-title"]` |
| No-target-area card | should offer "Add target area" instead of "Fix Payment" | `Unable to find … [data-testid="automatch-add-target-area"]` |
| Payment-error card is unchanged | should keep the payment title, body and "Fix Payment" button | `Unable to find … [data-testid="automatch-issue-title"]` — testids not on existing markup yet |
| Payment-error card is unchanged | should keep the payment-error reason even when the program also has no geo | `Unable to find … [data-testid="automatch-fix-payment"]` |
| Add target area emits the program | should emit addTargetAreaClick with the program once and nothing else | missing `automatch-add-target-area` button |
| Add target area is disabled while busy | should disable the "Add target area" button | missing `automatch-add-target-area` button |

Note: the two "unchanged" tests are red only because the plan's testids are not on the existing markup yet (plan step 4 adds them).

## Slice 3 — auto-match-subscription.store.spec.ts · auto-match-subscription.component.spec.ts (author 3)

Store spec: `UserFiltersService` fake `Mocked<Pick<UserFiltersService,'getByUser'>>` in providers; `updateTargetArea` / `loadUserFilters` called through a loosely typed `surface(store)` helper; guest via existing `store.setIsGuest(true)`.
Component spec: `setupComponent` takes optional `{ user }`, provides the `UserFiltersService` fake and returns it.

| Test | Red reason |
|---|---|
| Deselecting last county of an active program is blocked | `TypeError: surface(...).updateTargetArea is not a function` (main loop re-read the log: the author had misattributed the component test's count assertion to this row) |
| Draft saves empty selection as today | `TypeError: updateTargetArea is not a function` |
| Selecting again clears the error and saves | `TypeError: updateTargetArea is not a function` |
| Another usable rule (top_cities 50) keeps the save allowed | `TypeError: updateTargetArea is not a function` |
| isSubscriptionActive with states [''] is false | `expected true to be false` |
| loadUserFilters loads filters | `TypeError: loadUserFilters is not a function` |
| loadUserFilters failed load leaves the step usable | `TypeError: loadUserFilters is not a function` |
| loadUserFilters guest store does not load | `TypeError: loadUserFilters is not a function` |
| Wizard triggers the load for a logged-in user | `expected "vi.fn()" to be called 1 times, but got 0 times` |

Green by design: "Wizard does not load in admin mode" (nothing loads yet — becomes a real guard once the loader exists; asserts isAdminMode() true) · "Usable geo unchanged" ×2 regression guards.
Existing: component spec 10/10 green with the fake; store spec 4/4 `activateSubscription` green.

## Slice 4 — auto-match-subscription-target-area.utils.spec.ts (author 4)

No static import of the missing module: each test calls `loadParse()` → `await import(/* @vite-ignore */ './auto-match-subscription-target-area.utils')` and asserts `typeof parseSavedFilterGeo === 'function'`. `ICounty` / `IUserFilter` real shapes, type-only imports. Assumed contract: `parseSavedFilterGeo(filter, allCounties) => { states, counties, focusState }`.

All 5 red: `Cannot find module '…/auto-match-subscription-target-area.utils'` (missing implementation).
1. States without counties — `{state:'AZ,CA'}` → states ['AZ','CA'], counties [], focusState 'AZ'
2. States with counties keeps the narrowing — `{state:'AZ,CA', county_slugs:'maricopa-az'}` → ['AZ'], [county]
3. Duplicates and blanks — `{state:'AZ,,AZ'}` → ['AZ']
4. No geo, empty query — `{}` → empty, focusState null
5. No geo, non-string state — `{state: 42}` → empty

