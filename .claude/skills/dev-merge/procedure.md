# /dev-merge — the procedure behind SKILL.md

Moved here verbatim from `SKILL.md` (os-rebuild 3.5): `SKILL.md` is the launcher (state check, one
`merge-to-dev.sh` call, the gates); this file is the contract each step follows — read the section a step names.

In the ticket flow, follow `.claude/rules/flow-phase-report.md` (resident rule, nothing to read) — report contract, STOP
rule. Standalone (a bare branch, no work dir) it skips state.md.

The ticket's last step: `/dev-push` opened the PR and told the team what changed, and this lands the
code in `dev`. It is gated because it is the outward-facing, hard-to-undo one — and it is genuinely
blocking: CI must be green and a human teammate may still owe an approval, so a ticket can sit at
this step for a day without anything being wrong. After it, `/dev-close <KEY>` closes the ticket
in one run: the session retro (while `work/<KEY>/` and the transcripts are fresh), the delta folded into the
living spec, and the caches torn down.

Runs in MAIN context. Wraps `.claude/scripts/ship/merge-to-dev.sh` with the human gate. This is the
canonical way to land a merged/approved feature PR into `dev` when the GitHub button won't (stale
"CONFLICTING" cache, or a merge that needs to be done from the CLI).


**First action** (`rules/flow-phase-report.md § 2`, `rules/flow-state-machine.md § Lines`):
1. `bash .claude/scripts/ticket/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/ticket/state-log.sh <KEY> status report-back` — the FE-Impact upload is outward-facing,
   so it is never approved here on a typed command: `approved` or `skipped` → go on · `pending` (the doc was
   written, the upload gate got no answer) or `none` / `closed` after a `ship done` (it never ran) → STOP
   with a launch call `header: "FE-Impact"`: `FE-Impact → /dev-push <KEY>` (its step 8 runs alone when
   nothing else is left) · `Мержити без нього` (then `state-log.sh <KEY> line "report-back skipped
   (merge without it): <ISO>"` and go on to 3) · `Поки що зупинитися`;
3. `bash .claude/scripts/ticket/state-log.sh <KEY> begin merge`.

Ticket flow only.

## The strong rule (absolute — the whole reason this exists)
- **ONLY feature INTO dev. NEVER dev into a feature. NEVER rebase a feature onto dev.** The script
  has no code path that mutates the feature branch — it can only advance `dev` on origin. Direction
  is structurally guaranteed, matching CLAUDE.md git-flow rule 3.
- **Real git decides conflicts, not GitHub.** GitHub's `mergeable: CONFLICTING` is frequently a stale
  cache; the script does a REAL merge in an isolated worktree with **aggressive rename detection**, so
  dev-side renames (`lead-details` → `lead-details-old`, `lead-comps` → `lead-comps-old`, …) are followed
  automatically by git.
- **Smart, but only auto-resolves the provably-mechanical case.** Merges are this repo's chronic pain
  point, so the tool CATEGORIZES every conflict — but auto-resolves **ONLY the root `package-lock.json`**
  (regenerated from the cleanly-merged `package.json` via `npm install --package-lock-only`, never
  hand-merged). Everything else stops for a human — a nested, yarn or pnpm lock included (listed under
  CONTENT as a lock that is not auto-resolvable).
- **On a non-mechanical conflict: STOP and TELL THE USER.** It categorizes (LOCK / MANIFEST / RENAME /
  CONTENT), pinpoints each file, shows the CONTENT hunks, and exits `3`. It never auto-resolves content,
  never unions `package.json` on its own, never picks a side, never touches the feature branch.
  **Surface it and let the user decide** — do not work around it.
