---
name: dev-push
description: "Step 5 of 6 (Push) — checks that Implement's check and Review's verify judged the tree being shipped (re-running the check only for a moved tree), then convention-correct commits ([KEY] type(scope): summary) — plus the ticket's commit in the company e2e repo — then push, the PR against dev, a merge dry-run, and the FE-Impact doc uploaded to Jira behind its own gate. Gated before anything leaves the machine. Also usable standalone for commit-only work. Invoke explicitly as /dev-push; launch only from the user's selector pick or Review's auto gate (rules/phase-report.md § 2, phase-launch-guard.sh)."
argument-hint: "[<TICKET-KEY>] [message hint] [--push]"
---

# /dev-push — step 5 of 6 (Push)  🔒 GATE

In the ticket flow, follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP
rule. Standalone (no KEY / no work dir) it skips steps 0, 7 and 8 (no state.md).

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


**First action** (ticket flow only): `state-log.sh <KEY> start` (first phase command for the KEY in this
session) · then the newest of `grep -E '^(review|verify) done' .claude/work/<KEY>/state.md | tail -n 1` (an
older-flow ticket ends in `verify done`) — a `FAIL` verdict whose round is still `pending` is never approved here: a launch call `header: "Рев'ю"`, the failing rows and
blockers from `review.md` in the question, `Виправити → /dev-implement` (the fix-list round first, as at the
review gate) · `Рев'ю ще раз → /dev-review` · `Поки що зупинитися` · otherwise
`state-log.sh <KEY> approve review --if-pending` (running this command IS the review approval) ·
`state-log.sh <KEY> begin ship`.

