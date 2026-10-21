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
- **system-doctor** finds stale advertised commands, unresolvable paths, orphans, and checks the
  invariants: phase commands are model-invocable, `phase-launch-guard.sh` is the PreToolUse `Skill`
  hook, environment commands say `Use PROACTIVELY`, wired hooks exist, every MCP server the agents/rules
  call is configured in `~/.claude.json` and not disabled. Severity by REACH: 🔴 emitted at runtime ·
  🟠 doc · 🟤 housekeeping. A clean run is `findings: 0`; `history/`, `rationale/`
  and test fixtures are not scanned.
  - **§ 10** — a fact restated in prose must agree with its owner: the token list → `state-log.sh`
    `TOKENS=`, the phase-command set → `phase-launch-guard.sh` `PHASES`, step numbers and names →
    `CLAUDE.md` § The ticket flow (every `Step k of N` in a SKILL.md, the gate table in `phase-report.md`).
    Change the owner first, then its copies; a copy that disagrees is 🔴.
  - **§ 11** — budgets every instruction file (agents 23 000 B · SKILL.md 25 000 · rules 20 000 ·
    CLAUDE.md 24 000; `BUDGET_FILE` overrides): over budget is 🟤 — never blocks a commit — and the
    retro's cue for a `consolidate` lesson.
  - also budgets the auto-memory (index ≤ 8 KB, line ≤ 200 chars, file ≤ 6 KB, every file indexed, no
    dangling `[[links]]`). A new lesson goes INTO the matching topic file before it earns a file of its
    own; a memory the repo now records is deleted.
- **os-precommit** (`.git/hooks/pre-commit` is a one-line shim to `scripts/os-precommit.sh`): a commit
  that stages `.claude/**` or `CLAUDE.md` runs `system-doctor --commit` (🔴 / 🟠 block; machine-local
  state and budgets are 🟤), plus hooks-contract-test when hooks, `settings.local.json` or the test
  itself are staged. A fresh clone re-creates the shim by hand.
- **Selftests** (temp dirs only, never a live worktree): `python3 -I .claude/scripts/lib/fe-warm-selftest.py`
  (the warm runner, after touching `lib/fe-warm.*`) · `bash .claude/scripts/lib/limits-selftest.sh` (the heavy
  lock, `res_check` caps, fe-check's `ac` parsing, `e2e-affected.py planned`) · `python3 -I
  .claude/scripts/lib/spec-sync-selftest.py` (after touching `spec-sync.sh` / `spec_sync.py`).
- **plan backtest** (`history.sh backtest anchor|prepare|grade|clean <KEY> r<N>`): a plan lesson counts only
  when the panel, run BLIND on the archived round's input (`prepare` builds it), now writes what the escape
  needed (`grade` → `BACKTEST c/t`). Never runs the panel itself (~7 agents, ~26 min).
- **spec-coverage** — prose (living spec) vs proof (e2e) vs unit specs per capability (`--cap <c>`);
  `e2e-coverage.py` resolves each Provenance test id against the e2e repo. A priority list.
- **scenarios-lint** — malformed delta headings (spec-sync drops those requirements SILENTLY), phantom
  MODIFIED / REMOVED, scenario-less requirements, unit rows without a spec (`same spec` inherits the row
  above). Run at the Plan gate. ⚠ awk programs: the system awk is mawk — no `\b`.
- **ac-status** ticks the acceptance criteria with `scripts/lib/criteria.ts` (the one parser fe-check's
  `ac <n>`, ac-ledger and the gates share). `--ship` (ship-preflight's `## ac`) ties each ★ to the tree being
  shipped — a unit ★ by its ac-runs.md PASS, an e2e ★ by a `PASS (e2e: <id>)` row backed by a green line of
  that id in `work/<KEY>/e2e-runs.tsv` (written by `e2e.sh run`, never an agent; plans from 2026-10-18), a check ★ by a verify row
  naming it verbatim — each undrifted, never «by hand» unless the person deferred the test, never a carried
  row. `SHIP-READY` · `UNPROVEN=<n>` (exit 1) · `SKIP:`; a gap → one `Докази` dispute at the ship gate.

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
  only through `e2e.sh`; `specs/<cap>/spec.md` only while `/dev-spec-sync` is the last phase launched. Also
  refuses `rm -rf .claude/work/<KEY>` of a shipped ticket with no newer round in `history/`, and any write to
  `.claude/hooks/*`, `settings.local.json`, `hooks-contract-test.sh` unless a prompt the user typed this
  session names hooks / settings.local / permission / doctor or the file. Paths are judged as resolved. Reads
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
- **`freshness.sh <KEY> [--fetch] [hot]`** — read-only, < 10 s: the branch vs origin/main (never
  stale-by-behind once a commit is in dev), the conflict forecast vs origin/dev in a throwaway index, the
  checkouts. `NEEDS-DECISION (stale-branch|dev-conflicts)` else 🟠 rows under `READY:`. `hot` = files changed
  on dev and not in main.
- **`sync-refs.sh`** · **`coderabbit.sh <KEY>`** — the local main / dev ff'd to origin (every fetch goes through
  `lib/ff-refs.sh` `git_fetch`, queued per repo) · CodeRabbit on the ticket's diff, once per full review round
  (unrefuted findings → `work/<KEY>/coderabbit.md`). Contracts in their headers.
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
- **`merge-to-dev.sh`** — contract in `skills/dev-merge/SKILL.md`; `--push` needs the `merge` gate held and a
  checked merged tree; after a push it polls GitHub (≤ `MERGE_PR_WAIT` s) and prints `PR #<n> MERGED …` plus
  a `RECORD: merge done: …` line; `--pr-state` is read-only. Exit 3 leaves every conflicted file under
  `.worktrees/.merge/<KEY>.conflicts/`.
