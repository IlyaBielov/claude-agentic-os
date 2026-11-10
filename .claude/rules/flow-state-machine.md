---
paths:
  - ".claude/scripts/ticket/state-log.sh"
  - ".claude/scripts/lib/state-machine.awk"
  - ".claude/scripts/env/statusline.sh"
  - ".claude/scripts/ticket/phase-times.sh"
  - ".claude/work/**/state.md"
---

# `state.md` grammar + the state machine

`work/<KEY>/state.md` is an append-only phase log, one line per event, local ISO-8601 with seconds,
written only by `bash .claude/scripts/ticket/state-log.sh` (it refuses any other form; `hooks/path-guard.sh`
refuses every other writer). `board.sh` (the cockpit), `statusline.sh` (this session's ticket row), `phase-times.sh`
and the session-handoff hook read it.

## Lines

```
run start: <ISO>                                     # older tickets only (before 2026-11-04); nothing writes it now
<token> started: <ISO>                               # state-log.sh <KEY> begin <token> — every phase's first action
<token> done: <ISO> · agents:<n>                     # state-log.sh <KEY> line "…" — before the selector
<token> gate: approved <ISO>                         # state-log.sh <KEY> approve <token> — only on the person's answer
<token> gate: approved <ISO> · auto — <why>          # state-log.sh <KEY> auto review — a PASS round (phase-report § 2)
review gate: auto-fix <ISO> — <why>                  # state-log.sh <KEY> auto review-fix — a FAIL looped back unasked (≤ 2 in a row without the person's answer, within the lane's time ceiling; fix-list.sh caps 2 fix rounds per plan)
<token> skipped (<reason>): <ISO>
note: <free text>                                    # never a phase, gate or PR signal
note: <status> · NEXT: <command>                     # /dev-exit's resume line
```

Tokens the six steps write:

| Step | Token | `done` | Gate |
|---|---|---|---|
| 1 `/dev-research` | `research` | end of the run · `research done (no gate): …` when nothing needs the person | conditional |
| 2 `/dev-plan` | `plan` | `plan done: <ISO> · agents:<n> · lane <S\|M\|L>` before the selector | 🔒 always |
| 3 `/dev-implement` | `implement` | `implement done (clean): <ISO> · agents:<n>` — always clean: done is fe-check's verdict, and the line lets `phase-launch-guard.sh` pass the chain into Review | — |
| 4 `/dev-review` | `review` | `review done (PASS\|FAIL\|PARTIAL\|CAP, <n PASS>/<m cases> cases): <ISO> · agents:<n>` | auto on PASS / FAIL · 🔒 on PARTIAL / CAP |
| 5 `/dev-push` | `ship` · `report-back` | `ship done: … · PR #<n>` after the push · `report-back done` / `report-back skipped (<reason>)` | 🔒 (ship: before the push) |
| 6 `/dev-merge` | `merge` | `merge done: … · PR #<n> → dev <sha>` after the push | 🔒 (before the push) |
| – `/dev-close` | — | `note: close: …` lines only | 🔒 keep-or-clean only when the ticket goes on |

`retro` is `/dev-retro`'s gate token. Legacy tokens (`analyze` `workspace` `certify` `check` `verify`) and the old `spec-sync done` line stay valid so older files parse; no
step writes them any more.

## The state machine — `scripts/lib/state-machine.awk`

One program, run by `state-log.sh` (`approve` / `status`), `board.sh` (the cockpit's 🔒) and `statusline.sh` (the 🔒
of this session's ticket row), so the board
and a resume never disagree:
- `<t> done…` opens a round; `<t> gate: approved` pairs with the open round; `skipped` ends it with no gate;
  `review gate: auto-fix` closes the review round (a FAIL looped back unasked — the next step is `/dev-implement`).
- ship / merge: the person approves BEFORE the outward action, so the gate is *held* and pairs with the
  next `done` (`approve <t> --next-round`).
- A `done` of a board phase closes every later token's round — a loop-back voids what came after it.
- `status` per token: `none · pending · approved · held · skipped · ungated · closed`; 🔒 in the cockpit and on
  the status line = the last token line is a gated `done` whose round is `pending`.

**Resuming:** run the step's command. A gated step whose `gate: approved` is missing presents its gate
again; an artifact on disk is not a cleared gate.
