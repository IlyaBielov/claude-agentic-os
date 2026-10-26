## round 1 · 2026-10-22T11:35:02+03:00

Files: `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts` (new Scenario blocks appended in the root describe, plus helpers typeKeys / pasteText / holdNextResponse), `src/app/core/services/search-suggestions.service.spec.ts` (new). No stubs needed (no new symbol). Fix: the service spec uses the real UserStore (setUser), not a fake.

AC1 (red, all on assertions): panel not remounted (panel node null/different while old rows should stay), rows swap in place, Enter / ArrowDown+Enter gated while loading (old rows must still be on screen — red now because rows are cleared on input), history beside rows, first char over history, history while loading, focus into typed query shows Recent at once.
AC2 (red): positive control typing, typed query with no suggestions shows Recent (panel null today), empty response keeps panel, no-history closes once (red at the late mount and the rows-still-visible step), Clearing text, failed request, formControlName, Clear button keeps focus (activeElement is body today).
AC3 (red): service cache scenarios (second call sends GET today; trimmed q not sent trimmed), 50-entry cap, LRU, user key, premium key; error-not-cached also asserts the retried success is cached (red); component: debounce 300 ms means calls 0 today, focus duplicate scenario red at calls after write (0).
No guards (all red).

## round 2 · 2026-10-22T11:55:08+03:00

Spec files unchanged (reviewed, no edit, nothing to freeze). `fe-check ac 1` re-run: 4 red on assertions, all right-reason implementation gaps, not spec faults:
- «Порожня відповідь без історії закриває панель один раз» (:1843) — panel stays mounted after an empty response with no history (Recent-rule no-history close not built).
- «The search box works when bound through formControlName» (:1931) — no 'Instant Results' after setValue('aus'): ts:207 still has `writeInput$.pipe(debounceTime(300))`; plan step 11/12 requires the write path to request at once. Spec is correct; implementer must drop that debounce (existing specs ~:504/:625/:660/:717 pass a write then await, so they stay green).
- «The Clear button keeps focus…» (:1967, :1984) — activeElement is body; plan step 8 (clear() refocuses input and reopens Recent) not built.
No guards, no stubs.

## round 3 · 2026-10-22T12:43:26+03:00

Fix round, regression tests added to `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts` (new helpers routeRequests / lastRequestFor / leaveField / eraseLastKey). No stubs, no guards; all 7 red on assertions.

AC1:
- «ArrowDown + Enter під час завантаження…» · focus request answered before the next keystroke's request: Enter applies the row of the focus request ('Austin, TX Downtown') instead of the typed 'Austin, TX,'.
- same Scenario · host-written 'foo' resolved empty, focus request, key 'b': Enter applies 'Foo Town' instead of 'foob'.
- «Focus into a typed query shows history at once» · row applied while 'aust' in flight, then focus: no request for 'Austin, TX' is made (onFocus skips while loading).
AC2:
- «A typed query with no suggestions shows Recent Searches» · Enter after an empty response creates history, 'zzzq' empty: panel stays null (flag survives close).
- «Порожня відповідь без історії закриває панель один раз» · three its: blur then host write with rows reopens the panel; Escape / Enter while the shorter text's request is in flight, late rows reopen the panel.
Not written: the failing-input of :521 is covered by the second AC1 test (same mechanism); no other gaps.

## round 4 · 2026-10-22T13:30:00+03:00

Fix round. Spec rewritten: `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts`, «When the focus request of a field is answered before the request of the next keystroke» (AC1). The fixture now has no recentsKey (local host component), so the first Enter stores no recent and ArrowDown + Enter after ',' can only apply a row of the old text; the expectation (searchClick 'Austin, TX,') is kept. It stays green on the built code (AC1 fix already in place); mutation of the focus-request path (rows of the old text applied) turns it red.
No new tests for the AC1 regression items (covered by round 3, built); AC2 regression tests of round 3 remain red (4 on assertions: :1943, :2037, :2057, :2076) — not rewritten. No stubs, no guards.

## round 5 · 2026-10-22T14:00:00+03:00

