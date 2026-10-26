# ISTL-7856 — Make lead feed search suggestions appear instantly and stop the panel from flickering

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-22** · PR [#949](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/949) → `dev` · branch `feature/ISTL-7856-make-lead-feed-search-suggestions` · commit `7a84010d7`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Lead feed search suggestions used to wait 300 ms before the request, cleared the rows while it ran and closed and reopened the panel on every keystroke, so the panel blinked and the rows replayed a cascade animation. Now the request starts on the keystroke, the panel stays open while the user types, and a query already seen in the session shows its rows at once with no request. While a new query loads, the panel shows three skeleton rows under Instant Results. The panel fades in once on open (about 80 ms) and never animates its rows.

Typing no longer re-searches the lead list. The search runs on blur, Escape, Enter, the Search button, a picked suggestion or a recent search. The clear (×) button empties the field and resets the search at once.

## Why it was built this way
- **No debounce, cancel instead.** Every keystroke sends the request and the previous one is cancelled (switchMap), so a slow response for an older text can never replace the rows of the current one. Debounce was the main source of the wait the ticket describes.
- **Session cache in the suggestions service, not in the component.** Key is user + premium flag + the trimmed text, 50 entries, least recently used evicted, errors never cached. A root service keeps the cache across the compact and full search bars, which are two separate component instances.
- **A text with no matches shows Recent Searches** instead of closing the panel (agreed with the team lead). With no history the panel closes once.
- **Lead list search on apply, not per keystroke**: a list search on every typing pause reloaded the feed under the user while they typed. The host compares the text with the applied search, so a suggestion pick followed by a blur sends one request, not two.
- **The search URL param is read only into the search slice.** It used to be copied into the filters as well, so clearing the search after landing on a URL with a search left it in the address and a reload applied it again. This also fixes removing the search chip after such a landing.
- **Recent row highlight on the whole row**, the remove button a white chip on it, so the tint reaches the panel edge.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Typing over an open panel keeps it open; rows update in place.
- Backspace to a text already seen this session shows its rows at once, no request.
- A new text: three skeleton rows under Instant Results until the response, Recent Searches below them when the user has history.
- A text with no matches: Recent Searches stay; with no history the panel closes once.
- The panel closes only on blur, Escape, or applying a suggestion / recent search / search. Escape keeps the typed text.
- The lead list is searched on blur, Escape, Enter, the Search button or a picked suggestion / recent search; never while typing. × clears the field and the search at once (the search param leaves the URL), focus stays in the field and Recent Searches stay open.
- Remove on one recent row collapses only that row; Clear all or removing the last row fades the panel once.
- A request error behaves like an empty response; it is not cached, so the next keystroke retries.

## Visual changes
Suggestions panel on the lead feed search: one short fade on open instead of the row cascade; skeleton rows (two grey shimmer bars each) while loading; recent row hover / keyboard highlight across the full row width with a white remove chip; the keyboard-active suggestion row keeps its grey tint and red bar. Reduced motion turns every animation off.

## Risk & regressions
- `istl-search` is shared: the lead feed, `/my-leads`, `/lead-hub`, `/auto-match`, `/issues`. Only hosts with suggestions enabled use the cache and the skeleton; the commit-on-blur output is bound only by the lead feed search box.
- The lead feed URL handling (`search-filters.component.ts`) changed how `search` is read: Back / Forward between searches, a filters-only URL, a saved filter and a search plus a state filter were checked and behave as before.
- The list no longer refreshes while typing: blur or Enter applies the text.
- Not checked on real iOS Safari / Android Chrome devices, only in phone emulation (iPhone 13 WebKit, Pixel 7 Chromium). Real devices are for QA.

## How to verify
Log in as a wholesaler on dev, open /leads (classic search mode).
1. Focus the search, type a city letter by letter: the panel stays open, no blink; a new text shows three skeleton rows, then rows.
2. Backspace to a text already typed: rows appear at once; DevTools Network shows no new lead-suggestions request.
3. Type a text with no matches: Recent Searches stay (with history).
4. Type and wait 2 s: no /leads/all request; click outside: one request with that search; the URL gains search.
5. Pick a suggestion: one request, the panel closes; Escape closes and keeps the text.
6. Open /leads?page=1&search=abc directly, click ×: the field is empty, the URL is ?page=1, reload keeps it empty. Remove the Search chip after such a landing: same.
7. Hover / ArrowDown on a recent row: grey across the full width, white ×; Remove one of two rows collapses only it; Clear all fades the panel once.
8. Repeat 1–5 on real iOS Safari and Android Chrome.
Unit suite green (202 files, 2140 tests); the lead feed e2e suggestion tests pass.

## Context for whoever picks this up next
- `IstlSearchComponent` keeps the panel mounted while `showDropdown` holds (rows, recent searches or the skeleton); clearing rows never closes it, only `closeSuggestions()` does, and it keeps the content unchanged while the panel leaves so the close is one fade.
- `lastRequestedQuery` guards against a late response for an older text; Enter applies the Combined suggestion only when its rows belong to the current text.
- `commit` is emitted on focusout to outside the host, on Escape and from the clear button; the host (`FiltersSearchComponent.onCommit`) searches only when the trimmed text differs from the applied search. Typing still writes the raw text to the store (`setSearch`) so the compact bar can restore it; it never calls `setSearchResult`.
- In `SearchFiltersComponent`, `search` must come only from its own argument: `readUrl` splits it off the hydrated filters and `moduleQuery` skips it in the filters loop. Putting it back into the filters slice brings back the stale-URL bug.
- The suggestions cache lives in `SearchSuggestionsService` (root) and is keyed by user, so a logout or account switch never serves another user's rows.

## Entry points
- `src/app/shared/ui/form/istl-search/istl-search.component.ts:71` — `IstlSearchComponent` (`istl-search`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/modules/search-filters/components/filters-search/filters-search.component.ts:36` — `FiltersSearchComponent` (`app-filters-search`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/modules/search-filters/search-filters.component.ts:66` — `SearchFiltersComponent` (`app-search-filters`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/core/services/search-suggestions.service.ts:12` — `SearchSuggestionsService`

## Files changed
- **Added (1):** `search-suggestions.service.spec.ts`
- **Modified (10):** `search-suggestions.service.ts`, `filters-search.component.html`, `filters-search.component.spec.ts`, `filters-search.component.ts`, `search-filters.component.spec.ts`, `search-filters.component.ts`, `istl-search.component.html`, `istl-search.component.scss`, `istl-search.component.spec.ts`, `istl-search.component.ts`

<details><summary>diffstat</summary>

```
 .../services/search-suggestions.service.spec.ts    |  174 +++
 .../core/services/search-suggestions.service.ts    |   35 +-
 .../filters-search/filters-search.component.html   |    1 +
 .../filters-search.component.spec.ts               |  100 +-
 .../filters-search/filters-search.component.ts     |   24 +-
 .../search-filters.component.spec.ts               |   29 +
 .../search-filters/search-filters.component.ts     |    7 +-
 .../ui/form/istl-search/istl-search.component.html |   19 +-
 .../ui/form/istl-search/istl-search.component.scss |  103 +-
 .../form/istl-search/istl-search.component.spec.ts | 1242 +++++++++++++++++++-
 .../ui/form/istl-search/istl-search.component.ts   |  179 ++-
 11 files changed, 1751 insertions(+), 162 deletions(-)
```
</details>
