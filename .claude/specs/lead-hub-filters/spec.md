# Capability: QualityHub (Lead Hub) filters
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7691 (PR #878).

## Requirements

### Requirement: QualityHub filter panel reuses the search-filters design
The `/lead-hub` page SHALL render the search-filters module in place of its Material filter grid: the search row, a top bar with State, Include hubtypes and Exclude hubtypes plus "All filters" on desktop, the same three stacked in the mobile bar, the chips row with "Clear all", a More Filters modal holding all thirteen filters (quick filters included; Reject Reason only while the Rejected toggle is on; Provider type hidden while providers are picked; State opens as an overlay dropdown), a bottom row with the "N leads found" counter, a "Rejected leads" toggle that never chips or counts (as on LeadFeed), and the page-owned "Refresh Leads" button (All filters metrics) in the export slot. The deprecated Seller response, Chat unread messages, Last message from seller and Resurrected filters SHALL NOT be offered or sent — matching the deployed `/leads` admin panel at 1440, 768 and 375.

#### Scenario: Desktop panel
- Given `/lead-hub` at 1440px as `ilya-admin`
- When the page renders
- Then the top bar shows State, Include hubtypes and Exclude hubtypes selects and "All filters", the bottom row shows the results counter, the Rejected leads toggle and a `Refresh Leads` button, and no `mat-form-field`, `ngx-mat-select-search`, `app-lead-hub-providers-filter` or "Clear filter" button exists on the page

#### Scenario: Mobile panel
- Given `/lead-hub` at 375px
- When the panel renders
- Then State, Include hubtypes and Exclude hubtypes are stacked in the bar with a full-width "All filters" under it, and Verifying By is reachable in the modal

#### Scenario: Modal section set and conditional sections
- Given the modal opened on `/lead-hub` at 1440px
- When it renders, then the user switches the Rejected toggle on, then picks a provider
- Then the top bar shows State, Include hubtypes, Exclude hubtypes (Verifying By only in All filters); the results bar next to the count shows a Rejected leads toggle (as on LeadFeed); the modal left column shows State, City population, Providers, Include hubtypes, Exclude hubtypes, Reject Reason (only while Rejected is on) and the right column Verifying By, Orders, Trusted form record, Abandoned, Transcript, Type of property, Provider type; `filters-field-rejected_reason` appears in the modal only while the results-bar Rejected toggle is on (the toggle writes `true`, off writes null); `filters-field-provider_types` disappears once a provider is picked; the footer reads "Reset all filters" / "Show results" with no Save button

#### Scenario: Sticky compact bar
- Given `/lead-hub` scrolled past the panel
- When the compact bar pins
- Then it shows the search box and the Filters button with the badge, exactly as on `/leads`

_Provenance:_ ISTL-7691 · verify · e2e-routed (not yet authored) · running app /auto-match @1440 vs /my-leads · verify · e2e-routed (not yet authored) · running app /issues @1440 · verify · e2e-routed (not yet authored) · running app /lead-hub @1440 vs /leads admin · verify · e2e-routed (not yet authored) · running app /auto-match @375 · verify · e2e-routed (not yet authored) · running app /issues @375 · verify · e2e-routed (not yet authored) · running app /lead-hub @375 · verify · e2e-routed (not yet authored) · running app /lead-hub modal @1440 · verify · running app /auto-match scrolled · verify · running app /lead-hub scrolled

### Requirement: Chips label QualityHub values with human labels
Selected-filter chips for `verifying_by`, `orders_before_ressurection`, `provider_types`, `trusted_form`, `abandoned`, `summary`, `multifamily` and `hub_type_include`/`hub_type_exclude` SHALL read the option labels whether the value was picked or arrived as a raw deep-link string; `rejected` is the results-bar toggle and never chips. Inside the modal the Trusted form record and Abandoned options SHALL read the bare `Yes` / `No` under their own section titles, while their chips above the list keep `Trusted form record: Yes` / `Abandoned: Yes`.

#### Scenario: Raw values resolve through the label table
- Given the lead-hub store hydrated with `{ rejected: 'true', verifying_by: 'false', orders_before_ressurection: 'null', provider_types: 'digital_ads', summary: 'true', hub_type_include: 'auto_published' }`
- When the chips build
- Then they read `Not in work`, `Without orders`, `Digital ADS`, `With transcript`, `auto_published`, no Rejected chip exists, and none shows `TRUE`/`NULL`

#### Scenario: Trusted form record and Abandoned options in the modal
- Given the lead-hub modal open
- When the Trusted form record and Abandoned sections render and `Yes` is picked in each
- Then their options read `Yes` and `No` (not `Trusted form record: Yes` / `Abandoned: Yes`), Verifying By / Orders / Transcript keep their full option labels, and the chips above the list read `Trusted form record: Yes` and `Abandoned: Yes`

_Provenance:_ ISTL-7691 · `search-filters.store.spec.ts` · unit · ISTL-7691 · `filters-more.component.spec.ts` · unit

### Requirement: QualityHub request payload is unchanged by the redesign
A given selection SHALL produce the same `/leads/admin` query params as before — except that the four removed filters (`chat_has_response`, `chat_has_unread_messages`, `chat_last_message_from_seller`, `resurrected_from`) are never sent: `state`, `hub_type_include`, `hub_type_exclude`, `providers`, `rejected_reason` comma-joined; `verifying_by` as `true`/`false`/the user id; boolean-like filters as `true`/`false` strings; `orders_before_ressurection` as `true`/`null`; `multifamily` and `provider_types` single values; `provider_types` omitted whenever providers are present; `rejected_reason` omitted unless `rejected` is true; `published` always sent, `true` only when `hub_type_include` contains `auto_published`; `rejected` always sent, `false` when nothing is selected; `ids` passed through; `sortField`/`sortValue` page-owned; `search` trimmed; `population_from` last.

#### Scenario: A stale link with a removed filter loads clean
- Given `/lead-hub?chat_has_response=true&state=GA` (or any of the four removed keys)
- When the page mounts
- Then the emitted snapshot and the `/leads/admin` request carry `state=GA` and no removed key, and no chip or badge counts it

#### Scenario: Mapper renames, splits and defaults
- Given the module snapshot `{ state: 'GA,AL', hub_type_include: 'auto_published,more_info', verifying_by: 'true', rejected: 'true', rejected_reason: 'Invalid number,Other', multifamily: 'Bungalow', orders_before_ressurection: 'null', providers: 'p1,p2', provider_types: 'sms', summary: 'true', ids: 'l1,l2', search: ' 305 ', population_from: 50000 }`
- When `toLeadHubFilters` maps it
- Then `filters.state` is `['GA','AL']`, `hub_type_include` `['auto_published','more_info']`, `verifying_by` `'true'`, `rejected` `true`, `rejected_reason` `'Invalid number,Other'`, `multifamily` `'Bungalow'`, `orders_before_ressurection` `'null'`, `providers` `['p1','p2']`, `provider_types` `null`, `summary` `'true'`, `ids` `'l1,l2'`, `published` `true`, `search` is `'305'` and `populationFrom` is `'50000'`

#### Scenario: Empty snapshot is the legacy default request
- Given `{}`
- When mapped
- Then every filter key is null except `published: false` and `rejected: false`, `search` and `populationFrom` are null — the exact shape today's `getByAdmin` sends on load

#### Scenario: Reject reason never rides without Rejected
- Given `{ rejected: 'false', rejected_reason: 'Invalid number' }` and separately `{ rejected_reason: 'Invalid number' }`
- When mapped
- Then `rejected` is `false` and `rejected_reason` is `null` in both

#### Scenario: Same selection, same request
- Given State = Georgia, Rejected = Yes, Reject Reason = Invalid number, Transcript = With transcript applied on `/lead-hub`
- When the `/leads/admin` request fires
- Then its query params equal, as a set (order-insensitive), the pre-redesign request for that selection (`page=1&limit=24&state=GA&rejected_reason=Invalid%20number&published=false&rejected=true&summary=true&sortField=date_created&sortValue=desc`)

_Provenance:_ ISTL-7691 · `search-filters.component.spec.ts` · unit · verify · manual · `lead-hub-filters.utils.spec.ts` · unit · verify · e2e-routed (not yet authored) · running app /auto-match network capture · verify · e2e-routed (not yet authored) · running app /issues network capture · verify · e2e-routed (not yet authored) · running app /lead-hub network capture

### Requirement: Filter changes drive the lead list from the module
The page SHALL issue exactly one `/leads/admin` request on load carrying any deep-linked `ids`, `provider`, `rejected` and `hub_type_include`, SHALL reset to page 1 and refetch on a real change without any artificial delay, SHALL ignore an equivalent re-emission, SHALL cancel an in-flight request when a newer one fires, "Clear all" SHALL restore the default list, and "Refresh Leads" SHALL re-issue the current query unchanged.

#### Scenario: Single initial request with deep links
- Given `/lead-hub?rejected=true&hub_type_include=address_mismatch&ids=l1`
- When the page loads
- Then exactly one `/leads/admin` request fires carrying `rejected=true`, `hub_type_include=address_mismatch` and `ids=l1`, the Rejected toggle renders on and the only chip reads `address_mismatch` — no `ids` chip renders (the module suppresses it on every host, same as the deployed `/leads`)

#### Scenario: Provider deep link becomes a labelled provider filter
- Given `/lead-hub?provider=<id>` opened from the provider admin page
- When the page loads
- Then the first request carries `providers=<id>` (and no `provider` param), and once the provider list loads the chip reads `Provider: <name>`

#### Scenario: An echo does not refetch
- Given applied filters
- When the module re-emits an equivalent snapshot
- Then `sameLeadHubFilters` reports equality and no request fires; a change to only `search` or only `populationFrom` reports inequality

#### Scenario: A real change resets paging immediately
- Given the list on page 2
- When the user picks Verifying By = In work
- Then one request fires with `page=1&verifying_by=true` within the same tick (no 1000 ms delay) and the pagination shows 1

#### Scenario: Refresh Leads repeats the query
- Given applied filters on page 2
- When the user clicks `Refresh Leads`
- Then exactly one request fires with the identical query string, including `page=2`

#### Scenario: Clear all restores the default request
- Given applied filters
- When the user clicks "Clear all"
- Then one request fires carrying only `page=1&limit=24&published=false&rejected=false&sortField=…&sortValue=…` and the chips row unmounts

_Provenance:_ ISTL-7691 · verify · e2e-routed (not yet authored) · running app /auto-match?states=GA&activity=false · verify · e2e-routed (not yet authored) · running app /issues?status=new,solved · verify · e2e-routed (not yet authored) · running app /lead-hub?rejected=true&hub_type_include=address_mismatch&ids=l1 · verify · running app from the provider admin page link · `auto-match-list-filters.utils.spec.ts` · unit · `lead-hub-filters.utils.spec.ts` · unit · verify · e2e-routed (not yet authored) · running app

### Requirement: The dead hub-type filter is removed
The page SHALL no longer subscribe to `LeadsService.hubTypeState`/`leadhubStrictState`, `LeadsService` SHALL no longer expose those subjects, and `HubTypeFilterModule` and `LeadHubProvidersFilterComponent` SHALL not exist in the build.

#### Scenario: Load issues one request, not two
- Given `/lead-hub` opened cold
- When the page settles
- Then exactly one `/leads/admin` request was issued (the former strict-state subscription's duplicate fetch is gone) and `hub_type_strict` appears in no request

_Provenance:_ ISTL-7691 · verify · e2e-routed (not yet authored) · running app /lead-hub cold

### Requirement: QualityHub filters do not leak between the module hosts
`/lead-hub` SHALL use its own `SearchFiltersStore` instance, so a selection on `/leads` never appears on it and vice versa.

#### Scenario: Host instance is separate
- Given the root store holding lead filters
- When the Lead Hub host component is created with its own provided store
- Then its store holds no filters from the root instance

_Provenance:_ ISTL-7691 · `search-filters.store.spec.ts` · unit

### Requirement: QualityHub route is gated by the leads_create credential
The `lead-hub` route SHALL refuse activation for a user whose credentials do not include `leads_create` by redirecting to `/leads` (as prod does) before the page or its filter panel is created, and SHALL activate for a user who holds it; the page component SHALL NOT perform its own credential redirect.
#### Scenario: Client is redirected before the page mounts
- Given a signed-in user without `leads_create` (e.g. `ilya-wholesaler@`) · When they open `/lead-hub` by URL · Then the browser lands on `/leads`, no filter panel (`data-testid="lead-hub-filters"`) ever renders, and no `/leads/admin` request is issued
#### Scenario: Route guard resolves from the route data
- Given the `lead-hub` entry of `MAIN_ROUTES` and a resolved auth state · When its `canActivate` guard runs for a user with credentials `[]` and then for `['leads_create']` · Then the first result is a `UrlTree` for `/leads` and the second is `true`, and the route's data carries `credential: 'leads_create'` and `credentialRedirect: '/leads'`
#### Scenario: Admin still reaches the page
- Given `ilya-admin@` · When they open `/lead-hub` · Then the panel renders and exactly one `/leads/admin` request fires (the living-spec load behavior)
#### Scenario: The component no longer redirects on its own
- Given `LeadHubComponent` created for a user whose credentials are `[]` · When the component is constructed · Then `Router.navigate` is not called (the guard owns the redirect; a second navigation would race the panel's URL write again)

_Provenance:_ ISTL-7691 · `main.routes.spec.ts`, `lead-hub.component.spec.ts` · unit · ISTL-7691 · e2e-todo · running app `/lead-hub`

### Requirement: The provider deep link clears with one ×
On `/lead-hub?provider=<id>` (the provider admin page's link) the page SHALL normalise the address to the canonical `providers=<id>`, and one × on the Provider chip SHALL clear the filter, the chip and both keys from the URL.
#### Scenario: Deep link from the provider page round-trips in the browser
- Given `ilya-admin@` on `/lead-hub?provider=69937630d00985778225f8a6` · When the page settles and the user clicks × on the chip `Provider: Hack provider` · Then after settle the URL is `/lead-hub?page=1&providers=69937630d00985778225f8a6`; after the × the chip is gone, the URL is `/lead-hub?page=1`, and one `/leads/admin` request fires without `providers`

_Provenance:_ ISTL-7691 · e2e-todo · running app `/lead-hub?provider=<id>`