- **`fe-check.sh <KEY> [tsc] [lint] [fix] [ac <n>] [test [<spec>…]] [suite] [build] [gate] [warm] [cold]`** —
  the ONLY way agents run tsc / lint / unit specs / the build. One foreground call, 540 s deadline, the
  ng-test + heavy locks taken, last line `RESULT: PASS | FAIL | TIMEOUT` (a TIMEOUT is resumed by calling
  again; passed steps are cached under the worktree's tree id). `gate` = tsc → lint → the cold suite → `ng
  build`, ONCE per round in `implement-flow.js`'s Check stage, appends the round to `work/<KEY>/check.md`
  (`## round N · <ISO> · tree <sha> · <verdict>`, a `- tree moved under the run:` line when the tree changed
  mid-run) — its only writer. `ac <n>` = one criterion's unit specs (`lib/ac-specs.ts` from the spec map),
  judged on the warm runner, appended to `work/<KEY>/ac-runs.md`. **Warm runner** (`warm` / `cold`,
  `lib/fe-warm.*`): one detached `ng test --watch` per worktree (~5 GB), ~5 s per `test` vs ~55 s cold; a
  spec file created / deleted / renamed restarts it; the Check stage still runs the suite cold once (the
  CI-equivalent proof). `worktree-stop.sh` kills it unless `--keep-warm`; `FE_CHECK_COLD=1` forces cold.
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
- **`fix-scope.sh <KEY> [--from <tree>] [--to <tree>] [--work <dir>] [--emit-repros]`** — the review gate's scope
  answer on a FIX round, from files: what moved since the tree the round's source judged vs what the open
  `fix-list.md` round cites; on a round `from review` also whether every 🔴 and `**failing input:**` was
  carried (`DROPPED` / `UNPARSED` / `REPRO-DROPPED` / `DEPARTS-UNASKED`, each a dispute; a Blocking-heading
  finding counts whatever its dot). `READY:` · `NEEDS-DECISION (…)` · `SKIP:`; `--emit-repros` prints the
  lines /dev-review pastes.
