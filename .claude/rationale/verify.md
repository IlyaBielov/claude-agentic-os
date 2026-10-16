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
