# Capability: Search filters
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7120's QA round-3 delta. **Scope note:** the LeadFeed filters redesign shipped over
three rounds (PRs #665, #718, #728) but only round 3 was authored as a spec delta — the voice-search
dialog, mode toggle, sticky bar and filter-row visual redesign from rounds 1–2 are deployed but not
yet described here. Most requirements here are `verify`-routed (Certify was user-skipped for the
seeding tickets); the ones stamped `· unit` / `· e2e` do have real spec files — read each
requirement's `_Provenance:_` line for which.

## Requirements

### Requirement: Filter chips SHALL label a value identically in classic and AI modes
A selected-filter chip SHALL resolve its text through the same option table classic mode renders, so a raw filter string (AI search, saved filter, deep link) produces the identical label — falling back to a prettified form of the raw value when the table has no entry, never a blank chip. Raw `lead_details[*]` string values SHALL now produce chips on **every** host (`/leads` as well as `/my-leads`): each value gets its own removable chip whose text is resolved through **the same A/B wording map the All-filters modal uses** (`LEAD_PARAMS_AB` via the `leadParamWording` flag), so the chip for a filter applied from the modal and the chip for the identical filter rebuilt from a raw string are character-for-character the same. The chip's removal identity SHALL keep using the RAW stored value, not the resolved label, so removing a chip still edits the query correctly. Because those enum values may themselves contain commas, tokens of a `lead_details[*]` (and `lot_size_range`) value SHALL be separated on `;` only, both when chips are built and when one is removed — every other raw key keeps its comma-tolerant splitting and its prettified fallback. The bucket-range keys keep collapsing to their single hull chip.

#### Scenario: State chip in AI mode
- Given the store holds `state = "AL,AK"` as a raw string (AI search / saved filter applied)
- When the selected-filters row renders
- Then the chips read `Alabama` and `Alaska`, not `AL` / `AK`

#### Scenario: Status chip in AI mode
- Given the store holds `status = "soldout"` as a raw string
- When the selected-filters row renders
- Then the chip reads `Sold out` — identical to the classic-mode chip

#### Scenario: Unknown raw value still renders
- Given the store holds `state = "ZZ"` (not in the states table)
- When the row renders
- Then the chip falls back to the prettified raw value and is never blank

#### Scenario: Raw lead_details value gets a chip on /my-leads
- Given the orders store holds `lead_details[multifamily] = 'Single family'` as a raw string
- When the chips row builds
- Then a chip renders for it and removing it clears exactly that token from the key

#### Scenario: Raw lead_details value gets a chip on /leads too
- Given the leads store holds `lead_details[goal] = 'Death in the family'` as a raw string (saved filter or deep link)
- When the chips row builds
- Then one chip renders reading `Loss in the family` — the A/B-resolved wording, the same text the All-filters modal shows for that option — and it carries the RAW `key:value` identity (`lead_details[goal]` / `Death in the family`) that makes it removable

#### Scenario: The modal and a deep link label the same filter identically
- Given the option `Death in the family` is ticked in the All-filters modal and applied
- When the page is then reloaded from the resulting URL (or the same filter is applied from a saved filter)
- Then the chip text is unchanged across both paths — one filter never shows two different labels
- And with the `leadParamWording` flag OFF both paths fall back to the stored value, still identically

#### Scenario: A comma-bearing enum value stays one chip
- Given a raw `lead_details[repairs] = 'Full Gut Renovation - Everything;Remodel - Kitchen, Bathroom, Roof'`
- When the chips build
- Then exactly TWO chips render, reading `Complete renovation: needs full rehab` and `Major remodel: kitchen, bathroom, roof, etc.` (the A/B-resolved wording for those two stored values) — the commas inside a stored value never split it, and the resolved label's own commas are never re-split either

#### Scenario: Removing one token leaves the rest semicolon-joined
- Given a raw `lead_details[bedrooms] = '3 Bedroom;4 Bedroom;5 Bedroom'`
- When the user removes the chip for `4 Bedroom` (it is labelled `4` once A/B-resolved; removal keys off the raw value)
- Then the key holds `3 Bedroom;5 Bedroom` (semicolon-joined, the separator the request contract uses), and removing the last remaining token nulls the key instead of leaving an empty string

#### Scenario: Range keys still collapse
- Given a raw semicolon-joined `lead_details[square]` string
- When the chips build
- Then it still renders as ONE hull chip, not one chip per bucket

_Provenance:_ ISTL-7535 · `search-filters.utils.spec.ts` · unit (6 chip scenarios: A/B label resolution, semicolon-only tokenising, removal identity, range hull) · verify · running app `/leads` deep links (earlier: ISTL-7443)

### Requirement: The selected-filter count SHALL appear once per view
Every filters surface that opens the full filter set SHALL carry the selected-filter count: the expanded classic row SHALL show `Selected (N):` **and** a count badge on its `All filters` control (both the desktop and the mobile grid), and the pinned compact bar SHALL keep the count on its `Filters` button. All of them SHALL read the same `getSelectedFiltersCount()` value, so no two surfaces can ever disagree. A count of zero SHALL render no badge at all. On the classic row the badge SHALL be rendered as a **sibling of the `All filters` button inside its `filters-more-control` wrapper**, never as a descendant of the button, because the shared `button` directive host-binds the globally clipping `ripple-wrap` class.

#### Scenario: Classic filters row
- Given filters are selected in classic mode
- When the filters row renders
- Then `Selected (N):` shows the count AND the `All filters` control carries a badge with the same number

#### Scenario: The badge is anchored outside the button's clipping box
- Given one filter is selected
- When the classic row renders
- Then each `filters-more-control` contains both the `All filters` button and the badge, the badge is NOT a descendant of that button, and the button still carries the shared `button` directive's `ripple-wrap` class

#### Scenario: Pinned sticky bar
- Given filters are selected and the page is scrolled so the compact bar is pinned
- Then the compact `Filters` button still shows the count, unchanged by the classic-row fix

#### Scenario: Nothing selected shows no badge
- Given no filters are selected
- When the filters row renders
- Then neither `All filters` control renders a badge element, and no empty badge or a `0` is shown

#### Scenario: Desktop and mobile grids agree
- Given filters are selected
- When both the desktop and the mobile `All filters` controls are rendered
- Then each carries the badge with the identical number — the two grids never disagree

_Provenance:_ ISTL-7535 · `filters.component.spec.ts` · unit (badge present/absent, sibling-not-descendant, desktop and mobile grids agree) · verify · running app `/leads` pinned compact bar (earlier: ISTL-7120)

### Requirement: An active saved-filter pill SHALL stay active when clicked again
The saved-filter pill behaves radio-like, not as a toggle: a repeat click on the already-active pill
SHALL keep it lit, emit nothing and trigger no refetch. Deselecting happens by choosing another pill.

#### Scenario: Repeat click on the active pill
- Given a saved filter is applied and its pill is active
- When the user clicks that pill again
- Then it stays visually active with `aria-pressed="true"`, `aria-disabled="true"` and
  `cursor: default`, no filter change is emitted, and the leads request count is unchanged

#### Scenario: Switching away
- Given a saved filter is active
- When the user clicks `All leads`
- Then `All leads` becomes active and the saved-filter pill goes inactive

_Provenance:_ ISTL-7120 · verify · leads list `/leads`, saved-filters row

### Requirement: The leads request SHALL carry exactly the filters shown as selected
The living spec's blanket SHALL now has ONE scoped carve-out: while the More Filters modal is open,
its edits are a DRAFT and do not reach the leads request until "Show results" promotes them. Outside
the modal (top-panel selects, results-bar toggles, chip removal, saved filters, search) the rule is
unchanged — those still apply immediately. The chips above the lead list keep describing the APPLIED
query, never the draft, so "shown as selected" stays true of everything the page displays.

#### Scenario: Modal edits do not reach the request until applied
- Given the More Filters modal open over a list of N leads · When the user ticks two chips · Then no leads request fires, the list still shows N, and the chips above the list are unchanged — only the footer's live count updates

#### Scenario: Dismissing keeps the draft but not the query
- Given unapplied modal edits · When the user closes with X / overlay / Esc · Then the applied query is untouched, and reopening the modal restores the pending selection

#### Scenario: Outside controls still apply immediately
- Given a pending unapplied draft · When the user changes the top-panel State select · Then that change applies at once and the stale draft is dropped rather than silently promoted with it

▲ **Declared as MODIFIED on 2026-08-13 after the review panel flagged it.** The deferred-search work
was first written as ADDED requirements only, which would have let `/dev-spec-sync` merge a delta that
silently narrows an existing SHALL. The narrowing is intentional; it just has to be explicit.

_Provenance:_ ISTL-7405 · verify · running app `/leads` network capture

### Requirement: The Sort by dropdown SHALL omit the selected option from its list
A `Sort by` single-select SHALL not render the currently selected option as a row in its dropdown
panel — the selected value is visible only in the closed trigger, so the list never shows a duplicate
of what the trigger already displays. Binds BOTH deployed Sort-by controls, and both are now the same
`filters-bottom` istl-select (`search-filters-bottom__sort-select`; omit is opt-in per instance via
`hideSelected`, so no other istl-select usage changes): the `/leads` instance fed by the leads sort
set, and the `/my-leads` (orders/MyCRM) instance fed by the orders sort set. Desktop only for
istl-select — its MOBILE bottom sheet has no trigger surface and deliberately keeps marking its
selected row. In `/my-leads` kanban/board view the control is absent entirely.

#### Scenario: /leads — open the dropdown with a selection
- Given `Sort by` = `Newest first` on `/leads` (istl-select instance)
- When the dropdown opens
- Then no `Newest first` row appears in the options list, the remaining options render in their
  original order with no gap where the row would be, and the trigger still shows `Newest first`

#### Scenario: /leads — changing the selection swaps the omitted row
- Given `Sort by` = `Newest first` and the dropdown is open on `/leads`
- When the user picks `Oldest first`
- Then the dropdown closes, the trigger updates to `Oldest first`, exactly ONE leads request fires
  with the new `sort_field`/`sort_direction`, and reopening the dropdown shows `Newest first` back in
  the list while `Oldest first` is absent

#### Scenario: /leads — other istl-select instances unaffected
- Given any other `istl-select` usage (multi-select filters, other single-selects) anywhere in the app
- When their dropdowns open
- Then their option lists are unchanged — `hideSelected` defaults to off and is set only on the sort
  instance

#### Scenario: /leads mobile — the bottom sheet keeps marking, not omitting
- Given `/leads` at mobile width (≤991px), where the Sort by istl-select opens as a bottom-sheet
  dialog that has NO trigger surface
- When the sheet opens with `Sort by` = `Newest first`
- Then the `Newest first` row IS present in the sheet's list and visually marked as selected — the
  omit behavior is desktop-only for istl-select (with no trigger, omission would leave the current
  sort visible nowhere and make taps mutate the list with zero feedback)

#### Scenario: /my-leads — open the dropdown with a selection (istl-select instance)
- Given `Sort by` = `Newest first` on `/my-leads` (orders sort set, no Price sorts)
- When the user opens the dropdown
- Then `Newest first` is not present as a selectable row, and the remaining orders options are

#### Scenario: /my-leads — changing the selection swaps the omitted row
- Given `Sort by` = `Newest first` and the dropdown is open on `/my-leads`
- When the user picks `Oldest first`
- Then `Oldest first` becomes the trigger label and is omitted from the list, and `Newest first`
  returns to it

#### Scenario: /my-leads — keyboard navigation is no longer available (declared regression)
- Given the `Sort by` control on `/my-leads`
- When the user focuses it and presses an arrow key
- Then no panel opens via the keyboard — the control matches `/leads`' istl-select behavior, which
  has never supported keyboard navigation
- (Deliberate regression vs the prior `lead-components-sorting` mat-select instance, whose scenarios
  additionally covered arrow-key navigation reaching only visible options, arrow-on-closed-trigger
  opening the panel, and the mat-select panel boundary. Accepted when `/my-leads` moved onto the
  shared module, ISTL-7443.)

#### Scenario: /my-leads — absent in board view
- Given `/my-leads` in kanban/board view
- When the bottom bar renders
- Then no `Sort by` control is present

_Provenance:_ ISTL-7393 · verify · `/leads` `search-filters-bottom__sort-select` (desktop + mobile sheet) · ISTL-7443 · verify · `/my-leads` `filters-bottom` istl-select, list + board view

### Requirement: A multi-select option SHALL toggle on re-click
A multi-select filter dropdown (e.g. `State`) SHALL keep its toggle behaviour: clicking an
already-checked value unchecks it and removes its chip. (Preserved from the superseded single-select
requirement — multi-selects are unaffected by the Sort by change.)

#### Scenario: Multi-select unaffected
- Given a multi-select (`State`) with a value checked
- When the user clicks that value again
- Then it unchecks and its chip is removed, as today

_Provenance:_ ISTL-7393 · verify · `State` dropdown on `/my-leads` (URL param + chip round-trip)

### Requirement: "Clear all" in the mobile sheet SHALL not disturb the sort
The mobile filters sheet's `Clear all` emits an empty value even for the single-select Sort by; the
sort handler SHALL ignore that empty emission — keeping the current sort in the store — instead of
reading an absent first entry and throwing.

#### Scenario: Clear all on the mobile sheet
- Given the mobile filters sheet is open on `/leads` with a sort selected
- When the user taps `Clear all`
- Then no error is thrown, the stored `sort_field`/`sort_direction` are unchanged, and the sheet's other filters clear as today

_Provenance:_ ISTL-7393 · verify · `/leads` mobile filters sheet → `Clear all` (console clean)

### Requirement: The open Sort by select SHALL show a boundary between field and list
The open `Sort by` select SHALL render a 1px divider in the seam between the closed field and the
option list, so the two do not read as one continuous box. The `--open` state turns the select's own
bottom border transparent and the panel body carries no top border, so the divider is painted in the
seam the panel's offset already leaves (body at `top: 41px` = the 40px head plus this 1px).

#### Scenario: Divider in the open state
- Given the `Sort by` select on `/leads` desktop
- When its dropdown opens
- Then a 1px line separates the field from the option list, sitting exactly in the seam with no double border and no 1px jump of the panel

_Provenance:_ ISTL-7393 · verify · `/leads` `search-filters-bottom__sort-select` open state (measured in-browser)

### Requirement: The admin Publish Date filter SHALL match the select's box and type scale
The admin-only `Publish Date` range field SHALL share the filter row's select geometry rather than
Material's default filled box — 42px tall, 257px wide, a 12px effective label, and its value on the
same baseline — and its calendar overlay SHALL be the compact variant (260px wide, 34px rows, 13px
dates) with content-driven height. The compact panel is opted into per picker via `panelClass` and
styled in the datepicker theme, since the overlay renders outside the component.

#### Scenario: Field matches the neighbouring select
- Given an admin on `/leads` with the filters row rendered
- When the `Publish Date` field renders beside the `Sort by` select
- Then it is 42px tall and 257px wide with the same background, radius and baseline as the select, the floated label reading at 12px (a 16px label under Material's `scale(0.75)`) and the date value at 13px, with the filled-state flex nudge neutralised so nothing sits low

#### Scenario: Compact calendar shows a full six-week month
- Given the `Publish Date` picker is opened
- When a 6-week month renders
- Then the panel is 260px wide with 34px rows and 13px dates, the height follows the content, and the last week is not clipped

#### Scenario: The other istl-data-range consumer gets the same compact panel
- Given the admin subscription-cancellations page's date-range picker
- When it opens
- Then it shows the same compact calendar, with no layout regression on that page

_Provenance:_ ISTL-7393 · verify · `/leads` admin `Publish Date` field + picker overlay, and the admin subscription-cancellations range picker (measured in-browser)

### Requirement: A non-Sort-by single-select SHALL mark its selected option
Custom single-select dropdowns OTHER than the desktop Sort-by instances (`app-stl-select` family,
other `istl-select` single-selects, and the Sort-by istl-select's own MOBILE sheet) SHALL keep
rendering their selected option in the list with the active marking (`.stl-select-option.active` /
`isChecked` accent). Only the two desktop Sort-by controls omit their selected option. (Preserved
truth re-seeded from the superseded ISTL-7120 requirement, scoped to the instances it still applies
to.)

#### Scenario: Other single-selects keep marking
- Given a non-Sort-by single-select in the filters row with a value selected
- When its dropdown opens
- Then the selected option is present in the list and visually marked active, as today

_Provenance:_ ISTL-7393 · verify · `/my-leads` `Status` single-select (`.stl-select-option.active`) + `/leads` mobile sort sheet

### Requirement: The initial leads request SHALL carry the URL's deep-linked filters
On mount, the search-filters panel SHALL seed its emitted result from the route's query params merged
over the default filters, and emit it exactly once — so the first leads request carries every
deep-linked filter (provider, state, status, search) without a second kick or a duplicate request.

#### Scenario: Provider deep link emits one filtered result
- Given the route snapshot has query params `{ provider: 'p1' }`
- When the search-filters component completes its first change detection
- Then `filtersChanged` has emitted exactly once and the payload contains `provider: 'p1'` merged
  over the defaults (`published`/`visible` present)

#### Scenario: No query params emits defaults exactly once
- Given the route snapshot has no query params
- When the component completes its first change detection
- Then `filtersChanged` has emitted exactly once with the defaults-only payload and no `provider`
  key value

#### Scenario: Provider page link filters the LeadFeed
- Given an admin on the QA Provider's admin page
- When they click the "Published leads" count
- Then the app lands on `/leads?provider=<id>`, the first leads request payload contains that
  provider id, and the feed renders only that provider's leads

#### Scenario: State deep link is restored
- Given a logged-in user opens `/leads?state=AL` directly
- When the feed loads
- Then the initial leads request carries the state filter and the `Alabama` chip renders

#### Scenario: Plain feed load fires a single request
- Given a user opens `/leads` with no query params
- When the feed loads
- Then exactly one leads request fires and its payload is byte-equivalent to the pre-fix
  defaults-only payload

_Provenance:_ ISTL-7397 · verify · `/leads?provider=…` / `/leads?state=AL` network capture + provider admin-page click-through

### Requirement: An AI-to-classic mode switch SHALL NOT refire the leads search
Remounting the classic filters form (AI mode toggled on and back off) SHALL sync the form from the
store without emitting, triggering no additional leads request. _(Documents the deployed
phantom-search protection the deep-link fix must preserve.)_

#### Scenario: Mode round-trip issues no extra request
- Given the feed has loaded in classic mode
- When the user switches to AI mode and back to classic
- Then no additional leads request is issued by the remounted filters form

#### Scenario: Unknown/tracking query params do not break the feed
- Given a visitor lands on a `<app-search-filters>` host with tracking params (e.g.
  `/?utm_source=x&fbclid=y`, or `/leads?foo=bar` logged in)
- When the feed loads
- Then the initial leads request succeeds and returns leads (the BE tolerates unknown keys that now
  ride the first request — restored pre-18.1.0 behavior)

_Provenance:_ ISTL-7397 · verify · `/leads` AI-toggle round-trip + tracking-params load, network request-count capture

### Requirement: Saved filters block visibility
The saved-filters block SHALL not be instantiated at all when the user has no saved filters or no list has
been fetched — the `<app-saved-filters>` host element itself is absent from the DOM (so it contributes no
flex-gap band), not merely its inner markup — and the saved-filters list SHALL be fetched by the
always-mounted search-filters root, so gating the component on the data cannot prevent the data from
loading. The Manage-saved-filters dialog SHALL remain reachable even for an account with zero saved
filters — the dialog host is not collateral of the block's own visibility gate. The component's OWN init
fetch is retained (accepted duplicate, dev parity); the root fetch is additive, and it is what makes the
gated component loadable at all.

#### Scenario: Zero saved filters
- Given the saved-filters store holds a fetched, empty list (`[]`)
- When the search-filters panel renders
- Then no `<app-saved-filters>` element exists in the DOM at all — no host, no title, no chips, no
  "Manage" button, and no phantom 16px gap band above the classic filter row

#### Scenario: Manage dialog stays reachable with zero saved filters
- Given a logged-in account with zero saved filters, with a filter applied and the Save-filter panel open
- When the user activates "Manage Saved Filters"
- Then the Manage dialog opens (it is not a dead click), and closing it leaves no stranded open-state that
  would re-open it unprompted after the first filter is saved

#### Scenario: List not yet fetched
- Given the saved-filters store holds `null` (fetch in flight)
- When the panel renders
- Then the block is absent and no skeleton placeholders render

#### Scenario: Fetch is owned by the module root
- Given a logged-in user who has saved filters, with `<app-saved-filters>` not yet mounted
- When the search-filters root component initializes
- Then `getUserFilters()` is triggered by the root, the list loads, and the block then mounts and renders
  the chips + "Manage" button

#### Scenario: At least one saved filter
- Given the store holds one saved filter
- When the panel renders
- Then the block renders with the "All leads" chip, that filter's chip and the "Manage" button

#### Scenario: Block stays during a refetch
- Given the block is visible with one saved filter and the Manage dialog closes (triggering a refetch that
  retains the current list)
- When the refetch is in flight
- Then the block does not hide or flash mid-load

_Provenance:_ ISTL-7455 · verify · running app `/leads` saved-filters block — zero-saved-filters account (host absence + gap band measured), Manage-dialog round-trip, and an account WITH saved filters for the root fetch

### Requirement: Classic search tooltip copy
The Classic-mode "How Search works?" tooltip SHALL describe the full searchable category set:
`Search by one category at a time: city, county, state, ZIP, property type, seller motivation, occupancy, tag or DealPredictor rating.`
followed by `Need multiple filters? Use AI mode` — rendered from a single source (the in-house `app-hint-popover` opened by the `?` suffix button of `istl-search`, fed by the consumer's `hintHtml`), with no duplicate tooltip markup carrying stale copy.

_Was: the same copy rendered through the driver.js highlight popover._

#### Scenario: Info button opens the popover with the copy
- Given the LeadFeed search field in Classic mode on desktop (advanced `istl-search`)
- When the user clicks the info (`?`) suffix button
- Then a dialog opens containing the exact category sentence and «Need multiple filters? Use AI mode», the old «county, city, property type, or seller motivation» wording appears nowhere

#### Scenario: The `?` button toggles the host's own popover
- Given `IstlSearchComponent` rendered with `hintHtml = '<b>Search by city</b>'`
- When the `?` button is clicked
- Then a dialog containing «Search by city» opens; a second click closes it

_Provenance:_ ISTL-7700 · `istl-search.component.spec.ts` · unit · `ISTL-7700.spec.ts` · e2e

### Requirement: Lead price sort labels
The "Sort by" price options SHALL be labeled `Lead price: Low to high` and `Lead price: High to low` on
every surface that offers them, while their request contract (`sort_field: 'price'`,
`sort_direction: 'asc'|'desc'`) SHALL remain unchanged; all other options (Newest first, Oldest first,
DealPredictor: …) keep their labels.

#### Scenario: /leads sort options (SORT constant)
- Given the LeadFeed sort options
- When the Sort by dropdown renders on `/leads`
- Then the two price options read `Lead price: Low to high` / `Lead price: High to low`, still paired with
  `sort_field: 'price'` and directions `asc`/`desc`, and the other four labels are unchanged

#### Scenario: leads-page sorting component options
- Given `lead-components-sorting` in non-MyCRM mode with a logged-in user
- When its option list builds
- Then it contains `Lead price: Low to high` (`price`/`asc`) and `Lead price: High to low`
  (`price`/`desc`), and picking one emits a sort change whose `sort_field` is still `price`

#### Scenario: MyCRM mode still has no price options
- Given `lead-components-sorting` in MyCRM mode
- When its option list builds
- Then no `Lead price` option is present (unchanged behavior)

_Provenance:_ ISTL-7401 · verify · `/leads` Sort by dropdown (6 options) + `sortField=price&sortValue=asc|desc` network capture

### Requirement: AI search input placeholder
In AI Search mode the search textarea SHALL show the dedicated placeholder
`Describe the leads you want, e.g. vacant 3+ bed in Houston` (replacing the sliding "Search by: …" hint
carousel), while Classic mode keeps its existing animated search hint untouched — an `aria-hidden`
block cycling `county / city / motivation / property type`, not a native `placeholder` attribute.

#### Scenario: AI mode shows the dedicated placeholder
- Given AI Search mode with an empty search field
- When the AI search input renders
- Then the textarea's placeholder is exactly `Describe the leads you want, e.g. vacant 3+ bed in Houston`
  and no "Search by:" hint overlay is present

#### Scenario: Placeholder yields to typed input
- Given the AI textarea holds a persisted or typed query
- When the input renders
- Then the query text is shown and the placeholder is not visible (native placeholder semantics)

#### Scenario: Classic mode hint unchanged
- Given Classic mode with an empty search field
- When the classic search renders
- Then the `aria-hidden` sliding hint still cycles `county / city / motivation / property type`, exactly as
  today, and the classic input carries no native `placeholder` attribute

_Provenance:_ ISTL-7401 · verify · `/leads` AI Search mode textarea placeholder (live DOM) + Classic-mode round-trip

### Requirement: A truncated Sort by name SHALL reveal its full text in a tooltip
The `/leads` Sort by select SHALL show the project tooltip carrying the full option name on hover over a
sort name whose text is cut by ellipsis — on both the closed trigger's selected value and the open list's
option rows — and SHALL show no tooltip when the name fully fits. Truncation is measured on the rendered
element (`scrollWidth > clientWidth`, with a 1px rounding tolerance) and re-measured on resize, on content
change (re-selecting swaps the trigger's text without resizing its box) and once the webfont finishes
loading. Detection additionally requires a hover-capable fine pointer (`(hover: hover) and (pointer: fine)`):
on a touch device the tooltip is never armed, because the tooltip directive cancels the tap it receives,
which above the mobile-sheet breakpoint would leave the field unable to open. The behavior is opt-in per
`istl-select` instance (`[overflowTooltip]`) and enabled only on the Sort by instance; the mobile bottom
sheet and every other `istl-select` consumer are unchanged.

#### Scenario: Truncation detection tracks the rendered text
- Given an element whose content overflows its box (`scrollWidth > clientWidth`)
- When the overflow directive evaluates it — on render, on resize, after its content changes, and once the
  webfont swaps in
- Then it reports the element as truncated, and reports it as fitting again once the content fits

#### Scenario: Truncated trigger value shows the full name on hover
- Given `Sort by` = `DealPredictor: High to low (A>D)` on `/leads` desktop, ellipsized in the closed trigger
- When the user hovers the trigger value
- Then the project tooltip appears with the complete name `DealPredictor: High to low (A>D)` and hides on
  pointer leave

#### Scenario: A fully visible name shows no tooltip
- Given `Sort by` = `Newest first`, which fits the trigger without ellipsis
- When the user hovers the trigger value
- Then no tooltip appears

#### Scenario: Truncated option row shows the full name on hover
- Given the Sort by dropdown is open on `/leads` desktop and an option's label is ellipsized in its row
- When the user hovers that row's text
- Then the tooltip shows that option's complete name, while rows whose labels fit show none

#### Scenario: A touch-capable pointer arms no tooltip
- Given a touch device above the mobile-sheet breakpoint (touchscreen laptop, tablet) on `/leads`
- When the user taps the Sort by trigger or a truncated option row
- Then no tooltip is armed and the tap behaves normally — the field opens and the longest option is
  selectable

#### Scenario: Other istl-select consumers are unchanged
- Given any other `istl-select` in the app (multi-select filters, other single-selects) with values long
  enough to truncate
- When the user hovers their trigger or option rows
- Then no tooltip appears — the opt-in flag defaults off and is set only on the Sort by instance

#### Scenario: The mobile sort sheet keeps selecting on tap
- Given `/leads` at mobile width where Sort by opens as the bottom sheet
- When the user taps an option row (including on its text)
- Then the option is selected and the sheet behaves exactly as today — no tooltip toggles and no tap is
  swallowed

_Provenance:_ ISTL-7393 · verify · `/leads` `search-filters-sort-select` — closed trigger + open option rows on hover, vs QA screenshot 32306

### Requirement: More Filters modal layout
The More-Filters modal SHALL render as "More Filters" with a sticky header (title + close pill) and sticky three-button footer, an internally scrolling two-column body on desktop (≥1200px, **1350px** wide) and tablet (768–1199px, 700px), and a full-width single-column sheet on mobile (<768px), matching the Figma frames while the page behind it does not scroll.

#### Scenario: Desktop layout matches Figma
- Given the LeadFeed at 1440px · When "More Filters" opens the modal · Then layout, spacing, section order, icons, colors and typography match the desktop Figma frame, the body scrolls internally, header/footer stay pinned, and the page behind does not scroll

#### Scenario: Tablet and mobile restack
- Given the modal at 768px and 375px · When it renders · Then tablet keeps the two-column grid at 700px width; mobile stacks left column then right, and the footer restacks to two rows (Save + Reset, then full-width Show results)

#### Scenario: Trigger button reads "More Filters"
- Given the top filter panel on desktop and on mobile · When it renders · Then the modal-opening button reads **"More Filters"** (not "All filters"), matching the modal's own `<h2>` title, and its accessible name says "More filters" too

▲ **Copy unified on the user's call, 2026-08-13** — this closes the digest's uncertainty #5 in the
OPPOSITE direction to the recorded default ("implement as written", i.e. keep the button "All filters"
while the title says "More Filters"). The asymmetry was not intentional. Renamed: the button label in both
the desktop and mobile rows of `filters.component.html`, `aria-label="All filters"` in
`search-filters.component.html`, and `aria-label="Show all filters"` in `selected-filters.component.html`.
The footer's **"Reset all filters"** is a different string and is deliberately untouched.

#### Scenario: Grade chips fit one row
- Given the modal at 1440px · When the DealPredictor Score section renders · Then all nine grade chips sit on ONE row with no orphaned trailing chip, and no section that previously fit one row begins wrapping

▲ **Width overrides the mockup on purpose (user decision, 2026-08-12; re-derived 2026-08-13).** The Figma
desktop frame is 1300px, at which DealPredictor Score's ninth chip (`C-`) orphans onto a second row. The
requirement above says **1350px**, derived by measurement rather than taste: the nine chips total 566.66px
plus 8 × 8px gaps = 630.66px of required row content, and a column is `(width − 2×20 body padding − column
gap) / 2`. At the original 20px gap that put the threshold at 1327px (1326 wraps, 1327 does not) → 1330px.
Adding the column divider on 2026-08-13 widened the gap to 40px, which cost each column 10px and re-orphaned
`C-`; the threshold moved to ≥1342px, rounded up to **1350px**. `max-width` is `96vw` on desktop so the
dialog keeps breathing room, and is re-declared `100vw` inside the mobile block so the full-width sheet
stays exactly viewport-wide. A reviewer comparing against the 1300px frame should read this as declared,
not as drift — and anyone changing the body gap must re-derive the width with it.

#### Scenario: Deliberate Figma deviations render
- Given the open modal · When the body renders · Then Status is the FIRST section of the left column as a chip group, **no State and no County section is present**, and no Premium/Coupon Club block exists

▲ **State/County REMOVED from the modal (user decision, 2026-08-13) — this REVERSES the 2026-08-12
decision recorded here previously.** On 2026-08-12 State/County/Status were moved to the top of the left
column as dropdowns (matching Figma `59017:93365` / `59017:93384`); on 2026-08-13 the user ruled that State
and County have no business in the modal at all, since both are already editable in the top filter panel
directly above the lead list. **Status stays** (chip group, unchanged). What this costs and does not cost:
the `state` / `county_slugs` **form controls are deliberately kept** in `FiltersMoreComponent`'s group, so
the request payload is byte-identical and saved filters carrying a state/county still round-trip (AC9
intact); only the two `<section>` blocks and their now-dead option sources (`states`, `counties`,
`allCounties`, `countiesData`, the `CitiesService` injection) were removed. The County-above-State ordering
inversion flagged on 2026-08-12 is moot as a result.

_Provenance:_ ISTL-7405 · verify · running app `/leads` More Filters @ Figma 59017-93942/98650/93358/94526

### Requirement: Enum filter sections render as multi-select checkbox-chip groups
Every enum-backed filter section SHALL render as an inline group of checkbox chips (real checkbox inputs with labels), multi-select within a section, with options sourced from the enums cache — `lead_params` for the param sections and the deduplicated `lead_sources` labels for Source — never hardcoded. **No exceptions: after the 2026-08-13 removal of State and County, the modal contains no dropdown at all.**

_Was: options sourced from the `lead_params` enums / existing constants — Source came from the hardcoded `LeadSources.sources` in `shared/classes/sources.ts`._

#### Scenario: Chip toggles selection
- Given the "Selling urgency" section with no selection · When the user clicks the "ASAP" chip and then the "1 month" chip · Then both chips show the selected style and the form control holds both option values

#### Scenario: Chips are real keyboard-operable checkboxes
- Given a rendered chip group · When the user tabs to a chip and presses Space · Then the underlying checkbox toggles, the visible state updates, and the input has an associated label

#### Scenario: Options come from the enums cache
- Given an enums cache whose `sell_fast` enum carries an extra value · When the modal renders · Then the extra value appears as a chip (no hardcoded option list)

#### Scenario: Hidden filter values stay hidden
- Given the `repairs` enum containing the admin-only 'No renovation needed: move-in ready' value · When the Repair scope group renders · Then that raw value is not rendered as a chip (HIDDEN_LEAD_FILTER_VALUES preserved)

#### Scenario: Source chips come from lead_sources
- Given the enums cache's `lead_sources` · When the Source section renders · Then its chips are the distinct labels of that enum (see `Source filter options follow the backend lead_sources enum`)

_Provenance:_ ISTL-7405 · verify · running app `/leads` More Filters, chip groups · ISTL-7684 · `UI-LEADFEED-FILTER-01` · e2e

### Requirement: Range sections with two-way inputs and slider
The range sections (Square footage, Lot size, Years of ownership, Year built) SHALL each render min/max number inputs and a dual-handle slider that stay in sync in both directions, with bound labels per design; inputs SHALL accept only numbers, clamp out-of-range values to the section bounds, and swap min/max on blur when min exceeds max. A bucket scale MAY be open at its start as well as at its end: an open-start bucket is captioned `<floor` and included by any typed value at or below the floor, exactly as the open-end bucket is captioned `ceiling+` and included by any typed value at or above the ceiling; a side parked on an open edge shows an empty field. A typed Max that snaps onto the scale's ceiling — any value inside the last finite bucket (`40` on `0…50+`, `15` on `0…20+`, `4500` on `0…5000+`) — SHALL mean «no upper limit»: the open-end bucket is included, the Max field is empty and the max handle sits on the open edge, exactly as a typed Max on the ceiling itself; a typed Min inside the bucket above the floor SHALL still narrow the filter from that bucket. A field the user EMPTIES and blurs SHALL stay empty (its placeholder visible) and park that side on its bound — closed floor and open edge alike — while a typed value that clamps onto a closed bound SHALL keep showing that bound; emptying one side SHALL NOT re-derive the other side from the number its field displays (a handle-excluded open bucket stays excluded). A field that shows its bound (a closed-edge handle, a clamped typed value) SHALL be cleared on focus so the next keystrokes start from an empty field, the handle staying where it is; a focus without typing leaves the field empty. `Reset all filters` SHALL blank every range field, including a side that showed its clamped bound a moment before — the blur the Reset click itself causes on a field the user did not edit is not an edit.

_Was: five sections including Lead price (gone from LeadFeed since ISTL-7577); on a section with a closed floor (Years of ownership, Lot size, Square footage) a field the user emptied showed the bound (`0`) after blur, so the next keystrokes appended to it (`02`, `025`); only an open edge (Year built) blanked; a shown bound stayed in the field on focus and the native input appended to it; a blur with nothing edited counted as an edit, so a Reset clicked right after a clamped bound left `0` in the field; a typed Max inside the last finite bucket snapped to the ceiling and ended the filter at that bucket (`30-50` without `50+`, `10-20` without `20+`), the field showing the ceiling._

#### Scenario: Поле веде ручку і навпаки
- Given the Square footage section · When the user types 1000 into Min · Then the lower slider handle moves to 1000; when the user drags the upper handle to 3000, the Max input reads 3000

#### Scenario: Обмін на blur
- Given Min 4000 and Max 1000 typed · When the Max input blurs · Then the values swap to Min 1000 / Max 4000

#### Scenario: Обрізання до меж
- Given Years of ownership (bounds 0…50+) · When the user types 99 into Max and blurs · Then the value clamps to the upper bound

#### Scenario: Порожній діапазон не фільтрує
- Given a range section with both inputs cleared · When the form emits · Then no range param is present in the store filters and no selected-filter chip renders for it

#### Scenario: Year built обрізається до своїх стопів
- Given Year built (scale `<1900…2010+`) · When the user types 1850 into Min and 2030 into Max and blurs · Then both fields are empty, the handles sit on the outer stops (`aria-valuenow` 0 and 8) and the control emits `null` (every bucket covered means nothing narrowed)

#### Scenario: Очищене поле лишається порожнім на закритому краї
- Given Years of ownership з Min `10` набраним і blur (поле `10`, ліва ручка на boundary 3) · When користувач стирає текст Min і знімає фокус · Then поле Min порожнє з плейсхолдером `Min years`, ліва ручка на boundary 0 (`aria-valuenow` 0), Max порожній, контрол емітить `null`; коли далі натискає `2`, потім `5` — поле показує `2`, потім `25`, а після blur `20`, емісія `20-29;30-50;50+`, чіп `Years of ownership: 20 - 50+`

#### Scenario: Порожнє після очищення в кожній секції
- Given Lot size (відра `0-0.25 … 20+`) з Min `1` набраним і blur, та Square footage (відра `0 - 500 … 5000+`) з Min `1000` набраним і blur · When у кожній користувач стирає Min і знімає фокус · Then поле Min порожнє (не `0`), ручка на нижній межі, кожна секція емітить `null`

#### Scenario: Очищення Min не повертає відро, виключене ручкою
- Given Years of ownership з ручкою Max на boundary 7 (поле Max `50`, `50+` виключене) і Min `10` набраним і blur (емісія `10-14;15-19;20-29;30-50`) · When користувач стирає Min і знімає фокус · Then емісія `0-1;2-5;6-9;10-14;15-19;20-29;30-50` без `50+`, поле Max далі `50`, поле Min порожнє; те саме для Year built: ручка Max на 7, Min `1950` + blur, очищення Min → емісія від `1800-1900` до `2000-2010` без `2010-2025`

#### Scenario: Набране нижче підлоги показує підлогу
- Given Years of ownership без вибору · When користувач набирає Min `-5` і знімає фокус · Then поле Min показує `0` (обрізання показане, не стерте), ліва ручка на boundary 0, контрол емітить `null`; після цього стирання тексту і blur лишає поле порожнім

#### Scenario: Reset одразу після обрізаної межі
- Given інший фільтр модалки вибрано (Reset all filters увімкнений), Years of ownership Min `-5` набрано і Tab (поле `0`, фокус у Max) · When користувач клацає Reset all filters (клік blur-ить Max, який ніхто не редагував; `writeValue(null)` приходить у тому ж тіку) · Then поле Min порожнє з плейсхолдером `Min years`, обидві ручки на краях, чіпів Years of ownership немає

#### Scenario: Reset all стирає поле діапазону
- Given `/leads` → All filters, Years of ownership Min `10` набрано і Tab (Reset all filters увімкнений) · When користувач натискає Reset all filters · Then поле Min порожнє з плейсхолдером `Min years`, ліва ручка на 0, чіпів Years of ownership немає

#### Scenario: Клік у поле очищує показану межу
- Given Years of ownership, ручку Min перетягнуто на boundary 1 і назад на 0 (поле показує `0`, draft порожній, Reset all filters задізейблений) · When користувач клацає в поле Min і натискає `2`, потім `5`, потім Tab · Then після фокуса поле порожнє (`''`), далі `2`, `25`, після blur `20`, емісія `20-29;30-50;50+`; те саме після Min `-5` + Tab + клік у поле; клік у поле з показаним `0` і blur без набору лишає поле порожнім, ручку на boundary 0 і нічого не емітить; поле зі справжнім значенням (Year built Min `2024` → `2010`) на фокус не стирається

#### Scenario: Max усередині останнього скінченного відра означає «без обмеження»
- Given Years of ownership без вибору · When користувач набирає Max `40` і знімає фокус · Then поле Max порожнє, права ручка на boundary 8 (`aria-valuenow` 8, `aria-valuetext` `50+`), контрол емітить `null` (фільтра немає, ключа в URL немає); When набирає Min `10` і Max `40` · Then емісія `10-14;15-19;20-29;30-50;50+`, чіп `Years of ownership: 10 - 50+`, поле Min `10`, поле Max порожнє; When у Lot size набирає Min `1` і Max `15` · Then емісія `1-2;2-5;5-10;10-20;20+`, чіп `Lot size: 1 - 20+`; а Max, набраний ПОНАД стелю (`99`), і далі означає те саме «без обмеження»

_Provenance:_ ISTL-7405 · verify · running app `/leads` More Filters, range sections · ISTL-7787 · `filters-range.component.spec.ts` · unit · ISTL-7787 · `filters-more.component.spec.ts` · unit · ISTL-7787 · `filters-range.utils.spec.ts` · unit · ISTL-7787 · `UI-LEADFEED-FILTER-07` · e2e · ISTL-7787 · `UI-LEADFEED-FILTER-08` · e2e · ISTL-7787 · `UI-LEADFEED-FILTER-09` · e2e

### Requirement: Range selections serialize to the unchanged request contract
A range selection SHALL produce the exact request params the current modal produces: Lead price as numeric `price_min`/`price_max`, and Square footage / Lot size / Years of ownership / Year built as the covered set of enum bucket values on `lead_details[square]` / `lot_size_range` / `lead_details[owned_years]` / `lead_details[year]`, semicolon-joined — with handles and inputs snapping to bucket edges so every expressible selection has an exact payload.

_Was: three bucket keys; `lead_details[year]` did not exist._

#### Scenario: Square footage bucket mapping
- Given Square footage Min 0 / Max 1000 · When the filter is applied · Then the request carries `lead_details[square]` = `'0 - 500;500 - 1000'` and no numeric square params

#### Scenario: Lead price stays numeric
- Given Lead price Min 150 / Max 835 · When the filter is applied · Then the request carries `price_min=150` and `price_max=835`, exactly as today

#### Scenario: Same selection, same payload
- Given a selection expressible in the old modal (e.g. two seller motivations + a state + owned-years buckets) · When the leads request fires · Then its query params are identical to the pre-redesign request for that selection

#### Scenario: Year built bucket mapping
- Given Year built Min 1950 / Max 1980 · When the filter is applied · Then the request carries `lead_details[year]` = `'1950-1970;1970-1980'` — backend enum strings, never the `<1900` / `2010+` display spans

_Provenance:_ ISTL-7405 · verify · running app `/leads` network capture · ISTL-7787 · `search-filters.utils.spec.ts` · unit

### Requirement: Modal selections and selected-filter chips stay in two-way sync
Selections made in the modal SHALL appear as selected-filter chips above the lead list, and removing a chip there SHALL deselect the corresponding option in the modal — including Status, which is simultaneously editable from the top panel and shares one store as the single source of truth.

#### Scenario: Chip removal unchecks the modal
- Given "Owner occupied" selected in the modal · When the user removes its chip above the lead list · Then reopening the modal shows the "Owner occupied" chip unselected

#### Scenario: Top panel and modal share Status
- Given a Status picked in the top panel's Status select · When the modal opens · Then that Status chip is selected in the modal; deselecting it in the modal clears it from the top panel select

#### Scenario: State/County survive a modal round-trip after removal
- Given "Alabama" picked in the top panel's State select · When the user opens the modal, toggles a chip and clicks Show results · Then `state=AL` is still present in the request — the modal keeps the control it no longer renders

_Provenance:_ ISTL-7405 · verify · running app `/leads` chips row + modal

### Requirement: Show results button with live count
The primary footer button SHALL read "Show {N} results" where N is the live, thousands-separated count of leads matching the current selection, updating (debounced) as filters change; clicking it SHALL apply the filters and close the modal. N SHALL be rendered only once a count probe has ANSWERED for the current draft — while no probe has answered, the button SHALL carry no number at all rather than fall back to the applied, unfiltered total. A count that answered for a SUPERSEDED draft is no answer at all: the moment the draft changes, the previous number SHALL disappear immediately (the loading spinner takes the glyph slot) and SHALL never render against the new draft — a number may reappear without a new probe only when the draft returns to a query whose answer is already held. The footer's result-driven disabled state SHALL follow the same rule: a superseded count never drives the zero-result disable of "Show results". Whenever a number IS rendered on the button, the button SHALL be enabled — a visible count that refuses the click reads as broken — so a draft that merely matches what is already applied no longer disables it; only a draft with nothing to act on (no count and no change) or a draft whose own count is 0 SHALL disable it — and pressing it on an unchanged draft SHALL close the modal WITHOUT re-promoting the query, so the list keeps its page. While a count is being fetched for the current draft the button SHALL be DISABLED — it becomes pressable only once that draft's own answer has landed, so a click can never be aimed at a figure that is still settling. A probe that resolves without a number (a failed request) ends the loading state like any other answer and SHALL NOT leave the footer permanently unusable. Separately, the display rule SHALL reach the analytics payload only as ABSENCE, never as a stand-in number: `filter_apply_click` SHALL carry `leads_found` only when the CURRENT draft's own probe has answered with a number (that number, a real 0 included) and SHALL omit the property entirely otherwise — never a hardcoded 0 and never a count that answered a different draft. While the modal is CLOSED the footer SHALL carry no loading state at all — no spinner, no `aria-busy`.

_Was: the count reported to the dataLayer was "the last real count observed" for ANY draft (`lastKnownCount`), with a hardcoded 0 when no count had ever been observed; and the chip choice was queued and flushed on close as a `filter_applied` carrying that best-effort count._

#### Scenario: Count formats and updates
- Given a selection matching 112452 leads · When the count arrives · Then the button reads "Show 112,452 results"; toggling another chip refetches (debounced) and the label updates

#### Scenario: No number before the first probe answers
- Given a freshly loaded page where no count probe has answered yet · When the user opens More Filters and makes a selection · Then the button reads "Show results" with no number — the unfiltered total is never shown as if it were the selection's result — and the leading glyph is the loading spinner

#### Scenario: The real count replaces the countless label
- Given the countless "Show results" label with a probe in flight · When the probe answers with 53120 · Then the label becomes "Show 53,120 results"

#### Scenario: A failed probe leaves the label countless
- Given a draft whose count probe resolves to no answer · When the footer renders · Then the button still reads "Show results" with no number — a missing number is preferred over the applied total, which would misreport the selection

#### Scenario: Click applies and closes
- Given an active selection · When the user clicks "Show {N} results" · Then the modal closes and the lead list shows the filtered results (already applied via the live pipeline)

#### Scenario: A draft change hides the previous count immediately
- Given the open modal showing "Show {N} results" for an answered draft · When the user toggles any chip, changing the draft query · Then the label drops to "Show results" with no number and the spinner appears in the same render pass — before the debounced probe even fires — and N never renders against the new draft

#### Scenario: A late answer for a superseded draft never renders
- Given a probe in flight for draft D1 · When the user changes the draft to D2 and D1's answer lands before D2's probe fires · Then the label stays countless with the spinner, and only D2's own answer ever puts a number on the button

#### Scenario: Returning to an answered draft restores its count without a new probe
- Given draft D1 answered with N1 · When the user toggles a chip on and back off within the debounce window, returning the draft to D1's query · Then "Show N1 results" reappears immediately with no spinner and no additional count request fires

#### Scenario: A rendered count is always clickable
- Given the modal reopened on a selection that is already applied, so the draft matches the applied query and the footer reads "Show {N} results" · When the user presses it · Then the button is ENABLED and the click re-applies the same filters and closes the modal — a number on the button is licence to press it; the button stays disabled only when there is no number and no change to promote, or when the draft's own count is 0

#### Scenario: An unchanged draft closes without re-running the query
- Given the list on page 3 with filters applied, and the modal reopened with nothing changed so "Show {N} results" is enabled · When the user presses it · Then the modal closes, the analytics click is still reported, and NO filter promotion happens — the list stays on page 3 and issues no new request

#### Scenario: The reported count is the draft's own answer or absent
- Given the current draft's probe answered 112452 · When "Show results" is pressed · Then `filter_apply_click` carries `leads_found: 112452` · And given a draft whose own probe has NOT answered (a fresh selection, a draft moved on from an answered one, or a modal closed and reopened with no new answer) · When the apply is reported · Then `filter_apply_click` carries no `leads_found` key at all — not 0, and not a count that answered a different draft · And given a draft whose own probe answered 0 · When the apply is reported · Then `leads_found: 0` IS present (a real zero is a result)

#### Scenario: A closed modal carries no loading state
- Given filters applied and the modal closed, with the dialog still mounted but hidden · When more than the debounce window has passed · Then the footer shows no spinner and no `aria-busy`, and nothing is animating inside the hidden dialog

#### Scenario: A superseded zero-count does not keep Show results disabled
- Given a draft whose probe answered 0, with "Show results" disabled as a zero-result draft · When the user changes the draft and the NEW draft's probe answers a non-zero count · Then "Show results" is enabled — the stale zero never bars the new draft; it stays disabled only for the in-flight window and then again only if the new draft's own answer is 0

#### Scenario: The button is not pressable while the count is loading
- Given an open modal whose current draft has no answer yet — a fresh selection, or a draft just changed — with the spinner in the glyph slot · When the user aims at "Show results" · Then it is DISABLED, and it becomes enabled only when that draft's own count lands · And when the probe resolves with no number at all, the loading state still ends and the button becomes pressable rather than trapping the user

_Provenance:_ ISTL-7542 · `filters-more.component.spec.ts` + `search-filters.store.spec.ts` · unit · `search-filters.spec.ts` · e2e · verify running app `/my-leads` More Filters footer (leads marketplace not driven live — legacy lead-search service unavailable; merged PRs #804, #807) · ISTL-7683 · `filters-more.component.spec.ts` + `search-filters-datalayer.service.spec.ts` · unit · `ISTL-7683.spec.ts` · e2e

### Requirement: Empty-state footer
When nothing is selected in the modal, all footer action buttons SHALL be disabled and the primary button SHALL read "Show results" with no count — where "nothing selected" counts only real filters: the technical `sort_field`/`sort_direction`/`search` keys never make the footer read a selection. "Reset all filters" is gated on selection alone, never on the result count. Enabling the footer and revealing the count are SEPARATE events: a first selection enables all three buttons immediately, while the number waits for the count probe.

#### Scenario: Nothing selected
- Given the modal with zero selections
- When the footer renders
- Then Save filters, Reset all filters and Show results are disabled (bg `#f6f8fa`, text `#cdd0d5`) and the primary label carries no number

#### Scenario: First selection enables the footer
- Given the empty state
- When the user selects one chip
- Then all three buttons enable; the primary label stays "Show results" with no number until the count probe answers, and only then does the number appear

#### Scenario: Sort alone is not a selection
- Given a fresh page where the user changed only Sort by
- When the More Filters footer renders
- Then the footer still reads the empty state — all buttons disabled and no selected-filter chips row exists

#### Scenario: Sort keys produce no chips and no count
- Given filters holding only `sort_field`/`sort_direction` strings
- When the chip list and active-filter count build
- Then the chip list is empty and the count is 0

_Provenance:_ ISTL-7542 · verify · running app `/leads` + `/my-leads` More Filters footer (count/enable split; ISTL-7443 established the rest of the empty state)

### Requirement: Reset all filters
The "Reset all filters" footer button SHALL clear every selection in the modal, reset the ranges to their default bounds, and return the footer to the empty state.

_Was: unchanged wording; the scenario counted four ranges._

#### Scenario: Full reset
- Given chips and ranges selected · When the user clicks "Reset all filters" · Then all chips deselect, all five ranges (Year built included) return to their bounds and the footer is disabled again; the reset is a modal draft, so the selected-filter chips above the list stay until Show results applies it (observed in verify round 1, the same for Years of ownership — the living-spec wording «chips above the list clear» was looser than the deployed behavior)

_Provenance:_ ISTL-7405 · verify · running app `/leads` More Filters footer · ISTL-7787 · verify · running app `/leads` More Filters footer

### Requirement: Save filters from the modal footer
The "Save filters" footer button SHALL open the existing save-filters flow; applying a saved filter SHALL pre-select the matching chips and ranges when the modal is reopened.

#### Scenario: Save opens the existing flow
- Given an active selection · When the user clicks "Save filters" · Then the existing save-filters dialog opens (store `openSaveFilters`), and after saving the set appears in the "Saved filters" list

#### Scenario: Saved filter pre-selects chips
- Given a saved filter with motivations and a price range · When the user applies it and opens the modal · Then the matching chips are selected and the price range inputs/slider show the saved values

_Provenance:_ ISTL-7405 · verify · running app `/leads` More Filters footer, save dialog

### Requirement: Modal close behavior preserves the selection
The modal SHALL close on the X button, on overlay click and on Esc, preserving the current selection across open/close within the session.

#### Scenario: Esc closes, selection survives
- Given selections made in the open modal · When the user presses Esc · Then the modal closes, the selections remain applied, and reopening shows them intact

#### Scenario: Overlay click closes
- Given the open modal · When the user clicks the dimmed overlay · Then the modal closes the same way as X

_Provenance:_ ISTL-7405 · verify · running app `/leads` More Filters, Esc/overlay/close

### Requirement: Admin filters section
For admin users the modal SHALL render an "Admin filters" section as a full-width appendix below both
columns, not as a member of either column, styled as the new chip groups, preserving its behavior:
Visible / Show resurrected / Refund Sold Out as single-select groups and Providers as a searchable
select; non-admins SHALL not see the section.

#### Scenario: Admin sees the appendix below both columns
- Given an admin user
- When the modal renders
- Then the Admin filters section renders full width below both columns, its three toggles behave
  single-select, and Providers still searches the provider list

#### Scenario: Non-admin sees nothing
- Given a non-admin user
- When the modal renders
- Then no Admin filters section exists in the DOM

_Provenance:_ ISTL-7443 · verify · running app `/leads` + `/my-leads` More Filters as admin @1440/375

### Requirement: The bottom bar omits its toggles container when every toggle is hidden
`FiltersBottomComponent` SHALL omit the `search-filters-bottom__toggles` container from the DOM entirely
when its resolved toggle map is empty (every key filtered out by `hiddenToggles`), so no empty flex child
survives — on desktop a 24px dead gap in `__main`, on mobile a zero-height full-width `order: 2` row plus
the root row-gap. A host with at least one visible toggle SHALL render exactly as before.

#### Scenario: Empty toggle map omits the container
- Given `hiddenToggles` covering every key in `TOGGLE_OPTION_BY_KEY` (the `/my-leads` case)
- When the bottom bar renders
- Then no `search-filters-bottom__toggles` element exists and the bar shows no ghost row or extra gap

#### Scenario: One remaining toggle keeps the container
- Given `hiddenToggles = ['unholded']` (the `/get-leads` case)
- When the bottom bar renders
- Then the container renders with the single remaining toggle, unchanged

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` @1440/375 (container absent, no ghost gap) + `/get-leads` regression (Certify skipped — no unit spec)

### Requirement: Filter card renders only with content
The filter-card container SHALL render only when at least one of its children would render — the classic
filter row (classic mode), the saved-filters block, or the selected-filters chips row — so an AI-mode
account with no saved filters and no active selection sees no empty white card.

#### Scenario: AI mode with nothing to show skips the card
- Given AI search mode is on, the user has zero saved filters, and no filters or search are active
- When the search-filters panel renders
- Then the filter card container is absent from the DOM (no empty card between the search bar and the
  bottom row)

#### Scenario: classic mode always keeps the card
- Given classic (non-AI) mode
- When the panel renders
- Then the filter card renders with the classic filter row (unconditional in classic mode)

#### Scenario: saved filters bring the card back in AI mode
- Given AI mode and a user with at least one saved filter
- When the panel renders
- Then the card renders containing the saved-filters block

#### Scenario: an active selection brings the card back in AI mode
- Given AI mode, zero saved filters, and an applied filter or search term
- When the panel renders
- Then the card renders containing the selected-filters chips row

_Provenance:_ ISTL-7455 · verify · running app `/leads` AI mode, `.search-filters__container--filter` / `data-testid="filter-card"` presence across the four states (Certify skipped — no unit spec)

### Requirement: Results counter grammar
The bottom-bar results counter SHALL agree in number with the count it reports: plural for N greater than 1 ("199 leads found"), singular for N equal to 1 ("1 lead found"), and "No leads found" in the zero state. The noun is "lead"/"leads" on every host of the module — `/leads` and `/my-leads` alike — so the label is produced by one shared pluralisation helper rather than hardcoded strings in the template.

#### Scenario: Singular on /leads
- Given a `/leads` query resolving exactly one lead
- When the counter renders
- Then it reads "1 lead found"

#### Scenario: Plural unchanged
- Given 316 leads
- When the counter renders
- Then it reads "316 leads found" exactly as today

_Provenance:_ ISTL-7443 · verify · running app `/leads` + `/my-leads` bottom-bar counter (Certify skipped — no unit spec)

### Requirement: The chips-row Save-filter button is config-gated
The "Save filter" button that sits on the selected-filters chips row SHALL render only where the host's
entity config enables saved filters (`saveButton`) — visible on `/leads`, absent on `/my-leads`, matching
the modal footer which already reads the same flag. A host whose config disables saved filters SHALL show
no saved-filter affordance anywhere in the module.

#### Scenario: MyCRM has no Save-filter button on the chips row
- Given an applied filter on `/my-leads` so the chips row renders
- When the chips row is inspected
- Then it shows no "Save filter" button (the orders config sets `saveButton: false`)

#### Scenario: LeadFeed keeps its Save-filter button
- Given an applied filter on `/leads` so the chips row renders
- When the user clicks "Save filter"
- Then the save-filter flow opens exactly as before this ticket

> ⚠ `/dev-spec-sync` replaces a MODIFIED requirement **as a whole block**, by name — it does not union
> scenarios. Every block below is therefore a **superset**: it carries forward verbatim every scenario
> the living spec already had and that is still true, plus this ticket's new/changed ones. Nothing here
> is a silent deletion; anything genuinely dropped would be a REMOVED block instead.

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` + `/leads` selected-filters row (Certify skipped — no unit spec)

### Requirement: The shared county cache SHALL hold either the complete county list or nothing
The `CitiesService` county cache SHALL track completeness: only a full-list fetch marks it complete, a
failed fetch leaves it empty and incomplete, and a partial write is stored but never reads as complete.

#### Scenario: Full fetch marks the cache complete
- Given an empty county cache
- When `getCountiesAndSetCache()` resolves (request issued with `limit=10000`)
- Then the cache holds the sorted, deduplicated docs and `isCountiesCacheComplete()` returns true

#### Scenario: Failed full fetch leaves the cache empty and incomplete
- Given the counties request errors
- When `getCountiesAndSetCache()` completes
- Then the cache is `[]` and `isCountiesCacheComplete()` returns false

#### Scenario: A partial write never reads as complete
- Given `setCountiesCache()` is called with 24 counties and no completeness mark
- When the cache is read
- Then `getCountiesCache()` returns the 24 (readers unaffected) but `isCountiesCacheComplete()` returns false

_Provenance:_ ISTL-7527 · `cities.service.spec.ts` · unit

### Requirement: County option sources SHALL treat an incomplete county cache as cold
Every consumer that warms or reads the shared county cache as its option source SHALL check
completeness, not mere non-emptiness, and SHALL warm it only with the full-list fetch.

#### Scenario: Incomplete cache triggers the full fetch in the filters panel
- Given the cache holds 24 counties without the completeness mark
- When the search-filters top panel initializes its county options
- Then `getCountiesAndSetCache()` is called and the option list is built from its full response

#### Scenario: Complete cache is used without a request
- Given a complete cached county list
- When the panel initializes
- Then no counties request fires and the options come from the cache

#### Scenario: The legacy county lookup warms with the complete list
- Given an incomplete cache
- When the legacy leads-filters `getCounty()` runs
- Then it fetches via `getCountiesAndSetCache()` (never the default-limit `getCounties()`) and derives its county list afterwards

#### Scenario: The legacy search path warms with the complete list
- Given an incomplete cache
- When the legacy leads-filters `onSearch()` runs
- Then the same full fetch warms the cache before `onFilterBy()` proceeds

_Provenance:_ ISTL-7527 · `filters.component.spec.ts` + `leads-filters.component.spec.ts` · unit

### Requirement: A pending selection restore SHALL wait for its option list to finish loading
`istl-select` SHALL keep a restored-from-string selection pending — untruncated and unpropagated —
while its options are still loading and some restored ids are unresolved, re-resolving each time the
option list grows; it SHALL finalize exactly once, when every id resolves or the list settles; an
already-resolved value written into the control SHALL cancel a pending restore; and a user selection
SHALL cancel a pending restore ONLY once every selected id has resolved — while any selected id is
still unresolved the restore SHALL survive the interaction and no truncated value SHALL be propagated.
This SHALL hold on BOTH selection paths — the inline option list and the mobile dialog — and on neither
path SHALL the user's own selection be discarded: an interaction during a pending restore SHALL preserve
both the user's picks and the still-unresolved restored ids.

#### Scenario: Restore waits while options are loading
- Given `writeValue('a;b;c')` with only `a` present in the options and `isOptionsLoading` true
- When the restore effect runs
- Then no value is propagated and the pending selection still holds all three ids

#### Scenario: Restore completes when the grown list resolves every id
- Given the waiting state above
- When the options input grows to include `b` and `c`
- Then exactly one value with all three options is propagated, and a later option-list change propagates nothing more

#### Scenario: A settled list finalizes with the resolvable subset
- Given `writeValue('a;x')` where `x` is not in the options and `isOptionsLoading` false (a static list)
- When the restore effect runs
- Then it finalizes immediately with `a` only — the behavior of every static-options instance is preserved

#### Scenario: A selection made while options are still loading keeps the pending restore alive
- Given a pending restore (`writeValue('a;b;dead')`, only `a` present in the options, `isOptionsLoading` true)
- When the user toggles the one loaded option
- Then no truncated value is propagated — the bound control is NOT wiped to null — and the restore still
  completes when the option list grows to resolve `b`

#### Scenario: The mobile dialog does not open while the option list is still loading
- Given a pending restore (`writeValue('a;b;dead')`) on a mobile viewport, with the option list still
  loading — on the county path `options()` is `[]` for that whole window, so the dialog would open
  showing nothing but still render its Clear all / Select all / View results actions
- When the user taps the select
- Then the dialog is NOT opened while loading — the trigger keeps its loading state — so no dialog
  result can overwrite or discard the still-unresolved restored ids
- And once the option list settles the dialog opens normally and its result IS authoritative: it was
  shown everything, so what it returns replaces the selection outright, Clear all included
- Rationale: the dialog is handed `selectedIds: selectedOptions()` and closes with `selectedIds()`, so a
  `clearAll()` result (`[]`) is indistinguishable from a dialog that had nothing to show. Any
  merge-on-close heuristic therefore either resurrects a deliberate Clear all or truncates the restore.
  Removing the ambiguous window is the only sound fix.

#### Scenario: A resolved array write cancels a pending restore
- Given a partially resolved pending restore (`writeValue('a;b;c')` with only `a` resolvable, `isOptionsLoading` true)
- When `writeValue(['a','b'])` writes an already-resolved array
- Then the pending restore is cleared and a later grown option list propagates nothing

_Provenance:_ ISTL-7527 · `istl-select.component.spec.ts` · unit

### Requirement: The county option list SHALL include restored counties outside the selected states
While a restored `county_slugs` value is still a raw string, the state-narrowed county option list SHALL
union in the counties named by that string, so restoration can resolve saved counties that lie outside
the saved states.

#### Scenario: Raw county string keeps its counties in the narrowed list
- Given store filters holding resolved state options `[AL]` and a raw `county_slugs` string `baldwin-al;maricopa-az`
- When the county options compute
- Then `maricopa-az` is present alongside Alabama's counties

_Provenance:_ ISTL-7527 · `filters.component.spec.ts` · unit

### Requirement: Applying a saved filter SHALL restore its full county selection
Applying a saved filter SHALL restore every county it holds — regardless of selection size, cache
temperature, or whether counties lie outside the saved states — and the leads result count SHALL
reflect the full geographic scope.

#### Scenario: A 500+-county saved filter restores fully
- Given a saved filter with 500+ county slugs on a logged-in account
- When the user applies its pill on `/leads`
- Then the county select and chips reflect the full selection, the leads request payload carries every slug, and the result count matches the full scope

#### Scenario: Cold-cache apply restores fully
- Given a hard reload directly on `/leads` (no county cache)
- When the saved filter is applied while the county list is still loading
- Then once the list loads the full selection is restored and no leads request ever carries a truncated county set

#### Scenario: Cross-state saved filter round-trips
- Given a saved filter holding state `AL` plus a county from another state
- When it is applied after a reload
- Then both the Alabama counties and the out-of-state county restore as selected
- Note: this Given is unconstructible through the UI — `filtersToAPI()` nulls `state` as soon as any
  county is selected — so it is proven against a DB-seeded fixture, not an e2e test.

_Provenance:_ ISTL-7527 · verify · running app `/leads` saved-filter apply (559-county fixture, cold-reload apply, DB-seeded cross-state fixture) — all three judgment-only, no durable e2e

### Requirement: The chips-row Save-filter button SHALL enable on an applied search term
The "Save filter" button on the selected-filters chips row SHALL be enabled whenever at least one structured filter is selected OR a non-empty search term is applied — typed text submitted via Enter / the Search button, a suggestion picked from the dropdown by pointer or keyboard, the Combined row applied by a bare Enter, or a Recent Searches row — all of which promote the term through the same store path (`searchClick` → `setSearch` + `setSearchResult`), and SHALL be disabled when neither is present. A suggestion pick SHALL NOT populate State/County: the suggestions response carries no structured codes (`{type, label, display, count}` only) and the structured application of the display text is performed server-side by the leads search's query dictionary, so the FE applies the picked `display` as the search term verbatim and the leads request carries it under `search` with no derived `state`/`county` params. The `Selected (N):` counter SHALL keep counting structured chips only (so it reads `Selected (0):` with a search-only selection).

#### Scenario: A picked suggestion enables the button
- Given `/leads` with no structured filters and the search dropdown showing `City / Kingman, AZ` for the typed text `kingman`
- When the user picks that suggestion
- Then the `Search: Kingman, AZ` chip renders, no State or County chip appears, `Selected (0):` is shown, and the `Save filter` button is enabled (`disabled` absent)

#### Scenario: A picked suggestion is sent as the search text, not as State/County params
- Given `/leads` with no structured filters and the dropdown showing `City / Kingman, AZ`
- When the user picks that suggestion
- Then the next leads request carries `search=Kingman, AZ` (URL-encoded) and carries no `state` and no `county_slugs` param — the structured resolution happens on the backend, never in the FE

#### Scenario: A Combined row applied by a bare Enter enables the button
- Given `/leads` with no structured filters, the input holding `texas vacant` and the open dropdown showing a `Combined / Texas, Vacant` row first with no row active
- When the user presses Enter
- Then the input reads `Texas, Vacant`, the `Search: Texas, Vacant` chip renders, `Selected (0):` is shown, and the `Save filter` button is enabled

#### Scenario: A Recent Searches row enables the button
- Given `/leads` where a search was run and then removed via the `Search:` chip (chips row unmounted), with that text stored in Recent Searches
- When the user focuses the empty input and picks that recent row
- Then the `Search: …` chip renders again and the `Save filter` button is enabled

#### Scenario: Submitted typed text enables the button
- Given no structured filters and the search input holding `kingman`
- When the user presses Enter (or the Search button)
- Then the search is applied and `Save filter` is enabled

#### Scenario: An applied search alone enables saving (store)
- Given the store with `setFilters({})` and no search
- When `setSearch('Kingman, AZ')` then `setSearchResult()` run
- Then `canSaveFilter()` is `true` while `hasSelectedFilters()` stays `false` and `getSelectedFiltersCount()` is `0`

#### Scenario: A whitespace-only term does not enable saving
- Given the store with no structured filters
- When `setSearch('   ')` then `setSearchResult()` run
- Then `getSearch()` is `null` and `canSaveFilter()` is `false`

#### Scenario: A typed-but-unapplied term does not enable saving
- Given the store with no structured filters
- When `setSearch('king')` runs without `setSearchResult()`
- Then `canSaveFilter()` is `false` — only the APPLIED term (what the chip shows) counts

#### Scenario: Clearing the search re-disables the button
- Given a search-only selection with `canSaveFilter()` `true`
- When `setSearch(null)` then `setSearchResult()` run (the Search chip's remove)
- Then `canSaveFilter()` is `false`

#### Scenario: Structured filters keep enabling the button with or without a search
- Given `setFilters({ state: 'AZ' })`
- When the search is absent, and separately when `setSearch('Kingman, AZ')` + `setSearchResult()` are applied on top
- Then `canSaveFilter()` is `true` in both cases (the pre-fix behavior for structured filters is unchanged)

_Provenance:_ ISTL-7398 · `search-filters.spec.ts` · e2e (A picked suggestion enables the button · A picked suggestion is sent as the search text, not as State/County params · A Combined row applied by a bare Enter enables the button · Submitted typed text enables the button) · verify · running app `/leads` on a `dev` build — A Recent Searches row enables the button (judgment-only) · ISTL-7563 · `search-filters.store.spec.ts` · unit (5 store scenarios)

### Requirement: A saved filter SHALL carry the applied search term in its query
The save-filter payload (`query`) SHALL be the API-shaped structured filters the user is looking at — the DRAFT while More Filters is open (the footer's "Save filters"), the APPLIED set otherwise (the chips-row button; a dismissed, unapplied draft never leaks in) — with any stale `search` key carried by the filters map stripped, plus the applied search under the `search` key — the same key the leads request and the URL already use — added only when the term is non-empty, so a filter saved without a search produces the exact payload it produces today (round 2, review findings 1–2).

#### Scenario: Search-only payload
- Given `setFilters({})`, `setSearch('Kingman, AZ')`, `setSearchResult()`
- When the save payload is read (`getSaveFilterQuery()`)
- Then it equals `{ search: 'Kingman, AZ' }` — non-empty, so the dialog's required `query` control is valid and its inner `Save Filter` button is enabled

#### Scenario: Structured plus search payload
- Given `setFilters({ state: 'AZ' })`, `setSearch('Kingman, AZ')`, `setSearchResult()`
- When the save payload is read
- Then it contains `state: 'AZ'` and `search: 'Kingman, AZ'` — both under the keys the leads request uses

#### Scenario: No search means no search key
- Given `setFilters({ state: 'AZ' })` and no applied search
- When the save payload is read
- Then it has no `search` key at all (not `search: null`) — byte-identical to the pre-fix payload for that selection

#### Scenario: A dismissed draft does not leak into a chips-row save
- Given `setFilters({})`, `setSearch('Kingman, AZ')`, `setSearchResult()`, then More Filters opened (`toggleFilters()`), a draft `status` picked and the modal dismissed without applying (`closeFilters()`)
- When the save payload is read with the modal closed
- Then it equals `{ search: 'Kingman, AZ' }` — the abandoned draft key is absent

#### Scenario: The open modal saves the draft the user is looking at
- Given `setFilters({ state: 'AZ' })`, More Filters open (`toggleFilters()`) and a draft `status` picked but not yet applied
- When the save payload is read while the modal is open
- Then it contains `state: 'AZ'` and the draft `status` (the footer's "Save filters" saves what the user sees)

#### Scenario: A removed search does not ride in the payload
- Given `setFilters({ state: 'AZ', search: 'kingman' })` (a deep link seeds `search` into the filters map), then `setSearch(null)` + `setSearchResult()` (the Search chip removed)
- When the save payload is read
- Then it equals `{ state: 'AZ' }` — no `search` key at all

#### Scenario: A typed-but-unapplied term is not in the payload
- Given `setFilters({ state: 'AZ' })` and `setSearch('king')` WITHOUT `setSearchResult()`
- When the save payload is read
- Then it equals `{ state: 'AZ' }`

#### Scenario: The modal footer's Save filters persists the applied search too
- Given `/leads` with a structured selection applied AND an applied search term, and More Filters open
- When the user clicks the footer's "Save filters" and saves
- Then the created `user_filters` document's `query` holds the structured keys and `search` — the dialog's "all the filters that are currently applied" copy is now literally true

_Provenance:_ ISTL-7563 · `search-filters.store.spec.ts` · unit (7 payload scenarios) · verify · running app `/leads` — chips-row save, All filters footer save, dismissed-draft and stale-search paths read back from `stl-dev` `user_filters` (judgment-only, no durable e2e)

### Requirement: Applying a saved filter SHALL restore its search term
Applying a saved filter whose `query` holds `search` SHALL restore that term as the applied search (no State/County derived from it, no extra chip beyond `Search: …`), and the resulting leads request and URL SHALL carry it under `search`.

#### Scenario: Pill click restores the search (store)
- Given a saved filter `{ _id: 'f1', query: { state: 'GA', search: 'macon' } }` (mirrors the one real `query.search` document on dev)
- When `setSavedFilters(thatFilter)` runs
- Then `getSearch()` is `'macon'`, `getAppliedResult().search` is `'macon'`, the chips contain only `Georgia` (no `search` chip from the filters), `getSelectedSavedFilter()` is `'f1'`, and `matchesAppliedFilters(thatFilter)` is `true`

#### Scenario: Save-then-apply round-trip in the running app
- Given `/leads` where the user picked `City / Kingman, AZ` and saved it as a uniquely named filter
- When the user switches to `All leads` and then clicks the new pill
- Then the URL carries `search=Kingman, AZ` and `filter=<id>`, the `Search: Kingman, AZ` chip renders with `Selected (0):`, the leads request carries `search`, and the stored document's `query.search` reads back as `Kingman, AZ`

_Provenance:_ ISTL-7563 · `search-filters.store.spec.ts` · unit (regression guard on setSavedFilters) · verify · running app `/leads` save→All leads→pill round-trip (judgment-only, no durable e2e)

### Requirement: An applied saved filter SHALL be visible in the selected-filters row and the count badge
Whatever a saved filter actually applies to the query SHALL be reflected in the panel: applying a saved filter whose query holds only `lead_details[*]` keys SHALL produce a non-zero selected-filter count, mount the `Selected (N):` chips row with its `Clear all` and `Save filter` actions, and light the count badge on the pinned compact `Filters` button — the same count from the same source, so the URL, the results and the UI can never disagree. The identical state SHALL result when those params arrive as a deep link or a page reload rather than a pill click.

#### Scenario: A lead_details-only saved filter counts as selected
- Given the leads-configured store and a saved filter `{ _id: 'f1', query: { 'lead_details[goal]': 'Death in the family' } }`
- When `setSavedFilters(thatFilter)` runs
- Then `getSelectedFiltersCount()` is `1`, `hasSelectedFilters()` is `true`, the single chip's label is `Loss in the family` (A/B-resolved) while its value stays the raw `Death in the family`, and `getSelectedSavedFilter()` is `'f1'`

#### Scenario: The same params arriving as a deep link count as selected
- Given the leads-configured store with nothing applied
- When `setFilters({ 'lead_details[goal]': 'Death in the family' })` runs (the reload / deep-link path)
- Then `getSelectedFiltersCount()` is `1` and the chip is identical to the saved-filter one

#### Scenario: A multi-key saved filter counts every value it applies
- Given a saved filter whose query holds `lead_details[sell_fast] = 'ASAP;1 month'` and `lead_details[listed] = "No it's not listed"`
- When it is applied
- Then `getSelectedFiltersCount()` is `3` and each value is its own removable chip, labelled `ASAP`, `1 month` and `Not listed` (the last one A/B-resolved)

#### Scenario: The chips row and its actions appear on a pill click
- Given `/leads` on an account with a saved filter whose query holds only a `lead_details[*]` key
- When the user clicks that pill
- Then the `Selected (N):` block renders below the Saved-filters row with a chip per applied value, each removable via `×`, plus `Clear all` and an enabled `Save filter`, while the URL and the results stay as they already were

#### Scenario: The pinned Filters button shows the count
- Given the same applied saved filter, with the page scrolled so the compact bar is pinned
- When the compact bar renders
- Then its `Filters` button carries the red badge with the same number the `Selected (N):` label shows, and the classic-row `All filters` button carries the identical badge (the plan-gate decision recorded under the MODIFIED count requirement above)

#### Scenario: A large saved filter stays readable
- Given a saved filter holding ~30 values across several `lead_details[*]` keys
- When it is applied
- Then the chips row renders collapsed to one masked row with its `···` expander and `Clear all` reachable, the card does not grow unbounded, and expanding shows every chip with `Hide`

#### Scenario: A lead_details-only selection reads as an active filter to the feed
- Given `/leads` with a `lead_details[*]`-only selection applied that matches no leads
- When the feed renders its empty state
- Then it reads as the filtered empty state ("No leads match your criteria"), not the unfiltered one, and no new-lead buffer button appears while the filter is active

_Provenance:_ ISTL-7535 · `search-filters.store.spec.ts` · unit (3 store scenarios: saved filter, deep link, multi-key count) · verify · running app `/leads` saved-filter, deep-link, empty-state and large-selection paths (judgment-only — the data-free deep-link chip scenario is e2e-ready but no durable test is authored yet)

### Requirement: The All filters count badge SHALL render unclipped while the button keeps its ripple clipped
The count badge on the classic row's `All filters` button SHALL be shown as a complete 18px `#d90000` circle with a 1px white ring and a legible number tucked into the button's top-right corner — identical to the pinned compact bar's badge — on both the desktop and the mobile grid. Making it visible SHALL NOT relax the button's own clipping: the ripple SHALL still be confined inside the button's rounded box. The badge SHALL stay click-through, so a click anywhere on the button, including the corner the badge overlaps, still opens the All filters modal.

#### Scenario: The whole circle is legible on both grids
- Given one filter is selected on `/leads`
- When the `All filters` button is inspected at a desktop width and again at ≤767px
- Then the badge is a full circle with its number readable, matching the pinned compact bar's badge, with no wedge, no cut edge and no collision with the card's edge

#### Scenario: The ripple stays inside the button
- Given the classic filters row
- When the user clicks the `All filters` button
- Then the ripple animates entirely within the button's rounded box and nothing washes over the neighbouring field or the badge

#### Scenario: The badge does not swallow the click
- Given one filter is selected
- When the user clicks the button at the point the badge overlaps
- Then the All filters modal opens exactly as it does from any other point on the button

_Provenance:_ ISTL-7535 · verify · running app `/leads` classic filters row (judgment-only — no durable test is authored: the desktop state was confirmed from a screenshot of the running app, ≤767px and the ripple were not exercised, and the click-through scenario is e2e-ready but unwritten)

### Requirement: Results-bar toggles SHALL never surface as selected-filter chips
A results-bar toggle key (`unholded`, `unbought` — every key of `TOGGLE_OPTION_BY_KEY`) SHALL produce no selected-filter chip and SHALL not count toward the selected-filter count, regardless of the shape it arrives in — the classic option array the toggle control writes, or the raw string a URL reload, a saved filter or an AI-preserved toggle carries — so the chips row, `Selected (N):` and both count badges read identically before and after a page reload. The toggle's state SHALL still be restored from that raw value (the switch renders ON) and the value SHALL still reach the leads request unchanged. A toggle value that is neither the option array nor an "on" value SHALL be dropped at hydration instead of being hidden, and a BOOLEAN `true` SHALL be normalised to the string `'true'`, so a toggle can never filter the feed invisibly with no switch and no chip to clear it — in ANY shape it arrives in (raw string, boolean, option array).

#### Scenario: Reload restores the toggle without a chip
- Given filters holding the raw strings `state = 'AL'` and `unholded = 'true'` (the reload / deep-link shape)
- When the chips build
- Then exactly one chip renders, reading `Alabama`, and no chip carries the text `True` or the identity `unholded:true`

#### Scenario: A toggle-only deep link builds no chips
- Given filters holding only `unholded = 'true'`
- When the chips build
- Then the chip list is empty

#### Scenario: The sibling toggle key is excluded the same way
- Given filters holding only `unbought = 'true'`
- When the chips build
- Then the chip list is empty — the exclusion is derived from `TOGGLE_OPTION_BY_KEY`, not a hard-coded `unholded`

#### Scenario: Selected count excludes the toggle after reload
- Given the leads-configured store with nothing applied
- When `setFilters({ state: 'GA', unholded: 'true' })` runs (the reload path)
- Then `getSelectedFiltersCount()` is `1`, the single chip reads `Georgia`, and `hasSelectedFilters()` is `true`

#### Scenario: Pre-reload and post-reload shapes yield the same chips
- Given one store where the toggle was switched on in-session — `setFilters({ state: 'GA', unholded: [{ _id: 'unholded', label: 'Hide “on hold” and “sold out”', value: 'true' }] })` — and another store hydrated from the URL — `setFilters({ state: 'GA', unholded: 'true' })`
- When both chip lists and counts are read
- Then both hold exactly one chip (`Georgia`), both counts are `1`, and both `getAppliedResult().unholded` equal `'true'`

#### Scenario: A toggle-only reload counts nothing as selected
- Given the leads-configured store
- When `setFilters({ unholded: 'true' })` runs
- Then `getSelectedFiltersCount()` is `0`, `hasSelectedFilters()` is `false`, and `getAppliedResult().unholded` is `'true'`

#### Scenario: The hydrated toggle still reaches the leads request
- Given `setFilters({ state: 'GA', unholded: 'true' })`
- When `getAppliedResult()` is read
- Then it carries `unholded: 'true'` and `state: 'GA'` — the chip exclusion changes what is shown, never what is queried

#### Scenario: A saved filter carrying the toggle lights the toggle, not a chip
- Given a saved filter `{ _id: 'f1', query: { state: 'GA', unholded: 'true' } }` (mirrors the 63 `user_filters` documents on dev that store `query.unholded` as the string `'true'`)
- When `setSavedFilters(thatFilter)` runs
- Then `getSelectedFiltersCount()` is `1`, the chips read `Georgia` only, `getSelectedSavedFilter()` is `'f1'`, and `getAppliedResult().unholded` is `'true'`

#### Scenario: A non-true raw toggle value is dropped on hydration
- Given the raw query shape `{ state: 'AL', unholded: 'false' }` (a hand-typed URL or a legacy saved filter)
- When the filters are hydrated
- Then the result carries `state` but NO `unholded` key at all — a toggle the switch would render OFF must not survive as an invisible filter

#### Scenario: An in-session toggle selection survives hydration untouched
- Given the classic option-array shape the toggle control writes — `{ unholded: [{ _id: 'unholded', label: 'Hide “on hold” and “sold out”', value: 'true' }] }`
- When the filters are hydrated
- Then the `unholded` entry is preserved unchanged — the drop rule targets raw non-`'true'` STRINGS only, never a real selection

#### Scenario: A boolean false toggle value is dropped the same way
- Given the shape the legacy component writes — `{ state: 'GA', unholded: false }` (a BOOLEAN, not a string)
- When the filters are hydrated
- Then the result carries `state` but NO `unholded` key — the drop rule judges the SHAPE, not `typeof`

#### Scenario: A boolean true toggle value is normalised to the string
- Given `{ unholded: true }` (a BOOLEAN)
- When the filters are hydrated
- Then `unholded` is the string `'true'` — the switch reads `=== 'true'`, so an un-normalised boolean would light nothing while still riding into the request

#### Scenario: A dropped toggle value never reaches the leads request
- Given `setFilters(<hydration of `{ state: 'GA', unholded: 'false' }`>)`
- When `getAppliedResult()` is read
- Then it carries `state: 'GA'` and no `unholded` key — hidden state and applied query cannot disagree

#### Scenario: A deep link renders no True chip and a lit toggle
- Given a logged-in wholesaler opens `/leads?page=1&unholded=true&state=AL` directly
- When the page settles (first leads-list response has landed)
- Then the chips row reads `Selected (1):` with a single `Alabama` chip and no element with the text `True`, the `Hide “on hold” and “sold out”` switch (`role=switch`) is `aria-checked="true"`, and the first leads-list request URL contains `unholded=true`

#### Scenario: A toggle-only deep link mounts no chips row and no badge
- Given a logged-in wholesaler opens `/leads?page=1&unholded=true` directly
- When the page settles
- Then no `Selected (` text is present, the `All filters` control carries no count badge, and the `Hide “on hold” and “sold out”` switch is `aria-checked="true"`

#### Scenario: The QA reproduction round-trips symmetrically
- Given `/leads` on `ilya-wholesaler`, Status = `Sale` applied and the `Hide “on hold” and “sold out”` toggle switched on in-session (chips row reads `Selected (1): Sale`, toggle ON, URL carries `unholded=true&status=sale`)
- When the user presses F5
- Then the chips row still reads `Selected (1): Sale` with no `True` chip (contrast: QA screenshot `33239` shows `Selected (2): Sale, True`), the toggle is still ON, the URL is unchanged, the classic-row and pinned-bar badges both read `1`, and the console shows no new error

#### Scenario: Applying a toggle-carrying saved filter on the running app
- Given `ilya-wholesaler` on `/leads` with State = `Georgia` and the toggle ON, saved via the chips-row `Save filter` as a uniquely named filter (its stored `query` holds `unholded: 'true'`), then `All leads` selected and the page reloaded
- When the user clicks that saved-filter pill
- Then the chips row reads `Selected (1): Georgia`, no `True` chip appears, the toggle is ON, and the stored `user_filters` document's `query.unholded` reads back `'true'` (read-only DB check)

_Provenance:_ ISTL-7573 · `search-filters.utils.spec.ts` · `search-filters.store.spec.ts` · unit (15 scenarios: chip exclusion in every arriving shape, count parity, saved filter, non-'true' and boolean drop, request payload) · `search-filters.spec.ts` · e2e (2 deep-link scenarios: labelled chip + lit switch, toggle-only link with no chips row and no badge) · verify · running app `/leads` F5 round-trip vs the QA screenshot and the saved-filter pill (judgment-only — the screenshot comparison and the shared-DB read-back are not durable tests)

### Requirement: The top filter row SHALL show exactly one grid per viewport width
The classic filter row SHALL keep both its desktop and its mobile grid mounted, but SHALL display only the mobile grid at a phone width (≤767px) and only the desktop grid above it, so State, County, Status and the All filters control are each visible exactly once at any width.

#### Scenario: A phone width shows only the mobile grid
- Given `/leads` in classic mode at a 375px-wide viewport (and again at ~480px) · When the filter card renders · Then exactly one visible `State` select, one visible `County` select and one visible `All filters` button exist, no `Status` select is visible (it lives in All filters on a phone), and the All filters button sits full-width under the State/County pair

#### Scenario: A desktop width shows only the desktop grid
- Given `/leads` at a 1280px-wide viewport · When the filter card renders · Then exactly one visible `State`, `County`, `Status` select and one visible `All filters` button exist, on one row

#### Scenario: Both grids stay mounted for the shared count badge
- Given one filter selected at a phone width · When the row renders · Then both `filters-more-control` wrappers still exist in the DOM (the hidden one included) and the visible All filters button carries the count badge — the fix hides a grid, it never unmounts one

_Provenance:_ ISTL-7730 · `search-filters.spec.ts` · e2e (phone 375/480 + desktop 1280 grid visibility; the phone test proven red against the pre-fix rule) · `filters.component.spec.ts` · unit (reuse — both `filters-more-control` wrappers mounted) · verify · running app `/leads` and `/my-leads` at 375px

### Requirement: Scrolling the Lead Feed at a phone width SHALL stay responsive
Scrolling `/leads` at ≤767px SHALL pin the compact bar at most once per crossing of the pin point (the band itself is the requirement «The compact bar pins and unpins with a hysteresis band»), SHALL raise no page error, and SHALL leave the page horizontally unscrollable, so the feed never freezes under scroll.

#### Scenario: A full scroll pins the bar once and raises no error
- Given `/leads` at 375×812 logged in as a wholesaler, scrolled to the top · When the user scrolls to the bottom and back in steps over ~10 seconds · Then `.search-filters__compact` is mounted at least once and at most twice in total (one pin, one unpin), no `pageerror`/console error is emitted, and the page still answers a script evaluation within 2 seconds at every step

#### Scenario: The filter card does not overflow the phone viewport
- Given `/leads` at 375px · When the filter card renders · Then `document.documentElement.scrollWidth` equals the viewport width — the row never pushes the page into horizontal scroll

_Provenance:_ ISTL-7767 · `ISTL-7767.spec.ts` · e2e (full scroll at 375×812 with the pin band: compact mounts 1–2, zero page errors) · ISTL-7730 · verify · running app `/leads` at 375px incl. iPhone emulation with touch (judgment-only for the overflow check)

### Requirement: Entity schemas for Automatch and Issues
The search-filters module SHALL resolve a per-entity schema for `automatch` and `issues` — a desktop top bar (automatch: State + Status; issues: Product Category + Status + Autorefund) plus the All filters button (issues: only for `issues_list`), a mobile bar (one field, or the whole desktop set stacked when All filters is hidden), no AI search, no suggestions, no saved filters, no Save button, no sort options, no date range, empty default filters, raw-value labels for every enum key, an explicit `urlKeys` allow-list and a `filterCredentials` map, no deep-link alias, and `ignoredQueryParams` empty — while the `leads` and `orders` schemas SHALL remain byte-identical to today.

_Was: automatch's left column held the phone-only `automatchActivityMobile`, issues' left column held `issuesUserComment`, page-owned params were listed per entity in `ignoredQueryParams`, and automatch aliased `states` to `state`._

#### Scenario: Automatch schema resolves
- Given the store configured for entity `automatch` · When `getConfig()` is read · Then `topBarFields` is `[state, automatchActivity]`, `topBarMobileFields` is `[state]`, `columnLeft` is `[automatchZips, state, county, automatchActivity]`, `columnRight` is `[automatchAutorestart, automatchWeekend, automatchStripeCardError, automatchDisableReason]`, `urlKeys` is `[state, county_slugs, activity, autorestart, accept_leads_on_weekend, stripe_card_error, disable_reason, use_zips, zips]`, `filterCredentials` maps `use_zips`, `zips` and `disable_reason` to `subscriptions_list`, `zipsModeConfirm.on.title` is `Switch to ZIP codes?` and `.off.title` is `Switch back to States?`, `deepLinkAliasKeys` is undefined, `ignoredQueryParams` is `[]`, `countyField` is `{ valueKey: 'id', multiple: false, outranksState: false }` and `dependentKeys` is `[{ child: 'county_slugs', parent: 'state' }]`

#### Scenario: Issues schema resolves
- Given the store configured for entity `issues` · When `getConfig()` is read · Then `topBarFields` is `[issuesEntity, issuesStatus, issuesAutorefund]`, `topBarMobileFields` is `[issuesStatus]`, `columnLeft` is `[issuesEntity, issuesUnread]`, `columnRight` is `[issuesStatus, issuesAutorefund, issuesTags]`, `urlKeys` is `[entity_name, status, autorefund_decision, unread, tags]`, `filterCredentials` maps `unread` to `issues_list` and `tags` to `tags_managing`, `rawValueLabels` has no `user_comment` table, `zipsModeConfirm` is undefined and `ignoredQueryParams` is `[]`

#### Scenario: Leads and orders schemas are unchanged
- Given the store configured for `leads` and separately for `orders` · When their configs are read · Then `urlKeys`, `filterCredentials` and `zipsModeConfirm` are undefined and every other field equals today's value

#### Scenario: Non-lead entities start from empty defaults
- Given the store configured for `automatch` (and separately `issues`) with an admin user
- When `getDefaultFilters()` is read
- Then it is `{}` — no `published`, `visible`, `company` or publish-date window

_Provenance:_ ISTL-7691 · `search-filters.store.spec.ts` · unit

### Requirement: County option value and payload rule follow the entity's county field config
The top bar and the More Filters modal SHALL build county options with the value the entity's config names (`slug` for leads, the county `_id` for automatch), SHALL bind the county select's `multiple` from that config, and `filtersToAPI` SHALL drop `state` in favour of a selected county only when the config says county outranks state.

#### Scenario: Automatch county options carry the county id
- Given the filters panel mounted for entity `automatch` with a complete county cache holding `{ _id: 'c1', slug: 'baldwin-al', name: 'Baldwin', state_id: 'AL' }`
- When the county options build
- Then the option has `_id: 'c1'` and `value: 'c1'`, its `chipsLabel` is `Baldwin (AL)`, and the county select renders with `multiple = false`

#### Scenario: Leads county options still carry the slug
- Given the same cache for entity `leads`
- When the county options build
- Then the option has `_id: 'baldwin-al'` and `value: 'baldwin-al'` and the select renders with `multiple = true`

#### Scenario: State survives a county selection for Automatch
- Given the store configured for `automatch` holding `state = [AL]` and `county_slugs = [c1]`
- When `getAppliedResult()` is read
- Then it carries `state: 'AL'` and `county_slugs: 'c1'`

#### Scenario: State is still dropped for a leads county
- Given the store configured for `leads` holding `state = [AL]` and `county_slugs = [baldwin-al]`
- When `getAppliedResult()` is read
- Then `state` is `null` and `county_slugs` is `baldwin-al` — today's rule, unchanged

_Provenance:_ ISTL-7691 · `filters.component.spec.ts` · unit · `search-filters.store.spec.ts` · unit · `search-filters.utils.spec.ts` · unit

### Requirement: ZIP mode is a draft-level switch that replaces State and County
The module SHALL treat `use_zips` as a mode flag on the draft: switching it on SHALL keep (park) the draft's `state` and `county_slugs` while excluding them from the API payload, the URL and the selected-filter chips; switching it off SHALL clear `zips` and bring the parked State/County back into the payload and the chips; a hydrated raw `zips` value SHALL still imply the mode and drop `state`/`county_slugs` (a link never carries both); the flag SHALL never render as a chip while each ZIP SHALL; the modal SHALL hide its State and County sections and show the ZIP input while the draft is in ZIP mode; the top bar SHALL hide its State select while the APPLIED filters are in ZIP mode. On AutoMatch the switch is confirmed first (see "Switching ZIP mode on AutoMatch asks for confirmation").

_Was: switching ZIP mode on cleared the draft's `state` and `county_slugs`, so turning it off again left the user with no State/County and no warning._

#### Scenario: Switching ZIP mode on parks the geo draft
- Given the automatch store with draft `state = [AL]`, `county_slugs = [c1]` · When `setDraftFilters({ use_zips: [<the Use ZIPs option>] })` runs · Then the draft still holds `state = [AL]` and `county_slugs = [c1]` plus `use_zips`, `getDraftResult()` carries `state: null` and `county_slugs: null`, and `getResult()` is unchanged

#### Scenario: Switching ZIP mode off brings State and County back
- Given that draft with `zips = '30301'` added · When `setDraftFilters({ use_zips: null })` runs · Then `zips` is `null`, and `getDraftResult()` carries `state: 'AL'` and `county_slugs: 'c1'` again

#### Scenario: The payload drops geo while ZIP mode is on
- Given filters `{ use_zips: 'true', zips: '30301', state: 'AL', county_slugs: 'c1' }` (and separately the option-array shapes) · When `filtersToAPI` runs with either `countyOutranksState` value · Then `state` and `county_slugs` are `null`, `zips` is `'30301'` and `use_zips` is `'true'`; without `use_zips` the same input keeps today's output

#### Scenario: Chips hide the parked geo
- Given the same filters · When the chips build · Then exactly one chip renders, `30301`, with no Alabama or county chip, and once `use_zips` is `null` the Alabama and county chips are back

#### Scenario: The top bar shows the parked State again
- Given the filters panel for `automatch` with applied `use_zips = 'true'` and `state = 'AL'` · When the applied filters lose `use_zips` · Then the State select is rendered again showing Alabama in both grids

#### Scenario: QA path — State and County survive a ZIP round trip
- Given `ilya-admin` on `/auto-match` with All filters open · When State = Georgia and a Georgia county are picked, Use ZIPs is turned on (confirmed) and off again (confirmed), and Show results is pressed · Then the Georgia and county chips are applied, the request carries `states=GA` and `county=<id>` and no `zips`, and the URL carries `state=GA&county_slugs=<id>`

#### Scenario: A deep-linked ZIP list hydrates into ZIP mode
- Given the raw query shape `{ zips: '30301,30302', state: 'AL' }` · When the filters hydrate through `handleFiltersFromApi` · Then the result carries `zips`, `use_zips: 'true'` and no `state`/`county_slugs` key (unchanged behavior, kept as the control)

#### Scenario: The mode flag never becomes a chip; each ZIP does
- Given filters holding `use_zips = 'true'` and `zips = '30301,30302'` (the reload shape)
- When the chips build
- Then exactly two chips render, `30301` and `30302`, each with the raw identity `zips:<value>`, and removing `30301` leaves `zips = '30302'` while the last removal nulls the key

#### Scenario: The modal swaps geo sections for the ZIP input
- Given the automatch modal with a draft not in ZIP mode
- When the user selects the `Use ZIPs` chip
- Then `filters-field-state` and `filters-field-county_slugs` are absent from the DOM and `filters-field-zips` (the `istl-chip-input`) is present; deselecting the chip restores the two sections and removes the input

#### Scenario: The ZIP input writes the draft
- Given the modal in ZIP mode
- When the ZIP input emits `['30301', '30302']`
- Then `getDraftFilters().zips` is `'30301,30302'`, and an empty list sets it to `null`

#### Scenario: The top bar hides State while ZIP mode is applied
- Given the filters panel for `automatch` with applied `use_zips = 'true'`
- When the top bar renders
- Then no State select is present in either grid and Status still renders; with the mode off the State select is back

#### Scenario: Leads modal geo sections are unaffected
- Given the modal for entity `leads` with any draft
- When it renders
- Then the State and County sections render exactly as today (no `use_zips` key ever exists for leads)

_Provenance:_ ISTL-7691 · `search-filters.store.spec.ts`, `search-filters.utils.spec.ts`, `filters.component.spec.ts`, `filters-more.component.spec.ts` · unit · ISTL-7691 · `ISTL-7691-2.spec.ts` · e2e

### Requirement: Entity-specific option sources load only for the entity that uses them
The filters panel SHALL fetch issue entities through `IssuesService.getIssueEntities()` only for entity `issues`, the modal SHALL fetch tags through `TagsManagmentService.getAll` only for entity `issues` and a `tags_managing` user, and neither request SHALL fire for `leads`, `orders` or `automatch`.

#### Scenario: Issues mount fetches entities once
- Given the panel mounted for `issues`
- When it initializes
- Then `getIssueEntities` is called exactly once and the Product Category options are built from the response with `value = name` and `label = chipsLabel = title` (`refunds` and `others` keep the names the service already remaps)

#### Scenario: Tags load only with the credential
- Given the modal for `issues` with a user holding `tags_managing`, and separately one without
- When it initializes
- Then `TagsManagmentService.getAll` is called once with limit 10000 for the first (options `value = _id`, `chipsLabel = name`) and never for the second

#### Scenario: Other entities issue neither request
- Given the panel and modal mounted for `leads`
- When they initialize
- Then neither `getIssueEntities` nor `TagsManagmentService.getAll` is called

_Provenance:_ ISTL-7691 · `filters.component.spec.ts` · unit · `filters-more.component.spec.ts` · unit

### Requirement: Credential-gated modal sections
The More Filters modal SHALL render the Unread section only for a user holding `issues_list`, the Tags section only for `tags_managing`, and the Use ZIPs chip and Disable reason section only for `subscriptions_list` — each gate read from `config.filterCredentials`, the same map the URL door enforces; without the credential the section SHALL be absent from the DOM, not merely hidden; no Rate comment section SHALL exist for anyone.

_Was: the Unread AND Rate comment sections rendered for `issues_list`, and each gate was a credential literal in the template._

#### Scenario: Wholesaler sees the ungated set only
- Given the `issues` modal for a user with no credentials · When it renders · Then `filters-field-unread` and `filters-field-tags` are absent while `filters-field-entity_name`, `filters-field-status` and `filters-field-autorefund_decision` render

#### Scenario: Support user sees the gated issue sections
- Given the `issues` modal for a user with `issues_list` and `tags_managing` · When it renders · Then `filters-field-unread` and `filters-field-tags` are present and `filters-field-user_comment` does not exist

#### Scenario: Automatch admin-only controls
- Given the `automatch` modal for a user with and separately without `subscriptions_list` · When it renders · Then the Use ZIPs chip and `filters-field-disable_reason` are present only for the credentialed user, while `filters-field-stripe_card_error` and `filters-field-accept_leads_on_weekend` render for both

_Provenance:_ ISTL-7691 · `filters-more.component.spec.ts` · unit

### Requirement: Entity schema for Lead Hub
The search-filters module SHALL resolve a `lead-hub` schema — desktop top bar `[state, leadHubHubTypeInclude, leadHubHubTypeExclude]`, mobile bar the same three stacked, Rejected leads as the results-bar toggle, thirteen modal sections split six/seven across the two columns, no admin appendix, no AI search, no suggestions, no saved filters, no Save button, no sort options, no date range, no county field, no count probe, raw-value labels for every enum key except the `rejected` toggle, an explicit `urlKeys` allow-list (so `open` and the four removed chat keys never hydrate), `provider` aliased to `providers`, no `filterCredentials`, and the dependency rules `rejected_reason ⇐ rejected='true'` and `providers ⊳ provider_types` — while the `leads` and `orders` schemas SHALL remain byte-identical.

_Was: `open` and the four removed chat keys were listed in `ignoredQueryParams`._
_Removed scenario: «The four existing schemas are unchanged» — no longer true (this ticket changes the `automatch` and `issues` configs); the leads/orders invariance it guarded is carried by «Leads and orders schemas are unchanged» under «Entity schemas for Automatch and Issues». Decided at the implement gate 2026-10-09._

#### Scenario: Lead Hub schema resolves
- Given the store configured for entity `lead-hub` · When `getConfig()` is read · Then `urlKeys` is `[state, hub_type_include, hub_type_exclude, population_from, providers, provider_types, rejected, rejected_reason, verifying_by, orders_before_ressurection, trusted_form, abandoned, summary, multifamily, ids]`, `filterCredentials` is undefined, `ignoredQueryParams` is `[]`, `deepLinkAliasKeys` maps `provider` to `providers`, and `topBarFields`, `toggleOptions`, `columnLeft`, `columnRight`, `dependentKeys` and `exclusiveKeys` equal today's values

#### Scenario: A stale chat key still never hydrates
- Given the panel mounted for `lead-hub` with `{ chat_has_response: 'true', open: 'l1', state: 'GA' }` · When the first change detection completes · Then the single emission carries `state: 'GA'` and neither `chat_has_response` nor `open`

#### Scenario: Lead Hub starts from empty defaults
- Given the store configured for `lead-hub` with an admin user
- When `getDefaultFilters()` is read
- Then it is `{}` — no `published`, `visible`, `company` or publish-date window

_Provenance:_ ISTL-7691 · `search-filters.store.spec.ts`, `search-filters.component.spec.ts` · unit

### Requirement: Config-driven dependent and exclusive filter keys
The store SHALL clear a dependent child key whenever its parent does not hold the configured value, and SHALL clear an exclusive loser key whenever its winner becomes non-empty — on both the applied path (`setFilters`) and the draft path (`setDraftFilters`) — and SHALL do nothing for an entity that configures no rules.

#### Scenario: Reject reason is dropped when Rejected leaves Yes
- Given the lead-hub store with draft `rejected = [<Yes>]` and `rejected_reason = [<Invalid number>]`
- When `setDraftFilters({ rejected: [<No>] })` runs, and separately `setDraftFilters({ rejected: null })`
- Then `getDraftFilters().rejected_reason` is `null` in both cases

#### Scenario: Switching Rejected off drops the reason from the applied set
- Given applied `rejected = 'true'` and `rejected_reason = 'Invalid number'` (the reload shape)
- When the Rejected toggle is switched off (`setFilters` with `rejected: null`)
- Then the applied filters carry no `rejected_reason` and no orphan `Invalid Number` chip survives (the toggle itself never chips)

#### Scenario: Picking providers clears the provider type
- Given the lead-hub draft with `provider_types = [<Digital ADS>]`
- When `setDraftFilters({ providers: [<p1>] })` runs
- Then `provider_types` is `null` and `providers` holds `p1`; clearing providers again leaves `provider_types` null (no resurrection)

#### Scenario: Entities without rules are untouched
- Given the `leads` store with any draft holding unrelated keys
- When `setDraftFilters` and `setFilters` run
- Then the pure utils return the input object identity unchanged and no key is nulled

_Provenance:_ ISTL-7691 · `search-filters.utils.spec.ts` · unit · `search-filters.store.spec.ts` · unit

### Requirement: Hub type options include restored values outside the fetched list
The top bar SHALL fetch hub types through `LeadsService.getHubtypes()` exactly once for entity `lead-hub` and never for another entity, and its option list SHALL union in any raw `hub_type_include`/`hub_type_exclude` values the store still holds as strings, so a deep-linked hub type absent from the 60-day list is neither dropped from the select nor from the request.

#### Scenario: Lead Hub mount fetches hub types once
- Given the panel mounted for `lead-hub`
- When it initializes
- Then `getHubtypes` is called exactly once and the options are built with `value = _id = chipsLabel = label = <hub type>`; for `leads`, `orders`, `automatch`, `issues` it is never called

#### Scenario: A deep-linked hub type outside the list survives
- Given the store hydrated from `{ hub_type_include: 'address_mismatch' }` and a fetched list `['auto_published', 'more_info']`
- When the hub type options compute
- Then they contain `address_mismatch` alongside the two fetched values, and once the select resolves the restored value `getAppliedResult().hub_type_include` is still `address_mismatch`

_Provenance:_ ISTL-7691 · `filters.component.spec.ts` · unit

### Requirement: City population renders as a numeric section with its own chip
The modal SHALL render the `population_from` section as a single number input whose box metrics match the range sections' inputs, a typed value SHALL hydrate as a number, SHALL surface as exactly one chip reading `City population from: <n>` (thousands-separated), and removing that chip SHALL null the key.

#### Scenario: Typing a population writes the draft as a number
- Given the lead-hub modal
- When the user types `50000` into the City population input
- Then `getDraftFilters().population_from` is the number `50000`, and clearing the input sets it to `null`

#### Scenario: The population chip builds and removes cleanly
- Given filters `{ population_from: 50000, state: 'GA' }` (and separately the reload shape `population_from: '50000'`)
- When the chips build
- Then exactly two chips render, `Georgia` and `City population from: 50,000` (no bare `50000` raw chip), and removing the population chip yields `population_from: null`

_Provenance:_ ISTL-7691 · `filters-more.component.spec.ts` · unit · `search-filters.utils.spec.ts` · unit

### Requirement: The filter card yields to the pinned compact bar without a layout jump
While the compact bar is pinned, the filter card SHALL keep its natural height AND stay fully painted — no placeholder modifier, no `visibility` hiding of its inputs block or its selected-filters chip band — so it scrolls under the opaque fixed bar like any other page content and no blank band appears below the bar; the card's height and position SHALL NOT change at the pin instant; the search row SHALL remain the only reserved spacer (its measured invisible placeholder); and the More Filters dialog hosted inside `app-filters` SHALL stay mounted and reachable from the compact bar's Filters button and from the floating pill.

#### Scenario: Pinned card keeps its content painted
- Given the panel with one applied filter rendered with `isCompact()` false · When `isCompact` is set to true · Then the class lists of `[data-testid=filter-card]`, `.search-filters__filters` and `.search-filters__selected-filters` are identical to the unpinned render (none carries `search-filters__container--filter-placeholder`, `search-filters__filters--pinned` or `search-filters__selected-filters--pinned`), `app-filters` and `app-selected-filters` are still in the DOM, and `app-filters` receives no `hideTopBar` input

#### Scenario: No blank band under the pinned bar
- Given `/leads?state=GA` at 375×812, and separately at 425×820 · When the page is scrolled about 80px past the pin point · Then `.search-filters__compact` is visible, `[data-testid=filter-card]` is visible with computed `visibility: visible` on `.search-filters__filters` and `.search-filters__selected-filters` and a non-transparent background, the card's bounding top is above the bar's bounding bottom (nothing but the bar between them), and the «N leads found» row follows directly below the card

#### Scenario: The card height holds at the pin instant
- Given `/leads?state=GA` at 375×812 scrolled to just before the pin point · When the page scrolls past the pin point · Then the bounding height and the absolute top of `[data-testid=filter-card]` are the same (±1px) before and after the pin and `window.scrollY` moves only by the requested amount

#### Scenario: Every host keeps the painted card
- Given `/my-leads` with a filter chip applied at 375×812 and at 425×820, and `/auto-match?state=GA` (admin) at 375 · When each is scrolled past its pin point · Then the filter card is painted directly under the bar with no blank band and does not collapse

#### Scenario: More Filters stays reachable while pinned
- Given `/leads` at 375×812 pinned (floating pill mounted) and `/my-leads` at 375×812 pinned (compact Filters button) · When the pill's Filter button, respectively the compact bar's Filters button, is pressed · Then the More Filters dialog opens

#### Scenario: Only the search row's placeholder remains a spacer
- Given `/leads?state=GA` at 375×812 with `body.bars-hidden` set · When the bar has just pinned · Then the unpainted strip between the bar's bottom and the filter card's top is at most the search row's uncovered remainder (≤ 52px) and is gone once the page scrolls another 60px

#### Scenario: Tablet and desktop keep the painted card
- Given `/leads?state=GA` at 768×1024 and at 1280×800 · When the page is scrolled past the pin point · Then the filter card stays painted under the bar, its height is unchanged (±1px), and the pinned bar itself is unchanged from today

_Provenance:_ ISTL-7767 · `search-filters.component.spec.ts` · unit · ISTL-7767 · `ISTL-7767-2.spec.ts` · e2e · ISTL-7767 · verify · running app /auto-match @375 (admin), /leads?state=GA @375 bars hidden, @768 and @1280

### Requirement: Results-bar toggles come from the entity config
The results bar SHALL offer the toggles of `config.toggleOptions` when the entity defines them and the LeadFeed set otherwise; switching a toggle on SHALL apply `[{ …option, value: 'true' }]` and off SHALL apply `null`. Like the LeadFeed toggles, a config toggle SHALL never surface as a selected-filter chip nor count in `Selected (n)` or the badges. Extends the living results-bar toggle behaviour of `/leads`.

#### Scenario: LeadFeed keeps its toggles
- Given the store configured for `leads`
- When the results bar renders
- Then it offers exactly the LeadFeed toggle set

#### Scenario: Lead Hub offers Rejected leads only
- Given the store configured for `lead-hub`
- When Rejected leads is switched on and then off
- Then the toggle list is `[rejected]` and `setFilters` receives `{ rejected: [{ …option, value: 'true' }] }` then `{ rejected: null }`

#### Scenario: A config toggle never chips or counts
- Given the store configured for `lead-hub` with `rejected` on (option array, and separately the raw `'true'`)
- When the selected filters and the count are read
- Then no Rejected chip exists and `getSelectedFiltersCount()` does not include it, while `leads` behaves exactly as before

_Provenance:_ ISTL-7691 · `filters-bottom.component.spec.ts` · unit · `search-filters.store.spec.ts` · unit

### Requirement: The All filters button follows an optional entity credential
When `config.allFiltersCredential` is set, the desktop, mobile and sticky-bar All filters buttons SHALL render only for a user holding it; without the button the desktop selects SHALL share the whole row and the mobile bar SHALL show every desktop quick filter, stacked. Absent the credential key every user keeps the button. Related to the living "Admin filters section" (admin-only content absent from the DOM), but gated per credential.

#### Scenario: Customer on My tickets has no All filters
- Given the `issues` panel for a user without `issues_list`
- When it renders on desktop, on a phone and pinned as the sticky bar
- Then no All filters button is present and the phone bar shows Product Category, Status and Autorefund

#### Scenario: Support user keeps All filters
- Given the `issues` panel for a user holding `issues_list`
- When it renders
- Then the desktop and mobile All filters buttons are present

#### Scenario: Entities without the key are unchanged
- Given `canOpenAllFilters` for a config without `allFiltersCredential`
- When it is called with no credentials
- Then it returns true

_Provenance:_ ISTL-7691 · `filters.component.spec.ts` · unit · verify · manual · `search-filters.utils.spec.ts` · unit

### Requirement: The search hint advertises what the backend searches for the user's role
The classic search hint and the "?" popover SHALL list `config.searchHintWords`, or `config.adminSearchHint.words` when the user holds `adminSearchHint.credential`. AutoMatch: `program name` for everyone; `subscriptions_list` adds user name, email, phone, tag, program ID (autobuy.controller.js). Issues: subject, description, ticket ID, comment for everyone; `issues_list` adds user name, email, phone, tag (controllers/issues.js).

#### Scenario: AutoMatch hint per role
- Given the `automatch` search box for a user without and separately with `subscriptions_list`
- When it renders
- Then the advertised words are `[program name]` and `[program name, user name, email, phone, tag, program ID]` respectively

#### Scenario: Issues hint per role
- Given the `issues` search box for a user without and separately with `issues_list`
- When it renders
- Then the advertised words are `[subject, description, ticket ID, comment]` and that list plus `user name, email, phone, tag`

_Provenance:_ ISTL-7691 · `filters-search.component.spec.ts` · unit

### Requirement: The sticky compact bar spans the viewport when the sidebar is an overlay
At viewport widths up to 1199px, where the sidebar is an off-canvas overlay, the pinned compact bar SHALL start at the left edge of the viewport regardless of the sidebar's current or animating position.

#### Scenario: Bar is full width after shrinking the window
- Given `/issues` loaded at 1440px and then resized to 531px
- When the page is scrolled until the compact bar pins
- Then the bar's left edge is at 0 and it spans the viewport width

_Provenance:_ ISTL-7691 · verify · running app /issues 1440→531

### Requirement: The search row SHALL switch to its phone layout only at or below 767px
The `filters-search` row (mode toggle + search box) SHALL use its phone layout — toggle stacked above the search box in the loose row, icon-only segments inside the pinned compact bar, and the `simple` search box — only at viewport widths of 767px or less, and its tablet single-row layout (214px toggle beside the `advanced` search box) from 768px up to 991px, so that at every width the row agrees with the rest of the module's `≤767` phone ladder and the pinned compact bar's Filters button sits on one line with the search box.

#### Scenario: 768px keeps the advanced search box
- Given the search component rendered for the `leads` entity with the viewport width at 768px
- When the row renders (and again after a resize event to 768px)
- Then the `istl-search` is in `advanced` mode — the prefix "Search" button is present — not in `simple` mode

#### Scenario: 767px keeps the simple search box
- Given the same component with the viewport width at 767px
- When the row renders
- Then the `istl-search` is in `simple` mode — no prefix "Search" button — exactly as today

#### Scenario: Pinned bar at 768px is one row
- Given `/leads` at 768px in classic mode, scrolled until the compact bar pins
- When the bar renders
- Then the search box, the Classic/AI mode toggle and the `Filters` button share one row — the Filters button's vertical centre lies within the search box's vertical extent and the toggle's top equals the search box's top (±1px) — and the Filters button is not positioned between a tabs row and a search row

#### Scenario: Pinned bar at 769px and 767px is unchanged
- Given `/leads` pinned at 769px and separately at 767px
- When each bar renders
- Then at 769px the bar's layout metrics (one row, toggle width 214px, Filters button beside the search box) are identical to 768px; and at 767px the phone bar is unchanged — one row with icon-only mode segments (segment labels hidden), the compact Filters button hidden in favour of the floating `Filter` pill (`mobileFloatingActions` on `/leads`)

#### Scenario: Loose search row follows the same boundary
- Given `/leads` un-pinned at 767, 768 and 769px
- When the search row renders
- Then at 767px the mode toggle sits ABOVE the search box (column); at 768px and 769px the toggle sits BESIDE the search box on one row at 214px wide, with the advanced search box — 768 and 769 identical

#### Scenario: A host without the mode toggle is unaffected
- Given `/my-leads` (no AI toggle) at 768px, pinned
- When the bar renders
- Then the search box and the Filters button share one row as before, with no visual change

_Provenance:_ ISTL-7767 · `filters-search.component.spec.ts` · unit · `search-filters.spec.ts` · e2e · verify · running app /my-leads 768px pinned

### Requirement: More Filters chip choices are reported as filter_choice_selected
The More Filters modal SHALL report each chip choice the user makes while the modal is open as a `filter_choice_selected` custom event carrying `filter_name` (the `lead_details[...]` prefix stripped), `filter_value` and `filter_type: 'predefined'`, emitted at click time and carrying NO `leads_found` property at all; the modal SHALL never emit an event named `filter_applied` — that name is reserved for the list response of an actually applied filter set.

#### Scenario: A chip click reports the choice without a count
- Given the More Filters modal is open on a draft whose count probe has not answered · When the user ticks the `Show resurrected` chip · Then exactly one `filter_choice_selected` event is emitted at once with `filter_name: 'resurrected'`, `filter_value: 'true'`, `filter_type: 'predefined'`, and its `event_properties` has no `leads_found` key — and no event named `filter_applied` is emitted by the modal

#### Scenario: A lead_details key reports its bare name
- Given the open modal · When the user ticks a `Selling urgency` chip (form key `lead_details[sell_fast]`) · Then the event's `filter_name` is `sell_fast` and `filter_value` is the chosen option's raw value

#### Scenario: Hydration and de-selection report nothing
- Given the modal is CLOSED and a saved filter / deep link writes `resurrected = 'true'` through the form · When the form value settles · Then no `filter_choice_selected` is emitted · And given the modal is open with `resurrected` ticked · When the user unticks it (the key goes empty) · Then no event is emitted for the de-selection

#### Scenario: A later draft's count never re-emits an earlier choice
- Given a choice was reported and the modal closed · When the modal is reopened on a new draft and that draft's probe answers · Then no additional `filter_choice_selected` is emitted for the earlier choice

_Provenance:_ ISTL-7683 · `search-filters-datalayer.service.spec.ts` + `filters-more.component.spec.ts` · unit · `ISTL-7683.spec.ts` · e2e

### Requirement: Filter events carry the host entity's analytics category
Every event the search-filters datalayer emits (`filter_choice_selected`, `filter_apply_click`, `filter_applied`, `filter_reset`, `date_filter_applied`) SHALL carry `event_category` resolved from the active entity config — `leadfeed` for the leads entity, `my_crm` for the orders entity (`/my-leads`), `lead_hub` for `lead-hub`, `automatch` for `automatch`, `my_tickets` for `issues`, and `other` for an entity whose config declares no category — never a hardcoded surface name, so MyCRM filter events are distinguishable from LeadFeed's and stay in the same category as MyCRM's page-view events.

#### Scenario: LeadFeed filters report leadfeed
- Given the store configured for the leads entity · When any of the five events is emitted · Then its `event_properties.event_category` is `leadfeed`

#### Scenario: /my-leads filters report my_crm
- Given the store configured for the orders entity (`/my-leads` mounts `<app-search-filters entity="orders">`) · When the user applies a filter from More Filters and the orders response lands · Then the `filter_applied` event (and the `filter_apply_click` before it) carries `event_category: 'my_crm'`, and no event from that flow carries `leadfeed`

#### Scenario: Lead Hub, AutoMatch and My Tickets report their own categories
- Given the store configured for `lead-hub`, `automatch` or `issues`, with the datalayer service provided next to the page's own store · When a filter event is emitted · Then `event_category` is `lead_hub`, `automatch` or `my_tickets` respectively

#### Scenario: An entity without a category reports other
- Given an entity config that declares no analytics category · When a filter event is emitted · Then `event_category` is `other`, never `leadfeed`

_Provenance:_ ISTL-7683 · `search-filters-datalayer.service.spec.ts` · unit · `ISTL-7683.spec.ts` · e2e

### Requirement: filter_applied is reported from the list response for every filtered request
Both hosts SHALL emit `filter_applied` from the list RESPONSE of every request that a USER filter change triggered (a filter control, a search term, a saved filter or deep link applied on load, or the More Filters "Show results"), that carries at least one filter value and is not a page change — including a request promoted by the More Filters modal's "Show results" and including a response with zero results, where `leads_found` SHALL be the real `0` (LeadFeed additionally `exclusive_leads_found: 0`). A change to ONLY `sort_field`/`sort_direction` is NOT a user filter change: the request it triggers SHALL still fire (one request, the new sort) but SHALL emit no `filter_applied` on either host. On LeadFeed "the filters changed" SHALL be judged by the store's own sort-stripped query identity (`queryKey`) without the company context, compared with the last filter set whose request was ANSWERED; the identity also ignores the admin-only volatile Publish Date window, so an admin's Publish Date edit alone reports `date_filter_applied` only, and a sort that supersedes a still-loading filter request, or follows a failed one, reports that filter once. A request error SHALL emit nothing, and neither SHALL a refetch the user did not trigger by changing a filter (a realtime lead refresh, a company-context switch) — including after a filter request that failed or was superseded. The modal no longer reports `filter_applied` itself, so no response is skipped to avoid a double count.

#### Scenario: A sort-only change on /leads reports nothing
- Given `/leads` with `State = Alabama` applied and its single `filter_applied` (`filter_value` AL, `leads_found: N`) already emitted · When the user picks `Oldest first` in the Sort by select · Then exactly one leads request fires carrying `sort_field=published_date&sort_direction=asc`, the list re-orders, and the `dataLayer` holds no additional `filter_applied` — the count of `filter_applied` events since page load is still 1

#### Scenario: A filter change still reports once after a sort change
- Given the state of the previous scenario (State AL applied, sort changed, one `filter_applied` so far) · When the user adds `Alaska` in the State select · Then the response emits exactly one more `filter_applied` with `filter_value` covering AL and AK and `leads_found` = the new total — a sort pick never swallows the next real change

#### Scenario: An admin Publish Date change reports date_filter_applied only
- Given `/leads` as an admin with a filter applied · When the admin changes the Publish Date range in the bottom bar · Then one leads request fires with the new window, `date_filter_applied` is emitted with its `date_range_days`, and no `filter_applied` is emitted for that response (the window is a volatile default key, outside the sort-stripped identity)

#### Scenario: A modal-promoted apply is reported from the response
- Given filters chosen in More Filters on `/my-leads` · When the user presses "Show results" and the orders response lands with N results · Then exactly one `filter_applied` is emitted with `filters_count` = the selected-filter count and `leads_found: N`, after the `filter_apply_click` of the same click

#### Scenario: An empty LeadFeed result reports leads_found 0
- Given `/leads` with a State filter applied and a nonsense search term, so the response has no docs · When the empty response lands · Then one `filter_applied` is emitted with `leads_found: 0`, `exclusive_leads_found: 0`, the applied `filter_name`/`filter_value`, `event_category: 'leadfeed'`, and the empty state renders as before

#### Scenario: A search-only empty result is reported like any filtered request
- Given `/leads` with no filter values set and only a nonsense search term (the search term counts as a filter value, exactly as on the non-empty path) · When the empty response lands · Then one `filter_applied` is emitted with `leads_found: 0`, `exclusive_leads_found: 0`, `search_term` set and empty `filter_name` / `filter_value`

#### Scenario: A page change reports nothing
- Given `/leads` with filters applied and results on several pages · When the user moves to page 2 · Then no `filter_applied` is emitted for that response

#### Scenario: A background refetch reports nothing
- Given `/leads` with a filter applied and its single `filter_applied` already emitted (or the filter request having failed) · When the list refetches without a user filter change (a realtime lead refresh or a company-context switch) · Then no `filter_applied` is emitted for that response

_Provenance:_ ISTL-7683 · `ISTL-7683.spec.ts` · e2e · verify · running app `/leads` empty, page-change, refetch, sort-only, filter-after-sort and admin Publish Date paths

### Requirement: Mobile bars hide on scroll down and return on scroll up
Below 1200px (outside a webview) the fixed mobile header SHALL slide out of view on a scroll down and back on a scroll up, and at or below 767px the bottom nav SHALL do the same; the bars SHALL stay visible within 60px of the page top, on a page too short to scroll, after a navigation, while a dialog, bottom sheet, mobile sidebar, header dropdown, driver.js tour or the on-screen keyboard is open — including when such a layer opens while the bars are already hidden — and SHALL NOT toggle on an iOS rubber-band position outside the page or on a scripted jump longer than the viewport. Desktop (≥1200px) SHALL be unchanged.

#### Scenario: Scroll down hides and scroll up shows
- Given `/leads` at a phone width scrolled below the near-top zone · When the user scrolls 300px down and then 20px up · Then `body.bars-hidden` is set after the down move and removed after the up move

#### Scenario: Near the top the bars are always visible
- Given the bars hidden · When the page is scrolled to within 60px of the top · Then `body.bars-hidden` is removed

#### Scenario: An open layer keeps the bars visible
- Given a dialog scroll block, a bottom sheet, the mobile sidebar, a driver.js tour, an open header dropdown or a focused text field with the keyboard open · When the user scrolls down · Then `body.bars-hidden` is never set

#### Scenario: An overlay opening while the bars are hidden brings them back
- Given the bars hidden mid-feed · When `istl-sheet-open` / `driver-active` lands on `body`, or `cdk-global-scrollblock` on `html`, with no scroll event at all · Then `body.bars-hidden` is removed on the next frame; and after the service is destroyed a later class change changes nothing

#### Scenario: Desktop and webview never hide
- Given a viewport ≥1200px, or a webview · When the user scrolls down · Then `body.bars-hidden` is never set

#### Scenario: Overscroll and scripted jumps do not toggle
- Given the bars hidden at the end of the page · When the position reports past the page end and comes back 30px · Then the bars stay hidden; and a one-frame jump longer than the viewport changes nothing either way

_Provenance:_ ISTL-7767 · `hide-on-scroll.service.spec.ts` · unit

### Requirement: Elements pinned to the bars ride with them
While the bars are hidden, the pinned compact filters bar SHALL be translated up by exactly the header's fixed height so its top sits at the viewport top with no gap and no overlap, and at ≤767px the floating Sort/Filter pill SHALL be translated down until it fully leaves the viewport together with the bottom nav; both SHALL return with the bars. Keyboard focus landing on a bar or on a riding control (the bars, `app-filters-floating`, `app-feedback-call-popup`, `istl-table-bulk-bar`, `.homepage-phone-button`, `.new-leads-button`) SHALL bring the bars back; pointer focus SHALL NOT; `app-micro-survey-widget` is no longer a riding control because the component no longer exists.

_Was: the riding set included `app-micro-survey-widget`._

#### Scenario: Compact bar rides with the header without a gap
- Given `/leads` at 375×812 scrolled until the compact bar is pinned · When the user scrolls 120px further down · Then the header's bounding bottom is ≤0 and `.search-filters__compact`'s bounding top is 0 (±1px); when the user scrolls 40px up the header's bottom is back at 60px and the bar's top at 60px (±1px)

#### Scenario: Floating pill rides with the bottom nav
- Given the same page with the pill mounted · When the bars hide · Then the pill's bounding top is ≥ the viewport height (off screen) and it is back 8px above the nav when the bars show

#### Scenario: Keyboard focus on a riding control brings the bars back
- Given `/leads` at 375×812 with the bars hidden · When the keyboard (Tab / Shift+Tab) moves focus onto the Sort or Filter button of the pill · Then `body.bars-hidden` is removed, the pill is on screen and the focused button shows a 2px `:focus-visible` outline; and focus moved by keyboard onto a control outside the bars and their riding elements leaves the bars hidden

#### Scenario: Pointer focus on a bar control does not reveal
- Given the bars hidden · When a bottom-nav link receives focus without `:focus-visible` (a tap) · Then `body.bars-hidden` stays set; and while a bar control is keyboard-focused a further scroll down does not hide the bars

#### Scenario: Keyboard focus inside a removed widget leaves the bars hidden
- Given the bars hidden and a stray `<app-micro-survey-widget>` element with a button inside · When that button receives keyboard focus · Then `body.bars-hidden` stays set; and a button inside `<app-feedback-call-popup>` focused the same way still removes it

_Provenance:_ ISTL-7767 · `ISTL-7767.spec.ts` · e2e · `hide-on-scroll.service.spec.ts` · unit (pointer focus) · ISTL-7711 · `hide-on-scroll.service.spec.ts` · unit

### Requirement: The bars ignore direction changes shorter than their hide and show distances
The hide-on-scroll service SHALL hide the bars only once the page has moved at least 40px down from the lowest position seen since they were last shown, and SHALL show them only once it has moved at least 16px up from the highest position seen since they were last hidden, so a back-and-forth inside those distances never toggles them, while a slow continuous scroll still accumulates to the distance.

#### Scenario: A back-and-forth under the hide distance keeps the bars
- Given the bars shown with the scroll anchored at 500px · When the position goes 525 → 505 → 530 → 510 → 535 · Then `body.bars-hidden` is never set

#### Scenario: A slow scroll still hides once the distance adds up
- Given the bars shown with the scroll anchored at 500px · When the position advances in 8px steps · Then the bars are still shown at 532px and hidden at 540px

#### Scenario: A move up shorter than the show distance keeps them hidden
- Given the bars hidden at 800px · When the position goes to 788px, and separately to 785px · Then `body.bars-hidden` is still set one pixel short of the distance and removed at exactly 16px up

#### Scenario: After showing, the same small move down does not re-hide
- Given the bars hidden at 800px · When the position goes to 780px and then back to 800px · Then the bars are shown after 780 and still shown at 800

_Provenance:_ ISTL-7767 · `hide-on-scroll.service.spec.ts` · unit

### Requirement: The compact bar pins and unpins with a hysteresis band
The compact bar SHALL pin only once the 24px sentinel at the panel top has fully left the viewport through its top edge, SHALL unpin only once the sentinel's top is back at or below the viewport top, and SHALL keep its current state while the sentinel straddles the top edge; a sentinel below the fold SHALL always resolve to unpinned. The sentinel SHALL add no height to the page flow.

#### Scenario: Fully above the viewport pins
- Given an observer entry that is not intersecting with `boundingClientRect.top` below `rootBounds.top` · When the next state is resolved from either previous state · Then it is pinned

#### Scenario: Below the fold never pins
- Given an entry that is not intersecting with its top at or below `rootBounds.top` · When resolved from either previous state · Then it is unpinned

#### Scenario: Straddling the top edge keeps the current state
- Given an intersecting entry whose top is above `rootBounds.top` · When resolved from pinned · Then it stays pinned; and when resolved from unpinned it stays unpinned

#### Scenario: Back in view unpins
- Given an intersecting entry whose top is at or below `rootBounds.top` (also with `rootBounds` null) · When resolved from pinned · Then it is unpinned

#### Scenario: Jiggling at the pin point flickers nothing
- Given `/leads` at 375×812 scrolled so the sentinel's top sits exactly at the viewport top · When the position alternates ±16px around that point eight times · Then `.search-filters__compact` is inserted at most once, `body.bars-hidden` changes at most once, and no page error is emitted

#### Scenario: A deliberate scroll past the pin point still pins and hides
- Given the same page 100px above the pin point with the bars shown · When the user scrolls 200px down, then 60px up, then back above the pin point by 60px · Then the compact bar is pinned and the bars hidden after the down move, the bars shown after the up move, and the compact bar unpinned at the end

#### Scenario: Touch drags at the pin point
- Given iPhone emulation with touch on `/leads` · When the agent performs short alternating touch drags (≈20px) around the pin point · Then neither the compact bar nor the bars flicker; the real-device check (inertia, iOS URL bar) is handed to QA

_Provenance:_ ISTL-7767 · `compact-pin.utils.spec.ts` · unit · `ISTL-7767.spec.ts` · e2e · verify · running app `/leads` iPhone emulation with touch drags (real device handed to QA)

### Requirement: Applying filters from the modal brings the user back to the results
After «Show results» in the All filters modal on `/leads`, the list SHALL scroll up to the start of the results (below the fixed header and the compact bar) once the new results arrive, but only when that start is above the visible area — it SHALL never scroll down. An apply that does not change the filters, and any filter change made outside the modal, SHALL NOT trigger this scroll.

#### Scenario: Show results in the modal scrolls up to the results
- Given `/leads` scrolled far below the start of the list · When the user changes a filter in the All filters modal and presses «Show results» · Then after the results load the start of the list sits just below the header and the compact bar

#### Scenario: A modal apply that changes nothing does not count as a modal apply
- Given the store's draft apply counter in sync with the list · When `applyDraft` runs with filters equal to the current ones · Then the counter does not move, so the next unrelated filter apply is not treated as coming from the modal; and the first real apply after such a no-op one counts exactly once

_Provenance:_ ISTL-7767 · `search-filters.store.spec.ts` · unit · verify · running app `/leads` 375×812, All filters → Show results

### Requirement: Hint popover anchors and dismisses
The shared `app-hint-popover` SHALL render, while `open` is true, an overlay anchored below its origin (flipping above when there is no room), in one of two modes — `dialog` (Help / Info opened by the user): `role="dialog"`, focus moves into it and returns to the opener on close; `passive` (onboarding hints): `role="status"`, no focus steal, and a click on the origin reaches the origin and keeps the hint open — with a title, projected body, a × close button and an optional dismiss button, and SHALL emit `dismissed` on ×, on the dismiss button, on Escape and on an outside click.

#### Scenario: Open popover shows title, body and the dismiss button
- Given a host with `open = true`, `title = 'AI mode'`, `dismissLabel = 'Got it'` and projected body text
- When it renders
- Then a dialog labelled «AI mode» containing the body text and a «Got it» button is in the overlay container

#### Scenario: Closed popover renders nothing
- Given the same host with `open = false`
- When it renders
- Then no dialog exists in the overlay container

#### Scenario: Close-only variant has no dismiss button
- Given `dismissLabel = null`
- When the popover opens
- Then the × close button is present and no «Got it» button exists

#### Scenario: Every dismiss path emits once
- Given an open popover
- When the user clicks «Got it», or ×, or presses Escape, or clicks outside the popover
- Then `dismissed` is emitted exactly once per action

_Provenance:_ ISTL-7700 · `hint-popover.component.spec.ts` · unit

### Requirement: Onboarding hints show once per browser
The `SearchFiltersStore` SHALL open the AI-input hint (`ai-highlight-input`) and the save-filter hint (`ai-highlight-save-filter`) only for an authenticated user whose browser has not stored `'1'` under that key, SHALL store `'1'` the moment a hint opens, and SHALL hold at most one open hint (`openHint`).

#### Scenario: First visit opens the hint and remembers it
- Given an authenticated user and no `ai-highlight-input` key
- When `requestHint('ai-input')` is called
- Then `openHint()` is `'ai-input'` and `localStorage['ai-highlight-input']` is `'1'`

#### Scenario: A remembered hint stays closed
- Given an authenticated user with `ai-highlight-save-filter = '1'`
- When `requestHint('save-filter')` is called
- Then `openHint()` stays `null` and the key is unchanged

#### Scenario: Guests get no hint
- Given `isAuth()` is false and no keys
- When `requestHint('ai-input')` is called
- Then `openHint()` stays `null` and no key is written

#### Scenario: Dismiss closes and a repeat request does not reopen
- Given the AI-input hint is open
- When `dismissHint()` runs and then `requestHint('ai-input')` runs again
- Then `openHint()` is `null` after both

#### Scenario: AI-input hint appears on the leads page once
- Given `ilya-wholesaler@` on `/leads` in AI mode with both keys cleared
- When the page renders
- Then a hint «AI mode» with «Create AI filters» and «Got it» is anchored under the AI input; a click into the AI input puts the caret there; after «Got it» and a reload it does not reappear

#### Scenario: Save-filter hint appears after the first AI filter
- Given the same user, keys cleared, AI mode on
- When a filter is selected so the Save button renders
- Then the «Save filters» hint anchors under the Save button and «Got it» closes it; the «Hide/···» chips row and the Save button keep their size and position

_Provenance:_ ISTL-7700 · `search-filters.store.spec.ts` · unit · `ISTL-7700.spec.ts` · e2e · verify · /leads AI mode, save-filter hint

### Requirement: Driver.js is not shipped
The application SHALL NOT depend on `driver.js`: no package dependency, no `driver.*` source or stylesheet, no Driver CSS in any built file; the four former hints SHALL be provided by `app-hint-popover` with the previous look (#111727 background, 12px radius, gradient title, red 40px «Got it», ≤ 300px wide).

#### Scenario: Dependency and sources are gone
- Given the finished branch
- When `grep -n driver package.json`, `ls src/app/modules/driver-js src/assets/scss/_driver-js.scss`, and `grep -n 'uploadcare\|leaflet\|driver' src/styles.scss` run
- Then all three print nothing / not found, and the lock diff touches only `driver.js`

#### Scenario: Built output carries no Driver CSS and the hint keeps the look
- Given a production build and the baseline `hint-*.png`
- When `grep -l driver-popover dist/stl/browser/*` runs and the AI-input hint is opened on `/leads`
- Then grep finds nothing and the popover matches the baseline look (bg, radius, title gradient, red button, width at 1440 and 390)

_Provenance:_ ISTL-7700 · verify · package.json and source greps, production build grep, /leads hint look vs baseline

### Requirement: AI search help popover
The AI search Help (`?`) button SHALL toggle a close-only hint popover reading «How AI search works?» with the explanation and the example query, on desktop and on mobile.

#### Scenario: Help click opens and × closes
- Given `AiSearchActionComponent` with an empty query and no results list
- When the Help button is clicked
- Then a dialog containing «How AI search works?» and «I want 2 bath 2 beds leads in TX» opens with no «Got it» button; × closes it

#### Scenario: Help popover fits the phone layout
- Given `/leads` at 390px in AI mode
- When Help is tapped
- Then the popover is fully inside the viewport (pushed, ≤ 300px wide) and closes on an outside tap

_Provenance:_ ISTL-7700 · `ai-search-action.component.spec.ts` · unit · verify · /leads at 390px

### Requirement: Uploadcare styles travel with the file uploader
The `FileUploaderComponent` SHALL inject the Uploadcare "regular" stylesheet into the document while it is rendered (`ViewEncapsulation.None`), SHALL NOT ship the "minimal" stylesheet, and SHALL expose no unscoped rules of its own.

#### Scenario: Rendering the uploader injects the regular stylesheet and nothing generic
- Given a document whose `<style>` elements contain no Uploadcare vendor rule (e.g. `uc-simple-btn`)
- When `FileUploaderComponent` is rendered with `theme: 'light'`
- Then the component uses `ViewEncapsulation.None`, the document's style text contains vendor `uc-*` rules unscoped (no `[_ngcontent-`/`[_nghost-`), and no unscoped rule whose selector is exactly `.header`

#### Scenario: Uploader is styled in issue-create, homepage2-edit and affiliation2-w8
- Given `ilya-wholesaler@` on `/issue-create` (light) and an account reaching homepage2-edit / affiliation2-w8 (dark)
- When each uploader renders and its modal opens
- Then `uc-simple-btn` / `uc-drop-area` are visible with height > 0 and a border, dark-theme classes apply, no unstyled custom element or popup

_Provenance:_ ISTL-7700 · `file-uploader.component.spec.ts` · unit · verify · /issue-create, homepage2-edit, affiliation2-w8

### Requirement: Leaflet styles travel with map components
A `LeafletStylesComponent` carrier SHALL inject `leaflet.css` into the document while rendered (`ViewEncapsulation.None`), and every component that creates a Leaflet map SHALL render it.

#### Scenario: Rendering the carrier injects leaflet.css
- Given a document whose style text has no `.leaflet-container` rule
- When `LeafletStylesComponent` is rendered
- Then it uses `ViewEncapsulation.None` and the document's style text contains `.leaflet-container` and `.leaflet-tile`

#### Scenario: Lead card map on /leads renders styled tiles
- Given `ilya-wholesaler@` on `/leads` with a lead that has `city_details`
- When the lead card map is shown
- Then `.leaflet-container` has `overflow: hidden` and at least one `.leaflet-tile-loaded` is visible

#### Scenario: Maps in comping, chat and order-modal-lead stay styled
- Given routes/dialogs hosting `comping-item`/`comping-single`, `chat`, `order-modal-lead`
- When each map renders
- Then tiles, marker and zoom controls are positioned as on `origin/main`

_Provenance:_ ISTL-7700 · `leaflet-styles.component.spec.ts` · unit · `ISTL-7700.spec.ts` · e2e · verify · comping, chat, order-modal-lead maps

### Requirement: Global stylesheet shrinks and still builds
The built global stylesheet SHALL contain no Uploadcare, Leaflet or Driver.js rule and be at least 90 KB smaller than before this ticket, with no `anyComponentStyle` warning, and the `dealspeed` configuration SHALL build.

#### Scenario: Production global CSS shrinks on every route
- Given `perf.sh before` on the untouched tree
- When `perf.sh after` + `compare` run on the finished branch
- Then initial CSS (`styles-*.css`) is ≥ 90 KB smaller raw, carries no `uc-`/`.leaflet-`/`.driver-` rule, and the build logs no `anyComponentStyle` warning

#### Scenario: DealSpeed configuration still builds
- Given the finished branch
- When `ng build --configuration dealspeed` runs
- Then it exits 0

_Provenance:_ ISTL-7700 · verify · perf.sh compare, dealspeed build

### Requirement: Event balance packages stylesheet is template-scoped
The `event-balance-packages.component.scss` SHALL contain only rules whose selectors the templates or TS the page actually renders use, be ≤ 100 KB, reference no Webflow CDN `url()`, and render the page identically to its pre-change state.

#### Scenario: File size and dead Webflow artefacts
- Given the finished branch
- When `wc -c`, `grep -c 'cdn.prod.website-files.com'` and the `#w-node-` ids are listed
- Then size ≤ 102 400 bytes, the CDN count is 0, and every remaining `#w-node-` id occurs in a template the page renders (none from the unrendered dead sections)

#### Scenario: Every class the templates and TS use keeps its rule
- Given the class tokens from `event-balance-packages/**/*.{html,ts}`
- When each is looked up in the purged file, the section/component scss files and the known global utilities
- Then zero tokens are unexplained (incl. `pricing-feature-mm`, `text-block-733`, `pricing-bg_mem_ind`, `opened`)

#### Scenario: Page renders identically on desktop and mobile
- Given the step-0 baseline screenshots (1440×900, 390×844) and the temp `packages-event` route
- When the finished page is screenshotted the same way as `ilya-wholesaler@`
- Then no layout difference (grid, spacing, backgrounds, footer dark theme)

#### Scenario: Unused CSS on the page ≤ 30 %
- Given the temp route and CDP CSS coverage
- When the page is loaded and scrolled to the bottom at desktop width
- Then unused bytes of the component stylesheet ≤ 30 %

#### Scenario: Chunk CSS size recorded
- Given a production build with the temp route
- When the chunk containing `pricing-card-mm-mem` is located
- Then its size is recorded (before: not bundled — route disabled on `origin/main`)

_Provenance:_ ISTL-7700 · verify · /packages-event temp route, CSS coverage, size and token checks

### Requirement: Modal multi-select lists open inside the modal flow
Inside the All filters modal the Tags select (`/issues`, `tags_managing` holders) and the regular Providers select (`/lead-hub`) SHALL open their option panel in the document flow of their section — the section grows, the modal body is the only outer scroll, and the panel is never clipped by the body nor layered over the footer — exactly as the County section does, while the panel keeps its search field, checkboxes and its own inner list cap (the shared 200px virtual viewport above 20 options). Lead Hub's State select keeps opening as an overlay, and no `istl-select` outside the modal changes.

#### Scenario: Tags section carries the in-flow modifier
- Given the issues modal rendered for a user holding `tags_managing`
- When the Tags section renders
- Then `filters-field-tags` carries the class `filters-more__section--select` (the same modifier County carries)

#### Scenario: Providers section carries the in-flow modifier
- Given the Lead Hub modal rendered
- When the Providers section renders
- Then `filters-field-providers` carries `filters-more__section--select`

#### Scenario: Lead Hub State keeps the overlay
- Given the Lead Hub modal rendered
- When the State section renders
- Then `filters-field-state` does NOT carry `filters-more__section--select`

#### Scenario: Tags list opens in the flow on My Tickets
- Given `/issues` as `ilya-admin` at 1280×720 (short enough that the modal body scrolls) with All filters open
- When the user opens Tags
- Then the search field replaces the Tags head in place, the option list (own 200px scroll) sits below it inside the modal body, its bottom edge is above the footer's top edge, `Show results` is the element at the footer's centre point (not covered), and the body shows a single outer scrollbar

#### Scenario: Multi-select ticking keeps the list open and applies on Show results
- Given the Tags list open in the flow
- When the user ticks two tags, then clicks outside the select (on the modal body)
- Then the panel stays open across both ticks, both are checked, it closes on the outside click with the head reading the two labels, and `Show results` applies them (`tags=<id1>,<id2>` in the `/issues/all` request, two Tags chips)

#### Scenario: Providers list opens in the flow on Lead Hub
- Given `/lead-hub` as `ilya-admin` at 1280×720 with All filters open
- When the user opens Providers
- Then the option list renders in the flow under the field, Include hubtypes and the sections below are pushed down (not covered), the panel bottom stays above the footer, and ticking one provider leaves the panel open and hides `filters-field-provider_types` as before

#### Scenario: Dropdowns outside the modal are unchanged
- Given `/lead-hub` at 1280×720 with the modal closed
- When the user opens the top-bar State select
- Then its panel is still `position: absolute` (an overlay), the page does not scroll, and the panel closes on an option pick as today

#### Scenario: Mobile keeps the bottom sheet
- Given `/webview/issues` (and `/issues`) at 375px as `ilya-admin` with the full-height modal open
- When the user taps Tags
- Then the istl-select bottom sheet opens above the modal (no in-flow panel), picking a tag closes the sheet and the head shows it, and Esc/close still dismiss in the right order

_Provenance:_ ISTL-7691 · `filters-more.component.spec.ts` · unit · ISTL-7691 · `ISTL-7691.spec.ts` · e2e · ISTL-7691 · verify · /issues and /webview/issues @375

### Requirement: An in-flow select reveals its list when it opens
An `istl-select` with `revealOnOpen` on SHALL scroll its open panel into view (`block: 'nearest'`) once the panel's enter animation has finished, so a list opened near the bottom of a scroll container is not left under the fold; the input SHALL default to off, and the modal SHALL set it on its four in-flow selects (State when not an overlay, County, Providers, Tags) and nowhere else.

#### Scenario: Reveal fires after the enter animation
- Given an `istl-select` with `revealOnOpen` true and more than zero options
- When the head is clicked and the DropDown enter animation completes
- Then `scrollIntoView` is called once on the rendered `.stl-select__body` with `{ block: 'nearest' }`, and closing the panel (leave animation) calls it no second time

#### Scenario: Reveal is off by default
- Given an `istl-select` without `revealOnOpen`
- When the head is clicked and the animation completes
- Then `scrollIntoView` is never called

#### Scenario: The modal opts its in-flow selects in
- Given the issues modal (tags_managing), the Lead Hub modal and the leads modal
- When the selects render
- Then the Tags (issues), Providers (Lead Hub) and County (leads) `istl-select` instances receive `revealOnOpen` true, the Lead Hub State instance receives false, and the admin Providers select on `/leads` receives no binding (default false)

#### Scenario: A list opened below the fold is scrolled into view
- Given `/issues` as `ilya-admin` at 1280×600 with All filters open and the body scrolled to the top so the Tags field is at the bottom of the visible body
- When the user opens Tags
- Then after the 200ms animation the modal body's `scrollTop` has increased so the whole panel (search field + list) is visible, the footer is still pinned, and `window.scrollY` is unchanged

_Provenance:_ ISTL-7691 · `istl-select.component.spec.ts` · unit · ISTL-7691 · `filters-more.component.spec.ts` · unit · ISTL-7691 · `ISTL-7691.spec.ts` · e2e

### Requirement: Each entity declares the query keys it owns
For an entity that declares `urlKeys`, the search-filters module SHALL hydrate from the route only those keys (after the entity's `deepLinkAliasKeys` rename; `search`, the saved-filter `filter` id and `page` keep their special handling) and SHALL treat every other query param as page-owned — never a filter, a chip or a count — preserving it untouched whenever the module writes the URL, except an alias key of `deepLinkAliasKeys`, which is consumed into its canonical filter and dropped from the address at the first write. Entities without `urlKeys` (leads, orders) SHALL keep today's deny-list hydration unchanged, with one page-owned key on top of the deny-list: `coupon` — carried by the checkout, never a filter on any host — is refused at hydration and carried untouched through the module's own URL writes, exactly as a page-owned key of a host that declares `urlKeys`.

_Was: an entity without `urlKeys` denied only `page`, `county`, `filter` and its `ignoredQueryParams`, so on `/leads` a `coupon` query key hydrated as a filter value and, not being page-owned, was dropped by the feed's first URL write (the r2 diagnostic row went red)._

#### Scenario: Unlisted and legacy keys never hydrate
- Given the `issues` config (which declares `urlKeys`) and the query `{ status: 'new', user_comment: 'true', opened: '1', entity_id: 'e1', utm_source: 'x' }` · When `hydrateUrlFilters` runs · Then the result holds `status` only — no `user_comment`, `opened`, `entity_id` or `utm_source` key

#### Scenario: Page-owned keys survive a module write
- Given the panel mounted for `automatch` with the route snapshot `{ user: 'u1', utm_source: 'x' }` and applied `state = GA` · When the result effect runs `handleRoute` · Then the navigation's `queryParams` equal `{ user: 'u1', utm_source: 'x', page: 1, state: 'GA' }`

#### Scenario: Leads hydration is unchanged
- Given the `leads` config (no `urlKeys`) and the query `{ state: 'GA', foo: 'bar' }` · When `hydrateUrlFilters` runs · Then both `state` and `foo` hydrate exactly as `handleFiltersFromApi` produced them before, and for `orders` the `ignoredQueryParams` keys (`is_archived`, …) are still the only ones dropped

#### Scenario: The Lead Hub provider alias still resolves
- Given the `lead-hub` config and the query `{ provider: 'p1' }` (the provider admin page's link) · When `hydrateUrlFilters` runs · Then the result carries `providers = 'p1'` and no `provider` key

#### Scenario: Alias key is not page-owned
- Given the lead-hub config · When `pageOwnedUrlParams({ provider: 'p1', open: 'l1' }, config)` runs · Then it returns `{ open: 'l1' }`

#### Scenario: Landing URL is normalised to the canonical key
- Given the panel mounted on `/lead-hub` with `{ provider: 'p1' }`, and separately with `{ provider: 'p1', rejected: 'true' }` (the two provider-page links) · When the mount write happens · Then `Router.navigate` is called once with `queryParams` containing `page: 1` and `providers: 'p1'` (and `rejected` in the second case) and no `provider` key, and the single `filtersChanged` emission carries `providers: 'p1'`

#### Scenario: First × clears the filter and the URL
- Given the panel mounted on `/lead-hub` with `{ provider: 'p1' }` · When the Provider chip is removed (`store.removeFilter` / `clearFilters`) and the browser echoes the new query (`pushUrl({ page: '1' })`) · Then the next `Router.navigate` carries `queryParams` equal to `{ page: 1 }` (no `providers`, no `provider`), the store has no selected filters, and the echo produces no further emission carrying `providers`

#### Scenario: A URL coupon stays page-owned on the feed
- Given `/leads?state=TX&coupon=CODE` — конфіг `leads` без `urlKeys`, `ignoredQueryParams: []` · When фід гідрує фільтри з URL (`hydrateUrlFilters`) і пише свій URL (`pageOwnedUrlParams` → `router.navigate`) · Then `coupon` не є значенням фільтра (нема в результаті гідрації, нема чіпа, нема в запиті лідів), `state: 'TX'` гідрує як і раніше, а `coupon=CODE` лишається в адресі після першого запису фіду

_Provenance:_ ISTL-7691 · `search-filters.utils.spec.ts`, `search-filters.component.spec.ts` · unit · ISTL-7911 · `search-filters.utils.spec.ts` · unit

### Requirement: Credential-gated filters are refused at the URL door
At hydration the module SHALL drop every key whose credential in `config.filterCredentials` the user does not hold, so a deep link can never apply a filter the modal would not offer that user; a credential holder SHALL keep the deep link; and the modal's gated sections SHALL read the SAME map, so one declaration gates both doors.

#### Scenario: A wholesaler's ZIP and Disable reason deep link is ignored
- Given the `automatch` config and credentials `[]` · When `hydrateUrlFilters` runs on `{ zips: '30301,30302', disable_reason: 'true', state: 'GA' }` · Then the result is `{ state: 'GA' }` — no `zips`, no `disable_reason`, and no `use_zips` inferred

#### Scenario: An admin keeps the same deep link
- Given credentials `['subscriptions_list']` · When the same query hydrates · Then `zips`, `use_zips = 'true'` and `disable_reason` are present and `state` is dropped (a ZIP list still implies ZIP mode on a raw link)

#### Scenario: My Tickets gates Unread and Tags per credential
- Given the `issues` config with credentials `[]` and separately `['issues_list', 'tags_managing']` · When `{ unread: 'true', tags: 't1', status: 'new' }` hydrates · Then the first result holds `status` only and the second holds all three

#### Scenario: The modal reads the same map
- Given the `automatch` modal for a user without `subscriptions_list` and separately with it · When it renders · Then `filters-field-use_zips` and `filters-field-disable_reason` are absent for the first and present for the second, and `canUse('zips')` returns the same answer the sections rendered — both driven by `config.filterCredentials`

#### Scenario: A gated mount still emits exactly once
- Given the search-filters panel mounted for `automatch` as a user with no credentials and the route snapshot `{ zips: '30301', state: 'GA' }` · When the first change detection completes · Then `filtersChanged` has emitted exactly once, carrying `state: 'GA'` and no `zips`

#### Scenario: A customer deep link does not light the admin filter
- Given `ilya-wholesaler` opens `/auto-match?zips=30301` and separately `ilya-admin` opens the same link · When each page loads · Then the wholesaler sees no ZIP chip, the `/subscriptions/all` request carries no `zips` and the URL is rewritten without it, while the admin sees the `30301` chip and `zips=30301` in the request

_Provenance:_ ISTL-7691 · `search-filters.utils.spec.ts`, `filters-more.component.spec.ts`, `search-filters.component.spec.ts` · unit · ISTL-7691 · `ISTL-7691-2.spec.ts` · e2e

### Requirement: AutoMatch, My Tickets and QualityHub write their filters to the URL
The three hosts SHALL no longer opt out of URL sync: applying or removing a filter or a search SHALL write the module-owned keys to the URL with page-owned keys preserved, a reload of that URL SHALL restore the applied filters, chips and request, and `/my-leads` SHALL keep owning its URL exactly as today.

#### Scenario: Picking a State on AutoMatch writes the URL
- Given `ilya-admin` on `/auto-match` · When State = Georgia is picked in the top bar · Then the URL becomes `/auto-match?page=1&state=GA`, exactly one `/subscriptions/all` request fires with `states=GA`, and removing the chip drops `state` from the URL again

#### Scenario: A reload restores the applied filters
- Given the URL `/auto-match?page=1&state=GA` · When the page is reloaded · Then the Georgia chip and the State select show Georgia and the first request carries `states=GA`

#### Scenario: My Tickets and QualityHub write too
- Given `/issues` with Status = New picked and a search `refund` typed, and `/lead-hub` with State = Georgia picked (as `ilya-admin`) · When each applies · Then `/issues` carries `status=new&search=refund` and `/lead-hub` carries `state=GA` in the URL, and reloading each restores the chips and the request

#### Scenario: My leads still owns its URL
- Given `/my-leads` with a filter applied · When the panel applies it · Then the URL does not change (the host keeps `skipUrlSync`)

_Provenance:_ ISTL-7691 · `ISTL-7691-2.spec.ts` · e2e

### Requirement: The panel follows the URL when the browser navigates
After mount the module SHALL re-hydrate whenever the route's query params change and their module-owned part differs from the applied filters (browser back/forward, an in-app link to the same page), replacing — not merging — the applied set in one store write so exactly one `filtersChanged` fires; a change that touches only page-owned keys SHALL be a no-op; and a URL-driven hydration SHALL NOT write the URL back, so Back never creates a new history entry.

#### Scenario: Back restores the previous filters
- Given the panel mounted for `automatch` with `{ state: 'GA' }` applied · When the route's `queryParams` emits `{ state: 'AL' }` and later `{}` · Then `filtersChanged` emits once per change — first carrying `state: 'AL'` and no `GA`, then carrying no `state` at all — and the chips follow

#### Scenario: A page-owned-only change is a no-op
- Given applied `state = GA` on `lead-hub` · When the route's `queryParams` emits `{ state: 'GA', open: 'l1' }` and then `{ state: 'GA', page: '2' }` · Then no `filtersChanged` fires and the store's filters are untouched

#### Scenario: A URL-driven hydration never writes back
- Given a hydration triggered by a `queryParams` change · When the result effect runs `handleRoute` · Then neither `router.navigate` nor `location.replaceState` is called

#### Scenario: The module's own navigation does not echo into a second request
- Given a top-bar filter change that navigated to its own URL · When the route's `queryParams` emits that same URL · Then no additional `filtersChanged` fires — one change, one request, as the living spec already requires

#### Scenario: Browser Back on AutoMatch
- Given `ilya-admin` on `/auto-match` picks State = Georgia and then Alabama · When the browser goes Back and then Forward · Then the chip reads Georgia with one `states=GA` request after Back, Alabama after Forward, and the URL matches each step without extra history entries

#### Scenario: Browser Back on the lead feed
- Given `/leads` where the user picks State = Alabama and then Alaska · When the browser goes Back · Then the Alabama chip is restored and exactly one leads request fires — the shared change leaves `/leads` working

_Provenance:_ ISTL-7691 · `search-filters.component.spec.ts` · unit · ISTL-7691 · `ISTL-7691-2.spec.ts` · e2e

### Requirement: Page navigations on a URL-synced host keep the filter query
A host page that writes its own query params (QualityHub's `page` and `open`) SHALL merge them into the current URL instead of replacing it, so paging or closing the lead editor never drops the applied filters from the URL nor from the list.

#### Scenario: Closing the lead editor keeps the filters
- Given `/lead-hub?state=GA` as `ilya-admin` with a lead opened from the list (`open=<id>` in the URL) · When the editor is closed · Then the URL reads `?state=GA&page=1` with no `open`, the Georgia chip is still applied and no extra `/leads/admin` request fires

#### Scenario: Paging keeps the filters
- Given `/lead-hub?state=GA` with more than one page of results · When page 2 is chosen · Then the URL reads `?state=GA&page=2` and the chip and the State select are unchanged

_Provenance:_ ISTL-7691 · verify · `/lead-hub?state=GA` (paging and the lead editor need shared hub data)

### Requirement: Switching ZIP mode on AutoMatch asks for confirmation
When the entity config carries `zipsModeConfirm`, ticking or unticking the Use ZIPs chip while the side being left holds a value (State/County on the way in, ZIPs on the way out — as before the redesign) SHALL open the confirm dialog (`Switch to ZIP codes?` on the way in, `Switch back to States?` on the way out, both with a Cancel button); a switch with nothing to leave behind SHALL apply at once; Cancel SHALL revert the chip and leave the draft untouched, confirming SHALL apply the switch; entities without the config SHALL never see a dialog.

#### Scenario: Turning Use ZIPs on asks first
- Given the `automatch` modal with a draft holding `state = [GA]` · When the user ticks Use ZIPs · Then a dialog with the title `Switch to ZIP codes?` and a Cancel button opens and the draft still has no `use_zips`

#### Scenario: Cancel reverts the chip
- Given that dialog open · When Cancel is pressed · Then the Use ZIPs chip reads unticked, the draft's `use_zips` is `null`, the State section is still rendered and no filter choice is reported

#### Scenario: Confirming applies the switch
- Given that dialog open · When the confirm button is pressed · Then the draft is in ZIP mode, the ZIP input is rendered and the State and County sections are hidden

#### Scenario: Turning Use ZIPs off asks too
- Given the modal in ZIP mode with `zips = '30301'` · When the user unticks Use ZIPs · Then a dialog titled `Switch back to States?` opens; confirming nulls `zips`, cancelling keeps ZIP mode and the ZIP input

#### Scenario: A switch with nothing to leave behind asks nothing
- Given the `automatch` modal with no State, County or ZIPs drafted · When the user ticks Use ZIPs · Then no dialog opens and the draft is in ZIP mode at once

#### Scenario: Other entities never see the dialog
- Given the `leads` modal · When any chip toggles · Then no dialog opens and the draft updates immediately, as today

#### Scenario: Admin round trip with Cancel and confirm
- Given `ilya-admin` on `/auto-match` with the modal open and State = Georgia drafted · When Use ZIPs is ticked and the dialog cancelled, then ticked again and confirmed · Then after Cancel the State section is still there, after confirm the ZIP input appears, and the on-dialog says the states and counties are kept until the user switches back, and the off-dialog text and Cancel button match the pre-redesign ones

_Provenance:_ ISTL-7691 · `filters-more.component.spec.ts` · unit · ISTL-7691 · `ISTL-7691-2.spec.ts` · e2e

### Requirement: AutoMatch Status is offered in All filters at every width
The AutoMatch More Filters modal SHALL render the Status section (Active / Not active) at every viewport width, sharing the `activity` value with the top-bar Status select exactly as My Tickets duplicates its quick-bar filters; the leads modal's phone-only Status copy SHALL stay phone-only.

#### Scenario: Status renders on desktop
- Given the `automatch` modal at a desktop width (`isMobile()` false) · When it renders · Then `filters-field-activity` is present with the Active and Not active chips, while the `leads` modal at the same width still renders no `filters-field-status`

#### Scenario: Top bar and modal share Status
- Given Status = Not active picked in the AutoMatch top bar · When the modal opens · Then Not active is ticked in its Status section, and unticking it there and pressing Show results clears the top-bar select

#### Scenario: Status under County at 1440
- Given `ilya-admin` on `/auto-match` at 1440 · When All filters opens · Then the left column reads Use ZIPs, State, County (once a state is picked), Status, and at 375 the section set is unchanged from today

_Provenance:_ ISTL-7691 · `filters-more.component.spec.ts`, `search-filters.store.spec.ts` · unit · ISTL-7691 · `ISTL-7691-2.spec.ts` · e2e

### Requirement: My Tickets offers no Rate comment filter
The Rate comment filter removed by ISTL-7687 SHALL not exist in the My Tickets panel: no modal section, no option list, no form control, no `user_comment` in the mapped request, and a `?user_comment=true` deep link SHALL be ignored.

#### Scenario: A Rate comment deep link is ignored
- Given the panel mounted for `issues` as a user holding `issues_list` with the route snapshot `{ user_comment: 'true', status: 'new' }` · When the first change detection completes · Then the single `filtersChanged` emission carries `status` and no `user_comment`, and no chip renders for it

#### Scenario: The mapper no longer knows the key
- Given the module snapshot `{ status: 'new', user_comment: 'true' }` · When `toIssueFilters` maps it · Then the result has no `user_comment` property at all

#### Scenario: Support modal without Rate comment
- Given `ilya-admin` on `/issues` at 1440 · When All filters opens · Then the sections are Product Category, Unread, Status, Autorefund and Tags — no Rate comment section and no `filters-field-user_comment`

_Provenance:_ ISTL-7691 · `search-filters.component.spec.ts`, `issues-filters.utils.spec.ts` · unit · ISTL-7691 · `ISTL-7691-2.spec.ts` · e2e

### Requirement: State is the canonical deep-link key on every host
`state` SHALL be the only query key the module reads and writes for the State filter on every host; a `states=` param SHALL be a plain unknown key everywhere (never a filter, never a chip), the module SHALL rewrite the URL without it, and the only deep-link alias kept is Lead Hub's `provider → providers`, whose producer is the provider admin page.

#### Scenario: A plural states key is not a filter
- Given the `automatch` and separately the `lead-hub` config · When `{ states: 'GA' }` hydrates · Then the result holds neither `state` nor `states`, and `{ state: 'GA' }` hydrates to `state = 'GA'` on both

#### Scenario: QualityHub state deep link filters
- Given `ilya-admin` opens `/lead-hub?state=GA` · When the page loads · Then the Georgia chip renders, the State select shows Georgia and the first `/leads/admin` request carries `state=GA`

#### Scenario: A states deep link is ignored on both hosts
- Given `ilya-admin` opens `/auto-match?states=GA` and separately `/lead-hub?states=GA` · When each page loads · Then no State chip renders, the first request carries no state filter and the URL is rewritten without `states`

_Provenance:_ ISTL-7691 · `search-filters.utils.spec.ts` · unit · ISTL-7691 · `ISTL-7691-2.spec.ts` · e2e

### Requirement: Year built filter section
The LeadFeed More Filters modal SHALL render a Year built section as the right column's item directly after Years of ownership and before Occupancy, built from the `year` lead param that the backend exposes as a filter (`filter: true`, `utils/leadParams.js:97` on dev), with the same section title/icon markup and the same `app-filters-range` bucket slider (placeholders `Min year` / `Max year`), writing the `lead_details[year]` form control; the section SHALL stay absent when the enums cache carries no `year` param or one with `filter: false`; the orders (MyCRM) modal SHALL keep its chip-group Year built unchanged.

_Was: «once the backend exposes it as a filter (`filter: true` — the BE-ask of this ticket; today it is `filter: false`)»._

#### Scenario: Секція рендериться, коли year є фільтром
- Given the enums cache holds `owned_years` (`filter: true`) and `year` (`filter: true`, the 8-bucket enum) · When the leads modal renders · Then `filters-field-year` is present, it is the next `filters-more__section` sibling after `filters-field-owned_years`, its slider receives `mode="bucket"`, `fieldLabel="Year built"`, `groupKey="range:year"`, placeholders `Min year` / `Max year`, and `form.controls['lead_details[year]']` exists

#### Scenario: Відсутня без year-фільтра в enums-кеші
- Given an enums cache whose `year` param is `filter: false`, or with no `year` param at all · When the leads modal renders · Then no `filters-field-year` section exists and no `lead_details[year]` control is registered, while Years of ownership still renders

#### Scenario: Модалка замовлень без змін
- Given the store configured for entity `orders` · When the modal renders · Then `filters-field-year_built` (chip group) renders as today and no `filters-field-year` range section exists

#### Scenario: Під Years of ownership у тому ж стилі
- Given `/leads` at 1440px with More Filters open on the real enums · When the right column renders · Then the Year built section follows Years of ownership with the same title row (icon + 12px title), the same 44px Min/Max fields with `to` separator, the same red dual-handle track, and the only visible difference is the labeled ticks of the mockup

_Provenance:_ ISTL-7787 · `filters-more.component.spec.ts` · unit · ISTL-7787 · verify · mockup 34081, running app `/leads` More Filters 1440px + 375px · ISTL-7787 · verify · running app `http://localhost:4205/leads` @ mockup 34081, 1440px

### Requirement: Year built scale stops
The Year built slider SHALL expose nine stops `<1900 · 1900 · 1950 · 1970 · 1980 · 1990 · 2000 · 2010 · 2010+` — the eight backend buckets read with an open-start first bucket and an open-end last bucket — captioned `<1900` and `2010+` at the ends, with the seven interior boundaries labeled under their tick marks and no thousands separators anywhere, while the other range sections SHALL show no tick labels.

#### Scenario: Open-edge parsing of the year enum
- Given the `year` enum options passed through `withOpenEdges` · When the bucket scale is built · Then `floor` is 1900, `ceiling` is 2010, `openStartIndex` is 0, `openIndex` is 7, `starts` is `[1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010]`, `ends` is `[1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010]`, and the options' `value` is still the backend string (`1800-1900`, `2010-2025`)

#### Scenario: Captions and tick labels
- Given the slider rendered with the year buckets and `tickLabels` on · When it renders · Then the bound captions read `<1900` and `2010+`, exactly seven tick labels read `1900 1950 1970 1980 1990 2000 2010` in order, and the number inputs carry `min=1900` / `max=2010`

#### Scenario: Other range sections keep unlabeled ticks
- Given the slider rendered with the owned_years buckets (`tickLabels` default) · When it renders · Then tick marks render but no `filters-range-tick-labels` container exists and the captions still read `0` and `50+`

#### Scenario: Slider matches the mockup
- Given `/leads` More Filters open at 1440px · When the Year built slider renders · Then captions, labeled ticks, handle size and track color match attachment 34081 and Years of ownership above it is pixel-unchanged

_Provenance:_ ISTL-7787 · `filters-range.utils.spec.ts` · unit · ISTL-7787 · `filters-range.component.spec.ts` · unit · ISTL-7787 · verify · mockup 34081

### Requirement: Year built behaves like Years of ownership
The Year built inputs and handles SHALL follow the bucket slider's deployed rules: handles walk the boundary axis and a handle released on an interior boundary excludes the edge bucket; typing is key by key and every keystroke is kept as typed; on blur a typed value snaps to the outer edge of the bucket it falls in; a typed Min inside the bucket above the floor narrows the filter from that bucket (Min `1920` → from `1900-1950`), while a typed Max inside the last finite bucket snaps onto the ceiling and means «no upper limit» (Max `2005` → through `2010-2025`, the Max field empty, the max handle on `2010+`) — the same rule by which Years of ownership / Lot size / Square footage include `50+` / `20+` / `5000+` for a typed Max that snaps onto their ceiling; a typed Min at or below the floor, or a typed Max at or above the ceiling, parks that side (no constraint, open bucket included, field cleared); a typed Min at or above the ceiling clamps to the ceiling and selects the last bucket alone (`2010-2025`, field `2010`), and a typed Max at or below the floor clamps to the floor and selects the first bucket alone (`1800-1900`, field `1900`); clearing one field parks only that side and keeps the other side's committed boundary; a handle on an open edge leaves its field empty while an interior stop shows its number; a typed commit keeps the side the user did not edit on its committed boundary; min/max swap on blur, the swapped pair snapping by the same rules.

_Was: a typed Max inside the last finite bucket narrowed the filter to that bucket's finite edge — `Рік усередині крайнього відра звужує фільтр`: Max `2005` alone emitted up to `2000-2010` without `2010-2025` (fix #918, `267fd697f`; Years of ownership Max 45 → without `50+`); `Обмін місцями на blur`: Min `2005` / Max `1975` swapped to Min `1970` / Max `2010` and emitted `1970-1980 … 2000-2010` without the open bucket. The lower side is unchanged (Min `1920` still narrows, Natalia 2026-10-16)._

#### Scenario: Внутрішня межа виключає крайнє відро
- Given the year slider with nothing selected · When the max handle is released on boundary 7 · Then the control emits the seven buckets `1800-1900 … 2000-2010` (no `2010-2025`), each tagged `groupKey range:year`, and the Max field reads `2010`; and when the min handle is released on boundary 1 the emission starts at `1900-1950` and the Min field reads `1900`

#### Scenario: Набрані значення прилипають до стопів
- Given the year slider · When the user types Min `1960` and Max `1995` and blurs · Then the fields read `1950` and `2000` and the emission is `1950-1970;1970-1980;1980-1990;1990-2000`

#### Scenario: Набір по одній цифрі
- Given the year slider · When the user types `1920` into Min one key at a time and blurs · Then the field showed `1`, `19`, `192`, `1920` after each key and the emission is from `1900-1950` up, without `1800-1900`; typing `1980` into Max the same way shows `1980` and emits up to `1970-1980`

#### Scenario: Рік усередині крайнього відра звужує фільтр
- Given the year slider · When Min `1920` alone is typed · Then the emission starts at `1900-1950`; Min `1920` + Max `1980` emits `1900-1950;1950-1970;1970-1980`; Max `2005` alone emits `null` (no filter — the Max field empty, the max handle on boundary 8); Min `1950` + Max `2005` emits `1950-1970;1970-1980;1980-1990;1990-2000;2000-2010;2010-2025` with the chip `Year built: 1950 - 2010+`; and Min `1950` + Max `2010` still emits through `2010-2025` (a typed value on the ceiling is no limit)

#### Scenario: Мін на стелі і макс на підлозі
- Given the year slider with nothing selected · When the user types Min `2024` alone and blurs · Then the Min field reads `2010` (clamped in place, not cleared), the min handle sits on boundary 7, the emission is exactly `2010-2025` and the chip reads `Year built: 2010+`; and when, on a fresh slider, Max `1850` alone is typed and blurred, the Max field reads `1900`, the max handle sits on boundary 1, the emission is exactly `1800-1900` and the chip reads `Year built: <1900`

#### Scenario: Очищення одного поля паркує лише його сторону
- Given Min `1950` + Max `1980` typed and blurred (emission `1950-1970;1970-1980`) · When the user clears the Min field (empty string) and blurs · Then the Min field is empty, the min handle sits on boundary 0, the Max field still reads `1980`, the emission is `1800-1900;1900-1950;1950-1970;1970-1980` (the open start bucket included, the max boundary kept) and the chip reads `Year built: <1900 - 1980`

#### Scenario: Незавершене 19 паркує Min на відкритому краї
- Given the year slider · When the user leaves Min on `19` and blurs · Then the Min field is empty and the control emits `null`

#### Scenario: Набране крайнє значення включає відкрите відро
- Given the year slider · When the user types Min `1900` and Max `1980` and blurs · Then the emission starts at `1800-1900`, the same rule by which a typed Max `50` on Years of ownership includes `50+`; and Min `1900` typed alone emits `null` (user — r1 certify gate: «Як Years of ownership»)

#### Scenario: Набране значення не чіпає нередаговану сторону
- Given the min handle on boundary 1 · When Max `1990` is typed and blurred · Then the emission is `1900-1950;1950-1970;1970-1980;1980-1990` and the Min field still reads `1900`; given the max handle on boundary 7, typing Min `1950` keeps `2010-2025` excluded; on Years of ownership with the max handle one stop left of `50+`, typing Min `2` keeps `50+` excluded

#### Scenario: Ручка на відкритому краї лишає поле порожнім
- Given the year slider · When the min handle is released on boundary 1 and then 0 · Then the Min field reads `1900` and then is empty; the max handle on boundary 7 reads `2010`, on 8 it is empty; Years of ownership Max is empty on `50+` and Min reads `0` on its closed edge

#### Scenario: Обмін місцями на blur
- Given Min `2005` and Max `1975` typed · When the second field blurs · Then the fields read Min `1970` / Max empty (the swapped Max `2005` snaps onto the ceiling and means no upper limit — the max handle on boundary 8) and the emission is `1970-1980;1980-1990;1990-2000;2000-2010;2010-2025`

#### Scenario: Текст для скрінрідера на краях
- Given the year slider · When a handle sits on boundary 0 or 8 · Then its `aria-valuetext` reads `<1900` or `2010+`, never the raw backend span

_Provenance:_ ISTL-7787 · `filters-range.component.spec.ts` · unit · ISTL-7787 · `filters-range.utils.spec.ts` · unit

### Requirement: Year built request payload and chip
A Year built selection SHALL reach the leads request as `lead_details[year]` holding the covered backend bucket values semicolon-joined, SHALL count as one active filter, SHALL render as ONE chip `Year built: <range>` whose text is identical whether built by the slider or from a raw saved-filter/deep-link string (`<1900 - 1950`, `1950 - 2010`, `2000 - 2010+`, `<1900`, `2010+`, no thousands separators), SHALL be removable as a whole, SHALL round-trip through the URL and a saved filter, and SHALL be flagged premium in the `filter_applied` analytics event.

_Was: the same contract plus «Live count reacts on dev», a shared-data read on a locally patched BE; the backend side now has its own requirement above and the e2e proof moves from the removed `.claude/e2e/…ISTL-7787.pending.spec.ts` to the company repo._

#### Scenario: Payload тримає значення бекенду
- Given a draft `lead_details[year]` holding the options for `1900-1950` and `1950-1970` · When `filtersToAPI` runs · Then it carries `lead_details[year] = '1900-1950;1950-1970'`

#### Scenario: Сирий рядок дає той самий чіп, що й слайдер
- Given filters `lead_details[year] = '1800-1900;1900-1950'` as a raw string · When the chips build · Then exactly one chip reads `Year built: <1900 - 1950` with `_id` `range:year`; a raw `'2010-2025'` reads `Year built: 2010+`; a raw `'1800-1900'` reads `Year built: <1900`; a raw `'2000-2010;2010-2025'` reads `Year built: 2000 - 2010+`

#### Scenario: Зняття чіпа очищає ключ
- Given filters holding `lead_details[year]` (array or raw string) · When `removeFilter` runs for the `range:year` chip · Then `lead_details[year]` is `null` and no other key changes

#### Scenario: Глибоке посилання і збережений фільтр проходять двері
- Given the query `{ 'lead_details[year]': '1950-1970;1970-1980' }` · When `handleFiltersFromApi` runs · Then the key is kept verbatim as a string and `countActiveFilters` counts it as 1

#### Scenario: Аналітика позначає ключ преміальним
- Given a Year built selection applied · When the `filter_applied` dataLayer event is built · Then `lead_details[year]` appears in `filter_name` with `is_premium` true

_Provenance:_ ISTL-7787 · `search-filters.utils.spec.ts` · unit · ISTL-7787 · `ISTL-7787.spec.ts` · e2e · ISTL-7787 · verify · running app `/leads` live count + `filter_applied` dataLayer · ISTL-7787 · `filters-range.utils.spec.ts` · unit · ISTL-7787 · `UI-LEADFEED-FILTER-04` · e2e

### Requirement: Lead source lists are derived from the enums cache
`SettingsService` SHALL expose the active lead sources from the cached `GET /api/settings/enums` → `lead_sources` in two shapes — `getLeadSourceLabels()`: the distinct `source` labels in backend order; `getLeadSourceOptions()`: one `ILeadSource` per distinct `slug` in backend order, whose `source` is the label, suffixed with ` (<slug>)` only when another slug carries the same label — and SHALL return empty arrays while the cache is cold. The service SHALL NOT expose a `/settings/sources` request.

#### Scenario: Labels are deduplicated in backend order
- Given the enums cache holds `lead_sources` = `[google-ads/null "Google Ads PPC", google-ads/search "Google Ads PPC", facebook/facebook "Facebook", video/video "YouTube Ads", tiktok/tiktok "YouTube Ads", sms/sms "SMS"]` · When `getLeadSourceLabels()` is called · Then it returns exactly `['Google Ads PPC', 'Facebook', 'YouTube Ads', 'SMS']`

#### Scenario: Options are one per slug with shared labels disambiguated
- Given the same cache · When `getLeadSourceOptions()` is called · Then it returns five options whose `slug`/`source` pairs are `google-ads`/`Google Ads PPC`, `facebook`/`Facebook`, `video`/`YouTube Ads (video)`, `tiktok`/`YouTube Ads (tiktok)`, `sms`/`SMS`, in that order

#### Scenario: A label unknown to the FE passes through
- Given the cache additionally holds `pigeon/pigeon "Pigeon Post"` · When `getLeadSourceLabels()` is called · Then `'Pigeon Post'` is its last element (no FE allow-list)

#### Scenario: A cold cache yields empty lists
- Given `getEnumsCache()` is `null` · When either method is called · Then it returns `[]` and does not throw

_Provenance:_ ISTL-7684 · `settings.service.spec.ts` · unit

### Requirement: Source filter options follow the backend lead_sources enum
The More Filters Source section SHALL offer exactly the distinct labels of `enums.lead_sources` (backend order, no duplicates, no retired source) on every entity that has a Source section — leads (LeadFeed) and orders (MyCRM) — and SHALL send a picked source as its label verbatim.

#### Scenario: LeadFeed Source chips are the deduplicated backend labels
- Given a wholesaler on `/leads` and the captured `GET /api/settings/enums` response · When All filters opens · Then the Source section's chip labels equal the distinct `lead_sources[].source` of that response in order (on dev: 7 incl. `SMS`, `Facebook` once) and no chip reads `SMS Marketing` or `Direct e-mail`

#### Scenario: Modal maps the service labels to chip options
- Given `SettingsService.getLeadSourceLabels()` returns `['Zeta', 'SMS']` · When `FiltersMoreComponent` renders for entity `leads` · Then `sources()` is `[{ _id: getOptionId('Zeta'), label: 'Zeta', chipsLabel: 'Zeta', value: 'Zeta' }, { … 'SMS' … }]` — nothing from `shared/classes/sources`

#### Scenario: MyCRM modal shares the Source list
- Given the same wholesaler on `/my-leads` · When All filters opens · Then the Source section's chip labels are the same distinct label set

#### Scenario: A source added on the backend appears without an FE change
- Given `GET /api/settings/enums` is answered with the real payload plus one extra row `{ slug: 'qa-new', part: 'qa', source: 'QA Source', default: false, fpm_friendly: true }` · When All filters opens on `/leads` · Then a `QA Source` chip is rendered; without the extra row it is absent

#### Scenario: A picked source is sent as its exact label
- Given a lead the test seeded with `source: 'SMS'` · When the user ticks `SMS` and applies · Then the `POST /leads/all` body carries `source` holding `SMS` verbatim (not `sms`, not `SMS Marketing`) and the seeded lead is listed; ticking `Facebook` instead does not list it

_Provenance:_ ISTL-7684 · `filters-more.component.spec.ts` · unit · ISTL-7684 · `UI-LEADFEED-FILTER-01` · e2e · ISTL-7684 · `UI-LEADFEED-FILTER-02` · e2e · ISTL-7684 · `UI-MYCRM-FILTER-01` · e2e · ISTL-7684 · e2e-todo · running app `/leads` Source filter request body (exact label)

### Requirement: Year built filter on the deployed backend
With the backend exposing `year` as a filter (`filter: true`, ispeedtolead-be #920 and istl-monorepo #101 on dev since 2026-10-15/16), the LeadFeed SHALL show the Year built section from the live enums cache without any client-side patch, and the feed SHALL honour `lead_details[year]`: a premium user's selection returns only leads whose stored `year` bucket is in the selection, keyed by the exact backend strings `1800-1900 … 2010-2025`.

#### Scenario: Секція рендериться з реального enums-кешу під Years of ownership
- Given the local BE on dev (`GET /api/settings/enums` → `lead_params[field=year].filter === true`) and a logged-in premium user on `/leads` · When All filters opens · Then `filters-field-year` is the next section after `filters-field-owned_years`, titled `Year built`, with `Min year` / `Max year` fields and the same title row and field box as Years of ownership (tick-label row the only difference)

#### Scenario: Дев'ять стопів читаються з реального enum
- Given the same modal · When the Year built slider renders · Then the captions read `<1900` and `2010+` and `filters-range-tick-labels` holds exactly `1900 1950 1970 1980 1990 2000 2010`

#### Scenario: URL, запит і чіп переживають перезавантаження на реальному фіді
- Given the Year built max handle focused · When it moves to boundary 1 (ArrowLeft ×7) and Show results is pressed · Then `POST /leads/all` carries `lead_details[year]=1800-1900` and no other new key, the URL carries the same value, the chip reads `Year built: <1900`, and after a reload the chip is back and the reopened modal shows the max handle on boundary 1 (`aria-valuenow` 1)

#### Scenario: Засіяний лід знаходиться за своїм відром і зникає за протилежним краєм
- Given a lead the test seeded with `form_year = 1800-1900` in WY · When only `<1900` is applied · Then the seeded lead's card is visible in the feed; and when only `2010+` is applied (min handle on boundary 7, payload `2010-2025`) the seeded lead's card is not in the feed

#### Scenario: Рік набирається по одній цифрі і фільтр починається з 1900-1950
- Given the Year built Min field · When the user presses `1`, `9`, `2`, `0` in sequence, blurs and presses Show results · Then the field reads `1920` after the last key, the request's `lead_details[year]` starts at `1900-1950` and does not contain `1800-1900`, and the chip reads `Year built: 1900 - 2010+`

#### Scenario: Відро 2010+ після міграції, на моку
- Given the feed's search response mocked in the browser (`page.route`) as after `migrateLegacyYearBucket.js --apply`: a lead whose `year` is `2010-2025` · When only `2010+` is applied · Then the request carries `lead_details[year]=2010-2025` and the mocked lead's card is shown; no read or write of shared dev data (the dev `--apply` itself is asked of Vladimir after the ticket is done)

_Provenance:_ ISTL-7787 · `UI-LEADFEED-FILTER-04` · e2e · ISTL-7787 · `UI-LEADFEED-FILTER-05` · e2e · ISTL-7787 · `UI-LEADFEED-FILTER-06` · e2e · ISTL-7787 · verify · running app `/leads`, FE mock: `page.route` on the leads search request returns one lead with `year` `2010-2025`

### Requirement: The provider option list is fetched once per session
The search-filters module SHALL serve the admin Providers section from a session-scoped provider cache: the first consumer triggers one `GET /providers/all` (limit 10000), concurrent consumers share that in-flight request, later consumers read the replayed list without a new request, a failed fetch yields an empty list to its callers without being cached so the next consumer retries, and logout or a provider write (create / update / remove / withdraw / API key) clears the cache.

#### Scenario: Concurrent consumers share one request
- Given no provider list cached · When two callers subscribe to the cached list before the response lands · Then exactly one `GET /providers/all` request is made with `limit=10000`, and both callers receive the same `docs` array

#### Scenario: A later consumer reads the cache
- Given the cached list resolved once · When a new caller subscribes · Then it receives the list synchronously and no further request is made

#### Scenario: A failed fetch is not cached
- Given the first request errors · When its callers resolve and a new caller subscribes · Then the first callers received an empty list and the new caller triggers a fresh `GET /providers/all`

#### Scenario: Logout clears the provider cache
- Given the cached list resolved once · When `LogoutService.clearSession()` runs · Then `ProvidersService.clearCache()` is called once and the next `getAllCached()` issues a new `GET /providers/all`

#### Scenario: A provider write invalidates the cache
- Given the cached list resolved once · When `create` / `update` / `remove` / `updateWithdraw` / `generateApiKey` succeeds · Then the next `getAllCached()` issues a new `GET /providers/all` · And given the write fails (500) · Then the cache is kept and no new GET is made

#### Scenario: The modal reads the cache only for leads_list holders
- Given a user with the `leads_list` credential · When the More Filters component initialises · Then the cached provider list is requested once and the Providers options reflect it · And given a user without `leads_list` · Then the cached list is never requested

#### Scenario: Re-entering /leads issues no provider request
- Given `ilya-admin` on `/leads` with More Filters opened once · When the user navigates to `/my-leads` and back to `/leads` and opens More Filters · Then no second `/providers/all` request is made and the Providers section lists the same options

#### Scenario: Provider search still filters the list
- Given `ilya-admin` with the Providers section rendered from the cache · When the user types the first option's own name into the Providers search · Then the options shrink to those containing the typed text and that option remains

#### Scenario: Wholesaler never requests providers
- Given `ilya-wholesaler` (no `leads_list`) · When `/leads` loads and More Filters opens · Then no `/providers/all` request is made and no Providers section exists

#### Scenario: The provider list response size is recorded
- Given `ilya-admin` on `/leads` with a clean cache · When More Filters opens and `/providers/all` answers · Then its transfer and decoded size are recorded in verify.md and the ticket, and a size of hundreds of KB names a BE ticket

_Provenance:_ ISTL-7706 · `filters-more.component.spec.ts` · unit · ISTL-7706 · `logout.service.spec.ts` · unit · ISTL-7706 · `providers.service.spec.ts` · unit · ISTL-7706 · `UI-LEADFEED-FILTER-01` · e2e · ISTL-7706 · `UI-LEADFEED-PERF-01` · e2e · ISTL-7706 · `UI-LEADFEED-PERF-02` · e2e · ISTL-7706 · check · Playwright response capture of `/providers/all` on admin `/leads`
