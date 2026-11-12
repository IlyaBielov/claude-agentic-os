---
name: dev-review
description: Step 4 of 6 (Review) — one reviewer (two lenses on an L ticket, the logic lens read by Codex) in parallel with the verify agent running the QA cases (screen · request · DB) on the ticket's serve. FAIL only on a code defect (a blocking finding with a repro, or a QA case failed because of the code); data and environment are notes. A FAIL writes a fix round (at most 2 per plan) and goes back to /dev-implement by itself; a PASS goes on to /dev-push. Standalone (`--staged`, `--range`) it only reports. Invoke explicitly as /dev-review; launch from the user's pick or /dev-implement's hand-off (phase-launch-guard.sh).
argument-hint: "[посилання | ISTL-XXXX | istl-xxxx] [що врахувати — додатковий контекст] [--staged | --range <a..b>]"
---

# /dev-review — step 4 of 6  🔒 only when the person must decide

`rules/flow-phase-report.md` binds. Writer ≠ certifier: the reviewer and the verify agent never wrote this code.

**Standalone** (`--staged`, `--range a..b`, no KEY): ONE `reviewer` agent on that diff; report its findings ranked,
no gate, no state.

**Precondition:** an `implement done` line newer than any `implement started`, and `check.md`'s last round PASS on
the tree (else `fe-check.sh <KEY> gate` once; still red → a `Далі` selector `→ /dev-implement`).
**Re-entry:** the last phase line is `review gate: auto-fix …` → `Виправити → /dev-implement` selector, nothing re-run.
The last phase line is `review done (…)` with the review gate `pending` and NO `note: review gate: …` line after it
→ hold § 3 again from `review.md` / `verify.md`, nothing re-run. A `note: review gate: Перевірити ще раз` after it is
the person's re-check → a new round (go on below).
**Input:** `rules/flow-phase-report.md` § 6; the context goes to `review-flow.js` as `note`.
**First action:** `state-log.sh <KEY> begin review`.

## 1 — Facts
**Dev access first**, alone, before the serve restart and any agent: `bash .claude/scripts/env/dev-access.sh`;
`NEEDS-DECISION (…)` → ONE `AskUserQuestion` (`header: "Доступ"`) with the line in plain
  words — what is closed and the one command that opens it — `Увімкнув — перевір ще раз` · `Продовжити без браузера` ·
  `Поки що зупинитися`. «Увімкнув» → the script again: still `NEEDS-DECISION` → the same question with the new line
  (it may now name the expired login instead of WARP), and NO agent that needs the browser starts meanwhile.
`Продовжити без браузера` → the workflow gets `browser: false`: the reviewer only, verify and design-check are not
spawned, the round is **PARTIAL**
(«код переглянуто, у браузері не перевірено — dev закритий») and goes to § 3's selector; never a round of BLOCKED cases.
Then, alone: no `work/<KEY>/qa-cases.md` (a ticket planned before 2026-11-01) → ONE `qa-cases` agent (its prompt: the
KEY, the work dir, the lane, «write the cases»; on a fix round also «a fix round: only the behavior these items
change, 1–4 cases» + the items of `fix-list.md`'s last round verbatim; and always «every `Запис:` line is `нема` —
these cases never passed the plan gate, so verify mocks every save») — verify has nothing to run without it. Then
one parallel message:
- the tree: `bash -c '. .claude/scripts/lib/ws.sh && tree_id <abs .worktrees/<KEY>>'`; the round number N = the
  count of `## round` in `review.md` + 1 (not `verify.md`: a round without the browser writes nothing there);
- the round type: a **fix round** when the last `## ` section of `fix-list.md` is a `## round` closed `implement
  done` (a `## plan` after it means a new plan — a full round), `review.md` has a round, and that round's tree is
  not the current tree — then `prevTree` = that tree, and `cases` = the round's `- TC<n>` ids + the last verify round's NOT-RUN when
  every item is one, else `all`. A re-check after PARTIAL (`note: review gate: Перевірити ще раз`) or a
  `prevTree` equal to the current tree → a **full round** (`fix: false`, `cases: all`). `/dev-push` sent the ticket
  back because a file moved after a round with no fix round open (`review.md`'s last round's tree ≠ the current tree,
  `fix-list.sh <KEY> open` prints nothing) → the reviewer reads only that delta (`fix: true`, `prevTree` = that
  tree), verify runs `cases: all` again — what ships is what was verified;
- a fresh serve: `worktree-stop.sh <KEY> --keep-warm && worktree-serve.sh <KEY>`; `be-status.sh`;
- the logins the cases need (`rules/flow-dev-db.md` § How verify/testing uses the DB — the agents never read a
  credentials file);
- `bash .claude/scripts/check/db-ledger.sh <KEY> status` and `… <KEY> others` — rows left open by an earlier round
  («прибери спершу: W<k> …») and the accounts another ticket is writing with («цим акаунтом зараз пише інша сесія —
  мок: <account>») go to the workflow as `ledger` (verify's prompt);
- a full round: `bash .claude/scripts/index/claude-db.sh precedent --files <KEY>` — what already broke in the plan's
  files on earlier tickets; its lines (none on `(0 збігів)`) are the workflow's `precedents` (the reviewer's prompt);
