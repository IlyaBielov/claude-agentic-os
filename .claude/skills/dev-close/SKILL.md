---
name: dev-close
description: After the merge (Close, the one step after the six) — checks the PR is merged, archives the round into .claude/history/<KEY>/r<N>/ and tears the ticket's caches down (work dir, worktree, port, local branch). No retro agent, no spec. A gate (keep or clean) only when the ticket goes on; otherwise the pick that launched it is the consent. Idempotent: a re-run finishes only what is left. Invoke explicitly as /dev-close <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<посилання | ISTL-XXXX | istl-xxxx> [що врахувати — додатковий контекст] [--force]"
---

# /dev-close — after the merge: archive · teardown

`/dev-merge` landed the ticket in `dev`. This step snapshots the round (QA tests `dev` AFTER it, and a return is
analyzed from that snapshot) and frees what the ticket no longer needs. Runs in MAIN context;
`rules/flow-phase-report.md` binds. Lessons are not drawn here: a return goes through `/dev-retro`, and the OS
learns from the weekly review (`/dev-retro --stats`), not from a per-ticket session retro.

## 0 — First action and what is left
Input: `rules/flow-phase-report.md` § 6.
`bash .claude/scripts/ticket/state-log.sh <KEY> approve merge --if-pending`.
- No work dir and no worktree → «тікет уже закрито», STOP. No work dir but a worktree → only § 3 (b)–(c).
- A `note: close: cache kept by user` after the last `merge done` → the person kept it once; this run is the
  teardown they now ask for.

**Does the ticket go on?** Yes when a return in `history.sh show <KEY>` with status `open` names THIS round
(`names r<N>`), or a `research` line follows this round's `merge done` (new scope researched on the old work dir).
A return naming an earlier round was that round's, already fixed by this one.

## 1 — Safety: the PR is merged and this round's
Unless `--force`, with § Shell setup of `skills/dev-sweep/SKILL.md` (`FE` / `GHR` / `BRS` — the KEY's branches
under any prefix via `key_branch_re`), in one parallel message:
- per branch `gh pr list -R "$GHR" --head "$BR" --state merged --json number,title,headRefName,mergedAt,headRefOid`.
  Never a bare `--search "<KEY>"` (it false-matches other tickets, and this check licenses `branch -D`). None →
  **STOP**, report the PR state. Its `mergedAt` older than the last `plan done:` → **STOP**: «змержений PR — з
  попереднього раунду; ця дельта ще не в dev». `gh` unavailable → say so, require `--force`.
- the worktree: `git -C <worktree> status --porcelain` empty AND `git -C <worktree> rev-list --count HEAD --not
  --remotes` = 0, or HEAD equals the merged PR's `headRefOid`. Dirty or unpushed → no teardown: report what is
  unsynced and recommend `/dev-push`.

## 1.5 — The P1 cases on deployed dev (before the archive)
QA tests the deployed dev, where every other ticket is too; 3 returns came from that difference
(`rationale/os-2026-11.md` § 8, step 22). Skipped with `--force`, with no `work/<KEY>/qa-cases.md`, or when the last
round of `verify.md` is already `· dev · … deploy` of this merge (a re-run).
- `bash .claude/scripts/close/dev-deployed.sh <KEY> <headRefOid from § 1>` — `SKIP: …` → a `🔵 на dev ще не
  перевірено — <why>` line in § 4's report and go on; `ERROR:` → the same line with the error; `READY: deployed <sha>
  · <ISO> · <url>` → on.
- `bash .claude/scripts/env/dev-access.sh` — `NEEDS-DECISION` → ONE `AskUserQuestion` (`header: "Доступ"`):
  `Увімкнув — перевір ще раз` · `Пропустити перевірку на dev` (→ the `🔵` line, go on). Never a second ask.
- ONE `Agent(verify)`: `Mode: dev. KEY <KEY>, work dir <abs work/<KEY>>, dev FE <url>, deploy <sha>, browser session
  -s=<KEY>-dev, round <count of ## round in verify.md + 1>, logins: <as in /dev-review § 1>. Run the P1 cases whose
  Запис: is нема.` (3–6 min). It appends its round to `verify.md`.
- `state-log.sh <KEY> line "note: close — dev <n PASS>/<m> cases[ · FAILED (код): <TC ids>]"`. A `FAILED (код)` is
  NOT a fix round: § 4's report opens with `🔴 на dev не так: <TC> — <what, in plain words>` so the person tells QA /
  the author first; a ticket that goes on (§ 2) carries it into its research.

## 2 — 🔒 GATE, only when the ticket goes on
ONE `AskUserQuestion`, `header: "Закриття"`: `<KEY> · Тікет іде далі` · why (the open return or the new research) ·
`Що робимо з кешем?` Options: `Лишити кеш → /dev-research <KEY>` (`/dev-plan` when a `research done` already follows
this round's `merge done`; `Рекомендую: повернення — це delta refetch на тому ж порту`) · `Закрити` (restart the
ticket from zero) · `Поки що зупинитися` (records nothing; a re-run asks again).
`Лишити кеш` → `bash .claude/scripts/check/db-ledger.sh <KEY> status` first (open rows named in the report — the
ledger stays in the work dir, the next round still sees them), then `bash .claude/scripts/close/history.sh archive <KEY> --rotate`, then `state-log.sh <KEY> line "note:
close: cache kept — ticket goes on"`, then the launch. `Закрити` → § 3.
The ticket does not go on → no gate, § 3 directly.

## 3 — Teardown, in this order
- **(0) leftovers on dev:** `bash .claude/scripts/check/db-ledger.sh <KEY> status` — open rows are named in the
  closing report (`🟠 лишилось на dev: …`); the ledger is archived with the round, the teardown goes on.
- **(a) archive, then the work dir:** `bash .claude/scripts/close/history.sh archive <KEY>` — plan, QA cases,
  review / verify evidence and every gate decision go to `.claude/history/<KEY>/r<N>/`. Its last line must be
  `ARCHIVED:`, `SKIP:` (a run that never shipped) or `SKIP: … frozen — a return names it`; anything else → STOP
  and report. Then `rm -rf .claude/work/<KEY>/`.
- **(b) worktree:** `bash .claude/scripts/ticket/worktree-teardown.sh <KEY> --merged-head <headRefOid from § 1>` —
  re-checks the precondition (`REFUSED`, nothing touched), then serve + watcher + warm runner · browser session ·
  `git worktree remove` · the `.ports` line · the `.idea/vcs.xml` mapping · the local branch. `NEEDS-DECISION (…)`
  (several branches of the KEY, or one not provably merged) → STOP, list them, let the person pick · `REFUSED:` /
  `ERROR:` → stop and report.
- **(c) bundle baseline:** `bash .claude/scripts/perf/baseline.sh update` — `SKIP` while origin/main has not moved
  since the last one; else one build of origin/main (~1–3 min) that later tickets' measurements compare with.

## 4 — Report
A short report is the step's last text, no selector (nothing is left to launch, `rules/flow-phase-report.md` § 1):
the round archived (`r<N>`), what was removed, the port freed.

## Reliability rules
- Never `rm -rf work/<KEY>/` before `history.sh archive <KEY>` answered `ARCHIVED` / `SKIP`.
- Never tear down uncommitted or unpushed work; several branches of the KEY → STOP, the person picks.
- Never touch `.claude/history/` by hand here.
- A step fails → STOP and report; never retry destructively.
