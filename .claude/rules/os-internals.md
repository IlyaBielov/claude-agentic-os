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
- **fe-warm-selftest** (`python3 -I .claude/scripts/lib/fe-warm-selftest.py`, ~8 s, no worktree) drives
  the warm runner's reader through synthetic watcher logs (pass / fail tally, waits, build failure, a
  deleted or unknown spec, a dead runner, a failed merge) and the wrapper + reader end to end on a
  stand-in `ng` (`FE_WARM_NG`): full run, prime, red edit, log rotation, a clean exit on SIGTERM. Run
  it after touching `lib/fe-warm.py` or `lib/fe-warm.sh`; never
  test the runner on a live ticket's worktree — a parallel session may own it (`cold` kills its runner).
- **limits-selftest** (`bash .claude/scripts/lib/limits-selftest.sh`, ~10 s, temp dirs only) — `fe-check`'s
  `ac_path` (the `src/…` → `rc/…` bug), the heavy lock (serial · nested · wait 75 · timeout 124 · the fd never
  inherited), `res_check` caps, `e2e-affected.py planned`, `stylelint-diff.py`. Run it after touching
  `lib/heavy.sh`, `res-guard.sh`, fe-check's `ac` parsing, the `planned` mode or the stylelint filter.
- **spec-sync-selftest** (`python3 -I .claude/scripts/lib/spec-sync-selftest.py`, ~2 s, temp dirs only)
  drives `spec-sync.sh` through synthetic deltas: ADDED placement before a later `## ` section, layout,
  provenance per route (unit · e2e · e2e-todo · check, `|` inside backticks), MODIFIED keeping other
  tickets' segments, REMOVED, phantoms / duplicates refused, a new capability, abbreviated Spec-map rows,
  `apply` refusing a moved input. Run it after touching `spec-sync.sh` / `spec_sync.py`.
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
| `scout-bash-guard.sh`                                | the scout's Bash = `claude-db.sh` / `claude-reseed.sh --repo` / read-only `git -C` only |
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
  `checkout -f` / `restore --worktree` / `stash drop|clear` / `reset --keep`; `push +ref` and `-uf`;
  an `until`/`while` loop that runs `pgrep -f` (it matches its own command line and never ends); a write
  to a fixed-name file under `/tmp` outside `/tmp/claude-<uid>/` (redirection, `-o`/`--output=`/`of=`,
  tee/mkdir/touch, cp/mv/ln/rsync target) — these two are judged on the command minus its quoted prose,
  with a `bash -c '…'` body judged as a command. Command-boundary anchored (a newline counts as a boundary), sees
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
- **scout-bash-guard** (`Bash`, only when the caller is the `scout` agent — `agent_type`, else
  `agent_id` → the subagent's `meta.json`): one command, `bash …/claude-db.sh …`,
  `bash …/claude-reseed.sh --repo …` or `git -C <dir> log|show|diff|grep|ls-files|blame|rev-parse|status`,
  optionally piped into `head|tail|grep|wc|sort|uniq|cut` reading stdin only. Refused: `cd`, `;` / `&&`
  outside quotes, redirection, heredoc, `$(…)`, raw grep / find / sed / cat, any env prefix but
  `CLAUDE_DB=`, a script path that is not this workspace's, git flags that run or write (`grep -O`,
  `--output`, `--ext-diff`, `--textconv`, abbreviations included), a filter with a file argument,
  `-o`, `-f` (tail) or `-r` (grep). ⚠ An agent with Bash gets NO Grep / Glob tools
  (verified 2026-10-15), so the scout searches with `git -C <tree> grep --untracked` and lists with
  `git -C <tree> ls-files`; only Bash-less agents (the planner) have Grep / Glob.
  Added 2026-10-15 after an ISTL-7711 scout ran 14 `cd; grep` pipelines and 0 index calls, and a
  stdin-less `cat >` hung for 39 min. Main loop and other agents untouched; fail-open on parse errors.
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

Its «Свіжість» block fast-forwards the main FE checkout (clean, no own commits; else a 🟠 row) and prints
`freshness.sh`'s rows without a second fetch.

