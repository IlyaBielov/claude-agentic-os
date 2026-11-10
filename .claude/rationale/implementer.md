# implementer — why it reads the cases, looks at the screen and walks a hazard table

2026-11-10, `os-implement-2026-11-10.md` (the analysis: 18 rounds after the 2026-11-01 slim + ISTL-7939).

- First review of a NEW feature passed 3 times of 9 (returns and deltas: 9 of 9). One fix → review loop costs
  10–25 min; the implement itself is fast (22 files in 9 min, ISTL-7958).
- 42 defects: 13 were visible on the screen against the mockup or the ticket's text (7796 «2-story» still in the
  list — the plan named the wrong source and nobody opened the page; 7930 the wrong icon; 7921 the badge; 7939 and
  7951 a hint and an error message reworded instead of copied — the exact text was in `qa-cases.md`, which the
  implementer did not read); 13 were hazards of the code just added (a double submit ×2 and a stale proof in 7951,
  a class left on `body` after navigation in 7974, focus ×6 in 7951 / 7958, `@defer` without `@error` in 7958, a
  window breakpoint where the table switches by its container in 7930, a moved scroll container in 7895 r4).
- The hazard rule existed (L-045: a state a round adds is checked for a reset) and lived in `impl-critic`; it left
  with that agent on 2026-11-01. So did L-047 (a fix item with a repro is reproduced in the browser) and L-006 (sweep
  the trigger). They were never disproved — the machinery around them was removed.
- Fix rounds read «only the files they cite»: ISTL-7951 fixed a double submit in signup in round 1 and met the
  same defect in the AutoMatch card in round 4; ISTL-7958 took three rounds for one modal (a fix returned unseen).

What it is NOT: a certifier. `fe-check gate` is the code's verdict, verify's round the screen's; the implementer's
`criteria` and `hazards` are claims the reviewer reads first (`work/<KEY>/implement.md`). The pilot's honesty
measure: a `screen:` proof that verify then fails by code — more than one per ticket means the step does not work.

Not done on purpose: parallel implementers per criterion (criteria share files; the 2026-10 cascade «regressed
after AC<k>»), a critic between implement and review (it reads the reviewer's diff), new states in the planner's
list for re-entrance and leaving mid-action (no ticket answers them — a `❓ стан:` at every gate).

2026-11-10, later the same day (steps 5–6, after the ISTL-0796 sandbox run):
- No workflow. `implement-flow.js` gave a red gate to a FRESH implementer and every fix round to another one — each
  re-read the plan and the code cold (ISTL-7958: three rounds for one modal). Now one agent per ticket, continued by
  `SendMessage`; the main loop runs the gate itself (the haiku transport agent is gone).
- `impl-ledger.sh` — the sandbox report closed a hazard with «не перевірялось» and gave a `screen:` claim without a
  file. A script checks what a script can know (a criterion with no line, a planned file not in the diff, a missing
  screenshot, an unchecked hazard) and the same implementer gets ONE «дороби або поясни». Not checked on purpose:
  whether a ticket text is in the code — the plan's table also lists texts to remove.
- Saving cases are looked at with the response mocked for that method; the real write is verify's (`rules/flow-dev-db.md`).
- Open, to measure on the pilot: how long an agent stays reachable for `SendMessage` between rounds; whether the
  first round on M / L should run on a stronger model (no data).
