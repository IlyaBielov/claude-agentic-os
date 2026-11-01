---
name: dev-retro
description: The Agentic OS learning from its own work, outside the flow. A RETURN — a bug QA or a teammate reported after we shipped — `<KEY> <what came back>` · `<KEY> --return` · `<slack link | text>` · `--scan` finds the earliest step that could have caught it; `--stats` is the weekly review of hours and rounds per ticket (phase-times.sh, history.sh stats); `<KEY>` alone is an ad-hoc session retro. A lesson may only remove or replace something — never add a check; the human approves each one at a gate. Invoke explicitly as /dev-retro; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<KEY> | <KEY> <slack link | jira link | text> | <KEY> --return | <slack link | text> | --scan [--days N] | --stats"
---

# /dev-retro — why did it come back, what does the system drop  🔒 GATE

Runs in the MAIN loop: it reads Slack (the MCP does not reach subagents), spawns `retro` and holds the gate.
Follow `.claude/rules/flow-phase-report.md` (resident): one selector per end, no report text outside it.

The ledger is `.claude/history/` (format: its `README.md`; the only writer is `scripts/close/history.sh`).
`/dev-close` and `/dev-sweep` archive `work/<KEY>/` there before they delete it, so the plan, the QA cases,
review / verify evidence and every gate decision of a shipped round survive the teardown.

## The lesson rule (2026-11-01, ISTL-7895)
Every lesson the OS ever took ADDED something — a check, a critic, a ledger — until 4 small fixes took 2 days,
5 review rounds and ~130 agents, while 10 of 11 returns came from understanding the ticket wrong and the FE↔BE
contract. So: **a lesson may only remove or replace** — delete a step, a paragraph, a check, or swap one for a
cheaper one that covers the same escape. A lesson that adds a new check, gate, agent or paragraph is never
offered, whatever it would catch; the retro agent re-proposes it as a replacement or drops it. The measure is
the weekly review (§ Stats): hours and rounds per ticket must fall.

**Why the gate.** A lesson changes what every later ticket pays for, and the system never rewrites its own
rules unasked (CLAUDE.md § Four load-bearing rules 1). The agent proposes; the human approves each lesson; only
then does the main loop edit a system file.

## Modes
- **`<KEY> <input>`** — a RETURN. `input` is what came back: a Slack permalink, a Jira comment link, or the words
  the user was sent («в лічку написали, що …»). § 1–4.
- **`<KEY> --return`** — a return with no input: § 1b finds it.
- **`<slack link | text>` without a KEY** — a report that names no ticket: § 0 matches it to a shipped ticket.
- **`--scan [--days 45]`** — sweep every shipped ticket for returns nobody filed yet (§ Scan).
- **`--stats`** — the weekly review (§ Stats). No gate.
- **`<KEY>`** — an ad-hoc session retro (§ Session): after a painful run, on demand only.

## Stats — `--stats` (weekly)
One parallel message: `bash .claude/scripts/close/history.sh stats` ∥ `bash .claude/scripts/ticket/phase-times.sh <KEY>`
for each ticket with a live `work/<KEY>/` (archived rounds: `state.md` in `history/<KEY>/r<N>/` — `history.sh stats`
already counts their rounds). Print a short report (CLAUDE.md § Output style): per ticket — lane, hours of work vs
waiting, review rounds, fix rounds, returns; over the time ceilings (S 1 h, M half a day) → `🟠` with the phase that
ate it; then the returns by step and **«Де болить Agentic OS»** — the system files retros named, costliest first.
End with at most 3 removal candidates: a step, agent or check whose cost shows in the numbers and that caught
nothing. They are proposals; removing one is a lesson, through `/dev-retro <KEY>` or the person's word.

## 0 — No KEY: whose ticket is this?
Read the message (`slack_read_thread` for a permalink — the report is usually the parent plus 1–3 replies).
`bash .claude/scripts/close/history.sh candidates --days 60` lists shipped tickets (live `work/` and archived) with
PR, merge date and title. Match by: a KEY or PR number in the thread · the route / screen / feature words against
titles · the timing (the report after the merge). ONE selector (`header: "Тікет"`): ≤3 candidates, best first,
each description = why it matches; plus `Не з наших тікетів` (→ STOP, record nothing). Free text naming a KEY =
that KEY.

## 1 — The return(s)
1a. **Record what came in.** `bash .claude/scripts/close/history.sh show <KEY>`. Then file each NEW report:
   ```bash
   bash .claude/scripts/close/history.sh return <KEY> --source dm|slack|jira|user --by "<who>" --at <ISO> \
     --link <permalink> --text "<what is wrong, one line, a short quote in the original language>"
   ```
   `--text` is observable behavior (expected vs actual), not a diagnosis. A live shipped `work/<KEY>/` is archived
   by this call first — the snapshot of what shipped must precede the fix.
