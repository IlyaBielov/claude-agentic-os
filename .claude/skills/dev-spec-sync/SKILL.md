---
name: dev-spec-sync
description: Merge a shipped ticket's approved scenario delta into the living capability spec (the OpenSpec "archive" step). Folds ADDED/MODIFIED/REMOVED requirements into .claude/specs/<capability>/spec.md after the PR is merged. Invoke explicitly as /dev-spec-sync [KEY]; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "[TICKET-KEY] [--force]"
---

# /dev-spec-sync — merge a ticket delta into the living capability spec

This is the **merge-back / archive** step of the capability-spec loop (`.claude/rules/tdd-bdd.md`,
format in `.claude/specs/README.md`). A ticket's `work/<KEY>/scenarios.md` is a **delta**
(`## ADDED` / `## MODIFIED` / `## REMOVED` Requirements) authored against a capability's living
spec. Once the ticket **ships** (PR merged = deployed truth), this command folds that delta into
`.claude/specs/<capability>/spec.md` so the living spec keeps reflecting what the FE actually does.
Runs in MAIN context; the merge is gated on a human diff review. Deterministic where possible;
judgment only for name-matching MODIFIED/REMOVED against existing requirements.

**The suite moves in the same step.** The ticket's e2e tests sat PENDING in
`.claude/e2e/<capability>/<KEY>.pending.spec.ts` (run only under `--key <KEY>`). Here they are promoted
by the same rule the delta follows — ADDED appended, MODIFIED/REMOVED describes cut by requirement
name — so prose truth and executable truth change together, never one without the other.

## Two modes
- **`<KEY>` → single ticket.** Sync one ticket's delta.
- **No args → SWEEP.** Inventory `.claude/work/*/` for tickets that are **shipped but unsynced**
  (a `ship done:`/PR marker in `state.md`, no `spec-sync done` line), show the list + recommendation, and
  let the user pick which to sync. Then run the single-ticket steps per chosen key.

Flags: `--force` skips the PR-merged safety gate (use only when you are sure the change is live).

## Mode B — Single ticket `<KEY>`

1. **Locate + idempotency.** Read `.claude/work/<KEY>/scenarios.md` (the delta) and
   `.claude/work/<KEY>/state.md`.
   - No `scenarios.md` → "nothing to sync (no contract)", stop.
   - `state.md` already has `spec-sync done: <ISO>` → **already synced, no-op** — report and stop
     (unless `--force` re-sync after a re-open; then continue and note the re-sync).

