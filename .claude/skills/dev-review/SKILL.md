---
name: dev-review
description: Step 4 of 6 (Review) — one reviewer (two lenses on an L ticket) in parallel with the verify agent running the QA cases (screen · request · DB) on the ticket's serve. FAIL only on a code defect (a blocking finding with a repro, or a QA case failed because of the code); data and environment are notes. A FAIL writes a fix round (at most 2 per plan) and goes back to /dev-implement by itself; a PASS goes on to /dev-push. Standalone (`--staged`, `--range`) it only reports. Invoke explicitly as /dev-review; launch from the user's pick or /dev-implement's hand-off (phase-launch-guard.sh).
argument-hint: "[TICKET-KEY] [--staged | --range <a..b>]"
---

# /dev-review — step 4 of 6  🔒 only when the person must decide

`rules/flow-phase-report.md` binds. Writer ≠ certifier: the reviewer and the verify agent never wrote this code.

**Standalone** (`--staged`, `--range a..b`, no KEY): ONE `reviewer` agent on that diff; report its findings ranked,
no gate, no state.

**Precondition:** an `implement done` line newer than any `implement started`, and `check.md`'s last round PASS on
the tree (else `fe-check.sh <KEY> gate` once; still red → a `Далі` selector `→ /dev-implement`).
**Re-entry:** the last phase line is `review gate: auto-fix …` → `Виправити → /dev-implement` selector, nothing re-run.
The last phase line is `review done (…)` with the review gate `pending` → hold § 3 again from `review.md` /
`verify.md`, nothing re-run.
**First action:** `state-log.sh <KEY> start` (first of the session) · `state-log.sh <KEY> begin review`.

## 1 — Facts (one parallel message)
- no `work/<KEY>/qa-cases.md` (a ticket planned before 2026-11-01) → ONE `qa-cases` agent first (its prompt: the KEY,
  the work dir, «write the cases»; on a fix round also «only the behavior the fix items change, 1–4 cases») — verify
  has nothing to run without it;
- the tree: `bash -c '. .claude/scripts/lib/ws.sh && tree_id <abs .worktrees/<KEY>>'`; the round number N = the
  count of `## round` in `verify.md` + 1; a **fix round** when `fix-list.md`'s last round is `closed: implement
  done` and `review.md` has a round — then `prevTree` = the tree of `review.md`'s last round, and `cases` = the TC
  ids of the fix items plus the cases whose steps touch the fixed files;
- a fresh serve: `worktree-stop.sh <KEY> --keep-warm && worktree-serve.sh <KEY>`; `be-status.sh`;
- the logins the cases need (`rules/flow-dev-db.md` § How verify/testing uses the DB — the agents never read a
  credentials file);
- `plan.md` says `measure: needed` → `perf.sh <KEY> after --only <modules>` + `perf.sh <KEY> compare` before § 2.

## 2 — The round
```
Workflow({ scriptPath: '<ws>/.claude/workflows/review-flow.js', args: {
  key, ws, tree, serve: 'http://localhost:<port>', session: '<KEY>', logins, round: N, lane,
  fix: <bool>, prevTree, cases: 'all' | '<TC ids>' } })
```
It returns `REVIEW-ROUND: PASS | FAIL | PARTIAL | CAP`, the fix `items` and ≤ 10 lines; `review.md`, `verify.md`
and (on a FAIL) the fix-list round are already written.

## 3 — After it
`state-log.sh <KEY> line "review done (PASS|FAIL|PARTIAL|CAP, <n PASS>/<m cases> cases): <ISO> · agents:<n>"`.
- **PASS** → print the launch question as plain text, `state-log.sh <KEY> auto review "PASS"`, then `Skill(dev-push,
  <KEY> --push)` (push asks before anything leaves the machine).
- **FAIL** → `state-log.sh <KEY> auto review-fix "<n> items"`, then `Skill(dev-implement, <KEY>)`. A REFUSED →
  the selector below.
- **PARTIAL** (a reviewer died, verify blocked, a P1 case not run) or **CAP** (a third fix round) → ONE
  `AskUserQuestion`, `header: "Рев'ю"`: what was checked, what not and why, the items in plain words.
  PARTIAL → `Перевірити ще раз → /dev-review` · `Прийняти → /dev-push --push` · `Поки що зупинитися`.
  CAP → `Виправити ще раз → /dev-implement` (then `fix-list.sh <KEY> round --from review --person` with the
  workflow's `items` on stdin) · `Прийняти як є → /dev-push --push` · `Поки що зупинитися`.
  Answers per `rules/flow-phase-report.md` § 2 (`Прийняти` → `state-log.sh <KEY> approve review` + launch).

BLOCKED cases (data, environment) and the reviewer's notes are shown as `🔵` lines at push — never a fix item.
