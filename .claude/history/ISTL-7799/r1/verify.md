## round 1 · tree 4b811b505e6c159c7fed54a929e6a9b3c2251228
### Acceptance criteria
- [x] Browser — county autosave refused by the backend — PASS (by hand via authored e2e run: "AutoMatch #7", GET /subscriptions/id/<id> mocked to states/counties [], PATCH 422 "Automatch owner was removed"; Alabama > Autauga; exactly 1 PATCH, [data-testid=automatch-step-error] absent before, reads the message after, getByRole('alert') exposes it)
- [x] Browser — Continue after the refused autosave — PASS (same mocks; Continue: step error still the backend message, "Select at least one county" count 0, heading "Set your target area" visible, no new PATCH)
- unit rows (store x3, component x2) — certified by specs 12/12, not driven here
- Note: plan Risk said GET mock = `/api/subscriptions/<id>`; the wizard really loads via `GET /api/subscriptions/id/<id>` (SubscriptionsService.getById). The first draft of the test mocked the wrong URL, so the real 1-county draft loaded and Continue advanced to step 2 — a test-mocking error, not an app defect; fixed (no app change). Optimistic picker state left out of scope as instructed.
### Console / network
- clean apart from the expected mocked 422 (allowed in the test); no real PATCH reached the backend; DB not written.
### e2e suite
- `--own`: 2 passed / 0 failed (after authoring; 2 edit→run cycles for test 2)
- authored: `.claude/e2e/automatch-setup-wizard/ISTL-7799.pending.spec.ts` +2 tests (Browser — county autosave refused by the backend; Browser — Continue after the refused autosave); `e2e.sh check ISTL-7799` OK
- red-proof: both tests ✓ (removed `currentStepErrorMessage: message` from the store's error handler → both RED; code restored, worktree diff identical to pre-proof)
### Verdict: PASS (2/2 browser rows tested)

## round 2 · tree ebef929f9a2be86f2bc910466894423983fec8fd
Scope (step 3b): changed since round 1 — `auto-match-subscription.store.ts` (plan step 1 → AC1/AC2/AC3) and its spec. Both verify·e2e rows map to it; both are carried by their pending tests, run on the rebuilt serve (bundle rebuilt 15:55:30 after the 15:55:26 edit).
- [x] Browser — county autosave refused by the backend — PASS (e2e: ISTL-7799.pending.spec.ts, `e2e.sh run --own --key ISTL-7799` 2 passed, 14.6 s)
- [x] Browser — Continue after the refused autosave — PASS (e2e: same run)
- Unit: 14/14 green incl. the new "A later successful save clears the stale save error; a validation text survives a save" (store spec, fix round 1).
### e2e suite
- red-proof: carried from round 1 (break of `currentStepErrorMessage: message` in the error handler — that line is unchanged by fix round 1)
### Verdict: PASS (2/2 by e2e, 0 driven by hand)
