#!/usr/bin/env bash
# notify.sh — the ONE thing that plays a sound and raises a desktop banner for the Agentic OS.
#
# Why a script: the flow runs in the background (workflows, auto gates) and the person is often in another
# window; a gate nobody hears waits for hours. Claude Code's own channel ($.ui.notify) speaks iTerm2 / kitty /
# Ghostty and gives a JetBrains terminal at most a bell, and $.audio.play plays nothing on Linux — so the
# istl-cockpit mod calls this script on the moments a person is needed, and every policy lives here:
# which sound, when to stay quiet, how to come back to the session.
#
# Usage:
#   notify.sh [--once <id>] <kind> <KEY|-> <title> [body]   kind: gate · ask · idle · done · fail · warn · pr · test
#   notify.sh mute [<minutes>]                no sound or banner until then (no minutes: until `unmute`)
#   notify.sh unmute
#   notify.sh status                          → `NOTIFY: on` · `NOTIFY: muted until HH:MM` · `NOTIFY: muted`
#
# Policy:
#   - gate / ask (a question or a permission prompt waits for the person): always a sound; a banner that stays
#     until clicked, unless this session's window is the active one.
#   - fail / warn (a script's NEEDS-DECISION · REFUSED · ERROR, a hook refusal, a turn ended by an error):
#     a sound; a banner unless the window is active.
#   - done (a long turn ended) / idle (Claude Code's «waiting for your input», ~60 s after every turn): only
#     when the window is NOT active — the person is elsewhere; an idle within IDLE_S of a gate, an ask, a done
#     or an idle of the same KEY is quiet (it is the same event, reminded).
#   - pr (news on a PR: a review, green CI, merged): a sound; a banner unless the window is active.
#   - --once <id>: an event every live session sees (the cockpit's PR news) rings in the first that says it;
#     the rest within ONCE_S are quiet (`quiet (once)`).
#   - the same KEY is not repeated within DEDUP_S (gate, ask and warn count as one: a NEEDS-DECISION and the
#     question that follows it are one event); several sessions share the lock, so they never ring together.
#   - a click on the banner's «Відкрити» brings this session's window to the front (wmctrl).
#   - never blocks the caller: the sound and the banner run detached; the exit is 0 except on a usage error.
# "This session's window": a window whose _NET_WM_PID is one of this script's ancestors (the terminal app —
# WebStorm, gnome-terminal — that runs `claude`), the one whose title starts with the workspace's name (a JetBrains title is
# «<project> – <file>»; `ispeedtolead-fe` is another project) when that app has several (one JVM owns every WebStorm project window). No X (Wayland, tmux): never active, so it always rings.
#
# Log: ${XDG_RUNTIME_DIR}/istl-cache/notify.log — `<ISO> <kind> <KEY> sent|quiet:<why> <title>`.
# Tests: NOTIFY_DRY=1 prints the decision (`NOTIFY: sound=… banner=…` or `NOTIFY: quiet (<why>)`) and plays
# nothing; NOTIFY_FOCUSED=1|0 stands in for the window check; NOTIFY_CACHE moves the state dir.
# After touching this file: tests/notify-selftest.sh. The caller: mods/istl-cockpit/hooks/notify.ts.
set -uo pipefail

CACHE="${NOTIFY_CACHE:-${XDG_RUNTIME_DIR:-/tmp}/istl-cache}"
MUTE="$CACHE/notify.mute"
LOG="$CACHE/notify.log"
DEDUP_S=20
ONCE_S=600
IDLE_S=600
WSNAME=$(basename "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)")
SOUNDS=/usr/share/sounds/freedesktop/stereo
mkdir -p "$CACHE/notify.last" 2>/dev/null

usage(){ echo "ERROR: usage: notify.sh [--once <id>] <gate|ask|idle|done|fail|warn|pr|test> <KEY|-> <title> [body] · mute [min] · unmute · status"; exit 2; }

muted_until(){ # → '' (not muted) · 0 (until unmute) · <epoch>
  [ -f "$MUTE" ] || return 0
  local until; until=$(cat "$MUTE" 2>/dev/null)
  if [ "$until" = 0 ] || { [ -n "$until" ] && [ "$until" -gt "$(date +%s)" ] 2>/dev/null; }; then echo "$until"
  else rm -f "$MUTE"; fi
}

ONCE=""
if [ "${1:-}" = --once ]; then [[ ${2:-} =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || usage; ONCE=$2; shift 2; fi

case "${1:-}" in
  mute)
    if [ -n "${2:-}" ]; then
      [[ $2 =~ ^[1-9][0-9]*$ ]] || usage
      echo $(( $(date +%s) + $2 * 60 )) > "$MUTE"
    else echo 0 > "$MUTE"; fi
    exec "$0" status ;;
  unmute) rm -f "$MUTE"; exec "$0" status ;;
  status)
    u=$(muted_until)
    if [ -z "$u" ]; then echo "NOTIFY: on"
    elif [ "$u" = 0 ]; then echo "NOTIFY: muted"
    else echo "NOTIFY: muted until $(date -d "@$u" +%H:%M)"; fi
    exit 0 ;;
  gate|ask|idle|done|fail|warn|pr|test) ;;
  *) usage ;;
esac

KIND=$1; KEY=${2:--}; TITLE=${3:-}; BODY=${4:-}
[ -n "$TITLE" ] || usage

