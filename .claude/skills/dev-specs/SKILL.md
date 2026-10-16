---
name: dev-specs
description: Step 4 of 11 — the TDD red step. Spawns the spec-author to write FAILING certification specs from the approved BDD scenarios (unit-routed only), confirms each fails for the right reason, and holds the red-baseline gate only on a dispute (a clean red run chains straight into /dev-implement). No feature code is written here. Invoke explicitly as /dev-specs <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-specs — step 4 of 11  🔒 GATE

Follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.
The TDD red step; `rules/tdd-bdd.md` is authoritative for it.

**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve plan --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise);
3. `bash .claude/scripts/state-log.sh <KEY> begin certify`.

**Preconditions.** `plan gate: approved` must be in `state.md` — no specs before an approved contract.
`node_modules` must be READY in the worktree (step 2's `npm ci --force` is blocking, so it normally
is), because this step RUNS the specs. Not ready → stop and re-run `/dev-workspace <KEY>`, don't spawn.

**Scope.** Covers only the scenarios the plan routed **`unit`** in the spec map. **`verify`**-routed
scenarios (visual/design/responsive/a11y) are NOT unit-specced — they prove out at step 7 (Verify).

**Skip condition.** ZERO `unit` scenarios in the spec map (pure SCSS/copy/config) → after the first
action (the plan approval), mark the step `🟤 skipped` with the reason, write
`bash .claude/scripts/state-log.sh <KEY> line "certify skipped (0 unit scenarios): <ISO>"` (the `: <ISO>`
is mandatory — `line` refuses it without), and end with the ungated `Далі` selector
(`rules/phase-report.md § The selector`): `Далі → /dev-implement` · `Поки що зупинитися`, the skip reason
in the question (`/dev-implement`'s first action then finds `certify` already `skipped` and writes nothing). Verify then IS the certification. Never fake a red spec to fill the step.

## 1 — Spec-author(s)

**Split first.** Group the spec map's `unit` rows by **target spec file**. ≤1 file → ONE spec-author.
≥2 files → one spec-author per file, all spawned **in ONE message** so they run in parallel; cap 4 —
more files are grouped by feature folder until there are ≤4 groups. Each is a DIFFERENT invocation
than the implementer (author ≠ implementer ≠ certifier); parallel authors never share a file.

Pass each spec-author (sonnet):

"Read `work/<KEY>/scenarios.md` + `work/<KEY>/plan.md`. Start from plan.md's `## Brief` (binding rules
+ `### Index` file:line rows) — read exactly the rule files
it names instead of re-matching globs, and jump straight to the cited files. Read the
`user-context` section of `work/<KEY>/research.md` if it has one (the user's standing decisions). Write failing specs for the **`unit`-routed** scenarios only; confirm each
fails for the RIGHT reason (assertion / missing implementation, **not** a compile, import or setup
error — a spec that errors on setup certifies nothing). Wrap each scenario's blocks in
`describe('Scenario: <title verbatim>')` so `fe-check.sh ac <n>` can find them. Write no feature code. `run: yes` — when
every file is written, ONE run, `bash /home/ilya/WebstormProjects/ispeedtolead/.claude/scripts/fe-check.sh <KEY> test <spec.ts>…` with
`timeout: 600000` (no `tsc`: the ng test build type-checks the specs itself), read its log, and re-run only
a file that errored on setup after fixing it — never `run_in_background`, never a `until`/`sleep`/`pgrep` wait loop."

A parallel author's prompt replaces `run: yes` with: "**Your slice:** `<spec file(s)>` ← scenarios `<names>`.
Write ONLY these files — other authors own the rest. **`run: no`** — do not run them: a NEW spec file
makes the ticket's warm test runner restart (~50 s, the Angular builder fixes its entry points at start),
so four authors each running their new files would pay four serialized restarts where one proves the same
thing. I run ALL slices once when you have all returned and send you the log lines of your files; you
re-run only a file of yours that errored on setup, as `fe-check.sh <KEY> test <that file>` — ~5 s once the
runner knows the file." Writing runs in parallel; re-runs read the runner's merged state and need no lock.

**Combined red run (≥2 authors) — their FIRST run, not a confirmation.** After ALL authors return, the
main loop runs ONE `fe-check.sh <KEY> test <spec.ts>…` with every new/changed spec file in the worktree — the
authoritative red run (it also catches a spec that was red alone but collides with a sibling's; the warm
runner restarts once for the new files, ~50 s, and every re-run after it is ~5 s). Read
its log per file: a spec red on an assertion / a missing symbol is done; a spec that errors on setup
(provider, import, TestBed) goes back to ITS author (`SendMessage`, with its log lines), never to a new
one — the author fixes and re-runs just that file, and the combined run repeats only when ≥2 files
came back. Save the authors' outputs, merged in spec-map order, plus the final run's per-spec result as
`specs.red.md`.

Single author → its one run IS the red run; save its output to `specs.red.md` as is. Then freeze the baseline itself, once, after
every author is done:
`bash .claude/scripts/spec-tamper.sh <KEY> snapshot` copies every changed `*.spec.ts` to `work/<KEY>/specs.red/`
(`SNAPSHOT: n spec files`). It also lints the frozen set: a `🔴 … : <path>` line before
`SNAPSHOT: … · lint: n` is a skip/only/todo/x-/f-prefixed block, or a typing scenario driven by ONE
`input` event instead of key by key (ISTL-7787) — each one is a § 4 dispute (`Переписати специ` first),
so a lint hit means the red is not clean. A red that is only «does not compile without the ticket's files»
for a spec of a NEW component / method is expected: when it is a dispute, `Лишити — компіляції достатньо`
comes first; `Переписати специ` only when its assertions could pass with an empty implementation. `specs.red.md` explains the red run; `specs.red/` is what step 5 and step 6
diff against. After `Переписати специ` only the authors whose files change run again; the combined run
and the snapshot always run again.

## 2 — 🔒 GATE only on a dispute

Show `specs.red.md`. The user confirms the specs are RED **for the right reason** and that they
faithfully certify the `unit` scenarios. Put the honest count in the report
(`specs.red.md · <r> red / <g> green`) and say in **Лишилось** how many scenarios are still owed to
step 7 as `verify`-routed.

If a scenario could not become a sound red spec, resolve the contract with the user before implementing
— a scenario that resists a sound unit spec is usually really a `verify` one, so re-route it in
`scenarios.md` rather than forcing a hollow spec.

This baseline is what the reviewer diffs against for **spec-tampering** at step 6, so it must be
recorded before any feature code exists.

**Clean red → no gate** (2026-10-15, user). Nothing to judge when EVERY unit scenario has a spec, every
red spec fails on its assertion (none borderline — failing near setup, an import, a missing provider), the
snapshot printed no `lint:` and no
scenario was re-routed or left without a spec — i.e. zero § 4 disputes (Спірне = a borderline red reason · a re-routed or unspecced scenario). Then write `certify done (clean): <ISO> · agents:<n>` and call `Skill(dev-implement, <KEY>)`
in the same turn, no selector: the plan-gate pick that launched this phase authorized the run through to
code, and `phase-launch-guard.sh` lets the chain through (it reads that `(clean)` line —
`rules/phase-report.md § Clean chain`). `/dev-implement`'s first action writes `certify gate: approved
… · clean-chain` (`--clean-chain`). The red/green count travels in the implement gate's question, or in
its `note: implement clean` line when implement chains on too (`🟢 specs.red.md — r red / g green`).
Any dispute → the gate below, unchanged.

**Recording.** After the
last spec-author returns (and the combined run, ≥2 authors), with a dispute, write `certify done: <ISO> · agents:<n>` (`state-log.sh <KEY> line "…"`) BEFORE the selector, present this gate as the `certify` selector (`AskUserQuestion`, `rules/phase-report.md § The selector`;
the red/green count and `specs.red.md` path in the question, failing reasons summarized; a borderline red reason or an unspecced scenario is a § 4 dispute), options `Затвердити → /dev-implement` · `Переписати специ` · `Перенести сценарій у verify` · `Поки що зупинитися`; record the answer — `Затвердити → /dev-implement` approves and launches in one pick; `certify gate: approved` lands the
same way (token stays `certify` — `statusline.sh` and `phase-times.sh` grep it).
