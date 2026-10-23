# Capability: Company lead refund
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7689: who in a company may refund a lead bought under it, the refund request's
`company`, company tickets shared with teammates, and the admin-side company attribution.

## Requirements

### Requirement: Company lead refund eligibility
The refund-request service SHALL treat an stl order as refundable by the current user when the user bought it personally, or when the order belongs to the active company and the user's role in that company is owner, admin or buyer.
#### Scenario: Buyer refunds a lead the Owner bought
- Given company context with active company C and `getCompanyRole()` = `buyer`, and an stl order with `user` = Owner and `company._id` = C · When `isRefundable(order, buyer)` · Then it is true
#### Scenario: Admin refunds a lead bought by a removed member
- Given role `admin`, an stl order of company C whose `user_from_company` is an id that is no longer in `company_users` · When `isRefundable` · Then it is true (the rule never reads `user_from_company`)
#### Scenario: Observer sees no refund
- Given role `observer` and a company-C stl order · When `isRefundable` · Then it is false
#### Scenario: Another company's lead is not refundable
- Given role `buyer` in company C and an stl order whose `company._id` is D · When `isRefundable` · Then it is false
#### Scenario: Deleted company falls back to the Owner
- Given company context and an stl order with `company` = null and `user` = Owner · When `isRefundable` for the Owner and for a Buyer · Then true for the Owner (personal rule), false for the Buyer
#### Scenario: Personal profile is unchanged
- Given no active company · When `isRefundable` for an stl order of another user, and for a `comping` order of the user · Then both are false, and the user's own stl order is true
#### Scenario: Order company given as an id string
- Given role `buyer` and an stl order whose `company` is the string C · When `isRefundable` · Then it is true

_Provenance:_ ISTL-7689 · `refund-request.service.spec.ts` · unit

### Requirement: Bought-out restriction follows the company rule
The refund-request service SHALL report the `user` (bought-out) restriction for a locked order to every member who may refund it, not only to the account that bought it.
#### Scenario: Buyer sees the bought-out notice on a teammate's locked lead
- Given role `buyer`, a company-C order with `date_locked` set · When `getRestriction(order, buyer)` · Then it is `'user'`
#### Scenario: Unlocked company lead has no bought-out restriction
- Given the same order without `date_locked` and within the window · When `getRestriction` · Then it is null

_Provenance:_ ISTL-7689 · `refund-request.service.spec.ts` · unit

### Requirement: Existing refund gates stay in force
Widening who may refund SHALL NOT bypass the open-ticket, bonus-only and bought-out gates.
#### Scenario: Open ticket still blocks a teammate
- Given a company-C order with `refund_status` = 'Refund Requested' and role `buyer` · When `canRequestRefund` · Then it is false while `isRefundable` is true (the row shows "Go to ticket")
#### Scenario: Bonus-only company lead stays blocked
- Given a company-C order where `OrdersService.isRefundBlockedBySource` returns true · When `canRequestRefund` · Then it is false and `isRefundBlockedBySource` was called with that order
#### Scenario: Admin "Make a Refund" gate untouched
- Given the admin opens a refund ticket's linked order with no Support Center ticket (`refund_block_reasons` = ['no_refund_ticket']) · When the order drawer renders · Then "Make a Refund" is blocked exactly as before this ticket (`order-edit.component.ts:191-207`)

_Provenance:_ ISTL-7689 · `refund-request.service.spec.ts` · unit · verify · `/issue/:id`

### Requirement: Dead-deal modal offers the refund step to Buyers
The dead-deal modal SHALL offer the refund step to owner, admin and buyer and SHALL NOT offer it to an observer.
#### Scenario: Buyer gets the refund step
- Given role `buyer`, an eligible order within the window · When the dead-deal submit succeeds · Then step 2 (refund) is shown
#### Scenario: Observer skips the refund step
- Given role `observer`, the same order · When submit succeeds · Then the dialog closes with the updated order and step 2 is never shown
#### Scenario: Personal profile keeps the step
- Given no company (role null) · When submit succeeds · Then step 2 is shown

_Provenance:_ ISTL-7689 · `jv-status-dead-modal.component.spec.ts` · unit

