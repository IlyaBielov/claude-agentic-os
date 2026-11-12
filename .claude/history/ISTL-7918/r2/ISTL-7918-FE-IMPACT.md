# ISTL-7918 — Add new pagination to istl-table pages and the lead feed

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-04** · PR [#980](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/980) → `dev` · branch `feature/ISTL-7918-add-new-pagination-istl-table` · commit `910626c94`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
The 48 istl-table pages (46 admin pages, MyCRM My leads and Issues), the lead feed and AutoMatch (/auto-match, /subscriptions) used the stock ngx-pagination controls with the old look. Only 5 tables kept the page in the URL, there was no result range, and you could not jump to a far page.

All of them now use one shared bar, `istl-pagination`:
- the result range («Showing 241–264 of 7,273 registrations»);
- the page list with Previous / Next;
- a Go to page field;
- the page kept in `?page=N`, so refresh, a shared link and Back open the same page.

The bar sticks to the bottom of the screen on desktop and tablet, and on the phone while the bottom menu is hidden.

## Why it was built this way
- **One component, one URL contract.** Every list store moved to the same page-change handlers and the same `?page` sync (`page-query.ts`, `page-query-sync.service.ts`), so refresh, Back, an out-of-range page and a failed page load behave the same on all 50 lists. Per-page variants were rejected: they are how 43 of 48 tables ended up without `?page`.
- **ngx-pagination stays as the engine.** `<pagination-template>` gives the page window and the `paginate` pipe the lists already use. Only the old `<pagination-controls>` markup and its global styles are gone.
- **An out-of-range page is corrected in the data layer, not in the bar.** `?page=999999` refetches the last real page and rewrites the URL. A page that fails to load keeps the previous rows and the previous page in the URL, and shows «Couldn't load page N. Try again.».
- **Fixed slot widths per digit count of the last page.** The pager does not shift when you move between pages. 1–3 digits are 36×36 squares; 4+ digits get wider slots with a smaller font below 1280px.
- **The design changes listed under Visual changes were decided by Ilya Bielov** after hands-on testing of the branch, where the handoff or the ticket text did not work on real pages.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Page state lives in the URL: refresh, a shared link and Back / Forward open the same page. A filter, search, sort or lead-type change returns to page 1 and drops `page` from the URL.
- `?page=999999` opens the last page; `?page=abc`, `0` or `-2` open page 1.
- Go to page accepts digits only. `0`, empty or a number above the last page shows a red error and sends no request.
- If a page fails to load, the current rows stay and a toast says «Couldn't load page N. Try again.». The lead feed no longer wipes its cards on a failed request.
- Everything fits one page → only the range line («Showing 1–18 of 18 leads»), without the pager and Go to page. No results → no bar.
- A page change, sort, search or filter scrolls to the top of the table or the cards, just under the header, instead of the top of the window (MyCRM My leads included).
- On /leads a filter, lead type or sort change from page 2 or later sends one request for page 1, with no extra request for the old page. Sort in Referrals, Clear filters in Game Mode subscriptions and Clear in five more admin tables return to page 1.
- While the next page loads, the table shows as many skeleton rows as the page it replaces, so the bar does not jump.

## Visual changes
All 48 istl-table pages, the lead feed (/leads and its embeds) and AutoMatch: the bottom bar from the pen.dev handoff (pagination.pen, «Pagination — Dev Handoff», nodes K2KGZ and i375jR) replaces the old pagination look.

### Design changes beyond the ticket — decided by Ilya Bielov (2026-11-02)
These depart from the ticket text or the handoff on purpose. Ilya Bielov made each call after hands-on testing on the branch; QA should treat them as the intended behaviour, not as defects.

- **Phone (< 768px): the bar sticks to the bottom while the bottom menu is hidden.** The ticket says the bar is not sticky below 768px. Now: scrolling down hides the bottom menu and the Sort By / Filter pill, and the bar slides up into their place (150 ms in, 250 ms out, in step with the menu). Scrolling up brings the menu back and the bar slides away. At the end of the lead feed the bar sits flush with the screen bottom, with no empty strip under it. Admin tables keep the 70px bottom-menu space at the very end of the page, so a short page never hides the bar under the menu.
- **Phone tap targets are 36×36, not 44px.** Page numbers and the Previous / Next arrows are square, the same as on desktop.
- **Page buttons up to 999 are square 36×36.** The handoff widened every slot to 44px for a three-digit last page. Now 1–3 digits stay 36×36, and the pager still does not shift between pages. Four or more digits (1,000+ pages) keep the wider slots.
- **The sticky bar spans the full content width on tablet and laptop (768–1199px), and on the phone on /leads and /auto-match.** Edge to edge, over the page gutter.
- **Shadow above the sticky bar.** Same tint as the sticky search header (`rgba(10, 13, 20, 0.16)`), cast only upwards, with no spill past the sides.
- **No gap under the sticky bar.** The site footer is hidden, so the page's bottom margin under a sticky bar was removed: the bar ends flush with the screen bottom.
- **Under a table (≥ 1200px) the bar continues the table's frame.** It has the same 1px side borders (`#e2e4e9`), so the edges line up without a 1px step.
- **The chat launcher and the admin pages' floating «+ Add» sit above the sticky bar.** 84px from the bottom on desktop and tablet; 120px on the phone while the bottom menu is hidden. Both end 16px over the bar.
- **AutoMatch (/auto-match, /subscriptions):** on desktop the bar is exactly as wide as the program cards, 16px under the last card. Tablet and phone are full width, as above.

### Fixes found while testing
- **No jump on a page change.** While a page loads, a table shows as many skeleton rows as the page it replaces (it used to show 5), so the sticky bar stays put.
- **The lead card's mini map no longer paints over the sticky bar.** The Leaflet panes are now contained inside the map. Visible on available (not sold-out) leads.

## Risk & regressions
- Blast radius: every paginated admin table, MyCRM My leads and Issues, the lead feed (also embedded on homepage, get-leads, bookmarks, leadfeed-frame — not sticky there) and AutoMatch.
- Global CSS in `src/styles.scss` keyed on a sticky bar being on the page (`body:has(istl-pagination.pagination--sticky)`) lifts the Intercom launcher and the admin `.post-controls` «+ Add». A page with a sticky bar and another floating element at the bottom may need the same lift.
- `istl-table` now renders as many skeleton rows as its current rows while loading (min 5). A long table without pagination renders that many skeletons on a reload.
- No feature flag. No BE change: the list endpoints already take `page` and `limit`.
- The branch conflicts with `dev` in 41 files (the same lists changed there); they are resolved in the merge commit to `dev`.

## How to verify
On `dev`, as an admin for the tables and AutoMatch, and as a buyer (wholesaler) for /leads and /my-leads:
- 1440px, /registrations: bar sticky at the bottom, range on the left, pager in the center, Go to page on the right. Go to page 11 → `?page=11`; refresh → still page 11; Back → the previous page.
- /registrations?page=999999 → the last page. /leads?page=abc → page 1.
- Go to page with 0, empty or above the last page → red error, no list request in the Network tab.
- 1024px: bar full content width, no Go to page. 375px on /leads: scroll down — the menu hides and the bar slides in at the bottom; scroll up — the menu returns.
- A list that fits one page (e.g. a buyer with up to 24 AutoMatch programs): only the range line, no pager and no Go to page.
- /leads on page 3, change a filter → one list request for page 1, the window stops at the top of the feed.
- Unit suite and `ng build` pass.

## Context for whoever picks this up next
- `istl-pagination` takes `paginate` (an ngx-pagination instance), `itemsLabel`, `sticky`, `scrollTarget`, `bleed` (phone edge-to-edge offset) and emits `pageChange`. The host gets `pagination--sticky` only when the bar is sticky AND shown (hidden = zero results; one page still shows the range line); every page-level rule (container bottom margin, chat and «+ Add» lift, bulk-bar position, table frame) keys on that class, so a hidden bar turns them all off.
- A projected `istl-table-bulk-bar` (`<ng-content>`) rides above the sticky bar; the hidden host is `display: contents` so the bulk bar still shows.
- The phone animation moves the bar's `bottom`, not `transform`: a transform would make the host the containing block of the fixed bulk bar inside it.
- Read the page from the URL only through `readPageParam` (integer ≥ 1, else 1); `search-filters.component.ts` still parses `+queryParams.page` on its own.
- 22 tables outside the istl-table family (DealSpeed, billing, sale-leads credits, company users, closer-program contracts, lessons, provider, conflict, spinwheel) still use the old `<pagination-controls>`; they were out of scope.

## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
- `src/app/shared/ui/pagination/istl-pagination.component.ts:55` — `IstlPaginationComponent` (`istl-pagination`)
- `src/app/pages/leads/leads-list/leads-list.component.ts:131` — `LeadsListComponent` (`app-leads-list`) · shown on `/get-leads`, `/get-leads-signup`, `/homepage`, `/leadfeed-frame`
- `src/app/pages/admin/cities/cities.component.ts:27` — `CitiesComponent` (`app-cities`) · shown on `/cities`
- `src/app/pages/admin/affiliations/withdraws/withdraws.component.ts:37` — `WithdrawsComponent` (`app-withdraws`) · shown on `/withdraws`
- `src/app/pages/admin/lead-hub/lead-hub.component.ts:118` — `LeadHubComponent` (`app-lead-hub`) · shown on `/lead-hub`
- `src/app/pages/admin/premiums/premiums.component.ts:45` — `PremiumsComponent` (`app-premiums`) · shown on `/premiums`
- `src/app/pages/admin/subscription-conflicts/subscription-conflicts.component.ts:35` — `SubscriptionConflictsComponent` (`app-subscription-conflicts`) · shown on `/conflicts`
- `src/app/pages/admin/learnings/learnings.component.ts:38` — `LearningsComponent` (`app-learnings`) · shown on `/coachings`
- `src/app/pages/admin/pro-plans/pro-plans.component.ts:38` — `ProPlansComponent` (`app-pro-plans`) · shown on `/pro-plans`
- `src/app/pages/admin/prices/prices-category/prices-category.component.ts:62` — `PricesCategoryComponent` (`app-prices-category`) · shown on `/prices-category`
- `src/app/pages/my-leads/my-leads.component.ts:161` — `MyLeadsComponent` (`app-my-leads`) · shown on `/my-leads`
- `src/app/pages/admin/categories/categories.component.ts:33` — `CategoriesComponent` (`app-categories`) · shown on `/categories`
- `src/app/pages/admin/push-token-managing/push-token-managing.component.ts:32` — `PushTokenManagingComponent` (`app-push-token-managing`) · shown on `/push-tokens`
- `src/app/pages/issues/issues.component.ts:89` — `IssuesComponent` (`app-issues`) · shown on `/issues`, `/webview/issues`
- `src/app/pages/admin/logs/logs.component.ts:35` — `LogsComponent` (`app-logs`) · shown on `/logs`
- _+96 more changed source files — see Files changed_

## Files changed
- **Added (16):** `page-url-sync.spec.ts`, `page-url-sync.ts`, `affiliations.store.spec.ts`, `cities.component.spec.ts`, `tags.component.spec.ts`, `auto-match-list.store.spec.ts`, `leads-list.component.spec.ts`, `my-leads.component.spec.ts`, `istl-pagination.component.html`, `istl-pagination.component.scss`, `istl-pagination.component.spec.ts`, `istl-pagination.component.ts` _+4 more_
- **Modified (175):** `change-filter.ts`, `get-items.spec.ts`, `get-items.ts`, `list-filters.ts`, `list-sort.ts`, `page-change.ts`, `search-filters.component.spec.ts`, `search-filters.component.ts`, `affiliations.component.html`, `affiliations.component.ts`, `affiliations.store.ts`, `withdraws.component.html` _+163 more_

<details><summary>diffstat</summary>

```
 .../auto-match-list/auto-match-list.component.scss |  19 +-
 .../auto-match-list.component.spec.ts              | 112 ++-
 .../auto-match-list/auto-match-list.component.ts   |  13 +-
 .../pages/auto-match-list/auto-match-list.model.ts |   2 +
 .../auto-match-list/auto-match-list.store.spec.ts  | 221 +++++
 .../pages/auto-match-list/auto-match-list.store.ts | 103 ++-
 src/app/pages/homepage2/homepage2.component.ts     |   1 +
 src/app/pages/issues/issues.component.html         |  15 +-
 src/app/pages/issues/issues.component.spec.ts      | 148 ++-
 src/app/pages/issues/issues.component.ts           |  60 +-
 .../lead-card-old/lead-card-old.component.scss     |   6 +
 .../lead-item-map/lead-item-map.component.scss     |   2 +
 .../leads-list/lead-item/lead-item.component.scss  |   6 +
 .../leads/leads-list/leads-list.component.html     |  16 +-
 .../leads/leads-list/leads-list.component.scss     |  41 +-
 .../leads/leads-list/leads-list.component.spec.ts  | 600 +++++++++++++
 .../pages/leads/leads-list/leads-list.component.ts |  99 ++-
 .../pages/leads/leads-list/leads-list.module.ts    |   2 +
 src/app/pages/leads/leads.component.spec.ts        |   4 +
 src/app/pages/leads/leads.component.ts             |   2 +
 src/app/pages/my-leads/my-leads.component.html     |  58 +-
 src/app/pages/my-leads/my-leads.component.spec.ts  | 148 +++
 src/app/pages/my-leads/my-leads.component.ts       |  68 +-
 src/app/pages/my-leads/my-leads.module.ts          |   2 +
 .../ui/pagination/istl-pagination.component.html   | 102 +++
 .../ui/pagination/istl-pagination.component.scss   | 453 ++++++++++
 .../pagination/istl-pagination.component.spec.ts   | 989 +++++++++++++++++++++
 .../ui/pagination/istl-pagination.component.ts     | 158 ++++
 .../ui/pagination/page-query-sync.service.spec.ts  | 160 ++++
 .../ui/pagination/page-query-sync.service.ts       |  63 ++
 src/app/shared/ui/pagination/page-query.spec.ts    |  41 +
 src/app/shared/ui/pagination/page-query.ts         |  20 +
 src/app/shared/ui/table/README.md                  |  13 +-
 .../istl-table-bulk-bar.component.scss             |  29 +
 src/app/shared/ui/table/istl-table.component.scss  |   5 +
 .../shared/ui/table/istl-table.component.spec.ts   |   8 +
 src/app/shared/ui/table/istl-table.component.ts    |   9 +-
 src/assets/scss/_containers.scss                   |   5 +
 src/styles.scss                                    |  41 +
 191 files changed, 7551 insertions(+), 1614 deletions(-)
```
</details>
