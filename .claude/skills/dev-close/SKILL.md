---
name: dev-close
description: After the merge (Close, the one step after the six) — the session retro, the delta folded into the living capability spec, and the ticket's caches torn down, in ONE run with ONE gate. The `retro` agent and `spec-sync.sh plan` run in parallel; the gate holds the lessons, the spec diff and keep-or-clean; then the round is archived into history and the worktree, the e2e worktree and the port are freed. Idempotent: a retro already done, a delta already synced or no delta at all is skipped, so a re-run only finishes what is left. Invoke explicitly as /dev-close <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY> [--force] [--no-retro]"
---

# /dev-close — after the merge: retro · living spec · teardown  🔒 GATE

`/dev-merge` landed the ticket in `dev`. This step closes it in one run: how the run went and what the
Agentic OS learns (the session retro), what the FE now does (the delta → `.claude/specs/<capability>/spec.md`,
the OpenSpec "archive" step), and the caches it no longer needs. One gate, because all three are judged at the
same moment by the same person. Runs in MAIN context: it spawns `retro`, reads Slack and holds the gate.
Follow `.claude/rules/flow-phase-report.md` (resident): one selector, no report text outside it.

What stays separate: `/dev-retro` — a RETURN (QA or a teammate reported a bug after we shipped), `--scan`,
`--stats`, and an ad-hoc session retro mid-flow · `/dev-sweep` — the periodic sweep of every ticket's cache.

**Order inside the run is load-bearing:** the retro reads `work/<KEY>/` and the transcripts, the teardown
deletes `work/<KEY>/` — so the retro and the spec plan finish before anything is removed, and the round is
archived into `.claude/history/<KEY>/r<N>/` before `rm -rf`.

## 0 — First action and what is left

`bash .claude/scripts/ticket/state-log.sh <KEY> start` (first phase command for this KEY in the session) ·
`state-log.sh <KEY> approve merge --if-pending`. Then read `work/<KEY>/state.md` and decide the three parts:

- **retro** — three states, read after the last `merge done:` (a PR merged outside `/dev-merge` has none:
  after the last `ship done:`):
  - no `retro done` / `retro skipped` → it RUNS: `state-log.sh <KEY> begin retro` once § 1 passed — a STOP there
    leaves no started line behind (`--no-retro` instead → `… line "retro skipped (declined): <ISO>"`, the part
    is off);
  - `retro done` whose gate is still pending (`state-log.sh <KEY> status` → `retro pending` — the person stopped
    at the gate) → no agent: the lessons are re-read from the KEY's last `history/<KEY>/retro-<n>.md` and the
    gate shows them again; a lesson already in `history.sh lessons list` with that `--from` is not asked twice;
  - approved or skipped → the part is off.
- **spec** — runs when `scenarios.md` exists and `state.md` has no `spec-sync done:` after the last `plan done:`
  (a `plan done:` after the last `spec-sync done:` is a NEW round's delta — sync it). No `scenarios.md` →
  «контракту немає», the part is off.
- **teardown** — always, unless a `note: close: cache kept — ticket goes on` follows the last `merge done`
  (the older `note: spec-sync: cache kept — ticket goes on` reads the same; `… cleanup kept by user` in either
  form means the teardown is all that is left).

No work dir → the round is already archived: a retro on `history/<KEY>/r<N>/` is `/dev-retro <KEY>`'s, not this
step's; with a worktree still present only the teardown runs (§ 1's PR check, then § 4.5 (b)–(c) — (a) has nothing
to archive). Nothing left at all → «тікет уже закрито», STOP.

**The route — does the ticket go on?** Decided now, it orders the gate's options: it goes on when a return in
`history.sh show <KEY>` with status `open` or `retro-<n>` names THIS round (`names r<N>` — the round this work
dir shipped), or a `research` line follows this round's `merge done` (new scope researched on the old work dir).
A return naming an earlier round was that round's, already fixed by this one.

