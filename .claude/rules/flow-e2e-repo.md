---
name: e2e-repo
description: How a ticket's browser tests are written in the company e2e repo (iSpeedToLead/e2e-tests) against the LOCAL stack — layout, whose rules win where, which tests run, the data and isolation rules, the per-phase lifecycle. Read by the planner and the verify agent; loads on the e2e repo and the e2e scripts.
paths:
  - "e2e-tests/**"
  - ".claude/scripts/e2e/**"
---

# The company e2e repo — where a ticket's durable tests live (since 2026-10-12)

The e2e suite is a project of its own: `iSpeedToLead/e2e-tests` (Playwright + TypeScript, owned by
Automation QA, Oleksandr Kasianov). A ticket's durable browser tests are written THERE, by ITS rules, against
the ticket's stack — its worktree serve plus the backend that serve talks to (remote dev by default, the
shared local backend for a ticket served `--local`; `e2e.sh` follows `.worktrees/.serves/<KEY>.backend`) —
and reach the repo through a
review PR opened only after the feature is on dev. The OS's own old suite (`.claude/e2e/`) was frozen
2026-10-12 and removed 2026-10-15, never ported — new tests come only with new tickets.

## Layout
- `<ws>/e2e-tests/` — the main checkout. Read it, never work in it (like the FE main checkout).
- `<ws>/e2e-tests/.worktrees/<KEY>/` — the ticket's e2e worktree (`e2e.sh setup <KEY>`): its own branch,
  named like the FE branch (`feature/ISTL-NNNN-<slug>`, which is their lane format), cut from `origin/main`.
  `node_modules` and `env/.env.local` are symlinks to the main checkout.
