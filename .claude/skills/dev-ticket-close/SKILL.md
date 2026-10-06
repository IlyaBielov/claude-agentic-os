---
name: dev-ticket-close
description: Periodic cache sweep OR single-ticket teardown. Tickets are CACHED by design (work/ artifacts + worktrees persist after merge for fast resume); run this to review what accumulated and delete only stale ones. Note /dev-spec-sync already removes a ticket's work/<KEY>/ when its delta is folded into the living spec, so this mainly sweeps worktrees + the work/ dirs of shipped-but-unsynced (or spec-less) tickets. Invoke explicitly as /dev-ticket-close [KEY]; do not auto-invoke.
disable-model-invocation: true
argument-hint: "[TICKET-KEY] [--force] [--keep-branch]"
---

# /dev-ticket-close — cache sweep / ticket teardown

**CACHE MODEL (user rule, 2026-07-02): finished tickets are NOT cleaned up automatically.**
`work/<KEY>/` artifacts and `.worktrees/<KEY>` stay after the PR merges — so returning to
a ticket is instant (research cached, deps installed, port reserved). This skill is run
**time from time** to review the accumulated cache and delete only old/irrelevant entries.
Destructive steps stay gated on a merge check + explicit confirmation. Runs in MAIN context.

## Two modes
- **No args → SWEEP (the normal way).** Inventory the whole cache, recommend deletions, user picks.
- **`<KEY>` → single teardown.** Same steps, one ticket. Flags: `--force` skips the merge check; `--keep-branch` leaves worktree/branch.

## Mode A — Sweep (no args)

1. **Inventory.** For each `<KEY>` in `.claude/work/*/` and `.worktrees/*/`:
   - sizes: `du -sh .claude/work/<KEY> .worktrees/<KEY>` (worktrees are the heavy part — node_modules ≈1GB each; work/ is light)
   - last activity: newest mtime in `work/<KEY>/` and last commit date in the worktree branch
   - PR state: `gh pr list --search "<KEY>" --state all --json number,state,mergedAt --limit 3`
   - serve running? port from `.worktrees/.ports`
