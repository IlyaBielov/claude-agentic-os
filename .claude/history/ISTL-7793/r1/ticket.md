---
ticket: ISTL-7793
type: Task
generated: 2026-10-08T10:47:53+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7793 — AutoMatch: active programs can lose their target area and look "Cancelled"

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7793

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-10-08  |  **Updated:** 2026-10-08  |  **Labels:** —

## Description

Context

An AutoMatch program needs a target area (states, ZIP codes or top cities) to receive leads, because matching starts with geography. A program without one can never match a lead.

On production today (2026-10-08) there are 26 programs with active: true, a budget and a valid card, but no target area. Nobody tells their owners that anything is wrong. In the AutoMatch list, the card for such a program shows "Cancelled", though the user never cancelled it.

New programs are already protected: the setup wizard creates them as a draft (active: false), the Target Area step won't let the user continue without a geo, and the program is switched on only at the end. The problem appears when an already active program is edited. The logs show that in 22 of the 26 cases the owner cleared the geo in the wizard themselves.

Scope

FE only, three changes.

1. Don't autosave an empty target area for an active program. The Target Area step saves every change right away (onGeoChanged() → updateSubscription). When the user deselects the last state to pick another one, states: [] and counties: [] are saved on a live program at once. If they then leave the wizard, the program stays without a geo. For an active program, if the new selection is empty: don't send the update, and show the step error "Select at least one state or ZIP code — this program is active and can't receive leads without a target area." Once something is selected, autosave works as usual. Drafts (active: false) behave as today.

2. Fix onFilterClick(). When the user clicks a saved filter that has states but no counties, the code wipes the whole selection (states: [], counties: []) instead of applying the filter's states. Apply the states from the filter. The "only clear when the filter really has no geo" case should follow rule 1 for active programs.

3. Program card status. In deriveAutomatchStatus(), an active program without a usable geo currently falls through to cancelled. Return action-required for it and show on the card:

4. title: "No target area selected";

5. body: "This program can't receive leads until you select states or ZIP codes.";

6. button: "Add target area", which opens the program editor (ideally on the Target Area step), instead of "Fix Payment".

7. This covers the 26 programs already in this state without touching their data.

Out of scope

- Any BE validation or automatic active: false. Turning a program off on the BE goes through the pause/cancel path (cancellation record, "Turned Off" email, webhook, closed conflicts), which is the wrong signal here.

- The admin errors summary (errorStateOr() on the BE). It will still not list these programs; that can be a separate follow-up.

- The 26 existing programs' data.

Technical notes

- Files:

- src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts: onGeoChanged(), onFilterClick();

- src/app/shared/utils/automatch-status.ts: deriveAutomatchStatus();

- src/app/pages/auto-match-list/components/automatch-program-card/: issueTitle, issueBody, the "Fix Payment" button.

- "Has a usable geo" should follow the BE matching rule (AutobuyUtils.hasUsableGeoValues / activeGeoRule in ispeedtolead-be/modules/autobuy/autobuy.utils.js): non-empty states, ZIP codes or top_cities > 0, ignoring blank or whitespace entries. Counties alone are not enough, because without a state the matching engine does not use them. Today the card shows "3 Counties" for such a program, though it gets no leads.

- The same hasGeo check exists in isSubscriptionActive in auto-match-subscription.store.ts. It is worth using one shared helper.

Possible conflicts

- ISTL-7791 (Ready for BE) (assumed, no branch yet): its AC 2 needs programs with is_balance_exhausted: true to show "Budget Reached", which most likely changes deriveAutomatchStatus() in src/app/shared/utils/automatch-status.ts and possibly the program card. This task adds an active && !hasGeo branch to the same function, and the order of the checks matters. If both are done in parallel branches, merging one over the other on dev will drop the other's change. Best done by the same person, or one after the other.

Acceptance criteria

1. Editing an active program: deselecting the last state does not send an update. The step shows the error above, and the program keeps its previous geo on the BE.

2. Editing a draft program: deselecting the last state still saves as today.

3. Clicking a saved filter with states but no counties sets the program's states to the filter's states, without clearing them.

4. An active program with no states, no ZIP codes and no top_cities shows "Action Required" with the "No target area selected" message and an "Add target area" button that opens the editor.

5. An active program with only counties, or only blank or whitespace entries, is treated the same as in AC 4.

6. Programs with a usable geo show the same status as before.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **пов'язаний** `ISTL-7791` — AutoMatch: dismissing the Insufficient funds popup hides exhausted budgets from the user *(Ready for BE)*

## Change history (relevant edits — raw facts, judge freshness in analysis)

- 👤 assignee changed 3× — latest Andrii Malamuzh → **Ilya Bielov** by Dmytro Ovcharenko *(2026-10-08)*

_Status: 3 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 0 PR(s), 0 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 3 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 10 events, 0 content edit(s), 3 assignee move(s), 0 reopen(s), 3 status toggles
- [x] Attachments listed — 0 (download via jira-attachments.sh)
- [x] Attachment context map — 0/0 referenced in ticket text
- [x] attachments/manifest.tsv written — 0 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
