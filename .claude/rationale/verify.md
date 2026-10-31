# Why `agents/verify.md` says what it says

Not loaded by any agent or rule: the incident or reasoning behind a verify imperative, so the agent's
own file carries the rule only.

## The report file is the deliverable
The verify agent is the most turn-hungry agent in the system: a 20-criterion checklist does not fit in
one run, and a cut-off run returns its last sentence as its "result". An interrupted run that left 12
honest verdicts on disk is a success; a run that tested everything and reported nothing costs the whole
run again.

## `repro:` generalized to every route
A fix often moves the defect to the next route or state on the list, so the repro names all of them, not
only the one that failed. With it the implementer proves the fix until clean, and the next verify round
carries the row instead of re-driving it by hand.

## No `run affected`
2026-10-15: the computed `affected` run left the flow — it ran every round and slowed the machine; only
own + planned tests run (`rules/flow-e2e-repo.md` § Which tests run).

## Mock before you skip
ISTL-7706: three rows skipped as «shared-data write» in round 1 passed with exactly these mocks
(`page.route` on the response after the write, an event injected on the polling transport) in rounds
2–3, after the person asked.

## `open` wipes a loaded state
Found 2026-09-10: `open <url>` creates a fresh page/context, so the localStorage token `state-load`
injected is gone before the app boots; the onboarding guard bounces to `/auth/signup` with zero 401s,
which reads like a backend fault but never is.

## Criterion by criterion when authoring
The person reads the criteria top to bottom and wants each one closed before the next opens; one run per
test is the norm. A test that needs a fourth edit→run cycle is asserting timing or data, not behavior —
hence the 3-cycle budget.

## The verdict word on the `### Verdict:` line
The HUD and the gate parse it from that line; a bare `### Verdict` head with the word below it leaves the
round unread. Row names are scenario titles verbatim because the HUD ticks criteria by title match.

## Sweep before you write a repro
ISTL-7707 lost rounds 3–9 to one page per round: each round's `repro:` named only the route that had
failed, the fix cleared that page, and the next round found the same component failing on the next route.
Hence the sweep (`claude-db.sh uses <Component>` · `route`), every failing site in the one `repro:`, and the
`swept: <n routes, m failing>` sub-line.

## A run's cost is its tests
Measured 2026-10-16: 13–23 s per test, the `e2e.sh` wrapper adds ~3 s. A green test re-run «to confirm»
costs as much as a new one, so only the red ids are re-run after an edit.

## DB read-back
A green toast over a failed write is a real bug: the UI reports the request it sent, not the document the
backend kept. The read-only `mongodb` read after a write is what catches it.

## Identity before a money action
A reused browser session can belong to another role; a purchase under the wrong account invalidates every
DB check that follows it, because the documents land on the wrong user.

## One playwright-cli session per KEY
Parallel verifies (two tickets in two sessions) must never share a browser: a shared session mixes their
logins and their snapshots, and `close-all` from one kills the other's run.

## Leave no background task behind
A live background task keeps the agent «running» after its report, so the caller never sees it finish.

## The tree id, not `git diff`, proves the restore
`git diff` misses untracked new files, so a red-proof break left in a new file would pass a diff check;
`ws.sh tree_id` hashes the whole worktree and is the id every later script compares.

## Mock before you skip — the mock is the input
The mock is the input, the FE's behavior is what the row proves; a mocked response is not a weaker PASS.

## The verify workflow (2026-10-26)
One agent drove every criterion, authored the tests, ran the red-proof and wrote the report, in two legs the
main loop stitched with `SendMessage`. Each part cost: a 20-row checklist ran past the turn cap (PARTIAL, a
«Перевірити ще раз» round), the hand-off between the legs hung (ISTL-7708, SubagentHandback), a lost agent
meant a fresh one told to «continue round N», and the same agent that wrote a test also certified it with the
red-proof. `workflows/verify-flow.js` splits it: a fresh driver per criterion group (a cut-off one leaves ⏳
rows a second driver takes — the resume is the workflow, not a message), the e2e run detached
(`verify-suite.sh`), a separate `e2e-author`, and the red-proof by a verify agent that never wrote the test.
Two browsers at once, not more: drivers share the saved logins, `stl-dev` and one `ng serve`.

## The ledger writes verify.md
Parallel drivers editing one markdown file clobber each other, and a row named loosely (`A1`, a shortened
title) ticked nothing until `ac-status.sh` flagged it after the round. `ac-ledger.sh record` takes the lock,
replaces the row in place and refuses a title that is not the map's verbatim at the moment it is written. The
`### Verdict` line is counted by `close` from the rows — the word an agent used to choose.

## A check row needs its run
ISTL-7793: AC9 and AC10, both `check` rows, were marked PASS without running their commands; the person asked
for the run and a second verify round followed (~7 min). `ac-ledger.sh check <k>` runs the command and keeps
its output in `checks/`; `record` refuses a check row without that file or a `by hand:` reason.

## A carried e2e row with no test is driven again
A `verify·e2e` row proven by hand while authoring could not run (`e2e.sh doctor` ✗, a stopped author) was
carried round after round and its criterion never got its test. `ac-ledger.sh plan` re-opens it until the
test exists in the e2e worktree.

## The own run again after the e2e code moved
ISTL-7684: leg 2 edited `LeadsFeedPage`, its 7 users never ran at Review and the gate said «no changed tests»;
they went red at `/dev-push`. The workflow re-runs `own` (which takes every user of a changed Page Object)
whenever the author changed a file, and a red there is diagnosed by a verify agent, not by the author.
