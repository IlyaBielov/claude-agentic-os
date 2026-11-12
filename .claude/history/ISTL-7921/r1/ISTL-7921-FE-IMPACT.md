# ISTL-7921 — [My Tickets] Add 'Action Required – Continue Follow-Up' refund ticket status for users

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-05** · PR [#985](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/985) → `dev` · branch `feature/ISTL-7921-add-action-required-continue-follow` · commit `4fc32f027`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Tickets that support moves to the Zendesk custom status Awaiting 10-Day Follow-Up now show up in My Tickets with the customer-facing status **Action Required – Continue Follow-Up** instead of an unstyled raw value. The status gets a pale yellow badge with dark yellow text in the Status column (users and admins, same table), a badge on the ticket page, and an option in the status filter. The Zendesk sync, the mapping from the agent name and keeping the ticket out of the solved ones are backend work (ispeedtolead-be PR #977, on dev since 2026-11-04).

## Why it was built this way
- **One entry in the FE status list** (`IssuesService.issueStatuses`): the badge colour pipe and the status filter both read that list, so a single entry covers the table, the ticket page and the filter. The FE does not read `issues.status` from the settings enums for labels or colours, so without this entry the new status would render as a white, unlabelled-looking badge.
- **The name matches the backend byte for byte**: lowercase with an en dash (U+2013), the same as `closed – no response`. Lookups are exact string matches, and the filter sends this value to the API, which matches it with `$in`. A hyphen would silently lose the colour and return nothing in the filter.
- **Badge colours #FFF0C2 background / #7A5300 text**: taken from the ticket screenshot (the only design reference; no Figma frame). A first version reused the Pending palette (bright yellow, black text) and was changed to match the screenshot.
- **Two-line badge in the My Tickets table**: the screenshot shows the label broken after the dash. The break is stored with the status (`badgeText` in the status list, rendered by `issueStatusBadge` with `white-space: pre`) rather than produced by a narrow column, so it is the same on every screen width and other statuses stay on one line. The ticket page badge stays on one line.
- **The agent name Awaiting 10-Day Follow-Up is never mapped on the FE**: the backend translates it before saving, so the FE never receives it.
- **No FE change for not solved**: the Solved check mark and the solved / open filters depend only on `date_solved`, which the backend clears for this status.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- My Tickets: a ticket in this status shows the badge ACTION REQUIRED – CONTINUE FOLLOW-UP (uppercase via CSS, like every status) on a pale yellow background with dark yellow text, on two lines (ACTION REQUIRED – / CONTINUE FOLLOW-UP), and stays among the open tickets.
- The status filter lists Action Required – Continue Follow-Up; picking it shows only those tickets.
- The ticket page shows the same badge.
- Other statuses: as before.

## Visual changes
New pale yellow status badge (dark yellow text) in the My Tickets Status column, on the ticket page and in the filter options. No Figma frame; the ticket's screenshot is the reference. In the My Tickets table the label renders on two lines, broken after the dash, as in the screenshot; on the ticket page it stays on one line.

## Risk & regressions
Small: one added entry in the status list, an optional `badgeText` field on the status model and a pipe for the table cell. The table badge switched from `white-space: nowrap` to `pre`, which keeps every other status on one line. No feature flag. Existing statuses keep their entries and colours. Back-compat: tickets that never get this status are unaffected.

## How to verify
1. On dev, a ticket needs the status first: in Zendesk set a refund ticket to Awaiting 10-Day Follow-Up and wait for the webhook (the DB document then has `status: action required – continue follow-up` and an empty `date_solved`).
2. Log in as the ticket owner, open My Tickets: pale yellow badge with dark yellow text in the Status column, on two lines: ACTION REQUIRED – / CONTINUE FOLLOW-UP; Awaiting 10-Day Follow-Up appears nowhere.
3. Log in as an admin: the same badge on the same ticket.
4. Filter Solved: the ticket is not listed; filter open: it is.
5. Status filter: pick Action Required – Continue Follow-Up, only those tickets remain.

Checked on dev with two test tickets carrying exactly the backend's values: steps 2–5 as described. The Zendesk transition itself (step 1) was not exercised. Unit suite green; a new spec covers the badge colour for the exact name and the fallback for a hyphenated one.

## Context for whoever picks this up next
- Ticket status labels and colours live in the FE hardcoded list `IssuesService.issueStatuses`, not in the backend enums. Every new backend status needs a matching entry, with `name` identical to the stored value (lowercase, en dashes). An optional `badgeText` with a newline sets a forced line break in the My Tickets badge.
- The My Tickets Status column prints `badgeText` or the raw `issue.status`, uppercased by CSS, not `title`; `title` is used by the filter options and chips.
- Solved vs open is `date_solved`, never the status string.

## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
- `src/app/pages/issues/issues.component.ts:88` — `IssuesComponent` (`app-issues`) · shown on `/issues`, `/webview/issues`
- `src/app/core/services/issues.service.ts:21` — `IssuesService`
- `src/app/shared/pipes/issue-status-badge.pipe.ts:8` — `IssueStatusBadgePipe`
- `src/app/core/interfaces/issue.model.ts:8` — `IIssueCompanyAttribution`

## Files changed
- **Added (3):** `issue-status-badge.pipe.spec.ts`, `issue-status-badge.pipe.ts`, `issue-status-style.pipe.spec.ts`
- **Modified (5):** `issue.model.ts`, `issues.service.ts`, `issues.component.html`, `issues.component.scss`, `issues.component.ts`

<details><summary>diffstat</summary>

```
 src/app/core/interfaces/issue.model.ts              |  1 +
 src/app/core/services/issues.service.ts             |  7 +++++++
 src/app/pages/issues/issues.component.html          |  2 +-
 src/app/pages/issues/issues.component.scss          |  2 +-
 src/app/pages/issues/issues.component.ts            |  2 ++
 .../shared/pipes/issue-status-badge.pipe.spec.ts    | 21 +++++++++++++++++++++
 src/app/shared/pipes/issue-status-badge.pipe.ts     | 16 ++++++++++++++++
 .../shared/pipes/issue-status-style.pipe.spec.ts    | 16 ++++++++++++++++
 8 files changed, 65 insertions(+), 2 deletions(-)
```
</details>
