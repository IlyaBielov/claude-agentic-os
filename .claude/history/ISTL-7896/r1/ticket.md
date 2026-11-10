---
ticket: ISTL-7896
type: Task
generated: 2026-11-05T14:01:41+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7896 — Warm-transfer settings for AutoMatch

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7896

**Type:** Task  |  **Status:** Ready to test on prod  |  **Priority:** Hot Feature
**Assignee:** Karmanov.artem0102  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-10-25  |  **Updated:** 2026-11-05  |  **Labels:** Reopen, requirements_changed
**Parent:** `ISTL-7895` — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

## 🆕 Delta

- 🆕 **new comment** by Anna Kurkotova *(2026-11-02)*
- 🆕 **new comment** by Sergey Maystrenko *(2026-11-02)*
- 🔀 status: Test on dev → **Ready to test on prod**
- ✏️ **description edited**
- ✏️ **field edited: Status category**
- 📎 new attachment: `34373_ISTL-7896-final-report.md`
- 🔗 `ISTL-7895` (parent): QA → **Ready for Release**
- 🔗 new related: **depend** `ISTL-7954` — Release 18.28.0 *(Ready to test on prod)*

## Description

#### Context

Before a lead can be sold with warm transfer, admins need to set the price, mark which providers are eligible, and turn warm transfer on for specific buyer programs. Part of ISTL-7895 — see the epic for the full flow.

Change on 26 Oct (Serhii): warm transfer is controlled only from the admin section. An admin turns it on or off for a buyer's AutoMatch program and fills in its fields. The buyer can't change anything and sees a read-only block with the status, price and terms. This replaces the buyer-editable control from Ivan's review of 25 Oct.

#### Scope

Admin — AutoMatch settings (global)

- Total warm-transfer price (default $300).

Admin — provider page (/admin/providers/:id)

- "Warm transfer eligible" toggle (off by default), next to the existing contract-ratio toggle. Leads from a provider with this toggle on can be sold with warm transfer (today: our own digital-form leads).

- Eligibility is set per provider only — there is no provider list or select in the global AutoMatch settings.

- After the release an admin turns the toggle on for the eligible provider(s) manually; no migration script.

Admin — a buyer's AutoMatch program (admin section only)

- "Enable warm transfers" on/off.

- Warm-transfer phone (US, stored in E.164), required when on. The seller is transferred to this number and the briefing SMS goes to it too. Hint next to the field: the number should be answered by a person, not an AI answering bot, and should be able to receive SMS.

- Prefill from the buyer's profile (decided 26 Oct). When an admin turns warm transfer on and the warm-transfer phone is empty, the form fills it with the program owner's profile phone (user.phone), normalised to E.164 (the monolith already has normalizePhone, used in inc/proxy_phone/proxy_phone.js). The admin can change it before saving. It is a one-time prefill, not a link: if the buyer later changes user.phone, the program's warm-transfer phone stays as saved. A phone that is already filled in (typed by the admin or kept from an earlier switch-on) is never overwritten. If user.phone is empty or not a valid US number, the field stays empty and the admin types it in.

- No separate SMS number (decided 26 Oct). The briefing SMS always goes to the warm-transfer phone. If it isn't delivered, admins see it as sms_status = failed (ISTL-7898).

- "Top-up only" checkbox (off by default): pay the warm-transfer total only from the Top-Up balance, never from the card.

- One warm-transfer phone per program in v1 (see D8 below).

- Current total price and terms shown beside the switch (copy below).

Buyer — AutoMatch program (read-only)

- No warm-transfer controls in the buyer's program form.

- When warm transfer is on for the program: a read-only block "Warm transfer: on" with the current total price, warm-transfer phone, funding choice and the terms (copy below).

- When it is off: nothing is shown.

