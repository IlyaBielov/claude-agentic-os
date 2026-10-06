# Capability: Search suggestions
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7398 (PR #789, merged to `dev` 2026-08-26). Covers the `istl-search`
suggestions dropdown on the leads list: multi-attribute suggestion rows, the redesigned panel
chrome, and the Recent Searches section. Sibling capabilities: `search-filters` (filter chips /
sticky bar), `ai-search` (AI mode).

**Scope note — synced under `--force`.** The Recent Searches Requirements were a mid-flight
scope extension, so their specs were written alongside the implementation rather than RED-first,
and their 3 `verify`-routed scenarios (logout wipe, keyboard on a closed panel, Recent-section
visual fidelity vs Figma `57818:21225`) had **no runtime proof at sync time** — `verify.md`
round 4 was never run. Everything else is certified: `verify.md` round 3 PASS (13/13) for the
dropdown redesign, and the 9 unit-routed Recent-Searches scenarios are green in
`istl-search.component.spec.ts` on `dev`. Review round 4 recorded 7 blocking findings whose
fixes were confirmed present in merged `dev` at sync time (focusout re-arm, `role="listbox"`
re-scoped to the `<ul>` + `role="combobox"` on the input, the recent-searches wipe in
`LogoutService.clearSession()`, error-path specs, `calc()` removed) but were never formally
re-reviewed in a round 5.

**Follow-up sync 2026-09-09 (PR #824, QA items #7/#8).** Two requirements MODIFIED and one ADDED. All
`verify`-routed scenarios of the modified requirements were driven at runtime (verify rounds 1–7 on
`/leads` and `/auto-match`, final PASS 5/5); "Keyboard does not drive a closed panel" is now proven too
(Escape-closed panel + Enter → raw text, rounds 3–4). Still unproven: "History does not survive a logout".

**Follow-up sync 2026-09-10 (ISTL-7587, PR #829).** Two requirements ADDED: the `istl-search` host opt-out
(`suggestionsEnabled`, default `true`) and the MyCRM / non-lead-search hosts running without suggestions.
All five `unit` scenarios are green in `istl-search.component.spec.ts` / `filters-search.component.spec.ts` on
`dev`; "MyCRM shows only the filtered table" is a durable e2e (`search-suggestions.spec.ts`); the `/leads`,
`/auto-match` and mobile-select runtime scenarios were driven in verify rounds 1–2. Venue note: `/auto-match`
now mounts `istl-search` with suggestions off, so "The search box works when bound through formControlName"
(provenance `/leads + /auto-match`) is proven at runtime on `/leads` only from here on — the requirement itself
is unchanged. Still unproven: "History does not survive a logout".

## Requirements

### Requirement: Suggestion selection applies the display text
Selecting a suggestion SHALL put the item's `display` string into the search input and emit it as the search query.

#### Scenario: Mouse selection
- Given the dropdown shows a suggestion with `display: "Austin, TX 3 Bedroom"`
- When the user mousedowns that row
- Then the input control's value becomes "Austin, TX 3 Bedroom", `searchClick` emits "Austin, TX 3 Bedroom", and the dropdown closes

#### Scenario: Enter on the keyboard-active row
- Given the dropdown is open and ArrowDown has made the first suggestion active
- When the user presses Enter
- Then `searchClick` emits that suggestion's `display` value (not any other field) and the dropdown closes

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit

### Requirement: Suggestion row content
Each suggestion row SHALL show the category label above the display value, with a lead-count pill alongside.

#### Scenario: Single-category row
- Given a suggestion `{ type: 'single', label: 'County, city', display: 'Travis County, TX', count: 3847 }`
- When the dropdown renders
- Then the row shows "County, city" as the label, "Travis County, TX" as the value, and a count pill

#### Scenario: Combined row is marked distinct
- Given the response's first item is `{ type: 'combined', label: 'Combined', … }` followed by single items
- When the dropdown renders
- Then the combined row carries the combined modifier (emphasized value + red pill styling hook) and the single rows do not

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit

### Requirement: Lead count formatting
The lead-count pill SHALL format the count with thousands separators and pluralize the unit.

#### Scenario: Thousands separator
- Given a suggestion with `count: 3847`
- When the row renders
- Then the pill text is "3,847 leads"

#### Scenario: Singular count
- Given a suggestion with `count: 1`
- When the row renders
- Then the pill text is "1 lead"

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit

### Requirement: Dropdown chrome outside the listbox
The dropdown SHALL show an "Instant Results" header above the suggestions and a "Press Enter to search · ESC to close" footer below them, neither of which is an option of the listbox.

#### Scenario: Header and footer render with an open dropdown
- Given suggestions are showing
- When the dropdown renders
- Then the header text and footer hint are visible, and the listbox contains exactly as many `option` elements as there are suggestions (header/footer excluded)

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit

### Requirement: Dropdown visual design
The dropdown SHALL match Figma node `57818:17717`: detached panel (4px below the input, radius 12, 1px soft-200 border, 0 8px 32px shadow), 56px rows, combined value SemiBold vs single Medium, red count pill (`#FCE6E6`/`#D90000`) on combined vs neutral pill on singles, first separator `soft-200` and subsequent separators `neutral-100`, neutral header/footer bands; when the content exceeds the viewport-derived cap the panel SHALL scroll vertically inside its rounded frame with the header and footer staying in flow, and when the content fits it SHALL render with no scrollbar, exactly as before.
_Was: the panel grew to its content height with `overflow: hidden` and no cap, so a tall panel ran below the viewport and relied on page scroll._

#### Scenario: Multi-category dropdown matches the mockup
- Given a query that parses into 3+ categories on dev data
- When the dropdown opens
- Then the rendered panel matches node `57818:17717` in geometry, typography weights, the two separator colors, and both pill color variants

#### Scenario: Single-category dropdown has no combined row
- Given a query that parses into exactly one category
- When the dropdown opens
- Then only the header, one 56px row, and the footer render (node `57818:16029`) with no combined row and no dark separator

#### Scenario: A capped panel keeps the design chrome
- Given a panel whose content exceeds the cap at 1366x768
- When it opens and is scrolled
- Then the scrollbar sits inside the 12px-radius frame, border/shadow/enter-leave animation are unchanged, rows keep their 56px/44px heights and ellipsis, and the same panel at 1920x1080 (content fits) shows no scrollbar and matches node `57818:17717` pixel-for-pixel with the pre-fix render

_Provenance:_ ISTL-7398 · verify · Figma nodes `57818:17717` / `57818:16029`, leads list `/leads` · ISTL-7632 · verify · `/leads` @ 1366x768 and 1920x1080

### Requirement: Query pipeline and keyboard interaction (pre-existing, preserved)
The search input SHALL debounce suggestion requests by ≥250ms with stale-request cancellation, SHALL support ArrowUp/ArrowDown row navigation and Escape-to-close, and on Enter with no active row SHALL apply the open dropdown's Combined suggestion when one is present for the CURRENT text on the lead search (a `recentsKey` host) — never on other hosts — otherwise run a search with the typed text.
_Was: Enter with no active row always ran a normal search with the typed text, even when a Combined row was showing._

#### Scenario: Debounced, cancelable fetch
- Given the user types a multi-attribute query quickly · When they pause typing · Then exactly one suggestions request for the final text is in flight (earlier ones cancelled) and the dropdown reflects that response

#### Scenario: Enter with no active row applies the Combined suggestion
- Given the dropdown is open with `{ type: 'combined', display: 'Illinois, Vacant' }` first and single rows after it, and no row is active · When the user presses Enter · Then the input value becomes "Illinois, Vacant", `searchClick` emits "Illinois, Vacant" exactly once, "Illinois, Vacant" is stored in recent searches, and the dropdown closes

#### Scenario: Enter with no active row and no Combined row searches the typed text
- Given the input holds "illinois" and the open dropdown shows only `type: 'single'` rows · When the user presses Enter · Then `searchClick` emits "illinois" verbatim, the input value is unchanged, and the dropdown closes

#### Scenario: Enter after Escape ignores the Combined suggestion
- Given a Combined row was showing and the user pressed Escape · When the user presses Enter · Then `searchClick` emits the typed text, not the Combined display

#### Scenario: The Search button always searches the typed text
- Given the dropdown is open with a Combined row and no row is active · When the user activates the Search button · Then `searchClick` emits the typed text verbatim (only Enter targets the Combined row)

#### Scenario: Keyboard navigation still works after the redesign
- Given the redesigned dropdown is open on the leads list with dev data (`q=illinois vacant`) · When the user presses ArrowDown/ArrowUp, Escape, and Enter with no active row · Then the active row cycles with visible highlight, Escape closes the dropdown, bare Enter on an open multi-category dropdown issues the leads request with `search=Illinois, Vacant`, and bare Enter on a single-category dropdown issues it with the typed text

#### Scenario: Escape closes the panel but keeps the typed text
- Given the input holds "illinois vacant" (dropdown open or closed) · When the user presses Escape · Then any open dropdown closes, the keydown's default action is prevented (so the browser's native `type="search"` Escape-clear does not fire), the input still holds "illinois vacant", and Recent Searches do not open; with an EMPTY input the keydown default is left to the browser

#### Scenario: Enter never applies a Combined suggestion from a previous query
- Given the dropdown showed a Combined row for "illinois vacant" and the user replaced the text with "texas" whose suggestions have not arrived yet · When the user presses Enter with no active row · Then `searchClick` emits "texas", the input still holds "texas", and nothing from the previous query is stored in recent searches

#### Scenario: Correcting the text back to the same query re-shows the cached suggestions
- Given the dropdown is open with a Combined row for "illinois vacant" and the request for an intermediate text has not yet resolved (the last RESOLVED query is still "illinois vacant"; once the intermediate response lands it becomes the cached query and this scenario no longer applies) · When the user edits the text and corrects it back to "illinois vacant" · Then the cached rows for that query render again without a new request, the panel is not marked loading, no row is highlighted (`aria-activedescendant` absent), and a bare Enter applies "Illinois, Vacant"

#### Scenario: A whitespace-only edit is not a new query
- Given the dropdown is open with rows for "illinois vacant" · When the user appends or removes trailing whitespace and the debounce elapses · Then no additional suggestions request is issued, the rows and Recent Searches stay rendered, and a bare Enter still applies the Combined row

#### Scenario: Enter on a non-lead-search host never applies a Combined row
- Given `istl-search` is mounted without `recentsKey` (mobile select filter, auto-match user search) and the response happens to carry a `type: 'combined'` row · When the user presses Enter with no active row · Then `searchClick` emits the typed text verbatim and the input value is unchanged

#### Scenario: A programmatic value write never leaves rows from a previous query clickable
- Given the dropdown is open with a Combined row for "illinois vacant" · When the host writes a different value programmatically (`setValue`/`patchValue`, no `input` event) · Then the previous query's rows are gone (`[role=option]` count 0, `combinedSuggestion()` null, no active row) so a pointer click can no longer apply them; a programmatic write of the SAME trimmed text as the cached query keeps the cached rows

#### Scenario: A programmatic value write supersedes the pending request for the old text
- Given the user typed "illinois vacan" and its debounced suggestions request has not resolved yet · When the host writes "texas" programmatically (no `input` event) and the old response then arrives · Then the old rows are not rendered under the new text (`[role=option]` count 0, `combinedSuggestion()` null) — the write re-keys the pipeline so the stale response is dropped

#### Scenario: A late response for an earlier query never drives the implicit Combined on Enter
- Given the user typed "illinois vacant" then appended "x" before the "illinois vacant" response arrived, and that response arrives (rows rendered, panel open) · When the user presses Enter with no active row · Then `searchClick` emits "illinois vacantx" verbatim (the Combined row belongs to a different text than the input holds) and the input is unchanged

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit (12 of 14 scenarios) · verify · leads list `/leads` + `/auto-match` (rounds 1–7, 2026-09-07..09) for "Debounced, cancelable fetch" · "Keyboard navigation still works after the redesign" · "Escape closes the panel but keeps the typed text"

### Requirement: The lead search SHALL remember recent searches for that search box only
The lead search SHALL remember recent searches for that search box only, and SHALL show the Recent Searches section only when the input is empty or live suggestions are also showing — never as the sole content of the panel for a typed query.
_Was: Recent Searches rendered whenever history existed and the panel was open, so a typed query with zero suggestions opened a Recent-Searches-only panel and Arrow/Enter ran a history entry instead of the typed text._

#### Scenario: A run search is remembered
- Given the lead search box · When the user runs a search (Enter, the Search button, or picking a suggestion) · Then that text is stored newest-first, de-duplicated case-insensitively, capped at 5

#### Scenario: Recent searches are shown on an empty focus
- Given stored history · When the user focuses the empty input · Then the panel opens showing only `RECENT SEARCHES` — no `INSTANT RESULTS` header

#### Scenario: A typed query with no suggestions opens no panel
- Given stored history and the input holds "zzzznonmatch" · When the suggestions response is `{ items: [] }` · Then no panel renders (neither `RECENT SEARCHES` nor `INSTANT RESULTS`), `aria-expanded` is false, ArrowDown highlights nothing, and Enter emits "zzzznonmatch"

#### Scenario: History stays hidden while a typed query is loading
- Given stored history and the input holds "aus" · When the suggestions request is in flight and has not responded · Then no panel renders; once the response delivers ≥1 suggestion, `INSTANT RESULTS` and `RECENT SEARCHES` both render

#### Scenario: History accompanies live suggestions
- Given stored history · When a typed query returns ≥1 suggestion · Then the panel shows the suggestion rows under `INSTANT RESULTS` and the history rows under `RECENT SEARCHES`, and ArrowDown walks suggestions first, then history

#### Scenario: Clearing the text brings history back
- Given stored history and a typed query whose response was `{ items: [] }` (no panel) · When the user deletes the text so the input is empty · Then the panel opens showing only `RECENT SEARCHES`

#### Scenario: Selecting a recent search runs it
- Given a recent row · When the user clicks it or highlights it with the arrows and presses Enter · Then the input takes that text, the panel closes, and the search runs

#### Scenario: One row can be removed without running it
- Given two or more recent rows · When the user activates a row's Remove · Then only that entry disappears, the panel stays open, no search runs, and focus returns to the input

#### Scenario: Clear all empties the section
- Given stored history · When the user activates `Clear all` · Then every entry and the whole section disappear and the namespace is cleared from storage

#### Scenario: History belongs to one search box
- Given `istl-search` is also mounted on the mobile select filter and the auto-match user search · When a search is run in either of those · Then nothing is written to history and focusing them empty opens no panel

#### Scenario: History does not survive a logout
- Given stored history · When the user logs out · Then every recent-search namespace is removed from local storage

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit (10 of 11 scenarios) · verify · leads list `/leads` + `/auto-match` (rounds 1–7, 2026-09-07..09) for "History does not survive a logout" — ⚠ "History does not survive a logout" still NOT PROVEN at runtime (see scope note)

### Requirement: The dropdown SHALL distinguish a pointer highlight from a keyboard selection

#### Scenario: Pointer leave clears only what the pointer highlighted
- Given the pointer highlighted a row
- When the pointer leaves the list
- Then no row is highlighted

#### Scenario: Pointer leave preserves a keyboard selection
- Given the arrows selected a row
- When the pointer passes over and leaves the list
- Then the keyboard-selected row stays active so Enter still picks it

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit

### Requirement: The dropdown SHALL stay usable across focus churn

#### Scenario: Re-focus within the blur grace period keeps the panel open
- Given an open panel
- When the input blurs and is re-focused inside 200 ms
- Then the panel is still open once the grace period has passed

#### Scenario: Keyboard does not drive a closed panel
- Given stored history and a closed panel
- When the user presses ArrowDown or Enter
- Then nothing is highlighted and Enter runs a plain search of the typed text

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit ("Re-focus within the blur grace period") · "Keyboard does not drive a closed panel" · verify · leads list `/leads` (proven 2026-09-08, verify rounds 3–4)

### Requirement: The search input SHALL work as a formControlName host and show a visible keyboard focus indicator
The search input SHALL render and gate its panel correctly whether the host binds it through `[formControl]` or `formControlName`, and SHALL render a visible focus indicator on keyboard focus (`:focus-visible`) without changing pointer-focus styling.

#### Scenario: The search box works when bound through formControlName
- Given a host form binds `<istl-search formControlName="search">` inside a FormGroup · When the page renders and the form sets the control value · Then the component renders without error and its panel gating reacts to the form-driven value

#### Scenario: The keyboard-focused search input shows a visible focus indicator
- Given the leads page is rendered · When the user reaches the search input with Tab · Then the input (or its field wrapper) renders a visible focus indicator that differs from the unfocused state (outline or box-shadow, not `none`), and pointer focus is unaffected

_Provenance:_ ISTL-7398 · `istl-search.component.spec.ts` · unit (1 of 2 scenarios) · verify · leads list `/leads` + `/auto-match` (rounds 1–7, 2026-09-07..09) for "The search box works when bound through formControlName" · "The keyboard-focused search input shows a visible focus indicator"

### Requirement: Suggestions can be disabled per host
The search input SHALL expose a boolean `suggestionsEnabled` input (default `true`); when `false` it SHALL issue no suggestions request on typing or on focus and SHALL never render the suggestions dropdown, while Enter and the Search button still run a plain search of the typed text.

#### Scenario: A disabled host fires no suggestions request while typing
- Given `istl-search` is mounted with `[suggestionsEnabled]="false"` and the suggestions service is faked · When the user types "aus" and the 300 ms debounce elapses · Then `getSuggestions` was never called and no `listbox` named "Search suggestions" is in the DOM

#### Scenario: A disabled host fires no suggestions request on focus with text present
- Given `istl-search` is mounted with `[suggestionsEnabled]="false"` and its control already holds "aus" · When the input receives focus · Then `getSuggestions` was never called and no dropdown renders

#### Scenario: A disabled host still runs a plain search on Enter
- Given `istl-search` is mounted with `[suggestionsEnabled]="false"` and the input holds "aus" · When the user presses Enter · Then `searchClick` emits "aus" exactly once

#### Scenario: The default keeps suggestions on
- Given `istl-search` is mounted with no `suggestionsEnabled` binding and the faked service answers `{ items: [{ display: 'Austin, TX' }] }` · When the user types "aus" and the debounce elapses · Then `getSuggestions` was called exactly once with "aus" and a `listbox` with one `option` reading "Austin, TX" renders

#### Scenario: Turning suggestions off hides an already-open dropdown and disarms the keyboard
- Given `istl-search` is mounted enabled, the user typed "aus" and one suggestion row rendered · When the host flips `suggestionsEnabled` to `false` · Then no `listbox` is in the DOM, and ArrowDown followed by Enter emits `searchClick` with "aus" (the hidden row is never selected)

#### Scenario: Non-lead-search hosts run without suggestions
- Given the mobile select filter (`istl-select-mobile`) and the auto-match "Search user" box mount `istl-search` with `[suggestionsEnabled]="false"` · When the user types 3 characters in either · Then no `/search/lead-suggestions` request is issued and no suggestions `listbox` renders, while the host's own filtering still applies

_Provenance:_ ISTL-7587 · `istl-search.component.spec.ts` · unit (5 of 6 scenarios) · verify · `/auto-match` Search by name + a mobile-viewport `istl-select` filter sheet (verify round 2, 2026-09-10) for "Non-lead-search hosts run without suggestions"

### Requirement: The MyCRM search box runs without suggestions
The `orders` entity config SHALL disable suggestions (`searchSuggestions: false`) and `filters-search` SHALL pass that flag to `istl-search`, so the MyCRM search filters the table only, while the `leads` config keeps suggestions enabled.

#### Scenario: The orders search box requests no suggestions
- Given `filters-search` renders with the real store configured for `FILTERS_ENTITY.orders` and a faked suggestions service · When the user types "aus" and the debounce elapses · Then `getSuggestions` was never called and no `listbox` named "Search suggestions" renders

#### Scenario: The leads search box still requests suggestions
- Given `filters-search` renders with the real store configured for `FILTERS_ENTITY.leads` · When the user types "aus" and the debounce elapses · Then `getSuggestions` was called exactly once with "aus"

#### Scenario: MyCRM shows only the filtered table
- Given a wholesaler on `/my-leads` with orders in the table · When they type 3 characters into the search field and wait past the debounce · Then no request to `/search/lead-suggestions` is issued, no `listbox` named "Search suggestions" appears, and the orders list request carries the typed text

#### Scenario: LeadFeed keeps its suggestions dropdown
- Given a wholesaler on `/leads` · When they type 3 characters that match dev data · Then a `/search/lead-suggestions` request is issued and the suggestions dropdown renders under the input exactly as before this ticket

_Provenance:_ ISTL-7587 · `filters-search.component.spec.ts` · unit (2 of 4 scenarios) · `search-suggestions.spec.ts` · e2e for "MyCRM shows only the filtered table" · verify · `/leads` (verify rounds 1–2, 2026-09-10) for "LeadFeed keeps its suggestions dropdown"

### Requirement: The suggestions panel fits the viewport and scrolls internally
The suggestions panel SHALL cap its height to the space between its top edge and the bottom of the viewport (minus a 16px margin, never below 200px), measured when the panel opens and re-measured on window resize and on page scroll while it is open, and SHALL scroll its own content vertically (with scroll chaining to the page contained) so every row — including the Recent Searches section — is reachable without scrolling the page.

#### Scenario: The cap is derived from the viewport at open
- Given the viewport is 600px tall and the search box's bottom edge sits at 200px
- When the dropdown opens on focus with suggestions and stored history
- Then the panel's inline `max-height` is `380px` (600 − 200 − 4 − 16)

#### Scenario: The cap never drops below the usable minimum
- Given the viewport is 300px tall and the search box's bottom edge sits at 250px
- When the dropdown opens
- Then the panel's inline `max-height` is `200px`

#### Scenario: A viewport resize re-measures an open panel
- Given the dropdown is open with a `380px` cap
- When the viewport grows to 900px and a `resize` event fires
- Then the panel's inline `max-height` becomes `680px`

#### Scenario: A page scroll re-measures an open panel
- Given the dropdown is open with a `380px` cap
- When the page scrolls so the search box moves in the viewport and a `scroll` event fires
- Then the panel's inline `max-height` is re-measured from the new host position, exactly as it is on resize

#### Scenario: Recent Searches is reachable by scrolling the panel, not the page
- Given `/leads` at 1280×720 with 10 suggestion rows for the typed text and 5 stored recent searches
- When the user types the query and wheels over the open panel
- Then the panel's bottom edge stays inside the viewport, the panel scrolls to reveal the Recent Searches rows and the footer, `window.scrollY` stays 0 and the sticky compact bar is never mounted

#### Scenario: The pinned sticky bar's panel is fully reachable
- Given the page has been scrolled so the compact sticky bar is pinned and the user focuses its search box
- When a multi-category query opens the panel with stored history
- Then the panel is capped below the viewport bottom and scrolls internally to the Recent Searches rows

#### Scenario: A phone viewport reaches Recent Searches the same way
- Given `/leads` at 375×667 (simple mode) with a multi-category query and stored history
- When the panel opens
- Then it is capped inside the viewport and touch/wheel scrolling inside it reaches the Recent Searches rows

_Known gap (ISTL-7632, accepted):_ the 200px floor means that when less than 200px is available below the input — a phone with the on-screen keyboard raised — the panel still extends past the viewport bottom, and that slice cannot be brought into view by scrolling the panel.

_Provenance:_ ISTL-7632 · `istl-search.component.spec.ts` · unit (the four measurement scenarios) · `search-suggestions.spec.ts` · e2e for "Recent Searches is reachable by scrolling the panel, not the page" · verify · `/leads` pinned bar and 375×667 (judgment-only)

### Requirement: Keyboard navigation keeps the active row in view
When ArrowDown/ArrowUp moves the active row, the search input SHALL scroll that row into the nearest visible position inside the panel; pointer highlighting SHALL never scroll the panel.

#### Scenario: Arrowing into the Recent rows scrolls them into view
- Given one suggestion and one recent row are shown
- When the user presses ArrowDown twice
- Then the element whose id equals the input's `aria-activedescendant` (the recent row) was scrolled into view with `{ block: 'nearest' }`, and hovering a suggestion row afterwards triggers no further scroll

_Provenance:_ ISTL-7632 · `istl-search.component.spec.ts` · unit
