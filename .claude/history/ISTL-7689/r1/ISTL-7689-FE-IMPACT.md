# ISTL-7689 — Allow Owner, Admin and Buyer to refund any lead bought under the company

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-15** · PR [#928](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/928) → `dev` · branch `feature/ISTL-7689-allow-owner-admin-buyer-refund` · commit `bc1689f7a`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Inside a company, the Owner, an Admin and a Buyer can now request a refund for any lead bought under that company, not only for leads they bought themselves. The refund entry points are the same as for a personal lead: the help button in the lead header, the Support center in the lead drawer, the Refund item in the MyCRM row menu, the dead-deal modal and the Create Ticket page. An Observer gets none of them. The refund request carries the company, so the ticket is opened under the company.

Company tickets are shared inside the company. Teammates see them on /issues, open them, and read the chat as their own ticket. Owner, Admin and Buyer can reply, and an Observer only reads. A teammate's message shows the author's name above it, except the Owner's. Admins see the company name and the Owner's email on the tickets list (new Company column) and inside the ticket (Company row).

**Update 2026-10-15 (PR #928, after QA of PR #895).** Support now sees, in a company ticket, which teammate wrote each message: the name shows above every non-support message that was not written by the ticket owner. Before, support saw no author at all, because the label only appeared for a viewer working in the ticket's company. The reply box is now hidden for a support user who may list tickets but not update them (`issues_list` without `issues_update`), except on a ticket that is their own or their company's — the backend refuses exactly those other replies with 403. On a company ticket the reply box also waits until the user's company role is known, so an Observer never sees it, not even for a moment. A later commit on the same PR makes the author label one rule for every viewer: a teammate opening the ticket now sees the same names as support (no name above the Owner's messages, their own name above their own).

## Why it was built this way
- **The company is chosen per order, not per context.** A request carries `company` only when the order belongs to the company the user is currently working in. Sending the active company on every request was rejected: an Owner in company context still sees their personal orders, and a `company` on a personal order makes the BE reject the request.
- **One role rule for every entry point.** Owner, Admin and Buyer refund; Observer does not. The rule lives in one helper (`isRefundingCompanyRole`, `refund-request.service.ts:19`) used by the drawer, the MyCRM row, the Create Ticket picker and the request payload. On Create Ticket an Observer is treated as a personal user: their own orders are listed and no `company` is sent. Showing company orders with a disabled Create Ticket button was the rejected alternative.
- **The Create Ticket picker lists the company orders in company context**, with the same filter as MyCRM (`company`, no `user`). Otherwise a Buyer using the sidebar Refund a lead link would see no company lead at all.
- **The Send duplicate to email toggle is hidden for a company refund, and the request always sends `send_dublicate_to_email: true`.** A company refund already mails the requester and the Owner. The BE also uses this flag to decide whether support replies are emailed, so a value hidden from the user must never switch reply emails off. Re-checked on 2026-10-15: hidden for a company refund, shown for a personal one; the screenshot that showed it was taken before PR #895 was merged.
- **Chat sides follow `is_from_admin`.** Before, a message's side was decided by comparing its creator with the current user, which misplaces a teammate's reply. Every `issue_messages` document on dev carries `is_from_admin`.
- **Attribution is rendered by interpolation only**, never as HTML, because the company name is user input.
- **One author-label rule for every viewer (2026-10-15).** The name shows above every non-support message that was not written by the ticket owner, for members and support alike. The business analyst chose one rule for every viewer, as the backend handoff proposed. A Buyer therefore no longer sees the Owner's name above the Owner's messages and does see their own name above their own.
- **The label no longer depends on the viewer's active company, but the reply payload still does.** The label is decided by whether the ticket has a `company` at all; the `company` sent with a reply and with the socket query stays the viewer's active company. Widening that would make support post into a company it does not belong to.
- **The reply box follows the backend rule, not the credential alone.** `POST issue_messages` is refused (403) only when the author is neither the ticket owner nor an Owner/Admin/Buyer of the ticket's company and lacks `issues_update`. Hiding the box for every `issues_list`-only user was rejected: such a user can still reply on their own ticket and on their company's ticket.
- **On a company ticket a null company role means no reply box.** The role arrives with the login payload together with the company list, and the backend always sends a role (`observer` by default, `owner` for the Owner), so null only means not loaded yet or no longer a member — in both cases the backend would refuse the post.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- **Owner / Admin / Buyer in company context:** the refund actions show on every company lead within the refund window, exactly as on their own leads. An expired lead shows the existing 21-day refund policy dialog.
- **Observer:** no refund actions in the drawer, the MyCRM row menu or the dead-deal modal. On Create Ticket an Observer only gets their own personal orders. A company ticket opens read-only, without the reply box.
- **Second request for the same lead:** the BE answers 409 and its message is shown on the Create Ticket page. After returning to MyCRM the row offers Go to ticket.
- **Teammate opening a company ticket:** the ticket reads as their own (user side of the chat); the name shows above every message that is not from support and not from the Owner, including the teammate's own, and the Owner's messages carry no name.
- **Support opening a company ticket (2026-10-15):** a teammate's message shows the teammate's name; the Owner's messages and support messages carry no name (the same as for members).
- **Support with `issues_list` but without `issues_update` (2026-10-15):** no reply box on other people's tickets, personal or company; the box is still there on their own ticket and on a ticket of the company they work in. Messages always render.
- **Company ticket while the company role is not loaded yet (2026-10-15):** no reply box until the role is known; Owner, Admin and Buyer then get it, an Observer does not.
- **Admin:** Company column on /issues (company name, Owner email on a second line; email missing → name only) and a Company row in the ticket view. Personal tickets show nothing there.
- **Personal context:** unchanged. No `company` is sent and the email toggle works as before.
- **The MyCRM card and the refund confirmation screen** show no company name or Owner email.

## Visual changes
- New Company column on the admin /issues list. It is listed in the Customize Columns picker.
- New Company row in the ticket view info block.
- Author name above a teammate's message in the ticket chat — since 2026-10-15 also in the support view.
- The Send duplicate to email toggle is hidden on Create Ticket for a company refund.
No Figma frame: the ticket has no new design.

## Risk & regressions
- `RefundRequestService` now reads the active company and its role. Every refund button in MyCRM and the lead drawer goes through it, so a wrong role or company id shows or hides refund actions.
- `IssuesService` adds `company` to `GET /issues/all`, `GET /issues/id/:id` and `GET /issues/unviewed` in company context; `IssueMessagesService` adds it to `GET /issue_messages/all`. In company context the /issues list request therefore carries one more parameter than before. `unviewedByMessages` is untouched.
- `IOrder.company` is typed `ICompany | string | null` (it was `any`). It arrives populated from `GET /orders/all|id` and as an id elsewhere; both forms are handled.
- `IssueViewStore.canReply` (2026-10-15) now reads the user's credentials and the company role; its only consumer is the reply form in the ticket chat. A user whose company list drops the active company mid-session loses the reply box on that company's tickets — correct, the backend would refuse the post.
- No feature flag. The admin Make a Refund / Deny Refund gate in the ticket view is untouched.
- Seen on dev, not caused by this change: in company context `GET /api/chats/all` for an Owner's lead returns 403.
- Not FE, raised by QA on 2026-10-13: the Zendesk email about a reply goes to the Owner for the Owner's own messages (a Zendesk trigger setting), and support accounts need `issues_update` to reply.

## How to verify
On `dev`, in a company with an Owner, a Buyer and an Observer, and a company lead bought less than 21 days ago:
1. As the Buyer, switch to the company profile, open MyCRM: the Owner's lead offers Refund in the row menu, and the lead drawer shows the help button and the Support center.
2. Submit a refund from Create Ticket: no email toggle. The ticket opens under the company: the request body has `company` and `send_dublicate_to_email: true`.
3. Submit a second refund for the same lead (as the Owner, or in a second tab): the 409 message shows, and MyCRM then offers Go to ticket.
4. As the Owner, open the ticket: the Buyer's messages show the Buyer's name; reply, and the Buyer sees the reply. As the Buyer, open the same ticket: the Owner's messages show no name, the Buyer's own messages show the Buyer's name.
5. As the Observer: no refund actions anywhere; the company ticket opens without a reply box; Create Ticket lists only the Observer's own orders.
6. As an admin: /issues shows the Company column with the company name and Owner email; the ticket view shows the Company row.
7. As support with `issues_update`, open the company ticket from step 4: the Buyer's message shows the Buyer's name, the Owner's and support messages show none, and the reply box is there.
8. As support with `issues_list` but without `issues_update` (needs such an account; none exists on dev today): no reply box on the company ticket or on someone else's personal ticket; the box is there on their own ticket.
9. Personal context: refunds and the email toggle behave as before.
Steps 2–4, 6 and 7 need the real BE and the socket server: the 409, `company_attribution`, the first chat page over the socket. Unit suite: 1136/1136 green.

## Context for whoever picks this up next
- Ownership rule: `src/app/core/services/refund-request.service.ts:45` `isOwnedByUser` (personal buyer first, then active company + refunding role), `:61` `companyForRefund` (the company id a request must carry, or null), `:19` `isRefundingCompanyRole`.
- Create Ticket: `src/app/pages/issue-create/issue-create.store.ts:91` `refundCompanyId`, `:121` `isCompanyRefund`, `:227` the payload; picker filters `src/app/pages/issue-create/features/orders.feature.ts:81` `refundOrderFilters`.
- Ticket view: `src/app/pages/issue-view/issue-view.store.ts:62` `isCompanyTicket`, `:84` `isReadOnlySupport`, `:88` `isMyIssue`, `:94` `canReply`; messenger `issue-view-messenger.store.ts:62` `isCompanyIssue` (any company ticket, whoever views it), `:63` `authorLabel`, `:76` `messageRows`, `:95` `messageBase` (`company` on every reply/upload — viewer-scoped on purpose).
- Backend reply rule: `ispeedtolead-be/controllers/issueMessages.js` (owner, or `canWriteToCompanyIssue` in `modules/issues/issues.helper.js`, or `issues_update`). Keep `canReply` in step with it.
- HTTP: `src/app/core/services/issues.service.ts:114` `withCompany`.
- `order.company` / `issue.company` can be an id string or a populated `{ _id }`. Always compare through the helpers, never `===` on the raw field. `issue.user` arrives populated (an object with `_id`) on every issue endpoint.
- The first chat page comes over the socket event `issue_messages/all`; the BE reads `company` from `data.query` (`utils/io.js:110`), so it is sent inside `query`.
- `UserStore.getCompanyRole()` returns null outside company context. That null is what keeps personal users on the personal path; on a company ticket a null role hides the reply box.

## Entry points
- `src/app/pages/issue-view/sections/issue-view-info/issue-view-info.component.ts:41` — `IssueViewInfoComponent` (`app-issue-view-info`) · shown on `/issue/:id`, `/webview/issue/:id`
- `src/app/shared/components/modals/support-review-dialog/support-review-dialog.component.ts:21` — `SupportReviewDialogComponent` (`app-support-review-dialog`)
- `src/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.component.ts:32` — `IssueViewMessengerComponent` (`app-issue-view-messenger`) · shown on `/issue/:id`, `/webview/issue/:id`
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts:90` — `OrderEditComponent` (`app-order-edit`) · shown on `/`
- `src/app/shared/components/jv-status/jv-status-dead-modal/jv-status-dead-modal.component.ts:50` — `JvStatusDeadModalComponent` (`app-jv-status-dead-modal`)
- `src/app/pages/issue-view/components/issue-view-messenger/components/issue-view-messenger-message/issue-view-messenger-message.component.ts:19` — `IssueViewMessengerMessageComponent` (`app-issue-view-messenger-message`) · shown on `/issue/:id`, `/webview/issue/:id`
- `src/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.store.ts:52` — `IssueViewMessengerStore`
- `src/app/pages/issue-create/issue-create.store.ts:79` — `IssueCreateStore`
- `src/app/core/services/refund-request.service.ts:28` — `RefundRequestService`
- `src/app/pages/issue-view/issue-view.store.ts:56` — `IssueViewStore`
- `src/app/core/services/issues.service.ts:21` — `IssuesService`
- `src/app/core/services/issue-messages.service.ts:34` — `IssueMessagesService`
- `src/app/core/services/orders.service.ts:291` — `OrdersService`
- `src/app/pages/issue-create/features/orders.feature.ts:40` — `withOrdersFeature`
- `src/app/core/interfaces/issue.model.ts:8` — `IIssueCompanyAttribution`

## Files changed
- **Added (10):** `issue-messages.service.spec.ts`, `issues.service.spec.ts`, `refund-request.service.spec.ts`, `issue-create-email-card.component.spec.ts`, `issue-create.store.spec.ts`, `issue-view-messenger.store.spec.ts`, `issue-view.store.spec.ts`, `issue-view-info.component.spec.ts`, `jv-status-dead-modal.component.spec.ts`, `support-review-dialog.component.spec.ts`
- **Modified (25):** `issue.model.ts`, `issue-messages.service.ts`, `issues.service.ts`, `orders.service.ts`, `refund-request.service.ts`, `issue-create-choose-lead.component.spec.ts`, `issue-create-email-card.component.html`, `orders.feature.spec.ts`, `orders.feature.ts`, `issue-create.store.ts`, `issue-view-messenger-message.component.html`, `issue-view-messenger-message.component.scss` _+13 more_

<details><summary>diffstat</summary>

```
 src/app/core/interfaces/issue.model.ts             |   8 +
 .../core/services/issue-messages.service.spec.ts   |  62 +++
 src/app/core/services/issue-messages.service.ts    |   9 +-
 src/app/core/services/issues.service.spec.ts       |  90 +++++
 src/app/core/services/issues.service.ts            |  19 +-
 src/app/core/services/orders.service.ts            |   3 +-
 .../core/services/refund-request.service.spec.ts   | 156 +++++++
 src/app/core/services/refund-request.service.ts    |  53 ++-
 .../issue-create-choose-lead.component.spec.ts     |   8 +-
 .../issue-create-email-card.component.html         |  16 +-
 .../issue-create-email-card.component.spec.ts      |  56 +++
 .../issue-create/features/orders.feature.spec.ts   |  76 +++-
 .../pages/issue-create/features/orders.feature.ts  | 138 ++++---
 .../pages/issue-create/issue-create.store.spec.ts  | 209 ++++++++++
 src/app/pages/issue-create/issue-create.store.ts   |  64 +--
 .../issue-view-messenger-message.component.html    |   3 +
 .../issue-view-messenger-message.component.scss    |  19 +-
 .../issue-view-messenger-message.component.ts      |   1 +
 .../issue-view-messenger.component.html            |  34 +-
 .../issue-view-messenger.component.ts              |   4 +-
 .../issue-view-messenger.store.spec.ts             | 270 +++++++++++++
 .../issue-view-messenger.store.ts                  | 446 +++++++++++----------
 src/app/pages/issue-view/issue-view.store.spec.ts  | 216 ++++++++++
 src/app/pages/issue-view/issue-view.store.ts       |  28 +-
 .../issue-view-info/issue-view-info.component.html |   8 +
 .../issue-view-info.component.spec.ts              |  85 ++++
 .../issue-view-info/issue-view-info.component.ts   |  10 +
 src/app/pages/issues/issues.component.html         |  12 +
 .../order-data-header.component.html               |   1 +
 .../order-edit/order-edit.component.html           |  15 +-
 .../order-data/order-edit/order-edit.component.ts  |   3 +-
 .../jv-status-dead-modal.component.spec.ts         |  77 ++++
 .../jv-status-dead-modal.component.ts              |   2 +-
 .../support-review-dialog.component.spec.ts        |  57 +++
 .../support-review-dialog.component.ts             |   5 +-
 35 files changed, 1915 insertions(+), 348 deletions(-)
```
</details>
