# ISTL-7796 — Clean up dead parameters in saved lead filters and stop saving new ones

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-04** · PR [#982](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/982) → `dev` · branch `feature/ISTL-7796-clean-up-dead-parameters-saved` · commit `64ccf8695`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Saved lead filters were collecting dead values: sources the product no longer sells, URL leftovers (`utm_*`, `_gl`, `page`, `sort_*`, `open_lead`, `amp;*`), lot size in the old format and `[object Object]` in `sell_fast`. On the FE side:
- The source pickers in Lead Feed (All filters → Source), AutoMatch (Lead Parameters → Sources) and AutoBuy Coupon Club (Edit properties → Select the sources) no longer offer **YouTube Ads** and **Retargeting Leads**. SMS and the three Call Verified sources stay.
- Lead Feed → All filters → Property type no longer offers **2-story**.
- Saving a Lead Feed filter (POST/PATCH `/user_filters`) now sends only real filter keys; everything else in the page URL is dropped. `lot_size_range` is written only as `0-0.25;0.25-0.5;…` style tokens, and a value that is not a string, number or list of them is never written.
- When the BE rejects a save (400), the modal shows the BE message.

## Why it was built this way
- **Allow-list instead of a block-list for saved keys.** The URL picks up new tracking params over time (`utm_*`, `_gl`, `amp;*`); a block-list would leak every new one. The saved query keeps only the Lead Feed filter keys plus `lead_details[<field>]`.
- **Retired sources are filtered on the FE, not removed from the BE enum.** Old leads still carry YouTube Ads / Retargeting Leads, so their labels must keep resolving; only the pickers hide them (`RETIRED_LEAD_SOURCES`).
- **2-story is hidden on the FE from the `/api/leads/params` enum.** The Property type options in Lead Feed come from the BE enum, which still lists 2-story. Since ISTL-6605 the BE converts any *story* type to Single family on lead intake, so no lead can have 2-story. Removing it was confirmed by Sergey Maystrenko (Slack DM, 2026-11-03: «прибирайте»). The FE hides it now; the BE cleanup is BE-1 below.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
- [ ] BE-1 — remove `2-story` from the `multifamily` enum in `utils/leadParams.js` (so `/api/leads/params` stops returning it and `user_filter_query.validator.js` rejects it on save), and strip `2-story` from `lead_details[multifamily]` in the 2 027 saved filters (same cleanup script as PR #943). Confirmed by Sergey Maystrenko, Slack DM 2026-11-03 («прибирайте»). Reason: since ISTL-6605 the BE converts *story* types to Single family, there are no 2-story leads; PR #943 does not cover it.

## Behaviour for the user
- Source pickers (Lead Feed, AutoMatch, AutoBuy Coupon Club): no YouTube Ads, no Retargeting Leads.
- Lead Feed Property type: no 2-story.
- An existing saved filter that still has 2-story may show it as a plain chip until BE-1 cleans it; its results are empty as before (there are no 2-story leads).
- Saving a filter on a page opened from an ad link no longer stores the tracking params.
- A save the BE rejects shows the BE error text in the modal.

## Visual changes
None — options are removed from existing lists; no new UI.

## Risk & regressions
- The saved-filter allow-list: a Lead Feed filter control whose key is not on the list would silently not be saved. The list covers every current Lead Feed control plus `lead_details[*]`; a new control needs its key added in `saved-filter-query.utils.ts`.
- No feature flags. Old leads with retired sources keep their labels.

## How to verify
On `dev`, as a wholesaler:
1. Lead Feed → All filters → Source: no YouTube Ads / Retargeting Leads; SMS and Call Verified present.
2. AutoMatch draft → Lead Parameters → Sources, and AutoBuy Coupon Club → Edit properties → Select the sources: the same.
3. Lead Feed → All filters → Property type: no 2-story.
4. Open Lead Feed with `?utm_source=x&page=2`, set a filter, save it: the POST `/user_filters` body has only the filter keys.
5. Set a lot size range and save: `lot_size_range` is `0-0.25;0.25-0.5` style, never `[object Object]`.
Unit suite green (2694 tests).

## Context for whoever picks this up next
- Saved filter query = `toSavedFilterQuery()` — the single place that decides what a saved filter keeps; `lot_size_range` and `lead_details[*]` join lists with `;`, everything else with `,`.
- Retired sources live in `RETIRED_LEAD_SOURCES` (`sources.ts`); `SettingsService.getLeadSourceLabels()` filters them out of every picker.
- Values hidden from Lead Feed pickers live in `HIDDEN_LEAD_FILTER_VALUES` (field → values); once BE-1 lands the 2-story entry can go.
- The Lead Hub Property type list is a separate FE constant (`LeadsService.typeOfPropertyOptions`), not the BE enum.

## Entry points
- `src/app/shared/components/leads-filters/leads-filters-save/leads-filters-save.component.ts:41` — `LeadsFiltersSaveComponent` (`app-leads-filters-save`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/pages/subscription2/subscription2-edit/subscription2-lead-sources/subscription2-lead-sources.component.ts:36` — `Subscription2LeadSourcesComponent` (`app-subscription2-lead-sources`) · shown on `/autobuy-coupon-club`, `/autobuy-coupon-club/:id`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:130` — `FiltersMoreComponent` (`app-filters-more`) · shown on `/auto-match`, `/issues`, `/lead-hub`, `/my-leads`
- `src/app/core/services/settings.service.ts:60` — `SettingsService`
- `src/app/core/services/leads.service.ts:412` — `LeadsService`
- `src/app/shared/components/leads-filters/leads-filters-save/saved-filter-query.utils.ts:49` — `toSavedFilterQuery`
- `src/app/pages/auto-match-subscription/features/with-lead-sources.feature.ts:13` — `LEAD_SOURCES`
- `src/app/shared/classes/sources.ts:52` — `LeadSources`
- `src/app/shared/constants/hidden-lead-filter-values.ts:6` — `HIDDEN_LEAD_FILTER_VALUES`

## Files changed
- **Added (3):** `saved-filter-query.utils.spec.ts`, `saved-filter-query.utils.ts`, `hidden-lead-filter-values.ts`
- **Modified (10):** `leads.service.ts`, `settings.service.spec.ts`, `settings.service.ts`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `with-lead-sources.feature.spec.ts`, `with-lead-sources.feature.ts`, `subscription2-lead-sources.component.ts`, `sources.ts`, `leads-filters-save.component.ts`

<details><summary>diffstat</summary>

```
 src/app/core/services/leads.service.ts             |  4 --
 src/app/core/services/settings.service.spec.ts     |  9 +--
 src/app/core/services/settings.service.ts          |  5 +-
 .../filters-more/filters-more.component.spec.ts    | 18 ++++++
 .../filters-more/filters-more.component.ts         | 15 +++--
 .../features/with-lead-sources.feature.spec.ts     | 21 +++++++
 .../features/with-lead-sources.feature.ts          | 16 +++--
 .../subscription2-lead-sources.component.ts        | 18 +++---
 src/app/shared/classes/sources.ts                  | 10 ++--
 .../leads-filters-save.component.ts                | 19 +++---
 .../saved-filter-query.utils.spec.ts               | 68 ++++++++++++++++++++++
 .../leads-filters-save/saved-filter-query.utils.ts | 67 +++++++++++++++++++++
 .../shared/constants/hidden-lead-filter-values.ts  |  8 +++
 13 files changed, 224 insertions(+), 54 deletions(-)
```
</details>