## 1 — Safety gate: the delta must be DEPLOYED truth

Unless `--force`, with § Shell setup of `skills/dev-sweep/SKILL.md` (`FE` / `GHR` / `BRS` — the KEY's branches
under any prefix via `key_branch_re`):
- PR merged, matched by HEAD BRANCH: per branch `gh pr list -R "$GHR" --head "$BR" --state merged --json
  number,title,headRefName,mergedAt,headRefOid`. Never a bare `--search "<KEY>"` (it false-matches other tickets
  that mention the KEY, and this gate licenses the teardown + `branch -D`). None → **STOP**, report the PR state.
- The merged PR is THIS round's: its `mergedAt` is later than the last `plan done:` (one branch per ticket — an
  earlier round's merged PR still matches by head). Older → **STOP**: «змержений PR — з попереднього раунду;
  ця дельта ще не в dev».
- The round's checks hold only for the **spec** part (nothing else writes deployed truth): with no
  `state.md` the this-round check is skipped; `review.md` has no open blocking finding and, with ≥1
  `verify`-routed scenario, `verify.md` shows a PASS — missing or failing → the spec part waits for `--force`,
  the retro and the teardown go on.
- `gh` unavailable → say so, require `--force`.

## 2 — The work, in two messages

The first message runs every read in parallel — § 1's `gh` check, the trace, the spec plan, the e2e status, the
worktree precondition; the second spawns the `retro` agent (it reads the trace the first one wrote).

- **retro:** `session-trace.sh <KEY> --out work/<KEY>/session-trace.md`, then `history.sh stats --key <KEY> --work`
  (the loop-metrics table — it reads the trace's context line) + `history.sh next-retro <KEY>` +
  `history.sh show <KEY> --brief` (one Bash call), then the `retro` agent exactly as `/dev-retro` § Session S2
  prompts it (`mode: session`, round `live`), the metrics table in its prompt. `сесій 0` → no agent: the gate says so and the retro part is
  recorded `retro skipped (no transcripts): <ISO>` — a retro from `state.md` alone guesses.
- **spec:** `bash .claude/scripts/close/spec-sync.sh <KEY> plan` (`--resync` under `--force` on a re-opened ticket) —
  it reads every `**Capability:**` section of `scenarios.md` and its Spec map, folds ADDED / MODIFIED / REMOVED
  into COPIES under `work/<KEY>/spec-sync/`, stamps each touched requirement's `_Provenance:_` line, bumps the
  registry rows in a copy of `specs/README.md` and writes `diff.md`. Last line:
  `READY: <n> capabilities · +A ~M -R` · `NEEDS-DECISION (…)` (every 🟠 warning above it — a requirement with no
  Spec-map row, an id the e2e branch could not confirm, a capability created without `_new_` — is a dispute at
  the gate, never applied silently) · `REFUSED:` (a phantom MODIFIED / REMOVED, an ADDED already in the spec) →
  **STOP** the spec part and report — the delta is wrong, never guess · `SKIP:` → the part is off.
  A ref that reads wrong in the diff is fixed in `scenarios.md`'s Spec map and planned again — never hand-edited
  into `spec.md`.
- **e2e side** (writes nothing): `bash .claude/scripts/e2e/e2e.sh status <KEY>` — the e2e branch, uncommitted files,
  pushed or not, the open PR's url. Uncommitted or unpushed e2e work → the teardown cannot run (§ 4 refuses
  it): say so at the gate and recommend `/dev-push` first. Commits but no open PR (`/dev-merge` said `Поки що не
  відкривати`) → a `PR тестів` question at the gate (`Відкрити PR з тестами` · `Поки що не відкривати`), run as
  `/dev-merge` step 3b does.
- **worktree precondition:** `git -C <worktree> status --porcelain` empty AND `git -C <worktree> rev-list
  --count HEAD --not --remotes` = 0, or HEAD equals the merged PR's `headRefOid`. Dirty or unpushed → the gate
  offers only the cache-kept options and names what is unsynced.

