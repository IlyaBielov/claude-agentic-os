---
name: dev-e2e
description: Step 6 of 10 (Verify) plus the standalone acceptance-test layer — a capability-anchored Playwright suite that outlives every ticket. Proves a ticket works at runtime AND leaves a durable test behind. Invoke explicitly as /dev-e2e [KEY|capability]; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "[<TICKET-KEY> | author <KEY> | run <capability|--all> | heal <capability> | baseline <capability> | status] [--url URL] [--criteria] [--annotate]"
---

# /dev-e2e — step 6 of 10 (Verify)  🔒 GATE  ·  and the standalone acceptance suite

In the ticket flow (`/dev-e2e <KEY>`, Mode 1) this is **step 6**: read
`.claude/rules/phase-report.md` first — report contract, STOP rule. Modes 2–4 operate on a
capability outside any ticket (no state.md lines).

**Verify now runs BEFORE Review** (swapped 2026-08-31): the runtime report this step writes becomes an
input to the step-7 panel, so review findings are grounded in observed behavior instead of inferred
from the diff. The trade: a blocking review finding sends the work back to step 5 and stales this run
too — on the re-loop re-drive only the scenarios the fix touches, not the whole pass (step 3b is how).

**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve implement --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise);
3. `bash .claude/scripts/state-log.sh <KEY> begin verify`.

Ticket flow (Mode 1) only.

**MANDATORY when `scenarios.md` has ≥1 `verify`-routed scenario** (`rules/tdd-bdd.md`): those
scenarios' ONLY certification is here, so skipping leaves the visual half of the contract proven by
nothing. Optional only when every scenario was routed `unit`. If it must be skipped for cause (no
served env), the step is `🟠`, never silently dropped: write
`bash .claude/scripts/state-log.sh <KEY> line "verify skipped (<reason>): <ISO>"` (status line 🟤 + the `🟠`
reason in **Лишилось**; `/dev-review`'s first action then has nothing to clear).

Runs in MAIN context. The durable half lives in `.claude/e2e/<capability>/`, mirroring
`.claude/specs/<capability>/spec.md`: the living spec is the prose truth, the suite is the
**executable twin** of the same Given/When/Then. Anchored to a capability, never to a ticket —
which is why `/dev-spec-sync`'s teardown of `work/<KEY>/` cannot touch it.

**Suite and spec move together (2026-10-06).** A test written inside a ticket is PENDING —
`<capability>/<KEY>.pending.spec.ts` — until `/dev-spec-sync <KEY>` promotes it in the same step that
folds the delta into `spec.md`. Before that it runs only under `--key <KEY>`: it certifies unmerged
work, and in the shared suite it was red on every other tree (7 of search-filters' 22 tests on
2026-10-06, all from three unmerged tickets). The link between the two sides is the NAME
(`describe` = Requirement, `test` = Scenario), and `e2e.sh coverage` / `check` / `promote` read it.

This skill **replaces `/dev-verify`** (removed 2026-08-28). Everything that command did is a mode
here; what is new is that a run now leaves a test behind instead of only a markdown verdict.

## Layout — read this before touching anything

```
.claude/e2e/
├── playwright.config.ts        baseURL comes from E2E_BASE_URL; the suite NEVER starts a server
├── fixtures/
│   ├── test.ts                 `test`, `expect`, `asRole()`, expectNoConsoleErrors()
│   ├── roles.ts                ilya-* dev accounts (rules/dev-db.md); passwords come from env
│   ├── login.ts                the ONE place that knows this app's sign-in screen
│   └── global-setup.ts         logs in per role, caches storageState in .state/
├── <capability>/
│   ├── <capability>.spec.ts    promoted tests; file name MUST end in .spec.ts, or the runner won't see it
│   ├── <KEY>.spec.ts           promoted by /dev-spec-sync <KEY> (the ticket that added them)
│   ├── <KEY>.pending.spec.ts   a ticket's tests before its spec-sync — run ONLY under --key <KEY>
│   ├── <capability>.helpers.ts shared locators/helpers, imported by promoted AND pending files
│   └── __screenshots__/        visual baselines (only for @visual tests)
└── .last-run.json              per-capability verdict + per-test history — what `status` / `--diff` read
```

`scripts/e2e.sh` is the deterministic half; it owns URL resolution, the backend precheck, the
credentials, and the run record. **Never call `npx playwright test` directly** — you would skip all
four and get a run that lies about what it proved.

```bash
bash .claude/scripts/e2e.sh doctor [--key KEY | --url URL]   # deps · browser · creds · BE · serve
bash .claude/scripts/e2e.sh run <capability|--all|--own> [--key KEY | --url URL] [--grep RE] [--diff] [--visual] [--no-cache]
bash .claude/scripts/e2e.sh baseline <capability>            # re-approve visual snapshots
bash .claude/scripts/e2e.sh status                           # tests · pending · last FULL run · red age (`list` = alias)
bash .claude/scripts/e2e.sh coverage [--cap C]               # spec ↔ suite by name: tested · e2e-todo · orphans
bash .claude/scripts/e2e.sh check <KEY>                      # the ticket's pending tests vs its delta
bash .claude/scripts/e2e.sh promote <KEY> [--apply]          # pending → suite; /dev-spec-sync runs it
bash .claude/scripts/e2e.sh lint [--key KEY]                 # every spec file parses (no browser, seconds)
bash .claude/scripts/e2e.sh ui [<capability>] [--key KEY]    # Playwright UI mode in the user's browser (for a human)
bash .claude/scripts/e2e.sh report                           # the last run's HTML report, every test + its trace
bash .claude/scripts/e2e.sh install                          # first-time deps + chromium
```

`run` is a script, not a skill step, on purpose: running tests only puts the environment into a
known state, so **agents may call it themselves**. Authoring a test and approving a visual baseline
carry a decision, so they stay behind this human-invoked skill.

What `--key <KEY>` adds to a run: that ticket's pending files, and a visible skip of every promoted
describe whose requirement the ticket's delta MODIFIES or REMOVES (its pending file carries the new
version — the same replace-by-name `/dev-spec-sync` does in `spec.md`). A `--grep` run is recorded as
`partial` and never overwrites the capability's full verdict; a run with no test result at all is
`ERROR` (environment), not `FAIL`.

