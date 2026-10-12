**Capability: search-filters** (spec: `.claude/specs/search-filters/spec.md`)
Already true (living spec — gate context, not re-certified): four range sections (Lead price, Square footage, Lot size, Years of ownership) with two-way inputs + bucket slider, bucket payload semicolon-joined on `lead_details[*]`, one hull chip per range section labeled identically from the slider and from a raw saved-filter string, Reset returns ranges to bounds, chips/count/URL deep-link/saved-filter hydration all generic over `lead_details[*]` keys.

## ADDED Requirements
### Requirement: Year built filter section
The LeadFeed More Filters modal SHALL render a Year built section as the right column's item directly after Years of ownership and before Occupancy, built from the `year` lead param once the backend exposes it as a filter (`filter: true` — the BE-ask of this ticket; today it is `filter: false`), with the same section title/icon markup and the same `app-filters-range` bucket slider (placeholders `Min year` / `Max year`), writing the `lead_details[year]` form control; the orders (MyCRM) modal SHALL keep its chip-group Year built unchanged.
#### Scenario: Section renders once the year param is a filter
- Given the enums cache holds `owned_years` (`filter: true`) and `year` (`filter: true`, the 8-bucket enum) · When the leads modal renders · Then `filters-field-year` is present, it is the next `filters-more__section` sibling after `filters-field-owned_years`, its slider receives `mode="bucket"`, `fieldLabel="Year built"`, `groupKey="range:year"`, placeholders `Min year` / `Max year`, and `form.controls['lead_details[year]']` exists
#### Scenario: Absent while the backend keeps year filter false
- Given an enums cache whose `year` param is `filter: false` (today's backend), or with no `year` param at all · When the leads modal renders · Then no `filters-field-year` section exists and no `lead_details[year]` control is registered
#### Scenario: Orders modal is unchanged
- Given the store configured for entity `orders` · When the modal renders · Then `filters-field-year_built` (chip group) renders as today and no `filters-field-year` range section exists
#### Scenario: Year built sits under Years of ownership, styled the same
- Given `/leads` at 1440px with More Filters open · When the right column renders · Then the Year built section follows Years of ownership with the same title row (icon + 12px title), the same 44px Min/Max fields with `to` separator, the same red dual-handle track, and the only visible difference is the labeled ticks of the mockup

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

### Requirement: Year built behaves like Years of ownership
The Year built inputs and handles SHALL follow the bucket slider's deployed rules — handles walk the boundary axis, typed values snap to bucket edges and clamp to the scale, min/max swap on blur, a side parked on its edge is no constraint and shows an empty field (the bound after the user's own clamp) — with the open-start edge mirroring the open-end edge: a handle released on an interior boundary excludes the edge bucket, while a typed value at or beyond the floor/ceiling includes it.
#### Scenario: Interior boundary excludes the edge bucket
- Given the year slider with nothing selected · When the max handle is released on boundary 7 · Then the control emits the seven buckets `1800-1900 … 2000-2010` (no `2010-2025`), each tagged `groupKey range:year`, and the Max field reads `2010`; and when the min handle is released on boundary 1 the emission starts at `1900-1950` and the Min field reads `1900`
#### Scenario: Typed values snap and clamp to the year stops
- Given the year slider · When the user types Min `1960` and Max `1995` and blurs · Then the fields read `1950` and `2000` and the emission is `1950-1970;1970-1980;1980-1990;1990-2000`; and when the user types Max `2030` the field is corrected to `2010` and the emission reaches `2010-2025`
#### Scenario: Typed edge value includes the open bucket, like Years of ownership
- Given the year slider · When the user types Min `1900` and Max `1980` and blurs · Then the min side is parked (field shows `1900`, handle at the far left) and the emission starts at `1800-1900` — the same rule by which a typed Max `50` on Years of ownership includes `50+`; and when only Min `1900` is typed with no Max, every bucket is covered and the control emits `null` (no filter), exactly as a typed Min `0` on Years of ownership today (user — certify gate: «Як Years of ownership»)
#### Scenario: Swap on blur
- Given Min `2005` and Max `1975` typed · When the second field blurs · Then the values swap to Min `1970` / Max `2010` after snapping

