# plan-panel — rationale

## L-040
ISTL-7708 r2 (2026-10-20): the critic refuted 6 premises with git evidence (lazy MainComponent, premium-welcome already deleted on dev, sprite id clash, kebab-only check-icons regex, sprite size from dev, guest always sees the old card). The rule that re-owns a false premise to the planner ran BEFORE the gap merger; the merger's «person when any copy is» handed all 6 back to the person, the revise fixed only 3 planner gaps, and the main loop ran the planner a second time (~7 min). Re-owning after the merge sends them to the revise, which runs anyway.

## L-070 — every person-owned blocking gap is asked (ISTL-7711 retro-2, 2026-10-26)
The critic wrote 13 person-owned blocking gaps; `disputes.slice(0, 3)` asked 3 in the critic's own order and the
gate named the other 10 as «див. plan-critic.md» (a 55 KB file). Among the unasked: eslint 10 may redden
`npm run lint` on files nobody changed («40 no-useless-assignment»), and the AC9 bundle rule «unchanged or smaller»
against the semver bump — both later cost a review round and a red dev (~15 min plus friction 1). «≤ 3, the rest
named» was sized for 1–5 items and «riskiest» was only the order. Now the panel returns every dispute and the gate
asks them like Open questions, 4 per call (+1 call per 4 beyond 3; a ticket with ≤ 3 sees no change).

## The panel's measured cost (moved from `skills/dev-plan/SKILL.md` § 2 by L-088)
Measured on the ISTL-7793 r2 backtest: 7 agents, ~26 min without a map; the critic alone caught the escapes of
ISTL-7793 and ISTL-7689 that each cost a round (`history/<KEY>/retro-1.md`).
