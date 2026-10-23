# ISTL-7787 — Add Year built filter to Leadfeed filters

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-09** · PR [#909](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/909) → `dev` · branch `feature/ISTL-7787-add-year-built-filter-leadfeed` · commit `f09c3d6f5`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
LeadFeed's **More filters** modal gets a **Year built** section directly below **Years of ownership**: Min year / Max year inputs plus the same dual-handle range slider, with stops `<1900 · 1900 · 1950 · 1970 · 1980 · 1990 · 2000 · 2010 · 2010+` (the ticket's AC 2, verbatim). A selection is sent to the lead search as `lead_details[year]`, shows as one chip (`Year built: <1900 - 1990`, `Year built: 2010+`), counts as one active filter, and survives the URL, a reload and a saved filter — the same way Years of ownership does.

⚠ **The section is hidden until the backend change in BE-1 lands.** The FE builds it from the `year` lead param, and the backend currently flags that param `filter: false`, so on `dev` today the modal looks unchanged.

The shared range slider also gets one behaviour fix that applies to every bucket slider (Year built, Years of ownership, Square footage, Lot size) — see Behaviour for the user.

## Why it was built this way
- **Values come from the backend's `year` lead param, not from a list in the FE.** That param (`ispeedtolead-be/utils/leadParams.js`, «Year of construction») is the one AutoMatch already uses, and its enum `1800-1900 … 2010-2025` has exactly the boundaries of the 9 stops in the AC. Leads are stored with those same bucket strings, so the request carries them unchanged (`lead_details[year]=1950-1970;1970-1980`). The MyCRM orders filter from ISTL-7443 (`year_built=` on the orders endpoint) is a different endpoint and was not reused.
- **No FE workaround for `filter: false`.** The search endpoint already forwards any `lead_details[<key>]` to search-service, so the FE *could* read `year` past the flag. It does not: the modal shows exactly the params the backend marks as filters, and the same flag also drives the backend's saved-filter notifications. Hence BE-1 instead of an FE special case.
- **Open edges live in the shared bucket parser.** The first and last backend buckets are read as open (`<1900`, `2010+`), mirroring how Years of ownership already treats its last bucket `50+`. Captions, chip text, clamping (typing 2030 corrects to 2010) and the request all follow one rule; the internal 1800 / 2025 never appear in the number fields.
- **Typed edge values include the open bucket.** Typing Min `1900` (with a Max) includes `<1900`, just as typing Max `50` on Years of ownership includes `50+`. Typing only Min `1900` covers every bucket, so no filter is sent — again identical to Years of ownership. Excluding the edge bucket is done with the handle.
- **Labeled ticks only on Year built.** The design shows year labels under the ticks for this slider only; the other sliders keep unlabeled ticks and their current height.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — set `filter: true` on the `year` lead param in `ispeedtolead-be/utils/leadParams.js` (currently `filter: false`). It reaches the FE through `GET /api/settings/enums` (`lead_params`); until it is `true` the Year built section stays hidden. The same flag makes the saved-filter notification matcher (`modules/user_filters/user_filter.matcher.js`, reads `filter: true` params only) honour Year built in saved searches. No endpoint change is needed: `POST /api/leads/all` already forwards `lead_details[year]` to search-service as `lead_form[year]`, and a request with `lead_details[year]=1800-1900` against the backend returned only `1800-1900` leads.
- [ ] BE-2 — data: a few `dev` leads still carry the legacy year bucket `2010-2022`, which is not in the current `year` enum (`… 2000-2010, 2010-2025`), so they never match the `2010+` stop. Please migrate them to `2010-2025` (or confirm they are expected to stay out).

## Behaviour for the user
Once BE-1 is live (premium users, and users with the `leads_list` credential — the backend drops premium `lead_details` keys for everyone else, exactly as it does for Years of ownership):
- More filters → **Year built**: drag the handles or type years; typed values snap to the stops and clamp to `1900…2010`; Min > Max swaps on blur.
- Show results → the list is filtered, one `Year built: …` chip appears above it; removing the chip clears the filter; the selection is kept in the URL, after a reload and in a saved filter.
- **Reset all filters** returns Year built to its outer stops (draft only, like every other section — applied chips stay until Show results).
- Screen readers announce the edge stops as `<1900` / `2010+`.
- The filter is counted in analytics like the other premium lead details (`filter_applied` with `is_premium: true`).

**Change on every bucket slider (Year built, Years of ownership, Square footage, Lot size):** after excluding an edge bucket with a handle (e.g. Years of ownership max handle one stop left of `50+`), typing a value into the *other* field used to silently put that edge bucket back into the request. It now stays excluded. Before BE-1: no visible change except this fix.

## Visual changes
New Year built section in the More filters modal (desktop modal and phone sheet), directly below Years of ownership and above «Who's living in the property?»: calendar icon + title, Min year / Max year fields, the standard red dual-handle track, captions `<1900` / `2010+`, and year labels under the seven interior ticks. Same field height and spacing as Years of ownership; the section is taller only by the tick-label row. Years of ownership and the other sliders are unchanged. Reference: the mockup attached to this ticket (no Figma frame). At 375px the labels `1970 … 2010` sit close together but do not overlap.

