---
ticket: ISTL-7689
type: Task
generated: 2026-10-15T10:12:11+00:00
source: jira-fetch.sh
schema: 1
layer: 4
section: machine
---

# ISTL-7689 — Allow Owner, Admin and Buyer to refund any lead bought under the company

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7689

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Natalia Dirieieva
**Created:** 2026-09-28  |  **Updated:** 2026-10-15  |  **Labels:** Reopen

## Description

Problem

In a company (Business) profile, the Owner, Admin and Buyer roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought themselves. If a teammate bought the lead, the user can see it and work it but can't refund it. They have to find the original buyer or contact Support.

This has already produced several support requests. Teams split lead work between members, so the person who finds a bad lead is often not the person who bought it. When the buyer is away, busy or has left the team, the refund waits and can run past the refund window.

Solution

Leads bought under a company profile belong to the company, not to the team member who bought them. In a company profile, anyone with a lead-buying role can refund any company lead they can see in MyCRM, whoever bought it.

- Roles that can refund: Owner, Admin, Buyer, the same roles that can buy leads.

- Roles that can't refund: Observer. No change: Observers can't buy and can't refund.

- Which leads: any lead bought under the company profile, whichever team member bought it. This includes leads bought by a member who has since been removed from the company. Those leads stay with the company and stay refundable.

- How a refund is started: through the I need help from the support team button in the Lead details modal. Today it's shown only to the team member who bought the lead. Other Admins/Buyers can open the lead but don't see the button, so they can't request a refund. It must be shown to every Owner, Admin and Buyer on every company lead eligible for refund, in both places it appears:

- the modal header (top right)

- the Support center section at the bottom of the Info tab

- Refund rules stay the same: the refund window, eligibility checks, refund reasons, "already refunded" handling and where the money goes all work exactly as they do today when the buyer refunds their own lead. The only change is who can start the refund.

- Refund attribution: a refund on a company-profile lead is always attributed to the company, not to the individual team member, so Support can see the refund came from the company. It is the same whoever requested the refund (Owner, Admin or Buyer). The attribution shows:

- the company name

- the Owner's email

- Where the attribution appears:

- Support refund ticket: yes. This is the primary place.

- Refund emails: yes.

- MyCRM lead card: no. The card shows the refund status as it does today.

- Message shown right after submitting the support request: no change. It stays as it is today.

- Refund email recipients: the email goes to both the team member who requested the refund and the Owner. If the Owner requested it, the Owner gets a single email. The team member who originally bought the lead doesn't get the email, unless they are the requester or the Owner.

Scope: company (Business) profiles only, meaning the profile a user reaches through Switch profile (e.g. N_Test · owner · Business).

Out of scope

- Personal profiles. Refunds for leads bought under a user's personal profile stay limited to that user.

- Changes to the refund window, amounts, eligibility rules or refund reasons.

- Changes to role permissions other than refunds, such as buying, inviting or deleting team members.

- A new UI for refund history or audit logs.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned BE
Vladimir Timonin

### Story point estimate
3.0

### Assigned FE
Ilya Bielov

### Acceptance criteria
Permissions

- In a company profile, a user with the Owner role can refund a lead bought by an Admin or Buyer of the same company.

- In a company profile, a user with the Admin role can refund a lead bought by the Owner, another Admin or a Buyer of the same company.

- In a company profile, a user with the Buyer role can refund a lead bought by the Owner, an Admin or another Buyer of the same company.

- A user with the Observer role can't see or use the refund action on any company lead.

Lead details buttons

- In a company profile, both I need help from the support team buttons in Lead details (the modal header and Info tab → Support center) are shown to users with the Owner, Admin and Buyer roles on every company lead, including leads bought by a teammate or by a removed member.

- Clicking either button as a non-purchasing Owner/Admin/Buyer opens the same support/refund flow the purchaser gets today, and lets them submit a refund request.

Refund behavior

- Refunding a teammate's lead produces the same result as the original buyer refunding it: same amount, credited to the same place, and the lead status updates in MyCRM for everyone in the company.

- If two team members request a refund for the same lead at the same time, only one refund goes through. The other user gets the standard Refunded message and cannot open the Details button.

Attribution & notifications

- The Support refund ticket for a company-profile lead shows the refund was issued by the company, with the company name and the Owner's email.

- Refund emails for a company-profile lead show the company name and the Owner's email.

- If the toggle Send duplicate to email is on, refund email is sent to both the team member who requested the refund and the Owner.