## Mode 1 — `/dev-e2e <KEY>` · ticket runtime proof (the old /dev-verify)

The step-6 (Verify) mode. Same contract as before — PASS/FAIL per criterion, nothing softened — plus the
authoring step at the end.

0. **Backend precheck.** `bash .claude/scripts/be-status.sh`. If v1 (:3000) or v2 (:3001) is not
   answering, the FE loads but every API call fails, and the run would blame the FE for the
   backend's absence. `/dev-implement` § 0.5 already started it in the background, so usually it is
   up; if not, bring it up with `/dev-be-serve`. ⛔ `--remote-dev` is USER OPT-IN ONLY —
   never an agent fallback. If neither backend can be had, the affected criteria are 🟤 SKIPPED
   (backend unavailable), never FAIL. (`e2e.sh run` refuses outright — that refusal is correct.)
1. **Serve.** Port from `.worktrees/.ports` (`grep "^<KEY>=" …`); nothing listening →
   `bash .claude/scripts/worktree-serve.sh <KEY>` as a plain foreground call (it detaches `ng serve`
   itself and returns `READY:` / `STARTING:` / `FAILED:`; never `run_in_background`). :4200 is the user's own serve — never take it.
2. **Own tests first, exploration second.** Run the ticket's own tests BEFORE driving anything by
   hand (the capability comes from `work/<KEY>/scenarios.md` `**Capability:** <name>`; the command
   below spans every capability and handles «no own tests yet» itself):
   `bash .claude/scripts/e2e.sh run --own --key <KEY>` — ONLY this ticket's own tests (its
   `<KEY>.pending.spec.ts` in every capability), seconds, not the whole capability. These tests exist
   so the ticket can check itself; a red one is this ticket's row failing again: a FAILED row, same as
   by hand. Round 1 usually has none yet (`no own tests yet`), and that is fine. The promoted suite —
   every earlier ticket's tests, kept so each change stays visible — runs ONCE, at the Commit & PR
   gate (`/dev-push`: `--all --key <KEY> --diff`), where only a NEW red counts and a KNOWN one
   (red on another tree too) is one line, not a diagnosis. (2026-10-09: 100 capability runs in 4
   days, ~12 per ticket, a third of their tests red on every tree.) A run on the same code, tests
   and arguments as the slot's last one prints `CACHED` and the saved result — never re-run it to
   «confirm» (`--no-cache` only when the user asks). This is the round's ONE suite run: its result
   (`n passed / m failed`, the red test names) goes to the agent in step 4, which does not run it again.