### Requirement: Year built request payload and chip
A Year built selection SHALL reach the leads request as `lead_details[year]` holding the covered backend bucket values semicolon-joined, SHALL count as one active filter, SHALL render as ONE chip `Year built: <range>` whose text is identical whether built by the slider or from a raw saved-filter/deep-link string (`<1900 - 1950`, `1950 - 2010`, `2000 - 2010+`, `<1900`, `2010+`, no thousands separators), SHALL be removable as a whole, and SHALL round-trip through the URL and a saved filter.
#### Scenario: Payload keeps backend values
- Given a draft `lead_details[year]` holding the options for `1900-1950` and `1950-1970` · When `filtersToAPI` runs · Then it carries `lead_details[year] = '1900-1950;1950-1970'`
#### Scenario: Raw string renders the same chip as the slider
- Given filters `lead_details[year] = '1800-1900;1900-1950'` as a raw string · When the chips build · Then exactly one chip reads `Year built: <1900 - 1950` with `_id` `range:year`; a raw `'2010-2025'` reads `Year built: 2010+`; a raw `'1800-1900'` reads `Year built: <1900`; a raw `'2000-2010;2010-2025'` reads `Year built: 2000 - 2010+`
#### Scenario: Removing the chip clears the key
- Given filters holding `lead_details[year]` (array or raw string) · When `removeFilter` runs for the `range:year` chip · Then `lead_details[year]` is `null` and no other key changes
#### Scenario: Deep link and saved filter survive the door
- Given the query `{ 'lead_details[year]': '1950-1970;1970-1980' }` · When `handleFiltersFromApi` runs · Then the key is kept verbatim as a string and `countActiveFilters` counts it as 1
#### Scenario: URL round trip restores the selection
- Given `/leads` with More Filters open · When the user drags the Year built max handle to `2010` and presses Show results · Then the URL carries `lead_details[year]=…;2000-2010`, the chip `Year built: <1900 - 2010` renders above the list, and after a reload the chip is back and reopening the modal shows the handle on the same stop
#### Scenario: Leads request carries the key
- Given a Year built selection applied · When the `POST /leads/all` body is captured · Then it contains `lead_details[year]` with the semicolon-joined buckets and no other new key
#### Scenario: Live count reacts on dev
- Given More Filters open on `/leads` with the premium `ilya-wholesaler@` account · When only `<1900` is selected (max handle on boundary 1) · Then the footer count drops well below the unfiltered total and the list after Show results shows only pre-1900 leads (DB: 36 of the 2000 newest visible leads)
#### Scenario: Analytics flags the key premium
- Given a Year built selection applied · When the `filter_applied` dataLayer event is built · Then `lead_details[year]` appears in `filter_name` with `is_premium` true

## MODIFIED Requirements
### Requirement: Range sections with two-way inputs and slider
The five range sections (Lead price, Square footage, Lot size, Years of ownership, Year built) SHALL each render min/max number inputs and a dual-handle slider that stay in sync in both directions, with bound labels per design; inputs SHALL accept only numbers, clamp out-of-range values to the section bounds, and swap min/max on blur when min exceeds max. A bucket scale MAY be open at its start as well as at its end: an open-start bucket is captioned `<floor` and included by any typed value at or below the floor, exactly as the open-end bucket is captioned `ceiling+` and included by any typed value at or above the ceiling.
_Was: four range sections; bucket scales open only at the end._
#### Scenario: Input drives handle and back
- Given the Square footage section · When the user types 1000 into Min · Then the lower slider handle moves to 1000; when the user drags the upper handle to 3000, the Max input reads 3000
#### Scenario: Swap on blur
- Given Min 4000 and Max 1000 typed · When the Max input blurs · Then the values swap to Min 1000 / Max 4000
#### Scenario: Clamp to bounds
- Given Years of ownership (bounds 0…50+) · When the user types 99 into Max and blurs · Then the value clamps to the upper bound
#### Scenario: Empty range is no filter
- Given a range section with both inputs cleared · When the form emits · Then no range param is present in the store filters and no selected-filter chip renders for it
#### Scenario: Year built clamps to its own stops
- Given Year built (scale `<1900…2010+`) · When the user types 1850 into Min and 2030 into Max and blurs · Then the fields show `1900` and `2010`, both handles sit on the outer stops and the filter is empty (every bucket covered means nothing narrowed)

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

### Requirement: Reset all filters
The "Reset all filters" footer button SHALL clear every selection in the modal, reset the ranges to their default bounds, and return the footer to the empty state.
_Was: unchanged wording; the scenario counted four ranges._
#### Scenario: Full reset
- Given chips and ranges selected · When the user clicks "Reset all filters" · Then all chips deselect, all five ranges (Year built included) return to their bounds and the footer is disabled again; the reset is a modal draft, so the selected-filter chips above the list stay until Show results applies it (observed in verify round 1, the same for Years of ownership — the living-spec wording «chips above the list clear» was looser than the deployed behavior)

