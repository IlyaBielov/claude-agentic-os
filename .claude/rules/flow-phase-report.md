# Phase report — how every `/dev-*` phase ends

Resident rule. The flow is six steps (`CLAUDE.md` § The ticket flow); this file is how each one ends
and how a 🔒 gate is held. Each phase's own options live in its `SKILL.md`.

## 1 — One selector, then STOP

A phase ends with ONE `AskUserQuestion` call made in the main loop (or an auto gate, § 2), and nothing after it: no report
text in the chat (the cockpit pane is the board — the status line carries only this session's ticket — and the
result goes into the selector). The turn then ends,
or the picked command starts. A question in prose, a chain of calls, or an agent holding the gate is
never a gate.

- **Questions:** 0–3 disputes first (§ 3), the LAUNCH question last. The guard reads only the last
  question's answer.
- **Launch question:** plain text, ≤ 900 characters, lines ≤ 90:
  ```
  ISTL-7698 · План готовий                       ← KEY · what happened, in words

  Готово                                         ← 2–4 lines, concrete, with numbers
  🟢 план — 6 кроків, зміни в 6 файлах
  🟢 сценарії перевірки — 7, з них 5 обов'язкові

  Зверни увагу                                   ← 0–3 lines; none → left out
  🔵 сайт для перевірки ще збирається — http://localhost:4202

  Вирішено сам                                   ← 0–3 lines (§ 3); none → left out
  🔵 «порожній список після фільтра» перевіряю тестом у коді — браузером туди не дійти

  Затверджуємо розуміння і план?                 ← the one decision, one line
  ```
- **Options:** recommended first, ≤ 4, Ukrainian labels; every option that continues ends in
  `→ /dev-<skill>` (plus its flag, `→ /dev-push --push`); the last is always `Поки що зупинитися`.
- **Context first** (before every selector): `bash .claude/scripts/env/statusline.sh --ctx` — the context this
  session's status line last saw. `over 200000` → `Продовжити в новій сесії` is the FIRST option, `Рекомендую`
  (context past 200k makes the next phase slow and forgetful); its pick → `note: <token> gate: Нова сесія`, then
  ask the person to type `/dev-exit <KEY>` and `/exit` (`/dev-exit` writes the handoff; the next session starts
  from `work/_session.md`), STOP. `unknown` → nothing changes.
- **A step with nothing left to launch** (`/dev-close` of a ticket that does not go on) ends with its report
  and no selector.
- **Exception — outward-facing gates** (push, the FE-Impact upload, merge) and Research's C7 questions are
  their own calls before the closing `Далі` call: their options name no command (the action follows the
  answer) and need no stop option.
  Approve + launch is one click. With a `preview`, labels ≤ 20 characters.
- **`header`** ≤ 12 chars: `Дослідження` `План` `Рев'ю` `Push і PR` `FE-Impact` `Мерж` `Закриття` `Ретро`;
  `Далі` for a step with nothing to judge; a dispute → its subject in one word.
- **Style:** literate, human Ukrainian — what happened to the ticket and what the user gets, not the OS's
  machinery: no parse modes, verdict or status tokens, AC / TC numbers, endpoints, HTTP codes, counts of
  agents or verdicts (2026-11-04, the person: «FULL parse, 13 AC, POST /api/leads/all 500, AC9» read as noise).
  A criterion is named by what it says («одна сторінка — лише діапазон»), an error by what broke for whom
  («стрічка лідів раз не завантажилась»), Slack by who said what. A real question with «?», one thought per
  line, no markdown in the question text (only a bare URL is clickable), colors only from the leading dots
  🟢 🟠 🔴 🔵 🟤. `Рекомендую` starts the recommended option's description.

## 2 — Gates

| Step | Gate | What the person judges |
|---|---|---|
| 1 Research | 🔒 only on a 🔴 signal, open uncertainties, or a branch decision | the ticket is understood |
| 2 Plan | 🔒 always — the understanding check | the plan's `## Розуміння`, the FE↔BE contract and the QA cases |
| 3 Implement | — | nothing: done is a script verdict; it chains into Review by itself |
| 4 Review | 🔒 only on a PARTIAL or a third fix round (CAP) | what was checked, what not, the items |
| 5 Push | 🔒 before anything leaves the machine; again before the FE-Impact upload | what is pushed and what Jira gets |
| 6 Merge | 🔒 | PR → dev |

