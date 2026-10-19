---
ticket: ISTL-7787
type: Task
generated: 2026-10-16T11:14:03+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7787 — Add Year built filter to Leadfeed filters

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7787

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-08  |  **Updated:** 2026-10-16  |  **Labels:** script

## Description

Lead Feed filters have no Year built filter. Add a Year built filter below Years of ownership, using the same component (Min/Max inputs plus a range slider) and the same year values as AutoMatch.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### 🟠🛠️ Notes for DEV
Script to preview: {{node modules/leads/scripts/migrateLegacyYearBucket.js --dry-run }}

Script to apply: node modules/leads/scripts/migrateLegacyYearBucket.js --apply

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
TJ@ispeedtolead.com

### Assigned BE
Vladimir Timonin

### Assigned FE
Ilya Bielov

### Acceptance criteria
- A Year built filter appears in Leadfeed filters directly below Years of ownership, styled the same way.

- The slider stops are <1900, 1900, 1950, 1970, 1980, 1990, 2000, 2010, 2010+.

- The inputs and range slider behave exactly like the Years of ownership filter.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **блокує** `ISTL-7681` — OpenSearch-backed live filter counts for the Lead Feed *(Ready for test on dev)*

### `ISTL-7681` — OpenSearch-backed live filter counts for the Lead Feed

**блокує**  |  Task  |  Ready for test on dev  |  пріоритет Medium  |  Unassigned

Context

The research in ISTL-7630 confirmed that the redesigned More Filters modal can be built on OpenSearch in istl-monorepo. The interactive prototype is attached to ISTL-7630 (more-filters-clean.html, all numbers in it are synthetic).

Today the user picks filters blind and only sees the result after applying them. In the new modal every option shows a live count of leads, and that count reacts to all other active filters. The user sees what each option adds or removes before applying anything, and gets a way back when the result is small or empty.

This ticket covers the backend endpoint and the frontend modal. It follows the prototype, with the changes listed under Scope.

Scope …

**Acceptance criteria:**
1. POST /search/leads/filter-counts returns the total, per-group and per-option counts and the state → county tree in one response.

2. For any selection, total equals the number of leads the Lead Feed returns for the same filter object.

3. When search-bar text is sent, q_count equals the feed result for that text alone, and it does not change when modal filters are toggled.

4. For a non-premium user, premium groups are absent from the response and their selection does not affect any count.

5. For seller motivation, selecting two values and then adding a third changes the total by exactly the delta shown on the third value. …

## Development (PRs / branches — Jira dev panel)

- **#920** `MERGED` — ISTL-7787 - Add Year built filter to Leadfeed filters
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/920  ·  `feature/ISTL-7787/add-year-built-filter` → `dev`  ·  updated 2026-10-16
- **#918** `MERGED` — [ISTL-7787] fix(search-filters): type years key by key and keep edge buckets in the Year built filter
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/918  ·  `feature/ISTL-7787-add-year-built-filter-leadfeed` → `dev`  ·  updated 2026-10-14
- **#909** `MERGED` — [ISTL-7787] feat(search-filters): add Year built range filter to LeadFeed
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/909  ·  `feature/ISTL-7787-add-year-built-filter-leadfeed` → `dev`  ·  updated 2026-10-09
- **#101** `MERGED` — ISTL-7787 - Add Year built filter to Leadfeed filters
  - https://github.com/iSpeedToLead/istl-monorepo/pull/101  ·  `feature/ISTL-7787/add-year-built-filter` → `dev`  ·  updated 2026-10-15
- **#100** `DECLINED` — ISTL-7787 - Add Year built filter to Leadfeed filters
  - https://github.com/iSpeedToLead/istl-monorepo/pull/100  ·  `feature/ISTL-7787/add-year-built-filter` → `dev`  ·  updated 2026-10-15
- branch `feature/ISTL-7787-add-year-built-filter-leadfeed` — iSpeedToLead/ispeedtolead-fe
- branch `feature/ISTL-7787/add-year-built-filter` — iSpeedToLead/ispeedtolead-be

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7787`; context+captions: `attachments/INDEX.md`)

- `34081` image-20261008-075636.png — image/png — 39539 B — Acceptance criteria #1
- `34124` ISTL-7787-FE-IMPACT.md — application/octet-stream — 14949 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **🟠🛠️ Notes for DEV** edited by Vladimir Timonin *(2026-10-15)*
  - after:  Script to preview: {{node modules/leads/scripts/migrateLegacyYearBucket.js --dry-run }}
Script to apply: {{node modules/leads/scripts/migrateLegacyYearBucket.js --apply}}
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
- 👤 assignee changed 3× — latest Vladimir Timonin → **Ilya Bielov** by Vladimir Timonin *(2026-10-16)*

_Status: 8 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 5 PR(s), 2 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 7 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 29 events, 4 content edit(s), 3 assignee move(s), 0 reopen(s), 8 status toggles
- [x] Attachments listed — 2 (download via jira-attachments.sh)
- [x] Attachment context map — 1/2 referenced in ticket text
- [x] attachments/INDEX.md written — 2 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 2 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
