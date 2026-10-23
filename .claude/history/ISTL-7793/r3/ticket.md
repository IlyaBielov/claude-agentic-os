---
ticket: ISTL-7793
type: Task
generated: 2026-10-21T11:53:51+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7793 — AutoMatch: active programs can lose their target area and look "Cancelled"

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7793

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-10-08  |  **Updated:** 2026-10-21  |  **Labels:** Reopen, requirements_changed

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

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Business owner
Yevhenii Lohinov

### Assigned FE
Ilya Bielov

### Acceptance criteria
1. Editing an active program: deselecting the last state does not send an update. The step shows the error above, and the program keeps its previous geo on the BE.

2. Editing a draft program: deselecting the last state still saves as today.

3. Clicking a saved filter with states but no counties sets the program's states to the filter's states, without clearing them.

4. An active program with no states, no ZIP codes and no top_cities shows "Action Required" with the "No target area selected" message and an "Add target area" button that opens the editor.

5. An active program with only counties, or only blank or whitespace entries, is treated the same as in AC 4.

6. Programs with a usable geo show the same status as before.


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- ✓ **пов'язаний** `ISTL-7791` — AutoMatch: dismissing the Insufficient funds popup hides exhausted budgets from the user *(Done)*

### `ISTL-7791` — AutoMatch: dismissing the Insufficient funds popup hides exhausted budgets from the user

**пов'язаний**  |  Bug  |  Done  |  пріоритет Medium  |  Unassigned  |  резолюція: Done

**🟠🛠️ Notes for DEV:**
Start script after the BE + FE deploy: node modules/autobuy/autobuy.scripts.js syncLowBalanceFlags

## Development (PRs / branches — Jira dev panel)

