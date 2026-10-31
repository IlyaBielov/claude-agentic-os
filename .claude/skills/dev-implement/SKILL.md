---
name: dev-implement
description: Step 3 of 6 (Implement) — the approved plan becomes code, criterion by criterion. Runs workflows/implement-flow.js — RED specs once (spec-author), then a fresh implementer per AC until `fe-check ac <n>` is green and the impl-critic finds every step built, then tsc · lint · suite · build — checks the result with scripts and chains straight into /dev-review. No gate. Also runs a fix round from fix-list.md. Invoke explicitly as /dev-implement <KEY>; launch only from the user's selector pick or an auto link (rules/flow-phase-report.md § 2, phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-implement — step 3 of 6 (no gate)

`rules/flow-phase-report.md` binds. Done here is never an agent's word: it is `fe-check`'s verdict in
`work/<KEY>/ac-runs.md` and `check.md`, read by scripts.

**First action:** `state-log.sh <KEY> start` (first phase command for the KEY in this session) ·
`state-log.sh <KEY> approve plan --if-pending` · `state-log.sh <KEY> begin implement`.
**Precondition:** `state-log.sh <KEY> status plan` is `approved`; otherwise present the plan gate again.
A `pending` review round whose `review done` says `FAIL` and no open fix-list round (the person left the
review gate and typed this command) → write that round first, exactly as the review gate's `Виправити`
does (`skills/dev-review/SKILL.md` § 3.5), so the findings are never lost.

**Round type.** The last `## round N` of `work/<KEY>/fix-list.md` without a `closed:` line:
- `from review` or `from push` → a **fix round**: its items are the scope (a stop inside it wrote its items
  under it);
- `from check` (a first round that stopped — stops inside an open round never start one) → a **retry**: the plan's
  `this round` criteria minus those whose last `ac-runs.md` line is PASS on the current tree — except one the
  open round holds a stop item for (`- AC<n> · 🔴 …`: a critic stop comes after its PASS) (a criterion
  without unit rows that HAS plan steps always rides again — its agent confirms from the diff what an earlier
  attempt built; one with no steps never rides, below),
  each stop item riding with its criterion; `foundation` as on a first round when no criterion has passed yet.
Otherwise a **first round**: the plan is the scope.

## 1 — Prepare (absolute paths; the order matters)

1. `bash .claude/scripts/ticket/worktree-setup.sh <KEY>` (plain call, `timeout: 600000`) — on a first round,
   and on a fix round only when `.worktrees/<KEY>` is missing. `READY:` → go on · `NEEDS-DECISION` /
   `REFUSED` / `ERROR:` → STOP and ask. Everything below needs the worktree.
2. One parallel message:
   - `bash .claude/scripts/ticket/freshness.sh <KEY> --fetch` — `dev-conflicts` is settled in the merge commit at
     `/dev-merge` (a `🔵` in the step-4 note); any other `NEEDS-DECISION` → STOP and ask before any code is written;
   - `bash .claude/scripts/ticket/worktree-serve.sh <KEY>` (plain; it detaches) — `NEEDS-DECISION (res-cap)` →
     nothing started, the person picks what to stop at the review gate;
   - `bash .claude/scripts/check/fe-check.sh <KEY> warm` — `🟠 warm runner not started` → `ac <n>` runs cold
     (~55 s a call), one `🔵` line at the review gate;
   - `bash .claude/scripts/check/red-proof.sh <KEY> --mark-base` — the tree as this round found it (`BASE: <tree> (<round>)`),
     before any agent writes; a re-run of the same round keeps the first base. `red-proof.sh --regression` accepts only a
     red run on this code plus test files, else it runs the specs on this tree itself (one cold run);
   - `bash .claude/scripts/env/be-status.sh` — remote `VPN off` → one `🟠` line at the review gate; a ticket the
     person served `--local` with its local backend down → one `🟠` line too (never start it yourself);
   - `NODE_NO_WARNINGS=1 node .claude/scripts/lib/ac-specs.ts <abs work/<KEY>> <abs worktree>` — per
     criterion its spec files; `AC<n>\t!<name>\t<why>` (no spec file) and `AC<n>\t?<path>\t<scenario>`
     (the file exists, no block names the scenario) are unit rows WITHOUT a test; a criterion with no line
     at all has no unit rows.
   - `bash .claude/scripts/plan/scenarios-lint.sh <KEY>` — a `7c` line → the planner spawn of `flow-phase-report.md` § 4 first; other findings are the Plan gate's.