BE (program schema, provider flag, admin-only write access, settings) and FE (admin program form, admin settings, provider toggle, read-only block in the buyer's program).

#### Technical notes

- Program schema: ispeedtolead-be/modules/autobuy/autobuy.schema.js; create/update handlers: modules/autobuy/autobuy.controller.js.

- Warm-transfer fields are writable only with admin credentials. A buyer's create/update request must not change them (ignore or reject these fields), and a buyer saving other program fields (budget, filters) must not reset them.

- Global settings (price) in the settings collection (same place as other AutoMatch settings). There is no calling-window setting — see "Update 1 Nov" below.

- Provider flag: boolean is_warm_transfer_enabled (default false) in ispeedtolead-be/models/Provider.js; toggle on the admin provider page ispeedtolead-fe/src/app/pages/admin/providers/provider/, same pattern as is_contract_ratio_enabled. The warm-transfer eligibility check reads this flag from the lead's provider.

- Prefill is done in the admin program form (FE) from the owner's profile data; the backend only validates and saves what was submitted.

#### Acceptance criteria

1. An admin can set the total warm-transfer price in AutoMatch settings; the value is saved and used by new sales.

2. In the admin section an admin can turn warm transfer on for a buyer's program, set the phone and check "Top-up only"; after reload the values are shown as saved.

3. The program can't be saved with warm transfer on and no valid US phone. The error is shown next to the field.

4. Turning warm transfer off keeps the phone, so it is prefilled when an admin turns it on again.

5. The buyer's program form has no warm-transfer controls. A buyer API request that tries to change warm-transfer fields does not change them.

6. A buyer who edits other fields of the program (budget, filters) keeps the warm-transfer settings exactly as the admin set them.

7. With warm transfer on, the buyer sees the read-only block with status, current total price, phone, funding choice and terms; with it off, the buyer sees nothing new.

8. Existing programs are not changed: warm transfer is off for all of them after the release.

9. Buyer's profile phone (813) 555-0142, warm-transfer phone empty → when the admin turns warm transfer on, the field shows +18135550142; the admin can edit it before saving.

10. A program that already has a warm-transfer phone keeps it when warm transfer is turned on again, even if user.phone is different.

11. Buyer's profile phone empty or not a valid US number → the field stays empty and saving is blocked until the admin enters a valid number.

12. Changing user.phone after saving doesn't change the program's warm-transfer phone.

13. There is no SMS-number field in the admin form, the buyer block or the program schema.

14. The admin provider page has a "Warm transfer eligible" toggle; after reload it shows the saved value. All existing providers have it off after the release.

15. A lead from a provider with the toggle off is never sold with warm transfer, even if warm transfer is on for the buyer's program.

16. AutoMatch global settings have no provider list or provider select for warm transfer.

#### Possible conflicts

- ISTL-7793 (Ready for Deploy on STG) — rewrites program create/update in modules/autobuy/autobuy.controller.js (target-area guard). The new warm-transfer fields go through the same handlers; build on top of 7793.

#### Copy — based on Ivan's review of 25 Oct, adapted to admin-only control

Shown to the admin beside the switch and to the buyer in the read-only block. Proposed wording for the paid model in ISTL-7895; final copy must match the confirmed commercial terms before release. Use the configured current total in the UI; never hard-code $300.

- Label: "Warm transfers" (admin: "Enable warm transfers").

- Short explanation: "For eligible AutoMatch leads, we call the seller and try to connect them live to your receiving number."

- Price: "Warm-transfer total: 
{configured total} per eligible lead. Includes the lead price." This is the entire total, not an extra {configured total}
on top of the normal lead price.

- Two billing conditions, always visible (not only in a tooltip):

- "If the seller agrees and we attempt the transfer, the full price applies even if you miss the call."

- "If the transfer fails, you keep the lead at its normal AutoMatch price. The difference is returned to your Top-Up balance, including when paid by card."

- Payment: "Warm transfers are paid from your Top-Up balance, then your card." With "Top-up only": "Warm transfers are paid only from your Top-Up balance." Bonus and refund balances are not used. If the total can't be paid, the lead is bought as a normal AutoMatch lead under the usual payment rules.

- Budgets: "Your daily and monthly budgets count the full warm-transfer total."

- Receiving phone: "We'll text you the lead details on this number when we start calling the seller."

- Under a short "How pricing works" disclosure: the total is collected before calling; the lead price can be refunded under the normal rules; the fee for an attempted transfer is not refunded; when conditions don't allow a warm transfer, the lead is a normal AutoMatch sale.

- If an example helps, label it as an example: "$300 total = $120 lead + $180 transfer fee; a failed transfer returns $180 to Top-Up." Never present the example lead price as a fixed tariff.

##### UX acceptance

1. Before saving, an admin can see the total price, that it includes the lead, the missed-buyer-call charge and the Top-Up return rule without leaving the form.

2. Admin and buyer views show the same current tariff and terms.

3. Critical copy is readable on mobile; the admin control is keyboard accessible, has a proper label, and required-field errors appear beside the field. No hover-only tooltips.

4. Validation or save failures don't show the change as saved.

5. This task updates product scope and copy only; it does not turn warm transfer on for any buyer, set production prices or approve the commercial launch.

#### Update 26 Oct (2) — Ivan's decisions on D1–D8

This section wins over earlier notes above.

Calling hours (D5) — replaced by "Update 1 Nov" below. The original decision was a global platform calling window that buyers can't narrow. It was dropped on 1 Nov: calling hours now follow the buyer's AutoConnect hours.

One phone per program in v1 (D8). The program stores a single warm-transfer phone in warm_transfer.phone (string, E.164). Several receiving phones per program stay in the requirements for later, but they are not part of v1: the data model, the dialing strategies (parallel dial, try the next number when the buyer doesn't answer) and the Callr scenario for them go into a separate backlog task with its own estimate. That task also moves the existing warm_transfer.phone into the new structure with a one-time script.

Copy. "The fee for an attempted transfer is not refunded" stays proposed wording only — not approved yet (see the epic).

##### Additional acceptance criteria

1. AutoMatch global settings have no warm-transfer calling-window setting. A warm transfer is started only inside the program owner's AutoConnect hours (Profile → AutoConnect) and the seller's state legal calling hours in the lead's local time; a lead sold outside them is a normal AutoMatch sale with no call (ISTL-7897).

2. The buyer's read-only block and the admin program form show the same calling hours for a program — the program owner's AutoConnect hours (e.g. "9:00 AM – 6:00 PM Eastern Time, Mon–Fri"). The buyer block may point to Profile → AutoConnect to change them; changing the AutoConnect hours changes the hours shown on both sides.

3. The program stores exactly one warm-transfer phone in warm_transfer.phone; the admin form has a single phone field, with no way to add a second number.

#### Update 1 Nov — calling hours = the buyer's AutoConnect hours

This section wins over D5 and the original calling-window notes above. Agreed on 1 Nov, following Oleksii's "deliberate deviations" comment in ISTL-7895.

Why. The existing AutoConnect per-state rules already enforce legal calling hours (federal 8:00–21:00, stricter states, Sundays and holidays). A second, warm-transfer-only window would duplicate them and could disagree with them.

How it works in v1

- There is no global warm-transfer calling window in AutoMatch settings.

- Seller side: the state's legal calling hours in the lead's local time, as AutoConnect does today. A lead with an unknown timezone is never called.

- Buyer side: the program owner's AutoConnect hours narrow the window. They are checked at the sale and again before each dial.

- Buyer without AutoConnect preferences: 8:00–21:00 every day in their profile timezone; without a profile timezone there is no limit on the buyer's side (the seller side still applies).

- The buyer can change their own AutoConnect hours in Profile → AutoConnect, and that changes when warm-transfer calls can come. This is accepted for v1 and replaces "buyers can't narrow it".

- Admin program form and buyer read-only block show the same hours. The admin form reads them via GET /api/v2/user/admin/auto-connect-preferences/:userId (user-service, istl-monorepo #119 (https://github.com/iSpeedToLead/istl-monorepo/pull/119)).

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
To Do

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

- · **батьківський** `ISTL-7895` — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer *(Ready for Release)*
- ✓ **блокує** `ISTL-7793` — AutoMatch: active programs can lose their target area and look "Cancelled" *(Done)*
- ✓ **depend** `ISTL-7954` — Release 18.28.0 *(Ready to test on prod)*

### `ISTL-7895` — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

**батьківський**  |  Epic  |  Ready for Release  |  пріоритет Medium  |  Karmanov.artem0102

#### Context

Buyers want to talk to a motivated seller right away, not just find a lead in their CRM. Warm transfer is a paid add-on to AutoMatch (FPM): when a lead is sold to a program with warm transfer on, our AI caller (Retell) calls the seller and, if the seller agrees, connects them live to the buyer.

A warm-transfer lead has one total price set in the AutoMatch settings (working value $300): the program's normal lead price plus the warm-transfer fee (total − lead price). If the transfer doesn't happen, the buyer keeps the lead at the lead price and the fee goes back to their Top-Up balance. …

### `ISTL-7793` — AutoMatch: active programs can lose their target area and look "Cancelled"

**блокує**  |  Task  |  Done  |  пріоритет Medium  |  Danylo Lozenko  |  резолюція: Done

#### Context

An AutoMatch program needs a target area (states, ZIP codes or top cities) to receive leads, because matching starts with geography. A program without one can never match a lead.

On production today (2026-10-08) there are 26 programs with active: true, a budget and a valid card, but no target area. Nobody tells their owners that anything is wrong. In the AutoMatch list, the card for such a program shows "Cancelled", though the user never cancelled it. …

**Acceptance criteria:**
1. Editing an active program: deselecting the last state does not send an update. The step shows the error above, and the program keeps its previous geo on the BE.

2. Editing a draft program: deselecting the last state still saves as today.

3. Clicking a saved filter with states but no counties sets the program's states to the filter's states, without clearing them.

4. An active program with no states, no ZIP codes and no top_cities shows "Action Required" with the "No target area selected" message and an "Add target area" button that opens the editor.

5. An active program with only counties, or only blank or whitespace entries, is treated the same as in AC 4. …

### `ISTL-7954` — Release 18.28.0

**depend**  |  Task  |  Ready to test on prod  |  пріоритет Medium  |  Oleksii Vasylenko  |  резолюція: Done

STG:

RC analysis report on STG:

Autotest run report on STG:

Go/No-Go Verdict:

PROD:

QA Release report:

Scripts:

Settings:

Notes

- ✨ Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

- Customer impact: Buyers can now get a motivated seller on the phone right after an AutoMatch sale instead of only receiving the lead. Our AI caller reaches the seller and, if they agree, connects them live to the buyer; if the transfer doesn't happen, the buyer keeps the lead at the normal price and the warm-transfer fee is returned.

- ✨ Warm-transfer settings for AutoMatch …

## Development (PRs / branches — Jira dev panel)

- **#119** `MERGED` — [ISTL-7895] Admin route for a buyer's AutoConnect hours
  - https://github.com/iSpeedToLead/istl-monorepo/pull/119  ·  `feature/ISTL-7895/warm-transfer` → `dev`  ·  updated 2026-11-01

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34356` ISTL-7896_AC-23_TC-23.1_FAIL.png — image/png — 57953 B — comment by Karmanov.artem0102 (2026-10-31) #1
- `34354` ISTL-7896_AC-7_TC-7.3_FAIL.png — image/png — 269959 B — comment by Karmanov.artem0102 (2026-10-31) #2
- `34355` ISTL-7896_AC-22_TC-22.1_FAIL.png — image/png — 99402 B — comment by Karmanov.artem0102 (2026-10-31) #3
- `34358` ISTL-7896_AC-9_TC-9.1_FAIL.png — image/png — 160962 B — comment by Karmanov.artem0102 (2026-10-31) #1
- `34357` ISTL-7896_AC-20_TC-20.2_FAIL.png — image/png — 36113 B — comment by Karmanov.artem0102 (2026-10-31) #2
- `34359` ISTL-7896_AC-20_TC-20.3_FAIL.png — image/png — 163413 B — comment by Karmanov.artem0102 (2026-10-31) #3
- `34373` ISTL-7896-final-report.md — text/plain — 17425 B — comment by Anna Kurkotova (2026-11-02) #1

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-11-02)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price, mark which providers are eligible, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price, mark which providers are eligible, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 
- **description** edited by Sergey Maystrenko *(2026-10-29)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price, mark which providers are eligible, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price, mark which providers are eligible, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 
- **description** edited by Sergey Maystrenko *(2026-10-29)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 Oct (Ser
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price, mark which providers are eligible, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 Oct (Ser
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 Oct (Ser
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 Oct (Ser
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 Oct (Ser
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 Oct (Ser
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 Oct (Ser
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and buyers need to turn the option on for a program. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

h2. Scope

*Admin (AutoM
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and turn warm transfer on for specific buyer programs. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

*Change on 26 Oct (Ser
- **description** edited by Sergey Maystrenko *(2026-10-26)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and buyers need to turn the option on for a program. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

h2. Scope

*Admin (AutoM
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and buyers need to turn the option on for a program. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

h2. Scope

*Admin (AutoM
- **description** edited by Ivan Rieka *(2026-10-25)*
  - before: h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and buyers need to turn the option on for a program. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

h2. Scope

*Admin (AutoM
  - after:  h2. Context

Before a lead can be sold with warm transfer, admins need to set the price and the eligible providers, and buyers need to turn the option on for a program. Part of [ISTL-7895|https://ispeedtolead.atlassian.net/browse/ISTL-7895] — see the epic for the full flow.

h2. Scope

*Admin (AutoM
- 👤 assignee changed 8× — latest Sergey Maystrenko → **Karmanov.artem0102** by Karmanov.artem0102 *(2026-11-02)*

_Status: 13 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7897`
- `ISTL-7898`

## Comments (chronological, full — raw)

- **Karmanov.artem0102** *(2026-10-31)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) Oleksii Tupota (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Aa19939f2-f16b-46a8-a393-10065ec16296) 

1. Окно публикации может не совпасть с окном звонков. Если лид продаётся вне окна звонков, он уходит без warm transfer: по обычной цене и без звонка. Есть два нюанса:

- Часовые пояса разные. Публикация считается по времени штата лида, а звонки — по часам AutoConnect покупателя в его часовом поясе плюс правила штата продавца. Даже одинаковые цифры («10–19») на деле дадут разные окна, например покупатель в Калифорнии и лид в Нью-Йорке.

- Пропуск молчаливый. Покупатель не узнаёт, что лид пришёл без звонка. Видна только пометка в заказе outcome: 'skipped', reason: 'outside_calling_window'.

1. Админ и покупатель видят разные часы для одной и той же программы.

- Админ (ⓘ в форме программы) всегда видит захардкоженный текст: «8:00 AM – 9:00 PM in the buyer's time zone (AutoConnect default)». FE не передаёт в форму реальные часы покупателя ([callingHours] не прокинут).

- Покупатель видит свои настоящие часы AutoConnect. На нашем тестовом это «9:00 AM – 6:00 PM ET, Mon–Fri». Рядом подсказка «Change them in Profile → AutoConnect».

Из этого следуют две проблемы:

- Текст у админа неверный. Реально звонить будут в 9–18, а админ видит 8–21.

- Покупатель может сам менять окно, просто правя свои часы AutoConnect. По AC 23 менять его он не должен. При этом по задумке разработчика его часы AutoConnect и есть окно звонков, поэтому подсказка логична для реализации, но противоречит AC.

1. Окна звонков как настройки нет.

- Админ не может задать глобальное окно (AC 22).

- Показывать в формах нечего (AC 23).

Реальное окно складывается из правил штата в AutoConnect и часов покупателя. Админ ни на то, ни на другое не влияет.

Пункты 2 и 3 растут из одного корня: глобальной настройки нет, вот FE и подставил заглушку. Если сделать настройку окна, пункт 2 почти наверняка решится вместе с ней. Пункт 1 решается отдельно: либо окна совпадают по смыслу (окно звонков ⊇ окна публикации), либо лиды вне окна звонков откладываются до его открытия.

Скриншоты:

Админ — форма программы «AutoMatch #2», ⓘ: часы захардкожены «8:00 AM – 9:00 PM… (AutoConnect default)».

Покупатель — та же программа «AutoMatch #2»: «9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours)… Change them in Profile → AutoConnect».

Глобальные настройки AutoMatch → Warm transfer: есть только «Price», окна звонков нет.
- **Karmanov.artem0102** *(2026-10-31)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) Oleksii Tupota (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Aa19939f2-f16b-46a8-a393-10065ec16296) 

Кроме окна звонков (комментарий выше) остались ещё 3 бага.

1. Телефон из профиля не подставляется (AC 9)

- Ожидалось: админ включает «Enable warm transfers», и поле «Receiving phone» само заполняется телефоном покупателя из профиля (у тестового покупателя это +14774347377).

- Фактически: поле остаётся пустым, номер приходится вводить вручную.

- Причина: админский запрос программы GET /api/subscriptions/id/:id отдаёт вместо телефона владельца слово "locked". Это общая маскировка персональных данных (middlewear/lockUserInResponse.js) для всех, у кого есть право users_list. FE не может превратить «locked» в номер и оставляет поле пустым. На скрине это видно по строке «User: ColdOrFire ariant (locked)».

- Итог: у полноценного админа автоподстановка не сработает никогда.

1. Форма показывает телефон, которого нет в базе (AC 20)

- Шаги: у программы сохранён телефон +18135550142 → включить warm transfer → ввести другой номер (205) 555-0144 → выключить warm transfer → Save.

- Фактически: появляется «AutoMatch updated», в поле стоит новый номер +12055550144. Но при выключении FE не отправляет телефон на сервер, и в базе остался старый +18135550142.

- Итог: админ думает, что сохранил новый номер. Правду видно только после перезагрузки страницы.

1. Частичное сохранение, о котором админ не знает (AC 20)

- Шаги: в форме программы изменить обычное поле (например, включить «Phone Number Verified») и одновременно включить warm transfer с телефоном, который сервер отклонит (у нас это был телефон, который уже стоит на другой программе этого покупателя) → Save.

- Фактически: форма сохраняется двумя запросами подряд. Первый (обычные поля) проходит, второй (warm transfer) падает. Админ видит только ошибку «Another warm-transfer program of this buyer already uses this phone.» и думает, что ничего не сохранилось. А «Phone Number Verified» уже записан в базу: после перезагрузки он включён.

- Так же в другом прогоне при ошибке warm transfer молча сохранился «Daily budget».

Скриншоты:

Баг 1 — включён «Enable warm transfers», поле «Receiving phone» пустое; ниже видно «User: ColdOrFire ariant (locked)».

Баг 2 — после Save (warm transfer выключен) в поле стоит новый номер +12055550144, а в базе остался старый +18135550142.

Баг 3 — админ видит только ошибку warm transfer, хотя «Phone Number Verified» (включён слева) уже сохранён в базу.
- **Karmanov.artem0102** *(2026-10-31)*: Почему каждый из 7 FAIL — это FAIL. Номера AC ниже даны так, как в описании тикета. В двух комментариях выше я использовал внутреннюю нумерацию: «AC 20» = UX acceptance 4, «AC 22» = Additional acceptance criteria 1, «AC 23» = Additional acceptance criteria 2.

FAIL 1 (TC 22.1) — нет настройки окна звонков

Требование (Update 26 Oct (2) → Additional acceptance criteria 1):

An admin can set the global warm-transfer calling window; it is saved and used by new sales (

ISTL-7897
Ready to test on prod

).

И там же, в решении D5:

A global admin setting in AutoMatch settings: the warm-transfer calling window (start / end hour).

Почему FAIL: в глобальных настройках AutoMatch в блоке «Warm transfer» есть только поле «Price». Окна звонков нет ни в интерфейсе, ни в базе, ни в API. Когда можно звонить, решает сервис AutoConnect по правилам штата и часам самого покупателя, админ на это не влияет.

FAIL 2 (TC 23.1) — админ видит не текущее окно, а заглушку

Требование (Additional acceptance criteria 2):

The buyer's read-only block and the admin program form show the current calling window; buyers have no control to change it.

И в D5:

The admin form shows the window next to the price.

Почему FAIL: в форме программы часы есть только внутри ⓘ, и там всегда один и тот же зашитый текст «8:00 AM – 9:00 PM in the buyer's time zone (AutoConnect default)» для любой программы. Реальное окно бывает другим (у нашей тестовой программы 9:00–18:00), а админ об этом не узнает. Рядом с ценой окна нет.

FAIL 3 (TC 7.3) — покупатель видит свои часы и предложение их поменять

Требование (Additional acceptance criteria 2):

The buyer's read-only block and the admin program form show the current calling window; buyers have no control to change it.

И в D5:

Buyers can't narrow it in v1

Почему FAIL: в блоке покупателя показаны его собственные часы AutoConnect («9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours)») и подсказка «Change them in Profile → AutoConnect». Значит, покупатель может сам сузить окно звонков через профиль, а требования это запрещают. Остальное в блоке (статус, цена, телефон, способ оплаты, условия) в порядке.