## Steps
**Already pushed?** When `git -C <worktree> status --porcelain` is empty and the branch has no unpushed
commit (a re-entry for FE-Impact, `/dev-merge`'s `FE-Impact → /dev-push`), skip step 0 — a fast-forward
check of a pushed branch can only report a divergence nobody may rebase now — and start at step 1.

0. **Pre-flight (ticket flow only).** tsc · lint · the suite · the build ran once at Implement
   (`check.md`) and the browser verify at Review; this step checks that they judged the tree it ships
   (step 1's `## check` and `## ac`). (a) then (b).
   - (a) **Freshness:** `bash .claude/scripts/worktree-setup.sh <KEY>` — `READY:` proceed ·
     `NEEDS-DECISION` STOP and ask. It only fast-forwards (uncommitted changes ride along unless the
     incoming commits touch them → `skipped-dirty`, files named) or stops; it never rebases. Divergence
     is resolved by a human-approved rebase only, never by merging the base in.
     Note `git -C <worktree> rev-parse origin/main` — step 6 skips the second setup run when it has not moved.
     Then `bash .claude/scripts/freshness.sh <KEY>` (the setup run just fetched): the conflict forecast vs
     `origin/dev` on the tree about to ship, plus the reference trees. `READY:` → proceed ·
     `NEEDS-DECISION (dev-conflicts)` → a dispute at the ship gate naming the files (resolved in the merge
     commit at `/dev-merge`, never by merging dev in) · `NEEDS-DECISION (stale-branch)` → STOP and ask.
   - (b) **Reviewed = shipped:**
     `bash .claude/scripts/review-bundle.sh --check .claude/work/<KEY>/review-bundle`
     (after (a), which may fast-forward the branch — the same change on a moved base still reads `FRESH`). `STALE` means the tree moved
     after Review; on 2026-10-05 renamed specs and a reworded comment reached PR #884 that way.
     Every runtime file in `CHANGED_SINCE_REVIEW:` becomes a § 4 dispute question at the step-4 gate (a file the
     check's `fix` reformatted included — a whole-file exemption would hide an edit made in it), `header: "Рев'ю"`:
     `Комітити як є` · `Спершу рев'ю` (then a separate launch call `Рев'ю → /dev-review` · `Поки що
     зупинитися` — a dispute label never launches). No bundle (review skipped, standalone) → say so and move on.
     Step 1's `review: n runtime file(s) changed after the code review` reason is this same dispute, from the script.
1. **Survey + scan — ONE call** (ticket flow), after step 0:
   `bash .claude/scripts/ship-preflight.sh <KEY>` — read-only, ~1 s. It prints `## branch` (ahead / behind
   origin/main, own commits already in origin/dev, foreign dev commits), `## tree` (staged / modified /
   untracked, changed files by area), `## scan` (ADDED lines only: secret · debug · focus · fa-icon ·
   key-comment · localhost — Implement's check cleared them, so a hit here means the tree moved), `## e2e` (the ticket's e2e
   worktree: changes, unpushed, its own focus / debug scan), `## ac` (`ac-status.sh --ship`: every
   criterion's ★ ran and passed on the tree being shipped), `## check` (`check.md`'s last round PASS on
   this very tree, else why not) and `## pr`
   (the branch's PRs: state, base, assignee, CONFLICTING). Do not re-derive any of it with `git status` /
   `git diff` / `gh pr list` — the step-3 grouping reads the diff of the files it lists, nothing more.
   Last line: `READY: nothing to ship — …` (committed, pushed, PR open) → if `state-log.sh <KEY> status
   report-back` is `none`, `closed` or `pending` (the FE-Impact never ran, was voided, or its upload gate got
   no answer), go to step 8; else
   report and stop · `READY: committed
   and pushed — only the PR is left …` → no commit to make: skip steps 3, 5 and 6, but still present the
   step-4 gate with its push question alone (opening a PR is outward-facing), then step 7 · `READY: …` → step 3 ·
   `NEEDS-DECISION (…)` →
   each reason becomes a § 4 dispute at the step-4 gate (a `secret` hit → STOP, show the line, ask before
   anything else; a `focus` / `debug` / `fa-icon` / `key-comment` hit → `Прибрати` first, `Лишити` only for an intended
   line; foreign dev commits or a PR whose base is not dev → STOP and ask: git-flow rule 3; `ac: n
   headline(s) unproven` → ONE dispute, `header: "Докази"`, the `🔴 unproven-headline` lines in `preview`:
   `Довести` (re-drive those rows on this tree) · `Комітити з причиною` (the reason recorded as `note: ship gate: Докази — <why>`) ·
   `Поки що зупинитися`; a ★ whose ticket files changed since it ran → `Довести` first. A dispute label names no command (the guard reads only the LAST question), so
   `Довести` → record `note: ship gate: Докази — Довести`, commit nothing, and present a separate call
   whose last question is the launch: `header: "Докази"`, `Довести → /dev-review` · `Поки що зупинитися` —
   it approves nothing, ship stays 🔒; ac-ledger carries every row whose files did not move, so it is cheap.
   A unit ★ whose run is absent or older than the tree → no loop: `fe-check.sh <KEY> suite` here stamps every
   criterion; a unit ★ that is red → the fix-list round `## round N — from push · <ISO>` (`- AC<n> · 🔴 <spec> —
   <failing assertion>`) first, then `Виправити → /dev-implement`.
   `check: …` (no check round, its last round not PASS, or the tree moved since — the files listed) → run
   the check here, once, on the tree to ship: `bash .claude/scripts/fe-check.sh <KEY> fix gate`
   (`timeout: 600000`, plain call). PASS → re-run `review-bundle.sh --check` and `ac-status.sh <KEY> --ship`
   on the tree as it now stands (a runtime file that moved since the review is the step-0(b) dispute), then go on; FAIL → commit
   nothing, a launch call `header: "Лінт і тести"` with the failing steps: `Виправити → /dev-implement`
   (a fix-list round `## round N — from push · <ISO>` first: one item per failing step, `- AC<n> · 🔴
   <file:line> — <error>`, `own ·` when no criterion's Files cover the file) · `Поки що зупинитися`.
   `ac-status --ship gave no verdict` (the script crashed) → the same `Докази` dispute, the `## ac` lines in
   the preview.
   `review <closed|none>` (no review stands for this code) or `verify verdict FAIL|PARTIAL` → never a
   dispute, nothing is committed: a launch call `header: "Рев'ю"` — `Рев'ю → /dev-review` (a FAIL verdict:
   `Виправити → /dev-implement`, the fix-list round first) · `Поки що зупинитися`. `ERROR:` → stop and report. Standalone (no KEY): `git -C <repo> status --porcelain` + `git -C <repo> diff` by hand.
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
   selector (shape per `rules/phase-report.md § 1`), disputes first — what is left out of the
   commit · the grouping when > 1 commit · the step-0 (b) `Рев'ю` and step-1 `Докази` disputes (a call holds
   at most 4 questions: with Q1 + Q2 that leaves 2 disputes — more → a questions-only call first, its answers
   applied, then this one):
   Q1 `Коміт` — `Так, комітити` · `Змінити повідомлення` · `Змінити групування`, the message(s) in `preview`
   (the e2e repo's `ISTL-NNNN: …` commit as its own block); Q2 `Push і PR`, only when `--push` was given —
   `Push + відкрити PR → dev` · `Тільки коміт, без push` (that answer IS the second confirmation of step 6);
   an e2e worktree with commits → Q3 `e2e` naming its branch: `Не пушити` · `Пушити разом із FE`.
   Review passed by an auto gate (its gate line carries `· auto`) → this call is the person's only look at the
   round, so its LAST question also offers `Спершу виправити → /dev-implement`: picked → ask what (free text, or
   the `review.md` findings they name), write `## round N — from push · <ISO>` with those items ending
   ` (user: Спершу виправити)`, `note: ship gate: Спершу виправити`, then launch — nothing is committed.
   Pre-flight facts go in the question, with Implement's `note: implement — …` line (the step had no gate).
   **Recording (ship's gate PRECEDES its done — `rules/state-machine.md` § The state machine):** Q2
   `Push + відкрити PR → dev` → `bash .claude/scripts/state-log.sh <KEY> approve ship --next-round` right away, BEFORE
   the push (a push that then fails keeps the held gate for the retry: `ALREADY`). Commit-only (bare
   `/dev-push`, or `Тільки коміт, без push`) writes no `ship` line at all — nothing left the machine.
   Any other answer → `… line "note: ship gate: <option> — <notes>"`.
5. **Commit** exactly as approved (`git -C <worktree> add <files>` per group + `git -C <worktree> commit -m`),
   and the e2e commit the same way in `<ws>/e2e-tests/.worktrees/<KEY>`. Their pre-commit hook runs the map
   freshness and test-id gates: a rejection → show it and STOP (reconcile the map / fix the id), never
   `--no-verify`.
6. **Push only with `--push` AND a second explicit confirmation.** (The command is named for the
   step, not the default: bare `/dev-push` commits and STOPS, `/dev-push --push` commits, pushes and
   opens the PR. The double gate on anything leaving the machine is deliberate — do not loosen it.) Before
   pushing: freshness per the pull rule — `git -C <worktree> fetch -q origin main`; when `origin/main` is
   still the sha step 0(a) noted, the branch is as fresh as it was and the second
   `bash .claude/scripts/worktree-setup.sh <KEY>` is skipped; moved → re-run it (gate on `READY:` final
   line; `NEEDS-DECISION` → STOP and ask — after step 5's commit a moved main reads `critical-diverged`, and
   a rebase the user then approves moves the tree → `/dev-review` again before pushing).
   **The commit IS the checked tree:** `bash .claude/scripts/ship-preflight.sh
   <KEY> --pre-push` must end `READY:` — the worktree clean, the last review round not FAIL, HEAD's tree = check.md's
   last PASS tree. `REFUSED:` → stop and ask (a file left out of the commit — a helper, a template, an `.scss` — was
   part of the tree the check and the review judged: add it in its commit, or remove it and run `fe-check.sh <KEY>
   gate` again). Then the
   `push:` command that `READY:` line names — the e2e branch only on Q3 `Пушити разом із FE`, else it
   leaves at `/dev-merge`'s «PR тестів» answer (`e2e.sh pr` pushes it). The `-u` matters: `worktree-setup.sh` cuts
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
8. **FE-Impact (ticket flow, after the PR)** — `skills/dev-push/impact.md`: scaffold, fill, its own 🔒
   upload gate. Then the closing `Далі` selector: the merge dry-run line, the CI line, the FE-Impact
   outcome, and `bash .claude/scripts/phase-times.sh <KEY>`'s totals in the question;
   `Далі → /dev-merge` once CI is green · `Поки що зупинитися`.

## Reliability rules
- Never commit without the gate; never push without `--push` + confirmation.
- Nothing is torn down at ship: `work/<KEY>/` and the worktree persist so returning to the ticket is a
  delta refetch on the same port. Teardown is `/dev-close <KEY>` after the PR merges.
- Never `git add -A` blindly — add the reviewed file list.
- If a hook (husky/lint) rejects the commit, show the output and STOP — don't `--no-verify`.
