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
   store/service/component/pipe/directive). The human approves the scenarios at the Plan gate (or the
   gate passes by itself when nothing is left to ask — `rules/flow-phase-report.md` § 2) —
   **the approved scenarios ARE the contract.** The spec map's AC cell records where each scenario
   comes from (`AC3` · `AC3*` our reading · `AC3 · own — why` · `AC3 · user — where decided`,
   `agents/planner.md`). A scenario added or rewritten after a gate answer (plan, verify, a fix round):
   one that proves the ticket's criterion keeps `AC<n>` / `AC<n>*` and says where it was decided after
   ` — ` (`AC2 — added at the plan gate 2026-10-12`) — it may be the `★`; one that exists only because of
   the person's decision is `AC<n> · user — <gate>` — a sub-criterion, never the `★`. The map is a tree per criterion, in the ticket's order:
   one `★` headline test per criterion of the round, and under it the sub-criteria, each a test
   (`rules/flow-verify-design.md` § One headline test per criterion).
2. **TDD red — the certification (`/dev-implement`, the workflow's Red stage → spec-author).** Write the specs from the scenarios
   and run them. Each MUST **fail for the right reason** — an assertion or a missing implementation,
   **not** a compile/import/setup error. A spec that errors on setup certifies nothing; a symbol that does
   not exist yet gets a compile-only stub (signature, body throws) — the build type-checks every spec, so
   one that does not compile breaks every criterion's run. Output the
   red run as proof (`specs.red.md`) and freeze the specs themselves (`spec-tamper.sh <KEY> snapshot`
   → `specs.red/`): `spec-tamper.sh check` and the review diff against that copy, not against prose. No feature code is
   written in this phase.
3. **Feature — green then refactor (Implement phase, implementer).** Write the **minimum** code to
   turn the red specs green, then refactor with the specs green.

**Under `EPOCHS=1`** (os-rebuild step 4, `rationale/epochs.md`) the order is the norm below; unset, the three layers
above stand as written.
1. **Red** writes RED specs for the **★ unit rows only** — one per criterion; while the epochs run, `fe-check ac <n>`
   judges those rows alone.
2. **Epochs** — Foundation as epoch 0 on the base, then 2–3 criteria an epoch, each in its own tree; every patch is
   checked alone on the base (`lib/epoch.sh verify`) and only a gain with no regression enters it. The `after-red`
   guard is off: the single-patch check is its role here.
3. **After-green** — the same spec-author (a separate agent, never the implementer) writes the remaining unit rows on
   the finished code and proves each with `spec-tamper.sh <KEY> prove-new --after-green`: red on origin/main =
   `PROVED`; green = `PROVES-NOTHING`, back to the author. `red-proof.sh` holds the ★ rows as before. `specs.red.md`
   carries the ★ RED round and an `## after-green` block with its `PROVED` lines.
4. **Critic** per criterion (a UI criterion with `design-check.sh`'s output as evidence) and **Check**, as without epochs.

## The criterion is the unit of work (since 2026-10-14)
The person reads the ticket top to bottom, one criterion at a time, and the loop moves the same way —
not file by file, not "everything green at the end":
- **Plan:** `### Steps` are grouped `#### Foundation` (what several criteria share) and then `#### AC1`,
  `#### AC2` … in the ticket's order (`agents/planner.md`); the spec map already says which unit specs
  and which e2e tests stand under each criterion.
- **Implement:** `workflows/implement-flow.js` gives each group to a fresh implementer, in that order. A criterion is done when ONE
  `fe-check.sh <KEY> ac <n>` is green: the script resolves the unit specs under AC<n> from the spec map
  (`scripts/lib/ac-specs.ts`), judges them on the warm runner (~5 s) and records the verdict in
  `work/<KEY>/ac-runs.md` (fe-check is its only writer). Green → a **refactor checkpoint** on the code the
  ticket wrote so far (duplication, names, leftovers, the binding rules — `agents/implementer.md` Role 1 step 3),
  then `ac <n>` once more; review never opens a round for style, so this is where it gets fixed. It iterates inside a criterion as TDD needs, but
  runs no full suite, tsc, lint or build at all — `gate` runs once per round, in the workflow's Check stage
  after every criterion is green, and its `suite` stamps every criterion. The same call names a spec of an already-green criterion that went red (`AC<k> regressed`), and
  holds a criterion red for a unit row no test names (`scenario without a test`) — a row added at a gate or in
  a fix round whose RED spec nobody wrote; it finds a scenario's test by its `describe('Scenario: <title>')`
  block (`agents/spec-author.md`), in files that use that form.
- **Verify:** `ac-ledger.sh` decides the runtime rows, `workflows/verify-flow.js` drives them group by criterion
  group — a fresh `verify` driver per group by hand (a row whose test already exists waits for it, `e2e-wait`),
  then a separate `e2e-author` writes each proven `verify·e2e` row's test, criterion by criterion, and runs them
  together in one call. One run per test is the norm; the 3-cycle budget is the ceiling.
- **Fix rounds:** every `fix-list.md` item is prefixed with its criterion (`AC<n> · …`; `own · …` for a
  regression guard under none), in the ticket's order; the implementer closes each criterion's items with
  `ac <n>`.
- **The board** (`ac-status.sh`) ticks a criterion's unit rows from `ac-runs.md`: ✓ green on the
  current files · ≈ a file the row depends on moved since the run · ✗ red · — no run yet. A ticket
  without the file keeps the old rule, green once an implement round ended.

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
  still gets a route and (if `unit`) a RED spec in Implement's Red stage.
- **Merge-back happens only after ship (`/dev-close`).** The living spec records *deployed*
  truth, so a ticket's delta is folded in **only after its PR merges** — never at Plan/Ship. The
  merge is deterministic: ADDED appended, MODIFIED replaced by requirement-name, REMOVED deleted by
  name, provenance stamped; gated on a human before/after diff. `/dev-close <KEY>` is the only
  writer of `spec.md` — never hand-edit one.

## Durable e2e tests — in the company e2e repo (since 2026-10-12)
The living spec (above) is deployed truth in prose; its executable proof is a Playwright test in the
company e2e repo `iSpeedToLead/e2e-tests`, written by THAT repo's rules against the ticket's serve.
Layout, precedence, data and lifecycle: `rules/flow-e2e-repo.md`. Rules that bind the delivery loop:
- **Linked by test id, not by name.** A `verify·e2e` scenario becomes a test whose title starts with its
  id (`UI-LEADFEED-FLOW-06 …`); `/dev-close` stamps that id into the scenario's Provenance.
- **Unmerged until the feature is on dev, merged when it is on stage.** The ticket's tests live on its e2e
  branch (that branch is the old «pending» file); its review PR opens after the FE merge to dev and QA
  merges it once stage has the feature — their `main` is what stage runs.
- **Only the ticket's tests and the tests its plan names run** (`e2e.sh run ticket` = own ∪ `plan.md § e2e
  to check`, approved at the Plan gate) — never the whole suite and no computed `affected` run (user,
  2026-10-15); their CI owns full runs on stage.
- **A red e2e is never "fixed" by editing the test.** Diagnose first (`REGRESSION` vs `STALE`), and only a
  STALE verdict may change a locator or an expectation the feature legitimately changed — in this ticket's
  e2e branch, shown at the review gate. Deleting or `.skip`-ping a test to green a run is a BLOCKING finding.
- **A test arranges its own data.** Remote dev and the local backend both write to `stl-dev`; a test writes
  only records it created and cleans them up, and never asserts or mutates shared data
  (`rules/flow-e2e-repo.md` § Data). A scenario that needs a specific shared state stays `manual` (`rules/flow-verify-design.md` § Shared dev data).
- **The ticket's tests run next to the hand-driven pass** at Review (`/dev-review` step 2b) — a row that has a
  test waits for its result (`e2e-wait`) instead of being driven; a `verify·e2e` row is authored on its
  first PASS and from then on carried by its test, not re-driven. An unchanged tree is not run twice
  (`e2e.sh`'s run cache).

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
- **`unit` → RED spec (this loop, Implement's Red stage).** Behavior: computed values, state toggles, validation, **which
  template branch renders** (`@if (isMobile())`), emitted outputs. Most "design" tickets still have a
  testable seam here — per the no-logic-in-templates rule, extract the decision into a
  `computed()`/selector and certify *that* (the DfT matrix in `philosophy.md`), rather than giving up
  to verify.
- **`verify` → runtime/visual proof (Review's browser verify, `/dev-review`).** Pixel/layout fidelity, animation,
  responsive breakpoints (drive the real app, compare against the Figma mockup, check a11y + console).
  This IS the certification for visual work — just not a unit one. Each `verify` row is further marked
  **`e2e`** (becomes a durable test in the company e2e repo, so the proof survives the ticket)
  or **`manual`** (stays the agent's judgment: Figma intent, DB read-back, anything riding live shared
  dev data — `rules/flow-verify-design.md` § Shared dev data). See "Durable e2e tests" above.
- **`check` → a deterministic command at Review's verify.** What no browser can observe — a build, the dist, a
  file size, a grep: the Target names the command, Assert via the expected output; verify runs
  it through `ac-ledger.sh check`, which keeps the output as the evidence. No judgment, so it is a test, unlike `manual`.

A **mixed** design ticket splits: its behavioral scenarios go RED in Implement's Red stage; its visual scenarios
prove out in verify. Only when a ticket has **zero** `unit`-routed scenarios (pure SCSS/copy/config)
does Implement write no RED specs (its Red stage is skipped) and everything is proven in verify.

## Designing verify scenarios
Planner-only technique (bucket by diff, paired negatives, caps per shape, money split, no-verdict
rule, blocked precondition): `rules/flow-verify-design.md`. Reviewer conformance checks live in
`agents/reviewer.md`.
