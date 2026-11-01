---
name: dev-plan
description: Step 2 of 6 — the understanding check. Runs workflows/plan-panel.js (the planner writes the plan with the FE↔BE contract table ∥ qa-cases writes the QA test cases blind to the plan; an L ticket adds one premise check), writes plan.md and holds the plan gate — ALWAYS shown, because a wrong understanding is the costliest bug. Read-only for code. Invoke explicitly as /dev-plan <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-plan — step 2 of 6  🔒 GATE (always)

`rules/flow-phase-report.md` binds. WHY the gate is always shown (2026-11-01, ISTL-7895): the agent «settled» a
contradiction between two people itself and two days went to the wrong feature. The person reads two things here —
the plan's `## Розуміння` and the QA cases — and approves the understanding before any code.

**Gate re-entry** (first): the last phase line of `state.md` is `plan done: …` and `state-log.sh <KEY> status plan`
is `pending` → re-run nothing; present the gate again from `plan.md` / `qa-cases.md`.
**First action:** `state-log.sh <KEY> start` (first phase command of the session) · `state-log.sh <KEY> approve
research --if-pending` · `state-log.sh <KEY> begin plan`.
Needs `work/<KEY>/research.md` and the worktree (`.worktrees/<KEY>`; missing → `worktree-setup.sh <KEY>` first,
`skills/dev-research/worktree.md`).

## 1 — The panel
`bash .claude/scripts/index/claude-reseed.sh` (a no-op when current), then
```
Workflow({ scriptPath: '<ws>/.claude/workflows/plan-panel.js', args: {
  key, ws: <abs workspace>, work: <abs .claude/work/<KEY>>, worktree: <abs .worktrees/<KEY>>,
  lane: <a guess: S for a QA return / a fix ≤ 5 files, L for a new screen or > 15 files, else M>,
  note: <a re-plan: the person's answer verbatim> } })
```
It runs in the background; wait for its notification. It returns `markdown` (the plan), `lane`, `openQuestions`,
`contradictions`, `cases` (one line per QA case; the file `work/<KEY>/qa-cases.md` is written by the agent) and
`refuted` (L only). The planner returned nothing → the workflow throws: say so, offer `Повторити`.

## 2 — Write
- `work/<KEY>/plan.md` = `markdown` verbatim (Write). A re-plan overwrites it.
- `bash .claude/scripts/check/fix-list.sh <KEY> plan` — a new plan closes an open fix round and restarts the
  2-round cap.
- `state-log.sh <KEY> line "plan done: <ISO> · agents:<n> · lane <S|M|L>"`.

## 3 — 🔒 GATE (always — one AskUserQuestion call, `rules/flow-phase-report.md` § 1)
Look up every open question and contradiction first (`ticket.md`, `research.md` `slack-sweep` / `user-context`,
earlier gate notes in `state.md`). A source settles it ONLY when nobody later contradicts it — a newer
statement of another person is a contradiction, not a settlement. Settled → edit `plan.md`, `note: plan settled —
<source>`.
- **Disputes** (≤ 3, first): each contradiction and open question left, in the person's words — who says what,
  what changes for the user under each option, one example. `preview` = the two statements side by side.
- **Launch question** (`header: "План"`): `<KEY> · План готовий` · Готово: `🟢 план — <n> кроків у <m> файлах, смуга
  <lane>` · `🟢 QA-кейси — <n> (P1 <k>), work/<KEY>/qa-cases.md` · Розуміння: the plan's «Що змінюється для
  користувача» in ≤ 3 lines · Зверни увагу: a contract row the BE does not support, `measure: needed`, `🟠 QA-кейсів
  нема` · `Затверджуємо розуміння і план?`
- **Options:** `Затвердити → /dev-implement` (Рекомендую …) · `Змінити план` · `Поки що зупинитися`.
Answers (`rules/flow-phase-report.md` § 2): `Затвердити` → `state-log.sh <KEY> approve plan`, then
`Skill(dev-implement, <KEY>)`. `Змінити план` / free text → a point edit of `plan.md` / `qa-cases.md`, or a re-run
of § 1 with `note` = the answer (a change of what the user gets), then this gate again. A dispute answered, or a
`Змінити план` / free-text answer that changes what the user gets →
append it to `research.md` `user-context` (`research-write.sh <KEY> user-context --append`) so every later agent
reads it.
`measure: needed` → on approval write `work/<KEY>/perf/routes.json` before launching (`rules/flow-measurement.md`).
