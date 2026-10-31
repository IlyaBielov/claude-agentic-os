---
paths:
  - ".claude/scripts/**"
  - ".claude/hooks/**"
  - ".claude/agents/**"
  - ".claude/workflows/**"
  - ".claude/settings.local.json"
---
# Agentic OS internals — hooks, script contracts, the review panel, the `.claude/` map

Moved out of the root `CLAUDE.md` so a ticket session does not carry them every turn; they load when
the OS itself is read or changed. What binds on every call stays in `CLAUDE.md` § What binds on every
call. A script's full usage and the WHY of each rule live in its header — this file names the contract
(what it answers, its last line) and the invariants no header owns.

## Health checks
- **hooks-contract-test** checks both directions: must block / must not block. Run after touching
  any hook. ⚠ Edit that file with Write/Edit — its fixtures are the commands the blocker refuses.
  `HC_WS` / `HC_AGENTS_DIR` / `HC_SETTINGS` / `HC_PLG` point a staged copy of the test at staged files
  before an install — the person installs enforcement changes, never Claude.
- **system-doctor** — stale commands, unresolvable paths, orphans, and the invariants (its header lists
  them). Severity by REACH: 🔴 emitted at runtime · 🟠 doc · 🟤 housekeeping; clean = `findings: 0`.
  - **§ 10** — prose restating a fact agrees with its owner (tokens → `state-log.sh` `TOKENS=`, phases →
    `phase-launch-guard.sh` `PHASES`, steps → `CLAUDE.md` § The ticket flow); owner first, a stale copy is 🔴.
  - **§ 11** — budgets (agents 23 000 B · SKILL.md 25 000 · rules 20 000 · CLAUDE.md 24 000; the memory index
    ≤ 8 KB, lines ≤ 200): over is 🟤, never blocks a commit — the retro's cue to consolidate. A new lesson goes
    into its topic file first; a memory the repo now records is deleted.
- **os-precommit** (`.git/hooks/pre-commit` is a one-line shim to `scripts/health/os-precommit.sh`): a commit
  that stages `.claude/**` or `CLAUDE.md` runs `system-doctor --commit` (🔴 / 🟠 block; machine-local
  state and budgets are 🟤), plus hooks-contract-test when hooks, `settings.local.json` or the test
  itself are staged. A fresh clone re-creates the shim by hand.
