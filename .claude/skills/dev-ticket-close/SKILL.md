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

## Shell setup (every mode)
The workspace root is itself a git repo (the Agentic OS), so a bare `git`/`gh` from it targets the WRONG
repo. Every git command here names its tree (`git -C "$FE"` / `git -C <worktree>`) and every `gh` takes `-R`.
Shell state does not survive between Bash calls — prefix this to each call that uses `FE` / `GHR` / `BRS`:
```bash
. .claude/scripts/lib/ws.sh; . .claude/scripts/lib/git-branch.sh
FE="$(fe_repo)"; GHR="$(cat "${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo")"
# the KEY's local branches under ANY prefix — the same key_branch_re worktree-setup.sh uses
# (ISTL-7746's branch has no feature/ prefix; ISTL-123 never matches ISTL-1234)
mapfile -t BRS < <(git -C "$FE" for-each-ref --format='%(refname:short)' refs/heads | grep -E "$(key_branch_re <KEY>)")
```

## Mode A — Sweep (no args)

1. **Inventory.** For each `<KEY>` in `.claude/work/*/` and `.worktrees/*/`:
   - sizes: `du -sh .claude/work/<KEY> .worktrees/<KEY>` (worktrees are the heavy part — node_modules ≈1GB each; work/ is light)
   - last activity: newest mtime in `work/<KEY>/` and last commit date in the worktree branch
   - PR state: `gh pr list -R "$GHR" --search "<KEY>" --state all --json number,state,mergedAt,headRefName --limit 5`,
     keeping only PRs whose `headRefName` matches `key_branch_re <KEY>` (setup below; advisory here — the
     merge check that licenses deletion is Mode B step 2)
   - serve running? port from `.worktrees/.ports`
   - pending e2e tests: `ls .claude/e2e/*/<KEY>.pending.spec.ts` (a ticket's tests before its spec-sync)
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

2. **Verify the PR is merged (safety gate) — matched by HEAD BRANCH, never by a bare-KEY search.** Unless `--force`:
   per branch in `BRS`: `gh pr list -R "$GHR" --head "$BR" --state merged --json number,title,headRefName,mergedAt`.
   `--head` is an exact head-branch match; a `--search "<KEY>"` hit is NOT evidence — it false-matches
   other tickets whose title/body mention the KEY (`git-context.sh` files those as loose matches), and
   this check licenses `branch -D` in step 5.
   - Merged PR for the branch → proceed; that branch counts as verified-merged. NONE → **STOP**, report
     PR state; `--force` only if the user is sure.
   - `BRS` empty (the branch is already gone, only `work/<KEY>/` is left) → nothing to `-D`; accept a
     `--search "<KEY>" --state merged` PR only when its `headRefName` matches `key_branch_re <KEY>`.
   - `gh` unavailable/unauthed → say so, require `--force`.

3. **Confirm.** Show exactly what will be removed (paths + sizes + branch/worktree unless `--keep-branch`). **GATE: explicit user confirmation.** Ask whether to also drop `work/<KEY>/` or keep it as cache (default per the cache model: KEEP unless the user includes it).
   **Pending e2e tests** (`.claude/e2e/*/<KEY>.pending.spec.ts`) are part of the same question when they
   exist, because dropping `work/<KEY>/` takes `scenarios.md` — the only thing they can be promoted
   against: PR merged → recommend `/dev-spec-sync <KEY>` first (it promotes them with the delta) and keep
   `work/<KEY>/`; ticket abandoned / not merged → offer to delete them with it (they certify code that
   never shipped). Never leave pending tests behind a deleted `work/<KEY>/` without saying so.

4. **Delete chosen artifacts.** `bash .claude/scripts/history.sh archive <KEY>` first (a shipped run →
   `.claude/history/<KEY>/r<N>/`, so a later QA return can still be analyzed by `/dev-retro`; an unshipped
   one → `SKIP`; any other last line → STOP and report), then `rm -rf .claude/work/<KEY>/` — only if the user chose to drop the cache too. (Scoped subdir delete — the dangerous-actions-blocker won't fire.) Pending tests the user chose to drop: `rm .claude/e2e/<capability>/<KEY>.pending.spec.ts` per file.

5. **Remove the worktree/branch** (unless `--keep-branch`):
   - Best-effort: close the ticket's browser session — `playwright-cli -s=<KEY> close` (ignore "no open session").
   - `bash .claude/scripts/best-of-n.sh <KEY> clean` first — leftover `/dev-best-of-n` candidate worktrees
     are registered against this one (`CLEANED: nothing` when none).
   - Stop the serve: `bash .claude/scripts/worktree-stop.sh <KEY>` — kills the listener AND the `ng serve`
     watcher, which survives a failed build without binding the port (a bare `fuser -k <port>/tcp` misses
     it, and it would keep files open in the tree being removed).
   - `git -C "$FE" worktree remove <workspace>/.worktrees/<KEY>` (`--force` only if the user confirmed discarding uncommitted changes).
   - Free the port: remove the line under the same lock `worktree-serve.sh` uses: `flock "${XDG_RUNTIME_DIR:-/tmp}/istl-locks/ports.lock" sed -i "/^<KEY>=/d" <workspace>/.worktrees/.ports` (never edit `.ports` unlocked — it races a concurrent serve's allocate-append).
   - Unregister from the IDE git widget: remove the `<mapping directory="$PROJECT_DIR$/.worktrees/<KEY>" .../>` line from `<workspace>/.idea/vcs.xml`.
   - Delete the local branch — the name(s) are `BRS` from § Shell setup (the slug isn't stored, the prefix varies). **If more than one matches** (a re-setup with a different slug can leave a second branch of the KEY) → STOP, list them, and let the user pick which to delete — never blind-delete a multi-line result. For the single confirmed branch: `git -C "$FE" branch -d "$BR"`; if `-d` refuses "not fully merged" **and step 2 found a merged PR whose head is exactly `$BR`** → squash/rebase-merge artifact, `git -C "$FE" branch -D "$BR"` is safe. `-D` ONLY in this verified-merged case.

6. **Report.** What was removed, what was kept as cache, space reclaimed. Format per `CLAUDE.md § Output style` — keys **bold**, paths/ports/commands in `code`, `🟢`/`🟠`/`🟤` dots for removed/attention/kept.

## Resume note (the point of the cache)
Re-entering a cached ticket = `/dev-research <KEY>`: refetch shows a DELTA vs cached ticket.md,
analysis/plan are already there, `worktree-setup.sh` re-attaches/rebuilds in seconds if the
worktree was dropped, `worktree-serve.sh` brings back the SAME port from `.ports`.

## Reliability rules
- Never delete without the merge check passing OR an explicit `--force` from the user.
- Force-delete (`-D`) ONLY after the merge check found a merged PR whose head IS that branch AND `-d` refused. Otherwise `-d`.
- If a step fails, STOP and report — do not retry destructively.
- Sweep recommendations are advisory; the user's pick is the only authorization to delete.