2. **Safety gate — the delta must be DEPLOYED truth.** Unless `--force`:
   - PR merged, matched by HEAD BRANCH exactly as `/dev-ticket-close` Mode B step 2 does (its § Shell
     setup gives `FE` / `GHR` / `BRS` — the KEY's branches under any prefix via `key_branch_re`): per
     branch `gh pr list -R "$GHR" --head "$BR" --state merged --json number,title,headRefName,mergedAt,headRefOid`.
     Never a bare `--search "<KEY>"` (it false-matches other tickets that mention the KEY, and this gate
     licenses the teardown + `branch -D` in step 8); a bare `gh` from the workspace root reads the Agentic
     OS repo, hence `-R`. None found → **STOP**, report PR state; the living spec records what SHIPPED,
     not what's in review.
   - The merged PR must be THIS round's: its `mergedAt` is later than the last `plan done:` in
     `state.md`. One branch per ticket means a follow-up round re-opens the same branch, so an earlier
     round's merged PR still matches by head (ISTL-7691: #886 merged, a new Plan in flight). Older →
     **STOP**: "the merged PR is from an earlier round; this delta has not shipped".
   - Sanity: `review.md` had no open blocking finding and (if it has ≥1 `verify`-routed scenario)
     `verify.md` shows a PASS. If either is missing/failing → warn and require `--force`.
   - `gh` unavailable/unauthed → say so, require `--force`.

3. **Resolve the capability.** From `scenarios.md` read the capability name it targets (the planner
   writes a `**Capability: <name>**` line + the target spec path per its output template in `agents/planner.md`). If absent,
   infer it from the changed feature-folder (kebab-case, `.claude/rules/naming-structure.md`) and
   confirm with the user. Spec path = `.claude/specs/<capability>/spec.md`.

4. **Apply the delta** into `.claude/specs/<capability>/spec.md`:
   - **File absent** (new capability / brownfield seed) → create it with the `README.md` header
     skeleton; every delta section is treated as `ADDED`.
   - **`## ADDED Requirements`** → append each `### Requirement:` block (with its `#### Scenario:`s)
     to the `## Requirements` list.
   - **`## MODIFIED Requirements`** → find the existing `### Requirement: <same name>` block and
     **replace** it with the new version. If no requirement of that name exists → **STOP** and report
     (a phantom MODIFIED; the delta is wrong — the reviewer should have caught it).
   - **`## REMOVED Requirements`** → **delete** the named `### Requirement:` block. Missing name →
     STOP and report (phantom REMOVED).
   - **Provenance:** stamp/refresh each touched requirement's `_Provenance:_` line — ONE line per
     requirement, one segment per distinct route, deduplicated (never one segment per scenario: that
     is how 600-character blobs grew). Routes (see `.claude/specs/README.md`): `unit` →
     `<KEY> · \`<bare spec filename>\` · unit`; `verify·e2e` → take the route from step 4b's
     `PROVENANCE` lines, never from a guess: `e2e` → `<KEY> · \`<KEY>.spec.ts\` · e2e`, `e2e-todo` →
     `<KEY> · e2e-todo · <route ref>` (routed to a test that does not exist — the backlog
     `e2e.sh coverage` counts); `verify·manual` → `<KEY> · verify · <mockup/route ref>`. Bare filename /
     mockup ref only; never an FE repo path.

4b. **Prepare the e2e promotion** (dry run, writes nothing):
   `bash .claude/scripts/e2e.sh promote <KEY>`. It checks every pending test against the delta by name
   and prints what will happen: `promote <KEY>.pending.spec.ts → <KEY>.spec.ts`, `cut <file>: <requirement>`
   for each promoted describe a MODIFIED/REMOVED supersedes, `delete <file>` when nothing else is left
   in it, a `🟠` for a MODIFIED requirement whose old test is cut with no new one, and the `PROVENANCE`
   route per `verify·e2e` scenario. `REFUSED` (a pending name matches no delta requirement/scenario, or
   a describe is not column-0 shaped) → STOP: fix the test name with the user first — the teardown in
   step 8 deletes `scenarios.md`, the only thing a later promotion could check against. No pending
   file and nothing to cut → the line `e2e: нічого` in the gate, move on.

5. **GATE — show the before/after diff and confirm.** Present the living spec's diff (old block →
   new block for each ADDED/MODIFIED/REMOVED) so the user can eyeball that the merge is faithful —
   **this human diff review is the correctness backstop for the text merge.** Only write the file
   after explicit confirmation — the `spec-sync — diff` selector (`AskUserQuestion`, `rules/phase-report.md § The selector`;
   the ADDED/MODIFIED/REMOVED counts and capability path in the question, the diff in `preview` when it fits).
   The same question carries step 4b's promotion in one or two lines (`e2e: +6 тестів у ISTL-7746.spec.ts,
   замінює 1 describe`), plus each `🟠` from it. On approval write `spec.md`, then
   `bash .claude/scripts/e2e.sh promote <KEY> --apply` — it re-checks, moves the files and ends with
   `lint ok` (the whole suite still parses). A failed lint → STOP and report; never tear down over it.
   The gate's three options (`rules/phase-report.md`): `Застосувати diff у spec.md` → steps 6–8 in
   full · `Не застосовувати` → write nothing, STOP · `Застосувати, лишити work/ і worktree` → steps
   6–7, then SKIP step 8 entirely (record `… line "note: spec-sync: cleanup kept by user"`; the next
   `/dev-spec-sync <KEY>` or `/dev-ticket-close <KEY>` finds the `spec-sync done` marker and only tears down).

6. **Update the registry.** Bump the `<capability>` row in `.claude/specs/README.md`
   (requirement count, last-synced ticket = `<KEY>`, date = today). Add the row if new.

7. **Record + report.** Append `spec-sync done: <ISO>` via
   `bash .claude/scripts/state-log.sh <KEY> line "spec-sync done: $(date -Iseconds)"` (records the sync
   before the cleanup in step 8 — if that removal is skipped/fails, this marker still makes step 1
   idempotent). Report per `CLAUDE.md § Output style`: what capability, how many requirements
   ADDED/MODIFIED/REMOVED, the spec path — keys **bold**, paths in `code`, `🟢`/`🟠`/`🟤` dots.

8. **Remove the ticket cache — work dir AND worktree** (user rule, 2026-07-20). The delta is now
   deployed truth AND folded into the living spec, so both the artifacts and the code checkout are
   redundant. `spec.md` + the merged PR + Jira + the history round retain everything that matters.
   **Order matters — the precondition comes before anything is deleted** (`CLAUDE.md § Cache model`:
   "requires a clean, pushed worktree and stops otherwise"; until 2026-10-09 the work dir went first
   and an unpushed branch lost its `plan.md` / `fix-list.md`):
   - **(0) precondition — the worktree is clean and pushed.** With `/dev-ticket-close`'s § Shell setup
     (`FE`, `BRS`; every git names its tree — the workspace root is the Agentic OS repo):
     `git -C <worktree> status --porcelain` empty AND
     `git -C <worktree> rev-list --count HEAD --not --remotes` = 0 (every commit is on some origin ref —
     still true after origin deleted the merged branch, where `@{u}` is gone; a branch never pushed has no
     `@{u}` at all), or HEAD equals the merged PR's `headRefOid`. Any uncommitted or unpushed work →
     **STOP before (a)**: keep BOTH the work dir and the worktree, report what is unsynced, and let the
     user push or discard (never discard unsynced code, never archive-and-delete a round still in flight).
   - **(a) work dir:** `bash .claude/scripts/history.sh archive <KEY>` — the round's plan,
     scenarios, verify/review evidence and gate decisions go to `.claude/history/<KEY>/r<N>/`, because
     QA tests `dev` AFTER this step and a returned ticket is analyzed from that snapshot (`/dev-retro`).
     Its last line must be `ARCHIVED:` (or `SKIP:` for a run that never shipped); anything else → STOP
     the cleanup and report. Then `rm -rf .claude/work/<KEY>/`.
   - **(b) worktree teardown** — ONE script, shared with `/dev-ticket-close` Mode B step 5:
     `bash .claude/scripts/worktree-teardown.sh <KEY> --merged-head <headRefOid of the merged PR from step 2>`.
     It re-checks precondition (0) itself (REFUSED otherwise, nothing touched), then: best-of-n candidates ·
     serve + watcher · browser session · `git worktree remove` · the `.ports` line under the serve lock ·
     the `.idea/vcs.xml` mapping · the local branch (`-d`; `-D` only when its tip is `--merged-head` or
     already in `origin/dev`). Its last line is the verdict: `READY:` done · `NEEDS-DECISION (…)` (more
     than one branch of the KEY, or a branch not provably merged) → STOP and let the user pick, never
     blind-delete · `REFUSED:` / `ERROR:` → stop and report. The mechanics and their order live in the
     script's header, not here.
   **NEVER touch `.claude/specs/` or `.claude/e2e/`** (the promotion in step 5 already moved the tests). Report both removals + reclaimed size in the step-7 summary. After
   removal a re-run of `/dev-spec-sync <KEY>` finds no `scenarios.md` and correctly reports "nothing to
   sync" (absence of the delta IS the idempotency). Skip the whole cleanup only under `--force` re-sync
   of a still-open re-opened ticket whose `work/<KEY>/`/worktree you still need.

## Reliability rules
- Never write a `spec.md` without the before/after diff gate confirmed (step 5).
- Never write `spec.md` without promoting the ticket's pending tests in the same step, and never tear
  down `work/<KEY>/` while `<KEY>.pending.spec.ts` files remain (`e2e.sh check <KEY>` lists them) —
  without `scenarios.md` nothing can promote them by name any more.
- Never sync a delta that isn't deployed truth unless `--force` (step 2).
- A phantom `MODIFIED`/`REMOVED` (name not in the living spec) → STOP, never guess which requirement
  was meant.
- Re-sync of an already-synced ticket is a no-op unless `--force` — and after step 8 the `work/<KEY>/`
  dir + worktree are gone, so a plain re-run is a "nothing to sync" no-op.
- Step 8 removes `work/<KEY>/` AND the `.worktrees/<KEY>/` checkout — never `.claude/specs/`, never
  `.claude/history/`, and never `work/<KEY>/` before `history.sh archive <KEY>` answered `ARCHIVED`/`SKIP`.
  Uncommitted/unpushed worktree work → STOP the teardown, keep the worktree. Multiple branches of the
  KEY → STOP, let the user pick. If a removal fails, report it; the step-7 marker already recorded
  the sync.
- If a step fails, STOP and report — do not retry destructively.
