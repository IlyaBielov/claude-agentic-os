---
name: dev-check
description: Step 7 of 12 (Checks) — the ONE run per round of tsc · lint · the full unit suite · ng build, after Review and before the e2e Verify. Auto-fixes lint and format, clears scan hits, records the round in work/<KEY>/check.md (the tree /dev-push ships), and chains straight into /dev-e2e when green; red loops back through /dev-implement → a delta review → here. No agents, no e2e. Invoke explicitly as /dev-check <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-check — step 7 of 12 (Checks)  🔒 only on red

Follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.

**Why a step of its own** (user, 2026-10-16, ISTL-7787): the same tsc · lint · suite · build ran at
Implement (2:25), again from the main loop during Review, twice at `/dev-push` (2:02 + 1:00), and a
comment removed at the push gate moved the tree, so the e2e set re-ran there too (10 min). «Запускатися
повинно один раз. Або якщо щось поламалось — фіксити і проходити знову коло.» So the static checks run
HERE, once per round, on reviewed code; red goes round the loop; nothing after this step re-runs them.

**Who runs what — the whole flow.** Implement runs only `fe-check.sh <KEY> ac <n>` (one criterion's unit
specs, the TDD loop). Review runs no check at all. This step runs `gate`. Verify (`/dev-e2e`) runs only
the e2e suite. `/dev-push` runs nothing: `ship-preflight.sh`'s `## check` compares the last
`check.md` round's tree with the tree it ships, and a moved tree comes back here.

**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve review --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise); when the previous phase CHAINED into this one (it reported clean and launched this command itself, no pick), `--clean-chain` instead of `--if-pending` (`rules/phase-report.md § Clean chain`);
3. `bash .claude/scripts/state-log.sh <KEY> begin check`.

Exception to step 2: a `pending` review round whose `review.md` round still has a confirmed blocking
finding is never approved here — STOP and re-present the review gate (its loop-back is `/dev-implement`).

## Steps

1. **Scan first** (~1 s): `bash .claude/scripts/ship-preflight.sh <KEY> --scan-only`. A hit is cleared
   BEFORE the gate, so the one gate run judges the tree that ships:
   - `focus` (`fit` / `.only`) and `key-comment` (the ticket key in a comment — the user's code-style
     rule) → remove the line yourself with Edit, no question;
   - `debug` → remove it, unless the line is plainly intended (an error logger the plan names) — then a
     § 4 dispute `header: "Скан"`: `Прибрати` · `Лишити` · `Обговорити`;
   - `localhost` → a § 4 dispute, same options; `secret` → STOP, show the line, ask before anything else.
   Each removal → `bash .claude/scripts/state-log.sh <KEY> line "note: check — scan removed <file:line>"`.
2. **The gate — ONE plain foreground call** (`timeout: 600000`; never `run_in_background`, never polled):
   `bash .claude/scripts/fe-check.sh <KEY> fix gate && bash .claude/scripts/ac-status.sh <KEY>`.
   `fix` = eslint `--fix` + prettier `--write` on the ticket's files vs `origin/main` AND `origin/dev`
   (CI's base), then tsc → lint → the FULL unit suite, cold → `ng build` in the dev-CI configuration;
   suite and build under the machine-wide heavy lock (`WAITING: heavy lock — <holder>` is that queue, not a
   hang). A step that passed on this tree answers `cached`. The gate appends its round to
   `work/<KEY>/check.md` itself — `## round N · <ISO> · tree <sha> · PASS|FAIL (<steps>)|TIMEOUT (<step>)`,
   one line per step, `- fix rewrote: <files>` — fe-check is its only writer.
   `RESULT: TIMEOUT` → call it once more (passed steps are cached); a second TIMEOUT is a FAIL below.
3. **Green → no gate** (the clean chain, `rules/phase-report.md § Clean chain`): `RESULT: PASS` and no
   open scan dispute → `check done (clean): <ISO> · agents:0`, then
   `note: check clean — tsc ✓ · lint ✓ (fix rewrote <n>) · suite <passed> ✓ · build ✓ · <s> s` (+ the
   `ac-status.sh` `unit за AC` line), then `Skill(dev-e2e, <KEY>)` in the same turn, no selector. The
   push gate later lists it under `Пройшли самі`.
4. **Red → 🔒 GATE.** `bash .claude/scripts/state-log.sh <KEY> line "check done (FAIL, <steps>): <ISO> · agents:0"`
   BEFORE the selector, then the `check` selector (`header: "Лінт і тести"`): the failing steps and their
   first errors IN the question — ≤ 6 lines from the step logs the round names (`file:line — message`,
   a failing spec by its `describe › it` title). Options, recommended first:
   `Виправити → /dev-implement` · `Перевірити ще раз` (a flaky spec or a lock timeout: the gate again,
   passed steps cached) · `Поки що зупинитися`. The launch question says `Раунд виправлень: n`
   (`rules/phase-report.md § Loop budget` — the hard stop after round 5 binds here too).
   `Виправити` → write the fix-list round FIRST: `## round N — from check · <ISO>` in
   `work/<KEY>/fix-list.md`, one item per failure in the ticket's order, each starting with its criterion
   (the spec-map row whose `Files` cover the file, else `own`):
   `- AC<n> · 🔴 <file:line> — <tsc / eslint / build error, or the failing spec and its assertion> — fix: <the minimal change>`.
   Then `state-log.sh <KEY> approve check` (the FAIL is what was judged, as at verify's FAIL gate) and
   launch. The implement gate's `fix-scope.sh` compares that round with `check.md`'s tree.
   `Перевірити ще раз` → `… line "note: check gate: Перевірити ще раз"`, run step 2 again, present again.
5. **The loop.** A fix round from here is the same circle as any other: `/dev-implement` (only the
   fix-list items, closed with `ac <n>`) → `/dev-review` (the fix delta, one reviewer) → `/dev-check` →
   `/dev-e2e` (`ac-ledger.sh` carries every row whose files did not move). `implement done` closes this
   round (`rules/state-machine.md`), so no path skips the re-check.

## Never

- Run e2e here, spawn an agent, or edit code beyond the step-1 scan hits — the lint/format fixes are
  `fe-check`'s own `fix`, a real error goes to the implementer through the fix list.
- Run `gate` anywhere else in the round; a moved tree comes back to this step, never a check «just to be sure».
