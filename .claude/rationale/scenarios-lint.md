
## L-031
ISTL-7711 (2026-10-19): the MODIFIED block "Elements pinned to the bars ride with them" carried only the new scenario; spec-sync replaces a block by name, so 4 living scenarios of ISTL-7767 would have been deleted. The reviewer caught it, not the lint. The lint now fails a MODIFIED block that neither restates each living scenario verbatim nor names it in _Was:_; the planner.md prose that asked for it was removed (−201 B). First run also flagged ISTL-7706:70 and ISTL-7708:75.

## L-059
ISTL-7858 (2026-10-23): the unit Target cells said `…price-budget.component.spec.ts` and a bare `price-budget.component.spec.ts`; the real file is `auto-match-subscription-price-budget.component.spec.ts`. Check 5b passed them (the cell has a `.spec.ts`), so the lint was CLEAN; every Red-stage `fe-check ac <n>` (11:46:37–40) recorded FAIL with «spec missing», which `red-proof.sh` does not count as a red run, and the spec-author expanded the cells only after those runs. red-proof gave UNPROVEN on 4/4 criteria, `state.md` got a wrong reason («the first run was already after the code»), and review accepted it on a `--prove` against origin/main — a weaker proof for every criterion, ~3 min. Check 5b' resolves a unit Target the way `lib/ac-specs.ts` does (exact path, else exact basename, tracked or untracked) and, when nothing resolves while exactly one longer spec ends with that name, names the full path at the Plan gate. A new spec not written yet still passes (no longer file ends with its name).

## L-069 — § 5d: a ★ is proven on the tree before the push (ISTL-7711 retro-2, 2026-10-26)
ISTL-7711's ★ AC5 «Before and after each step recorded» had When «FE-IMPACT пишеться». /dev-push writes FE-IMPACT at
step 8, after ship-preflight, which refuses a push with an unproven ★ — so verify left it 🟤 for five rounds, the
push stopped twice on «Докази», and the merge gate needed a separate verify agent and a re-upload (~20 min). The
map row already had a working Target (`audit/*.json` + a live `npm audit`); the scenario and the row disagreed.
§ 5d flags a ★ whose scenario's When names FE-IMPACT or /dev-push. Checked over every work/ and history/
scenarios.md: one finding (this one), no false hits; matching FE-IMPACT anywhere in the row gave 2 false hits.

## L-087 — one title per runtime route (ISTL-7708 retro-5)
ISTL-7708 (2026-10-27): the amendment left two e2e map rows titled «Font Awesome classes are replaced … · Admin routes
render no Font Awesome glyph and every icon from the sprite» (★ — the route walk, `own` — `spriteRequests.length ===
1`). `ac-ledger --drive` refused («ambiguous between e2e and e2e rows»); a patch to `lib/ac-ledger.ts` rowsOf let it
through, but `ac-status --ship` still read the 🟤 sibling over the ★ PASS (UNPROVEN=1). The `own` row was dropped from
the map and a separate proof round 8 run. ~5 min. The cause: only `lib/verify-round.ts` tells rows of one title apart
(`k=<n>`, `route:`) and only across routes; rowsOf and `ac-status --ship` read a row by its title. § 5f now flags two
non-unit map rows of one title on one route at the plan gate (fold the `own` check into the ★ Assert, or its own
Scenario), and the rowsOf exception was removed (−197 B).
