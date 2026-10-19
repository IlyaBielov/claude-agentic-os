---
name: dev-review
description: Step 6 of 12 — adversarial review of the ticket's diff via the review panel (or a single reviewer on a trivial diff), looping at most 2 rounds behind a human gate. Also usable standalone on any diff scope outside the ticket flow. Read-only; reports findings, fixes nothing. Invoke explicitly as /dev-review; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "[TICKET-KEY] [--staged | --range <a..b>]"
---

# /dev-review — step 6 of 12  🔒 GATE

Inside the ticket flow, follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract,
STOP rule. Standalone (no KEY, or a cwd diff) it just reports.

**Review runs BEFORE Verify** (swapped back 2026-10-15). 9 of 12 rounds looped back from review, and
with Verify first every such loop re-drove the browser on code the review was about to change. Now the
browser drives only code the review let through: a blocking finding costs implement + a delta review,
no verify run. The panel judges the diff against the ticket, the plan and the RED specs, not `verify.md`
— a claim about runtime behavior is something step 8 then checks, never a fact the review may assume.

**Review runs no check** (user, 2026-10-16): no `fe-check.sh` of any kind, no `ng test`, no lint, no
build — not in the main loop before a round, not in a reviewer. The static checks run once, at step 7
(`/dev-check`), on the code this review let through; a type or lint error is never a review finding.

Runs in MAIN context. Spawns the `reviewer` agent (opus, adversarial, read-only) on a
diff scope — writer ≠ certifier: if Claude wrote the code in this session, the review
still goes to the SEPARATE reviewer invocation, never self-reviewed inline.


**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve implement --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise); when the previous phase CHAINED into this one (it reported clean and launched this command itself, no pick), `--clean-chain` instead of `--if-pending` (`rules/phase-report.md § Clean chain`);
3. `bash .claude/scripts/state-log.sh <KEY> begin review`.

