# Capability: Orders List Filters
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Year built filter availability on orders
The "Year built" filter SHALL render as a multi-select chip-group section inside the orders More Filters modal, among the MyCRM-specific sections, only for entity `orders`; the leads modal SHALL have no Year built section.

#### Scenario: Chip-group section on orders
- Given the orders More Filters modal
- When it renders
- Then a Year built section (`data-testid="filters-field-year_built"`) renders as a chip group in the schema-configured position, and no `app-stl-select` year-built control exists

#### Scenario: Absent on leads
- Given the `/leads` More Filters modal
- When it renders
- Then no Year built section exists

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` More Filters modal (Certify skipped — no unit spec)

### Requirement: Year built filter options
The "Year built" chip group SHALL present exactly the 8 buckets from `YEAR_BUILT_FILTER_OPTIONS`, in order, with the literal labels (`before 1900` first, `2010-2025` last — never `after 2010`), independent of the leadParam A/B wording flag, both on the chips and on the selected-filter chip.

#### Scenario: Eight chips, literal labels
- Given the Year built section
- When it renders
- Then 8 chips show values `1800-1900 … 2010-2025` in order, the first labeled `before 1900` and the last `2010-2025`

#### Scenario: Selected chip stays literal
- Given `2010-2025` selected and applied
- When the selected-filters row renders
- Then its chip shows `2010-2025`, not `after 2010`

#### Scenario: Leads year-of-construction labels unaffected
- Given the shared leadParam A/B wording map
- When the orders filter is used
- Then the leads year-of-construction filter (and lead-detail table) still show `after 2010` — leads behavior is unchanged

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` More Filters modal (Certify skipped — no unit spec)

### Requirement: Year built multi-select behavior
The "Year built" chips SHALL toggle independently, holding the selected buckets under the `year_built` key; while the modal is open the selection is a DRAFT that reaches the orders request only when "Show results" promotes it (the ISTL-7405 deferred-apply model), and deselecting all chips removes the key.

#### Scenario: Draft until applied
- Given the open orders modal
- When the user ticks `1900-1950` and `1950-1970`
- Then no orders list request fires; after "Show results" the request carries both buckets under `year_built`

#### Scenario: Deselecting all removes the key
- Given one selected bucket in the draft
- When it is deselected and the draft applied
- Then `year_built` is absent from the request

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` More Filters modal (Certify skipped — no unit spec)

### Requirement: Year built query serialization and round-trip
The orders service SHALL send the selected buckets as a comma-separated `year_built` query param on the orders requests, and a bookmarked URL SHALL restore the selection.

#### Scenario: Request serializes comma-joined
- Given `year_built` holds `1980-1990` and `1990-2000`
- When the orders list request is built
- Then it carries `year_built=1980-1990,1990-2000` (combining with any other active filter params, 200 OK)

#### Scenario: Restored from URL
- Given a URL query `year_built=1900-1950,1950-1970`
- When the orders page initializes
- Then the "Year built" selection is restored to those buckets

_Provenance:_ ISTL-7331 · verify · orders filter panel (Certify skipped — no unit spec)

### Requirement: Year built filter icon
The Year built section title SHALL carry the section icon from the More Filters icon set, matching the style and size of the sibling modal sections.

#### Scenario: Section icon shown
- Given the Year built section
- When it renders
- Then its title row shows the modal-set icon at the same size as sibling sections

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` More Filters modal (Certify skipped — no unit spec)

### Requirement: Orders filter panel reuses the search-filters design
The `/my-leads` page SHALL render the search-filters module instead of the legacy leads-filters panel: a top bar with State, Status and Contract status selects plus a "More Filters" button on desktop, only Status remaining in the bar on mobile, with the selected-filter chips row and sticky compact bar carried over.

#### Scenario: Desktop top bar
- Given `/my-leads` at 1440px
- When the page renders
- Then the top bar shows State, Status and Contract status selects and a "More Filters" button, matching the post-ISTL-7405 LeadFeed bar, and no legacy `app-leads-filters` markup exists

