---
name: dev-research
description: Step 1 of 6 — parse ONE Jira ticket into the per-ticket cache and judge it. Runs the fetch/attachment/git scripts itself in one parallel Bash call, then fans out its agents at once (jira-ticket judges the body · jira-captions reads the mockups · jira-related judges the neighbourhood · jira-slack sweeps Slack); then puts the ticket's worktree and dev server up. Takes a Jira URL or a bare key, plus optional free-text context that steers the judgment and persists for later sessions. Resuming an untouched ticket costs one freshness probe and no agents. Invoke explicitly as /dev-research <link|KEY> [context]; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<jira-link | KEY> [free-text context…]"
---

# /dev-research — step 1 of 6

A launcher: the contract of every pass — the cache, the writers, the passes A–D — is in
`skills/dev-research/procedure.md` (read the section a step names; `returning.md`,
`worktree.md` beside it as before). `rules/flow-phase-report.md` binds. This step owns ticket-key normalization
(`jira-key.sh`). `ticket.md` and the screenshots never enter the main context; `research.md` is written ONLY by
`research-write.sh`. Runs in the MAIN context (it spawns the agents and holds the gate).

**Trigger and input** (procedure.md § Arguments): a Jira link or a bare key → `KEY=$(bash
.claude/scripts/jira/jira-key.sh "<first token>")` (a link from another Jira host is refused — say so); then free-text
context (persisted to `user-context` BEFORE the spawn, § A2).

**State check + Pass A — ONE Bash call, 0 tokens** (procedure.md § A3): `bash .claude/scripts/jira/research-collect.sh
<KEY>` — `begin research`, the fetch with attachments ∥ `git-context.sh` ∥ `claude-reseed.sh` ∥ the return scan of a
shipped ticket, then the counts. Its `parse-mode:` line is Pass B's one arg (`parse-mode: CACHED` is the fast
path); `history:` other than `none` → a returning ticket, `returning.md` (§ A4); `ERROR:` → stop and report.

**Pass B — ONE workflow** (procedure.md § Pass B): `workflows/research-panel.js` with Pass A's parse mode —
`jira-slack` · `jira-captions` · `jira-related` (every run — the last two stop at once when nothing is new) ∥
`jira-ticket` (unless `parse-mode: CACHED` with no new context); it returns the digest and each agent's short report. C8's setup + serve go out
in the SAME message as the Workflow call, every run (the worktree goes up while the agents read).

**Pass C** (procedure.md § Pass C, in order): the digest is already saved (`jira-ticket` writes it) · your `overall` verdict
(`research-report.sh <KEY> --changed` says whether it needs rewriting; it also reads what `git.md` and the Slack sweep mean) · `bash .claude/scripts/jira/research-report.sh <KEY>` pasted
verbatim under `━━ <KEY> · <title> — parse <mode>` · its `▲` stderr obeyed (a clean report stamps the fact hashes itself) ·
`state-log.sh <KEY> line "research done[ (no gate)]: <ISO> · agents:<n>"` BEFORE any selector.

**Two people, two answers** (procedure.md § C2): a contradiction between two people about what the user gets is
never settled at research — not by the newer date, not by a source that calls one of them «the decision». Name both
(who · when · what) in the `overall` verdict; the planner carries it into `### Open questions` and the plan gate asks it.

**🔒 Gate — only when there is something to ask** (procedure.md § C7): the digest says `gate: NEEDED` or `git.md`
says `decision: NEEDS-DECISION` → ONE `AskUserQuestion` (≤ 4 questions, no `Далі` in it; the branch question per
`worktree.md` § The branch question — never auto-picked). Answers → a `note:` each, then `state-log.sh <KEY> approve
research`; `Esc` → STOP.

**Worktree + serve + freshness** (procedure.md § C8): `bash .claude/scripts/ticket/worktree-setup.sh <KEY> <slug>`
(`timeout: 600000`) then `bash .claude/scripts/ticket/worktree-serve.sh <KEY>` (skipped when Pass B already ran them),
then `bash .claude/scripts/ticket/freshness.sh <KEY>`; `NEEDS-DECISION` / `REFUSED` / `ERROR:` from setup or serve →
STOP and ask.

**`Далі` + STOP** (procedure.md § C9): ONE `AskUserQuestion` — `Готово`, `Зверни увагу`, the branch and
`http://localhost:<port>`; `Далі → /dev-plan` · `Поки що зупинитися` (a return: `Розібрати повернення → /dev-retro
<KEY> --return` first; an unclosed merged round: `Спершу закрити раунд → /dev-close <KEY>` in place of `/dev-plan`).
