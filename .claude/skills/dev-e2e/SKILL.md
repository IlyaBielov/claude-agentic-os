---
name: dev-e2e
description: Step 6 of 11 (Verify) — proves a ticket works at runtime against its local stack AND leaves durable tests behind in the company e2e repo (iSpeedToLead/e2e-tests), written by that repo's rules. Runs only the ticket's own tests and the tests its plan names (`### e2e to check`). Invoke explicitly as /dev-e2e <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "[<TICKET-KEY> | heal <KEY> | run <KEY> | status] [--criteria] [--annotate]"
---

# /dev-e2e — step 6 of 11 (Verify)  🔒 GATE  ·  tests in the company e2e repo

In the ticket flow (`/dev-e2e <KEY>`, Mode 1) this is **step 6**: read
`.claude/rules/phase-report.md` first — report contract, STOP rule. Modes 3–4 are ad-hoc (no state.md
lines). Where the tests live and whose rules they follow: `.claude/rules/e2e-repo.md` — read it first.

**Verify now runs BEFORE Review** (swapped 2026-08-31): the runtime report this step writes becomes an
input to the step-7 panel, so review findings are grounded in observed behavior instead of inferred
from the diff. The trade: a blocking review finding sends the work back to step 5 and stales this run
too — on the re-loop re-drive only the scenarios the fix touches, not the whole pass (step 3b: `ac-ledger.sh`).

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

Runs in MAIN context. The durable half lives in the company e2e repo `iSpeedToLead/e2e-tests`
(since 2026-10-12, user): a ticket's tests are written in ITS e2e worktree
`e2e-tests/.worktrees/<KEY>/`, by that repo's rules (Page Objects, `UI-<DOMAIN>-<GROUP>-<NN>` ids,
Subsystem Maps — `rules/e2e-repo.md` § Whose rules win where), run against the ticket's local serve +
local backend, committed at `/dev-push`, and opened for QA review only after the FE merge to dev. The
OS's old suite in `.claude/e2e/<capability>/` is frozen, out of the flow and not ported (user, 2026-10-12).

**Never the whole suite** (user, 2026-10-12): a round runs ONE scope, `ticket` = the ticket's own tests
(new or changed in its e2e branch) ∪ the tests `plan.md § e2e to check` names — the list the planner
proposed from `e2e.sh affected` and the person approved at the Plan gate. No computed `affected` run
(user, 2026-10-15: «тільки той який ми змінювали або продумали в плані» — it ran every round and slowed
the machine and Claude Code). The Commit & PR gate runs the same `ticket` scope and gets `CACHED` on
an unchanged tree.
Testing one ticket never touches another: own worktree, own serve port, own test data.

## The script — read this before touching anything

`scripts/e2e.sh` owns the worktree, the spec selection, the local env (serve URL, gateway, the user's
env file), the run lock and the run log. **Never call `npx playwright test` directly** — you would skip
all of that and get a run against the wrong host, or one that posts to the team's Slack.

```bash
bash .claude/scripts/e2e.sh doctor --key <KEY>                  # repo · deps · env file · git hooks · gateway · BE · serve
bash .claude/scripts/e2e.sh setup <KEY>                         # the e2e worktree (idempotent) → READY: <path> · branch <b>
bash .claude/scripts/e2e.sh run own --key <KEY>                 # the ticket's own tests (+ users of a changed Page Object)
bash .claude/scripts/e2e.sh run planned --key <KEY>             # the tests plan.md § e2e to check names
bash .claude/scripts/e2e.sh run ticket --key <KEY>              # own ∪ planned — the Verify and Commit & PR run
bash .claude/scripts/e2e.sh run <spec file>… --key <KEY> [--grep RE]   # exactly these files
bash .claude/scripts/e2e.sh affected <KEY>                      # CANDIDATES the FE diff can break, each with its reason
                                                                # (the planner proposes § e2e to check from it; never a phase's run)
bash .claude/scripts/e2e.sh lint <KEY>                          # npm run lint + check_test_ids.py in the worktree
bash .claude/scripts/e2e.sh status [<KEY>]                      # branch · uncommitted · pushed · PR
bash .claude/scripts/e2e.sh report --key <KEY>                  # the last run's HTML report (for the user)
```

