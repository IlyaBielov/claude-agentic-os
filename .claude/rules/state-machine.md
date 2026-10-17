---
paths:
  - ".claude/scripts/state-log.sh"
  - ".claude/scripts/lib/state-machine.awk"
  - ".claude/scripts/statusline.sh"
  - ".claude/scripts/phase-times.sh"
  - ".claude/work/**/state.md"
---

# `state.md` grammar + the state machine

Moved out of the resident `rules/phase-report.md` (2026-10-05): `state-log.sh` enforces this grammar
mechanically, so every session paying ~2k tokens for it bought nothing. Loads when the state scripts
or a `state.md` are touched; phase skills cite it by section for the line they write.

## `work/<KEY>/state.md` — the AUTHORITATIVE grammar

APPEND-ONLY phase log, one line per event, NO comments, local ISO-8601 timestamps WITH seconds
(`2026-07-08T16:52:55+03:00`), written only by `state-log.sh` (which refuses any other form). The
session-handoff hook shows the last phase line (or a newer `note: … NEXT: …`); `statusline.sh`,
`state-log.sh` and `phase-times.sh` read the tokens; the resume rule trusts a phase's cached work only
if its round is `approved` (gated) or its `done` exists (ungated) — § The state machine.

**Run-start line** — `bash .claude/scripts/state-log.sh <KEY> start`, written by `/dev-research` at the
start of a run AND as the very first action of any other phase command that is the first one run for
that KEY in this session (a resumed session entering at `/dev-implement` writes it too). EXACTLY this
bare form, no phase word in it (the statusline ranks lines by grepping phase words, so a token here
would fake the phase); it anchors phase-duration math and marks resume boundaries so idle time is never
counted as work (`phase-times.sh` also flags any gap > 8 h as idle, the net for a missed one):
```
run start: <ISO>
```

**Phase-start line** — `bash .claude/scripts/state-log.sh <KEY> begin <token>`, the first action of every
phase command (after its `start` and its `approve <prev> --if-pending`). The board — status line and the
`dev-hud` pane — shows that step as the one in flight until its `done` / `skipped`; it has no round
effect, and a repeat while it is already the last phase line appends nothing:
```
<token> started: <ISO>
```

**Per-phase line** — one per completed phase, in order; `agents:<n>` = subagent/workflow spawns that
phase (cheap cost telemetry):
```
<token> done: <ISO> · agents:<n>
```
Tokens are FROZEN and machine-read — display labels moved, tokens did not:
`research · analyze · workspace · plan · certify · implement · review · check · verify · ship · report-back · merge · retro`
(board order — review runs before verify since 2026-10-15, the static checks between them since 2026-10-16;
the order is what a loop-back closes)
- `certify` → the "Specs" step (`/dev-specs`) · `ship` → "Commit & PR" (`/dev-push`) ·
  `report-back` → "FE-Impact" (`/dev-impact`) · `analyze` → logged by `/dev-plan`'s scout pre-pass;
  the board (status line, `dev-hud` pane) shows it as Plan in flight, never 🔒 · `merge` → step 11 (`/dev-merge`, added 2026-08-31).
  · `check` → step 7, "Checks" (`/dev-check`, added 2026-10-16): the ONE tsc · lint · suite · build run per round. Write EXACTLY
  `merge done:` / `merge gate:` — loose prose like "merged to dev" is deliberately unmatched. · `retro` →
  step 12 (`/dev-retro`, the session retro, added 2026-10-12); a return retro (`/dev-retro <KEY> <report>`)
  writes only `note:` lines, never the token.