3. `plan.md` says `measure: needed`, first round, no `before` yet → once the serve answered `READY:`,
   `bash .claude/scripts/perf/perf.sh <KEY> before --only <modules>` — on the untouched tree.
   First round only: no `work/<KEY>/specs.red/.meta` and the branch already changed specs → `spec-tamper.sh <KEY>
   snapshot` (on a later round a spec the «Спек застарів» spawn rewrote must stay judged against origin/main).

## 2 — The workflow

```
Workflow({ scriptPath: '<ws>/.claude/workflows/implement-flow.js', args: {
  key, ws: <abs workspace>, worktree: <abs .worktrees/<KEY>>, work: <abs .claude/work/<KEY>>,
  retry: <a retry round>, missing: [<every `!` / `?` ac-specs line, `own` included>],
  serve: 'http://localhost:<port>', foundation: <plan.md has #### Foundation, and a first round or a retry before any criterion passed>,
  frozen: <work/<KEY>/specs.red/.meta exists>, outdated: [<each spec a «Спек застарів» spawn or the workflow's `outdated` rewrote — its `note:`>],
  acs: [{ n, title: <plan's «title»>, units: <has ac-specs lines>,
          red: <a `!` or `?` line for AC n, or a `🔴 red:` item for AC n in the open round (a stopped Red stage, or the
                review gate's «Переписати спек» — the workflow sends those to the spec-author in any round)>,
          // a fix item with a `  - red-spec:` / `  - failing-input` line (or «unit spec» in its text) needs no flag: the
          // workflow sends its test to the spec-author before the fix and returns the criterion in `proof.regression`
          fix: ["- AC2 · 🔴 `src/x.ts:12` — … — fix: …\n  - failing-input `src/x.ts:12`: type 1920", …] }, …] } })
```
`acs` = the plan's `this round` criteria in the plan's order (first round), or only the criteria the
open fix-list round names (fix round); on a retry after a stop, leave out a criterion whose last
`ac-runs.md` line is PASS on the current tree and the open round holds no `- AC<n> · 🔴` item for. On a first round and a retry leave out a criterion the plan gives no
`#### AC<n>` steps and no unit rows (a `check` / e2e ★ over code that already exists: nothing to build,
Review proves it; step 3 counts it done). A fix round keeps every criterion its items name — a FAILED row
of a no-steps criterion is exactly what its implementer must fix. Each fix item is ONE string WITH its indented sub-lines
(`failing-input`, `repro:`, `expect:`, `departs`) — they are what the implementer must cover. `own ·` items
naming a spec go with the first criterion in `acs`; `acs` empty (every criterion already PASS — a retry after a
Check stop on an existing spec) → `ownFix: [<items>]`, one implementer of their own. An `own ·` item naming a failed
tsc / lint / build step (no spec) → `checkFix: [<items>]`: the Check agent fixes it, it runs those steps. It runs
in the background; wait for its notification, never poll.