log(){ printf '%s %s %s %s %s\n' "$(date -Is)" "$KIND" "$KEY" "$1" "$TITLE" >> "$LOG" 2>/dev/null; }
quiet(){ log "quiet:$1"; [ "${NOTIFY_DRY:-}" = 1 ] && echo "NOTIFY: quiet ($1)"; exit 0; }

[ -n "$(muted_until)" ] && [ "$KIND" != test ] && quiet muted

# This session's window: the nearest ancestor that owns an X window; of its windows, the workspace's.
WIN=""
if command -v wmctrl >/dev/null 2>&1 && [ -n "${DISPLAY:-}" ]; then
  WINS=$(wmctrl -lp 2>/dev/null)
  p=$$
  while [ -n "$p" ] && [ "$p" -gt 1 ]; do
    WIN=$(awk -v p="$p" -v ws="$WSNAME" '$3 == p { if (!first) first = $1; t = $0; for (i = 0; i < 4; i++) sub(/^[^ ]+ +/, "", t)
      if (t == ws || index(t, ws " ") == 1) { print $1; found = 1; exit } } END { if (!found && first) print first }' <<<"$WINS")
    [ -n "$WIN" ] && break
    p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
  done
fi
if [ -n "${NOTIFY_FOCUSED:-}" ]; then FOCUSED=$NOTIFY_FOCUSED
else
  FOCUSED=0
  ACTIVE=$(xprop -root _NET_ACTIVE_WINDOW 2>/dev/null | awk '{ print $NF }')
  # wmctrl pads ids to 8 hex digits, xprop does not: compare as numbers
  [[ $WIN =~ ^0x[0-9a-fA-F]+$ && $ACTIVE =~ ^0x[0-9a-fA-F]+$ ]] && [ $((ACTIVE)) -ne 0 ] && [ $((ACTIVE)) -eq $((WIN)) ] && FOCUSED=1
fi

{ [ "$KIND" = done ] || [ "$KIND" = idle ]; } && [ "$FOCUSED" = 1 ] && quiet focused

# One ring per event across sessions: gate, ask and warn share a slot, the rest one per kind.
SLOT=$KIND; { [ "$KIND" = ask ] || [ "$KIND" = warn ]; } && SLOT=gate
LAST="$CACHE/notify.last/${KEY//[^A-Za-z0-9-]/_}"
STAMP="$LAST.$SLOT"
age(){ [ -f "$1" ] && echo $(( $(date +%s) - $(stat -c %Y "$1") )) || echo 999999; }
exec 9>"$CACHE/notify.lock"
flock -w 2 9 2>/dev/null
if [ "$KIND" = idle ]; then
  for s in gate done idle; do [ "$(age "$LAST.$s")" -lt $IDLE_S ] && quiet reminded; done
fi
if [ "$KIND" != test ] && [ -z "$ONCE" ] && [ "$(age "$STAMP")" -lt $DEDUP_S ]; then quiet repeat; fi
if [ -n "$ONCE" ]; then
  mkdir -p "$CACHE/notify.once"; O="$CACHE/notify.once/$ONCE"
  [ "$(age "$O")" -lt $ONCE_S ] && quiet once
  touch "$O"
  find "$CACHE/notify.once" -type f -mmin +60 -delete 2>/dev/null
fi
touch "$STAMP"
exec 9>&-

case $KIND in
  gate) SOUND=window-question;  ICON=dialog-question;    URGENCY=critical ;;
  ask)  SOUND=window-attention; ICON=dialog-question;    URGENCY=critical ;;
  idle) SOUND=window-attention; ICON=dialog-question;    URGENCY=normal ;;
  done) SOUND=complete;         ICON=dialog-information; URGENCY=normal ;;
  fail) SOUND=dialog-error;     ICON=dialog-error;       URGENCY=normal ;;
  warn) SOUND=dialog-warning;   ICON=dialog-warning;     URGENCY=normal ;;
  pr)   SOUND=message-new-instant; ICON=dialog-information; URGENCY=normal ;;
  test) SOUND=complete;         ICON=dialog-information; URGENCY=normal ;;
esac
BANNER=1; [ "$FOCUSED" = 1 ] && [ "$KIND" != test ] && BANNER=0
log sent
[ "$KEY" != - ] && TITLE="$KEY · $TITLE"
if [ "${NOTIFY_DRY:-}" = 1 ]; then echo "NOTIFY: sound=$SOUND banner=$BANNER$( [ "$BANNER" = 1 ] && echo " urgency=$URGENCY")"; exit 0; fi

FILE="$SOUNDS/$SOUND.oga"
if [ -f "$FILE" ]; then
  if command -v paplay >/dev/null 2>&1; then setsid -f paplay "$FILE" >/dev/null 2>&1
  elif command -v pw-play >/dev/null 2>&1; then setsid -f pw-play "$FILE" >/dev/null 2>&1
  else printf '\a' > /dev/tty 2>/dev/null; fi
fi
if [ "$BANNER" = 1 ] && command -v notify-send >/dev/null 2>&1; then
  # -A waits for the click in a detached shell; «Відкрити» raises this session's window
  setsid -f bash -c '
    pick=$(timeout 3600 notify-send -a "Agentic OS" -i "$1" -u "$2" -A open=Відкрити -- "$3" "$4" 2>/dev/null)
    [ "$pick" = open ] && [ -n "$5" ] && wmctrl -i -a "$5"
  ' _ "$ICON" "$URGENCY" "$TITLE" "$BODY" "$WIN" >/dev/null 2>&1
fi
exit 0