## Risk & regressions
- **Shared slider component** (`filters-range`) changed: open-start bucket parsing, optional tick labels, and the untouched-side fix above. All four existing range sections use it — worth a quick pass on Lead price, Square footage, Lot size and Years of ownership (drag, type, swap, reset, chip).
- **Lead price (numeric slider):** after typing a Max below the current Min so the values swap and Min lands on the floor, the Min field now shows `0` instead of staying empty. The request is unchanged.
- **Icon sprite cache-bust** bumped (`ICONS_TS` → `20261009`) so browsers pick up the new calendar icon; every sprite URL changes once.
- **Merge with dev:** ISTL-7691 (new filter design, already in `dev`) rewrote the same files; three files conflict with `dev` and are resolved at merge time.
- No feature flag. With `filter: false` on the backend the new code path is inert.

## How to verify
On `dev`, **after BE-1 is deployed**, logged in as a premium user:
1. `/leads` → More filters: Year built sits right below Years of ownership, same look, ticks labeled `1900 … 2010`, captions `<1900` / `2010+`.
2. Drag the max handle to `1900` (only `<1900`) → Show results: the count drops sharply, every lead shown is pre-1900, chip `Year built: <1900`.
3. Reload → the chip is still there; reopen the modal → the handle is on the same stop. Save the filter and re-apply it → same result.
4. Drag the min handle one stop right (Min `1900`), then type `1990` in Max and leave the field → the chip reads `Year built: 1900 - 1990` (no `<1900`). Repeat on Years of ownership with the max handle one stop left of `50+`, then type a Min → `50+` stays excluded.
5. Type Min `1900` and Max `1980` → chip `Year built: <1900 - 1980`.
6. Reset all filters → Year built back on the outer stops, footer disabled.
7. Non-premium user: the filter has no effect on the results (backend rule, same as Years of ownership).

Before BE-1: the modal must look exactly as today (no Year built section). Unit suite: 1122/1122 green.

## Context for whoever picks this up next
- **Section:** `src/app/modules/search-filters/components/filters-more/filters-more.component.html:458` (`@case (section.yearBuiltRange)`), data from `filters-more.component.ts:440` (`yearBuiltParam` = `paramsByField().get('year')`, present only when the param is `filter: true`) and `:441` (`yearBuiltBuckets` = the enum through `withOpenEdges`). Placement: `search-filters-schema.constant.ts:47` (`LEADS_CONFIG.columnRight`, between `ownedYears` and `occupied`); orders/MyCRM keep their own `year_built` chip group untouched.
- **Open edges:** `filters-range.utils.ts:388` `withOpenEdges` tags the first/last option with `bucketRange` (`<1900` / `2010+`) while `value` stays the backend string — the request must always carry `1800-1900` / `2010-2025`, never the display span. `bucketScale` exposes `openStartIndex` (`:262`), mirroring the existing open-end `openIndex`.
- **Raw chip path** (saved filter / deep link, no enum available): `search-filters.utils.ts:48` names the two edge tokens explicitly (`openEdges: { start: '1800-1900', end: '2010-2025' }`). If the backend ever changes its first/last year bucket, update this entry too, or the reloaded chip loses its `<` / `+`.
- **Untouched side on commit:** `filters-range.component.ts:663` `finalize` keeps the side the user did not edit at its committed boundary; a numeric min > max swap re-derives both sides. The single-writer / `untracked` guards in that component prevent effect loops — keep them intact.
- **Screen-reader text:** `filters-range.component.ts:360` / `:368` read `bucketRange ?? chipsLabel`.
- **Analytics:** `leads-list.component.ts:1279` — `year` is listed among the premium lead-detail fields.
- **Traps:** a field showing `1900` can mean «from 1900, `<1900` excluded» (set by the handle) or «typed 1900, `<1900` included» — the component keeps the handle-set boundary until that field is edited. `filter: false` on the backend hides the section entirely, so testing before BE-1 shows nothing new.

## Files changed
- **Added (2):** `filters-range.component.spec.ts`, `filters-range.utils.spec.ts`
- **Modified (17):** `sidebar-menu.component.spec.ts`, `leads.service.ts`, `filters-more.component.html`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `filters-range.component.html`, `filters-range.component.scss`, `filters-range.component.ts`, `filters-range.utils.ts`, `search-filters-schema.constant.ts`, `search-filters.models.ts`, `search-filters.utils.spec.ts` _+5 more_

<details><summary>diffstat</summary>

```
 .../sidebar-menu/sidebar-menu.component.spec.ts    |   2 +-
 src/app/core/services/leads.service.ts             |   1 +
 .../filters-more/filters-more.component.html       |  28 ++
 .../filters-more/filters-more.component.spec.ts    | 122 ++++++-
 .../filters-more/filters-more.component.ts         |  15 +-
 .../filters-range/filters-range.component.html     |  15 +-
 .../filters-range/filters-range.component.scss     |  29 ++
 .../filters-range/filters-range.component.spec.ts  | 368 +++++++++++++++++++++
 .../filters-range/filters-range.component.ts       |  59 +++-
 .../filters-range/filters-range.utils.spec.ts      | 154 +++++++++
 .../filters-range/filters-range.utils.ts           |  76 ++++-
 .../constants/search-filters-schema.constant.ts    |   1 +
 .../search-filters/models/search-filters.models.ts |   1 +
 .../utils/search-filters.utils.spec.ts             |  94 ++++++
 .../search-filters/utils/search-filters.utils.ts   |  41 ++-
 .../pages/leads/leads-list/leads-list.component.ts |   1 +
 .../istl-select/models/istl-select-option.model.ts |   2 +
 src/app/shared/ui/icon/icon.component.ts           |   2 +-
 src/assets/icons/filters-more.svg                  |   3 +
 19 files changed, 975 insertions(+), 39 deletions(-)
```
</details>