## Spec map
| Requirement · Scenario | AC | Route | Target | Assert via |
|-------------------------|----|-------|--------|------------|
| Year built filter section · Section renders once the year param is a filter | AC1 | unit | `filters-more.component.spec.ts` (component) | DOM `filters-field-year` next sibling of `filters-field-owned_years`; fake slider inputs; `form.controls` key |
| Year built filter section · Absent while the backend keeps year filter false | own — user, plan gate: «Чекати на бек» — no section and no control until the BE sets `filter: true` | unit | `filters-more.component.spec.ts` | section + control absent |
| Year built filter section · Orders modal is unchanged | own — regression of the orders `year_built` chip group | unit | `filters-more.component.spec.ts` | `filters-field-year_built` present, `filters-field-year` absent |
| Year built filter section · Year built sits under Years of ownership, styled the same | AC1 | verify·manual | running app `/leads` @ mockup 34081, 1440px + 375px | screenshot vs mockup, computed box of fields/title vs Years of ownership |
| Year built scale stops · Open-edge parsing of the year enum | AC2 | unit | `filters-range.utils.spec.ts` (NEW, pure) | `withOpenEdges` + `bucketScale`/`bucketBounds` return values |
| Year built scale stops · Captions and tick labels | AC2 | unit | `filters-range.component.spec.ts` (NEW, component) | `__bound` text, `filters-range-tick-labels` children text, input `min`/`max` attrs |
| Year built scale stops · Other range sections keep unlabeled ticks | own — parity guard for the four existing sliders | unit | `filters-range.component.spec.ts` | no tick-label container, captions `0`/`50+` |
| Year built scale stops · Slider matches the mockup | AC2 | verify·manual | running app `/leads` @ mockup 34081 | visual + Years of ownership unchanged |
| Year built behaves like Years of ownership · Interior boundary excludes the edge bucket | AC3 | unit | `filters-range.component.spec.ts` | `change` on handle → `onChange` payload values + field text |
| Year built behaves like Years of ownership · Typed values snap and clamp to the year stops | AC3 | unit | `filters-range.component.spec.ts` + `filters-range.utils.spec.ts` (`snapBucketRange`) | field text + emitted values |
| Year built behaves like Years of ownership · Typed edge value includes the open bucket, like Years of ownership | AC3* — our reading: the open-start edge mirrors the deployed open-end rule | unit | `filters-range.component.spec.ts` | emission includes `1800-1900`, handle `aria-valuenow` 0 |
| Year built behaves like Years of ownership · Swap on blur | AC3 | unit | `filters-range.component.spec.ts` | field text after blur |
| Year built request payload and chip · Payload keeps backend values | AC3 | unit | `search-filters.utils.spec.ts` (`filtersToAPI`) | return value |
| Year built request payload and chip · Raw string renders the same chip as the slider | AC3* — chip wording for the edges is ours | unit | `search-filters.utils.spec.ts` (`handleFiltersChipsLabel`) + `filters-range.utils.spec.ts` (`formatBucketRangeLabel` opts) | chip `_id`/`chipsLabel` |
| Year built request payload and chip · Removing the chip clears the key | AC3 | unit | `search-filters.utils.spec.ts` (`removeFilter`) | return value |
| Year built request payload and chip · Deep link and saved filter survive the door | AC3 | unit | `search-filters.utils.spec.ts` (`handleFiltersFromApi`, `countActiveFilters`) | return values |
| Year built request payload and chip · URL round trip restores the selection | AC3 | verify·e2e | `.claude/e2e/search-filters/ISTL-7787.pending.spec.ts` · URL round trip restores the selection | URL param, chip text, reload, handle `aria-valuenow` |
| Year built request payload and chip · Leads request carries the key | AC3 | verify·e2e | `.claude/e2e/search-filters/ISTL-7787.pending.spec.ts` · Leads request carries the key | `page.waitForRequest` body of `POST /leads/all` |
| Year built request payload and chip · Live count reacts on dev | own — the only proof search-service honors `year` (BE not checked out) | verify·manual | running app `:4203` `/leads`, premium `ilya-wholesaler@` | footer count before/after, list contents; shared data → never an e2e assertion |
| Year built request payload and chip · Analytics flags the key premium | own — `is_premium` would misreport the new key | verify·manual | running app, `dataLayer` inspection | `filter_applied` payload |
| Range sections with two-way inputs and slider · Year built clamps to its own stops | AC3 | unit | `filters-range.component.spec.ts` | field text, `onChange(null)` |
| Range sections with two-way inputs and slider · (4 carried-over scenarios) | — | reuse | living spec, unchanged (verify, ISTL-7405) | not re-certified |
| Range selections serialize to the unchanged request contract · Year built bucket mapping | AC3 | unit | `search-filters.utils.spec.ts` | `filtersToAPI` return value |
| Range selections serialize … · (3 carried-over scenarios) | — | reuse | living spec, unchanged | not re-certified |
| Reset all filters · Full reset | AC3 | verify·manual | running app `/leads` More Filters footer | Year built handles back on the outer stops, fields empty, chip gone |
