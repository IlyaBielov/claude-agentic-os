---
name: dev-push
description: "Step 8 of 11 (Commit & PR) — lint-parity + the fe-check gate (tsc · lint · full suite · build), then the ticket's e2e tests (own + planned) pre-flight, convention-correct commits ([KEY] type(scope): summary) grouped logically — plus the ticket's commit in the company e2e repo — then push and open the PR against dev (the e2e branch is pushed, its review PR waits for /dev-merge). Gated before anything leaves the machine. Also usable standalone for commit-only work. Invoke explicitly as /dev-push; launch only from the user's selector pick (phase-launch-guard.sh)."
argument-hint: "[<TICKET-KEY>] [message hint] [--push]"
---

# /dev-push — step 8 of 11 (Commit & PR)  🔒 GATE

In the ticket flow, follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP
rule. Standalone (no KEY / no work dir) it skips steps 0 and 7 (no state.md).

Runs in MAIN context, inside the repo/worktree where the work happened (a ticket
worktree `.worktrees/<KEY>` or any repo the user is in). Never touches other repos.

## Conventions (user-locked format, 2026-07-07; body simplified 2026-09-03 — follow exactly, don't invent)
- Message format — subject, ONE short paragraph, the full Jira link. Same shape as the PR body:
  ```
  [<KEY>] <type>(<scope>): <imperative summary>

  <one short paragraph, 2–4 plain sentences: what changed and why>

  Jira: https://ispeedtolead.atlassian.net/browse/<KEY>
  ```
  Example subject: `[ISTL-7125] feat(game-mode): sheet-spec analytics params + re-call fix`.
  `type` = conventional-commit type (feat/fix/refactor/test/chore…), `scope` = feature/component touched. KEY from the branch name (`[A-Z]+-[0-9]+`); if the branch has none, ask.
- ⛔ The `Jira:` footer is ALWAYS the **full URL** (`Jira: https://ispeedtolead.atlassian.net/browse/<KEY>`) on its own last line — NEVER the bare key (user rule 2026-07-17; a bare `Jira: ISTL-XXXX` cost an amend+force-push). No bullet lists, no headed sections in the body.
- ⛔ NO quotation marks (single or double) ANYWHERE in the message — they break the user's tooling. Use parentheses or rephrase: `shows a Not available label` or `shows the label (Not available)`, never `shows "Not available"`.
- One logical change per commit — split unrelated changes (feature vs config vs test-only) into separate commits.
- No AI attribution lines (no Co-Authored-By), no emojis.


**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve verify --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise); when the previous phase CHAINED into this one (it reported clean and launched this command itself, no pick), `--clean-chain` instead of `--if-pending` (`rules/phase-report.md § Clean chain`);
3. `bash .claude/scripts/state-log.sh <KEY> begin ship`.

Ticket flow only. Exception to step 2: a `pending` round whose last `verify done` is `FAIL` is never
approved here — STOP and re-present the verify gate (its loop-back is `/dev-implement`); `verify skipped`
answers `SKIP` and the push proceeds.

