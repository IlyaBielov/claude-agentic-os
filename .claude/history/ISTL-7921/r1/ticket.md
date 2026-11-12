---
ticket: ISTL-7921
type: Task
generated: 2026-11-05T08:34:16+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7921 — [My Tickets] Add 'Action Required – Continue Follow-Up' refund ticket status for users

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7921

**Type:** Task  |  **Status:** Ready for FE  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-28  |  **Updated:** 2026-11-04  |  **Labels:** —

## Description

Context: The ticket status Action Required – Continue Follow-Up is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to Solved - No answer, and customers read this as their ticket being closed without a review.

Scope: It is requested to add the Action Required – Continue Follow-Up status to My Tickets.

Zendesk status (agent name)
Description
Label shown to the customer

Awaiting 10-Day Follow-Up
No Answer request is waiting for the customer to complete the required 10-day outreach period. Review begins after the requirement is completed and the customer replies
Action Required – Continue Follow-Up

Screenshot from Zendesk

Acceptance criteria:

- When a ticket is set to Awaiting 10-Day Follow-Up in Zendesk, the status syncs to ISTL.

- My Tickets shows the status as Action Required – Continue Follow-Up for both users and admins; the agent name Awaiting 10-Day Follow-Up is not shown.

- The status is shown in the "Status" column, same as other statuses.

- The ticket is not shown or counted as Solved - No answer while it has this status.

Related: 

ISTL-7798
Done

, 

ISTL-7687
Done

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
To Do

### Requirements
Business
Stakeholder
Solution

### Business owner
Serhii Poliukhovich

### Assigned BE
Vladimir Timonin

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **пов'язаний** `ISTL-7798` — [HOT FIX] [Support Request] My Tickets: final Zendesk reply is missing when an internal note follows it (Refunded / Rejected tickets) *(Done)*
- ✓ **пов'язаний** `ISTL-7687` — Setup new table to My tickets for Users&Admin *(Done)*

### `ISTL-7798` — [HOT FIX] [Support Request] My Tickets: final Zendesk reply is missing when an internal note follows it (Refunded / Rejected tickets)

**пов'язаний**  |  Task  |  Done  |  пріоритет Hotfix  |  Oleksii Vasylenko  |  резолюція: Done

#### Summary

The Zendesk webhook handler syncs only the single most recent comment of a ticket, and saves it only if it is public. The AI/API engine posts an internal note right after the final public reply (e.g. Auto-refund issued via API (not by an agent).). When the webhook arrives, the latest comment is that internal note. The handler skips it and never looks further back, so the customer-facing reply is never saved to issue_messages.

Ticket status syncs correctly. Only the message is lost.

Scope of work: two parts, both required.

1. Fix the webhook so that every new public comment is synced, not only the latest one. See "What needs to be done" §1–2. …

**🟠🛠️ Notes for DEV:**
Remove duplicate issue_messages:

Start script preview: node modules/zendesk/scripts/dedupeZendeskIssueMessages.js --dry-run

Start script: node modules/zendesk/scripts/dedupeZendeskIssueMessages.js --apply

Create the unique index on issue_messages:

Start script preview: node modules/zendesk/scripts/createIssueMessagesZendeskIndex.js

Start script: node modules/zendesk/scripts/createIssueMessagesZendeskIndex.js --apply

Store the public Zendesk replies that My Tickets lost:

Start script preview: node modules/zendesk/scripts/backfillZendeskComments.js --dry-run …

### `ISTL-7687` — Setup new table to My tickets for Users&Admin

**пов'язаний**  |  Task  |  Done  |  пріоритет Medium  |  Oleksii Vasylenko  |  резолюція: Done

Implement the new My Tickets table design for both Users and Admins.

The updated table should replace the current view and display ticket information according to the approved design.

**Acceptance criteria:**
Scope:

- Implement the new table layout.

- Apply it for both User and Admin roles.

- Ensure correct ticket data is displayed.

- Keep existing table functionality working with the new UI.

- Make sure the table is responsive and consistent with the approved design.

## Development (PRs / branches — Jira dev panel)