- `.claude/scripts/e2e/e2e.sh` — the ONLY way to run the suite (`run own|planned|ticket`, `lint`, `pr`,
  `teardown`, `doctor`, and `ui` — Playwright UI mode for a person, never a phase's run); never
  `npx playwright test` by hand. `e2e-affected.py` decides which specs a
  ticket runs; against remote dev their API client gets its one host directly; for a `--local` ticket
`e2e-gateway.mjs` (:3005) gives it one host for `/api` (:3000) and `/api/v2` (:3001).
- `.claude/browser/` is the browser layer the OS itself needs: `cli.config.json` (playwright-cli),
  `.state/` (verify logins, perf), `.artifacts/runs/<KEY>/` (run logs). `scripts/perf` loads
  Playwright from `e2e-tests/node_modules`. The old `.claude/e2e/` folder is gone (2026-10-15).

## Whose rules win where
**Inside the e2e repo, ITS documents decide HOW a test is written** — they bind our agents exactly as
`rules/*.md` bind FE code:
- `PROJECT_MANIFEST.md` § Gates and § Conventions (the test-id vocabulary lives there);
- `.claude/references/`: `page-objects.md`, `testing-ui.md`, `playwright-conventions.md`,
  `testing-discipline.md`, `test-data.md`;
- the Subsystem Map whose `boundary_paths` the change touches (`Documentation/subsystems/<slug>.md`):
  reconciled IN THE SAME COMMIT as the code, `last_touched` = today's `date +%F` — their pre-commit hook
  rejects the commit otherwise;
- the id grammar `UI-<DOMAIN>-<GROUP>-<NN>` as the first token of the title AND a tag
  (their `test-id-registry.json`; a new DOMAIN/GROUP is a vocabulary change to name at the gate);
- Page Objects only — no raw selector in a spec, no `expect` in a Page Object, `(page, isMobile)`;
- test hooks are `data-testid` — the FE already carries 245 on `origin/main` (303 on `dev`) and not a single
  `data-test` (checked 2026-10-12); a new hook goes into the FE as `data-testid="feature-action"`
  (`rules/code-angular-conventions.md`) and into the Page Object as `getByTestId('…')` (their config keeps
  Playwright's default `data-testid`). Their `page-objects.md` example `[data-test="submit"]` is
  illustrative only — no Page Object uses it;
- commit subject `ISTL-NNNN: <imperative subject>`, English, no AI trailer (their `commit-msg` hook).

**Our OS decides WHEN, and who approves.** Where their workflow says otherwise, ours wins and the
difference is a known deviation to settle with QA, not a silent one:
- no commit before `/dev-push` (theirs: autonomous commits per checkpoint);
- one e2e worktree per ticket, several open at once (theirs: one lane at a time, no worktrees) — our lanes
  never touch their shared files (`Documentation/_ideas/`, `GLOSSARY.md`), which is what their rule protects;
- no `Documentation/_specs/<slug>/` per ticket — our `plan.md` + `scenarios.md` are the spec;
- the review PR is opened by us after the FE merge to dev, reviewed and merged by QA (theirs: the user
  opens and merges) — § Merge into `main` is never ours.
Their `CLAUDE.md` loads when an agent reads files there; its routing table, lanes and autonomous commits do
not apply to our runs — their Gates and conventions do.

## Merge into `main` is never ours (user, 2026-10-14)
Our push access to `iSpeedToLead/e2e-tests` covers the ticket's own branch and its PR, nothing more.
Oleksandr Kasianov (`kasianov-kas`) merges every PR into `main`, when the feature is where the tests
expect it (stage; prod for an `@prod` test). So, for agents and for the user's own commands alike:
- we push only `feature/<KEY>-<slug>`, never `main` (no `git push … main`, no local merge into `main`);
- we open the PR → `main` with `kasianov-kas` as reviewer, and that is where our part ends;
- never `gh pr merge` (no `--auto`, no `--admin`), never `gh pr review --approve` on our own PR, never mark
  his threads resolved — a review comment is answered with a commit on the same branch and a reply;
- a PR whose prerequisite is not out yet (the FE change not on prod) opens as a draft and says so in its
  first line; marking it ready is the user's call.

## Which tests run — never the whole suite
A ticket runs its own tests and the tests its plan names, nothing else (user, 2026-10-12; 2026-10-15: the
computed `affected` run left the flow — it ran every round and slowed the machine). Their CI runs the full
suite on stage; a local full run is never part of the flow.
- `own` — specs the ticket's e2e branch adds or changes, plus every spec that uses a Page Object, helper or
  fixture the branch changed.
- `affected` — CANDIDATES, never a phase's run: specs the FE diff can break: the selectors of changed components, removed `data-test*` /
  `formControlName` / `aria-label` / `placeholder` values, removed multi-word texts and routes, looked up in
  their Page Objects and UI specs and followed through their users to the specs. The planner proposes
  `plan.md § e2e to check` from it (and from its own read of the Page Objects); the person approves that
  list at the Plan gate.
- `planned` — the specs `plan.md § e2e to check` names (a backticked path, or a test id → the spec holding
  it); the verify agent judges each red. A red it diagnosed as not this ticket's (env, seed data, a
  stale test awaiting heal) is a **known red**: listed in `work/<KEY>/e2e-known-red.txt` and skipped by
  every later run of the ticket (`e2e.sh run … --known-red`), named at each gate, never re-diagnosed.
- `ticket` = `own` ∪ `planned` — the Review round's run, the only one (user, 2026-10-16: Push runs
  no e2e; a tree that moved after Review goes back through `/dev-review`, where an unchanged
  run answers `CACHED`). Every run takes the machine-wide heavy lock, niced.
All three run UI specs only (`tests/**/UI/**`, project `Desktop Chrome`). Their API / integration specs
write state every developer on stl-dev shares — global `settings` (`updateSettingBySlug`), premiums,
coupon clubs, one Mailosaur SMS number — so a local run would disturb other tickets and people; `e2e.sh`
names them as "not run locally" and their stage CI runs them. A spec file named explicitly
(`e2e.sh run <spec>`) is run as asked — never an API spec on stl-dev without the user saying so.
A `planned` spec that goes red is fixed IN THIS TICKET'S e2e branch (the locator or the expectation the
feature legitimately changed), after the REGRESSION-vs-STALE diagnosis — in the ticket flow diagnosed by a verify agent (triage) and changed by the e2e-author, asked about at the
review gate; ad hoc: run `e2e.sh run <spec> --key <KEY>`, drive the step with `playwright-cli`, write the
one-line diagnosis BEFORE any edit, and show a STALE edit's diff to the person first. A REGRESSION is
an FE bug: the code is fixed, the test is not touched.

## Data — the suite's fixtures may write to stl-dev (user, 2026-10-12)
Remote dev and the local backend share one database, `stl-dev`; the suite runs against it. Its fixtures register a fresh user,
seed their own lead and delete both afterwards — that is the allowed write path, and the only one:
- a new test arranges its OWN data: `dataGenerator.generateNewUser()` + `registerUser`, its own seeded
  lead; it hands each record to the cleanup store (`userData`, `leadIdsToDelete`) the moment it exists;
