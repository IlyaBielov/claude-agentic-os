#!/usr/bin/env bash
# jira-slice.sh — print ONE named slice of work/<KEY>/ticket.md.
#
# Why: ticket.md is 200–1000 lines and the whole point of the Jira layer is that it lives in
# ONE agent's context. The /dev-research fan-out (jira-ticket ∥ jira-captions ∥ jira-related)
# only works if the side agents can be handed the SLICE they judge instead of the whole file —
# otherwise every extra agent re-pays for the ticket body and the layer's saving is undone.
#
# Deterministic, read-only, no network, 0 tokens. Section boundaries are `^## ` headings.
#
# Usage:
#   bash .claude/scripts/jira/jira-slice.sh <KEY> <slice>
#   bash .claude/scripts/jira/jira-slice.sh <KEY> --list
#
# Slices:
#   head         everything before the first `## ` (key · type · status · people · dates)
#   delta        `## 🆕 Delta`
#   body         `## Description` + `## Custom fields …` (the AC / Notes for DEV / Requirements)
#   related      `## Зв'язані тікети …` + `## Informal ticket mentions …`
#   comments     `## Comments …`
#   dev-panel    `## Development (PRs / branches …)`
#   changelog    `## Change history …`
#   attachments  `## Attachments …`
#   design       `## Design links (Figma)`
#   completeness `## Fetch completeness …`
#
# A slice whose heading the ticket does not have prints nothing and exits 0 (an absent section
# is a fact, not an error) — with a one-line `· no <slice> section` note on stderr.
set -euo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"

SLICE="${2:-}"
if [[ -z "${1:-}" || -z "$SLICE" ]]; then
  echo "usage: jira-slice.sh <KEY> <slice|--list>" >&2; exit 2
fi
KEY="$(jira_key "$1")" || exit 2
TICKET="$(jira_work_dir "$KEY")/ticket.md"
[[ -f "$TICKET" ]] || { echo "ERROR: no $TICKET — parse the ticket first (/dev-research $KEY)" >&2; exit 3; }

if [[ "$SLICE" == "--list" ]]; then
  echo "slices in $TICKET:"
  grep -n '^## ' "$TICKET" | sed 's/^/  /'
  exit 0
fi

case "$SLICE" in
  head)         RE='' ;;                                   # special-cased below
  delta)        RE='^## 🆕 Delta' ;;
  body)         RE='^## (Description|Custom fields)' ;;
  related)      RE="^## (Зв'язані тікети|Informal ticket mentions)" ;;
  comments)     RE='^## Comments' ;;
  dev-panel)    RE='^## Development' ;;
  changelog)    RE='^## Change history' ;;
  attachments)  RE='^## Attachments' ;;
  design)       RE='^## Design links' ;;
  completeness) RE='^## Fetch completeness' ;;
  *) echo "ERROR: unknown slice '$SLICE' — see the header of $0 or --list" >&2; exit 2 ;;
esac

if [[ "$SLICE" == "head" ]]; then
  awk '/^## /{exit} {print}' "$TICKET"
  exit 0
fi

OUT="$(awk -v re="$RE" '
  /^## / { keep = ($0 ~ re) }
  keep   { print }
' "$TICKET")"

if [[ -z "${OUT//[[:space:]]/}" ]]; then
  echo "· no $SLICE section in $KEY/ticket.md" >&2
  exit 0
fi
printf '%s\n' "$OUT"
