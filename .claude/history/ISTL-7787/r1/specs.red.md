# ISTL-7787 — RED baseline (certify)

Combined run: `fe-check.sh ISTL-7787 test <4 specs>` → 🟢 tsc clean · 🔴 **28 red / 20 green-already** among the 48 new tests
(pre-existing tests in the two touched files all still pass: 18 in filters-more, 29 in search-filters.utils).
No compile / import / setup error: every red is an assertion or a missing export reached through a namespace cast.
Logs: `/run/user/1000/istl-check/ISTL-7787/test.log`.

## filters-more.component.spec.ts (modified) — 1 red / 3 green
Setup: `FakeFiltersRangeComponent` gained `tickLabels` / `labelGrouping` inputs; `renderFiltersMore(user, leadParams)` takes an enums fixture; `leadParamsWithYear(true|false|null)`; asserts via testid `filters-field-year` + `form.controls['lead_details[year]']` (no reference to the missing enum member).
- 🔴 Section renders once the year param is a filter — `filters-field-year` not in the document (section does not exist yet)
- 🟢 Absent while the backend keeps year filter false — guard of today's behavior (user decision: no FE workaround)
- 🟢 Absent with no year param at all — guard
- 🟢 Orders modal is unchanged — regression guard (`filters-field-year_built` present, `filters-field-year` absent)

## filters-range.utils.spec.ts (NEW) — 11 red / 4 green
Technique: namespace import + loose cast for the missing members; hand-built options with `bucketRange` for the existing parser.
- 🔴 withOpenEdges tags first `<1900` / last `2010+`, keeps backend values — `withOpenEdges is not a function`
- 🔴 bucketScale floor 1900 / ceiling 2010 / openStartIndex 0 / openIndex 7 — `expected 1800 to be 1900`
- 🔴 bucketScale starts/ends on the nine-boundary axis — starts `[1800,1900,…]`
- 🔴 bucketBounds 1900…2010 — `{min:1800,max:2025}`
- 🔴 snapBucketRange Max 2030 → 2010 — got 2025 · 🔴 Min 1800 → 1900 — got 1800
- 🔴 formatBucketRangeLabel `<1900` · `<1900 - 1950` · `1950 - 2010` · `2000 - 2010+` · `2010+` — today `1,900 - 1,900`, `2,010+` (thousands separators, no open-start)
- 🟢 option values stay backend strings · 🟢 snap(1960,1995) → 1950/2000 · 🟢 snap(1975,2005) → 1970/2010 · 🟢 `5,000+` keeps grouping

## filters-range.component.spec.ts (NEW) — 11 red / 8 green
Technique: `TestBed.createComponent(FiltersRangeComponent)` (no host template → no NG8002); `tickLabels`/`labelGrouping` via guarded `setInput`; DOM-only driving (input/blur, range input/change), CVA `registerOnChange`.
- 🔴 captions `<1900` / `2010+` — received `1800` / `2025+`
- 🔴 seven interior tick labels — `filters-range-tick-labels` container null
- 🔴 inputs `min=1900` / `max=2010` — `1800` / `2025`
- 🔴 max handle on 7 → chip `Year built: <1900 - 2010` — `1,800 - 2,010`
- 🔴 min handle on 1 → chip `Year built: 1900 - 2010+`
- 🔴 typed Max 2030 → field `2010`, emission reaches `2010-2025` — clamps to 2025
- 🔴 typed Min 1900 + Max 1980 → emission includes `1800-1900` — starts at `1900-1950`
- 🔴 typed Min 1900 + Max 1980 → min parked, handle `aria-valuenow` 0 — is 1
- 🔴 typed Min 1900 only → handle 0, emits `null` (no constraint) — handle 1
- 🔴 swap Min 2005 / Max 1975 → 1970 / 2010 incl. open bucket — emission stops at `2000-2010`
- 🔴 clamp Min 1850 / Max 2030 → fields `1900` / `2010` — Min reads `1800`
- 🟢 owned_years: 9 ticks, no label container, captions `0` / `50+` (parity guard, green by nature)
- 🟢 max handle on 7 emission + fields · 🟢 min handle on 1 emission · 🟢 snap 1960/1995 → 1950/2000 · 🟢 clamp handles on 0 and 8 + `onChange(null)`

## search-filters.utils.spec.ts (modified) — 5 red / 5 green
Group key as literal `'range:year'`; mirrors the `lead_details[square]` chip test and `rawChip` helper.
- 🔴 raw `'1800-1900;1900-1950'` → ONE chip `Year built: <1900 - 1950` — got 2 per-token chips (no `RANGE_SECTIONS_BY_KEY` entry)
- 🔴 raw `'2010-2025'` → `Year built: 2010+` — `_id` is `lead_details[year]:2010-2025`, not `range:year`
- 🔴 raw `'1800-1900'` → `Year built: <1900` · 🔴 raw `'2000-2010;2010-2025'` → `Year built: 2000 - 2010+`
- 🔴 removeFilter on the `range:year` chip (raw string) → `lead_details[year]` null — `expected '1900-1950' to be null`
- 🟢 filtersToAPI joins `1900-1950;1950-1970` (generic) · 🟢 removeFilter on a slider option array · 🟢 handleFiltersFromApi keeps the string verbatim · 🟢 countActiveFilters = 1 · 🟢 bucket mapping `'1950-1970;1970-1980'` passes through, no `<`/`+`

## Contract gap raised by the component author (gate question)
Scenario «Typed edge value includes the open bucket, like Years of ownership» says typed Min `1900` ALONE "still starts at `1800-1900`". In the component, min parked + max null = every bucket covered → `normalizeSpan` emits `null` (no filter), exactly like typed Min `0` on Years of ownership today. The author kept the intent as two tests (Min 1900 + Max 1980 → emission from `1800-1900`; Min 1900 alone → `null`) and asks to reword the scenario to "typed Min 1900 with a Max".
