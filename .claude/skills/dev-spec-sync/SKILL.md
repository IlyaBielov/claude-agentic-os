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
Runs in MAIN context; the merge is gated on a human diff review. The text merge is a script
(`spec-sync.sh`); the judgment left is the gate — the diff and the script's warnings.

**The tests are linked in the same step.** The ticket's durable tests live on its branch in the company
e2e repo (`rules/e2e-repo.md`): its review PR was opened at `/dev-merge` and QA merges it once the
feature reaches stage. Here the living spec's Provenance names those tests by id, the PR is confirmed
open (or opened now), and the ticket's e2e worktree is removed — its branch is on origin, so nothing is
lost.

## Two modes
- **`<KEY>` → single ticket.** Sync one ticket's delta.
- **No args → SWEEP.** Inventory `.claude/work/*/` for tickets that are **shipped but unsynced**
  (a `ship done:`/PR marker in `state.md`, no `spec-sync done` line), show the list + recommendation, and
  let the user pick which to sync. Then run the single-ticket steps per chosen key.

Flags: `--force` skips the PR-merged safety gate (use only when you are sure the change is live).

## Mode B — Single ticket `<KEY>`

1. **Locate + idempotency.** First `bash .claude/scripts/state-log.sh <KEY> approve retro --if-pending`
   (running this command IS the approval of the retro's gate when its round is still `pending`; a skipped or
   never-run retro answers `SKIP` — spec-sync never waits for it). Read `.claude/work/<KEY>/scenarios.md`
   (the delta) and `.claude/work/<KEY>/state.md`.
   - No `scenarios.md` → «нема що синхронізувати — контракту немає», stop.
   - `state.md` already has `spec-sync done: <ISO>` and NO `plan done:` after it → **already synced**: when a
     `note: spec-sync: cleanup kept by user` follows it, go straight to step 8 (the cleanup the person put off);
     when `note: spec-sync: cache kept — ticket goes on` follows it (or step 7's route rule says the ticket goes
     on: a `research done` after the last `merge done`, an `open` / `retro-<n>` return naming this round) →
     report «кеш лишено навмисно — тікет іде далі», NO teardown, stop; otherwise report and stop (unless `--force`
     re-sync after a re-open; then continue and note the re-sync).
     A `plan done:` after the last `spec-sync done:` is a NEW round's delta (a returned ticket's fix round on the
     kept cache): sync it like any other — steps 2–8.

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
     **STOP**: «змержений PR — з попереднього раунду; ця дельта ще не в dev».
   - Sanity: `review.md` had no open blocking finding and (if it has ≥1 `verify`-routed scenario)
     `verify.md` shows a PASS. If either is missing/failing → warn and require `--force`.
   - `gh` unavailable/unauthed → say so, require `--force`.

3. **Resolve the capability.** From `scenarios.md` read the capability name it targets (the planner
   writes a `**Capability: <name>**` line + the target spec path per its output template in `agents/planner.md`). If absent,
   infer it from the changed feature-folder (kebab-case, `.claude/rules/naming-structure.md`) and
   confirm with the user. Spec path = `.claude/specs/<capability>/spec.md`.

4. **Fold the delta — one script call, no hand merge:** `bash .claude/scripts/spec-sync.sh <KEY> plan`
   (`--resync` under a `--force` re-sync). It reads every `**Capability:**` section of `scenarios.md` and its
   Spec map and folds them into COPIES under `work/<KEY>/spec-sync/`: ADDED appended at the end of
   `## Requirements` · MODIFIED replaced by name · REMOVED deleted by name · a missing file created from the
   `README.md` skeleton. It stamps each touched requirement's ONE `_Provenance:_` line from the Spec map's
   routes (`.claude/specs/README.md` grammar; a MODIFIED keeps the other tickets' segments of its old
   line), bumps the registry rows in a copy of `specs/README.md` and writes `diff.md`. Untouched
   requirements are copied byte for byte. Test ids come from the ticket's e2e branch (step 4b), or from
   `verify.md`'s `authored:` / `changed:` lines once the e2e worktree is gone. Last line:
   - `READY: <n> capabilities · +A ~M -R` → step 5 with `diff.md`.
   - `NEEDS-DECISION (…)` → every 🟠 warning above it (a requirement with no Spec-map row, an id the e2e
     branch could not confirm, a capability created without `_new_`, a delta with nothing to fold) is a
     dispute in the step-5 call, never applied silently.
   - `REFUSED:` (a phantom MODIFIED / REMOVED, an ADDED already in the spec — already synced?) → **STOP**
     and report; the delta is wrong, never guess which requirement was meant.
   - `SKIP:` (no `scenarios.md`) → «нема що синхронізувати».
   A ref that reads wrong in the diff is fixed in `scenarios.md`'s Spec map and planned again — never
   hand-edited into `spec.md`.