FAIL 4 (TC 18.1) — у админа и покупателя разные часы для одной программы

Требование (UX acceptance 2):

Admin and buyer views show the same current tariff and terms.

Почему FAIL: для одной и той же программы «AutoMatch #2» админ видит 8:00–21:00, а покупатель 9:00–18:00 ET. Цена и остальные условия совпадают, расходятся только часы звонков.

FAIL 5 (TC 9.1) — телефон из профиля не подставляется

Требование (AC 9):

Buyer's profile phone (813) 555-0142, warm-transfer phone empty → when the admin turns warm transfer on, the field shows +18135550142; the admin can edit it before saving.

И в Scope:

When an admin turns warm transfer on and the warm-transfer phone is empty, the form fills it with the program owner's profile phone (user.phone), normalised to E.164

Почему FAIL: у тестового покупателя в профиле валидный номер +14774347377, поле телефона в программе пустое. Админ включает warm transfer, а поле так и остаётся пустым. Причина: сервер отдаёт админу вместо телефона владельца слово «locked», и форме нечего подставить.

FAIL 6 (TC 20.2) — форма показывает как сохранённый телефон, которого нет в базе

Требование (UX acceptance 4):

Validation or save failures don't show the change as saved.

Почему FAIL: админ меняет телефон и в том же сохранении выключает warm transfer. Новый номер на сервер не уходит, в базе остаётся старый. Само сохранение старого номера при выключении соответствует AC 4: «Turning warm transfer off keeps the phone, so it is prefilled when an admin turns it on again.» Но форма пишет «AutoMatch updated» и показывает новый номер, то есть выдаёт несохранённое изменение за сохранённое.