Read back only the retro agent's summary — the retro file is the artifact. Then, BEFORE the selector:
`state-log.sh <KEY> line "retro done: <ISO> · agents:1"` (when the agent ran).

## 3 — 🔒 GATE (one `AskUserQuestion` call; `header: "Закриття"` on the launch question)

A call holds at most 4 questions, the launch question last. In priority order: the proposed lessons (one
question each, costliest first, exactly as `/dev-retro` § Session S3 builds them — `header: "Урок"`, the
`preview` diff, `Прийняти урок` · `Тільки в brief` · `Без уроку` · `Обговорити`, the no-net-growth rule;
until 2026-11-14 the `agents/retro.md` § Мораторій binds: a `script` / `hook` lesson without `- повтор:` naming two
tickets gets no `Прийняти урок` — only `Тільки в brief` · `Без уроку`),
the **spec** question, the `PR тестів` question. More than fit → the lessons that do not fit go in a
questions-only call first (never dropped silently; the launch question names how many went there).

**The spec question** (`header: "Спек"`, when the spec part runs): `<capability path> +A ~M -R` and the 🟠
warnings in the question, `work/<KEY>/spec-sync/diff.md` in `preview` when it fits (else its path) — the human
diff review is the correctness backstop for the text merge. Options (labels ≤ 20 characters, a `preview` is
on): `Застосувати` · `Не застосовувати` (the diff is wrong: nothing is written and the cache stays, whatever the
launch answer — the delta is fixed in `scenarios.md`'s Spec map and `/dev-close <KEY>` runs again; a torn-down
work dir would leave no delta to fix). A warning that needs its own answer is one more dispute question.