`run` only puts the environment into a known state, so **agents may call it themselves**. Writing a test
and changing an existing one carry a decision, so they stay inside this skill's gate.

## Mode 1 — `/dev-e2e <KEY>` · ticket runtime proof (the old /dev-verify)

The step-6 (Verify) mode. Same contract as before — PASS/FAIL per criterion, nothing softened — plus the
authoring step at the end.

What runs in parallel: the read-only checks of steps 0–3b (`be-status.sh`, the `.ports` lookup,
`e2e.sh setup`, `ac-ledger.sh plan`) go in ONE parallel call; the suite and the agent run side by side
(step 4); the visual comparison fans out one judge per frame (step 4c). What never does: `perf.sh
after` (noise), the red-proof (it breaks the code the serve shows), two agents on one account.

0. **Backend precheck.** `bash .claude/scripts/be-status.sh`. If v1 (:3000) or v2 (:3001) is not
   answering, the FE loads but every API call fails, and the run would blame the FE for the
   backend's absence. `/dev-implement` § 0.5 already started it in the background, so usually it is
   up; if not, bring it up with `/dev-be-serve`. ⛔ `--remote-dev` is USER OPT-IN ONLY —
   never an agent fallback. If neither backend can be had, the affected criteria are 🟤 SKIPPED
   (backend unavailable), never FAIL. (`e2e.sh run` refuses outright — that refusal is correct.)
1. **Serve.** Port from `.worktrees/.ports` (`grep "^<KEY>=" …`); nothing listening →
   `bash .claude/scripts/worktree-serve.sh <KEY>` as a plain foreground call (it detaches `ng serve`
   itself and returns `READY:` / `STARTING:` / `FAILED:`; never `run_in_background`). :4200 is the user's own serve — never take it.