**Epochs** (`EPOCHS=1` — os-rebuild step 4, `rationale/epochs.md`; `echo "${EPOCHS:-}"` prints `1`, else skip this
paragraph and the old Green path runs unchanged): add `epochs: true` (and `epochPar: 2`; 3 only with RAM to spare —
res-guard's tree cap decides) and on each criterion with a «design-check PASS» `check` row `ui: true`. The workflow then
opens the round's epochs before Red (`lib/epoch.sh begin`), builds in trees on a `wip(epoch n)` base, squashes the base
back into the working tree before After-green and Check, and ends as always. A stop inside the epochs leaves the base
commits for the retry, which goes on from `epochs.md`; a round the person drops instead → `bash
.claude/scripts/lib/epoch.sh <KEY> squash` first (the files stay, only the wip commits go), never a reset by hand.
**The contact sheet** (4.7): when a turn starts while the workflow runs and `work/<KEY>/screens/sheet.pending` exists,
show ONE `AskUserQuestion` (`header: "Дизайн"`, `preview` = the full `file://` path of `screens/sheet.png`, options `Так,
далі` · `Правки: …`) and pass the answer on: `bash .claude/scripts/check/design-check.sh <KEY> --sheet-answer
"<answer>"`. No answer within 15 min → the round goes on; the sheet stays for the review report (the return's `sheet:` line).

**Its return is short** (os-rebuild 3.3): `{ verdict: 'IMPLEMENT: <stage>', file, lines }` — `lines` carry the
criteria's verdicts, `check`, `proof.red` / `proof.regression` and `outdated`; that is what step 3 reads. Any other
field (a criterion's `files` / `evidence` / `stopReason` in full, `red.prove`, `red.regressionLeft`, the Check
agent's `scanAsk`) → `jq '<path>' <file>` (`work/<KEY>/implement.result.json`), never the whole file. `file: null` with
`full` → the save failed and the result is inline, as before. `plan.md` / `scenarios.md` are not read whole here:
the `## Brief` section and the criteria through `lib/criteria.ts` (`ac-status.sh`, `fe-check ac`) carry what this step needs.

## 3 — Check the result with scripts (one parallel message)

Workflow `stage: red | green` → only `ac-status.sh` and `red-proof.sh` (the tree is known red; the gate and
`--prove` would pay a cold suite for nothing — so `--regression` runs with `RED_PROOF_NO_FALLBACK=1`), then
**Stopped**. `stage: check | done` → first `note: outdated spec rewritten: <path>` for each path of its `outdated`, then all of these
(`red-proof.sh --regression` after them, below):

- `bash .claude/scripts/check/ac-status.sh <KEY>` — every criterion of the round that HAS unit rows `✓` on its
  `ac <n>` run; a criterion without unit rows (e2e / check / manual only) is done when its agent returned
  a non-empty `files` or `evidence` list and its critic did not stop it, or when it was left out of `acs` (no steps: nothing to build) — Review proves it in the browser.
- `bash .claude/scripts/check/fe-check.sh <KEY> gate` (plain call, `timeout: 600000`) — the script's own
  verdict on the tree as it stands: every step answers `cached` in seconds when the Check stage left the
  tree as it judged it, and re-runs whatever moved since; it must end `RESULT: PASS`.
- `bash .claude/scripts/check/spec-tamper.sh <KEY> check --prove` (`timeout: 600000`) — its verdicts go to
  Review, whose step 4 settles TAMPERED? · CHANGED · PROVES-NOTHING · PROVES-DEPENDENCY itself: carry its
  last lines into the step-4 note. A `🟠 ADDED` file (tests added to a frozen spec after its freeze — the
  Red stage never ran them red) → `unit-red: tests added outside Red: <file>` on a fix round (its tests are
  the spec-author's), a `spec-tamper:` 🔵 on a first round (an implementer's edge-case spec). The Red stage's
  `regressionLeft` (a regression test it could not write red before the fix) → `unit-red: regression not written: <why>`.
- `bash .claude/scripts/check/red-proof.sh <KEY> <n>…` on the workflow's `proof.red` criteria, and
  `red-proof.sh <KEY> --regression <n>…` on its `proof.regression` (a fix round's regression tests — the
  spec-author wrote them before the fix, so every test they added must have failed on the old code; `UNPROVEN`
  there goes into `unit-red:` like any other) — its OWN plain call AFTER this parallel message, `timeout:
  600000`: its fallback runs the specs on the base tree under the heavy lock the gate and `--prove` hold, and
  an `ERROR` / lock line in it is no verdict — call it once more. `proof.red` already leaves out a
  criterion the review gate sent back to rewrite its spec (its code exists, so its proof is the workflow's
  `red.prove`, verbatim — whichever it is: «🟢 red on an assertion without the feature: <file>» with its «red scenarios
  on origin/main» line, «🟠 passes without the feature: <file>», «🟠 red only because it does not compile …: <file>»,
  and `accept`'s «<file> vs its frozen copy: …» — carry all of those lines into the note's
  `spec-tamper:` field as evidence; Review step 4 settles it) — its guard
  rows (`AC<n> · own`, green from the start) are never held to it, the script reads the spec map —
  each must have failed on a real test before its first PASS; `UNPROVEN` goes into the step-4 note's `unit-red:` field —
  Review step 4 settles it (a spec rewrite on a FAIL round, else accepted with one line).
- `bash .claude/scripts/check/ac-ledger.sh <KEY> unmapped` — a changed runtime file no scenario's `Files` names is
  drift the plan never covered: each one goes into the note; Review step 4 settles it.

**Stopped** — the workflow returned `stage: red | green | check`, threw, a criterion is not done (above),
or the gate is not PASS:
1. the stop items — a Red-stage stop → `- AC<n> · 🔴 red: \`<spec>\` — <setup error | lint hit | unspecced:
   why>` (a retry hands these to the spec-author); a criterion that went red → `- AC<n> · 🔴 <spec or
   file:line> — <failing assertion / why>`; a critic stop (`stopReason` starts `critic:`) → its gap lines verbatim; a tsc / lint / build step or a TIMEOUT with no red spec → `- own · 🔴 <file:line> — <failing step: the
   error>`; an EXISTING spec the change broke (`stillRed`) → `- own · 🔴 \`<spec>\` — <failing assertion>` (its
   implementer may run `test <spec>`) — go UNDER the open fix-list round when there is one (a fix round or a
   retry keeps all its items and its type), else into a new round `## round N — from check · <ISO>` — written by
   the script, never by hand: `fix-list.sh <KEY> round --from check` (no open round), then one `fix-list.sh <KEY>
   add "<item>"` per item and `sub "<line>"` per sub-line;
2. `state-log.sh <KEY> line "note: implement stopped — <stage>: <why>"`;
   **Settle it yourself first — once per `/dev-implement`, no selector** (`rules/flow-phase-report.md` § 3):
   - a mechanical stop — an agent returned nothing, a `TIMEOUT`, a stop the critic's gap lines say one more
     implementer can close → step 2's workflow again on the same round;
   «the same round» keeps its type: `retry: true` only for a `from check` round — a fix round re-runs as a fix
   round (its items, its regression proof, its `accept` freeze);
   `note: implement auto-retry — <why>` first. The retry stops again, or the stop is none of these (a wrong spec
   of the contract, a plan gap, a tool or permission refused, an environment the person owns) → the selector;
3. ONE `AskUserQuestion` selector (`rules/flow-phase-report.md` § 1), `header: "Реалізація"` — what stopped and
   why, in the agent's words. Options: `Повторити → /dev-implement` · `Спек застарів — оновити` (an existing
   spec the ticket legitimately changes: ONE `spec-author` spawn — «rewrite `<spec>` to the new behavior the plan
   names; do NOT run spec-tamper snapshot/accept (the review gate judges its diff against origin/main); append
   nothing to specs.red.md» — then `note: outdated spec rewritten: <worktree-relative src/…spec.ts>` (the workflow's
   `outdated` arg; `snapshot --except` refuses a path that names no changed spec), then this selector again with `Повторити` first) · `Змінити план →
   /dev-plan` · `Поки що зупинитися`; a wrong spec, a broken existing behavior or a plan gap is the
   person's call.

## 4 — Hand on to Review

All green →
1. an open fix-list round (a fix round or a retry): under each `FAILED «…»` item (it cites no file) append
   `  - touched: \`<file>\` …` — the files the workflow changed for it (its agent's `files`) — then `closed:
   implement done <ISO>` under the round, so `fix-scope.sh` reads them as cited and no later command mistakes
   it for open;
2. `state-log.sh <KEY> line "implement done (clean): <ISO> · agents:<n>"`;
3. `state-log.sh <KEY> line "note: implement — <n> AC ✓ · check PASS · <files> files · +<a>/−<d>"`, plus,
   when any is non-empty, `… · scan left: <check.scanAsk> · not fixed: <items> · drift: <notes> ·
   unmapped: <files> · critic: <each AC's critic `notes`, and `AC<n> UNCHECKED` for a dead critic> · spec-tamper: <verdicts> · unit-red: <UNPROVEN AC<n>…> · dev-conflicts: <files>` — the
   Review step 4 settles every field (it asks only what `rules/flow-phase-report.md` § 3 leaves to the person);
4. `Skill(dev-review, <KEY>)` in the same turn, only after the `implement done (clean)` call has returned — never in
   the same parallel message (the guard reads that line) — no selector (`rules/flow-phase-report.md` § 2).

⛔ Never: weaken or `.skip` a spec to go green; write code in the main loop instead of the workflow; hand
on to Review on an agent's word without the step-3 scripts.