**`freshness.sh <KEY> [--fetch] [hot]`** — read-only probe, < 10 s: the ticket branch vs origin/main (a
branch with commits in dev is never stale-by-behind — the ONE-BRANCH rule), the conflict forecast vs
origin/dev (merge-tree in a throwaway `GIT_INDEX_FILE`, the tree never moves), the main FE checkout, the BE
checkouts vs origin/dev, `e2e-tests`, `project.db`. A stale unshipped branch or a conflict →
`NEEDS-DECISION (stale-branch|dev-conflicts)`; everything else is a 🟠 row under `READY:`. Writes
`$XDG_RUNTIME_DIR/istl-cache/freshness/<KEY>.json` (tmp + mv) — the HUD's only source for `Злиття` / `≠`.
`hot` = files changed on dev and not in main, for the planner to intersect with its files. Called by
`worktree-setup.sh`, and with `--fetch` at the start of `/dev-implement` and `/dev-push`.

**`lib/deps-store.sh`** — `node_modules` for every FE worktree and merge tree: one install per lock +
`patches/` + node version in `.worktrees/.deps/<key>-<node>/`, `cp -al`-cloned into each tree (ext4 has
no reflink). Store files are read-only, so an in-place write fails in the tree that tried it instead of
leaking; the `.istl-deps` marker is a shared inode, its link count = trees using the entry. `status` ·
`prune [keep]` (unlinked entries beyond the 2 most recent; `worktree-setup.sh`, `merge-to-dev.sh` and the
teardown run it) · `adopt <dir>` (a current tree joins the store without a reinstall). A clone skips
`prepare`, so `worktree-setup.sh` generates husky's per-tree `.husky/_` (untracked; without it git runs no hooks).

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
cover → extend the script; the hook stays in force. After a push it polls GitHub (≤ `MERGE_PR_WAIT` s,
default 30) and prints `PR #<n> MERGED <at> <url>` (or `OPEN … ▲`, or `PR: unknown — gh: …`; it never fails
the merge) plus a `RECORD: merge done: …` line for `state-log.sh`; `--pr-state` prints the PR line
read-only. On exit 3 every file that needs a human goes to `.worktrees/.merge/<KEY>.conflicts/<path>.{base,
dev,feature,merged,hunks}` (index stages 1/2/3) with a one-line summary per file (hunks, conflicted lines,
a rename or delete on either side); a new run, a push or `--abandon` drops the dir.

**`dev-impact.sh`** fills `## Entry points` (`path:line` of each changed file's main export, a component's
selector and routes, from project.db or the worktree route file) and prints one stdout-only
`PR #<n>: state · mergeable · checks` line for the gate — the Jira-bound doc never carries CI state.

