---
name: dev-implement
description: Step 5 of 11 (Implement) — turn the red specs green, then hold the scope gate. Pulls the branch, warms the serve + local backend for step 7 (Verify) in the background, then spawns the implementer to write the minimum code following the approved plan. The implementer may never weaken a spec to pass. Invoke explicitly as /dev-implement <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-implement — step 5 of 11  🔒 GATE

Follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.

**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve certify --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise); when the previous phase CHAINED into this one (it reported clean and launched this command itself, no pick), `--clean-chain` instead of `--if-pending` (`rules/phase-report.md § Clean chain`);
3. `bash .claude/scripts/state-log.sh <KEY> begin implement`.

The previous gate is `certify` — or `plan` when certify was skipped: the 0-unit route comes here straight
from Plan, so BEFORE step 2 run `bash .claude/scripts/state-log.sh <KEY> approve plan --if-pending`
(`SKIP: plan approved` on the normal route), and when the spec map has ZERO `unit` scenarios and
`state-log.sh <KEY> status certify` is `none` or `closed`, write
`bash .claude/scripts/state-log.sh <KEY> line "certify skipped (0 unit scenarios): <ISO>"` (step 2 then
answers `SKIP: certify skipped`). Step 3 runs only after the precondition below holds.

**Precondition** (after the first action): `state-log.sh <KEY> status` shows `plan approved` and
`certify approved` or `certify skipped`. Anything else (`plan pending` after a rejected plan,
`certify closed`) → re-present that gate instead of implementing.

**Round type.** `work/<KEY>/fix-list.md` (written by the loop-back pick at the scope, verify or review
gate — `## round N — from <phase> · <ISO>` + one `- ` item per finding) whose LAST round has no
`closed:` line → this is a **fix round**: the open items are its scope. No file, or every round closed →
a **first round** (the plan is the scope). A loop-back that arrives without a fix-list round (typed
`/dev-implement`, an older run) → write one now from the latest `review.md` blocking findings / the
latest `verify.md` round's FAILED rows before going on — a new session must not lose them.

## 0 — Freshness (user rule: always pull)

First round → re-run `bash .claude/scripts/worktree-setup.sh <KEY>` — idempotent; it fast-forwards the
branch from the base when SAFE (no local commits). Gate on its FINAL line: `READY:` → proceed ·
`NEEDS-DECISION (...)` → STOP and ask. On divergence the ONLY option is rebase — merging the base branch
INTO a feature branch is FORBIDDEN by project git flow. Never resolve divergence silently.
Fix round → skip it when `.worktrees/<KEY>` exists and `git -C .worktrees/<KEY> rev-parse --abbrev-ref HEAD`
is still the ticket's branch: nothing is committed before step 8, so the earlier round's pull still
stands, and `/dev-push` re-runs the script before anything is committed. Any other branch → run it.

