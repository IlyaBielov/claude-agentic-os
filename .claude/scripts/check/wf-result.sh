#!/usr/bin/env bash
# wf-result.sh — a workflow's full result on disk, its return to the main loop short (os-rebuild 3.3).
#
# WHY: every workflow handed its whole result back as the tool result — the plan text, every finding, every
# criterion's evidence — and the main loop carried it for the rest of the session (one ticket: > 20k chars
# of Workflow/Agent results per round). A workflow has no filesystem, so its last step is a transport agent
# that writes the JSON verbatim to work/<KEY>/.wf/<kind>.json and calls `save`: the copy is checked against
# the checksum the workflow computed (djb2 over the JSON text), so a transcription slip is never a result —
# on a mismatch the workflow returns the full result inline as before (`full`). The main loop then reads
# `{verdict, file, lines}` (≤ 10 lines) and takes any other field from the file with jq.
#
# Usage: wf-result.sh <KEY> save <kind> <abs tmp json> --sum <n> --len <n>
#            kind: implement · plan · review · verify · review-flow → work/<KEY>/<kind>.result.json;
#            `plan` also writes plan.md (the scenarios region cut into scenarios.md, one pointer line left)
#            and plan-critic.md — skills/dev-plan § 2, done by the script, not the main loop
#        wf-result.sh <KEY> review-md --tree <sha> --label panel|reviewer
#            append review.md's `## round N · <ISO> · tree <sha> · <label>` + the panel's markdown
# Last line: SAVED: … · WROTE: … · ERROR: …   Exit: 0 · 2 usage · 3 the copy does not match.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"
KEY=${1:-}
[[ "$KEY" =~ ^[A-Z]+-[0-9]+$ ]] || { echo "ERROR: usage: wf-result.sh <KEY> save|review-md …"; exit 2; }
shift
D="$(ws_root)/.claude/work/$KEY"
[ -d "$D" ] || { echo "ERROR: no work dir $D"; exit 2; }
MODE=${1:-}; shift || true
case "$MODE" in
  save)      [ $# -ge 2 ] || { echo "ERROR: save <kind> <tmp> --sum <n> --len <n>"; exit 2; }
             exec python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/wf_result.py" save "$D" "$@" ;;
  review-md) exec python3 -I "$(dirname "${BASH_SOURCE[0]}")/../lib/wf_result.py" review-md "$D" "$@" ;;
  *)         echo "ERROR: usage: wf-result.sh <KEY> save|review-md …"; exit 2 ;;
esac
