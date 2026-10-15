---
name: dev-review
description: Step 7 of 11 — adversarial review of the ticket's diff via the review panel (or a single reviewer on a trivial diff), looping at most 2 rounds behind a human gate. Also usable standalone on any diff scope outside the ticket flow. Read-only; reports findings, fixes nothing. Invoke explicitly as /dev-review; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "[TICKET-KEY] [--staged | --range <a..b>]"
---

# /dev-review — step 7 of 11  🔒 GATE

Inside the ticket flow, follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract,
STOP rule. Standalone (no KEY, or a cwd diff) it just reports.

**Review runs AFTER Verify** (swapped 2026-08-31). Runtime evidence exists by the time the panel
looks at the diff, so its findings are grounded instead of speculative — and the strongest check in
the system is the last thing before the push gate. The cost: a blocking finding sends the work back
to step 5 and invalidates the verify run too, so on the re-loop re-run only the verify scenarios the
fix actually touches (`/dev-e2e <KEY>` step 3b maps the changed files to rows), not the whole pass.

Runs in MAIN context. Spawns the `reviewer` agent (opus, adversarial, read-only) on a
diff scope — writer ≠ certifier: if Claude wrote the code in this session, the review
still goes to the SEPARATE reviewer invocation, never self-reviewed inline.


**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve verify --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise);
3. `bash .claude/scripts/state-log.sh <KEY> begin review`.

Ticket flow only. Exception to step 2: a `pending` round whose last `verify done` is `FAIL` is never
approved here — STOP and re-present the verify gate (its loop-back is `/dev-implement`); `verify skipped`
answers `SKIP` and the review proceeds.

## Scope resolution
- `$0` = ticket KEY → review the worktree `.worktrees/<KEY>` diff vs `origin/main`.
- No args → the repo the user is in (cwd): working tree + staged vs `origin/main`.
- `--staged` → staged changes only. `--range a..b` → that commit range.
- Diff too big to paste? Don't paste it — give the reviewer the repo path + base ref and let it run `git diff` itself (it has Bash).