Variants:
```
research done: <ISO> · agents:<n>[ · captions:<n>]        # captions:<n> only when jira-captions ran (its report's count)
research done (no gate): <ISO> · agents:<n>[ · captions:<n>]   # no signal → no gate shown; the round is `ungated`, nothing waits
certify skipped (<reason>): <ISO>                          # zero unit-routed scenarios — e.g. (0 unit scenarios)
certify done (clean): <ISO> · agents:<n>                   # zero disputes: /dev-specs chains into /dev-implement (phase-launch-guard reads it)
implement done (clean): <ISO> · agents:<n>                 # the clean chain (phase-report.md § Clean chain) → /dev-review
review done (clean): <ISO> · agents:<n>                    # → /dev-check
check done (clean): <ISO> · agents:0                       # fe-check gate green → /dev-e2e
check done (FAIL, <steps>): <ISO> · agents:0               # before the check selector; never clean
verify done (PASS, n/m runtime, clean): <ISO> · agents:<n> # → /dev-push --push; a FAIL is never clean
<token> gate: approved <ISO> · clean-chain                 # approve <token> --clean-chain, the chained phase's first action
verify done (PASS|FAIL, <n>/<m> runtime): <ISO> · agents:<n>   # written BEFORE the selector, PASS and FAIL alike
verify skipped (<reason>): <ISO>                           # all-unit ticket skipping runtime verify for cause (🟠)
ship done: <ISO> · agents:<n> · PR #<n>                    # PR number REQUIRED — the status line reads it here
report-back skipped (<reason>): <ISO>                      # (no team impact) · (upload declined)
merge done: <ISO> · agents:<n> · PR #<n> → dev <sha>       # after the push; the sha is the new origin/dev
retro done: <ISO> · agents:<n>                             # before the selector; the retro file is history/<KEY>/retro-<n>.md
retro skipped (<reason>): <ISO>                            # (declined) from /dev-merge's `Без ретро` · (no transcripts)
```
A `skipped` line ends that round with no gate: the status line shows 🟤, `approve` answers `SKIPPED`.

**Note line** — free text, never a phase, gate or PR signal; the gate-answer notes (§ After the answer)
and `/dev-exit`'s resume line, which MUST carry the next action:
```
note: <token> gate: <option label> — <notes>
note: <status> · NEXT: <command>                           # /dev-exit; the only place `NEXT` may appear
```

**Gate line** — appended when a human 🔒 gate is cleared (gated: research-conditional, plan, certify, check,
implement, review, verify, ship, report-back, merge, retro):
```
<token> gate: approved <ISO>
```

**Merge-back marker** — appended by `/dev-spec-sync` once the delta is folded into the living spec
(makes re-sync idempotent; the sweep skips a ticket that has it):
```
spec-sync done: <ISO>
```

## The state machine — one rule per phase (state-log.sh = statusline.sh = phase-times.sh)

Round semantics are ONE program, `scripts/lib/state-machine.awk`, run by both `state-log.sh`
(`approve` / `status`) and `statusline.sh` (the 🔒), so the status line and a resume cannot disagree:
- `<t> done…` opens a round of `t`; `<t> gate: approved` pairs with the open, unpaired round;
  `<t> skipped (…)` ends the round with no gate.
- `research done (no gate)` opens a research round with nothing to approve (status `ungated`): no 🔒,
  and `/dev-workspace`'s `approve research --if-pending` SKIPs — a gate nobody saw is never recorded.
- **ship / merge only:** the human approves BEFORE the outward action, so their gate line normally
  PRECEDES the round's `done`; such a gate is *held* and pairs with the next `done`. Any other token's
  gate with no open round is stray (`approve` refuses it).
- A `done` / `skipped` of a board phase (plan … retro) closes every LATER token's round (a loop-back
  voids what came after it); research / analyze / workspace re-runs are refreshes and close nothing.
- `state-log.sh <KEY> status` → per token `none · pending · approved · held · skipped · ungated · closed`;
  🔒 on the status line = the last token line is a `done` whose round is `pending`.

