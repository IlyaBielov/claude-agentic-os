#!/usr/bin/env bash
# jira-verdict.sh — upsert ONE section verdict into .claude/work/<KEY>/research.md (via research-write.sh)
#
# A verdict is the model's OPINION about one section of the parse ("що я з цього зрозумів / що це
# означає для роботи"); its `→` line is what research-report.sh prints. The facts stay in ticket.md /
# git.md / research.md's fact sections and are never rewritten here.
#
# SHAPE (enforced below): the body MUST lead with ONE line starting `→ `, max 160 chars — the single
# sentence the human reads. Everything after it is optional detail that stays on disk.
#
# Usage:
#   bash .claude/scripts/jira/jira-verdict.sh <KEY> <section>            # body on stdin
#   bash .claude/scripts/jira/jira-verdict.sh <KEY> <section> --delete   # drop the block
#   echo "..." | bash .claude/scripts/jira/jira-verdict.sh ISTL-7125 git
#
# Sections: the verdict list in _research-sections.sh (overall · summary · description · custom-fields ·
# comments · attachments · related · git · slack · dev-panel · changelog · related:<KEY>). research-write.sh
# validates the name, takes the lock and does the write; this script owns only the `→` contract.
set -euo pipefail
export LC_ALL=C.UTF-8     # ${#FIRST} must count characters, not bytes (Ukrainian is 2 bytes a letter)

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_research-sections.sh
source "$SDIR/_research-sections.sh"

KEY="${1:-}"; SECTION="${2:-}"; MODE="${3:-}"
if [[ -z "$KEY" || -z "$SECTION" ]]; then
  echo "usage: jira-verdict.sh <KEY> <section> [--delete]   # body on stdin" >&2
  echo "  sections: $RESEARCH_VERDICTS related:<KEY>" >&2
  exit 2
fi

BODY=""
if [[ "$MODE" != "--delete" ]]; then
  BODY="$(cat)"
  if [[ -z "${BODY//[[:space:]]/}" ]]; then
    echo "ERROR: empty verdict body for '$SECTION' (use --delete to remove)" >&2
    exit 2
  fi
  # here-string, no pipe: `printf | sed 1q` SIGPIPEs the writer under pipefail once BODY > 64 KB
  FIRST="$(awk '/[^[:space:]]/{print; exit}' <<<"$BODY")"
  if [[ "$FIRST" != "→ "* ]]; then
    echo "REFUSED: verdict '$SECTION' must LEAD with a one-line takeaway." >&2
    echo "  expected first line:  → <одне речення, ≤160 символів>" >&2
    echo "  got:                  ${FIRST:0:70}" >&2
    echo "  Detail goes AFTER a blank line; the page shows the → line and hides the rest." >&2
    exit 2
  fi
  N=${#FIRST}
  if (( N > 162 )); then
    echo "REFUSED: verdict '$SECTION' takeaway is $((N-2)) chars — max 160." >&2
    echo "  ${FIRST:0:80}…" >&2
    echo "  Cut it to one sentence; move the rest below a blank line." >&2
    exit 2
  fi
fi

printf '%s' "$BODY" | RESEARCH_VERDICT_OK=1 bash "$SDIR/research-write.sh" "$KEY" "$SECTION" $MODE
