---
name: dev-plan
description: Step 2 of 6 — turn the researched ticket into a file-level implementation plan plus the BDD scenarios (an ADDED/MODIFIED/REMOVED delta against the living capability spec), append the Brief section to plan.md, and hold the plan gate. Runs workflows/plan-panel.js (scout ∥ blind CoV questions ∥ BE contract → planner → Chain-of-Verification critic → one revise), read-only. Invoke explicitly as /dev-plan <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-plan — step 2 of 6  🔒 GATE

Follow `.claude/rules/flow-phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.

**Gate re-entry** (checked first, before `begin` opens a new round): the last line of `state.md` that is neither a
`note:` nor `run start:` is
`plan done: …` and `state-log.sh <KEY> status plan` is `pending` (a resumed session, the gate never answered),
and `plan.md` / `scenarios.md` are unchanged since → run `scenarios-lint.sh` + `ac-status.sh` again and hold
the gate again from the files (step 4: its auto gate when nothing is left to ask, else the selector) — no panel,
nothing re-planned.
**Unsynced shipped round** (checked before `begin`, too): the last `merge done` of `state.md` has neither a
`spec-sync done` nor a `plan done` after it (a returned ticket whose shipped round never reached the living spec)
→ refuse, writing nothing: a `Далі` selector `Спершу закрити раунд → /dev-close <KEY>` · `Поки що зупинитися` — a new
scenarios.md would overwrite that round's delta. (An older-flow ticket re-planned on the same work dir already has
its `plan done` after the merge: no refusal.)
**First action:** `state-log.sh <KEY> start` (first phase command for the KEY in this session) ·
`state-log.sh <KEY> approve research --if-pending` (a no-gate research round answers `SKIP`) ·
`state-log.sh <KEY> begin plan`.

KEY = `$0` or parsed from the branch. Needs `work/<KEY>/research.md` with its `digest` + `analysis` sections (step 1). The
worktree must exist — the panel's scouts and critics read the FE code there: `.worktrees/<KEY>` missing
(research ran `--cached` / offline) → `bash .claude/scripts/ticket/worktree-setup.sh <KEY> <slug>`
(`skills/dev-research/worktree.md`) first; `NEEDS-DECISION` / `REFUSED` / `ERROR:` → STOP and ask.

## 1 — Inputs for the panel (scripts only, 0 tokens)

First `bash .claude/scripts/index/claude-reseed.sh` — a no-op when the index is current, a ~6 s rebuild when
`origin/main` moved since Research (days can pass between the two). Then, in one Bash call:
- **Map to reuse**, when one exists — `plan.md` already has a `### Index` and the digest said `parse: CACHED`
  (a re-plan), or `research.md`'s `analysis` cites ≥ 3 `path:line` rows into the FE repo → those rows are
  the `map` arg and the panel runs no scout. Otherwise no `map`: the scout runs inside the panel, in
  parallel with the other readers (it used to run here, serially, before the planner).
- **Lessons:** `bash .claude/scripts/close/history.sh lessons brief --cap <c>…` for the capabilities research
  points at (unknown yet → no `--cap`: every applied `brief` lesson), and `bash .claude/scripts/close/history.sh
  show <KEY>` — a return retro of THIS ticket (frontmatter without `kind: session`) means a fix round; the
  newest such `retro-<n>.md` path goes to the planner. Only session retros → not a fix round.
- **Precedent:** `bash .claude/scripts/index/claude-db.sh precedent --key <KEY>` — past tickets, requirements and
  lessons like this one, by content; the lines above `READY:` are the `precedent` arg (`(0 збігів)` → omit).
- **Dev drift:** `bash .claude/scripts/ticket/freshness.sh <KEY> hot` — files `origin/dev` changed that main lacks;
  the planner intersects them with its file list (the `hot` arg; empty → omit).
- A fix round / re-plan with a diff in the worktree: the `SPEC … ← reason` lines of
  `bash .claude/scripts/e2e/e2e.sh affected <KEY>` — candidates for `### e2e to check`, inline in the prompt.


