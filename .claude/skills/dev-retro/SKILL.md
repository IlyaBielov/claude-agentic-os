---
name: dev-retro
description: Returned-ticket analyzer — the Agentic OS learning from its own escapes. A bug QA or a teammate reported after we shipped (Jira reopen or comment, a Bug ticket, a Slack DM or chat message) is filed against the ticket, the `retro` agent finds the step of the 10 where it slipped through from the archived round in .claude/history/, and the human approves at most one class-level lesson per escape at a gate. Lessons flow back into the planner by capability. Modes `<KEY> [what came back]` · `<slack link | text>` (match it to a shipped ticket) · `--scan` (find returns in Jira + Slack) · `--stats`. Invoke explicitly as /dev-retro; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<KEY> [slack link | jira link | text] | <slack link | text> | --scan [--days N] | --stats"
---

# /dev-retro — why did it come back, and what does the system learn  🔒 GATE

Outside the 10 phases, like `/dev-spec-sync`. Runs in the MAIN loop: it reads Slack (the MCP does not
reach subagents), spawns `retro` and holds the gate. Follow `.claude/rules/phase-report.md` (resident):
one selector per end, no report text outside it.

The ledger is `.claude/history/` (format: its `README.md`; the only writer is `scripts/history.sh`).
`/dev-spec-sync` and `/dev-ticket-close` archive `work/<KEY>/` there before they delete it, so the plan,
scenarios, verify/review evidence and every gate decision of a shipped round survive the teardown.

**Why the gate.** A lesson becomes a rule every later ticket pays for, and the system must never
rewrite its own rules unasked (CLAUDE.md § Gates belong to the user). The agent proposes; the human
approves each lesson; only then does the main loop edit a system file.

## Modes
- **`<KEY> [input]`** — the main mode. `input` is what came back: a Slack permalink, a Jira comment link,
  or the words the user was sent («в лічку написали, що …»). No input → step 1b finds it.
- **`<slack link | text>` without a KEY** — a report that names no ticket («після релізу фільтр не
  скидається»): step 0 matches it to a shipped ticket, then the main mode.
- **`--scan [--days 45]`** — sweep every shipped ticket for returns nobody filed yet (§ Scan).
- **`--stats`** — `bash .claude/scripts/history.sh stats`, printed as a short report (CLAUDE.md
  § Output style). No gate.

## 0 — No KEY: whose ticket is this?
Read the message (`slack_read_thread` for a permalink — the report is usually the parent plus 1–3
replies). `bash .claude/scripts/history.sh candidates --days 60` lists shipped tickets (live `work/` and
archived) with PR, merge date, capabilities and title. Match by: a KEY or PR number in the thread · the
route / screen / feature words against titles and capabilities · the timing (the report after the merge).
Ask ONE selector (`header: "Тікет"`): ≤3 candidates, best first, each description = why it matches;
plus `Не з наших тікетів` (→ STOP, record nothing: a bug no shipped ticket of ours touched is not a
return — say so in one line). Free text naming a KEY = that KEY.

## 1 — The return(s)
1a. **Record what came in.** `bash .claude/scripts/history.sh show <KEY>`. Then file each NEW report:
   ```bash
   bash .claude/scripts/history.sh return <KEY> --source dm|slack|jira|user --by "<who>" --at <ISO> \
     --link <permalink> --text "<what is wrong, one line, a short quote in the original language>"
   ```
   `dm` = a direct message to the user, `slack` = a channel, `jira` = a comment or a Bug ticket, `user` =
   the user told you. `--text` is observable behavior (expected vs actual), not a diagnosis. A live
   shipped `work/<KEY>/` is archived by this call first — the snapshot of what shipped must precede the fix.
