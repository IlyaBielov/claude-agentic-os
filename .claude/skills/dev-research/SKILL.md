---
name: dev-research
description: Step 1 of 6 — parse ONE Jira ticket into the per-ticket cache and judge it. Runs the fetch/attachment/git scripts itself in one parallel Bash call, then fans out three agents at once (jira-ticket judges the body · jira-captions reads the mockups · jira-related judges the neighbourhood) while the main loop sweeps Slack and writes its own verdicts; then puts the ticket's worktree and dev server up. Takes a Jira URL or a bare key, plus optional free-text context that steers the judgment and persists for later sessions. Resuming an untouched ticket costs one freshness probe and no agents. Invoke explicitly as /dev-research <link|KEY> [context]; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<jira-link | KEY> [free-text context…] [--refresh | --cached]"
---

# /dev-research — step 1 of 6

A launcher: the contract of every pass — the cache, the writers, the passes A–D — is in
`skills/dev-research/procedure.md` (read the section a step names; `pass-a.md`, `returning.md`, `slack-sweep.md`,
`worktree.md` beside it as before). `rules/flow-phase-report.md` binds. This step owns ticket-key normalization
(`jira-key.sh`). `ticket.md` and the screenshots never enter the main context; `research.md` is written ONLY by
`research-write.sh` / `jira-verdict.sh`. Runs in the MAIN context (it spawns the agents, sweeps Slack, holds the gate).

**Trigger and input** (procedure.md § Arguments): a Jira link or a bare key → `KEY=$(bash
.claude/scripts/jira/jira-key.sh "<first token>")` (a link from another Jira host is refused — say so); then free-text
context (persisted to `user-context` BEFORE the spawn, § A2); flags `--refresh` · `--cached`.

**State check + Pass A — ONE Bash call, 0 tokens** (procedure.md § A3, verbatim there): `state-log.sh <KEY> start` ·
`begin research` · `git-context.sh <KEY>` ∥ `claude-reseed.sh --no-fetch` ∥ `jira-fetch.sh <KEY> --if-changed` +
`jira-attachments.sh <KEY>` · the pending-caption and related-key counts · `bash .claude/scripts/close/history.sh show <KEY>
--brief`. Its `parse-mode:` (`CACHED` · `DELTA` · `FULL` · `UNVERIFIED`) and counts size the fan-out; a returning
ticket → `returning.md` (§ A4).

**Pass B — ONE message** (procedure.md § Pass B): the B0 fast path decides whether any agent runs; else `jira-ticket`
(always) ∥ the Slack sweep (yours — `slack-sweep.md`) ∥ `jira-captions` (a caption pending) ∥ `jira-related` (≥ 3
related keys).

**Pass C — while they run** (procedure.md § Pass C): `bash .claude/scripts/jira/jira-ctx-changed.sh <KEY>` names what
to rewrite; your `git` and `slack` verdicts through `jira-verdict.sh`.

**Pass D** (procedure.md § Pass D, in order): the digest VERBATIM → `research-write.sh <KEY> digest` · your `overall` verdict · `bash .claude/scripts/jira/research-report.sh <KEY>` pasted
verbatim under `━━ <KEY> · <title> — parse <mode>` · its `▲` stderr obeyed · `jira-ctx-changed.sh <KEY> --stamp` LAST ·
`state-log.sh <KEY> line "research done[ (no gate)]: <ISO> · agents:<n>"` BEFORE any selector.

**Two people, two answers** (procedure.md § C2): a contradiction between two people about what the user gets is
never settled at research — not by the newer date, not by a source that calls one of them «the decision». Name both
(who · when · what) in the `overall` verdict; the planner carries it into `### Open questions` and the plan gate asks it.

**🔒 Gate — only when there is something to ask** (procedure.md § D7): the digest says `gate: NEEDED` or `git.md`
says `decision: NEEDS-DECISION` → ONE `AskUserQuestion` (≤ 4 questions, no `Далі` in it; the branch question per
`worktree.md` § The branch question — never auto-picked). Answers → a `note:` each, then `state-log.sh <KEY> approve
research`; `Esc` → STOP.

**Worktree + serve** (procedure.md § D8): `bash .claude/scripts/ticket/worktree-setup.sh <KEY> <slug>` (`timeout:
600000`) then `bash .claude/scripts/ticket/worktree-serve.sh <KEY>`; `NEEDS-DECISION` / `REFUSED` / `ERROR:` → STOP and ask.

**`Далі` + STOP** (procedure.md § D9): ONE `AskUserQuestion` — `Готово`, `Зверни увагу`, the branch and
`http://localhost:<port>`; `Далі → /dev-plan` · `Поки що зупинитися` (a return: `Розібрати повернення → /dev-retro
<KEY> --return` first; an unclosed merged round: `Спершу закрити раунд → /dev-close <KEY>` in place of `/dev-plan`).
