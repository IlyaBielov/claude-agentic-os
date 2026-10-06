# Capability: AI Search
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Persist active filter toggles across an AI search
The search-filters store SHALL retain the active `unbought` and `unholded` toggle values when
applying the filters returned by an AI search, so a toggle enabled before the search stays enabled
after it.

#### Scenario: unbought toggle survives AI search
- Given the store filters have `unbought` set (toggle ON) and no other filters
- When AI search results with a filter set (e.g. `{ state: [...] }`) are applied
- Then the store filters still contain `unbought` (toggle reads ON) alongside the AI-returned filters

#### Scenario: unholded toggle survives AI search
- Given the store filters have `unholded` set (toggle ON)
- When AI search results with a filter set are applied
- Then the store filters still contain `unholded` (toggle reads ON)

#### Scenario: both toggles survive together
- Given the store filters have both `unbought` and `unholded` set
- When AI search results are applied
- Then the store filters still contain both `unbought` and `unholded`

#### Scenario: toggle survives an empty AI result
- Given the store filters have `unbought` set
- When AI search returns no filters (empty result) and the result is applied
- Then the store filters still contain `unbought` (the toggle is not dropped)

### Requirement: Merge AI-returned filters with the preserved toggles
When AI search returns filters, the applied store filters SHALL contain both the AI-returned filter
keys and the preserved active toggles, and the previously selected saved filter SHALL be reset.

#### Scenario: AI filters and toggles coexist in the applied filters
- Given the store filters have `unholded` set and a saved filter selected
- When AI search results `{ state: [...] }` are applied
- Then the applied filters contain both `state` and `unholded`, and `selectedSavedFilter` is null

### Requirement: AI-results effect preserves toggles instead of full-clearing
The filters-search AI-results effect SHALL apply AI results through the toggle-preserving path rather
than fully clearing filters, so a user's toggle set before "Search with AI" remains applied after
results load.

#### Scenario: results emission keeps the toggle
- Given the SearchFiltersStore has `unbought` set
- When `aiSearchStore.results()` emits a payload with filters
- Then after the effect runs the SearchFiltersStore filters still contain `unbought`

_Provenance:_ ISTL-7150 · verify · AI search on leads / my-leads (PR #700) — Certify skipped (user opted out of unit tests); certified by verify PASS 4/4

### Requirement: AI answer halves apply independently
The filters-search AI-results effect SHALL apply the two halves of an AI answer independently: a non-empty
`filters` object is applied through the toggle-preserving path, and a non-empty `search` string is applied as
the store search term and reflected in the search input — each regardless of the other half's presence.

#### Scenario: search-only answer applies the search
- Given AI search mode is active and the search-filters store has no search term
- When the AI results signal emits `{ filters: {}, search: "Kingman" }`
- Then the store search term becomes `"Kingman"`, the search control shows `"Kingman"`, and the filters are
  applied as `null` (no phantom filter set)

#### Scenario: full answer applies both halves
- Given AI search mode is active
- When the AI results signal emits `{ filters: { state: [...] }, search: "Houston" }`
- Then the AI filters are applied AND the store search term becomes `"Houston"`

_Provenance:_ ISTL-7455 · verify · running app `/leads` AI mode — "Kingman" search-only answer + a both-halves query, network capture (Certify skipped — no unit spec)

### Requirement: Unusable AI answer is ignored
An AI answer carrying neither a filter set nor a search term SHALL be ignored: no search is set, no filters
are applied, no empty state is fabricated, and the leads page stays on its current query with its current
results.

#### Scenario: nothing-usable answer leaves state untouched
- Given AI search mode is active and the feed shows the default lead list
- When the AI results signal emits `{ filters: {} }` (no search)
- Then the store search stays `null`, filters are applied as `null`, and the results are cleared without
  error

#### Scenario: leads request is never short-circuited in AI mode
- Given AI search mode is active
- When `getLeads()` runs (for any reason)
- Then a real leads request is issued to the service — the FE never renders "No leads found" without a
  backend response behind it

#### Scenario: list keeps showing leads after an unusable answer
- Given the leads feed shows results and AI mode is on
- When the user searches a city the AI normalizer fails on (e.g. "Bethel") and the answer comes back with
  empty filters and a usable search, or with nothing usable
- Then the feed either shows the backend's genuine results for the search term, or (nothing usable) keeps
  showing the default list — never an instant fabricated empty state

_Provenance:_ ISTL-7455 · verify · running app `/leads` AI mode — unparseable query, DevTools network (a real `/leads` request behind every answer) (Certify skipped — no unit spec)

### Requirement: Empty-state Clear search reflects real filter state
The leads "No leads found" empty state SHALL show its "Clear search" action exactly when there are selected
filters or a search term in the search-filters store, with no AI-specific flag involved.

#### Scenario: genuine zero-result search offers Clear search
- Given a search term (typed or AI-applied) that genuinely returns zero leads from the backend
- When the empty state renders
- Then the "Clear search" action is visible, and activating it clears filters + search and reloads the
  default list

#### Scenario: zero results with nothing to clear hides the action
- Given no selected filters and no search term
- When the empty state renders
- Then the "Clear search" action is absent

_Provenance:_ ISTL-7455 · verify · running app `/leads` genuine zero-result search + a no-filter empty state (Certify skipped — no unit spec)
