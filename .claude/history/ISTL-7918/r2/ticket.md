---
ticket: ISTL-7918
type: Task
generated: 2026-11-04T07:27:10+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7918 — Add new pagination to istl-table pages and the lead feed

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7918

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Dmytro Ovcharenko
**Created:** 2026-10-28  |  **Updated:** 2026-11-04  |  **Labels:** —

## 🆕 Delta

- 📎 new attachment: `34375_ISTL-7918-FE-IMPACT.md`
- 🔗 new PR #980 (OPEN)

## Description

#### Context

The new tables (istl-table, 48 pages with pagination: 46 admin pages, MyCRM my-leads and issues) and the lead feed (app-leads-list) still use the stock ngx-pagination 6.0.3 <pagination-controls> with the old look from src/styles.scss (lines 1488–1642). The design (pagination.pen (https://app.pen.dev/s/oM8sx1CY0YRavxxLl3QkckcMXQuJ7MvRdgO7MhmNE0k), "Pagination — Dev Handoff") replaces it with a bottom bar: result range, page list with Previous / Next and a Go to page field.

What is missing today:

- Only 5 of the 48 tables keep ?page in the URL, so a refresh or a shared link opens page 1.

- There is no result range and no way to jump to a far page except clicking through the list.

- The lead feed shows 7 slots on every screen (paginationMaxSize = 7 in both branches, leads-list.component.ts:910–915), wipes the cards when a request fails (errorLeadsFound, leads-list.component.ts:779) and shows an empty state when ?page is above the last page.

Once done, all 48 tables and the lead feed get the same pagination: sticky to the bottom on desktop and tablet, the current range always visible, and page state in the URL so links, refresh and Back work.

#### Changes

FE — ispeedtolead-fe

The sub-sections below map 1:1 to separate PRs, in execution order.

##### 1. Shared pagination component

- New istl-pagination in src/app/shared/ui/pagination/, built on ngx-pagination's pagination-template directive (custom markup, the library's page math).

- Look and states exactly as in the handoff: page 36×36 radius 8, current #FDEEEE / border #F5B8B8 / text #D90000 600, hover #F5F7FA, focus ring 2px #1D5FD1 (:focus-visible only), Previous / Next as 36×36 arrow buttons with tooltips "Previous page" / "Next page", disabled at 40% opacity, ellipsis 28×36 not clickable, Poppins, lucide icons.

- Range text "Showing 
{from}
–

{to}
of 

{total}

{items}" with thousands separators and an en dash; {{{items}
}} comes from an input per table (e.g. users, coupons), leads on the lead feed.

- Go to page field: digits only, Enter or the arrow button submits, 0 / empty / above last shows the error state and sends no request, the error clears on the next keystroke.

- Hide rules: one page → range only; 0 results → no bar.

- Responsive: ≥ 1280 everything; 768–1279 no Go to page; < 768 range above the pager, 44px tap targets, max 5 slots, no Go to page.

- Accessibility: <nav aria-label="Pagination">, aria-current="page", aria-disabled on Previous / Next, ellipsis aria-hidden, range aria-live="polite".

##### 2. Switch the 48 tables

- Replace <pagination-controls> with istl-pagination in all 48 istl-table pages.

- Sync ?page with the URL: changing filters, search or sort resets to page 1 and drops page; on load read it from the URL, and if it is above the last page, open the last page (pageBoundsCorrection).

- Page click: highlight the new page right away, show the table skeleton, scroll to the top of the table.

- Request fails: keep the current rows and page, show the toast "Couldn't load page N. Try again.", put the previous page back in the URL.

- Desktop and tablet: the bar is sticky to the bottom of the content area, 68px, white, 1px top border #E2E4E9, the page gets 68px bottom padding. Lift istl-table-bulk-bar above the bar when both are shown.

- Below 768px: not sticky, the bar is the last block after the table, fully visible above app-bottom-nav.

##### 3. Switch the lead feed

- Replace <pagination-controls> in leads-list.component.html with istl-pagination; max 7 slots on ≥ 768, 5 below.

- Same behaviour as step 2: reset to page 1 on filter / lead type / sort / search change, out-of-range page → last page, failed request keeps the cards with a toast instead of errorLeadsFound clearing them.

- Sticky bar only where the feed is the page (/leads); homepage2, get-leads, bookmarks and leadfeed-frame get the new look in the flow.

- Below 768px: not sticky, after the last card; the feed bottom padding = bottom menu height + safe-area inset.

#### Out of scope

- The Per page picker (12 · 24 · 48 · 96) and saving the page size per user — not now; the page size stays 24 (ApiService.PAGE_LIMIT, leadsPerPage in leads.service.ts:416).

- The other 23 templates that still use <pagination-controls> (properties pages and others) keep the old look; the global .pagination .ngx-pagination styles in src/styles.scss stay for them.

#### Technical notes

- ngx-pagination's createPageArray returns exactly the slots of the handoff's reference logic for maxSize 7 (1–5 … last / 1 … c−1 c c+1 … last / 1 … last−4…last) and 5 (1 2 3 … last / 1 … c … last / 1 … last−2…last), so the page math is not rewritten.

