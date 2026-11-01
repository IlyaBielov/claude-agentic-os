---
paths:
  - "**/qa-cases.md"
  - "**/verify.md"
  - "**/plan.md"
---

# QA cases — test what QA will test

The `qa-cases` agent writes `work/<KEY>/qa-cases.md` from the ticket, its comments, the mockups and the BE —
blind to the plan (`agents/qa-cases.md` owns the format). The person reads the cases at the plan gate, the
`verify` agent runs them at Review (`agents/verify.md`). WHY (2026-11-01, ISTL-7895): 10 of 11 bugs QA returned
came from understanding the ticket wrong or from the FE↔BE contract — not from code a spec could catch. A case
written from the ticket alone, compared with the plan by the person, catches the first; `Запит` + `БД` catch
the second.

## What a case is
One thing a user does and three things it must lead to:
- **Екран** — what the user sees: text, a button's state, a message.
- **Запит** — the request the FE sends: method, path, the fields and their values; «не йде запит» is an
  expectation too. This is where QA found our bugs (a field missing, a value that never reached the BE, a save
  split into two requests).
- **БД** — the stored document after the action, read back read-only (`rules/flow-dev-db.md`); «—» when nothing
  is written.
Plus `Хто` (role and account state) and `Кроки` with concrete values. Expected values come from the ticket or
`rules/code-domain-knowledge.md`, never invented.

## P1 / P2
- **P1** — each AC's main path, and every case where the request or the DB is the point. Every AC has at least
  one P1. A case in scope that was not run at all (`NOT-RUN`) makes the round PARTIAL; a BLOCKED case never does.
- **P2** — an edge the ticket or a comment names (an empty field, a toggle off, a BE error). No case for
  behavior the ticket never mentions.

## Size per lane
- **S** (≤ 5 files, a QA return) — 3–5 cases; a return's case reproduces what QA saw.
- **M** — up to 10 P1 + a few P2.
- **L** (> 15 files, a new screen) — as M per screen; still one case per thing QA would try, not per edge.
A fix round re-runs only the failed cases and those whose steps touch the fixed files.

## A failure has a cause
- **код** — the app does something other than the case says, and it can be shown: action → what was seen
  (screen / request / DB) → what was expected. Only this becomes a fix item (`fix-list.sh`).
- **дані** — dev lacks the data the case needs (an account state, a valid profile value), or the case would need
  a write to the dev DB. `BLOCKED`, a note at push; mock with `page.route` when the mock still reaches the check.
- **середовище** — a flag off (`gb.sh`), the BE down, Cloudflare Access, dev 5xx on every call. `BLOCKED`, a note.
A case the verifier is not sure about is not FAILED — it says what it saw.

## Contradictions
Two people who say different things about what the user gets: the case is written for each reading and marked
`❓ суперечність: <хто> vs <хто>`. The plan gate asks it — the agent never picks, even when a source calls one of
them «the decision».

## Unit tests are separate
The plan names the unit specs the implementer writes after the code (`angular-unit-testing` skill); they prove
logic, not the feature. A criterion only a browser can show is proven by its QA case, not by a spec.
