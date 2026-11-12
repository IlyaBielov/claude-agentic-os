---
ticket: ISTL-7895
type: Epic
generated: 2026-11-04T07:29:36+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7895 — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7895

**Type:** Epic  |  **Status:** QA  |  **Priority:** Medium
**Assignee:** Karmanov.artem0102  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-10-25  |  **Updated:** 2026-11-02  |  **Labels:** requirements_changed

## Description

#### Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to the buyer.

A warm-transfer lead has one total price set in the AutoMatch settings (working value $300): the program's normal lead price plus the warm-transfer fee (total − lead price). If the transfer doesn't happen, the buyer keeps the lead at the lead price and the fee goes back to their Top-Up balance.

Sources: warm-transfer call of 24 Oct (recording (https://fathom.video/share/-ssr8yvjx4JgNezqGKDUvvgmguREc_wo)); Ivan's decisions on D1–D8 and our reply (comments of 26 Oct); technical grooming with the AI team on 26 Oct (recording (https://fathom.video/share/9W8PpVbv1s51iQbmFB3Hkbn2CJv9PG5y)); Retell contract in AI-2445.

#### How it works

Setup. An admin sets the total price, the eligible providers and the calling hours in the AutoMatch settings, and turns warm transfer on for a buyer's program (receiving phone, "Top-up only"). The buyer sees a read-only block with the status, price, terms and calling hours.

When a lead is sold

1. A lead from a warm-transfer provider is published. AutoMatch ranks the matching programs by price (

ISTL-7831
Done

): a program that can take a warm transfer for this lead competes with its total price, the others with their lead price. Example: a $300 warm transfer (lead $200) loses to a normal program at $320 and wins over one at $250.

2. Warm transfer runs only if all checks pass: provider eligible, warm transfer on, lead price < total, the buyer has no warm transfer in progress, the calling window is open (seller's local time), the program's daily and monthly budgets cover the total, the seller's timezone is known.

3. We charge the total in one payment: Top-Up first, then card (only Top-Up if "Top-up only"). Bonus and refund balances are not used. If it can't be charged → normal AutoMatch sale at the lead price, no call.

4. The order is created (order.price = lead price, fee kept separately), the lead appears in the buyer's CRM, and the order gets a Callr number from the warm-transfer Callr scenario. If Callr can't give a number → normal sale, the fee goes back at once.

5. The buyer gets one SMS with the lead info and the MyCRM link; at the same time the platform starts the AI call through the existing AutoConnect flow.

6. Retell calls the seller: short script (name, address, Magic Question), then a warm transfer to the buyer with a private whisper. Up to 3 attempts, 15 minutes apart, if the seller doesn't answer.

7. Retell reports events to our webhook; we settle the fee once and save the call analysis on the lead.

Flow diagram

Outcome → money

Outcome
Status
Buyer pays

Transfer bridged — Connected
success
total price

Transfer started, then cancelled — Client didn't answer (no answer, voicemail, or seller hung up while the buyer's phone rang)
success
total price

Seller not reached after 3 attempts
failed
lead price, fee back to Top-Up

Seller declined, opted out or asked to call back (no transfer started)
failed
lead price, fee back to Top-Up

Technical failure on every attempt
failed
lead price, fee back to Top-Up

No final signal even after checking with Retell
needs_review
decided by an admin

A check failed before the charge, or the charge failed
normal sale (skipped + reason)
lead price, no call

Callr couldn't give a number
normal sale (skipped)
lead price, fee back at once, no call

Billing starts when the transfer starts (Retell can't tell a missed buyer from a seller who hung up during ringing). The fee goes back to Top-Up and to the program's budgets; it is not an order refund. A support refund of the lead covers the lead price only.

Answers on the lead. For every outcome, even without a connection, the lead shows the call summary and what the AI team's analysis returned (seller contact, declined, opt-out, callback request; name of who answered, address, Magic Question — once added).

#### Child tasks

- ISTL-7896 — settings (admin-only), calling hours, buyer read-only block

- ISTL-7897 — sale: ranking, checks, charge, order, Callr, skip reasons

- ISTL-7898 — start the call (Retell contract), retries, SMS

- ISTL-7899 — webhook, outcome, money, analysis on the lead

- ISTL-7900 — result for the buyer and admins

- ISTL-7901 — end-to-end test on test/dev

- ISTL-7902 — call recording on the lead

Retell agent, script, whisper, transfer, post-call analysis and agent webhook config: AI team epic AI-2444, story AI-2445 and its tasks.

Owners: BE dev — 

ISTL-7897
Ready for Deploy on STG

, 7898, 7899; FE dev — 

ISTL-7896
Ready for Deploy on STG

, 7900; QA — ISTL-7901; AutoConnect owner — consulting; AI team — Retell agent and Callr warm-transfer scenario; Ivan — acceptance and commercial terms; Serhii — breakdown and estimate.

#### Out of scope (v1)

- Call recording on the lead — 

ISTL-7902
Ready for test on dev

, right after release.

- Seller calling back the Retell number (inbound / callback); scheduling a callback the seller asked for.

- A buyer who answers "can't talk now" (separate transfer agent later).

- Queue of warm transfers for a busy buyer; calling the next buyer.

- Several receiving phones per program and dialing strategies for them (data model ready, separate task).

- Live-extraction leads and providers not on the warm-transfer list.

#### Open

- Ivan: fee for seller declined / opt-out / callback request / technical failure (proposal: returned); fee if the lead is refunded later; affiliate share (proposal: lead price only).

- AI team (AI-2445): confirm the Callr warm-transfer number as the transfer destination and that Human Detection works through Callr; add the D1 fields to the post-call analysis.

#### Dependencies

- AI-2445 — published WarmTransfer ISTL agent (dev and prod), webhook events, analysis fields.

- Callr warm-transfer scenario adapted by the AI team; enough numbers in the Callr pool.

- Test buyer with funded Top-Up, a card and real phones on test/dev (JustCall).

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Story point estimate
13.0

### Issue color
yellow

### Epic Status
To Do

### Epic Color
ghx-label-3


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **пов'язаний** `AI-2444` — Warm Transfer *(To Define)*
- · **пов'язаний** `ISTL-7939` — Warm-transfer limit on regular AutoMatch sales for a program *(To Do)*

### `ISTL-7939` — Warm-transfer limit on regular AutoMatch sales for a program

**пов'язаний**  |  Task  |  To Do  |  пріоритет Medium  |  Oleksii Tupota

#### Context

Follow-up to warm transfer v1 (not part of the v1 release).

Today a program with warm transfer on buys every matching lead. When a warm transfer can't run (provider not on the list, buyer busy, outside calling hours, budget or Top-Up short, payment failed) the program still gets the lead as a regular AutoMatch sale at the lead price. So a buyer signed up for warm transfer may get only regular leads and never experience a transfer.

Ivan asked for an admin control so a buyer signed up for warm transfer gets warm transfers first, not just regular AutoMatch. …

## Development (PRs / branches — Jira dev panel)

- **#978** `MERGED` — [ISTL-7895] fix(warm-transfer): reveal the owner phone and show buyer calling hours (follow-up)
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/978  ·  `feature/ISTL-7895-warm-transfer-v1-ai-calls` → `dev`  ·  updated 2026-11-01
- **#977** `MERGED` — [ISTL-7895] fix(warm-transfer): QA follow-up for calling hours and program save
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/977  ·  `feature/ISTL-7895-warm-transfer-v1-ai-calls` → `dev`  ·  updated 2026-11-01
- **#973** `MERGED` — [ISTL-7895] feat(warm-transfer): warm transfer v1 for AI calls
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/973  ·  `feature/ISTL-7895-warm-transfer-v1-ai-calls` → `dev`  ·  updated 2026-10-30
- **#969** `MERGED` — [ISTL-7895] Send the Callr dial status to the warm-transfer webhook
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/969  ·  `feature/ISTL-7895/warm-transfer` → `dev`  ·  updated 2026-11-01
- **#968** `MERGED` — [ISTL-7895] Pin the warm-transfer phone contract while off
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/968  ·  `feature/ISTL-7895/warm-transfer` → `dev`  ·  updated 2026-11-01
- **#958** `MERGED` — [ISTL-7895] Warm transfer
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/958  ·  `feature/ISTL-7895/warm-transfer` → `dev`  ·  updated 2026-10-30
- **#120** `MERGED` — [ISTL-7895] Return the fee when Callr rejects the buyer dial
  - https://github.com/iSpeedToLead/istl-monorepo/pull/120  ·  `feature/ISTL-7895/warm-transfer` → `dev`  ·  updated 2026-11-01
- **#119** `MERGED` — [ISTL-7895] Admin route for a buyer's AutoConnect hours
  - https://github.com/iSpeedToLead/istl-monorepo/pull/119  ·  `feature/ISTL-7895/warm-transfer` → `dev`  ·  updated 2026-11-01
- **#114** `MERGED` — [ISTL-7895] Warm transfer
  - https://github.com/iSpeedToLead/istl-monorepo/pull/114  ·  `feature/ISTL-7895/warm-transfer` → `dev`  ·  updated 2026-10-30
- branch `feature/ISTL-7895-warm-transfer-v1-ai-calls` — iSpeedToLead/ispeedtolead-fe
- branch `feature/ISTL-7895/warm-transfer` — iSpeedToLead/ispeedtolead-be

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7895`; context+captions: `attachments/INDEX.md`)

- `34309` istl-7895-flow.png — image/png — 368280 B — Description #1
- `34361` ISTL-7895-FE-IMPACT.md — application/octet-stream — 32193 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-10-30)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- **description** edited by Sergey Maystrenko *(2026-10-25)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- **description** edited by Sergey Maystrenko *(2026-10-25)*
  - before: h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
  - after:  h2. Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to th
- 👤 assignee changed 1× — latest — → **Karmanov.artem0102** by Karmanov.artem0102 *(2026-11-01)*

_Status: 6 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `AI-2421`
- `AI-2445`
- `ISTL-7373`
- `ISTL-7793`
- `ISTL-7831`
- `ISTL-7896`
- `ISTL-7897`
- `ISTL-7898`
- `ISTL-7899`
- `ISTL-7900`
- `ISTL-7901`
- `ISTL-7902`

## Comments (chronological, full — raw)

- **Ivan Rieka** *(2026-10-25)*: #### Meeting reconciliation — 24 October 2026 (Sembly 15527874)

Reviewed at Ivan's request on 25 October. This corrects the earlier coverage assessment: an item can be agreed behavior, an intentional v1 deferral, or an unresolved implementation/commercial detail. These are different statuses.

##### Sources and precedence

- Sembly meeting 15527874, "Meeting | Saturday, October 24th, 2026", owned by Ivan Rieka; participants Ivan River, Serhii Maystrenko and Vladyslav Khoroshykh; 13:23–14:41 Warsaw time.

- Recording/transcript of the same 24 October discussion (https://fathom.video/share/-ssr8yvjx4JgNezqGKDUvvgmguREc_wo).

- Sembly 15408608, "iSTL Product Walk-Through (Read Description)", 21 October, especially the warm-transfer discussion from 2:16:38 and briefing/whisper from 2:25:14.

- Collected requirements (https://docs.google.com/spreadsheets/d/1NBbJOxxn1fKvK_Noe6L6zJ_MNg_R-YEiF3JI--FEJmM/edit#gid=20261022).

- Sembly's generated minutes retain some earlier alternatives as "decisions". Use the later discussion and corrections in the transcript where those conflict. Meeting statements establish intended scope, not delivered functionality or a confirmed production release.

##### Agreed for v1 — already covered substantially by this epic

1. Scope and routing: digital-form leads from a selected provider list, initially internal digital leads; no live-extraction integration for this release. Use existing FPM matching and the actual selected buyer's receiving number.

2. One total price: the discussed starting/working price was $300 for the entire warm-transfer lead, not $300 added to the FPM price. If the seller cannot be reached, the buyer keeps the lead at its normal FPM price. If a live seller agrees and the transfer is attempted during the agreed working window, a missed buyer call still attracts the full total.

3. Funding before dialing: the full amount must be available/collected before starting. The later money discussion accepts Top-Up first, then card for the shortfall, with a Top-Up-only option. On a failed transfer the difference stays/returns in Top-Up, including when funded by card. Earlier "reserve first, charge after" language must be read with this later collection-and-adjustment discussion.

4. CRM before the transfer: the lead must already be visible in MyCRM so the SMS can open it. The earlier suggestion to hold it outside CRM for 3–5 minutes was corrected during the call.

5. Buyer controls and phone: warm-transfer participation, a dedicated receiving phone, a hint to use a human rather than an AI answering bot, and a funding-method checkbox. The detailed user/admin UX and explanatory copy requested by Ivan on 25 October are now in ISTL-7896; those added details should not be represented as all having been specified on 24 October.

6. Notification at call start: send the buyer an SMS when dialing starts, with start-time/context and the exact lead's CRM link. This is an advance notification; it does not by itself specify the complete seller briefing.

7. Two seller-call attempts: a second attempt within approximately 3–5 minutes when the first is unanswered. The intended behavior is agreed; the exact backend/Retell trigger and event contract still need to be specified.

8. Working window: initiate from the auto-publish flow and avoid nighttime calling. The exact seller/buyer timezones, numeric hours and after-hours fallback remain to be finalized.

9. Busy buyer: do not build a queue for v1. When that buyer already has an active warm transfer, the next eligible lead may follow the normal FPM sale path.

10. Integration and preparation: keep Retell; prefer direct backend integration without an additional middleware layer. Vladyslav was asked to determine phone-number/routing and event behavior, test real calls and assess line capacity; the initial discussion was approximately 5–8 local numbers. These are requested actions, not proof the numbers/capacity or implementation are ready.

##### Deliberately deferred — not missing v1 requirements

- Call-recording storage/player on the lead: add immediately after the first release, tracked by 

ISTL-7902
Ready for test on dev

.

- Warm-transfer queue and delayed transfer of the second lead for a busy buyer.

- Full Callr proxy/callback refinement. Preserve a way for the buyer to find the seller's phone in the lead; do not promise a callback-routing implementation that has not been designed.

- Calling the next buyer after a missed recipient was not committed as v1 work.

- The older free-first-lead/preload/founding-customer promotion is a separate commercial workstream; 24 October did not settle or reapprove those exact promotion mechanics.

##### Not finalized on 24 October — keep these open rather than label them agreed

- Seller script and full briefing: required motivation/situation, timeline, asking price, Ivan's separate 7-day/30-day real-estate-professional contact questions, short matched-buyer qualification versus full no-match summary, and how answers collected during the call reach the buyer before connection. Earlier requirements remain to be reconciled; no evidence of a complete final script in this meeting.

- SMS specifics: final template/field list, explicit comps access, confirmed SMS-capable destination if different from the receiving line, delivery failure/retry behavior, and the final sender/integration split. SMS at call start and the CRM link are agreed; these further details were not all settled.

- Reliable success detection: exact events/criteria proving a live seller rather than voicemail and a genuine transfer attempt. A billable attempt and an actually connected buyer are different facts; the UI must not report a missed buyer as "connected". The separate outcome labels are a review recommendation still to be reflected in 

ISTL-7900
Ready for Deploy on STG

.

- Unanswered operational decisions: final calling hours/timezones, after-hours fallback, timeout N (15 minutes is a Jira proposal), multiple receiving phones, caller ID and callback routing.

- Financial detail introduced in Jira: daily/monthly limit treatment, permitted balance sources beyond the stated Top-Up/card flow, the complete seller-declined/unqualified/technical-failure matrix, provider/affiliate treatment of the fee, and a blanket non-refundable successful-transfer-fee clause were not all explicitly settled in this meeting. Keep the agreed Top-Up return rule distinct from ordinary order refunds; confirm any remaining commercial terms before release.

- Reliability acceptance: simultaneous purchases, payment partial failure, restart/retry recovery, repeated/out-of-order events and late results need explicit tests. These are implementation requirements/recommendations, not separately agreed meeting decisions.

- AI handoff: link the final agent/payload/event implementation and test criteria. AI-2421's current text still describes assessment/design work, so it alone is not evidence that the implementation dependency is specified or complete.

##### Corrections to generated meeting summaries

- Do not implement an unconditional "warm-transfer buyers always win" priority from Sembly's decision bullet. The later transcript gives a $320 ordinary-sale example beating a $300 warm transfer; preserve the existing matching/price logic unless separately agreed.

- Do not keep the lead outside CRM until the call ends: Ivan explicitly corrected this to CRM visibility before transfer.

- Do not interpret the early "charge only after the call" wording as a ban on collecting the full amount first. The later discussion explicitly accepts collection before dialing and a Top-Up adjustment on failure.

- Calendar correction: the requested "Friday" test/dev checkpoint after the 24 October Saturday meeting is 30 October 2026, not 31 October (Saturday). Code-by-Wednesday / test-by-Friday / weekend QA / subsequent pilot were targets pending the team's estimate; no guaranteed production date was established.

No new pricing configuration, buyer opt-in, calling, spend, deployment or release approval is performed by this reconciliation.
- **Sergey Maystrenko** *(2026-10-26)*: Ivan, thanks — confirmed, I'm taking this into estimate prep.

The child tasks and their acceptance criteria are updated for every remaining item from your list — see the "Update 26 Oct — estimate prep" section at the end of ISTL-7896, ISTL-7897, ISTL-7898, ISTL-7899, ISTL-7900, ISTL-7901. Where a point needs your decision, the task says "pending D#" and uses the recommended option as a working default — it is not an approved change of terms. Recordings, the queue and full callback stay out of v1 (ISTL-7902 is the post-release follow-up).

#### Decisions needed from you before the estimate

Day figures below are a rough team-side estimate, not the final estimate.

D1. Seller call before the transfer

- Recommended: short qualification, about 1–2 minutes: confirm they want to sell, reason/situation, timeline, asking price, and your two questions — "has a real-estate professional contacted you in the last 7 days / 30 days?". The answers go to the buyer in the whisper and are saved on the lead after the call.

- Alternative: no qualification — transfer as soon as the seller agrees.

- Impact: recommended adds script work for the AI team and ~1–2 days BE to save the answers on the lead. Alternative saves that, but the buyer starts the call with no context.

D2. Summary when there is no transfer

- Recommended: if the seller talked but no transfer happened (declined the transfer, dropped, buyer line not dialed), save the full call summary and the D1 answers on the lead in MyCRM. No extra SMS.

- Alternative: also send the summary to the buyer by SMS.

- Impact: recommended reuses D1 storage (~0.5 day on top). Alternative: +1 day and one more SMS template.

D3. Briefing SMS

- Recommended: one SMS when we start dialing the seller: "we're calling the seller now", seller name, address, property type, asking price if the form has it, and the link to this lead in MyCRM (comps are already on the lead page, so no separate comps link). Sent to the receiving phone, or to an optional separate "SMS number" on the program. If delivery fails, we log it and show it to admins; the call still goes ahead, no SMS retry.

- Alternative: a second SMS right before the connect, with the seller's answers from the call.

- Impact: alternative needs a mid-call event from Retell — +2–3 days BE plus AI-team work, and one more dependency before the 30 Oct checkpoint.

D4. What is billable vs. what we show as "connected"

- Recommended: billable = the seller agreed and we dialed the buyer inside the working window (as agreed on 24 Oct). Shown separately: Connected (buyer answered), Buyer missed (no answer, busy or buyer voicemail — still billable), Seller not reached, Seller declined, Seller dropped before the buyer answered, Technical failure. Buyer voicemail is never shown as Connected. Seller dropped before the buyer answered → fee returned.

- Alternative: charge the fee only when the buyer actually connected.

- Impact: no difference in build effort; it changes revenue and the copy in ISTL-7896.

D5. Hours, timezone, after-hours, timeout, second dial

- Recommended: start a warm transfer only when both are true: (a) the seller's state quiet-hours rules allow a call (same rules AutoConnect uses today, in the lead's local time) and (b) it's 9:00–20:00 in the buyer's profile timezone. Outside that → normal AutoMatch sale at the lead price, no call, no delayed call. Second dial: one retry 3–5 minutes after no answer or voicemail on the first attempt. Timeout: 15 minutes after the first dial with no final outcome → failed, fee returned.

- Alternative: hold the lead and call when the window opens.

- Impact: recommended reuses existing quiet-hours code (~1 day). Alternative needs a scheduler, money held overnight and a stale lead — +3–5 days, and it conflicts with "lead in CRM before the transfer".

- Who triggers the second dial (Retell or our backend) is a technical call — we'll agree it with the AI team.

D6. Money

Decided on our side (implementation rules, no decision needed from you):

- Payment sources. The whole warm-transfer total (lead price + fee) is paid only from the Top-Up balance, then the card for the rest; with "Top-Up only" — only from Top-Up. Bonus, refund and other balances are not used for a warm-transfer sale. If the total can't be paid this way, the lead is sold as a normal AutoMatch sale under today's payment rules.

- Fee return. On a failed transfer the fee always goes back to the Top-Up balance, also when it was paid by card. This is not an order refund.

- Lead refunds. A support refund of the lead follows today's refund flow unchanged: it covers the lead price only and goes to the refund balance (or wherever the admin chooses today). The fee is never part of a lead refund.

- Budgets. The program's daily and monthly budgets count the full warm-transfer total. When the fee is returned after a failed transfer, it goes back to the program's budgets too. If the remaining budget can't cover the total, the lead is sold to the same program as a normal AutoMatch sale at the lead price.

Still needs your confirmation (commercial terms):

- Recommended: fee returned on seller not reached, voicemail, declined, seller dropped before the buyer answered, technical failure on our or Retell's side, timeout; fee kept on Connected and Buyer missed. Provider and affiliate shares are calculated from the lead price only.

- Alternative: provider/affiliate get a share of the fee.

- Impact: no difference in build effort; it changes margin and the copy in ISTL-7896.

D7. Caller, contract and owners

- Recommended: the warm-transfer call is started and its events received by our AutoConnect service (it already has the Retell client, signed webhooks, quiet hours and transfer events). The monolith owns the sale, charge and settlement. The AI team (Vladyslav) owns the Retell agent, script, whisper, voicemail detection, numbers and caller ID, and gives us the contract: agent ID, input variables, the event list and what each event means (incl. how buyer voicemail and "bridged" are reported). We need that contract before the estimate.

- Alternative: the AI team's own caller (V8 / Callr) runs the call and calls our webhook with the outcome.

- Impact: recommended — we know the code and can estimate now. Alternative — our estimate depends on a caller we don't own; add ~2–3 days for integration and testing.

- Owners: BE dev — ISTL-7897, ISTL-7898, ISTL-7899; FE dev — ISTL-7896, ISTL-7900; QA — ISTL-7901; AI team — agent, numbers, contract (AI-2421); you — acceptance and commercial terms; me — breakdown and estimate.

D8. Phones and callback in v1

- Recommended: one receiving phone per program; no callback routing — the seller's phone stays visible on the lead.

- Alternative: several receiving phones per program.

- Impact: alternative +1–2 days (BE + FE) and a rule for which phone to dial.

Technical items that don't need your decision (parallel purchases, partial payment failure, restart recovery, repeated/late/out-of-order events) are now acceptance criteria in ISTL-7897, ISTL-7899 and ISTL-7901.

#### Updated outcome → money table

This replaces the table in the epic description (the description will be updated to match). Rows marked with D4/D5/D6 are working defaults until confirmed.

Outcome
Status
Buyer pays

Seller agreed, buyer answered — Connected
success
total price

Seller agreed, buyer didn't answer / busy / voicemail — Buyer missed
success
total price

Seller dropped before the buyer answered
failed
lead price, fee back to Top-Up

Seller not reached after both dials / voicemail
failed
lead price, fee back to Top-Up

Seller declined
failed
lead price, fee back to Top-Up

Technical failure (Retell refused, our error)
failed
lead price, fee back to Top-Up

No final outcome 15 min after the first dial
failed
lead price, fee back to Top-Up

Outside the calling window
— normal sale
lead price, no call

Total price couldn't be paid from Top-Up + card
— normal sale
lead price, no call

Program budget can't cover the total
— normal sale
lead price, no call

Lead price ≥ total price
— normal sale
lead price, no call

Buyer already has a warm transfer in progress
— normal sale
lead price, no call

Whenever the fee goes back to Top-Up, it also goes back to the program's daily and monthly budgets.
- **Sergey Maystrenko** *(2026-10-26)*: Ivan, thanks — your decisions on D1–D8 are applied.

Each child task now has a section "Update 26 Oct (2) — Ivan's decisions on D1–D8" that wins over the earlier "pending" notes: ISTL-7896, ISTL-7897, ISTL-7898, ISTL-7899, ISTL-7900, ISTL-7901.

#### Recorded as decisions

- D1 — seller first, then the buyer. Short script from the AI daily (greeting, name, a few minutes, address, Magic Question on contacts in the last 30 days, transfer); the whisper uses the name of the person who actually answered. Script, questions and briefing are the AI team's.

- D2 / D4 — seller not reached → normal FPM sale, no surcharge. Seller agreed, buyer dialed within hours but didn't answer → paid, CRM status "Client didn't answer". Both connected → paid, "Connected". All answers, the summary and every attempt result are kept on the lead in MyCRM, even without a connection.

- D3 — one SMS at the start with lead info and the MyCRM link, sent in parallel with the dial signal; no second SMS; SMS delivery never delays the call.

- D5 — calling hours are a platform setting; buyers can't narrow them in v1; the hours are shown to the buyer next to warm transfer. Seller and buyer time are kept separate; existing seller call restrictions stay.

- D6 — the warm-transfer fee is iSpeedToLead's; the provider share is calculated only from the classic FPM part (lead price).

- D7 — the platform starts the flow at the FPM sale and sends the signal to the AI team's system, which calls through Retell.

- D8 — v1 runs with one active number, but the data model keeps a list of numbers; multi-number dialing (parallel dial, retry the next number) is a separate backlog task with its own estimate.

#### Open with Vladyslav (technical grooming, not coming back to you)

1. Exact boundary of the "AI system": which service receives the start signal, payload, events, protection against a double start.

2. Separate FPM warm-transfer agent; no duplicate call from the non-FPM summary flow.

3. Second call: retry the seller after no answer (interval), morning call for a night lead, or a separate stage.

4. Calling hours: exact range (9:00–20:00 vs ~8/9:00–19:00), night-lead scenario and its effect on v1 scope.

5. Timezones. Today: seller — the lead's state maps to one timezone per state (multi-zone states simplified); the lead's city also has a timezone we can use. Buyer — User.timezone, which can be empty. Proposal: seller time from the city, fall back to the state; unknown → no warm transfer.

6. The 15-minute timeout and the case when the call is still active.

7. Final script text and the exact list of fields returned after the call.

#### Changes on our side since 25 Oct you should know about

- Warm transfer is switched on/off only by an admin, per AutoMatch program. The buyer sees a read-only block with status, price, terms and calling hours. This replaces the buyer + admin control from 25 Oct.

- Program ranking: a program that can take a warm transfer for this lead competes with its total price under the ISTL-7831 price priority: a $300 warm transfer (lead $200) loses to a $320 normal program and wins over a $250 one.

- Callr: every warm-transfer order gets a Callr proxy number regardless of the proxy setting and price threshold. If Callr can't give a number, there is no warm transfer — normal FPM sale.

- Payment and budgets: the whole total is paid only from Top-Up, then card; bonus and refund balances are not used. Daily and monthly program budgets count the full total; a returned fee goes back to them.

#### Still needs your decision

1. Seller declined, seller hung up before the buyer answered, technical failure. Our proposal: fee returned, normal FPM sale (same as "seller not reached"). Confirm?

2. Fee after a paid transfer if support later refunds the lead (e.g. bad data): refund only the lead price under today's rules (fee kept), or the fee too?

3. Affiliate share: proposal — no share of the fee, only from the lead price, like the provider. Confirm, or is the affiliate scheme different?

#### Estimate

The team estimate comes after two sessions: the technical grooming with Vladyslav (contract, second call, hours) and the team grooming. I'll share the date once both sessions are scheduled.
- **Sergey Maystrenko** *(2026-10-26)*: #### Technical grooming with the AI team — 26 Oct

The AI team's work is now in epic AI-2444 (linked here); the Retell request / webhook contract is attached to AI-2445. 

AI-2421
Done

is the old assessment task and no longer the dependency. ISTL-7897, ISTL-7898, ISTL-7899, ISTL-7900, ISTL-7901 are rewritten to match.

Agreed

- Two touch points with Retell: we start the call (create-phone-call with the WarmTransfer ISTL agent, seven variables); Retell sends call / transfer events and the post-call analysis to our webhook. Separate dev and prod agents.

- The call runs on the existing AutoConnect flow: up to 3 attempts, 15 minutes apart, as AutoConnect today. No new attempt after a transfer started, opt-out, callback request or decline.

- Ordinary Warm Transfer with Human Detection; the whisper carries the legal line "This is Speed To Lead warm transfer, this call is recorded". The buyer sees our Retell number.

- Callr: the order gets a number from the warm-transfer Callr scenario at order creation, before the call; if Callr can't give a number, the sale stays a normal FPM sale and the fee goes back at once.

- Seller's local time has priority for the calling window. Night leads are covered by the existing postpone (published from the morning publish hour).

- No automatic 15-minute timeout. A missing final signal is reconciled with Retell; if still unknown, the order goes to admin review.

- The AI team switches its non-FPM summary agent off for FPM leads, so a seller isn't called twice.

Ivan — one change that touches billing. Retell can't tell "the buyer didn't answer" from "the seller hung up while the buyer's phone was ringing": both end as a cancelled transfer. So billing starts when the transfer starts, and both cases are "Client didn't answer" (paid). Seller not reached, declined, opt-out, callback request and technical failure return the fee — still our proposal pending your confirmation (comment of 26 Oct).

Not in v1, to discuss with you: a seller calling back the Retell number (inbound / callback), and a buyer who answers "can't talk now" (a separate transfer agent).

Open with the AI team (AI-2445 comment (https://ispeedtolead.atlassian.net/browse/AI-2445?focusedCommentId=37397)): confirm the Callr number as the transfer destination, and add the D1 fields (name of who answered, address confirmation, 30-day Magic Question) to the post-call analysis.
- **Oleksii Tupota** *(2026-10-30)*: #### Warm transfer v1: deliberate deviations

Conscious choices made during the spec review and implementation (monorepo #114, monolith #958), listed so nobody is surprised by them.

##### From the Jira tickets

1. Callr number per program, not per order. Per-order assignment needs a Callr call on every sale and drains the small pool. An admin assigns a program number once.

2. No warm-transfer calling-window setting (Jira suggested a platform window, e.g. 9–20). The existing AutoConnect per-state rules already enforce legal hours: federal 8–21, stricter states, Sundays and holidays.

3. The buyer's AutoConnect hours narrow the window. They are checked at the sale and again before each dial. A buyer without preferences gets 8–21 in their own timezone, so a West Coast buyer isn't called at 5 AM.

4. 3 attempts, 15 minutes apart (the 24 Oct notes said 2 attempts, 3–5 min apart). The values come from the existing AutoConnect settings, whose minimum delay is 15 min. Changing them is a settings change, not code.

5. No automatic fee return on a timer. If events stop arriving, the order goes to needs_review after 60 minutes, and an admin decides.

6. If the seller hangs up while the buyer's phone rings, the outcome is buyer_missed and we keep the fee. Retell can't tell this apart from a buyer who didn't answer.

7. A buyer voicemail answered through Callr can show as connected. Callr bridges as soon as anyone answers.

8. No idempotency_key re-send and no get-call reconciliation (

ISTL-7898
Ready for BE

AC5, 

ISTL-7899
Ready for Deploy on STG

AC7).

- A create-call that gets a 5xx, a 408 or no answer is treated as unknown.

- If no call id and no event arrive within 10 minutes, the attempt fails as technical (retell_no_response) and the next attempt is booked.

- We send the key only after Retell confirms they support it. An unknown field could make every create-call fail.

##### From current system behaviour

1. One warm-transfer SMS replaces the usual new-order and AutoMatch-success SMS.

2. Warm-transfer orders get no external AI buyer call (aiCall.newOrder) and no order proxy number. The AI call would occupy the buyer's line during the transfer.

3. processOptedOutLead now reports failures instead of swallowing them. Only warm transfer retries a failed pass. AutoConnect ignores the result, so its flow is unchanged.

4. total_money_spend is not reduced when a fee is returned. The field is statistics-only and lives in shared ledger code.

5. CRM pushes and the order email are not held until the call ends.

6. Purchases interrupted before the order exists are resolved manually, as in today's AutoMatch.

##### Architecture

1. Calls only go from the monolith to the monorepo, over HTTP S2S, not RMQ.

- The monolith sells: checks, ranking by the total, one payment, the order and the buyer claim.

- Everything after /start happens in the monorepo: calls, outcome, fee return, budget return and buyer release.

2. The monolith writes users.warm_transfer_active, the claim that allows one transfer per buyer. It has to be a single atomic document before the order exists.

3. Budget return lives in a new autobuy module in subscription-service, over the monolith's subscriptions collection. It runs exactly once per order and matches the monolith's budget clamp; tests copied from the monolith pin that.

4. No refund guard. A lead refund returns only the lead price, at any time. The fee follows the call outcome only, and support handles it manually after a refund.

5. Provider and affiliate get nothing from the fee.

6. Writes from order-service don't fire the monolith's BigQuery hooks. An order's warm-transfer columns refresh on its next monolith write.

##### Implementation choices

1. Warm transfer is routed by sequence kind, with no separate policy class. AutoConnect code is untouched apart from the conflict checks.

2. The first attempt is dialed right after /start. The poll is only the fallback.

3. Hard-deleting a program that holds a Callr number returns 409 and only switches warm transfer off. The release cron needs the document to free the number.

4. The order id is generated before the charge. The buyer claim, the Stripe idempotency key wt:<order id> and the ledger rows all reference it.

5. BigQuery gets one warm_transfer record. Kept-fee earnings have their own admin route, GET /orders/warm-transfer-earnings.

6. TEST_POOL_LIMIT is 5 (was 3). Each enabled QA program holds a number.

7. Retell calls are pinned to override_agent_version: 'latest_published', AutoConnect included. Draft edits of an agent no longer reach live calls.

8. log-service now allows AUTO_CONNECT_SERVICE. AutoConnect's opt-out log had been silently rejected since 

ISTL-7373
Done

.

##### Call recording (

ISTL-7902
Ready for test on dev

)

1. Calls are recorded without a "This call is being recorded" announcement (decided 29 Oct). This is a legal risk in two-party-consent states, and the Retell transcripts show no disclosure either.

2. Warm-transfer recordings are not sent to N8N, so there is no AI autorefund review. Autorefund after a warm transfer is a separate product decision.

##### Open questions from the live test (28 Oct)

- Product: after "wrong number" we still dial the remaining attempts. This follows the spec's stop conditions, but it means calling a stranger twice more.

- AI team:

- Retell sometimes sends an empty call_analysis (call_c8485bf44068589a84df4db6648).

- A voicemail was analysed as a person.

- No legal or recording line appears in any transcript.
- **Oleksii Tupota** *(2026-11-01)*: #### Backend answers to BE-1…BE-5 (ISTL-7895-FE-IMPACT.md)

Ilya, here are the answers to the "Needs from Backend" items in your impact file. The code changes are merged to dev.

BE-1 — done (istl-monorepo #119 (https://github.com/iSpeedToLead/istl-monorepo/pull/119), merged to dev). Endpoint: GET /api/v2/user/admin/auto-connect-preferences/:userId (user-service).

- Access: admin with subscriptions_update.

- Response: {{200 
{ timezone, work_hours_start, work_hours_end, work_days }
}}.

- No AutoConnect preferences → 200 with null (empty body), same as the buyer's own route.

- Invalid userId → 400.

BE-2 — no backend change needed. The locked mask is intentional. The real phone is available through the existing reveal route, which is open to the same admins (users_list) and logs each access:

- GET /api/users/sensitive/:userId?type=phone → {{
{ value }
}}

- Call it only when all three are true: the admin switches warm transfer on, the phone field is empty, and user.phone === 'locked'.

BE-3 — not doing in v1. Switching warm transfer on calls Callr to assign a number, so it can't be one database write together with the main program update. A merged PATCH would still save only part of the form whenever Callr fails, and it would rewrite the main update handler that 

ISTL-7793
Done

is changing. For v1, the FE error modal that tells the admin which part was saved covers AC 20. A follow-up ticket will be created.

BE-4 — confirmed, now pinned by tests (ispeedtolead-be #968 (https://github.com/iSpeedToLead/ispeedtolead-be/pull/968), merged to dev). With enabled: false:

- a valid phone is stored in E.164;

- phone: null or '' clears it;

- an invalid phone → 400 {{
{ type: 'warm_transfer_phone_invalid', field: 'phone' }
}}, and the stored phone stays;

- no phone in the request → the stored phone stays.

BE-5 — intended. Calling hours for a buyer without AutoConnect preferences:

- With a profile timezone: 8:00–21:00 every day in that timezone.

- Without a profile timezone: no limit on the buyer's side.

- The seller's side always applies: the state's legal calling hours in the lead's local time. A lead with an unknown timezone is never called.

Suggested buyer card copy instead of "not set yet":

- With a timezone: "Calling hours: 8:00 AM – 9:00 PM in your time zone (default). Set your own in Profile → AutoConnect."

- Without a timezone: "Calling hours: within the seller's legal calling hours."

Sergey — two points for you:

1. The 

ISTL-7896
Ready for Deploy on STG

description still has AC 22/23 (a global calling-window setting). After the agreement of 1 Nov (calling hours = the buyer's AutoConnect hours) these ACs should be rewritten, otherwise QA will keep failing them.

2. Artem's open product question (

ISTL-7896
Ready for Deploy on STG

): a lead published outside the calling window is sold without warm transfer, and the buyer isn't told. The only trace is skipped / outside_calling_window on the order. Is that acceptable for v1?

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 6/6
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 9 PR(s), 2 branch(es)
- [x] Related tickets fetched — 2/2 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 33 events, 9 content edit(s), 1 assignee move(s), 0 reopen(s), 6 status toggles
- [x] Attachments listed — 2 (download via jira-attachments.sh)
- [x] Attachment context map — 1/2 referenced in ticket text
- [x] attachments/INDEX.md written — 2 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 2 row(s)
- [x] Informal mention scan — 12 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