1b. **No input and no `open` return** → look, in ONE message: `history.sh scan-jira --key <KEY>` ∥
   `slack_search_public_and_private` `query: "<KEY>"` and `query: "<2–4 distinctive title words>"`
   (`after:` the round's merge or ship date, `limit: 20`, `sort: "timestamp"`). Keep hits by a human,
   after the ship, describing wrong behavior. Ask which are returns (`header: "Повернення"`,
   `multiSelect: true`, one option per hit — label `<who> · <date>`, description the one-line gist) and
   file the picked ones. Nothing found and nothing picked → ask the user to paste what came back
   (free text), and STOP if they do not.

## 2 — The retro agent
Next file: `bash .claude/scripts/history.sh next-retro <KEY>`. Spawn `retro` (opus) with:

"KEY <KEY>. Retro file: <path>. Returns: <each open R — id · source · who · date · text · link · the
quote you read>. Archived round(s): `.claude/history/<KEY>/r<N>/` — start with `round.md`. FE repo:
<`fe_repo` from lib/ws.sh>; GitHub repo <gh-repo cache>; PR #<pr> · branch <branch> · merged into dev
<dev_sha>. <When work/<KEY>/ticket.md is newer than the round: the ticket NOW is `.claude/work/<KEY>/ticket.md`.>
Lessons so far: `.claude/history/lessons.md`. Earlier retros of this KEY: <paths | none>. Write the
retro file and return your ≤12-line summary."

Read back only its summary — the file is the artifact. A summary without a `would-catch: yes` on an
escape means no lesson for that escape.

## 3 — 🔒 GATE (one `AskUserQuestion` call, `rules/phase-report.md § The selector`)
- **One question per proposed lesson** (≤3; more → the 3 with the cheapest change kind, the rest named
  in the launch question), `header: "Урок"`. `question`: what slipped and at which step, the evidence in
  one line, the lesson — ≤400 characters, plain text. `preview`: the exact change (a `diff` fence of the
  target file's lines; for `brief` — the line the planner will see). Options: `Прийняти урок` · `Тільки
  в brief` (only when the proposal edits a file: keep it as a capability lesson instead) · `Без уроку` ·
  `Обговорити`.
- **The launch question, last**, `header: "Ретро"`, ≤900 characters: `<KEY> · Ретро <n>` · Готово
  (verdict ours / not ours / mixed · escapes by step · the regression scenario the fix must add) · Зверни
  увагу (an escape with no lesson and why; low confidence) · the question. Options:
  - `Записати → /dev-<next> <KEY>` — next = the fix round's next phase from `work/<KEY>/state.md`
    (no work dir or nothing after the archive → `/dev-research`; research done → `/dev-workspace`;
    workspace done → `/dev-plan`). A `not-ours` verdict with nothing to fix → `Записати й зупинитися` first.
  - `Записати й зупинитися` · `Поки що зупинитися` (records nothing, the returns stay `open`).

## 4 — After the answer, in the SAME turn
1. **Lessons.** Each `Прийняти урок`:
   `history.sh lessons add --class <c> --scope <scope> --from "<KEY> retro-<n>" --lesson "<line>" --change "<kind · file — what>" --status proposed`,
   then apply the change — Edit the target file exactly as previewed (a `script` change: also run its
   test, e.g. `scenarios-lint.sh` on a live ticket; an `agent` change takes effect from the next session)
   — then `history.sh lessons set <L-nnn> applied`. `Тільки в brief` → the same with `--change brief`
   and no file edit. `Без уроку` → `lessons add … --status rejected` (the agent reads rejected lessons and
   does not propose them again). `Обговорити` / free text → answer, re-present the gate.
2. **Returns.** `history.sh mark <KEY> <R…> retro-<n>` (verdict `not-ours` → `not-ours`).
3. **The fix round inherits it.** When `work/<KEY>/` exists: `state-log.sh <KEY> line "note: retro gate:
   retro-<n> · <ours|not-ours> · уроки <L-… | немає>"` and append the regression scenario to
   `user-context` (`printf '%s\n' "### <ISO> — retro-<n>" "<the scenario>" | bash .claude/scripts/jira/research-write.sh <KEY> user-context --append`),
   so `/dev-plan` puts it in the delta. No work dir yet → `/dev-research` picks the retro up from history.
4. A system file edited → `bash .claude/scripts/system-doctor.sh` once; a 🔴 it reports is fixed before
   the launch.
5. Launch per the pick (`phase-launch-guard.sh`), or STOP with one line.

## Scan — `--scan [--days 45]`
1. One message: `history.sh scan-jira --days <n>` ∥ `history.sh candidates --days <n>` ∥ Slack:
   `query: "<KEY>"` per candidate (the 10 most recently merged, `after:` its ship date) + two bug-word
   searches over the window (`query: "баг after:<date>"`, `query: "bug after:<date>"`), `limit: 20`,
   `sort: "timestamp"`. Bots dropped, my own messages dropped.
2. Match each hit to a candidate (KEY / PR / feature words, as in § 0); unmatched bug-word hits are
   not ours and are dropped silently.
3. ONE selector, `multiSelect: true`, one question per ticket with hits (≤4 tickets; more → the rest
   named in the last question): options = the hits (`<who> · <date>`, gist). Then the launch question:
   `Розібрати <KEY> → /dev-retro <KEY>` for the ticket with the most picked hits · `Тільки записати` ·
   `Поки що зупинитися`. File every picked hit (`history.sh return`) before launching.

## Reliability rules
- ⛔ Never edit a rule / agent / skill / script for a lesson the human did not approve in THIS gate.
- ⛔ Never fix the bug here — the fix is the ticket's next round through the normal phases.
- ⛔ `history/` is written only by `history.sh` (and the retro file by the agent); never hand-edit
  `returns.md` or `lessons.md`.
- A return is behavior someone saw, filed in their words; «здається, це через …» is the retro's job.
- `scan-jira` or Slack unavailable → say which source was not checked in the launch question; a scan
  that silently skipped Slack is not a clean scan.
