# Workspace — ispeedtolead (Agentic OS)

## Purpose

Root of the Claude Code Agentic OS for the ispeedtolead project. The OS itself is `.claude/`. The
root also holds the main checkouts (`ispeedtolead-fe`, `ispeedtolead-be`, `istl-monorepo`): the
backend is served from them and the WebStorm MCP indexes them. FE ticket work happens only in
per-ticket git worktrees under `.worktrees/<KEY>/`.

This file is the map; procedures live in each `SKILL.md`, rationale in each script's header.
When this file and a SKILL disagree, the SKILL wins and this file gets fixed.

- **User-facing language is Ukrainian**: reports, gate prompts, digests, summaries.
  Code, commands, file names, Jira keys and git artifacts stay English.
  Commit messages and PR bodies are English.

## Project rules

`.claude/rules/*.md` define how code is written in this project: stack versions, patterns, and
the choices already made. They exist so that every skill, agent and session produces code that
fits the existing codebase instead of a generic default.

**Precedence:** a rule file wins over any skill and over any training default.

| Area    | Rule                                              | Out of bounds                 | Owner                                              |
|---------|---------------------------------------------------|-------------------------------|----------------------------------------------------|
| Styling | SCSS + BEM                                        | Tailwind, inline styles       | `rules/scss-bem.md`, `rules/component-patterns.md` |
| Forms   | typed reactive forms                              | Signal Forms, template-driven | `rules/forms-data.md`                              |
| Version | Angular 22                                        | —                             | `rules/angular-conventions.md`                     |
| Tests   | Vitest via the `@angular/build:unit-test` builder |                               | `angular-unit-testing` skill                       |
| State   | NgRx Signal Store                                 |                               | `rules/signal-store.md`                            |
| Domain  | lead statuses · checkout · charging · crons       | invented expected results     | `rules/domain-knowledge.md`                        |
| Measure | before/after via `scripts/perf/perf.sh`, proposed at Plan | hand-built harnesses in `work/` | `rules/measurement.md`                  |
| Verify design | `verify` rows by technique, sized to the delta (planner; loads on `scenarios.md` / `plan.md`) | one row per AC restated | `rules/verify-design.md` |

**Who sees what**

- Main session: `rules/tdd-bdd.md` and `rules/phase-report.md` (no frontmatter) and `rules/dev-db.md`
  (`paths: ["**/*"]`) are always resident; the rest load by `paths:`.
- Subagents inherit neither this file nor the rules; they read the rule files themselves. The
  planner reads its always-set plus the binding-rule list `/dev-plan` matches from the index map
  (`agents/planner.md`); spec-author / implementer / reviewer read `tdd-bdd.md` plus the ones matching
  their `paths:`.

## How the Agentic OS works

Scripts do deterministic work, tiered agents do judgment, and every decision stays with the user at a 🔒 gate.

**A command is a PERMISSION; an agent or environment action is WORK.**

### The ticket flow

Ten phase commands, one per board step:

| #  | Command          | Step        | Gate | Token             | Agents / scripts                                                                 |
|----|------------------|-------------|------|-------------------|----------------------------------------------------------------------------------|
| 1  | `/dev-research`  | Research    | 🔒?  | `research`        | `jira-ticket`, `jira-captions`, `jira-related`, `digest-editor`, `claude-reseed` |
| 2  | `/dev-workspace` | Workspace   | —    | `workspace`       | `worktree-setup` · `worktree-serve`                                              |
| 3  | `/dev-plan`      | Plan        | 🔒   | `analyze`, `plan` | `scout` → `planner`                                                              |
| 4  | `/dev-specs`     | Specs (RED) | 🔒   | `certify`         | `spec-author` — 🟤 skipped if 0 unit scenarios                                   |
| 5  | `/dev-implement` | Implement   | 🔒   | `implement`       | `implementer` — gate = SCOPE vs `plan.md` (quality is step 7)                    |
| 6  | `/dev-e2e`       | Verify      | 🔒   | `verify`          | verify agent · `e2e.sh`                                                          |
| 7  | `/dev-review`    | Review      | 🔒   | `review`          | `reviewer` / `review-panel`, ≤2 rounds                                           |
| 8  | `/dev-push`      | Commit & PR | 🔒   | `ship`            | lint-parity · full suite ∥ e2e · commit · `--push`: `gh pr create --base dev` · merge dry-run |
| 9  | `/dev-impact`    | FE-Impact   | 🔒   | `report-back`     | `dev-impact.sh` · `jira-upload.sh` (before the merge, so BE gets its asks early) |
| 10 | `/dev-merge`     | Merge       | 🔒   | `merge`           | `merge-to-dev.sh` — then `/dev-spec-sync`, outside the 10                        |

