---
name: dev-best-of-n
description: Best-of-N — 3 independent candidates, scored blind against a rubric frozen before generation, the winner verified and logged. Modes `plan` (a [fork] Decision at the Plan gate) and `fix` (a defect that beat one attempt, with a reproducing spec). Runs only after the user picked «Порівняти 3 варіанти» at a gate. /dev-best-of-n <KEY> plan|fix.
argument-hint: "<TICKET-KEY> plan|fix"
---

# /dev-best-of-n — several candidates instead of one, only where it pays

Runs in MAIN context, inside the phase whose gate offered it; that phase's gate is re-presented
afterwards. Not a board step, writes no `done` line, owns no gate of its own.

**Why it is rare by design.** Most of Best-of-N already runs in every ticket with N = 1: the approved
scenarios are the frozen contract, the RED specs are the executable verifier, writer ≠ reviewer is
the independent check. A second and third candidate add value only where a single attempt is likely
to be WRONG IN A WAY THE VERIFIER CANNOT CATCH LATER — a fork that is expensive to reverse, or a
defect that already beat one attempt. Everywhere else they triple the cost for nothing.

## When to OFFER it — the only two trigger points

The offer is one extra option, `Порівняти 3 варіанти`, on a question the gate asks anyway — never a
question of its own, never on a launch question. If any condition below fails, it is not offered:
the user should see it on roughly one ticket in ten, not every gate.

### `plan` — at the Plan gate, on ONE `### Decisions` entry tagged `[fork]`
The planner tags a Decision `[fork]` (≤ 1 per plan, the riskiest) only when ALL hold:
1. **Architectural**, not cosmetic: where state lives (Signal Store vs component vs URL), the data
   flow or the BE-contract shape, a component boundary (extend a shared component vs build a new
   one), a new dependency.
2. **The alternatives diverge in code** — different files, or a different shape of the same files;
   not a parameter or a name.
3. **Costly to reverse after implement**: it touches shared code with more than one consumer
   (`claude-db.sh uses <symbol>`), or MODIFIES/REMOVES living-spec behavior, or fixes a pattern that
   later tickets will copy.
4. **Scorable**: the draft scenarios already pin the behavior, so candidates can be judged against
   them instead of against taste.

Never `[fork]`: a ticket of ≤ 2 files (fast-mode tickets), copy / SCSS / config, a choice
`research.md`'s `user-context` already settled, a scope edge, a unit-vs-verify route, `measure:`.

### `fix` — after ONE honest attempt failed, with a reproducing spec
Offered only when ALL hold:
1. **An executable verifier exists** — at least one red spec in `specs.red.md` (or a red e2e test)
   that reproduces the defect. No reproducing spec → no objective selector → not offered; the
   right move is a spec first.
2. **One attempt already failed**, at exactly one of these points:
   - `/dev-implement` — the implementer STOPPED: a red spec it could not turn green, cause unknown;
   - `/dev-review` — round 2 ends with a blocking finding still open on the same defect (the
     «cap 2 rounds, escalate» point);
   - `/dev-e2e` — the same criterion FAILS in two consecutive verify rounds.
3. **The cause is not a contract problem.** A wrong spec or a plan gap goes back to the human /
   spec-author (`rules/tdd-bdd.md`), never to three implementers.

At those points the gate's existing «спірне» question about the failure gets the extra option;
when the gate has no such question, add ONE (`header: Варіанти`): what failed twice, the spec that
reproduces it, and the cost line below — options `Порівняти 3 варіанти` · `Звичайний фікс` ·
`Обговорити`.

**Cost line, always in the question:** `Це ~3× токенів кроку <plan|implement> і ~<n> хв.` Never
offer it without the price.

## Protocol (both modes)

### 1 — Freeze the contract BEFORE any candidate exists
Write `## <mode> · <ISO>` into `work/<KEY>/best-of-n.md` with: the question (the `[fork]` Decision,
or the failing spec + what the failed attempt did), scope and exclusions, the mandatory criteria and
the rubric below. Changing it after seeing a candidate voids the selection — re-run instead.

Rubric (weights fixed; mandatory = disqualifies regardless of score):
| Criterion | Weight | Witness |
|---|---|---|
| Required behavior — every approved scenario satisfied | 40 | `plan`: scenario → step mapping · `fix`: the target specs green |
| Safety & scope — inside `plan.md`, no living-spec regression, rules in `.claude/rules/` | 25 | file list vs plan · rule cited |
| Testability — the scenarios certify it as routed | 20 | spec map fits · `fix`: no spec touched |
| Maintainability — reuses existing patterns, smallest surface | 15 | `claude-db.sh` hits · diffstat |

