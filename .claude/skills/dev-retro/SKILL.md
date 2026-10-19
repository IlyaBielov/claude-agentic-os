---
name: dev-retro
description: After the merge (Retro, outside the six steps) — the Agentic OS learning from its own work. `/dev-retro <KEY>` after the merge analyzes how we worked on the ticket — the friction timeline of every session's transcript (session-trace.sh) plus the work dir — and the `retro` agent classifies each mistake or decision that cost time or accuracy as system / tech / business / decision and names the Agentic OS file behind each system one; the human approves at most one lesson per friction at a gate. The same command analyzes a RETURN — a bug QA or a teammate reported after we shipped — `<KEY> <what came back>` · `<KEY> --return` · `<slack link | text>` · `--scan` · `--stats` (where the OS hurts, across tickets). Invoke explicitly as /dev-retro; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<KEY> | <KEY> <slack link | jira link | text> | <KEY> --return | <slack link | text> | --scan [--days N] | --stats"
---

# /dev-retro — after the merge (Retro): how did we work, why did it come back, what does the system learn  🔒 GATE

Retro follows `/dev-merge`; `/dev-spec-sync` follows it and tears the caches down —
so the retro runs while `work/<KEY>/` and the session transcripts are still fresh. Runs in the MAIN loop:
it reads Slack (the MCP does not reach subagents), spawns `retro` and holds the gate. Follow
`.claude/rules/phase-report.md` (resident): one selector per end, no report text outside it.

The ledger is `.claude/history/` (format: its `README.md`; the only writer is `scripts/history.sh`).
`/dev-spec-sync` and `/dev-ticket-close` archive `work/<KEY>/` there before they delete it, so the plan,
scenarios, verify/review evidence and every gate decision of a shipped round survive the teardown.

**Why the gate.** A lesson becomes a rule every later ticket pays for, and the system must never
rewrite its own rules unasked (CLAUDE.md § Four load-bearing rules 1 — gates belong to the person). The agent proposes; the human
approves each lesson; only then does the main loop edit a system file.

## Modes
- **`<KEY>`** — the SESSION retro (§ Session). In the flow it is launched from `/dev-merge`'s
  closing selector; ad hoc it runs on any ticket with transcripts — mid-flow after a painful phase, or on
  an archived round (`work/<KEY>/` gone → `history/<KEY>/r<N>/`).
- **`<KEY> <input>`** — a RETURN. `input` is what came back: a Slack permalink, a Jira comment link, or
  the words the user was sent («в лічку написали, що …»). Steps 1–4 below.
- **`<KEY> --return`** — a return with no input: step 1b finds it.
- **`<slack link | text>` without a KEY** — a report that names no ticket («після релізу фільтр не
  скидається»): step 0 matches it to a shipped ticket, then the return mode.
- **`--scan [--days 45]`** — sweep every shipped ticket for returns nobody filed yet (§ Scan).
- **`--stats`** — `bash .claude/scripts/history.sh stats`, printed as a short report (CLAUDE.md
  § Output style): returns, escapes by step, session frictions by class and **«Де болить Agentic OS»** —
  the system files session retros named, costliest first, with their tickets. No gate.

## Session — `/dev-retro <KEY>`

What the user gets: the ticket's run as it really went — where time and accuracy were lost, why, and
which of it is the Agentic OS's own fault, by file. What the system gets: at most one approved lesson
per friction.

**S0 — First action** (`rules/phase-report.md § 2`), only when `work/<KEY>/state.md`
exists: `state-log.sh <KEY> start` (first phase command for this KEY in the session) ·
`state-log.sh <KEY> approve merge --if-pending` · `state-log.sh <KEY> begin retro`. No work dir (already
synced) → the round is the latest `history/<KEY>/r<N>/`, nothing is written to a state.md. Mid-flow
(no `merge done:` line yet) the retro is ad hoc: no `begin` / `done` / `approve` — the board must stay on
the phase in flight, not jump to Retro — only `note: retro gate: …` lines, as a return retro writes.