## Steps
1. Resolve scope; `git fetch origin main --quiet` first so the base is fresh. If the diff is empty → report and stop.
1b. **Build the review bundle — ALWAYS, and AGAIN at the start of every review round.** This is the
   deterministic pre-compute the panel reads instead of re-deriving; it costs ~0 tokens (five short
   stdout lines) and is what keeps a review off the 1.2M-token path:
   ```
   bash .claude/scripts/review-bundle.sh <worktree> <base> .claude/work/<KEY>/review-bundle \
     verify=<abs work/<KEY>/verify.md, if it exists> \
     specsRed=<abs work/<KEY>/specs.red.md, if it exists> \
     scenarios=<abs work/<KEY>/scenarios.md, if it exists> \
     specTamper=<abs work/<KEY>/spec-tamper.md, if it exists>
   ```
   Run `bash .claude/scripts/spec-tamper.sh <KEY> check` first, so `spec-tamper.md` describes the tree
   being bundled (it rewrites the file every run).
   No work dir (standalone/cwd mode)? Drop the outdir arg — each run then gets its own fresh
   `mktemp -d` dir under `${TMPDIR:-/tmp}/review-bundle/<repo>.XXXXXX`, so never guess the path: use the
   printed `BUNDLE=` line (every later step — the panel's `bundle` arg, `--check` — takes exactly that).
   It **refuses** an outdir inside the worktree (an untracked bundle there would land in the next diff)
   and refuses a base ref it can't resolve. It rebuilds from scratch every run, so a **round-2 review
   after fixes MUST re-run it** — a stale bundle would review the pre-fix code and green a real bug.
   Keep its five output lines: `BUNDLE=` · `FILES= LINES= [SKIPPED=]` (one line) · `EXTS=` · `RULES=` · `EVIDENCE=`.
   `SKIPPED=` counts machine-written files (lockfiles, minified, sourcemaps) left out of `diff.patch`;
   `MANIFEST.md` names them and the freshness stamp still covers them.
2. Pick the engine by diff size:
   - **Non-trivial diff (multiple files / real logic) → the review PANEL** (default). Call it by
     script path — `Workflow({ scriptPath: '.claude/workflows/review-panel.js', args: { bundle: '<the BUNDLE= line from step 1b>', worktree: '<abs repo path>', base: '<base ref>', extensions: '<the EXTS= line>', hasVerify: <true iff EVIDENCE= listed verify>, hasSpecsRed: <true iff it listed specsRed>, hasSpecTamper: <true iff it listed specTamper>, hasScenarios: <true iff it listed scenarios>, capabilitySpec: '<ABS .claude/specs/<capability>/spec.md from the scenarios.md Capability line — pass even if the file does not exist yet>', scope: '<one-line what-changed>' } })`.
     `bundle` is REQUIRED and the workflow throws without it — that is deliberate: the pre-compute is
     the optimization, so a caller that skips it must be told, not silently charged. Every path arg is
     embedded into a headless agent prompt, so all of them must be ABSOLUTE.
     It fans out one finder per dimension (correctness · rxjs-signals · security · a11y ·
     rules-conformance · ui-parity · spec-quality · spec-tamper · spec-delta — the last two only when
     the bundle carries `specsRed` / `scenarios`), then runs ONE refuter over the **blocking +
     security** findings and returns `{ markdown, blocking, total, unrefuted, refutedCount, preExisting, findings, preExistingFindings }`.
     Reading the result: `blocking` findings were confirmed by an independent refuter; the
     `unrefuted` non-blocking ones were NOT adversarially checked (measured: refuting them cost ~246k
     tokens per refutation for a 12% kill rate), so judge those yourself at the gate. A
     **coverage gap means that dimension is UNREVIEWED, never clean.**
     Invoking it here is the explicit opt-in (this skill instructs the call). It runs headless — you
     present its result; there is no gate INSIDE the workflow.
   - **Trivial diff (a file or two, no real logic) → a single `reviewer`** invocation (cheaper): repo path, base ref, diff scope, and — if `work/<KEY>/` exists — pointers to `ticket.md`/`research.md`/`plan.md` for intent AND to `specs.red.md` + `scenarios.md` so it runs the spec-tamper + delta-conformance checks (`rules/tdd-bdd.md`) itself. When `EVIDENCE=` lists `hexAudit`, hand it `<BUNDLE>/evidence/hexAudit.md` too: a new hex literal that duplicates an existing CSS token is a 🟡 finding (`rules/figma.md` § Tokens). Findings with severity 🔴/🟠/🟡 + file:line + concrete fix.
2b. **Freshness — after the panel returns, before you present anything.**
   `bash .claude/scripts/review-bundle.sh --check <BUNDLE>`. A bundle is a SNAPSHOT — deliberately,
   so every finder judges byte-identical code. But you share these worktrees with parallel sessions:
   on 2026-09-01 a real `console.log` finding was fixed 55 seconds INTO a run, and the panel still
   reported it as live. `STALE` means the worktree moved under the review — say so in the report,
   and re-bundle + re-run before any finding is treated as actionable.
3. Save the report (the panel's `markdown`, or the reviewer's output) to `work/<KEY>/review.md` when the work dir exists (append a `## round N` header — keep history through review rounds); otherwise just present it.
4. Present findings ranked, most severe first. Recommend, don't act: fixing is the user's call.
5. **In the ticket flow only — the loop and the gate.** Blocking findings → back to `/dev-implement <KEY>`
   with the specific findings. Both counters — the review-round cap and the fix-round count that goes
   in the launch question — are defined in `rules/phase-report.md` § Loop budget; cite it, do not
   restate a number here.
   **Convergence (same section).** Non-blocking findings are recorded, not
   looped: the gate recommends fixing one only when it is a correctness defect with a user-reachable
   failing input. Review round ≥ 2 reviews the FIX DELTA only (`git diff-tree <prev-tree> <this-tree>`,
   ONE `reviewer`, not the panel): it raises only blocking findings the delta caused; anything else
   goes under `### Noted` and never becomes a fix-list item. Every fix round goes
   `/dev-implement` → `/dev-e2e` (re-drive only the scenarios the fix touches, step 3b) → `/dev-review`:
   `implement done` closes every later round (`rules/state-machine.md`), so there is no path that skips
   the verify re-run or the re-review, cosmetic fix or not.
   "With the specific findings" means ON DISK: every pick that launches `/dev-implement` first appends a
   round to `work/<KEY>/fix-list.md` (`## round N — from review · <ISO>`), one `- ` item per finding to
   fix — the blocking ones, plus each non-blocking or 🟣 pre-existing one the user chose to fix in a
   dispute answer — with severity, `file:line`, the defect and the proposed fix, copied from
   `review.md`. Each item starts with its criterion — `- AC<n> · <severity> <file:line> — …`, the AC of
   the spec-map row whose `Files` cover the finding's file (several → the first in the ticket's order;
   none → `- own ·`) — and the items stand in the ticket's order (`rules/tdd-bdd.md` § The criterion is
   the unit of work). The implementer's fix round is scoped to exactly that list; a new session reads it there.
   At that escalation — round 2 still has a blocking finding on the SAME defect, and a spec
   reproduces it — the finding's dispute question offers `Порівняти 3 варіанти`
   (`/dev-best-of-n <KEY> fix`, conditions in that skill's § `fix`), instead of a third serial round.
   🔒 **GATE:** show the round's findings alongside the step-6 verify verdict and let the user decide to
   proceed — the `review` selector (`AskUserQuestion`, `rules/phase-report.md § The selector`; blocking/non-blocking counts, the
   top findings one line each and the verify verdict IN the question, `review.md` by path). BEFORE that
   `AskUserQuestion` call write `bash .claude/scripts/state-log.sh <KEY> line "review done: <ISO> · agents:<n>"`
   (the status line shows the 🔒 while the user reads). A blocking finding the refuter disputed, a non-blocking
   one left unfixed, or a dead finder is a § 4 dispute question first. 🟣 pre-existing findings (bugs the
   diff did not cause) are ONE dispute question, `header: "Старі баги"`: `Відкинути` · `Виправити в цьому
   тікеті → /dev-implement`; there is no third way, no follow-up ticket. Answer: `Прийняти → /dev-push --push` →
   `bash .claude/scripts/state-log.sh <KEY> approve review` + launch · the loop-backs `Виправити → /dev-implement`
   (note + launch) / `Ще один раунд` → `… line "note: review gate: <option> — <notes>"`, the gate stays 🔒
   (a new round writes a new `review done`) — exactly `rules/phase-report.md § After the answer`
   «Loop-back options». Options: `rules/phase-report.md § The selector`.
   If the user instead just runs `/dev-push`, its first action clears it (`approve review --if-pending`).
   `▸ Next: /dev-push <KEY> --push` — the launch label carries `--push` because step 8 IS commit + push + PR
   (a bare `/dev-push` commits and stops); `/dev-push`'s own Q2 stays the second confirmation, and
   `phase-launch-guard.sh` refuses a flag the picked label does not name.

## Reliability rules
- Reviewer is read-only — it must never edit; if it reports it "fixed" something, treat that as a reviewer bug and say so.
- Zero findings from a large diff is suspicious — say the review may need a second pass with a narrower scope, don't declare victory.
