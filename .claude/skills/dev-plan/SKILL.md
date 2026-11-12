---
name: dev-plan
description: Step 2 of 6 — the understanding check. Runs workflows/plan-panel.js (the planner writes the plan with the FE↔BE contract table ∥ qa-cases writes the QA test cases blind to the plan and tries them on the serve; M and L add two premise readers and Codex as a second reader of the plan, one point revise by each author and one recheck), writes plan.md and holds the plan gate — ALWAYS shown, because a wrong understanding is the costliest bug. Read-only for code. Invoke explicitly as /dev-plan <jira-link|KEY> [note]; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<посилання | ISTL-XXXX | istl-xxxx> [що врахувати — додатковий контекст]"
---

# /dev-plan — step 2 of 6  🔒 GATE (always)

`rules/flow-phase-report.md` binds. WHY the gate is always shown (2026-11-01, ISTL-7895): the agent «settled» a
contradiction between two people itself and two days went to the wrong feature. The person reads two things here —
the plan's `## Розуміння` and the QA cases — and approves the understanding before any code.

**Input** (before anything): `rules/flow-phase-report.md` § 6; the context is the panel's `note` (§ 1). No
`work/<KEY>/research.md` → nothing recorded, a `Далі` selector `Спершу дослідження → /dev-research <KEY>`.
**Gate re-entry** (first): the last phase line of `state.md` is `plan done: …` and `state-log.sh <KEY> status plan`
is `pending` → re-run nothing; present the gate again from `plan.md` / `qa-cases.md`. With a context it is a
`Змінити план` answer instead (§ 3): a point edit or a re-run of § 1, then the gate.
**First action:** `state-log.sh <KEY> approve research --if-pending` · `state-log.sh <KEY> begin plan`.
Needs `work/<KEY>/research.md` and the worktree (`.worktrees/<KEY>`; missing → `worktree-setup.sh <KEY>` first,
`timeout: 600000`, `skills/dev-research/worktree.md`; its last line not `READY:` → STOP and ask).

## 1 — The panel
**Dev access first** (alone, before anything is spawned): `bash .claude/scripts/env/dev-access.sh`. `READY:` → go on.
`NEEDS-DECISION (…)` → ONE `AskUserQuestion` (`header: "Доступ"`) with the line in plain
  words — what is closed and the one command that opens it — `Увімкнув — перевір ще раз` · `Продовжити без браузера` ·
  `Поки що зупинитися`. «Увімкнув» → the script again: still `NEEDS-DECISION` → the same question with the new line
  (it may now name the expired login instead of WARP), and NO agent that needs the browser starts meanwhile.
`Продовжити без браузера` → the panel runs without `serve` (the cases' header says `Репетиція: не було` and no case
gets a `База:` line) and the gate carries `🟠 кейси не репетирувались — dev закритий`; record `note: plan gate: Доступ
— без браузера`. (Codex over its limit is NOT asked here or anywhere: the Plan goes on without it, one `🔵` line.)
One parallel Bash message then (all read-only or ff-only, ~10–20 s):
- `bash .claude/scripts/index/claude-reseed.sh` (a no-op when current);
- `bash .claude/scripts/ticket/freshness.sh <KEY> --fetch` — FE main/dev and BOTH BE repos' `dev` fetched, so the
  critic's `origin/dev` is today's; then `bash .claude/scripts/env/be-sync.sh` — the BE checkouts fast-forwarded to
  `dev` when clean (the planner has no git: it greps the checkouts, and a checkout behind `origin/dev` made the
  contract table wrong on ISTL-7796). Its `NEEDS-DECISION` (a diverged checkout) → a `Зверни увагу` line, not a stop;
- `git -C <abs .worktrees/<KEY>> log --oneline origin/main..HEAD` + `git -C … diff --stat origin/main...HEAD` — a
  continued branch (`git.md` `decision: CONTINUE` / `RESURRECT`, `commits:` > 0) already carries work: those lines are
  the panel's `existing` arg, so the planner plans the delta instead of re-planning what is done. Empty → `null`;
- `bash .claude/scripts/ticket/worktree-serve.sh <KEY>` (plain; a no-op when it is up) and the logins per role, as
  `/dev-review` § 1 gathers them — `qa-cases` walks its P1 cases up to the action on the OLD code and looks the
  accounts up on dev (`agents/qa-cases.md` § Try the cases). Not `READY:` → the panel runs without `serve` (no
  rehearsal — a `Зверни увагу` line), never a stop;