After the six: `/dev-close` (archive + teardown; 🔒 keep-or-clean only when the ticket goes on). Outside the flow:
`/dev-retro` (🔒 each lesson — a return, a scan, `--stats`, an ad-hoc retro) · `/dev-sweep` (🔒 what to delete).

**Time ceilings.** Lane S 1 h, M 4 h, L 8 h since the plan was approved (`plan done … · lane <x>`); `state-log.sh auto
review-fix` refuses past it, so the loop stops at the person. Over it → stop and explain to the person in
the next selector what is eating the time; never add another round to catch up.

**Recording.** The phase writes its `done` line BEFORE the selector. Then:
- a launch or approve pick → `state-log.sh <KEY> approve <token>` and the launch, same turn;
- a loop-back or a re-run (`Виправити → /dev-implement`, `Повторити → /dev-implement`, `Рев'ю ще раз →
  /dev-review`, `Перевірити ще раз → /dev-review`, `Виправити ще раз → /dev-implement`) approves nothing:
  `note: <token> gate: <label>`, then the launch;
- an option without a command (`Змінити план`, `Відредагувати`) → do it (ask what to change when it needs
  input), then present the same selector again;
- a typed next command IS the approval: its first action is `approve <prev> --if-pending`;
- any other answer → `state-log.sh <KEY> line "note: <token> gate: <header> — <answer>"`, the gate
  stays 🔒;
- `Esc` / no answer → nothing recorded, STOP.
⛔ An agent never writes `gate: approved` through `approve` on its own; a missing marker means the gate is
presented again. The one exception is the auto gate below — `state-log.sh auto`, its own checked path.

**Auto gates** — Review only (the Plan gate is always shown). A Review round that ends PASS or FAIL is not
shown: the phase prints its launch question as plain text, records it and launches the next step in the same turn
— the launch only after the `auto` call has returned, never in the same parallel message (the guard reads that
line) —
- Review PASS → `auto review "<why>"` → `Skill(dev-push, <KEY> --push)` — push still asks before anything leaves
  the machine, so that question is the person's one look at the round;
- Review FAIL → the fix-list round, `auto review-fix "<n items>"` → `Skill(dev-implement, <KEY>)`. FAIL means a
  code defect only (a blocking finding with a repro, a QA case FAILED (код)); data, environment and notes never
  open a round. At most 2 fix rounds per plan (`fix-list.sh` refuses a third) → CAP, the person's selector.
A REFUSED from `state-log.sh` or the guard → the normal selector, nothing lost. A PARTIAL (a reviewer or verify
died, a P1 case not run) → the selector.

**Automatic links** (`hooks/phase-launch-guard.sh`): `/dev-implement` writes `implement done (clean): …` and
calls `Skill(dev-review, <KEY>)` itself — the pick (or typed command) that launched Implement covers Review's
start, across turns: the workflow runs in the background and the person may type meanwhile. The auto gates
above are the others: each holds while its auto line is the KEY's last phase line and its phase was the KEY's
last launch. Every other launch needs a human pick or a typed command.

## 3 — Disputes: ask only what no source answers

