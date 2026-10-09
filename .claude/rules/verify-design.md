---
paths:
  - "**/scenarios.md"
  - "**/plan.md"
---

# Designing verify scenarios — test the delta, not the system

Read by the planner on every plan (its always-read set, `agents/planner.md` § Project rules). Moved
out of the paths-scoped `tdd-bdd.md`, which owns the loop these scenarios plug into.

The planner writes `verify` rows with a technique, not by restating each AC once. The set size follows
the size of the CHANGE, never the number of ACs.
- **Bucket every AC by the diff, not the prose.** **NEW** (this ticket adds/changes the behavior) →
  positive + its own spec-negatives. **INHERITED** (a copy of, or shared with, something already
  shipped and proven — reuse the living spec / the capability suite) → one positive control that the
  copy is wired up. **ADJACENT** (unchanged, in the blast radius) → one smoke row per neighbour, and
  one paired-negative row for every path a removed/loosened guard used to gate (the planner's
  removal inventory, `agents/planner.md` step 2).
- **Every "must not / only / skip" clause is a scenario, paired with a positive control in the same
  run** — otherwise a silent no-op is indistinguishable from a correct refusal.
- **Technique per shape, with caps.** A boundary this ticket introduced → near-inside + near-outside
  (+ far only when far has its own branch); a copied boundary → one in-window control. States (lead
  status, order, subscription) → state-transition rows, including one invalid transition. Rejections
  that differ only in flavour (null / missing / empty) → one row. Logic that DIFFERS per type
  (exclusive / sale / raw checkout) → every type; behavior identical across types → pairwise.
- **Money paths assert the split**, not "paid": which balance was charged how much, and whether the
  card was charged at all (`rules/domain-knowledge.md`).
- **No-verdict rule:** a scenario whose Then cannot be reached deterministically on dev (wall-clock
  instants, a cron with no manual trigger, shared data a teammate can change) is not a scenario — a
  note in the plan's Risks instead.
- **Blocked precondition ≠ failure.** When a scenario needs something only the user may authorize
  (a global setting, a cron trigger, a DB fixture), the plan names it up front; at verify an unmet
  precondition is `🟤 SKIPPED (<gate>)`, never FAILED.