## Steps
0. **Pre-flight (ticket flow only) — the gates CI will apply anyway, all BEFORE the commit gate.**
   Order: (a) → (b) → (c) ∥ (d). (b) rewrites files, so it runs before anything reads them; (c) and (d)
   are independent and run at the same time. (c) itself is SEQUENTIAL: the gate, then e2e — heavy jobs
   never run side by side (2026-10-15: they slowed the machine and every Claude Code session on it).
   - (a) **Freshness:** `bash .claude/scripts/worktree-setup.sh <KEY>` — `READY:` proceed ·
     `NEEDS-DECISION` STOP and ask. It only fast-forwards (uncommitted changes ride along unless the
     incoming commits touch them → `skipped-dirty`, files named) or stops; it never rebases. Divergence
     is resolved by a human-approved rebase only, never by merging the base in.
     Note `git -C <worktree> rev-parse origin/main` — step 6 skips the second setup run when it has not moved.
     Then `bash .claude/scripts/freshness.sh <KEY>` (the setup run just fetched): the conflict forecast vs
     `origin/dev` on the tree about to ship, plus the reference trees. `READY:` → proceed ·
     `NEEDS-DECISION (dev-conflicts)` → a dispute at the ship gate naming the files (resolved in the merge
     commit at `/dev-merge`, never by merging dev in) · `NEEDS-DECISION (stale-branch)` → STOP and ask.
   - (b) **Lint-parity** (Angular ticket worktree; skip silently elsewhere) — so the PR's CI «Lint & Test» job
     doesn't go red (whole-file lint vs `origin/dev`, plus prettier; there is no per-edit lint hook).
     **Auto-fix first, STOP only on residue.** It runs here, before the commit,
     so its fixes are part of what step 3 groups and the gate shows — no amend after the gate.
     `git -C <worktree> fetch origin dev`, then ONE plain call
     `bash .claude/scripts/fe-check.sh <KEY> fix tsc` (`timeout: 600000`): `fix` lints the ticket's files
     vs `origin/main` AND `origin/dev` (CI's base), eslint `--fix` + prettier `--write`, then re-checks.
     `/dev-implement` ran the same steps on this tree, so they usually print `cached` and cost seconds; a
     moved `origin/dev` or a file changed since then misses the cache and runs for real.
     `RESULT: FAIL` → STOP and surface the residue (pre-existing debt in a touched file → decide with the
     user: scoped `eslint-disable-next-line` or a repo config fix; a real error → fix first).
   - (c) **The gate, then the ticket's e2e tests — two plain foreground calls, one after the other**
     (`timeout: 600000` each; never `run_in_background`, never a `sleep`/poll, never a `pgrep` wait):
     1. `bash .claude/scripts/fe-check.sh <KEY> gate` — tsc · lint · FULL unit suite · `ng build`
        (dev-CI configuration). `/dev-implement` ran the same gate, so on the tree it judged every step
        prints `cached` and the call costs seconds; only what the tree invalidated runs (lint-parity's
        fixes in (b) re-run the cheap steps and the suite). `RESULT: TIMEOUT` → call it once more (passed
        steps are cached). The suite and build queue behind other sessions' heavy jobs (`WAITING: heavy
        lock — <holder>`), so they never run next to an e2e run.
     2. ```bash
        K=.claude/work/<KEY>/e2e-known-red.txt; KR=(); [ -f "$K" ] && KR=(--known-red "$(realpath "$K")")
        bash .claude/scripts/e2e.sh run ticket --key <KEY> "${KR[@]}"
        ```
        The verify round's last run was the same `ticket` scope with the same known-red file, so on the
        tree verify judged it answers `CACHED` without a browser; it runs only when the FE or e2e code
        moved since.
     - The **full** unit suite, **not** just the affected specs: the implementer only ran what it touched,
       so a changed shared service can break a spec nothing re-ran. Green gates the ship; red → back to
       `/dev-implement <KEY>`. Never push red. A red build is red too: dev-CI builds the merged tree.
     - The **e2e run is `ticket` = own ∪ planned** — the ticket's tests in the company e2e repo plus the
       existing tests `plan.md § e2e to check` names (the person approved that list at the Plan gate),
       against the ticket's serve. Never the whole suite and no computed `affected` run (user, 2026-10-12
       and 2026-10-15): their CI runs the suite on stage.
       - `rc=0` → green; `no ticket tests` is green too when the plan had no `verify·e2e` row and names no test to check.
         The `known-red skipped (n)` line (ids the verify rounds diagnosed env / seed / stale, `skills/dev-e2e/SKILL.md`
         step 4a) goes into the gate question as one `🔵` line — skipped is not green, and the person sees which.
       - `rc=1` → re-run the red spec ALONE once (`e2e.sh run <spec file> --key <KEY>` — a timing flake
         must not read as a regression); still red → `/dev-e2e heal
         <KEY>` before shipping. A red own test is a FAILED verify row → back to `/dev-implement`.
       - `rc=3` → environment (backend / serve / env file): fix it, never ship on it.
     - The e2e worktree with changes also needs `bash .claude/scripts/e2e.sh lint <KEY>` green (a parallel
       tool call) — their CI runs the same lint on the review PR.
   - (d) **Reviewed = shipped**, a parallel tool call in the same message as (c):
     `bash .claude/scripts/review-bundle.sh --check .claude/work/<KEY>/review-bundle`
     (after (a), which may fast-forward the branch — the same change on a moved base still reads `FRESH`). `STALE` means the tree moved
     after the step-6 review; on 2026-10-05 renamed specs and a reworded comment reached PR #884 that way.
     Its `CHANGED_SINCE_REVIEW:` files become a § 4 dispute question at the step-4 gate, `header: "Рев'ю"`:
     `Комітити як є` · `Спершу рев'ю → stop, ▸ /dev-review <KEY>`; recommend the first only when the moved
     files are lint-parity / formatting output. No bundle (review skipped, standalone) → say so and move on.
1. **Survey + scan — ONE call** (ticket flow), after step 0 so it sees lint-parity's fixes:
   `bash .claude/scripts/ship-preflight.sh <KEY>` — read-only, ~1 s. It prints `## branch` (ahead / behind
   origin/main, own commits already in origin/dev, foreign dev commits), `## tree` (staged / modified /
   untracked, changed files by area), `## scan` (ADDED lines only: secret · debug · focus · key-comment ·
   localhost), `## e2e` (the ticket's e2e worktree: changes, unpushed, its own focus / debug scan), `## ac`
   (`ac-status.sh --ship`: every criterion's ★ ran and passed on the tree being shipped) and `## pr`
   (the branch's PRs: state, base, assignee, CONFLICTING). Do not re-derive any of it with `git status` /
   `git diff` / `gh pr list` — the step-3 grouping reads the diff of the files it lists, nothing more.
   Last line: `READY: nothing to ship — …` (committed, pushed, PR open) → report and stop · `READY: committed
   and pushed — only the PR is left …` → no commit to make: skip steps 3–6, go to step 7 · `READY: …` → step 3 ·
   `NEEDS-DECISION (…)` →
   each reason becomes a § 4 dispute at the step-4 gate (a `secret` hit → STOP, show the line, ask before
   anything else; a `focus` / `debug` / `key-comment` hit → `Прибрати` first, `Лишити` only for an intended
   line; foreign dev commits or a PR whose base is not dev → STOP and ask: git-flow rule 3; `ac: n
   headline(s) unproven` → ONE dispute, `header: "Докази"`, the `🔴 unproven-headline` lines in `preview`:
   `Довести` (re-drive those rows on this tree — a loop-back under the § Loop budget, round count in the
   question) · `Комітити з причиною` (the reason recorded as `note: ship gate: Докази — <why>`) ·
   `Поки що зупинитися`; first option per the loop budget: a ★ whose ticket files changed since it ran →
   `Довести` first. A dispute label names no command (the guard reads only the LAST question), so
   `Довести` → record `note: ship gate: Докази — Довести`, commit nothing, and present a separate call
   whose last question is the launch: `header: "Докази"`, `Довести → /dev-e2e` (`→ /dev-implement` when a
   unit ★'s run is red or absent) · `Поки що зупинитися` — it approves nothing, ship stays 🔒
   (`rules/state-machine.md` row 8). `verify <closed|none> — no approved verify round` (a later phase
   re-ran after verify, e.g. a review) is the same `Докази` dispute and the same separate launch call,
   `Довести → /dev-e2e` first — ac-ledger carries every row whose files did not move, so it is cheap.
   A `pending` verify is approved by step 2 above (the person ran this command). A `verdict` line with `gave no verdict` is the same dispute, the
   `## ac` lines in the preview) · `ERROR:` → stop
   and report. Standalone (no KEY): `git -C <repo> status --porcelain` + `git -C <repo> diff` by hand.
   Every git command in this skill names its tree with `-C` (standalone: the repo the user is in) — the
   workspace root is itself a git repo (the Agentic OS), so a bare `git` from it silently hits the wrong repo.
2. **Secret scan** — part of step 1 (`## scan` → `secret`). Standalone: grep the diff for obvious creds
   (`api[_-]?key|token|password|secret|BEGIN .* PRIVATE KEY|\.jira-creds`). Hit → STOP, show the line, ask.
3. **Group.** Propose the commit set: files per commit + message each (use `$ARGUMENTS` hint if given). Anything that looks accidental (unrelated files, the scan's hits, commented-out code) → list it and ask whether to include.
   The e2e worktree gets its OWN commit in the e2e repo, by THEIR format (`rules/e2e-repo.md`):
   `ISTL-NNNN: <imperative subject>`, English, no body unless it carries something, no AI trailer — e.g.
   `ISTL-7706: cover the cached provider list on the lead feed`. Explicit paths only (spec, Page Objects,
   the reconciled Subsystem Map); never `node_modules` or `env/`. It goes in the same `preview` as the FE
   commit(s), as a second fenced block headed `e2e-tests`.
4. **GATE: show the proposed commit(s) and get explicit approval** — ONE `AskUserQuestion` call, the `ship`
   selector (shape per `rules/phase-report.md § The selector`), disputes first — what is left out of the
   commit · the grouping when > 1 commit · the step-0 (d) `Рев'ю` and step-1 `Докази` disputes:
   Q1 `Коміт` — `Так, комітити` · `Змінити повідомлення` · `Змінити групування`, the message(s) in `preview`
   (the e2e repo's `ISTL-NNNN: …` commit as its own block); Q2 `Push і PR`, only when `--push` was given —
   `Push + відкрити PR → dev` · `Тільки коміт, без push` (that answer IS the second confirmation of step 6).
   Pre-flight facts go in the question. When gates of this round cleared by the clean chain (`state.md`
   `… gate: approved … · clean-chain` lines since the last `ship` line), the push question carries a
   `Пройшли самі` block — one `🔵` line per phase from its `note: <phase> clean — …` line — because this is
   the first gate the human sees since the pick that started the chain.
   **Recording (ship's gate PRECEDES its done — `rules/state-machine.md` § The state machine):** Q2
   `Push + відкрити PR → dev` → `bash .claude/scripts/state-log.sh <KEY> approve ship --next-round` right away, BEFORE
   the push (a push that then fails keeps the held gate for the retry: `ALREADY`). Commit-only (bare
   `/dev-push`, or `Тільки коміт, без push`) writes no `ship` line at all — nothing left the machine.
   Any other answer → `… line "note: ship gate: <option> — <notes>"`.
5. **Commit** exactly as approved (`git -C <worktree> add <files>` per group + `git -C <worktree> commit -m`),
   and the e2e commit the same way in `<ws>/e2e-tests/.worktrees/<KEY>`. Their pre-commit hook runs the map
   freshness and test-id gates: a rejection → show it and STOP (reconcile the map / fix the id), never
   `--no-verify` — their rules forbid it too.
6. **Push only with `--push` AND a second explicit confirmation.** (The command is named for the
   step, not the default: bare `/dev-push` commits and STOPS, `/dev-push --push` commits, pushes and
   opens the PR. The double gate on anything leaving the machine is deliberate — do not loosen it.) Before
   pushing: freshness per the pull rule — `git -C <worktree> fetch -q origin main`; when `origin/main` is
   still the sha step 0(a) noted, the branch is as fresh as it was and the second
   `bash .claude/scripts/worktree-setup.sh <KEY>` is skipped; moved → re-run it (gate on `READY:` final
   line; `NEEDS-DECISION` → STOP and ask — after step 5's commit a moved main reads `critical-diverged`, and
   a rebase the user then approves means the suite ran on the old base → re-run step 0(c) before pushing).
   Lint-parity already ran in step 0(b). Then plain `git -C <worktree> push -u origin <branch>`, and the e2e
   branch with it: `git -C <ws>/e2e-tests/.worktrees/<KEY> push -u origin <e2e branch>` — pushed for
   backup, its review PR opens only after the FE is in dev (`/dev-merge`, user 2026-10-12). Never
   `--force` (the dangerous-actions-blocker enforces this too). The `-u` matters: `worktree-setup.sh` cuts
   branches `--no-track`, so this first push is what sets the branch's real upstream (`origin/<branch>`).

7. **Open the PR (ticket flow, after a successful push).** First check for an existing one:
   `bash .claude/scripts/ship-preflight.sh <KEY> --pr-only` (the `## pr` section alone; its last line reads
   `READY: PR #<n> open → dev` · `READY: PR #<n> merged — a push needs a NEW follow-up PR` · `READY: no PR yet`
   · `READY: PR unknown` when gh failed — then fall back to `gh pr list -R "$GHR" --head <branch> --state all`).
   with `GHR="$(cat "${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo")"` — `gh` has no `-C`, and from the workspace
   root it would read the Agentic OS repo, so every `gh` here takes that `-R`. An **open** PR updates
   itself from the push — report that URL, do NOT open a second. Only a **merged/closed** PR (and no open one) → `gh pr create` a NEW PR
   from the same branch for the follow-up commits, titled so it reads as a follow-up. **Never create a
   branch just to get a fresh PR** (ONE BRANCH PER TICKET).
   `gh pr create -R "$GHR" --base dev --head <branch> --assignee IlyaBielov` — the body is ONE short paragraph (2–4 sentences:
   what changed and why, in product terms) followed by the `Jira:` line with the full link. No
   sections, no headings, no test plan, no screenshots (the user's rule, 2026-09-03):
   ```
   <one short paragraph>

   Jira: https://ispeedtolead.atlassian.net/browse/<KEY>
   ```
   ⛔ PRs ALWAYS target `dev`, never `main`. The body MUST carry the
   FULL Jira link `https://ispeedtolead.atlassian.net/browse/<KEY>` (a bare key doesn't click outside
   Jira-integrated views). ALWAYS set the assignee. No quotes and **no AI attribution** in title or body.
   If `gh pr edit` fails with a GraphQL Projects-classic deprecation error, fall back to
   `gh api repos/<owner>/<repo>/pulls/<n> -X PATCH` / `.../issues/<n>/assignees -X POST`.
   Then, after the push + PR, `state.md` ← `bash .claude/scripts/state-log.sh <KEY> line "ship done: <ISO> · agents:<n> · PR #<n>"`
   (token stays `ship`; the PR number is REQUIRED) — it pairs with the gate recorded at step 4.
   **Merge pre-check (read-only).** Right after, `bash .claude/scripts/merge-to-dev.sh <KEY>` (no flags =
   dry-run: real git merge against `origin/dev` in a throwaway worktree, nothing pushed). pr-ci does not run
   while GitHub shows the PR CONFLICTING, so without this a conflict with dev stays invisible until merge
   day. Its result is one line in the closing `Далі` question: `🟢 мерж у dev чистий` ·
   `🟢 конфлікт лише в package-lock.json, перегенерується` · `🟠 конфлікт з dev: <files>` (exit 3 — resolving
   still happens at `/dev-merge`, never here) · `🔵 <the script's stop line>` for anything else.
   The closing `Далі` selector: `Далі → /dev-impact` · `Поки що зупинитися`, in the ticket flow only.

## Reliability rules
- Never commit without the gate; never push without `--push` + confirmation.
- Nothing is torn down at ship: `work/<KEY>/` and the worktree persist so returning to the ticket is a
  delta refetch on the same port. Teardown is `/dev-spec-sync <KEY>` after the PR merges.
- Never `git add -A` blindly — add the reviewed file list.
- If a hook (husky/lint) rejects the commit, show the output and STOP — don't `--no-verify`.
