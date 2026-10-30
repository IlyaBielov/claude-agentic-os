---
ticket: ISTL-7858
type: Task
generated: 2026-10-28T13:51:58+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7858 — [AutoMatch] Show admin custom Lead price in setup and lock Lead price field

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7858

**Type:** Task  |  **Status:** Ready for FE  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-22  |  **Updated:** 2026-10-28  |  **Labels:** Reopen

## Description

#### Description

When an admin sets a custom lead price for a user, AutoMatch setup still shows the client the standard minimum (e.g. Lead price (min. $150)) and lets them edit the price. Users get confused during setup. If a custom price is set, show it and don't let the client change it.

Custom prices are used for negotiated AutoMatch rates and for agents with pristine-condition homes, set as low as $75.

#### Rules

- Applies only to users with a custom lead price set by an admin.

- In Set your lead price and monthly budget:

- the lead price input shows the custom price and is disabled;

- the label shows Lead price without the (min. $…) part;

- the helper text Higher price = higher priority on incoming leads… is replaced with: "Your lead price is a custom rate set by our team, so it can't be changed here. Contact us if you have questions."

- Priority is calculated from the price as usual, so a low custom price can show low priority.

- In Setup Summary, Lead price shows the same price as the field, and Leads/month is calculated from it.

- Monthly budget and Weekend lead delivery stay editable.

- If the admin changes or removes the custom price, setup shows the new state the next time it is opened. Removed → back to the editable field with the standard minimum.

#### Acceptance criteria

- A user with a $100 custom price: the lead price input shows 100, can't be edited, the label has no (min. $…), and the custom-price helper text is shown.

- Priority next to the locked field matches what the same price would show for a regular user.

- Users can change Monthly budget, click Continue, finish setup, and leads are bought at the price shown.

- Admin removes the custom price: when setup is opened again, the user sees the editable field with the standard minimum.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
To Do

### Requirements
Business
Stakeholder
Solution

### Business owner
Sofiia Trokhymchuk

### Assigned FE
Ilya Bielov


## Development (PRs / branches — Jira dev panel)

- **#951** `MERGED` — [ISTL-7858] feat(auto-match): lock the lead price on an admin custom price
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/951  ·  `feature/ISTL-7858-show-admin-custom-lead-price` → `dev`  ·  updated 2026-10-23
- branch `feature/ISTL-7858-show-admin-custom-lead-price` — iSpeedToLead/ispeedtolead-fe

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7858`; context+captions: `attachments/INDEX.md`)

- `34242` image-20261022-070040.png — image/png — 136420 B — Description #1
- `34260` image-20261023-081651.png — image/png — 39721 B — comment by Natalia Dirieieva (2026-10-23) #1
- `34326` ISTL-7858_AC-2_TC-2.3_FAIL.png — image/png — 509518 B — comment by Karmanov.artem0102 (2026-10-28) #1
- `34262` ISTL-7858-FE-IMPACT.md — application/octet-stream — 9696 B — not embedded (attached directly)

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


- 👤 assignee changed 5× — latest — → **Ilya Bielov** by Karmanov.artem0102 *(2026-10-28)*

_Status: 9 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Natalia Dirieieva** *(2026-10-23)*: - Remove tooltip entirely
- **Karmanov.artem0102** *(2026-10-28)*: QA, dev: один FAIL — подсказка у Priority убрана не полностью

AC 1–4 на dev проходят. Не выполнено одно: просьба из комментария выше «Remove tooltip entirely».

Что просили. Убрать подсказку у Priority целиком. На скриншоте в комментарии выше она перечёркнута полностью.

Что сейчас на dev. Иконка «?» рядом с Priority осталась, при наведении подсказка появляется как раньше. Из неё убрано только последнее предложение «Raise your lead price to increase priority and get more leads.» Так у всех пользователей: и с кастомной ценой, и без неё.

Что нужно решить.

1. Убрать подсказку вместе с иконкой «?», как написано в комментарии.

2. Или оставить как сейчас. В FE-документе сказано, что этот вариант согласован с BA, но в задаче этого нет. Если договорились именно так, напишите это здесь — тогда это не баг.

Скриншот: dev, программа с кастомной ценой $250 — подсказка у «?» на месте, без последнего предложения.
- **Natalia Dirieieva** *(2026-10-28)*: Karmanov.artem0102 (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=6202276fe5caff0070e21439) Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) треба прибрати тултіп, як ми домовлялися. Див. коментар нижче

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 3/3
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 26 events, 3 content edit(s), 5 assignee move(s), 0 reopen(s), 9 status toggles
- [x] Attachments listed — 4 (download via jira-attachments.sh)
- [x] Attachment context map — 3/4 referenced in ticket text
- [x] attachments/INDEX.md written — 4 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 4 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
