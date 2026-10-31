---
name: dev-review
description: Step 4 of 6 (Review) — the code review panel (or one reviewer on a small or fix-delta diff) runs in parallel with the browser verify (the verify agent + the ticket's e2e tests); one 🔒 gate judges both when something is left to ask, else an auto gate goes on. A 🔴 finding or a FAILED row writes a fix-list round and goes back to /dev-implement. Also usable standalone on any diff (`--staged`, `--range`), then it only reports. Invoke explicitly as /dev-review; launch from the user's pick or from /dev-implement's hand-off (phase-launch-guard.sh).
argument-hint: "[TICKET-KEY] [--staged | --range <a..b>]"
---

# /dev-review — step 4 of 6  🔒 GATE

A launcher: the round runs in `workflows/review-flow.js`; the procedure it follows and the judgment left to the
main loop are in `skills/dev-review/procedure.md` (read the section a step names, never the whole file at once).
`rules/flow-phase-report.md` binds. Writer ≠ certifier. Every path handed on is absolute.

**Trigger and input.** `/dev-review <KEY>` from a pick, a typed command or `/dev-implement`'s hand-off. Standalone
(`--staged`, `--range a..b`, no KEY) → procedure.md § Standalone: findings ranked, no gate, no state.

**State check, in this order** (procedure.md, top): the precondition (`implement done` newer than any `implement
started`, `check.md`'s last round PASS on the tree — else `fe-check.sh <KEY> gate` once; not met → a `Далі`
selector `→ /dev-implement`) · the auto-fix re-entry · the gate re-entry (re-run nothing, hold step 3 again). Then
`state-log.sh <KEY> start` (first phase command of the session) · `state-log.sh <KEY> begin review`, and the
**round type** (proof · fix · verify-only · full — procedure.md § Round type).

**Facts — one parallel message** (procedure.md § 1): `bash .claude/scripts/check/review-bundle.sh` (its `BUNDLE=` ·
`FILES= LINES=` · `EXTS=` · `TREE=`) · `bash .claude/scripts/check/ac-ledger.sh <KEY> plan` · `be-status.sh` + a fresh
serve (`worktree-stop.sh <KEY> --keep-warm && worktree-serve.sh <KEY>`) · `e2e.sh setup <KEY>` · `perf/baseline.sh
check <KEY>` · `floor-guard.sh <KEY>` · a fix round: `fix-scope.sh <KEY>`. Then `ac-ledger.sh <KEY> open`, and
`perf.sh after` + `compare` when `plan.md` says `measure: needed`.

**One call** — the round:
```
Workflow({ scriptPath: '<ws>/.claude/workflows/review-flow.js', args: {
  key, ws, tree: <TREE>, bundle: <BUNDLE>,
  review: 'panel' (full round, FILES > 4 or LINES > 200) | 'reviewer' (small full round, every fix round) | 'none' (proof / verify-only),
  panel: { <procedure.md § 2a's review-panel args> }, reviewer: { fix, prevTree, files: [<abs ticket/plan/scenarios/specs.red/spec-tamper>] },
  verify: { <procedure.md § 2b's verify-flow args> } | null (no ⏳ row and none owed a test — the round is closed alone) } })
```
A small full round of a ticket → `coderabbit.sh <KEY>` beside it, ONE Bash call with `run_in_background: true`.
It returns `{ verdict: 'REVIEW-ROUND: PASS | FAIL | PARTIAL | STALE', file, files, lines }` (≤ 10 lines): the ledger
closed verify, `review.md` got its round, a FAIL got its `fix-list.md` round (`fix-list.sh`). Read the verdict and
the lines; take any other field with `jq` from `files.review` / `files.verify`. `STALE` → re-bundle, launch again.
After it: `e2e.sh status <KEY>` · `ac-status.sh <KEY>` · the red-proof when due (procedure.md § 2, «The red-proof»).
`MICRO_ROUNDS=1` → `micro: true` in the args; a `REVIEW-ROUND: MICRO` return is no round and no gate: a `note: review
micro …` line, then Facts and ONE full round again (procedure.md § Micro rounds). Unset → nothing here changes.

**The gate** (procedure.md § 3): settle before asking (§ 3.4 — each settled item into the round with `fix-list.sh
<KEY> add | sub`), then `state-log.sh <KEY> line "review done (PASS|FAIL, <n>/<m> runtime): <ISO> · agents:<n>"`.
- **Auto gate** — no dispute, not PARTIAL, no coverage gap: print the launch question as plain text; PASS →
  `state-log.sh <KEY> auto review "PASS · 0 disputes"`, then `Skill(dev-push, <KEY> --push)`; FAIL → `fix-scope.sh
  <KEY>` `READY:` / `SKIP:`, `state-log.sh <KEY> auto review-fix "<n> items"`, then `Skill(dev-implement, <KEY>)` —
  each `Skill` only after its `auto` call returned. A REFUSED or a fix-scope `NEEDS-DECISION` → the selector.
- **The selector** — ONE `AskUserQuestion`, `header: "Рев'ю"`, ≤ 3 disputes then the launch question: PASS →
  `Прийняти → /dev-push --push` · `Виправити → /dev-implement` · `Поки що зупинитися`; FAIL → only `Виправити →
  /dev-implement` · `Поки що зупинитися`; PARTIAL → `Перевірити ще раз → /dev-review` · `Поки що зупинитися`.
- **Answers** — procedure.md § 3.5 (`Прийняти` → `state-log.sh <KEY> approve review` + launch; `Виправити` →
  `note: review gate: Виправити`, `fix-scope.sh <KEY>`, launch; a spec-tamper keep → `spec-tamper.sh <KEY> accept`).
