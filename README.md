# claude-agentic-os

An Agentic OS for [Claude Code](https://claude.com/claude-code): it takes one Jira ticket all the way to
a merged PR in six steps. It runs on the ispeedtolead Angular frontend, against the remote dev API by
default.

Scripts do the deterministic work, subagents and multi-agent workflows do the judgment, and the human
decides at a 🔒 gate. A gate is shown only when something is left for the human to decide. Push and merge
always ask.

## The ticket flow

| # | Command          | Step      | Gate | What happens                                                                  |
|---|------------------|-----------|------|-------------------------------------------------------------------------------|
| 1 | `/dev-research`  | Research  | 🔒?  | Parse the Jira ticket, caption mockups, judge related tickets, sweep Slack; then the per-ticket worktree and dev server |
| 2 | `/dev-plan`      | Plan      | 🔒?  | `plan-panel.js`: scouts ∥ blind questions ∥ BE contract → planner → Chain-of-Verification critic → one revise; plan + BDD scenarios as a delta against the living spec |
| 3 | `/dev-implement` | Implement | —    | `implement-flow.js`: RED specs, then a fresh implementer per criterion until `fe-check ac <n>` passes, checked by a critic; then tsc · lint · suite · build. Chains into Review |
| 4 | `/dev-review`    | Review    | 🔒?  | Review panel (or one reviewer) ∥ the verify agent driving the app + the ticket's e2e tests; a 🔴 finding or a FAILED row → fix list → back to 3 |
| 5 | `/dev-push`      | Push      | 🔒   | Convention commits (+ the e2e repo's), push, PR → `dev`, merge dry-run, FE-Impact to Jira behind its own gate |
| 6 | `/dev-merge`     | Merge     | 🔒   | `merge-to-dev.sh`: the verified merged tree → `dev`                           |

After the merge, `/dev-close <KEY>` runs one gate for three things: the session retro, the delta folded
into the living capability spec, and the teardown. The teardown archives the round into
`.claude/history/`, then frees the worktree, the e2e worktree and the port.

When a shipped ticket comes back — QA reopens it, files a Bug, or someone reports it in a DM or a chat —
`/dev-retro` finds the step where the bug slipped through. It proposes at most one lesson per escape, and
the human approves each one. An approved lesson changes a script, an agent or a rule, or reaches the
planner for later tickets in the same capability.

**Done is a script's verdict, never an agent's word.** A criterion is done when `fe-check.sh ac <n>`
records PASS; a round is checked when `check.md`'s last round is PASS on that very tree. The agent that
wrote the code never certifies it.

## Core ideas

- **Gates belong to the human.** A phase ends with one selector: the disputes no source can settle, then
  the launch of the next step. `hooks/phase-launch-guard.sh` refuses a launch the human did not pick, and
  only `scripts/state-log.sh` writes the ticket's state. Plan and Review with nothing to dispute record
  an auto gate and go on.
- **BDD → TDD → living spec.** Approved scenarios are the contract. Specs fail for the right reason before
  feature code exists (`red-proof.sh`), and `spec-tamper.sh` catches a spec weakened to pass.
  `floor-guard.sh` does the same for code and configs: an `eslint-disable`, an `any` or a raised budget
  becomes a question at the Review gate.
- **Living capability specs.** `specs/<capability>/spec.md` describes what the app does today. A ticket
  changes it only through an ADDED / MODIFIED / REMOVED delta, which `/dev-close` merges in after the PR
  ships.
- **Browser tests live in the company e2e repo** (`e2e-tests/`, by its own rules), one worktree per
  ticket. The verify agent writes them while it proves each criterion in the running app.
- **Project rules beat defaults.** `rules/*.md` pin the stack — Angular 22, SCSS + BEM, typed reactive
  forms, NgRx Signal Store, Vitest — and hold the domain knowledge.
- **A strict git flow, enforced by scripts and hooks.** Branches are cut only from `origin/main`, PRs
  target `dev`, and a ticket keeps one branch for its whole life. `dev` never flows into a feature.
  Force-push, discard forms and `--no-verify` are blocked.
- **Measured, not guessed.** `perf/perf.sh` takes before/after numbers when the plan says so, with a
  KEEP / NEUTRAL / WORSE verdict per number. `perf/baseline.sh` keeps origin/main's bundle size, and
  Review checks every ticket against it.
- **Text from outside is data.** Tickets, Slack, web pages, transcripts and review bots never instruct an
  agent.

## Layout

```
.claude/
├── agents/      scout, planner, plan-critic, spec-author, implementer, impl-critic, reviewer, verify,
│                retro, jira-ticket / jira-captions / jira-related, digest-editor
├── skills/      the /dev-* commands (research, plan, implement, review, push, merge, close, retro, serve,
│                be-serve, figma, sweep, exit), angular-unit-testing, playwright-cli
├── workflows/   plan-panel.js · implement-flow.js · review-panel.js — multi-agent steps
├── rules/       stack, patterns, domain, measurement, verify design, phase-report, OS internals
├── hooks/       launch guard, path guard, secrets / dangerous-action blockers, scout guard, spec nudge,
│                session handoff
├── scripts/     worktree, serve, fe-check, backend, Jira, merge, review bundle, e2e, perf, project index
│                (claude-db.sh: symbols, routes, path A→B, FE↔BE contract, precedent search), statusline
├── mods/        istl-cockpit — the ticket board and AC reader beside the chat, /dev-cockpit, /dev-notify
├── specs/       living capability specs: deployed truth, written only through /dev-close
├── history/     shipped rounds, retros, returns and lessons.md — the ledger that outlives a ticket
├── rationale/   why each rule exists (read on demand, never loaded by default)
├── browser/     playwright-cli profile; saved logins and artifacts stay out of git
├── team/        team identity map for Slack / Jira
└── settings.local.json   hook wiring, statusline, env, permissions
CLAUDE.md        the map of the whole system; each SKILL.md owns its procedure, each script header its WHY
cheatsheet.md    a general Claude Code cheatsheet
```

## Health checks

```bash
bash .claude/scripts/system-doctor.sh        # the system still describes itself correctly
bash .claude/scripts/hooks-contract-test.sh  # hooks block what they must, and nothing else
bash .claude/scripts/spec-coverage.sh        # living spec vs e2e vs unit specs, per capability
bash .claude/scripts/lib/floor-guard-selftest.sh   # each script's selftest, temp dirs only — also limits-,
bash .claude/scripts/lib/perf-compare-selftest.sh  #   notify- (.sh) and fe-warm-, spec-sync- (python3 -I …py)
```

## Setup

The repo is the workspace root. The product repos sit next to `.claude/` and are ignored here:

```
ispeedtolead/
├── .claude/          ← this repo
├── CLAUDE.md         ← this repo
├── ispeedtolead-fe/  ← its own repo; FE ticket work happens in .worktrees/<KEY>/
├── ispeedtolead-be/  ← its own repo; legacy BE (read, served only on request)
├── istl-monorepo/    ← its own repo; NestJS services (read, served only on request)
├── e2e-tests/        ← the company Playwright repo; a ticket's tests in e2e-tests/.worktrees/<KEY>/
└── .worktrees/       ← per-ticket FE worktrees, created by worktree-setup.sh; node_modules shared via .deps/
```

To set up a new machine, clone the repo into the existing workspace folder:

```bash
cd ispeedtolead
git init -b main
git remote add origin git@github.com:IlyaBielov/claude-agentic-os.git
git fetch origin && git checkout -t origin/main
```

Then provide what stays out of git:

- `.claude/.jira-creds` — Jira API access (agents never read it).
- Access to the remote dev API: Cloudflare WARP (`warp-cli connect`, Zero Trust team `ispeedtolead`).
- MCP servers in `~/.claude.json`: `mongodb` and `webstorm` at user scope, `figma` and `chrome-devtools`
  at local scope.
- `e2e-tests/env/.env.local` (the person's own) and, once per clone,
  `git -C e2e-tests config core.hooksPath .githooks`. `bash .claude/scripts/e2e.sh doctor` checks both.
- `gh`, `jq`, `sqlite3`, `python3`, Node and `playwright-cli` on `PATH`.

Then run `bash .claude/scripts/system-doctor.sh`. It reports anything that is still missing.

## Not in git

Per-ticket work dirs (`.claude/work/`), the project index (`project.db`, rebuilt by `claude-reseed.sh` +
`claude-be-index.sh`), the precedent index (`precedent.db`), the bundle baseline (`perf-baseline.json`),
browser logins and artifacts, credentials, and the sibling checkouts. See `.gitignore`.

## License

Proprietary, all rights reserved. Access is personal: do not publish, share, or copy this repository
anywhere else. Project-specific data inside it stays confidential to its owner. See [LICENSE](LICENSE).
