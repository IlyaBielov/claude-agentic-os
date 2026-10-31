---
paths:
  - ".claude/work/**"
---
# Artifacts (`work/<KEY>/`)

Gitignored, persist after merge.

| File                               | Writer            | Notes                                          |
|------------------------------------|-------------------|------------------------------------------------|
| `ticket.md`                        | `jira-fetch.sh`   | the single parser; refetch emits `## 🆕 Delta` |
| `research.md`                      | `research-write.sh` | digest · user-context · analysis · slack-sweep · verdicts — five writers, one flock |
| `git.md`                           | `git-context.sh`  | rewritten every run; carries branch DECISION   |
| `plan.md` + `scenarios.md`         | planner           | the contract spec-sync merges back             |
| `plan-critic.md`                   | main loop (plan-panel `markdown`) | the critic's gaps, premises, people's rules — the plan gate's evidence |
| `plan.md § Brief`                  | main loop         | rules + scout `### Index` for writing agents   |
| `specs.red.md`                     | the spec-author (`implement-flow.js` Red) | the RED specs and their red run, as a report |
| `specs.red/` · `spec-tamper.md`    | `spec-tamper.sh`  | frozen RED spec files · the diff against them  |
| `floor-guard.md`                   | `floor-guard.sh`  | checks the code / configs loosened, a round per tree |
| `design.md` + `design/*.png`       | `/dev-figma`      | per-node tokens · breakpoint · cached frame; the verify agent's only Figma reference |
| `verify.md` / `design-feedback.md` | the verify agent (`/dev-review`) | the review gate · a FAIL's fix-list round · spec-sync's test ids |
| `fix-list.md`                      | the review gate's `Виправити` (or push's check) | the open fix round's scope, items prefixed `AC<n> ·`; read by `/dev-implement` |
| `ac-runs.md`                       | `fe-check.sh` (`ac <n>` · `suite`) | per-criterion unit verdicts, append-only, last line per criterion wins; `ac-status.sh` ticks unit rows from it |
| `check.md`                         | `fe-check.sh gate` (`implement-flow.js` Check) | one round per gate run: tree id · verdict · a line per step · `fix rewrote:`; `/dev-push` ships only that tree (`ship-preflight.sh` `## check`), `fix-scope.sh` reads it for a round `from check` |
| `review.md`                        | main loop (`/dev-review`) | the panel's / reviewer's output, per `## round N · <ISO> · tree <sha>` (fix-scope.sh reads the tree) |
| `state.md`                         | `state-log.sh`    | append-only state machine                      |
| `<KEY>-FE-IMPACT.md`               | `dev-impact.sh`   | attached to Jira                               |
| `session-trace.md`                 | `session-trace.sh` (`/dev-close`, `/dev-retro`) | the run's friction timeline from the transcripts; the `retro` agent's input |
| `perf/` (`before/` · `after/` · `compare.md`) | `perf/perf.sh` | only when the plan says `measure: needed` |
| `screens/r<N>/row<k>-<i>.png` · `row<k>.webm` | the verify agent | what verify saw per driven row (`rules/flow-verify-media.md`), named under the row as `shot:` / `clip:`; the AC reader links them; not archived |
| `screens/<what>.png`                | main loop         | a screenshot for a question to a person (`flow-phase-report.md` § 3), linked by its full `file://` path; not archived — images stay out of history |

- **What outlives the teardown:** `history.sh archive <KEY>` copies a shipped run's `state.md`,
  `ticket.md`, `research.md`, `git.md`, `plan.md`, `plan-critic.md`, `scenarios.md`, `specs.red.md`, `spec-tamper.md`,
  `design*.md`, `check.md`, `verify.md`, `fix-list.md`, `review.md`, the FE-IMPACT, `perf/compare.md`,
  `session-trace.md` (Claude Code prunes the transcripts it came from), `dev-test-plan.md` (the person's
  post-merge check on dev) and `attachments/INDEX.md` into `.claude/history/<KEY>/r<N>/` + a `round.md` summary. Not the images,
  `specs.red/`, `review-bundle/` — code lives in git. A new artifact a retro would need → add it to
  `KEEP` in `scripts/close/history.py`.
- `ticket.md` is probe-first. `git.md` also carries the exact `worktree-setup.sh` command.
- `jira-ctx-changed.sh` skips verdicts whose facts did not move.
- `phase-times.sh <KEY>` turns `state.md` into work-vs-gate-wait telemetry.
- The GitHub repo for link building is cached in `${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo` (re-derived from the FE origin remote when missing).
