# Phase report — what every `/dev-*` phase command ends with

Resident rule (no `paths:`), so no phase command has to read a file first. Binds all 11 phase
commands: append the `state.md` line, present the selector (report + decisions + launch options, all
in ONE `AskUserQuestion` call), then **STOP** unless the user picked a launch option — never start the
next phase on your own.

## 1 — The report lives ONLY in the selector
No board and no report text in the chat. The status line (`scripts/statusline.sh`) already shows
each ticket's step `k/11`, the pending 🔒, serve, branch and PR from the same `state.md`; the
phase's result goes into the LAUNCH question — the call's last one (§ The selector) — and nowhere
else. Do not repeat it as markdown before or after the call. After the answer the turn ends with at most ONE line
(e.g. `Зупинено · ▸ Next: /dev-e2e <KEY>`), or the next phase simply starts.
One exception, step 1 only: `/dev-research` prints `research-report.sh`'s digest BEFORE its selector on
purpose — the parse IS the artifact the user reads; every other phase keeps its report inside the launch question.

The harness echoes the FIRST question flattened above the tabs, so the first question stays short:
a dispute (§ 4), or, with none, the launch question itself.

**Template of the launch question** — plain text (§ Markup), ≤ 900 characters, lines ≤ 90 (longer
calls fail to parse):
```
ISTL-7698 · План готовий                       ← KEY · what happened, in words

Готово                                         ← § 2, 2–4 lines
🟢 план — 6 кроків у 6 файлах, plan.md
🟢 сценарії — 7 unit-тестів і 2 перевірки в браузері

Зверни увагу                                   ← § 3, 0–3 lines; none → the block is left out
🔵 dev-сервер :4202 ще збирається

Затверджуємо план і 9 сценаріїв?               ← the gate question, one line
Після цього сценарії стають контрактом, з них пишуться тести.
```
A dispute question: `Рішення n з m. <question>?`, a blank line, then 2–3 short lines — what the
plan does, what the alternative changes, why it matters. No report in it.
No tables, no `━━` / `──` rules, no board. A long artifact (`plan.md`, `review.md`, a diff) is its
name + the 2–4 facts the decision needs; a compact one (commit message, a hunk, the PASS/FAIL list)
goes in the option `preview`. The options already name the next command — no `▸ Next` line.

## 2 — **Зроблено** (2–4 bullets)
Concrete, with the artifact and a number — not "done successfully".
`🟢 specs.red.md — 19 red / 44 green, усі 19 падають на асерті, не на setup`

## 3 — **Лишилось / ризики** (0–3 bullets, or one line "нічого відкритого")
`🟠` an open item the next phase inherits · `🔵` FYI/caveat (in the selector; `▲` elsewhere).
`🔵 serve ще компілюється — Implement можна, браузерну перевірку ні`

## 4 — **Спірне** — the gate asks about the judgement calls, not just «далі?»
A 🔒 gate exists so the human JUDGES something — a gate that offers only «approve» invites a rubber
stamp. So before presenting a gate, the phase lists every point where it
(or its agent) made a call the user could reasonably make differently, and asks each as its OWN
question in the same call, BEFORE the launch question:
- one question per point (≤ 3; more → the 3 riskiest asked, the rest named in the launch question);
  `header` = the subject in one word (`Підхід`, `Скоуп`, `Маршрут`, `Finding`);
- `question` = what was decided + why + what the other choice would change, ≤ 400 characters;
- `options` = the choice made (recommended, first) · the real alternative(s) · `Обговорити`; a
  compact before/after goes in `preview`.

Where the points come from — never invented, always from the phase's own output:

