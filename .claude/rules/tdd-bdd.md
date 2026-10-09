---
paths:
  - "**/scenarios.md"
  - "**/plan.md"
  - "**/*.spec.ts"
  - "**/specs.red.md"
  - "**/spec-tamper.md"
  - "**/fix-list.md"
  - "**/review.md"
  - "**/verify.md"
  - ".claude/specs/**"
  - ".claude/e2e/**"
---
# BDD → TDD → Feature (CRITICAL — governs the delivery loop)

Features are delivered **outside-in**: the business contract is written first, the failing
certification second, the code last. This rule is authoritative for the `/dev-*` phase flow and is
read by the **planner**, **spec-author**, **implementer**, and **reviewer**. Full spec-writing
mechanics live in the `angular-unit-testing` skill (`references/philosophy.md`); this rule is the
*process* those specs plug into.

## The loop (three layers, in order)
1. **BDD — the contract (Plan phase, planner).** Every acceptance criterion becomes one or more
   `Given / When / Then` scenarios, plus a **spec map** (scenario → target spec file → kind:
   store/service/component/pipe/directive). The human approves the scenarios at the Plan gate —
   **the approved scenarios ARE the contract.** The spec map's AC cell records where each scenario
   comes from (`AC3` · `AC3*` our reading · `own — why` · `user — where decided`, `agents/planner.md`);
   whoever adds or rewrites a scenario after a gate answer (plan, verify, a fix round) writes
   `user — <gate>` there.
2. **TDD red — the certification (Specs phase, step 4, `/dev-specs` → spec-author).** Write the specs from the scenarios
   and run them. Each MUST **fail for the right reason** — an assertion or a missing implementation,
   **not** a compile/import/setup error. A spec that errors on setup certifies nothing. Output the
   red run as proof (`specs.red.md`) and freeze the specs themselves (`spec-tamper.sh <KEY> snapshot`
   → `specs.red/`): steps 5 and 7 diff against that copy, not against prose. No feature code is
   written in this phase.
3. **Feature — green then refactor (Implement phase, implementer).** Write the **minimum** code to
   turn the red specs green, then refactor with the specs green.

## Capability specs — the deployed-truth baseline (the loop's memory)
The per-ticket loop above is **ephemeral**: its scenarios describe one change and are thrown away.
The **capability spec** layer makes behavior persist. It is authoritative and read by the planner,
spec-author, and reviewer. Format + registry: `.claude/specs/README.md`.
- **Living spec = deployed truth.** `.claude/specs/<capability>/spec.md` describes what the FE
  **actually does today**, as `### Requirement:` (SHALL) blocks each holding `#### Scenario:`
  Given/When/Then examples. One capability per feature-area (kebab-case, mirrors folder-by-feature).
- **Scenarios are a DELTA against it (Plan phase, planner).** Layer-1's scenarios are grouped
  `## ADDED` / `## MODIFIED` / `## REMOVED` Requirements *against the living capability spec* the
  ticket touches. The planner reads that spec FIRST — to reuse behavior it already covers and to make
  any change to existing behavior an **explicit** MODIFIED/REMOVED the human signs off, never silent
  drift. New capability (no spec yet) → the whole contract is a fresh all-`ADDED` seed. The
  ADDED/MODIFIED/REMOVED grouping is orthogonal to the `unit`/`verify` routing — every delta scenario
  still gets a route and (if `unit`) a RED spec at step 4 (Specs).
- **Merge-back happens only after ship (`/dev-spec-sync`).** The living spec records *deployed*
  truth, so a ticket's delta is folded in **only after its PR merges** — never at Plan/Ship. The
  merge is deterministic: ADDED appended, MODIFIED replaced by requirement-name, REMOVED deleted by
  name, provenance stamped; gated on a human before/after diff. `/dev-spec-sync <KEY>` is the only
  writer of `spec.md` — never hand-edit one.

## Capability e2e suite — the executable twin of the living spec
The living spec (above) is deployed truth in prose; **`.claude/e2e/<capability>/` is the same truth as
running tests**, authored by `/dev-e2e` and anchored to the capability, never to a ticket — which is
why `/dev-spec-sync`'s teardown of `work/<KEY>/` cannot take one with it. Rules that bind:
- **Named from the spec.** `describe` = `### Requirement: <name>` verbatim, `test` = its
  `#### Scenario: <name>` verbatim. That naming is the traceability link between prose and proof —
  `e2e.sh coverage` / `check` / `promote` match by it, never by "a folder exists".
- **Pending until spec-sync — the suite and `spec.md` change in the same step.** A ticket's tests live
  in `<capability>/<KEY>.pending.spec.ts`, run only under `e2e.sh run … --key <KEY>`, and are promoted by
  `/dev-spec-sync` with the delta (MODIFIED/REMOVED describes cut by name). A test of unmerged work in
  the shared files is red on every other tree — exactly the cry-wolf this suite must never do.
- **A red e2e is never "fixed" by editing the test.** Same prohibition the implementer has: diagnose
  first (`REGRESSION` vs `STALE` selector), and only a STALE verdict may change a locator — with the
  human approving. Deleting or `.skip`-ping a test to green a run is a BLOCKING finding.
- **Only the script leaves a test out, and it says so.** `e2e.sh run --key` skips a promoted
  `<OTHER-KEY>.spec.ts` whose ticket is not in the tree's base (merged to dev, the tree cut from main),
  and outside `--diff` the quarantine: a capability-file test red on 2+ trees for 2+ days and green
  nowhere since. Both are named in the run's header, the quarantine also in `e2e.sh status` /
  `e2e.sh quarantine`; `--diff` still runs the quarantine, so a green there lifts it. An agent never
  adds to either list.