Then, every round: `bash .claude/scripts/freshness.sh <KEY>` (add `--fetch` when the setup run above was
skipped) — the ticket branch vs origin/main (a branch already in dev is never stale by being behind), the
conflict forecast vs origin/dev, and the reference trees the agents read (main checkout, BE, e2e-tests,
project.db). `READY:` → proceed (its 🟠 rows go in the gate's «Зверни увагу») · `NEEDS-DECISION
(stale-branch|dev-conflicts)` → STOP and ask in the selector before the implementer writes a line: a stale
branch is fast-forwarded or rebased with the user; dev conflicts are named so the plan can avoid them or
the user accepts resolving them at `/dev-merge`.

## 0.5 — Warm the verify path NOW (background, ∥ the implementer)

Step 7 (Verify) needs a hot serve and usually the local BE; both take minutes cold, so start them here —
they warm up while the implementer and then the review run — rather than when verify hits them.
- **Serve:** if the ticket's port (`.worktrees/.ports`) isn't listening,
  `bash .claude/scripts/worktree-serve.sh <KEY>` (idempotent; detaches `ng serve` itself and returns —
  plain call, never `run_in_background`). Matters most when this
  command is the session's entry point and step 2's serve never ran. `NEEDS-DECISION (res-cap)` (≥ 3
  serves alive or < 6 GB RAM — `lib/heavy.sh`) → nothing started; it goes verbatim into **Зверни увагу** as
  `🟠` with the idlest serve it names, and the person decides what to stop (never stop one yourself).
- **Warm test runner:** `bash .claude/scripts/fe-check.sh <KEY> warm` in the same parallel message
  (idempotent, returns at once; detaches one `ng test --watch` for the worktree and primes it — ~85 s of
  background work the implementer never waits for). From then on every `fe-check.sh <KEY> test` the
  implementer runs is answered in ~5 s instead of a ~55 s cold build; `suite` at the gate stays cold.
  Over res-guard's caps (≥ 2 runners or < 6 GB RAM) it prints `🟠 warm runner not started — …` and the
  round runs cold — say so in **Зверни увагу**; a runner nobody asked for 30 min stops itself.
- **BE:** `bash .claude/scripts/be-status.sh`. If the local BE is down AND `scenarios.md` has ≥1
  `verify`-routed scenario, start it now, exactly as `/dev-be-serve` does:
  `bash .claude/scripts/be-serve.sh` with `run_in_background: true` (unlike the serve, this script's
  own setsid detach makes a background task safe, and the monorepo's first build takes minutes — it
  must not hold up the implementer). Local only: ⛔ never `--remote-dev`, never `--swagger`. Read the
  task's output before the gate: a service that could not start (`🟤 …env missing`, `docker not
  reachable`, an AWS SSO / ECR login it needs) goes verbatim into **Зверни увагу** as `🟠` — that is the
  user's prerequisite, surfaced while they still have the implement round to fix it.

- **Measurement `before` — only when `plan.md` says `measure: needed`**, first round only — a fix
  round keeps round 1's baseline (`rules/measurement.md`).
  It must see the UNTOUCHED tree, so it runs here, before the implementer is spawned:
  `bash .claude/scripts/perf/perf.sh <KEY> status` → no `before`, or a `before` on another HEAD →
  `bash .claude/scripts/perf/perf.sh <KEY> before --only <the plan's modules>` (plain call, ~2–6 min;
  vitals/net need the serve above). `FAILED:` → surface it as `🟠` in **Лишилось** and ask whether to
  continue without a baseline — never measure `before` after code was written.

## 1 — Implementer

