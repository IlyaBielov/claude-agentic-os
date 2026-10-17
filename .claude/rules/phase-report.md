# Phase report — what every `/dev-*` phase command ends with

Resident rule (no `paths:`). Binds all 12 phase commands: append the `state.md` line, present the
selector (report + disputes + launch options, ONE `AskUserQuestion` call), then **STOP** unless the user
picked a launch option — never start the next phase on your own. Each phase's own option set and its
Спірне sources live in its `SKILL.md` at the gate step; this file is the shared mechanics.

## 1 — The report lives ONLY in the selector
No board and no report text in the chat: the status line (`scripts/statusline.sh`) shows each ticket's
step `k/12`, the pending 🔒, serve, branch and PR from `state.md`; the phase's result goes into the
LAUNCH question (the call's last one) and nowhere else. After the answer the turn ends with at most ONE
line (`Зупинено · ▸ Next: /dev-e2e <KEY>`), or the next phase starts. One exception: `/dev-research`
prints `research-report.sh`'s digest BEFORE its selector — the parse IS the artifact.
The harness echoes the FIRST question flattened above the tabs, so it stays short: a dispute, or the
launch question itself.

**Launch question template** — plain text, ≤ 900 characters, lines ≤ 90 (longer calls fail to parse):
```
ISTL-7698 · План готовий                       ← KEY · what happened, in words

Готово                                         ← § 2, 2–4 lines
🟢 план — 6 кроків у 6 файлах, plan.md
🟢 сценарії — 7 unit-тестів і 2 перевірки в браузері

Зверни увагу                                   ← § 3, 0–3 lines; none → block left out
🔵 dev-сервер :4202 ще збирається

Затверджуємо план і 9 сценаріїв?               ← the gate question, one line
Після цього сценарії стають контрактом, з них пишуться тести.
```
A dispute question: `Рішення n з m. <question>?`, a blank line, then 2–3 short lines — what the phase
did, what the alternative changes, why it matters. No tables, no `━━` rules, no board. A long artifact
is its name + the 2–4 facts the decision needs; a compact one (commit message, a hunk, the PASS/FAIL
list) goes in the option `preview`.

## 2 — **Готово** (2–4 lines)
Concrete, with the artifact and a number: `🟢 specs.red.md — 19 red / 44 green, усі 19 падають на асерті`.

## 3 — **Зверни увагу** (0–3 lines)
`🟠` an open item the next phase inherits · `🔵` FYI/caveat. None → the block is left out.

## 4 — **Спірне** — the gate asks about the judgement calls, not just «далі?»
A gate that offers only «approve» invites a rubber stamp. Before presenting it, the phase lists every
call it (or its agent) made that the user could reasonably make differently — from the phase's own
output, never invented; the SKILL names the sources — and asks each as its OWN question before the
launch question:
- ≤ 3 questions (more → the 3 riskiest asked, the rest named in the launch question); EXCEPT
  `plan.md ### Open questions`: each one is asked, never only named. When they plus the launch question
  exceed 4 (the call's limit), split: a questions-only first call (Open questions first, then the
  riskiest disputes), then the gate call; nothing launches from the first;
- `header` = the subject in one word (`Підхід`, `Скоуп`, `Finding`); `question` = what was decided + why
  + what the other choice changes, ≤ 400 characters;
- `options` = the choice made (first, recommended) · the real alternative(s) · `Обговорити`; a compact
  before/after in `preview`.
Nothing disputable → `Спірного нема` in the launch question. ⛔ Never pad: a point the phase would not
change whatever the answer is not a question.

**Loop budget — a recommendation never opens a round for polish.** Every fix round costs implement +
scope + review + check + verify and seeds new findings. So:
- a loop-back is the recommended (first) option only for a 🔴 blocking finding, a red check, a FAILED verify row, or
  a correctness defect with a user-reachable failing input; everything else is recommended `Лишити` and
  recorded;
- **Fix rounds** (every loop-back): `n = grep '^## round' work/<KEY>/fix-list.md | grep -vc ' — amendment '`; each gate that can
  loop back says `Раунд виправлень: n`, and from n ≥ 3 the recommended option moves forward
  (`Прийняти …`) — a further round needs a blocking finding or the user's explicit pick.
  **Hard stop after round 5** (2026-10-16, user — ISTL-7707 ran 18 rounds, 27% of all measured work):
  at n ≥ 5 no gate offers a loop-back; its options are `Прийняти …` and the stop, the open findings
  named in the question. A 6th round only from the user's own typed `/dev-implement <KEY>` (or that bare
  command as free text) — `phase-launch-guard.sh` refuses a `/dev-implement` picked from a label once
  `fix-list.md` holds 6 rounds.
  **New work is an amendment, not a fix** (ISTL-7707 round 14 «давай все переведемо»): a gate answer that
  adds behavior the approved plan never had — not a defect of its own scenarios — appends one line under
  plan.md `### Amendments` and its scenarios to `scenarios.md` (`AC<n> · user — <gate>: <pick>`), then
  writes `## round N — amendment from <phase> (user: «…») · <ISO>`: implement, review and verify run it
  as any round, but it never counts toward n.
  **Review rounds**: at most 2 opened by review's own blocking findings (`## round N` in `review.md`; the
  one-reviewer delta review after a verify FAIL does not count); a blocker still open after round 2 is
  escalated to the user, never looped again.

