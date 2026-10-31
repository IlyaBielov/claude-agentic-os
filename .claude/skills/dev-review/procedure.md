
# /dev-review — the procedure behind SKILL.md

Moved here verbatim from `SKILL.md` (os-rebuild 3.5): the launcher reads a section when its step needs it. What
`workflows/review-flow.js` now does by itself is marked **(review-flow)** — the text stays as the contract it follows.

`rules/flow-phase-report.md` binds in the ticket flow. Writer ≠ certifier: the reviewer and the verify agent
are separate invocations from whoever wrote the code. Neither runs tsc, lint or the suite — Implement's
check did (`check.md`). Every path handed to an agent or a workflow is absolute.

**Standalone** (no KEY, `--staged`, `--range a..b`): `review-bundle.sh <repo> <base>` (no outdir — use the
printed `BUNDLE=`), then step 2a on that scope; report the findings ranked, no gate, no state, no `Далі`.

**Precondition first** (before anything is written): an `implement done` line (clean, or an older
flow's plain one) newer than any `implement started`, and `check.md`'s last round `PASS` on the tree as it
stands — else `fe-check.sh <KEY> gate` once (a ticket from the older flow may predate check.md). Not met →
a `Далі` selector offering `→ /dev-implement` and stop.
**Auto-fix re-entry** (checked first): the KEY's last phase line is `review gate: auto-fix …` — its fix-list round is
written and `/dev-implement` never started (a refused launch, a closed session) → re-run nothing, write nothing: a
`Далі` selector `Виправити → /dev-implement` · `Поки що зупинитися`.
**Gate re-entry** (checked before `begin`, which would open a new round): the last line that is neither a
`note:` nor `run start:` of
`state.md` is `review done (…)`, `state-log.sh <KEY> status review` is `pending`, `review-bundle.sh --check
<abs work/<KEY>/review-bundle>` says `FRESH` and `verify.md`'s last round has a `### Verdict` that is not
`PARTIAL` → re-run nothing: hold step 3.4 again from `review.md`'s and `verify.md`'s last rounds (its auto gate when
nothing is left to ask, else the selector).
**First action:** `state-log.sh <KEY> start` (first phase command for the KEY in this session) ·
`state-log.sh <KEY> begin review`. Implement has no gate, so nothing is approved here.

**Round type.**
- **Proof round** — launched by push's `Довести` (the last `note:` line starts `note: ship gate:` and names
  `Довести` — the dispute's note or the launch pick's) and
  the code has not moved since the last review round (`review-bundle.sh --check` → `FRESH`): no code review.
  For each criterion `ac-status.sh <KEY> --ship` names in a `🔴 unproven-headline` line whose ★ is
  e2e / check / accepted manual (a unit ★ is push's `fe-check suite`, not a browser row), write its ★
  scenario title VERBATIM from the spec map (the script's line is shortened; a title two runtime rows share takes
  its route prefix, `check: <title>` · `manual: <title>` · `e2e: <title>`) one per line to
  `work/<KEY>/prove.txt` and pass `--drive <abs prove.txt>` to `ac-ledger.sh plan` and `open`; verify-flow runs
  with `author: true`, then the red-proof (step 2b; no code changes in a proof round, so it is final; each row ends
  `PASS (e2e: <id>)` or FAILED). Then step 3.
- **Fix round** when `review.md` already has a round and the last `fix-list.md` round, `from review` or
  `from push`, is
  `closed: implement done …` after it — the code moved only by those items (a `from check` retry before
  any review is still the first code: a full round).
- **Verify-only round** — launched by `Перевірити ще раз` (the last note `note: review gate: Перевірити ще
  раз`), `verify.md`'s last round `PARTIAL` and the bundle `FRESH`: no code review — `review.md`'s last round
  stands (step 3.2 appends nothing); a new round is opened (the ledger re-drives what was not PASS) and only
  step 2b runs. Then step 3.
- Anything else (no review yet, a returning ticket's new plan) → **full round**.

## 1 — Facts

One parallel message:
- `bash .claude/scripts/check/review-bundle.sh <abs worktree> origin/main <abs ws>/.claude/work/<KEY>/review-bundle
  specsRed=<abs specs.red.md> scenarios=<abs scenarios.md> specTamper=<abs spec-tamper.md>` (each only if
  it exists) — keep its lines: `BUNDLE=` · `FILES= LINES=` · `EXTS=` · `TREE=`.
- `bash .claude/scripts/check/ac-ledger.sh <KEY> plan` — which runtime rows this round drives (DRIVE), carries
  (CARRY) or skips. `NEEDS-DECISION (round N has no verdict yet …)` → a run that was cut off (a closed
  session, a killed workflow): no new round, no `open` — step 2b launches verify-flow on that same round, and
  it drives only the rows still ⏳ there (the workflow's `resumeFromRunId` when this session still has the run).
- `bash .claude/scripts/env/be-status.sh` · a fresh serve: `bash .claude/scripts/ticket/worktree-stop.sh <KEY>
  --keep-warm && bash .claude/scripts/ticket/worktree-serve.sh <KEY>` (a serve that lived through Implement may hold a
  stale bundle — a new folder, ENOSPC — and the browser would judge old code under the new tree) · `bash .claude/scripts/e2e/e2e.sh setup <KEY>` (+ `e2e.sh doctor --key <KEY>`
  on round 1: a ✗ on env or hooks is the person's one-time step — say so; until then no authoring).
- `bash .claude/scripts/perf/baseline.sh check <KEY>` — the Check stage's build vs origin/main's bundle; a `🟠`
  (grew past min(1 %, 2 KB)) is one `Зверни увагу` line at the gate, never a fix item by itself.
- `bash .claude/scripts/check/floor-guard.sh <KEY>` — a check loosened in code or config (eslint-disable, `any`, a raised
  budget …); `NEEDS-DECISION (floor: n)` goes to step 4.
- Fix round: `bash .claude/scripts/check/fix-scope.sh <KEY>` — files moved outside the fix list and dropped
  failing inputs go to step 4, which settles them.

Then: `bash .claude/scripts/check/ac-ledger.sh <KEY> open [same flags]` (the round header + carried rows into
`verify.md`). `plan.md` says `measure: needed` → once the serve answers, `perf.sh <KEY> after --only
<modules>` + `perf.sh <KEY> compare`, BEFORE step 2 starts anything (a suite next to it is noise).
`ac-ledger.sh <KEY> rows` says per ⏳ row what verify does with it (`mode`: `check` · `drive` · `e2e-wait` — its
test exists · `author` — a `verify·e2e` row with no test yet, driven and then authored).

## 2 — Review ∥ Verify (one message, everything in the background) **(review-flow)**

`workflows/review-flow.js` runs 2a and 2b together, waits for the serve before the drivers, runs the
temporary-edit rows after the code review and closes the round; the main loop passes it the round type's
choice (`review: panel | reviewer | none`) and the args below. CodeRabbit beside a single reviewer stays the
main loop's background Bash call.

**a. Code review.**
- Full round, `FILES > 4` or `LINES > 200` → the panel:
  `Workflow({ scriptPath: '<ws>/.claude/workflows/review-panel.js', args: { bundle, worktree, base: 'origin/main',
  extensions: <EXTS>, hasSpecsRed, hasSpecTamper, hasScenarios, capabilitySpec: <abs .claude/specs/<cap>/spec.md>,
  ticket: <abs work/<KEY>/ticket.md>, plan: <abs work/<KEY>/plan.md>, key: '<KEY>', scope: '<one line>' } })` (the
  `requirements` finder checks every criterion of the round is implemented). A dead finder = that dimension unreviewed, never clean.
  With `key` CodeRabbit is one more finder inside it: its critical / major go to the same refuter, a defect both
  raised is ONE finding tagged `[<dimension>, coderabbit]`, and a SKIP / ERROR / INCOMPLETE is a coverage gap.
- Small full round, or any fix round → ONE `reviewer`: the repo, `origin/main`, the bundle, and
  `ticket.md` / `plan.md` / `scenarios.md` / `specs.red.md` / `spec-tamper.md`. A fix round names the
  delta `git -C <worktree> diff <prev TREE> <this TREE>` and FIRST traces every `failing-input` line of
  the fix round through the new code (`### Repro re-check`: fixed · still failing · cannot tell); it
  raises only blocking findings the delta caused.
- Small full round of a ticket (the single reviewer — never a fix round, reviews are rate-limited; never
  `--staged` / `--range`) → CodeRabbit beside it, ONE Bash call
  with `run_in_background: true`: `bash <abs ws>/.claude/scripts/check/coderabbit.sh <KEY>` (2–15 min; writes
  `work/<KEY>/coderabbit.md`). `SKIP:` = not reviewed (one `🟤` line at the gate, never «clean»); `· ORG …` = the free limits applied (one `🟠` line).

**b. Verify** — `workflows/verify-flow.js` (only when the open round has a `⏳` row), once the restarted serve
answers (`STARTING:` → wait for the port with the Monitor tool, an `until curl -s …` loop):
```
Workflow({ scriptPath: '<ws>/.claude/workflows/verify-flow.js', args: {
  key, ws: <abs workspace>, serve: 'http://localhost:<port>', backends: <be-status.sh, one line>,
  logins: <per role the rows need: the `ilya-*` account and the values they expect — the main loop reads
          .claude/rules/flow-dev-db.md § How verify/testing uses the DB; the agents never read a credentials file>,
  design: <abs work/<KEY>/design.md + its frames, when the file exists>, author: <e2e.sh doctor ✓>,
  suite: <false only when the ticket has no own tests and plan.md § e2e to check names none>,
  vocabulary: <a test-id DOMAIN/GROUP the person approved at the plan gate> } })
```
It reads the round's ⏳ rows itself (`ac-ledger.sh rows`) and runs, all in the background: the check rows by
their own commands (`ac-ledger.sh check` keeps each output — a check row is not recorded without one or a
`by hand:` reason) · a fresh `verify` driver per criterion group, two browsers at once, each in its own
`-s=<KEY>-<group>` session · the round's e2e run (`verify-suite.sh ticket`, detached), then its triage
(`e2e-wait` rows green → `PASS (e2e: <id>)`, red → driven by hand; planned reds REGRESSION / STALE / known-red) ·
then `e2e-author` (never a driver) writes the tests of the proven `author` rows and updates the STALE ones ·
the own run again when the e2e code moved (the users of a changed Page Object) · `e2e.sh lint`. A driver cut off
leaves its rows ⏳ and a second one takes them; a check row that needs a temporary edit of the FE worktree comes
back in `editRows` (the code review may still read that worktree). Every verdict goes through `ac-ledger.sh record` (the round's
lock; a title not verbatim is refused at once); the workflow never writes the `### Verdict` line.

Its result → the main loop, one parallel message: `e2e.sh status <KEY>` · `ac-status.sh <KEY>`; `e2eRed` (a row
whose test went red, passed by hand — its ★ is still unproven) is a `🟠` line; `knownRed` lines
appended to `work/<KEY>/e2e-known-red.txt` — each NEW one is a gate dispute (`Відомий червоний` · `Регресія`): a
regression filed as known-red is never run again; `changed` / `stale` / `unplanned` / `authoringStopped` /
`authorPending` / `coverageGaps` go to step 3.4. A gap «blocked — serve …» → wait for the port, then launch
verify-flow once more on the same round (it drives only what is still ⏳).

**Temporary-edit check rows** — `editRows` not empty → once the code review has returned,
`Workflow(verify-flow.js, { key, ws, serve, logins, only: 'check-edits', editRows })`: one verify agent edits, runs,
reverts and proves the tree id while nothing else reads the worktree. One verify-flow per KEY at a time — never a
second launch while one runs (another session's included: `reference_parallel_sessions`).

**Close the round** after the result **(review-flow)**: `bash .claude/scripts/check/ac-ledger.sh <KEY> close` — the `### Verdict:` line
counted from the rows (a FAILED row, `[extra]` ones too → FAIL, a ⏳ left → PARTIAL, else PASS); the workflow's
own counts never decide it. Under `PLAN_BUDGET` (`rules/flow-verify-design.md` § Budget) a FAILED `verify·manual`
row that is not the ★ is EVIDENCE: `close` names it (`🔵 EVIDENCE …`) and leaves it out of FAIL, it opens no
fix-list item, and the gate shows it under «Зверни увагу»; verify-flow gets `budget` (`echo "${PLAN_BUDGET:-}"`)
and authors only the ★ / P1 rows (`handOnly` = the rest, one `🔵` line). Nothing to drive (no ⏳ row and none owed a test) → no workflow; `close` alone (the
carried rows stand).

**The red-proof** — spent once, on code that ships: `close` said `CLOSED: round N — PASS`, this round's code review
returned zero 🔴, the spec map has an e2e ★ and no round of `verify.md` holds a `red-proof:` line yet →
`Workflow(verify-flow.js, { key, ws, serve, logins, only: 'red-proof', redProof: { ac: 'AC<n>', testId, spec } })`
— the map's first e2e ★ whose test exists, its spec path relative to the e2e worktree. A verify agent breaks the
behavior, sees the test go RED, restores and proves the tree id; it never wrote the test; its `red-proof:` line
is noted into the closed round. `result` other than `RED` or `treeMatches: false` → one `🟠` line at the gate.
Still no `red-proof:` at a PASS gate → `Довести зараз` without asking (below), never silence (a FAIL gate loops
anyway; the proof waits for the round with zero 🔴); it still cannot run → one `🟠` line.

## 3 — 🔒 GATE

1. **(review-flow: `bundle:` line; `REVIEW-ROUND: STALE`)** `bash .claude/scripts/check/review-bundle.sh --check <BUNDLE>` — `STALE` → re-bundle and re-run the review
   before any finding counts. A single-reviewer round's CodeRabbit run still going → wait for its notification
   (its last line, READY / SKIP / ERROR) before the selector: a gate shown without it could approve a
   `critical` it never offered. `INCOMPLETE` / `SKIP` / `ERROR` → one `🟠` / `🟤` line, never «clean».
2. **(review-flow: `wf-result.sh <KEY> review-md`)** Append the review to `work/<KEY>/review.md`: `## round N · <ISO> · tree <TREE> · <panel|reviewer>`.
3. AFTER step 4's settling (it moves findings both ways): `state-log.sh <KEY> line "review done (PASS|FAIL, <n>/<m> runtime): <ISO> · agents:<n>"` — FAIL when a
   row FAILED, a confirmed 🔴 finding is open, a blocker sits under `⚠ Unverified blocking` (the refuter returned no
   verdict — open until fixed or the step-4 reviewer refutes it), or verify ended `PARTIAL` (⏳ rows never driven are no PASS;
   a gap verify-flow can still close — a serve that came up — is relaunched on the round before `close`). `/dev-push` refuses to approve a FAIL round.
4. **Settle before asking** (`rules/flow-phase-report.md` § 3 — the main loop decides; each call one `Вирішено сам`
   line when it matters, else counted):
   - a blocker the refuter disputed — read both reasonings and the code; real → it stays 🔴, else it stays refuted;
   - each blocker under `⚠ Unverified blocking` — ONE `reviewer` judges them all («refute or confirm each, a
     concrete failing input or the rule it breaks»); refuted → under the fix-list round (or, on a PASS, in
     `review.md`) `  - resolved at gate (agent: reviewer refuted — <why>) \`<file:line>\``; confirmed → 🔴;
   - a non-blocking correctness finding with a user-reachable failing input in code this ticket wrote → 🔴, it goes
     into the fix round; 🟣 pre-existing bugs → left alone (memory: minimal scope), one line;
   - a dead finder → that dimension once more as ONE `reviewer`; dead again → one `🟠` line, never «clean»;
   - spec-tamper and Implement's `unit-red:` / `spec-tamper:` fields — `CHANGED` with no assertion lost, `PROVES-
     DEPENDENCY` («red only because it does not compile …»), a `PROVES-NOTHING` on a «guard», `🟠 ADDED` on a first
     round → `spec-tamper.sh <KEY> accept`, one `🔵` line; a weakened assertion (`TAMPERED?` with one lost) or
     `UNPROVEN` with no «red scenarios on origin/main» line naming the criterion's own scenario → a fix-list item
     `- AC<n> · 🔴 red: \`<spec>\` — <why>` (the spec-author rewrites it) on a round that FAILs anyway; on a PASS
     round accept it with one `🟠` line (another loop for a test of code that works is not worth it);
   - Implement's other fields (scan left, not fixed, drift, unmapped, dev-conflicts) and its `critic:` notes → the
     main loop acts on each it can (a scan hit: fix item; drift the plan never named: fix item reverting it, or
     one line when it is harmless); dev-conflicts are `/dev-merge`'s, one line;
   - e2e: a changed existing test (STALE), an `unplanned:` spec, `authoring stopped` on a ★ row (one more `e2e-author`
     on that row; still stopped → a DISPUTE `Відкласти тест` · `Прийняти ручну перевірку` — a hand read as a
     criterion's only proof is the person's, `rules/flow-verify-design.md`), a carried row verify contradicts
     (re-driven), a red-proof missing at a PASS (the break-it run, as `Довести зараз` below);
   - floor-guard's findings are the person's, never settled here: a DISPUTE «послаблено перевірку — так задумано?»
     (`Залишити` · `Прибрати → fix item`), the finding's line in `preview`; more than § 3's three → the riskiest
     asked, the rest named in it;
   - fix-scope's `DROPPED` / `REPRO-DROPPED` → carried into the round; its `DRIFT` (files the fix moved outside its
     items) → a fix item reverting a change no item asked for, or one line when it is part of the fix; Implement's
     `unit-red: regression not written` → one `🔵` line (the reviewer traced the input); a fix direction other than the reviewer's
     `**fix:**` → `  - departs (agent: <why>): <how>`; a single-reviewer round's CodeRabbit `critical` / `major`
     the reviewer did not raise → the main loop reads the code: real → a fix-list item `— CodeRabbit: <title>`,
     else counted.
   **Auto gate** (`rules/flow-phase-report.md` § 2) — no dispute is left, the verdict is not PARTIAL and no coverage gap
   stands (a finder dead twice, any CodeRabbit verdict other than `READY` — panel or single reviewer, an Implement
   `critic: AC<n> UNCHECKED`): print the launch question as
   plain text, then — PASS → `state-log.sh <KEY> auto review "PASS · 0 disputes"` and `Skill(dev-push, <KEY> --push)`
   (its own push question is the person's look at the round); FAIL → the fix-list round (step 5 `Виправити` — the
   round only: no `note: review gate:` line, nobody picked anything, and that line would reset the cap) and
   `fix-scope.sh <KEY>` `READY:` / `SKIP:`, `state-log.sh <KEY> auto review-fix "<n> items"` and
   `Skill(dev-implement, <KEY>)` — each `Skill` only after its `state-log.sh auto` call has returned, never in the
   same parallel message (the guard reads that line). A REFUSED (the third fix round in a row, an older guard) or a fix-scope
   `NEEDS-DECISION` → the selector below.
   **The selector** — ONE `AskUserQuestion` call (`rules/flow-phase-report.md` § 1), `header: "Рев'ю"`. Disputes
   (≤ 3, the rest named) only for what is left: a result that cannot meet a rule the ticket's people wrote
   (a size, a limit, a «unchanged») · a behavior the ticket and Slack leave open · a scope move · a person's
   action (a login, a hand-sent push, a question to PM / BE) · a new e2e `known-red:` line (`Відомий червоний` ·
   `Регресія` — a regression filed as known-red is never run again). Non-blocking findings — CodeRabbit's `minor`
   and below too — are counted and stay in `review.md` / `coderabbit.md`.
   The launch question: the per-AC table from `ac-status.sh`, blocking / non-blocking counts, the top
   findings one line each, new e2e test ids, the review URL to look at
   (`Подивитися: http://localhost:<port>/<route>`).
   Options: PASS (nothing 🔴, no FAILED row, not PARTIAL) → `Прийняти → /dev-push --push` (its own push
   question stays the second confirmation) · `Виправити → /dev-implement` · `Поки що зупинитися`. FAIL →
   ONLY `Виправити → /dev-implement` · `Поки що зупинитися` — a FAIL is never accepted into a push. A
   PARTIAL with no 🔴 and no FAILED row → `Перевірити ще раз → /dev-review` (a verify-only round: the ⏳ rows)
   · `Поки що зупинитися`. A 🔴 the person rejects in its dispute no longer counts: when nothing else
   fails, write a fresh `review done (PASS, …)` line, `closed: resolved at gate <ISO>` under the fix-list round
   written for the FAIL, then present the gate again with the PASS options.
5. **Answers.**
   - A spec-tamper dispute answered «keep the change» → `bash .claude/scripts/check/spec-tamper.sh <KEY> accept
     <worktree-relative paths>`, so later rounds compare against the accepted text.
   - The red-proof (step 4, no question): `Довести зараз` → `note: review: Довести зараз`, verify-flow
     `only: 'red-proof'` (step 2b), its `red-proof:` line noted into the round (even a closed one), before the
     selector; a person who answers «без red-proof» in free text → `note: review gate: Без red-proof`.
   - `Прийняти` → `state-log.sh <KEY> approve review` + launch.
   - `Виправити` (a loop-back: it approves nothing). **(review-flow writes the FAIL round's findings and FAILED rows with
     `fix-list.sh <KEY> round`; the main loop adds step 4's items and sub-lines with `fix-list.sh <KEY> add | sub`, never by
     hand.)** On a FAIL the round below is written BEFORE the selector —
     step 4 already settled what goes in it — and `fix-scope.sh <KEY>` runs on it there: a `NEEDS-DECISION` line
     step 4 cannot settle is a dispute of the same call, its answer amends the round (`(user: …)`), and the pick
     only records `note: review gate: Виправити` and launches. On a PASS (the person wants a finding fixed) it is
     written after the pick. The round, in `work/<KEY>/fix-list.md`:
     `## round N — from review · <ISO>`, one item per 🔴 finding, `⚠ Unverified blocking` finding the person did
     not reject, FAILED row, and each finding the person
     chose to fix (that item ending ` (user: <label>)`) — `- AC<n> · <severity> <file:line> — <what is
     wrong> — fix: <how>` (the AC whose spec-map `Files` cover the file, else `own`); a FAILED row as
     `- AC<n> · 🔴 FAILED «<row title>» — <observed vs expected>`; the step-4 items; in the ticket's order; under each item its failing input pasted from `fix-scope.sh <KEY> --emit-repros`, a FAILED
     row's `repro:` / `expect:` lines verbatim, a new unit test the fix needs (the finding asks for one, or a unit test can
     pin the bug) as `  - red-spec: <the behavior the test pins>` — the workflow has the spec-author write it red BEFORE
     the fix, never the implementer — and a different fix direction as
     `  - departs (user: <label>): …` (the main loop's own call: `(agent: <why>)`). A 🔴 the person rejected at this gate → `  - resolved at gate (user:
     <answer>) \`<file:line>\`` under the round; a failing input they waived → `  - failing-input-waived
     \`<file:line>\` (user: <answer>)` — so `fix-scope.sh` never asks it again; every `resolved at gate (agent: …)` line
     step 4 wrote for this review round (in `review.md` on a PASS) is copied under the round too. Then `state-log.sh <KEY> line
     "note: review gate: Виправити"`, then `bash .claude/scripts/check/fix-scope.sh <KEY>` on the round just written:
     `NEEDS-DECISION` (a dropped failing input, a `departs` never asked, a nits-only round) → those disputes now,
     the round amended, before the launch; `READY:` / `SKIP:` → launch.

## Micro rounds — `MICRO_ROUNDS=1` only (os-rebuild step 5; unset = everything above, unchanged)

`echo "${MICRO_ROUNDS:-}"` once at the start; `1` → review-flow gets `micro: true`, nothing else changes in the steps.
- **Blast radius** **(review-flow)**: the reviewer (panel finders and the single reviewer) also returns `blastRadius`
  (`agents/reviewer.md` § Blast radius); `ac-ledger.sh <KEY> plan --adjacent <review.result.json>` turns it into ≤ 6 rows
  `[extra] ADJACENT (diff) · <neighbour>` — own, never ★, never a map row — and verify-flow `only: 'adjacent'` drives
  them before `close` (a FAILED one fails the round like any `[extra]` row); `review.md` gets its `### Blast radius` block
  (`wf-result.sh review-md`). Every driver reads `requests` + `console` on each ★ (`agents/verify.md` § Every driven row 3).
  A `check` row «design-check PASS» is run by `ac-ledger.sh check` through `design-check.sh`, not by a driver.
- **Micro fix** **(review-flow)**: a FAIL with no FAILED row whose findings pass `fix-scope.sh <KEY> --micro --review
  <json>` (1–5 blocking items, each at `file:line`, no spec, no new test, no requirements finding, < 3 micro fixes since
  the last `## round`) → `fix-list.sh <KEY> micro` writes `## micro <n>` (no `## round`, no `state.md` round) →
  implement-flow `micro` (one implementer in the same tree, then only the ★ unit rows of the criteria `ac-ledger.sh plan
  --touched` names) → `fix-list.sh micro-close` → one reviewer on the micro delta; its blockers may go as the next micro
  fix (≤ 3). The workflow then returns `REVIEW-ROUND: MICRO`.
- **`REVIEW-ROUND: MICRO`** → no `review done` line and no gate: `state-log.sh <KEY> line "note: review micro <n…>: <one
  line>"`, then step 1 again (re-bundle, `ac-ledger.sh plan` + `open`) and ONE full round — panel or reviewer by size,
  verify, e2e — on the tree after the last micro fix; its verdict goes to the gate as always. A micro fix that FAILs or
  cannot start → the normal FAIL path (the fix-list round from the same review). The 4th small FAIL is a normal round.