Fix round. No spec file changed, nothing to accept. Every failing-input of the AC2 items (:256, :254, :288) is already pinned by round 3 tests (istl-search.component.spec.ts :1943, :2037, :2057, :2076), not written twice. `fe-check ac 2` re-run: 4 red on assertions (null panel expected non-null; panel open under unfocused field / after Escape / after Enter). AC1 items already built and covered by rounds 3 and 4; `ac 1` re-run recorded, no new tests. No stubs, no guards.

## round 6 · 2026-10-22T15:00:00+03:00

Fix round. `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts`, scenario «A typed query with no suggestions shows Recent Searches», new test «When a no-match search has just created the history and the field is then emptied › should show the Recent panel at once» (AC2, failing-input of :305: type 'zzz' with {items: []}, Enter, empty text in one input event). Red on an assertion: panel is null (closedByEmptyResponse survives the applied search). The spec at ~:2010 is untouched. No stubs, no guards.

## round 7 · 2026-10-22T16:00:00+03:00

Fix round. `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts`, new `describe('Scenario: A typed text with no rows yet shows skeleton rows at once')` (AC1). No stubs.
- «should open the panel at once with the Instant Results header and 3 skeleton rows» — red: panel null (no `loading` state, `showDropdown` false while in flight).
- «should swap the skeleton for the rows in the same panel node» — red: panel null while in flight.
- «should remove the skeleton and close the panel when the response is empty and there is no history» — red: 0 skeleton rows, expected 3.
- «should show the skeleton above Recent Searches and keep Recent when the response is empty» — red: 0 skeleton rows, expected 3.
- guard: «should keep those rows and show no skeleton» — green by design (a panel with rows for the previous text already keeps them on main).

## round 8 · 2026-10-22T17:00:00+03:00

Fix round. `src/app/modules/search-filters/components/filters-search/filters-search.component.spec.ts`, new `describe('Scenario: Typing does not re-run the lead search; blur, Escape or apply runs it')` (AC2), real 2 s waits (fake timers throw ZoneTask errors here), `setSearchResult` spied on the real store. No stubs, no guards.
- «should not run the search while typing, even after 2 s» — red: called 1 time (debounced subscription).
- «should run the search once with the typed text, and not again on a blur without changes» — red: 0 calls after blur.
- «When Escape is pressed with a changed text» — red: 0 calls.
- «When Enter applies the typed text» — red: 2 calls (Enter + debounce), expected 1.
- Not written (regressionLeft): the istl-search `commit` output (focusout to outside / Escape, never into its own panel) — needs an output only the fix adds; the host blur test above pins it through the DOM.

## round 9 · 2026-10-22T18:00:00+03:00

Fix round, AC2 «Typing does not re-run the lead search; blur, Escape or apply runs it». No new test written: the host tests (filters-search.component.spec.ts, round 8) and the istl-search `commit` tests (istl-search.component.spec.ts, describe at :2398 — commit on focusout outside, on Escape, never into a suggestion / recent row / × button) already exist; the fix is already in the tree (onCommit / appliedSearch, `commit` output), so `fe-check ac 2` is PASS (2/2 files green) and cannot show red on this code. Left untouched, frozen with `accept`. No stubs, no guards.

## round 10 · 2026-10-22T19:00:00+03:00

Fix round, AC2 «× clears the applied search at once». No stubs.
- `src/app/shared/ui/form/istl-search/istl-search.component.spec.ts`, in «The Clear button keeps focus and brings history back»: «should emit commit with an empty text once and keep focus in the input» — red: commits `[]`, expected `['']`.
- `src/app/modules/search-filters/components/filters-search/filters-search.component.spec.ts`, new `describe('Scenario: The Clear button clears the applied search at once')`: «should run the search with an empty text at once, without a blur» — red: setSearchResult called 1 time, expected 2.
- guard: «should not run the search» (× with no applied search) — green by design.

## round 11 · 2026-10-22T20:00:00+03:00

Fix round, AC2 «× clears the applied search at once» (search left in the URL after a URL landing). `src/app/modules/search-filters/search-filters.component.spec.ts`, new `describe('Scenario: Typing does not re-run the lead search; blur, Escape or apply runs it')`, mounted with queryParams `{page:'1', search:'іва'}`. No stubs, no guards.
- «should keep `search` out of the stored filters slice» — red: `getFilters()` is `{ search: 'іва' }`.
- «should navigate without a `search` query param once the search is cleared» — red: last navigate queryParams `{ page: 1, search: 'іва' }`.