- Without Per page the right group holds only Go to page, and on tablet it is empty; the pager stays centered.

- Not sticky below 768px is the task owner's decision: app-bottom-nav is fixed there (bottom-nav.component.scss:16) and two fixed bars would cover ~150px. Tablet has no bottom nav, so it stays sticky like desktop.

- istl-table-bulk-bar is position: fixed; bottom: 16px (istl-table-bulk-bar.component.scss:2) and would sit on top of the sticky bar.

- Design conflicts resolved by the handoff: Previous / Next are arrow buttons without text (the feed screen mockup shows "Previous" / "Next" labels); the phone shows page numbers as in the examples, not only a page counter.

#### Dependencies

- None.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned FE
Ilya Bielov

### Acceptance criteria
1. At 1440px on /leads, Admin → Users, Lead Hub and MyCRM the bar is sticky to the bottom and matches the handoff: range on the left, pager in the center, Go to page on the right.

2. Page list with 2,005 pages: page 1 shows 1 2 3 4 5 … 2,005 with Previous disabled; page 250 shows 1 … 249 250 251 … 2,005; page 2,005 shows 1 … 2,001 2,002 2,003 2,004 2,005 with Next disabled. With ≤ 7 pages every page is shown with no ellipsis.

3. At 1024px the bar is sticky and Go to page is hidden. At 375px the bar is not sticky, sits after the last row / card fully above the bottom menu, shows at most 5 slots and hides Go to page.

4. Go to page with 0, empty or a number above the last page shows the red error state and sends no list request (Network tab); a valid number opens that page and sets ?page=N.

5. Refreshing on page 3 of Admin → Users opens page 3 again; Back after going 3 → 4 returns to page 3.

6. Opening a table or /leads with ?page=999999 opens the last page, not an empty state.

7. With the list request blocked in DevTools, clicking a page keeps the current rows and highlight, shows "Couldn't load page N. Try again." and puts the previous page back in the URL.

8. Changing a filter, search or sort resets to page 1 and removes page from the URL.

9. With one page only the range is shown; with 0 results the bar is hidden.

10. With rows selected, the bulk bar sits above the sticky pagination and does not cover it.

11. Keyboard: Tab goes Previous → pages → Next → Go to page; the current page has aria-current="page"; axe reports 0 violations for the bar.

12. grep -l "<pagination-controls" over the 48 istl-table templates and leads-list.component.html returns nothing.

13. npm run lint, npm test and npm run build:prod pass.


## Development (PRs / branches — Jira dev panel)

- **#980** `OPEN` — [ISTL-7918] feat(pagination): new istl-pagination on table pages, lead feed and AutoMatch
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/980  ·  `feature/ISTL-7918-add-new-pagination-istl-table` → `dev`  ·  updated 2026-11-02
- branch `feature/ISTL-7918-add-new-pagination-istl-table` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7918`; context+captions: `attachments/INDEX.md`)

- `34375` ISTL-7918-FE-IMPACT.md — application/octet-stream — 15011 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Dmytro Ovcharenko *(2026-10-28)*
  - before: h2. Context

The new tables ({{istl-table}}, 48 pages with pagination: 46 admin pages, MyCRM {{my-leads}} and {{issues}}) and the lead feed ({{app-leads-list}}) still use the stock {{ngx-pagination}} 6.0.3 {{<pagination-controls>}} with the old look from {{src/styles.scss}} (lines 1488–1642). The de
  - after:  h2. Context

The new tables ({{istl-table}}, 48 pages with pagination: 46 admin pages, MyCRM {{my-leads}} and {{issues}}) and the lead feed ({{app-leads-list}}) still use the stock {{ngx-pagination}} 6.0.3 {{<pagination-controls>}} with the old look from {{src/styles.scss}} (lines 1488–1642). The de
- **Acceptance criteria** edited by Dmytro Ovcharenko *(2026-10-28)*
  - after:  # At 1440px on {{/leads}}, Admin → Users, Lead Hub and MyCRM the bar is sticky to the bottom and matches the handoff: range on the left, pager in the center, Go to page on the right.
# Page list with 2,005 pages: page 1 shows {{1 2 3 4 5 … 2,005}} with Previous disabled; page 250 shows {{1 … 249 250
- **description** edited by Dmytro Ovcharenko *(2026-10-28)*
  - after:  h2. Context

The new tables ({{istl-table}}, 48 pages with pagination: 46 admin pages, MyCRM {{my-leads}} and {{issues}}) and the lead feed ({{app-leads-list}}) still use the stock {{ngx-pagination}} 6.0.3 {{<pagination-controls>}} with the old look from {{src/styles.scss}} (lines 1488–1642). The de
- 👤 assignee changed 1× — latest — → **Ilya Bielov** by Dmytro Ovcharenko *(2026-10-28)*

_Status: 6 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Custom fields scanned — 4 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 12 events, 3 content edit(s), 1 assignee move(s), 0 reopen(s), 6 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — 2 change(s) vs the previous fetch
