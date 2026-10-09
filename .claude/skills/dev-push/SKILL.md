---
name: dev-push
description: "Step 8 of 10 (Commit & PR) — lint-parity + full-suite ∥ e2e pre-flight, convention-correct commits ([KEY] type(scope): summary) grouped logically, then push and open the PR against dev. Gated before anything leaves the machine. Also usable standalone for commit-only work. Invoke explicitly as /dev-push; launch only from the user's selector pick (phase-launch-guard.sh)."
argument-hint: "[<TICKET-KEY>] [message hint] [--push]"
---

# /dev-push — step 8 of 10 (Commit & PR)  🔒 GATE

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
2. `bash .claude/scripts/state-log.sh <KEY> approve review --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise);
3. `bash .claude/scripts/state-log.sh <KEY> begin ship`.

Ticket flow only.

## Steps
0. **Pre-flight (ticket flow only) — the gates CI will apply anyway, all BEFORE the commit gate.**
   Order: (a) → (b) → (c) ∥ (d). (b) rewrites files, so it runs before anything reads them; (c) and (d)
   are independent and run at the same time.
   - (a) **Freshness:** `bash .claude/scripts/worktree-setup.sh <KEY>` — `READY:` proceed ·
     `NEEDS-DECISION` STOP and ask. It only fast-forwards (uncommitted changes ride along unless the
     incoming commits touch them → `skipped-dirty`, files named) or stops; it never rebases. Divergence
     is resolved by a human-approved rebase only, never by merging the base in.
     Note `git -C <worktree> rev-parse origin/main` — step 6 skips the second setup run when it has not moved.
   - (b) **Lint-parity** (Angular ticket worktree; skip silently elsewhere) — so the PR's CI «Lint & Test» job
     doesn't go red (whole-file lint vs `origin/dev`, plus prettier; there is no per-edit lint hook).
     **Auto-fix first, STOP only on residue.** It runs here, before the commit,
     so its fixes are part of what step 3 groups and the gate shows — no amend after the gate.
     This snippet and (c)'s unit suite are the ONE named exception to `fe-check.sh` being the only
     lint / test runner (`CLAUDE.md` § Scripts): `fe-check.sh lint` diffs against `origin/main` and
     `fe-check.sh test` runs only the affected specs, while CI lints against `origin/dev` and runs the
     whole suite — so the parity check reproduces CI's own shape:
     ```bash
     W=<workspace>/.worktrees/<KEY>   # every git names the worktree: a bare git from the root hits the Agentic OS repo
     git -C "$W" fetch origin dev
     FILES=$( { git -C "$W" diff --name-only origin/dev...HEAD; git -C "$W" diff --name-only HEAD; git -C "$W" ls-files --others --exclude-standard; } \
       | grep -E '\.(ts|html|scss)$' | grep -v '\.d\.ts$' | sort -u | while read -r f; do [ -f "$W/$f" ] && echo "$f"; done)
     if [ -n "$FILES" ]; then ( cd "$W"
       ./node_modules/.bin/eslint --fix $FILES
       ./node_modules/.bin/prettier --write $FILES
       ./node_modules/.bin/eslint $FILES && ./node_modules/.bin/prettier --check $FILES )   # re-check: residue is non-auto-fixable
     fi
     ```
     Re-check red → STOP and surface (pre-existing debt in a touched file → decide with the user: scoped
     `eslint-disable-next-line` or a repo config fix; a real error → fix first). Base is `origin/dev` (CI's
     base), not the worktree's `origin/main`.
   - (c) **FULL unit suite ∥ WHOLE e2e suite, diffed — ONE Bash call with `run_in_background: true`**,
     two jobs + `wait` (the e2e half takes minutes — longer than a foreground call's 600 s cap —
     so the harness notifies on exit instead; never a foreground `sleep`/poll, never a `pgrep` wait on
     `ng test`). The full suite is `ng test` straight from the worktree because `fe-check.sh test`
     runs only the affected specs — the exception (b) names. Logs under
     `${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>/`, print only the summaries:
     ```bash
     L="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>"; mkdir -p "$L"
     ( cd <worktree> && npx ng test --no-watch ) >"$L/ship-suite.log" 2>&1 & S=$!
     bash .claude/scripts/e2e.sh run --all --key <KEY> --diff >"$L/ship-e2e.log" 2>&1 & E=$!
     wait $S; echo "suite rc=$?"; wait $E; echo "e2e rc=$?"; grep -E '^DIFF|NEW|KNOWN|PASS|FAIL|ERROR' "$L/ship-e2e.log" | tail -40
     ```
     - The **full** suite, **not** just the affected specs: the implementer only ran what it touched, so a
       changed shared service can break a spec nothing re-ran. Green gates the ship; red → back to
       `/dev-implement <KEY>`. Never push red.
     - The **whole e2e suite** is the local stand-in for a CI gate, since nothing else re-runs it — every
       capability, not just the ticket's: a shared component breaks its neighbours' flows. It includes
       this ticket's pending tests (`--key`). `--diff` judges each red against the per-test history:
       - `rc=0`, `DIFF new-red=0` → no red is this ticket's doing; each `🟠 KNOWN` red (red on another tree
         too, with its age) goes into the gate question as one line, never silently dropped.
       - `rc=1` → a `🔴 NEW` red: re-run that capability ALONE once
         (`e2e.sh run <capability> --key <KEY>` — the parallel unit suite loads the CPU; a timing flake
         must not read as a regression); still red → `/dev-e2e heal <capability>` before shipping. A NEW
         red in the ticket's own pending test is a FAILED verify row → back to `/dev-implement`.
       - `rc=3` → `ERROR`, no test result (backend / serve / creds): fix the environment, never ship on it.
   - (d) **Reviewed = shipped**, a parallel tool call in the same message as (c):
     `bash .claude/scripts/review-bundle.sh --check .claude/work/<KEY>/review-bundle`
     (after (a), which may fast-forward the branch — the same change on a moved base still reads `FRESH`). `STALE` means the tree moved
     after the step-7 review; on 2026-10-05 renamed specs and a reworded comment reached PR #884 that way.
     Its `CHANGED_SINCE_REVIEW:` files become a § 4 dispute question at the step-4 gate, `header: "Рев'ю"`:
     `Комітити як є` · `Спершу рев'ю → stop, ▸ /dev-review <KEY>`; recommend the first only when the moved
     files are lint-parity / formatting output. No bundle (review skipped, standalone) → say so and move on.
1. **Survey.** `git -C <worktree> status --porcelain` + `git -C <worktree> diff` (and `--staged`). If clean → report and stop.
   Every git command in this skill names its tree with `-C` (standalone: the repo the user is in) — the
   workspace root is itself a git repo (the Agentic OS), so a bare `git` from it silently hits the wrong repo.
2. **Secret scan (backstop).** Grep the diff for obvious creds (`api[_-]?key|token|password|secret|BEGIN .* PRIVATE KEY|\.jira-creds`). Hit → STOP, show the line, ask.
3. **Group.** Propose the commit set: files per commit + message each (use `$ARGUMENTS` hint if given). Anything that looks accidental (unrelated files, debug leftovers, `console.log`, commented-out code) → list it and ask whether to include.
4. **GATE: show the proposed commit(s) and get explicit approval** — ONE `AskUserQuestion` call with the `ship`
   option set (`rules/phase-report.md § The selector`): Q1 Commit with the message(s) in `preview`, plus Q2 Push + PR only when `--push`
   was given (that second answer IS the second confirmation of step 6). Pre-flight facts go in the question.
   **Recording (ship's gate PRECEDES its done — `rules/state-machine.md` § The state machine):** Q2
   `Push + відкрити PR → dev` → `bash .claude/scripts/state-log.sh <KEY> approve ship --next-round` right away, BEFORE
   the push (a push that then fails keeps the held gate for the retry: `ALREADY`). Commit-only (bare
   `/dev-push`, or `Тільки коміт, без push`) writes no `ship` line at all — nothing left the machine.
   Any other answer → `… line "note: ship gate: <option> — <notes>"`.
5. **Commit** exactly as approved (`git -C <worktree> add <files>` per group + `git -C <worktree> commit -m`).
6. **Push only with `--push` AND a second explicit confirmation.** (The command is named for the
   step, not the default: bare `/dev-push` commits and STOPS, `/dev-push --push` commits, pushes and
   opens the PR. The double gate on anything leaving the machine is deliberate — do not loosen it.) Before
   pushing: freshness per the pull rule — `git -C <worktree> fetch -q origin main`; when `origin/main` is
   still the sha step 0(a) noted, the branch is as fresh as it was and the second
   `bash .claude/scripts/worktree-setup.sh <KEY>` is skipped; moved → re-run it (gate on `READY:` final
   line; `NEEDS-DECISION` → STOP and ask — after step 5's commit a moved main reads `critical-diverged`, and
   a rebase the user then approves means the suite ran on the old base → re-run step 0(c) before pushing).
   Lint-parity already ran in step 0(b). Then plain `git -C <worktree> push -u origin <branch>` — never
   `--force` (the dangerous-actions-blocker enforces this too). The `-u` matters: `worktree-setup.sh` cuts
   branches `--no-track`, so this first push is what sets the branch's real upstream (`origin/<branch>`).

7. **Open the PR (ticket flow, after a successful push).** First check for an existing one:
   `gh pr list -R "$GHR" --head <branch> --state all`, with
   `GHR="$(cat "${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo")"` — `gh` has no `-C`, and from the workspace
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
   `▸ Next: /dev-impact <KEY>` — as the `Далі` selector (`rules/phase-report.md § The selector`), in the ticket flow only.

## Reliability rules
- Never commit without the gate; never push without `--push` + confirmation.
- Nothing is torn down at ship: `work/<KEY>/` and the worktree persist so returning to the ticket is a
  delta refetch on the same port. Teardown is `/dev-spec-sync <KEY>` after the PR merges.
- Never `git add -A` blindly — add the reviewed file list.
- If a hook (husky/lint) rejects the commit, show the output and STOP — don't `--no-verify`.