- **`spec-sync.sh <KEY> plan|apply [--resync]`** (+ `spec_sync.py`) — `/dev-spec-sync`'s text merge: `plan`
  folds the delta into copies under `work/<KEY>/spec-sync/` + `diff.md` (one `_Provenance:_` line per touched
  requirement from the Spec map; untouched requirements byte for byte); `apply` writes exactly the plan or
  nothing. `READY` · `NEEDS-DECISION` (warnings = gate disputes) · `REFUSED` (phantom / duplicate / empty
  MODIFIED, ADDED already present) · `SKIP` · `ERROR`; `apply` → `APPLIED: …`.
- **`ship-preflight.sh <KEY> [--pr-only] [--scan-only] [--pre-push] [--no-gh]`** — `/dev-push`'s survey in one
  read-only call: branch vs origin/main and origin/dev, the tree by area, a scan of ADDED lines (secret · debug
  · focus · ticket-key comment · localhost), the e2e worktree, `## ac` (`ac-status.sh --ship`), `## check`
  (`check.md`'s last round PASS on this very tree, else `/dev-push` runs `fe-check gate` once), the branch's
  PRs. `READY: …` · `READY: nothing to ship` · `NEEDS-DECISION (<reasons>)` → one dispute each at the ship gate
  · `ERROR:`.
- **`ac-ledger.sh <KEY> [plan|open|unmapped] [--drive <file>] [--carry <file>]`** — the verify round's checklist
  from files: a runtime scenario is re-driven only when it has no row, was not PASS / 🟤, or a file in its
  `Files` cell moved since the round that judged it; an unmapped changed file → full round. `open` writes the
  round header + carried rows into `verify.md`; a `--carry` row (`— by the caller`) is never proof.
- **`history.sh`** — the ONLY writer of `.claude/history/` (rounds, `returns.md`, `lessons.md`; the `retro`
  agent writes its own `retro-<n>.md`). `archive <KEY>` runs before every `rm -rf work/<KEY>/` and must answer
  `ARCHIVED` / `SKIP`.
- **`e2e.sh`** — the company e2e repo's runner (`rules/e2e-repo.md`): `setup` / `teardown` / `pr` end in
  `READY:` / `REFUSED:` / `ERROR:` (`setup` finds the pushed branch on origin once the FE worktree is gone;
  several → `NEEDS-DECISION (branch)`);
  `run own|planned|ticket|affected|<spec>… --key <KEY>` exits 0 pass · 1 fail · 2 usage · 3 environment, ONE
  plain foreground call except `/dev-review`'s background round suite. `e2e-affected.py` picks the specs
  (`own` skips the importers of an additive-only Page Object edit; `planned` reads `### e2e to check`, `: none`
  included); `lib/e2e-results.py` writes `work/<KEY>/e2e-runs.tsv` from Playwright's JSON report.
- **`res-guard.sh heavy <label> -- <cmd> · check warm|serve [<KEY>] · status`** (+ `lib/heavy.sh`) — ONE heavy
  job at a time machine-wide (the cold suite, `ng build`, an e2e run, a proof run), the holder named while
  others wait, never inherited by a daemon. Caps for a NEW warm runner (2) / serve (3) and ≥ 6 GB free →
  `NEEDS-DECISION (res-cap)`; `RES_GUARD_FORCE=1` is the person's override.
- **`board.sh`** — the ticket board as one JSON object for the cockpit mod: every `.worktrees/<KEY>` with its step,
  🔒, PR, serve, the next command (the resume rule) and its criteria (`ac-status.sh --json`, cached per ticket in
  `istl-cache/board-ac/`). Phase and 🔒 come from `lib/board-rows.awk`, the very row program `statusline.sh` runs.
  Read-only; ~0.05 s warm.
- **`perf/perf.sh` · `perf/cdt-prep.sh` · `design-tokens.sh` · `scenarios-lint.sh` · `ac-status.sh` · `spec-coverage.sh` ·
  `claude-db.sh` · `gb.sh` · `dev-impact.sh` · `session-trace.sh` · `lib/deps-store.sh`** — see their headers;
  the skill or rule that runs each one owns its usage.

## Models & the review panel

**`review-panel.js`** — finders and models are listed in the script; ONE refuter judges only blocking +
security findings, the rest pass through labelled `unrefuted`. `review-bundle.sh` pre-computes its inputs once
(`--check` says FRESH / STALE — worktrees are shared with parallel sessions).

**`plan-panel.js`** (step 2) · **`implement-flow.js`** (step 3: Red → a fresh implementer per AC, each checked by `impl-critic` → Check;
the main loop checks its result with `ac-status.sh` and `check.md`)

- Facts (blind CoV questions per criterion from the ticket alone ∥ a BE-contract scout ∥ the code-map scout
  → spec / unit-test / e2e-test scouts) → ONE `planner` → Critique (≤ 3 checkers ∥ a premise prover ∥ a
  lessons checker — one question per plan-level lesson, carried by the planner without its L-id; incidents in
  `.claude/rationale/planner.md`) → one Revise pass over the planner-owned blocking gaps. Lane `S` skips the
  critic and the revise.
- In JS, never the critic's call: a refuted premise is a gap; `hidden-decision` / `contradicts-ticket` /
  `false-premise` are blocking; a dead checker or an unanswered question is a coverage gap, not clean; the
  gate asks ≤ 3 disputes. The critic is inline in `plan-panel.js`; `history.sh backtest` replays it blind.

**Invariants** — a dead finder is a coverage gap, not a clean result · a missing refuter verdict is
unverified, not refuted · the workflow throws without a bundle · measure a dimension's cost before cutting one.

## Agentic OS map (`.claude/`)

`ls .claude/{skills,agents,hooks,rules,scripts,workflows}` is the inventory; `CLAUDE.md` § What binds on every
call names the tools (claude-db, the WebStorm MCP, playwright-cli, gb.sh). What neither tells you:

- **playwright-cli**: profile `.claude/browser/cli.config.json` (`PLAYWRIGHT_MCP_CONFIG` in
  `settings.local.json`); snapshots in `.claude/browser/.artifacts/cli/`, logins in `.claude/browser/.state/`;
  `e2e.sh prune` is the housekeeping.
- **`project.db`** indexes `origin/main` (FE) + the running backend's OpenAPI (no-op while the BE is down);
  the ticket's own changes are not in it (grep the worktree, or `claude-reseed.sh --repo <worktree>` +
  `CLAUDE_DB=<db>`). Refresh: `claude-reseed.sh` + `claude-be-index.sh` (`/dev-research`, `/dev-plan` do it).
