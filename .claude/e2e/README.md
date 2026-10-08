# Capability e2e suite — the executable twin of the living spec

`.claude/specs/<capability>/spec.md` says what the FE does, in prose.
`.claude/e2e/<capability>/` proves it, by running.

Same capability names, same Requirement/Scenario names. Anchored to the capability and never to a
ticket — which is why `/dev-spec-sync` tearing down `work/<KEY>/` cannot take a test with it.

Driven by **`/dev-e2e`** (`skills/dev-e2e/SKILL.md`) over **`scripts/e2e.sh`**. Do not run
`npx playwright test` by hand: the script owns URL resolution, the backend precheck, the credentials
and the run record, and skipping it produces a run that lies about what it proved.

```bash
bash .claude/scripts/e2e.sh doctor                 # is anything even ready
bash .claude/scripts/e2e.sh run get-leads          # one capability
bash .claude/scripts/e2e.sh run --all --key ISTL-7507 --diff   # + that ticket's pending tests; only NEW reds fail
bash .claude/scripts/e2e.sh status                 # tests · pending · last full run · red age
bash .claude/scripts/e2e.sh coverage --cap get-leads   # which requirement/scenario has a test, by name
bash .claude/scripts/e2e.sh lint                   # does every spec file still parse (no browser)
bash .claude/scripts/e2e.sh ui --key ISTL-7683     # watch: UI mode in your browser (tree · run · live view · trace)
bash .claude/scripts/e2e.sh ui-stop                # close it — it holds the run lock while open
bash .claude/scripts/e2e.sh report                 # the last run's HTML report
```

## Pending → promoted: the suite changes when `spec.md` changes

A ticket's tests describe behavior that is not merged yet, so they do not go into the shared files:

| Stage | File | Runs |
|---|---|---|
| authored at step 6 (first PASS of a `verify·e2e` row) | `<capability>/<KEY>.pending.spec.ts` | only `e2e.sh run … --key <KEY>` |
| `/dev-spec-sync <KEY>` (PR merged, delta folded into `spec.md`) | `<capability>/<KEY>.spec.ts` | always |

Under `--key <KEY>` the promoted describes of requirements that ticket MODIFIES/REMOVES are skipped
(visibly, with the reason): the pending file carries their new version. Promotion
(`e2e.sh promote <KEY> --apply`) cuts the superseded describes by name and renames the pending file —
the same replace-by-name `spec.md` gets. `e2e.sh check <KEY>` refuses a pending test whose names are
not in the ticket's delta, because promotion could not place it.

## Conventions

| Thing | Rule |
|---|---|
| Directory | `<capability>/` — kebab-case, identical to `.claude/specs/<capability>/` |
| File name | must end in `.spec.ts` (`get-leads.spec.ts`); the runner ignores anything else. A ticket's: `<KEY>.pending.spec.ts` |
| `describe` title | the living spec's `### Requirement: <name>`, verbatim — top level, at column 0, closed by `});` at column 0 |
| `test` title | the living spec's `#### Scenario: <name>`, verbatim |
| Shared helpers | `<capability>/<capability>.helpers.ts` (exported; never a `.spec.ts`), so a pending test promotes unchanged |
| Auth | `test.use(asRole('wholesaler'))`; omit entirely for guest-facing pages |
| Visual test | title ends with `@visual`; excluded unless `--visual`; baseline via `e2e.sh baseline` |
| Data | assert structure and behavior — never row counts or specific records from shared `stl-dev` |

## What the fixtures give you

- `test`, `expect` — from `fixtures/test.ts`, not from `@playwright/test` directly.
- Every test automatically fails on an **uncaught exception or a 5xx**. Console errors are attached
  to the report but do not fail a test on their own: this app logs benign ones on healthy pages, and
  a suite that cries wolf stops being read. Opt in per test with `expectNoConsoleErrors(consoleErrors)`.
- `asRole(role)` — a cached signed-in session. `fixtures/global-setup.ts` logs each requested role in
  once and reuses it for 8h; `E2E_FRESH_LOGIN=1` forces a new login.
- `fixtures/login.ts` is the single place that knows this app's sign-in screen. If login is
  redesigned, exactly one file changes.

## Credentials

Passwords for the `ilya-*` dev accounts come from the workspace creds file, which agents may not
read. `scripts/e2e.sh` loads it at runtime and exports `E2E_PW_<ROLE>` for the child process only —
values are never printed, and `e2e.sh doctor` reports variable *names* alone.

## Environment knobs

| Var | Default | Meaning |
|---|---|---|
| `E2E_BASE_URL` | — | set by `e2e.sh`; the suite refuses to start without it |
| `E2E_ROLES` | derived from the specs being run | which roles global-setup signs in |
| `E2E_WORKERS` | `1` | the local BE is shared; raise deliberately |
| `E2E_RETRIES` | `0` | a retry that turns red into green is hiding a flake, not fixing one |
| `E2E_STATE_MAX_AGE_H` | `8` | how long a cached session is reused |
| `E2E_FRESH_LOGIN` | — | `1` ignores cached sessions |
| `E2E_IGNORE_BE` | — | `1` runs against a down backend (the results then prove nothing) |

Everything in `.artifacts/` and `.state/` is disposable. `.state/` holds dev-account session tokens —
never copy it out of the workspace.

## Layout — one home for everything the browser layer produces (2026-09-08)

| Path | What | Who writes it | Cleanup |
|---|---|---|---|
| `<capability>/*.spec.ts` | the suite | `/dev-e2e author` | never automatic |
| `<capability>/__screenshots__/` | approved visual baselines | `e2e.sh baseline` (human-approved) | never automatic |
| `.artifacts/runs/<slot>/results/` | traces + screenshots of failed suite runs; slot = `--key`, else `localhost-<port>` | `e2e.sh run` | `e2e.sh prune` |
| `.artifacts/runs/<slot>/html/` · `run.log` | that slot's last HTML report (`e2e.sh report [--key K]`) and live run log; `.artifacts/run.log` links the newest | `e2e.sh run` | overwritten per slot |
| `.artifacts/cli/` | `playwright-cli` snapshots, console logs, screenshots | the verify agent, `--annotate` | `e2e.sh prune` |
| `.state/localhost-<port>/<role>.json` | login storageState per origin, **shared** by the suite's fixtures and the verify agent's `state-save`/`state-load` | both | ages out (`E2E_STATE_MAX_AGE_H`) |
| `.last-run.json` | when each capability last ran, and how — folded under a short `e2e-record` lock | `e2e.sh run` | — |

Runs against **different serves run in parallel** (2026-10-08): the run lock is per origin
(`istl-locks/e2e-run-localhost-<port>.lock`), so only two runs on the same serve queue — and the
waiting one prints `WAITING: <holder> …` at once instead of hanging silently.

`cli.config.json` here is the `playwright-cli` profile. The CLI would normally look only at
`<cwd>/.playwright/cli.config.json`; instead `settings.local.json` sets `PLAYWRIGHT_MCP_CONFIG` to this
file for every Bash call in a Claude session (agents included), which is what routes its output into
`.artifacts/cli/`. In your own terminal export the same variable, or the CLI runs on defaults and
litters `.playwright-cli/` under the cwd. Still run it from the workspace root — that is the one cwd
where a fallback cannot land inside a git worktree. `.playwright-mcp/` was the
old Playwright MCP's output — the MCP is gone; browser driving is the CLI (`rules/os-internals.md` § Agentic OS map).