- When the Owner is the requester, only one email is sent.

- The team member who originally bought the lead doesn't get the refund email, unless they are the requester or the Owner.

- The company name and Owner email shown are identical whether the refund was requested by the Owner, an Admin or a Buyer.

- The Owner email shown is the company's current Owner at the time of the refund.

- The MyCRM lead card and the message shown right after clicking Refund don't show the company name or Owner email. Both display as today.


## Development (PRs / branches — Jira dev panel)

- **#895** `MERGED` — [ISTL-7689] feat(refunds): let company Owner, Admin and Buyer refund company leads
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/895  ·  `feature/ISTL-7689-allow-owner-admin-buyer-refund` → `dev`  ·  updated 2026-10-07
- **#917** `MERGED` — ISTL-7689 - Allow Owner, Admin and Buyer to refund any lead bought under the company
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/917  ·  `feature/ISTL-7689/allow-teammates-to-refund-leads-under-company` → `dev`  ·  updated 2026-10-15
- **#894** `MERGED` — Feature/istl 7689/allow teammates to refund leads under company
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/894  ·  `feature/ISTL-7689/allow-teammates-to-refund-leads-under-company` → `dev`  ·  updated 2026-10-05
- branch `feature/ISTL-7689-allow-owner-admin-buyer-refund` — iSpeedToLead/ispeedtolead-fe
- branch `feature/ISTL-7689/allow-teammates-to-refund-leads-under-company` — iSpeedToLead/ispeedtolead-be

## Attachments (download: `scripts/jira/jira-attachments.sh ISTL-7689`; context+captions: `attachments/INDEX.md`)

- `33929` image-20260928-061822.png — image/png — 96564 B — Acceptance criteria #1
- `33928` image-20260928-062651.png — image/png — 16112 B — Acceptance criteria #2
- `33926` image-20260928-065221.png — image/png — 22489 B — Acceptance criteria #3
- `33927` image-20260928-063623.png — image/png — 8329 B — Acceptance criteria #4
- `34120` image-20261013-114905.png — image/png — 316143 B — comment by Oleksii Vasylenko (2026-10-13) #1
- `34119` image-20261013-115333.png — image/png — 182848 B — comment by Oleksii Vasylenko (2026-10-13) #2
- `34070` ISTL-7689-FE-IMPACT.md — application/octet-stream — 11667 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **Acceptance criteria** edited by Natalia Dirieieva *(2026-09-28)*
  - before: *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
  - after:  *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-09-28)*
  - before: *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
  - after:  *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-09-28)*
  - before: *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
  - after:  *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-09-28)*
  - before: *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
  - after:  *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-09-28)*
  - before: *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
  - after:  *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
- **description** edited by Natalia Dirieieva *(2026-09-28)*
  - before: h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
  - after:  h3. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
- **description** edited by Natalia Dirieieva *(2026-09-28)*
  - before: h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
  - after:  h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-09-28)*
  - before: *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
  - after:  *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-09-28)*
  - before: *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
  - after:  *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
- **Acceptance criteria** edited by Natalia Dirieieva *(2026-09-28)*
  - after:  *Permissions*

* In a company profile, a user with the {{Owner}} role can refund a lead bought by an {{Admin}} or {{Buyer}} of the same company.
* In a company profile, a user with the {{Admin}} role can refund a lead bought by the {{Owner}}, another {{Admin}} or a {{Buyer}} of the same company.
* I
- **description** edited by Natalia Dirieieva *(2026-09-28)*
  - before: h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
  - after:  h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
- **description** edited by Natalia Dirieieva *(2026-09-28)*
  - before: h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
  - after:  h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
- **description** edited by Natalia Dirieieva *(2026-09-28)*
  - before: h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
  - after:  h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
- **description** edited by Natalia Dirieieva *(2026-09-28)*
  - after:  h2. Problem

In a company (Business) profile, the {{Owner}}, {{Admin}} and {{Buyer}} roles can all buy leads, and each of them sees every lead the company has bought in MyCRM, including leads another team member bought. Refunds don't follow the same rule. A user can only refund a lead they bought th
- 👤 assignee changed 9× — latest Vladimir Timonin → **Ilya Bielov** by Vladimir Timonin *(2026-10-15)*

_Status: 18 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Natalia Dirieieva** *(2026-09-28)*: - If a company has been deleted by an Admin, then support issue should display the owner’s name
- **Natalia Dirieieva** *(2026-09-28)*: - When admin clicks on support ticket, they should see the company’s name and the owner’s email.

