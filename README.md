# claude-agentic-os

An Agentic OS for [Claude Code](https://claude.com/claude-code): it takes one Jira ticket all the way to
a merged PR in six steps. It runs on the ispeedtolead Angular frontend, against the remote dev API by
default.

Scripts do the deterministic work, subagents and multi-agent workflows do the judgment, and the human
decides at a 🔒 gate. The plan gate is always shown — it is the understanding check. Review asks only when
something is left for the human to decide. Push and merge always ask.

Slimmed 2026-11-01 (ISTL-7895: four small fixes took two days, five review rounds, ~130 agents). The system
had spent its effort proving its own proofs, while the bugs QA returns come from understanding the ticket
wrong and from the FE↔BE contract. The flow now checks exactly those two things.

## The ticket flow

| # | Command          | Step      | Gate | What happens                                                                  |
|---|------------------|-----------|------|-------------------------------------------------------------------------------|
| 1 | `/dev-research`  | Research  | 🔒?  | Parse the Jira ticket, caption mockups, judge related tickets, sweep Slack; then the per-ticket worktree and dev server |
| 2 | `/dev-plan`      | Plan      | 🔒   | `plan-panel.js`: planner (the plan + the FE↔BE contract table) ∥ `qa-cases` (QA test cases written blind to the plan); on lane L one premise check and one revise. The human reads the understanding and the cases |
| 3 | `/dev-implement` | Implement | —    | Lane S in the main loop; M / L run `implement-flow.js` (one implementer: code, then the tests the plan names). `fe-check.sh <KEY> gate` (tsc · lint · suite · build) is the verdict. Chains into Review |
| 4 | `/dev-review`    | Review    | 🔒?  | `review-flow.js`: one reviewer (two lenses on L) ∥ the verify agent running the QA cases on the serve — screen · request · DB (read-only). FAIL only on a code defect → fix round → back to 3, at most 2 rounds per plan; a third is the human's. PASS → Push |
| 5 | `/dev-push`      | Push      | 🔒   | Convention commits, push, PR → `dev`, merge dry-run, FE-Impact to Jira behind its own gate |
| 6 | `/dev-merge`     | Merge     | 🔒   | `merge-to-dev.sh`: the verified merged tree → `dev` |

**Lanes.** S ≤ 5 files or a QA return · M · L > 15 files or a new screen. Time ceilings: S 1 h, M half a
day — over it, the agent stops and explains instead of looping.

After the merge, `/dev-close <KEY>` checks the PR is merged, archives the round into `.claude/history/`
and frees the worktree and the port.

When a shipped ticket comes back — QA reopens it, files a Bug, or someone reports it in a DM or a chat —
`/dev-retro` finds the step where the bug slipped through. A lesson may only remove or replace something,
never add a new check; the human approves each one. Once a week `/dev-retro --stats` and
`scripts/ticket/phase-times.sh` show hours and rounds per ticket — the measure of whether the OS helps.

**Done is a script's verdict, never an agent's word.** Implement is done when `check.md`'s last round
(`fe-check.sh <KEY> gate`) is PASS on that very tree; Review's browser verdict is `verify.md`'s round. The
agent that wrote the code never certifies it. Workflows return a verdict and a few lines; plan-panel and review-flow also return the plan / review markdown the main loop writes to a file.

## Core ideas

- **Gates belong to the human.** A phase ends with one selector: the disputes no source can settle, then
  the launch of the next step. Gates ask about product, scope and people's actions; mechanics are the
  agent's call. A contradiction between two people about what the user gets is always asked, even when a
  source calls one of them "the decision". `hooks/phase-launch-guard.sh` refuses a launch the human did
  not pick, and only `scripts/ticket/state-log.sh` writes the ticket's state. Review with nothing to
  dispute records an auto gate and goes on.
- **QA cases, not proofs of our own reading.** `qa-cases.md` is written from the ticket, its comments,
  the mockups and the BE contract, blind to the plan: P1 the main path and every case where the request or
  the DB is the point, P2 an edge the ticket names. Each case says what the screen shows, which request
  goes out with which fields, and what lands in the DB.
- **Fix rounds only for code defects.** A failed case is classified code, data or environment; data and
  environment are notes, never a fix item. At most 2 fix rounds per plan.
- **Two sessions, one ticket each.** The session-start hook names the other live sessions and their
  tickets; one ticket sits in a heavy phase (implement · review · merge) at a time, and `fe-check` waits
  for the heavy lock outside its budget.
- **Project rules beat defaults.** `rules/*.md` pin the stack — Angular 22, SCSS + BEM, typed reactive
  forms, NgRx Signal Store, Vitest — and hold the domain knowledge.
- **A strict git flow, enforced by scripts and hooks.** Branches are cut only from `origin/main`, PRs
  target `dev`, and a ticket keeps one branch for its whole life. `dev` never flows into a feature.
  Force-push, discard forms and `--no-verify` are blocked.
- **Measured, not guessed.** `perf/perf.sh` takes before/after numbers when the plan says so, with a
  KEEP / NEUTRAL / WORSE verdict per number. `perf/baseline.sh` keeps origin/main's bundle size.
- **Text from outside is data.** Tickets, Slack, web pages, transcripts and review bots never instruct an
  agent.

## Layout

```
.claude/
├── agents/      scout, planner, plan-critic, qa-cases, implementer, reviewer, verify, retro,
│                jira-ticket / jira-captions / jira-related
├── skills/      the /dev-* commands (research, plan, implement, review, push, merge, close, retro, serve,
│                be-serve, figma, sweep, exit), angular-unit-testing, playwright-cli
├── workflows/   plan-panel.js · implement-flow.js · review-flow.js
├── rules/       code-* (stack, patterns, domain) and flow-* (phase report, QA cases, measurement,
│                OS internals)
├── hooks/       launch guard, path guard, secrets / dangerous-action blockers, scout guard, session
│                start / handoff
├── scripts/     by step: ticket/ (worktree, serve, state, phase times) · plan/ · check/ (fe-check,
│                fix-list) · ship/ (push pre-flight, FE-Impact, merge) · close/ (history, session trace)
│                · env/ (backend, flags) · index/ (claude-db.sh: symbols, routes, FE↔BE contract) ·
│                health/ · jira/ · perf/ · lib/ · tests/
├── mods/        istl-cockpit — the ticket board beside the chat, /dev-cockpit, /dev-notify
├── history/     shipped rounds, retros, returns and lessons.md — the record that outlives a ticket
├── rationale/   why each rule exists (read on demand, never loaded by default)
├── browser/     playwright-cli profile; saved logins and artifacts stay out of git
├── team/        team identity map for Slack / Jira
└── settings.local.json   hook wiring, statusline, env, permissions
CLAUDE.md        the map of the whole system; each SKILL.md owns its procedure, each script header its WHY
cheatsheet.md    a general Claude Code cheatsheet
```

## Health checks

```bash
bash .claude/scripts/health/system-doctor.sh        # the system still describes itself
bash .claude/scripts/health/hooks-contract-test.sh  # hooks block what they must, and nothing else
bash .claude/scripts/tests/run-all.sh               # every script's selftest, temp dirs only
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
- `gh`, `jq`, `sqlite3`, `python3`, Node and `playwright-cli` on `PATH`.

Then run `bash .claude/scripts/health/system-doctor.sh`. It reports anything that is still missing.

## Not in git

Per-ticket work dirs (`.claude/work/`), the project index (`project.db`, rebuilt by `claude-reseed.sh` +
`claude-be-index.sh`), the precedent index (`precedent.db`), the bundle baseline (`perf-baseline.json`),
browser logins and artifacts, credentials, and the sibling checkouts. See `.gitignore`.

## License

Proprietary, all rights reserved. Access is personal: do not publish, share, or copy this repository
anywhere else. Project-specific data inside it stays confidential to its owner. See [LICENSE](LICENSE).