4b. **Read the e2e side** (writes nothing):
   - `bash .claude/scripts/e2e.sh status <KEY>` — the e2e branch, uncommitted files, pushed or not, the
     open PR's url. The test ids: the `authored:` / `changed:` lines of `work/<KEY>/verify.md`, checked
     against the branch: `git -C <ws>/e2e-tests/.worktrees/<KEY> diff origin/main...HEAD | grep -oE '^\+.*\b(UI|API|INT)-[A-Z_]+-[A-Z_]+-[0-9]{2}\b' | grep -oE '(UI|API|INT)-[A-Z_]+-[A-Z_]+-[0-9]{2}' | sort -u`.
     A `verify·e2e` scenario with no id there is `e2e-todo`.
   - Uncommitted files or unpushed commits in the e2e worktree → STOP before the gate: they were never
     shipped (`/dev-push` first) — and step 8's e2e teardown would refuse them only after the work dir is gone.
   - Commits but no open PR (the merge gate said `Поки що не відкривати`) → the gate gets a `PR тестів`
     question (`Відкрити PR з тестами` · `Поки що не відкривати`), run as `/dev-merge` step 3b does.
   - Nothing on either side → the line `e2e: нічого` in the gate, move on.

5. **GATE — show the before/after diff and confirm.** Present `work/<KEY>/spec-sync/diff.md` (old block →
   new block for each ADDED/MODIFIED/REMOVED) so the user can eyeball that the merge is faithful —
   **this human diff review is the correctness backstop for the text merge.** Only write the files
   after explicit confirmation, with `bash .claude/scripts/spec-sync.sh <KEY> apply`: it writes exactly the
   planned specs + registry, refuses (`REFUSED: … changed since the plan`) when `scenarios.md`, a `spec.md`
   or `README.md` moved after the plan — plan again and re-show the diff — and `hooks/path-guard.sh`
   refuses it outside this phase. The gate is the `spec-sync — diff` selector (`AskUserQuestion`, `header: "Спек"`,
   `rules/phase-report.md § 1`; the ADDED/MODIFIED/REMOVED counts and capability path in the question, the diff in
   `preview` when it fits).
   A call holds at most 4 questions: the warnings as disputes (≤ 2 with the `PR тестів` question, ≤ 3 without), the
   rest in a questions-only call first. The same question carries step 4b in one or two lines (`e2e: 3 тести, PR <url> чекає stage` · `e2e: PR ще
   не відкрито`). On approval run `apply` (above).
   **Decide the route before the gate** (step 7's rule: does the ticket go on?) — it orders the options
   (labels ≤ 20 characters — the diff rides in `preview`):
   - the ticket goes on → `Застосувати, лишити` FIRST (`Рекомендую: тікет іде далі — кеш і worktree лишаються,
     повернення — це delta refetch на тому ж порту`, CLAUDE.md § Four load-bearing rules 2) → steps 6–7, SKIP
     step 8 entirely · `Застосувати` → steps 6–8 in full (the person chose to restart the ticket from zero);
   - not going on → `Застосувати` first → steps 6–8 in full · `Застосувати, лишити` (the work dir and the
     worktree stay) → steps 6–7, SKIP step 8;
   - always then `Не застосовувати` → write nothing, STOP · `Поки що зупинитися`.
   Record the kept cache: going on → `… line "note: spec-sync: cache kept — ticket goes on"` (a later
   `/dev-spec-sync <KEY>` leaves it alone); not going on → `… line "note: spec-sync: cleanup kept by user"` (the next
   `/dev-spec-sync <KEY>` or `/dev-ticket-close <KEY>` finds the `spec-sync done` marker and only tears down).

6. **The registry is already updated:** `apply` wrote the bumped `<capability>` rows of
   `.claude/specs/README.md` (requirement count, last-synced ticket = `<KEY>`, today; a new capability's row
   after the last one) together with the specs.

7. **Record + report.** Append `spec-sync done: <ISO>` via
   `bash .claude/scripts/state-log.sh <KEY> line "spec-sync done: $(date -Iseconds)"` (records the sync
   before the cleanup in step 8 — if that removal is skipped/fails, this marker still makes step 1
   idempotent). Report per `CLAUDE.md § Output style`: what capability, how many requirements
   ADDED/MODIFIED/REMOVED, the spec path. **The route** (decided in step 5, before the gate — step 8 removes
   `state.md`): the ticket goes on when a return in `history.sh show <KEY>` with status `open` or `retro-<n>` names
   THIS round (`names r<N>` — the round this work dir shipped: the one `archive` writes, or the one a return already
   froze), or a `research` line follows this round's `merge done` (new scope researched on the old work dir). A
   return that names an earlier round was that round's, already fixed by this one. Going on → after step 8 (or
   right after step 7 on a kept cache), ONE `Далі` selector carrying the report lines: on a kept cache
   `Далі → /dev-plan <KEY>` when a `research done` already follows this round's `merge done` in `state.md`, else
   `Далі → /dev-research <KEY>` (a kept cache is a delta refetch on the same port; after step 8 it is a fresh parse) ·
   `Поки що зупинитися`. Not going on → the report is the step's last text, no selector (nothing is left to launch —
   `rules/phase-report.md` § 1).

