---
name: dev-implement
description: Step 5 of 11 (Implement) — turn the red specs green, then hold the scope gate. Pulls the branch, warms the serve + local backend for step 6 in the background, then spawns the implementer to write the minimum code following the approved plan. The implementer may never weaken a spec to pass. Invoke explicitly as /dev-implement <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-implement — step 5 of 11  🔒 GATE

Follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.

**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve certify --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise);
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

## 0.5 — Warm the verify path NOW (background, ∥ the implementer)

Step 6 needs a hot serve and usually the local BE; both take minutes cold, so start them here rather
than when verify hits them.
- **Serve:** if the ticket's port (`.worktrees/.ports`) isn't listening,
  `bash .claude/scripts/worktree-serve.sh <KEY>` (idempotent; detaches `ng serve` itself and returns —
  plain call, never `run_in_background`). Matters most when this
  command is the session's entry point and step 2's serve never ran.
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

**Fix round** — the same inputs plus the open `fix-list.md` round, pasted verbatim into the prompt
(each item: severity, `file:line`, what is wrong, the fix the finding proposes; a FAILED verify row
with its observed vs expected). Tell it: this round's scope is THESE items — fix each one, change
nothing the list does not name, and say per item fixed / not fixed + why. The plan and every rule
still bind; a fix that needs a change the plan never named is drift and is reported, not done.
The finding's proposed fix is a suggestion, not a design: for every item that adds STATE (a flag,
listener, observer, effect, retry, cache), the implementer lists where it is set and cleared on
success, error, a superseded/cancelled request, destroy and re-entry (and, for DOM work, inside vs
outside the zone), handles each, and reports the list — fix-on-fix rounds (a fix that leaks on its
own error path) were the second-largest loop cost. Before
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
implementer. Adding *new* specs is fine; gutting existing ones is a BLOCKING finding at step 7.

It runs tsc + lint + the affected specs until green, each time as ONE bounded call to
`scripts/fe-check.sh <KEY> …` (540 s deadline, ends in `RESULT:`; never a background run or a
`pgrep` wait loop — that is what hung implement rounds). Its prompt repeats that rule, because agent
definitions are snapshotted per session: "Run every tsc / lint / spec check as ONE plain Bash call
`bash /home/ilya/WebstormProjects/ispeedtolead/.claude/scripts/fe-check.sh <KEY> …` with `timeout: 600000` — never `run_in_background`, never
a wait loop; `RESULT: TIMEOUT` twice → STOP and report." No per-edit lint hook: the self-check below, `/dev-push` lint-parity, husky
lint-staged and CI cover it. Before returning it runs its pre-handoff self-check (spec-integrity diff vs
`specs.red.md` + eslint/prettier auto-fix on its own changed files) so review round 1 doesn't burn on
mechanical findings — the reviewer still re-checks everything independently.

## 2 — 🔒 GATE: scope, not quality

"Specs are green" is mechanical and needs no approval. **Scope does.** Present the diff against the
approved `plan.md` and ask exactly one question: **did the implementer build what the plan said, or
did it drift?** Show it so that can be answered in seconds — the changed-file list with one line each,
the diffstat, and explicitly call out anything **not** in `plan.md` (a new file, a touched module the
plan never named, a dependency added, a refactor that rode along). A change that hits the plan's
`Out of scope` line is drift by definition — name it first.

⛔ This is NOT a code-quality gate. Do not ask the user to review correctness, RxJS/signal usage,
a11y or rule conformance — step 6 judges behavior at runtime and step 7 judges the code adversarially,
and duplicating them here just spends the user's attention twice. Scope is the one thing **neither**
of those checks, and the one thing only the user owns.

**Static + full suite — once per round, before the selector.** After the implementer returns, ONE plain
call `bash .claude/scripts/fe-check.sh <KEY> fix tsc suite` (`timeout: 600000`): lint on the files CI
lints (vs `origin/dev` too), tsc, and the FULL unit suite (~1–2 min) — a spec far from the diff goes red
here, not at `/dev-push` (ISTL-7787 found it there and paid a whole fix round). Every step is cached
by tree id, so `/dev-push` reads the result instead of running it again, and an unchanged tree costs
seconds. `RESULT: FAIL` → `SendMessage` the implementer once with the failing specs / residue (its
round, its scope); still red → `🔴` in **Зверни увагу** with the failing specs, and the first option is
`Повернути → /dev-implement`. `TIMEOUT` → `🟠`, and `/dev-push` runs it.
Then `bash .claude/scripts/ac-ledger.sh <KEY> unmapped`: a changed file in no spec-map row's `Files`
would make every later verify round a full one. `NEEDS-DECISION` → add the globs to the matching rows'
`Files` cells yourself (metadata, not the contract — no scenario text changes) and record
`state-log.sh <KEY> line "note: Files: <file> → <row>"`; a file no scenario depends on (a merge from
another ticket) needs no row.