**S1 — The trace**, one Bash call:
```bash
bash .claude/scripts/session-trace.sh <KEY> --out <work/<KEY>/session-trace.md | <scratchpad>/session-trace-<KEY>.md>
bash .claude/scripts/history.sh next-retro <KEY>; bash .claude/scripts/history.sh show <KEY> --brief
```
`сесій 0` (transcripts pruned, or the run predates them) → say so in the launch question and offer
`Пропустити ретро → /dev-spec-sync` first — its pick writes `state-log.sh <KEY> line "retro skipped (no
transcripts): <ISO>"` before it launches: a retro from `state.md` alone guesses, and a guessed lesson
costs more than none. An `open` return in `show --brief` → name it in the launch question
(`/dev-retro <KEY> --return` analyzes it — a different question from this one).

**S2 — The agent.** Spawn `retro` (opus):

"KEY <KEY>. mode: session. Retro file: <path>. Round: <live | r<N>>. Trace: <session-trace path> — read it
whole first. Work dir: <`.claude/work/<KEY>/` | `.claude/history/<KEY>/r<N>/`>. FE repo: <`fe_repo` from
lib/ws.sh>. Lessons so far: `.claude/history/lessons.md`. Earlier retros of this KEY: <paths | none>.
<Anything the user said about this run in this session — their words.> Write the retro file and return
your ≤12-line summary."

Read back only the summary — the file is the artifact. Then `state-log.sh <KEY> line "retro done: <ISO> · agents:1"`
(live work dir after the merge only), BEFORE the selector.

**S3 — 🔒 GATE** (one `AskUserQuestion` call, `rules/phase-report.md § 1`):
- **One question per proposed lesson** (≤3, costliest first; a recurring area outranks a one-off;
  the rest named in the launch question), `header: "Урок"`. `question`: what happened and what it cost,
  the class and the OS file, the lesson — ≤400 characters, plain text. `preview`: the exact change (a
  `diff` fence of the target file's lines; for `brief` the line the planner will see; for `consolidate`
  the deletion `diff` and `−<n> B`). Options: `Прийняти урок` · `Тільки в brief` (only when the proposal
  edits a file with a prose line) · `Без уроку` · `Обговорити`. The question names the cause type
  (`gap` / `adherence` / `bug`): an `adherence` lesson that ADDS a paragraph is not offered — the retro
  agent re-proposes it as a salience move, a check or a `consolidate` (`agents/retro.md` § Lesson hygiene).
  **No net growth** (2026-10-17, user — the OS was rebuilt because retros only ever added rules): a
  lesson that adds instruction text to an agent, skill or rule carries, in the same `preview`, the lines
  it removes from that file or another — at least as many bytes as it adds. A lesson that cannot name
  what it replaces is offered only as a script check or a `consolidate`.