- **#977** `MERGED` — ISTL-7921 - Add Action Required – Continue Follow-Up refund ticket status for users
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/977  ·  `feature/ISTL-7921/add-action-required-continue-follow-up-refund-ticket-status` → `dev`  ·  updated 2026-11-04
- branch `feature/ISTL-7921/add-action-required-continue-follow-up-refund-ticket-status` — iSpeedToLead/ispeedtolead-be

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34332` image-20261028-202411.png — image/png — 40087 B — Description #1
- `34336` image-20261029-094027.png — image/png — 23751 B — Description #2

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Natalia Dirieieva *(2026-10-29)*
  - before: *Context:* The ticket status {{Action Required – Continue Follow-Up}} is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to {{Solved - No answer}}, and customers read this as their ticket being closed 
  - after:  *Context:* The ticket status {{Action Required – Continue Follow-Up}} is missing on ISTL, so users do not see it in *My Tickets*. Because of this, No Answer requests filed before the 10-day outreach period is over are set to {{Solved - No answer}}, and customers read this as their ticket being close
- **description** edited by Natalia Dirieieva *(2026-10-29)*
  - before: *Context:* The ticket status {{Action Required – Continue Follow-Up}} is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to {{Solved - No answer}}, and customers read this as their ticket being closed 
  - after:  *Context:* The ticket status {{Action Required – Continue Follow-Up}} is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to {{Solved - No answer}}, and customers read this as their ticket being closed 
- **description** edited by Natalia Dirieieva *(2026-10-29)*
  - before: *Context:* The ticket status {{Action Required – Continue Follow-Up}} is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to {{Solved}}, and customers read this as their ticket being closed without a re
  - after:  *Context:* The ticket status {{Action Required – Continue Follow-Up}} is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to {{Solved - No answer}}, and customers read this as their ticket being closed 
- **description** edited by Natalia Dirieieva *(2026-10-29)*
  - before: *Context:* The ticket status "Action Required – Continue Follow-Up" is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to Solved, and customers read this as their ticket being closed without a review.

  - after:  *Context:* The ticket status {{Action Required – Continue Follow-Up}} is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to {{Solved}}, and customers read this as their ticket being closed without a re
- **description** edited by Natalia Dirieieva *(2026-10-28)*
  - before: *Context:* The ticket status "Action Required – Continue Follow-Up" is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to Solved, and customers read this as their ticket being closed without a review.

  - after:  *Context:* The ticket status "Action Required – Continue Follow-Up" is missing on ISTL, so users do not see it in My Tickets. Because of this, No Answer requests filed before the 10-day outreach period is over are set to Solved, and customers read this as their ticket being closed without a review.

- 👤 assignee changed 3× — latest — → **Ilya Bielov** by Vladimir Timonin *(2026-11-04)*

_Status: 7 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Vladimir Timonin** *(2026-11-03)*: BE — done (branch feature/ISTL-7921/add-action-required-continue-follow-up-refund-ticket-status, commits 448cf5579, dc35ff367)

- Sync from Zendesk (AC 1). When Zendesk sends Awaiting 10-Day Follow-Up, the issue is saved with the status action required – continue follow-up. That is the name the customer sees, so the agent name Awaiting 10-Day Follow-Up is never stored in ISTL and never reaches My Tickets (AC 2).

- The new status is added to the issue statuses, the same list as the other statuses. The frontend receives it through the settings enums (issues.status), and it can be used in the status filter of the list (AC 3).

- Not solved (AC 4). The status does not count as solved:

- the ticket gets no solved date and stays among the open tickets;

- a ticket that was solved before and is then moved to this status loses its solved date and is no longer counted under the "solved" filter;

- when support later solves the ticket, it is counted as solved again.

- Tickets already resolved as Refunded / Rejected keep their status, as before.

- Changing the status by hand in ISTL follows the same rule as the Zendesk sync: moving a ticket to this status removes its solved date, and solving it again sets a new one.

- Tests: modules/zendesk/tests/zendeskFollowUpStatus.test.js, modules/issues/tests/issueFollowUpStatusUpdate.test.js, modules/issues/tests/issueSolvedDate.helper.test.js.

Zendesk setup: the webhook must send the custom status name Awaiting 10-Day Follow-Up, the same way it already sends Closed – No Response.

FE — to do

1. In src/app/core/services/issues.service.ts, add the new status to issueStatuses:

- name: 'action required – continue follow-up' — exactly this value, lowercase, with an en dash – (U+2013), the same dash as in closed – no response;

- title: 'Action Required – Continue Follow-Up';

- hex / color per design.

2. Without this entry My Tickets cannot show the label in the "Status" column (AC 2, AC 3).

3. Use the status for both users and admins, the same as other statuses. Do not show or map Awaiting 10-Day Follow-Up anywhere: the backend never sends it.

4. Make sure the ticket is shown with the open tickets, not with the solved ones. The backend leaves the solved date empty for this status, so the existing solved=true / solved=false filters already handle it.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 2/2 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 26 events, 5 content edit(s), 3 assignee move(s), 0 reopen(s), 7 status toggles
- [x] Attachments listed — 2 (downloaded after the parse)
- [x] Attachment context map — 2/2 referenced in ticket text
- [x] attachments/INDEX.md written — 2 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 2 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
