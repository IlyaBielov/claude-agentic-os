# Phase report — how every `/dev-*` phase ends

Resident rule. The flow is six steps (`CLAUDE.md` § The ticket flow); this file is how each one ends
and how a 🔒 gate is held. Each phase's own options live in its `SKILL.md`.

## 1 — One selector, then STOP

A phase ends with ONE `AskUserQuestion` call made in the main loop, and nothing after it: no report
text in the chat (the status line is the board, the result goes into the selector). The turn then ends,
or the picked command starts. A question in prose, a chain of calls, or an agent holding the gate is
never a gate.

- **Questions:** 0–3 disputes first (§ 3), the LAUNCH question last. The guard reads only the last
  question's answer.
- **Launch question:** plain text, ≤ 900 characters, lines ≤ 90 (longer calls fail to parse):
  ```
  ISTL-7698 · План готовий                       ← KEY · what happened, in words

  Готово                                         ← 2–4 lines, concrete, with numbers
  🟢 план — 6 кроків у 6 файлах, plan.md
  🟢 сценарії — 7 unit-тестів і 2 перевірки в браузері

  Зверни увагу                                   ← 0–3 lines; none → left out
  🔵 dev-сервер :4202 ще збирається

  Затверджуємо план і 9 сценаріїв?               ← the one decision, one line
  ```
- **Options:** recommended first, ≤ 4, Ukrainian labels; every option that continues ends in
  `→ /dev-<skill>` (plus its flag, `→ /dev-push --push`); the last is always `Поки що зупинитися`.
- **A step with nothing left to launch** (`/dev-spec-sync` of a ticket that does not go on) ends with its report
  and no selector.
- **Exception — outward-facing gates** (push, the FE-Impact upload, merge) and Research's D7 questions are
  their own calls before the closing `Далі` call: their options name no command (the action follows the
  answer) and need no stop option.
  Approve + launch is one click. With a `preview`, labels ≤ 20 characters.
- **`header`** ≤ 12 chars: `Дослідження` `План` `Рев'ю` `Push і PR` `FE-Impact` `Мерж` `Ретро` `Спек`;
  `Далі` for a step with nothing to judge; a dispute → its subject in one word.
- **Style:** literate Ukrainian, a real question with «?», one thought per line, no markdown in the
  question text (only a bare URL is clickable), colors only from the leading dots
  🟢 🟠 🔴 🔵 🟤. `Рекомендую` starts the recommended option's description.

## 2 — Gates

| Step | Gate | What the person judges |
|---|---|---|
| 1 Research | 🔒 only on a 🔴 signal, open uncertainties, or a branch decision | the ticket is understood |
| 2 Plan | 🔒 | the plan and the scenarios — they become the contract |
| 3 Implement | — | nothing: done is a script verdict; it chains into Review by itself |
| 4 Review | 🔒 | the review findings and the browser verdict |
| 5 Push | 🔒 before anything leaves the machine; again before the FE-Impact upload | what is pushed and what Jira gets |
| 6 Merge | 🔒 | PR → dev |

Outside the six: `/dev-retro` (🔒 each lesson) · `/dev-spec-sync` (🔒 the spec diff).

**Recording.** The phase writes its `done` line BEFORE the selector. Then:
- a launch or approve pick → `state-log.sh <KEY> approve <token>` and the launch, same turn;
- a loop-back or a re-run (`Виправити → /dev-implement`, `Повторити → /dev-implement`, `Рев'ю ще раз →
  /dev-review`, `Перевірити ще раз → /dev-review`, `Довести → /dev-review`) approves nothing:
  `note: <token> gate: <label>`, then the launch;
- an option without a command (`Змінити план`, `Відредагувати`) → do it (ask what to change when it needs
  input), then present the same selector again;
- a typed next command IS the approval: its first action is `approve <prev> --if-pending`;
- any other answer → `state-log.sh <KEY> line "note: <token> gate: <header> — <answer>"`, the gate
  stays 🔒;
- `Esc` / no answer → nothing recorded, STOP.
⛔ An agent never writes `gate: approved` on its own; a missing marker means the gate is presented again.

**The one automatic link:** `/dev-implement` writes `implement done (clean): …` and calls
`Skill(dev-review, <KEY>)` itself — the pick (or typed command) that launched Implement covers Review's
start, across turns: the workflow runs in the background and the person may type meanwhile
(`hooks/phase-launch-guard.sh`). Every other launch needs a human pick or a typed command.

## 3 — Disputes: ask the judgement calls, not just «далі?»

Before the launch question, list every call the phase (or its agent) made that the person could
reasonably make differently — from the phase's own output, never invented — each as its own question:
- ≤ 3 (more → the 3 riskiest asked, the rest named in the launch question); every `plan.md
  ### Open questions` item is asked, split into a first call when they do not fit;
- `options` = the choice made (first) · the real alternative · `Обговорити`; a compact before/after in
  `preview`;
- nothing disputable → `Спірного нема` in the launch question. Never pad.
- an option handing the question to a person (`Спитати <who>`) carries the message in `preview` — the
  reader's words, one example, the ticket link; picked → shown to send that turn + `note: wait: <who> since <ISO>`.

A dispute answered against its first option changes the artifact: apply it, record the note, present
the gate again — a launch picked in the same call does not launch.

## 4 — Loops

A 🔴 review finding or a FAILED verify row → a round in `work/<KEY>/fix-list.md`
(`## round N — from review · <ISO>`, one `- AC<n> · <severity> <file:line> — <what> — fix: <how>` item
each; a FAILED row `- AC<n> · 🔴 FAILED «<row>» — <observed vs expected>`) → `/dev-implement` (only those items) → `/dev-review` again (the fix delta, one reviewer; verify
re-drives only the rows the fix touched).

New behavior the approved plan never had is an amendment, not a fix: one line under `plan.md
### Amendments` (the main loop appends the section at the gate — the planner's template has none), its
scenarios in `scenarios.md`, then the same loop.

## 5 — Free text and notes

Free text answers nothing: it is an instruction or a question. Record `note: <token> gate: Other — …`,
do what it asks if it is within this phase, and present the same selector again. Only a bare
`/dev-<skill> <KEY>` launches. A note on a picked option amends that option.
`Обговорити` → present the same call again with that question rewritten: one concrete example and what
each option changes for the user.
