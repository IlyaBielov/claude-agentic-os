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

- Main session: `rules/phase-report.md` (no frontmatter) is always resident; `rules/dev-db.md` loads
  on `.claude/work/**` / `e2e/**` / `specs/**` (the planner and verify agent read it themselves);
  `rules/tdd-bdd.md` loads on scenarios / plans / specs / the e2e suite / the rounds files; the rest
  load by `paths:`.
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
| 1  | `/dev-research`  | Research    | 🔒?  | `research`        | `jira-ticket`, `jira-captions`, `jira-related`, `digest-editor` · `claude-reseed.sh` |
| 2  | `/dev-workspace` | Workspace   | —    | `workspace`       | `worktree-setup` · `worktree-serve`                                              |
| 3  | `/dev-plan`      | Plan        | 🔒   | `analyze`, `plan` | `scout` → `planner`                                                              |
| 4  | `/dev-specs`     | Specs (RED) | 🔒   | `certify`         | `spec-author` — 🟤 skipped if 0 unit scenarios                                   |
| 5  | `/dev-implement` | Implement   | 🔒   | `implement`       | `implementer` — gate = SCOPE vs `plan.md` (quality is step 7)                    |
| 6  | `/dev-e2e`       | Verify      | 🔒   | `verify`          | verify agent · `e2e.sh`                                                          |
| 7  | `/dev-review`    | Review      | 🔒   | `review`          | `reviewer`, or `workflows/review-panel.js` via the Workflow tool                 |
| 8  | `/dev-push`      | Commit & PR | 🔒   | `ship`            | lint-parity · full suite ∥ e2e `--all --diff` · commit · `--push`: `gh pr create --base dev` · merge dry-run |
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
- Before any `rm -rf work/<KEY>/`, `history.sh archive <KEY>` snapshots a shipped round into
  `.claude/history/<KEY>/r<N>/` (tracked): QA tests `dev` after the teardown, and a returned ticket is
  analyzed from that snapshot.
- `/dev-ticket-close` covers the remainder: shipped-but-unsynced tickets and spec-less worktrees.

### 3. Git flow (absolute)

- Cut from `origin/main` only; script + hook enforce it.
- PRs always target `dev`.
- **One branch per ticket for its whole life**: a ticket already in `dev` that needs a fix gets more
  commits on the SAME branch and is re-merged. The single exception is a ticket already in `main` — a
  follow-up cuts a fresh branch from `origin/main`.
- `dev` never flows into a feature: `merge` / `rebase` / `pull` / `reset` of an integration ref into a
  feature branch is refused by `hooks/dangerous-actions-blocker.sh`.
- Rebase onto `origin/main` only while no commit of the branch is in `dev`; conflicts with `dev` are
  resolved in the merge commit by `merge-to-dev.sh`.
- `NEEDS-DECISION` / `REFUSED` from a script means the rule is right: stop and ask.

The full rules — released detection, resurrection, `WORKTREE_BRANCH`, fix-only-on-dev — live in
`skills/dev-workspace/SKILL.md` and the header of `scripts/lib/git-branch.sh`.

### 4. BDD → TDD → capability-spec loop

Owner: `rules/tdd-bdd.md`. An all-`unit` ticket may skip runtime verify for cause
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
| Shipped ticket came back | `/dev-retro <KEY> [link \| text]` · `<link \| text>` · `--scan` · `--stats` |
| Durable acceptance tests | `/dev-e2e [author \| run \| heal \| baseline \| status]` · `e2e.sh coverage` |

- You pick the KEY. Each phase ends in a selector whose launch options name the next command
  (`rules/phase-report.md`) — there is no `▸ Next` line.
- Refetch is probe-first: unchanged = zero re-parse, same branch, same port.
- The command name IS the entry point; `k/10` on the status line says where you are.
- Ad-hoc commands run with no work dir. Review is read-only. Push only with `--push` + a second
  confirmation. A hook rejection means STOP — never `--no-verify`.
- The e2e suite lives in `.claude/e2e/<capability>/`, anchored to the capability so it survives
  teardown. It is local-only, so `status` (staleness) is part of reading a verdict.
- A ticket's tests stay `<capability>/<KEY>.pending.spec.ts` (run only under `--key <KEY>`) until
  `/dev-spec-sync` promotes them with the delta: the suite and `spec.md` change in one step, linked
  by name (describe = Requirement, test = Scenario). `e2e.sh coverage | check | promote` read that link.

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

What each check covers: `rules/os-internals.md` § Health checks.

### Shipping and teardown