**The launch question**, ≤900 characters: `<KEY> · Закриття` · Готово (ретро: робота · чекання · втрачено ~n хв,
тертя за класом, the top OS file, «мораторій до 2026-11-14» while it holds · цикл: the retro's `metrics:` line · спек: `<capability path> +A ~M -R` · e2e: `3 тести, PR <url> чекає stage` /
`PR ще не відкрито` / `нічого`) · Зверни увагу (a recurring area; a `hook` lesson — the main loop edits it,
then hooks-contract-test; an open return; what blocks the teardown) · the question. No `preview` on it, so a
label may carry its command (the guard reads the launch from this, the last, question's label):
- the ticket does NOT go on → `Закрити` first (`Рекомендую: уроки записано, спек оновлено, round у history,
  worktree, e2e-worktree і порт звільнено`) · `Записати, лишити кеш` (§ 4.1–4.4, no teardown) · `Поки що
  зупинитися`;
- the ticket goes on → `Записати, лишити кеш → /dev-research <KEY>` first (`/dev-plan` when a `research done`
  already follows this round's `merge done`; `Рекомендую: тікет іде далі — кеш і worktree лишаються,
  повернення — це delta refetch на тому ж порту`) · `Закрити` (restart the ticket from zero) · `Поки що
  зупинитися`.
The teardown blocked (§ 2: dirty or unpushed FE / e2e work) → `Закрити` is not offered. A part that is off
leaves its words out of the options. Nothing to judge (no lessons, no spec, no `PR тестів`) still asks: the
teardown is destructive. `Поки що зупинитися` records nothing: a re-run presents this gate again (§ 0).

## 4 — After the answer, in the SAME turn

1. **Lessons** — exactly `/dev-retro` § 4.1 (`history.sh lessons add … --class <c>`, the edit as previewed, the
   story into `.claude/rationale/`, `lessons set <L-nnn> applied`; `Без уроку` → `--status rejected`), then
   § 4.4 (`system-doctor.sh` once after a system file edit). Then `state-log.sh <KEY> approve retro --if-pending`
   (a retro skipped or approved earlier answers `SKIP`).
2. **Spec** — `bash .claude/scripts/close/spec-sync.sh <KEY> apply`: writes exactly the planned specs + registry,
   refuses (`REFUSED: … changed since the plan`) when `scenarios.md`, a `spec.md` or `README.md` moved after the
   plan — plan again and re-ask; `hooks/path-guard.sh` refuses it outside this step. `APPLIED` writes the
   `spec-sync done:` line itself. `Не застосовувати` → nothing written, `… line "note: close: spec
   not applied — <why>"`, and step 5 is skipped (the cache stays for the fix).
3. **PR тестів** — `Відкрити PR з тестами` → as `/dev-merge` step 3b.
4. **Kept cache** — `Записати, лишити кеш` → going on: `history.sh archive <KEY> --rotate`, then `… line "note:
   close: cache kept — ticket goes on"`; else `"note: close: cache kept by user"` (next `/dev-close <KEY>` =
   teardown only); skip step 5, launch per the pick or STOP.
5. **Teardown** (`Закрити`) — the precondition first, then in this order:
   - **(a) work dir:** `bash .claude/scripts/close/history.sh archive <KEY>` — the round's plan, scenarios,
     verify/review evidence, the retro trace and every gate decision go to `.claude/history/<KEY>/r<N>/`, because
     QA tests `dev` AFTER this step and a return is analyzed from that snapshot. Its last line must be
     `ARCHIVED:`, `SKIP:` (a run that never shipped) or `SKIP: … frozen — a return names it`; anything else →
     STOP the teardown and report. Then `rm -rf .claude/work/<KEY>/`.
   - **(b) worktree:** `bash .claude/scripts/ticket/worktree-teardown.sh <KEY> --merged-head <headRefOid from § 1>` —
     re-checks the precondition itself (`REFUSED`, nothing touched), then serve + watcher · browser session ·
     `git worktree remove` · the `.ports` line · the `.idea/vcs.xml` mapping · the local branch. Last line:
     `READY:` · `NEEDS-DECISION (…)` (several branches of the KEY, or one not provably merged) → STOP, list, let
     the person pick — never blind-delete · `REFUSED:` / `ERROR:` → stop and report.
   - **(c) e2e worktree:** `bash .claude/scripts/e2e/e2e.sh teardown <KEY>` — removes `e2e-tests/.worktrees/<KEY>/`,
     keeps the pushed branch (its PR lives on). `REFUSED:` → report; never `--force` without the person. QA's
     later comments bring it back with `e2e.sh setup <KEY>`.
   **NEVER touch `.claude/specs/` or `.claude/history/` here.**
   - **(d) bundle baseline:** `bash .claude/scripts/perf/baseline.sh update` — `SKIP` while origin/main has not
     moved since the last one; else one build of origin/main (~1–3 min) that the next tickets' Review compares with.
6. **Report.** Not going on → a short report is the step's last text, no selector (nothing is left to launch,
   `rules/flow-phase-report.md` § 1): lessons applied, `<capability path> +A ~M -R`, what was removed and the space
   reclaimed. Going on → launch per the pick.

## Reliability rules
- Never write a `spec.md` without the diff confirmed at this gate; never hand-merge a delta or hand-edit
  `spec-sync.sh`'s output — a wrong line is fixed in `scenarios.md` and planned again.
- Never sync a delta that is not deployed truth unless `--force` (§ 1).
- ⛔ Never edit a rule / agent / skill / script for a lesson the person did not approve at THIS gate; never fix
  a bug here — a friction is fixed only through an approved lesson.
- Never `rm -rf work/<KEY>/` before `history.sh archive <KEY>` answered `ARCHIVED` / `SKIP`; never tear down
  uncommitted or unpushed FE or e2e work; several branches of the KEY → STOP, let the person pick.
- A re-run finishes only what is left (§ 0): after the teardown it finds no work dir and says so.
- If a step fails, STOP and report — do not retry destructively.