## 2 — The plan panel (`workflows/plan-panel.js`, via the Workflow tool)

Run `Workflow({ scriptPath: "<ws>/.claude/workflows/plan-panel.js", args: {…} })` (`<ws>` = the absolute
workspace root, the directory holding `.claude/`; every path handed to a workflow is absolute) — this skill is the
user's opt-in to the workflow. It runs in the background; wait for its notification (never poll), then
continue here. What it does: **Facts** — blind Chain-of-Verification questions per criterion written from
the ticket alone (`agents/plan-critic.md`, mode `questions`) ∥ the BE contract on `origin/dev` (scout) ∥
the code map (scout, unless `map` is passed) → the living spec ∥ the unit-test map ∥ the e2e-test map
(three scouts over that map: the requirements these files stand on, names verbatim · existing specs, what
each pins today and their fakes · Page Objects, UI specs, test ids, the API client) → **Plan** — ONE `planner` with those facts inline →
**Critique** — checkers answer the questions against the plan ∥ a premise prover proves or refutes every
claim its Decisions / Open questions / Risks rest on (`file:line`, BE on `origin/dev`) → **Revise** — one
planner pass over the planner-owned blocking gaps, only when there are some.

`args`: `key` · `ws` (workspace root) · `work` (absolute `work/<KEY>`) · `worktree` (absolute
`.worktrees/<KEY>` — cut from `origin/main`, the code before this round) · `map` (step 1, when reused) ·
`hot` · `precedent` (step 1) · `budget` (`echo "${PLAN_BUDGET:-}"` — `warn` / `block`; empty → leave it out, the
old panel) · `plannerPrompt`:

