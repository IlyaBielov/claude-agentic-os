---
paths:
  - ".claude/scripts/**"
  - ".claude/hooks/**"
  - ".claude/agents/**"
  - ".claude/workflows/**"
  - ".claude/settings.local.json"
  - ".claude/e2e/*.ts"
---
# Agentic OS internals — hooks, script contracts, the review panel, the `.claude/` map

Moved out of the root `CLAUDE.md` so a ticket session does not carry them every turn; they load when
the OS itself is read or changed. What binds on every call stays in `CLAUDE.md` § Scripts, hooks,
tools.

## Health checks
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
- **spec-coverage** compares prose (living spec) vs proof (e2e) vs unit specs per capability
  (`--cap <c>` for one capability's detail). `e2e-coverage.py` resolves each test id a Provenance line
  cites against the e2e repo — on `origin/main` · in review on the ticket's branch · missing — and counts
  the frozen suite by name. It is a priority list.
- **scenarios-lint** catches malformed delta headings (spec-sync drops those requirements
  SILENTLY), phantom MODIFIED / REMOVED, scenario-less requirements.
- **ac-status** ticks the acceptance criteria with the `/dev-hud` pane's own parser
  (`skills/dev-hud/hooks/criteria.ts`) and names every disagreement between plan.md fates, the spec map
  and verify.md row names — the pane shows the same findings live (its watcher re-reads `work/<KEY>/`
  every 2 s), so a gate's per-AC table and the pane cannot drift.

## Hooks (`.claude/hooks/`, wired in `settings.local.json`)

**Bash shape under auto mode:** absolute paths only; `git -C <dir>` for git. A
`cd <dir>; grep|sed|cat <relative>` shape makes the permission layer prompt.

| Hook                                                 | Does                                    |
|------------------------------------------------------|-----------------------------------------|
| `secrets-read-blocker.sh`                            | blocks reads of secret files (Bash, Read, Grep, WebStorm MCP readers) |
| `phase-launch-guard.sh`                              | phase skill launches only from a pick   |
| `dangerous-actions-blocker.sh`                       | blocks destructive commands             |
| `path-guard.sh`                                      | `state.md` only via `state-log.sh`; `spec.md` only inside `/dev-spec-sync` |
| `spec-nudge.sh`                                      | non-blocking missing-spec hint          |
| `session-handoff-end.sh` / `session-resume-start.sh` | write and inject the resume handoff — SessionStart fires on `startup`, `resume`, `clear` AND `compact`; SessionEnd on every reason. A row carries `e2e-tests N uncommitted · M unpushed` for the ticket's e2e worktree; an e2e worktree without an FE one gets its own row |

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
  `merge` / `rebase` / `pull` / `reset` onto an integration ref (dev never flows into a feature),
  `--no-verify` / `commit -n` / a redirected `core.hooksPath` (a hook rejection means STOP),
  `curl | sh`, dropDatabase. Additionally: `--remote-dev` on `worktree-serve.sh` unless the user's
  last typed prompt asks for it; running an UNTRACKED script under `.claude/scripts/` (a freshly
  written script must be `git add`ed first — staged counts); the discard forms `git checkout -- .` /
  `checkout -f` / `restore --worktree` / `stash drop|clear` / `reset --keep`; `push +ref` and `-uf`.
  Command-boundary anchored (a newline counts as a boundary), sees
  through git's global options (`git -C <dir>`, `-c k=v`), skips data heredoc bodies but not a
  heredoc fed to a shell. Fail-open on parse errors.
- **path-guard** (`Write|Edit|MultiEdit|NotebookEdit|Bash`) is the mechanical half of two single-writer
  rules: `work/<KEY>/state.md` changes only through `state-log.sh` (any other write — an Edit, `echo >>`,
  `python3 -c`, `sed -i`, `cp` — is a self-approved gate and is refused), and `specs/<cap>/spec.md`
  changes only while `/dev-spec-sync` is the last phase launched in the session's transcript (a Skill
  call or a typed command). Reads pass. Fail-open when neither file is named; fail-closed when one is
  and python3 is missing or the judge crashes. Additionally refuses: `rm -rf .claude/work/<KEY>` of a
  shipped ticket with no newer round in `.claude/history/<KEY>/` (archive first — `history.sh archive`),
  and Write/Edit/Bash writes to `.claude/hooks/*`, `.claude/settings.local.json` and
  `hooks-contract-test.sh` unless the user's last typed prompt names hooks / settings / doctor or the
  file itself — the OS is developed through Claude, so the user's own words are the key.
- **Permissions are narrow on purpose.** `python3 -c`, `node -e`, `bash /tmp/…`, `claude mcp`, `gh api`
  and a bare `gh pr *` are NOT allow-listed (removed 2026-10-09): each is arbitrary execution or an
  outward write, and under auto mode the classifier judges them per call. `bash .claude/scripts/*` stays
  allow-listed — that is why every hook above must fail closed on its own invariant.
- **No per-edit lint hook** (removed 2026-10-06: ~4.5 s per Edit, duplicated by the implementer's
  self-check, `/dev-push` lint-parity, husky lint-staged and CI `ng lint`).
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

**`state-log.sh <KEY> approve <token> [--at <ISO> | --if-pending | --next-round] | start | begin <token> | line "<text>" | status [token]`**

- The ONLY writer of `work/<KEY>/state.md`. Allow-listed, token-validated, idempotent.
- Record approvals through this script; every other write to `state.md` (a raw `echo … >>`, an Edit,
  an interpreter append) is refused by `hooks/path-guard.sh` as self-approval.
