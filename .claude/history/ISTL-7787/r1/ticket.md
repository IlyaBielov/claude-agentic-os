---
ticket: ISTL-7787
type: Task
generated: 2026-10-09T07:29:17+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7787 — Add Year built filter to Leadfeed filters

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7787

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-08  |  **Updated:** 2026-10-09  |  **Labels:** —

## Description

Lead Feed filters have no Year built filter. Add a Year built filter below Years of ownership, using the same component (Min/Max inputs plus a range slider) and the same year values as AutoMatch.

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

### Acceptance criteria
- A Year built filter appears in Leadfeed filters directly below Years of ownership, styled the same way.

- The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.

- The inputs and range slider behave exactly like the Years of ownership filter.


## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7787`; context+captions: `attachments/INDEX.md`)

- `34081` image-20261008-075636.png — image/png — 39539 B — Acceptance criteria #1

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **Acceptance criteria** edited by Natalia Dirieieva *(2026-10-08)*
  - before: * A {{Year built}} filter appears in Leadfeed filters directly below {{Years of ownership}}, styled the same way.
* The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.
* The inputs and range slider behave exactly like the Years of ownership filter.
  - after:  * A {{Year built}} filter appears in Leadfeed filters directly below {{Years of ownership}}, styled the same way.
* The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.
* The inputs and range slider behave exactly like the Years of ownership filter.

!image-20261008-075636.pn
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-10-08)*
  - after:  * A {{Year built}} filter appears in Leadfeed filters directly below {{Years of ownership}}, styled the same way.
* The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.
* The inputs and range slider behave exactly like the Years of ownership filter.
- **description** edited by Natalia Dirieieva *(2026-10-08)*
  - after:  Lead Feed filters have no Year built filter. Add a {{Year built}} filter below {{Years of ownership}}, using the same component (Min/Max inputs plus a range slider) and the same year values as AutoMatch.
- 👤 assignee changed 1× — latest — → **Ilya Bielov** by Sergey Maystrenko *(2026-10-08)*

_Status: 3 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 0 PR(s), 0 branch(es)
- [x] Custom fields scanned — 5 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 12 events, 3 content edit(s), 1 assignee move(s), 0 reopen(s), 3 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 1/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
