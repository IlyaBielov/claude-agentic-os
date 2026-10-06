---
name: dev-specs
description: Step 4 of 10 — the TDD red step. Spawns the spec-author to write FAILING certification specs from the approved BDD scenarios (unit-routed only), confirms each fails for the right reason, and holds the red-baseline gate. No feature code is written here. Invoke explicitly as /dev-specs <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-specs — step 4 of 10  🔒 GATE

Follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.
The TDD red step; `rules/tdd-bdd.md` is authoritative for it.

**Preconditions.** `plan gate: approved` must be in `state.md` — no specs before an approved contract.
`node_modules` must be READY in the worktree (step 2's `npm ci --force` is blocking, so it normally
is), because this step RUNS the specs. Not ready → stop and re-run `/dev-workspace <KEY>`, don't spawn.

**Scope.** Covers only the scenarios the plan routed **`unit`** in the spec map. **`verify`**-routed
scenarios (visual/design/responsive/a11y) are NOT unit-specced — they prove out at step 6.

**Skip condition.** ZERO `unit` scenarios in the spec map (pure SCSS/copy/config) → after the first
action (the plan approval), mark the step `🟤 skipped` with the reason, write
`bash .claude/scripts/state-log.sh <KEY> line "certify skipped (0 unit scenarios): <ISO>"` (the `: <ISO>`
is mandatory — `line` refuses it without), and point `▸ Next: /dev-implement <KEY>` (its first action
then finds `certify` already `skipped` and writes nothing). Verify then IS the certification. Never fake a red spec to fill the step.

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
error — a spec that errors on setup certifies nothing). Write no feature code. Run every spec / tsc
check as ONE plain Bash call `bash /home/ilya/WebstormProjects/ispeedtolead/.claude/scripts/fe-check.sh <KEY> tsc test <spec.ts>…` with
`timeout: 600000` — never `run_in_background`, never a `until`/`sleep`/`pgrep` wait loop."

A parallel author's prompt adds: "**Your slice:** `<spec file(s)>` ← scenarios `<names>`. Write and
run ONLY these files — other authors own the rest. `fe-check.sh` takes the run lock `<lock>` itself." with
`<lock>` = `${XDG_RUNTIME_DIR:-/tmp}/istl-locks/<KEY>-ng-test.lock` (`mkdir -p` its dir first). Writing
runs in parallel; `ng test` runs are serialized on that lock, because concurrent unit-test builds in one
worktree share its build output and cache.

**Combined red run (≥2 authors).** After ALL authors return, the main loop runs ONE
`fe-check.sh <KEY> test <spec.ts>…` with every new/changed spec file in the worktree — the authoritative red run (it also
catches a spec that was red alone but collides with a sibling's). Save the authors' outputs, merged in
spec-map order, plus that run's per-spec result as `specs.red.md`. A spec that errors on setup in the
combined run goes back to ITS author (`SendMessage`), not to a new one.

Single author → save its output to `specs.red.md` as is. Then freeze the baseline itself, once, after
every author is done:
`bash .claude/scripts/spec-tamper.sh <KEY> snapshot` copies every changed `*.spec.ts` to `work/<KEY>/specs.red/`
(`SNAPSHOT: n spec files`). `specs.red.md` explains the red run; `specs.red/` is what step 5 and step 7
diff against. After `Переписати специ` only the authors whose files change run again; the combined run
and the snapshot always run again.

## 2 — 🔒 GATE

Show `specs.red.md`. The user confirms the specs are RED **for the right reason** and that they
faithfully certify the `unit` scenarios. Put the honest count in the report
(`specs.red.md · <r> red / <g> green`) and say in **Лишилось** how many scenarios are still owed to
step 6 as `verify`-routed.

If a scenario could not become a sound red spec, resolve the contract with the user before implementing
— a scenario that resists a sound unit spec is usually really a `verify` one, so re-route it in
`scenarios.md` rather than forcing a hollow spec.

This baseline is what the reviewer diffs against for **spec-tampering** at step 7, so it must be
recorded before any feature code exists.

**First action.** (a) if no phase command has run for `<KEY>` earlier in this session, `bash .claude/scripts/state-log.sh <KEY> start` (`rules/state-machine.md` § Run-start line); (b) clear the previous gate: `bash .claude/scripts/state-log.sh <KEY> approve plan --if-pending` — running this command IS the user's approval of the plan (step 3) (it appends only while that round is `pending`; `SKIP:` / `SKIPPED` = nothing to clear; `rules/state-machine.md` § The state machine); (c) `bash .claude/scripts/state-log.sh <KEY> begin certify` (the board shows this step in flight; `rules/state-machine.md` § Phase-start line). Then, after the
last spec-author returns (and the combined run, ≥2 authors), write `certify done: <ISO> · agents:<n>` (`state-log.sh <KEY> line "…"`) BEFORE the selector, present this gate as the `certify` selector (`AskUserQuestion`, `rules/phase-report.md § The selector`;
the red/green count and `specs.red.md` path in the question, failing reasons summarized; a borderline red reason or an unspecced scenario is a § 4 dispute), record the answer — `Затвердити → /dev-implement` approves and launches in one pick; `certify gate: approved` lands the
same way (token stays `certify` — `statusline.sh` and `phase-times.sh` grep it).
`▸ Next: /dev-implement <KEY>`
