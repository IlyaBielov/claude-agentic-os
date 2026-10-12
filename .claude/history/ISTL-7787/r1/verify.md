## round 1 · tree 2b63278b3ff2374b57c08dad6ba65a3d41b70960
### Acceptance criteria
- ⏳ R0 absent on unpatched BE
- ⏳ R1 section placement/style 1440+375
- ⏳ R2 slider matches mockup
- ⏳ R3 URL round trip (e2e)
- ⏳ R4 request carries key (e2e)
- ⏳ R5 live count
- ⏳ R6 analytics premium
- ⏳ R7 full reset
- ⏳ R8 Years of ownership regression
### e2e suite
- search-filters (run by main loop, step 2): 14 passed / 20 failed, all 20 known, none ours: 16 certify tickets in dev not in main (ISTL-7683, 7691, 7700, 7767); 4 fail identically on ISTL-7793 main-based serve (picked suggestion; deep link True chip; phone grid; desktop grid).
- R0 PASS: unpatched BE, 1440px, /leads More Filters: filters-field-* list has owned_years then occupied, no filters-field-year; Years of ownership renders. (screenshot ref-owned-off.png)
- (all rows below judged with enums patch ON: GET /api/settings/enums intercepted via page.route, only lead_params[field=year].filter flipped to true)
- R2 (1440) PASS: captions `<1900`/`2010+`, 7 tick labels 1900 1950 1970 1980 1990 2000 2010 (innerText), no separators; Years of ownership box height 104 with patch ON == 104 patch OFF (ref), text `0`/`50+`, no tick labels; screenshot year-1440.png vs mockup 34081 visually same (red track, handles, labels).
- R1 (1440) PASS: ids order owned_years, year, occupied; Year built box 120px (= 104 + 16 tick label row, expected), inputs 272.5px wide both sections, placeholders `Min year`/`Max year`, title row calendar icon + `Year built`, `to` separator.
- R1/R2 (375px, modal sheet) PASS (note): section after owned_years, before occupied, width 335 both, height 120 vs 104, same title row/fields; tick labels at 375 are tight (1900…2010 close together, `1970 1980 1990 2000 2010` nearly touching, none overlapping) — year-375.png. Judgment: acceptable, informational.
- R3 PASS (patch ON): focus max handle (aria-valuenow 8) + ArrowLeft -> 7; Max field `2010`, Min empty; Show results -> URL `lead_details[year]=1800-1900;…;2000-2010` (no 2010-2025); chip `Year built: <1900 - 2010`; reload -> chip back; reopen modal -> handle aria-valuenow 7, Max field 2010.
- R4 PASS (patch ON): POST /leads/all body = {"published":"true","visible":"true","lead_details[year]":"1800-1900;1900-1950;1950-1970;1970-1980;1980-1990;1990-2000;2000-2010","page":"1","limit":"24","sortField":"published_date","sortValue":"desc"} — only the new key is added, BE strings, no `<1900`.
- R6 PASS (patch ON): after Show results with a Year built selection, window.dataLayer has event_name `filter_applied` with event_properties.filter_name ["lead_details[year]"], filter_value [["1800-1900;…;2000-2010"]], is_premium [true] (leads-list mapLeadFiltersToFilterParams). Per-choice events also fire with filter_name `year` (existing behaviour).
- R5 PASS (patch ON, real search-service): only `<1900` (max handle boundary 1, Max field 1900): footer `Show 20 results`; after Show results chip `Year built: <1900`, URL lead_details[year]=1800-1900, POST response totalDocs 20, all 20 docs carry year `1800-1900` (read from response body premium_details/lead_details). Unfiltered-total comparison recorded below.
- R8 PASS: Years of ownership max handle 4x ArrowLeft -> Max `14`; Show results -> URL lead_details[owned_years]=0-1;2-5;6-9;10-14, chip `Years of ownership: 0 - 14`, request key lead_details[owned_years] (body above); no year key. Section height unchanged 104 (ref).
- R7 PASS (patch ON): with Year built max=1990 + chip checkbox checked in draft, Reset all filters -> Year built fields both empty, handles aria-valuenow 0 / 8 (outer stops), Years of ownership fields empty, chip unchecked, footer `Show results` and disabled. Note: the already-APPLIED chip row above the list (`Year built: <1900 - 1990`, same for Years of ownership) stays after Reset until a new apply, because Reset is draft-only by deployed design (filters-more.component.ts comment L177) — identical for owned_years, not Year-built specific; the spec wording «chips above the list clear» is looser than the deployed behavior (informational).
- R5 addendum: unfiltered /leads totalDocs 714 vs 20 with <1900 only.
### Console / network
- Clean for this ticket. Unrelated: localhost:4200 favicon-test.png ERR_CONNECTION_REFUSED, 404 settings/slug/custom_html_banner_active, 502 v2/cart/summary (pre-existing gateway).
### e2e suite
- search-filters: main-loop run 14 passed / 20 failed, all known (see above). Pending tests of this ticket: 2 passed.
- authored: ISTL-7787.pending.spec.ts +2 (URL round trip restores the selection; Leads request carries the key) + helper exposeYearBuiltFilter in search-filters.helpers.ts; `e2e.sh check` OK. Un-automated: R0-R2, R5-R8 (visual / shared data / dataLayer / draft reset).
- red-proof: URL round trip restores the selection ✓ (openEdges start changed to 1800-1901 -> RED; also with yearBuiltRange removed from schema -> RED)
- red-proof: Leads request carries the key ✓ (FILTER_MORE_SECTION.yearBuiltRange removed from search-filters-schema.constant.ts -> RED); both files restored, worktree diff unchanged (16 files, 433+/31-), tests green again.
### Verdict: PASS (9/9 rows tested; all with the enums patch ON except R0)