2b. **Measurement `after` — only when `plan.md` says `measure: needed`.** Same modules as `before`:
   `bash .claude/scripts/perf/perf.sh <KEY> after --only <modules>` then
   `bash .claude/scripts/perf/perf.sh <KEY> compare`. Paste `compare.md` into this round of `verify.md`;
   it is the proof for the measurement scenario and for any AC that states a number. A delta inside the
   noise (TBT/LCP ±10–15 %, network KB a few %) is «в межах шуму» — neither a win nor a regression.
   No `before` → `🟤 SKIPPED (no baseline)`, never a number invented from one side.
3. **Criteria**, in priority order: `--criteria` arg → `work/<KEY>/scenarios.md` rows routed
   `verify` (the approved contract; for a design ticket these are the ONLY certification per
   `rules/tdd-bdd.md`) → `work/<KEY>/ticket.md` acceptance criteria (+ the AC column of `scenarios.md`'s Spec map) → ask.
   Subtract whatever step 2 already proved green; drive only what is left. A `verify·e2e` row whose
   pending test is green in step 2 is `PASS (e2e: <test>)` — never driven by hand again.
   That is why tests are authored on a row's FIRST pass (step 6): from the next round on, the row
   costs seconds of `e2e.sh`, not minutes of agent turns.
3b. **Re-verify only what the fix touched.** Fingerprint the worktree as a tree id — nothing is
   committed before step 8, so HEAD cannot tell rounds apart; a throwaway index takes untracked
   files too:
   `T=$(mktemp) && GIT_INDEX_FILE=$T git -C .worktrees/<KEY> read-tree HEAD && GIT_INDEX_FILE=$T git -C .worktrees/<KEY> add -A && GIT_INDEX_FILE=$T git -C .worktrees/<KEY> write-tree; rm -f "$T"`.
   The agent writes it into the round header (`· tree <sha>`). When the previous `## round` of
   `verify.md` carries a `tree` and ended PASS or FAIL (not PARTIAL), list the changed files with
   `git -C .worktrees/<KEY> diff-tree -r --name-only <prev-tree> <this-tree>` and map them:
   file → the `plan.md` `### Steps` entries naming it → their ACs → the checklist rows with those ACs
   (and any row whose Target names the file's component or route). The round drives: those rows · every
   row that was FAILED or ⏳ last round · one smoke row (the first `verify` row of the main flow) — the
   ticket's own tests already ran in step 2. Every other row is carried forward as
   `PASS (carried from round N — no touched file)`. **Full checklist** when there is no previous tree,
   the previous round was PARTIAL, a changed file is not named in `plan.md`, or it is shared beyond one
   AC (global styles, `app.config.ts`, routes, a store several ACs read) — when unsure, full.
4. **Spawn the `verify` agent** with: the URL, the ticket KEY (its `playwright-cli` session name),
   the absolute path of `work/<KEY>/verify.md`, the tree id from step 3b, the capability name and its
   e2e dir, step 2's suite result (so it does not re-run the suite), the checklist split into
   drive / carried, and login hints if the flow needs auth. Tell it which backends are up — a
   criterion failing because a backend is down is not an FE finding and must be listed separately.
   Ask for authoring (`author: yes`) on EVERY round that has a `verify·e2e` row with no test yet
   (`bash .claude/scripts/e2e.sh check <KEY>` lists them as `TODO`); the agent writes a test only for
   a row it just proved PASS. Name the pending file for it: `.claude/e2e/<capability>/<KEY>.pending.spec.ts`.
   Pass `final-eligible: yes` when `fix-list.md` has no open round — a round that then ends all-PASS
   runs the break-it-confirm-RED proof (step 6).
   **Design frames.** When `work/<KEY>/design.md` exists, hand over each node's `screenshot:` path,
   breakpoint, `w×h` and token table, plus its `breakpoints:` line — the agent has no Figma tools, so
   this IS its reference (verify.md step 5a). The ticket has node-scoped links (`ticket.md`
   `## Design links (Figma)`) but no cache → run `/dev-figma <urls> <KEY>` first, here in the main loop.
5. **Report.** The agent OWNS `work/<KEY>/verify.md` and appends `## round N` as it goes; read the
   file for verdicts, never reconstruct them from its final message.
   - `PARTIAL (n/m tested — hit turn cap)` is normal on a long checklist, not a failure. **Resume
     the SAME agent** with `SendMessage` — it keeps the logged-in browser and knows what it covered.
     The `⏳ not yet tested` lines are the resume list. Spawn fresh only if the session died.
   - Unverifiable (needs prod data, VPN-only, BE not deployed) → 🟤 SKIPPED with the reason. Never
     silently dropped, never softened into "mostly works".
6. **Author on the first pass, prove on the final one** (this is the step the removed `/dev-verify`
   never had). The planner already routed each `verify` row `e2e` or `manual` (`rules/tdd-bdd.md`
   § Design / visual work); the agent turns every `verify·e2e` row it proves PASS by hand into a test in the ticket's
   PENDING file in that same round — FAIL and PARTIAL rounds included, for the rows that did pass.
   The test then carries that row in every later round (step 3), and if a fix breaks it, step 2 says
   so before anyone drives a browser. A ticket whose whole contract was `manual` adds no tests, and
   that is a legitimate outcome; say so rather than inventing one.
   - **Break-it-confirm-RED runs once, on the final round, for at most 2 tests** — the round's
     verdict is PASS with no FAILED and no ⏳ row, and `fix-list.md` has no open round. Earlier, the
     proof would be spent on code the next round rewrites. The 2 are the tests of the ticket's core
     behavior (the main-flow AC); one break that reddens both is one proof. Every proof costs a rebuild
     of the serve plus a run, and ISTL-7691 spent ~10 of them in a single round. The agent records each
     proof in `verify.md` `### e2e suite` as `red-proof: <test> ✓ (<what it broke>)`; the other pending
     tests carry none, and that is not a gate dispute.
   - **Authoring budget: 3 edit→run cycles per test.** A pending test still red or flaky after 3
     rewrites against code the agent proved by hand stops there: the row stays `PASS (by hand)`, goes
     `manual` with the reason, and is listed at the gate. Tests of animation timing, frame steps or
     scroll physics are never authored; they stay `manual` (ISTL-7789: five verify runs tuning a glide test).
   - **`bash .claude/scripts/e2e.sh check <KEY>`** after the agent returns: a pending test whose names
     match no delta requirement/scenario is a `MISMATCH` — fix the name now (the promotion refuses
     it), and every `TODO` row left on a final round is a § 4 dispute (author it, or route it
     `manual` with the reason).
   - **No separate author gate inside the ticket flow.** The pending tests are listed in the verify
     selector (count + names in the question; `check`'s mismatches as a dispute); they become part of
     the suite only at `/dev-spec-sync`, whose diff gate shows the promotion next to the `spec.md` diff.

`--annotate` — interactive design feedback, MAIN context, no subagent (a subagent cannot hold a
user-interactive session). Same precheck + serve, then:
`playwright-cli -s=<KEY> open http://localhost:<port>/<route>` → `playwright-cli -s=<KEY> show
--annotate` → the user draws boxes and types notes; you receive the annotated screenshot, the
marked region's snapshot, and their words. Translate each into an actionable finding in
`work/<KEY>/design-feedback.md` (append `## round N`) — they are the user's words, don't soften
them — and `playwright-cli -s=<KEY> close` when done. Where to run the CLI and its profile:
`rules/os-internals.md` § Browser driving is `playwright-cli`.

### Step-6 close-out (ticket flow only)

Append the round to `work/<KEY>/verify.md` as `## round N` — never overwrite, the loop's history is
the evidence trail. For a design/visual ticket, offer the interactive pass at the gate:
`/dev-e2e <KEY> --annotate` (the user marks up the live page; findings land in `design-feedback.md`
and feed the next implement round).

🔒 **GATE:** show the PASS/FAIL verdict per acceptance criterion as the `verify` selector (`AskUserQuestion`,
`rules/phase-report.md § The selector`; the per-AC PASS/FAIL table goes in the question — plus the
measurement's 3–5 headline deltas from `perf/compare.md` when one ran; on a visual ticket `Пройти разом (--annotate)` REPLACES `Перевірити ще раз` — the launch question never exceeds 4 options). BEFORE the selector — for PASS and FAIL alike —
`bash .claude/scripts/state-log.sh <KEY> line "verify done (PASS|FAIL, n/m runtime): <ISO> · agents:<n>"`,
so the status line shows the 🔒 and phase-times measures the wait. An AC judged from indirect evidence, a
`manual` / skipped row or an accepted Figma deviation — plus, on a final round, the items of
`rules/phase-report.md` § 4 (verify row) — is a § 4 dispute question before the launch question.
The same criterion FAILING in two consecutive rounds, with a spec that reproduces it, adds a `Варіанти` question
offering `Порівняти 3 варіанти` (`/dev-best-of-n <KEY> fix`, conditions in that skill's § `fix`).
Answer: PASS `Прийняти → /dev-review` / FAIL `Виправити → /dev-implement` →
`bash .claude/scripts/state-log.sh <KEY> approve verify` + launch (the verdict is what is judged, so an
accepted FAIL is approved too) · `Перевірити ще раз` / `Пройти разом (--annotate)` / `Вердикт хибний` /
PASS `Доробити → /dev-implement` → `… line "note: verify gate: <option> — <notes>"` only, the gate stays 🔒
(a re-check writes a NEW `verify done` for its round). Options: `rules/phase-report.md § The selector`.
Every pick that launches `/dev-implement` first appends a round to `work/<KEY>/fix-list.md`
(`## round N — from verify · <ISO>`, one `- ` item per FAILED row with observed vs expected, plus the
`design-feedback.md` items and the user's notes) — the implementer's fix round reads exactly that.
The verify gate shows `n driven · m carried · k by e2e` when step 3b scoped the round, and the
ticket's pending tests (`+n у <KEY>.pending.spec.ts`).

## Mode 2 — `/dev-e2e author <KEY|capability>` · turn a proven scenario into a test

Where the test goes depends on what it certifies:
- **`<KEY>` — a ticket's own delta** (unmerged behavior) → `.claude/e2e/<capability>/<KEY>.pending.spec.ts`.
  `describe` = a requirement of the ticket's delta (ADDED or MODIFIED); `e2e.sh check <KEY>` enforces it.
  A MODIFIED requirement whose describe is already promoted: the pending file carries the WHOLE new
  describe — copy the unchanged scenarios' tests across — because promotion replaces it by name, the
  same way `/dev-spec-sync` replaces the requirement block.
- **`<capability>` — a backfill of behavior already in `spec.md`** (deployed truth, `e2e.sh coverage`
  lists the `e2e-todo` backlog) → straight into the promoted `<capability>.spec.ts`, behind the
  author gate in step 8.
- Shared locators/helpers go in `<capability>/<capability>.helpers.ts` (exported, imported with
  `./<capability>.helpers.js` from either file) so a pending test needs no change when promoted.
- A requirement's `describe` starts at column 0 and closes with `});` at column 0 (prettier's default)
  — that is what lets the promotion cut a superseded describe deterministically.

1. **Name from the spec, not from prose you invent.** `describe` = the living-spec
   `### Requirement: <name>` verbatim; `test` = its `#### Scenario: <name>` verbatim. That naming IS
   the traceability link — a renamed requirement makes the mismatch findable instead of silent.
2. **The agent already generated the code.** Every `playwright-cli` action prints the equivalent
   Playwright TypeScript; the authoring pass assembles those lines, it does not re-explore the app
   from scratch. If the exploring session is gone, re-drive only the scenario being authored.
3. **Locators:** `getByRole` / `getByTestId` / `getByLabel`. A CSS class is allowed only when the
   living spec itself names it (a styling requirement legitimately talks about `.footer__layout`).
   Never an nth-child chain, never a text selector for a string that will be translated.
4. **Assert what the requirement says**, not what the DOM happens to contain. `toBeVisible()` on a
   wrapper certifies nothing; assert the value, the state, the computed colour, the emitted request
   payload — the same bar `rules/tdd-bdd.md` sets for unit specs.
5. **Data discipline (the flake rule).** The local backend reads the SHARED `stl-dev` database.
   Assert structure and behavior, never a row count, a specific lead, or anything a teammate can
   change. A scenario that needs a specific data state is `manual`, not a test — a suite that cries
   wolf gets ignored, and then it is worth less than nothing.
6. **Visual tests are opt-in and tagged.** `test('… @visual', …)` with `toHaveScreenshot()`. They are
   excluded from a normal run and only execute under `--visual`; baselines are approved by a human
   via `e2e.sh baseline <capability>` — never auto-updated, never in the same breath as a code fix.
7. **Prove it green, then prove it means something.** Run the new test. Then break the behavior it
   certifies (comment out the fix, flip the condition) and confirm it goes RED. A test that passes
   against broken code is worse than no test — same regression contract as `rules/tdd-bdd.md`.
8. **🔒 GATE — backfill only.** Show the user the new tests and the green run before they stay — the
   `e2e author` selector (`AskUserQuestion`, `rules/phase-report.md § The selector`). The user
   approves the contract, as with every other certification in this system. A ticket's pending tests
   take the verify gate and the spec-sync promotion instead (Mode 1 step 6).

### What becomes a test and what stays a judgment call
The `e2e` / `manual` routing of a `verify` row is owned by `rules/tdd-bdd.md` § Design / visual work
(Figma intent, DB read-back and anything riding live shared dev data stay `manual`). What is specific
to this suite: the fixture fails a test on uncaught exceptions and 5xx by itself, so those need no
assertion of their own; keyboard reachability, focus order and ARIA announcements are ordinary tests;
pixel fidelity of a stable region is a `@visual` test behind an approved baseline (Mode 2 step 6).

## Mode 3 — `/dev-e2e heal <capability>` · a red test is two different facts

A failing test means either **a real regression** or **a stale selector after a refactor**. Deciding
which is the whole job; editing the test before deciding is the same self-approval the implementer
is forbidden (`rules/tdd-bdd.md`: never weaken a contract to make it pass).

1. Run it and read the actual failure: `bash .claude/scripts/e2e.sh run <capability> --key <KEY>`.
   The HTML report and the retained trace are at `.claude/e2e/.artifacts/`.
2. Drive the live page for the disputed step — `npx playwright test --debug=cli` in the background,
   then `playwright-cli attach tw-XXXX` (see `skills/playwright-cli/references/test-generation.md`).
3. **State the diagnosis before proposing an edit**, in one line: `REGRESSION: <what the app now
   does wrong>` or `STALE: <what the test looked for, what it is called now>`. A red PENDING test of
   another ticket cannot reach you any more (it runs only under its own `--key`); a promoted test red
   because its requirement is MODIFIED by the ticket under test is skipped as superseded — if one
   still runs, the ticket's `scenarios.md` lacks the MODIFIED entry, and that is the finding.
4. REGRESSION → the test is right and the app is wrong. Report it; the fix is code, and it goes
   through the normal ticket flow. Do NOT touch the test.
   STALE → propose the minimal locator/assertion change, show the diff, 🔒 get approval via the `heal STALE`
   selector (`AskUserQuestion`, diff in `preview`; `rules/phase-report.md § The selector`).
5. A test that is red for a reason nobody will fix soon → `test.fixme()` with the ticket key and the
   reason in the annotation. Never delete a test to make a run green, never `.skip` silently.

## Mode 4 — `/dev-e2e run` / `status` / `baseline`

- `run <capability|--all> [--key KEY | --url URL]` — regression sweep. Base URL is a parameter, so
  this works against any serve; with no hint it uses the single live worktree serve and refuses to
  guess between several.
- `status` — capability · tests · pending · last FULL run (age, verdict, tree) · how long it has been
  red · the latest `--grep` run beside it. The honest answer to "is this suite still telling the
  truth?" Nothing forces a local suite to run, so its age is the thing to look at first. The session
  start prints every capability red for more than 7 days.
- `coverage [--cap C]` — the spec ↔ suite balance by name: scenarios with a test, requirements routed
  `e2e` but unauthored (the backlog), orphan tests (a name that matches nothing — a renamed
  requirement), pending tests per ticket.
- `ui [<capability>] [--key KEY]` / `report` — for the USER to look, never an agent's evidence. `ui`
  serves Playwright UI mode detached and prints `READY: <url>`: the test tree (capability › Requirement ›
  Scenario — the spec's names), a run button per test, the live browser, a trace per step. Offer it
  when the user wants to watch, at a `heal` (seeing the step that broke beats reading the error), or
  when deciding REGRESSION vs STALE together. It is not recorded and it HOLDS its serve's run lock while open
  (a `run` on the same serve waits) — `e2e.sh ui-stop` when done. `report [--key K]` opens that slot's last HTML report.
- `run --all --key <KEY> --diff` — the Commit & PR gate's run (`/dev-push`): every capability, and
  only a NEW red fails it. KNOWN = red on another tree too, listed with its age for the gate.
- `baseline <capability>` — re-approve visual snapshots after an intended design change. One
  capability at a time (never `--all`): looking at each changed snapshot is the point of the command.

## Reliability rules
- FAIL and 🟤 SKIPPED are never reworded into "mostly works".
- Only localhost ports from `.worktrees/.ports` (or an explicit `--url` the user gave). Never
  staging or production.
- A serve that won't compile IS the verdict (FAIL: build) — report the error, don't fix it here.
- `playwright-cli` sessions are per-ticket (`-s=<KEY>`); the agent closes its own. Never `close-all` / `kill-all` — another ticket may be mid-run.
- The suite's own browser (`e2e.sh run`) is separate from those sessions and cleans up after itself.
- Everything under `.claude/e2e/.artifacts/` and `.state/` is disposable; never commit or copy dev
  session state out of the workspace.