#### Scenario: Mobile bar keeps only Status
- Given `/my-leads` at 375px
- When the bar renders
- Then Status is the only select in the bar; State and Contract status are reachable inside the More Filters modal

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` @1440/375 vs `/leads` (Certify skipped — no unit spec)

### Requirement: Orders More Filters modal section set
The orders More Filters modal SHALL render exactly the MyCRM filter set as inline multi-select chip groups, bucket ranges and a date range — shared lead_params groups (Listing status, Selling urgency, Seller owner/agent, Seller motivation, Occupancy, Property type, Bedrooms, Bathrooms, Repair scope), ranges (Square footage, Lot size, Years of ownership), Source, DealPredictor Score, MyCRM-specific (Status, Contract status, Refund Status, Year built, date range over date_created) and an admin block (Type, Has Dead Deal Comment, Has Rating, Has Feedback, Providers, Warm transfer — one single-select chip group) — with no dropdown except the pre-existing admin Providers search select, no County, no Lead price, and no premium block or paywall blur.

_Was: the admin block ended with Providers; no Warm transfer section._

#### Scenario: Schema resolves the orders section set
- Given the section schema for entity `orders`
- When sections are resolved
- Then they contain exactly the set above in the configured column order, and none of County, Lead price, Visible, Show resurrected, Published, Refund Sold Out

#### Scenario: Leads section set is unchanged
- Given the section schema for entity `leads`
- When sections are resolved
- Then they reproduce today's `/leads` modal exactly (same keys, order, icons, `lot_size_range` payload key)

#### Scenario: Modal matches the LeadFeed design
- Given the orders modal at 1440/768/375
- When it renders
- Then layout, sticky header/footer, 2-column desktop/tablet grid, single-column mobile sheet, chips and ranges match the post-ISTL-7405 `/leads` modal, and no filter renders as a dropdown

#### Scenario: Секція Warm transfer в адмін-блоці
- Given адмін на `/my-leads` · When All filters · Then після Providers є секція «Warm transfer» з однією групою з 22 чіпів (In progress · 8 outcome · Skipped · 12 причин, остання — «AutoConnect call on this lead»), single-select, без dropdown; Given покупець · Then секції нема

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` More Filters @1440/768/375 (Certify skipped — no unit spec) · ISTL-7895 · `UI-AUTOMATCH-FILTER-01` · e2e

### Requirement: Orders request payload is unchanged by the redesign
A given filter selection on `/my-leads` SHALL produce the same `/orders` query params as before the redesign — in particular Lot size as semicolon-joined `lead_details[lot_size]` (never `lot_size_range`), the date range as `date_start`/`date_end`, and `jv_statuses`/`year_built` comma-joined.

#### Scenario: Lot size keeps its orders key
- Given a Lot size bucket selection with entity `orders`
- When the API snapshot is built
- Then it carries `lead_details[lot_size]` with the semicolon-joined buckets and no `lot_size_range` key

#### Scenario: Same selection, same request
- Given a selection expressible in the legacy panel (state + status + a contract status + a lead_details param)
- When the orders request fires
- Then its query params equal the legacy panel's request for that selection

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` network capture (Certify skipped — no unit spec)

### Requirement: No lead-only params reach /orders
The orders filter state SHALL start from empty defaults — no `published`, `visible`, `date_published_start/end` (including the admin 60-day window), `unbought`, `unholded` or `lot_size_range` — and no such key SHALL ever appear in an `/orders` request.

#### Scenario: Orders defaults are clean
- Given the store configured for entity `orders` with an admin user
- When default filters are computed
- Then they contain none of the lead-only keys and no publish-date window

#### Scenario: Lead-only keys absent from requests
- Given filters applied on `/my-leads`
- When any `/orders` request fires (list, probe, pagination)
- Then no lead-only param is present

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` network capture incl. probe + pagination (Certify skipped — no unit spec)

### Requirement: Orders bottom bar hides the lead-only toggles
The `/my-leads` bottom bar SHALL render neither the "Show 0-order leads only" (`unbought`) nor the 'Hide "on hold" and "sold out"' (`unholded`) toggle — they are LeadFeed-only controls — so no MyCRM interaction can trigger the `show_unholded` profile write (`PATCH /api/users/{id}`). `/my-leads` is the only host that hides every toggle key; the DOM-level consequence of an empty toggle map is contracted in the `search-filters` capability.