- **The launch question, last**, `header: "Ретро"`, ≤900 characters: `<KEY> · Ретро сесії` · Готово
  (робота · чекання · втрачено ~n хв; тертя за класом: system a · tech b · business c · decision d; the
  top OS file) · Зверни увагу (a recurring area and its KEYs; a `hook` lesson — hooks change only on the
  user's own typed words; low confidence) · the question. Options:
  - `Записати → /dev-spec-sync` — when `merge done` is in state.md and `spec-sync done` is not;
    mid-flow (ad hoc) → `Записати й зупинитися` first and no command;
  - `Записати й зупинитися` · `Поки що зупинитися` (records nothing, the gate stays 🔒).

**S4 — After the answer, in the SAME turn**: lessons exactly as § 4.1 below (`--class` = the friction's
class: `system tech business decision`); a `hook` lesson is added `--status proposed` and NOT applied —
say in the closing line that the user's typed «онови хук <name> …» applies it. Then
`state-log.sh <KEY> approve retro` on `Записати …` (live work dir after the merge only; mid-flow a `note:`), § 4.4, and launch per the pick.

**Skipping the retro** is a decision, never a silence: `/dev-merge`'s `Без ретро → /dev-spec-sync` writes
`state-log.sh <KEY> line "retro skipped (declined): <ISO>"` before it launches.

## 0 — No KEY: whose ticket is this?
Read the message (`slack_read_thread` for a permalink — the report is usually the parent plus 1–3
replies). `bash .claude/scripts/history.sh candidates --days 60` lists shipped tickets (live `work/` and
archived) with PR, merge date, capabilities and title. Match by: a KEY or PR number in the thread · the
route / screen / feature words against titles and capabilities · the timing (the report after the merge).
Ask ONE selector (`header: "Тікет"`): ≤3 candidates, best first, each description = why it matches;
plus `Не з наших тікетів` (→ STOP, record nothing: a bug no shipped ticket of ours touched is not a
return — say so in one line). Free text naming a KEY = that KEY.

## 1 — The return(s) — modes `<KEY> <input>` and `<KEY> --return`
1a. **Record what came in.** `bash .claude/scripts/history.sh show <KEY>`. Then file each NEW report:
   ```bash
   bash .claude/scripts/history.sh return <KEY> --source dm|slack|jira|user --by "<who>" --at <ISO> \
     --link <permalink> --text "<what is wrong, one line, a short quote in the original language>"
   ```
   `dm` = a direct message to the user, `slack` = a channel, `jira` = a comment or a Bug ticket, `user` =
   the user told you. `--text` is observable behavior (expected vs actual), not a diagnosis. A live
   shipped `work/<KEY>/` is archived by this call first — the snapshot of what shipped must precede the fix.
1b. **`--return` with no input and no `open` return** → look, in ONE message: `history.sh scan-jira --key <KEY>` ∥
   `slack_search_public_and_private` `query: "<KEY>"` and `query: "<2–4 distinctive title words>"`
   (`after:` the round's merge or ship date, `limit: 20`, `sort: "timestamp"`). Keep hits by a human,
   after the ship, describing wrong behavior. Ask which are returns (`header: "Повернення"`,
   `multiSelect: true`, one option per hit — label `<who> · <date>`, description the one-line gist) and
   file the picked ones. Nothing found and nothing picked → ask the user to paste what came back
   (free text), and STOP if they do not.

## 2 — The retro agent
Next file: `bash .claude/scripts/history.sh next-retro <KEY>`. Spawn `retro` (opus) with:

"KEY <KEY>. mode: return. Retro file: <path>. Returns: <each open R — id · source · who · date · text · link · the
quote you read>. Archived round(s): `.claude/history/<KEY>/r<N>/` — start with `round.md`. FE repo:
<`fe_repo` from lib/ws.sh>; GitHub repo <gh-repo cache>; PR #<pr> · branch <branch> · merged into dev
<dev_sha>. <When work/<KEY>/ticket.md is newer than the round: the ticket NOW is `.claude/work/<KEY>/ticket.md`.>
Lessons so far: `.claude/history/lessons.md`. Earlier retros of this KEY: <paths | none>. Write the
retro file and return your ≤12-line summary."

Read back only its summary — the file is the artifact. A summary without a `would-catch: yes` on an
escape means no lesson for that escape.

## 3 — 🔒 GATE (one `AskUserQuestion` call, `rules/phase-report.md § 1`)
- **One question per proposed lesson** (≤3; more → the 3 with the cheapest change kind, the rest named
  in the launch question), `header: "Урок"`. `question`: what slipped and at which step, the evidence in
  one line, the lesson — ≤400 characters, plain text. `preview`: the exact change (a `diff` fence of the
  target file's lines; for `brief` — the line the planner will see; for `consolidate` — the deletion
  `diff` and `−<n> B`). Options: `Прийняти урок` · `Тільки в brief` (only when the proposal edits a file
  with a prose line: keep it as a capability lesson instead) · `Без уроку` · `Обговорити`. Same
  `adherence` rule as § Session S3.
- **The launch question, last**, `header: "Ретро"`, ≤900 characters: `<KEY> · Ретро <n>` · Готово
  (verdict ours / not ours / mixed · escapes by step · the regression scenario the fix must add) · Зверни
  увагу (an escape with no lesson and why; low confidence) · the question. Options:
  - `Записати → /dev-<next> <KEY>` — next, checked IN THIS ORDER: (1) a live work dir where the last
    `merge done` of `state.md` has neither a `spec-sync done` nor a `plan done` after it → `/dev-spec-sync`:
    the shipped round's delta is synced and archived first — a fix-round plan would overwrite its
    `scenarios.md` (dev-plan refuses that pick anyway); (2) else no work dir, or nothing after the archive →
    `/dev-research`; (3) else `research done` → `/dev-plan`. A `not-ours` verdict with nothing to fix →
    `Записати й зупинитися` first.
  - `Записати й зупинитися` · `Поки що зупинитися` (records nothing, the returns stay `open`).

## 4 — After the answer, in the SAME turn
1. **Lessons.** Each `Прийняти урок`:
   `history.sh lessons add --class <c> --scope <scope> --from "<KEY> retro-<n>" --lesson "<line>" --change "<kind · file — what>[ · −<n> B]" [--cause gap|adherence|bug] --status proposed`
   (`<kind>` is one of `script hook e2e skill agent rule brief consolidate`; `--cause` = the FIRST word of the retro's `- тип:` — `adherence`, not `adherence — file:line`),
   then apply the change — Edit the target file exactly as previewed: the rule line only; the story from
   the retro goes to `.claude/rationale/<basename of the target>.md` under `## L-<nnn>` (create the file
   when missing); a `consolidate` applies the deletion diff (a `script` change: also run its
   test, e.g. `scenarios-lint.sh` on a live ticket; an `agent` change takes effect from the next session)
   — then `history.sh lessons set <L-nnn> applied`. `Тільки в brief` → the same with `--change brief`
   and no file edit. `Без уроку` → `lessons add … --status rejected` (the agent reads rejected lessons and
   does not propose them again). `Обговорити` / free text → answer, re-present the gate.
2. **Returns.** `history.sh mark <KEY> <R…> retro-<n>` (verdict `not-ours` → `not-ours`).
3. **The fix round inherits it.** When `work/<KEY>/` exists: `state-log.sh <KEY> line "note: retro gate:
   retro-<n> · <ours|not-ours> · уроки <L-… | немає>"` and append the regression scenario to
   `user-context` (`printf '%s\n' "### <ISO> — retro-<n>" "<the scenario>" | bash .claude/scripts/jira/research-write.sh <KEY> user-context --append`),
   so `/dev-plan` puts it in the delta. No work dir yet → `/dev-research` picks the retro up from history.
4. A system file edited → `bash .claude/scripts/system-doctor.sh` once (a clean run is `findings: 0`);
   a 🔴 or 🟠 it reports is fixed before the launch — a lesson that changed one copy of a fact must change
   its owner and every copy (`rules/os-internals.md` § 10, system-doctor). A hook or `settings.local.json` edited → also
   `bash .claude/scripts/hooks-contract-test.sh`, all passed.
5. Launch per the pick (`phase-launch-guard.sh`), or STOP with one line.

## Scan — `--scan [--days 45]`
1. One message: `history.sh scan-jira --days <n>` ∥ `history.sh candidates --days <n>` ∥ Slack:
   `query: "<KEY>"` per candidate (the 10 most recently merged, `after:` its ship date) + two bug-word
   searches over the window (`query: "баг after:<date>"`, `query: "bug after:<date>"`), `limit: 20`,
   `sort: "timestamp"`. Bots dropped, my own messages dropped.
2. Match each hit to a candidate (KEY / PR / feature words, as in § 0); unmatched bug-word hits are
   not ours and are dropped silently.
3. ONE selector, `multiSelect: true`, one question per ticket with hits (≤3 tickets — a call holds at most
   4 questions and the launch question is the last; more → the rest named in the launch question): options =
   the hits (`<who> · <date>`, gist). Then the launch question:
   `Розібрати <KEY> → /dev-retro <KEY> --return` for the ticket with the most picked hits · `Тільки записати` ·
   `Поки що зупинитися`. File every picked hit (`history.sh return`) before launching.

## Reliability rules
- ⛔ Never edit a rule / agent / skill / script for a lesson the human did not approve in THIS gate.
- ⛔ Never fix the bug here — the fix is the ticket's next round through the normal phases. A session
  friction is fixed only through an approved lesson — never «while we are at it».
- ⛔ `history/` is written only by `history.sh` (and the retro file by the agent); never hand-edit
  `returns.md` or `lessons.md`.
- A return is behavior someone saw, filed in their words; «здається, це через …» is the retro's job.
- `scan-jira` or Slack unavailable → say which source was not checked in the launch question; a scan
  that silently skipped Slack is not a clean scan.
