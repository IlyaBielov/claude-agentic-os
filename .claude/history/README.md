# history/ — what we shipped, how the work went, what came back, what the system learned

`work/<KEY>/` is a cache that dies at teardown; this is the ledger that outlives it. Tracked in the
Agentic OS repo. The only writer is `scripts/history.sh` (the `retro` agent writes its own retro file).

## The loop

```
ship → merge → /dev-close <KEY> → session-trace.sh → retro agent → retro-<n>.md (kind: session)
                 │  frictions: system · tech · business · decision — the system ones name an OS file
                 │  🔒 the human approves each lesson ───────────────────────────────▶ lessons.md
                 ▼
              /dev-close ──archive──▶ history/<KEY>/r<N>/   (session-trace.md included)
                                              │
QA reopens · a Bug ticket · a DM · a chat ──▶ history.sh return  → returns.md (R<n>, open)
                                              │
                       /dev-retro <KEY> <report> → retro agent → retro-<n>.md (where it slipped)
                                              │  🔒 the human approves each lesson
                                              ▼
                                   lessons.md (L-<nnn>) + the edited rule / agent / script
                                              │
                    /dev-plan → planner Brief «Уроки» for the ticket's capabilities → plan.md `### Уроки`
```

## Layout

| Path | Written by | What |
|---|---|---|
| `<KEY>/r<N>/` | `history.sh archive` (spec-sync / ticket-close step before `rm -rf work/<KEY>`; `return` for a live work dir) | the round's artifacts: state · ticket as we read it · research · plan · scenarios · specs.red.md · verify · review · fix-list · FE-IMPACT · session-trace.md · attachments/INDEX.md |
| `<KEY>/r<N>/round.md` | `history.sh archive` | facts (PR, merge, capabilities, implement / verify / review counts) + every `note: … gate:` decision |
| `<KEY>/returns.md` | `history.sh return` · `mark` | `## R<n> · <date> · <jira\|slack\|dm\|user> · <who> · <open\|retro-n\|not-ours\|dup>` |
| `<KEY>/retro-<n>.md` | the `retro` agent | a return: `## Втеча <n> · <step> · …` — evidence, lesson, the exact change, regression scenario · a session (`kind: session`): `## Тертя <n> · <class> · <OS file \| —> · …` + `- ціна: ~<n> хв` |
| `lessons.md` | `history.sh lessons add\|set` | `## L-<nnn> · <step \| friction class> · <scope> · <proposed\|applied\|rejected\|retired>` |

A round is one `work/<KEY>/` run that shipped. The same run archived twice replaces itself; a run that
shipped again (a fix pushed from the same work dir) becomes the next round, so the first snapshot stays.

## Steps an escape can belong to

`research` · `plan` · `specs` · `implement` · `verify` · `review` · `merge` · `env` · `not-ours` — the
EARLIEST step where the information existed and a check could have caught it (`agents/retro.md`).

## Classes a session friction belongs to

`system` (the Agentic OS itself — a skill, script, hook, agent, rule or gate) · `tech` (codebase, tooling,
environment) · `business` (requirements, design, other teams) · `decision` (a call made during the run
that cost a round) — by ROOT cause (`agents/retro.md` § Session mode). `history.sh stats` → «Де болить
Agentic OS»: the system frictions by file, costliest first, with their tickets.

## A lesson's form, cheapest first

`script` (lint / hook — deterministic) › `e2e` › `skill` (a phase step) › `agent` (one checklist line) › `rule` › `brief` (a
capability trap the planner sees only for tickets in that scope). One lesson per escape, at the level of
the class of bug, and only when it would have caught THIS return. `history.sh stats` flags a `brief`
lesson no plan cited in 60 days as a candidate to retire — rules that never fire are cost, not safety.
A capability-scoped prose lesson is a `brief` by default; `agent` / `rule` edits are for scope `*`. A
lesson's cause (`- причина:` gap · adherence · bug): an `adherence` one (the rule existed and did not fire)
raises salience or becomes a check, never another paragraph; `consolidate` is the lesson that removes text
(`−<n> B`). The rule text in a system file is the imperative only — its story lives in
`.claude/rationale/<file>.md` under the L-id (`agents/retro.md` § Lesson hygiene).

## Commands

`history.sh show <KEY>` · `history.sh stats` · `history.sh lessons list` · `/dev-close <KEY>` (session, after the merge) · `/dev-retro <KEY>` (session, ad hoc) ·
`/dev-retro <KEY> <report>` (return) · `/dev-retro --scan` · `/dev-retro --stats` · `session-trace.sh <KEY>`. Contract: the header of `scripts/history.sh`.