#### Scenario: Toggles absent on MyCRM
- Given `/my-leads` renders with a resolved orders list
- When the bottom bar renders
- Then no toggle control exists in it and no `search-filters-bottom__toggles` container is present in the DOM

#### Scenario: No profile write from MyCRM
- Given a user on `/my-leads` interacting with the filter bar
- When any bar interaction happens
- Then no `PATCH /api/users/{id}` carrying `show_unholded` fires (the only writer was the removed toggle)

#### Scenario: Bar keeps its metrics without the toggles
- Given the `/my-leads` bottom bar at 1440 and 375
- When it renders without the toggles
- Then the bar's height and alignment stay driven by the same elements as on `/leads` (the 40px sort select and the counter's reserved width), with no ghost row or extra flex gap where the toggles container used to be

#### Scenario: Other hosts keep their toggles
- Given `/leads` (and likewise `/get-leads`, `/bookmarks`, `homepage2` and the leadfeed-frame, the other five `filters-bottom` mount points)
- When the bottom bar renders
- Then their toggles render with their labels as before and toggling `unholded` on `/leads` still persists `show_unholded`

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` @1440/375 + `/leads` + `/get-leads` regression (Certify skipped — no unit spec)

### Requirement: Filters do not leak between /leads and /my-leads
`/my-leads` SHALL use its own filter-store instance, so selections made on one page never appear on the other, in either navigation direction.

#### Scenario: Orders instance is separate and clean
- Given a component provided with its own `SearchFiltersStore` while the root instance holds lead filters
- When the provided instance is read
- Then it holds no filters from the root instance

#### Scenario: Cross-navigation stays clean
- Given filters selected on `/leads`
- When the user navigates to `/my-leads` and back
- Then `/my-leads` shows no lead selections and `/leads` restores only what its own URL carries

_Provenance:_ ISTL-7443 · verify · running app `/leads` ↔ `/my-leads` round-trip (Certify skipped — no unit spec)

### Requirement: Chips label MyCRM values with human labels
Selected-filter chips for `jv_statuses`, `refund_status`, `order_type`, `has_rating`, `has_feedback` and `warm_transfer` SHALL show human-readable labels (e.g. `contract_signed` → its JvStatuses title, `'null'` refund status → `None`, `has_rating: true` → `Has Rating`, `needs_review` → `Needs review`, `buyer_missed` → `Client didn't answer`, `program_not_ready` → `Program has no Callr number`, `in_progress` → `In progress`) — never raw values — including when the value arrives as a raw deep-linked string.

_Was: the list ended with `has_feedback`._

#### Scenario: Raw values resolve through the label table
- Given raw stored values `jv_statuses='contract_signed'`, `refund_status='null'`, `has_rating='true'`
- When the chips row builds
- Then the chips read the human labels and none shows the raw token

#### Scenario: Unknown value never blanks
- Given a value missing from the table
- When the chip builds
- Then it falls back to the prettified raw value (existing fallback preserved)

