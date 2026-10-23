# ISTL-7691 — specs.red (round 5)

Combined red run: `fe-check.sh ISTL-7691 tsc test <6 specs>` — 2026-10-08T17:44:20+03:00
- tsc: clean (2 configs)
- test: 42 failed / 207 passed (249) in 6 files — every failure is an assertion (36 AssertionError + 1 jest-dom expect; no TypeError / setup / compile error)
- 29 of 38 unit scenarios carry a red test; 9 are regression guards that are already green (listed per file)
- 15 scenarios stay owed to step 6 (13 verify·e2e, 2 verify·manual)

### search-filters.utils.spec.ts + issues-filters.utils.spec.ts — 20 red / 57 green (author run, tsc clean)
`hydrateUrlFilters` reached via the module namespace; every hydration test first asserts `typeof fn === 'function'` → red on `expected 'undefined' to be 'function'` until the export exists. Signature assumed `(params, config, credentials)` per plan step 5.
- Unlisted and legacy keys never hydrate — RED (missing export)
- Leads hydration is unchanged — RED ×2 (leads equals handleFiltersFromApi; orders still drops ignoredQueryParams) (missing export)
- The Lead Hub provider alias still resolves — RED (missing export)
- A wholesaler's ZIP and Disable reason deep link is ignored — RED (missing export)
- An admin keeps the same deep link — RED (missing export)
- My Tickets gates Unread and Tags per credential — RED ×2 (missing export)
- A plural states key is not a filter — RED ×4 (automatch + lead-hub; missing export)
- A deep-linked ZIP list hydrates into ZIP mode — GREEN (existing control, behavior kept)
- The payload drops geo while ZIP mode is on — RED ×4: `state` still emitted under ZIP mode; paired control without use_zips GREEN
- Chips hide the parked geo — RED ×2: Alabama/county chips still render; control (chips return when use_zips null) GREEN
- The mapper no longer knows the key — RED: `toIssueFilters` still emits `user_comment`
- Rewritten: applyZipsMode switch-on block → RED `expected null to deeply equal [AL]`; `states=` alias block replaced by canonical-key tests; issues-filters :13/:25/:48 user_comment expectations removed.

### search-filters.store.spec.ts — 5 red / 58 green (author run)
- Automatch schema resolves — RED: `columnLeft` still has `automatch-activity-mobile`; also asserts urlKeys / filterCredentials / zipsModeConfirm titles / no deepLinkAliasKeys / ignoredQueryParams [].
- Issues schema resolves — RED: `columnLeft` still includes `issues-user-comment`; also urlKeys, filterCredentials, no user_comment label, no zipsModeConfirm.
- Leads and orders schemas are unchanged — GREEN (regression guard): urlKeys / filterCredentials / zipsModeConfirm undefined.
- Lead Hub schema resolves — RED: `urlKeys` undefined vs the 15 keys; provider→providers alias kept.
- Switching ZIP mode on parks the geo draft — RED: draft `state` null today (expected [AL]); payload drops state/county_slugs.
- Switching ZIP mode off brings State and County back — RED: `getDraftResult().state` undefined vs 'AL'.
- Top bar and modal share Status — GREEN: store draft/apply is generic and already true; the real change is the modal template (filters-more spec + e2e row).

### search-filters.component.spec.ts — 8 red / 14 green (author run, tsc clean)
Harness: `renderHost(…, { credentials })` + `routerFake`, `locationFake`, `pushUrl(next)` (snapshot + BehaviorSubject queryParams); `renderSettled` helper. Existing tests green.
- A gated mount still emits exactly once — RED: `emissions[0].state` undefined (unauthorised zips hydrates, implies ZIP mode, drops state)
- Page-owned keys survive a module write — RED: navigate queryParams lack `user`
- A Rate comment deep link is ignored — RED: emission still carries `user_comment: 'true'`
- Back restores the previous filters — RED: no emission on a queryParams push (0 vs 1)
- A page-owned-only change is a no-op — GREEN, vacuous today (nothing subscribes); positive control `{state:'AL', open:'l1'}` — RED (0 vs 1)
- A URL-driven hydration never writes back — RED ×2 (plain + pinned compact bar): precondition 0 emissions vs 1
- The module's own navigation does not echo into a second request — RED: echo step vacuous, control push gives 1 emission vs 2
- A stale chat key still never hydrates — GREEN, regression guard (deny-list today; must stay green under the urlKeys allow-list)
Note: BehaviorSubject replays on subscribe — the identity guard must ignore it; the "emits exactly once" mount specs cover that.

### filters-more.component.spec.ts + filters.component.spec.ts — 9 red (author run, tsc clean)
- Support user sees the gated issue sections — RED: `filters-field-user_comment` still rendered
- Wholesaler sees the ungated set only — GREEN (section already absent without credentials; now also asserts no Rate comment)
- Automatch admin-only controls — GREEN (existing with/without subscriptions_list specs kept as control)
- The modal reads the same map — RED ×2: `canUse` not a function (looked up via Reflect.get)
- Status renders on desktop — RED: `filters-field-activity` not found at desktop width; control (leads has no desktop status field) GREEN
- Turning Use ZIPs on asks first — RED: MatDialog.open called 0×, expected 1
- Cancel reverts the chip — RED: same missing open (filterChoiceApplied assertion is weak — red fires earlier)
- Confirming applies the switch — RED: same missing open
- Turning Use ZIPs off asks too — RED ×2 (confirm + cancel paths): open called 0×
- A switch with nothing to leave behind asks nothing — GREEN (control, must stay true)
- Other entities never see the dialog — GREEN (control on leads)
- (filters.component) The top bar shows the parked State again — GREEN, could not be made red: top bar already re-shows State once use_zips drops; parking itself is certified in store + utils. Regression guard against a fake store.
Dialog fake: MatDialog at testing-module level, afterClosed() Subject; data matched with objectContaining on the approved on/off titles + confirm labels; Cancel label not asserted.

