# Worktree + serve — `/dev-research` step C8 (formerly its own step)

Runs after research's gate (or right away when research had none). The decision `git.md` recorded
(`setup:` line, plus `WORKTREE_BRANCH=<name>` / `WORKTREE_NEW_BRANCH=1` from the gate's branch answer) is what
`worktree-setup.sh` applies; it re-derives it anyway.

## Worktree

`bash .claude/scripts/ticket/worktree-setup.sh <KEY> <slug>` — idempotent. Use the `setup:` line
`work/<KEY>/git.md` computed in step 1 (same rule, same slug, plus `WORKTREE_BRANCH=<name>` if the
Research gate resolved a multi-branch pick). The main checkout ALWAYS stays on main; the ticket lives
in `<workspace>/.worktrees/<KEY>` on `feature/<KEY>-<slug>`. The script runs `npm ci --force` itself
(the project's install command — plain `npm ci` always hits ERESOLVE; there is no
`npm install --legacy-peer-deps` fallback, it would rewrite the lock) and **blocks until it is done**,
so `READY:` means node_modules is in place and the serve below can start. Deps come from the shared
store `.worktrees/.deps/` (`scripts/lib/deps-store.sh`): one install per lock + `patches/` + `node
--version`, hardlink-cloned into the worktree in ~2 s (`✓ node_modules linked from the deps store`);
`npm ci --force` runs only for a key the store does not hold yet. Store files are read-only — an
in-place edit under `node_modules/` fails with EACCES instead of leaking into other worktrees.
`deps-store.sh status` lists the entries and how many trees link each. Call it plainly (no
`run_in_background`); a first install takes a few minutes, so give the Bash call a 600 s timeout. Every later step operates INSIDE
the worktree path.

The script fast-forwards the main FE checkout when that is clean with no commits of its own (agents and the
WebStorm MCP read reference code from it — on 2026-10-15 it was 588 commits behind), else a 🟠 line. The other
freshness rows are `freshness.sh <KEY>`'s, run by C8 right after the setup (the setup no longer runs it — until
2026-11-05 it did, cut its verdict off, and `/dev-push` ran it a second time): the ticket branch vs origin/main,
the conflict forecast vs origin/dev (throwaway index, nothing in the tree moves), the neighbours, Jira since
research, the BE checkouts, `project.db`. Advisory at research — carry its 🟠 / 🔴 rows into C9's `Далі`
question. `freshness.sh <KEY> hot` lists the dev-only files (changed on dev, not in main) for the planner.
`/dev-implement` and `/dev-push` run `freshness.sh` themselves and stop on its `NEEDS-DECISION`.

Gate on the script's FINAL line: `READY:` → proceed · `NEEDS-DECISION (...)` / `REFUSED` → STOP and
ask · `ERROR:` → STOP and report (e.g. `ERROR: npm ci --force failed (log …)`: the worktree is checked
out, deps are not — show the log tail, fix npm with the user, re-run; a re-run reinstalls). A script
printing those means the rule is right — never work around it.

⛔ **ABSOLUTE (user rule): the base is ALWAYS `origin/main`.** Never pass `WORKTREE_BASE_BRANCH=dev`
(or master/staging) — not even when the code to fix exists ONLY on dev, and not because a prior
fix-PR's parent was on dev. If the target lives only on dev: still cut from main, PORT the diff (it
usually applies cleanly), and verify the dev combination post-merge or on a throwaway
`git checkout --detach origin/dev` — **never a branch**. Cutting from dev drags other tickets toward
main at release and pulls in dev-only tripwire code. Enforced by the script and by the
`dangerous-actions-blocker.sh` hook.

⛔ **ONE BRANCH PER TICKET** (2026-08-03) — a ticket has exactly ONE branch for its whole life. Merged
into `dev`, then a later fix is **more commits on that SAME branch**, re-merged. That is the only way a
follow-up can build on work that is in `dev` but not yet in `main`. The script finds every origin branch
carrying the KEY under any prefix and attaches to it, ignoring the slug you passed; if origin deleted the
branch but the KEY is already merged into `dev`, it resurrects it at the exact merged tip.
The decision is `lib/git-branch.sh classify_branches` — the SAME call that wrote `git.md`'s `decision:`
in step 1, so what Research reported is what this step does (rules + order: the lib header).
- **No topic** → `NEEDS-DECISION (no-topic)`: the setup line carried no slug and `ticket.md` has no
  title, so a NEW branch would be `feature/<KEY>-` (or the old placeholder `-ticket`). The name is
  permanent once pushed — ask for a topic or run `/dev-research <KEY>` first; never invent one.
- **Multiple branches** → `NEEDS-DECISION (multiple-branches)`, each candidate annotated. **NEVER
  auto-pick** — present them, ask, then re-run with `WORKTREE_BRANCH=<exact-name>`.
- **Partly released** → `NEEDS-DECISION (partial-release)`: part of the KEY's work is already in `main`
  (cherry-picked, or squashed in after the branch was cut) and the branch carries more on top. Ask:
  continue it (`WORKTREE_BRANCH=<name>`) or cut fresh (`WORKTREE_NEW_BRANCH=1`). Commits in `dev` but
  not in `main` are NOT partial — that is the normal mid-life branch and it is continued.