Mandatory: `fix` — target specs green, `tsc` green, no spec weakened vs `specs.red.md`, no file
outside `plan.md` unless the defect demands it (named). `plan` — every approved scenario covered,
no rule violated. Tie-breaker: smaller change surface, then fewer touched shared symbols.

### 2 — Generate 3 independent candidates, in parallel
Same frozen contract to each, nothing about the others. One message, three `Agent` calls.
- **`plan`** — three `planner` agents. Prompt: the frozen section of `best-of-n.md` + the same inputs
  `/dev-plan` step 2 passes (research.md, ticket.md, scout `### Index`, design.md) + `scenarios.md`
  as the fixed contract. Each returns a SKETCH for the fork only: chosen approach, files, steps,
  how each scenario is satisfied, risks — ≤ 40 lines. They may all land on the same answer; that is
  a result, not a failure.
- **`fix`** — `bash .claude/scripts/best-of-n.sh <KEY> create 3` → three candidate worktrees cut from a
  snapshot of the ticket worktree (ticket tree untouched). Three `implementer` agents, each told its
  candidate path as its ONLY working directory (⛔ never `.worktrees/<KEY>`), plus `plan.md` (Brief),
  `scenarios.md`, `specs.red.md`, the failing spec(s) and a one-paragraph account of the failed
  attempt. They must not edit any spec. ⚠ The Brief's `### Index` rows and every other path in those
  inputs point into `.worktrees/<KEY>/` — rewrite that prefix to the candidate's path in the prompt
  itself, so a candidate following a `file:line` row edits its own copy.

### 3 — Verify, outside the generators
- `fix` — per candidate `bash .claude/scripts/best-of-n.sh <KEY> check <id> <spec>…` (tsc + the target
  specs) and `… diff <id>`. The script's verdict, not the implementer's claim, is the witness.
  `ticket=MOVED` (with a `REFUSED:` line) → STOP: something wrote into the ticket tree. Show the
  user `git -C .worktrees/<KEY> status`, apply nothing, and let them decide what to keep.
- `plan` — nothing executes yet; the judge checks each sketch's claims against the code.

### 4 — Score blind
ONE `reviewer` agent (a different model from the generators, fresh context — `fix`: spawn it with
`model: "fable"`, the generators are sonnet; `plan`: its own opus, the generators are fable) receives the candidates
under their opaque ids in shuffled order, the frozen rubric, and the check results — never which
agent wrote what or the generators' reasoning. It scores every candidate on every criterion with a
one-line witness each («a score without a witness is a preference»), disqualifies on mandatory
failures, ranks, and names the tie-breaker if it decided.

### 5 — Select, then act
- Winner = highest passing score. All disqualified → say so; nothing is applied, the gate is
  re-presented with the failure as its dispute.
- Combining parts of candidates creates a NEW candidate: it gets its own id and goes through
  steps 3–4 again.
- `plan` → the planner (the original via `SendMessage` if alive, else fresh) rewrites `plan.md`'s
  Scope / Steps / Decisions with the winning sketch; `scenarios-lint.sh <KEY>`; refresh the Brief.
- `fix` → `bash .claude/scripts/best-of-n.sh <KEY> apply <id>` (REFUSED if the ticket worktree moved:
  re-run on the current tree), then `… clean`. Then the affected specs once more in the ticket
  worktree — the last witness.

### 6 — Proof log
Append to the same `best-of-n.md` section: every candidate id with its per-criterion scores and
witnesses, disqualifications, the winner and why, the commands run and their results. Record
`bash .claude/scripts/state-log.sh <KEY> line "note: <token> gate: Порівняти 3 варіанти — <winner id> <score>/100, <n> disqualified"`
(token = the gate that offered it: `plan` · `implement` · `review` · `verify`).

## Back to the gate
Re-present the gate that offered it, on the updated artifact (`rules/phase-report.md` § 4 «Answers
that change the artifact»). The comparison goes into the gate's question as ≤ 3 lines —
`🟢 3 варіанти, переміг <id> — 84/100, <one-line why>` · `🟠 <id> відсіяно — <mandatory failure>` — and
the full table into the option `preview`. The user approves the winner exactly as any other plan or
diff; the comparison informs the gate, it never replaces it.