- Once the user has answered a gate, recording it is the agent's work — never handed back to the
  user to paste.

**`review-bundle.sh`**

- `review-bundle.sh` pre-computes the panel's inputs once; finders never run `git diff`.
  `--check` says FRESH / STALE because worktrees are shared with parallel sessions.

**`merge-to-dev.sh`** — contract in `skills/dev-merge/SKILL.md`. A conflict case its flags do not
cover → extend the script; the hook stays in force.

**`fe-check.sh <KEY> [tsc] [lint] [fix] [test [<spec>…]] [suite]`** — the ONLY way agents run tsc /
lint / unit specs: one foreground call, 540 s deadline, ng-test lock taken, last line `RESULT: PASS | FAIL |
TIMEOUT`. Never backgrounded (except `/dev-push`'s `suite ∥ e2e` job), never polled (`pgrep -f "ng test"`
matches its own loop and hangs the phase). A PASS is cached per step under the worktree's tree id
(`lib/ws.sh tree_id`) + `origin/main` + `origin/dev`: the same code is never checked twice — Implement
runs `fix tsc suite` once per round, `/dev-push` gets `cached`. `FE_CHECK_NO_CACHE=1` bypasses it.

**`ac-ledger.sh <KEY> [plan|open]`** — the verify round's checklist from files: a runtime scenario is
re-driven only when it has no row, was not PASS / 🟤, or a file in its spec-map `Files` cell changed since
the round that judged it (its `tree <sha>`); an unmapped changed file → full round. `open` writes the
round header + carried rows into `verify.md`, so carried rows keep their scenario's exact name.

**`history.sh`** — the ONLY writer of `.claude/history/` (rounds, `returns.md`, `lessons.md`; the
`retro` agent writes its own `retro-<n>.md`, a return's or a session's — `kind: session`). `stats` adds
the session retros' `## Тертя` up by class and, for `system`, by the Agentic OS file they name.
`archive <KEY>` runs before every `rm -rf work/<KEY>/` (spec-sync, ticket-close) and must answer
`ARCHIVED` / `SKIP`; anything else stops the teardown.
`scan-jira` reads through `jira/jira-get.sh`; Slack is searched by the main loop (`/dev-retro`).

**`session-trace.sh <KEY> [--out <f>] · --at <src>`** — step 11's input: every Claude Code transcript
(+ its subagents) that worked on the KEY, inside the round's `state.md` window, as a numbered friction
timeline (REFUSED · hook · denied · error · slow · loop · compact · a gate answered off the recommendation
· text the user had to type · a `!` command they ran) with per-phase active time vs human wait. Read-only,
deterministic; a session with no phase command for the KEY is listed, its events dropped (`--all`).

**`e2e.sh`** — the company e2e repo's runner (`rules/e2e-repo.md`): `setup` / `teardown` / `pr` end in
`READY:` / `REFUSED:` / `ERROR:`; `run own|affected|ticket|<spec>… --key <KEY>` exits 0 pass · 1 fail · 2
usage · 3 environment, and is ONE plain foreground call (`timeout: 600000`) — except the two main-loop
background jobs named in their skills: `/dev-push`'s `suite ∥ e2e` and `/dev-e2e`'s round suite, which
runs next to the verify agent's leg 1 (`skills/dev-e2e/SKILL.md` step 4). `e2e-affected.py` picks the
specs, `e2e-gateway.mjs` (:3005, started on demand) joins `/api` and `/api/v2` for their API client.
`e2e-legacy.sh` (+ `e2e-trace.py`, `e2e-record.py`) is the frozen `.claude/e2e/` suite — out of the flow, not ported;
`e2e-coverage.py` still imports `e2e-trace.py`'s spec parser.

**`perf/perf.sh` · `best-of-n.sh` · `design-tokens.sh` · `spec-tamper.sh` · `scenarios-lint.sh` · `ac-status.sh` · `ac-ledger.sh` ·
`spec-coverage.sh` · `claude-db.sh` · `gb.sh`** — see their headers; the skill or rule
that runs each one owns its usage.

## Models & the review panel

Models are set in each agent's frontmatter and in `~/.claude/settings.json`; read them there.

**`review-panel.js`**

- Finders and models are listed in the script; ONE refuter judges only blocking + security findings,
  the rest pass through labelled `unrefuted`.

**`verify-visual.js`** (step 6, `visual: workflow`, ≥2 Figma frames)

- One judge per frame over two static PNGs + the node's token table from `design.md`; no browser, so
  judges cannot disturb each other. The verify agent screenshots in leg 1 and writes the rows in leg 2.
- A dead judge is `UNCHECKED` (re-judged by the agent), never PASS; `UNUSABLE` = the screenshot shows
  the wrong state, never FAIL.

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
- Snapshots go to `.claude/e2e/.artifacts/cli/`, logins to `.claude/e2e/.state/` (verify and `perf.sh`;
  the company suite logs in by itself). `e2e.sh prune` is the housekeeping.

**Mods live in `skills/` too.** `skills/dev-hud/` has no SKILL.md: it is a function-hooks plugin
(the ticket's HUD pane, `/dev-hud`) that Claude Code adopts from `.claude/skills/` in a trusted
interactive session (`dev-hud@skills-dir`), and every save hot-reloads it in every running session —
change a scratch copy, then move the files in (`skills/dev-hud/README.md`).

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