**`fe-check.sh <KEY> [tsc] [lint] [fix] [ac <n>] [test [<spec>…]] [suite] [stylelint] [build] [gate]`** — the
ONLY way agents run tsc / lint / unit specs / the build. `gate` = tsc → lint → stylelint (the OS's own config in
`.claude/tools/stylelint/`, the added `.scss` lines only via `lib/stylelint-diff.py`, advisory) → the cold
suite → `ng build` in the dev-CI configuration (read from the worktree's angular.json); after a failed step
the heavy ones are skipped, every passed step is cached, a TIMEOUT is resumed by calling `gate` again. `ac <n>` is the implementer's loop unit: one criterion's unit specs (resolved from the
spec map by `lib/ac-specs.ts`), judged on the warm runner, the verdict appended to `work/<KEY>/ac-runs.md`
(fe-check is its only writer; `suite` stamps every criterion); `ac-status.sh` and the HUD tick the
criterion's unit rows from it, `≈` when a file the row depends on moved since the run. Every step: one foreground call, 540 s deadline, ng-test lock taken, last line `RESULT: PASS | FAIL |
TIMEOUT`. Never backgrounded, never polled (`pgrep -f "ng test"`
matches its own loop and hangs the phase). A PASS is cached per step under the worktree's tree id
(`lib/ws.sh tree_id`); only `lint` / `fix` add `origin/main` + `origin/dev` (their file list comes from
those refs), so a fetch that moves dev does not re-run tsc or the suite. `test` with no file list IS the
full suite (the ~42 s build is the cost of any COLD ng test call, the affected filter saved ~4 s; its build
type-checks what the specs import), so the implementer iterates with `test` alone, Implement's
`fix gate` is then a cache hit, and `/dev-push` gets `cached`. `FE_CHECK_NO_CACHE=1` bypasses it.
**Warm runner** (`warm` / `cold`, `lib/fe-warm.sh` + `lib/fe-warm.py`): one detached `ng test --watch`
per worktree, pid in `.worktrees/.serves/<KEY>.warm.pid`, log + merged state under `istl-check/<KEY>/`.
While it is alive, `test` waits until the watcher's last cycle began after the newest edit under `src/`
and judges the merged state (the requested files, or every spec it knows): ~5 s per call (measured
2026-10-13: edit → verdict 4–6 s, cold `ng test` ~55 s). `/dev-implement` starts it at phase start
(`warm`, self-priming — the first rebuild after a start is a full ~35 s one); `test` starts one itself
when none is alive. A spec file created, deleted or renamed after the start makes the watcher restart
(the Angular builder fixes its entry points at start; ~50 s once). `suite` never uses it — the CI-equivalent
proof stays a cold run, and every cold `ng test` freezes every live runner (SIGSTOP/SIGCONT; a runner
runs under nice 10; a reader resumes its own runner first) so they never starve each other. The status
line shows a live runner as a `∿` separator before the ticket's serve link. ~5 GB RSS; `worktree-stop.sh` (so `/dev-serve --restart`,
`/dev-exit`'s stop, the teardown) and a deps reinstall in `worktree-setup.sh` kill it; `FE_CHECK_COLD=1`
forces the cold path. One runner per worktree is enforced by a lock: parallel spec-authors share it.

**`fix-scope.sh <KEY> [--from <tree>] [--to <tree>]`** — the implement gate's scope answer on a FIX round,
from files: the files that moved since the tree the last verify round judged vs the paths and file names
the open `fix-list.md` round cites (a cited component covers its own `.ts/.html/.scss/.spec.ts`). `READY:` →
no scope dispute, the gate is the launch question alone; `NEEDS-DECISION (n file(s) outside the fix list)` →
one dispute per file; `SKIP:` → no mechanical answer (no fix list, no verify tree), the gate judges by hand.

**`spec-sync.sh <KEY> plan|apply`** (+ `spec_sync.py`) — `/dev-spec-sync`'s text merge, measured at ~36
hand commands and ~20k output tokens per run before it existed. `plan` folds every `**Capability:**` section
of `scenarios.md` into copies under `work/<KEY>/spec-sync/` (ADDED at the end of `## Requirements`,
MODIFIED / REMOVED by name, a new file from the skeleton; untouched requirements byte for byte), stamps the
one `_Provenance:_` line per touched requirement from the Spec map (rows are matched to a requirement by
name, then scenario name, then a shared prefix — planners abbreviate; `same spec` inherits the row above;
a MODIFIED keeps other tickets' segments), bumps the registry copy (extra columns kept) and writes `diff.md`
(registry rows included). A requirement block ends at any heading of level 1–3, so a hand-written `###`
section never goes with a REMOVED. Test ids: the e2e branch diff, else `verify.md`'s `authored:` /
`changed:` lines; the two disagreeing (or a failed git) is a warning, never a silent guess. Last line
`READY` · `NEEDS-DECISION` (warnings = gate disputes) · `REFUSED` (phantom MODIFIED / REMOVED, the same name
MODIFIED and REMOVED, an empty MODIFIED, ADDED already present) · `SKIP` · `ERROR` (a crash). `apply` writes
exactly the plan: it refuses when an input (`scenarios.md`, a `spec.md`, `README.md`, `verify.md`, the e2e
branch HEAD) or a candidate moved since, and swaps all files in or none (a failure restores them);
`--resync` treats an already-applied REMOVED as done. `path-guard.sh` refuses `apply` outside
`/dev-spec-sync`. Golden-tested 2026-10-15 against the hand syncs of ISTL-7684 (byte-identical new specs),
7691, 7787, 7793, 7799 (only provenance wording differs).

**`ship-preflight.sh <KEY> [--pr-only] [--no-gh]`** — `/dev-push`'s survey in one read-only call (no fetch;
the age of the last fetch is printed): branch vs origin/main and origin/dev (own commits already in dev,
foreign dev commits), the tree by area, a scan of ADDED lines only (secret · debug under src/tests/pages ·
focus in specs · ticket-key comment · localhost outside environments/), the e2e worktree, and the branch's
PRs (gh failures degrade to one line). Last line `READY: …` · `READY: nothing to ship` ·
`NEEDS-DECISION (<reasons>)` → one dispute each at the ship gate · `ERROR:`. `--pr-only` is step 7's PR re-check.