- **The WebStorm MCP** needs WebStorm open; ⛔ `.worktrees/**` is excluded on purpose (inotify) — an empty
  result there means "not indexed"; a failed call is normal, fall back to grep.
- **Skeletons**: FE-impact → `skills/dev-push/fe-impact.md` (procedure `impact.md`)
  · PR body → `skills/dev-push/SKILL.md` · phase report / state grammar → `rules/phase-report.md`.
- **Mods** — `.claude/mods/` is a local plugin marketplace (`istl-mods`), enabled at local scope in
  `settings.local.json`; edit in place, `/reload-plugins` picks it up. `istl-cockpit`: the ticket pane (board.sh),
  the AC reader (criteria retold in plain Ukrainian by `haiku`, cached in the mod's store), and one session ↔
  one ticket — a `/dev-<cmd>` for another ticket, or one a live session holds (heartbeats in
  `istl-cache/claims/`), is stopped before it loads. Advisory: it fails open; the hooks above stay the guards.
  Checks: `claude plugin validate .claude/mods` · `claude plugin test .claude/mods/istl-cockpit`.
- **Config** — `.claude/settings.local.json` (Claude Code writes its "always allow" grants there too); MCP
  servers in `~/.claude.json` (`figma` + `chrome-devtools` local, `webstorm` + `mongodb` user scope; no
  `.mcp.json`). `context7` /
  `angular-cli` are absent on purpose: the rules make choices current docs don't.