**How a phase ends · Gates** → `rules/phase-report.md` (resident): one selector call per phase end
(report + disputes + a launch question whose approve option also launches), `phase-launch-guard.sh`,
each gate's option set, the frozen `state.md` tokens.

**Ordering**

- Verify (6) runs before Review (7): the panel receives `verify.md`, so findings are grounded in
  observed behavior.
- A blocking review finding sends work back to step 5 and stales the verify run.
  Re-drive only the scenarios the fix touches.

**Owners**

- BDD→TDD→capability-spec loop → `rules/tdd-bdd.md`
- Shared dev DB → `rules/dev-db.md`
- Figma → `rules/figma.md`

### Run without a pick

Run the environment commands yourself; they are idempotent or read-only:

`/dev-be-serve` · `/dev-serve` · `/dev-figma`

⛔ `--remote-dev` stays strict user opt-in.

Delegate to `scout` / `planner` / `reviewer` freely. `spec-author` and `implementer` are
sequenced by the pipeline, so code always follows an approved plan.

Phase commands run in the MAIN loop (not a fork) so they can spawn agents and hold gates.

## Four load-bearing rules

### 1. Gates belong to the user

Only the user clears a gate.

On resume, cached work is trusted only when BOTH markers are in `work/<KEY>/state.md`:

- its `done` line, AND
- for a gated phase, its `gate: approved` marker.

Otherwise the gate is re-presented: an artifact on disk is not a cleared gate. Build only on
approved work.

### 2. Cache model

- `.claude/work/<KEY>/` (artifacts) and `.worktrees/<KEY>/` (code + deps + port) persist until
  teardown. Returning to a ticket before then is a delta refetch on the same port.
- `/dev-spec-sync` is the primary teardown. Once the delta is folded into the living spec it removes
  BOTH the work dir AND the worktree; deployed truth then lives in `.claude/specs/` + the merged PR
  + Jira. It requires a clean, pushed worktree and stops otherwise.
- `/dev-ticket-close` covers the remainder: shipped-but-unsynced tickets and spec-less worktrees.

### 3. Git flow (absolute)

- Branch from `origin/main` only; script + hook enforce it.
- PRs always target `dev`.
- Divergence from `main` is resolved by rebasing the feature branch onto `origin/main`.
  Conflicts with `dev` are resolved in the merge commit by `merge-to-dev.sh` (human-approved
  flags). `dev` never flows into a feature (no merge of `dev` into a feature branch).
- `:4200` is the user's own serve.
- **One branch per ticket for its whole life.** A ticket already merged into `dev` that needs a fix
  gets more commits on the SAME branch and is re-merged.
- **Single exception: the ticket is already in `main`.** A follow-up cuts a fresh
  `feature/<KEY>-<slug>[-N]` from `origin/main`. `worktree-setup.sh` detects the release and prints
  `→ ONE-BRANCH rule (released)` and leaves a branch whose merged tip is in main alone — released
  work is not re-shipped. `WORKTREE_BRANCH=<name>` forces continuation instead.
- `worktree-setup.sh` attaches to the KEY's existing branch under any prefix and resurrects it if
  origin deleted it. An already-merged branch is reported as `✓ CONTINUING` and used as-is
  (no rebase, no fast-forward).
- `NEEDS-DECISION` / `REFUSED` from any script means the rule is right: stop and ask. The answer
  comes from the user, never from a workaround.
- Fix-only-on-dev: still cut from main, port the diff.

### 4. BDD → TDD → capability-spec loop

Owner: `rules/tdd-bdd.md` (resident). An all-`unit` ticket may skip runtime verify for cause
(`🟠` + reason).

## Entry points

### Ticket work

