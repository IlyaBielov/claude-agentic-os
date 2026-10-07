# Capability: AutoMatch list filters
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7691 (PR #878).

## Requirements

### Requirement: Automatch filter panel reuses the search-filters design
The `/auto-match` (and `/subscriptions`) page SHALL render the search-filters module in place of its own filter card: the search row, a top bar with State and Status selects plus a "All filters" button on desktop, State only in the mobile bar, the selected-filter chips row with "Clear all", the More Filters modal holding Use ZIPs, State, County (left) and Auto restart, Weekend, Action Required, Disable reason (right), and the sticky compact bar — matching the deployed `/leads` and `/my-leads` panels at 1440, 768 and 375.

#### Scenario: Desktop panel
- Given `/auto-match` at 1440px as a wholesaler
- When the page renders
- Then the top bar shows State and Status selects and the "All filters" button, no legacy `auto-match-list__filter-grid`, no "Clear filter" button, and the spacing, card and control metrics match `/my-leads`

#### Scenario: Mobile panel
- Given `/auto-match` at 375px
- When the panel renders
- Then State is the only select in the bar with a full-width "All filters" under it, Status is reachable inside the modal, and Auto restart lives only in the modal

#### Scenario: Modal section set
- Given the modal opened on `/auto-match` at 1440px
- When it renders
- Then the left column shows Use ZIPs (admin) at the top, then State, County (once a state is picked), and the right column Auto restart, Weekend, Action Required, Disable reason (admin); the footer reads "Reset all filters" / "Show results" with no Save button

#### Scenario: Sticky compact bar
- Given `/auto-match` scrolled past the panel
- When the compact bar pins
- Then it shows the search box and the Filters button with the badge, exactly as on `/my-leads`

_Provenance:_ ISTL-7691 · verify · e2e-routed (not yet authored) · running app /auto-match @1440 vs /my-leads · verify · e2e-routed (not yet authored) · running app /issues @1440 · verify · e2e-routed (not yet authored) · running app /lead-hub @1440 vs /leads admin · verify · e2e-routed (not yet authored) · running app /auto-match @375 · verify · e2e-routed (not yet authored) · running app /issues @375 · verify · e2e-routed (not yet authored) · running app /lead-hub @375 · verify · e2e-routed (not yet authored) · running app /auto-match modal @1440 · verify · running app /auto-match scrolled · verify · running app /lead-hub scrolled

### Requirement: Chips label Automatch values with human labels
Selected-filter chips for `activity`, `autorestart`, `accept_leads_on_weekend`, `stripe_card_error` and `disable_reason` SHALL read the option labels (`Active`, `Disabled temporarily`, `Weekend: Yes`, `Action Required`, `Disable reason`) whether the value arrives as a picked option or as a raw deep-link string. Inside the modal the Weekend options SHALL read the bare `Yes` / `No` under the section's own Weekend title.

#### Scenario: Raw values resolve through the label table
- Given the automatch store hydrated with `{ activity: 'true', autorestart: 'true', accept_leads_on_weekend: 'false', stripe_card_error: 'true' }`
- When the chips build
- Then they read `Active`, `Disabled temporarily`, `Weekend: No`, `Action Required` and none shows `TRUE`/`FALSE`

#### Scenario: Weekend options in the modal
- Given the More Filters modal open on `/auto-match`
- When the Weekend section renders and `Yes` is picked
- Then its options read `Yes` and `No` (not `Weekend: Yes` / `Weekend: No`), and the chip above the list reads `Weekend: Yes`

_Provenance:_ ISTL-7691 · `search-filters.store.spec.ts` · unit · ISTL-7691 · `filters-chip-group.component.spec.ts` · unit

### Requirement: Automatch request payload is unchanged by the redesign
A given selection SHALL produce the same `/subscriptions/all` query params as before: `states` comma-joined, `county` as a single county id, `activity`/`autorestart`/`accept_leads_on_weekend` as `'true'|'false'`, `stripe_card_error`/`disable_reason` as `true` only when on, `zips` comma-joined, `search` as the trimmed term; `use_zips` and unknown keys SHALL never be sent.

#### Scenario: Mapper renames and splits
- Given the module snapshot `{ state: 'AL,GA', county_slugs: 'c1', activity: 'true', autorestart: 'false', accept_leads_on_weekend: 'true', stripe_card_error: 'true', disable_reason: null, use_zips: null, search: ' bob ' }`
- When `toSubscriptionFilters` maps it
- Then `states` is `['AL','GA']`, `county` is `'c1'`, `activity` `'true'`, `autorestart` `'false'`, `accept_leads_on_weekend` `'true'`, `stripe_card_error` `true`, `disable_reason` `null`, `zips` `null`, no `use_zips` key, and `search` is `'bob'`

#### Scenario: ZIP mode maps to zips only
- Given `{ use_zips: 'true', zips: '30301,30302', state: null }`
- When mapped
- Then `zips` is `['30301','30302']`, `states` and `county` are `null`, and no `use_zips` key exists

#### Scenario: Page-owned user survives
- Given `/auto-match?user=u1` and page-owned `{ user: 'u1' }`
- When any snapshot maps
- Then `user` is `'u1'` in the request filters and never appears as a chip

#### Scenario: Same selection, same request
- Given State = Georgia, Status = Not active, Weekend = Yes applied on `/auto-match`
- When the `/subscriptions/all` request fires
- Then its query string equals the pre-redesign request for that selection (`states=GA&activity=false&accept_leads_on_weekend=true&page=1&limit=…`)

_Provenance:_ ISTL-7691 · `auto-match-list-filters.utils.spec.ts` · unit · verify · e2e-routed (not yet authored) · running app /auto-match network capture · verify · e2e-routed (not yet authored) · running app /issues network capture · verify · e2e-routed (not yet authored) · running app /lead-hub network capture

### Requirement: Filter changes drive the program list from the module
The page SHALL issue exactly one `/subscriptions/all` request on load carrying any deep-linked filters, SHALL reset to page 1 and refetch on a real filter or search change, SHALL ignore an equivalent re-emission, and "Clear all" SHALL restore the unfiltered list.

#### Scenario: Single initial request with deep links
- Given `/auto-match?states=GA&activity=false`
- When the page loads
- Then exactly one `/subscriptions/all` request fires, carrying `states=GA&activity=false`, and the State chip reads `Georgia`

#### Scenario: A real change resets paging
- Given the list on page 2
- When the user picks Status = Not active
- Then one request fires with `page=1` and the pagination shows 1

#### Scenario: An echo does not refetch
- Given applied filters
- When the module re-emits an equivalent snapshot
- Then `sameSubscriptionFilters` reports equality and no request fires

#### Scenario: Clear all
- Given applied filters
- When the user clicks "Clear all"
- Then one request fires with no filter params and the chips row unmounts

_Provenance:_ ISTL-7691 · verify · e2e-routed (not yet authored) · running app /auto-match?states=GA&activity=false · verify · e2e-routed (not yet authored) · running app /issues?status=new,solved · verify · e2e-routed (not yet authored) · running app /lead-hub?rejected=true&hub_type_include=address_mismatch&ids=l1 · verify · e2e-routed (not yet authored) · running app · `auto-match-list-filters.utils.spec.ts` · unit · `lead-hub-filters.utils.spec.ts` · unit

### Requirement: Switching ZIP mode needs no confirmation
Turning "Use ZIPs" on in the modal SHALL clear the draft's State and County without a confirmation dialog, because nothing reaches the list until "Show results"; turning it off SHALL clear the typed ZIPs the same way.

#### Scenario: Admin switches modes
- Given an admin on `/auto-match` with State = Georgia applied and the modal open
- When they select "Use ZIPs"
- Then no dialog opens, the modal's State/County sections disappear, the ZIP input appears, the Georgia chip above the list is still present, and after typing `30301` and "Show results" the request carries `zips=30301` and no `states`

_Provenance:_ ISTL-7691 · verify · running app /auto-match modal

### Requirement: County section follows the drafted State on AutoMatch
The AutoMatch More Filters modal SHALL render the County section only while the draft holds at least one State (and ZIP mode is off), and clearing every State SHALL clear a drafted or applied county — so a county can never ride a request without its state; the `/leads` modal keeps rendering County unconditionally.

#### Scenario: County hidden until a state is picked
- Given the AutoMatch modal with an empty draft (no State, Status may be applied from the top bar)
- When it renders
- Then `filters-field-state` is present and `filters-field-county_slugs` is absent

#### Scenario: Picking a state in the modal reveals County
- Given the AutoMatch modal with `filters-field-county_slugs` absent
- When the draft gains `state: 'GA'`
- Then the County section renders with the counties narrowed to Georgia, and it disappears again when ZIP mode is turned on

#### Scenario: Clearing State drops the drafted county
- Given an AutoMatch draft `{ state: [GA], county_slugs: [c1] }`
- When the state is cleared
- Then `county_slugs` is `null` in the resulting filters, while a lead-hub `rejected_reason` under `rejected: 'true'` is still kept (the value-matching rule is unchanged)

#### Scenario: QA path — Status applied, no State, County absent
- Given `/auto-match` as `ilya-admin` with Status = Not active applied and no State
- When the user opens All filters
- Then no County section is shown; after picking State = Georgia the County section appears under State, and "Show results" sends `states=GA` with no `county`

#### Scenario: Leads modal still shows County without a state
- Given the `/leads` modal with an empty draft
- When it renders
- Then State and County sections are both present, exactly as today

_Provenance:_ ISTL-7691 · `filters-more.component.spec.ts` · unit · ISTL-7691 · `search-filters.utils.spec.ts` · unit · ISTL-7691 · `search-filters.store.spec.ts` · unit · ISTL-7691 · `ISTL-7691.spec.ts` · e2e

### Requirement: Use ZIPs hint
The Use ZIPs section SHALL carry a keyboard-focusable (i) trigger whose project tooltip reads `Filter by an explicit list of ZIP codes. Replaces State and County selection.`, shown on hover and on focus, and rendered only where the Use ZIPs section itself renders (`subscriptions_list` holders).

#### Scenario: Hint shows on hover and focus
- Given the AutoMatch modal for a `subscriptions_list` user
- When the user focuses (or hovers) the (i) button inside `filters-field-use_zips`
- Then an element with `role="tooltip"` carrying the exact hint text is attached and the button's `aria-describedby` points at it; on blur/leave it is removed

#### Scenario: Hint sits in the section title without changing its height
- Given the open AutoMatch modal at 1440px
- When the Use ZIPs section title renders
- Then the (i) sits right of the "Use ZIPs" text in the same row, the row is the same height as the State / Auto restart section titles, the icon is grey, and the tooltip matches the legacy copy on QA screenshot #4

_Provenance:_ ISTL-7691 · `filters-more.component.spec.ts` · unit · ISTL-7691 · verify · running app /auto-match modal @1440 vs QA screenshot #4