2. **Classify & recommend** (recommendation only — user decides):
   - 🟢 KEEP — active/recent (activity <14d) or PR open
   - 🟡 CANDIDATE — PR merged AND no activity ≥14d (worktree is safe to drop; work/ artifacts optional — they're small and are the actual "cache")
   - 🔴 STALE — merged/abandoned AND no activity ≥30d → recommend full delete
   - Suggest the space-smart middle ground: drop the WORKTREE (heavy), keep `work/<KEY>/` (light research cache) — resume later just re-runs `worktree-setup.sh`.
2b. **Browser litter.** Flag leaked `playwright-cli` sessions (`playwright-cli list` — verify
   sessions are named by KEY; offer `playwright-cli -s=<KEY> close` per stale one) and the browser
   artifact dirs under `.claude/e2e/.artifacts/` (`cli/` = verify-run snapshots, `results/` = suite
   traces) if they have grown — `bash .claude/scripts/e2e.sh prune` drops what is older than 14 days
   (pure run artifacts, safe). A `.playwright-cli/` dir appearing at the workspace root (or inside a
   worktree) means some `playwright-cli` call ran without the profile — safe to delete, but report it
   as a cwd bug, not as normal litter.
3. **Reconcile leaked `.ports` entries.** List `<workspace>/.worktrees/.ports` and flag any `KEY=PORT` line whose `.worktrees/<KEY>` no longer exists (teardown paths have historically left these behind, permanently reserving ports). Offer to prune them with the lock: `flock "${XDG_RUNTIME_DIR:-/tmp}/istl-locks/ports.lock" sed -i "/^<KEY>=/d" .ports`.
4. **GATE: show the table (key, sizes, age, PR state, recommendation) + any orphaned ports, and get the user's explicit pick** (all 🔴 / selected keys / worktrees-only / prune-ports). Never delete on your own initiative.
5. Execute Mode B steps 2–5 for each chosen key (skip the per-key confirm — the sweep pick WAS the confirmation; still respect the merge check unless the user said force).

## Mode B — Single ticket `<KEY>`

1. **Locate.** Check `.claude/work/<KEY>/` and `.worktrees/<KEY>` exist (either is enough). Show sizes. If neither → "nothing to clean", stop.

2. **Verify the PR is merged (safety gate).** Unless `--force`:
   `gh pr list --search "<KEY>" --state merged --json number,title,mergedAt`
   - Merged PR found → proceed. NONE found → **STOP**, report PR state; `--force` only if the user is sure.
   - `gh` unavailable/unauthed → say so, require `--force`.

3. **Confirm.** Show exactly what will be removed (paths + sizes + branch/worktree unless `--keep-branch`). **GATE: explicit user confirmation.** Ask whether to also drop `work/<KEY>/` or keep it as cache (default per the cache model: KEEP unless the user includes it).

4. **Delete chosen artifacts.** `rm -rf .claude/work/<KEY>/` — only if the user chose to drop the cache too. (Scoped subdir delete — the dangerous-actions-blocker won't fire.)

5. **Remove the worktree/branch** (unless `--keep-branch`):
   - Best-effort: close the ticket's browser session — `playwright-cli -s=<KEY> close` (ignore "no open session").
   - `bash .claude/scripts/best-of-n.sh <KEY> clean` first — leftover `/dev-best-of-n` candidate worktrees
     are registered against this one (`CLEANED: nothing` when none).
   - `git worktree remove <workspace>/.worktrees/<KEY>` (run from the FE repo; `--force` only if the user confirmed discarding uncommitted changes).
   - Free the port: `PORT=$(grep "^<KEY>=" <workspace>/.worktrees/.ports | cut -d= -f2)`; if listening, `fuser -k $PORT/tcp` (best-effort); then remove the line under the same lock `worktree-serve.sh` uses: `flock "${XDG_RUNTIME_DIR:-/tmp}/istl-locks/ports.lock" sed -i "/^<KEY>=/d" <workspace>/.worktrees/.ports` (never edit `.ports` unlocked — it races a concurrent serve's allocate-append).
   - Unregister from the IDE git widget: remove the `<mapping directory="$PROJECT_DIR$/.worktrees/<KEY>" .../>` line from `<workspace>/.idea/vcs.xml`.
   - Delete the local branch. Discover the name(s) (slug isn't stored): `mapfile -t BRS < <(git branch --list "feature/<KEY>-*" --format="%(refname:short)")`. **If more than one matches** (a re-setup with a different slug can leave a second `feature/<KEY>-*` branch) → STOP, list them, and let the user pick which to delete — never blind-delete a multi-line result. For the single confirmed branch: `git branch -d "$BR"`; if `-d` refuses "not fully merged" **and step 2 confirmed the PR is merged** → squash/rebase-merge artifact, `git branch -D "$BR"` is safe. `-D` ONLY in this verified-merged case.

6. **Report.** What was removed, what was kept as cache, space reclaimed. Format per `CLAUDE.md § Output style` — keys **bold**, paths/ports/commands in `code`, `🟢`/`🟠`/`🟤` dots for removed/attention/kept.

## Resume note (the point of the cache)
Re-entering a cached ticket = `/dev-research <KEY>`: refetch shows a DELTA vs cached ticket.md,
analysis/plan are already there, `worktree-setup.sh` re-attaches/rebuilds in seconds if the
worktree was dropped, `worktree-serve.sh` brings back the SAME port from `.ports`.

## Reliability rules
- Never delete without the merge check passing OR an explicit `--force` from the user.
- Force-delete (`-D`) ONLY after the merge check confirmed the PR is merged AND `-d` refused. Otherwise `-d`.
- If a step fails, STOP and report — do not retry destructively.
- Sweep recommendations are advisory; the user's pick is the only authorization to delete.
