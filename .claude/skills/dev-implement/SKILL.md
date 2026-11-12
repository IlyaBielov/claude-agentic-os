---
name: dev-implement
description: Step 3 of 6 (Implement) — the approved plan (or the open fix round) becomes code. Lane S runs in the main loop without a workflow; M / L run ONE implementer agent that keeps its context across the gate fix and the fix rounds (the QA cases first, code, tests, each criterion once on the serve), then impl-ledger.sh checks its report against the plan and fe-check gate judges the tree. Done is fe-check's verdict, never an agent's word. No gate; chains into /dev-review. Invoke explicitly as /dev-implement <link|KEY> [context]; launch only from the user's selector pick or an auto link (rules/flow-phase-report.md § 2, phase-launch-guard.sh).
argument-hint: "<посилання | ISTL-XXXX | istl-xxxx> [що врахувати — додатковий контекст]"
---

# /dev-implement — step 3 of 6 (no gate)

**Input:** `rules/flow-phase-report.md` § 6; the context goes into the implementer's prompt (lane S: you obey it).
**First action:** `state-log.sh <KEY> approve plan --if-pending` · `state-log.sh <KEY> begin implement`.
**Precondition:** `state-log.sh <KEY> status plan` is `approved`; else present the plan gate again (`/dev-plan`).

**Round type:** `bash .claude/scripts/check/fix-list.sh <KEY> open` prints an open round → a **fix round**, its items
are the scope; nothing → a **first round**, the plan is the scope. Lane = the last `plan done … · lane <x>` line;
none (a plan from before 2026-11-01) → S for a fix round whose items cite ≤ 5 files, else M.

## 1 — Prepare (one parallel message)
**Dev access first**, alone, when the round has a screen step (lane M / L, or a template / SCSS / request change):
`bash .claude/scripts/env/dev-access.sh`; `NEEDS-DECISION (…)` → ONE `AskUserQuestion` (`header: "Доступ"`) with the line in plain
  words — what is closed and the one command that opens it — `Увімкнув — перевір ще раз` · `Продовжити без браузера` ·
  `Поки що зупинитися`. «Увімкнув» → the script again: still `NEEDS-DECISION` → the same question with the new line
  (it may now name the expired login instead of WARP), and NO agent that needs the browser starts meanwhile.
`Продовжити без браузера` → the implementer's prompt says `No serve passed: skip the screen step and say so in each
proof`, and the `implement done` note carries `без екрана — dev закритий`.
- a first round: `bash .claude/scripts/plan/plan-cases-diff.sh <KEY>` — the plan may have changed with a gate answer.
  Not `DIFF: 0` → fix the form by a point `Edit` of `plan.md` / `qa-cases.md` as `/dev-plan` § 2 says and run it
  again; still not 0 (a criterion without a step or a case — a scope question) → no code: ONE `AskUserQuestion`
  (`header: "Реалізація"`) with the lines in plain words · `Змінити план → /dev-plan` · `Поки що зупинитися`.
- `bash .claude/scripts/ticket/worktree-setup.sh <KEY>` (`timeout: 600000`) — only when `.worktrees/<KEY>` is
  missing; not `READY:` → STOP and ask.
- `bash .claude/scripts/ticket/freshness.sh <KEY> --fetch` — `dev-conflicts` is `/dev-merge`'s; any other
  `NEEDS-DECISION` → STOP and ask.
- `bash .claude/scripts/ticket/worktree-serve.sh <KEY>` (plain; it detaches).
- the logins the QA cases need, as `/dev-review` § 1 gathers them (`rules/flow-dev-db.md` § How verify/testing uses
  the DB — agents never read a credentials file) — the implementer looks at each criterion once on the serve
  (`agents/implementer.md` § On the screen). A checkout ticket: that look counts as verify for the two-sessions rule.
- a first round: `bash .claude/scripts/index/claude-db.sh precedent --files <KEY>` — what already broke in the files
  the plan's § Кроки names (fix items, blocking findings, FAILED cases, returns from QA on earlier tickets); its
  lines (none on `(0 збігів)`) go into the implementer's prompt (lane S: you read them) before the hazards table;
- `plan.md` says `measure: needed`, first round, no `before` yet → `perf.sh <KEY> before --only <modules>` once the
  serve is `READY:`.

## 2 — Build (no workflow — ONE implementer keeps the ticket's context across every pass)
WHY (2026-11-10, rationale/os-2026-11.md § 4, steps 5–6): the workflow spawned a fresh agent for a red gate and
another for every fix round — each re-read the plan and the code cold, and a transport agent ran the gate. The one
who wrote the code fixes it; the main loop runs the scripts.
- **Lane S** (≤ 5 files, the plan says S) — the main loop builds by `agents/implementer.md` § Order: the
  cases of `qa-cases.md` and the mockups first, the plan's steps (or the fix items), the tests the plan names after the
  code, `fe-check.sh <KEY> fix tsc lint` and `fe-check.sh <KEY> test <specs>`, the hazards table, then — when a
  template, SCSS or a request changed — the ★ case on a fresh serve (≤ 2 cases, `playwright-cli -s=<KEY>`, a saving
  request mocked; a fix round: the item's steps before and after, and the sweep over the ticket's own diff).
- **Lane M / L, a first round** — `Agent({ subagent_type: 'implementer', description: 'implementer <KEY>', prompt })`
  with: the KEY · the worktree and the work dir (absolute) · the person's context (`The person said (binding, newer
  than the plan): …`) · `For your look at the screen: serve http://localhost:<port>, browser session -s=<KEY>,
  logins: <per role>` (none → `No serve passed: skip the screen step and say so in each proof`) · `Read the cases and
  mockups first, build the plan (plan.md § Кроки), then the tests of § Тести, the checks, the hazards table and the
  screen step your instructions name. Return your report in the format of your § Output.` · when § 1 found
  precedents: `У цих файлах уже ламалось (пошук по архіву минулих тікетів — перевір кожен рядок, що стосується
  файла, який ти чіпаєш, і назви його в hazards):` + the lines. It runs in the background;
  wait for its notification.
- **A fix round** — the items are the scope (`This is a FIX round. The items are the scope, in order:` + each item
  of the open round WITH its indented lines). The implementer of this ticket is still listed (`ListAgents` —
  `implementer <KEY>`) → `SendMessage` to IT: it wrote the code and knows why. Not listed (a new session) → items
  citing ≤ 5 files: the main loop fixes them as lane S; more → a new `Agent(implementer)`.
- **Its return is text** in the report format of `agents/implementer.md` § Output. A line `stopReason: …` or no
  report at all → § 4. Else Write it to `work/<KEY>/implement.md` — `## round · <ISO> · tree <tree_id>` then the
  report verbatim (overwritten each round) — and go on.

