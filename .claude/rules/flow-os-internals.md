---
paths:
  - ".claude/scripts/**"
  - ".claude/hooks/**"
  - ".claude/agents/**"
  - ".claude/workflows/**"
  - ".claude/settings.local.json"
---
# Agentic OS internals — hooks, script contracts, the workflows, the `.claude/` map

Moved out of the root `CLAUDE.md` so a ticket session does not carry them every turn; they load when
the OS itself is read or changed. What binds on every call stays in `CLAUDE.md` § What binds on every
call. A script's full usage and the WHY of each rule live in its header — this file names the contract
(what it answers, its last line) and the invariants no header owns.

**Slimmed 2026-11-01 (ISTL-7895).** 4 small fixes took 2 days: the OS spent its effort proving its own proofs
(RED specs, a verify ledger, e2e, a living spec, meta checks) while QA's returns came from understanding the
ticket wrong and from the FE↔BE contract. What stays is aimed at those two. A change to the OS may only remove
or replace; a new check needs the person's word.

## Health checks
- **hooks-contract-test** checks both directions: must block / must not block. Run after touching
  any hook. ⚠ Edit that file with Write/Edit — its fixtures are the commands the blocker refuses.
  `HC_WS` / `HC_AGENTS_DIR` / `HC_SETTINGS` / `HC_PLG` point a staged copy of the test at staged files.
- **system-doctor** — stale commands, unresolvable paths, orphans, and the invariants (its header lists
  them). Severity by REACH: 🔴 emitted at runtime · 🟠 doc · 🟤 housekeeping; clean = `findings: 0`.
  - **§ 10** — prose restating a fact agrees with its owner (tokens → `state-log.sh` `TOKENS=`, phases →
    `phase-launch-guard.sh` `PHASES`, steps → `CLAUDE.md` § The ticket flow); owner first, a stale copy is 🔴.
  - **§ 11** — budgets (agents 23 000 B · SKILL.md 25 000 · rules 20 000 · CLAUDE.md 24 000; the memory index
    ≤ 8 KB, lines ≤ 200): over is 🟤, never blocks a commit — the cue to consolidate.
  - `--map > .claude/MAP.md` regenerates the inventory; a stale map is 🟠.
- **os-precommit** (`.git/hooks/pre-commit` is a one-line shim to `scripts/health/os-precommit.sh`): a commit
  that stages `.claude/**` or `CLAUDE.md` runs `system-doctor --commit` (🔴 / 🟠 block; machine-local
  state and budgets are 🟤), plus hooks-contract-test when hooks, `settings.local.json` or the test
  itself are staged.
- **Selftests** in `.claude/scripts/tests/` (temp dirs, never a live worktree): `bash .claude/scripts/tests/run-all.sh`,
  after touching their subject.

## Hooks (`.claude/hooks/`, wired in `settings.local.json`)

Seven hooks: the four guards below, `scout-bash-guard.sh` (wired in `agents/scout.md` frontmatter `hooks:`, not in
settings) and the session pair `session-handoff-end.sh` / `session-resume-start.sh` (write and inject the resume
handoff — SessionStart fires on `startup`, `resume`, `clear` AND `compact`; SessionEnd on every reason).

- **secrets-read-blocker** (Bash, Read, Grep, WebStorm MCP readers) covers the repo's secret files (`.env*` but
  `.example`, `.jira-creds`, keys, credential stores) and the home credential files (its header lists them).
  Text-judged after the command's own assignments are substituted; a glob counts as a read of every protected name
  it can match; prose is not a read. Fail-open. A jq path like `.env` still trips it; rephrase.
