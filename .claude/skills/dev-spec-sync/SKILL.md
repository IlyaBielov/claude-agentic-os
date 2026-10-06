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
   - **Provenance:** stamp/refresh each touched requirement's `_Provenance:_` line, by the scenario's
     route from the Spec map (see `.claude/specs/README.md`): `unit` → `<KEY> · \`<bare spec filename>\` · unit`;
     `verify` → `<KEY> · \`<bare e2e spec filename>\` · e2e` when `.claude/e2e/<capability>/` covers it,
     else `<KEY> · verify · <mockup/route ref>` (judgment-only, no test exists). Bare filename / mockup ref only; never an FE repo path.

5. **GATE — show the before/after diff and confirm.** Present the living spec's diff (old block →
   new block for each ADDED/MODIFIED/REMOVED) so the user can eyeball that the merge is faithful —
   **this human diff review is the correctness backstop for the text merge.** Only write the file
   after explicit confirmation — the `spec-sync — diff` selector (`AskUserQuestion`, `rules/phase-report.md § The selector`;
   the ADDED/MODIFIED/REMOVED counts and capability path in the question, the diff in `preview` when it fits).

6. **Update the registry.** Bump the `<capability>` row in `.claude/specs/README.md`
   (requirement count, last-synced ticket = `<KEY>`, date = today). Add the row if new.

7. **Record + report.** Append `spec-sync done: <ISO>` via
   `bash .claude/scripts/state-log.sh <KEY> line "spec-sync done: $(date -Iseconds)"` (records the sync
   before the cleanup in step 8 — if that removal is skipped/fails, this marker still makes step 1
   idempotent). Report per `CLAUDE.md § Output style`: what capability, how many requirements
   ADDED/MODIFIED/REMOVED, the spec path — keys **bold**, paths in `code`, `🟢`/`🟠`/`🟤` dots.

8. **Remove the ticket cache — work dir AND worktree** (user rule, 2026-07-20). The delta is now
   deployed truth AND folded into the living spec, so both the artifacts and the code checkout are
   redundant. `spec.md` + the merged PR + Jira retain everything that matters. Do BOTH:
   - **(a) work dir:** `rm -rf .claude/work/<KEY>/`.
   - **(b) worktree teardown** — the same mechanics as `/dev-ticket-close` Mode B step 5, with its
     § Shell setup (`FE`, `BRS`; every git names its tree — the workspace root is the Agentic OS repo).
     The PR-merged safety gate in step 2 already licensed this. First confirm the worktree is **clean
     and pushed**: `git -C <worktree> status --porcelain` empty AND
     `git -C <worktree> rev-list --count HEAD --not --remotes` = 0 (every commit is on some origin ref —
     still true after origin deleted the merged branch, where `@{u}` is gone; a branch never pushed has no
     `@{u}` at all), or HEAD equals the merged PR's `headRefOid`. Any uncommitted or unpushed work →
     **STOP the teardown**, keep the worktree, and report (never discard unsynced code). Then:
     - `bash .claude/scripts/best-of-n.sh <KEY> clean` (leftover `/dev-best-of-n` candidates; a no-op when none)
     - `bash .claude/scripts/worktree-stop.sh <KEY>` — stops the serve AND its watcher (a watcher that
       survived a failed build holds no port, so a port kill misses it).
     - `git -C "$FE" worktree remove --force <workspace>/.worktrees/<KEY>` (`--force` is for untracked
       `node_modules`/build output only — you already confirmed the tracked tree is clean).
     - Close the ticket's browser session if one is open: `playwright-cli -s=<KEY> close` (ignore "no open session").
     - Free the port under the lock: `flock "${XDG_RUNTIME_DIR:-/tmp}/istl-locks/ports.lock" sed -i "/^<KEY>=/d" <workspace>/.worktrees/.ports` (never edit `.ports` unlocked — races a concurrent serve).
     - Unmap the IDE: remove the `.worktrees/<KEY>` `<mapping/>` line from `<workspace>/.idea/vcs.xml`.
     - **Branch:** the KEY's branches are `BRS` (`key_branch_re`, any prefix — not `feature/<KEY>-*`:
       ISTL-7746's branch has none). Exactly one → `git -C "$FE" branch -d "$BR"`; if `-d` refuses "not
       fully merged" AND step 2 found a merged PR whose head is exactly `$BR` (squash/rebase artifact) →
       `git -C "$FE" branch -D "$BR"`. **More than one match → STOP and let the user pick** (never
       blind-delete a multi-line result — a re-setup can leave a second branch of the KEY).
   **NEVER touch `.claude/specs/`.** Report both removals + reclaimed size in the step-7 summary. After
   removal a re-run of `/dev-spec-sync <KEY>` finds no `scenarios.md` and correctly reports "nothing to
   sync" (absence of the delta IS the idempotency). Skip the whole cleanup only under `--force` re-sync
   of a still-open re-opened ticket whose `work/<KEY>/`/worktree you still need.

## Reliability rules
- Never write a `spec.md` without the before/after diff gate confirmed (step 5).
- Never sync a delta that isn't deployed truth unless `--force` (step 2).
- A phantom `MODIFIED`/`REMOVED` (name not in the living spec) → STOP, never guess which requirement
  was meant.
- Re-sync of an already-synced ticket is a no-op unless `--force` — and after step 8 the `work/<KEY>/`
  dir + worktree are gone, so a plain re-run is a "nothing to sync" no-op.
- Step 8 removes `work/<KEY>/` AND the `.worktrees/<KEY>/` checkout — never `.claude/specs/`.
  Uncommitted/unpushed worktree work → STOP the teardown, keep the worktree. Multiple branches of the
  KEY → STOP, let the user pick. If a removal fails, report it; the step-7 marker already recorded
  the sync.
- If a step fails, STOP and report — do not retry destructively.
