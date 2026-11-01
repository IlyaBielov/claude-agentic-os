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
The last phase line is `review done (…)` with the review gate `pending` and NO `note: review gate: …` line after it
→ hold § 3 again from `review.md` / `verify.md`, nothing re-run. A `note: review gate: Перевірити ще раз` after it is
the person's re-check → a new round (go on below).
**First action:** `state-log.sh <KEY> start` (first of the session) · `state-log.sh <KEY> begin review`.

## 1 — Facts
First, alone: no `work/<KEY>/qa-cases.md` (a ticket planned before 2026-11-01) → ONE `qa-cases` agent (its prompt: the
KEY, the work dir, the lane, «write the cases»; on a fix round also «a fix round: only the behavior these items
change, 1–4 cases» + the items of `fix-list.md`'s last round verbatim) — verify has nothing to run without it. Then
one parallel message:
- the tree: `bash -c '. .claude/scripts/lib/ws.sh && tree_id <abs .worktrees/<KEY>>'`; the round number N = the
  count of `## round` in `verify.md` + 1;
- the round type: a **fix round** when the last `## ` section of `fix-list.md` is a `## round` closed `implement
  done` (a `## plan` after it means a new plan — a full round), `review.md` has a round, and that round's tree is
  not the current tree — then `prevTree` = that tree, and `cases` = the TC ids of the round's `- TC<n>` items when
  every item is one, else `all`. A re-check after PARTIAL (`note: review gate: Перевірити ще раз`) or a
  `prevTree` equal to the current tree → a **full round** (`fix: false`, `cases: all`);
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
It returns `REVIEW-ROUND: PASS | FAIL | PARTIAL`, the fix `items`, `reviewMd` and ≤ 10 lines; the verify agent has
already appended its round to `verify.md`.

**2.5 — Write the round (the main loop, never a transport agent; files, never a heredoc of agent text):**
- Write `reviewMd` verbatim to `work/<KEY>/.round/review-r<N>.md`, then `cat <that file> >> <abs work/<KEY>/review.md>`.
- FAIL → Write the `items` (one per line, verbatim) to `work/<KEY>/.round/items-r<N>.txt`, then
  `bash .claude/scripts/check/fix-list.sh <KEY> round --from review < <that file>`. Its last line decides:
  `WROTE:` → FAIL · `REFUSED: cap …` → **CAP** (a third round — the person's) · any other `REFUSED:` / `ERROR:` →
  **PARTIAL**, the line shown at the gate (a round that was not written must never loop back to Implement).

## 3 — After it
`state-log.sh <KEY> line "review done (PASS|FAIL|PARTIAL|CAP, <n PASS>/<m cases> cases): <ISO> · agents:<n>"`.
- **PASS** → print the launch question as plain text, `state-log.sh <KEY> auto review "PASS"`, then `Skill(dev-push,
  <KEY> --push)` (push asks before anything leaves the machine).
- **FAIL** (§ 2.5 wrote the round: `fix-list.sh <KEY> open` prints it) → `state-log.sh <KEY> auto review-fix "<n>
  items"`, then `Skill(dev-implement, <KEY>)`. A REFUSED → ONE `AskUserQuestion` with only `Виправити →
  /dev-implement` (the round is already written — no new one) · `Поки що зупинитися`; a FAIL is never accepted.
- **PARTIAL** (a reviewer died, verify blocked, a P1 case not run) or **CAP** (a third fix round) → ONE
  `AskUserQuestion`, `header: "Рев'ю"`: what was checked, what not and why, the items in plain words.
  PARTIAL → `Перевірити ще раз → /dev-review` · `Прийняти → /dev-push --push` · `Поки що зупинитися`.
  CAP → `Виправити ще раз → /dev-implement` (then `fix-list.sh <KEY> round --from review --person` with the
  workflow's `items` on stdin) · `Прийняти як є → /dev-push --push` · `Поки що зупинитися`.
  Answers per `rules/flow-phase-report.md` § 2 (`Прийняти` → `state-log.sh <KEY> approve review` + launch — the
  person's approval after a PARTIAL / CAP round is what lets `/dev-push` ship it; `ship-preflight.sh` reads it).

BLOCKED cases (data, environment) and the reviewer's notes are shown as `🔵` lines at push — never a fix item.
