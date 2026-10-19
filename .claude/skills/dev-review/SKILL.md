---
name: dev-review
description: Step 4 of 6 (Review) — the code review panel (or one reviewer on a small or fix-delta diff) runs in parallel with the browser verify (the verify agent + the ticket's e2e tests); one 🔒 gate judges both. A 🔴 finding or a FAILED row writes a fix-list round and goes back to /dev-implement. Also usable standalone on any diff (`--staged`, `--range`), then it only reports. Invoke explicitly as /dev-review; launch from the user's pick or from /dev-implement's hand-off (phase-launch-guard.sh).
argument-hint: "[TICKET-KEY] [--staged | --range <a..b>]"
---

# /dev-review — step 4 of 6  🔒 GATE

`rules/phase-report.md` binds in the ticket flow. Writer ≠ certifier: the reviewer and the verify agent
are separate invocations from whoever wrote the code. Neither runs tsc, lint or the suite — Implement's
check did (`check.md`). Every path handed to an agent or a workflow is absolute.

**Standalone** (no KEY, `--staged`, `--range a..b`): `review-bundle.sh <repo> <base>` (no outdir — use the
printed `BUNDLE=`), then step 2a on that scope; report the findings ranked, no gate, no state, no `Далі`.

**Precondition first** (before anything is written): an `implement done` line (clean, or an older
flow's plain one) newer than any `implement started`, and `check.md`'s last round `PASS` on the tree as it
stands — else `fe-check.sh <KEY> gate` once (a ticket from the older flow may predate check.md). Not met →
a `Далі` selector offering `→ /dev-implement` and stop.
**Gate re-entry** (checked before `begin`, which would open a new round): the last line that is neither a
`note:` nor `run start:` of
`state.md` is `review done (…)`, `state-log.sh <KEY> status review` is `pending`, `review-bundle.sh --check
<abs work/<KEY>/review-bundle>` says `FRESH` and `verify.md`'s last round has a `### Verdict` that is not
`PARTIAL` → re-run nothing: present step 3.4's selector again from `review.md`'s and `verify.md`'s last rounds.
**First action:** `state-log.sh <KEY> start` (first phase command for the KEY in this session) ·
`state-log.sh <KEY> begin review`. Implement has no gate, so nothing is approved here.

**Round type.**
- **Proof round** — launched by push's `Довести` (the last `note:` line starts `note: ship gate:` and names
  `Довести` — the dispute's note or the launch pick's) and
  the code has not moved since the last review round (`review-bundle.sh --check` → `FRESH`): no code review.
  For each criterion `ac-status.sh <KEY> --ship` names in a `🔴 unproven-headline` line whose ★ is
  e2e / check / accepted manual (a unit ★ is push's `fe-check suite`, not a browser row), write its ★
  scenario title VERBATIM from the spec map (the script's line is shortened) one per line to
  `work/<KEY>/prove.txt` and pass `--drive <abs prove.txt>` to `ac-ledger.sh plan` and `open`; the verify
  agent gets `author: yes` and `final-eligible: yes` for those rows (no code changes in a proof round; each
  row ends `PASS (e2e: <id>)` or FAILED). Then step 3.
- **Fix round** when `review.md` already has a round and the last `fix-list.md` round, `from review` or
  `from push`, is
  `closed: implement done …` after it — the code moved only by those items (a `from check` retry before
  any review is still the first code: a full round).
- **Verify-only round** — launched by `Перевірити ще раз` (the last note `note: review gate: Перевірити ще
  раз`), `verify.md`'s last round `PARTIAL` and the bundle `FRESH`: no code review — `review.md`'s last round
  stands (step 3.2 appends nothing); only the ⏳ rows are driven, by the agent of that round (below). Then step 3.
- Anything else (no review yet, a returning ticket's new plan) → **full round**.

## 1 — Facts

One parallel message:
- `bash .claude/scripts/review-bundle.sh <abs worktree> origin/main <abs ws>/.claude/work/<KEY>/review-bundle
  specsRed=<abs specs.red.md> scenarios=<abs scenarios.md> specTamper=<abs spec-tamper.md>` (each only if
  it exists) — keep its lines: `BUNDLE=` · `FILES= LINES=` · `EXTS=` · `TREE=`.
- `bash .claude/scripts/ac-ledger.sh <KEY> plan` — which runtime rows this round drives (DRIVE), carries
  (CARRY) or skips. `NEEDS-DECISION (round N has no verdict yet …)` → that round's verify agent is
  resumed (`SendMessage`), no new round, no `open`; an agent this session cannot reach (a new session, a
  killed agent) → ONE fresh `verify` agent on the same round: «continue round N of verify.md — its rows stand;
  drive only the rows with no verdict or ⏳, then write `### Verdict`».
- `bash .claude/scripts/be-status.sh` · a fresh serve: `bash .claude/scripts/worktree-stop.sh <KEY>
  --keep-warm && bash .claude/scripts/worktree-serve.sh <KEY>` (a serve that lived through Implement may hold a
  stale bundle — a new folder, ENOSPC — and the browser would judge old code under the new tree) · `bash .claude/scripts/e2e.sh setup <KEY>` (+ `e2e.sh doctor --key <KEY>`
  on round 1: a ✗ on env or hooks is the person's one-time step — say so; until then no authoring).
- Fix round: `bash .claude/scripts/fix-scope.sh <KEY>` — files moved outside the fix list and dropped
  failing inputs become gate disputes.

Then: `bash .claude/scripts/ac-ledger.sh <KEY> open [same flags]` (the round header + carried rows into
`verify.md`). `plan.md` says `measure: needed` → once the serve answers, `perf.sh <KEY> after --only
<modules>` + `perf.sh <KEY> compare`, BEFORE step 2 starts anything (a suite next to it is noise).
From the spec map and the e2e worktree (the ledger does not say): which DRIVE rows already have a test
(`e2e-wait:`) and which `verify·e2e` rows still have none.

## 2 — Review ∥ Verify (one message, everything in the background)

**a. Code review.**
- Full round, `FILES > 4` or `LINES > 200` → the panel:
  `Workflow({ scriptPath: '<ws>/.claude/workflows/review-panel.js', args: { bundle, worktree, base: 'origin/main',
  extensions: <EXTS>, hasSpecsRed, hasSpecTamper, hasScenarios, capabilitySpec: <abs .claude/specs/<cap>/spec.md>,
  ticket: <abs work/<KEY>/ticket.md>, plan: <abs work/<KEY>/plan.md>, key: '<KEY>', scope: '<one line>' } })` (the
  `requirements` finder checks every criterion of the round is implemented). A dead finder = that dimension unreviewed, never clean.
  With `key` CodeRabbit is one more finder inside it: its critical / major go to the same refuter, a defect both
  raised is ONE finding tagged `[<dimension>, coderabbit]`, and a SKIP / ERROR / INCOMPLETE is a coverage gap.
- Small full round, or any fix round → ONE `reviewer`: the repo, `origin/main`, the bundle, and
  `ticket.md` / `plan.md` / `scenarios.md` / `specs.red.md` / `spec-tamper.md`. A fix round names the
  delta `git -C <worktree> diff <prev TREE> <this TREE>` and FIRST traces every `failing-input` line of
  the fix round through the new code (`### Repro re-check`: fixed · still failing · cannot tell); it
  raises only blocking findings the delta caused.
- Small full round of a ticket (the single reviewer — never a fix round, reviews are rate-limited; never
  `--staged` / `--range`) → CodeRabbit beside it, ONE Bash call
  with `run_in_background: true`: `bash <abs ws>/.claude/scripts/coderabbit.sh <KEY>` (2–15 min; writes
  `work/<KEY>/coderabbit.md`). `SKIP:` = not reviewed (one `🟤` line at the gate, never «clean»); `· ORG …` = the free limits applied (one `🟠` line).

**b. Verify** (only when the ledger has DRIVE rows or a `verify·e2e` row has no test), once the restarted
serve answers (`STARTING:` → wait for the port with the Monitor tool, an `until curl -s …` loop):
- the round's e2e run, ONE Bash call with `run_in_background: true`:
  ```bash
  L="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>"; mkdir -p "$L"
  K=<abs ws>/.claude/work/<KEY>/e2e-known-red.txt; KR=(); [ -f "$K" ] && KR=(--known-red "$K")
  { bash <abs ws>/.claude/scripts/e2e.sh run ticket --key <KEY> "${KR[@]}"; echo "ticket rc=$?"; } >"$L/verify-e2e.log" 2>&1
  sed 's/\x1b\[[0-9;]*m//g' "$L/verify-e2e.log" | grep -E '^ticket rc=|^(PASS|FAIL|WAITING)|CACHED|passed|failed|flaky|no ticket tests|nothing planned|✘' | tail -40
  ```
- the `verify` agent, leg 1 (`agents/verify.md` § two legs): the serve URL, the KEY (its
  `playwright-cli -s=<KEY>` session), the abs `verify.md` path, the round number + tree, the DRIVE list
  verbatim, the e2e worktree, `suite: running`, which backends are up, `e2e-wait:`, the `design.md`
  frames when the file exists, and the logins: the main loop reads `.claude/rules/dev-db.md` § How
  verify/testing uses the DB, picks the `ilya-*` account per role the rows need and the values they
  expect, and passes them (the agent never reads credentials files).
- When the suite AND leg 1 have both returned → ONE `SendMessage` to the same agent (leg 2): the run
  summary, `author: yes|no` (yes when a proven `verify·e2e` row has no test and doctor was ✓),
  `red-proof: AC<n>` — the criterion of the map's first e2e ★ (verify defaults to AC1, whose ★ may be a unit
  one), `final-eligible: yes|no` — yes only when the code review of this round has already returned with zero
  🔴 (wait for it before leg 2 when every row passed: the red-proof is spent once, on code that ships).
  A `PARTIAL` leg is resumed, never respawned — unless the agent is unreachable (step 1, the lost-agent case).
  `NEEDS-CONTEXT: serve starting` → wait for the port in the main loop (`Monitor`, an `until curl -s
  http://localhost:<port>` loop), then resume the agent with `SendMessage` «serve is up».
- After leg 2, one parallel message: `e2e.sh lint <KEY>` (a FAIL goes back to the agent) ·
  `e2e.sh status <KEY>` · `ac-status.sh <KEY>` (verify-side findings go back to the agent once). Leg 2
  edited a Page Object or helper → `e2e.sh run own --key <KEY>` once more: its users re-run.
- Its `known-red:` lines are appended to `work/<KEY>/e2e-known-red.txt` — each NEW one is a gate dispute
  (`Відомий червоний` · `Регресія`): a regression filed as known-red is never run again.

Nothing to drive and nothing to author → no agent; the ledger's carried rows stand, and the main loop
writes `### Verdict: PASS (0 driven, <n> carried)` under the round. Except the red-proof: the map has an
e2e ★ and no round of `verify.md` holds a `red-proof:` line yet (round 1 had a 🔴, so it was never
final-eligible) → once this round's code review returned zero 🔴, ONE verify agent runs only the
break-it-confirm-RED (`final-eligible: yes`, `red-proof: AC<n>` as in leg 2, nothing to drive, `suite: none — red-proof only: e2e.sh run
<the ★'s spec file> --key <KEY>`) and appends its line to the round. Still no
`red-proof:` at a PASS gate → a dispute (`Довести зараз` · `Без red-proof`), never silence (a FAIL gate
loops anyway; the proof waits for the round with zero 🔴).

## 3 — 🔒 GATE

1. `bash .claude/scripts/review-bundle.sh --check <BUNDLE>` — `STALE` → re-bundle and re-run the review
   before any finding counts. A single-reviewer round's CodeRabbit run still going → wait for its notification
   (its last line, READY / SKIP / ERROR) before the selector: a gate shown without it could approve a
   `critical` it never offered. `INCOMPLETE` / `SKIP` / `ERROR` → one `🟠` / `🟤` line, never «clean».
2. Append the review to `work/<KEY>/review.md`: `## round N · <ISO> · tree <TREE> · <panel|reviewer>`.
3. `state-log.sh <KEY> line "review done (PASS|FAIL, <n>/<m> runtime): <ISO> · agents:<n>"` — FAIL when a
   row FAILED, a confirmed 🔴 finding is open, a blocker sits under `⚠ Unverified blocking` (the refuter returned no
   verdict — open until fixed or the person rejects it in its dispute), or verify ended `PARTIAL` (⏳ rows never driven are no PASS;
   resume the agent first when you can). `/dev-push` refuses to approve a FAIL round.
4. The selector — ONE `AskUserQuestion` call (`rules/phase-report.md` § 1), `header: "Рев'ю"`. Disputes
   first (≤ 3, the rest named): a blocker the refuter disputed · each blocker under `⚠ Unverified blocking`
   (`Справжній` · `Відкинути`) · a non-blocking correctness finding with a
   user-reachable failing input · a dead finder · 🟣 pre-existing bugs (ONE question: `Відкинути` ·
   `Виправити тут`) · spec-tamper TAMPERED? / CHANGED / PROVES-NOTHING (the hunk in the
   preview; a `PROVES-NOTHING` on a spec `specs.red.md` marks «guard» is expected — one `🔵` line, no dispute; a
   `🟠 ADDED` file is a dispute only as Implement's `unit-red:` field (a fix round), else one `🔵` line) · Implement's leftovers — every non-empty field of its `note: implement —` line (scan left, not fixed,
   drift, unmapped, spec-tamper, unit-red, dev-conflicts; `unit-red: UNPROVEN AC<n>` — the unit spec never
   failed before its PASS; the note's `spec-tamper:` lines for its file go in the `preview`. `Прийняти` is the
   recommendation only when «red scenarios on origin/main» names the criterion's OWN scenario (a red neighbour in the
   file proves nothing for it); «🟠 red only because it does not compile without the ticket's files» → `Прийняти`
   with a note (the behavior cannot be proven on main — another rewrite would end the same); no line at all (round 1:
   a frozen spec is never re-run on main) → `Переписати спек` is.
   A rewrite round's «vs its frozen copy: …» or «vs origin/main: …» line that is not BENIGN is a spec-tamper dispute of its own. Asks `Переписати спек` (a fix-list item `- AC<n> · 🔴 red: \`<spec>\` — UNPROVEN`,
   then `Виправити`) · `Прийняти` (a `note:`)) · a changed existing e2e test (STALE) · an `unplanned:` e2e spec · `authoring stopped` on a ★ row
   (try again, or the person puts the test off) · a carried row verify contradicts · fix-scope's disputes ·
   a fix the main loop would make differently from the reviewer's `**fix:**` · on a single-reviewer round, a
   CodeRabbit `critical` / `major` the reviewer did not raise at the same `file:line` (unrefuted: `Справжній` → a fix-list item `— CodeRabbit: <title> … (user: Справжній)` ·
   `Відкинути`; it never fails the round by itself). Other non-blocking findings — CodeRabbit's `minor` and
   below too — are counted and stay in `review.md` / `coderabbit.md`.
   The launch question: the per-AC table from `ac-status.sh`, blocking / non-blocking counts, the top
   findings one line each, new e2e test ids, the review URL to look at
   (`Подивитися: http://localhost:<port>/<route>`).
   Options: PASS (nothing 🔴, no FAILED row, not PARTIAL) → `Прийняти → /dev-push --push` (its own push
   question stays the second confirmation) · `Виправити → /dev-implement` · `Поки що зупинитися`. FAIL →
   ONLY `Виправити → /dev-implement` · `Поки що зупинитися` — a FAIL is never accepted into a push. A
   PARTIAL with no 🔴 and no FAILED row → `Перевірити ще раз → /dev-review` (a verify-only round: the ⏳ rows)
   · `Поки що зупинитися`. A 🔴 the person rejects in its dispute no longer counts: when nothing else
   fails, write a fresh `review done (PASS, …)` line, then present the gate again with the PASS options.
5. **Answers.**
   - A spec-tamper dispute answered «keep the change» → `bash .claude/scripts/spec-tamper.sh <KEY> accept
     <worktree-relative paths>`, so later rounds compare against the accepted text.
   - The red-proof dispute: `Довести зараз` → `note: review gate: Довести зараз`, ONE verify agent for the
     break-it-confirm-RED alone (as in step 2b's red-proof case), its line appended to the round, then this
     selector again;
     `Без red-proof` → `note: review gate: Без red-proof`, the verdict unchanged.
   - `Прийняти` → `state-log.sh <KEY> approve review` + launch.
   - `Виправити` (a loop-back: it approves nothing) → FIRST the fix-list round in `work/<KEY>/fix-list.md`:
     `## round N — from review · <ISO>`, one item per 🔴 finding, `⚠ Unverified blocking` finding the person did
     not reject, FAILED row, and each finding the person
     chose to fix (that item ending ` (user: <label>)`) — `- AC<n> · <severity> <file:line> — <what is
     wrong> — fix: <how>` (the AC whose spec-map `Files` cover the file, else `own`); a FAILED row as
     `- AC<n> · 🔴 FAILED «<row title>» — <observed vs expected>`; in the ticket's order; under each item its failing input pasted from `fix-scope.sh <KEY> --emit-repros`, a FAILED
     row's `repro:` / `expect:` lines verbatim, a new unit test the fix needs (the finding asks for one, or a unit test can
     pin the bug) as `  - red-spec: <the behavior the test pins>` — the workflow has the spec-author write it red BEFORE
     the fix, never the implementer — and a different fix direction as
     `  - departs (user: <label>): …`. A 🔴 the person rejected at this gate → `  - resolved at gate (user:
     <answer>) \`<file:line>\`` under the round; a failing input they waived → `  - failing-input-waived
     \`<file:line>\` (user: <answer>)` — so `fix-scope.sh` never asks it again. Then `state-log.sh <KEY> line
     "note: review gate: Виправити"`, then `bash .claude/scripts/fix-scope.sh <KEY>` on the round just written:
     `NEEDS-DECISION` (a dropped failing input, a `departs` never asked, a nits-only round) → those disputes now,
     the round amended, before the launch; `READY:` / `SKIP:` → launch.