- **#917** `MERGED` — [ISTL-7793] fix(automatch): keep the stored target area when the backend refuses a save
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/917  ·  `feature/ISTL-7793-automatch-active-programs-can-lose` → `dev`  ·  updated 2026-10-14
- **#906** `MERGED` — [ISTL-7793] fix(automatch): guard active programs against an empty target area
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/906  ·  `feature/ISTL-7793-automatch-active-programs-can-lose` → `dev`  ·  updated 2026-10-09
- **#913** `MERGED` — ISTL-7793 - Active programs can lose their target area and look Cancelled
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/913  ·  `fix/ISTL-7793/automatch-active-programs-lose-target-area` → `dev`  ·  updated 2026-10-13
- **#912** `DECLINED` — ISTL-7793 - Active programs can lose their target area and look Cancelled
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/912  ·  `fix/ISTL-7793/automatch-active-programs-lose-target-area` → `dev`  ·  updated 2026-10-12
- branch `feature/ISTL-7793-automatch-active-programs-can-lose` — iSpeedToLead/ispeedtolead-fe
- branch `fix/ISTL-7793/automatch-active-programs-lose-target-area` — iSpeedToLead/ispeedtolead-be

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7793`; context+captions: `attachments/INDEX.md`)

- `34123` ISTL-7793-FE-IMPACT.md — application/octet-stream — 19645 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **Acceptance criteria** edited by Anna Kurkotova *(2026-10-16)*
  - after:  # Editing an active program: deselecting the last state does not send an update. The step shows the error above, and the program keeps its previous geo on the BE.
# Editing a draft program: deselecting the last state still saves as today.
# Clicking a saved filter with states but no counties sets th
- **description** edited by Anna Kurkotova *(2026-10-16)*
  - before: h2. Context

An AutoMatch program needs a target area (states, ZIP codes or top cities) to receive leads, because matching starts with geography. A program without one can never match a lead.

On production today (2026-10-08) there are *26 programs* with {{active: true}}, a budget and a valid card, 
  - after:  h2. Context

An AutoMatch program needs a target area (states, ZIP codes or top cities) to receive leads, because matching starts with geography. A program without one can never match a lead.

On production today (2026-10-08) there are *26 programs* with {{active: true}}, a budget and a valid card, 
- **description** edited by Sergey Maystrenko *(2026-10-09)*
  - before: h2. Context

An AutoMatch program needs a target area (states, ZIP codes or top cities) to receive leads, because matching starts with geography. A program without one can never match a lead.

On production today (2026-10-08) there are *26 programs* with {{active: true}}, a budget and a valid card, 
  - after:  h2. Context

An AutoMatch program needs a target area (states, ZIP codes or top cities) to receive leads, because matching starts with geography. A program without one can never match a lead.

On production today (2026-10-08) there are *26 programs* with {{active: true}}, a budget and a valid card, 
- **description** edited by Sergey Maystrenko *(2026-10-09)*
  - before: h2. Context

An AutoMatch program needs a target area (states, ZIP codes or top cities) to receive leads, because matching starts with geography. A program without one can never match a lead.

On production today (2026-10-08) there are *26 programs* with {{active: true}}, a budget and a valid card, 
  - after:  h2. Context

An AutoMatch program needs a target area (states, ZIP codes or top cities) to receive leads, because matching starts with geography. A program without one can never match a lead.

On production today (2026-10-08) there are *26 programs* with {{active: true}}, a budget and a valid card, 
- 👤 assignee changed 9× — latest — → **Ilya Bielov** by Ilya Bielov *(2026-10-21)*

_Status: 15 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Vladimir Timonin** *(2026-10-12)*: BE handoff for FE — 

ISTL-7793
FE In progress

, BE-1 is done on branch fix/ISTL-7793/automatch-active-programs-lose-target-area (not merged yet)

Updated 2026-10-12 — a pause with a resume date is protected too (c0aeceaa, same branch):

- A program paused with autorestart set now counts as live: the resume cron switches it back on exactly as it is and sends "AutoMatch resumed". Before, an owner could pause a program, clear its geo in the editor (the FE treats a paused program as a draft) and get a resumed program with no target area.

- So the BE now also refuses: clearing the geo of a paused program with a resume date, pausing and clearing the geo in one request, and setting a resume date on a program without a target area.

- A program already paused without a target area stays editable and cancellable, but "Resume Now" (active: true) is refused until a target area is added.

- The 400 message now has three wordings, same type: 'target_area_required' — see below.

- FE, recommended: in updateTargetArea (auto-match-subscription.store.ts) guard sub.active || sub.autorestart instead of sub.active, so a paused program gets the same local refusal and snap-back as an active one. Without it the BE error still shows as the step error, but the picker may keep the deselected state — the same issue as the ZIP field below.

Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) BE-1 from ISTL-7793-FE-IMPACT.md is implemented. Nothing on FE is required for it to work; there are small fixes worth doing below. When you update the impact file, BE-1 can be ticked.

What the BE does now

- PATCH /api/subscriptions/:id answers {{400 
{ message, type: 'target_area_required' }
}} when the update would leave a program that is active, or paused with a resume date, with no usable target area — or would switch on or schedule to resume a program without one. The rule is the matcher's (AutobuyUtils.activeGeoRule), the same one your hasUsableGeo mirrors: non-blank, trimmed states or ZIP codes, or top_cities > 0; counties alone do not count. Admins are refused too.

- message starts with "Select at least one state or ZIP code — " and ends with one of:

- "this program is active and can't receive leads without a target area." — editing an active program; identical to the step error text;

- "this program is scheduled to resume and can't receive leads without a target area." — a paused program with a resume date;

- "a program can't be switched on without a target area." — activation or "Resume Now" without geo.

- Only the transition is refused. A program that is already active without a target area (the 26 on production) stays editable: rename, budget, pause, error_dismissed / low_balance, and "Add target area" all return 200.

- Switching a program on (active: true) without a target area is refused. The wizard's activation request (geo + active: true + reset in one body) passes. A permanent cancel may still clear the geo.

- Only the end state is checked, so one request that swaps ZIP codes for states ({{
{ zips: [], states: [...] }
}}) or states for top cities passes. The same swap split into two requests (clear first, then set) gets a 400 on the first one.

- POST /api/subscriptions with active: true or an autorestart date and no geo gets the same 400. The wizard's draft create (active: false) and saving an empty selection on a draft work as before.

On FE

1. The message needs no change: updateSubscription in auto-match-subscription.store.ts already mirrors err.error.message into the step error, and subscription2-admin shows it via showError. So the summary-panel remove buttons and the ZIP field — the "Risk" in the impact file — are covered now.

2. Recommended — paused programs in the editor: see the update at the top (sub.active || sub.autorestart in updateTargetArea).

3. Worth fixing — ZIP field after a refusal: auto-match-subscription-zips.component.ts → onValueChange() sets the local zips signal before the request. On a 400 the store's subscription does not change, so the effect never resets it: the field shows an empty list while the program keeps its ZIP codes. Reset the local value on error.

4. Worth fixing — analytics: auto-match-subscription-summary-geo.component.ts → removeState() / removeCounty() call analytics.geoSaved(...) right after dispatching the update, so the event fires even when the BE refuses the save.

5. Optional: routing those two controls through updateTargetArea, as the impact file suggests, would show the error without a round-trip. Not needed for correctness any more.

Not covered on BE (recorded as tech debt, not in this ticket)

- POST /api/subscriptions/many (admin bulk edit) has no per-program check yet.

- Programs that were already paused without a target area before this ships (or that the bulk edit leaves so) are still switched on by the resume cron, with the "resumed" e-mail, push and SMS. The card shows "No target area selected" for them.

Release: BE and FE are independent — the FE already handles the 400 through the generic error path, so the BE can ship in any order. If the mobile app edits AutoMatch geo or pauses programs through the same endpoint, it will get the same 400.
- **Vladimir Timonin** *(2026-10-12)*: AC 3 should be crossed out

Sergey Maystrenko (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=5b48ac4c6185bd2c25581ea3) AC 3 ("Clicking a saved filter with states but no counties sets the program's states to the filter's states, without clearing them") can't be tested. There is nothing to click:

- It checks Scope item 2 ("Fix onFilterClick()"), which is already crossed out in the description. The AC was left in.

- The "Saved LeadFeed filters" block on the Target Area step was never visible to users: before this ticket its markup was commented out on FE, so onFilterClick() existed but nothing called it.

- The FE work for this ticket removed the block together with its click handler and the saved-filters request (f247812a2; also noted in ISTL-7793-FE-IMPACT.md). FE dev has no saved-filter control on that step.

Please cross out AC 3 the same way as Scope item 2, so QA doesn't report it as failed or blocked. If saved filters in the AutoMatch editor are actually wanted, that is a separate task: the block would have to be brought back first.
- **Danylo Lozenko** *(2026-10-21)*: на деві знайшов кілька речей поза основним скоупом:

1. Адмінка, тогл «Active zips» у Admin settings на активній програмі: вмикання шле states/counties/top_cities порожніми без ZIP, вимикання — zips: null → BE-1 відповідає 400 target_area_required в обидва боки, режим активної програми змінити неможливо. Після помилки в модалці нескінченний лоадер, тогл лишається в новому положенні. Дані не змінюються. Відтворено на P04 6ad887e4e3d80056165ee0ca і P03 6ad887e4e3d80056165ee0c9 (danylo@ispeedtolead.com (mailto:danylo@ispeedtolead.com)).

2. Картка програми, колонка GEO рахує порожні й пробільні значення: «1 State» при states: [""], «2 States» при ["", " "], «1 Zips» при zips: [" "], «1 County» лише з counties — поруч банер «No target area selected». Плюс «1 Zips» замість «1 Zip». Програми QA-7793 P10, P11, P12, P16, P22.

3. Редактор ZIP: пробільний ZIP (" ") показується порожнім червоним чипом, напр. QA-7793 P15 zips: ["90001", " "].

Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) Vladimir Timonin (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3A3f65ff4e-dbf3-4795-94d6-64bd9eb67911)

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 3/3
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 4 PR(s), 2 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 40 events, 4 content edit(s), 9 assignee move(s), 0 reopen(s), 15 status toggles
- [x] Attachments listed — 1 (download via jira-attachments.sh)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