A dispute is a question only the person can answer. Before asking, look it up: the ticket (`ticket.md` —
description, ACs, comments), the Slack sweep and the standing decisions (`research.md` `slack-sweep`,
`user-context`), every earlier gate answer of this ticket (`state.md` `… gate:` notes, any phase), the
project rules and memory. Found → apply it, never ask it again: `note: <token> settled — <source>` (no `gate:` —
it is not the person's answer).
What is left is asked only when it is:
- **product** — what a user sees or can do, and the ticket and Slack do not say it;
- **a contradiction between two people** about what the user gets — ALWAYS asked, even when a source calls one
  of them «the decision» or one is newer: a source settles a point only when nobody later contradicts it;
- **a ticket departure** — the result cannot meet a rule the ticket's people wrote, or the plan departs from one;
- **scope** — a criterion moves later or out, work beyond the ticket, a BE change the FE waits on;
- **a person's action** — a login, a push sent by hand, a message to PM / BE / a teammate.

Everything else is the agent's call, decided by the rules and its own recommendation, never asked: how it is
built, how it is proven (which unit specs, which QA case), whether a BLOCKED case is data or code, the
reviewer's fix or another, a pre-existing bug left alone, a mock instead of a missing BE. The launch question
lists what mattered under `Вирішено сам` (≤ 3 lines, the rest counted); a free-text answer reverses one (§ 5).
- ≤ 3 disputes (more → the 3 riskiest asked, the rest named); every `plan.md ### Open questions` item and plan-panel dispute that
  survives the lookup is asked, split into a first call when they do not fit;
- in the person's words: what changes for the user or the ticket under each option, one concrete example;
  no internal tokens (a TC id alone, a script verdict, a package named without what it does).
  A question that cannot be put that way is not the person's — decide it;
- `options` = the recommended one first (`Рекомендую` + why) · the real alternative; `Обговорити` only when
  the choice needs explaining; a compact before/after in `preview`;
- nothing disputable → no dispute questions, `Спірного нема` in the launch question. Never pad;
- a question handed to a person (`Спитати <who>`, a typed «спитай X») carries the message in `preview` — the
  reader's words, one example, the ticket link, a screenshot of what is on screen in `work/<KEY>/screens/`
  as a full `file://` path; picked → shown to send that turn + `note: wait: <who> since <ISO>`, and no approval binds its options (L-119).

Disputes and the launch go in ONE call. An answer against the first option is applied in the same turn and
the launch picked with it still launches — unless the answer changes which launch options are right (the
only blocker rejected turns a FAIL into a PASS; a criterion added or dropped): then apply, record and present
the gate again.

## 4 — Loops

A code defect → a round in `work/<KEY>/fix-list.md`, written only by `fix-list.sh` (item shapes in its header:
`- R<n> · код — <file:line> — … — відтворення: … — fix: …`, `- D<n> · код — <екран> <ширина> — … (очікувалось: …)`, `- TC<n> · код — <дія> → <побачили> (очікувалось: …)`,
`- fe-check · <step>: …`) → `/dev-implement` (only those items) → `/dev-review` again (the fix delta; verify re-runs
only the failed cases and those the fix touched). At most 2 rounds per plan; a third is the person's (CAP).

New behavior the approved plan never had — a gate answer, a BE merge — is a re-plan: `/dev-plan` with the answer as
`note` (a new plan restarts the 2-round count), and the plan gate again.

## 5 — Free text and notes

Free text answers nothing: it is an instruction or a question. Record `note: <token> gate: Other — …`,
do what it asks if it is within this phase, and present the same selector again. Only an answer that IS a
command — `/dev-<skill> <KEY | link> [context]` (§ 6) — launches. A note on a picked option amends that option.
`Обговорити` → present the same call again with that question rewritten: one concrete example and what
each option changes for the user.

## 6 — Step input

Every phase command and `/dev-close`: `/dev-<step> <посилання | ISTL-XXXX | istl-xxxx> [що врахувати — додатковий контекст]`.
- The first token → `KEY=$(bash .claude/scripts/jira/jira-key.sh "<token>")`; REFUSED → say why, STOP. No token (or
  a flag first) → the KEY from the current worktree's branch, else ask. `/dev-merge` also takes a branch (kept as the branch, not reduced to its KEY);
  `/dev-review` keeps `--staged` / `--range`. A selector launch passes the bare KEY.
- The rest, flags aside, is the person's **context** — binding, newer than research. Check `work/<KEY>/research.md`
  exists FIRST (`research-write.sh` creates a missing file — a stub would pass a step's «needs research.md»):
  `printf '%s\n' "- <ISO> · /dev-<step>: <context>" | research-write.sh <KEY> user-context --append`, then it reaches
  this step's agents (a workflow's `note` arg — the recorded text, copies' paths included) and is done within this
  step. No `research.md` → a ticket step stops: `Спершу дослідження → /dev-research <KEY>`; a standalone run
  (`/dev-push`, `/dev-review --staged`) applies the context unrecorded, files used where they are. `/dev-push`: it is also the commit-message hint.
- A file in the context — a path the person gave or a pasted image (`/tmp/pasted-image-<n>.png`; `/tmp` is wiped) →
  copy it into the work dir first (an image → `work/<KEY>/screens/ctx-<n>.<ext>`, any other file →
  `work/<KEY>/context/<name>`; `<n>` = the next free number) and record, in place of the bare path, the copy's path
  and one line of what it shows (you see an image — say what is on it; a text file — what it is). The agents read
  `user-context` and open the copy. A path that does not exist → say so, record the text without it.