**Answers that change the artifact.** A dispute answered with anything but its first option (or free
text) means the artifact is no longer what the gate asked about: apply the change, record
`… line "note: <token> gate: <header> — <answer>"`, present the gate again on the updated artifact — a
launch option picked in the same call does NOT launch. All disputes on their first option + a launch
option → record and launch — except at the review gate, where a dispute answered with a fix always
re-presents the gate.

## STOP vs 🔒 GATE — not the same thing
The next phase starts only from a HUMAN pick (a launch option `… → /dev-<next> <KEY>`) or a typed
command. `hooks/phase-launch-guard.sh` refuses a `Skill` call of any phase command it names (`dev-research ·
workspace · plan · specs · implement · review · check · e2e · push · impact · merge · spec-sync · retro`)
without that pick in the current turn; other skills pass — except the clean chain below.

### Clean chain (2026-10-16, user's standing permission)
`/dev-specs` → `/dev-implement` → `/dev-review` → `/dev-check` → `/dev-e2e` → `/dev-push` run on from ONE human pick while
each phase finds nothing to judge: zero § 4 disputes and the phase's own clean test (its SKILL, at the
gate step). Such a phase writes `<token> done (clean): …` (verify: `verify done (PASS, n/m runtime, clean)`)
plus `note: <token> clean — <the facts its gate would show>`, presents NO selector and calls the next
phase's `Skill` itself; that phase's first action is `approve <prev> --clean-chain`. `phase-launch-guard.sh`
lets a link through only when the KEY's last phase line is the previous phase's clean done and every
launch since the pick is the chain so far; any dispute, finding, FAIL or question stops the chain at that
phase's normal selector. The push gate is never skipped: it lists the chained phases as `Пройшли самі`.

A **🔒 gate** is narrower: the phase produced something the human must *judge*, and the judgement is
recorded as `<token> gate: approved <ISO>`. An ungated step has nothing to judge (its scripts stop on
`NEEDS-DECISION` / `REFUSED`); a resume trusts its artifact alone.

**Who writes `gate: approved`, and when.** The phase writes its `done` line BEFORE the selector (ship /
merge: `rules/state-machine.md`); the approval lands in one of two ways:
1. the user answers the selector (same turn) or a later message → that turn runs
   `state-log.sh <KEY> approve <token>`, and starts the next phase only on a launch-option pick;
2. the user runs the next step's command (typed, or from a later `Далі`) → **running it IS the
   approval**: its first action is `state-log.sh <KEY> approve <prev-token> --if-pending`;
3. the clean chain (above) → the chained phase's `approve <prev-token> --clean-chain`, which refuses a
   round that did not report clean — the user's standing permission, never the agent's initiative.
