# implement-flow — rationale

## L-041
ISTL-7708 r2 (2026-10-20): ac-specs printed AC5 !lead-detail.component.spec.ts, but the skill passed only the own lines verbatim and red: true for AC5. The Red prompt named one file (notice), so the spec-author treated lead-detail as «outside this task» and stopped; a retry round and a gate followed (~4 min). Every missing line of every criterion now goes into the Red prompt by name.

## L-052 — a red spec the plan changes is rewritten in-flow (ISTL-7856 retro-1)
Red may not touch existing tests («no change to an existing test»), so older specs the plan itself changes broke one
by one after the code: `istl-search.component.spec.ts` (the plan lists «переписані сім наявних тестів `:733`,
`:775`, `:1094`…») and `filters-search.component.spec.ts` (its host `filters-search.component.ts` is a plan step).
The once-per-`/dev-implement` «settle it yourself» allowance was already spent, so the suite FAIL on
`filters-search` (state.md «suite FAIL on filters-search.component.spec.ts (pins one call per typed query =
debounce)») went to a selector; the person waited 6 min and picked the obvious «Спек застарів — оновити». ~10 min
plus a second Check. The test for «an old spec on a changed subject» was already mechanical in the SKILL (the file
is in a plan step or under MODIFIED / REMOVED) but lived in main-loop prose with a once-per-call cap. Now the
workflow's Check matches each `stillRed` spec (or its source sibling) against the basenames plan.md `### Scope` /
`### Steps` and the MODIFIED / REMOVED Targets name (`A.planned`, or a scout reads them), sends the matches to one
spec-author without a freeze, re-runs the gate and returns them in `outdated`; only the rest reaches the selector.

## L-090 — an amendment is part of the criterion's scope (ISTL-7911 retro-1)
After a pencil check the design corrections D1–D8 went into `plan.md ### Amendments` as L-050 asks, each naming its
step («D1 → крок 15: `:host` hold-choice — … padding-top:24px»). Implement built AC7/AC8 from the original steps and
the critics accepted them: the green and critic prompts named only the `#### AC<n>` group, never `### Amendments`.
The person saw the wrong paddings on a screenshot (E34 «Ти не поробив відступи як я просчив по дизайну»); 4 items
(AC7/AC8/AC10/AC17) went into fix round 1. ~15 min, and the missed requirement was found by the person, not the
system. L-050 set where an amendment lives, not who reads it: both prompts now add every Amendments line that names
one of the group's steps, and the amendment overrides the step.

## L-092 — a Green stop on a spec the fix outdates is rewritten in-flow (ISTL-7911 retro-1)
Fix round 3 turned `cart.store.ts:511` into a serial queue; the old `cart.store.spec.ts:404` expected 2 PATCH, got 1,
and the AC31 implementer stopped («expects 2 PATCH, the serial queue (fix item :511) sends 1 — contradicts the new
spec :310»). The main loop showed «Спек застарів — оновити», a spec-author rewrote the test, Implement ran again
(~10 min, 08:43 → 08:56). L-052 rewrites such a spec in-flow, but only for Check's `stillRed`; which spec-tamper
verdict to accept is the agent's call (`flow-phase-report.md` § 3). On a fix round, a Green stop whose `stopReason` names
an existing spec whose source sibling a fix item names now goes through the same `outdated:spec-author` rewrite
(`rewriteOutdated`, shared with Check), lands in `outdated`, and Green runs once more.

## L-107 — a stale own spec on a first round
ISTL-7858 r2 (2026-10-28): the plan said REPLACE the stale block of an existing spec; the Red prompt forbids changing an
existing test, so the spec-author only added the new block, the implementer removed the field the old block read, and
Green stopped on TS2339 — a retry round to delete 12 lines. L-092 already rewrote such a spec in-flow, but only on fix
rounds. Now a first-round stop whose text carries a TS error naming the criterion's own `?` spec file (one that
existed before — ac-specs' `?` line) sends that file to the outdated rewrite and runs Green again. A fresh spec (`!`)
the implementer thinks wrong still STOPs. Retro: history/ISTL-7858/retro-3.md.

## L-112 — one outdated-spec rule for Green and Check (ISTL-7895 retro-1)
ISTL-7895 (2026-10-29 … 30): after a new plan and its amendments, Green stopped five times on specs the ticket itself
wrote that the amendment's contract had moved — r1 specs under Foundation, a helper in result.spec, `utils.spec.ts:480`
on the old events shape (TS2353), `automatch-program-card.component.spec.ts:460` expecting 4 facts instead of 5 — and
Check once on `filters-more.component.spec.ts:1904` (19 → 22 chips). Each time: a «Спек застарів — оновити» selector,
a separate spec-author, then «Повторити» (~45 min, ten selectors). The three narrow branches missed them: L-092 needs a
fix item naming the spec's source sibling (the amendment named `warm-transfer.model.ts`), L-107 only fires on a first
round on a TSxxxx error, L-052 only on Check for planned basenames. And when L-052 did fire, `rewriteOutdated` got no
failing line, the spec-author returned `"red":1`, and the flow ran the gate again regardless. Now any Green or Check
stop naming a spec the spec map owns (a Target of any row — the `outdated:planned` scout, read once, also returns
`specs`) or whose source a fix item anchors is rewritten in-flow with the failing line; a rewrite left red stops
without another gate. Retro: history/ISTL-7895/retro-1.md.