## 3 — The report against the plan, then the script's verdict
1. `bash .claude/scripts/check/impl-ledger.sh <KEY>` — what the report claims, checked where a script can: a
   criterion of the plan with no line, a `not-done`, a planned file the diff does not touch, a `screen:` proof with
   no file on disk, a hazard «не перевірялось». `GAPS: 0` → go on. Else ONE `SendMessage` to the implementer (lane S:
   you do it): the `▲ implement:` lines + «дороби або поясни — виправ у коді, або напиши в `### Нотатки`, чому це
   не прогалина; поверни звіт повністю». Write the new report over `implement.md`, run the script again: `GAPS`
   strictly fewer than before and > 0 → one more such pass (at most 2 passes); not fewer → stop asking. What is
   still there stays in the report for the reviewer and goes into the `implement done` note (`прогалини: <n>`) — a
   hint, never a stop.
2. `bash .claude/scripts/ship/ship-preflight.sh <KEY> --scan-only` — a hit (debug, focus, key-comment, a secret)
   is fixed now, in the main loop, so it never moves the tree after Review. Then `bash
   .claude/scripts/check/fe-check.sh <KEY> fix` — by the main loop, every round, BEFORE the gate (ISTL-0796: push ran
   `fix`, prettier rewrote a spec, and the tree that shipped was not the tree Review and verify had judged): the gate,
   the review and verify then all judge the formatted tree, and nothing after Review has a reason to move it.
3. `bash .claude/scripts/check/fe-check.sh <KEY> gate` (plain, `timeout: 600000`; `NEEDS-DECISION (lock: …)` or
   `RESULT: TIMEOUT` → once more) — it must end `RESULT: PASS`. Red → ONE `SendMessage` to the implementer (lane S:
   you fix): «fe-check gate is red on the tree you built. Fix the real errors in the ticket's code (never weaken or
   .skip a spec; a spec the plan's change made wrong is rewritten to the new behavior and named in notes). No screen
   step in this pass. Then return your report again.» + the failing lines (the step, the red spec, `file:line`,
   ≤ 30) → its report over `implement.md` → the gate again. Still red with `ERRORS:` strictly fewer than the run
   before → the same pass again (at most 3 passes); red and not fewer (or the 3rd pass still red) → § 4.
   WHY «while it falls» (`rationale/os-2026-11.md` § 8, step 20): a falling count is a repair that works; a flat one
   is a loop — that is the person's call, not another pass.

## 4 — Stopped (a `stopReason`, no report, or the gate still red and its errors not falling)
Write the red as a round: `bash .claude/scripts/check/fix-list.sh <KEY> round --from check` with one
`- fe-check · <step>: <error> — <file:line>` item per failing line on stdin; `state-log.sh <KEY> line "note: implement
stopped — <why>"`. A mechanical stop (the agent returned nothing, a TIMEOUT) → § 2 once more, once (a new agent).
Every other stop (a `stopReason`, the gate still red, the retry stopped again) → ONE `AskUserQuestion`
(`header: "Реалізація"`): what stopped, in plain words · `Повторити → /dev-implement` · `Змінити план → /dev-plan` ·
`Поки що зупинитися`.

## 5 — Hand on to Review
1. An open fix round → `fix-list.sh <KEY> close "implement done"`.
2. `work/<KEY>/implement.md` is the implementer's last report (§ 2–3) — its CLAIMS, the reviewer's first reading.
   Lane S: write it yourself in the same format from what you did. Refresh its header's tree id when a later pass
   moved the tree.
3. `state-log.sh <KEY> line "implement done (clean): <ISO> · agents:<n>"` and `… line "note: implement — <files> files ·
   check PASS[ · не зроблено: <ids>][ · прогалини: <n>][ · notes: <the implementer's notes, one line>]"`.
4. `Skill(dev-review, <KEY>)` in the same turn, only after the `implement done` call returned (the guard reads it).

⛔ Never weaken or `.skip` a spec to go green; never hand on without `check.md`'s PASS on the tree.