| When                     | Do                                                       |
|--------------------------|----------------------------------------------------------|
| New or returning ticket  | `/dev-research <KEY>`, then one command per step         |
| Read a ticket            | `/dev-research <KEY> [--refresh \| --cached]`            |
| Resume mid-run           | run that step's command                                  |
| Ad-hoc review            | `/dev-review [KEY \| --staged \| --range]`               |
| Ad-hoc proof             | `/dev-e2e <KEY> [--criteria] [--annotate]`               |
| Ad-hoc commit            | `/dev-push [--push]`                                     |
| Durable acceptance tests | `/dev-e2e [author \| run \| heal \| baseline \| status]` |

- You pick the KEY. Each report's `▸ Next` names the next command.
- Refetch is probe-first: unchanged = zero re-parse, same branch, same port.
- The command name IS the entry point; `k/10` on the status line says where you are.
- Ad-hoc commands run with no work dir. Review is read-only. Push only with `--push` + a second
  confirmation. A hook rejection means STOP — never `--no-verify`.
- The e2e suite lives in `.claude/e2e/<capability>/`, anchored to the capability so it survives
  teardown. It is local-only, so `status` (staleness) is part of reading a verdict.

**Research** (`/dev-research`) — four parallel passes; the skill owns them.

- The terminal report is the review surface (no Artifact / HTML page).
- Everything the phase judges lands in ONE file, `work/<KEY>/research.md`, written only through
  `research-write.sh` / `jira-verdict.sh` (five concurrent writers, one flock). Job logs go to
  `${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>/`, never into the work dir.
- Slack sweep is main-loop work: the Slack MCP does not reach subagents.
- Ticket body and screenshots stay in the agents' contexts.

### Environment

| When                    | Do                                                                               |
|-------------------------|----------------------------------------------------------------------------------|
| Serve / stop a worktree | `/dev-serve [KEY] [--all] [--restart] [--remote-dev]` · `worktree-stop.sh <KEY>` |
| Shared LOCAL backend    | `/dev-be-serve [--be] [--mono] [--swagger] [--sync]`                             |
| Backend stop / status   | `be-stop.sh [--be] [--mono] [--swagger]` · `be-status.sh`                        |

- Worktrees get a stable port ≥4201 and the LOCAL backend by default.
  Stop keeps the `.ports` reservation. Teardown frees it (`/dev-spec-sync`, `/dev-ticket-close`),
  and the session-end hook prunes entries whose worktree is gone.
- Backend singletons behind ALL worktrees on shared stl-dev:
  ONE legacy BE `:3000` (v1) + ONE monorepo `:3001` (v2).
- Swagger `:8080` is opt-in, off by default.
- **`search-service` `:3002` is load-bearing.** A green v1 with `:3002` down 500s every
  lead-search path; `be-status.sh` warns on exactly that.
- Per-container questions: plain `docker ps` (active context).

### Health checks

| When                           | Do                                             |
|--------------------------------|------------------------------------------------|
| Hooks still enforce the rules? | `bash .claude/scripts/hooks-contract-test.sh`  |
| System still describes itself? | `bash .claude/scripts/system-doctor.sh`        |
| Where is behavior proven?      | `bash .claude/scripts/spec-coverage.sh`        |
| Before approving a Plan gate   | `bash .claude/scripts/scenarios-lint.sh <KEY>` |

- **hooks-contract-test** checks both directions: must block / must not block. Run after touching
  any hook. ⚠ Edit that file with Write/Edit — its fixtures are the commands the blocker refuses.