| Gate | Спірне = |
|---|---|
| plan | the plan panel's `disputes` (`plan-critic.md`: a contradicted people's rule, a person's choice hidden in Risks, a refuted premise — they outrank a plain Decision) · `plan.md ### Open questions` (each one MUST be asked — they block implementation) · `### Decisions` (approach chosen over an alternative) · a MODIFIED/REMOVED of existing living-spec behavior · a scenario routed `verify` that could be `unit` · `measure:` · a criterion left without a `★`, a `★ check` chosen over e2e, a `★ unit (no e2e: …)` |
| certify | a spec whose red reason is borderline (fails, but near setup) · a scenario re-routed or left without a spec |
| implement | every file / behavior outside `plan.md` (the drift itself, one question each) · a plan step done differently · each `TAMPERED?` / `PROVES-NOTHING` spec from `spec-tamper.sh` |
| review | a blocking finding the refuter disputed · a non-blocking finding the phase RECOMMENDS fixing — only a correctness finding with a user-reachable failing input qualifies; style, typing, comments and spec hygiene are never recommended, they are listed by count in the launch question and recorded in `review.md` · a finder that died (coverage gap) · 🟣 pre-existing bugs, one question for all |
| verify | an AC judged from indirect evidence · a `manual` / skipped row · a visual deviation from Figma accepted as OK · each EXISTING e2e test or Page Object the round changed (a planned spec diagnosed STALE — the diff in `preview`) · on a final round: a `verify·e2e` row still without a test (not a `test deferred — user` row: the person decided — one line in the launch question), a test whose authoring stopped at the 3-cycle budget, a core test without `red-proof` |
| ship | what is left out of the commit · the grouping when >1 commit · files changed after the review (`review-bundle.sh --check` STALE) |
| report-back | each BE ask and each «why it was decided» claim the team will read |
| merge | every `--take-dev` / `--take-feature` / `--resolve` choice |
| retro | each proposed lesson, the exact change in `preview` — a lesson becomes a rule every later ticket pays for |

Nothing disputable → one line `Спірного нема` in the launch question, and the call is that one
question. ⛔ Never pad: a point the phase would not change whatever the answer is not a question.

**Loop budget — a recommendation never opens a round for polish.** Every fix round costs implement +
scope + verify + review and seeds new findings in the fix itself. So:
- the recommended (first) option of any loop-back is a fix only for a 🔴 blocking finding, a FAILED
  verify row, or a correctness defect with a user-reachable failing input; everything else is
  recommended `Лишити` and recorded;
- two counters, defined here and cited everywhere else. **Fix rounds** (all loop-backs — scope,
  verify and review alike): `n = grep -c '^## round' work/<KEY>/fix-list.md`; every gate that can loop
  back states it in its launch question (`Раунд виправлень: n`), and from n ≥ 3 the recommended option
  moves forward (`Прийняти …`) — a further round needs a blocking finding or the user's explicit pick.
  **Review rounds**: at most 2 per ticket opened by review's own blocking findings (`## round N` headers in
  `review.md`; the one-reviewer delta review after a verify FAIL does not count); a blocking finding
  still open after round 2 is escalated to the user, never looped again.

**Answers that change the artifact.** A dispute answered with anything but its first option (or with
free text) means the artifact is no longer what the gate asked about: apply the change, record
`… line "note: <token> gate: <header> — <answer>"`, and present the gate again on the updated
artifact — a launch option picked in the same call does NOT launch then (the user approved a version
that no longer exists). All disputes answered with the first option + a launch option → record and
launch.

## STOP vs 🔒 GATE — not the same thing

The next phase starts only from a HUMAN pick (a launch option `… → /dev-<next> <KEY>`) or a typed
command — the same permission; `hooks/phase-launch-guard.sh` refuses a `Skill` call of any of the 12 phase
commands it names (`dev-research · workspace · plan · specs · implement · e2e · review · push · impact ·
merge · spec-sync · retro`) without that pick in the current turn (§ The selector); other skills pass. ONE chain: `/dev-specs` →
`/dev-implement` from the same pick when `state.md` ends in `certify done (clean)` — zero disputes, so the
plan-gate pick carries through to code.

A **🔒 gate** is the narrower thing: the phase produced something the human must *judge*, and that
judgement is **recorded** as `<token> gate: approved <ISO>` in `state.md`. An **ungated step** has
nothing to judge (its scripts stop on `NEEDS-DECISION` / `REFUSED`) and a resume trusts its artifact
alone; a **🔒 gated step** waits for an answer (approve · reject · change), written down so a resume
knows it was given.

**Who writes `gate: approved`, and when.** The phase writes its `done` line BEFORE it presents the
selector (ship / merge: see `rules/state-machine.md`), and the approval lands in one of two ways:
1. The user answers the gate's selector (same turn, § The selector) or a later message → that turn
   appends `<token> gate: approved <ISO>`; it starts the next phase only on a launch-option pick.