- **The merge is the integration point, so the merge is what gets verified (2026-09-10, user rule).**
  A main-based feature has never run dev's suite: pr-ci does not dispatch while GitHub thinks the PR is
  CONFLICTING (stale cache — the usual state of a main-cut branch), and the ticket worktree's full suite
  is main's (~308 specs), not dev's (~780). So `--push` builds the merge commit and, BEFORE pushing, runs
  `tsc` + eslint on the files the merge changed + `npm run test:ci` + `ng build` (dev config — the only step that type-checks templates, L-117) on the MERGED tree — exactly what dev-ci would run after the push. Green →
  push. Red → **exit 4**, the merge worktree is KEPT at `.worktrees/.merge/<KEY>/` and the failures are
  fixed THERE, in the merge commit: `--push --continue` folds the working-tree fixes into that same merge
  commit (amend keeps both parents, so GitHub still marks the PR merged), re-verifies and pushes. ⛔ Never
  a fix commit on the feature branch, never `main` merged into the feature, never a second branch — dev
  gets ONE green merge commit and the branch stays untouched. Case that made the rule: PR #825
  (ISTL-7517) — pr-ci red on the first head (spec stub without the new `bonusVerdictStale` input), fixed
  by an extra branch commit + a `main`-into-feature merge, pr-ci never re-ran, merged on faith.
  Deps for the merged tree are a hardlink clone from the shared deps store `.worktrees/.deps/`
  (`scripts/lib/deps-store.sh`); a lock no worktree holds yet costs one `npm ci --force`, stored for
  later merges and worktrees. Whole check ≈ 3 min.
- **A pushed merge that left dev's lint red (2026-10-07, ISTL-7700).** The one dev-only commit:
  `merge-to-dev.sh <KEY> --format-dev <path|@list>… [--push]` — prettier only, only paths that KEY's merge
  commit changed, eslint-checked, one `[KEY] style(merge)` commit. The dry-run diff goes in the gate's
  `preview`; `--push` only after the user's pick, like the Merge gate: the pick records `approve merge --next-round`
  (the script refuses `--format-dev --push` without a held merge gate, as for the merge itself); its `RECORD:` line
  goes into state.md like the merge's, so the spent gate never licenses another push.

## Flow
1. **Resolve + verify BEFORE the gate (always first).** Run (long: ~1.5 min; 600 s timeout):
   `bash .claude/scripts/ship/merge-to-dev.sh <KEY|branch> --verify`  — the dry-run analysis, then, on a clean or
   lock-only merge, it builds the merge commit and runs the merged-tree checks (`tsc` + eslint + `test:ci` + `ng build`) with NO
   push; the worktree is kept, so the gate shows a VERIFIED tree and `--push --continue` ships it without
   re-testing (2026-10-05: verification used to run after the approval, so a red tree surfaced only once
   the human had already said «merge»). Nothing leaves the machine before the gate. A kept merge worktree
   from an earlier run → the script stops and says so: a red one with fixes goes on with `--verify --continue`
   (step 3, exit 4 loop); a green one with no fixes → `--abandon`, then re-run.
   - A `<KEY>` (e.g. `ISTL-7352`) resolves to the origin branch carrying that exact KEY under any prefix
     (`ISTL-735` never matches `ISTL-7352`); a branch whose work is already in `main` (released) is not a
     candidate. If **more than one** branch matches → the script STOPS and lists them; **present them and
     ask the user which** (never auto-pick).
   - It prints the exact merge (`origin/<feature> <sha> → origin/dev <sha>`), then one of:
     - `🟢 already contained` — feature is already in dev; nothing to merge. Report and stop. dev only
       ever receives a feature→dev merge commit: a change dev still needs goes on the feature branch
       (commit · push) and is re-merged. (`--apply` here is refused, exit 3 — the old «dev-only
       commit» path was removed because it committed straight to dev.)
     - `🟢 clean merge` … `🟢 merged tree GREEN — not pushed (--verify)` (exit 0) — safe to push. Go to step 2.
     - `🟢 only package-lock.json conflicts` … GREEN (exit 0) — the lock was regenerated in the kept merge
       commit. Tell the user, then go to step 2.
     - exit `4` (red merged tree) / `5` (deps failed) — step 3's loop BEFORE any merge gate, re-checked with
       `--verify --continue` (never `--push`). Only a green tree reaches the step-2 gate.
     - `🔴 conflicts, categorized` (exit 3) — **STOP. Show the user the categories + CONTENT hunks** the
       script printed, and the `merge — conflicts` selector (`AskUserQuestion`, shape per `rules/flow-phase-report.md § 1`):
       `Ребейз автором` (rebase on origin/main + re-push, then re-run — offered ONLY while no commit of the
       branch is in `dev`; a re-merged branch gets a fix commit instead) · `Розв'язати разом` (`--take-*` /
       `--resolve`) · `Стоп`. Every `--take-dev` / `--take-feature` / `--resolve` choice is its own dispute — at
       most 3 per call with the launch question, the rest in questions-only calls first. Do NOT proceed to `--push`. NEVER resolve by merging dev into
       the feature.
       The script has already exported every file that needs a human to
       `.worktrees/.merge/<KEY>.conflicts/<path>.{base,dev,feature,merged,hunks}` and printed one line per
       file (`• <path> — <n> hunk(s), <m> conflicted line(s) · dev renamed it from … / the feature deleted it`).
       Build the selector from those lines and files — a file's `.hunks` (or a `.dev` / `.feature` excerpt)
       is the option `preview`, a `--resolve <path>=<file>` content is written next to them. Never
       re-derive the sides with `git show :1:/:2:/:3:` or a hand-made merge in the scratchpad: the export
       IS that, for the exact tips the run analyzed. A clean re-run, a push and `--abandon` drop the dir.