"Read `work/<KEY>/research.md` FIRST — ONE file, in order: `digest` (the ticket's oriented summary — що
просять · PR-и · рішення · передісторія, the orientation the human approved) · `user-context` (the
user's standing decisions from earlier gates — **they bind the plan**) · `analysis` (the full judgment)
· the 💭 verdicts, `overall` last. THEN `work/<KEY>/ticket.md` for the full detail. Read your always-read
rule set (planner.md § Project rules) plus every rule whose `paths:` match a file the code map names. For
mockups consult `work/<KEY>/attachments/INDEX.md` (captions + where each file is referenced) and `Read`
only the relevant images. **If `work/<KEY>/design.md` exists (step 1's Figma pull), read it — its tokens,
reuse candidates and asset list are your source of design truth over hand-reading a screenshot.**
**Identify the capability this ticket touches and read `.claude/specs/<capability>/spec.md` if it
exists (deployed truth — the baseline your scenarios diff against; see `rules/flow-tdd-bdd.md`).** Durable
browser tests live in the company e2e repo (`e2e-tests/`, read-only for you): read `rules/flow-e2e-repo.md`
and map the screens the plan touches to its Page Objects and UI specs — `verify·e2e` Targets and
`### e2e to check` (planner.md § Spec map) — the ONLY existing tests Review's verify will run,
so the Plan gate shows it and the person approves it. <e2e.sh affected candidates, when step 1 had them.>
Lessons from returned tickets (`planner.md` § Do 8 — account for each in `### Уроки`): <the `lessons brief`
lines inline>. <A fix round: `Retro: .claude/history/<KEY>/retro-<n>.md` — its regression scenario is in
your delta.> Produce a file-level plan **plus the BDD scenarios (as an ADDED/MODIFIED/REMOVED delta
against the living capability spec) + spec map** (per `rules/flow-tdd-bdd.md`)."

**S-lane** (2026-10-16, user): ≤ 3 FE files in the reused map (or research's rows), ≤ 2 acceptance criteria,
no Figma link, no measurement trigger (`rules/flow-measurement.md`), no BE change the ticket waits on, not a
returned ticket's fix round → pass `lane: "S"`: the panel runs its Facts and ONE planner (its usual
model — no critic checks it, so no downgrade) and skips the blind questions, the Critique and the Revise.
Record `note: lane S — <n> files · <m> AC` in `state.md` and say
`🔵 S-lane — план без критика` in the launch question. A plan that comes back with > 3 files or an open
architectural question → run the full panel once before the gate (once, never twice) and record
`note: lane S dropped — <why>`.

**The panel's result** is short (os-rebuild 3.3): `{ verdict: 'PLAN: <n> dispute(s) · …', file, lines }` — `lines`
name each dispute, the coverage gaps and the unanswered count. The full result (`plan` · `disputes` · `fixedByRevise`
· `advisory` · `map` · `unitMap` · `e2eMap` · `markdown` · `coverageGaps` · `unanswered`) is in `file`
(`work/<KEY>/plan.result.json`); take a field with `jq` (`jq -r '.disputes[] | …'`), never the whole file:
- `plan` → `plan.md` and `markdown` → `work/<KEY>/plan-critic.md` verbatim (the gate's evidence, and what Review's
  reviewers can read) — already written by `wf-result.sh save plan`, with the scenarios cut below already made; only
  `file: null` (the save failed, the result is inline as `full`) leaves them to you as before. `map` → the Brief's
  `### Index`; `unitMap` + `e2eMap` → the Brief's `### Тести поруч` (step 3), each by `jq -r .map <file>`. The main
  loop never reads `plan.md` / `scenarios.md` whole: a point edit greps its section, the gate reads `lines` and the
  disputes from the file.
- `disputes` → each becomes its own § 4 dispute at the gate (step 4), with its `question` as the text
  and the gap's `evidence` in the `preview`.
- A `coverageGaps` or `unanswered` entry is NOT clean — say `🟠 критик не перевірив: …` in the launch
  question.
- The workflow failed (the planner or the questions reader returned nothing) → spawn `planner` directly
  with the same prompt, as before the panel, and say `🟠 план без критика` in the launch question.

Save to `plan.md` (the script did it when `file` is set), then **MOVE** (cut, not copy) the region **between the `<!-- scenarios.md -->` and
`<!-- /scenarios.md -->` delimiters** verbatim into `scenarios.md` (the Capability line + the delta in
living-spec block shape + the Spec map — the contract Implement certifies AND the delta `/dev-close`
merges back). Strip the delimiter comments. In `plan.md` the region becomes ONE line,
`Сценарії і spec map → work/<KEY>/scenarios.md` — the contract lives in one place, so a gate edit can
never leave two copies that disagree. A gate change to the scenarios is made in `scenarios.md`, and
a scenario the answer adds or rewrites gets its criterion in the AC cell: `AC<n> — plan gate: <the pick>`
when it proves the ticket's criterion (it may be the `★`), `AC<n> · user — plan gate: <the pick>` when it
exists only because of the decision (`rules/flow-tdd-bdd.md` § The loop).
Gate answers and lint findings are point edits; a change of approach is one `planner` spawn with the answers
verbatim (tagged `user`) that returns only the changed sections and spec-map rows, never whole files (L-088).

## 3 — Append `## Brief` to plan.md (in the SAME turn as presenting the gate)

Use the gate wait — it is read-only, no code is written. The moment the user approves, the
spec-author/implementer/reviewer start with zero discovery instead of a re-exploration burst. The Brief
is the LAST section of `plan.md` (never a separate file, never a copy of another artifact — point,
don't paste). Pre-digested, with provenance — never paraphrase code:
- **Orientation:** one line — `work/<KEY>/research.md` (`digest` = what the human approved at
  Research · `user-context` = standing decisions): downstream agents read those two sections.
- **Binding rules:** the rules whose `paths:` globs match the plan's FINAL touched files (a plan may
  add a file kind the map lacked, e.g. a new `.scss`) → the exact rule FILES that bind (+ `flow-tdd-bdd.md`
  always). The agents still read those files themselves; the Brief only removes the glob-matching step.
- **`### Index`:** the panel's `map` (the scout's rows, or the map step 1 reused), plus `claude-db.sh` rows
  only for plan files it did not cover — `file:line` rows verbatim, deduplicated.
- **`### Тести поруч`:** the panel's `unitMap` and `e2eMap` verbatim, re-cut to the plan's FINAL files —
  spec-author and implementer extend those specs and fakes, verify writes through those Page Objects and
  that API client, instead of hunting for them again.
- **`### Уроки з повернень`** (only when lessons were passed): re-run `history.sh lessons brief --cap <c>…` with the
  plan's FINAL capabilities and keep the lines verbatim — spec-author and verify see the same traps.

The plan's own file list IS the plan pointer — do not restate it. If the gate outcome changes the plan,
refresh the Brief before any agent is spawned — a stale Brief misdirects them. A gate decision that
changes direction is APPENDED to research.md's `user-context` (`printf '%s\n' "### <ISO> — plan gate
decisions" "<…>" | bash .claude/scripts/jira/research-write.sh <KEY> user-context --append`), so every
later agent sees it.

## 4 — 🔒 GATE

Show the plan **and** the BDD scenarios; get explicit approval before any spec or code is written.
Render the scenarios as a delta *against deployed truth* — lead with what the living capability spec
**already guarantees** (the planner's "Already true" line), then this ticket's **ADDS / MODIFIES /
REMOVES** — so the user signs off on *what behavior will be certified* and on any change to existing
behavior (a MODIFIED/REMOVED the ticket did not ask for is a deliberate regression the human owns), not
just a file list. Open questions no source answers → resolve with the user first.

**Measurement — the system proposes, the human decides.** Read the plan's `### Measurement` block
(`rules/flow-measurement.md`). Put its `measure:` line in the gate question as its own line, e.g.
`Заміри до/після: потрібні — index.html і стартові скрипти (bundle + net, 3 маршрути)` or
`Заміри: не потрібні — логіка одного lazy-компонента`. Approving the plan approves that choice — it is
never a dispute of its own; a user who disagrees answers `Змінити — …` and the block is edited before the
gate closes. On `needed`,
write the routes to `work/<KEY>/perf/routes.json` (`[{"role":"guest","path":"/"}, …]`) on the approval,
BEFORE calling `Skill(dev-implement)`, so it can take `before` without re-reading the plan.

Before presenting, run `bash .claude/scripts/plan/scenarios-lint.sh <KEY>` and
`bash .claude/scripts/check/ac-status.sh <KEY>` (0 tokens each) and put both verdicts in the gate question.
`ac-status.sh` checks the criteria side: a ticket AC with no `- AC<n> → <fate>` line, a spec-map row
citing an AC the ticket lacks, an AC this round owes with no scenario, and the tree (`rules/flow-verify-design.md`
§ One headline test per criterion): a criterion of the round without a `★` (`no-headline`) or with two, a `★`
that does not count (`bad-headline` — ours, a hand check, under a criterion this round does not prove), a
deferral in the wrong form (`bad-deferral`), a decision of the person's under no criterion (`no-ac`), a
sub-criterion of ours that is no test (`no-test`). A finding the
planner can fix goes back to it — a criterion left without a `★` included; a `★ unit (no e2e: …)` with its
reason is the planner's call, one `Вирішено сам` line, never a dispute. `scenarios-lint.sh` checks, among others: a malformed delta heading (dropped SILENTLY at spec-sync), a phantom
MODIFIED/REMOVED (spec-sync STOPs), a scenario-less requirement. Findings → send the planner back to fix
`scenarios.md` before the gate — except a new e2e DOMAIN/GROUP missing from the e2e registry (5c): a § 4
dispute at this gate (`Нова група тестів <D>-<G>` · `Взяти наявну <…>`), and only that answer writes
` (new vocabulary — user, plan gate)` right after the id in the row.

**Plan budget** (`PLAN_BUDGET=warn|block`, `rules/flow-verify-design.md` § Budget; unset → skip this paragraph):
- `scenarios-lint.sh` prints `budget:` / `budget-violation:` lines — under `warn` each goes to the launch question
  as one `🟠` line (the planner may cut first: one spawn, the cut rows into `### Ризики, не перевіряємо`); under
  `block` its `NEEDS-DECISION (plan-budget)` sends the planner back to cut, or a `BUDGET-OVERRIDE` stands — never
  an auto gate while it is unanswered.
- `### Ризики, не перевіряємо` is shown under «Зверни увагу» in the launch question (its count and the 1–3
  weightiest lines) — what the round deliberately does not prove, so the person can pull a row back.
- A digest `Коментарі` item `… — суперечить опису` the plan carried as `AC<n> — коментар …` is a § 4 dispute
  (the description's rule vs the comment's, its author and date), never settled by the planner.
- A plan with UI criteria gets the dispute **«Сторінка-ціль»** (header `Сторінка`): where on dev the component
  lands, `preview` = a screenshot of that dev page (`work/<KEY>/screens/target-page.png`, full `file://` path); the
  answer is recorded as `note: plan gate: target page — <answer>` (step 4.6 reads it later).
- `### Slices` (≥ 15 AC or ≥ 3 surfaces) is a § 4 dispute: `Йти зрізами` (recommended, the slices listed) ·
  `Одним раундом`; the pick is recorded as `note: plan gate: slices — <answer>`, and on `Йти зрізами`
  `/dev-implement` passes the approved slices to `implement-flow.js` as `slices: [{ name, acs }]`.

Write `plan done: <ISO> · agents:<n>` (n = the panel's agent count) (`state-log.sh <KEY> line "…"`) BEFORE the selector,
and close every open `work/<KEY>/fix-list.md` round (`closed: superseded by plan <ISO>`) — the new plan is the
scope now; an open round would make `/dev-implement` run only its old items.
**Auto gate** (`rules/flow-phase-report.md` § 2) — no dispute is left after the lookup below (no Open question, no panel
dispute, no MODIFIED / REMOVED to ask), `scenarios-lint` and `ac-status` — run AGAIN after the lookup's edits to
`plan.md` / `scenarios.md` — have nothing, and no `coverageGaps` / `unanswered` / `🟠 план без критика` (an S-lane
plan qualifies: Implement's critic and Review still read it): print the launch question as plain text, write the Brief and
`perf/routes.json` (as on an approval), `state-log.sh <KEY> auto plan "0 disputes · lint clean"`, then
`Skill(dev-implement, <KEY>)` in the same turn — only after the `auto` call has returned, never in the same parallel
message (the guard reads that line). A REFUSED from either → the selector below. Otherwise present the gate as the `plan` selector — `AskUserQuestion`, shape
and answer handling per `rules/flow-phase-report.md § 1`; options, recommended first: `Затвердити → /dev-implement` · `Змінити план` · `Скласти план заново` · `Поки що зупинитися`. The question itself carries the Already true / ADDS /
MODIFIES / REMOVES counts and the artifact paths. Disputes are only what no source answers (`rules/flow-phase-report.md` § 3):
first look up every `### Open questions` item and every panel `disputes` entry in `ticket.md`, the `slack-sweep` and
`user-context` of `research.md`, the earlier gate notes of `state.md` (this ticket's Research gate, an earlier
round's), the project rules and memory — one they answer is applied to `plan.md` / `scenarios.md` as that source says (`note: plan settled —
<source>`), never asked. Then ask: every Open question left · every panel `disputes` entry left · a MODIFIED / REMOVED
of living-spec behavior the ticket does not ask for. Never asked — the planner's calls, ≤ 3 of them named under
`Вирішено сам`: `### Decisions` entries, `measure:` (its line stays in the launch question), a `verify` / `unit`
route, a `★` choice. Open questions and the panel's disputes are all asked; the rest ≤ 3, riskiest first, the
others named. More than 4 questions in all → split the gate: a questions-only call first, then the gate call. The launch option
`Затвердити → /dev-implement` records the approval and launches in one pick; its description says that
Implement writes the RED specs, the code criterion by criterion and the checks, then goes on into Review
without a stop. The `plan gate: approved <ISO>`
line is appended when the answer arrives (`bash .claude/scripts/ticket/state-log.sh <KEY> approve plan`) — or,
if the user just runs the next command, by its first action (`approve plan --if-pending`); never a raw
echo (`rules/flow-phase-report.md` § 2, Recording).