⛔ Outside those three, an agent NEVER writes `gate: approved`; a gate whose marker is missing is
re-presented. Recording the user's answer is the agent's work (`--at <ISO>` when it came earlier),
never handed back to the user.

| # | Phase | Gate |
|---|---|---|
| 1 | Research | 🔒 conditional — 🔴 signals, a digest that says `gate: NEEDED`, or `git.md decision: NEEDS-DECISION` |
| 2 | Workspace | — (`NEEDS-DECISION` / `REFUSED` from `worktree-setup.sh` is still STOP-and-ask) |
| 3 | Plan | 🔒 the plan **and** the BDD scenarios-as-contract |
| 4 | Specs | 🔒 red for the right reason — only on a dispute; a clean red run chains into Implement |
| 5 | Implement | 🔒 **scope, not quality** — does the diff match the approved plan? Code quality is step 6's, the static checks step 7's, behavior step 8's · clean → chains |
| 6 | Review | 🔒 proceed with the findings as resolved · clean → chains |
| 7 | Checks | 🔒 only on red — tsc · lint · suite · build, once per round · green → chains |
| 8 | Verify | 🔒 the PASS/FAIL verdict — the last check before the push gate · clean PASS → chains |
| 9 | Commit & PR | 🔒 before push — outward-facing |
| 10 | FE-Impact | 🔒 before the Jira upload — outward-facing; runs BEFORE the merge |
| 11 | Merge | 🔒 PR → dev |
| 12 | Retro | 🔒 each lesson the retro proposes; `/dev-spec-sync` follows, outside the 12 |

## The selector — how a phase ends and how a 🔒 gate is PRESENTED
Every phase end and every 🔒 (incl. Research's `NEEDS-DECISION`, `/dev-spec-sync`'s diff gate, the
`/dev-e2e heal` approval) is ONE `AskUserQuestion` call, made by the phase command in the MAIN loop —
never a question in prose, never a chain of calls, never held by an agent.

### Shape of the call
```
Q1 … Qn-1   the disputes (§ 4), and the ship / research multi-decisions     (0–3 questions)
Qn (last)   the LAUNCH question: the gate's own options, each that continues naming its command
```
- **Self-contained.** Counts, the verdict, changed files, the exact command that will run — all in the
  question text: text before the call is hidden (focus mode) and nothing is written after it.
- **The launch question is last** — the guard reads only the LAST question's answer and only an offered
  label. Options from the SKILL's set, recommended first, ≤ 4, Ukrainian labels; each that continues
  ends in `→ /dev-<skill>` (plus any flag: `→ /dev-push --push`); the last is always the stop. Approving
  and launching is ONE click.
- **Ungated phase** → the launch question alone, `header: "Далі"`: `Далі → /dev-<next>` · `Поки що зупинитися`.
- **Outward-facing gates** (ship, report-back, merge) are two calls by design: the gate call (its options
  name no command), the action, then a closing `Далі` call with the outcome. Same for `NEEDS-DECISION`.
- **`header`** = the tab, Ukrainian, ≤ 12 chars: `Дослідження` `Середовище` `План` `Специ` `Реалізація`
  `Рев'ю` `Лінт і тести` `Перевірка` `Коміт` / `Push і PR` `FE-Impact` `Мерж` `Спек` `Ретро`; `Далі` for a launch with no
  gate; a dispute → its subject in one word.
- **`preview`** for anything compact the decision is about; single-select only. `multiSelect` only for
  independent items, never on a launch question or a gate.
- **`description`** of an option = what happens next in ≤ 1 line, not the label restated.

### Writing the selector — how it reads
- The question text is bold, line breaks kept, PLAIN TEXT: `**`, backticks, `_`, `[text](url)` show raw;
  only a bare URL is clickable — on its own line, when the user would go and look
  (`Подивитися: http://localhost:4202/leads`). The KEY's Jira URL is not repeated (the status line has it).