- the shared seed accounts (`autotest+*@ispeedtolead.com`, `aqa@…`, fixed emails in
  `data-providers/user-data-provider.ts`) are logged in and READ, never changed — no balance, card,
  subscription or setting edits on them: two tickets running at once would see each other's state;
- nothing is asserted about data the test did not create (counts, other users' leads);
- the agents' own DB access stays READ-ONLY (`rules/flow-dev-db.md`); no `mongosh`, no `update-many`, no
  hand-made fixture. Writes happen only inside the suite's code, and only through its fixtures.
Known gap: `autotest+admin_lead_hub_manager@ispeedtolead.com` (`createLeadHubManagerClient`) does not exist
on stl-dev (2026-10-12) — a test that needs it is `manual` locally.

## Isolation between tickets
Code: one e2e worktree and branch per ticket. App: `BASE_URL` = that ticket's serve port. Data: per-test
users and leads (above). Runs: one lock per serve origin, artifacts per KEY. The gateway is stateless and
shared. Two tickets can verify at the same time without touching each other.
The shared pieces, and what guards each:
- the main checkout — read by the planner and by a ticket with no e2e worktree (`planned`); such a run
  holds a shared lock, and `e2e.sh setup` fast-forwards main to `origin/main` only under the exclusive one
  (skipped, with a note, while a run reads it). Nobody works in it;
- `node_modules` (every worktree links to main's) — `e2e.sh install` refuses while any e2e run holds its lock;
  setup warns when an upstream `package-lock.json` change means an install is due;
- the repo's refs — two sessions fetching at once collide on ref locks; `e2e.sh` retries the fetch once.
One KEY in two sessions is still unsupported, exactly as for the FE worktree.

## Env — owned by the user
`e2e-tests/env/.env.local`, created by the user, read by nobody else (hook-blocked like every `.env`):
`DB_CONN_STRING` + `DB_NAME` (stl-dev), `MAILOSAUR_API_KEY`, `MAILOSAUR_SERVER_ID`, `STRIPE_SECRET_KEY`
(sandbox), `PROVIDER_ID`. `e2e.sh` sets `BASE_URL`, `API_URL`, `ENV_NAME=local` and a dead
`SLACK_WEBHOOK_URL` itself (dotenv never overrides them), replaces their Slack reporter with
`list,html`, and blanks `CF_ACCESS_CLIENT_ID` / `CF_ACCESS_CLIENT_SECRET` — the env file may be a copy of
their dev one, and with a token set their fixture warms up CF hosts derived from `API_URL` (and prints
the token into the failure log) even on a local run. Once per clone the user runs
`git -C e2e-tests config core.hooksPath .githooks` — without it their freshness and test-id gates never run
locally and the PR fails `doc-freshness`. `e2e.sh doctor` checks both.

## Lifecycle — one row per phase
| Phase | What happens in the e2e repo |
|---|---|
| Plan | the planner reads the e2e main checkout: which Page Objects cover the touched screens, which existing specs are at risk; each `verify·e2e` row names the test it becomes — an existing id it changes or `new UI-<DOMAIN>-<GROUP>` |
| Review (verify) | `e2e.sh setup <KEY>`; each round runs `ticket` (own ∪ planned); `workflows/verify-flow.js`: drivers prove the rows by hand, a verify agent triages the run's reds, `e2e-author` writes the proven rows' tests and fixes the planned reds diagnosed STALE, the own run repeats when the e2e code moved, then `e2e.sh lint` |
| Push | no run — Review's round is the proof; the e2e worktree is committed (`ISTL-NNNN: …`, map reconciled) and its branch pushed with the FE push — no PR yet |
| Merge | after the FE merge to dev, the merge gate's second question opens the review PR (`e2e.sh pr`) → `main`; `pr` first runs the range half of their PR CI (`check_map_freshness.py --range origin/main HEAD`, the AI-trailer scan) so the PR never opens red |
| Spec sync | the living spec's Provenance names the test ids; `e2e.sh teardown` removes the e2e worktree (refuses unpushed work); the PR lives on, QA merges it once the feature reaches stage |
| Return | QA review comments after teardown → `e2e.sh setup <KEY>` recreates the worktree from the pushed branch |

Why the PR waits for dev and its merge waits for stage: their `main` describes what stage runs (their PR
#129 waited on exactly this). A test of a feature that is not on stage yet is red in their daily CI.
