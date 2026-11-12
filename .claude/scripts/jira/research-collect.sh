#!/usr/bin/env bash
# research-collect.sh <KEY> — /dev-research Pass A: everything deterministic, in ONE call, 0 tokens (~25 s).
#
# Until 2026-11-04 this was a ~30-line bash block the main loop copied out of procedure.md § A3 every run — the
# copy was where it went wrong (the `grep -c … || echo 0` trap, a job forgotten). Now the block is code.
#
# What it does, in order:
#   1. `state-log.sh <KEY> begin research`  — the phase's first line, before anything else
#   2. `history.sh show <KEY> --brief`      — local, instant: shipped before? (→ step A4, returning.md)
#   3. in parallel, logs in ${XDG_RUNTIME_DIR:-/tmp}/istl-logs/<KEY>/ (read once here, never kept):
#        jira-fetch.sh <KEY>     probe + fetch + attachment download — the parse mode
#        git-context.sh <KEY>    git.md + the branch decision, EVERY run (git moves without Jira's `updated`)
#        claude-reseed.sh        project.db from origin/main (both fetch through the locked git_fetch)
#        history.sh scan-jira    ONLY for a shipped ticket — Jira comments, Bug tickets, PR reviews after the ship
#      The jobs never read each other's output: with no title yet git-context.sh leaves the slug out of `setup:`.
#   4. the parse mode — the one fact Pass B needs.
#
# stdout: the tails of the job logs, then TWO lines: `parse-mode: CACHED|REJUDGE|DELTA|FULL|UNVERIFIED` (the workflow's
# arg) · `history: none | <the brief line>` (A4: a returning ticket).
# CACHED = unchanged AND judged (digest + analysis on disk): jira-ticket is not spawned — what `fast-path: YES` meant
# until 2026-11-05. REJUDGE = unchanged but the judgment is missing. A missing `overall` is the main loop's (C2).
# Not decided here any more (2026-11-05, six lines became two): jira-captions and jira-related run every time and stop
# on their own first call when nothing is new (the `jira-captions: spawn`, `captions pending`, `related keys` lines are
# gone), and the worktree goes up beside the agents every time (worktree-setup.sh itself says NEEDS-DECISION and
# changes nothing when the branch needs the person).
# Last line: `READY: …` · `ERROR: …` (no Jira creds in .claude/.env, or the fetch failed with no cached ticket.md).
set -uo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
S="$SDIR/.."
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
KEY="$(jira_key_from "${1:?usage: research-collect.sh <KEY>}")" || { echo "ERROR: not a ticket key: $1"; exit 2; }
W="$(jira_work_dir "$KEY")"; mkdir -p "$W"
L="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/$KEY"; mkdir -p "$L"

BEGIN="$(bash "$S/ticket/state-log.sh" "$KEY" begin research 2>&1 | tail -n 1)"
[[ "$BEGIN" == REFUSED* ]] && { echo "ERROR: state-log.sh — $BEGIN"; exit 2; }
HIST="$(bash "$S/close/history.sh" show "$KEY" --brief 2>/dev/null | tail -n 1)"; HIST="${HIST:-history: none}"

bash "$S/ticket/git-context.sh" "$KEY"  >"$L/git.log"    2>&1 &
bash "$S/index/claude-reseed.sh"        >"$L/reseed.log" 2>&1 &
bash "$SDIR/jira-fetch.sh" "$KEY"       >"$L/jira.log"   2>&1 & FETCH=$!
: >"$L/scan.log"
[[ "$HIST" == "history: none" ]] || bash "$S/close/history.sh" scan-jira --key "$KEY" >"$L/scan.log" 2>&1 &
wait "$FETCH"; FETCH_RC=$?
wait

tail -n 40 "$L/jira.log"; echo ---; tail -n 12 "$L/git.log"; echo ---; tail -n 3 "$L/reseed.log"
[[ -s "$L/scan.log" ]] && { echo ---; tail -n 20 "$L/scan.log"; }
echo ---

if (( FETCH_RC == 3 )); then echo "ERROR: no Jira creds in .claude/.env — the person adds JIRA_EMAIL / JIRA_API_TOKEN first"; exit 3; fi
if (( FETCH_RC != 0 )) && [[ ! -s "$W/ticket.md" ]]; then echo "ERROR: jira-fetch.sh failed (exit $FETCH_RC), no cached ticket.md — see $L/jira.log"; exit 1; fi

# the parse mode, from the fetch's own words — never read off `→ ABSENT/STALE/UNKNOWN` by eye
PM=FULL
grep -q '^CACHED' "$L/jira.log" && PM=CACHED
grep -q '^→ STALE' "$L/jira.log" && PM=DELTA
grep -q '^→ UNKNOWN' "$L/jira.log" && PM=UNVERIFIED
(( FETCH_RC == 0 )) || PM=UNVERIFIED
# the ticket did not move, but its judgment is not on disk (an interrupted first run) → jira-ticket judges it again.
# One line now carries what `fast-path:` used to (2026-11-05): CACHED alone = nothing for jira-ticket to do.
if [[ "$PM" == CACHED ]]; then
  for s in digest analysis; do
    bash "$SDIR/research-write.sh" "$KEY" "$s" --has >/dev/null 2>&1 || { PM=REJUDGE; break; }
  done
fi
echo "parse-mode: $PM"
echo "$HIST"
echo "READY: $KEY · parse $PM"
