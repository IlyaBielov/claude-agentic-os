## round 1 · 2026-10-15T10:39:43.929Z · tree 232f686501fe9bcc45696f1da68059c882b469f7
<!-- opened by ac-ledger.sh: drive 3 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Teammate replies… · Support sees which teammate wrote — PASS (mocked socket transport): as ilya-admin on company ticket 6ace0a44432448b06f5f775c (company set, issue.user=Robbie Schimmel owner). Local stack has no socket server (FE socketUrl = socket.ispeedtolead.com), so chat was empty; I served the 5 real DB messages via page.routeWebSocket on the issue_messages/all reply. Observed: teammate bubble (Rachael Welch, is_from_admin=false, user != issue.user) shows author 'Rachael Welch'; Owner's bubble and 3 admin/support bubbles have no author label. issue GET shape: issue.user is an OBJECT with _id (not a string), company is a plain string id; so the issue.user._id read is correct. DB read: issues/issue_messages/users (ids, names of test users only).
- [x] Company ticket renders… · Read-only support has no reply box — PASS (mocked POST /auth/token: credentials minus issues_update, issues_list kept; no DB write): company ticket 6ace0a44432448b06f5f775c and personal ticket 6acf7a20274ae25f4071d942 both show issue-reply-form ABSENT, chat wrapper present, 5 bubbles render (messages via the socket mock from row 1). Control without the credentials mock: issue-reply-form present on both. BE 403 on a support post not observed (would need a write; not attempted).
- [x] Company ticket renders… · Observer has no reply box — PASS (mocked POST /auth/token: company_users[0].company._id = the ticket's company, company_role 'observer', localStorage stl-company set): issue-reply-form ABSENT, 5 bubbles render. Paired control with company_role 'member': issue-reply-form present. (ilya-company-user login not used; no creds/state handed, so the role was mocked.)
### Console / network
- Setup note: the local stack has no socket server (FE socketUrl = socket.ispeedtolead.com), so chat messages were served by a page.routeWebSocket mock built from the ticket's real stl-dev messages; session auth came from a saved admin state (copied from :4207 to :4208, token accepted).
- Only errors: ERR_CONNECTION_REFUSED http://localhost:4200/favicon-test.png (x3) and 502 on GET :3001/api/v2/cart/summary (v2 backend, unrelated to this ticket). No ticket-related errors.
- Side check (leg 2, note not a row): Create Ticket → Lead Refund → reason + order, mocked company role 'owner' (auth/token) and orders/all docs rewritten to company 6ace0139…; personal-order baseline shows the «Send duplicate to email» toggle, company refund hides it (email card shows only «Create Ticket»). Nothing submitted.
### e2e suite
- own: no own tests (rc=0) · affected: no affected tests (rc=0) · known-red: none
- authored: none — no verify·e2e rows in the contract
- red-proof: none — no verify·e2e rows in the contract
### Verdict: PASS (3/3 criteria tested)

## round 2 · 2026-10-15T10:58:07.322Z · tree 18292741aeb0e9b7b6a06a89cfbb7ccbb394ea66
<!-- opened by ac-ledger.sh: drive 3 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Teammate replies… · Support sees which teammate wrote — PASS (mocked socket, same as round 1): ilya-admin on company ticket 6ace0a44432448b06f5f775c; page text order shows 'Rachael Welch' immediately before the teammate bubble 'TeammateMsg'; 'OwnerMsg' and Support1-3 bubbles carry no name label. Refactor did not move it.
- [x] Company ticket renders… · Read-only support has no reply box — PASS (mocked POST /auth/token: credentials minus issues_update; fresh browser context per leg, no active company, viewer ilya-admin 67a1fc2e… not the owner): issue-reply-form ABSENT on company ticket 6ace0a44… and personal ticket 6acf7a20…; chat bubbles still render. Paired control (no creds mock, fresh context): form present on both. Review-gate fix: same read-only credentials on ilya-admin's OWN real ticket 687a32f19c7b1203eb4e47de (DB: issues.user = viewer id) -> issue-reply-form PRESENT.
- [x] Company ticket renders… · Observer has no reply box — PASS (mocked POST /auth/token company_users[0].company._id = ticket company, role observer, localStorage stl-company = that id): form ABSENT on 6ace0a44…; role member: form PRESENT.
### Console / network
- Only ERR_CONNECTION_REFUSED http://localhost:4200/favicon-test.png (x3), unrelated. Note: playwright-cli `unroute` does not clear run-code routes (a stale cred mock gave one false 'absent' mid-run); controls were re-run in a freshly opened context. Observer mock needs stl-company set, else the app has no active company. DB reads only (issues by user id).
### e2e suite
- own: no tests · affected: none · known-red: none
- authored: none — no verify·e2e rows in the contract
- red-proof: none — no verify·e2e rows in the contract
### Verdict: PASS (3/3 criteria tested)

## round 3 · 2026-10-15T11:12:22.732Z · tree 6f0de6f3f422f39b0a8ab3987c59bd9c7a3253b2
<!-- opened by ac-ledger.sh: drive 3 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Teammate replies… · Support sees which teammate wrote — PASS (mocked socket, as before): ilya-admin on 6ace0a44432448b06f5f775c; page text order 'Rachael Welch | TeammateMsg', OwnerMsg and Support bubbles carry no label.
- [x] Company ticket renders… · Read-only support has no reply box — PASS (mocked POST /auth/token without issues_update, fresh context per leg): issue-reply-form ABSENT on company ticket 6ace0a44… and personal 6acf7a20…; PRESENT on own ticket 687a32f19c7b1203eb4e47de (read-only credentials). Bubbles render on all.
- [x] Company ticket renders… · Observer has no reply box — PASS (mocked auth/token company_users[0], company = ticket company, stl-company set, fresh context each): observer -> ABSENT; member -> PRESENT; company_role null -> ABSENT (new evidence); owner -> PRESENT (Owner path not hidden).
### Console / network
- No console/network inspection beyond DOM probes this round; earlier rounds showed only unrelated favicon-test.png :4200 refusals. Route is /issue/:id (not /support/issues). DB: no reads, no posts.
### e2e suite
- own: no tests · affected: none · known-red: none
- authored: none — no verify·e2e rows in the contract
- red-proof: none — no verify·e2e rows in the contract
### Verdict: PASS (3/3 criteria tested)

## round 4 · 2026-10-15T12:41:35.179Z · tree fb8c4599853f779e038210f89c8c7da644ba3c80
<!-- opened by ac-ledger.sh: drive 3 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Teammate replies… · Support sees which teammate wrote — PASS (mocked socket, as before): ilya-admin on 6ace0a44432448b06f5f775c; text order 'Rachael Welch | TeammateMsg', OwnerMsg and Support1-3 carry no label. New member view (mocked auth/token company_role member, stl-company set, plus a mocked non-admin message by the viewer 67a1fc2e…): own 'MyOwnMsg' carries 'Viewer Member', Owner's OwnerMsg NO label, Rachael's teammate bubble labelled, Support bubbles none.
- [x] Company ticket renders… · Read-only support has no reply box — PASS (mocked auth/token without issues_update, fresh context per leg): issue-reply-form ABSENT on company 6ace0a44… and personal 6acf7a20…; PRESENT on own ticket 687a32f1…; bubbles render.
- [x] Company ticket renders… · Observer has no reply box — PASS (mocked auth/token company_users[0] for ticket company, stl-company set): observer -> ABSENT; member -> PRESENT.
### Console / network
- DOM probes only; no DB writes, no posts. Route /issue/:id.
### e2e suite
- own: no tests · affected: none · known-red: none
- authored: none — no verify·e2e rows
- red-proof: none — no verify·e2e rows
### Verdict: PASS (3/3 criteria tested)