FAIL 7 (TC 20.3) — после ошибки форма не показывает, что часть изменений уже сохранилась

Требование (UX acceptance 4):

Validation or save failures don't show the change as saved.

Почему FAIL: форма сохраняется двумя запросами: сначала обычные поля, потом warm transfer. Если warm transfer падает с ошибкой, админ видит только ошибку и думает, что ничего не сохранилось. А обычные поля (например, «Phone Number Verified») уже записаны в базу. Буквально UX acceptance 4 говорит про обратный случай (ошибку нельзя показывать как успех), поэтому здесь FAIL по смыслу требования: после ошибки форма должна честно показывать, что сохранилось, а что нет. Если команда считает это допустимым, можно перевести в улучшение.
- **Karmanov.artem0102** *(2026-11-01)*: Ретест после фиксов (dev, 1 ноября)

Итог по 58 тест-кейсам: 54 PASS, 3 FAIL (ждут решения по AC), 1 проверен только по коду (UX acceptance 5 — задача ничего не включает сама, вживую это не проверить).

Исправлено и проверено на dev:

- Телефон из профиля (AC 9). При включении warm transfer форма запрашивает реальный номер владельца и подставляет его в поле. Если телефон уже сохранён, он не перезаписывается (AC 10). Если номер в профиле невалидный, поле остаётся пустым и сохранить нельзя (AC 11).

