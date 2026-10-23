**Capability: company-lead-refund** (spec: `.claude/specs/company-lead-refund/spec.md`)
Already true (living spec — gate context, not re-certified): reply payload carries `company`; messages are placed by sender type; observer has no reply box; duplicate-email toggle hidden for a company refund; admin sees company attribution; buyer, personal and observer `canReply` results.

## MODIFIED Requirements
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

## Spec map
| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|---|---|---|---|---|---|
| Teammate replies… · Support sees which teammate wrote | AC1 | ★ unit (no e2e: no deterministic fixture — a support session on a company ticket with a teammate message cannot be arranged from the e2e seed accounts) | `src/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.store.spec.ts` (store) | `messageRows()` authorName per row | `src/app/pages/issue-view/components/issue-view-messenger/**`, `src/app/pages/issue-view/issue-view.store.ts` |
| Teammate replies… · Support on a personal ticket sees no author | AC1 · own — guards the new `isCompanyIssue` gate | unit | same spec | `messageRows()` all null | `src/app/pages/issue-view/components/issue-view-messenger/**` |
| Teammate replies… · Support's reply payload is not widened | AC1 · own — `companyId` must stay viewer-scoped | unit | same spec | `create` payload has no `company` | `src/app/pages/issue-view/components/issue-view-messenger/**` |
| Teammate replies… · Teammate's message shows its author | AC1 · own — regression of the member view after the rewrite | unit | same spec (existing test, kept) | Owner row labelled, buyer row null | `src/app/pages/issue-view/components/issue-view-messenger/**` |
| Teammate replies… · Support sees which teammate wrote | own — real run of AC1 in the support view | verify·manual | running app as a user with `issues_update` (ilya-admin) opening a company ticket, `/issue/:id` | visible author name above a non-owner message; Owner and admin bubbles unlabeled | `src/app/pages/issue-view/**` |
| Company ticket renders… · Read-only support has no reply box | AC2 | ★ unit (no e2e: no dev account has `issues_list` without `issues_update`) | `src/app/pages/issue-view/issue-view.store.spec.ts` (store) | `canReply()` false for company and personal when the viewer is neither owner nor company member | `src/app/pages/issue-view/issue-view.store.ts`, `src/app/pages/issue-view/components/issue-view-messenger/**` |
| Company ticket renders… · Read-only support keeps the box on their own ticket | AC2 — review gate 2026-10-15 | unit | same spec | `canReply()` true for own personal ticket and own company ticket | `src/app/pages/issue-view/issue-view.store.ts` |
| Company ticket renders… · Company role not loaded yet gives no reply box | AC2 · user — review gate 2026-10-15 (pre-existing bug fixed in this ticket) | unit | same spec | `canReply()` false while role null, true for buyer, false for observer | `src/app/pages/issue-view/issue-view.store.ts` |
| Company ticket renders… · Support who can update keeps the box | AC2 · own — guards the opposite credential mix | unit | same spec | `canReply()` true | `src/app/pages/issue-view/issue-view.store.ts` |
| Company ticket renders… · Ordinary user keeps the box | AC2 · own — no regression for non-support users | unit | same spec | `canReply()` true | `src/app/pages/issue-view/issue-view.store.ts` |
| Company ticket renders… · Reply allowed / refused by role | AC2 · own — existing observer/buyer/personal cases must not change | unit | same spec (existing, kept) | true/false/true | `src/app/pages/issue-view/issue-view.store.ts` |
| Company ticket renders… · Read-only support has no reply box | own — rendered box of AC2 with mocked credentials | verify·manual | running app with a mocked user credentials (`page.route` on the user response: `issues_list` only) on `/issue/:id` | `issue-reply-form` absent; messages still render; BE 403 confirmed for the same user on a direct post | `src/app/pages/issue-view/**` |
| Company ticket renders… · Observer has no reply box | own — adjacent regression | verify·manual | `/issue/:id` as `ilya-company-user` set to observer, or already covered by the living spec | `issue-reply-form` absent | `src/app/pages/issue-view/**` |

Also touches: none. The spec files `issue-view-messenger.store.spec.ts` and `issue-view.store.spec.ts` are cited only by `company-lead-refund`.
