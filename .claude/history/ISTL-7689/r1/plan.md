## Plan: ISTL-7689 (fix round 2) — support sees the teammate author; read-only support gets no reply box

### Scope
- Files to modify (2 source + 2 existing specs, within the small-lane limit):
  - `src/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.store.ts` (author label)
  - `src/app/pages/issue-view/issue-view.store.ts` (`canReply`)
  - specs: `.../issue-view-messenger.store.spec.ts`, `.../issue-view.store.spec.ts`
- Files to read for context (already read): `issue-view-messenger.component.{ts,html}` (`@if (canReply())` already wraps `issue-reply-form`, `[authorName]` already bound, so NO template or component change), `issue-view-messenger-message` component (renders `authorName`), `core/interfaces/issue{,-message}.model.ts`, `ispeedtolead-be/modules/issues/issues.helper.js:47-68`.
- Acceptance criteria. The ticket has no numbered criteria for this round, so the two bound by the research gate are numbered:
  - AC1 «Support бачить автора повідомлення колеги в company-тікеті» → this round: `issue-view-messenger.store.ts`
  - AC2 «Support без issues_update не бачить поле відповіді» → this round: `issue-view.store.ts`
  - (not numbered) «Send duplicate to email» hidden for company refund → already true: living spec requirement «Duplicate-email toggle hidden for a company refund». Check it on dev during Verify only.
  - (not numbered) Zendesk email, `issues_update` for support, «Opened by», profile-switch hint → not FE / out of scope per user-context.