2. The user simply runs the next step's command — typed, or picked from a later `Далі` call →
   **running it IS the approval**; its first action is
   `state-log.sh <KEY> approve <prev-token> --if-pending` (appends only when that round is still
   `pending`, so it never invents or duplicates a gate), then it does its own work.

⛔ Neither is self-approval — a human typed something in both. An agent may NEVER write a
`gate: approved` line on its own initiative, and a gate whose marker is missing is re-presented.

**How the line is written:** `bash .claude/scripts/state-log.sh <KEY> approve <token>` (`--at <ISO>`
when the answer came earlier), right away — the agent's work, never handed to the user; every other
line via `… start` / `… line "<text>"` (grammar-checked); `… status [token]` reads the rounds.

| # | Phase | Gate |
|---|---|---|
| 1 | Research | 🔒 **conditional** — on 🔴 signals in the digest, a digest that says `gate: NEEDED` (open uncertainties, an unchecked fetch box or a scope conflict the judge could not resolve — `agents/jira-ticket.md`), or `git.md decision: NEEDS-DECISION` |
| 2 | Workspace | — (but `NEEDS-DECISION`/`REFUSED` from `worktree-setup.sh` is always STOP-and-ask) |
| 3 | Plan | 🔒 the plan **and** the BDD scenarios-as-contract |
| 4 | Specs | 🔒 red for the right reason — only on a dispute; a clean red run chains into Implement (`skills/dev-specs/SKILL.md` § 2) |
| 5 | Implement | 🔒 **scope, not quality** — does the diff match the approved plan, or did it drift? Nothing later checks this: step 6 judges correctness and rules, step 7 behavior. Do NOT re-litigate code quality here; that is what 6 and 7 are for |
| 6 | Review | 🔒 proceed with the findings as resolved |
| 7 | Verify | 🔒 the PASS/FAIL verdict — the last check before the push gate |
| 8 | Commit & PR | 🔒 before push — outward-facing (`/dev-push`) |
| 9 | FE-Impact | 🔒 before the Jira upload — outward-facing (`/dev-impact`); runs BEFORE the merge so BE gets its asks early |
| 10 | Merge | 🔒 PR → dev (`/dev-merge`) |
| 11 | Retro | 🔒 the lessons — each change to the Agentic OS the session retro proposes (`/dev-retro`); `/dev-spec-sync` follows, outside the 11 |

## The selector — how a phase ends and how a 🔒 gate is PRESENTED

Every phase end and every 🔒 in this file — the 9 gated phases, the conditional Research gate (incl.
`NEEDS-DECISION`), `/dev-spec-sync`'s diff gate, the `/dev-e2e heal` approval — is ONE
**`AskUserQuestion` call** (the arrow-key selector), never a question in prose and never a chain of
calls. Agents never hold a gate: the call is made by the phase command in the MAIN loop.

### Shape of the call
```
Q1 … Qn-1   the disputes (§ 4), and the ship / research multi-decisions     (0–3 questions)
Qn (last)   the LAUNCH question: the gate's own options, each that continues naming its command
```
- **Self-contained.** Everything the answer depends on — counts, the verdict, changed files, the exact
  command that will run — is in the question text: text before the call is hidden (focus mode) and
  nothing is written after it.
- **The launch question is last** — `phase-launch-guard.sh` reads only the LAST question's answer and
  only an offered label (§ Other). Its options are the gate's set from the table below, recommended
  first, ≤ 4, labels in Ukrainian; every option that continues the flow ends in `→ /dev-<skill>`
  (plus any flag the next phase needs: `→ /dev-push --push`); the last option is always the stop. So approving a gate and launching the next phase is ONE click.
- **Ungated phase** (Workspace, Research without signals) → the launch question alone, `header: "Далі"`,
  options `Далі → /dev-<next>` · `Поки що зупинитися`.
- **Outward-facing gates** (ship, report-back, merge — the action itself leaves the machine) stay two
  calls by design: the gate call (its options name no command), then the action, then the phase's
  closing call with the outcome in its report and `header: "Далі"`. Same for `NEEDS-DECISION`, whose
  pick changes what the next phase does.