- `bash .claude/scripts/index/claude-db.sh precedent --zone <KEY>` and `… precedent --zone <KEY> --returns --k 3` —
  what already broke, and what QA already returned, in this ticket's zone (the nearest past tickets). The lines
  between the heading and `READY:` are the panel's `precedents` (the planner) and `returnCases` (the QA-case author:
  ≤ 3 regression P2 cases with `Джерело: повернення ISTL-xxxx R<n>`); `(0 збігів)` or an `ERROR:` → `null`.
```
Workflow({ scriptPath: '<ws>/.claude/workflows/plan-panel.js', args: {
  key, ws: <abs workspace>, work: <abs .claude/work/<KEY>>, worktree: <abs .worktrees/<KEY>>,
  lane: <a guess: S for a QA return / a fix ≤ 5 files, L for a new screen or > 15 files, else M>,
  existing: <the commit and diff-stat lines of a continued branch, or null>,
  note: <a re-plan: the person's answer verbatim>,
  serve: 'http://localhost:<port>' | null, session: '<KEY>-qa', logins: <per role>,
  precedents: <the --zone lines | null>, returnCases: <the --zone --returns lines | null> } })
```
It runs in the background; wait for its notification. It returns `markdown` (the plan), `lane`, `openQuestions`,
`contradictions`, `cases` (one line per QA case; the file `work/<KEY>/qa-cases.md` is written by the agent),
`refuted` (plan premises the plan reader refuted — M and L; the revised plan already answers them, the ones still
wrong after the recheck are in `openQuestions`), `refutedCases` (case expectations STILL refuted after the cases'
own revise and the recheck), `fixedCases` (how many the author fixed), `mismatches` (the plan and a case expect
different things and no source says which is right), `premortem` (one line per reader, or empty), `reviseNote` (a
revise rejected, a recheck that did not run), and `codex` / `codexItems` — the second reader of the plan on M / L
(Codex through `scripts/codex/codex-run.sh`, never called by hand): `<n> refuted · <m> missed` (its items are already in `refuted`,
marked `[codex]`; a `[codex] пропуск` is a ticket criterion or comment decision the plan left out; all went through the same revise and recheck), or why it gave nothing (`SKIP: off`, `NEEDS-DECISION
(limit: …)`, `ERROR: …`, `no answer`) — never a gap and never a question to the person: the Plan is whole without it. The planner returned nothing → the workflow throws:
say so, offer `Повторити`.

## 2 — Write
- `work/<KEY>/plan.md` = `markdown` verbatim (Write), then, when `refuted` or `premortem` is non-empty, a last section
  `## Критик` appended: one `- <where>: <claim> — <evidence>` per refuted premise (Codex's keep their `[codex]`
  mark — the pilot counts them), `- pre-mortem: <line>` per line. A re-plan overwrites it all.
- `codexItems` is a number → `bash .claude/scripts/codex/codex-run.sh <KEY> check critic-plan <codexItems>`:
  `MISMATCH: …` → a `🟠 відповідь другого читача (Codex) дійшла неповною` line at the gate; `OK` → nothing.
- `refutedCases` non-empty → append to `work/<KEY>/qa-cases.md` (Edit; under its `## Питання`, created when absent)
  one line each: `- ❓ критик: <TC id> — <claim> спростовано — <evidence>` (the author already had its one revise —
  what is left the gate asks); `mismatches` → one line each under the plan's `## Open questions` AND the cases'
  `## Питання`: `- ❓ план vs кейс: <the line>`.
- `bash .claude/scripts/plan/plan-cases-diff.sh <KEY>` — form and coverage only (a section missing, a criterion
  without a step / a `★` / a P1 case, a case without its lines, a write with no cleanup; a criterion or a
  comment-requirement `C<n>` of the digest that no case names as its `Джерело` and nobody set aside; a criterion whose
  every P1 case already passes on the old code — `База: вже так` — with no `★ unit`). What two documents MEAN is
  the critic's (`mismatches`), never this script's. Its `▲ plan↔cases:` lines are FIXED here, not shown: a missing
  line or section whose content the sources give → a point `Edit` of `plan.md` / `qa-cases.md` by you (a case on a
  criterion the plan's «Чого не робимо» names → the case's header line `Поза скоупом FE:` and the case removed; a
  criterion with no case or no step → that IS a scope question for § 3), then the script again: `DIFF` strictly fewer
  and > 0 → another pass of edits (at most 3 passes); not fewer → stop (`rationale/os-2026-11.md` § 8, step 20). Its
  last line `DIFF: <n>` goes into the `plan done` line; what is left is a `Зверни увагу` line.
  `REFUSED: no … qa-cases.md` → the `🟠 QA-кейсів нема` line of the gate, `diff -`; any other `REFUSED` (a file not
  in its format) → say so, offer `Повторити`.