- `plan.md` says `measure: needed` → `perf.sh <KEY> after --only <modules>` + `perf.sh <KEY> compare` before § 2.

## 2 — The round
```
Workflow({ scriptPath: '<ws>/.claude/workflows/review-flow.js', args: {
  key, ws, tree, serve: 'http://localhost:<port>', session: '<KEY>', logins, round: N, lane,
  fix: <bool>, prevTree, cases: 'all' | '<TC ids>', design: <work/<KEY>/design/shots.json exists>,
  note: <the person's context, § Input>, ledger: <the two ledger lines of § 1, or null>,
  precedents: <the --files lines | null>, browser: <false only after «Продовжити без браузера»> } })
```
It returns `REVIEW-ROUND: PASS | FAIL | PARTIAL`, the fix `items`, `reviewMd` and ≤ 10 lines; the verify agent has
already appended its round to `verify.md`. On a full round of an L ticket the logic lens is read by Codex
(`scripts/codex/codex-run.sh <KEY> review-logic`, through the workflow — never by hand), with the Claude reviewer on
that same lens when Codex gives no answer; `reviewMd`'s heading says which (`logic — codex` | `logic — claude (codex:
<why>)`), `codex` / `codexItems` come back too. No answer from Codex is never a question to the person.

**2.5 — Write the round (the main loop, never a transport agent; files, never a heredoc of agent text):**
- Write `reviewMd` verbatim to `work/<KEY>/.round/review-r<N>.md`, then `cat <that file> >> <abs work/<KEY>/review.md>`.
- `codexItems` is a number → `bash .claude/scripts/codex/codex-run.sh <KEY> check review-logic <codexItems>`:
  `MISMATCH: …` → a `🟠 відповідь Codex дійшла неповною — пункти у work/<KEY>/.round/codex-review-logic-r<N>.json` line
  in the launch question (read the findings from that file before writing the round); `OK` → nothing.
- `bash .claude/scripts/check/impl-ledger.sh <KEY> --verdicts` (any verdict; no `implement.md` or `verify.md` → `CLAIMS: 0 false`):
  `CLAIMS: <n> false` is the `· claims:<n>` of § 3's `review done` line. On FAIL each `▲ claim: <id> — ти заявив
  screen: TC<k>; …` line goes under its `- TC<k> · код — …` item as a continuation `  - <the line without ▲ claim:>`
  — the implementer learns its proof was wrong (`rationale/os-2026-11.md` § 8, step 18).
- FAIL → Write the `items` (one per line, verbatim) to `work/<KEY>/.round/items-r<N>.txt`, then
  `bash .claude/scripts/check/fix-list.sh <KEY> round --from review < <that file>`. Its last line decides:
  `WROTE:` → FAIL · `REFUSED: cap …` → **CAP** (a third round, or `not falling` — every case of the last round failed again; the person's) · any other `REFUSED:` / `ERROR:` →
  **PARTIAL**, the line shown at the gate (a round that was not written must never loop back to Implement).

## 3 — After it
First `bash .claude/scripts/check/db-ledger.sh <KEY> status` — the script's word on what verify left on dev, not
the agent's: `LEDGER: <n> open` with n > 0 turns a PASS into **PARTIAL** (`лишилось на dev: <the rows>`); a FAIL
stays a FAIL — its note (`auto review-fix "<n> items · лишилось на dev: W<k>"`) says so, and the fix round's
verify cleans up first.
`state-log.sh <KEY> line "review done (PASS|FAIL|PARTIAL|CAP, <n PASS>/<m cases> cases): <ISO> · agents:<n> · claims:<n>"`.
- **PASS** → print the launch question as plain text, `state-log.sh <KEY> auto review "PASS"`, then `Skill(dev-push,
  <KEY> --push)` (push asks before anything leaves the machine).
- **FAIL** (§ 2.5 wrote the round: `fix-list.sh <KEY> open` prints it) → `state-log.sh <KEY> auto review-fix "<n>
  items"`, then `Skill(dev-implement, <KEY>)`. A REFUSED → ONE `AskUserQuestion` with only `Виправити →
  /dev-implement` (the round is already written — no new one) · `Поки що зупинитися`; a FAIL is never accepted.
- **PARTIAL** (a reviewer died, verify blocked, a P1 case not run) or **CAP** (a third fix round) → ONE
  `AskUserQuestion`, `header: "Рев'ю"`: what was checked, what not and why, the items in plain words.
  PARTIAL → `Перевірити ще раз → /dev-review` · `Прийняти → /dev-push --push` · `Поки що зупинитися`.
  CAP → `Виправити ще раз → /dev-implement` (then `fix-list.sh <KEY> round --from review --person` with the
  workflow's `items` on stdin) · `Прийняти як є → /dev-push --push` · `Поки що зупинитися`.
  Answers per `rules/flow-phase-report.md` § 2 (`Прийняти` → `state-log.sh <KEY> approve review` + launch — the
  person's approval after a PARTIAL / CAP round is what lets `/dev-push` ship it; `ship-preflight.sh` reads it).

BLOCKED cases (data, environment) and the reviewer's notes are shown as `🔵` lines at push — never a fix item. A
`BLOCKED (середовище: BE — …)` from a real write (the BE refused or stored something the ticket does not say) is a
finding about the BE: a `🟠` line at push with the request and the answer, ready to send to the BE's author.