Ticket flow only.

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
   Keep its six output lines: `BUNDLE=` · `FILES= LINES= [SKIPPED=]` (one line) · `EXTS=` · `RULES=` · `EVIDENCE=` ·
   `TREE=` (the reviewed code's tree id — it goes into the round header, step 3).
   `SKIPPED=` counts machine-written files (lockfiles, minified, sourcemaps) left out of `diff.patch`;
   `MANIFEST.md` names them and the freshness stamp still covers them.
2. Pick the engine by diff size. **S-lane** (`state.md` has `note: lane S` and no later `lane S dropped`,
   2026-10-16 user): `FILES ≤ 4` and `LINES ≤ 200` on the bundle line → the single `reviewer` below, no
   panel; over either → the panel, and `🔵 S-lane переросла поріг — панель` in the launch question.
   Otherwise:
   - **Non-trivial diff (multiple files / real logic) → the review PANEL** (default). Call it by
     script path — `Workflow({ scriptPath: '.claude/workflows/review-panel.js', args: { bundle: '<the BUNDLE= line from step 1b>', worktree: '<abs repo path>', base: '<base ref>', extensions: '<the EXTS= line>', hasSpecsRed: <true iff it listed specsRed>, hasSpecTamper: <true iff it listed specTamper>, hasScenarios: <true iff it listed scenarios>, capabilitySpec: '<ABS .claude/specs/<capability>/spec.md from the scenarios.md Capability line — pass even if the file does not exist yet>', scope: '<one-line what-changed>', key: '<KEY>' } })`.
     With `key` (a ticket's full round) CodeRabbit is one more finder inside it: its critical / major go to the same
     refuter, a defect both raised is ONE finding tagged `[<dimension>, coderabbit]`, a SKIP / ERROR / INCOMPLETE is a coverage gap.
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
   - **Ticket flow, a full round on the single reviewer (never a fix round — reviews are rate-limited; never
     `--staged` / `--range`) → CodeRabbit too**, beside it (the panel runs it itself): ONE Bash call with `run_in_background: true`:
     `bash <abs ws>/.claude/scripts/coderabbit.sh <KEY>` (2–15 min; writes `work/<KEY>/coderabbit.md`).
     `SKIP:` = not reviewed (one `🟤` line at the gate, never «clean»); `· ORG …` = the free limits applied (one `🟠` line).
2b. **Freshness — after the panel returns, before you present anything.**
   `bash .claude/scripts/review-bundle.sh --check <BUNDLE>`. A bundle is a SNAPSHOT — deliberately,
   so every finder judges byte-identical code. But you share these worktrees with parallel sessions:
   on 2026-09-01 a real `console.log` finding was fixed 55 seconds INTO a run, and the panel still
   reported it as live. `STALE` means the worktree moved under the review — say so in the report,
   and re-bundle + re-run before any finding is treated as actionable.
   A single-reviewer round's CodeRabbit run still going → wait for its notification (its last line, READY / SKIP /
   ERROR) before presenting: a gate shown without it could approve a `critical` it never offered.
   `INCOMPLETE` / `SKIP` / `ERROR` → one `🟠` / `🟤` line, never «clean».
3. Save the report (the panel's `markdown`, or the reviewer's output) to `work/<KEY>/review.md` when the work dir exists — append a `## round N · <ISO> · tree <the TREE= id, all 40 chars> · <engine>` header, keeping history through review rounds (`fix-scope.sh` compares a fix round from review with that tree); otherwise just present it.
4. Present findings ranked, most severe first. Recommend, don't act: fixing is the user's call.
5. **In the ticket flow only — the loop and the gate.** Blocking findings → back to `/dev-implement <KEY>`
   with the specific findings. Both counters — the review-round cap and the fix-round count that goes
   in the launch question — are defined in `rules/phase-report.md` § Loop budget; cite it, do not
   restate a number here.
   **Convergence (same section).** Non-blocking findings are recorded, not
   looped: the gate recommends fixing one only when it is a correctness defect with a user-reachable
   failing input. Review round ≥ 2 reviews the FIX DELTA only (`git diff-tree <prev-tree> <this-tree>`,
   ONE `reviewer`, not the panel): it raises only blocking findings the delta caused; anything else
   goes under `### Noted` and never becomes a fix-list item. **Repro re-check first:** its prompt
   pastes every `failing-input` line of the fix-list round it reviews (older rounds: `repro`), verbatim, and
   asks the reviewer to trace each one through the NEW code before anything else — `### Repro re-check`,
   one line per failing input, starting with its `` `file:line` ``:
   `fixed — <file:line / spec that proves it>` · `still failing — <why>` · `cannot tell — <what is missing>`.
   `still failing` is a blocking finding of this round (same `file:line`, same failing input);
   `cannot tell` is a § 4 dispute at the gate. ISTL-7787 shipped the «type 1920» bug that round 1 had
   named, because round 2 looked only at the delta. Every fix round goes
   `/dev-implement` → `/dev-review` (the fix delta, one reviewer) → `/dev-check` (the one gate run) →
   `/dev-e2e` (re-drive only the scenarios the fix touches, its step 3b) — a fix round from a check or a
   verify FAIL as well: its delta review is one reviewer on the fix, then check, then verify re-drives the
   failing rows. `implement done` closes every later
   round (`rules/state-machine.md`), so no path skips the re-review or the verify run.
   "With the specific findings" means ON DISK: every pick that launches `/dev-implement` first appends a
   round to `work/<KEY>/fix-list.md` (`## round N — from review · <ISO>`), one `- ` item per finding to
   fix — the blocking ones, plus each non-blocking or 🟣 pre-existing one the user chose to fix in a
   dispute answer, that item ending in `(user: <the picked label>)` (`fix-scope.sh` asks again for a round
   of non-blocking items with no such mark — NITS-ONLY) — with severity, `file:line`, the defect and the proposed fix, copied from
   `review.md`. Each item starts with its criterion — `- AC<n> · <severity> <file:line> — …`, the AC of
   the spec-map row whose `Files` cover the finding's file (several → the first in the ticket's order;
   none → `- own ·`) — and the items stand in the ticket's order (`rules/tdd-bdd.md` § The criterion is
   the unit of work). The implementer's fix round is scoped to exactly that list; a new session reads it there.
   **Check the round before anything launches** (0 tokens): `bash .claude/scripts/fix-scope.sh <KEY> --work
   <ws>/.claude/work/<KEY>` — a `NEEDS-DECISION` (a confirmed 🔴 or a failing input dropped, a departure never
   asked, NITS-ONLY) is fixed in the round or asked as a dispute NOW, not after the implementer has run.
   **Failing-input lines — the one fixed form, owned here.** Under each item (🔴 or a non-blocking one the
   user chose to fix) whose `review.md` bullet names a `**failing input:**`, one sub-line, pasted — never
   retyped — from `bash .claude/scripts/fix-scope.sh <KEY> --emit-repros`, which prints exactly
   `  - failing-input \`<file:line exactly as in review.md>\`: <the failing input>`
   (the name keeps it apart from verify's playwright `repro:` lines; rounds written before 2026-10-16 say
   `repro` and are still read). A 🔴 the user settled at this gate without code (`RESOLVED`, declined) gets
   `  - resolved at gate (user: <the picked label>) \`<file:line>\`` instead of an item.
   **A different fix direction is the user's call.** When the fix you intend is not the reviewer's
   `**fix:**` — narrower, another mechanism, or declining part of it (ISTL-7787: «do NOT take it») — it is
   a § 4 dispute at THIS gate (`header: "Фікс"`; the reviewer's fix vs yours, what each changes for the
   user), asked before any fix-list is written; the answer goes under the item as
   `  - departs (user: <the picked label>): <how the fix differs>`. The failing input stays required
   either way. `fix-scope.sh` checks them mechanically at the implement gate: a confirmed 🔴 finding
   missing from the round, a failing input not carried verbatim, a `still failing` re-check line with no
   Blocking twin, a Blocking bullet with no `file:line` anchor, a `departs` line without `(user:` →
   `NEEDS-DECISION`.
   **Clean → no gate** (2026-10-16, user — `rules/phase-report.md § Clean chain`): 0 confirmed blocking
   findings and zero § 4 disputes (none of the dispute sources below: no disputed blocker, no non-blocking
   correctness finding with a failing input, no dead finder, no 🟣 pre-existing finding) → write
   `review done (clean): <ISO> · agents:<n>` and `note: review clean — <n> non-blocking recorded in
   review.md`, then `Skill(dev-check, <KEY>)` in the same turn, no selector. Otherwise:
   🔒 **GATE:** show the round's findings and let the user decide to proceed — the `review` selector
   (`AskUserQuestion`, `rules/phase-report.md § The selector`; blocking/non-blocking counts and the top
   findings one line each IN the question, `review.md` by path). BEFORE that
   `AskUserQuestion` call write `bash .claude/scripts/state-log.sh <KEY> line "review done: <ISO> · agents:<n>"`
   (the status line shows the 🔒 while the user reads). A blocking finding the refuter disputed, a non-blocking
   correctness finding with a user-reachable failing input, a dead finder, or — on a single-reviewer round — a CodeRabbit
   `critical` / `major` the reviewer did not raise at the same `file:line` (unrefuted: `Справжній` → a fix-list item `— CodeRabbit:
   <title> … (user: Справжній)` · `Відкинути`; it never fails the round by itself) is a § 4 dispute question
   first; every other non-blocking finding (style, typing, comments, spec hygiene) is only counted in the
   launch question and recorded in `review.md`. 🟣 pre-existing
   findings (bugs the diff did not cause) are ONE dispute question, `header: "Старі баги"`: `Відкинути` ·
   `Виправити в цьому тікеті`; there is no third way, no follow-up ticket. A dispute answered with a fix
   launches nothing from that call: record the note and re-present the gate with `Виправити →
   /dev-implement` first; dispute labels name no command. Launch options: 0 confirmed blocking →
   `Прийняти → /dev-check` first; blocking > 0 → `Виправити → /dev-implement` first · `Ще один раунд` ·
   `Поки що зупинитися`; «обговорити» = a dispute question or `Other`. Answer: `Прийняти → /dev-check` →
   `bash .claude/scripts/state-log.sh <KEY> approve review` + launch · the loop-backs `Виправити → /dev-implement`
   (note + launch) / `Ще один раунд` → `… line "note: review gate: <option> — <notes>"`, the gate stays 🔒
   (a new round writes a new `review done`) — exactly `rules/phase-report.md § After the answer`
   «Loop-back options».
   If the user instead just runs `/dev-check`, its first action clears it (`approve review --if-pending`).

## Reliability rules
- Reviewer is read-only — it must never edit; if it reports it "fixed" something, treat that as a reviewer bug and say so.
- Zero findings from a large diff is suspicious — say the review may need a second pass with a narrower scope, don't declare victory.
