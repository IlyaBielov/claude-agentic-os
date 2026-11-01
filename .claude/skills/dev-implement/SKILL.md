---
name: dev-implement
description: Step 3 of 6 (Implement) — the approved plan (or the open fix round) becomes code. Lane S runs in the main loop without a workflow; M / L run workflows/implement-flow.js (one implementer — code, then tests — then fe-check gate). Done is fe-check's verdict, never an agent's word. No gate; chains into /dev-review. Invoke explicitly as /dev-implement <KEY>; launch only from the user's selector pick or an auto link (rules/flow-phase-report.md § 2, phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-implement — step 3 of 6 (no gate)

**First action:** `state-log.sh <KEY> start` (first phase command of the session) · `state-log.sh <KEY> approve plan
--if-pending` · `state-log.sh <KEY> begin implement`.
**Precondition:** `state-log.sh <KEY> status plan` is `approved`; else present the plan gate again (`/dev-plan`).

**Round type:** `bash .claude/scripts/check/fix-list.sh <KEY> open` prints an open round → a **fix round**, its items
are the scope; nothing → a **first round**, the plan is the scope. Lane = the last `plan done … · lane <x>` line;
none (a plan from before 2026-11-01) → S for a fix round whose items cite ≤ 5 files, else M.

## 1 — Prepare (one parallel message)
- `bash .claude/scripts/ticket/worktree-setup.sh <KEY>` (`timeout: 600000`) — only when `.worktrees/<KEY>` is
  missing; not `READY:` → STOP and ask.
- `bash .claude/scripts/ticket/freshness.sh <KEY> --fetch` — `dev-conflicts` is `/dev-merge`'s; any other
  `NEEDS-DECISION` → STOP and ask.
- `bash .claude/scripts/ticket/worktree-serve.sh <KEY>` (plain; it detaches).
- `plan.md` says `measure: needed`, first round, no `before` yet → `perf.sh <KEY> before --only <modules>` once the
  serve is `READY:`.

## 2 — Build
- **Lane S** (≤ 5 files, the plan says S) — no workflow, the main loop builds: the plan's steps (or the fix items),
  the tests the plan names after the code, then `fe-check.sh <KEY> fix tsc lint` and `fe-check.sh <KEY> test <specs>`.
- **Lane M / L** —
  ```
  Workflow({ scriptPath: '<ws>/.claude/workflows/implement-flow.js', args: {
    key, ws, worktree: <abs .worktrees/<KEY>>, work: <abs .claude/work/<KEY>>,
    fix: [<each item of the open round WITH its indented lines>] | null } })
  ```
  It runs in the background; wait for its notification. `IMPLEMENT: STOPPED` or `IMPLEMENT: GATE-RED` → § 4.

## 3 — The verdict is the script's
First `bash .claude/scripts/ship/ship-preflight.sh <KEY> --scan-only` — a hit (debug, focus, key-comment, a secret)
is fixed now, in the main loop, so it never moves the tree after Review. Then
`bash .claude/scripts/check/fe-check.sh <KEY> gate` (plain, `timeout: 600000`) — after the workflow every step answers
`cached`; it must end `RESULT: PASS`. Red after lane S → fix and run it again (at most twice), then § 4.

## 4 — Stopped (a STOPPED return, or the gate still red)
Write the red as a round: `bash .claude/scripts/check/fix-list.sh <KEY> round --from check` with one
`- fe-check · <step>: <error> — <file:line>` item per failing line on stdin; `state-log.sh <KEY> line "note: implement
stopped — <why>"`. A mechanical stop (an agent returned nothing, a TIMEOUT) → run § 2 once more, once. Every other
stop (`IMPLEMENT: GATE-RED`, a `stopReason`, the gate still red, the retry stopped again) → ONE
`AskUserQuestion` (`header: "Реалізація"`): what stopped, in plain words · `Повторити → /dev-implement` · `Змінити
план → /dev-plan` · `Поки що зупинитися`.

## 5 — Hand on to Review
1. An open fix round → `fix-list.sh <KEY> close "implement done"`.
2. `state-log.sh <KEY> line "implement done (clean): <ISO> · agents:<n>"` and `… line "note: implement — <files> files ·
   check PASS[ · notes: <the implementer's notes, one line>]"`.
3. `Skill(dev-review, <KEY>)` in the same turn, only after the `implement done` call returned (the guard reads it).

⛔ Never weaken or `.skip` a spec to go green; never hand on without `check.md`'s PASS on the tree.
