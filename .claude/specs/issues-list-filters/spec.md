# Capability: My Tickets filters
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7691 (PR #878).

## Requirements

### Requirement: My Tickets filter panel reuses the search-filters design
The `/issues` page (and `/webview/issues`) SHALL render the search-filters module in place of the Material filter row: the search row, a top bar with Product Category, Status and Autorefund selects plus "All filters" for every user, Status only in the mobile bar, the chips row with "Clear all", and a More Filters modal holding Product Category, Unread and Rate comment (left) and Status, Autorefund and Tags (right) at every width, where Unread, Rate comment and Tags render only for their credential holders — matching the deployed `/leads` and `/my-leads` panels at 1440, 768 and 375.

#### Scenario: Desktop panel
- Given `/issues` at 1440px as a wholesaler
- When the page renders
- Then the top bar shows Product Category, Status and Autorefund selects and the "All filters" button, and no `mat-form-field`, `mat-slide-toggle` or `app-tag-add` exists on the page

#### Scenario: Mobile panel
- Given `/issues` at 375px as a wholesaler and separately as `ilya-admin`
- When the panel renders
- Then both see Status only in the bar with "All filters", and Product Category / Autorefund are reachable in the modal

#### Scenario: Customer modal
- Given `/issues` as a wholesaler without `issues_list` at 1440px
- When the modal opens
- Then it shows Product Category, Status and Autorefund, and no Unread, Rate comment or Tags section

#### Scenario: Support view
- Given `/issues` as `ilya-admin` (holds `issues_list` and `tags_managing`) at 1440px
- When the modal opens
- Then Product Category, Status and Autorefund render alongside Unread, Rate comment and a searchable Tags select, as chip groups / select in the new design

#### Scenario: Webview host
- Given `/webview/issues` at 375px
- When the page renders and is scrolled
- Then the panel and its compact bar render without a gap or overlap against the webview's chrome

_Provenance:_ ISTL-7691 · verify · e2e-routed (not yet authored) · running app /auto-match @1440 vs /my-leads · verify · e2e-routed (not yet authored) · running app /issues @1440 · verify · e2e-routed (not yet authored) · running app /lead-hub @1440 vs /leads admin · verify · e2e-routed (not yet authored) · running app /auto-match @375 · verify · e2e-routed (not yet authored) · running app /issues @375 · verify · e2e-routed (not yet authored) · running app /lead-hub @375 · verify · e2e-routed (not yet authored) · running app /issues modal · verify · running app /webview/issues @375 · ISTL-7691 · `filters-more.component.spec.ts` · unit · ISTL-7691 · `search-filters.store.spec.ts` · unit

### Requirement: Issues request payload is unchanged by the redesign
A given selection SHALL produce the same `/issues/all` query params as before: `entity_name` as the array the legacy `setFilters()` produced (`refunds` → `orders` with `is_refund=true`, `others` → the literal `null` token), `status` as an array, `autorefund_decision`, `unread` as `'true'|'false'`, `user_comment=true` only when on, `tags` comma-joined ids, `search` trimmed, and `is_refund=false` whenever refunds are not selected.

#### Scenario: Refunds map to orders plus is_refund
- Given the snapshot `{ entity_name: 'refunds,subscriptions', status: 'new,solved', autorefund_decision: 'manual_review', unread: 'true', user_comment: 'true', tags: 't1,t2', search: ' bad ' }`
- When `toIssueFilters` maps it
- Then `entity_name` is `['orders','subscriptions']`, `is_refund` is `true`, `status` is `['new','solved']`, `autorefund_decision` `'manual_review'`, `unread` `'true'`, `user_comment` `true`, `tags` `'t1,t2'`, `search` `'bad'`

#### Scenario: Others maps to the null token
- Given `{ entity_name: 'others' }`
- When mapped
- Then `entity_name` is `['null']` and `is_refund` is `false`

#### Scenario: Empty snapshot is the legacy empty request
- Given `{}`
- When mapped
- Then every filter key is `null` except `is_refund: false`, and page-owned `user` is kept

#### Scenario: Same selection, same request
- Given Product Category = Refunds and Status = New applied on `/issues`
- When the `/issues/all` request fires
- Then it carries `entity_name=orders&is_refund=true&status=new&page=1` exactly as the legacy panel sent it

_Provenance:_ ISTL-7691 · `issues-filters.utils.spec.ts` · unit · verify · e2e-routed (not yet authored) · running app /auto-match network capture · verify · e2e-routed (not yet authored) · running app /issues network capture · verify · e2e-routed (not yet authored) · running app /lead-hub network capture

### Requirement: Filter changes drive the tickets list from the module
The page SHALL issue exactly one `/issues/all` request on load (deep-linked params now restore selections and chips), SHALL reset to page 1 and refetch on a real change, SHALL ignore an equivalent re-emission, "Clear all" SHALL restore the unfiltered list, the search SHALL apply on Enter / the Search button and also debounced while typing, and the websocket-driven silent refresh SHALL keep the current filters.

#### Scenario: Single initial request with deep links
- Given `/issues?status=new,solved`
- When the page loads
- Then exactly one `/issues/all` request fires carrying `status=new,solved` and two Status chips render

#### Scenario: A real change resets paging
- Given the list on page 2
- When the user picks Autorefund = Manual review
- Then one request fires with `page=1&autorefund_decision=manual_review`

#### Scenario: Search applies while typing
- Given an empty search box
- When the user types `refund` and waits past the debounce
- Then one request carries `search=refund` and the `Search: refund` chip renders; pressing Enter fires no duplicate request for the same term

#### Scenario: Silent refresh keeps filters
- Given Status = New applied for a support user
- When an `issues/new` socket event arrives
- Then the silent refetch still carries `status=new`

_Provenance:_ ISTL-7691 · verify · e2e-routed (not yet authored) · running app /auto-match?states=GA&activity=false · verify · e2e-routed (not yet authored) · running app /issues?status=new,solved · verify · e2e-routed (not yet authored) · running app /lead-hub?rejected=true&hub_type_include=address_mismatch&ids=l1 · verify · e2e-routed (not yet authored) · running app · verify · running app as admin

### Requirement: Chips label ticket values with human labels
Selected-filter chips for `status`, `entity_name`, `autorefund_decision`, `unread` and `user_comment` SHALL read the option titles (`Viewed by Support`, `Manual review`, `New Messages`, `Rate comment`) whether the value was picked or arrived as a raw deep-link string.

#### Scenario: Raw values resolve through the label table
- Given the issues store hydrated with `{ status: 'viewed by support', autorefund_decision: 'manual_review', unread: 'true', user_comment: 'true' }`
- When the chips build
- Then they read `Viewed by Support`, `Manual review`, `New Messages`, `Rate comment`

_Provenance:_ ISTL-7691 · `search-filters.store.spec.ts` · unit

### Requirement: Filters do not leak between the module hosts
`/auto-match` and `/issues` SHALL each use their own `SearchFiltersStore` instance, so a selection on `/leads` or on the other page never appears on them.

#### Scenario: Host instance is separate
- Given the root store holding lead filters
- When the Automatch host component (and separately the Issues host) is created with its own provided store
- Then its store holds no filters from the root instance

_Provenance:_ ISTL-7691 · `search-filters.store.spec.ts` · unit