Spawn `implementer` (sonnet). Pass the approved `plan.md` (its `## Brief`: binding rules +
`### Index` file:line rows — it reads exactly the rule files the Brief names instead of re-matching globs),
`work/<KEY>/scenarios.md` (the approved contract + spec map), the RED `specs.red.md`, and the `user-context` section of
`work/<KEY>/research.md` if it has one (the user's standing decisions). It writes the MINIMUM code to turn the red specs green, then
refactors with them green — following the plan exactly, not redesigning it.

**One criterion at a time** (`rules/tdd-bdd.md` § The criterion is the unit of work): the plan's `### Steps`
are grouped `#### Foundation` / `#### AC<n>` in the ticket's order, and the implementer closes each
criterion with ONE green `fe-check.sh <KEY> ac <n>` (that criterion's unit specs on the warm runner, the
verdict recorded in `work/<KEY>/ac-runs.md` — fe-check is its only writer), then a refactor checkpoint on
the ticket's own code while it is green and one more `ac <n>` (`agents/implementer.md` step 2b). Say so in the prompt, and
that the whole suite is not run between criteria: the self-check's `test` and the gate's `gate` (§ 2) are the
round's two full passes. Lint and the build are not per-criterion work — they run once, in `gate`.

**No RED baseline → freeze one before spawning.** `certify skipped` (any reason) and no
`work/<KEY>/specs.red/.meta` → `bash .claude/scripts/spec-tamper.sh <KEY> snapshot` BEFORE the
implementer starts (`ERROR: no changed *.spec.ts` = nothing to freeze yet, go on). On a branch that
already shipped a round or merged main it freezes those specs as they stand, so `check` at the gate
shows THIS round's spec changes only — not every spec the branch ever changed vs origin/main
(ISTL-7691: 5 TAMPERED? + 1 PROVES-NOTHING from rounds already in dev, accepted blind).

**Fix round with new unit scenarios** (a gate answer or a FAILED row re-routed `unit`): their RED specs come
FIRST, by a `spec-author` with `run: yes` on just those scenarios, each block `describe('Scenario: <title>')`
(`agents/spec-author.md`) — `fe-check.sh ac <n>` holds the criterion red as «scenario without a test» until a
block names it. Append the author's output as `## round N` to `specs.red.md` and re-snapshot
(`spec-tamper.sh <KEY> snapshot`), then spawn the implementer.
**Fix round** — the same inputs plus the open `fix-list.md` round, pasted verbatim into the prompt
(each item: severity, `file:line`, what is wrong, the fix the finding proposes; a FAILED verify row
with its observed vs expected). Tell it: this round's scope is THESE items, in the order listed (each carries its criterion, `AC<n> ·`)
— fix each one, close a criterion's items with `fe-check.sh <KEY> ac <n>`, change nothing the list does
not name, and say per item fixed / not fixed + why. The plan and every rule
still bind; a fix that needs a change the plan never named is drift and is reported, not done.
The finding's proposed fix is a suggestion, not a design: for every item that adds STATE (a flag,
listener, observer, effect, retry, cache), the implementer lists where it is set and cleared on
success, error, a superseded/cancelled request, destroy and re-entry (and, for DOM work, inside vs
outside the zone), handles each, and reports the list — fix-on-fix rounds (a fix that leaks on its
own error path) were the second-largest loop cost.
**An item with a `repro:` line is a test, not a description.** The verify agent writes one for every
FAILED row it could reproduce deterministically (a console diagnostic on a route, a 4xx / missing request,
a DOM state — `agents/verify.md` § Output), and the close-out copies it verbatim. Pass the serve URL
(`http://localhost:<port>` from `.worktrees/.ports`) and tell the implementer: an item with `repro:` is
fixed only when its repro is clean on EVERY route or state it names — run it after each change, through
its own `playwright-cli -s=<KEY>-fix` session, and paste the final output under the item. ISTL-7707 paid
rounds 3–9 (each ~2.5 min implement + 5–13 min verify + 3 gates) for one diagnostic that moved to the
next page after every fix; a repro over the whole route list closes that cascade inside one round. Before
spawning, fingerprint the specs: `git -C .worktrees/<KEY> diff origin/main -- '*.spec.ts' | sha1sum`
plus `git -C .worktrees/<KEY> ls-files --others --exclude-standard -- '*.spec.ts'` — § 2 uses it. After
it returns, append `closed: implement done <ISO>` under that fix-list round.

**RED scaffolding goes in the first round.** Once green, the implementer replaces what the spec-author
had to write only because the API did not exist yet (`Reflect.get` call helpers, locally declared fake
interfaces, "does not exist yet" comments) with direct calls and `Mocked<Pick<…>>` — fakes and setup
only, every assertion untouched. `spec-tamper` shows it as `CHANGED`; the scope gate accepts it there,
so review never spends a round on it.

⛔ **It must NOT weaken, edit, delete or `.skip` a spec assertion to pass** (`rules/tdd-bdd.md`). If a red
spec is itself wrong it STOPS and reports — the contract is fixed with the human, never quietly by the
implementer. Adding *new* specs is fine; gutting existing ones is a BLOCKING finding at step 6 (Review).

