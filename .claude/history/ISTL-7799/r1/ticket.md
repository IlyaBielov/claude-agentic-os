---
ticket: ISTL-7799
type: Bug
generated: 2026-10-09T12:10:49+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7799 — Wrong error message shown on Target Area step when saving subscription

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7799

**Type:** Bug  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Danylo Lozenko
**Created:** 2026-10-09  |  **Updated:** 2026-10-09  |  **Labels:** —

## Description

_(empty)_

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Bug Description
On the Target Area step, clicking Continue shows “Select at least one county”, even though counties are selected (Adair and Barren in Kentucky). The actual failure is the POST /api/subscriptions request, which returns {{

{message: "Automatch owner was removed"}
}}. The frontend shows the county validation text instead of the real error.

The error shown to the user should match the actual cause of the failure, not “Select at least one county”. If the API response contains a message, show a clear text for this case or a generic fallback, but not the county validation error.


## Change history (relevant edits — raw facts, judge freshness in analysis)

_Status: 2 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 0 PR(s), 0 branch(es)
- [x] Custom fields scanned — 2 kept, 2 noise hidden, 2 empty template(s) hidden
- [x] Changelog scanned — 3 events, 0 content edit(s), 0 assignee move(s), 0 reopen(s), 2 status toggles
- [x] Attachments listed — 0 (download via jira-attachments.sh)
- [x] Attachment context map — 0/0 referenced in ticket text
- [x] attachments/manifest.tsv written — 0 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