#### Scenario: Чіп WT з людським лейблом
- Given `/my-leads?warm_transfer=buyer_missed` · When рядок чіпів будується · Then чіп «Client didn't answer», не `buyer_missed`; Given `?warm_transfer=program_not_ready` · Then «Program has no Callr number»; Given `?warm_transfer=outside_calling_window` · Then «Outside calling hours»

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` selected-filter chips row (Certify skipped — no unit spec) · ISTL-7895 · `UI-AUTOMATCH-FILTER-01` · e2e

### Requirement: Orders modal footer shows a live result count
The orders modal footer SHALL show two actions — "Reset all filters", enabled whenever at least one filter is selected regardless of the result count, and "Show {N} results" with N the live, debounced orders match count for the draft selection — and no "Save filters" button; with nothing selected both buttons are disabled and the label reads "Show results" with no number. For a personal account N SHALL come from exactly one `GET /orders/count` per debounced draft, carrying the same filter params the list request carries (the user-timezone shift of `date_start`/`date_end`, nulls dropped, the trimmed `search`, the page-owned `user`/`category`/`is_archived`/`hide_refunded` scoping) and no `page`/`limit`/sort, with no one-document `/orders/all` request — EXCEPT in three cases where N SHALL still come from the orders list request's `totalDocs` with `limit=1`, because the count route would disagree with the list: a company account is active (the count does not run under the company owner the way the list does), the sort is DealPredictor (`predictor_contract_score`: the list adds `predictor_rate_number ≠ null`, the count does not), or the user holds `orders_list` and the draft carries a non-empty search (the list matches tags, the count only text); a search without `orders_list` stays on the count. In every case N SHALL equal the `totalDocs` the orders list returns once the draft is applied. "Show results" is disabled when the draft matches nothing or when there is no promotable change; a failed probe of either kind leaves the label countless.

_Was: N was sourced from the orders list request's `totalDocs` through a `limit-1` probe for every account ("no dedicated count endpoint"), and the FE's `getCount` did not apply the timezone shift the list applies to date ranges._

#### Scenario: Probe maps totalDocs
- Given an open modal with a draft edit under a company account, a DealPredictor sort or an `orders_list` search · When the one-document list probe resolves with `totalDocs = 112452` · Then the primary button reads "Show 112,452 results"

#### Scenario: Count request maps the number
- Given a personal account with an open modal and a draft edit · When `GET /orders/count` resolves with `112452` · Then `OrdersService.getCount` was called once with the draft's request filters and search, no `getAll(…, limit 1)` was called, and the primary button reads "Show 112,452 results"

#### Scenario: Personal account fires one count request and no one-document list
- Given `autotest+wholesaler` on `/my-leads` with More Filters open · When a filter chip (Listing status › Listed) is ticked · Then after the debounce exactly one `GET /orders/count` fires and no `GET /orders/all?…limit=1`; the button shows the count's number, or the empty-result message when it is 0

#### Scenario: The footer number matches the applied list
- Given the same draft counted (N from `GET /orders/count`, or the empty-result message for 0) · When the user clicks "Show {N} results" · Then the modal closes, the orders list reloads with the tick and its `GET /orders/all` response carries `totalDocs` equal to N (0 when the message was shown)

#### Scenario: Company account keeps the list probe
- Given `UserStore.company()` set (the page's `company()` holds an id) · When the draft probe fires · Then `OrdersService.getAll(1, sort, requestFilters, search, 1)` is called, `getCount` never, and its `totalDocs` becomes the draft count

#### Scenario: DealPredictor sort keeps the list probe
- Given a personal account whose page sort is `{ field: 'predictor_contract_score', value: 'desc' }` · When the draft probe fires · Then `OrdersService.getAll(1, that sort, requestFilters, search, 1)` is called once, `getCount` never, and `totalDocs` 177 becomes the draft count

#### Scenario: DealPredictor footer matches the applied list
- Given `ilya-admin` on `/my-leads` sorted by DealPredictor (177 of their 226 orders carry `predictor_rate_number`) with More Filters open · When a filter is ticked and then applied · Then the probe is one `GET /orders/all?…limit=1` and no `GET /orders/count`, and the footer's N equals the `totalDocs` of the list response after Apply (not the 226 the count route would answer)

#### Scenario: An orders_list search keeps the list probe
- Given a personal account with the `orders_list` credential and the store's search set to `'smith'` (the draft carries `store.search()`) · When the draft probe fires · Then `OrdersService.getAll(1, sort, requestFilters, 'smith', 1)` is called once and `getCount` never

#### Scenario: An orders_list draft without a search is counted
- Given a personal account with the `orders_list` credential and a draft with no search · When the draft probe fires · Then `OrdersService.getCount(requestFilters, null, { shiftDates: true })` is called once and `getAll` never

#### Scenario: A search without orders_list is counted
- Given a personal account without `orders_list` and the store's search set to `'smith'` · When the draft probe fires · Then `OrdersService.getCount(requestFilters, 'smith', { shiftDates: true })` is called once and `getAll` never · And given the search is whitespace only (`'   '`) · Then `getCount` is called with a null search and `getAll` never

#### Scenario: Date range counts in the user's timezone
- Given a user whose `timezone` is `EST` and filters `{ date_start: <ms>, date_end: <ms> }` · When `getCount(filters, null, { shiftDates: true })` (the /my-leads probe's opt-in) and `getAll` are called with the same filters · Then both requests carry identical `date_start`/`date_end` params (shifted by `dateTimezone`), and with `timezone` null both carry the raw ms; a `getCount` call without `shiftDates` (the admin dashboard's) sends the raw ms

#### Scenario: Count params mirror the list params
- Given filters with a null value, a bucket string and a padded search `'  smith '` · When `getCount` is called · Then the null key is absent, the bucket value is sent as-is, `search=smith`, and no `page`, `limit`, `sortField` or `sortValue` param is present

#### Scenario: A failed count leaves the label countless
- Given `GET /orders/count` errors · When the probe resolves · Then the page's store holds `getDraftCount()` null (not 0) and `getPendingCountLoading()` false

#### Scenario: Empty state
- Given the modal with zero selections
- When the footer renders
- Then Reset and Show results are disabled, no count shows, and no Save filters button exists in the DOM

#### Scenario: Apply closes and loads
- Given a dirty draft
- When the user clicks "Show {N} results"
- Then the modal closes and the orders list reloads with the draft applied

#### Scenario: Zero results keeps Reset usable
- Given a draft selection whose probe answers 0 (e.g. Contract status = Contact attempted)
- When the footer renders
- Then "Reset all filters" is enabled and clicking it empties the draft, while "Show results" stays disabled

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` More Filters footer (Certify skipped — no unit spec) · ISTL-7706 · `my-leads.component.spec.ts` · unit · ISTL-7706 · `orders.service.spec.ts` · unit · ISTL-7706 · `UI-MYCRM-FILTER-01` · e2e · ISTL-7706 · verify · running app `/my-leads` as `ilya-admin`, sort DealPredictor , More Filters: tick a filter, read N, Apply

