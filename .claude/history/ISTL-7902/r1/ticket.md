---
ticket: ISTL-7902
type: Task
generated: 2026-11-04T13:38:50+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7902 — Save the warm-transfer call recording on the lead

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7902

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Hot Feature
**Assignee:** Oleksii Tupota  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-10-25  |  **Updated:** 2026-11-04  |  **Labels:** reopen
**Parent:** `ISTL-7895` — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

## Description

#### Context

Agreed on the 24 Oct call: recordings are not part of the first release, but should follow right after it. Buyers and support need the recording on the lead for follow-up and disputes. Part of ISTL-7895.

#### Scope

- Get the call recording URL (Retell or Callr — depends on how numbers are set up in AI-2444/2445) after the call ends, including when it arrives late.

- Save it on the order/lead and show a player in MyCRM lead details and in admin.

#### Acceptance criteria

1. After a warm-transfer call the recording appears on the same lead in MyCRM, even if it arrives minutes after the outcome.

2. A late recording does not change the status or money and does not send another SMS.

3. Only the buyer of the lead and admins can open the recording.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned BE
Oleksii Tupota

### Assigned FE
Ilya Bielov

### Epic Link
ISTL-7895


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **батьківський** `ISTL-7895` — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer *(QA)*

### `ISTL-7895` — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

**батьківський**  |  Epic  |  QA  |  пріоритет Medium  |  Karmanov.artem0102

#### Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to the buyer.

A warm-transfer lead has one total price set in the AutoMatch settings (working value $300): the program's normal lead price plus the warm-transfer fee (total − lead price). If the transfer doesn't happen, the buyer keeps the lead at the lead price and the fee goes back to their Top-Up balance. …

## Development (PRs / branches — Jira dev panel)

- **#958** `MERGED` — [ISTL-7895] Warm transfer
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/958  ·  `feature/ISTL-7895/warm-transfer` → `dev`  ·  updated 2026-10-30

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34370` ISTL-7902-final-report.md — text/plain — 11181 B — comment by Anna Kurkotova (2026-11-02) #1
- `34387` image-20261104-074259.png — image/png — 124541 B — comment by Karmanov.artem0102 (2026-11-04) #1

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Agreed on the 24 Oct call: recordings are not part of the first release, but should follow right after it. Buyers and support need the recording on the lead for follow-up and disputes. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895].

h2. Scope

* Get the call re
  - after:  h2. Context

Agreed on the 24 Oct call: recordings are not part of the first release, but should follow right after it. Buyers and support need the recording on the lead for follow-up and disputes. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895].

h2. Scope

* Get the call re
- 👤 assignee changed 6× — latest Ilya Bielov → **Oleksii Tupota** by Ilya Bielov *(2026-11-04)*

_Status: 10 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `AI-2444`

## Comments (chronological, full — raw)

- **Anna Kurkotova** *(2026-11-02)*: ISTL-7902-final-report.md
- **Karmanov.artem0102** *(2026-11-04)*: Sergey Maystrenko (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=5b48ac4c6185bd2c25581ea3) Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) у мене тіки одне питання.. чого записи розмов варм трансферу не знаходяться в розділі варм трансферу?
- **Karmanov.artem0102** *(2026-11-04)*: 6aea0276e13aaa5cfe10b009 - айдишка ордера

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 3/3
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 0 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 24 events, 1 content edit(s), 6 assignee move(s), 0 reopen(s), 10 status toggles
- [x] Attachments listed — 2 (downloaded after the parse)
- [x] Attachment context map — 2/2 referenced in ticket text
- [x] attachments/INDEX.md written — 2 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 2 row(s)
- [x] Informal mention scan — 1 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