### Requirement: Lead details support buttons for teammates
The lead-details drawer SHALL show the header "I need help from the support team" button and the Support center section to every owner, admin and buyer on an eligible company lead, and SHALL show neither refund action to an observer.
#### Scenario: Buyer sees both buttons on the Owner's lead
- Given `ilya-company-user` (buyer) in company context opens the Owner-bought lead (order `68cc0d25…`) · When the drawer renders · Then `order-header-help` is visible and the Info tab's `order-support-request` button is visible and enabled
#### Scenario: Observer sees neither
- Given a company observer opens the same lead · When the drawer renders · Then neither `order-header-help` nor the Support center section is rendered
#### Scenario: Window-expired teammate lead shows the 21-day notice
- Given the buyer opens the 2025-08-11 company lead · When the Support center renders · Then the button is visible and clicking it shows the "purchased more than 21 days ago" refund-policy dialog, exactly as the Owner gets
#### Scenario: Go To Ticket for a teammate after a request
- Given a company lead whose refund was requested by a teammate · When the buyer opens its drawer · Then the Support center shows "Go To Ticket" (`order-support-ticket`) and it opens the company ticket (no 403/404)

_Provenance:_ ISTL-7689 · verify · `/my-leads`

### Requirement: MyCRM row refund action for teammates
The MyCRM row menu SHALL offer Refund / Go to ticket to every owner, admin and buyer on an eligible company lead.
#### Scenario: Buyer's row menu offers Refund on the Owner's lead
- Given the buyer on `/my-leads` in company context · When the row menu of the Owner-bought lead opens · Then a "Refund" action is present and enabled; the lead card shows no company name or Owner email
#### Scenario: Refunded card unchanged
- Given a company lead with status refund · When the row renders · Then it shows Refunded with Details disabled, as today, and no attribution text

_Provenance:_ ISTL-7689 · verify · `/my-leads`

### Requirement: Refund request carries the company
The refund request SHALL include `company` = the active company id when the selected order belongs to the active company, and SHALL omit it otherwise.
#### Scenario: Company order posts company
- Given company context C and a selected order with `company._id` = C, category refunds · When `submitIssue` · Then `IssuesService.createIssue` receives `{ entity_name: 'orders', is_refund: true, entity_id, lead_refund_reason, company: C, … }`
#### Scenario: Personal order omits company
- Given company context C and a selected order with `company` null (or personal context) · When `submitIssue` · Then the payload has no `company` key
#### Scenario: Low-rating dialog posts company
- Given the dialog opened with `{ orderId, description, company: C }` · When Create Ticket is clicked · Then `IssuesService.create` receives a `company` entry = C; without `company` in the data no such key is sent
#### Scenario: Picker lists the company's leads
- Given company context C · When `loadOrders()` / `searchOrders()` run · Then `OrdersService.getAll` is called with filters `{ company: C, status: 'completed', for_refund: true }` and no `user`; in personal context with `{ user, status, for_refund }` and no `company`
#### Scenario: Observer on Create Ticket stays personal
- Given company context C and role `observer`, category refunds · When the picker loads and a company-C order is submitted · Then `OrdersService.getAll` is called with `{ user, status, for_refund }` and no `company`, and the refund payload has no `company` key

_Provenance:_ ISTL-7689 · `issue-create.store.spec.ts`, `support-review-dialog.component.spec.ts`, `orders.feature.spec.ts` · unit

### Requirement: Duplicate-email toggle hidden for a company refund
The issue-create email card SHALL hide the «Send duplicate to email» toggle while the request is a company refund and keep the Create Ticket button.
#### Scenario: Company refund
- Given `isCompanyRefund()` true · When the email card renders · Then `issue-email-toggle` is absent and the Create Ticket button is rendered
#### Scenario: Personal refund or other category
- Given `isCompanyRefund()` false · When it renders · Then the toggle is present
#### Scenario: Company refund keeps support replies by email
- Given the toggle was switched off before a company-C order was picked · When `submitIssue` · Then the payload carries `send_dublicate_to_email: true` and `company: C`; a personal refund posts the toggle value