### Requirement: Orders results counter resolves the zero-result state
The `/my-leads` bottom-bar results counter SHALL leave its loading skeleton once the orders request settles: a positive `totalDocs` renders the formatted count, a zero-result response or a failed request renders the "No leads found" label, and the skeleton renders only while a load is actually in flight (the page passes its not-found state to the shared bar instead of leaving the input at its default). The label SHALL agree in number with the count it reports — "1 lead found" for exactly one match, "{N} leads found" otherwise.


#### Scenario: Zero results resolve the counter
- Given applied `/my-leads` filters matching nothing
- When the orders request resolves with zero docs
- Then the counter reads "No leads found" and the skeleton is gone

#### Scenario: Failed request resolves the counter
- Given a `/my-leads` orders request that errors
- When the subscription's error path runs
- Then the counter reads "No leads found" rather than staying on the skeleton

#### Scenario: Count renders on results
- Given a query with `totalDocs > 0`
- When the response lands
- Then the counter shows the formatted count as before

#### Scenario: Skeleton only while loading
- Given a filter change triggering a reload
- When the request is in flight
- Then the skeleton (`role="status"`) shows, and it never persists after the response settles

#### Scenario: Singular form
- Given a filter matching exactly one lead
- When the response lands
- Then the counter reads "1 lead found", not "1 leads found"

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` bottom-bar counter, incl. board/kanban view (Certify skipped — no unit spec)

### Requirement: Orders sort control
The `/my-leads` Sort by SHALL offer the full 12-option MyCRM sort set from `ORDERS_SORT` — Newest/Oldest first (`date_created`), Order High-to-low/Low-to-high (`number`), Contract status A-to-Z/Z-to-A (`jv_status`), Reminder Soonest/Latest first (`reminder_date`), Price Low-to-high/High-to-low (`price`), and DealPredictor High-to-low/Low-to-high (`predictor_contract_score`) — SHALL omit the currently selected option from its open list, and SHALL be hidden entirely in kanban mode. The closed trigger SHALL name the same filter as the picked option (the Contract-status abbreviation reads "Contract status: A>Z", never "Status: A>Z"). `/orders` passes `sortField` straight through to the Mongo sort, and every sort field is a real Order schema path, so every one of the 12 is a working sort.


#### Scenario: Orders sort options
- Given the sort options for entity `orders`
- When they resolve
- Then they are exactly the 12 `ORDERS_SORT` options in their declared order, covering the six sort fields `date_created`, `number`, `jv_status`, `reminder_date`, `price` and `predictor_contract_score`

#### Scenario: Hidden in kanban
- Given `/my-leads` in board view
- When the bottom bar renders
- Then no Sort by control is present

#### Scenario: Reminder sort actually orders
- Given `Sort by = Reminder: Soonest first`
- When the request fires
- Then it carries `sortField=reminder_date&sortValue=asc` and rows with nearer reminder dates come first

#### Scenario: Trigger names the right filter
- Given the user picks "Contract status: A to Z"
- When the closed trigger renders
- Then it reads "Contract status: A>Z" (tooltip carries the full name if truncated)

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` sort control, list + board view (Certify skipped — no unit spec)