**Spec integrity — deterministic, before the selector.** `bash .claude/scripts/spec-tamper.sh <KEY> check`
compares every changed spec with its reference: the frozen RED copy, or origin/main for a spec that was
already there — so a skipped Specs step still guards the existing specs. `check` runs every round.
When it lists a `NEW` or a `CHANGED` file, also run `… prove-new` (one batch, 1–2 min, on a detached
`origin/main` tree beside a control spec that must pass; a candidate that does not compile there is
reported as such, not as proof). Fix round whose spec fingerprint (§ 1) did not move → skip
`prove-new`: no spec changed since the round that proved them, so its verdict stands — say
`prove-new: specs unchanged this round` in **Готово**.
- `TAMPERED?` (🔴) and `CHANGED` (🟠: setup or data moved, no assertion line touched — it can still weaken
  a spec) are § 4 disputes with the hunk from `work/<KEY>/spec-tamper.md` in the preview:
  `Повернути спек` · `Зміна правильна — прийняти` · `Обговорити`. More than 3 → the 🔴 first, the rest named.
- `PROVES-NOTHING` — a spec green without the feature: `Переписати спек` · `Лишити — фіксує стару поведінку`.
- `Зміна правильна — прийняти` / `Лишити…` → `spec-tamper.sh <KEY> accept <path>` right after recording the
  answer, so later checks compare against the accepted text instead of asking again.
- benign rows and `CLEAN:` / `PROVED:` → one line in **Готово**. `ERROR:` from `prove-new` (a run that
  matched no spec) → 🟠 in **Зверни увагу**, never read as proved.

Drift found → back to the implementer with the specific out-of-plan change (a `fix-list.md` round
`from implement`, one item per change to undo), or amend the plan deliberately (`plan.md` + a note in
`state.md`), never silently. On a fix round the gate also lists each fix-list item with the
implementer's fixed / not fixed — an item left unfixed is a § 4 dispute.

**The implementer STOPPED on a red spec it could not turn green, cause unknown** (not a wrong spec —
that goes to the human): the gate leads with a `Варіанти` question owned by
`skills/dev-best-of-n/SKILL.md` § `fix` — what failed, the spec that reproduces it, the cost line —
with its option set and order: `Порівняти 3 варіанти` (`/dev-best-of-n <KEY> fix`) · `Звичайний фікс`
(one fresh `implementer` spawned with `model: "fable"`, given the failing spec(s) and a one-paragraph
account of the failed attempt) · `Обговорити`. When that skill's § `fix` conditions do not hold (no
reproducing spec), the `Порівняти` option is left out and the question keeps the other two. Then this
gate again on the resulting diff.

`state.md` ← `bash .claude/scripts/state-log.sh <KEY> line "implement done: <ISO> · agents:1"` BEFORE the selector, then present the `implement` selector (`AskUserQuestion`,
`rules/phase-report.md § The selector`; the changed-file list, diffstat and every out-of-plan item go IN the question),
each out-of-plan item is its own § 4 dispute question (`Лишити` · `Прибрати` · `Обговорити`), record the answers; `implement gate: approved` lands on
`Усе за планом → /dev-e2e` (approve + launch in one pick) or `Прийняти й оновити план` (update `plan.md`, approve, then a closing
`Далі` question) via `bash .claude/scripts/state-log.sh <KEY> approve implement`, or via `/dev-e2e`'s first action (`--if-pending`);
`Повернути → /dev-implement` is the loop-back (`rules/phase-report.md § After the answer` «Loop-back options»):
`… line "note: implement gate: Повернути — <notes>"` + launch, the gate stays 🔒, the implementer round re-runs. Put the honest diffstat and test result in **Зроблено**
(`7 файлів · +276/−8 · 6/6 зелені`), and anything the implementer flagged — plus the BE/serve warmup
state from step 0.5 — in **Лишилось**. `▸ Next: /dev-e2e <KEY>`