- **system-doctor** finds stale advertised commands, unresolvable paths, orphans, and checks the
  invariants: phase commands are model-invocable, `phase-launch-guard.sh` is wired as the
  PreToolUse `Skill` hook, environment commands say `Use PROACTIVELY`, wired hooks exist,
  advertised skills are on, and every MCP server the agents/rules call (`mcp__<server>__`) is
  configured in `~/.claude.json` (user or this project's local scope) and not in its
  `disabledMcpServers`. Severity by REACH: 🔴 emitted at runtime · 🟠 doc ·
  🟤 housekeeping. Run after any rename or removal.
- **system-doctor** also budgets the auto-memory (index ≤ 8 KB, line ≤ 200 chars, file ≤ 6 KB, every file indexed,
  no dangling `[[links]]`). A new lesson goes INTO the matching topic file (`reference_*_traps.md`,
  `project_open_issues.md`, …) before it earns a file of its own; a memory the repo now records is deleted.
- **spec-coverage** compares prose (living spec) vs proof (e2e) vs unit specs per capability.
  It is a priority list.
- **scenarios-lint** catches malformed delta headings (spec-sync drops those requirements
  SILENTLY), phantom MODIFIED / REMOVED, scenario-less requirements.

### Shipping and teardown

| When                     | Do                                                  |
|--------------------------|-----------------------------------------------------|
| Merge PR → dev (step 10) | `/dev-merge <KEY \| branch> [--push]`               |
| After the PR merges      | `/dev-spec-sync <KEY> [--force]` (no arg = sweep)   |
| Cleanup                  | `/dev-ticket-close [KEY] [--force] [--keep-branch]` |
| Before `/exit`           | `/dev-exit [KEY \| --all]`                          |

- **dev-merge**: feature→dev only, real-git conflict pre-check, stops on real conflicts.
  The merged tree is verified (`tsc` + dev's unit suite) BEFORE the gate (`--verify`), so the human
  approves a green tree and `--push --continue` ships it; a red one is fixed IN the merge commit.
- **dev-spec-sync**: merged-PR gate → apply the delta → 🔒 before/after diff → registry bump →
  teardown.
- **dev-ticket-close**: sweep by default; single teardown with a KEY. Merge-check gated;
  `-D` only when `-d` refuses AND merge is verified.
- **dev-exit**: flags uncommitted / unpushed / serves / ephemeral state, primes `state.md`, writes
  the `## note` of `work/_session.md`. Then YOU `/exit`.

### Special cases

- **"▸ Resume state" at startup** — hook-injected background context; do nothing.
- **"no `.jira-creds`"** — ask the user to create it. Agents never read it; it is hook-blocked
  (`secrets-read-blocker.sh`).
- **Script/agent double failure** — STOP and report instead of looping.

### Edge cases

Each SKILL owns the how.

- A `wait / revert / blocked / reopened / QA failed` comment signal, recency-weighted, overrides a
  merged-BE status and fires the conditional Research gate.
- Mockups are captioned by `jira-captions` into `attachments/INDEX.md`; the main loop reads the
  captions, never the images.
- A mixed design ticket routes behavioral scenarios `unit` and visual ones `verify`.
- A scenario that resists a sound RED spec is re-routed with the user, not implemented on an
  unsound red.
- Blocking review findings loop back to implement, max 2 rounds, then escalate.
- `/dev-best-of-n <KEY> plan|fix` (3 blind-scored candidates) is offered, never run unasked, at two
  points only: a `[fork]` Decision at Plan, and a defect that beat one attempt with a reproducing spec.
  The skill owns the conditions; `best-of-n.sh` gives `fix` candidates their own worktrees.
- Spec-tamper (final specs vs the frozen `specs.red/`, `spec-tamper.sh`) and delta-conformance
  (phantom MODIFIED / REMOVED, undeclared regression) are BLOCKING.
- A red full suite at step 8 goes back to implement; only a green suite is pushed.
- PR assignee is always set; `gh api` is the fallback when `gh pr edit` fails.

## Artifacts (`work/<KEY>/`)

Gitignored, persist after merge.

| File                               | Writer            | Notes                                          |
|------------------------------------|-------------------|------------------------------------------------|
| `ticket.md`                        | `jira-fetch.sh`   | the single parser; refetch emits `## 🆕 Delta` |
| `research.md`                      | `research-write.sh` | digest · user-context · analysis · slack-sweep · verdicts — five writers, one flock |
| `git.md`                           | `git-context.sh`  | rewritten every run; carries branch DECISION   |
| `plan.md` + `scenarios.md`         | planner           | the contract spec-sync merges back             |
| `plan.md § Brief`                  | main loop         | rules + scout `### Index` for writing agents   |
| `specs.red.md`                     | spec-author       | the red run, as a report                       |
| `specs.red/` · `spec-tamper.md`    | `spec-tamper.sh`  | frozen RED spec files · the diff against them  |
| `design.md` + `design/*.png`       | `/dev-figma`      | per-node tokens · breakpoint · cached frame; the verify agent's only Figma reference |
| `verify.md` / `design-feedback.md` | step 6            | inputs to step 7                               |
| `fix-list.md`                      | loop-back picks (steps 5–7) | the open fix round's scope; read by `/dev-implement` |
| `best-of-n.md`                     | `/dev-best-of-n`  | frozen rubric · every candidate's scores · winner — only when it ran |
| `review.md`                        | reviewer          | per `## round N`                               |
| `state.md`                         | `state-log.sh`    | append-only state machine                      |
| `<KEY>-FE-IMPACT.md`               | `dev-impact.sh`   | attached to Jira                               |
| `perf/` (`before/` · `after/` · `compare.md`) | `perf/perf.sh` | only when the plan says `measure: needed` |

- `ticket.md` is probe-first. `git.md` also carries the exact `worktree-setup.sh` command.
- `jira-ctx-changed.sh` skips verdicts whose facts did not move.
- `phase-times.sh <KEY>` turns `state.md` into work-vs-gate-wait telemetry.
- The GitHub repo for link building is cached in `${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo` (re-derived from the FE origin remote when missing).

## Hooks (`.claude/hooks/`, wired in `settings.local.json`)

**Bash shape under auto mode:** absolute paths only; `git -C <dir>` for git. A
`cd <dir>; grep|sed|cat <relative>` shape makes the permission layer prompt.

| Hook                                                 | Does                                    |
|------------------------------------------------------|-----------------------------------------|
| `secrets-read-blocker.sh`                            | blocks reads of secret files            |
| `phase-launch-guard.sh`                              | phase skill launches only from a pick   |
| `dangerous-actions-blocker.sh`                       | blocks destructive commands             |
| `verification-gate.sh`                               | project's OWN eslint on the edited file |
| `spec-nudge.sh`                                      | non-blocking missing-spec hint          |
| `session-handoff-end.sh` / `session-resume-start.sh` | write and inject the resume handoff     |

- **secrets-read-blocker** covers `.env` / `.env.*` (except `.example`), `.jira-creds`,
  `.istl-creds`, `*.pem`, `id_rsa`, `id_ed25519`. Text-judged, fail-open, fixtures in
  `hooks-contract-test.sh`. Prose is not a read: a data heredoc body (`cat > f <<EOF`) and a
  `state-log.sh … line "…"` note are skipped. A jq path like `.env` still trips it; rephrase.
  Keep `permissions` free of `Read(**/…)` deny rules: under auto mode they force a prompt on every
  read the permission layer cannot resolve statically.
- **phase-launch-guard** accepts only the user's pick of an offered label naming `/dev-<phase> <KEY>`
  (last question, this turn). Free text launches only when it is a bare command. Fail-closed, one
  pick one launch.
- **dangerous-actions-blocker** refuses: recursive / force rm of root or `$HOME`, force-push (lease
  allowed), a branch cut from any integration branch or the `WORKTREE_BASE_BRANCH` override,
  `curl | sh`, dropDatabase. Command-boundary anchored (a newline counts as a boundary), sees
  through git's global options (`git -C <dir>`, `-c k=v`), skips data heredoc bodies but not a
  heredoc fed to a shell. Fail-open on parse errors.
- **verification-gate** is silent outside Angular; fix what it reports.
- **session handoff** is injected when <21 days old and there is real open work.

## Script contracts (`.claude/scripts/`)

**`worktree-setup.sh`** — last line is the gate:

- `READY:` proceed
- `NEEDS-DECISION (…)` stop & ask
- `REFUSED:` forbidden base
- `ERROR:` hard failure (e.g. `npm ci --force failed (log …)`) — stop & report

**`worktree-serve.sh <KEY> [--remote-dev]`** / **`worktree-stop.sh <KEY>`**

- Port comes from `.worktrees/.ports` under `flock`. `.ports` is script-owned.
- Serve detaches itself (setsid, log `.worktrees/.serves/<KEY>.log`) and returns `READY:` /
  `STARTING:` / `FAILED:`. Call it plainly, never `run_in_background`: a task-owned serve hangs the
  agent that launched it and dies at the background time limit.

**`be-serve.sh` / `be-stop.sh` / `be-status.sh` / `be-sync.sh`**

- Backend processes are managed only through these scripts.
- `be-sync.sh` is ff-only; diverged → `NEEDS-DECISION`.
- The `.env` files are user-owned and hook-blocked.

**`scripts/jira/`**

- Jira READS go through scripts: 0 tokens, delta-able. The Atlassian MCP is not a second reader.
- `jira-fetch.sh` is the ONLY parser. A deterministic step belongs in it.
- `jira-key.sh` normalizes a pasted link or key.
- `jira-get.sh </rest/…>` is the sanctioned ad-hoc GET.
- `jira-slice.sh` prints one `## ` slice.
- The only WRITE is `jira-upload.sh`. A rare comment or transition goes through the Atlassian MCP
  under a human gate, never unattended.

**`state-log.sh <KEY> approve <token> [--at <ISO>] | start | line "<text>" | show`**

- The ONLY writer of `work/<KEY>/state.md`. Allow-listed, token-validated, idempotent.
- Record approvals through this script; a raw `echo … >> state.md` is denied by the auto-mode
  classifier as self-approval.
- Once the user has answered a gate, recording it is the agent's work — never handed back to the
  user to paste.

**`review-bundle.sh`**

- `review-bundle.sh` pre-computes the panel's inputs once; finders never run `git diff`.
  `--check` says FRESH / STALE because worktrees are shared with parallel sessions.

**`merge-to-dev.sh`** — the merge IS the integration point:

- `--push` verifies the MERGED tree (`tsc` + `npm run test:ci`, i.e. dev's suite) before pushing;
  `--verify` does the same with no push, keeping the green worktree for `--push --continue`.
- A per-KEY flock serializes runs on one ticket; different tickets merge in parallel.
- Red → exit 4; the worktree is kept at `.worktrees/.merge/<KEY>/`.
- Fixes go INTO the merge commit via `--push --continue`, not as a fix commit on the branch.
- Conflicts are resolved with the human-approved `--take-feature` / `--take-dev` / `--resolve`
  flags. Extend the script when a case is missing; the hook stays in force.

**`perf/perf.sh` · `best-of-n.sh` · `design-tokens.sh` · `spec-tamper.sh` · `scenarios-lint.sh` ·
`spec-coverage.sh` · `claude-db.sh` · `gb.sh` · `e2e.sh`** — see their headers; the skill or rule
that runs each one owns its usage.

## Models & the review panel

Models are set in each agent's frontmatter and in `~/.claude/settings.json`; read them there.

**`review-panel.js`**

- Finders and models are listed in the script; ONE refuter judges only blocking + security findings,
  the rest pass through labelled `unrefuted`.

**Invariants**

- A dead finder is a coverage gap, not a clean result.
- A missing refuter verdict is unverified, not refuted.
- `extensions` fails open.
- The workflow throws without a bundle.
- Every dimension earned its place on measured findings; measure its cost before cutting one.

## Agentic OS map (`.claude/`)

`ls .claude/{skills,agents,hooks,rules,scripts,workflows}` is the inventory. What the tree does not
tell you:

**Browser driving is `playwright-cli`**, a CLI over Bash (`skills/playwright-cli/`).

- Per-ticket sessions `-s=<KEY>`; never `close-all`. Run it from the workspace root.
- Profile: `.claude/e2e/cli.config.json`, handed over by `PLAYWRIGHT_MCP_CONFIG` in
  `settings.local.json` (`env`).
- Snapshots go to `.claude/e2e/.artifacts/cli/`, logins to `.claude/e2e/.state/`; shared with the
  e2e suite. `e2e.sh prune` is the housekeeping.

**Mods live in `skills/` too.** `skills/dev-diff/` has no SKILL.md: it is a function-hooks plugin
(the ticket's diff pane, `/dev-diff`) that Claude Code adopts from `.claude/skills/` in a trusted
interactive session (`dev-diff@skills-dir`), and every save hot-reloads it in every running session —
change a scratch copy, then move the files in (`skills/dev-diff/README.md`).

**`project.db` is an INDEX.**

- `bash .claude/scripts/claude-db.sh {stats|find|component|service|uses|route|endpoints|
  be-endpoints|be-schema|be-trace|contract|sql}` instead of grep + read.
- Verify `file:line` before editing; heed `⚠ STALE`.
- Its BE layer comes from the running backend's OpenAPI, so it no-ops while the local BE is down.
- The FE layer is `origin/main` — the base every ticket is cut from — read straight from git. It
  answers who injects / imports / renders a symbol (`uses`), which component a URL shows (`route
  /a/b/42`), and finds any exported symbol (`find`). The ticket's own changes are not in it: grep the
  worktree, or `claude-reseed.sh --repo <worktree>` + `CLAUDE_DB=<db> claude-db.sh …` for a per-tree index.
- Refresh: `claude-reseed.sh` (FE, ~6s, no-op when neither `origin/main` nor the parser moved) +
  `claude-be-index.sh` (BE, needs the local BE up). `/dev-research` and `/dev-plan` refresh it.

**The WebStorm MCP** is the semantic index for the backend + the main checkouts.

- `analyze_calls` / `get_symbol_info` / `search_symbol` with
  `projectPath: /home/ilya/WebstormProjects/ispeedtolead`. Works while the local BE is down.
- ⛔ `.worktrees/**` is excluded on purpose (inotify). An empty result there means "not indexed".
- Needs WebStorm open. A failed call is normal; fall back to grep.

**Feature flags**

- `bash .claude/scripts/gb.sh [status|orphans|show <flag>|doctor]` reconciles GrowthBook against
  the code.
- A flag that is off is `🟤 SKIPPED`.

**`specs/` is deployed truth**, grown only by `/dev-spec-sync`.

- `spec.md` files are written only by `/dev-spec-sync`; hand edits stay out.
- The terminal is the report surface: no HTML dashboards, no Artifact for reports.
- There is no `templates/`. Skeletons: FE-impact → `skills/dev-impact/fe-impact.md` · PR body (one paragraph + Jira link) →
  `skills/dev-push/SKILL.md` · phase report / state grammar → `rules/phase-report.md`.

**Config**

- All project config is in `.claude/settings.local.json`; MCP servers are in `~/.claude.json`
  (`figma` local scope, `webstorm` and `mongodb` user scope).
- Claude Code writes its own "always allow" grants into `settings.local.json` too.
- There is no `.mcp.json`; add a server with `claude mcp add … -s local|user`.
- Resolve unfamiliar Angular APIs from the codebase. The rules make choices current docs don't
  (typed reactive forms, SCSS + BEM), so `context7` / `angular-cli` are intentionally absent.

## Output style (every user-facing message)

Reports are written directly in the message; a Bash-piped render is invisible under focus mode.
Phase commands print no board and no report text: the status line is the board, and the phase's
result lives only in the selector's last (launch) question (`rules/phase-report.md` § 1).

**Formatting**

- `code` → commands and slash-skills, paths, env / host / port / branch, Jira status labels, flags.
- **bold** → ticket keys (**ISTL-7150**), PR / commit refs, and the ONE decision asked at a 🔒 gate.

**Dots — one legend everywhere**

- `🟢` done · `🔵` now · `🟡` todo · `🟠` attention (stays until acknowledged) · `🟤` skipped
  (with the reason) · `🔴` blocking / failed · `🔒` gate / `🔓` cleared · `∥` parallel · `▲` caveat (inside the selector the caveat is `🔵` — `rules/phase-report.md` § Markup).
- Only the filled family 🔴🟠🟡🟢🔵🟣🟤 (the white/black circles render broken).
- Exactly one space after every emoji. Rows are ragged: `<dot> <label> — <detail>`.

**Report shape**

- One-line header → dot-led bullets with bold keys and code commands → a hand-off line.
- The hand-off's recommendation is a bold key; its action is a code command.

**Links, always**

- Ticket: `[**ISTL-1234**](https://ispeedtolead.atlassian.net/browse/ISTL-1234)`
- PR: full URL, repo from `${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo`. Add the PR segment once a PR exists.
- Serve: `http://localhost:<port>`
- Plain paragraphs instead of blockquotes; `>` renders as a bar.

## Constraint (absolute)

Do NOT reference, read, target, or hardcode the `ispeedtolead-fe` sub-project's paths or config
(eslint / angular.json / `localhost:4200`). The Agentic OS discovers the Angular repo at runtime and
stays independent of it.
