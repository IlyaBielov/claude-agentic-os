---
ticket: ISTL-7863
type: Task
generated: 2026-11-06T08:43:24+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7863 — Pause the platform onboarding drip for new registrants and limit news newsletters to engaged users

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7863

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** High
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-10-22  |  **Updated:** 2026-11-06  |  **Labels:** —
**Parent:** `ISTL-7860` — Lead alert emails: unsubscribe fix, reader groups and daily cap

## Description

Epic: ISTL-7860 · Spec: "Related platform email changes" (https://docs.google.com/document/d/10r_U51gI8Qc_jKPbh4iENNyyIqJiI_7_/edit?usp=drive_link&ouid=102115031409945307045&rtpof=true&sd=true)

#### Context

The new registration flow (UF-002 Registration V2 in Customer.io, sent from hello.ispeedtolead.com) went live on Oct 20. The platform's own onboarding drip still sends new users 8 emails on days 2–29 (AutoMatch, affiliate program and others) from info@news.ispeedtolead.com, so new users now get both.

news.ispeedtolead.com is the damaged domain: users signal they don't want its mail, and an Oct 16 seed test put 56% in spam. It's being rebuilt with a warm-up plan, which requires platform sends from news to stop or shrink first.

The platform also sends its own "finish your registration" reminder to people who started signing up but didn't finish. Registration V2 now owns this step, and the platform reminder has no unsubscribe link (see ISTL-7862), so it's switched off here instead of being fixed. There is no way to switch it off today, so this part adds an on/off setting.

Parts 1–2 may be a configuration switch rather than code; whoever owns the drip settings can pick them up. Part 3 needs a small BE + FE change.

#### Scope

1. Pause the platform's onboarding drip for new registrants, at least all its emails in the first 14 days after registration.

2. Limit the platform's manual newsletters sent from news.ispeedtolead.com to engaged users, as the news warm-up plan requires (marketing to supply the engaged-user definition from the warm-up plan).

3. Add an on/off setting for the platform's registration reminder ("Finish Your Registration in 24 Hours – Get $100 to Try Leads!") and ship it off.

#### Technical notes

- BE: the reminder is send() in ispeedtolead-be/cron/registrations.js, called every 30 minutes from index.js (lines 227 and 285) and from controllers/crons.js. Today there is no switch, only the delay setting registrations_email_delay. Add a setting registrations_email_enabled (Set collection, same as registrations_email_delay) and return early from send() when it's not true. A missing setting counts as off.

- FE: add a toggle "Send registration reminder email" to Admin → Settings → Registration settings (ispeedtolead-fe/src/app/pages/admin/settings/registration-settings/), next to the existing delay field.

- While the reminder is off, the cron must not set date_send_email, so turning it back on doesn't flood everyone who registered in the meantime. Decide with marketing whether re-enabling should only pick up registrations newer than the moment it was turned on.

- Leave the registrations collection and its other consumers (GHL / Zoho sync, analytics) untouched; only the email stops.

#### Acceptance criteria

1. A user who registers after the change receives no platform onboarding drip emails in their first 14 days (only the Customer.io Registration V2 flow).

2. Users already part-way through the drip are handled as agreed with marketing (stop, or finish; confirm before release).

3. Manual newsletters from news go only to the engaged segment defined in the warm-up plan.

4. Admin → Settings → Registration settings has a "Send registration reminder email" toggle, off after release on all environments.

5. With the toggle off, a sign-up left unfinished for more than 30 minutes receives no "Finish Your Registration" email, and date_send_email stays empty.

6. With the toggle on, the reminder is sent as before, using registrations_email_delay.

7. Incomplete registrations are still saved and still synced to GHL / Zoho as before.

#### Open point

Confirm with marketing (Nane / Andrew) whether days 15–29 of the drip should also stop, or stay paused until the news warm-up is complete.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned BE
Stanislav Chernov

### Assigned FE
Ilya Bielov

### Epic Link
ISTL-7860


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **батьківський** `ISTL-7860` — Lead alert emails: unsubscribe fix, reader groups and daily cap *(Dev in Progress)*
- · **пов'язаний** `ISTL-7862` — [P0] Referral invite email has no working unsubscribe for invitees *(Ready to test on prod)*
- ✓ **блокує** `ISTL-7935` — [HOT FIX] Blasts wait 0.5 s (SMS) / 0.2 s (email) on every selected user, even those who get nothing *(Done)*

### `ISTL-7860` — Lead alert emails: unsubscribe fix, reader groups and daily cap

**батьківський**  |  Epic  |  Dev in Progress  |  пріоритет Highest  |  Unassigned

#### Context

Lead alert emails are the platform's biggest email stream and the main cause of our damaged sending reputation. In March they were turned back on for everyone: volume rose to 24.7M a month, delivery fell to 24% in May, and the damage spread to all our email (open rates down from 25–36% to 10–12%, email sales from $70–80K a month to about $15K).

Volume is now 680,633 alerts in the 30 days to Oct 18, with two problems left:

- Unsubscribes and bounces are ignored. 264 people who unsubscribed or bounced received 188,002 alerts in 30 days (28% of volume). Legal risk (CAN-SPAM) and a Gmail/Yahoo compliance risk. …

## Development (PRs / branches — Jira dev panel)

- **#973** `MERGED` — feat(registrations): add on/off switch for the registration reminder …
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/973  ·  `feature/ISTL-7863-registration-reminder-toggle` → `dev`  ·  updated 2026-11-05
- branch `feature/ISTL-7863-registration-reminder-toggle` — iSpeedToLead/ispeedtolead-be

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-10-23)*
  - before: *Epic:* [ISTL-7860|https://ispeedtolead.atlassian.net/browse/ISTL-7860] · *Spec:* ["Related platform email changes"|https://docs.google.com/document/d/10r_U51gI8Qc_jKPbh4iENNyyIqJiI_7_/edit?usp=drive_link&ouid=102115031409945307045&rtpof=true&sd=true]

h2. Context

The new registration flow (UF-002 
  - after:  *Epic:* [ISTL-7860|https://ispeedtolead.atlassian.net/browse/ISTL-7860] · *Spec:* ["Related platform email changes"|https://docs.google.com/document/d/10r_U51gI8Qc_jKPbh4iENNyyIqJiI_7_/edit?usp=drive_link&ouid=102115031409945307045&rtpof=true&sd=true]

h2. Context

The new registration flow (UF-002 
- **description** edited by Sergey Maystrenko *(2026-10-23)*
  - before: *Epic:* ISTL-7860 · *Spec:* ["Related platform email changes"|https://docs.google.com/document/d/10r_U51gI8Qc_jKPbh4iENNyyIqJiI_7_/edit?usp=drive_link&ouid=102115031409945307045&rtpof=true&sd=true]

h2. Context

The new registration flow (UF-002 Registration V2 in Customer.io, sent from hello.ispeed
  - after:  *Epic:* [ISTL-7860|https://ispeedtolead.atlassian.net/browse/ISTL-7860] · *Spec:* ["Related platform email changes"|https://docs.google.com/document/d/10r_U51gI8Qc_jKPbh4iENNyyIqJiI_7_/edit?usp=drive_link&ouid=102115031409945307045&rtpof=true&sd=true]

h2. Context

The new registration flow (UF-002 
- 👤 assignee changed 2× — latest Stanislav Chernov → **Ilya Bielov** by Sergey Maystrenko *(2026-11-05)*

_Status: 7 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Sergey Maystrenko** *(2026-11-02)*: Stanislav Chernov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3A1d1fe1de-d922-4e63-8a2e-35b01c219e02) 

Nesletters auto_send можно остановить через админку

Но нужно найти еще имейлы, которые мы можем отправлять при регистрации юзера

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 1 branch(es)
- [x] Related tickets fetched — 3/3 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 16 events, 2 content edit(s), 2 assignee move(s), 0 reopen(s), 7 status toggles
- [x] Attachments listed — 0 (downloaded after the parse)
- [x] Attachment context map — 0/0 referenced in ticket text
- [x] attachments/manifest.tsv written — 0 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
