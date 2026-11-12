# ISTL-7918 — Add new pagination to istl-table pages and the lead feed

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-12** · PR [#1012](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1012) → `dev` · branch `feature/ISTL-7918-add-new-pagination-istl-table` · commit `99daf5a9d`
>
> **2026-11-12:** on phones the chat button now sits inside the pagination bar instead of above it (PR #1012).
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

**Update 2026-11-11 (QA return, PR #1009).** The functional defects from QA are fixed, except the Lead type reset in MyCRM: it is a one-line change made in the merge commit to `dev`. The visual defects are fixed too, except the ones listed under Visual changes as decided:
- Previous / Next are 36×36 icon-only arrows on every width, with the name in a tooltip.
- `?page=999999` on the lead feed and Lead Hub opens the last page even when search refuses a page that deep.
- MyCRM reads an invalid page as page 1.
- Back after a failed page change works on the first press.
- The bar waits for the first answer instead of showing «1 of 1».
- A deep link with filters keeps its page.
- No shadow above the bar, only its 1px top line.
- Hover changes only the background; a disabled arrow does not react and has no tooltip.
- Go to page has the design typography, the arrow icon on its button, and its error 6px above the field.
- Page slot widths follow the handoff.

## Why it was built this way
- **One component, one URL contract.** Every list store moved to the same page-change handlers and the same `?page` sync (`page-query.ts`, `page-query-sync.service.ts`), so refresh, Back, an out-of-range page and a failed page load behave the same on all 50 lists. Per-page variants were rejected: they are how 43 of 48 tables ended up without `?page`.
- **ngx-pagination stays as the engine.** `<pagination-template>` gives the page window and the `paginate` pipe the lists already use. Only the old `<pagination-controls>` markup and its global styles are gone.
- **An out-of-range page is corrected in the data layer, not in the bar.** `?page=999999` refetches the last real page and rewrites the URL. On the lead feed and Lead Hub, search answers such a page with an error (its result window is limited), so the FE treats that error as «past the end» and opens the last page. The search service is not changed. A page that fails to load for any other reason keeps the previous rows and the previous page in the URL, and shows «Couldn't load page N. Try again.».
- **Slot widths follow the handoff.** Numbers up to 999 are 36×36 squares, 1,000 and up are as wide as their text (for example, «2,005» is 58px), and the ellipsis is 28px (20px on the phone). As a result the pager width can change between pages when the last page has four or more digits.
- **The phone bar docks rather than disappears.** A bar that only sits at the very end of the list was rejected: on the feed the bottom menu and the Sort By / Filter pill covered it. The approach approved on PR #980 was kept instead: the bar takes the menu's place while the menu is hidden. Near the end of the list it docks above the menu and the pill, so they never overlap.
- **The design changes listed under Visual changes were decided by Ilya Bielov** after hands-on testing of the branch, where the handoff or the ticket text did not work on real pages.
- **Phone chat button inside the bar, not above it.** Anywhere above the bar covers the cards that scroll beneath it (the lead card info icon on /leads), and hiding the launcher would remove support on the phone. The free spot is the right end of the range line, so the launcher sits 4px above the pager row (60px from the bottom with a 104px bar) or centred in a 68px single-page bar (10px). One rule for /leads and the tables.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Page state lives in the URL: refresh, a shared link and Back / Forward open the same page. A filter, search, sort or lead-type change returns to page 1 and drops `page` from the URL.
- `?page=999999` opens the last page (the lead feed and Lead Hub included); `?page=abc`, `0` or `-2` open page 1 (MyCRM My leads included).
- Go to page accepts digits only. `0`, empty or a number above the last page shows a red error («Enter 1–647») 6px above the field and sends no request. The next keystroke clears it.
- If a page fails to load, the current rows stay, the URL goes back to the previous page, and a toast says «Couldn't load page N. Try again.». Back then works on the first press. The lead feed no longer wipes its cards on a failed request.
- Everything fits one page → only the range line («Showing 1–18 of 18 leads»), without the pager and Go to page. No results → no bar. Until the first answer arrives the bar is not shown.
- A page change, sort, search or filter scrolls to the top of the table or the cards, just under the header, instead of the top of the window (MyCRM My leads included).
- On /leads a filter, lead type or sort change from page 2 or later sends one request for page 1, with no extra request for the old page.
- While the next page loads, the table shows as many skeleton rows as the page it replaces, so the bar does not jump.
- Phone (< 768px):
  - Scrolling down hides the bottom menu, and the bar slides up into its place at the screen bottom.
  - Scrolling up brings the menu back, and the bar slides away below the screen.
  - In the last ~280px of a list with the menu shown, the bar docks above the menu (on /leads also above the Sort By / Filter pill, plus 8px) and stays there.
  - While the bar is at the bottom, the chat launcher sits inside the bar, in its top-right corner 4px above the Next arrow (centred in a single-page bar), so it no longer covers the cards above the bar. The admin «+ Add» and the «Show N new leads» pill sit above the bar.

## Visual changes
All 48 istl-table pages, the lead feed (/leads and its embeds) and AutoMatch: the bottom bar from the pen.dev handoff (pagination.pen, «Pagination — Dev Handoff», nodes K2KGZ and i375jR) replaces the old pagination look.

### Design changes beyond the ticket — decided by Ilya Bielov
These depart from the ticket text, the handoff or a QA expectation on purpose. QA should treat them as the intended behaviour, not as defects.

- **Phone (< 768px): the bar is sticky while the bottom menu is hidden** (QA defect 3). The ticket says the bar is not sticky below 768px. Dmytro Ovcharenko approved PR #980 on 2026-11-05 with this behaviour in it, and it is kept: the bar slides into the menu's place while the menu is hidden. The overlap QA saw (defect 2: the bar under the menu and the pill) is fixed by docking the bar above them near the end of the list.
- **End of the lead feed on the phone: the space under the bar is the bottom menu + the Sort By / Filter pill + 8px**, not only the menu height and safe area from the ticket. Otherwise the pill covers the bar.
- **Phone tap targets are 36×36, not 44px** (QA visual 5). Page numbers and the Previous / Next arrows stay the same squares as on desktop. The ellipsis is 20×36.
- **Page buttons up to 999 are square 36×36.** The handoff's padding would make a three-digit number about 46px wide.
- **Tablet (768–1279px): the range text stays 12px** (QA visual 11 expects 13px), and the gap from an arrow to the first number is 16px, as in the handoff's tablet node (eFV0S). It is 12px on desktop and on the phone.
- **The sticky bar spans the full content width on tablet and laptop (768–1199px), and on the phone on /leads and /auto-match.** Edge to edge, over the page gutter.
- **No gap under the sticky bar.** The site footer is hidden, so the page's bottom margin under a sticky bar was removed: the bar ends flush with the screen bottom.
- **Under a table (≥ 1200px) the bar continues the table's frame.** It has the same 1px side borders (`#e2e4e9`), so the edges line up without a 1px step.
- **The chat launcher and the admin pages' floating «+ Add» sit above the sticky bar.** 84px from the bottom on desktop and tablet; on the phone, while the bottom menu is hidden, the chat launcher sits inside the bar (since 2026-11-12: above it, it covered the lead card info icon) and «+ Add» stays above it.
- **AutoMatch (/auto-match, /subscriptions):** on desktop the bar is exactly as wide as the program cards, 16px under the last card. Tablet and phone are full width, as above.

### Fixes found while testing
- **No jump on a page change.** While a page loads, a table shows as many skeleton rows as the page it replaces (it used to show 5), so the sticky bar stays put.
- **The lead card's mini map no longer paints over the sticky bar.** The Leaflet panes are now contained inside the map. Visible on available (not sold-out) leads.

## Risk & regressions
- Blast radius: every paginated admin table, MyCRM My leads and Issues, the lead feed (also embedded on homepage, get-leads, bookmarks, leadfeed-frame — not sticky there) and AutoMatch.
- Global CSS in `src/styles.scss` keyed on a sticky bar being on the page (`body:has(istl-pagination.pagination--sticky)`, and on the phone `body.bars-hidden`) lifts the Intercom launcher and the admin `.post-controls` «+ Add». A page with a sticky bar and another floating element at the bottom may need the same lift.
- Phone, admin tables: while the bar is docked above the shown menu near the end of a list, the chat launcher (75px from the bottom) can sit over the Next arrow.
- Phone: «near the end of the list» is recalculated on scroll, resize and navigation. If the list height changes without a scroll (for example, a filter turns a short list into a long one), the docked state updates on the next touch scroll.
- The Go to page button uses a new `arrow-right` symbol in `lucide-icons.svg`, and the sprite version (`ICONS_TS`) was bumped. The six other `icons.svg#arrow-right` users are unchanged.
- `istl-table` now renders as many skeleton rows as its current rows while loading (min 5). A long table without pagination renders that many skeletons on a reload.
- No feature flag. No BE change: the list endpoints already take `page` and `limit`.
- PR #1009 conflicts with `dev` in `my-leads.component.ts`, `icon.component.ts` and `lucide-icons.svg`. They are resolved in the merge commit to `dev`, together with the MyCRM Lead type page reset.

## How to verify
On `dev`, as an admin for the tables and AutoMatch, and as a buyer (wholesaler) for /leads and /my-leads:
- 1440px, /users?page=3:
  - the bar is sticky, with no shadow and a 1px top line;
  - «Showing 49–72 of 15,508 users»;
  - Previous → «1» and «647» → Next are 12px apart.
- 1440px, /transactions: «1»–«5» 36×36, ellipsis 28×36, «2,006» about 58px wide.
- Hover on a number or an arrow: only a light grey background, no fading. On page 1, Previous is 40% and shows no tooltip.
- Go to page:
  - 5 + Go → `?page=5`;
  - 9999 + Enter → a red «Enter 1–647» 6px above the field, no list request;
  - typing again clears the error.
- /registrations?page=999999 → the last page. /leads?page=abc → page 1. Refresh on page 3 keeps page 3; Back goes to the previous page.
- 375px:
  - /users: arrows and numbers 36×36, ellipsis 20×36, at most 5 slots, no Go to page.
  - /users and /leads: scroll down → the menu hides and the bar sits at the screen bottom; scroll up → the menu returns and the bar does not overlap it.
  - At the end of /leads the bar stays visible above the menu, and every slot is clickable.
  - /leads and /users, menu hidden: the chat button is inside the bar, its bottom 4px above the Next arrow, not over the range text or any card; scroll up → the button returns above the menu.
- Unit suite (2,886 tests) and `ng build` pass.

## Context for whoever picks this up next
- `istl-pagination` takes `paginate` (an ngx-pagination instance), `itemsLabel`, `sticky`, `scrollTarget`, `bleed` (phone edge-to-edge offset) and emits `pageChange`. The host gets `pagination--sticky` only when the bar is sticky AND shown (hidden = zero results; one page still shows the range line); every page-level rule (container bottom margin, chat and «+ Add» lift, bulk-bar position, table frame) keys on that class, so a hidden bar turns them all off.
- On the phone, `HideOnScrollService` sets two body classes: `bars-hidden` (the menu is away; the bar takes the bottom edge) and `bars-near-end` (the last ~280px of the page; the bar docks at the menu's height plus `--pagination-dock-gap`, which the lead feed sets to its pill's height). The `bars-hidden` rule comes last and wins.
- A projected `istl-table-bulk-bar` (`<ng-content>`) rides above the sticky bar when the bar is on screen, and stays fixed above the menu otherwise. The hidden host is `display: contents`, so the bulk bar still shows. In the closer-program admin table the footer wrapper is `display: contents` on the phone for the same reason.
- The phone animation moves the bar's `bottom`, not `transform`: a transform would make the host the containing block of the fixed bulk bar inside it.
- The global `button:hover { opacity: .8 }` is overridden inside the bar, not changed globally.
- Read the page from the URL only through `readPageParam` (integer ≥ 1, else 1); `search-filters.component.ts` still parses `+queryParams.page` on its own.
- 22 tables outside the istl-table family (DealSpeed, billing, sale-leads credits, company users, closer-program contracts, lessons, provider, conflict, spinwheel) still use the old `<pagination-controls>`; they were out of scope.
- The phone chat offset tells a multi-page bar from a single-page one by `:has(istl-pagination.pagination--sticky .pagination__pager)` in `src/styles.scss`; `.pagination__pager` is rendered only when there is more than one page. Renaming that class or changing the bar height (padding, the 36px pager row) means updating the 60px / 10px offsets.

## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
- `src/app/pages/leads/leads-list/leads-list.component.ts:145` — `LeadsListComponent` (`app-leads-list`) · shown on `/get-leads`, `/get-leads-signup`, `/homepage`, `/leadfeed-frame`
- `src/app/shared/ui/pagination/istl-pagination.component.ts:55` — `IstlPaginationComponent` (`istl-pagination`)
- `src/app/pages/admin/lead-hub/lead-hub.component.ts:118` — `LeadHubComponent` (`app-lead-hub`) · shown on `/lead-hub`
- `src/app/pages/admin/cities/cities.component.ts:27` — `CitiesComponent` (`app-cities`) · shown on `/cities`
- `src/app/pages/my-leads/my-leads.component.ts:162` — `MyLeadsComponent` (`app-my-leads`) · shown on `/my-leads`
- `src/app/pages/admin/affiliations/withdraws/withdraws.component.ts:37` — `WithdrawsComponent` (`app-withdraws`) · shown on `/withdraws`
- `src/app/pages/admin/premiums/premiums.component.ts:45` — `PremiumsComponent` (`app-premiums`) · shown on `/premiums`
- `src/app/pages/admin/subscription-conflicts/subscription-conflicts.component.ts:35` — `SubscriptionConflictsComponent` (`app-subscription-conflicts`) · shown on `/conflicts`
- `src/app/pages/admin/learnings/learnings.component.ts:38` — `LearningsComponent` (`app-learnings`) · shown on `/coachings`
- `src/app/pages/admin/pro-plans/pro-plans.component.ts:38` — `ProPlansComponent` (`app-pro-plans`) · shown on `/pro-plans`
- `src/app/pages/admin/prices/prices-category/prices-category.component.ts:62` — `PricesCategoryComponent` (`app-prices-category`) · shown on `/prices-category`
- `src/app/pages/admin/categories/categories.component.ts:33` — `CategoriesComponent` (`app-categories`) · shown on `/categories`
- `src/app/pages/admin/push-token-managing/push-token-managing.component.ts:32` — `PushTokenManagingComponent` (`app-push-token-managing`) · shown on `/push-tokens`
- `src/app/pages/issues/issues.component.ts:89` — `IssuesComponent` (`app-issues`) · shown on `/issues`, `/webview/issues`
- `src/app/pages/admin/logs/logs.component.ts:35` — `LogsComponent` (`app-logs`) · shown on `/logs`
- _+98 more changed source files — see Files changed_

## Files changed
- **Added (16):** `page-url-sync.spec.ts`, `page-url-sync.ts`, `affiliations.store.spec.ts`, `cities.component.spec.ts`, `tags.component.spec.ts`, `auto-match-list.store.spec.ts`, `leads-list.component.spec.ts`, `my-leads.component.spec.ts`, `istl-pagination.component.html`, `istl-pagination.component.scss`, `istl-pagination.component.spec.ts`, `istl-pagination.component.ts` _+4 more_
- **Modified (179):** `hide-on-scroll.service.spec.ts`, `hide-on-scroll.service.ts`, `change-filter.ts`, `get-items.spec.ts`, `get-items.ts`, `list-filters.ts`, `list-sort.ts`, `page-change.ts`, `search-filters.component.spec.ts`, `search-filters.component.ts`, `affiliations.component.html`, `affiliations.component.ts` _+167 more_

<details><summary>diffstat</summary>

```
 .../auto-match-list/auto-match-list.component.ts   |  13 +-
 .../pages/auto-match-list/auto-match-list.model.ts |   2 +
 .../auto-match-list/auto-match-list.store.spec.ts  | 222 +++++
 .../pages/auto-match-list/auto-match-list.store.ts | 103 ++-
 src/app/pages/homepage2/homepage2.component.ts     |   1 +
 src/app/pages/issues/issues.component.html         |  15 +-
 src/app/pages/issues/issues.component.spec.ts      | 148 +++-
 src/app/pages/issues/issues.component.ts           |  62 +-
 .../lead-card-old/lead-card-old.component.scss     |   6 +
 .../lead-item-map/lead-item-map.component.scss     |   2 +
 .../leads-list/lead-item/lead-item.component.scss  |   6 +
 .../leads/leads-list/leads-list.component.html     |  16 +-
 .../leads/leads-list/leads-list.component.scss     |  42 +-
 .../leads/leads-list/leads-list.component.spec.ts  | 811 ++++++++++++++++++
 .../pages/leads/leads-list/leads-list.component.ts | 174 +++-
 .../pages/leads/leads-list/leads-list.module.ts    |   2 +
 src/app/pages/leads/leads.component.spec.ts        |   4 +
 src/app/pages/leads/leads.component.ts             |   2 +
 src/app/pages/my-leads/my-leads.component.html     |  58 +-
 src/app/pages/my-leads/my-leads.component.spec.ts  | 188 +++++
 src/app/pages/my-leads/my-leads.component.ts       |  81 +-
 src/app/pages/my-leads/my-leads.module.ts          |   2 +
 src/app/shared/ui/icon/icon.component.ts           |   2 +-
 .../ui/pagination/istl-pagination.component.html   | 105 +++
 .../ui/pagination/istl-pagination.component.scss   | 337 ++++++++
 .../pagination/istl-pagination.component.spec.ts   | 921 +++++++++++++++++++++
 .../ui/pagination/istl-pagination.component.ts     | 158 ++++
 .../ui/pagination/page-query-sync.service.spec.ts  | 299 +++++++
 .../ui/pagination/page-query-sync.service.ts       | 148 ++++
 src/app/shared/ui/pagination/page-query.spec.ts    |  41 +
 src/app/shared/ui/pagination/page-query.ts         |  20 +
 src/app/shared/ui/table/README.md                  |  13 +-
 .../istl-table-bulk-bar.component.scss             |  31 +
 src/app/shared/ui/table/istl-table.component.scss  |   5 +
 .../shared/ui/table/istl-table.component.spec.ts   |   8 +
 src/app/shared/ui/table/istl-table.component.ts    |   9 +-
 src/assets/icons/lucide-icons.svg                  |   3 +
 src/assets/scss/_containers.scss                   |   5 +
 src/styles.scss                                    |  57 ++
 195 files changed, 8280 insertions(+), 1638 deletions(-)
```
</details>