### Requirement: Page-side URL ownership on /my-leads
The search-filters module on `/my-leads` SHALL write no query params (`skipUrlSync`); the page keeps owning the URL, so pagination, the `is_archived` tab link and the export slot keep working, deep-linked filter params still restore selections, and page-owned params (`is_archived`, `open_order`, `open_chat`) never enter the filter state. The URL SHALL be a full round-trip: pagination and sort are written to it (`page`, `sort_field`/`sort_direction`, the default sort omitted) and restored from it on load — a reload of page 2 stays on page 2 with no page-1 re-request, a bookmarked sort re-applies to both the request and the Sort-by trigger, deep-linked filter params restore selections AND their chips, and browser Back/Forward re-hydrates filters, page and sort and refetches. A param that disappears from the URL SHALL be cleared from the applied state, not left behind.


#### Scenario: Page params stay out of filters
- Given a `/my-leads` URL carrying `is_archived=true&open_order=X&state=AL`
- When the filter state seeds from the URL
- Then only `state` becomes a filter and the orders request carries `is_archived` exactly once (from the page)

#### Scenario: Pagination, archive and export survive
- Given applied filters on `/my-leads`
- When the user pages, opens the Archived tab and uses Export
- Then all three behave as before with the filters preserved

#### Scenario: Reload keeps the page
- Given `/my-leads?page=2` with no filters
- When the user hits F5
- Then exactly one orders request fires with `page=2`, the pagination shows 2 and the URL is not rewritten to `page=1`

#### Scenario: Reload keeps the sort
- Given `Sort by = Price: High to low` applied (URL carries `sort_field=price&sort_direction=desc`)
- When the page reloads
- Then the orders request carries `sortField=price&sortValue=desc` and the Sort-by trigger reads `Price: High to low`

#### Scenario: Default sort stays out of the URL
- Given the default sort `date_created desc` is in effect
- When the page navigates
- Then the URL carries no `sort_field`/`sort_direction`, and a reload still sorts newest-first

#### Scenario: Table-header sort is bookmarkable too
- Given the user sorts by clicking a table column header
- When the URL updates
- Then it carries that `sort_field`/`sort_direction`, and a reload restores the same order

#### Scenario: Deep-linked chip restores
- Given `/my-leads?lead_details[multifamily]=Single family`
- When the page loads
- Then the chip row shows the Property-type chip, the modal checkbox is ticked, and the request carries the param

#### Scenario: Back restores the previous state
- Given the user paged to 2 and then applied a filter (two history entries)
- When the user presses Back
- Then an orders request fires for the restored URL's state, and the list, chips, pagination and sort match it (Forward symmetric)

#### Scenario: A param dropped from the URL is dropped from the request
- Given `/my-leads?state=CA&status=new` is applied
- When the user navigates Back to `?status=new`
- Then `state` is cleared from the applied filters and the orders request no longer carries it