| # | Token | `done` (or `skipped`) is written | `approve` is written |
|---|---|---|---|
| 1 | `research` | end of the run, before the (conditional) selector · no signal → `research done (no gate)`, no gate | on the answer, only when a gate was presented · a no-gate round is never approved (`--if-pending` → SKIP) |
| 2 | `workspace` | after `READY:` | never (ungated) |
| – | `analyze` | after `/dev-plan`'s scout pre-pass | never (ungated) |
| 3 | `plan` | before the selector | on the answer · else `--if-pending` by `/dev-specs`, or by `/dev-implement` on a 0-unit plan |
| 4 | `certify` | before the selector · 0 unit scenarios → `certify skipped (0 unit scenarios): <ISO>`, written by whichever of `/dev-specs` / `/dev-implement` runs first, right after the plan approval · zero disputes → `certify done (clean)`, no selector | on the answer · else `--if-pending` by `/dev-implement` · the clean chain: `--clean-chain` |
| 5 | `implement` | before the selector · zero disputes → `implement done (clean)`, no selector | on the answer · else `--if-pending` by `/dev-review` · the clean chain: `--clean-chain` |
| 6 | `review` | before the selector · 0 blocking, zero disputes → `review done (clean)`, no selector | on the answer · else `--if-pending` by `/dev-check` (not while a confirmed blocking finding is open) · the clean chain: `--clean-chain` |
| 7 | `check` | green → `check done (clean)`, no selector · red → `check done (FAIL, <steps>)` before the selector | `Виправити → /dev-implement` (the FAIL is what was judged) · else `--if-pending` by `/dev-e2e` · green: `--clean-chain` by `/dev-e2e` |
| 8 | `verify` | `verify done (PASS\|FAIL, n/m runtime)` before the selector, both verdicts · or `verify skipped (<reason>)` | on `Прийняти → /dev-push --push` (PASS) · `Виправити → /dev-implement` (FAIL); other options → note · else `--if-pending` by `/dev-push`, PASS only · a clean PASS (`… runtime, clean)`, no selector): `--clean-chain` by `/dev-push` |
| 9 | `ship` | AFTER push + PR (`· PR #n`) | right after the Push + PR answer, BEFORE the push (gate precedes done) — `approve <token> --next-round`, so a later round gets its own gate and a stray duplicate approve stays `ALREADY`; commit-only writes neither · the `Докази` loop-back (an unproven ★, `ship-preflight.sh` `## ac`): the dispute answer → `note: ship gate: Докази — <answer>`, then a separate `Докази` launch call `Довести → /dev-e2e` (`→ /dev-implement` for a red / absent unit run) — it approves nothing, ship stays 🔒, and the re-driven verify round's `done` closes the ship round |
| 10 | `report-back` | before the selector · or `report-back skipped (no team impact\|upload declined)` | on `Завантажити в Jira`, before the upload · else `--if-pending` by `/dev-merge` |
| 11 | `merge` | AFTER the verified push (`· PR #n → dev <sha>`) | right after the `Merge → dev` answer, BEFORE the push (gate precedes done) — `approve <token> --next-round`, so a later round gets its own gate and a stray duplicate approve stays `ALREADY` |
| 12 | `retro` | after the `retro` agent, before the selector · or `retro skipped (declined)` by `/dev-merge`'s `Без ретро → /dev-spec-sync` | on `Записати …` · else `--if-pending` by `/dev-spec-sync` |

`spec-sync done: <ISO>` follows the retro, outside the 12.

**Resuming:** there is no `--from=` flag — run that step's command. Every step is an entry point and
re-presents its own gate if the `gate: approved` line is missing:
`1 /dev-research · 2 /dev-workspace · 3 /dev-plan · 4 /dev-specs · 5 /dev-implement · 6 /dev-review ·
7 /dev-check · 8 /dev-e2e · 9 /dev-push · 10 /dev-impact · 11 /dev-merge · 12 /dev-retro`.

Example of a real file (follows the table exactly; the second `run start` is a resumed session):
```
run start: 2026-07-08T16:38:00+03:00
research done: 2026-07-08T16:40:02+03:00 · agents:0
workspace done: 2026-07-08T16:45:30+03:00 · agents:0
analyze done: 2026-07-08T16:47:11+03:00 · agents:1
plan done: 2026-07-08T16:52:55+03:00 · agents:1
plan gate: approved 2026-07-08T17:01:12+03:00
certify done: 2026-07-08T17:20:44+03:00 · agents:1
certify gate: approved 2026-07-08T17:25:00+03:00
implement done: 2026-07-08T18:03:19+03:00 · agents:1
implement gate: approved 2026-07-08T18:05:00+03:00
review done: 2026-07-08T18:16:51+03:00 · agents:7
review gate: approved 2026-07-08T18:20:00+03:00
check started: 2026-07-08T18:20:10+03:00
check done (clean): 2026-07-08T18:23:05+03:00 · agents:0
check gate: approved 2026-07-08T18:23:20+03:00 · clean-chain
verify done (PASS, 3/3 runtime): 2026-07-08T18:48:10+03:00 · agents:1
verify gate: approved 2026-07-08T19:02:00+03:00
ship gate: approved 2026-07-08T19:12:40+03:00
ship done: 2026-07-08T19:15:33+03:00 · agents:1 · PR #673
report-back done: 2026-07-08T19:24:10+03:00 · agents:0
report-back gate: approved 2026-07-08T19:26:30+03:00
note: CI pending on PR #673 · NEXT: /dev-merge ISTL-1234
run start: 2026-07-09T10:00:00+03:00
merge gate: approved 2026-07-09T10:02:00+03:00
merge done: 2026-07-09T10:04:12+03:00 · agents:0 · PR #673 → dev 4f2c9e1
retro started: 2026-07-09T10:05:00+03:00
retro done: 2026-07-09T10:11:30+03:00 · agents:1
retro gate: approved 2026-07-09T10:14:02+03:00
spec-sync done: 2026-07-10T09:30:00+03:00
```