_Provenance:_ ISTL-7689 · `issue-create-email-card.component.spec.ts`, `issue-create.store.spec.ts` · unit

### Requirement: Second refund request is refused
A 409 on the refund request SHALL surface the BE message and leave the form submittable; the order then shows Go To Ticket.
#### Scenario: 409 message shown
- Given `createIssue` fails with status 409 `{ message: 'A refund has already been requested for this lead' }` · When `submitIssue` · Then `submitError()` is that message, `submitting()` is false and `showResult()` is false
#### Scenario: Stale MyCRM view resolves to Go to ticket
- Given two members both have the Owner-bought lead open and one submits a refund · When the other submits · Then the 409 message is shown on `/issue-create`, and back on `/my-leads` that lead's row menu shows "Go to ticket"

_Provenance:_ ISTL-7689 · `issue-create.store.spec.ts` · unit · verify · `/issue-create`, `/my-leads`

### Requirement: Teammates see company tickets
The issues and issue-messages services SHALL send `company=<active company id>` on `GET /issues/all`, `/issues/id/:id`, `/issues/unviewed` and `/issue_messages/all` in company context, SHALL NOT send it in personal context, and SHALL never add it to `/issues/unviewed-by-messages`.
#### Scenario: Company param on list, view, unviewed
- Given `userStore.company()` = C · When `getAll()`, `getById('x')`, `unviewed()` run · Then each request URL carries `company=C`
#### Scenario: No param in personal context
- Given no company · When the same calls run · Then no `company` param is present
#### Scenario: Unread-replies count untouched
- Given company C · When `unviewedByMessages()` runs · Then its URL has no `company` param
#### Scenario: Messages list carries the company
- Given company C · When `IssueMessagesService.getAll(2, null, { issue, opened: null })` · Then the URL carries `company=C` with the existing page/sort/issue params
#### Scenario: Buyer opens a company ticket
- Given the buyer in company context · When they open `/issues` and then a ticket a teammate created · Then the ticket is listed and `/issue/:id` loads (no 404), while their personal tickets remain listed

_Provenance:_ ISTL-7689 · `issues.service.spec.ts`, `issue-messages.service.spec.ts` · unit · verify · `/issues`

### Requirement: Company ticket renders as the member's own
The issue view SHALL treat a ticket whose `company` equals the active company as the member's own ticket, SHALL allow replies to every member except an observer, and SHALL NOT offer the reply field to a support user who may list tickets but not update them on a ticket that is neither theirs nor their company's (the BE refuses only that post).

_Was: only the observer role was refused; a support user with `issues_list` but without `issues_update` still got a reply box whose post the BE answers with 403._

#### Scenario: Member of the ticket's company
- Given issue `{ user: Owner, company: C }` viewed by the buyer with active company C · When `isMyIssue()` · Then true (chat header reads "Chat with support")

#### Scenario: Other company
- Given issue company D, active company C, user ≠ creator · When `isMyIssue()` · Then false

#### Scenario: Reply allowed / refused by role
- Given a company-C ticket · When `canReply()` for role buyer, for role observer, and for a personal ticket with no company · Then true, false, true

#### Scenario: Observer has no reply box
- Given a company observer opens a company ticket · When the chat renders · Then `issue-reply-form` is absent and messages still render

#### Scenario: Read-only support has no reply box
- Given a user whose credentials include `issues_list` but not `issues_update`, who is not the ticket's owner and has no active company (`isMyIssue()` false) · When `canReply()` on a company ticket and on a personal ticket · Then false for both

#### Scenario: Read-only support keeps the box on their own ticket
- Given credentials include `issues_list` but not `issues_update` · When `canReply()` on the user's own personal ticket, and as a buyer of company C with C active on a company-C ticket · Then true for both (the BE accepts both posts)

#### Scenario: Company role not loaded yet gives no reply box
- Given a company-C ticket viewed by a member with C active whose company role is still `null` (company users not loaded) · When `canReply()` · Then false; once the role resolves to `buyer` · Then true, and to `observer` · Then false

