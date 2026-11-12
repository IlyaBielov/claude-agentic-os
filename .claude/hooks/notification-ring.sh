#!/usr/bin/env bash
# notification-ring.sh — Notification hook: Claude Code's own «needs you» moments → notify.sh.
#
# Why a settings hook and not the cockpit mod: the built-in cc-plugin-sec-default plugin sits first in the
# hook chain and sends every `classic.*` event on past the user tier, so a mod's
# on('classic.Notification') never runs (2026-11-06). Settings hooks are what classic events are for.
#
#   permission_prompt  → ask  «Потрібен дозвіл»
#   elicitation_dialog → ask  «Потрібна відповідь»
#   idle_prompt        → idle «Сесія чекає на тебе»
#   anything else      → nothing
#
# The ticket the banner names: this session's claim, ${XDG_RUNTIME_DIR}/istl-cache/claims/<session_id>.json
# (the cockpit's register.tsx writes it); none → `-`. All policy (sound, quiet in the active window, dedup,
# mute) is notify.sh's. Fail-OPEN and SILENT: always exit 0, prints nothing, never waits on the sound.
set -uo pipefail

INPUT=$(cat 2>/dev/null || true)
read -r TYPE SESSION < <(printf '%s' "$INPUT" | jq -r '[.notification_type // "", .session_id // ""] | @tsv' 2>/dev/null) || exit 0
MSG=$(printf '%s' "$INPUT" | jq -r '.message // ""' 2>/dev/null | sed -n '/./{p;q}' | cut -c1-160)

case "$TYPE" in
  permission_prompt)  KIND=ask;  TITLE='Потрібен дозвіл' ;;
  elicitation_dialog) KIND=ask;  TITLE='Потрібна відповідь' ;;
  idle_prompt)        KIND=idle; TITLE='Сесія чекає на тебе' ;;
  *) exit 0 ;;
esac

KEY=-
CLAIM="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/claims/$SESSION.json"
if [ -n "$SESSION" ] && [ -f "$CLAIM" ]; then
  k=$(jq -r '.key // ""' "$CLAIM" 2>/dev/null)
  [[ $k =~ ^[A-Z]+-[0-9]+$ ]] && KEY=$k
fi

NOTIFY="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}/.claude/scripts/env/notify.sh"
[ -f "$NOTIFY" ] && timeout 5 bash "$NOTIFY" "$KIND" "$KEY" "$TITLE" "$MSG" >/dev/null 2>&1
exit 0