| When                     | Do                                                  |
|--------------------------|-----------------------------------------------------|
| Merge PR → dev (step 10) | `/dev-merge <KEY \| branch> [--push]`               |
| After the PR merges      | `/dev-spec-sync <KEY> [--force]` (no arg = sweep)   |
| Cleanup                  | `/dev-ticket-close [KEY] [--force] [--keep-branch]` |
| Before `/exit`           | `/dev-exit [KEY \| --all]`                          |

- **dev-ticket-close**: `-D` only when `-d` refuses AND merge is verified.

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
- Blocking review findings loop back to implement; the review-round cap and the fix-round count are
  defined once, in `rules/phase-report.md` § Loop budget.
- **Self-improvement from returns.** A bug reported after we shipped is filed in
  `.claude/history/<KEY>/returns.md`; `/dev-retro` finds the step it slipped through (`retro` agent,
  from the archived round) and the user approves at most one class-level lesson per escape. Lessons
  edit a script / agent / rule, or become a capability `brief` the planner gets for that area
  (`history/README.md`). The system never edits its own rules without that gate.
- `/dev-best-of-n <KEY> plan|fix` (3 blind-scored candidates) is offered, never run unasked, at two
  points only: a `[fork]` Decision at Plan, and a defect that beat one attempt with a reproducing spec.
  The skill owns the conditions; `best-of-n.sh` gives `fix` candidates their own worktrees.
- Spec-tamper (final specs vs the frozen `specs.red/`, `spec-tamper.sh`) and delta-conformance
  (phantom MODIFIED / REMOVED, undeclared regression) are BLOCKING.
- A red full suite at step 8 goes back to implement; only a green suite is pushed.
- PR assignee is always set; `gh api` is the fallback when `gh pr edit` fails.

## Scripts, hooks, tools — what binds at runtime

The internals (every hook, every script contract, the review panel, the `.claude/` map, project.db,
config) live in `rules/os-internals.md`, which loads when you touch `.claude/{scripts,hooks,agents,
workflows}/**`, `.claude/settings.local.json` or `.claude/e2e/*.ts` (not on a skill: a phase must not
drag it in); the artifact table lives in `rules/artifacts.md`, which loads on `.claude/work/**` only.
What binds on every call:

- **Bash shape under auto mode:** absolute paths only; `git -C <dir>` for git. A
  `cd <dir>; grep|sed|cat <relative>` shape makes the permission layer prompt.
- A script's last line is its verdict: `READY:` proceed · `NEEDS-DECISION (…)` / `REFUSED:` stop and
  ask · `ERROR:` stop and report.
- `worktree-serve.sh` and `fe-check.sh` are plain foreground calls — never `run_in_background`, never
  polled (`pgrep -f "ng test"` matches its own loop and hangs the phase). `fe-check.sh <KEY> [tsc]
  [lint] [fix] [test [<spec>…]]` is the ONLY way agents run tsc / lint / unit specs. One named
  exception: `/dev-push`'s pre-flight lints against `origin/dev` (CI's base) and runs the FULL suite
  (`fe-check.sh test` runs only the affected specs) from its own snippet.
- `state-log.sh` is the ONLY writer of `work/<KEY>/state.md` — `hooks/path-guard.sh` refuses every
  other write to it (a raw `echo … >>`, an Edit, a `python3 -c` append) as self-approval; once the user
  has answered a gate, recording it through the script is the agent's work.
- Backend processes only through `be-serve.sh` / `be-stop.sh` / `be-status.sh` / `be-sync.sh`.
  `.env` files and `.jira-creds` are user-owned and hook-blocked (`secrets-read-blocker.sh`); a jq
  path like `.env` trips it too — rephrase.
- Jira READS go through `scripts/jira/` (`jira-fetch.sh` is the only parser, `jira-get.sh` the ad-hoc
  GET); the only WRITE is `jira-upload.sh`; a rare comment or transition goes through the Atlassian MCP
  under a human gate.
- Code questions: `bash .claude/scripts/claude-db.sh {find|uses|route|component|…}` (project.db indexes
  `origin/main` — the ticket's own diff is not in it); the WebStorm MCP for the backend
  (`projectPath: /home/ilya/WebstormProjects/ispeedtolead`, `.worktrees/**` is not indexed).
- Browser: `playwright-cli` sessions `-s=<KEY>`, never `close-all`, run from the workspace root.
- Feature flags: `bash .claude/scripts/gb.sh`; a flag that is off is `🟤 SKIPPED`.
- The terminal is the report surface: no HTML dashboards, no Artifact for reports. `specs/*/spec.md`
  is written only by `/dev-spec-sync` (`hooks/path-guard.sh` refuses a write outside that phase).
  Unfamiliar Angular APIs are resolved from the codebase
  (`context7` / `angular-cli` are absent on purpose).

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
