**Capability: search-filters** (spec: `.claude/specs/search-filters/spec.md`)
Already true (living spec — gate context, not re-certified): the More Filters modal renders enum-backed sections as checkbox-chip groups (`Enum filter sections render as multi-select checkbox-chip groups`), Source is one of them on both the leads and orders section sets (`orders-list-filters` · `Orders More Filters modal section set`), chips/URL/request serialization of `source` is unchanged by this ticket.
Also touches: orders-list-filters — the orders modal's Source section keeps its place in the section set; only the option source changes, proven here through the shared `FiltersMoreComponent`.
Also touches: lead-hub-filters — `filters-more.component.spec.ts` gains Source cases only; the lead-hub entity has no Source section (`search-filters-schema.constant.ts:42-135`), so none of its requirements changes.
Also touches: automatch-list-filters — same shared spec file; the automatch entity has no Source section (`search-filters-schema.constant.ts:331-414`), no requirement of it changes.
Also touches: issues-list-filters — same shared spec file; the issues entity has no Source section (`search-filters-schema.constant.ts:416+`), no requirement of it changes.

## ADDED Requirements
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

## MODIFIED Requirements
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

**Capability: admin-categories** (spec: `.claude/specs/admin-categories/spec.md` · _new_)
Already true: none — new capability

## ADDED Requirements
### Requirement: Category lead sources come from the enums cache
The admin Category form SHALL take its lead sources from `SettingsService.getLeadSourceOptions()` / `getLeadSourceLabels()` and SHALL NOT request `GET /api/settings/sources`: the "Lead sources" ratio dialog SHALL offer one option per distinct slug (label disambiguated with the slug when shared), the ratio table SHALL name a saved slug by that same label, and the "Lead source" (`ressurected_sources`) select SHALL list the distinct labels.
#### Scenario: Create form lists sources without the removed endpoint
- Given an admin on `/categories/create` · When the page loads and "Lead sources" → "Create source" opens · Then no request to `/api/settings/sources` was made, the console shows no 404, the Source select lists one option per distinct `lead_sources[].slug` of the enums response (8 on dev, `SMS` present), and after picking one with a ratio "Create source" is enabled
#### Scenario: Component reads both shapes from the service on init
- Given `getLeadSourceOptions()` returns the five-option fixture and `getLeadSourceLabels()` the four labels · When `ngOnInit()` runs with no route id · Then `sources` is the five options, `sourceLabels` the four labels, and `getSourceName('tiktok')` is `YouTube Ads (tiktok)` while `getSourceName('sms')` is `SMS`
#### Scenario: Resurrected-sources select lists deduplicated labels
- Given the same fakes · When the form renders · Then the "Lead source" `mat-select` has exactly the four labels as options, values equal to the labels
#### Scenario: A saved category names its slug
- Given the shared dev category "Real Estate Agent" (`lead_sources: [{ slug: 'google-ads', ratio: 1 }]`) · When `/categories/update/624589a9564ab4284800b3d7` opens · Then the Lead sources table row reads `Google Ads PPC` / `1`
#### Scenario: Removed endpoint has no caller left
- Given the worktree source · When `src/app` is grepped for `settings/sources`, `getSources(` and `LeadSources.sources` · Then there are zero hits

**Capability: admin-coupons** (spec: `.claude/specs/admin-coupons/spec.md` · _new_)
Already true: none — new capability

## ADDED Requirements
### Requirement: Coupon lead-source picker lists the backend sources
The coupon edit dialog's "Lead source" select SHALL offer `Any` plus `SettingsService.getLeadSourceLabels()`, never a hardcoded list.
#### Scenario: Picker delegates to the service
- Given `getLeadSourceLabels()` returns `['Zeta', 'SMS']` · When `CouponEditComponent` is constructed and initialized with no coupon · Then `sources` is `['Zeta', 'SMS']`

**Capability: lead-edit** (spec: `.claude/specs/lead-edit/spec.md` · _new_)
Already true: none — new capability

