---
ticket: ISTL-7930
type: Task
generated: 2026-11-09T09:54:08+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7930 — [Support request] [MyCRM] Add lead type filter to orders table

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7930

**Type:** Task  |  **Status:** Ready for FE  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-30  |  **Updated:** 2026-11-09  |  **Labels:** reopen

## Description

Context: Users can see the Lead type column (Exclusive Lead / Sale Lead) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

Mock-up: https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449

Acceptance criteria:

- The Lead type column header has a filter icon. Clicking it opens a dropdown with All lead types, Exclusive and Sale. Only one option can be selected.

- "All lead types" is selected by default.

- Selecting Exclusive or Sale shows only leads of that type. The table updates right away and the dropdown closes.

- The filter applies to all of the user's orders, not only the loaded page.

- The filter uses the same value as the Lead type column (the type at the time of purchase).

- Refunded leads are included in the results and shown as they are now.

- While a filter is on, the icon is highlighted and a "Lead type: <type>" chip is shown above the table. Clicking "×" on the chip, or choosing All lead types, shows all leads again.

- If no leads match, the table shows "No leads match this filter." with a "Clear filter" button.

- The selection is not saved: after a page reload, "All lead types" is selected again.

- If the Lead type column is hidden in Customize Columns, the filter is hidden too and all leads are shown.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
To Do

### Requirements
Business
Stakeholder
Solution

### Assigned BE
Vladimir Timonin

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **пов'язаний** `ISTL-7724` — [MyCRM] Display lead type column in orders for users  *(Done)*

### `ISTL-7724` — [MyCRM] Display lead type column in orders for users 

**пов'язаний**  |  Task  |  Done  |  пріоритет Medium  |  Karmanov.artem0102  |  резолюція: Done

#### Description

The Lead type column (Exclusive Lead / Sale Lead) in the MyCRM orders table, and its checkbox in Customize Columns, are currently shown only to admins. Make both available to users as well, working the same way as for admins.

#### Rules

- The column shows the lead type at the time of purchase. A lead bought as Exclusive stays Exclusive Lead even after it becomes a Sale lead.

- Visible by default for all users, including users who have already customized their columns. Their other column settings stay unchanged.

**Acceptance criteria:**
- Users see the Lead type column in the MyCRM orders table, in the same position and style as for admins.

- Lead type is in the user's Customize Columns list, and checking or unchecking it shows or hides the column. The choice is saved.

- The column is visible by default, including for users with previously customized columns.

- A lead bought as Exclusive shows Exclusive Lead more than 24h after purchase.

## Development (PRs / branches — Jira dev panel)

