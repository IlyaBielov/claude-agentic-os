**Capability: search-filters** (spec: `.claude/specs/search-filters/spec.md`)
Already true (living spec — gate context, not re-certified): the three hosts resolve per-entity schemas and emit exactly one `filtersChanged` per mount carrying the URL's deep-linked filters; ZIP mode is a draft-level switch with its own chips, hidden geo sections and a hint; modal sections are credential-gated; County follows State on AutoMatch; chips label raw values; Tags/Providers lists open inside the modal (`ISTL-7691.spec.ts`, 5 ✓ tests, untouched by this round).

Sibling living specs this round invalidates (one capability per delta — `/dev-spec-sync` applies these by hand after the merge, from this list): `automatch-list-filters › Switching ZIP mode needs no confirmation` → REMOVED (superseded by "Switching ZIP mode on AutoMatch asks for confirmation" below); `automatch-list-filters › Automatch filter panel reuses the search-filters design › Mobile panel / Modal section set` → Status is in the modal at every width; `automatch-list-filters › Filter changes drive the program list from the module › Single initial request with deep links` → the deep link is `?state=GA&activity=false`; `issues-list-filters › My Tickets filter panel reuses the search-filters design`, `› Chips label ticket values with human labels`, `› Issues request payload is unchanged by the redesign` → no Rate comment / `user_comment`; `lead-hub-filters › Filter changes drive the lead list from the module` → page navigations merge the query.

## ADDED Requirements

