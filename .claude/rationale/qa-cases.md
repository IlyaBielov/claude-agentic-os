# qa-cases — why it is the strong model, tries its cases and declares its writes

2026-11-10, `os-implement-2026-11-10.md` steps 11 and 15 (the ISTL-0796 sandbox run and three live tickets).

- The cases are what the implementer builds against (it reads them before any code) and what verify runs. A weak
  case costs twice: ISTL-0796 — 5 of 18 cases were on BE criteria the research had already put out of the FE's scope
  (BLOCKED at Review), 6 save cases could only be run on a mocked response, 2 direct-request cases were BLOCKED.
- It ran on sonnet / medium while the planner beside it took 10–20 min on the strongest model: the time was there.
  Now opus / high, and while the planner works it walks each P1 case on the serve up to the action (the route opens,
  the control exists under that name) and finds the account on dev — a step that cannot be done is rewritten now,
  not found at Review as BLOCKED.
- `Джерело:` — a failure is judged against the source, and a case with no source is an invented expectation.
- `Запис:` — the person's word 2026-11-10: saves go through the app for real so the BE is checked too
  (`rules/flow-dev-db.md` § Writes). The line is the declaration the plan gate shows and the ledger enforces.
- A revise changes only the cases a checker refuted, without the plan: the cases stay a second, independent reading.

Not done on purpose: a second blind run of all cases after the critic (it would see the same thing), a loop until
the critic is silent (one revise + one recheck; the rest is the person's question).