- Out of scope: «Opened by», profile-switch hint, duplicate-email toggle changes, Zendesk email, granting `issues_update`, the BE picker/reply fixes (BE #917), admin list column, `company_attribution` row (already in #895), CSS/layout of the message bubble.

### Root cause (checked in code)
- `IssueViewMessengerStore.companyId` (store.ts:56-60) is non-null only when `issue.company === viewer's active company` (`UserStore.company()`). A support user has no active company, so `companyId()` is null and `authorLabel` (store.ts:62) returns null for every message — the QA defect.
- `companyId` also builds the reply payload (`messageBase`) and the WS `company` query, so it must stay viewer-scoped. A separate computed drives the label.
- Support's view: `isMyIssue()` is false (issue.user ≠ support, `isCompanyTicket` false for support), so rows render with `isMy = is_from_admin`. The BE gives `issue.company` (string or `{_id}`) and `company_attribution` to support.
- `canReply` (issue-view.store.ts:87) only checks the observer role, so a support user with `issues_list` but without `issues_update` still sees the form and the BE now 403s the post.

### Steps
#### AC1 — Support бачить автора повідомлення колеги
1. `issue-view-messenger.store.ts` — add `isCompanyIssue = computed(() => !!_issueStore.issue()?.company)`, independent of the viewer's active company. Keep `companyId` unchanged (payload and WS query).
2. Same file — rewrite `authorLabel` to branch by view:
   - null when `!isCompanyIssue()` or `message.is_from_admin`;
   - member view (`_issueStore.isMyIssue()`): unchanged rule, null when `message.user._id === me._id`, else `name surname`;
   - support/admin view (`!isMyIssue()`): null when `message.user._id === issue.user._id` (the ticket owner), else `name surname`;
   - empty name → null as today.
3. `issue-view-messenger.store.spec.ts` — extend the fake `IssueViewStore` (`{ issue, isMyIssue }`) and `UserStore` (a variant with `company: signal(null)` for support). Add the scenarios.

#### AC2 — Read-only support не бачить поле відповіді
4. `issue-view.store.ts` — add `isReadOnlySupport = computed(() => { const c = _userStore.user()?.credentials ?? []; return c.includes('issues_list') && !c.includes('issues_update'); })` and make `canReply = !(observer-on-company-ticket) && !isReadOnlySupport()`. Same check as `check-credentials.pipe.ts:12`.
5. `issue-view.store.spec.ts` — the fake `UserStore` needs `user` with `credentials`; keep the three role cases (observer, buyer, personal) and add the support cases. No component change: `IssueViewMessengerComponent` already gates the form on `canReply` (component.html:43).

#### e2e
- None authored (see Decisions). `### e2e at risk: none`.

### Decisions
- Two separate computeds in the messenger store (`companyId` stays viewer-scoped, new `isCompanyIssue` drives only the label) — chose this over widening `companyId`: widening would make support POST/query with a `company` it does not belong to.
- Admin-view rule = «author ≠ ticket owner» (`issue.user._id`) while the member view keeps «author ≠ me» — chose per-view rules over the single Jira rule `user._id !== issue.user` for both: the single rule would stop labeling the Owner's messages for a buyer, which the living spec requires.
- `canReply` hides the box for `issues_list && !issues_update` on ANY ticket, not only company ones — the BE 403 on a support post does not depend on the ticket type; no dev user has this credential mix (51 users carry `issues_list`, all admin with `issues_update`).
- Both ★ rows are `unit (no e2e)`: no seeded dev account has `issues_list` without `issues_update`, and the AC1 view needs a support session on a company ticket with a teammate message that the e2e fixtures cannot arrange deterministically.

### Risks
- AC2's credential mix does not exist on dev; Verify mocks the user credentials (`page.route` on the user response) or accepts unit-only proof.
- BE #917 deploy: confirm in Verify that `POST issue_messages` by a support without `issues_update` is 403. Local BE synced to origin/dev 2026-10-15 (12 commits incl. c8c296e48).
- An admin viewing a personal ticket: `isCompanyIssue` false → no label, unchanged.
- `canReply` is read only by the messenger (`grep -rn "canReply" src/app` before coding).
- A support user whose active company equals the ticket's renders as a member and gets the member label rule; acceptable edge.

### Уроки
- немає

### Measurement
measure: n/a — logic in two stores of one lazy page; no bundle, route or startup effect.

Сценарії і spec map → work/ISTL-7689/scenarios.md

### e2e at risk: none
`e2e-tests/` has no Page Object or spec for `/issue/:id`, `issue-reply-form` or the messenger.

### Open questions (block implementation until answered)
- [x] Verify route for AC2: mock the user credentials with `page.route` in the manual verify row — plan gate 2026-10-15.
- [x] Hide the reply box for read-only support on any ticket, personal included — plan gate 2026-10-15.

## Brief
- **Orientation:** `work/ISTL-7689/research.md` — `digest` = what the human approved at Research · `user-context` = standing decisions (research gate 2026-10-15: scope = author label + reply box in the support view).
- **Worktree:** `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7689` (branch `feature/ISTL-7689-allow-owner-admin-buyer-refund`, round 1 b97a0b01d already in dev). Serve `http://localhost:4208`.
- **Binding rules:** `tdd-bdd.md` · `verify-design.md` · `angular-conventions.md` · `async-signals.md` · `typescript.md` · `forms-data.md` · `naming-structure.md` · `signal-store.md` · `component-patterns.md` (spec helpers only) · `accessibility.md` (no template change planned).

### Index
- `src/app/core/components/main/main-routing.module.ts:681-683` — `issue/:id` → `IssueViewComponent` (shared by user and support)
- `src/app/pages/issue-view/sections/issue-view-chat/issue-view-chat.component.ts:9` — renders `app-issue-view-messenger`
- `src/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.component.ts:39` — `canReply = this.issueStore.canReply`
- `src/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.component.html:1` `@let isAdmin = 'issues_update' | checkCredentials` · `:23` `[authorName]` · `:43-44` `@if (canReply())`
- `src/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.store.ts:56-60` companyId · `:61-66` authorLabel · `:71-77` messageRows
- `src/app/pages/issue-view/components/issue-view-messenger/components/issue-view-messenger-message/issue-view-messenger-message.component.ts:22` `authorName` input
- `src/app/pages/issue-view/issue-view.store.ts:62-66` isCompanyTicket · `:83-85` isMyIssue · `:87-89` canReply
- `src/app/core/interfaces/issue-message.model.ts:15` IIssueMessage · `src/app/core/interfaces/issue.model.ts:13` IIssue
- `src/app/shared/pipes/check-credentials/check-credentials.pipe.ts:11-12` — `credentials?.includes(c)`
- `src/app/core/store/user.store.ts` — `UserStore` (`user()`, `company()`, `getCompanyRole()`)
- claude-db `uses IssueViewStore`: injected by 11 components (IssueViewAdmin, Attachments, Category, IssueView, Escalation, Info, Messenger, …)