- **Never assert shared `stl-dev` data.** Row counts, a specific lead, anything a teammate can change:
  that scenario is `manual`, not a test.
- **Visual baselines are approved, not generated.** `@visual` tests run only under `--visual`; a
  baseline is re-approved by a human (`e2e.sh baseline`), never updated in the same breath as a fix.
- **The ticket's own tests run before the hand-driven pass** at step 6 (Verify, `--own`) — a
  `verify·e2e` row is authored on its first PASS and from then on carried by its test, not re-driven.
  The whole suite runs once, diffed (`--all --diff`: only a NEW red blocks), at the Commit & PR gate.
  An unchanged tree is not run twice (`e2e.sh`'s run cache). It is local-only: nothing
  in CI enforces it, so its staleness (`e2e.sh status`) is part of reading its verdict.

## Hard constraints
- **No feature code before a red spec.** If a change has testable behavior, its certification exists
  and is red first. (Escape hatch below for non-behavioral work.)
- **The implementer MUST NOT weaken the contract to pass.** Do not edit, delete, `.skip`, or relax
  the assertions/scenarios in a spec to make it green. If a red spec is itself wrong, STOP and report
  — the contract is fixed with the human/spec-author, never quietly by the implementer. Adding *new*
  specs is fine; gutting existing ones is a BLOCKING review finding.
- **Author ≠ implementer ≠ certifier.** The spec-author writes the contract's specs; the implementer
  makes them pass; the reviewer certifies both. Same separation as writer≠reviewer.
- **Black-box, semantic, risk-weighted.** Specs test public behavior through the DOM/public API
  (never private members), use `Given/When/Then`-shaped `describe/it` names, and cover the risk per
  `angular-unit-testing`'s coverage strategy (100% branch on logic; template paths on UI).
- **Regression contract + faking discipline** (detail in `angular-unit-testing`
  `references/philosophy.md`). Every spec must **fail if the behavior it certifies were deleted** — a
  spec that only asserts values you stubbed in certifies the fake, not the unit. Fakes are **typed
  subsets** of the real dependency (`Mocked<T>`/`Pick`), never `as any`; assert both the produced
  result and the collaborator call; capture-then-assert **outside** any `subscribe`/callback (an
  `expect` inside it passes vacuously when nothing emits); cover the unhappy path, not just the happy
  one.
- **Unit of work + outbound contracts** (detail in `angular-unit-testing` `references/test-design.md`).
  The unit is a method/function/class contract — for a component, inputs → outputs → delegated calls;
  the DOM *observes* it, never replaces it (a spec file that is mostly "tag exists" chose no unit).
  And `toHaveBeenCalled()` is not a contract: pin the **payload shape** of every outbound request the
  unit composes, especially BE-boundary snake→camel remaps (`client_secret` → `clientSecret`) — a
  success-returning mock greens a swapped argument. Money/identity/auth → assert the shape.
- **No greenwashed bugs; no live third-party SDKs.** A green spec asserting today's broken behavior
  turns a defect into the acceptance bar — spec the *desired* contract and leave it red (with the
  defect id), or label it `describe('Characterization — known bug: …')`. Never drive a real vendor SDK
  "for coverage": **executed ≠ asserted**. ⚠ Under `@angular/build:unit-test` a service's direct
  `import * as sdk from 'pkg'` is **unfakeable from the spec** (`vi.mock` misses, `vi.spyOn` throws on
  the frozen ESM namespace — jsdom *and* browser), so the seam must be a DI wrapper in source or the
  vendor is honestly declared out of unit scope.
- **Coverage integrity.** Coverage is a guide, not a goal — never add filler tests or
  `/* v8 ignore */` / `/* istanbul ignore */` comments to game the number. An ignore is legitimate
  only for a genuinely undriveable framework artifact, each justified in-line; one that masks real
  logic is a BLOCKING review finding. Honest coverage beats ignore-padded 100%.

## Design / visual work — route per-scenario, not per-ticket
A red unit spec certifies **behavior** only. It CANNOT certify visual fidelity — Figma match,
spacing/color, animation, responsive layout — because jsdom doesn't evaluate CSS and even
browser-mode `getComputedStyle` is too brittle for design intent. **Never fake a red spec for "make
it look like the design"** — that's the hollow shell this rule bans.

So each scenario is routed independently (the planner's spec map does this):
- **`unit` → RED spec (this loop, step 4).** Behavior: computed values, state toggles, validation, **which
  template branch renders** (`@if (isMobile())`), emitted outputs. Most "design" tickets still have a
  testable seam here — per the no-logic-in-templates rule, extract the decision into a
  `computed()`/selector and certify *that* (the DfT matrix in `philosophy.md`), rather than giving up
  to verify.
- **`verify` → runtime/visual proof (step 6, `/dev-e2e`).** Pixel/layout fidelity, animation,
  responsive breakpoints (drive the real app, compare against the Figma mockup, check a11y + console).
  This IS the certification for visual work — just not a unit one. Each `verify` row is further marked
  **`e2e`** (becomes a durable test in `.claude/e2e/<capability>/`, so the proof survives the ticket)
  or **`manual`** (stays the agent's judgment: Figma intent, DB read-back, anything riding live shared
  dev data). See "Capability e2e suite" above.

A **mixed** design ticket splits: its behavioral scenarios go RED at step 4 (Specs); its visual scenarios
prove out in verify. Only when a ticket has **zero** `unit`-routed scenarios (pure SCSS/copy/config)
is the Specs step skipped wholesale (`🟤 skipped`, reason recorded) and everything proven in verify.

## Designing verify scenarios
Planner-only technique (bucket by diff, paired negatives, caps per shape, money split, no-verdict
rule, blocked precondition): `rules/verify-design.md`. Reviewer conformance checks live in
`agents/reviewer.md`.
