# Capability: Admin provider pings
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Ping reject-code type covers all backend reject codes
The `PingRejectCode` model type SHALL include every reject code the backend writes to ping records (`missed_required_params`, `geo_not_found`, `low_population`, `cant_generate_lead`, `no_subscriptions`, `hardcoded_blocked`, `duplicate_phone`, `duplicate_address`, `outside_working_hours`).

#### Scenario: Rejected ping with a new-generation code renders its reason
- Given a ping rejected with `reject_code = outside_working_hours`
- When an admin opens its details dialog from the Pings list
- Then the "Rejected reason" section shows `code: outside_working_hours` with its `detail` payload, and the build type-checks with that literal assignable to `PingRejectCode`

_Provenance:_ ISTL-7514 · verify · `/provider-pings` ping-details dialog

### Requirement: Pings list offers a reject-code filter
The admin Pings list SHALL offer a "Reject code" select alongside the Provider/Status/Date filters, listing "Any" plus every `PingRejectCode` value.

#### Scenario: Filter control renders all codes
- Given the admin Pings list has loaded
- When the admin opens the Reject code select
- Then it offers "Any" and all 9 reject codes, and the select is keyboard-operable with a visible label

#### Scenario: New filter field matches its siblings visually
- Given the filters row renders Provider, Status, Date range
- When the Reject code field is added
- Then it sits in the same row with the same field height as the Status field and the longest code label is not truncated

_Provenance:_ ISTL-7514 · `provider-pings.component.spec.ts` · unit (visual scenario: verify)

### Requirement: Reject-code selection drives the pings query
Selecting a reject code SHALL update the list filters, reset pagination to page 1, and re-request the pings list with `reject_code` in the query; clearing filters SHALL reset it.

#### Scenario: Selecting a code refetches from page 1
- Given the store is on page 3 with no filters
- When `changeFilter('reject_code', 'outside_working_hours')` is invoked
- Then the pings request is issued with page 1 and a filters payload containing `reject_code: 'outside_working_hours'`

#### Scenario: Reject-code param serialized on the wire
- Given filters contain `reject_code: 'outside_working_hours'`
- When `PingsService.getAll` executes
- Then the HTTP request to `/pings/all` carries `reject_code=outside_working_hours`; and given `reject_code: null`, then the param is absent

#### Scenario: Clear filters resets reject code
- Given `reject_code` is the only active filter (so `isFilterEmpty()` is false)
- When `clearFilters()` is invoked
- Then filters return to the empty shape including `reject_code: null`, `isFilterEmpty()` is true, and the list refetches

_Provenance:_ ISTL-7514 · `provider-pings.store.spec.ts`, `pings.service.spec.ts`, `provider-pings.component.spec.ts` · unit