- **#992** `MERGED` — [ISTL-7930] fix(my-leads): make active lead type button text white
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/992  ·  `feature/ISTL-7930-add-lead-type-filter-orders` → `dev`  ·  updated 2026-11-06
- **#988** `MERGED` — [ISTL-7930] fix(my-leads): restyle lead type filter icon and chip (follow-up)
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/988  ·  `feature/ISTL-7930-add-lead-type-filter-orders` → `dev`  ·  updated 2026-11-05
- **#987** `MERGED` — [ISTL-7930] feat(my-leads): add lead type filter to orders table
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/987  ·  `feature/ISTL-7930-add-lead-type-filter-orders` → `dev`  ·  updated 2026-11-05
- **#978** `MERGED` — ISTL-7930 - [MyCRM] Add lead type filter to orders table
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/978  ·  `feature/ISTL-7930/add-lead-type-filter-to-orders-table` → `dev`  ·  updated 2026-11-04
- branch `feature/ISTL-7930-add-lead-type-filter-orders` — iSpeedToLead/ispeedtolead-fe
- branch `feature/ISTL-7930/add-lead-type-filter-to-orders-table` — iSpeedToLead/ispeedtolead-be

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34346` image-20261030-101532.png — image/png — 15251 B — Description #1
- `34345` image-20261030-101113.png — image/png — 73682 B — comment by Natalia Dirieieva (2026-10-30) #1
- `34448` image-20261109-095152.png — image/png — 399783 B — comment by Danylo Lozenko (2026-11-09) #1
- `34434` ISTL-7930-FE-IMPACT.md — application/octet-stream — 9541 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Natalia Dirieieva *(2026-10-30)*
  - before: *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Mock-up:* [https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449|https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449]

!im
  - after:  *Context:* Users can see the {{Lead type}} column ({{Exclusive Lead}} / {{Sale Lead}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Mock-up:* [https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449|https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo
- **description** edited by Natalia Dirieieva *(2026-10-30)*
  - before: *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Mock-up:* [https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449|https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449]

!im
  - after:  *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Mock-up:* [https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449|https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449]

!im
- **description** edited by Natalia Dirieieva *(2026-10-30)*
  - before: *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Mock-up:* [https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449|https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449]
*Acc
  - after:  *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Mock-up:* [https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449|https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449]

!im
- **description** edited by Natalia Dirieieva *(2026-10-30)*
  - before: *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Acceptance criteria:*

* The {{Lead type}} column header has a filter icon. Clicking it opens a dropdown with "All l
  - after:  *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Mock-up:* [https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449|https://claude.ai/artifact/Y2mp6J9NvfMVMA9vvo3449]
*Acc
- **description** edited by Natalia Dirieieva *(2026-10-30)*
  - before: *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Acceptance criteria:*

* The {{Lead type}} column header has a filter icon. Clicking it opens a dropdown with "All l
  - after:  *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Acceptance criteria:*

* The {{Lead type}} column header has a filter icon. Clicking it opens a dropdown with "All l
- **description** edited by Natalia Dirieieva *(2026-10-30)*
  - before: *Context:* Users can see the {{Lead type}} column ({{Exclusive Lead}} / {{Sale Lead}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Acceptance criteria:*

* The {{Lead type}} column header has a filter icon. Clicking it opens a dropdown w
  - after:  *Context:* Users can see the {{Lead type}} column ({{Exclusive}} / {{Sale}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Acceptance criteria:*

* The {{Lead type}} column header has a filter icon. Clicking it opens a dropdown with "All l
- **description** edited by Natalia Dirieieva *(2026-10-30)*
  - before: *Context:* Users can see the {{Lead type}} column ({{Exclusive Lead}} / {{Sale Lead}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Acceptance criteria:*

* The {{Lead type}} column header has a filter icon. Clicking it opens a dropdown w
  - after:  *Context:* Users can see the {{Lead type}} column ({{Exclusive Lead}} / {{Sale Lead}}) in the MyCRM orders table, but can't filter by it. It is requested to let users show only one lead type.

*Acceptance criteria:*

* The {{Lead type}} column header has a filter icon. Clicking it opens a dropdown w
- 👤 assignee changed 9× — latest Danylo Lozenko → **Ilya Bielov** by Automation for Jira *(2026-11-09)*

_Status: 14 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Natalia Dirieieva** *(2026-10-30)*: ##### Context:
- **Vladimir Timonin** *(2026-11-03)*: #### BE — done

Branch feature/ISTL-7930/add-lead-type-filter-to-orders-table, commit 5f86552d3.

What was done

- The orders list filters by the lead type at the time of purchase. This is the same value the Lead type column shows (order.lead_status).

- GET /api/orders/all?lead_status=exclusive or ?lead_status=sale filters all of the user's orders on the server, before pagination. totalDocs counts only the matching orders. /api/orders/kanban and /api/orders/count accept the same parameter.

- Refunded orders are included and returned as before. A regular user still gets only their own orders.

- With no lead_status, or with an empty value, all lead types are returned. Several types separated by commas (exclusive,sale) return the orders of each.

- Orders with no lead type, or with the legacy Raw type, match neither Exclusive nor Sale. They are shown only under All lead types, the same as in the column.

- Behaviour change: the parameter now accepts only plain values. A value in any other form (for example lead_status[$ne]=sale) is ignored. Before, it was passed into the database query as is.

- The Swagger description of lead_status is updated.

How to check

1. Call GET /api/orders/all?lead_status=sale as a regular user. Only orders whose Lead type column shows Sale Lead are returned, from all pages, refunded ones included. totalDocs equals their count.

2. Call it with lead_status=exclusive. Only Exclusive Lead orders are returned.

3. Call it without lead_status. All orders are returned, as before.

Tests: modules/orders/tests/ordersLeadTypeFilter.test.js
- **Danylo Lozenko** *(2026-11-09)*: старе посилання з ?lead_status= показує фільтр, якого немає в таблиці.

Відкрити /my-leads?page=1&lead_status=sale — зʼявляється «Selected (1): Sale», на кнопці All filters бейдж 1, а в таблиці 17 750 замовлень без фільтра, Exclusive і Sale вперемішку.

Очікувалось (за імпактом): параметр ігнорується без слідів. Схоже, панель фільтрів досі читає lead_status з URL, хоча зі filters сторінки його прибрали.

Перевіряв під адміном.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 3/3
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 4 PR(s), 2 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 50 events, 7 content edit(s), 9 assignee move(s), 0 reopen(s), 14 status toggles
- [x] Attachments listed — 4 (downloaded after the parse)
- [x] Attachment context map — 3/4 referenced in ticket text
- [x] attachments/INDEX.md written — 3 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 4 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