1b. **`--return` with no input and no `open` return** → look, in ONE message: `history.sh scan-jira --key <KEY>` ∥
   `slack_search_public_and_private` `query: "<KEY>"` and `query: "<2–4 distinctive title words>"` (`after:` the
   round's merge or ship date, `limit: 20`, `sort: "timestamp"`). Keep hits by a human, after the ship, describing
   wrong behavior. Ask which are returns (`header: "Повернення"`, `multiSelect: true`, one option per hit — label
   `<who> · <date>`, description the gist) and file the picked ones. Nothing found → ask the user to paste what
   came back, and STOP if they do not.

## 2 — The retro agent
Next file: `bash .claude/scripts/close/history.sh next-retro <KEY>`. Spawn `retro` (opus) with:

"KEY <KEY>. mode: return. Retro file: <path>. Returns: <each open R — id · source · who · date · text · link · the
quote you read>. Archived round(s): `.claude/history/<KEY>/r<N>/` — start with `round.md`. FE repo: <`fe_repo` from
lib/ws.sh>; GitHub repo <gh-repo cache>; PR #<pr> · branch <branch> · merged into dev <dev_sha>. <When
work/<KEY>/ticket.md is newer than the round: the ticket NOW is `.claude/work/<KEY>/ticket.md`.> Lessons so far:
`.claude/history/lessons.md`. Earlier retros of this KEY: <paths | none>. Write the retro file and return your
≤12-line summary."

Read back only its summary — the file is the artifact.

## 3 — 🔒 GATE (one `AskUserQuestion` call, `rules/flow-phase-report.md § 1`)
- **One question per proposed lesson** (≤3, the rest named in the launch question), `header: "Урок"`. `question`:
  what slipped and at which step, the evidence in one line, the lesson — ≤400 characters. `preview`: the exact
  change — the deletion or replacement `diff` of the target file and its `−<n> B`. Options: `Прийняти урок` ·
  `Без уроку` · `Обговорити`. A proposal that adds a check or text without removing at least as much is not
  offered (§ The lesson rule).
- **The launch question, last**, `header: "Ретро"`, ≤900 characters: `<KEY> · Ретро <n>` · Готово (verdict ours /
  not ours / mixed · the step it escaped · the QA case the fix must add to `qa-cases.md`) · Зверни увагу (low
  confidence) · the question. Options:
  - `Записати → /dev-<next> <KEY>` — no work dir, or nothing after the archive → `/dev-research`; a `research done`
    after it → `/dev-plan`. A `not-ours` verdict with nothing to fix → `Записати й зупинитися` first.
  - `Записати й зупинитися` · `Поки що зупинитися` (records nothing, the returns stay `open`).

## 4 — After the answer, in the SAME turn
1. **Lessons.** Each `Прийняти урок`: `history.sh lessons add --class <c> --scope <scope> --from "<KEY> retro-<n>"
   --lesson "<line>" --change "consolidate · <file> — what was removed or replaced · −<n> B" --status proposed`, then
   apply the diff exactly as previewed, the story under `## L-<nnn>` in `.claude/rationale/<basename of the target>.md`
   (created when missing), then `history.sh lessons set <L-nnn> applied`. A `hook` change is added `--status
   proposed` and NOT applied — the person's typed «онови хук …» applies it. `Без уроку` → `lessons add … --status
   rejected`. `Обговорити` / free text → answer, re-present the gate.
2. **Returns.** `history.sh mark <KEY> <R…> retro-<n>` (verdict `not-ours` → `not-ours`).
3. **The fix round inherits it.** When `work/<KEY>/` exists: `state-log.sh <KEY> line "note: retro gate: retro-<n> ·
   <ours|not-ours> · уроки <L-… | немає>"` and append the missed QA case to `user-context` (`printf '%s\n' "### <ISO> —
   retro-<n>" "<the case>" | bash .claude/scripts/jira/research-write.sh <KEY> user-context --append`), so `/dev-plan`'s
   qa-cases agent writes it.
4. A system file edited → `bash .claude/scripts/health/system-doctor.sh` once; a 🔴 or 🟠 it reports is fixed before
   the launch. A hook or `settings.local.json` edited → also `bash .claude/scripts/health/hooks-contract-test.sh`.
5. Launch per the pick, or STOP with one line.

## Session — `/dev-retro <KEY>` (ad hoc)
1. `bash .claude/scripts/close/session-trace.sh <KEY> --out <work/<KEY>/session-trace.md | <scratchpad>/session-trace-<KEY>.md>`
   ∥ `history.sh next-retro <KEY>` ∥ `history.sh show <KEY> --brief`. `сесій 0` → say so and STOP (a retro from
   `state.md` alone guesses). No `begin` / `done` / `approve` lines — only `note: retro gate: …`.
2. Spawn `retro` (opus): "KEY <KEY>. mode: session. Retro file: <path>. Round: <live | r<N>>. Trace: <path> — read
   it whole first. Work dir: <path>. Lessons so far: `.claude/history/lessons.md`. <What the user said about this
   run.> Write the retro file and return your ≤12-line summary."
3. The gate and § 4 as above (`--class` = `system tech business decision`; `header: "Ретро"`, `<KEY> · Ретро сесії`,
   options `Записати й зупинитися` · `Поки що зупинитися`).

## Scan — `--scan [--days 45]`
1. One message: `history.sh scan-jira --days <n>` ∥ `history.sh candidates --days <n>` ∥ Slack: `query: "<KEY>"` per
   candidate (the 10 most recently merged, `after:` its ship date) + `query: "баг after:<date>"`, `query: "bug
   after:<date>"`, `limit: 20`, `sort: "timestamp"`. Bots and my own messages dropped.
2. Match each hit to a candidate (as in § 0); unmatched bug-word hits are dropped.
3. ONE selector, `multiSelect: true`, one question per ticket with hits (≤3), options = the hits. Then the launch
   question: `Розібрати <KEY> → /dev-retro <KEY> --return` · `Тільки записати` · `Поки що зупинитися`. File every
   picked hit (`history.sh return`) before launching.

## Reliability rules
- ⛔ Never edit a rule / agent / skill / script for a lesson the human did not approve in THIS gate; never add a check.
- ⛔ Never fix the bug here — the fix is the ticket's next round through the normal phases.
- ⛔ `history/` is written only by `history.sh` (and the retro file by the agent); never hand-edit `returns.md` or
  `lessons.md`.
- `scan-jira` or Slack unavailable → say which source was not checked.