It runs the specs until green — `fe-check.sh <KEY> test`, which with no file list judges the FULL suite
(on the warm runner started in § 0.5: ~5 s per call, the watcher reruns only the specs an edit reaches and
`test` reads the merged state; cold, a ~55 s build; either way the build type-checks what the specs import,
so an iteration carries no `tsc`) — each time as ONE bounded call to
`scripts/fe-check.sh <KEY> …` (540 s deadline, ends in `RESULT:`; never a background run or a
`pgrep` wait loop — that is what hung implement rounds). Its prompt repeats that rule, because agent
definitions are snapshotted per session: "Work the plan's `#### AC<n>` groups in order; iterate on a criterion with
`bash /home/ilya/WebstormProjects/ispeedtolead/.claude/scripts/fe-check.sh <KEY> ac <n>` until it is green, refactor the ticket's own code
while green (duplication, names, leftovers, the Brief's rules — no new behavior, no new files), `ac <n>` once more, then the next
(`test`, `tsc` and `fix` only once, in the self-check), every check as ONE plain Bash call with `timeout: 600000` — never `run_in_background`, never
a wait loop; `RESULT: TIMEOUT` twice → STOP and report." No per-edit lint hook: the self-check below, `/dev-push` lint-parity, husky
lint-staged and CI cover it. Before returning it runs its pre-handoff self-check (spec-integrity diff vs
`specs.red.md` + eslint/prettier auto-fix on its own changed files) so review round 1 doesn't burn on
mechanical findings — the reviewer still re-checks everything independently.

## 2 — 🔒 GATE: scope, not quality

"Specs are green" is mechanical and needs no approval. **Scope does.** Present the diff against the
approved `plan.md` and ask exactly one question: **did the implementer build what the plan said, or
did it drift?** Show it so that can be answered in seconds — the changed-file list with one line each,
the diffstat, and explicitly call out anything **not** in `plan.md` (a new file, a touched module the
plan never named, a dependency added, a refactor of code the ticket did not write — the step-2b checkpoint
tidies only the ticket's own code in the plan's files, which is not drift). A change that hits the plan's
`Out of scope` line is drift by definition — name it first.

⛔ This is NOT a code-quality gate. Do not ask the user to review correctness, RxJS/signal usage,
a11y or rule conformance — step 6 judges the code adversarially and step 7 judges behavior at runtime,
and duplicating them here just spends the user's attention twice. Scope is the one thing **neither**
of those checks, and the one thing only the user owns.

**Static checks — once per round, before the selector, as ONE message with TWO parallel Bash calls**
(they read different trees: (a) the ticket worktree, (b) a detached `origin/main` tree; together they
take the longer of the two, instead of their sum):
- (a) `bash .claude/scripts/fe-check.sh <KEY> fix gate && bash .claude/scripts/ac-ledger.sh <KEY> unmapped && bash .claude/scripts/ac-status.sh <KEY>`
  (`timeout: 600000`): `gate` = tsc → lint on the files CI lints (vs `origin/dev` too) → the FULL unit suite → `ng build` in the dev-CI
  configuration, the suite and the build under the machine-wide heavy lock (one at a time with other
  sessions' suites, builds and e2e runs — a `WAITING: heavy lock — <holder>` line is that queue, not a
  hang). A spec far from the diff goes red here, not at `/dev-push` (ISTL-7787 found it there and paid a
  whole fix round), and a template / AOT error the specs never import goes red in the build. Every step
  that passed on this tree is `cached` (the implementer's self-check already ran `fix tsc`), and `/dev-push`
  reads the same cache. The suite step is the exception while a warm runner is alive: a warm `test`
  caches only `test`, so `gate` runs the suite cold once (~60 s, the CI-equivalent proof); only a COLD
  `test` with no file list counts as the suite. Measured 2026-10-15 on a clean tree: suite 1 657 tests + dev build ≈ 115 s. `RESULT: FAIL` →
  `SendMessage` the implementer once with the failing specs / residue / build errors (its round, its
  scope); still red → `🔴` in **Зверни увагу** with them, and the first option is `Повернути →
  /dev-implement`. `TIMEOUT` → call `gate` once more (passed steps are cached, it resumes where it
  stopped); a second `TIMEOUT` → `🟠`, and `/dev-push` runs it.
  A green `suite` stamps every criterion in `ac-runs.md`; `ac-status.sh`'s `unit за AC` line (`AC1 ✓ · AC2 ✓ ·
  AC3 ✗`) goes into **Зроблено** instead of a bare green count — a criterion `✗` or `—` that has unit rows is a
  `🟠` in **Зверни увагу** (its specs never went green as a criterion), never folded into the total.
  `ac-ledger.sh … unmapped`: a changed file in no spec-map row's `Files` would make every later verify
  round a full one. `NEEDS-DECISION` → add the globs to the matching rows' `Files` cells yourself
  (metadata, not the contract — no scenario text changes) and record
  `state-log.sh <KEY> line "note: Files: <file> → <row>"`; a file no scenario depends on (a merge from
  another ticket) needs no row.
- (b) `bash .claude/scripts/spec-tamper.sh <KEY> check --prove` (`timeout: 600000`): `check` compares
  every changed spec with its reference — the frozen RED copy, or origin/main for a spec that was already
  there, so a skipped Specs step still guards the existing specs — and `--prove` then runs `prove-new`
  by itself when it listed a `NEW`, `CHANGED` or `TAMPERED?` file (one batch, ~1.5 min, on a detached
  `origin/main` tree beside a control spec that must pass). Fix round whose spec fingerprint (§ 1) did not move → plain `check`,
  no `--prove`: no spec changed since the round that proved them, so its verdict stands — say
  `prove-new: specs unchanged this round` in **Готово**.
  The implementer's `fix` already formatted the specs before (b) starts, so the two calls see the same text.

**Spec integrity — what (b) means at the gate.**
- `TAMPERED?` (🔴) and `CHANGED` (🟠: setup or data moved, no assertion line touched — it can still weaken
  a spec) are § 4 disputes with the hunk from `work/<KEY>/spec-tamper.md` in the preview:
  `Повернути спек` · `Зміна правильна — прийняти` · `Обговорити`. More than 3 → the 🔴 first, the rest named.
- `PROVES-NOTHING` — a spec green without the feature: `Переписати спек` · `Лишити — фіксує стару поведінку`.
  A PROVES-NOTHING line that names a lint reason (skip/only, typing as one event) has the same options.
- `PROVES-DEPENDENCY` — red only because the spec does not compile without the ticket's files (expected for
  a spec of a new component / method). A § 4 dispute, recommended first: `Лишити — компіляції достатньо`
  (then `spec-tamper.sh <KEY> accept <path>`) · `Переписати спек` — when the spec's assertions could pass
  with an empty implementation.
- `Зміна правильна — прийняти` / `Лишити…` → `spec-tamper.sh <KEY> accept <path>` right after recording the
  answer, so later checks compare against the accepted text instead of asking again.
- benign rows and `CLEAN:` / `PROVED:` → one line in **Готово**. `ERROR:` from `prove-new` (a run that
  matched no spec) → 🟠 in **Зверни увагу**, never read as proved.

Drift found → back to the implementer with the specific out-of-plan change (a `fix-list.md` round
`from implement`, one item per change to undo), or amend the plan deliberately (`plan.md` + a note in
`state.md`), never silently. On a fix round the gate also lists each fix-list item with the
implementer's fixed / not fixed — an item left unfixed is a § 4 dispute.
**Fix round — the scope answer is mechanical.** `bash .claude/scripts/fix-scope.sh <KEY>` (0 tokens,
in the same parallel message as the static checks) compares the files that moved since the tree the
round's source judged (`from review` → the last review.md round, `from verify` → the last verify.md
round) with the paths and file names the open fix-list round cites. `READY:` → there
is no scope dispute: the selector is the launch question alone, carrying the per-item fixed / not fixed
list, the file count and `spec-tamper` / suite lines (ISTL-7707 paid 10 scope gates for 10 one-file
fixes, each a rubber stamp). `NEEDS-DECISION` → every DRIFT file is its own § 4 dispute (`Лишити` ·
`Прибрати` · `Обговорити`). `SKIP:` (no tree id in the source's
round header) → judge by hand as on a first round. On a round `from review` it also lists `FAILING INPUTS`: a
confirmed 🔴 finding missing from the round, a `failing-input` line not carried verbatim, a `still failing`
re-check with no Blocking twin, an anchorless Blocking bullet (`UNPARSED`), or a `departs` line without
`(user:` turns any verdict into `NEEDS-DECISION` — each such line is its own § 4 dispute
(`Додати й виправити` · `Прийняти без нього` · `Обговорити`; the label names no command), because a dropped failing input is how ISTL-7787's «type 1920»
bug shipped after review round 1 had named it. `Додати й виправити` → append the missing item / the line
from `fix-scope.sh <KEY> --emit-repros` to the OPEN round (never a new round — the check runs only on a
round `from review`), then re-run the implementer on it. `Прийняти без нього` → append
`  - failing-input-waived \`<file:line>\` (user: Прийняти без нього)` (a dropped 🔴: `  - resolved at gate
(user: …) \`<file:line>\``) to the open round, so the next `fix-scope.sh` does not ask again.

**The implementer STOPPED on a red spec it could not turn green, cause unknown** (not a wrong spec —
that goes to the human): the gate leads with a `Варіанти` question — what failed and the spec that
reproduces it — offering `Звичайний фікс` (one fresh `implementer` spawned with `model: "fable"`, given the
failing spec(s) and a one-paragraph account of the failed attempt) · `Обговорити`. Then this gate again on
the resulting diff.

**Clean → no gate** (2026-10-16, user — `rules/phase-report.md § Clean chain`). Nothing to judge when the
implementer finished every criterion (no STOP), `fe-check.sh gate` is green, and there is zero § 4 dispute:
no out-of-plan item on a first round, `fix-scope.sh` `READY:` with every fix-list item fixed on a fix round.
Then write `implement done (clean): <ISO> · agents:<n>` and call `Skill(dev-review, <KEY>)` in the same
turn, no selector; the gate's facts (diffstat, tests, red/green, warmup) go into
`note: implement clean — <facts>`. Anything to judge → the selector below.

`state.md` ← `bash .claude/scripts/state-log.sh <KEY> line "implement done: <ISO> · agents:1"` BEFORE the selector, then present the `implement` selector (`AskUserQuestion`,
`rules/phase-report.md § The selector`; the changed-file list, diffstat and every out-of-plan item go IN the question),
each out-of-plan item (a file / behavior outside `plan.md`, a plan step done differently) is its own § 4 dispute question (`Лишити` · `Прибрати` · `Обговорити`), record the answers.
Launch options, in order: `Усе за планом → /dev-review` · `Повернути → /dev-implement` · `Прийняти й оновити план` · `Поки що зупинитися`; `implement gate: approved` lands on
`Усе за планом → /dev-review` (approve + launch in one pick) or `Прийняти й оновити план` (update `plan.md`, approve, then a closing
`Далі` question) via `bash .claude/scripts/state-log.sh <KEY> approve implement`, or via `/dev-review`'s first action (`--if-pending`);
`Повернути → /dev-implement` is the loop-back (`rules/phase-report.md § After the answer` «Loop-back options»):
`… line "note: implement gate: Повернути — <notes>"` + launch, the gate stays 🔒, the implementer round re-runs. Put the honest diffstat and test result in **Зроблено**
(`7 файлів · +276/−8 · 6/6 зелені`), and anything the implementer flagged — plus the BE/serve warmup
state from step 0.5 — in **Лишилось**.
