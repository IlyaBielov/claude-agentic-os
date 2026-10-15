# ISTL-7684 — Remove inactive lead sources from filters and clean them up in saved filters

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-14** · PR [#919](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/919) → `dev` · branch `feature/ISTL-7684-remove-inactive-lead-sources-from` · commit `390df7a07`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Every place on the FE where a user or an admin picks a lead source now takes the list from the backend (`GET /api/settings/enums` → `lead_sources`) instead of a list hardcoded in the FE:

- **LeadFeed and MyCRM → All filters → Source**: shows only the active sources the backend returns (on dev: 7, `SMS` included). Retired sources such as `SMS Marketing` and `Direct e-mail` are gone.
- **Admin → Categories (create / edit)**: the page no longer calls `GET /api/settings/sources`, which BE PR #890 removed. Before this fix the call returned 404, the Source list in the Lead sources dialog was empty, Create source stayed disabled and an existing ratio row showed no name (QA, 2026-10-13).
- **Admin → Coupon edit → Lead source** and **Lead create / edit → Source**: the same backend list.

A source added on the backend now appears in all these pickers with no FE release.

## Why it was built this way
- **Two shapes from one cache, both in `SettingsService`.** `lead_sources` has 17 rows for 7 labels and 8 slugs. The filters and the lead/coupon pickers work with the **label** (`leads.source`, `user_filters.query.source` and `categories.ressurected_sources` store labels), so they get the distinct labels in backend order (`getLeadSourceLabels()`). The category ratio is applied by **slug** on the backend (`ispeedtolead-be/utils/leadUtils.js`, the category ratio lookup), so the ratio dialog gets one option per slug (`getLeadSourceOptions()`). Putting both in the service that already owns the enums cache keeps the deduplication in one place instead of five copies.
- **Categories: one option per slug, not per label.** QA expected 7 options (by label). `video` and `tiktok` share the label `YouTube Ads`, so a label-only list would make the `tiktok` ratio impossible to set. Where two slugs share a label, the option reads `YouTube Ads (video)` / `YouTube Ads (tiktok)`. All other labels stay as they are.
- **The hardcoded list is deleted, not just unused.** `LeadSources.sources` and `SettingsService.getSources()` are removed so nobody wires a picker to the stale list again. `LeadSources.sourcesNew` (AutoMatch / subscription), `SOURCE_STYLES` and the lead-card source chip styling are a different list and were left as they are.
- **The filter's request shape is unchanged.** A picked source is still sent to `POST /api/leads/all` as its exact label (`source: "SMS"`). Matching stays exact, so `SMS` does not match `SMS Marketing`.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Source chips in All filters (LeadFeed, MyCRM) = the distinct backend labels, in backend order. No duplicates, no retired sources.
- Admin Categories: the Lead sources dialog lists 8 options on dev, `SMS` included, and Create source enables after a source and a ratio are picked. A saved ratio row shows its source name again (for example `Google Ads PPC / 1`). The Lead source select (resurrected sources) lists the 7 labels.
- Coupon edit (Lead source) and Lead create/edit (Source): the 7 backend labels, `SMS` included.
- Edge cases: if `/api/settings/enums` fails to load (two timeouts on a cold start), the Source pickers are empty until the next page load. This matches every other enum-backed filter section (lead params, refund statuses). A saved value outside the active list (for example a coupon whose `lead_source` is `Google Discovery`) shows an empty select label, which is also how it behaved with the old list.

## Visual changes
None. Only the option lists change, and no layout or styling was touched.

## Risk & regressions
- **Release order.** BE PR #890 (removes `GET /api/settings/sources`) is on dev since 2026-10-06. This FE change must reach stage/prod **together with or before** that BE release, otherwise admin Categories is broken there exactly as it was on dev.
- **Blast radius.** The All filters modal is shared by LeadFeed and MyCRM orders. The admin Categories, Coupon edit and Lead create/edit forms are also touched. Lead-card source chips are untouched.
- **Merge with dev.** `filters-more.component.spec.ts` conflicts with dev's own spec changes and is resolved in the merge commit. App code merges cleanly.
- No feature flag. Saved filters keep working because the stored value is the same label the filter sends.

## How to verify
On `dev` (after the merge):

1. Wholesaler account → `/leads` → All filters → Source: the chips equal the labels of `GET /api/settings/enums` → `lead_sources` (7, `SMS` present, no `SMS Marketing`). Tick `SMS` → Show results: `POST /api/leads/all` carries `source: "SMS"` and lists SMS leads.
2. Same account → `/my-leads` → All filters → Source: the same 7 labels.
3. Admin account → `/categories/create` → Lead sources → Add source: no request to `/api/settings/sources` and no 404 in the console. The Source select lists 8 options, `SMS` present. Pick `SMS` with ratio 1, and Create source becomes enabled. Open an existing category (for example `/categories/update/624589a9564ab4284800b3d7`): the ratio table shows `Google Ads PPC / 1`.
4. Admin → `/leads/create` → Source: 7 labels, `SMS` included. Admin → Coupons → edit a coupon → Lead source: Any + the 7 labels.

Unit suite: 1523/1523 green (new specs for the service, the filters modal, Categories and Coupon edit).

## Context for whoever picks this up next
- Entry points: `src/app/core/services/settings.service.ts:222` (`getLeadSourceLabels`) and `:227` (`getLeadSourceOptions`). Consumers: `filters-more.component.ts:470`, `category.component.ts:170-171` (+ `category.component.html:128`, `getSourceName` at `:198`), `coupon-edit.component.ts:96`, `lead-edit.component.ts:140`, `leads-filters.component.ts:144` (legacy, not mounted anywhere).
- Invariant: every picker that filters or stores leads works with the **label**. Only the category ratio works with the **slug**. Do not mix the two.
- The enums cache is a plain field filled by the root route's `settingsResolver` before any of these screens render. The lists are read once when the component is created, so a screen mounted outside that route would get empty lists.
- Backend source of truth: `ispeedtolead-be/config/appConfig.js` `SOURCES`, served by `controllers/settings.js` as `lead_sources`.
- Two `ILeadSource` interfaces exist: `core/interfaces/enums.model.ts`, which is the backend shape, and `core/interfaces/lead-source.model.ts`, which has every field optional plus `ratio` and is used by Categories. The service returns the first one, and it is assignable to the second.

## Files changed
- **Added (2):** `category.component.spec.ts`, `coupon-edit.component.spec.ts`
- **Modified (11):** `settings.service.spec.ts`, `settings.service.ts`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `category.component.html`, `category.component.ts`, `coupon-edit.component.ts`, `lead-edit.component.ts`, `sources.ts`, `leads-filters.component.spec.ts`, `leads-filters.component.ts`

<details><summary>diffstat</summary>

```
 src/app/core/services/settings.service.spec.ts     |  67 ++++++++++++
 src/app/core/services/settings.service.ts          |  32 +++++-
 .../filters-more/filters-more.component.spec.ts    |  30 ++++-
 .../filters-more/filters-more.component.ts         |   3 +-
 .../categories/category/category.component.html    |   4 +-
 .../categories/category/category.component.spec.ts | 121 +++++++++++++++++++++
 .../categories/category/category.component.ts      |   9 +-
 .../coupon-edit/coupon-edit.component.spec.ts      |  51 +++++++++
 .../coupon-edit/coupon-edit.component.ts           |   3 +-
 .../pages/leads/lead-edit/lead-edit.component.ts   |   5 +-
 src/app/shared/classes/sources.ts                  |   2 -
 .../leads-filters/leads-filters.component.spec.ts  |   5 +-
 .../leads-filters/leads-filters.component.ts       |   3 +-
 13 files changed, 309 insertions(+), 26 deletions(-)
```
</details>