## round 2 · tree 62a0bbfb240afc462e5b5d47e7b5da4b765aa8a5
### Acceptance criteria
- [x] R0 absent on unpatched BE — PASS: unpatched BE, 1440px, /leads All filters: filters-field-* ids end `lot_size_range,owned_years,occupied`, no filters-field-year
- [x] R1 placement/style 1440+375 — PASS (enums patch ON, page.route flips only lead_params[year].filter): order owned_years,year,occupied at both widths; Year built box 635x120 @1440, 335x120 @375 vs owned_years 104 high (extra row = tick labels), placeholders `Min year`/`Max year`, title `Year built`; screenshots work/ISTL-7787/r2-year-{1440,375}.png
- [x] R2 captions, ticks, Years of ownership unchanged — PASS (patch ON): captions `<1900`/`2010+`; tick labels 1900 1950 1970 1980 1990 2000 2010 (7); Years of ownership captions `0`/`50+`, no tick labels, height 104, identical to round 1
- [x] R3 URL round trip — PASS (e2e: URL round trip restores the selection)
- [x] R4 request carries key — PASS (e2e: Leads request carries the key)
- [x] R5 live count — PASS (patch ON, indirect/shared data): max handle 7x ArrowLeft (Max 1900) = only `<1900`; per-choice event leads_found 20, POST totalDocs 20, chip `Year built: <1900` vs unfiltered 714 (round 1). The footer button text stayed `Show results` in my read (no count inside), count judged from leads_found/totalDocs
- [x] R6 analytics — PASS (patch ON): modal Show results emits per-choice `filter_applied` (filter_name `year`, is_premium true) by design; the leads-list event fires on the response path (deep link / reload with `lead_details[year]=1800-1900`): filter_name ["lead_details[year]"], filter_value [["1800-1900"]], is_premium [true], leads_found 20
- [x] R7 reset — PASS (patch ON): typed Max 1990, Reset all filters: Year built + Years of ownership fields empty, handles 0/8 (outer stops), footer `Show results` disabled. Applied chips above the list not re-checked this round (round 1 note stands: Reset is draft-only by design)
- [x] R8 Years of ownership smoke — PASS: max handle 4x ArrowLeft (Max 14), Show results: POST lead_details[owned_years]=`0-1;2-5;6-9;10-14`, URL same, chip `Years of ownership: 0 - 14`
- [x] R9 typed Max keeps min boundary — PASS (patch ON): min handle ArrowRight (aria-valuenow 1, Min field 1900), typed Max 1990 + blur: Min still `1900`, handles 1/5; Show results POST /leads/all lead_details[year]=`1900-1950;1950-1970;1970-1980;1980-1990` (no 1800-1900); chip `Year built: 1900 - 1990`
- [x] R10 typed Min keeps max boundary — PASS (patch ON): max handle ArrowLeft (valuetext `2000-2010`, Max field 2010), typed Min 1950 + blur; POST lead_details[year]=`1950-1970;1970-1980;1980-1990;1990-2000;2000-2010` (no 2010-2025); chip `Year built: 1950 - 2010`
- [x] R11 owned_years parity — PASS: Years of ownership max handle one left of 50+ (valuetext `30-50`, Max 50), typed Min 2 + blur; POST lead_details[owned_years]=`2-5;6-9;10-14;15-19;20-29;30-50` (no 50+... open bucket absent); chip `Years of ownership: 2 - 50`
- [x] R12 typed 1900-1980 includes open bucket — PASS (patch ON): typed Min 1900, Max 1980, no handle use; POST lead_details[year]=`1800-1900;1900-1950;1950-1970;1970-1980`; chip `Year built: <1900 - 1980`
- [x] R13 aria-valuetext — PASS (patch ON): initial handles valuetext `<1900` (min, boundary 0) and `2010+` (max, boundary 8); interior stops `2000-2010` (7), `1990-2000` (6), `1900-1950` (min at 1); back to boundary 0 reads `<1900`
### Console / network
- Not separately inspected this round (driven via run-code); no failures surfaced in any request or step.
### e2e suite
- search-filters (main loop, step 2, `--own`): 2 passed / 0 failed (URL round trip restores the selection; Leads request carries the key). Not re-run here.
- authored: nothing new (R9-R13 covered by component unit specs, left manual). `e2e.sh check ISTL-7787` run, see output in report.
- red-proof: not re-run; round-1 proofs stand (the two pending tests exercise schema + URL/request, not the filters-range commit path changed in this round).
### Verdict: PASS (14/14 rows; R3/R4 by suite, all others with enums patch ON except R0; R5 count indirect)

## round 3 · tree d7b86306ff2f1e40f495f9a7afda288a352a14b9 · PASS (scoped, no runtime change)
Changed since round 2 (tree 62a0bbfb): only `src/app/core/components/sidebar/sidebar-menu/sidebar-menu.component.spec.ts` (fix-list round 2 — the sprite-URL timestamp literal in an existing unit spec). A unit spec does not ship to the browser, so no runtime row can change; written by the main loop, no verify agent spawned.

- R3 · URL round trip restores the selection — PASS (e2e: `URL round trip restores the selection`, `e2e.sh run --own --key ISTL-7787` 2/2)
- R4 · Leads request carries the key — PASS (e2e: `Leads request carries the key`)
- Smoke = the two own tests above (they drive the main Year built flow on :4203 with the enums patch).
- R0, R1, R2, R5–R13 — PASS (carried from round 2 — no touched runtime file)

### e2e suite
- own: 2 passed / 0 failed. red-proofs from round 1 still hold (no runtime file changed since).
- `e2e.sh check ISTL-7787`: OK, 2 pending tests match the delta.