- With a `preview`, labels sit in a ~20-char column and the `description` is NOT shown → labels ≤ 20
  chars. The `preview` renders markdown: headings, bold field names, inline code, lists, `diff` fences;
  links as `[text](url)` on the last line. First line = what choosing this means
  (`### Рекомендую — так у плані`). A code change → `diff`; a commit message → a plain fence; PASS/FAIL → a dot list.
- Colors come ONLY from the dots, one per line, at its start: 🟢 готово · 🟠 увага · 🔴 помилка / FAIL ·
  🔵 примітка · 🟤 пропущено з причиною.
- Literate Ukrainian, as for a colleague: a real question with «?» (`Де зберігати стан фільтра?`); short
  lines, one thought each; no `·`-chained run-ons, no `Чому:` / `Інакше:` labels, no brackets in prose;
  «ялинки» only around a quote or a UI label; each fact once per call; plain words over jargon
  (`затвердити`, `додає 5 вимог · змінює 1`, `скласти план заново`) — identifiers, files, commands and
  unit / verify stay as they are.
- `Рекомендую` = first word of the recommended option's description (or preview). Labels start with a
  verb or name the choice (`Затвердити → /dev-specs`, `Поки що зупинитися`); a launch label needs the
  command, not the KEY (the guard checks the KEY only when the label names one). Block words: `Готово` ·
  `Зверни увагу` · `Рішення n з m`.

### Other (free text) and notes
Free text answers nothing — it is an instruction or a question:
- never an approval, never a launch (the guard refuses it unless it is nothing but a bare
  `/dev-<skill> <KEY>`). Record `… line "note: <token> gate: Other — <short>"`, do what it says if it is
  within this phase, then **present the same selector again**, updated. Outside the phase (another
  ticket, a commit, Jira) → say so in the re-presented question, do not do it;
- a note on a picked option (`annotations`) amends it («зроби один коміт» on `Так, комітити`): apply it,
  write it in the `note:` line, act on the option. A note that contradicts the option = free text.

### After the answer, in the SAME turn
1. **Record.** A launch / approve option → `state-log.sh <KEY> approve <token>` (ship / merge:
   `--next-round`, before the action). Any other option, a dispute answered against the recommendation,
   free text → `… line "note: <token> gate: <header> — <label or text>"`; the gate stays 🔒. Exception:
   report-back's `Не завантажувати` → `… line "report-back skipped (upload declined): <ISO>"`.
   **Loop-backs** (`rules/state-machine.md` § The state machine) approve nothing: implement's
   `Повернути → /dev-implement`, review's `Виправити → /dev-implement` / `Ще один раунд`, verify-PASS's
   `Доробити → /dev-implement` record `note: <token> gate: <label>` and launch; the next round writes a new
   `done`. At the check-FAIL and verify-FAIL gates `Виправити → /dev-implement` DOES approve — the FAIL is what was judged.
2. **Act.** A changed artifact or free text → apply, present again. An option without a command
   (`Перевірити ще раз`, `Змінити — напишу що`) → do it, present again. A launch option → `Skill` with
   exactly that skill and args, right away. The stop option → **STOP**. `Обговорити` is not an
   invitation to answer in prose: present the same call again with that question rewritten — one
   concrete example, what each option changes for the user, who decides when it is not the developer's
   call — so the next answer is a pick.
3. **Say nothing more** — at most one closing line.
4. `Esc` / no answer (an unanswered launch question = the stop) → record nothing, the gate stays 🔒, STOP.
`phase-launch-guard.sh` is fail-closed — one pick, one launch; a refused call means present the selector.
Text outside the selector (an ad-hoc command's report) follows `CLAUDE.md § Output style`.

## `state.md` — written only by `state-log.sh`
`bash .claude/scripts/state-log.sh <KEY> start | begin <token> | line "<text>" | approve <token> [--if-pending] [--next-round]
[--at <ISO>] | status [token] | show [n]` is the ONLY writer; it refuses any line outside the grammar and prints the
accepted forms. Frozen tokens: `research · analyze · workspace · plan · certify · implement · review ·
verify · ship · report-back · merge · retro`. Grammar, round semantics and the per-phase table:
`rules/state-machine.md`.
