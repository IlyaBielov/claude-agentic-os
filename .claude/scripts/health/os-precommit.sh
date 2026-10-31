#!/usr/bin/env bash
# os-precommit.sh — the Agentic OS repo's git pre-commit check: a commit that changes the system must
# leave it describing itself correctly.
#
# Why: the OS changes mostly through /dev-retro lessons and hand edits, and drift between copies of one
# fact (a token list, a step number, a phase list) only surfaced when a phase followed the stale copy.
# A commit is the last point where catching it costs nothing.
#
#   staged .claude/** or CLAUDE.md          → system-doctor.sh --commit; a 🔴 or 🟠 blocks (🟤 housekeeping —
#                                             the local auto-memory, a toggled MCP server, budgets — printed only)
#   staged hooks / settings / the test      → also hooks-contract-test.sh (~13 s)
#   nothing of the OS staged                → exit 0 at once
#
# Both checks read the WORKING TREE, not the index: an unstaged fix makes a staged break pass. Good
# enough for a one-person repo; stage what you checked.
# Installed by a one-line shim in .git/hooks/pre-commit (core.hooksPath stays untouched — the
# dangerous-actions blocker refuses redirecting it). Exit 0 = commit, 1 = blocked.
set -uo pipefail
WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
STAGED="$(git -C "$WS" diff --cached --name-only)"
grep -qE '^(\.claude/|CLAUDE\.md$)' <<<"$STAGED" || exit 0

rc=0
out="$(bash "$WS/.claude/scripts/health/system-doctor.sh" --quiet --commit 2>&1)"
if grep -qE '^(🔴|🟠) ' <<<"$out"; then
  echo "os-precommit: system-doctor found drift — fix it, or commit with --no-verify yourself:" >&2
  grep -E '^(🔴|🟠) ' <<<"$out" >&2
  rc=1
elif grep -qE '^🟤 ' <<<"$out"; then
  grep -E '^🟤 ' <<<"$out" >&2
fi

if grep -qE '^\.claude/(hooks/|settings\.local\.json$|scripts/health/hooks-contract-test\.sh$)' <<<"$STAGED"; then
  if ! hc="$(env -u GIT_DIR -u GIT_INDEX_FILE -u GIT_WORK_TREE -u GIT_PREFIX bash "$WS/.claude/scripts/health/hooks-contract-test.sh" 2>&1)"; then
    echo "os-precommit: hooks-contract-test failed:" >&2
    grep -E '🔴|FAIL|failed' <<<"$hc" | tail -20 >&2   # a failing fixture prints `  🔴 GOT <rc> WANT <rc> :: …`
    rc=1
  fi
fi
exit $rc