- **Carries dev history** → `NEEDS-DECISION (dev-history)`: some commit of `origin/main..<branch>` sits
  on `dev`'s own first-parent line, i.e. `dev` was merged INTO the branch (already forbidden). Applies to
  a live origin branch AND to the tip a deleted branch would be resurrected at. It is **never continued
  or resurrected** — not even by `WORKTREE_BRANCH=<it>` (refused with `ERROR:`). Offer only
  `WORKTREE_NEW_BRANCH=1` (fresh from `origin/main`, port the diff by hand) or `WORKTREE_BRANCH=` of
  another, clean branch of the KEY when one is listed.
- **`ERROR: cannot reach origin …`** (reason `offline`; `git.md` says `decision: ERROR`) — no branch
  decision without remote truth. STOP and report (network / VPN / access); never fall back to a NEW.
- **An already-merged branch is NOT "diverged".** `✓ CONTINUING <branch> — n/m commit(s) already merged
  into dev` stays `READY:`. Being hundreds of commits behind `origin/main` is expected. Do **NOT** rebase
  it onto main and do **NOT** fast-forward it — its commits are in `dev`, so rewriting them duplicates
  and re-conflicts on every later re-merge.
- **Divergence from `main`** is resolved by rebasing the feature branch onto `origin/main` — only while
  no commit of the branch is in `dev` yet (the previous bullet). Conflicts with `dev` are resolved in
  the merge commit by `merge-to-dev.sh` under human-approved flags (`skills/dev-merge/SKILL.md`).
  `dev` never flows into a feature: `merge` / `rebase` / `pull` / `reset` onto an integration ref is
  refused by `hooks/dangerous-actions-blocker.sh`.
- **RELEASED → a NEW branch is CORRECT** (2026-08-07): once the ticket's commits are in `main`, a
  follow-up gets a fresh `feature/<KEY>-<slug>[-N]` from `origin/main`. The script detects release by
  ancestry, patch-equivalence or a squash, and prints `→ ONE-BRANCH rule (released)`. Continue a
  released branch on purpose only with `WORKTREE_BRANCH=<name>`.
- `WORKTREE_NEW_BRANCH=1` is the only opt-out and the user must ask for it explicitly (or pick
  `Нова гілка від origin/main` at the Research gate). It always means a fresh
  `feature/<KEY>-<slug>[-N]` from `origin/main` — never dev — whatever branches exist.
- An existing `.worktrees/<KEY>` wins: the script reuses it, and a `WORKTREE_BRANCH` naming another
  branch or `WORKTREE_NEW_BRANCH=1` is refused with `ERROR:` instead of being ignored.

## Serve

`bash .claude/scripts/ticket/worktree-serve.sh <KEY>` — plain call; it detaches `ng serve` itself and returns
`READY:` / `STARTING:` / `FAILED:` (never `run_in_background`), or `NEEDS-DECISION (res-cap)` when a new
serve would pass the caps — handled as in `/dev-serve` step 4: the person picks what to stop, nothing
stops unasked. Assigns a STABLE port from 4201, persisted
in `.worktrees/.ports`; re-runs reuse it, a listening port just reports its URL. **`:4200` is reserved
for the user's own serve of the main checkout — never take it.**

**Backend (user rule 2026-10-19):** the serve defaults to the REMOTE dev API — no local backend is started
for a ticket. `🟠 … VPN off?` from the serve → surface it and STOP-and-ask. The BE is never run locally by an
agent: its code is read in the local checkouts (grep, the WebStorm MCP). A BE half not on dev yet (an
unmerged branch, or merged but not deployed) → a `🔵` line in the digest: the plan mocks that response with
`page.route`. `--local` + `/dev-be-serve` only on the person's word.

## The branch question at the gate (research step C7)

Research asks it when `git.md` says `decision: NEEDS-DECISION`; the answer becomes the `WORKTREE_*` env that `worktree-setup.sh` applies above. Both scripts call the same `classify_branches`, so the report and the worktree agree by construction (`WORKTREE_DRY_RUN=1 worktree-setup.sh <KEY> <slug>` prints the same decision); an existing `.worktrees/<KEY>` is reported as `CONTINUE` on its branch. Verbatim from `SKILL.md` C7:

   - The git question: one option per unreleased branch, the ≤ 3 most recent (description: in `dev`? ·
     commits · last commit; more → named in the question, picked via `Other`) + `Нова гілка від
     origin/main`; it asks which ONE the ticket continues; the answer becomes
     `WORKTREE_BRANCH=<exact-name>` for C8's setup, and `Нова гілка від origin/main` becomes
     `WORKTREE_NEW_BRANCH=1` (a fresh `feature/<KEY>-<slug>[-N]` from `origin/main`, never dev).
     A partly-released branch (`in_main: partial`) is the same question with one branch. ⛔ Never auto-pick,
     never invent a second branch to dodge it.
   - `dev-history` (a branch carries commits from `dev`'s own line — dev was merged into it): that branch
     is NEVER an option — offer only the clean branches (if any) and `Нова гілка від origin/main`; say
     in the question that the work is ported by hand onto the fresh branch.
   - `decision: ERROR` is never turned into a branch decision. `offline` (origin unreachable) → `🟠 гілка: рішення немає (offline)` in the report; the Jira part of
     research still completes, and C8 / `/dev-implement` re-derive the decision once origin is reachable
     (its own `worktree-setup.sh` stops with the same ERROR until then). Any other ERROR (contradictory
     `WORKTREE_*`, a pick of a dev-tainted branch) → STOP and report it; `Далі` offers only `Поки що зупинитися`.
   - A `CONTINUE` / `RESURRECT` / `NEW` decision is NOT a gate on its own — it is reported, the user
     can override it at the plan gate, and `worktree-setup.sh` re-derives it anyway.
