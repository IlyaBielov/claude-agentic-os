#!/usr/bin/env bash
# session-trace.sh — what actually happened while we worked on ONE ticket, from the Claude Code transcripts.
#
# WHY. state.md says WHEN each phase ended; it cannot say what went wrong inside it — the REFUSED a script
# answered, the hook that blocked a command, the gate the user answered against the recommendation, the
# instruction they had to type mid-phase, the 9-minute tsc run, the context compaction. All of that is in
# ~/.claude/projects/<workspace>/<session>.jsonl (+ <session>/subagents/agent-*.jsonl). This script turns
# it into a compact, numbered friction timeline the `retro` agent (step 11, /dev-retro) classifies into
# system / tech / business / decision. Deterministic only — no judgment here. Logic: session-trace.py.
#
# Usage:
#   session-trace.sh <KEY> [--since ISO] [--until ISO] [--state <state.md>] [--all] [--out <file>]
#       Window: work/<KEY>/state.md (else the latest history/<KEY>/r<N>/state.md) — its first timestamp
#       minus 10 min, to now (live) or its last + 1 h (archived). A session counts for <KEY> from the moment
#       it anchors to it (a /dev-* command or Skill with the KEY, a write under work/<KEY>/ or .worktrees/<KEY>/,
#       a ticket script called with the KEY, an Agent prompt naming only that KEY) until it anchors to another.
#       A session that never ran a phase command for the KEY (OS work that touched its files) is listed but
#       its events are left out; --all keeps them. --out writes the file and prints
#       `READY: <file> — сесій N · агентів M · подій K`.
#   session-trace.sh --at <session8>:<line> | a:<agent8>:<line> [--context N]
#       a readable rendering of that transcript line ±N (default 2) — the drill-down behind an event.
#
# Event kinds: phase · gate (an answer that is not the first option: option k/n, free text, a note, Esc) ·
# steer (the user typed text mid-flow) · manual (the user ran a `!` command by hand) · interrupt ·
# refused (REFUSED / NEEDS-DECISION) · fail (ERROR / FAILED / TIMEOUT / RESULT: FAIL — but not the expected
# red of a unit spec at Specs) · hook (a PreToolUse hook refused) · denied (permission layer) · error (other
# tool error) · slow (a foreground call > 3 min) · loop (the same command ≥ 4× in a phase) · compact.
# Transcripts live outside the repo and Claude Code prunes old ones (cleanupPeriodDays) — so /dev-retro writes
# the trace into work/<KEY>/session-trace.md and history.sh archives it with the round.
# ISTL_TRANSCRIPTS overrides the transcript dir (tests). Exit: 0 ok · 1 usage · 2 REFUSED / ERROR.
set -uo pipefail
_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
exec python3 -I "$_here/session-trace.py" "$@"