#### Scenario: Support who can update keeps the box
- Given credentials include both `issues_list` and `issues_update` · When `canReply()` · Then true

#### Scenario: Ordinary user without support credentials keeps the box
- Given credentials without `issues_list` · When `canReply()` on a personal ticket · Then true

_Provenance:_ ISTL-7689 · `issue-view.store.spec.ts` · unit · ISTL-7689 · verify · running app with a mocked user credentials on `/issue/:id`, `/issue/:id` as `ilya-company-user` set to observer, or already covered by the living spec

### Requirement: Teammate replies carry the company and show their author
A reply in a company ticket SHALL post `company`, and the messenger SHALL place messages by sender type, and label every non-admin message written by someone other than the ticket owner with its author, whoever views the ticket (one rule for members and support — BA decision 2026-10-15, Natalia Dirieieva, following Vladimir Timonin's BE handoff).

_Was: the label was computed only when the viewer's active company equalled the ticket's company, so a support user (no active company) never saw an author; and a member saw names on everyone's messages but their own, so a Buyer saw the Owner's name above the Owner's messages._

#### Scenario: Reply payload
- Given a company-C ticket · When `sendMessage('hi')`, `sendMessageWithFiles`, `uploadFiles` run · Then each `IssueMessagesService.create` payload contains `{ key: 'issue' }`, the message/attachments, and `{ key: 'company', value: C }`; on a personal ticket no `company` entry

#### Scenario: Message sides by sender type
- Given `isMyIssue()` true and messages `[admin, user]` (by `is_from_admin`) · When `messageRows()` · Then isMy = [false, true]; given `isMyIssue()` false (admin view) → [true, false]

#### Scenario: A member sees the same labels as support
- Given a company ticket (`issue.user` = Owner) viewed by the buyer (`isMyIssue()` true), a message from the Owner, one from the buyer and one from an admin · When `messageRows()` · Then the Owner's row has null, the buyer's own row has `authorName` "Buyer Person", and the admin's row has null

#### Scenario: Support sees which teammate wrote
- Given a company ticket (`issue.company` = C, `issue.user` = Owner) viewed by support with no active company (`isMyIssue()` false), messages from the buyer teammate, from the Owner and from an admin · When `messageRows()` · Then the buyer's row has `authorName` "Buyer Person", the Owner's row has null and the admin's row has null

#### Scenario: Support on a personal ticket sees no author
- Given a ticket with no `company` viewed by support · When `messageRows()` · Then every `authorName` is null

#### Scenario: Support's reply payload is not widened
- Given support with no active company on a company-C ticket · When `sendMessage('hi')` runs · Then the payload has no `company` entry (the label rule did not change `companyId`)

#### Scenario: Buyer replies in the running app
- Given the buyer opens the company ticket · When they send "test reply" · Then it appears on their side after the send; the Owner sees it with the buyer's name on reload

_Provenance:_ ISTL-7689 · `issue-view-messenger.store.spec.ts` · unit · ISTL-7689 · verify · running app as a user with `issues_update` opening a company ticket, `/issue/:id`

### Requirement: Admin sees company attribution
The issue view SHALL render a "Company:" line with the company name and the Owner's email whenever `company_attribution` is present, as text, and the admin issues list SHALL show a Company column with the same values; personal tickets show neither.
#### Scenario: Attribution row present
- Given issue `company_attribution` = `{ company_name: 'N_Test', owner_email: 'o@x.com' }` · When the info section renders · Then `issue-company-attribution` shows "N_Test · o@x.com"
#### Scenario: Attribution absent
- Given `company_attribution` null · When it renders · Then no `issue-company-attribution` element exists
#### Scenario: Company name is rendered as text
- Given `company_name` = `<b>Acme</b>` · When it renders · Then the literal string `<b>Acme</b>` is visible and no `<b>` element is created
#### Scenario: Admin list column
- Given `ilya-admin` opens `/issues` after a company ticket exists · When the table renders · Then that row's Company column shows the company name and Owner email and a personal ticket's cell is empty; the column appears in the column picker

_Provenance:_ ISTL-7689 · `issue-view-info.component.spec.ts` · unit · verify · `/issues`