#### Scenario: Identical re-emission does not reset paging
- Given an applied state on page 2
- When the filters panel re-emits an equivalent snapshot (init/echo)
- Then the page number, URL and request are untouched

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` deep link, reload, Back/Forward, page/tab/export click-through (Certify skipped — no unit spec)

### Requirement: Publish Date hiding input is effective
The `hidePublishDate` input SHALL actually suppress the admin Publish Date range in the bottom bar (it was previously declared but never read), and `/my-leads` SHALL pass it so admins see no Publish Date there.

#### Scenario: Admin with hidePublishDate
- Given an admin user and `hidePublishDate = true`
- When the bottom bar renders
- Then no Publish Date field exists; with `hidePublishDate = false` it renders as on `/leads`

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` + `/leads` as admin (Certify skipped — no unit spec)

### Requirement: Filter analytics fire on /my-leads
The `/my-leads` filter flow SHALL emit the same events as LeadFeed: `filter_apply_click` on Show results, `filter_reset` on Reset all filters, and `filter_applied` once filtered results load.

#### Scenario: Apply and reset events
- Given an open orders modal with selections
- When the user clicks Show results, and separately Reset all filters
- Then `filter_apply_click` (with the active-filter count and result count) and `filter_reset` are emitted through the datalayer service

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` datalayer capture (Certify skipped — no unit spec)

### Requirement: Date range filter survives URL round-trips
The `/my-leads` date range (`date_start`/`date_end` over `date_created`) SHALL hydrate from URL query params as numeric timestamps, so after a reload the modal's date field shows the range, exactly one formatted chip renders (never raw epoch values), the orders request keeps carrying the dates through any subsequent filter change, and removing the chip clears both keys and refires the request.

#### Scenario: URL strings coerce to numbers
- Given query params `{ date_start: '1782853200000', date_end: '1785531600000' }` (strings, as the router delivers them)
- When the filter state hydrates through the API mapper
- Then both values are numbers and the orders-request mapper includes them (no `typeof === 'number'` check drops them)

#### Scenario: One formatted chip, no epoch chips
- Given hydrated `date_start`/`date_end` values
- When the chips list builds
- Then it contains exactly one `date_range` chip (`Jul 1 - Jul 31` form) and no chip whose label is a raw millisecond timestamp

#### Scenario: Date survives a subsequent filter change
- Given a reloaded `/my-leads` with an applied date range
- When the user changes any other filter and applies
- Then the orders request and the URL still carry `date_start`/`date_end` and the list count reflects the date filter

#### Scenario: Chip removal is a working escape
- Given the applied date chip after a reload
- When the user removes it
- Then both date keys clear, one orders request fires without them, and the URL drops the params

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` More Filters date range + reload (Certify skipped — no unit spec)

### Requirement: Admin Type filter matches orders by attribute presence
The admin Type chip group SHALL send its selection as the `order_type` query param (values `coupon` / `affiliation` / `provider` / `subscription` / `autobuy_coupon_club`), which `/orders` interprets as a field-presence filter — and each value SHALL return the non-empty cohort that exists on dev (never a uniform 0).

#### Scenario: Payload carries order_type, never type
- Given an admin's draft holding `order_type = 'coupon'`
- When the ApiFilters snapshot maps to `IOrderFilters`
- Then the result's `order_type` is `'coupon'` and `type` stays null (page-owned)

#### Scenario: Every Type value finds orders on dev
- Given an admin on `/my-leads`
- When each of the five Type values is applied in turn
- Then each yields a result count > 0 (dev cohorts: coupon 2,961 · affiliation 1,720 · provider 15,412 · subscription 3,542 · autobuy_coupon_club 742)

_Provenance:_ ISTL-7443 · verify · running app `/my-leads` Admin filters → Type, as admin (Certify skipped — no unit spec)

### Requirement: Orders date range has no minimum date
The orders More Filters "Date range" picker SHALL impose no minimum selectable date (`minDateOverride = null`), so a MyCRM user can filter purchased leads across the full purchase history, while the maximum stays today; the shared `istl-data-range` 60-day default and the LeadFeed Publish Date range SHALL remain unchanged.

#### Scenario: Orders modal binds a null minimum
- Given the search-filters store configured for entity `orders` and the More Filters modal rendered
- When the "Date range" section's `istl-data-range` is inspected
- Then its `minDateOverride` input is `null` (not `undefined`, which would mean the 60-day default)