1b. **Freeze check — Slack, in the same message as the `--verify` call** (parallel tool calls; 2026-10-05, the user's pick).
   A dev freeze is announced in chat, never in git: «в dev нічого не мержіть до кінця робочого дня,
   перезбираю його» (Dmytro, #99-technical, 2026-09-30). Read `slack_read_channel`,
   `channel_id: C06AM15QW66` (#99-technical), `oldest: <now − 24 h, unix>`, `limit: 30`,
   `response_format: "concise"` (no reactions / thread metadata — a freeze is in the text), and look
   for a human post that stops merges into dev (`не мержіть`, `не мержити`, `нічого не мержіть`,
   `don't merge`, `freeze`, `перезбираю dev`, `reset --hard origin/dev`). A later post by the same
   person, or a reply in its thread, that lifts it («можна мержити», «dev готовий») cancels it.
   - Active freeze → the gate in step 2 carries `🔴 заборона мержу в dev: <автор>, <час>, «<цитата>»`
     as its first line and `Стоп, не мержити` becomes the recommended first option. The user may
     still merge — it is their call, never the agent's.
   - A post that is only a merge procedure (e.g. the `git reset --hard origin/dev` recipe) is a
     `🔵` line in the gate, not a freeze.
   - Slack unavailable → `🔵 Slack недоступний — заборону мержу не перевірено` in the gate; never block on it.
2. **GATE: confirm the merge.** Show the user the clean / lock-auto result and get explicit approval to push —
   the `merge` selector — `Merge → dev` · `Стоп, не мержити` (`AskUserQuestion`, shape per `rules/flow-phase-report.md § 1`; the exact `<feature> <sha> → dev <sha>` line,
   the lock-regenerated note and the step-1 result «merged tree verified green: tsc + lint + test:ci + ng build, <n> specs» IN the question).
   `Merge → dev` → `bash .claude/scripts/ticket/state-log.sh <KEY> approve merge --next-round` right away, BEFORE the push (merge's
   gate PRECEDES its done — `rules/flow-state-machine.md` § The state machine; a re-merge of an already-merged
   branch appends a fresh held gate for its new round). `Стоп, не мержити` → `… line "note: merge gate: Стоп — <why>"` (it withdraws a held gate: a later push needs a new pick),
   then `merge-to-dev.sh <KEY|branch> --abandon` — the kept GREEN worktree holds no fixes, and dev will have
   moved by the next run anyway (a red one with hand fixes is kept, see step 3).
   **Q2 — the e2e review PR, same call** (only when `e2e.sh status <KEY>` shows the ticket's e2e branch with
   commits; outward-facing, so it rides this gate rather than the closing one): `header: "PR тестів"`,
   `PR тестів після мержу` · `Поки що не відкривати`. The user's order (2026-10-12): the feature
   is on dev FIRST, then its tests go to QA review — so it runs only after step 3's push succeeded. The
   question names the e2e branch, its commit subject(s) and the PR title `ISTL-NNNN: <imperative subject>`
   (`preview`: the title + the body, one short paragraph + the `Jira:` line — no AI attribution).
3. **Push — the verified tree.** On approval run:
   `bash .claude/scripts/ship/merge-to-dev.sh <KEY|branch> --push --continue` — it refuses (exit 3) unless `merge` is
   `held` in state.md and `origin/<feature>` is the tree check.md last judged PASS; it pushes the commit step 1 verified
   («already verified green at this exact commit — not re-running»). If `origin/dev` advanced during the gate it
   stops (exit 3, «origin/dev advanced since this merge was built»): `--abandon`, then
   `bash .claude/scripts/ship/merge-to-dev.sh <KEY|branch> --push` (600 s timeout) with the SAME resolution flags —
   it rebuilds on the new tip and re-verifies before pushing; the approval stands (same branch, same choices).
   The merge is computed in a **detached** worktree at `origin/dev` under `.worktrees/.merge/<KEY>/` (the
   user's main checkout and the feature branch are never touched); `package-lock.json`-only conflicts are
   auto-regenerated; then the MERGED tree is verified (`tsc` app+spec + eslint on the changed files + `npm run test:ci` + `ng build`) and only a green
   tree is pushed to the `dev` ref. If it reports the lock was regenerated, note it as a CI/dep sanity-check
   item. GitHub marks the PR merged shortly after. Exit codes:
   - `0` — pushed (the worktree is removed). Report per step 4.
   - `3` — a non-mechanical conflict, or dev advanced mid-merge. Conflicts → the `merge — conflicts` selector;
     dev advanced → just re-run, it re-checks against the new tip.
   - **`4` — MERGED TREE RED, nothing pushed, worktree kept.** The script prints the failing specs and the
     first errors (full log `.worktrees/.merge/<KEY>.log`). This is the fix-in-the-merge loop:
     a. No selector before the fix: nothing leaves the machine, and (c) re-asks the Merge gate with the diff.
     b. Diagnose first — is it DRIFT between the two sides (a spec stub/fixture missing an
        input the feature added, a renamed symbol, a dev-only spec meeting the feature's new shape) or a real
        behavioural bug? Both are fixed in `.worktrees/.merge/<KEY>/` (spawn `implementer` with that path,
        the failing output and the rule «make the merged tree green without weakening any assertion — a
        fixture/stub update is a fix, a deleted or `.skip`-ped test is not»). ⛔ Never edit the feature
        worktree or branch for this, never commit inside the merge worktree (the script amends).
     c. Re-run `bash .claude/scripts/ship/merge-to-dev.sh <KEY|branch> --verify --continue` — it folds the
        working-tree fixes into the merge commit and re-verifies, pushing nothing. Still red → back to (b); it
        never loops on its own. Green → `state-log.sh <KEY> line "note: merge gate: fixes folded — ask again"`
        (the held gate is withdrawn: the person approved fixing, not pushing new code) and present step 2's
        Merge gate again with the fix diff (`git -C .worktrees/.merge/<KEY> show --stat HEAD` + the hunks) in
        `preview`; `Merge → dev` → `approve merge --next-round`, then `--push --continue`. `--abandon` drops the kept worktree if the user stops — it needs only the
        KEY (works offline and after origin deleted the feature branch). `--continue` never stages
        `node_modules`.
     A second `--push` without `--continue` while a kept worktree exists is refused (exit 3) — the script
     never discards a fix silently.
     Any `--continue` run that does not end in a successful push (parent moved, markers left, push
     rejected, Ctrl-C) keeps the worktree and its fixes.
   - **`5` — DEPS FAILED, nothing verified or pushed, worktree kept.** `node_modules` for the merged tree
     could not be installed (`npm ci` failed or no lock; log `.worktrees/.merge/<KEY>.log.npm`). This is
     an environment problem, not a red tree: present the `merge — deps failed` selector
     (`Виправити npm → --push --continue` · `Стоп — лишити merge worktree` · `Скасувати merge (--abandon)`,
     the `npm ci` error IN the question), fix npm with the user, then re-run `--push --continue`.
   Exit 3/5 leave the held `merge gate` standing (`approve merge` → `ALREADY`), so the retry needs no
   new line; exit 4's fixes go through 4(c) — folded with `--verify --continue`, the gate asked again (the script
   refuses `--push --continue` on a red tree with unfolded fixes); the person's `Скасувати`/`Стоп` pick →
   `… line "note: merge gate: abandoned — <why>"` (it withdraws the held gate). The rebuild after dev advanced
   (`--abandon`, then `--push` with the same flags) writes no note: the approval stands.
   - `--skip-tests` exists as the documented escape hatch (say why in the report); `--verify` (step 1) runs the
     checks with no push (the green worktree is kept and `--push --continue` ships it without re-testing).
   - Parallel sessions: a per-KEY lock makes a second run on the same ticket wait (≤ 15 min); different
     tickets merge concurrently (the deps cache has its own lock), and the slower push is rejected by origin
     (exit 3, dev advanced) — re-run it.
3b. **The e2e review PR** — after exit `0` and only when Q2 said `PR тестів після мержу`: write the body to
   `${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>/e2e-pr.md`, then
   `bash .claude/scripts/e2e/e2e.sh pr <KEY> --title "<KEY>: <subject>" --body-file <that file>` — it refuses
   unless the FE branch is in `origin/dev`, pushes the e2e branch if needed and prints `READY: <url>` (an
   open PR → its url, never a second). The PR targets their `main`; QA reviews and merges it once the
   feature reaches stage — never us. A `REFUSED:` / `ERROR:` line goes into the closing question as `🟠`.
   `Поки що не відкривати` → `… line "note: e2e-pr: later"`; `/dev-close` asks again.
4. **Report + `Далі` + STOP.** New `origin/dev` sha, the feature folded in, and the PR's merged state —
   all printed by the push itself: after the push the script polls GitHub (≤ 30 s, `MERGE_PR_WAIT=<s>`)
   and prints `PR #<n> MERGED <at> <url>` (or `PR #<n> OPEN … ▲ GitHub has not marked it merged after
   30 s` · `PR: unknown — gh: …`), then a ready line `RECORD: merge done: <ISO> · agents:0 · PR #<n> →
   dev <sha>`. No hand `gh pr view`. A later re-check: `merge-to-dev.sh <KEY> --pr-state` (read-only;
   `MERGE_PR_WAIT=60` polls). In the ticket flow write **Зроблено** / **Лишилось** in the `Далі`
   question per `rules/flow-phase-report.md`, and append the RECORD text to `work/<KEY>/state.md` — the gate
   line is already there from step 2:
   ```
   merge done: <ISO> · agents:0 · PR #<n> → dev <sha>
   ```
   (via `bash .claude/scripts/ticket/state-log.sh <KEY> line "<the RECORD text>"`; set `agents:<n>` when an
   implementer fixed the merged tree; `PR #?` — gh could not tell — is replaced by the PR number from
   `state.md`'s `ship done` line.) A PR still `OPEN` after the push goes in the question as `🔵`, it is
   not a failure: the push to dev is the merge.
   Say whether the merged tree was verified green (default) or `--skip-tests` was used, and whether fixes
   were folded into the merge commit (list the files — they are part of what landed on dev), and the e2e
   review PR's url (or why there is none).   ⚠ `merge done` / `merge gate` are the exact tokens `statusline.sh` ranks on (step 6). Prose like
   "merged to dev" in a free-text line does NOT count and is deliberately not matched — several
   historical `state.md` files contain that phrase in unrelated sentences.
   The `Далі` selector: `Закрити → /dev-close` (the session retro, the delta into the living
   capability spec, then `work/<KEY>/` and the worktree removed — one gate) · `Без ретро → /dev-close
   --no-retro` · `Поки що зупинитися`.

## Dev smoke (after the push — os-rebuild step 6)
What QA opens is the deployed dev build, not the merged tree. Contract in `scripts/lib/dev-smoke.sh`'s header.
1. `bash .claude/scripts/ship/merge-to-dev.sh <KEY> --smoke` (plain call, 600 s): waits ≤ 540 s per call for dev to
   serve a `main-*.js` newer than the merge commit; `WAITING:` → the same call again; 15 min after the merge with no
   deploy → `RESULT: SKIPPED (deploy pending)`. No WARP / dev down → `SKIPPED (env: …)`. Never a failure.
   It checks the bundle, the merge's new assets (`curl -sI`) and the hosts FE-IMPACT names, and opens
   `## dev-smoke` in `work/<KEY>/verify.md` (a closed ticket: `.worktrees/.merge/<KEY>.smoke.md`) with one `⏳` row per
   runtime ★ (e2e / manual) and per design-check criterion. Builds and pushes nothing; any merged ticket can run it.
2. `READY:` → ONE `verify` agent, mode `dev-smoke`: the `SMOKE:` line verbatim, the test account of the role, 10 min.
   It resets the service worker and caches, drives the ★ rows on dev, runs `design-check.sh <KEY> --url <dev>` on the
   UI criteria and records through `--smoke-record`.
3. `merge-to-dev.sh <KEY> --smoke-close` → `### Verdict:` + `RESULT: PASS|FAILED|PARTIAL|SKIPPED`. FAILED with a live
   work dir → `fix-list.md` round `from dev-smoke` (`- AC<n> · 🔴 FAILED «<row>» — <observed>`); the `Далі` selector
   leads with it and offers `Виправити → /dev-implement <KEY>` first. PARTIAL (the agent hit its limit) → a `🟠` line.

## Human-approved resolution flags (all land INSIDE the merge commit)
Each one is decided WITH the user at the `merge — conflicts` selector (`Розв'язати разом`) and names
exact paths; anything not listed still stops the run (exit 3). The path lists also take `@<file>`
(newline-separated, `#` comments) for `--take-*` / `--rm`.

| Flag | Settles | Effect in the merge commit |
|---|---|---|
| `--take-feature <path>` | a CONTENT or modify/delete conflict | feature side wholesale (missing on that side → deleted) |
| `--take-dev <path>` | same | dev side wholesale — a main-based sweep meeting a dev that moved on |
| `--resolve <path>=<file>` | a CONTENT / MANIFEST / modify/delete conflict | `<file>` is the final content (a union neither side has) |
| `--rm <path>` | a modify/delete (or content) conflict | the path is deleted — the agreed outcome is «the file goes» |
| `--apply <path>=<file>` | a path that merged CLEANLY but whose auto-union is wrong | `<file>` replaces it (amended into the clean merge / staged before a conflicted one is committed) |

A path in both `--take-dev` and `--take-feature` is refused. The flags BUILD a merge, so they are
refused together with `--continue` — after a red verify, edit the files in the kept worktree instead.
No flag ever writes a commit of its own to dev or touches the feature branch.

## Notes
- Target defaults to `dev`; override with `--dev <branch>` only if the team's integration branch differs.
  `--dev` must name an integration branch (`dev|develop|development|master|staging|stage|release|release_<v>`)
  — `main` or a feature is refused (exit 2), and an integration branch as the SOURCE is refused (exit 3).
- An unreachable origin during KEY resolution exits 2 with `cannot reach origin` — never read it as
  «no branch carries the KEY».
- The `dangerous-actions-blocker` hook forbids *cutting a branch* from dev — this tool does not do that;
  the transient detached worktree is the sanctioned feature→dev merge, and the script's internal git
  commands are not the ad-hoc commands the hook guards against.
- A **dev-side rename** merged this way (main-based feature edits landing on dev's renamed paths) is
  expected and correct; flag it as a post-merge dev-CI watch item in the report per CLAUDE.md.
- **Re-merging the SAME branch is normal, not a smell.** Per ONE BRANCH PER TICKET (CLAUDE.md rule 3),
  a post-merge fix lands as extra commits on the branch that was already merged, so this tool runs on
  it again — the earlier `--no-ff` merge is recorded in dev's history, so the second merge carries only
  the new commits. Never "clean it up" by rebasing the branch onto main or cutting a fresh one; that is
  what turns a trivial re-merge into a conflict on every future run.