- **Selftests** in `.claude/scripts/tests/` (temp dirs, never a live worktree; all fifteen: `bash .claude/scripts/tests/run-all.sh`), after touching their subject: `python3 -I fe-warm-selftest.py` (`lib/fe-warm.*`) · `bash limits-selftest.sh` (the heavy lock,
  `res_check` caps, fe-check's `ac` parsing, `e2e-affected.py planned`) · `python3 -I spec-sync-selftest.py`
  (`spec-sync.sh` / `spec_sync.py`) · `bash verify-media-selftest.sh` (`verify-round.ts`) · `bash plan-budget-selftest.sh` (lint § 8) · `bash wf-result-selftest.sh` (`wf-result.sh`, `fix-list.sh`, the workflows' short return) · `bash epoch-selftest.sh`
  (`lib/epoch.sh`, the tree cap, `fe-check --tree`) · `bash design-check-selftest.sh` (`design-check.sh`, `lib/design-check.ts`)
  · `bash implement-epochs-selftest.sh` (`implement-flow.js`'s control flow, EPOCHS on and off) · `bash micro-rounds-selftest.sh`
  (MICRO_ROUNDS=1: `fix-list.sh micro*`, `fix-scope.sh --micro`, `ac-ledger plan --touched|--adjacent`, the design row, review-flow's micro path) · `bash dev-smoke-selftest.sh` (`merge-to-dev.sh --smoke*`, `lib/dev-smoke.*`, `design-check.sh --url`).
- **plan backtest** (`history.sh backtest anchor|prepare|grade|clean <KEY> r<N>`): a plan lesson counts only when
  the panel, run BLIND on the archived round's input, now writes what the escape needed (`BACKTEST c/t`).
- **spec-coverage** — living spec vs e2e vs unit specs per capability (`--cap <c>`). A priority list.
- **scenarios-lint** — malformed delta headings (spec-sync drops those requirements SILENTLY), phantom
  MODIFIED / REMOVED, scenario-less requirements, unit rows without a spec (`same spec` inherits the row
  above). Run at the Plan gate. ⚠ awk programs: the system awk is mawk — no `\b`.
- **ac-status** ticks the criteria with `lib/criteria.ts` (the one parser fe-check `ac <n>`, ac-ledger and the
  gates share). `--ship` ties each ★ to the shipped tree (unit → ac-runs.md, e2e → `e2e-runs.tsv`, check → a
  verify row; rules in its header): `SHIP-READY` · `UNPROVEN=<n>` (exit 1) · `SKIP:`; a gap → a `Докази` dispute.

## Hooks (`.claude/hooks/`, wired in `settings.local.json`)

Eight hooks: the four guards below, `scout-bash-guard.sh` (wired in `agents/scout.md` frontmatter `hooks:`,
not in settings), `spec-nudge.sh` (a non-blocking missing-spec hint) and the session pair
`session-handoff-end.sh` / `session-resume-start.sh` (write and inject the resume handoff — SessionStart fires
on `startup`, `resume`, `clear` AND `compact`; SessionEnd on every reason).

- **secrets-read-blocker** (Bash, Read, Grep, WebStorm MCP readers) covers the repo's secret files (`.env*` but `.example`, `.jira-creds`, keys,
  credential stores) and the home credential files (its header lists them). Text-judged after the command's
  own assignments are substituted; a glob counts as a read of every protected name it can match; prose is not a
  read. Fail-open. A jq path like `.env` still trips it; rephrase. Keep `permissions` free of `Read(**/…)` deny rules.
- **phase-launch-guard** accepts only the user's pick of an offered label naming `/dev-<phase> <KEY>` (last
  question, this turn); free text launches only when it is a bare command. Fail-closed, one pick one launch —
  except the one chain link implement → review (`/dev-implement` always writes `implement done (clean)`), which
  holds across turns (a task-notification is no turn) and passes only when the KEY's last phase line is that
  clean done; and the auto links — an auto plan / review gate or a review auto-fix (`state-log.sh auto`) is the
  KEY's last phase line and its phase was the KEY's last launch; only `--push` rides into /dev-push. `PLG_WORK_DIR` / `HC_PLG` point the fixtures at a temp work
  dir / a staged guard.
- **dangerous-actions-blocker** refuses the destructive and the bypassing: force rm of root / `$HOME`,
  force-push, a branch cut from an integration branch, dev flowing into a feature, `--no-verify` and its
  cousins, `curl | sh`, dropDatabase, a bare `env` / `printenv`, a push that deletes a shared branch, every
  discard form (`checkout -- .` / `-f` / `<path>`, `restore` without `--staged`, `stash drop|clear`, `reset
  --keep`; a SUBAGENT's bare `git stash` too), `--remote-dev` without the user's word, an UNTRACKED script
  under `.claude/scripts/`, a `pgrep -f` loop, a fixed-name write under `/tmp` outside `/tmp/claude-<uid>/`.
  Every rule runs on the command as written and on what the shell will run (`bash -c` / `eval` unpacked, quoted
  prose dropped, assignments substituted); skips data heredoc bodies; fail-open on parse errors. The full list
  is the hook's header + `hooks-contract-test.sh`'s fixtures.
- **path-guard** (`Write|Edit|MultiEdit|NotebookEdit|Bash`) is the mechanical half of the single-writer rules:
  `state.md` only through `state-log.sh`; `ac-runs.md` / `check.md` only through `fe-check.sh`, `e2e-runs.tsv`
  only through `e2e.sh`; `specs/<cap>/spec.md` only while `/dev-close` is the last phase launched. Also
  refuses `rm -rf .claude/work/<KEY>` of a shipped ticket with no newer round in `history/`, and any write to
  `.claude/hooks/*`, `settings.local.json`, `hooks-contract-test.sh` from a subagent (`agent_id` /
  `agent_type` in the input); the main loop writes them with no magic word, then runs the contract test. Paths are judged as resolved. Reads
  pass; fail-closed when a guarded file is named and the judge crashes.
- **scout-bash-guard** — one command: `claude-db.sh`, `claude-reseed.sh --repo` or a read-only `git -C <dir>`
  verb, optionally piped into a stdin-only filter; everything else refused (its header has the list). ⚠ An agent
  with Bash gets NO Grep / Glob tools, so the scout searches with `git -C <tree> grep --untracked`; only
  Bash-less agents (the planner) have Grep / Glob.
- **Permissions are narrow on purpose.** `python3 -c`, `node -e`, `bash /tmp/…`, `claude mcp`, `gh api`, a bare
  `gh pr *` are NOT allow-listed (judged per call); `bash .claude/scripts/*` is — so every hook must fail closed
  on its own invariant. No per-edit lint hook (the Check stage, husky and CI cover it).
- **session handoff** is injected when <21 days old and there is real open work.

## Script contracts (`.claude/scripts/`) — the last line is the verdict

- **`worktree-setup.sh <KEY> [slug]`** — `READY:` · `NEEDS-DECISION (…)` · `REFUSED:` (forbidden base) ·
  `ERROR:`. Its «Свіжість» block fast-forwards the main FE checkout and prints `freshness.sh`'s rows.
- **`freshness.sh <KEY> [--fetch] [hot] | --all peers`** — read-only, < 10 s: branch vs origin/main,
  conflicts vs origin/dev and other open tickets (`сусіди`, advice), Jira since research (`тікет`), checkouts. `NEEDS-DECISION (stale-branch|dev-conflicts|ticket-changed)` · `READY:`. `hot`: dev-only files · `--all peers`: all pairs.
- **`sync-refs.sh`** · **`coderabbit.sh <KEY>`** — the local main / dev ff'd to origin (every fetch goes through
  `lib/ff-refs.sh` `git_fetch`, queued per repo) · CodeRabbit on the ticket's diff, once per full review round
  (unrefuted findings → `work/<KEY>/coderabbit.md`).
- **`worktree-serve.sh <KEY> [--local|--remote]`** / **`worktree-stop.sh <KEY> [--keep-warm]`** — the port from
  `.worktrees/.ports` (script-owned); `READY:` / `STARTING:` / `FAILED:` · `NEEDS-DECISION (res-cap)` with
  **exit 0** — read the line · `ERROR:`. Plain foreground calls, never `run_in_background`. Remote dev by
  default; a ticket's `--local` is sticky (`.worktrees/.serves/<KEY>.backend`).
- **`be-serve.sh` / `be-stop.sh` / `be-status.sh` / `be-sync.sh`** — the only way to touch backend processes;
  on demand, the monorepo only as a selection (`--for <KEY>` / `--svc`; header);
  `be-sync.sh` is ff-only (diverged → `NEEDS-DECISION`); the port's owner is read by `be-lib.sh port_owner`
  (`ours` · `reloading` — a nodemon restart after the pull, waited out · `foreign` · `transient`), never a
  one-shot probe. `.env` files are the person's and hook-blocked.
- **`scripts/jira/`** — Jira READS go through scripts (0 tokens, delta-able; the Atlassian MCP is not a second
  reader): `jira-fetch.sh` the ONLY parser, `jira-key.sh` normalises a link, `jira-get.sh </rest/…>` the
  ad-hoc GET, `jira-slice.sh` one `## ` slice, `research-write.sh` / `jira-verdict.sh` the writers of
  `research.md`. The only Jira WRITE is `jira-upload.sh`.
- **`state-log.sh <KEY> approve <token> [--at <ISO>] [--if-pending] [--next-round] | auto plan|review|review-fix "<why>" | start | begin <token> |
  line "<text>" | status [token] | show [n]`** — the ONLY writer of `work/<KEY>/state.md`; token-validated,
  idempotent; `approve review` refuses a FAIL round. Once the person answered a gate, recording it is the
  agent's work — never handed back to paste.
- **`merge-to-dev.sh`** — contract in `skills/dev-merge/procedure.md`; `--push` needs the `merge` gate held and a
  checked merged tree; after a push it polls GitHub (≤ `MERGE_PR_WAIT` s) and prints `PR #<n> MERGED …` plus
  a `RECORD: merge done: …` line; `--pr-state` is read-only; `--smoke` · `--smoke-record` · `--smoke-close` is the dev smoke after the merge (`lib/dev-smoke.sh`), building and pushing nothing. Exit 3 leaves every conflicted file under
  `.worktrees/.merge/<KEY>.conflicts/`.
- **`fe-check.sh <KEY> [tsc] [lint] [fix] [ac <n>] [test [<spec>…]] [suite] [build] [gate] [warm] [cold]`** —
  the ONLY way agents run tsc / lint / unit specs / the build: one foreground call, 540 s (a heavy-lock wait is
  outside it), last line `RESULT: PASS | FAIL | TIMEOUT` · `NEEDS-DECISION (lock: <holder>)` (call again to resume;
  passed steps cached per tree; `gate` runs tsc ∥ lint ∥ suite; `.claude/flaky-specs.txt` is left out of the suite). `gate` (once per round, the Check
  stage) is `check.md`'s only writer; `ac <n>` appends to `ac-runs.md`. `--tree AC<n>|verify` (EPOCHS=1) runs tsc ·
  test · ac on an epoch tree, its own ledger `work/<KEY>/.epoch/<tree>.ac-runs.md`. The warm runner (`warm` / `cold`,
  `lib/fe-warm.*`, ~5 GB, ~5 s vs ~55 s cold) restarts on a new / deleted spec; the Check stage stays cold.
- **`red-proof.sh <KEY> <n>…`** — each criterion's NEW specs failed before they passed (`ac-runs.md` since the
  round's `implement started:`; a FAIL must name the criterion's own red scenarios — `lib/red-scenarios.py`);
  a criterion whose new unit scenarios are all `AC<n> · own` guards is green from the start by right; `--regression`
  (a fix round's `proof.regression`): every test added since the `--mark-base` tree red there (fe-check's ` · tests:`),
  else the specs run on that tree (`spec-tamper prove-new --base`). `PROVED:` · `UNPROVEN: AC<k>, …` (exit 1).
- **`spec-tamper.sh <KEY> snapshot|check [--prove]|prove-new`** — did a spec get weaker, as a diff against its
  frozen RED copy (else origin/main); tests added to a frozen spec later are `🟠 ADDED` (`CHANGED:`); `--prove` chains into `prove-new`: the NEW / reshaped specs run on a
  detached origin/main tree under the same ng-test + heavy locks as fe-check — `PROVED` · `PROVES-DEPENDENCY`
  (red only because it does not compile without the ticket's files — a dispute) · `PROVES-NOTHING` (passes on
  origin/main, or the static lint) · `ERROR`; verdicts cached under `work/<KEY>/prove-new.cache/`.
- **`floor-guard.sh <KEY>`** — a check loosened in code / configs (specs are spec-tamper's): `READY: floor clean` ·
  `NEEDS-DECISION (floor: n)` → Review-gate disputes. Selftest: `tests/floor-guard-selftest.sh`.
- **`fix-scope.sh <KEY> [--from <tree>] [--to <tree>] [--work <dir>] [--emit-repros]`** — the review gate's scope
  answer on a FIX round, from files: what moved since the tree the round's source judged vs what the open
  `fix-list.md` round cites; on a round `from review` also whether every 🔴 and `**failing input:**` was
  carried (`DROPPED` / `UNPARSED` / `REPRO-DROPPED` / `DEPARTS-UNASKED`, each a dispute; a Blocking-heading
  finding counts whatever its dot). `READY:` · `NEEDS-DECISION (…)` · `SKIP:`; `--emit-repros` prints the
  lines /dev-review pastes.
- **`spec-sync.sh <KEY> plan|apply [--resync]`** (+ `spec_sync.py`) — `/dev-close`'s text merge: `plan`
  folds the delta into copies under `work/<KEY>/spec-sync/` + `diff.md` (one `_Provenance:_` line per touched
  requirement from the Spec map; untouched requirements byte for byte); `apply` writes exactly the plan or
  nothing. `READY` · `NEEDS-DECISION` (warnings = gate disputes) · `REFUSED` (phantom / duplicate / empty
  MODIFIED, ADDED already present) · `SKIP` · `ERROR`; `apply` → `APPLIED: …`.
- **`ship-preflight.sh <KEY> [--pr-only] [--scan-only] [--pre-push] [--no-gh]`** — `/dev-push`'s survey in one
  read-only call: branch vs origin/main and origin/dev, the tree by area, a scan of ADDED lines (secret · debug
  · focus · fa-icon · lib-css · key-comment · localhost), the e2e worktree, `## ac` (`ac-status.sh --ship`), `## check`
  (`check.md`'s last round PASS on this very tree, else `/dev-push` runs `fe-check gate` once), the branch's
  PRs. `READY: …` · `READY: nothing to ship` · `NEEDS-DECISION (<reasons>)` → one dispute each at the ship gate
  · `ERROR:`.
- **`wf-result.sh <KEY> save|review-md`** · **`fix-list.sh <KEY> round|add|sub|failed|micro|micro-close|micro-check`** — a workflow's full result into
  `work/<KEY>/<kind>.result.json` (checksum-checked; the return is `{verdict, file, lines ≤ 10}`) and the artifacts
  rendered from it — `plan.md` / `scenarios.md` / `plan-critic.md`, `review.md`'s round, the fix-list round. `SAVED:` · `WROTE:`.
- **`ac-ledger.sh <KEY> plan|open|unmapped|rows|record|note|check|close|failed`** — the verify round from files (which
  rows re-drive; a `--carry` row is never proof) and, once open, its ONLY verdict writer under one lock (header;
  `lib/verify-round.ts`). `verify-suite.sh` runs the round's e2e detached.
- **`history.sh`** — the ONLY writer of `.claude/history/` (rounds, `returns.md`, `lessons.md`; the `retro`
  agent writes its own `retro-<n>.md`). `archive <KEY>` runs before every `rm -rf work/<KEY>/` and must answer
  `ARCHIVED` / `SKIP`.
- **`e2e.sh`** — the company e2e repo's runner (`rules/flow-e2e-repo.md`): `setup` / `teardown` / `pr` end in
  `READY:` / `REFUSED:` / `ERROR:` (`setup` finds the pushed branch on origin once the FE worktree is gone;
  several → `NEEDS-DECISION (branch)`);
  `run own|planned|ticket|affected|<spec>… --key <KEY>` exits 0 pass · 1 fail · 2 usage · 3 environment, ONE
  plain foreground call (but `verify-suite.sh`'s detached round run). `e2e-affected.py` picks the specs
  (`own` skips the importers of an additive-only Page Object edit; `planned` reads `### e2e to check`, `: none`
  included); `lib/e2e-results.py` writes `work/<KEY>/e2e-runs.tsv` from Playwright's JSON report.
- **`res-guard.sh heavy <label> -- <cmd> · check warm|serve|tree [<KEY>] · status`** (+ `lib/heavy.sh`) — ONE heavy
  job at a time machine-wide (the cold suite, `ng build`, an e2e run, a proof run), the holder named while
  others wait, never inherited by a daemon. Caps for a NEW warm runner (2) / serve (3) / epoch tree (= warm) and ≥ 6 GB free →
  `NEEDS-DECISION (res-cap)`; `RES_GUARD_FORCE=1` is the person's override.
- **`lib/epoch.sh <KEY> begin|base|tree|patch|verify|merge|confirm|rebase|drop|squash|status`** (EPOCHS=1,
  `rationale/epochs.md`) — the epochs' deterministic half; `work/<KEY>/epochs.md` its only writer's state; `READY: <json>` ·
  `AGAIN:` (call again) · `NEEDS-DECISION (res-cap)` · `REFUSED:` · `ERROR:`. **`design-check.sh <KEY> [--sheet]`** — the
  design checklist measured on the serve, `RESULT: PASS | FAIL (n) | SKIPPED (…)`; `--sheet` → `screens/sheet.png`.
- **`board.sh`** — the cockpit's board as one JSON (step, 🔒, PR, serve, next command, criteria), phase and 🔒
  from `lib/board-rows.awk` (the statusline's). Read-only.
- **`file-revert.sh <KEY> <path>…`** — the sanctioned «this file leaves the diff» (a plan step or a gate): files
  back to origin/main, REFUSED over any uncommitted edit; never `checkout <ref> -- <f>` / `git show … > <f>`.
- **`perf/perf.sh` · `perf/cdt-prep.sh` · `design-tokens.sh` · `scenarios-lint.sh` · `ac-status.sh` · `spec-coverage.sh` ·
  `claude-db.sh` · `gb.sh` · `dev-impact.sh` · `session-trace.sh` · `lib/deps-store.sh`** — see their headers.

## Models & the review panel

**`review-panel.js`** — finders and models are listed in the script; ONE refuter judges only blocking +
security findings, the rest pass through labelled `unrefuted`. `review-bundle.sh` pre-computes its inputs once
(`--check` says FRESH / STALE — worktrees are shared with parallel sessions).

**`plan-panel.js`** (step 2) · **`implement-flow.js`** (step 3: Red → a fresh implementer per AC, each checked by `impl-critic` → Check;
the main loop checks its result with `ac-status.sh` and `check.md`) · **`verify-flow.js`** (step 4:
a `verify` driver per group ∥ check rows ∥ the e2e run → triage → `e2e-author` → own re-run, lint)

- Facts (blind CoV questions per criterion from the ticket alone ∥ a BE-contract scout ∥ the code-map scout
  → spec / unit-test / e2e-test scouts) → ONE `planner` → Critique (≤ 3 checkers ∥ a premise prover ∥ a
  lessons checker — one question per plan-level lesson, carried by the planner without its L-id; incidents in
  `.claude/rationale/planner.md`) → one Revise pass over the planner-owned blocking gaps. Lane `S` skips the
  critic and the revise.
- In JS, never the critic's call: a refuted premise is a gap; `hidden-decision` / `contradicts-ticket` /
  `false-premise` block; a dead checker or an unanswered question is a coverage gap; every person-owned blocking dispute is asked (L-070).

**Invariants** — a dead finder is a coverage gap, not a clean result · a missing refuter verdict is
unverified, not refuted · the workflow throws without a bundle · measure a dimension's cost before cutting one.

## Agentic OS map (`.claude/`)

`ls .claude/*/` is the inventory; `CLAUDE.md` § What binds on every
call names the tools (claude-db, the WebStorm MCP, playwright-cli, gb.sh). What neither tells you:

- **playwright-cli**: profile `.claude/browser/cli.config.json` (`PLAYWRIGHT_MCP_CONFIG` in
  `settings.local.json`); snapshots in `.claude/browser/.artifacts/cli/`, logins in `.claude/browser/.state/`;
  `e2e.sh prune` is the housekeeping.
- **`project.db`** indexes `origin/main` (FE) + the v2 gateway's OpenAPI (local :3001, else remote dev);
  the ticket's own changes are not in it (grep the worktree, or `claude-reseed.sh --repo <worktree>` +
  `CLAUDE_DB=<db>`). Refresh: `claude-reseed.sh` + `claude-be-index.sh` (`/dev-research`, `/dev-plan` do it).
- **The WebStorm MCP** needs WebStorm open; ⛔ `.worktrees/**` is excluded on purpose (inotify) — an empty
  result there means "not indexed"; a failed call is normal, fall back to grep.
- **Skeletons**: FE-impact → `skills/dev-push/fe-impact.md` (procedure `impact.md`)
  · PR body → `skills/dev-push/SKILL.md` · phase report → `rules/flow-phase-report.md` · state grammar → `rules/flow-state-machine.md`.
- **Mods** — `.claude/mods/` is the local `istl-mods` marketplace (enabled in `settings.local.json`; edit in
  place, `/reload-plugins`). `istl-cockpit` = the board pane, the AC reader, one session ↔ one ticket; advisory
  (fails open; the hooks guard). Checks: `claude plugin validate|test .claude/mods/istl-cockpit`.
- **Config** — `.claude/settings.local.json` (Claude Code writes its "always allow" grants there too); MCP
  servers in `~/.claude.json` (`figma` + `chrome-devtools` local, `webstorm` + `mongodb` user scope; no
  `.mcp.json`). `context7` /
  `angular-cli` are absent on purpose: the rules make choices current docs don't.