- The company’s name should be displayed inside the ticket’s issue.
- **Natalia Dirieieva** *(2026-09-28)*: - Any company user should be able to see tickets created by their teammates.
- **Natalia Dirieieva** *(2026-09-28)*: - Log the user created the support issue
- **Vladimir Timonin** *(2026-10-02)*: FE handoff — 

ISTL-7689
FE In progress

(BE is done on branch feature/ISTL-7689/allow-teammates-to-refund-leads-under-company)

Updated 2026-10-05 after code review — what changed for FE:

- §3: GET /issues/unviewed-by-messages and GET /issue_messages/unviewed (unread support replies) are no longer widened by ?company — they count the caller's own tickets only. GET /issues/unviewed still includes company tickets.

- §4: a teammate no longer gets an unread badge for a company ticket at all (before, they got one they could never clear).

- §2: when support deletes a refund ticket that is still pending, the order is released (order.issue = null, no refund status), so the refund button comes back.

- "Not needed on FE": for a company refund, the requester now always gets the new-ticket email; the "send a copy to my email" checkbox has no effect there.

How the BE models it (read first)

A lead bought under a company is stored with order.user = company Owner, order.user_from_company = the member who bought it, order.company = company. A refund ticket for such a lead is also stored on the Owner: issue.user = Owner, issue.company = company (set by the server). This is why the refund button today only shows for the Owner — user._id === order.user._id is true only for them. The Admin or Buyer who bought the lead never sees it.

1. Who sees "I need help from the support team"

In company context (userStore.company is set), show it when:

order.company?._id === activeCompany._id && ['owner', 'admin', 'buyer'].includes(userStore.getCompanyRole()).

Observer — never. Personal profile — unchanged (user._id === order.user._id). order.company already comes populated in GET /orders/all and GET /orders/id/:id. If the company was deleted it comes back null, so only the Owner (via the personal rule) can refund — BE does the same.

Places that use the current rule:

- core/services/refund-request.service.ts → isRefundable (:29) and isSoldOutByUser (:78). Both are read by canRequestRefund, the MyCRM row menu (my-leads.component.html :635, :646, :656) and the order drawer (order-edit.component.ts :169, :178, :184, :874 — header button + Support center on the Info tab). Changing these two methods should cover every entry point. isSoldOutByUser needs the same company rule, otherwise teammates get the wrong restriction text on bought-out leads.

- shared/components/jv-status/jv-status-dead-modal/jv-status-dead-modal.component.ts → canRequestRefund (:87) excludes role === 'buyer'. That goes against the ticket: Buyer must be allowed. It should exclude observer instead.

2. POST /issues — send company

For a refund of a company lead, add company: <active company id> to the body (alongside entity_name: 'orders', is_refund: true, entity_id, …). Without it the BE treats the request as personal and answers 403 to anyone but the Owner. With it, the BE checks the member's role (owner/admin/buyer) and that order.company matches. The same applies to the order picker on the issue-create page, if it can create a refund for a company lead.

The refund rules (21 days, bonus-only, locked) and the post-submit message are unchanged.

New: one refund ticket per order. BE now answers 409 {{

{ message: 'A refund has already been requested for this lead' }
}} when the order already has a refund ticket (requested, approved, or denied through a ticket) or is already refunded. This mirrors what the FE already does (hasOpenTicket, and a denied refund reopens order.issue); now two teammates on a stale MyCRM view can't open a second ticket either. A refund denied without a ticket (order.issue empty) can still be requested again, as today. Please show that message, and refresh the order so the button changes to "Go To Ticket".

Deleted tickets: if support deletes a refund ticket that is still pending, the BE releases the order (order.issue becomes null, refund_status empty), so the order is refundable again and the button should go back to "I need help from the support team" after a refresh. A ticket deleted after the refund was approved or denied does not reopen anything: the decision stays on the order.

3. Teammates see company tickets

Add ?company=<active company id> to these calls while in company context:

- GET /issues/all, GET /issues/id/:id, GET /issues/unviewed

- GET /issue_messages/all

With it, a member (Observers included) gets their own tickets plus the tickets opened under the company, including those opened by teammates. The Owner's personal tickets are never included. Without it, the user sees only their own tickets, as today. So it is safe to always send ?company in company context: the user's own non-refund tickets (technical, billing, …) stay in the list and still open. This also fixes "Go To Ticket" from a company order, which returns 403 for teammates today.