- **phase-launch-guard** accepts only the user's pick of an offered label naming `/dev-<phase> <KEY>` (last
  question, this turn); free text launches only when it is a bare command. Fail-closed, one pick one launch —
  except the chain link implement → review (`implement done (clean)` is the KEY's last phase line, across turns)
  and the auto links (`state-log.sh auto review|review-fix` is the KEY's last phase line and its phase was the
  KEY's last launch; only `--push` rides into /dev-push). `PLG_WORK_DIR` / `HC_PLG` point the fixtures at a temp
  work dir / a staged guard.
- **dangerous-actions-blocker** refuses the destructive and the bypassing: force rm of root / `$HOME`,
  force-push, a branch cut from an integration branch, dev flowing into a feature, `--no-verify` and its
  cousins, `curl | sh`, dropDatabase, a bare `env` / `printenv`, a push that deletes a shared branch, every
  discard form (`checkout -- .` / `-f` / `<path>`, `restore` without `--staged`, `stash drop|clear`, `reset
  --keep`; a SUBAGENT's bare `git stash` too), `--remote-dev` without the user's word, an UNTRACKED script
  under `.claude/scripts/`, a `pgrep -f` loop, a fixed-name write under `/tmp` outside `/tmp/claude-<uid>/`.
  Every rule runs on the command as written and on what the shell will run; fail-open on parse errors. The full
  list is the hook's header + `hooks-contract-test.sh`'s fixtures.
- **path-guard** (`Write|Edit|MultiEdit|NotebookEdit|Bash`) is the mechanical half of the single-writer rules:
  `state.md` only through `state-log.sh`, `check.md` only through `fe-check.sh`. Also refuses `rm -rf
  .claude/work/<KEY>` of a shipped ticket with no newer round in `history/`, and any write to `.claude/hooks/*`,
  `settings.local.json`, `hooks-contract-test.sh` from a subagent; the main loop writes them, then runs the
  contract test. Fail-closed when a guarded file is named and the judge crashes.
- **scout-bash-guard** — one command: `claude-db.sh`, `claude-reseed.sh --repo` or a read-only `git -C <dir>`
  verb, optionally piped into a stdin-only filter. ⚠ An agent with Bash gets NO Grep / Glob tools, so it searches
  with `git -C <tree> grep --untracked`; only Bash-less agents (the planner) have Grep / Glob.
- **Permissions are narrow on purpose.** `python3 -c`, `node -e`, `bash /tmp/…`, `claude mcp`, `gh api`, a bare
  `gh pr *` are NOT allow-listed; `bash .claude/scripts/*` is — so every hook fails closed on its own invariant.
- **session handoff** is injected when < 21 days old and there is real open work.

## Script contracts (`.claude/scripts/`) — the last line is the verdict

- **`worktree-setup.sh <KEY> [slug]`** — `READY:` · `NEEDS-DECISION (…)` · `REFUSED:` (forbidden base) ·
  `ERROR:`. Its «Свіжість» block fast-forwards the main FE checkout and prints `freshness.sh`'s rows.
- **`freshness.sh <KEY> [--fetch] [hot] | --all peers`** — read-only, < 10 s: branch vs origin/main, conflicts vs
  origin/dev and other open tickets, Jira since research, checkouts. `NEEDS-DECISION
  (stale-branch|dev-conflicts|ticket-changed)` · `READY:`.
- **`sync-refs.sh`** — the local main / dev ff'd to origin (every fetch through `lib/ff-refs.sh` `git_fetch`).
- **`worktree-serve.sh <KEY> [--local|--remote]`** / **`worktree-stop.sh <KEY> [--keep-warm]`** — the port from
  `.worktrees/.ports` (script-owned); `READY:` / `STARTING:` / `FAILED:` · `NEEDS-DECISION (res-cap)` with
  **exit 0** — read the line · `ERROR:`. Plain foreground calls, never `run_in_background`. Remote dev by default;
  a ticket's `--local` is sticky (`.worktrees/.serves/<KEY>.backend`). `worktree-teardown.sh` frees both.
- **`be-serve.sh` / `be-stop.sh` / `be-status.sh` / `be-sync.sh`** — the only way to touch backend processes; on
  demand, the monorepo only as a selection (`--for <KEY>` / `--svc`); `be-sync.sh` is ff-only; the port's owner is
  read by `be-lib.sh port_owner`, never a one-shot probe. `.env` files are the person's and hook-blocked.
- **`scripts/jira/`** — Jira READS through scripts: `jira-fetch.sh` the ONLY parser, `jira-key.sh` normalises a
  link, `jira-get.sh </rest/…>` the ad-hoc GET, `jira-slice.sh` one `## ` slice, `research-write.sh` /
  `jira-verdict.sh` the writers of `research.md`. The only Jira WRITE is `jira-upload.sh`.
- **`state-log.sh <KEY> approve <token> [--at <ISO>] [--if-pending] [--next-round] | auto review|review-fix
  "<why>" | start | begin <token> | line "<text>" | status [token] | show [n]`** — the ONLY writer of
  `work/<KEY>/state.md`; token-validated, idempotent; `approve review` refuses a FAIL round. Once the person
  answered a gate, recording it is the agent's work.
- **`fe-check.sh <KEY> [tsc] [lint] [fix] [test [<spec>…]] [suite] [build] [gate] [warm] [cold]`** — the ONLY way
  agents run tsc / lint / unit specs / the build: one foreground call, 540 s (a heavy-lock wait is outside it),
  last line `RESULT: PASS | FAIL | TIMEOUT` · `NEEDS-DECISION (lock: <holder>)` (call again; passed steps cached
  per tree). `gate` (tsc ∥ lint ∥ suite → build) is `check.md`'s only writer and Implement's verdict. The warm
  runner (`warm` / `cold`, `lib/fe-warm.*`, ~5 s vs ~55 s cold) restarts on a new / deleted spec.
- **`fix-list.sh <KEY> round --from review|check|push [--person] | close | open | plan`** (+ `lib/fix_list.py`) —
  the ONE writer of `fix-list.md`. An item is refused unless it is a red fe-check step, a QA case FAILED (код) or
  a reviewer's blocking finding with a repro; at most 2 rounds from review per plan, a third only `--person`.
  `plan` closes an open round and restarts the count. `WROTE:` · `REFUSED:` · `ERROR:`.
- **`ship-preflight.sh <KEY> [--pr-only] [--scan-only] [--pre-push] [--no-gh]`** — `/dev-push`'s survey in one
  read-only call: branch vs origin/main and origin/dev, the tree by area, a scan of ADDED lines (secret · debug ·
  focus · fa-icon · lib-css · key-comment · localhost), `## check` (`check.md`'s last round PASS on this very tree),
  the branch's PRs. `READY: …` · `READY: nothing to ship` · `NEEDS-DECISION (<reasons>)` → one dispute each at
  the ship gate · `ERROR:`.
- **`merge-to-dev.sh`** — contract in `skills/dev-merge/procedure.md`; `--push` needs the `merge` gate held and a
  checked merged tree; after a push it polls GitHub (≤ `MERGE_PR_WAIT` s) and prints `PR #<n> MERGED …` plus a
  `RECORD: merge done: …` line; `--pr-state` is read-only. Exit 3 leaves every conflicted file under
  `.worktrees/.merge/<KEY>.conflicts/`.
- **`history.sh`** — the ONLY writer of `.claude/history/` (rounds, `returns.md`, `lessons.md`; the `retro` agent
  writes its own `retro-<n>.md`). `archive <KEY>` runs before every `rm -rf work/<KEY>/` and must answer
  `ARCHIVED` / `SKIP`; `stats` is the weekly look at hours and rounds per ticket (with `phase-times.sh`).
- **`res-guard.sh heavy <label> -- <cmd> · check warm|serve [<KEY>] · status`** (+ `lib/heavy.sh`) — ONE heavy
  job at a time machine-wide (the cold suite, `ng build`), the holder named while others wait. Caps for a NEW warm
  runner (2) / serve (3) and ≥ 6 GB free → `NEEDS-DECISION (res-cap)`; `RES_GUARD_FORCE=1` is the person's override.
- **`board.sh`** — the cockpit's board as one JSON (step, 🔒, PR, serve, next command), phase and 🔒 from
  `lib/board-rows.awk` (the statusline's). Read-only.
- **`file-revert.sh <KEY> <path>…`** — the sanctioned «this file leaves the diff»: files back to origin/main,
  REFUSED over any uncommitted edit; never `checkout <ref> -- <f>` / `git show … > <f>`.
- **`perf/perf.sh` · `perf/cdt-prep.sh` · `design-tokens.sh` · `claude-db.sh` · `gb.sh` · `dev-impact.sh` ·
  `session-trace.sh` · `phase-times.sh` · `lib/deps-store.sh`** — see their headers.

## The workflows (`.claude/workflows/`)

- **`plan-panel.js`** (step 2) — `planner` (the plan with `## Розуміння` and the FE↔BE contract table) ∥
  `qa-cases` (blind to the plan, writes `qa-cases.md`); on L one `plan-critic` in `premises` mode and one planner
  revise over the refuted premises. Returns the plan, the lane, open questions and contradictions; the main loop
  writes `plan.md` and holds the gate (always shown).
- **`implement-flow.js`** (step 3, lanes M / L) — one `implementer`: the code, then the tests the plan names, then
  `fe-check gate`; one more implementer pass on a red gate; returns `IMPLEMENT: PASS | GATE-RED | STOPPED`.
- **`review-flow.js`** (step 4) — `reviewer` (two lenses on L) ∥ `verify` running the QA cases (screen · request
  · DB read-only) on the serve (verify appends `verify.md`); counts the verdict from code defects only and returns
  `REVIEW-ROUND: PASS | FAIL | PARTIAL`, the fix items and the review markdown. The main loop writes `review.md` and
  the fix round (`fix-list.sh`; its `REFUSED: cap` makes the round CAP) from files (`skills/dev-review` § 2.5).

**Invariants** — a dead agent is a coverage gap (PARTIAL), not a clean result · data and environment are notes,
never a fix item · writer ≠ certifier.

## Agentic OS map (`.claude/`)

`ls .claude/*/` is the inventory (`MAP.md` the generated one); `CLAUDE.md` § What binds on every call names the
tools (claude-db, the WebStorm MCP, playwright-cli, gb.sh). What neither tells you:

- **playwright-cli**: profile `.claude/browser/cli.config.json` (`PLAYWRIGHT_MCP_CONFIG` in
  `settings.local.json`); snapshots in `.claude/browser/.artifacts/cli/`, logins in `.claude/browser/.state/`.
- **`project.db`** indexes `origin/main` (FE) + the v2 gateway's OpenAPI (local :3001, else remote dev); the
  ticket's own changes are not in it (grep the worktree, or `claude-reseed.sh --repo <worktree>` + `CLAUDE_DB=<db>`).
  Refresh: `claude-reseed.sh` + `claude-be-index.sh` (`/dev-research`, `/dev-plan` do it).
- **The WebStorm MCP** needs WebStorm open; ⛔ `.worktrees/**` is excluded on purpose (inotify) — an empty result
  there means "not indexed"; a failed call is normal, fall back to grep.
- **Skeletons**: FE-impact → `skills/dev-push/fe-impact.md` (procedure `impact.md`) · PR body →
  `skills/dev-push/SKILL.md` · phase report → `rules/flow-phase-report.md` · state grammar →
  `rules/flow-state-machine.md` · QA cases → `agents/qa-cases.md`, `rules/flow-verify-design.md`.
- **Mods** — `.claude/mods/` is the local `istl-mods` marketplace (enabled in `settings.local.json`; edit in
  place, `/reload-plugins`). `istl-cockpit` = the board pane, one session ↔ one ticket; advisory (fails open; the
  hooks guard). Checks: `claude plugin validate|test .claude/mods/istl-cockpit`.
- **Config** — `.claude/settings.local.json` (Claude Code writes its "always allow" grants there too); MCP servers
  in `~/.claude.json` (`figma` + `chrome-devtools` local, `webstorm` + `mongodb` user scope; no `.mcp.json`).
  `context7` / `angular-cli` are absent on purpose: the rules make choices current docs don't.