#### Scenario: Days older than 60 days are selectable
- Given a wholesaler on `/my-leads` with the More Filters modal open
- When the user opens the Date range picker and pages the calendar back three months
- Then day cells older than 60 days are enabled (not `mat-calendar-body-disabled`) and days after today remain disabled

#### Scenario: Older purchases become reachable through the date filter
- Given a wholesaler account whose orders include purchases older than 60 days
- When the user selects a range that ends more than 60 days ago and clicks "Show results"
- Then the `/orders` request carries that `date_start`/`date_end` and the list shows those older purchases, with one formatted date chip

#### Scenario: LeadFeed Publish Date keeps its 60-day minimum
- Given an admin on `/leads` with the bottom-bar Publish Date range
- When the picker opens
- Then days older than 60 days are still disabled — the shared component's default is unchanged and only the orders modal opts out

_Provenance:_ ISTL-7556 · `filters-more.component.spec.ts` · unit (Orders modal binds a null minimum) · `orders-list-filters.spec.ts` · e2e (Days older than 60 days are selectable) · verify · running app `/my-leads` More Filters date range as wholesaler (Older purchases become reachable) · LeadFeed Publish Date keeps its 60-day minimum — code-verified only (`dateRange` section absent from the leads config; `istl-data-range` default untouched), not driven at runtime

### Requirement: Admin orders list filters by warm transfer
The MyCRM list (`/my-leads`) for an admin SHALL offer a single-select «Warm transfer» chip group with the values In progress, the 8 outcomes (incl. Needs review), Skipped and the 12 skip reasons (incl. `outside_calling_window` «Outside calling hours» and, last, `autoconnect_live` «AutoConnect call on this lead»), SHALL send the chosen value as `warm_transfer=<value>` on `/orders/all` and `/orders/count` and in the URL, SHALL count the draft with the same key so «Show N results» equals the list's `totalDocs`, SHALL restore it from a deep link, reload and Back, and SHALL drop it on chip ×.

#### Scenario: Фільтр у запиті та URL
- Given адмін на `/my-leads` · When All filters → Warm transfer → «Needs review» · Then `GET /orders/count` з `warm_transfer=needs_review`; When Apply · Then `GET /orders/all` з `warm_transfer=needs_review`, URL містить ключ, чіп «Needs review»; When «Seller declined» · Then попередній чіп знято, запит з `warm_transfer=seller_declined` (один вибір); When «Program has no Callr number» · Then `warm_transfer=program_not_ready`; When «Outside calling hours» · Then `warm_transfer=outside_calling_window`, чіп «Outside calling hours»; When × на чіпі · Then наступний запит і URL без `warm_transfer`

#### Scenario: Лічильник футера збігається зі списком
- Given `ilya-admin@`, `page.route` відповідає `/orders/count` числом 7 і `/orders/all` `totalDocs: 7` лише з `warm_transfer=needs_review`, інакше 226 · When All filters → «Needs review» · Then рівно один `/orders/count` з ключем, «Show 7 results»; When клік · Then `/orders/all` з тим самим ключем, `totalDocs: 7` = N

#### Scenario: Deep link, reload і Back
- Given `/my-leads?warm_transfer=needs_review` · Then перший `/orders/all` уже з ключем, чіп «Needs review»; When reload · Then те саме; When × потім Back · Then ключ знову в URL, чіп активний; When Forward · Then без ключа

#### Scenario: Секція лише для адміна і лише для orders
- Given покупець на `/my-leads` · When All filters · Then `[data-testid=filters-field-warm_transfer]` нема; Given адмін на `/auto-match` · Then нема

#### Scenario: Мапер фільтрів
- Given `{ warm_transfer: 'needs_review' }` · When `toOrderFilters(state, pageOwned)` · Then `warm_transfer: 'needs_review'`; Given без нього · Then ключа нема; Given старі ключі `warm_transfer_status` у snapshot · Then ігноруються (не з'являються в результаті)

_Provenance:_ ISTL-7895 · `my-leads-filters.utils.spec.ts` · unit · ISTL-7895 · `UI-AUTOMATCH-FILTER-01` · e2e · ISTL-7895 · `UI-AUTOMATCH-FLOW-01` · e2e
