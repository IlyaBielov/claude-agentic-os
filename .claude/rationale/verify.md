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
own + planned tests run (`rules/e2e-repo.md` § Which tests run).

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