2. **The e2e worktree.**
   `bash .claude/scripts/e2e.sh setup <KEY>` (idempotent; `READY:` names the path and branch). Round 1:
   `bash .claude/scripts/e2e.sh doctor --key <KEY>` too — a ✗ on `env` or `git hooks` is the USER's
   one-time step (`rules/e2e-repo.md` § Env): say exactly which, never work around it; until then the
   round is hand-driven only and authoring waits.
   The round's ONE suite run (`ticket`) starts in step 4, in the background NEXT TO the agent, not before it:
   - its own part — the tests this ticket's e2e branch added or changed (round 1: usually none — fine).
     A red one is this ticket's row failing again.
   - its planned part — the EXISTING tests `plan.md § e2e to check` names. A red one is either the feature
     breaking something (REGRESSION → a FAILED row, the code gets fixed) or a locator / expectation the
     feature legitimately changed (STALE → the agent updates it in the e2e worktree and the change is a § 4
     dispute at the gate). No section (an older plan) → `nothing planned` on stderr: only own runs; if the
     diff plainly reaches an existing test, name it as a dispute at the gate, never run `affected` blind.
   A run on the same code, tests and arguments as the slot's last one prints `CACHED` — never re-run it
   to «confirm». This is the round's ONLY suite run. It takes the machine-wide heavy lock and runs niced
   (`lib/heavy.sh`): a `WAITING: heavy lock — <holder>` line is another session's suite / build / e2e.
   Why in parallel: the company config runs one worker (`workers: 1`, QA's call — never override it), so a
   60-test run took ~5 min on ISTL-7707 / ISTL-7691 — time the agent used to spend waiting. The suite logs in as its own `autotest+…` users and the agent as `ilya-*`
   (`rules/e2e-repo.md` § Data), and only `e2e.sh` takes the serve's run lock, so the two do not collide.
2b. **Measurement `after` — only when `plan.md` says `measure: needed`.** Runs HERE, before step 4
   starts anything: a suite run or a browser next to it turns the numbers into noise. Same modules as `before`:
   `bash .claude/scripts/perf/perf.sh <KEY> after --only <modules>` then
   `bash .claude/scripts/perf/perf.sh <KEY> compare`. Paste `compare.md` into this round of `verify.md`;
   it is the proof for the measurement scenario and for any AC that states a number. A delta inside the
   noise (TBT/LCP ±10–15 %, network KB a few %) is «в межах шуму» — neither a win nor a regression.
   No `before` → `🟤 SKIPPED (no baseline)`, never a number invented from one side.
3. **Criteria**, in priority order: `--criteria` arg → `work/<KEY>/scenarios.md` rows routed
   `verify` or `check` (the approved contract; for a design ticket these are the ONLY certification per
   `rules/tdd-bdd.md`) → `work/<KEY>/ticket.md` acceptance criteria (+ the AC column of `scenarios.md`'s Spec map) → ask.
   A `verify·e2e` row whose test is green in the round's suite run (step 4) is `PASS (e2e: <test id>)` —
   never driven by hand again.
   That is why tests are authored on a row's FIRST pass (step 6): from the next round on, the row
   costs seconds of `e2e.sh`, not minutes of agent turns.
3b. **The round's checklist comes from `ac-ledger.sh`, never from a hand mapping.**
   `bash .claude/scripts/ac-ledger.sh <KEY> plan` (read-only, seconds) decides from files: it
   fingerprints the worktree as a tree id, and re-opens a runtime scenario only when it has no row, was
   not PASS / 🟤 last time, or a file in its spec-map `Files` cell changed since the round that judged it.
   A changed runtime file in no scenario's `Files` → a full round (the map does not know what it
   touches). `unit` scenarios never enter verify — `fe-check.sh` proves them at Implement. A scoped round
   also re-drives one smoke row (the main flow's first runtime scenario).
   - Read its DRIVE / CARRY / SKIPPED. A 🟤 row the user asked to re-try (a gate answer, `fix-list.md`) →
     a file with its title, passed as `--drive <file>`. A spec map without a `Files` column (plans before
     2026-10-12) re-opens a scenario on any change — then judge which re-opened rows the change cannot
     reach and pass those as `--carry <file>`; when unsure, drive.
   - `NEEDS-DECISION (round N has no verdict yet …)` → resume that round's agent (`SendMessage`), no new round.
   - Then `bash .claude/scripts/ac-ledger.sh <KEY> open [same flags]` appends `## round N · <ISO> · tree
     <sha>` to `verify.md` with every carried row under the scenario's own name and a `⏳` row per
     scenario to drive — the agent only appends verdicts, so a carried row can no longer be misnamed.
4. **Launch the round — suite ∥ agent, both in ONE message.**
   (a) The suite, ONE Bash call with `run_in_background: true` — the one named exception to `e2e.sh`
   running in the foreground (`/dev-push` runs its e2e in the foreground, after the gate):
   ```bash
   L="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>"; mkdir -p "$L"
   K=.claude/work/<KEY>/e2e-known-red.txt; KR=(); [ -f "$K" ] && KR=(--known-red "$(realpath "$K")")
   { bash .claude/scripts/e2e.sh run ticket --key <KEY> "${KR[@]}"; echo "ticket rc=$?"; } >"$L/verify-e2e.log" 2>&1
   grep -E '^ticket rc=|^(PASS|FAIL|CACHED|WAITING)|passed|failed|flaky|no ticket tests|nothing planned|^  · |✘' "$L/verify-e2e.log" | tail -40
   ```
   A re-round after a fix runs the same `ticket` scope: the run cache answers `CACHED` when neither the
   FE nor the e2e tree moved, and a red test is re-checked alone (`e2e.sh run <spec> --key <KEY>`), never
   the set again (user, ISTL-7707: «конкретно перевір тест який падає, не потрібно ганяти завжди всі тести»).
   **Known reds are skipped, not re-run.** When `work/<KEY>/e2e-known-red.txt` exists, every `run` here
   and at `/dev-push` takes `--known-red <abs path>`: the ids it lists (one per line, `<id> — <why>`) are
   left out via `--grep-invert`, and the run says how many. The file is written by the main loop from the
   previous round's `### e2e suite` `known-red:` lines (the agent's diagnosis: env, seed data, a stale
   test awaiting heal — never a REGRESSION, never an own test), appended, never edited by an agent beyond
   that; ISTL-7707 re-ran the same 8 reds in rounds 4, 6, 7 and 9 at ~10 min each. The verify gate names
   the skipped ids in one `🔵` line every round, so the person can take one off the list (delete its line).
   (b) **Leg 1 of the `verify` agent** with: the URL, the ticket KEY (its `playwright-cli` session name),
   the absolute path of `work/<KEY>/verify.md`, the round step 3b opened (number + tree id) and its
   DRIVE list exactly as the ledger printed it — titles verbatim, never a handle (`A1`, `B gaps`, `R7`):
   the agent copies what it gets, and ISTL-7707's lettered rounds 4–5 turned 8 rows into 39
   `ac-status.sh` findings — the e2e worktree path from step 2, `suite: running`, and login hints if
   the flow needs auth. Tell it which backends are up — a criterion failing because a backend is down
   is not an FE finding and must be listed separately. Plus `e2e-wait:` — the DRIVE rows that already
   have a test in the ticket's e2e worktree (an id a previous round of `verify.md` lists under
   `authored:` or as `PASS (e2e: …)`, or an existing id the row's `plan.md` target names). Round 1 has
   none. The agent leaves those `⏳` for leg 2 instead of driving work a green test may settle.
   **Design frames.** When `work/<KEY>/design.md` exists, hand over each node's `screenshot:` path,
   breakpoint, `w×h` and token table, plus its `breakpoints:` line — the agent has no Figma tools, so
   this IS its reference (verify.md step 5a). With ≥2 frames add `visual: workflow`: the agent only
   screenshots each frame's state and writes `work/<KEY>/verify-shots/r<N>/frames.json`, the comparison
   runs in parallel in (c). One frame → the agent compares it itself. The ticket has node-scoped links
   (`ticket.md` `## Design links (Figma)`) but no cache → run `/dev-figma <urls> <KEY>` first, here in
   the main loop.
   Then end the turn without a word: both legs end with a notification. No polling, no `sleep`.
   (c) **Visual judges — when leg 1 returns with a `frames.json`**, at once (the suite may still be
   running): `Workflow({ scriptPath: '.claude/workflows/verify-visual.js', args: { key: '<KEY>',
   designMd: '<ABS work/<KEY>/design.md>', frames: <the frames.json array> } })` — one judge per frame,
   in parallel, design PNG vs screenshot against the token table. Its `markdown` goes to leg 2 as is.
   (d) **Leg 2 — ONE `SendMessage` to the SAME agent, once the suite job, leg 1 and (c) all returned.**
   It carries: the run summary (passed / failed, `rc`, the red ids, the planned reds named), the
   visual verdicts from (c), `author: yes|no` and `final-eligible: yes|no`. Leg 2 records `### e2e
   suite`, settles the `e2e-wait` rows (green → `PASS (e2e: <id>)`, red → driven by hand), diagnoses
   each planned red, writes the visual rows (an `UNUSABLE` or `UNCHECKED` frame is re-shot and judged by the
   agent itself), authors, runs the red-proof and closes the browser. The suite job's `rc=3` (environment) →
   say which run; the rows that waited on it are driven by hand in leg 2.
   Ask for authoring (`author: yes`) on EVERY round that has a `verify·e2e` row with no test yet (its
   `plan.md` row names the target: an existing id it changes, or `new UI-<DOMAIN>-<GROUP>`) — except a
   row marked `verify·e2e (test deferred — user, <gate>)`: the person put that test off, so it is driven by
   hand and never authored until they lift it; the agent
   writes a test only for a row it proved PASS, and only when `doctor` showed env + hooks ✓. Authoring
   lives in leg 2 because its `e2e.sh run <spec>` needs the serve's lock the suite job held in leg 1.
   Pass `final-eligible: yes` when `fix-list.md` has no open round — a round that then ends all-PASS
   runs the break-it-confirm-RED proof (step 6).
5. **Report.** `ac-ledger.sh open` wrote the round header and the carried rows (step 3b); the agent
   OWNS `work/<KEY>/verify.md` from there and appends its verdicts under them as it goes. Read the
   file for verdicts, never reconstruct them from its final message.
   - `PARTIAL (n/m tested — hit turn cap)` is normal on a long checklist, not a failure. **Resume
     the SAME agent** with `SendMessage` — it keeps the logged-in browser and knows what it covered.
     The `⏳ not yet tested` lines are the resume list. Spawn fresh only if the session died. A leg 1
     that ended PARTIAL is resumed BY the leg-2 message: it finishes the `⏳` rows first, then the rest.
   - Unverifiable (needs prod data, VPN-only, BE not deployed) → 🟤 SKIPPED with the reason. Never
     silently dropped, never softened into "mostly works".
6. **Author on the first pass, prove on the final one** (this is the step the removed `/dev-verify`
   never had). The planner already routed each `verify` row `e2e` or `manual` (`rules/tdd-bdd.md`
   § Design / visual work); the agent turns every `verify·e2e` row it proves PASS by hand into a test in the ticket's
   e2e worktree in that same round — FAIL and PARTIAL rounds included, for the rows that did pass.
   The test then carries that row in every later round (step 3), and if a fix breaks it, the round's
   suite run (step 4) says so before that row is driven by hand (`e2e-wait`).
   **Per criterion, in the ledger's order** (`rules/tdd-bdd.md` § The criterion is the unit of work): in leg 2
   the agent settles AC1's rows, authors AC1's `verify·e2e` test(s), runs each ONCE (`e2e.sh run <spec> --key
   <KEY> --grep '<id>'`), then moves to AC2 — never «drive everything, then author everything». One run per
   test is the norm; the 3-cycle budget below is the ceiling, not the plan. A ticket whose whole contract was `manual` adds no tests, and
   that is a legitimate outcome; say so rather than inventing one.
   - **Break-it-confirm-RED runs once, on the final round, for ONE test** — the round's
     verdict is PASS with no FAILED and no ⏳ row, and `fix-list.md` has no open round. Earlier, the
     proof would be spent on code the next round rewrites. The one is the `★` test of the main-flow
     criterion (AC1 unless the plan names another); a second proof needs the user's pick at the gate. Every
     proof costs a rebuild of the serve plus a run, and ISTL-7691 spent ~10 of them in a single round. The agent records each
     proof in `verify.md` `### e2e suite` as `red-proof: <test id> ✓ (<what it broke>)`; the ticket's
     other tests carry none, and that is not a gate dispute.
   - **Authoring budget: 3 edit→run cycles per test.** A new test still red or flaky after 3
     rewrites against code the agent proved by hand stops there: the row stays `PASS (by hand)`, goes
     `manual` with the reason, and is listed at the gate — except a `★` row, which stays `verify·e2e`: the
     gate asks whether to try again or the person puts it off (`test deferred — user, verify gate`). Tests of animation timing, frame steps or
     scroll physics are never authored; they stay `manual` (ISTL-7789: five verify runs tuning a glide test).
   - **After leg 2 returns**, in ONE parallel call: `bash .claude/scripts/e2e.sh lint <KEY>` (tsc +
     eslint + the id grammar — the same gate their CI and pre-commit run), `bash .claude/scripts/e2e.sh
     status <KEY>` and `bash .claude/scripts/ac-status.sh <KEY>` (next bullet).
     A lint FAIL goes back to the agent (SendMessage) before the gate — a test that does not compile is
     not authored. Every `verify·e2e` row still without a test on a final round is a § 4 dispute
     (author it, or route it `manual` with the reason — but a `★` row is never re-routed `manual`: its
     options are author it, or the person puts it off → `★ verify·e2e (test deferred — user, verify gate)`) — a `test deferred — user` row is not: the person
     already decided; the launch question names it in one line (`🔵 тест відкладено: <scenario>`).
   - **An edited existing file re-runs its users.** When leg 2 changed a tracked file of the e2e repo
     (`git -C e2e-tests/.worktrees/<KEY> diff --name-only origin/main -- pages utils` is non-empty — a Page
     Object, a helper), run `bash .claude/scripts/e2e.sh run own --key <KEY> "${KR[@]}"` once more before the
     gate: `own` now includes every spec importing the edited file (`e2e.sh affected <KEY>` says why). Its
     reds are diagnosed in the leg-2 terms (REGRESSION · STALE · env) and asked at this gate; the launch
     question names the edited files and their users' tally (`змінено leads-feed.page.ts — 9 тестів: 2
     зелені, 7 env`), never «змінених тестів немає». Nothing edited → the run prints `CACHED`/nothing to run.
   - **`ac-status.sh`** — the criteria ticked by the same parser the
     `/dev-hud` pane uses. `FINDINGS` on the verify side (a row not named verbatim after its scenario, a
     merged `R1, R2 — carried` row, a runtime scenario with no row) go back to the agent in ONE
     SendMessage with the 🟠 lines: it renames / splits the rows in `verify.md`, re-judges nothing. Still
     there after that → each one is a § 4 dispute. The gate's per-AC PASS/FAIL table is this script's
     table, never one rebuilt by hand — the gate and the pane show the same ticks.
   - **No separate author gate inside the ticket flow.** The ticket's new tests and every change to an
     existing test (a planned spec diagnosed STALE, a Page Object edited) are listed in the verify
     selector: count + ids in the question, each changed EXISTING test as its own § 4 dispute with the
     diff in `preview` — changing a test someone else owns is the decision here. They are committed at
     `/dev-push` and reviewed by QA in the PR opened after `/dev-merge`.

`--annotate` — interactive design feedback, MAIN context, no subagent (a subagent cannot hold a
user-interactive session). Same precheck + serve, then:
`playwright-cli -s=<KEY> open http://localhost:<port>/<route>` → `playwright-cli -s=<KEY> show
--annotate` → the user draws boxes and types notes; you receive the annotated screenshot, the
marked region's snapshot, and their words. Translate each into an actionable finding in
`work/<KEY>/design-feedback.md` (append `## round N`) — they are the user's words, don't soften
them — and `playwright-cli -s=<KEY> close` when done. Where to run the CLI and its profile:
`rules/os-internals.md` § Browser driving is `playwright-cli`.

### Step-6 close-out (ticket flow only)

`work/<KEY>/verify.md` already holds this round (step 3b opened it, the agent filled it) — never add a
second header and never overwrite an earlier round: the loop's history is the evidence trail. For a design/visual ticket, offer the interactive pass at the gate:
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
**Each item starts with its criterion** — `- AC<n> · <scenario title> — FAILED: …` (the row's AC cell in the
spec map; a row under none: `- own · …`) — and the items stand in the ticket's order, AC1's first: the
implementer closes a criterion's items with `fe-check.sh <KEY> ac <n>` and the next verify round re-drives
them in the same order. A
FAILED row's `repro:` + `expect:` lines (`agents/verify.md` § Output) go into its item VERBATIM, as
indented sub-lines: the implementer runs that repro until it is clean over every route it names, which
is what turns a one-page-per-round cascade (ISTL-7707 rounds 3–9) into one round. Also append the
round's `known-red:` lines (ids + why) to `work/<KEY>/e2e-known-red.txt` (step 4a), one per line.
The verify gate shows `n driven · m carried · k by e2e` (the ledger's counts) when step 3b scoped the round, the ticket's
tests (`+n нових тестів у e2e-tests, k змінених`), the planned tests (`з плану: m з n зелені`), and the
known reds the run skipped (`🔵 відомі червоні e2e пропущено: n — <ids>`, from `e2e-known-red.txt`).

## Writing a test in the e2e repo — what the verify agent follows

Their documents are the rules (`rules/e2e-repo.md` § Whose rules win where). What the OS adds:
1. **Read before writing**: `e2e-tests/PROJECT_MANIFEST.md` § Gates + § Conventions, `.claude/references/`
   `page-objects.md` · `testing-ui.md` · `playwright-conventions.md` · `test-data.md`, and the Subsystem Map
   whose `boundary_paths` the change touches. Reuse an existing Page Object and `pages/common/` before
   adding a locator.
2. **The id comes from their vocabulary**, the next free `<NN>` in the group (`grep -rho 'UI-<DOMAIN>-<GROUP>-[0-9][0-9]' tests`);
   a new DOMAIN or GROUP is a vocabulary change, named at the gate. The title after the id says the
   behavior; the living-spec Scenario name goes in the test's doc comment, so the two stay findable.
3. **The agent already generated the code.** Every `playwright-cli` action printed the equivalent
   Playwright TypeScript; authoring moves those locators into the Page Object and the steps into the spec.
4. **Data**: the test arranges its own user / lead through the suite's fixtures and cleanup stores, never
   edits a shared seed account, never asserts shared data (`rules/e2e-repo.md` § Data).
5. **Assert what the requirement says**, not what the DOM happens to contain — the bar of
   `rules/tdd-bdd.md`; `toBeVisible()` on an always-present container certifies nothing.
6. **Reconcile the map** the change touches (Contracts / Gotchas as needed, `last_touched` = `date +%F`) —
   their pre-commit hook refuses the commit at `/dev-push` otherwise.
7. **Prove it green, then prove it means something** (final round, at most 2 tests — Mode 1 step 6).

### What becomes a test and what stays a judgment call
The `e2e` / `manual` routing of a `verify` row is owned by `rules/tdd-bdd.md` § Design / visual work
(Figma intent, DB read-back and anything riding shared dev data stay `manual`). Their UI suite has no
visual-snapshot baselines; pixel fidelity stays the agent's Figma comparison.

## Mode 3 — `/dev-e2e heal <KEY>` · a red test is two different facts

A failing test means either **a real regression** or **a stale locator / expectation**. Deciding which is
the whole job; editing the test before deciding is the same self-approval the implementer is forbidden
(`rules/tdd-bdd.md`: never weaken a contract to make it pass).

1. Run it and read the actual failure: `bash .claude/scripts/e2e.sh run <spec file> --key <KEY>`; the
   HTML report (`e2e.sh report --key <KEY>`) and the failure screenshot are under
   `.claude/e2e/.artifacts/runs/<KEY>/`.
2. Drive the live page for the disputed step with `playwright-cli -s=<KEY>` against the ticket's serve.
3. **State the diagnosis before proposing an edit**, in one line: `REGRESSION: <what the app now does
   wrong>` or `STALE: <what the test looked for, what it is now>`. Compare with `origin/main`'s behavior
   when unsure — a test green on stage and red on this ticket's serve points at the ticket.
4. REGRESSION → the test is right and the app is wrong: the fix is code, through the normal flow. Do NOT
   touch the test. STALE → the minimal Page Object / expectation change in the ticket's e2e worktree, the
   diff shown and approved through the `heal STALE` selector (`AskUserQuestion`, diff in `preview`).
5. A test red for a reason nobody will fix soon is QA's call (`@known-bug` + a Jira link, their
   `jira-linking.md`) — never `.skip`, never delete it to green a run.

## Mode 4 — `/dev-e2e run <KEY>` / `status`

- `run <KEY>` — `e2e.sh run ticket --key <KEY>` against the ticket's serve: its own tests and the ones
  its change can break. There is no `--all`: full runs are their CI's, on stage.
- `status` — `e2e.sh status`: every e2e worktree, its branch, uncommitted files, pushed or not, open PR.
- The frozen legacy suite is out of the flow; `bash .claude/scripts/e2e-legacy.sh run <capability> --key <KEY>`
  runs it by hand only when the user asks.

## Reliability rules
- FAIL and 🟤 SKIPPED are never reworded into "mostly works".
- Only localhost ports from `.worktrees/.ports`. Never staging or production, never `--remote-dev`.
- A serve that won't compile IS the verdict (FAIL: build) — report the error, don't fix it here.
- `playwright-cli` sessions are per-ticket (`-s=<KEY>`); the agent closes its own. Never `close-all` / `kill-all` — another ticket may be mid-run.
- The suite's own browser (`e2e.sh run`) is separate from those sessions and cleans up after itself.
- Nothing in the e2e worktree is committed before `/dev-push`; the user's `env/.env.local` is never read.
- Everything under `.claude/e2e/.artifacts/` and `.state/` is disposable; never commit or copy dev
  session state out of the workspace.
