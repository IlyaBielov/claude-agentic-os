---
ticket: ISTL-7952
type: Task
generated: 2026-11-05T08:33:28+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7952 — [AutoMatch] Do not show Low priority for custom lead price

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7952

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-11-04  |  **Updated:** 2026-11-05  |  **Labels:** —

## Description

Context: In AutoMatch setup, users with a custom lead price see the Priority indicator next to the locked price field. When the custom price is lower than standard, it shows "Low", which is confusing for a rate the user can't change.

Scope: AutoMatch setup → step 03 Price & Budget → Priority indicator next to the locked Lead price field, for users with a custom lead price only.

Acceptance criteria:

- User with a custom lead price and priority "Low": the Priority indicator (label, value and info icon) is not shown next to the Lead price field.

- User with a custom lead price and priority other than "Low" (e.g. "High"): the Priority indicator is shown as today.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
TJ@ispeedtolead.com

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **пов'язаний** `ISTL-7858` — [AutoMatch] Show admin custom Lead price in setup and lock Lead price field *(Done)*

### `ISTL-7858` — [AutoMatch] Show admin custom Lead price in setup and lock Lead price field

**пов'язаний**  |  Task  |  Done  |  пріоритет Medium  |  Oleksii Vasylenko  |  резолюція: Done

#### Description

When an admin sets a custom lead price for a user, AutoMatch setup still shows the client the standard minimum (e.g. Lead price (min. $150)) and lets them edit the price. Users get confused during setup. If a custom price is set, show it and don't let the client change it.

Custom prices are used for negotiated AutoMatch rates and for agents with pristine-condition homes, set as low as $75.

#### Rules

- Applies only to users with a custom lead price set by an admin.

- In Set your lead price and monthly budget:

- the lead price input shows the custom price and is disabled;

- the label shows Lead price without the (min. $…) part; …

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34402` image-20261104-140804.png — image/png — 162845 B — Description #1

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Natalia Dirieieva *(2026-11-04)*
  - before: *Context:* In AutoMatch setup, users with a custom lead price see the {{Priority}} indicator next to the locked price field. When the custom price is low, it shows "Low", which is confusing for a rate the user can't change.

*Scope:* AutoMatch setup → step {{03 Price & Budget}} → {{Priority}} indica
  - after:  *Context:* In AutoMatch setup, users with a custom lead price see the {{Priority}} indicator next to the locked price field. When the custom price is lower than standard, it shows "Low", which is confusing for a rate the user can't change.

*Scope:* AutoMatch setup → step {{03 Price & Budget}} → {{P
- **description** edited by Natalia Dirieieva *(2026-11-04)*
  - before: *Context:* In AutoMatch setup, users with a custom lead price see the {{Priority}} indicator next to the locked price field. When the custom price is low, it shows "Low", which is confusing for a rate the user can't change.

*Scope:* AutoMatch setup → step {{03 Price & Budget}} → {{Priority}} indica
  - after:  *Context:* In AutoMatch setup, users with a custom lead price see the {{Priority}} indicator next to the locked price field. When the custom price is low, it shows "Low", which is confusing for a rate the user can't change.

*Scope:* AutoMatch setup → step {{03 Price & Budget}} → {{Priority}} indica
- 👤 assignee changed 1× — latest — → **Ilya Bielov** by Sergey Maystrenko *(2026-11-04)*

_Status: 3 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 0 PR(s), 0 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 4 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 10 events, 2 content edit(s), 1 assignee move(s), 0 reopen(s), 3 status toggles
- [x] Attachments listed — 1 (downloaded after the parse)
- [x] Attachment context map — 1/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