- `bash .claude/scripts/check/fix-list.sh <KEY> plan` — a new plan closes an open fix round and restarts the
  2-round cap.
- `work/<KEY>/design/shots.json` exists → the plan drawn on the «before» shots, one Bash call (serve down → start it
  first; ~5–10 s): `python3 -I .claude/scripts/design/design-img.py plan-marks <KEY> && bash
  .claude/scripts/design/design-shots.sh <KEY> marks && python3 -I .claude/scripts/design/design-img.py plan <KEY>`.
  Its `file://` lines go into the gate; `not found on the page: <sel>` → a `Зверни увагу` line (the plan names an
  element the screen does not have — a premise to check, not a fix).
- `state-log.sh <KEY> line "plan done: <ISO> · agents:<n> · lane <S|M|L> · diff <n>"`.

## 3 — 🔒 GATE (always — one AskUserQuestion call, `rules/flow-phase-report.md` § 1)
Look up every open question and contradiction first — the plan's, the cases' `❓` lines (`## Питання`, the `❓ критик:`
and `❓ план vs кейс:` lines included; a `❓ стан:` the plan's `Стани` answers from a source is settled; one the plan
answers from nothing is a dispute; a criterion left without a step or a case is a scope dispute) — in (`ticket.md`, `research.md` `slack-sweep` / `user-context`,
earlier gate notes in `state.md`). A source settles it ONLY when nobody later contradicts it — a newer
statement of another person is a contradiction, not a settlement. Settled → edit `plan.md`, `note: plan settled —
<source>`.
- **Disputes** (≤ 3, first): each contradiction and open question left, in the person's words — who says what,
  what changes for the user under each option, one example. `preview` = the two statements side by side.
- **Launch question** (`header: "План"`): `<KEY> · План готовий` · Готово: `🟢 план — <n> кроків у <m> файлах, смуга
  <lane>` · `🟢 QA-кейси — <n> (P1 <k>), work/<KEY>/qa-cases.md` · Розуміння: the plan's «Що змінюється для
  користувача» in ≤ 3 lines · Зверни увагу: `🔵 на dev буде записано: <what the cases' `Запис:` lines create or
  change, in the person's words — «збережений фільтр qa-…, видаляється після перевірки»; none → the line is left
  out>` — approving the plan allows exactly these writes through the app (`rules/flow-dev-db.md` § Writes); a form
  line the edits could not close, `🟠 pre-mortem — <line>` when a reader wrote one, `reviseNote`
  when it is set, `🔵 другий читач плану (Codex) цього разу не читав — <ліміт до <час> | вимкнений | помилка>` when
  `codex` is not `<n> refuted` on M / L (one line, no question), `🔵 репетиція кейсів: <the cases' header line>` when a step was rewritten or dev lacks data, a contract row the BE does not support, `measure: needed`, `🟠 QA-кейсів нема` · the
  plan-on-screen images as bare `file://` URLs (one line each, «де зміниться екран») · `Затверджуємо розуміння і план?`
- **Options:** `Затвердити → /dev-implement` (Рекомендую …) · `Змінити план` · `Поки що зупинитися`.
Answers (`rules/flow-phase-report.md` § 2): `Затвердити` → FIRST apply what the answers settled to the files (a
criterion out of scope → the plan's «Чого не робимо» + the cases' `Поза скоупом FE:` line and its cases removed; a
criterion in scope → its step or its P1 case added — a re-run of § 1 when that is more than a line) and run
`plan-cases-diff.sh <KEY>` once more: it must end `DIFF: 0`, because `/dev-implement` § 1 refuses to write code on
anything else; not 0 → this gate again with the lines. Then `state-log.sh <KEY> approve plan`, then
`Skill(dev-implement, <KEY>)`. `Змінити план` / free text → a point edit of `plan.md` / `qa-cases.md`, or a re-run
of § 1 with `note` = the answer (a change of what the user gets), then this gate again. A dispute answered, or a
`Змінити план` / free-text answer that changes what the user gets →
append it to `research.md` `user-context` (`research-write.sh <KEY> user-context --append`) so every later agent
reads it.
`measure: needed` → on approval write `work/<KEY>/perf/routes.json` before launching (`rules/flow-measurement.md`).
