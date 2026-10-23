---
ticket: ISTL-7858
type: Task
generated: 2026-10-23T07:38:30+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7858 — [AutoMatch] Show admin custom Lead price in setup and lock Lead price field

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7858

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-22  |  **Updated:** 2026-10-22  |  **Labels:** —

## Description

Description

When an admin sets a custom lead price for a user, AutoMatch setup still shows the client the standard minimum (e.g. Lead price (min. $150)) and lets them edit the price. Users get confused during setup. If a custom price is set, show it and don't let the client change it.

Custom prices are used for negotiated AutoMatch rates and for agents with pristine-condition homes, set as low as $75.

Rules

- Applies only to users with a custom lead price set by an admin.

- In Set your lead price and monthly budget:

- the lead price input shows the custom price and is disabled;

- the label shows Lead price without the (min. $…) part;

- the helper text Higher price = higher priority on incoming leads… is replaced with: "Your lead price is a custom rate set by our team, so it can't be changed here. Contact us if you have questions."

- Priority is calculated from the price as usual, so a low custom price can show low priority.

- In Setup Summary, Lead price shows the same price as the field, and Leads/month is calculated from it.

- Monthly budget and Weekend lead delivery stay editable.

- If the admin changes or removes the custom price, setup shows the new state the next time it is opened. Removed → back to the editable field with the standard minimum.

Acceptance criteria

- A user with a $100 custom price: the lead price input shows 100, can't be edited, the label has no (min. $…), and the custom-price helper text is shown.

- Priority next to the locked field matches what the same price would show for a regular user.

- Users can change Monthly budget, click Continue, finish setup, and leads are bought at the price shown.

- Admin removes the custom price: when setup is opened again, the user sees the editable field with the standard minimum.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
Sofiia Trokhymchuk

### Assigned FE
Ilya Bielov


## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7858`; context+captions: `attachments/INDEX.md`)

- `34242` image-20261022-070040.png — image/png — 136420 B — Description #1

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Natalia Dirieieva *(2026-10-22)*
  - before: h2. Description

When an admin sets a custom lead price for a user, AutoMatch setup still shows the client the standard minimum (e.g. {{Lead price (min. $150)}}) and lets them edit the price. Users get confused during setup. If a custom price is set, show it and don't let the client change it.

Cust
  - after:  h2. Description

When an admin sets a custom lead price for a user, AutoMatch setup still shows the client the standard minimum (e.g. {{Lead price (min. $150)}}) and lets them edit the price. Users get confused during setup. If a custom price is set, show it and don't let the client change it.

Cust
- **description** edited by Natalia Dirieieva *(2026-10-22)*
  - before: h2. Description

When an admin sets a custom lead price for a client, AutoMatch setup still shows the client the standard minimum (e.g. {{Lead price (min. $155)}}) and lets them edit the price. Clients get confused during setup. If a custom price is set, show it and don't let the client change it.


  - after:  h2. Description

When an admin sets a custom lead price for a user, AutoMatch setup still shows the client the standard minimum (e.g. {{Lead price (min. $150)}}) and lets them edit the price. Users get confused during setup. If a custom price is set, show it and don't let the client change it.

Cust
- **description** edited by Natalia Dirieieva *(2026-10-22)*
  - before: h2. Description

When an admin sets a custom lead price for a client, AutoMatch setup still shows the client the standard minimum (e.g. {{Lead price (min. $155)}}) and lets them edit the price. Clients get confused during setup. If a custom price is set, show it and don't let the client change it.


  - after:  h2. Description

When an admin sets a custom lead price for a client, AutoMatch setup still shows the client the standard minimum (e.g. {{Lead price (min. $155)}}) and lets them edit the price. Clients get confused during setup. If a custom price is set, show it and don't let the client change it.


- 👤 assignee changed 1× — latest — → **Ilya Bielov** by Sergey Maystrenko *(2026-10-22)*

_Status: 3 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 0 PR(s), 0 branch(es)
- [x] Custom fields scanned — 4 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 12 events, 3 content edit(s), 1 assignee move(s), 0 reopen(s), 3 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 1/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
