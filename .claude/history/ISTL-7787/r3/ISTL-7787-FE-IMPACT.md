# ISTL-7787 — Add Year built filter to Leadfeed filters

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-21** · PR [#948](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/948) → `dev` · branch `feature/ISTL-7787-add-year-built-filter-leadfeed` · commit `7d9ca967e`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Lead Feed's All filters modal gets a **Year built** section directly below Years of ownership: Min year / Max year fields plus the same bucket slider, with stops `<1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+` and the year numbers printed under the ticks. A selection filters the feed by `lead_details[year]`, shows one chip (`Year built: 1950 - 1980`, `<1900`, `2010+`), lives in the URL and in saved filters.
Shipped in four PRs: [#909](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/909) (the filter), [#918](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/918) (fix: years can be typed digit by digit; the `<1900` / `2010+` edge buckets are kept or excluded correctly), [#936](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/936) (regression specs only, no product code), [#948](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/948) (2026-10-21, QA follow-up for all range filters, below).

**Update 2026-10-21 (#948), QA findings fixed in the shared range component** (Year built, Years of ownership, Lot size, Square footage):
- A cleared Min field on a closed edge (Years of ownership, Lot size, Square footage start at `0`) stays empty instead of showing `0`; typing `2`, `5` after that gives `25`, not `025`.
- A click into a field that shows a clamped bound (`0` after typing `-5`) clears it, so typing starts fresh.
- Reset all filters empties every range field, also one that showed a clamped bound a moment before, however short the click.
- Reopening All filters after Show results, Clear all, a chip removal or a saved filter shows the fields from the applied filter: a stale clamped `0` is gone, a real value (Min `10`) stays.
- A Max inside the last finite bucket now means no upper limit: Years of ownership Max `40` includes `50+`, Lot size Max `15` includes `20+`, Year built Max `2005` includes `2010+`. Backend side: ispeedtolead-be #920 and istl-monorepo #101 (`year` exposed as a filter), on dev since 2026-10-15/16.

## Why it was built this way
- **Reused the Years of ownership range component, not a new one** — the ticket asks for identical behaviour; one component keeps typing, swapping, clamping and chips consistent across all range filters.
- **The section appears only when the backend marks `year` with `filter: true`** — same gate as every other lead param, so BE controls rollout; no FE feature flag.
- **The payload is the backend's bucket strings (`1800-1900 … 2010-2025`), shown as `<1900` / `2010+`** — the first/last bucket are tagged as open edges by position, not by a hardcoded value map, so an enum edit degrades gracefully instead of sending stale values.
- **Typed digits are not clamped mid-typing** (#918) — clamping `19` to `1900` turned the next key into `19009`; the clamp now runs on blur.
- **Typing exactly the floor/ceiling (1900 / 2010) means "no limit" on that side; the side you did not edit keeps its committed bucket** (#918) — otherwise the field's displayed number would silently re-include or drop an edge bucket.
- **Max inside the last finite bucket = no upper limit, in every range section** (#948) — QA's rule, applied to all sections so they behave the same; before, Max `40` on Years of ownership snapped to `50` and silently dropped `50+`. Min is unchanged: Min `1920` still starts at `1900-1950`.
- **A clamped bound is shown, a cleared field stays empty** (#948) — typing `-5` shows the floor `0` (the earlier report was clears instead of clamping), but erasing the field means no limit and must not bring `0` back.
- **Reset and every modal open clear a shown bound explicitly** (#948) — two attempts to tell the field's own commit from a Reset by timing failed in Chrome on a short click / touchpad tap (the browser runs the click before any timer or posted task). The modal is only hidden, never destroyed, so it clears shown bounds itself on Reset and on each open; a real value is never touched.
- **Boundary years stay in the lower bucket** — this is how the backend and AutoMatch already store and match them; confirmed with the BA (Natalia Dirieieva), 2026-10-16: keep as is. Moving it would need BE + AutoMatch changes.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — run `modules/leads/scripts/migrateLegacyYearBucket.js --apply` on dev (ispeedtolead-be): as of 2026-10-16 ~750 leads on dev still carry a non-bucket `form.year` (mostly `2010-2022`), so `2010+` does not find them until it runs.
- [ ] BE-2 — run the same `migrateLegacyYearBucket.js --apply` on prod as part of this ticket's release (it also reindexes search-service).

## Behaviour for the user
- Section shows for every user who sees the feed filters; the backend applies `lead_details[year]` only for premium users (same as Years of ownership).
- Min/Max snap to the nearest stops on blur; Min > Max swaps; values outside 1900–2010 clamp to the edge; a field on an open edge (`<1900` / `2010+`) stays empty; clearing one field resets only that side.
- All range sections (#948): an erased field stays empty; a click into a field showing a clamped bound empties it; Reset all filters empties every range field; reopening the modal shows only what the applied filter holds; a typed Max inside the last finite bucket leaves the Max field empty with the handle on the open edge (`50+`, `20+`, `2010+`) and sends that bucket.
- Inside the open modal a clamped bound stays visible (Min `-5` + Tab shows `0`) until the field is clicked, Reset is used or the modal is reopened.
- **Boundary years:** the backend stores year built as buckets (<1900, 1900–1950, 1950–1970, 1970–1980, 1980–1990, 1990–2000, 2000–2010, 2010+). A house built exactly in 1900, 1950, 1970, 1980, 1990, 2000 or 2010 belongs to the **lower** bucket, the same way AutoMatch counts it. So Min 2000 does not return houses built exactly in 2000, while Max 2000 does. Expected — confirmed with the BA, 2026-10-16.
- Chip removal clears the filter; deep links and saved filters with `lead_details[year]` restore it.
- No "N leads in range" count under Year built yet — that comes with the filter-counts work (ISTL-7681).

## Visual changes
All filters modal (Lead Feed): new Year built section with an icon, title, Min/Max fields and the slider, plus a tick-label row (1900 … 2010) under the track — the only difference from Years of ownership. Matches the mockup attached to the ticket (AC #1). No Figma frame. Other range sliders unchanged (labels are opt-in).

## Risk & regressions
- Shared component: the range component also drives Square footage, Lot size and Years of ownership on Lead Feed, AutoMatch, Issues, Lead Hub, My Leads — #918's and #948's changes touch all of them (re-checked by hand: field ↔ handle, swap, clamp, empty range, Reset, reopen).
- #948 changes the request for a typed Max inside the last finite bucket: `lead_details[owned_years]` now carries `50+`, `lot_size_range` carries `20+`, `lead_details[year]` carries `2010-2025`. That the backend returns 50+ leads for `owned_years=…;50+` on every search path is not confirmed from the FE side (only the request is checked).
- Until BE-1/BE-2 run, `2010+` misses legacy `2010-2022` leads.
- Non-premium users see the section but the backend ignores the key — pre-existing, same as Years of ownership.
- Orders "Year built" chip group and the DealSpeed marketplace year filter are untouched.

## How to verify
On `dev`, a premium wholesaler account, `/leads` → All filters:
1. Year built is right under Years of ownership; captions `<1900` / `2010+`, ticks `1900 1950 1970 1980 1990 2000 2010`.
2. Drag Max to 1900 → Show results: request `lead_details[year]=1800-1900`, URL carries it, chip `Year built: <1900`; reload keeps chip and handle.
3. Type `1920` into Min key by key → field reads `1920` while typing, `1900` after blur; request starts at `1900-1950`.
4. Type Min `2024` → `2010`, chip `Year built: 2010+`; Max `1850` → `1900`, chip `Year built: <1900`.
5. #948, Years of ownership (any premium account): type Min `10`, Tab, erase, Tab → field empty with placeholder `Min years`; type `2`, `5` → `25`. Tick Owner Occupied, type Min `-5` (shows `0`), click Reset all filters at once → field empty. Type `-5` + Tab → `0`, Show results, open All filters again → field empty. Type Max `40` → field empty, handle on `50+`; with Min `10`, Show results → URL `lead_details[owned_years]=10-14;15-19;20-29;30-50;50+`, chip `Years of ownership: 10 - 50+`. Lot size Max `15` → `lot_size_range` ends with `20+`.
6. **Expected, not a bug:** a lead built exactly in 2000 is returned by Max 2000 and not by Min 2000 (same for 1900/1950/1970/1980/1990/2010) — confirmed with the BA, 2026-10-16.

Unit suite, tsc, lint and build green; company e2e tests `UI-LEADFEED-FILTER-04`, `-06`…`-09` green (`-05` flaky once in a full run, green alone); no console errors from the filter.

## Context for whoever picks this up next
- The backend enum (`leadParams.js`, `year`) is the source of truth; the FE never hardcodes bucket values except the two edge tokens for chips built from a raw URL string (`openEdges` in `search-filters.utils.ts`) — change both if the enum's edges change.
- Boundary years go to the lower bucket (BE `getYearBucket`, `year <= upper`), matching AutoMatch; confirmed with the BA 2026-10-16 to keep. The slider's stop `2000` therefore starts `2000-2010`, which excludes houses built in 2000.
- In the range component a shown clamped bound (`boundShown`) exists only while that side's value is `null`; it is cleared by Reset (`resetAll` → `clearShownBounds()`), by each modal open (the `getIsOpen()` false → true effect in `filters-more`), by focus and by editing. Do not go back to telling a commit echo from an external `writeValue` by time or task order — that broke on short clicks.
- The modal (`filters-more`) is CSS-hidden, not destroyed: component state survives close/open.
- `bucketSpanOfRange` (`filters-range.utils.ts`): a snapped Max equal to the scale ceiling includes the open last bucket; the slider path does not go through it (a handle on the last finite stop still excludes the open bucket).
- `bucketRange` on an option is display/parse only; `value` is always the backend string sent in the request.
- The DealSpeed marketplace filter still lists a stale `2010-2022` option (`leads.service.ts`) — not Lead Feed, left as is.
- The "N leads in range" count for Year built belongs to ISTL-7681 (`yearBuilt: inRange('year', 'lead_details[year]')` in its `rangeCounts`).

## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:66` — `FiltersRangeComponent` (`app-filters-range`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:100` — `FiltersMoreComponent` (`app-filters-more`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/shared/ui/icon/icon.component.ts:12` — `IconComponent` (`app-icon`) · shown on `/DealSpeed/subscription/my`, `/DealSpeed/subscription/my/:id`, `/admin/closer-program`, `/auto-match-landing`
- `src/app/pages/leads/leads-list/leads-list.component.ts:124` — `LeadsListComponent` (`app-leads-list`) · shown on `/get-leads`, `/get-leads-signup`, `/homepage`, `/leadfeed-frame`
- `src/app/core/services/leads.service.ts:409` — `LeadsService`
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:17` — `RANGE_GROUP_KEYS`
- `src/app/modules/search-filters/utils/search-filters.utils.ts:111` — `RAW_VALUE_LABELS`
- `src/app/shared/ui/form/istl-select/models/istl-select-option.model.ts:1` — `IstlSelectOption`
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:83` — `LEADS_COMBINED_LOCATION_CONFIG`
- `src/app/modules/search-filters/models/search-filters.models.ts:9` — `FILTERS_ENTITY`

## Files changed
- **Added (2):** `filters-range.component.spec.ts`, `filters-range.utils.spec.ts`
- **Modified (17):** `sidebar-menu.component.spec.ts`, `leads.service.ts`, `filters-more.component.html`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `filters-range.component.html`, `filters-range.component.scss`, `filters-range.component.ts`, `filters-range.utils.ts`, `search-filters-schema.constant.ts`, `search-filters.models.ts`, `search-filters.utils.spec.ts` _+5 more_

<details><summary>diffstat</summary>

```
 .../sidebar-menu/sidebar-menu.component.spec.ts    |   2 +-
 src/app/core/services/leads.service.ts             |   1 +
 .../filters-more/filters-more.component.html       |  28 +
 .../filters-more/filters-more.component.spec.ts    | 208 ++++-
 .../filters-more/filters-more.component.ts         |  29 +-
 .../filters-range/filters-range.component.html     |  17 +-
 .../filters-range/filters-range.component.scss     |  29 +
 .../filters-range/filters-range.component.spec.ts  | 941 +++++++++++++++++++++
 .../filters-range/filters-range.component.ts       | 137 ++-
 .../filters-range/filters-range.utils.spec.ts      | 180 ++++
 .../filters-range/filters-range.utils.ts           |  82 +-
 .../constants/search-filters-schema.constant.ts    |   1 +
 .../search-filters/models/search-filters.models.ts |   1 +
 .../utils/search-filters.utils.spec.ts             |  94 ++
 .../search-filters/utils/search-filters.utils.ts   |  41 +-
 .../pages/leads/leads-list/leads-list.component.ts |   1 +
 .../istl-select/models/istl-select-option.model.ts |   2 +
 src/app/shared/ui/icon/icon.component.ts           |   2 +-
 src/assets/icons/filters-more.svg                  |   3 +
 19 files changed, 1736 insertions(+), 63 deletions(-)
```
</details>
