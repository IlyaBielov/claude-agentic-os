#!/usr/bin/env bash
# history.sh — the ticket ledger: what we shipped, what came back, what the system learned from it.
#
# WHY. `/dev-close` deletes `work/<KEY>/` right after the merge into dev — the exact moment QA starts
# testing. Without a snapshot, a ticket QA bounces has no plan, no scenarios, no verify/review evidence and
# no gate decisions left to ask «where did we miss it?». `.claude/history/` is that snapshot plus the
# return log, the retros and the lessons; it is tracked in the Agentic OS repo (work/ is not). Format and
# the loop it serves: `.claude/history/README.md`. Logic lives in history.py; this is the front door.
#
# Usage:
#   history.sh archive <KEY> [--any] [--rotate]  snapshot work/<KEY>/ → history/<KEY>/r<N>/ (+ round.md). Only a
#                                         shipped run (a `ship done:` line) unless --any. Re-archiving the
#                                         same run replaces its round; a run that shipped again → a new round.
#                                         --rotate (cache kept, ticket goes on): then MOVES every other file of
#                                         work/<KEY>/, ledgers too, → r<N>/.work/; state/ticket/research/git.md
#                                         and attachments/ stay.
#   history.sh show <KEY> [--brief]       rounds · returns · retros (--brief: one `history:` line)
#   history.sh show <KEY> --json [--cap c]…  the same as one JSON object for a machine reader (no live reader
#                                         pane): rounds · returns · retros · the applied `brief` lessons of the
#                                         ticket's capabilities (--cap, else work/<KEY>/scenarios.md, else the
#                                         latest round's; none known → only `*` lessons)
#   history.sh return <KEY> --source jira|slack|dm|user --text "<one line>" [--by <name>] [--at <ISO>]
#                          [--link <url>] file a return (dedup by link). Archives a live shipped work dir
#                                         first, so the snapshot of what SHIPPED precedes the fix round.
#   history.sh mark <KEY> <R1[,R2]> <open|retro-<n>|not-ours|dup>
#   history.sh next-retro <KEY>           the path the next retro file goes to (return and session retros share it)
#   history.sh candidates [--days 45]     shipped tickets a bug report could belong to (live work/ + history)
#   history.sh scan-jira [--days 45] [--key K] their Jira comments after our ship + Bug tickets naming them
#                                         + human reviews / comments on our PR after the ship (gh api)
#                                         (reads through jira/jira-get.sh; 🔴 = a bug word, 🟡 = any other comment)
#   history.sh lessons add --class <c> --scope <cap|glob|*> --from "<KEY> retro-<n>" --lesson "<one line>"
#                          --change "<kind> · `<file>` — what changed" [--status proposed|applied] [--cause gap|adherence|bug]
#                          <kind> = script|hook|e2e|skill|agent|rule|brief|consolidate (consolidate: add « · −<n> B»)
#                          <c> = an escape step (research … env) or a session friction (system|tech|business|decision)
#   history.sh lessons set <L-nnn> <proposed|applied|rejected|retired> [--change "<kind> · `<file>` — what"]
#   history.sh lessons list [--status s] [--cap c]…   ·   history.sh lessons brief [--cap c]…
#   history.sh stats                      return rate · escapes by step · session-retro frictions by class and
#                                         the Agentic OS files they point at (system class, costliest first) ·
#                                         lessons and how often each fired · the loop-metrics table per round
#                                         (review rounds + FAIL share, scenarios per AC, gate runs without
#                                         `(cached)`, `regressed after`, UI share of fix-list, heavy-lock TIMEOUTs,
#                                         main-loop context max/avg from session-trace.md)
#   history.sh stats --key <KEY> [--work] that table for one ticket's rounds, or (--work) its live work dir
#   history.sh backtest anchor|prepare|grade|clean <KEY> r<N> …   does the plan panel, run BLIND on an
#                                         archived round, now catch the escape? (lib/plan_backtest.py; last
#                                         line ADDED · ALREADY · READY: · BACKTEST <c>/<t> · CLEANED · SKIP:)
#
# Last line is the verdict: ARCHIVED · SKIP · RECORDED · ALREADY · MARKED · ADDED · SET · SCAN · REFUSED · ERROR.
# Exit: 0 ok · 1 usage / failed read · 2 REFUSED. Every write runs under a flock (istl-locks/history-<KEY>,
# istl-locks/lessons). ISTL_HISTORY_DIR overrides the store (tests).
set -uo pipefail
_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
if [[ "${1:-}" == backtest ]]; then shift; exec python3 -I "$_here/../lib/plan_backtest.py" "$@"; fi
exec python3 -I "$_here/history.py" "$@"
