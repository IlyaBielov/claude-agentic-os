---
paths:
  - "**/scenarios.md"
  - "**/plan.md"
---

# Designing verify scenarios — test the delta, not the system

Read by the planner on every plan (its always-read set, `agents/planner.md` § Project rules). Moved
out of the paths-scoped `flow-tdd-bdd.md`, which owns the loop these scenarios plug into.

The planner writes `verify` rows with a technique, not by restating each AC once. The set size follows
the size of the CHANGE, never the number of ACs — with one fixed point per criterion, below.

## One headline test per criterion
The person reads the criteria top to bottom, in the ticket's order, and under each one wants to see the
test that says it holds (`agents/planner.md` § Spec map — the tree):
- **Every criterion this round proves has exactly one `★` row** — its acceptance test as the person reads
  the criterion. `★ verify·e2e` whenever a browser can observe it (DOM, network, console — a response
  size, a 404, a warning are observable); `★ check` (a deterministic command and its expected output)
  only for what no browser sees (a build, the dist, a grep), the reason in Assert via.
- A criterion no browser can reach deterministically (the no-verdict rule below — an event only a second
  account produces) → `★ unit (no e2e: <why>)`, the reason required — a `### Decisions` line, named at the Plan gate, not asked.
- The ★ follows the bucket: **NEW** behavior → a new test; **INHERITED** → the existing test id, no new
  test; a criterion the plan defers or calls already true → no ★.
- **The person put e2e off** («no e2e this round»): the row stays `verify·e2e (test deferred — user, <gate>)`
  — driven by hand this round, not authored, an `e2e-todo` for `/dev-close` — never re-routed
  `verify·manual`, which would hide the owed test and leave the criterion without a headline.
- **Everything else under the criterion is a sub-criterion** — an edge, a paired negative, our reading,
  our guard, the person's decision — and each is a test (`unit`, `verify·e2e`, `check`); the caps below
  bound how many. `verify·manual` is evidence for a judgment, never a sub-criterion.
- ADJACENT smoke rows and regression guards that answer to no criterion stay bare `own — …` («Поза AC»).

## Technique
- **Bucket every AC by the diff, not the prose.** **NEW** (this ticket adds/changes the behavior) →
  positive + its own spec-negatives. **INHERITED** (a copy of, or shared with, something already
  shipped and proven — reuse the living spec / the capability suite) → one positive control that the
  copy is wired up. **ADJACENT** (unchanged, in the blast radius) → one smoke row per neighbour, and
  one paired-negative row for every path a removed/loosened guard used to gate (the planner's
  removal inventory, `agents/planner.md` step 2).
- **Every "must not / only / skip" clause is a scenario, paired with a positive control in the same
  run** — otherwise a silent no-op is indistinguishable from a correct refusal.
- **Technique per shape, with caps.** A boundary this ticket introduced → near-inside + near-outside
  (+ far only when far has its own branch); a copied boundary → one in-window control. A boundary
  «mirrored» from a deployed one is INTRODUCED when the diff adds its branch. When the input is
  snapped / rounded / clamped before the comparison, near-inside is a RAW value that lands ON the
  boundary after the snap (year `1920` → stop `1900`), and its Then names the payload, not only the
  field text — ISTL-7787: typed Min 1920 snapped to the floor and dropped the filter. States (lead
  status, order, subscription) → state-transition rows, including one invalid transition. Rejections
  that differ only in flavour (null / missing / empty) → one row. Logic that DIFFERS per type
  (exclusive / sale / raw checkout) → every type; behavior identical across types → pairwise.
- **Money paths assert the split**, not "paid": which balance was charged how much, and whether the
  card was charged at all (`rules/code-domain-knowledge.md`).
- **No-verdict rule:** a scenario whose Then cannot be reached deterministically on dev (wall-clock
  instants, a cron with no manual trigger) is not a scenario — a note in the plan's Risks instead.
- **Shared dev data** (a Then that depends on records a teammate can change) stays a scenario, routed
  `verify·manual`: the hand-driven read is the evidence, and no durable test asserts shared data
  (`rules/flow-e2e-repo.md` § Data). That row is never a `★` (a `★` on a hand check does not count). When it
  is a criterion's only proof, the criterion has no valid `★` yet: the plan lists it under
  `### Open questions` (how the person wants it proven — a fixture, an FE mock, or accepting the manual
  read), so the gate asks it; it is never parked in Risks. Accepting the read makes that row the headline:
  `★ verify·manual (accepted — user, plan gate)` — at push it needs a PASS row on the tree being shipped. This rule owns the case; `flow-tdd-bdd.md` points here.
- **Blocked precondition ≠ failure.** When a scenario needs something only the user may authorize
  (a global setting, a cron trigger, a DB fixture), the plan names it up front; at verify an unmet
  precondition is `🟤 SKIPPED (<gate>)`, never FAILED.