8. **Remove the ticket cache — work dir AND worktree** (user rule, 2026-07-20). The delta is now
   deployed truth AND folded into the living spec, so both the artifacts and the code checkout are
   redundant. `spec.md` + the merged PR + Jira + the history round retain everything that matters.
   **Order matters — the precondition comes before anything is deleted** (CLAUDE.md § Four load-bearing
   rules 2: the teardown «needs a clean, pushed worktree»; until 2026-10-09 the work dir went first
   and an unpushed branch lost its `plan.md` / `fix-list.md`):
   - **(0) precondition — the worktree is clean and pushed**, and the e2e worktree too (`e2e.sh status
     <KEY>`: no uncommitted files, nothing unpushed — else STOP before (a), exactly as below). With `/dev-ticket-close`'s § Shell setup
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
     Its last line must be `ARCHIVED:`, `SKIP:` for a run that never shipped, or `SKIP: … frozen — a return names
     it` (a filed return already archived this round — it is in history); anything else → STOP the cleanup and report. Then `rm -rf .claude/work/<KEY>/`.
   - **(b) worktree teardown** — ONE script, shared with `/dev-ticket-close` Mode B step 5:
     `bash .claude/scripts/worktree-teardown.sh <KEY> --merged-head <headRefOid of the merged PR from step 2>`.
     It re-checks precondition (0) itself (REFUSED otherwise, nothing touched), then:
     serve + watcher · browser session · `git worktree remove` · the `.ports` line under the serve lock ·
     the `.idea/vcs.xml` mapping · the local branch (`-d`; `-D` only when its tip is `--merged-head` or
     already in `origin/dev`). Its last line is the verdict: `READY:` done · `NEEDS-DECISION (…)` (more
     than one branch of the KEY, or a branch not provably merged) → STOP and let the user pick, never
     blind-delete · `REFUSED:` / `ERROR:` → stop and report. The mechanics and their order live in the
     script's header, not here.
   - **(c) e2e worktree:** `bash .claude/scripts/e2e.sh teardown <KEY>` — removes
     `e2e-tests/.worktrees/<KEY>/` and keeps the pushed branch (its PR lives on). `REFUSED:` (uncommitted or
     unpushed e2e work) → STOP and report; never `--force` without the user. QA's later review comments
     bring it back with `e2e.sh setup <KEY>`: it finds the pushed branch on origin by the KEY (one match — the FE
     worktree is gone by then; several → `NEEDS-DECISION`, name the branch by hand) and checks it out again.
   **NEVER touch `.claude/specs/`**. Report the removals + reclaimed size in the step-7 summary. After
   removal a re-run of `/dev-spec-sync <KEY>` finds no `scenarios.md` and correctly reports «нема що
   синхронізувати» (absence of the delta IS the idempotency). Skip the whole cleanup only under `--force` re-sync
   of a still-open re-opened ticket whose `work/<KEY>/`/worktree you still need.

## Reliability rules
- Never write a `spec.md` without the before/after diff gate confirmed (step 5).
- Never tear down while the ticket's e2e work is uncommitted or unpushed (`e2e.sh teardown` refuses).
- Never sync a delta that isn't deployed truth unless `--force` (step 2).
- A phantom `MODIFIED`/`REMOVED` (name not in the living spec) → STOP, never guess which requirement
  was meant (`spec-sync.sh plan` answers `REFUSED`).
- Never hand-merge a delta into `spec.md` or hand-edit the script's output: a wrong line is fixed in
  `scenarios.md` and planned again.
- Re-sync of an already-synced ticket is a no-op unless `--force` — and after step 8 the `work/<KEY>/`
  dir + worktree are gone, so a plain re-run is a "nothing to sync" no-op.
- Step 8 removes `work/<KEY>/` AND the `.worktrees/<KEY>/` checkout — never `.claude/specs/`, never
  `.claude/history/`, and never `work/<KEY>/` before `history.sh archive <KEY>` answered `ARCHIVED`/`SKIP`.
  Uncommitted/unpushed worktree work → STOP the teardown, keep the worktree. Multiple branches of the
  KEY → STOP, let the user pick. If a removal fails, report it; the step-7 marker already recorded
  the sync.
- If a step fails, STOP and report — do not retry destructively.