Unread support replies are not widened: GET /issues/unviewed-by-messages and GET /issue_messages/unviewed count only the caller's own tickets, with or without ?company (sending it is harmless). Only the ticket's user marks support replies as read — for a company ticket that is the Owner — so counting company tickets for a teammate would give them a badge they could never clear. The Owner keeps seeing and clearing the badges of company tickets, as they are theirs.

Sockets: realtime events (issue_messages/new, /read) still go to the Owner's room only, so teammates see new messages after a refresh or poll, not live.

4. Replying in a company ticket

Owner, Admin and Buyer can reply in a ticket opened under the company. Send company: <active company id> in the POST /issue_messages body. The message is stored with user = the teammate, so show its author by message.user, not as "you". Observers and non-members get 403, so hide the reply box for Observers. Without company, a teammate gets 403. The Owner's personal tickets (no issue.company) stay reply-only for the Owner.

Marking support replies as read happens only when the Owner opens the ticket. Teammates have no unread badge for company tickets (see §3), so there is nothing for them to clear.

5. Admin side

GET /issues/all and GET /issues/id/:id now return company_attribution on every issue: null for a personal ticket, otherwise {{

{ company_name, owner_email }
}} (company_name falls back to the Owner's name if the company was deleted). Please show it in the admin issue list and the issue view (comment 36741). issue.company is also returned (an id). company_name is free text typed by the user and comes back unescaped in JSON — render it as text (normal Angular interpolation), never via innerHTML.

The same company name + Owner email are already added by BE to the new-issue email and to the first comment of the Zendesk ticket.

Not needed on FE: emails (BE: for a company refund both the requester and the Owner always get the new-ticket email, so the "send a copy to my email" checkbox has no effect there — it can stay, or be hidden for company refunds; personal tickets still honour it), the create log (BE), autorefund (BE, counted on the Owner).
- **Oleksii Vasylenko** *(2026-10-13)*: Ilya Bielov (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3Acb57b75a-8b6f-4605-9075-12552dc9144c) Vladimir Timonin (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3A3f65ff4e-dbf3-4795-94d6-64bd9eb67911) 

[Bug · Minor] Picker на Create Ticket пропонує тіммейтам personal-ліди Owner → refund падає з 403

Кроки:

1. Owner купує лід з особистого профілю (менше 21 дня тому, оплата money-балансом / карткою).

2. Залогінитись як Buyer або Admin цієї ж компанії → Switch profile → компанія.

3. Create Ticket → Lead Refund → відкрити вибір ліда.

4. Вибрати personal-лід Owner → Create Ticket.

Очікувано: у picker лише ліди, куплені під активною компанією. Так і заявлено у FE-IMPACT: «the Create Ticket picker lists the company orders in company context». Фактично: у списку є personal-ліди Owner. Якщо вибрати такий лід, з'являється тогл Send duplicate to email, а сабміт падає з помилкою You have no credentials for this actions (403).

Причина:

- FE: orders.feature.ts → refundOrderFilters() шле GET /orders/all?company=<id> без user.

- BE: controllers/orders.js:867-872 підміняє юзера на Owner і фільтрує лише user = Owner, без умови на order.company, тому повертаються й personal-ордери Owner. На деві GET /orders/all?company=… повернув 380 з 380 ордерів з company: null.

Пропозиція: на FE фільтрувати picker за order.company === activeCompany._id — те саме правило, що в companyForRefund. Альтернатива на BE — явний фільтр за order.company для цього запиту. Якщо змінити загальний scope ?company на BE, це вплине й на MyCRM, де тіммейти зараз бачать personal-ліди Owner.

[Bug · Major] Відповідь support у company refund-тікеті приходить email-ом лише Owner, а не тіммейту, який запросив refund Фікс: BE

Кроки:

1. Buyer запитує refund company-ліда, тікет створено.

2. Support відповідає в тікеті.

Очікувано: лист з відповіддю отримують і requester, і Owner. В описі тікета: «the email goes to both the team member who requested the refund and the Owner». Фактично: лист отримує лише Owner, Buyer — нічого. Тіммейти також не мають unread badge і live-подій по company-тікетах, тож requester ніяк не дізнається про відповідь.

Причина: mails/issue.js → sendReply() (≈ р.147, 180) шле лист на issueMessage.issue_creator, а для company-тікета це issue.user, тобто Owner. Requester у тікеті не зберігається: user_from_company пишеться лише в запис logs. Крім того, sendReply нічого не надсилає, якщо send_dublicate_to_email = false. FE для company refund завжди шле true, але прямий API-виклик з false вимикає лист і для Owner.

Пропозиція: зберігати requester у тікеті (наприклад, issue.user_from_company) і в sendReply слати лист і requester, і Owner, як це тепер робить sendNewIssue. Те саме питання стосується інших сповіщень про рішення по refund.

[Improvement · Minor] Support не бачить, хто з команди написав повідомлення в company-тікеті Фікс: FE

Кроки: тіммейт (Admin/Buyer) і Owner відповідають у company-тікеті → Support відкриває тікет в адмінці. Очікувано: support розрізняє, хто з команди написав кожне повідомлення. Фактично: в адмінці («Chat with ») усі повідомлення компанії виглядають як повідомлення Owner, без імен авторів.

Причина: issue-view-messenger.store.ts → authorLabel() повертає null, якщо companyId() порожній. companyId береться з активної компанії того, хто переглядає, а в support її немає. BE додає рядок teammate: <ім'я> (<email>) лише в коментар Zendesk.

Пропозиція: для адмінів показувати автора, якщо message.user._id !== issue.user._id.

Owner отримує некоректний лист «Your ticket has received a reply», коли в company-тікеті пишуть Owner або тіммейти Фікс: BE (Zendesk-інтеграція) + налаштування тригера / шаблону в Zendesk

Кроки:

1. Buyer створює company refund-тікет. Тікет експортується в Zendesk.

2. Owner (або Admin / Buyer) пише повідомлення в тікеті на платформі.

3. Перевірити пошту Owner.

Очікувано: лист «Your ticket has received a reply» приходить лише на відповідь support. Він має коректну верстку і правильного автора. Фактично (тікет 162023, лист від support@ispeedtoleadhelp.zendesk.com, тема «ISpeedToLead Support Ticket 162023 update»):

- Owner отримує лист «Hi Robbie, Thanks for reaching out. Your ticket has received a reply», а «відповіддю» в ньому є власне повідомлення Owner («Owner», автор Robbie Schimmel, 13:44). Листи приходять і на наступні повідомлення команди (13:52 і далі).

- Верстка зламана: аватар накладається на ім'я автора, дату й текст повідомлення.

- У листі з dev-тікета посилання веде на prod: https://app.ispeedtolead.com/issues.

Причина: у PR змінено modules/zendesk/zendesk.service.js. Для не-адмінських повідомлень author_id коментаря тепер дорівнює issue_creator.zendesk_id, тобто Owner. Раніше це був message.user.zendesk_id. Тому кожне повідомлення команди в Zendesk стає публічним коментарем від імені requester (Owner), і тригер Zendesk розсилає Owner сповіщення «received a reply». Для повідомлень тіммейтів автором у листі також буде Owner, хоча писав інший член команди. Рядок teammate: … є лише в тілі коментаря. Верстку аватара і текст / посилання формує шаблон Zendesk, а не код платформи.
- **Vladimir Timonin** *(2026-10-14)*: Oleksii Vasylenko (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=712020%3A5a6c6d21-91a9-4e4d-910e-965c3a61dd52), що зроблено на BE за вашим коментарем 37118 і за зауваженнями рев'ю коду. Усе в PR #917 (гілка feature/ISTL-7689/allow-teammates-to-refund-leads-under-company → dev). PR ще не змерджено — перевіряти після мержу та викатки на dev.

Що зроблено на BE

За коментарем 37118

1. Picker на Create Ticket (5c9acebc, c72c5501). GET /orders/all?for_refund=true у company-контексті повертає лише ордери активної компанії — personal-лідів Owner там більше немає. І лише ролям, яким дозволено refund (Owner / Admin / Buyer, право purchase); Observer отримує порожній список.

Заодно виправлено дзеркальний випадок: у personal-профілі Buyer бачив company-ліди, які купив сам, і теж отримував 403 — тепер там лише його власні ордери. MyCRM (запит без for_refund) не змінювався.

2. Відповідь support приходить і requester'у (2d7d746c, 08586206, 93bcf52c). Тікет тепер зберігає, хто його відкрив (issue.user_from_company; ставить лише сервер, змінити через API не можна).

3. Відповідь з адмінки платформи — лист і requester'у, і Owner (один лист, якщо це одна людина).

4. Відповідь, написана в Zendesk, — наш лист requester'у; Owner отримує лист від Zendesk, як і раніше.

5. Для company-тікетів галочка «Send duplicate to email» на ці листи не впливає.

6. Requester, якого видалили з компанії, листів не отримує.

7. CSAT і лист про зміну балансу лишаються лише для Owner.

8. Для перевірки потрібні нові тікети: у тікетах, створених на dev раніше, requester не збережений.

9. Автор повідомлень у Zendesk (6f95d05e). Автором коментарів команди лишається Owner — requester тікета, через якого refund атрибутується компанії, як вимагає опис тікета. Справжній автор вказаний першим рядком кожного коментаря (teammate: Ім'я (email)), а хто відкрив тікет — новим рядком Opened by: Ім'я (email) у першому коментарі.

Листи «Your ticket has received a reply» надсилає тригер Zendesk; на власні повідомлення Owner такий лист приходив і до цієї задачі. Це налаштування для адміністратора Zendesk, не BE. Верстка листа й посилання на prod — шаблон Zendesk (усі оточення пишуть в один Zendesk).

10. Автор повідомлення в адмінці — FE, див. розділ для фронтенду нижче. BE уже віддає все потрібне.

За рев'ю коду

1. Читання company-тікетів (4302e8e4). ?company приймається лише як один валідний id. Раніше запит на кшталт ?company[$ne]=… дозволяв будь-якому учаснику компанії, зокрема Observer'у, прочитати personal-тікети Owner і їхні треди (/issues/all, /issues/unviewed, /issue_messages/all). На dev це відкрито, доки не змерджено #917.

2. Відповідь від імені support — лише з issues_update (c8c296e4, Swagger — 8c81342e). Див. правило нижче.

3. Лист про новий тікет (13496126). Тема, опис та ім'я користувача більше не рендеряться як HTML: раніше Buyer міг вставити в опис посилання, і воно приходило Owner'у клікабельним.

ПРАВИЛО: відповідати від імені support може лише користувач із правом issues_update.

Чому. Раніше для відповіді від імені support вистачало будь-якого права. Тіммейт чи інший користувач із правом, що не стосується тікетів (наприклад, orders_list), міг написати в чужий тікет «відповідь support» — і вона розсилалася листом Owner'у та requester'у. Тепер це те саме право, що потрібне для зміни статусу тікета (refunded / rejected) і редагування повідомлень, і за яким FE вмикає режим support у чаті: читання — issues_list, дії з тікетом — issues_update.

Що потрібно зробити. Усім співробітникам support, які відповідають клієнтам з адмінки платформи, має бути видано issues_update. Користувач лише з issues_list бачить тікети, але при відповіді отримає 403 «You have no credentials for this actions». Відповідей, написаних у Zendesk, це правило не стосується.

Для фронтенду

- Picker на Create Ticket — змін не потрібно. FE уже шле Observer'у personal-фільтр, а BE для company-режиму віддає лише ордери компанії й лише ролям із purchase.

- Поле відповіді для support. canReply ховає поле лише для Observer у company-тікеті. Користувач із issues_list без issues_update, відкривши чужий тікет, бачить поле відповіді, але отримає 403. Варто ховати поле (або показувати зрозумілу помилку) для того, хто не є користувачем тікета і не має issues_update.

- ?company має бути одним id — FE так і шле. Некоректне значення тепер дає лише власні тікети (200), а не помилку.

- Автор повідомлення в адмінці (пункт 3 вашого коментаря). BE віддає message.user (ім'я, прізвище) і message.issue.user. Показувати ім'я автора, коли !message.is_from_admin && message.user._id !== message.issue.user. Email автора для адмінів приходить як locked, тож показувати лише ім'я.

- Посилання з листів /issue/:id відкривається в активному профілі. Якщо в тіммейта відкритий personal-профіль, company-тікет поверне 403 — варто запропонувати перемкнутися на профіль компанії.

- Нове поле issue.user_from_company (id того, хто відкрив тікет) є у відповідях /issues — за бажанням можна показати «Opened by» у перегляді тікета.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 7/7
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 3 PR(s), 2 branch(es)
- [x] Custom fields scanned — 6 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 50 events, 14 content edit(s), 9 assignee move(s), 0 reopen(s), 18 status toggles
- [x] Attachments listed — 7 (download via jira-attachments.sh)
- [x] Attachment context map — 6/7 referenced in ticket text
- [x] attachments/INDEX.md written — 7 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 7 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
