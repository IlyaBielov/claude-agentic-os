# claude-agentic-os

An Agentic OS for [Claude Code](https://claude.com/claude-code): it takes one Jira ticket all the way to
a merged PR in 10 phases. A human approves the result of each phase before the next one starts. It
runs on the ispeedtolead Angular frontend and its local backend.

Scripts do the deterministic work, tiered subagents do the judgment, and the human makes every decision
at a 🔒 gate.

## The ticket flow

| #  | Command          | Step        | Gate | What happens                                                                |
|----|------------------|-------------|------|-----------------------------------------------------------------------------|
| 1  | `/dev-research`  | Research    | 🔒?  | Parse the Jira ticket, caption mockups, judge related tickets, sweep Slack   |
| 2  | `/dev-workspace` | Workspace   | —    | Per-ticket git worktree from `origin/main`, dev server on a stable port      |
| 3  | `/dev-plan`      | Plan        | 🔒   | File-level plan + BDD scenarios as a delta against the living spec           |
| 4  | `/dev-specs`     | Specs (RED) | 🔒   | Failing unit specs written from the scenarios, frozen against tampering      |
| 5  | `/dev-implement` | Implement   | 🔒   | Minimum code to turn the specs green; the gate checks scope vs the plan      |
| 6  | `/dev-e2e`       | Verify      | 🔒   | Drive the running app, compare with Figma, leave a durable e2e test behind   |
| 7  | `/dev-review`    | Review      | 🔒   | Parallel review panel; an adversarial refuter checks the blocking findings   |
| 8  | `/dev-push`      | Commit & PR | 🔒   | Lint parity, full suite + e2e, convention commits, PR against `dev`          |
| 9  | `/dev-impact`    | FE-Impact   | 🔒   | Report for QA / BE / PM attached to the Jira ticket                          |
| 10 | `/dev-merge`     | Merge       | 🔒   | Merge into `dev` after the merged tree passes `tsc` and the unit suite       |

After the merge, `/dev-spec-sync` folds the ticket's scenario delta into the living capability spec,
archives the round into `.claude/history/` and removes the worktree and the work dir.

When a shipped ticket comes back — QA reopens it, files a Bug, or someone reports it in a DM or a chat —
`/dev-retro` finds the step where the bug slipped through and proposes one lesson per escape. Approved
lessons change a script, an agent or a rule, or reach the planner for later tickets in the same area.
The system improves ticket by ticket, and only through a human gate.

## Core ideas

- **Gates belong to the human.** Each phase ends with one selector that holds the report, the judgment
  calls worth disputing, and the launch of the next phase. `hooks/phase-launch-guard.sh` refuses to
  start a phase without that pick, and only `scripts/state-log.sh` can record an approval.
- **BDD → TDD → feature.** Approved scenarios are the contract. Specs must fail for the right reason
  before any feature code exists, and the implementer may never weaken a spec to pass.
- **Living capability specs.** `specs/<capability>/spec.md` describes what the app actually does
  today. A ticket changes it only through an explicit ADDED / MODIFIED / REMOVED delta, merged in after
  the PR ships. `e2e/<capability>/` holds the same truth as runnable Playwright tests.
- **Project rules beat defaults.** `rules/*.md` pin the stack choices: Angular 22, SCSS + BEM, typed
  reactive forms, NgRx Signal Store, Vitest. They also hold domain knowledge. Every agent writes code
  that fits the existing codebase.
- **A strict git flow, enforced by scripts and hooks.** Branches are cut only from `origin/main`, PRs
  target `dev`, and a ticket keeps one branch for its whole life. Force-push and destructive commands
  are blocked.

## Layout

```
.claude/
├── agents/      subagents: scout, planner, spec-author, implementer, verify, reviewer, jira-*
├── skills/      the /dev-* phase and environment commands, angular-unit-testing, playwright-cli,
│                dev-hud (the ticket's HUD mod)
├── rules/       stack, patterns, domain, phase-report and state-machine rules
├── hooks/       launch guard, secrets / dangerous-action blockers, eslint gate, session handoff
├── scripts/     worktree, serve, backend, Jira, merge, review-bundle, perf, project index, statusline
├── workflows/   review-panel.js — the multi-agent review panel
├── specs/       living capability specs: deployed truth, written only by /dev-spec-sync
├── e2e/         capability-anchored Playwright suite
├── team/        team identity map for Slack / Jira
└── settings.local.json   hook wiring, statusline, env, permissions
CLAUDE.md        the map of the whole system; each SKILL.md owns its procedure
cheatsheet.md    the human quick reference
```

## Health checks

```bash
bash .claude/scripts/system-doctor.sh        # the system still describes itself correctly
bash .claude/scripts/hooks-contract-test.sh  # hooks block what they must, and nothing else
bash .claude/scripts/spec-coverage.sh        # living spec vs e2e vs unit specs, per capability
```

## Setup

The repo is the workspace root. The product repos sit next to `.claude/` and are ignored here:

```
ispeedtolead/
├── .claude/          ← this repo
├── CLAUDE.md         ← this repo
├── ispeedtolead-fe/  ← its own repo; FE ticket work happens in .worktrees/<KEY>/
├── ispeedtolead-be/  ← its own repo; legacy BE :3000
├── istl-monorepo/    ← its own repo; NestJS monorepo :3001, search-service :3002
└── .worktrees/       ← per-ticket worktrees, created by worktree-setup.sh
```

To set up a new machine, clone the repo into the existing workspace folder:

```bash
cd ispeedtolead
git init -b main
git remote add origin git@github.com:IlyaBielov/claude-agentic-os.git
git fetch origin && git checkout -t origin/main
```

Then provide what stays out of git:

- `.claude/.jira-creds` and `.claude/.istl-creds`: Jira API access and the dev test accounts.
- MCP servers in `~/.claude.json`: `mongodb` and `webstorm` at user scope, `figma` at local scope.
- `npm ci` in `.claude/e2e/` for the Playwright suite.
- `gh`, `jq`, `python3` and Node on `PATH`.

Then run `bash .claude/scripts/system-doctor.sh`. It reports anything that is still missing.

## Not in git

Per-ticket work dirs (`.claude/work/`), the project index (`project.db`, regenerated by
`claude-reseed.sh`), e2e logins and artifacts, credentials, and the sibling checkouts. See `.gitignore`.

## License

Proprietary, all rights reserved. Access is personal: do not publish, share, or copy this repository
anywhere else. Project-specific data inside it stays confidential to its owner. See [LICENSE](LICENSE).