- **`header`** is the tab name, Ukrainian, ≤ 12 characters: the gate's step `Дослідження`
  `Середовище` `План` `Специ` `Реалізація` `Перевірка` `Рев'ю` `Коміт` / `Push і PR` (ship's Q1 / Q2)
  `FE-Impact` `Мерж` `Спек` `Ретро`; `Далі` for a launch question that carries no gate; a dispute → its
  subject in one word (`Стан`, `Порожньо`, `Скоуп`). Questions outside the phase flow: one word.
- **`preview`** for anything compact the decision is about — the commit message, a hunk, the PASS/FAIL
  list, a before/after; single-select only. `multiSelect` only for "pick any of these independent
  items" (never on a launch question or a gate).
- **`description`** of each option says what happens next in ≤ 1 line (what runs, what gets written,
  what stays 🔒) — not a restatement of the label.

### Writing the selector — how it reads
What the terminal renders:
- The question text is bold, line breaks are kept, and it is PLAIN TEXT: `**`, backticks, `_` and
  `[text](url)` show up raw. Only a bare URL is recognised — underlined
  and Ctrl+click-able.
- With a `preview`, the labels sit in a narrow column (~20 characters) and wrap, and the option
  `description` is NOT shown → labels ≤ 20 characters (`Signal Store`, `Параметри URL`). Without a
  preview the description shows in grey under the label.
- The `preview` box DOES render markdown: headings, bold, inline code, lists, `diff` fences in color.
- The Submit tab lists every question in full and warns about unanswered ones. An unanswered launch
  question = the stop option: nothing launches.

Language — literate Ukrainian, as for a colleague, not a log:
- A question is a real question with «?»: `Де зберігати стан фільтра?`, not `Підхід: стан фільтра…`.
- Short lines, one thought each; no `·`-chained run-on paragraphs, no `Чому:` / `Інакше:` labels —
  write `У плані — …` / `Через URL …, але …`.
- No brackets in the prose: not `(як у плані)`, `(демо …)`, `(рекомендовано)` — rewrite as a
  sentence or drop. «Ялинки» only around a real quote or a UI label (`кнопка «Скинути фільтр»`).
- Say each fact once per call: what the question says, the option and its preview do not repeat.
- Plain words over jargon in the prose: `затвердити`, not `approve`; `додає 5 вимог · змінює 1`,
  not `ADDS 5 · MODIFIES 1`; `скласти план заново`, not `переплан`; `поділитися посиланням`, not
  `пошарити`. Identifiers, file names, commands and unit / verify stay as they are.
- `Рекомендую` marks the recommended option — first word of its description (or of its preview).
- Labels start with a verb or name the choice: `Затвердити → /dev-specs`, `Порожня таблиця`,
  `Поки що зупинитися`. A launch label needs the command, not the KEY (the KEY is in the question):
  `Затвердити → /dev-specs`; the guard checks the KEY only when the label names one.
- Description = what happens next, one sentence: `Запишу рішення й одразу напишу RED-спеки`.
- Words for the blocks: `Готово` (done) · `Зверни увагу` (open items, caveats) · `Рішення n з m`
  (disputes).

### Markup — where it works and where it does not
- **Question text: none.** No `**`, backticks, `_`, `[text](url)`. File names and commands are
  written as they are (`plan.md`, `/dev-e2e`). A link only when the user would go and look, as a
  bare URL on its own line, short ones first: `Подивитися: http://localhost:4202/leads`. The Jira
  URL of the KEY is not repeated in every question — the status line already links the ticket.
- **Colors come ONLY from the dots.** In the selector: 🟢 готово · 🟠 увага (відкрите, наступна фаза
  успадкує) · 🔴 помилка / FAIL · 🔵 примітка · 🟤 пропущено з причиною. One dot per line, at its start.
- **`preview`: markdown.** Links go here as `[text](url)` — they render as text:
````
### Рекомендую — так у плані            ← first line: what choosing this means
**Файл:** `leads.store.ts`

```diff
+ filter = signal<LeadFilter>(DEFAULT)
- filter$ = new BehaviorSubject(null)
```

- **Адреса:** `/leads`
- **Після F5:** фільтр скидається

[Відкрити сторінку](http://localhost:4202/leads)
````
A code change → a `diff` fence; a commit message → a plain fence; a PASS/FAIL list → a list with
dots; a link to look at the thing → the last line. Bold only for the field names, as above.

### Other (free text) and notes
Free text answers nothing — it is an instruction or a question, not an answer. So:
- free text → never an approval, never a launch (the guard refuses it unless the text is nothing but
  a bare `/dev-<skill> <KEY>` — the same as typing the command). Record
  `… line "note: <token> gate: Other — <short>"`, do what it says if it is within this phase (answer a
  question, change the artifact), then **present the same selector again**, updated. Something outside
  the phase (another ticket, a commit, Jira) → say so in the re-presented question, do not do it;
- a note attached to a picked option (`annotations`) amends that option («зроби один коміт» on
  `Так, комітити`): apply it, write it in the `note:` line, then act on the option. A note that
  contradicts the option → treat as free text.

### After the answer, in the SAME turn
1. **Record.** A launch / approve option → `bash .claude/scripts/state-log.sh <KEY> approve <token>`
   (ship / merge: `--next-round`, before the action). Any other option, a dispute answered against the
   recommendation, free text → `… line "note: <token> gate: <header> — <label or text>"`; the gate stays
   🔒. Exception: report-back's `Не завантажувати` → `… line "report-back skipped (upload declined): <ISO>"`
   (a decided outcome — `/dev-merge` must not approve it for the user).
   **Loop-back options** (`rules/state-machine.md` § The state machine): a launch option approves the
   gate, EXCEPT the loop-backs at the implement gate (`Повернути → /dev-implement`), the review gate
   (`Виправити → /dev-implement`, `Ще один раунд`) and verify-PASS's `Доробити → /dev-implement` — those record `note: <token> gate: <label>` and
   launch, the gate stays 🔒 and the next round writes a new `done`. At the verify gate
   `Виправити → /dev-implement` DOES approve: the FAIL verdict is what was judged.
2. **Act.** A changed artifact (§ 4 «Answers that change the artifact») or free text → apply it,
   present the selector again. An option without a command (`Перевірити ще раз`, `Змінити — напишу
   що`) → do it, present again. A launch option → call `Skill` with exactly that skill and args, right
   away; the next phase owns the turn and ends with its own selector. The stop option → **STOP**.
   `Обговорити` is not an invitation to answer in prose: present the same call again with that question
   rewritten — one concrete example instead of the rule, what each option changes for the user, and who
   decides when it is not the developer's call — so the next answer is a pick again.
3. **Say nothing more** — the report was in the question; at most one closing line
   (`Зупинено · ▸ Next: /dev-e2e <KEY>`).
4. `Esc` / no answer → record nothing, the gate stays 🔒, STOP.

`phase-launch-guard.sh` is fail-closed — one pick, one launch; a refused call means present the
selector.

| Gate (token) | Launch question — options, recommended first |
|---|---|
| research 🔒? — a digest question | (disputes) the digest's recommended default · the alternatives it names · `Ігнорувати сигнал`; then the `Далі` question — a ticket with an open return (`history.sh show <KEY> --brief`) offers `Розібрати повернення → /dev-retro <KEY>` FIRST, `Далі → /dev-workspace` second (`skills/dev-research/SKILL.md`) |
| research 🔒? — `NEEDS-DECISION` | one option per unreleased branch (description: in `dev`? · commits · last commit), the ≤3 most recent, + `Нова гілка від origin/main`; more branches → named in the question, chosen via `Other`. Never auto-pick. Then the `Далі` question |
| plan | `Затвердити → /dev-specs` (0 unit scenarios: `→ /dev-implement`) · `Змінити план` · `Скласти план заново` · `Поки що зупинитися` |
| certify | `Затвердити → /dev-implement` · `Переписати специ` · `Перенести сценарій у verify` · `Поки що зупинитися` |
| implement (scope) | `Усе за планом → /dev-review` · `Повернути → /dev-implement` · `Прийняти й оновити план` · `Поки що зупинитися` |
| review | 0 confirmed blocking and no fix picked in a dispute → `Прийняти → /dev-e2e` first; `Виправити → /dev-implement` is first only when blocking > 0 or a dispute answer picked a fix · `Ще один раунд` · `Поки що зупинитися`; «обговорити» = a dispute question or `Other` |
| verify — PASS | `Прийняти → /dev-push --push` · `Перевірити ще раз` (visual ticket: `Пройти разом (--annotate)`) · `Доробити → /dev-implement` · `Поки що зупинитися` |
| verify — FAIL | `Виправити → /dev-implement` · `Перевірити ще раз` · `Вердикт хибний` · `Поки що зупинитися` |
| ship — Q1 Commit | `Так, комітити` · `Змінити повідомлення` · `Змінити групування`; `preview` = the commit message(s), the e2e repo's `ISTL-NNNN: …` commit as its own block |
| ship — Q2 Push + PR (only with `--push`, same call) | `Push + відкрити PR → dev` · `Тільки коміт, без push`; after the push the closing `Далі` call: `Далі → /dev-impact` · `Поки що зупинитися` |
| report-back | `Завантажити в Jira` · `Відредагувати перед завантаженням` · `Не завантажувати`; then the closing `Далі` call: `Далі → /dev-merge` (CI green) · `Поки що зупинитися` |
| merge — clean / lock-auto | `Merge → dev` · `Стоп, не мержити`; when the ticket has an e2e branch with commits, a `PR тестів` question (Q2) after it in the same call: `Відкрити PR з тестами після мержу` · `Поки що не відкривати` (`skills/dev-merge/SKILL.md` step 3b); after the push the closing `Далі` call: `Далі → /dev-retro` · `Без ретро → /dev-spec-sync` · `Поки що зупинитися` |
| merge — conflicts (exit 3) | `Автор ребейзить на origin/main` — offered ONLY while no commit of the branch is in `dev` yet (a re-merged branch gets a fix commit on the same branch, never a rebase: `skills/dev-merge/SKILL.md`) · `Розв'язати разом (--take-*/--resolve)` · `Стоп` |
| merge — red merged tree (exit 4, worktree kept) | `Виправити в merge-коміті` · `Стоп — лишити merge worktree` · `Скасувати merge (--abandon)`; the failing specs IN the question |
| merge — deps failed (exit 5, worktree kept) | `Виправити npm → --push --continue` · `Стоп — лишити merge worktree` · `Скасувати merge (--abandon)`; the `npm ci` error IN the question |
| spec-sync — diff | `Застосувати diff у spec.md` · `Не застосовувати` · `Застосувати, лишити work/ і worktree` |
| retro — session (step 11) | (disputes, `header: Урок`) per proposed lesson: `Прийняти урок` · `Тільки в brief` · `Без уроку` · `Обговорити`, the exact change in `preview`; then `Записати → /dev-spec-sync` · `Записати й зупинитися` · `Поки що зупинитися`; no transcripts (`сесій 0`) → `Пропустити ретро → /dev-spec-sync` first, writing `retro skipped (no transcripts)` — `skills/dev-retro/SKILL.md` § Session |
| retro — return | (disputes, `header: Урок`) per proposed lesson: `Прийняти урок` · `Тільки в brief` · `Без уроку` · `Обговорити`, the exact change in `preview`; then `Записати → /dev-<next> <KEY>` (the fix round's next phase) · `Записати й зупинитися` · `Поки що зупинитися` — `skills/dev-retro/SKILL.md` |
| e2e heal STALE (a ticket's new and changed tests go through the verify gate, then QA's PR review) | `Застосувати правку локатора` · `Ні — це REGRESSION` |
| ungated end (workspace, research without signals) | `Далі → /dev-<next>` · `Поки що зупинитися` |

Text outside the selector (an ad-hoc command's report) follows `CLAUDE.md § Output style`.

## `state.md` — written only by `state-log.sh`
`bash .claude/scripts/state-log.sh <KEY> start | begin <token> | line "<text>" | approve <token> [--if-pending | --next-round |
--at <ISO>] | status [token]` is the ONLY writer; it refuses any line outside the grammar and prints the
accepted forms. Frozen tokens: `research · analyze · workspace · plan · certify · implement · verify ·
review · ship · report-back · merge · retro`. The full grammar, round semantics (ship / merge: the gate precedes
the `done`; a loop-back closes every later round) and the per-phase table: `rules/state-machine.md`.
