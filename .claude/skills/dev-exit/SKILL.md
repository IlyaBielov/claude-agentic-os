---
name: dev-exit
description: "Pre-`/exit` pre-flight for the Agentic OS. Sweeps live worktrees + this session's work for loose ends (uncommitted/unpushed changes, running serves, ephemeral DB/test-data or background state, unapproved gate work, pending manual verify), asks you to decide on each, then PRIMES the handoff (one `note: <status> · NEXT: …` line per state.md + the curated `## note` section of work/_session.md, written via session-note.sh) so the next session resumes cleanly. Invoke explicitly as /dev-exit [KEY | --all]; do not auto-invoke. Does NOT run /exit — that stays your keystroke."
disable-model-invocation: true
argument-hint: "[TICKET-KEY | --all]"
---

# /dev-exit — pre-flight + handoff prep before you `/exit`

Runs in MAIN context. This is the **judgment layer** the `SessionEnd` hook can't be: it runs
*before* you quit, while I still hold the session's full context, so it can surface risky loose
ends, ask you to decide, and write a handoff that carries the "what next" only I know.

> **Division of labor (do not duplicate the hook's job).**
> - `hooks/session-handoff-end.sh` (SessionEnd) is the **mechanical safety net** — it fires on
>   ANY exit (even a crash/kill), silently snapshots each worktree's git state, tails each
>   `work/<KEY>/state.md`, and reconciles `.worktrees/.ports`. It can't ask or judge.
> - `/dev-exit` **primes** what that snapshot will capture (a good last `state.md` line per ticket)
>   and adds a session-level note — the `## note` section of `work/_session.md`, which the resume hook
>   surfaces on top. It writes it THROUGH the hook (`--note`), never by hand: the same file carries
>   the hook's `## handoff` section, retaken at the real moment of exit.
> So: `/dev-exit` curates → you `/exit` → the hook snapshots → next start resumes from both.

## Scope
- **No args / `--all`** → sweep EVERY worktree in `.worktrees/*` + review this session's work.
- **`<KEY>`** → focus one ticket (still does the session review).
- **From a gate's `Продовжити в новій сесії`** (the session's context past 200k — `rules/flow-phase-report.md` § 1):
  `/dev-exit <KEY>`; the ticket's `note: … · NEXT:` names that gate's own step command, so the next session shows
  the gate again from `work/_session.md` instead of carrying the full context.
Even with zero worktrees (a pure ops/DB/investigation session, like a data-only day) it still runs
the session review + writes the session note — that's the case the mechanical hook misses.

## Steps

1. **Session review (judgment — only I can do this).** Recall what THIS session actually did and
   list anything ephemeral or in-flight that a fresh session wouldn't know:
   - code changes made / decisions taken / gates cleared or still pending;
   - **ephemeral mutations** — dev DB / test-data edits (e.g. a `premium_end` flip), seeded docs,
     background processes started, temp files under the scratchpad. For each: is it **restored or
     intended**? A left-flipped test account or an orphaned bg process is the #1 thing to catch here.
   - cross-ticket or non-worktree work that has no `state.md` home.