- Телефон и выключение в одном сохранении (UX acceptance 4). Новый номер сохраняется, в форме и в базе одно и то же значение.

- Частичное сохранение (UX acceptance 4). Сначала сохраняется warm transfer. Если он падает, остальные поля не сохраняются. Если warm transfer сохранился, а остальная форма нет, админ видит сообщение «Warm transfer settings were saved, but the other program fields were not: …».

- Одинаковые часы у админа и покупателя (UX acceptance 2). Обе стороны показывают часы AutoConnect владельца программы, например «9:00 AM – 6:00 PM Eastern Time, Mon–Fri».

Регрессия чистая: включение и выключение warm transfer, «Top-up only», сохранение только обычных полей не трогает warm transfer, target area и статус программы не меняются, ошибки валидации телефона на месте.

Ждут решения  Sergey Maystrenko (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=5b48ac4c6185bd2c25581ea3) — 3 FAIL, все про окно звонков:

- TC 22.1 — в глобальных настройках AutoMatch нет окна звонков (Additional acceptance criteria 1: «An admin can set the global warm-transfer calling window; it is saved and used by new sales»).

- TC 23.1 — в форме программы у админа показаны часы AutoConnect покупателя, а не глобальное окно (Additional acceptance criteria 2: «The buyer's read-only block and the admin program form show the current calling window»).

- TC 7.3 — покупатель видит свои часы AutoConnect и может поменять их в профиле (Additional acceptance criteria 2: «buyers have no control to change it»; D5: «Buyers can't narrow it in v1»).

Поведение на dev совпадает с договорённостью от 1 ноября (окно звонков = часы AutoConnect покупателя, см. комментарий Oleksii в ISTL-7895), но Additional acceptance criteria 1–2 и D5 в описании тикета не переписаны.

Варианты:

1. Переписать AC под договорённость — эти три FAIL станут PASS, доработка не нужна.

2. Оставить AC как есть — нужно сделать глобальное окно звонков в настройках и запретить покупателю его менять.

Ещё один вопрос к Sergey Maystrenko (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=5b48ac4c6185bd2c25581ea3)  (на итог не влияет): лид, проданный вне окна звонков, уходит без warm transfer — по обычной цене и без звонка, а покупатель об этом не узнаёт. Видна только пометка в заказе skipped / outside_calling_window. Это допустимо для v1?
- **Anna Kurkotova** *(2026-11-02)*: ISTL-7896-final-report.md
- **Sergey Maystrenko** *(2026-11-02)*: Karmanov.artem0102 (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=6202276fe5caff0070e21439) переписав аксептанси

Ещё один вопрос к Sergey Maystrenko (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=5b48ac4c6185bd2c25581ea3)  (на итог не влияет): лид, проданный вне окна звонков, уходит без warm transfer — по обычной цене и без звонка, а покупатель об этом не узнаёт. Видна только пометка в заказе skipped / outside_calling_window. Это допустимо для v1?

Хай буде

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 6/6
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 1 PR(s), 0 branch(es)
- [x] Related tickets fetched — 3/3 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 41 events, 9 content edit(s), 8 assignee move(s), 0 reopen(s), 13 status toggles
- [x] Attachments listed — 7 (downloaded after the parse)
- [x] Attachment context map — 7/7 referenced in ticket text
- [x] attachments/INDEX.md written — 7 entries, 6 caption(s) preserved
- [x] attachments/manifest.tsv written — 7 row(s)
- [x] Informal mention scan — 2 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — 8 change(s) vs the previous fetch