### Requirement: Each entity declares the query keys it owns
For an entity that declares `urlKeys`, the search-filters module SHALL hydrate from the route only those keys (after the entity's `deepLinkAliasKeys` rename; `search`, the saved-filter `filter` id and `page` keep their special handling) and SHALL treat every other query param as page-owned — never a filter, a chip or a count — preserving it untouched whenever the module writes the URL. Entities without `urlKeys` (leads, orders) SHALL keep today's deny-list hydration unchanged.

#### Scenario: Unlisted and legacy keys never hydrate
- Given the `issues` config (which declares `urlKeys`) and the query `{ status: 'new', user_comment: 'true', opened: '1', entity_id: 'e1', utm_source: 'x' }` · When `hydrateUrlFilters` runs · Then the result holds `status` only — no `user_comment`, `opened`, `entity_id` or `utm_source` key

#### Scenario: Page-owned keys survive a module write
- Given the panel mounted for `automatch` with the route snapshot `{ user: 'u1', utm_source: 'x' }` and applied `state = GA` · When the result effect runs `handleRoute` · Then the navigation's `queryParams` equal `{ user: 'u1', utm_source: 'x', page: 1, state: 'GA' }`

#### Scenario: Leads hydration is unchanged
- Given the `leads` config (no `urlKeys`) and the query `{ state: 'GA', foo: 'bar' }` · When `hydrateUrlFilters` runs · Then both `state` and `foo` hydrate exactly as `handleFiltersFromApi` produced them before, and for `orders` the `ignoredQueryParams` keys (`is_archived`, …) are still the only ones dropped

#### Scenario: The Lead Hub provider alias still resolves
- Given the `lead-hub` config and the query `{ provider: 'p1' }` (the provider admin page's link) · When `hydrateUrlFilters` runs · Then the result carries `providers = 'p1'` and no `provider` key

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

### Requirement: Page navigations on a URL-synced host keep the filter query
A host page that writes its own query params (QualityHub's `page` and `open`) SHALL merge them into the current URL instead of replacing it, so paging or closing the lead editor never drops the applied filters from the URL nor from the list.

#### Scenario: Closing the lead editor keeps the filters
- Given `/lead-hub?state=GA` as `ilya-admin` with a lead opened from the list (`open=<id>` in the URL) · When the editor is closed · Then the URL reads `?state=GA&page=1` with no `open`, the Georgia chip is still applied and no extra `/leads/admin` request fires

#### Scenario: Paging keeps the filters
- Given `/lead-hub?state=GA` with more than one page of results · When page 2 is chosen · Then the URL reads `?state=GA&page=2` and the chip and the State select are unchanged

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

### Requirement: AutoMatch Status is offered in All filters at every width
The AutoMatch More Filters modal SHALL render the Status section (Active / Not active) at every viewport width, sharing the `activity` value with the top-bar Status select exactly as My Tickets duplicates its quick-bar filters; the leads modal's phone-only Status copy SHALL stay phone-only.

#### Scenario: Status renders on desktop
- Given the `automatch` modal at a desktop width (`isMobile()` false) · When it renders · Then `filters-field-activity` is present with the Active and Not active chips, while the `leads` modal at the same width still renders no `filters-field-status`

#### Scenario: Top bar and modal share Status
- Given Status = Not active picked in the AutoMatch top bar · When the modal opens · Then Not active is ticked in its Status section, and unticking it there and pressing Show results clears the top-bar select

#### Scenario: Status under County at 1440
- Given `ilya-admin` on `/auto-match` at 1440 · When All filters opens · Then the left column reads Use ZIPs, State, County (once a state is picked), Status, and at 375 the section set is unchanged from today

### Requirement: My Tickets offers no Rate comment filter
The Rate comment filter removed by ISTL-7687 SHALL not exist in the My Tickets panel: no modal section, no option list, no form control, no `user_comment` in the mapped request, and a `?user_comment=true` deep link SHALL be ignored.

#### Scenario: A Rate comment deep link is ignored
- Given the panel mounted for `issues` as a user holding `issues_list` with the route snapshot `{ user_comment: 'true', status: 'new' }` · When the first change detection completes · Then the single `filtersChanged` emission carries `status` and no `user_comment`, and no chip renders for it

#### Scenario: The mapper no longer knows the key
- Given the module snapshot `{ status: 'new', user_comment: 'true' }` · When `toIssueFilters` maps it · Then the result has no `user_comment` property at all

#### Scenario: Support modal without Rate comment
- Given `ilya-admin` on `/issues` at 1440 · When All filters opens · Then the sections are Product Category, Unread, Status, Autorefund and Tags — no Rate comment section and no `filters-field-user_comment`

### Requirement: State is the canonical deep-link key on every host
`state` SHALL be the only query key the module reads and writes for the State filter on every host; a `states=` param SHALL be a plain unknown key everywhere (never a filter, never a chip), the module SHALL rewrite the URL without it, and the only deep-link alias kept is Lead Hub's `provider → providers`, whose producer is the provider admin page.

#### Scenario: A plural states key is not a filter
- Given the `automatch` and separately the `lead-hub` config · When `{ states: 'GA' }` hydrates · Then the result holds neither `state` nor `states`, and `{ state: 'GA' }` hydrates to `state = 'GA'` on both

#### Scenario: QualityHub state deep link filters
- Given `ilya-admin` opens `/lead-hub?state=GA` · When the page loads · Then the Georgia chip renders, the State select shows Georgia and the first `/leads/admin` request carries `state=GA`

#### Scenario: A states deep link is ignored on both hosts
- Given `ilya-admin` opens `/auto-match?states=GA` and separately `/lead-hub?states=GA` · When each page loads · Then no State chip renders, the first request carries no state filter and the URL is rewritten without `states`

## MODIFIED Requirements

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

### Requirement: Credential-gated modal sections
The More Filters modal SHALL render the Unread section only for a user holding `issues_list`, the Tags section only for `tags_managing`, and the Use ZIPs chip and Disable reason section only for `subscriptions_list` — each gate read from `config.filterCredentials`, the same map the URL door enforces; without the credential the section SHALL be absent from the DOM, not merely hidden; no Rate comment section SHALL exist for anyone.
_Was: the Unread AND Rate comment sections rendered for `issues_list`, and each gate was a credential literal in the template._

#### Scenario: Wholesaler sees the ungated set only
- Given the `issues` modal for a user with no credentials · When it renders · Then `filters-field-unread` and `filters-field-tags` are absent while `filters-field-entity_name`, `filters-field-status` and `filters-field-autorefund_decision` render

#### Scenario: Support user sees the gated issue sections
- Given the `issues` modal for a user with `issues_list` and `tags_managing` · When it renders · Then `filters-field-unread` and `filters-field-tags` are present and `filters-field-user_comment` does not exist

#### Scenario: Automatch admin-only controls
- Given the `automatch` modal for a user with and separately without `subscriptions_list` · When it renders · Then the Use ZIPs chip and `filters-field-disable_reason` are present only for the credentialed user, while `filters-field-stripe_card_error` and `filters-field-accept_leads_on_weekend` render for both

## Spec map
| Requirement · Scenario | AC | Route | Target | Assert via |
|-------------------------|----|-------|--------|------------|
| Each entity declares the query keys it owns · Unlisted and legacy keys never hydrate | AC11 | unit | `search-filters.utils.spec.ts` (util) | return value of `hydrateUrlFilters` |
| Each entity declares the query keys it owns · Page-owned keys survive a module write | AC11 | unit | `search-filters.component.spec.ts` (component) | `router.navigate` spy payload |
| Each entity declares the query keys it owns · Leads hydration is unchanged | own — regression guard for `/leads` and `/my-leads` | unit | `search-filters.utils.spec.ts` (util) | return value equals today's `handleFiltersFromApi` output |
| Each entity declares the query keys it owns · The Lead Hub provider alias still resolves | own — the one kept alias, producer `provider.component.html:641` | unit | `search-filters.utils.spec.ts` (util) | return value |
| Credential-gated filters are refused at the URL door · A wholesaler's ZIP and Disable reason deep link is ignored | AC5, AC6 | unit | `search-filters.utils.spec.ts` (util) | return value |
| Credential-gated filters are refused at the URL door · An admin keeps the same deep link | AC4* — positive control: the gate is per credential, not a blanket drop | unit | `search-filters.utils.spec.ts` (util) | return value |
| Credential-gated filters are refused at the URL door · My Tickets gates Unread and Tags per credential | AC7 | unit | `search-filters.utils.spec.ts` (util) | return value |
| Credential-gated filters are refused at the URL door · The modal reads the same map | AC8 | unit | `filters-more.component.spec.ts` (component) | DOM testids + `canUse()` |
| Credential-gated filters are refused at the URL door · A gated mount still emits exactly once | AC4 | unit | `search-filters.component.spec.ts` (component) | `filtersChanged` emission count + payload |
| Credential-gated filters are refused at the URL door · A customer deep link does not light the admin filter | AC5 | verify·e2e · A customer deep link does not light the admin filter | running app `/auto-match?zips=30301` as `ilya-wholesaler` then `ilya-admin` | chips, request query, URL |
| AutoMatch, My Tickets and QualityHub write their filters to the URL · Picking a State on AutoMatch writes the URL | AC11 | verify·e2e · Picking a State on AutoMatch writes the URL | running app `/auto-match` as `ilya-admin` | URL, one request, chip removal |
| AutoMatch, My Tickets and QualityHub write their filters to the URL · A reload restores the applied filters | AC11 | verify·e2e · A reload restores the applied filters | running app `/auto-match?page=1&state=GA` | chip, select, request |
| AutoMatch, My Tickets and QualityHub write their filters to the URL · My Tickets and QualityHub write too | AC11 | verify·e2e · My Tickets and QualityHub write too | running app `/issues`, `/lead-hub` as `ilya-admin` | URL, reload, chips |
| AutoMatch, My Tickets and QualityHub write their filters to the URL · My leads still owns its URL | own — paired negative for the `handleRoute` change | verify·e2e · My leads still owns its URL | running app `/my-leads` | URL unchanged after a filter |
| The panel follows the URL when the browser navigates · Back restores the previous filters | AC11 | unit | `search-filters.component.spec.ts` (component) | emission per `queryParams` push, replaced payload |
| The panel follows the URL when the browser navigates · A page-owned-only change is a no-op | AC11 | unit | `search-filters.component.spec.ts` (component) | no emission, store untouched |
| The panel follows the URL when the browser navigates · A URL-driven hydration never writes back | own — back-trap guard | unit | `search-filters.component.spec.ts` (component) | `router.navigate` / `location.replaceState` spies not called |
| The panel follows the URL when the browser navigates · The module's own navigation does not echo into a second request | own — regression guard (living "emits once more") | unit | `search-filters.component.spec.ts` (component) | emission count |
| The panel follows the URL when the browser navigates · Browser Back on AutoMatch | AC11 | verify·e2e · Browser Back on AutoMatch | running app `/auto-match` as `ilya-admin` | `page.goBack()` / `goForward()`, chip, request, history length |
| The panel follows the URL when the browser navigates · Browser Back on the lead feed | own — `/leads` control for the shared change | verify·e2e · Browser Back on the lead feed | running app `/leads` as `ilya-wholesaler` | chip, request count |
| Page navigations on a URL-synced host keep the filter query · Closing the lead editor keeps the filters | AC11 | verify·manual | running app `/lead-hub?state=GA` as `ilya-admin` (needs a lead in the hub list — shared data) | URL, chip, request count |
| Page navigations on a URL-synced host keep the filter query · Paging keeps the filters | AC11 | verify·manual | running app `/lead-hub?state=GA` (needs >24 matching leads — shared data) | URL, chip |
| Switching ZIP mode on AutoMatch asks for confirmation · Turning Use ZIPs on asks first | AC2 | unit | `filters-more.component.spec.ts` (component) | `MatDialog.open` fake called with `on` data; draft unchanged |
| Switching ZIP mode on AutoMatch asks for confirmation · Cancel reverts the chip | AC2 | unit | `filters-more.component.spec.ts` (component) | chip state, draft, no `filterChoice` report |
| Switching ZIP mode on AutoMatch asks for confirmation · Confirming applies the switch | AC2 | unit | `filters-more.component.spec.ts` (component) | draft + section testids |
| Switching ZIP mode on AutoMatch asks for confirmation · Turning Use ZIPs off asks too | AC2 | unit | `filters-more.component.spec.ts` (component) | dialog data `off`, draft `zips` |
| Switching ZIP mode on AutoMatch asks for confirmation · A switch with nothing to leave behind asks nothing | AC2 — main's `hasOpposite` condition | unit | `filters-more.component.spec.ts` (component) | `MatDialog.open` not called; draft in ZIP mode |
| Switching ZIP mode on AutoMatch asks for confirmation · Other entities never see the dialog | own — `/leads` and `/my-leads` modal unchanged | unit | `filters-more.component.spec.ts` (component) | `MatDialog.open` not called |
| Switching ZIP mode on AutoMatch asks for confirmation · Admin round trip with Cancel and confirm | AC2 | verify·e2e · Admin round trip with Cancel and confirm | running app `/auto-match` modal as `ilya-admin` | dialog titles, Cancel, sections |
| AutoMatch Status is offered in All filters at every width · Status renders on desktop | AC1 | unit | `filters-more.component.spec.ts` (component) | `filters-field-activity` present; leads `filters-field-status` absent |
| AutoMatch Status is offered in All filters at every width · Top bar and modal share Status | AC1 | unit | `search-filters.store.spec.ts` (store) | draft seeded from applied `activity`; `applyDraft` clears it |
| AutoMatch Status is offered in All filters at every width · Status under County at 1440 | AC1 | verify·e2e · Status under County at 1440 | running app `/auto-match` modal @1440 and @375 | section order, testids |
| My Tickets offers no Rate comment filter · A Rate comment deep link is ignored | AC10 | unit | `search-filters.component.spec.ts` (component) | emission payload |
| My Tickets offers no Rate comment filter · The mapper no longer knows the key | AC10 | unit | `issues-filters.utils.spec.ts` (util) | return value has no property |
| My Tickets offers no Rate comment filter · Support modal without Rate comment | AC10 | verify·e2e · Support modal without Rate comment | running app `/issues` modal as `ilya-admin` @1440 | section list, no testid |
| State is the canonical deep-link key on every host · A plural states key is not a filter | AC9 | unit | `search-filters.utils.spec.ts` (util) | return value for both configs |
| State is the canonical deep-link key on every host · QualityHub state deep link filters | AC9 | verify·e2e · QualityHub state deep link filters | running app `/lead-hub?state=GA` as `ilya-admin` | chip, select, request |
| State is the canonical deep-link key on every host · A states deep link is ignored on both hosts | AC9* — our reading: one canonical key, no alias (Decisions) | verify·e2e · A states deep link is ignored on both hosts | running app `/auto-match?states=GA`, `/lead-hub?states=GA` | no chip, unfiltered request, URL rewritten |
| ZIP mode is a draft-level switch that replaces State and County · Switching ZIP mode on parks the geo draft | AC3 | unit | `search-filters.store.spec.ts` (store) | `getDraftFilters()` / `getDraftResult()` |
| ZIP mode is a draft-level switch that replaces State and County · Switching ZIP mode off brings State and County back | AC3 | unit | `search-filters.store.spec.ts` (store) | `getDraftResult()` |
| ZIP mode is a draft-level switch that replaces State and County · The payload drops geo while ZIP mode is on | AC3* — the parked geo must never reach the request | unit | `search-filters.utils.spec.ts` (util) | `filtersToAPI` return value |
| ZIP mode is a draft-level switch that replaces State and County · Chips hide the parked geo | AC3* — a parked State must not show as applied | unit | `search-filters.utils.spec.ts` (util) | `handleFiltersChipsLabel` return value |
| ZIP mode is a draft-level switch that replaces State and County · The top bar shows the parked State again | AC3 | unit | `filters.component.spec.ts` (component) | State select presence + value |
| ZIP mode is a draft-level switch that replaces State and County · QA path — State and County survive a ZIP round trip | AC3 | verify·e2e · QA path — State and County survive a ZIP round trip | running app `/auto-match` as `ilya-admin` | chips, request query, URL |
| ZIP mode is a draft-level switch that replaces State and County · A deep-linked ZIP list hydrates into ZIP mode | own — unchanged control (existing spec, reuse) | unit | `search-filters.utils.spec.ts` (util, existing test kept) | return value |
| ZIP mode is a draft-level switch that replaces State and County · The mode flag never becomes a chip; each ZIP does | own — unchanged control (existing spec, reuse) | unit | `search-filters.utils.spec.ts` (util, existing test kept) | return value |
| ZIP mode is a draft-level switch that replaces State and County · The modal swaps geo sections for the ZIP input | own — unchanged control (existing spec, reuse) | unit | `filters-more.component.spec.ts` (component, existing test kept) | DOM testids |
| ZIP mode is a draft-level switch that replaces State and County · The ZIP input writes the draft | own — unchanged control (existing spec, reuse) | unit | `filters-more.component.spec.ts` (component, existing test kept) | `getDraftFilters().zips` |
| ZIP mode is a draft-level switch that replaces State and County · The top bar hides State while ZIP mode is applied | own — unchanged control (existing spec, reuse) | unit | `filters.component.spec.ts` (component, existing test kept) | State select presence |
| ZIP mode is a draft-level switch that replaces State and County · Leads modal geo sections are unaffected | own — unchanged control (existing spec, reuse) | unit | `filters-more.component.spec.ts` (component, existing test kept) | DOM testids |
| Entity schemas for Automatch and Issues · Automatch schema resolves | AC1, AC5, AC6, AC9 | unit | `search-filters.store.spec.ts` (store) | `getConfig()` fields |
| Entity schemas for Automatch and Issues · Issues schema resolves | AC7, AC10 | unit | `search-filters.store.spec.ts` (store) | `getConfig()` fields |
| Entity schemas for Automatch and Issues · Leads and orders schemas are unchanged | own — regression guard | unit | `search-filters.store.spec.ts` (store) | `getConfig()` fields |
| Entity schemas for Automatch and Issues · Non-lead entities start from empty defaults | own — unchanged control (existing spec, reuse) | unit | `search-filters.store.spec.ts` (store, existing test kept) | `getDefaultFilters()` |
| Entity schema for Lead Hub · Lead Hub schema resolves | AC11 | unit | `search-filters.store.spec.ts` (store) | `getConfig()` fields |
| Entity schema for Lead Hub · A stale chat key still never hydrates | own — the allow-list replaces the deny-list without losing it | unit | `search-filters.component.spec.ts` (component, existing `describe.each` rewritten) | emission payload |
| Entity schema for Lead Hub · Lead Hub starts from empty defaults | own — unchanged control (existing spec, reuse) | unit | `search-filters.store.spec.ts` (store, existing test kept) | `getDefaultFilters()` |
| Credential-gated modal sections · Wholesaler sees the ungated set only | AC10 | unit | `filters-more.component.spec.ts` (component) | DOM testids |
| Credential-gated modal sections · Support user sees the gated issue sections | AC10 | unit | `filters-more.component.spec.ts` (component) | DOM testids |
| Credential-gated modal sections · Automatch admin-only controls | own — unchanged control (existing spec, reuse) | unit | `filters-more.component.spec.ts` (component, existing test kept) | DOM testids |