2. **Worktree sweep (mechanical + judgment).** For each KEY in scope:
   - `git -C .worktrees/<KEY> status --porcelain` → **uncommitted** count;
   - unpushed: if an upstream exists, `git -C .worktrees/<KEY> rev-list --count '@{u}..HEAD'`;
   - **serve** — port from `.worktrees/.ports`, listening? `(exec 3<>/dev/tcp/127.0.0.1/<port>)`;
   - **unapproved gate work** — `bash .claude/scripts/ticket/state-log.sh <KEY> status`: every gated token
     (plan · review · ship · report-back · merge · retro; research only when its
     conditional gate was presented) that is
     `pending` (reported, no gate) → note it, resume will re-present that gate (don't try to "approve" it
     here); a `held` ship/merge gate = the user OK'd a push/merge that has not reported `done` (failed or
     interrupted) → flag it too;
   - **pending manual verify / open review findings** noted in `state.md` (e.g. `PENDING`, `🟠`).

   - **e2e-repo tests** — `bash .claude/scripts/e2e/e2e.sh status` lists every ticket's e2e worktree
     (`e2e-tests/.worktrees/<KEY>`): uncommitted files · commits · pushed · open review PR. Tests written at
     Verify stay uncommitted until `/dev-push` commits them with the FE code, so a non-zero count before
     Commit & PR is normal — but say it: an e2e worktree whose FE worktree is gone is the one that gets
     forgotten. The gateway `:3005` (`e2e-gateway.mjs`) is stateless and tiny — leave it running.

   - **shared local backend** — run `bash .claude/scripts/env/be-status.sh`; the BE (nodemon :3000) +
     monorepo (docker compose behind :3001) are singletons a session can leave running unnoticed
     (they're the "background processes started" from step 1). Report their state as an explicit
     decision like serves, don't silently ignore them.

   - **dead caches** — `work/<KEY>/` dirs with no `state.md` or no phase line (`<token> done|started`); the
     handoff carries them as a `- sweep:` row → offer `/dev-sweep` in step 3, never delete here.

   - **leaked browser sessions** — `playwright-cli list` (verify-flow's drivers run sessions named
     `<KEY>-<group>` and close their own; a crash mid-verify leaks one). A session of a KEY THIS session
     worked on is a step-3 decision (close per name, `playwright-cli -s=<name> close`); any other KEY's may be
     a parallel session's verify mid-run — name it, never close it. Never `kill-all`.

3. **Flag & decide — GATE (never auto-act).** Present a compact table (KEY · uncommitted · unpushed ·
   serve · loose ends) and for each risk ask the user; act only on their answer:
   - **uncommitted** → `/dev-push` (with them), stash, or leave (resume re-presents); the same for
     uncommitted e2e-repo tests — `/dev-push` commits both repos, the handoff row carries
     `e2e-tests N uncommitted` meanwhile; an orphaned e2e worktree → `/dev-push <KEY>` or
     `e2e.sh teardown <KEY> --force` (drops the tests — only on the user's word);
   - **unpushed** → push now (respect git flow: PR targets `dev`, never force) or leave;
   - **running serves** (and the ticket's warm test runner, `.worktrees/.serves/<KEY>.warm.pid`, ~5 GB) →
     `bash .claude/scripts/ticket/worktree-stop.sh <KEY>` per worktree to free RAM, or **leave warm** — default
     is *leave* (the cache model keeps the stable port; restart is one `/dev-serve`, the runner restarts
     itself on the next `fe-check.sh <KEY> test`);
   - **shared local backend up** → `bash .claude/scripts/env/be-stop.sh` to free RAM (docker + nodemon), or **leave warm**
     (default *stop* when no serve is `--local` any more — `be-status.sh` names them; the local backend is
     on demand since 2026-10-19 — else *leave*); either way, make it a reported choice;
   - **ephemeral mutations** → confirm each is restored or deliberately left; restore now if asked
     (e.g. put a flipped test-account field back to its original value).
   Uncommitted work and unapproved gates are the user's call — I report and recommend, I do not
   commit, push, or approve on my own initiative.

4. **Prime the handoff (durable).**
   - For each touched ticket, append ONE crisp final line to `work/<KEY>/state.md` via
     `bash .claude/scripts/ticket/state-log.sh <KEY> line "note: <status> · NEXT: <command>"` (its only writer) —
     ALWAYS this `note:` form, never a phase-looking line (`state-log.sh` refuses `NEXT` outside a note, and
     a fake `<token> done` would move the status line). E.g.
     `note: review gate open · NEXT: /dev-review <KEY>` (an open gate is re-presented by its own step, never skipped),
     `note: fix round written · NEXT: /dev-implement <KEY>` (the last phase line is `review gate: auto-fix`) or
     `note: merged, manual verify owed · NEXT: /dev-close <KEY> after it passes`. The SessionEnd hook
     shows the newest such note when it is newer than the last phase line, so a good note = a good
     resume line.
   - Write the session note — a SHORT curated note (replaces the previous one), the session-level
     voice the resume hook shows first — by piping it into
     `bash .claude/scripts/ticket/session-note.sh` (a quoted heredoc; it calls the SessionEnd hook in `--note`
     mode, which stamps the time and
     keeps `work/_session.md` whole). Shape:
     ```
     - <what changed this session, across tickets / non-worktree work>
     - <the single most useful next step>
     - <any ephemeral state left + whether it's restored/intended>
     ```
     Keep it a handful of lines — it's a pointer, not a report. Timestamp it so a stale note
     (resume hides it after 14d) is self-evident.

5. **Report + green light.** Print the pre-flight summary per `CLAUDE.md § Output style` (keys
   **bold**; paths/ports/commands in `code`; `🟢` clean · `🟠` needs-your-call · `🟤` left-as-is;
   `▲` for FYI), ending with an explicit **"safe to `/exit`"** (or the blocking items still open).
   **Do NOT run `/exit`** — it's the user's keystroke; the SessionEnd hook then takes the mechanical
   snapshot automatically. If something is still unresolved, say so plainly rather than green-lighting.

## Reliability
- Fail-safe by design: even if `/dev-exit` is skipped, the SessionEnd hook still snapshots — so this
  skill only ever *improves* the handoff, never gates the ability to quit.
- Read-only until the user decides. The only writes I make unprompted are the durable handoff
  (`state.md` line + the session note); commits/pushes/serves/DB-restores happen only on a yes.
