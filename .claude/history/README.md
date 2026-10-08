# history/ — what we shipped, what came back, what the system learned

`work/<KEY>/` is a cache that dies at teardown; this is the ledger that outlives it. Tracked in the
Agentic OS repo. The only writer is `scripts/history.sh` (the `retro` agent writes its own retro file).

## The loop

```
ship → merge → /dev-spec-sync ──archive──▶ history/<KEY>/r<N>/
                                              │
QA reopens · a Bug ticket · a DM · a chat ──▶ history.sh return  → returns.md (R<n>, open)
                                              │
                                   /dev-retro <KEY> → retro agent → retro-<n>.md (where it slipped)
                                              │  🔒 the human approves each lesson
                                              ▼
                                   lessons.md (L-<nnn>) + the edited rule / agent / script
                                              │
                    /dev-plan → planner Brief «Уроки» for the ticket's capabilities → plan.md `### Уроки`
```

## Layout

| Path | Written by | What |
|---|---|---|
| `<KEY>/r<N>/` | `history.sh archive` (spec-sync / ticket-close step before `rm -rf work/<KEY>`; `return` for a live work dir) | the round's artifacts: state · ticket as we read it · research · plan · scenarios · specs.red.md · verify · review · fix-list · FE-IMPACT · attachments/INDEX.md |
| `<KEY>/r<N>/round.md` | `history.sh archive` | facts (PR, merge, capabilities, implement / verify / review counts) + every `note: … gate:` decision |
| `<KEY>/returns.md` | `history.sh return` · `mark` | `## R<n> · <date> · <jira\|slack\|dm\|user> · <who> · <open\|retro-n\|not-ours\|dup>` |
| `<KEY>/retro-<n>.md` | the `retro` agent | `## Втеча <n> · <step> · …` — evidence, lesson, the exact change, regression scenario |
| `lessons.md` | `history.sh lessons add\|set` | `## L-<nnn> · <step> · <scope> · <proposed\|applied\|rejected\|retired>` |

A round is one `work/<KEY>/` run that shipped. The same run archived twice replaces itself; a run that
shipped again (a fix pushed from the same work dir) becomes the next round, so the first snapshot stays.

## Steps an escape can belong to

`research` · `plan` · `specs` · `implement` · `verify` · `review` · `merge` · `env` · `not-ours` — the
EARLIEST step where the information existed and a check could have caught it (`agents/retro.md`).

## A lesson's form, cheapest first

`script` (lint / hook — deterministic) › `e2e` › `agent` (one checklist line) › `rule` › `brief` (a
capability trap the planner sees only for tickets in that scope). One lesson per escape, at the level of
the class of bug, and only when it would have caught THIS return. `history.sh stats` flags a `brief`
lesson no plan cited in 60 days as a candidate to retire — rules that never fire are cost, not safety.

## Commands

`history.sh show <KEY>` · `history.sh stats` · `history.sh lessons list` · `/dev-retro <KEY>` ·
`/dev-retro --scan` · `/dev-retro --stats`. Contract: the header of `scripts/history.sh`.
