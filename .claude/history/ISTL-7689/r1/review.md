## round 1 · 2026-10-15 · single reviewer · diff HEAD (b97a0b01d) → working tree, 4 files / 254 lines

### Blocking
- none

### Non-blocking
- 🟠 `src/app/pages/issue-view/issue-view.store.ts:84-98` — `canReply` hides the reply box from users the BE accepts. The plan Decision «BE 403 does not depend on the ticket type» is wrong: `ispeedtolead-be/controllers/issueMessages.js:212-221` returns 403 only when `!fromUser && !isSupport`, where `fromUser` = ticket owner OR `canWriteToCompanyIssue` (Owner/Admin/Buyer of the ticket's company, `issues.helper.js:41-45`). Failing inputs with credentials `['issues_list']`: (a) own personal ticket — box hidden, BE would accept; (b) buyer of company C viewing a company-C ticket — box hidden, BE would accept. The RED specs `issue-view.store.spec.ts:122-138` model exactly those two cases (viewer = owner / company buyer), not real support. Also wider than the research gate's «в адмінці». Not reachable on dev today (no account has issues_list without issues_update). Fix: `canReply = !(isCompanyTicket && observer) && (isMyIssue() || !isReadOnlySupport())`; specs: refuse cases use a viewer who is neither owner nor in the company; add «member with issues_list keeps the box».
- 🟡 `src/app/pages/issue-view/issue-view.store.spec.ts:46-48` — new `as unknown as IUser` double cast (typescript.md:12); `computed<IUser>(() => ({ _id, credentials }))` compiles.
- 🟡 `src/app/pages/issue-view/issue-view.store.ts:92` — `isReadOnlySupport` exposed on the store API with no consumer; keep it local to the `withComputed` closure.

### Pre-existing
- none

### Verified OK
- spec-tamper: 12 frozen files byte-identical; round-1 tests only re-wrapped in `describe('Scenario: …')`.
- delta-conformance: both MODIFIED requirements exist in the living spec (`company-lead-refund/spec.md:132,145`), all 4 old scenarios restated, 3 new each.
- label logic: support/member/personal, company string vs {_id}, null user, admin in own company — all correct; `issue.user` populated on getById/update/solve.
- `companyId` stays viewer-scoped; `canReply` read only by `issue-view-messenger.component.html:43`.
- every new spec fails if its behavior is deleted.

## round 2 · 2026-10-15 · single reviewer · fix delta 232f68650 → 18292741a (issue-view.store.ts, issue-view.store.spec.ts, +31/−12)

### Blocking
- none

### Noted
- `issue-view.store.ts:83` — docblock of `isReadOnlySupport` still says «the BE refuses their replies»; true only on tickets the viewer neither owns nor belongs to (the `canReply` comment at :93 states it correctly).
- `issue-view.store.spec.ts:122-136` — «refuse on a company ticket» uses a viewer with no active company; a viewer active in company D on a company-C ticket would test the mismatch directly. Current fixture is correct and fails if the check is removed.
- `issue-view.store.spec.ts:142-157` — the «keeps the box» cases don't assert `isMyIssue()` true (hygiene; both were red under the round-1 formula).
- `issue-view.store.spec.ts:46` — single `as IUser` on a partial fake; acceptable.

### Pre-existing
- 🟣 `issue-view.store.ts` canReply — while the active company's role is still `null` (`company_users` not loaded), `canReply` is true on a company ticket even for an observer. Same before this ticket, same for non-support users.

### Verified OK
- BE parity matrix for `['issues_list']` vs `issueMessages.js:212-221`, `issues.helper.js:41-45`, `companyUsers.js:18-21` — matches in every row.
- `isMyIssue` expression unchanged (moved to a local const, same key); consumers unaffected.
- `isReadOnlySupport` had no outside reader; `canReply` read only by `issue-view-messenger.component.html:43`.
- No spec weakened (spec-tamper CLEAN vs round-2 freeze); mutation check: every conjunct is pinned by a spec.

## round 3 · 2026-10-15 · single reviewer · fix delta 18292741a → 6f0de6f3f (+43/−6) · cap lifted by the user
### Blocking
- none
### Noted
- `issue-view.store.ts:93-101` — a mid-session `completeLogin` with a list that drops the active company (`company.component.ts:229`, `set-password.component.ts:289` `?? []`) leaves `company()` stale → role null → box hidden; correct (the user is no longer a member, BE would refuse), not a regression for a replying member.
- `issue-view.store.spec.ts:47` — the fake `getCompanyRole` ignores the active company; the tie lives in `user.store.ts:172-182`, unchanged.
- `issue-view.store.ts:83`, `:93` — ~140-char one-line docblocks; wrapping would match the file. Style.
### Verified OK
- No path leaves an owner/admin/buyer with a null role on a company ticket: `getCompanyRole` is reactive; `company()` is set only from `company_users`; reload runs `login()` then `setCompanyUsers()` synchronously; BE always sends `company_role` (default 'observer', owner row 'owner').
- No spec weakened: 3 `it`s added, no existing line changed; earlier scenarios set `role` explicitly.

## round 4 — fix round 3 delta · single reviewer · 2026-10-15
No blocking findings. The rule matches fix-list round 3; `issue.user` is a populated `IUser` (issue.model.ts:16); `_userStore` still used by `companyId`; the spec fails under the old rule.
### Noted
- 🟡 issue-view-messenger.store.ts:66 — an issue without populated `user` would label every non-admin message; not reachable with today's typing/endpoints, same as the old support path.
- 🟡 spec:169 — no member-view case for a third teammate; the support scenario covers it for the same viewer-independent rule.
- 🟡 FE-IMPACT — already rewritten; re-read before upload.
