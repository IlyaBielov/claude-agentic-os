---
paths:
  - ".claude/work/**"
---
# Artifacts (`work/<KEY>/`)

Gitignored, persist after merge.

| File                               | Writer            | Notes                                          |
|------------------------------------|-------------------|------------------------------------------------|
| `ticket.md`                        | `jira-fetch.sh`   | the single parser; refetch emits `## 🆕 Delta` |
| `research.md`                      | `research-write.sh` | digest · user-context · analysis · slack-sweep · verdicts — several writers, one flock |
| `git.md`                           | `git-context.sh`  | rewritten every run; carries branch DECISION   |
| `plan.md`                          | main loop (plan-panel's `markdown`) | `## Розуміння`, the FE↔BE contract table, steps, tests, Open questions; lane S/M/L |
| `qa-cases.md`                      | the `qa-cases` agent (blind to the plan) | `## TC<n> · P1|P2 · AC<m>` — Хто · Кроки · Екран · Запит · БД · Джерело · Запис, then `## Питання` (`❓ суперечність:` · `❓ стан:` · `❓ критик:` appended by `/dev-plan`) (`rules/flow-verify-design.md`); `plan-cases-diff.sh` reads it, the plan gate asks the lines, verify runs the cases at Review |
| `design.md` + `design/*.png`       | `/dev-design`      | per screen: mockup · «before» shot · components · tokens · what the mockup lacks · conflicts |
| `design/shots.json` · `design/shots/{before,after,diff,annot}/` | `/dev-design` (manifest) · `design-shots.sh` · `design-img.py` | the frozen manifest; shots by the same conditions; diff zones; labelled copies for the person; not archived |
| `implement.md`                     | `/dev-implement` § 2 (main loop, the implementer's report verbatim) | the implementer's claims of the last round, checked by `impl-ledger.sh`: a line per criterion with its proof (`unit:` · `screen: TC<n>` · `blocked`), the hazards it closed, `fixed`, notes; the reviewer reads it first — claims, not a verdict |
| `screens/impl/tc<n>.png`           | the implementer   | its own look at a criterion's ★ case (`agents/implementer.md` § On the screen); not archived |
| `check.md`                         | `fe-check.sh gate` | one round per gate run: tree id · verdict · a line per step; `/dev-push` ships only that tree (`ship-preflight.sh` `## check`) |
| `review.md`                        | `/dev-review` § 2.5 (main loop) | the reviewer's findings per `## round N · tree <id> · <lens>` (from `review-flow.js`'s `reviewMd`) |
| `db-writes.md`                     | `db-ledger.sh` (the only writer; verify calls it) | one row per write a QA case made on dev through the app: the case, the account, the request, what, the value before, the cleanup, `open` → `closed` with the read-back; an open row = a leftover (PARTIAL, shown at push and close) |
| `verify.md`                        | the verify agent  | per round: one line per QA case — PASS · FAILED (код) · BLOCKED (дані / середовище) — and `### Вердикт`; a `· dev · … deploy <sha>` round is `/dev-close`'s P1 run on deployed dev (no writes, never a fix item) |
| `fix-list.md`                      | `fix-list.sh`     | the open fix round: only code defects, ≤ 2 rounds per plan; read by `/dev-implement` |
| `state.md`                         | `state-log.sh`    | append-only state machine                      |
| `<KEY>-FE-IMPACT.md`               | `dev-impact.sh`   | attached to Jira                               |
| `session-trace.md`                 | `session-trace.sh` (`/dev-retro`) | the run's friction timeline from the transcripts; the `retro` agent's input |
| `perf/` (`before/` · `after/` · `compare.md`) | `perf/perf.sh` | only when the plan says `measure: needed` |
| `screens/r<N>/tc<n>.png`           | the verify agent  | one screenshot per QA case at its proving state (`shot:` under the case in `verify.md`); not archived |
| `screens/<what>.png`               | main loop         | a screenshot for a question to a person (`flow-phase-report.md` § 3), linked by its full `file://` path; not archived |

- **What outlives the teardown:** `history.sh archive <KEY>` copies a shipped run's text artifacts (the `KEEP`
  list in `scripts/close/history.py`: `state.md`, `ticket.md`, `research.md`, `plan.md`, `qa-cases.md`,
  `implement.md`, `check.md`, `review.md`, `verify.md`, `fix-list.md`, the FE-IMPACT, `session-trace.md`, …) into
  `.claude/history/<KEY>/r<N>/` + a `round.md` summary. Not the images — code lives in git.
- `ticket.md` is probe-first. `git.md` also carries the exact `worktree-setup.sh` command.
- `research-report.sh --changed` skips the `overall` verdict when its facts did not move.
- `phase-times.sh <KEY>` turns `state.md` into work-vs-gate-wait telemetry.
- The GitHub repo for link building is cached in `${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo` (re-derived from the FE origin remote when missing).
