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

Eight hooks: the four guards below, `scout-bash-guard.sh` (wired in `agents/scout.md` frontmatter `hooks:`, not in
settings), the session pair `session-handoff-end.sh` / `session-resume-start.sh` (write and inject the resume
handoff — SessionStart fires on `startup`, `resume`, `clear` AND `compact`; SessionEnd on every reason) and
`notification-ring.sh` (Notification: a permission prompt / the idle reminder → `notify.sh`; a settings hook because
the built-in `cc-plugin-sec-default` sends every `classic.*` event past a mod).

- **secrets-read-blocker** (Bash, Read, Edit/Write, Grep, WebStorm MCP readers; a text judge — best effort, not a
  sandbox) covers the repo's secret files (`.env*` but
  `.example`, `.jira-creds`, keys, credential stores) and the home credential files (its header lists them).
  Text-judged after the command's own assignments are substituted; a glob counts as a read of every protected name
  it can match; prose is not a read; a jq filter is not a path. It also decodes base64 / hex / escapes / rev,
  reads a script the command runs and expands `find … -exec`. Fail-open.
- **phase-launch-guard** accepts only the user's pick of an offered label naming `/dev-<phase> <KEY>` (last
  question, this turn); free text launches only when it is a bare command. Fail-closed, one pick one launch —
  except the chain link implement → review (`implement done (clean)` is the KEY's last phase line, across turns)
  and the auto links (`state-log.sh auto review|review-fix` is the KEY's last phase line and its phase was the
  KEY's last launch; only `--push` rides into /dev-push). `PLG_WORK_DIR` / `HC_PLG` point the fixtures at a temp
  work dir / a staged guard.
- **dangerous-actions-blocker** refuses the destructive and the bypassing: force rm of root / `$HOME`,
  force-push, a branch cut from an integration branch, dev flowing into a feature, `--no-verify` and its
  cousins, `curl | sh`, dropDatabase, a bare `env` / `printenv`, a push that deletes a shared branch, every
  discard form (`checkout -- .` / `-f` / `<path>`, `restore` without `--staged`, `stash clear`, `stash drop`
  unless the one named entry is already back in the tree, `reset --keep`; a SUBAGENT's bare `git stash` too), an UNTRACKED script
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
  `ERROR:`. It fast-forwards the main FE checkout; `freshness.sh` is the caller's (research C8, implement, push).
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
  link, `jira-get.sh </rest/…>` the ad-hoc GET, `jira-slice.sh` one `## ` slice, `research-collect.sh` all of
  Pass A, `research-write.sh` the one writer of `research.md`, `research-report.sh` the report. The only Jira WRITE is `jira-upload.sh`.
- **`state-log.sh <KEY> approve <token> [--at <ISO>] [--if-pending] [--next-round] | auto review|review-fix
  "<why>" | begin <token> | line "<text>" | status [token] | show [n]`** — the ONLY writer of
  `work/<KEY>/state.md`; token-validated, idempotent; `approve review` refuses a FAIL round. Once the person
  answered a gate, recording it is the agent's work.
- **`fe-check.sh <KEY> [tsc] [lint] [fix] [test [<spec>…]] [suite] [build] [gate] [warm] [cold]`** — the ONLY way
  agents run tsc / lint / unit specs / the build: one foreground call, 540 s (a heavy-lock wait is outside it),
  last line `RESULT: PASS | FAIL | TIMEOUT` (+ `ERRORS: <n>`) · `NEEDS-DECISION (lock: <holder>)` (call again; passed steps cached
  per tree). `lint` also runs `lib/rule_scan.py` on the ADDED lines (deep-relative · effect-writes · inline-styles ·
  defer-error). `gate` (tsc ∥ lint ∥ suite → build) is `check.md`'s only writer and Implement's verdict. The warm
  runner (`warm` / `cold`, `lib/fe-warm.*`, ~5 s vs ~55 s cold) restarts on a new / deleted spec.
- **`fix-list.sh <KEY> round --from review|check|push [--person] | close | open | plan`** (+ `lib/fix_list.py`) —
  the ONE writer of `fix-list.md`. An item is refused unless it is a red fe-check step, a QA case FAILED (код) or
  a reviewer's blocking finding with a repro; at most 2 rounds from review per plan (the 2nd only while the
  failures fall), a third only `--person`.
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
- **`board.sh`** — the cockpit's board as one JSON (step, 🔒, PR, serve, Jira column, branch, a Codex run, next
  command), phase and 🔒 from `lib/board-rows.awk`. The tickets are the cockpit's, the status line is the session's
  (no ticket row, no BE row; both only while the mod is not alive — `WORKTREE_ROWS`, `BE_LINE`); the pane's header
  draws BE from board.sh's `be`. `lib/board-cache.sh` holds the PR / git / probe / BE-services refreshers both
  start, one flock each.
- **`env/dev-access.sh`** — is remote dev reachable NOW: `READY:` · `NEEDS-DECISION (warp-off | access-login |
  dev-down)`; `/dev-plan`, `/dev-implement`, `/dev-review` run it before any agent.
- **`codex/codex-run.sh <KEY> <role>`** — the ONLY way Codex runs (allowlist profile, roles `critic-plan` /
  `review-logic`): `READY:` · `SKIP: off` · `NEEDS-DECISION (limit: …)` · `ERROR:`; never a question to the person.
  `codex/codex-limits.sh` — its limits, no model call. Contracts in their headers, why in `rationale/codex.md`.
- **`file-revert.sh <KEY> <path>…`** — the sanctioned «this file leaves the diff»: files back to origin/main,
  REFUSED over any uncommitted edit; never `checkout <ref> -- <f>` / `git show … > <f>`.
- **`design/design-shots.sh <KEY> before|after|marks [--only ids] [--force]`** (+ `design-shots.py`) — shots of the
  ticket's screens by the frozen manifest `work/<KEY>/design/shots.json`: saved logins, `page.route` mocks per
  state, a quiet-page wait, frozen animations, mask boxes in a sidecar; own sessions `-s=<KEY>-design-<n>` (≤ 3
  parallel); `after` is `SKIP:` on an unchanged tree. `READY:` · `SKIP:` · `ERROR:`. **`design/design-img.py
  diff|plan-marks|plan|annotate`** — the pixel diff (zones, masks ignored), the plan's elements drawn on «before»,
  labelled copies. Callers: `/dev-design`, `/dev-plan` (gate images), the `design-check` agent.
- **`plan/plan-cases-diff.sh <KEY> [--plan f] [--cases f]`** — the FORM of `plan.md` and `qa-cases.md` and the
  coverage of the criteria (a criterion without a step / a `★` in `## Тести` / a P1 case, a step without `Стани`,
  «не перевірено», no `## Тексти з тікета`, a case without its lines, a `Запис:` with no cleanup, a criterion or a
  comment `C<n>` of the digest no case names, a criterion whose every P1 case is `База: вже так`); what the two MEAN
  is the critic's (`mismatch`), not compared here since 2026-11-10; `▲ plan↔cases:` lines then `DIFF: <n>` · `REFUSED:`.
  Read-only; `/dev-plan` § 2 fixes its lines before the gate, `/dev-implement` § 1 runs it again before any code.
- **`check/impl-ledger.sh <KEY>`** — the implementer's report (`implement.md`, the last round) against the plan and
  the disk: a criterion with no line, a `not-done`, a planned file the diff does not touch, a `screen:` proof with no
  file, a hazard «не перевірялось»; `▲ implement:` lines then `GAPS: <n>` · `REFUSED:`. A hint for one more pass of
  the same implementer (`/dev-implement` § 3), never a verdict. `--verdicts` → `CLAIMS: <n> false`.
- **`close/dev-deployed.sh <KEY> <merged-head>`** — does dev's last FE deploy contain the ticket: `READY: deployed
  <sha> · <ISO> · <url>` · `SKIP:` · `ERROR:` (`/dev-close`).
- **`check/db-ledger.sh <KEY> add … | close W<n> "<read-back>" | status`** — the one writer of
  `work/<KEY>/db-writes.md`: every write a QA case makes on dev THROUGH THE APP as an `ilya-*` account, opened before
  the action, closed after the cleanup was read back; refuses a non-test account, no cleanup, money / message /
  shared-setting paths. `WROTE:` · `CLOSED:` · `LEDGER: <n> open` · `REFUSED:`. Callers: the verify agent,
  `/dev-review` § 1 and § 3, `/dev-push`, `/dev-close` (`rules/flow-dev-db.md` § Writes).
- **`perf/perf.sh` · `perf/cdt-prep.sh` · `design-tokens.sh` · `claude-db.sh` · `gb.sh` · `dev-impact.sh` ·
  `session-trace.sh` · `phase-times.sh` · `lib/deps-store.sh`** — see their headers.

## The workflows (`.claude/workflows/`)

- **`plan-panel.js`** (step 2) — `planner` (the plan with `## Розуміння`, the FE↔BE contract by example, the readers
  table, a `Стани` line per step and the ticket's texts verbatim) ∥ `qa-cases` (blind to the plan, writes
  `qa-cases.md`, tries its P1 cases on the serve up to the action and looks the accounts up on dev); on M and L two
  `plan-critic` readers in parallel — `premises-plan` (the contract, the readers, every «не міняємо» claim, the
  source each changed screen reads) and `premises-cases` (each case against the code, and plan ↔ cases by meaning →
  `mismatch`) — then one point revise by each author over its own refuted items (the planner's kept only when it
  loses no criterion, question or contradiction; the cases' author never sees the plan) and ONE `recheck` of what
  changed; no loop — what is still wrong is a question. Returns the plan, the lane, open questions, contradictions,
  `refuted` / `refutedCases` (still refuted) / `fixedCases` / `mismatches` / `premortem`; the main loop writes
  `plan.md` (+ `## Критик`), appends the `❓` lines, fixes what `plan/plan-cases-diff.sh` finds in the form and holds
  the gate (always shown). On M / L Codex reads the plan too (`codex-reader` → `codex-run.sh`): its refutations join
  the same revise marked `[codex]`; no answer from it is not a gap. `precedents` / `returnCases` (`claude-db.sh
  precedent --zone`) carry what already broke in the zone to the planner and the cases' author.
- **Step 3 has no workflow** (removed 2026-11-10): `/dev-implement` spawns ONE `implementer` with the Agent tool
  and keeps it for the ticket — a red gate, an `impl-ledger.sh` gap and a fix round in the same session go back to it
  by `SendMessage` (it wrote the code); the main loop runs `ship-preflight --scan-only` and `fe-check gate` itself and
  writes the implementer's report to `work/<KEY>/implement.md`, the reviewer's first reading.
- **`review-flow.js`** (step 4) — `reviewer` (two lenses on L: logic by Codex, the Claude reviewer when it gives no
  answer) ∥ `verify` running the QA cases (screen · request
  · DB; a case's own save for real through the app, ledgered) on the serve (verify appends `verify.md`) ∥ `design-check` when the ticket has a design manifest
  («after» shots, diff, mockup vs after → `D<n> · код` items); counts the verdict from code defects only and returns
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