**`spec-tamper.sh … prove-new` cache** — the verdict of a base-tree run is kept in
`work/<KEY>/prove-new.cache/<key>.out`, key = base sha + every candidate's content hash; only `PROVED` /
`PROVES-NOTHING` are cached. A repeat on unchanged specs answers in 0 s instead of ~60–100 s
(`SPEC_TAMPER_NO_CACHE=1` bypasses it).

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
`READY:` / `REFUSED:` / `ERROR:`; `run own|planned|ticket|affected|<spec>… --key <KEY>` exits 0 pass · 1
fail · 2 usage · 3 environment, and is ONE plain foreground call (`timeout: 600000`) — except the one main-loop
background job named in its skill: `/dev-e2e`'s round suite (`ticket`), which runs next to the verify agent's
leg 1 (`skills/dev-e2e/SKILL.md` step 4). `planned` reads `plan.md § e2e to check` (or the older `§ e2e at
risk`); `affected` is a by-hand run of the candidate list, never a phase's. `e2e-affected.py` picks the
specs, `e2e-gateway.mjs` (:3005, started on demand) joins `/api` and `/api/v2` for their API client.
`e2e-legacy.sh` (+ `e2e-trace.py`, `e2e-record.py`) is the frozen `.claude/e2e/` suite — out of the flow, not ported;
`e2e-coverage.py` still imports `e2e-trace.py`'s spec parser.

**`res-guard.sh heavy <label> -- <cmd> · check warm|serve [<KEY>] · status`** (+ `lib/heavy.sh`, sourced by
fe-check, e2e.sh and worktree-serve) — ONE heavy job at a time machine-wide (`$XDG_RUNTIME_DIR/istl-locks/
heavy.lock`: the cold suite, `ng build`, an e2e run), niced + idle I/O, the holder named while others wait,
taken once outermost (`ISTL_HEAVY_HELD`), never inherited by a daemon the job starts. Caps for a NEW warm
runner (2) / serve (3) and ≥ 6 GB available RAM: over them `NEEDS-DECISION (res-cap)` naming the idlest —
it never stops anything (another session may own it); `RES_GUARD_FORCE=1` is the person's override. A warm
runner stops itself after 30 min without a `test` / `ac` request (`FE_WARM_IDLE`, `warm.used` stamp).

**`perf/perf.sh` · `best-of-n.sh` · `design-tokens.sh` · `spec-tamper.sh` · `scenarios-lint.sh` · `ac-status.sh` · `ac-ledger.sh` ·
`spec-coverage.sh` · `claude-db.sh` · `gb.sh`** — see their headers; the skill or rule
that runs each one owns its usage.

## Models & the review panel

Models are set in each agent's frontmatter and in `~/.claude/settings.json`; read them there.

**`review-panel.js`**

- Finders and models are listed in the script; ONE refuter judges only blocking + security findings,
  the rest pass through labelled `unrefuted`.

**`plan-panel.js`** (step 3) · **`plan-critic.js`** (the critic alone: a second opinion, a backtest)

- Facts: blind Chain-of-Verification questions per criterion from the ticket alone (`agents/plan-critic.md`,
  mode `questions`) ∥ a BE-contract scout on `origin/dev` ∥ the code-map scout (skipped when `/dev-plan`
  passes `map`) → a living-spec scout ∥ a unit-test scout ∥ an e2e-test scout over that map, each saying how the feature
  works today (inside the questions' ~3 min) → ONE `planner` → Critique: ≤ 3 checkers answer the questions against the plan ∥ a premise
  prover (`file:line` for every claim a Decision / Open question / Risk rests on) → one Revise pass over the
  planner-owned blocking gaps.
- In JS, never the critic's call: a refuted premise is a gap; `hidden-decision` / `contradicts-ticket` /
  `false-premise` are blocking; a sonnet merger groups duplicates from 2 blocking gaps (never drops one);
  a dead checker or an unanswered question is a coverage gap, not clean; the gate asks ≤ 3 disputes.
- The critic core is ONE region `// <critic-core>` copied byte for byte into both scripts (no imports; a
  nested `workflow()` renders as separate groups) — `system-doctor.sh` 🔴 when the copies differ.
- Backtest 2026-10-15 (`history/ISTL-7793/r2`, `ISTL-7689/r1`, blind, detached worktrees at the round
  base): 2 of 3 plan escapes caught; the author-label rule of 7689 was read as admin-only (L-023 in
  `planner.md` covers it).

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
