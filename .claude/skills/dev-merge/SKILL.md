---
name: dev-merge
description: "Step 6 of 6 (Merge) — land the ticket's approved PR into dev. Merges a FEATURE branch INTO dev (never the reverse). Pre-checks with real git (not GitHub's stale cache), handles dev-side renames, STOPS on any real conflict instead of auto-resolving, and VERIFIES the merged tree (tsc + eslint on the changed files + dev's full unit suite + ng build) before anything is pushed — a red merged tree is fixed IN the merge commit, never by a fix commit on the branch. Invoke explicitly as /dev-merge <KEY|branch>; launch only from the user's selector pick (phase-launch-guard.sh)."
argument-hint: "<посилання | ISTL-XXXX | istl-xxxx | feature-branch> [що врахувати — додатковий контекст] [--verify | --push | --pr-state] [--continue | --abandon] [--take-feature|--take-dev|--rm <path>] [--resolve|--apply <path>=<file>]"
---

# /dev-merge — step 6 of 6 (Merge)  🔒 GATE

A launcher over `.claude/scripts/ship/merge-to-dev.sh`, which does the work; this file keeps the gates. The
contract of every step — the strong rule, the exit codes, the fix-in-the-merge loop, the resolution flags — is in
`skills/dev-merge/procedure.md` (read the section a step names). `rules/flow-phase-report.md` binds in the ticket
flow; standalone (a bare branch, no work dir) skips state.md. Runs in MAIN context. Input: `rules/flow-phase-report.md` § 6.

**The strong rule** (procedure.md § The strong rule): ONLY feature INTO dev — never dev into a feature, never a
rebase onto dev; real git decides conflicts; only the root `package-lock.json` is auto-resolved; a red merged tree
is fixed IN the merge commit (`--continue`), never by a commit on the branch.

**State check** (procedure.md § First action): `bash .claude/scripts/ticket/state-log.sh <KEY> status report-back` — `approved` / `skipped` go on; `pending`, or
`none` / `closed` after a `ship done` → STOP with `AskUserQuestion` `header: "FE-Impact"`: `FE-Impact → /dev-push
<KEY>` · `Мержити без нього` (`line "report-back skipped (merge without it): <ISO>"`) · `Поки що зупинитися` ·
then `state-log.sh <KEY> begin merge`.

**1 — One call, before any gate**, in ONE parallel message (procedure.md § Flow 1 · 1b):
`bash .claude/scripts/ship/merge-to-dev.sh <KEY|branch> --verify` (600 s) ∥ the freeze check — Slack
`slack_read_channel` `C06AM15QW66` (#99-technical), last 24 h, `limit: 30`, `concise`, for a post that stops merges
into dev. Its outcome:
- `🟢 already contained` → report, stop · several branches match → ask which (never auto-pick);
- GREEN, clean or lock-only (exit 0) → step 2;
- exit `4` (red merged tree) → merge-resolver (`SendMessage` when it is still listed, else a new one) fixes the
  kept merge worktree, then `--verify --continue` (procedure.md § Flow 3); `5` (deps) → § Flow 3's npm selector;
- exit `3`, conflicts → ONE `Agent(merge-resolver)` first (procedure.md § Flow 1, conflicts): it decides every
  file from `.worktrees/.merge/<KEY>.conflicts/` and returns `flags:` + `questions:`. Then `--verify` with its flags
  (a question's file left out — still exit 3 on it). Its questions (only what changes what a user sees) and
  `Ребейз автором` (only while no branch commit is in dev) go to the person in the `merge — conflicts` selector with
  `Вирішено сам: <n> файлів — …`; no questions → straight on. Never dev into the feature.
- every `🟠 one component, two sides` line of the run → answered by merge-resolver (same side, `--resolve`, or why
  it fits) and shown at the gate.

**2 — 🔒 GATE** — ONE `AskUserQuestion`: `Merge → dev` · `Стоп, не мержити`, the exact `<feature> <sha> → dev <sha>`
line, the lock note and «merged tree verified green: tsc + lint + test:ci + ng build, <n> specs» in the question;
an active freeze is its first line `🔴 заборона мержу в dev: …` and `Стоп, не мержити` comes first.
`Merge → dev` → `state-log.sh <KEY> approve merge --next-round` BEFORE the push. `Стоп` → `line "note: merge gate:
Стоп — <why>"`, then `merge-to-dev.sh <KEY|branch> --abandon`.

**3 — Push the verified tree:** `bash .claude/scripts/ship/merge-to-dev.sh <KEY|branch> --push --continue`. Exit 3
«origin/dev advanced» → `--abandon`, then `--push` with the same flags (the approval stands); exit 4 / 5 →
procedure.md § Flow 3 (fixes folded with `--verify --continue`, the gate asked again).

**4 — Report + `Далі` + STOP:** the push prints `PR #<n> MERGED …` and `RECORD: merge done: …` →
`state-log.sh <KEY> line "<the RECORD text>"`. The `Далі` selector: `Закрити → /dev-close` · `Поки що зупинитися`. A dev-only lint fix after a pushed merge: `--format-dev` (procedure.md § The
strong rule, last item), behind the same gate.
