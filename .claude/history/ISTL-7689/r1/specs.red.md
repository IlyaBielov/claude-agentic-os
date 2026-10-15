# ISTL-7689 · RED baseline (fix round 2)

Combined run: `fe-check.sh ISTL-7689 test` on 2 files — 3 red / 16 green (19), tree 535b54a79, 56 s, warm runner.
All 3 reds fail on an assertion against existing symbols — no compile, import or setup error.

## AC1 — `src/app/pages/issue-view/components/issue-view-messenger/issue-view-messenger.store.spec.ts`
- 🔴 ★ Scenario: Support sees which teammate wrote › should label the buyer teammate and leave the owner and admin rows unlabeled — `expected [null, null, null] to deeply equal ['Buyer Person', null, null]` (companyId is viewer-scoped → support gets no label)
- 🟢 Scenario: Support on a personal ticket sees no author › should leave every row unlabeled — guard for the new company-ticket gate
- 🟢 Scenario: Support's reply payload is not widened › should not post a company entry on a company ticket — guard: companyId stays viewer-scoped
- 🟢 Scenario: Teammate's message shows its author — existing test kept, now wrapped; regression of the member view
- UserStore fake gained `activeCompany` + `viewer` signals (reset in beforeEach to company C + buyer).

## AC2 — `src/app/pages/issue-view/issue-view.store.spec.ts`
- 🔴 ★ Scenario: Read-only support has no reply box › should refuse reply on a company ticket — `expected true to be false` (:129)
- 🔴 ★ same › should refuse reply on a personal ticket — `expected true to be false` (:136)
- 🟢 Scenario: Support who can update keeps the box › should allow reply — guard of the opposite credential mix
- 🟢 Scenario: Ordinary user without support credentials keeps the box › should allow reply on a personal ticket
- 🟢 Scenario: Reply allowed / refused by role — 3 existing cases, wrapped unchanged
- UserStore fake `user` is now a computed `{ _id, credentials }` over a `credentials` signal (default `[]`).
- The two existing `isMyIssue` describes are untouched and carry no `Scenario:` wrapper (earlier round's scenarios).

## round 2 — fix round 1 (from review) · AC2 · `issue-view.store.spec.ts`
Run: `fe-check.sh ISTL-7689 test issue-view.store.spec.ts` — 2 red / 9 green (11), warm runner, 54 s. Both reds fail on an assertion.
- 🟢 Scenario: Read-only support has no reply box — fixtures now a real support viewer (not owner, no active company, credentials ['issues_list']); assertions unchanged, still false; each case also asserts `isMyIssue()` false.
- 🔴 Scenario: Read-only support keeps the box on their own ticket › should allow reply on the user own personal ticket — `expected false to be true` (:146)
- 🔴 same › should allow reply for a buyer of the active company on its ticket — `expected false to be true` (:155)
- UserStore fake: `as unknown as IUser` → single `as IUser` on a typed computed (review 🟡).

## round 3 — fix round 2 (from review, pre-existing bug) · AC2 · `issue-view.store.spec.ts`
Run: 3 red / 11 green (14), warm runner, 46 s; all reds on an assertion.
- 🔴 Scenario: Company role not loaded yet gives no reply box › should refuse reply — `expected true to be false` (:179)
- 🔴 same › should allow reply once the role resolves to buyer — red at the null-state assertion (:186); buyer → true reached after the fix
- 🔴 same › should refuse reply once the role resolves to observer — red at the null-state assertion (:197)