## ADDED Requirements
### Requirement: Lead edit source picker lists the backend sources
The lead create/edit form's "Source" select SHALL offer `SettingsService.getLeadSourceLabels()`, never a hardcoded list.
#### Scenario: Source select offers the backend labels
- Given an admin on `/leads/create` and the captured enums response · When the Source select opens · Then its options equal the distinct `lead_sources[].source` labels in order, `SMS` included

## Spec map
Tree per criterion, ticket order. The ticket numbers AC1–AC3 only; AC3 is BE-only (no rows). The Categories fix (BE comment item 5, QA return 2026-10-13) and the coupon-edit / lead-edit pickers (BE comment item 6, user decision at the research gate 2026-10-14) hang under AC2 — the criterion that sources are owned by the backend list — as `own` / `user` sub-criteria, never the ★. New e2e DOMAIN tokens `MYCRM` and `ADMIN` are a vocabulary change for the gate.

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Source filter options follow the backend lead_sources enum · LeadFeed Source chips are the deduplicated backend labels | AC1 | ★ verify·e2e | `new UI-LEADFEED-FILTER-01` · `pages/shared-sections/leads-list/search-filters.section.ts` (`allFiltersButton`) + new `pages/shared-sections/leads-list/filters-more.dialog.ts` (section `getByTestId('filters-field-source')`) | capture `GET /api/settings/enums` → chip labels === distinct `lead_sources[].source`, in order; no `SMS Marketing` chip | `src/app/modules/search-filters/components/filters-more/**`, `src/app/core/services/settings.service.ts` |
| Lead source lists are derived from the enums cache · Labels are deduplicated in backend order | AC1 | unit | `src/app/core/services/settings.service.spec.ts` (service) | return value equals the 4-label array | `src/app/core/services/settings.service.ts` |
| Source filter options follow the backend lead_sources enum · Modal maps the service labels to chip options | AC1 | unit | `src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts` (component) | `sources()` deep-equals the mapped options; fake `getLeadSourceLabels` called | `src/app/modules/search-filters/components/filters-more/**` |
| Source filter options follow the backend lead_sources enum · MyCRM modal shares the Source list | AC1 | verify·e2e | `new UI-MYCRM-FILTER-01` · new `pages/my-leads/my-leads.page.ts` reusing `search-filters.section.ts` + `filters-more.dialog.ts` | same label set on `/my-leads` | `src/app/modules/search-filters/components/filters-more/**`, `src/app/pages/my-leads/**` |
| Source filter options follow the backend lead_sources enum · A picked source is sent as its exact label | AC1* — the exact-match clause (BE comment item 4; serialization is INHERITED, one control) | verify·e2e (test deferred — user, verify gate) | `new UI-LEADFEED-FILTER-03` · `leads-feed.page.ts` + `filters-more.dialog.ts`, own seeded lead (`source: 'SMS'`) | `POST /leads/all` body `source` holds `SMS` verbatim; seeded lead listed; absent under `Facebook` | `src/app/modules/search-filters/**` |
| Lead source lists are derived from the enums cache · A cold cache yields empty lists | AC1 · own — a mount before the resolver must not throw | unit | `settings.service.spec.ts` (service) | `[]` from both methods, no throw | `src/app/core/services/settings.service.ts` |
| Enum filter sections render as multi-select checkbox-chip groups · Source chips come from lead_sources | AC1 · own — living-spec requirement amended, its chip-group behavior unchanged | verify·e2e | `UI-LEADFEED-FILTER-01` (same test — the chips are real checkboxes in the Source section) | the Source section renders `app-filters-chip-group` checkboxes | `src/app/modules/search-filters/components/filters-more/**` |
| Lead card source chip unchanged | own — `LeadSources.style/canonical` survive the static's removal | verify·e2e | `UI-LEADFEED-FLOW-01` existing (reuse, no new test) | a lead card renders with its source chip | `src/app/shared/classes/sources.ts`, `src/app/pages/leads/leads-list/lead-item/**` |
| Source filter options follow the backend lead_sources enum · A source added on the backend appears without an FE change | AC2 | ★ verify·e2e | `new UI-LEADFEED-FILTER-02` · `leads-feed.page.ts` + `filters-more.dialog.ts`, `page.route('**/api/settings/enums')` appending one row | `QA Source` chip present with the mock, absent without | `src/app/modules/search-filters/components/filters-more/**`, `src/app/core/services/settings.service.ts` |
| Lead source lists are derived from the enums cache · A label unknown to the FE passes through | AC2 | unit | `settings.service.spec.ts` (service) | `'Pigeon Post'` is the last label | `src/app/core/services/settings.service.ts` |
| Category lead sources come from the enums cache · Create form lists sources without the removed endpoint | AC2 · own — QA return 2026-10-13: BE PR #890 removed `/settings/sources`, Categories must follow the backend list like the filter | verify·e2e | `new UI-ADMIN-READ-01` · new `pages/categories/category.page.ts` (+ `pages/main-menu/menu-options-admin.ts`), admin `provideAdminWholesalerUser()` | zero requests to `/api/settings/sources`, no console 404, Source select options = distinct slugs of the enums response, `SMS` present, "Create source" enabled after pick + ratio | `src/app/pages/admin/categories/category/**`, `src/app/core/services/settings.service.ts` |
| Lead source lists are derived from the enums cache · Options are one per slug with shared labels disambiguated | AC2 · own — BE prices by slug (`leadUtils.js:1026`), so the ratio dialog dedups by slug with a `(slug)` suffix on a shared label | unit | `settings.service.spec.ts` (service) | five options, exact `slug`/`source` pairs in order | `src/app/core/services/settings.service.ts` |
| Category lead sources come from the enums cache · Component reads both shapes from the service on init | AC2 · own — Categories must not call the removed endpoint | unit | `src/app/pages/admin/categories/category/category.component.spec.ts` (component, new) | `sources`, `sourceLabels`, `getSourceName('tiktok')` / `('sms')`; the settings fake is `Pick<…,'getLeadSourceOptions'∣'getLeadSourceLabels'>` so any HTTP path is a TypeError | `src/app/pages/admin/categories/category/**` |
| Category lead sources come from the enums cache · Resurrected-sources select lists deduplicated labels | AC2 · own — the second source picker on the same form | unit | `category.component.spec.ts` (component) | the `ressurected_sources` `mat-select` options = 4 labels | `src/app/pages/admin/categories/category/**` |
| Category lead sources come from the enums cache · A saved category names its slug | own — a saved slug still resolves to its label on the shared seed (read-back evidence; the unit row «Component reads both shapes» certifies `getSourceName`) | verify·manual | running app `/categories/update/624589a9564ab4284800b3d7` (shared seed, read only) | table row `Google Ads PPC` / `1` | `src/app/pages/admin/categories/category/**` |
| Category lead sources come from the enums cache · Removed endpoint has no caller left | AC2 · own — the 404 cannot return through another path | check | `grep -rnE "settings/sources|settingsService\.getSources\(|LeadSources\.sources\b" <worktree>/src/app` | exit 1, 0 hits — not e2e: a source grep, nothing a browser shows | `src/app/**` |
| Lead edit source picker lists the backend sources · Source select offers the backend labels | AC2 · user — research gate 2026-10-14 | verify·e2e | `new UI-ADMIN-READ-02` · new `pages/lead-edit/lead-edit.page.ts`, admin | Source `mat-select` options = distinct labels of the captured enums response, `SMS` included | `src/app/pages/leads/lead-edit/**`, `src/app/core/services/settings.service.ts` |
| Coupon lead-source picker lists the backend sources · Picker delegates to the service | AC2 · user — research gate 2026-10-14 | unit | `src/app/pages/admin/coupons-list/coupon-edit/coupon-edit.component.spec.ts` (component, new) | `sources` equals the fake's labels (fails if reverted to the hardcoded list) | `src/app/pages/admin/coupons-list/coupon-edit/**` |

Unit scenarios exist (9) → the Specs step runs. `leads-filters.component.ts` (unmounted legacy) gets no row — its spec fake is extended so the existing county scenarios keep compiling.
