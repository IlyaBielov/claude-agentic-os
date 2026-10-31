#!/usr/bin/env bash
# notify-selftest.sh — notify.sh's policy in a temp state dir, nothing played (NOTIFY_DRY=1).
# Run after touching notify.sh: bash .claude/scripts/tests/notify-selftest.sh
set -uo pipefail
N="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/env/notify.sh"
C=$(mktemp -d); trap 'rm -rf "$C"' EXIT
export NOTIFY_DRY=1 NOTIFY_CACHE=$C
PASS=0; FAIL=0
case_(){ # <want> <desc> <focused> <args…>
  local want=$1 desc=$2 f=$3; shift 3
  local got; got=$(NOTIFY_FOCUSED=$f bash "$N" "$@" 2>&1 | tail -1)
  if [ "$got" = "$want" ]; then PASS=$((PASS+1)); echo "  ok   $desc"
  else FAIL=$((FAIL+1)); echo "  🔴 $desc — GOT «$got» WANT «$want»"; fi
}
case_ "NOTIFY: sound=window-question banner=1 urgency=critical" "a gate away from the window: sound + sticky banner" 0 gate K-1 "План"
case_ "NOTIFY: quiet (repeat)"                                  "the permission ask right after it: one ring"        0 ask K-1 "Дозвіл"
case_ "NOTIFY: sound=window-question banner=0"                  "a gate in the active window: sound, no banner"      1 gate K-2 "План"
case_ "NOTIFY: quiet (focused)"                                 "a long turn in the active window: quiet"            1 done K-1 "Готово"
case_ "NOTIFY: sound=complete banner=1 urgency=normal"          "a long turn away from the window: sound + banner"   0 done K-1 "Готово"
case_ "NOTIFY: sound=dialog-error banner=1 urgency=normal"      "a script ERROR: the error sound"                    0 fail K-1 "ERROR"
case_ "NOTIFY: quiet (reminded)"                               "the idle reminder after that long turn: quiet"      0 idle K-1 "Сесія чекає"
case_ "NOTIFY: quiet (focused)"                                 "an idle reminder in the active window: quiet"       1 idle K-4 "Сесія чекає"
case_ "NOTIFY: sound=window-attention banner=1 urgency=normal"  "an idle reminder away, nothing before it: rings"    0 idle K-4 "Сесія чекає"
case_ "NOTIFY: quiet (reminded)"                                "…and a minute later again: quiet"                   0 idle K-4 "Сесія чекає"
case_ "NOTIFY: sound=dialog-warning banner=1 urgency=normal"    "a NEEDS-DECISION: the warning sound"                0 warn K-3 "NEEDS-DECISION"
case_ "NOTIFY: quiet (repeat)"                                  "the gate that follows the NEEDS-DECISION: one ring" 0 gate K-3 "План"
case_ "NOTIFY: muted until $(date -d "@$(( $(date +%s) + 600 ))" +%H:%M)" "mute 10 minutes"                        0 mute 10
case_ "NOTIFY: quiet (muted)"                                   "a gate while muted: quiet"                          0 gate K-9 "План"
case_ "NOTIFY: sound=complete banner=1 urgency=normal"          "test plays while muted"                             1 test - "Перевірка"
case_ "NOTIFY: on"                                              "unmute"                                             0 unmute
echo 0 > "$C/notify.mute"
case_ "NOTIFY: muted"                                           "mute with no minutes: until unmute"                 0 status
echo 1 > "$C/notify.mute"
case_ "NOTIFY: on"                                              "an expired mute is dropped"                         0 status
case_ "NOTIFY: sound=message-new-instant banner=1 urgency=normal" "PR news: the first session to say it rings"  0 --once pr941-ci-pass pr K-5 "CI зелений"
case_ "NOTIFY: quiet (once)"                                    "…every other session saying it is quiet"            0 --once pr941-ci-pass pr K-5 "CI зелений"
case_ "NOTIFY: sound=message-new-instant banner=0"              "other PR news on the same ticket right after: rings" 1 --once pr941-merged pr K-5 "PR змерджено"
touch -d '-11 minutes' "$C/notify.once/pr941-ci-pass"
case_ "NOTIFY: sound=message-new-instant banner=1 urgency=normal" "the same news after ONCE_S rings again"      0 --once pr941-ci-pass pr K-5 "CI зелений"
bash "$N" --once 'bad id' pr K-5 x >/dev/null 2>&1; rc=$?
if [ "$rc" = 2 ]; then PASS=$((PASS+1)); echo "  ok   a --once id with a space is a usage error"; else FAIL=$((FAIL+1)); echo "  🔴 bad --once id exited $rc"; fi
for bad in "mute 0" "--once .. pr K-5 x" "--once -x pr K-5 x"; do
  # shellcheck disable=SC2086
  bash "$N" $bad >/dev/null 2>&1; rc=$?
  if [ "$rc" = 2 ]; then PASS=$((PASS+1)); echo "  ok   «$bad» is a usage error"; else FAIL=$((FAIL+1)); echo "  🔴 «$bad» exited $rc"; fi
done
# a root window with no _NET_ACTIVE_WINDOW: xprop says «not found.» — not focused, and still rings
B=$(mktemp -d); printf '#!/bin/sh\necho "_NET_ACTIVE_WINDOW:  not found."\n' > "$B/xprop"; printf '#!/bin/sh\necho "0x01  0 $PPID host ws"\n' > "$B/wmctrl"; chmod +x "$B/xprop" "$B/wmctrl"
got=$(PATH="$B:$PATH" DISPLAY=:0 bash "$N" done K-8 "Готово" 2>&1 | tail -1)
if [ "$got" = "NOTIFY: sound=complete banner=1 urgency=normal" ]; then PASS=$((PASS+1)); echo "  ok   xprop «not found.»: not focused, rings"
else FAIL=$((FAIL+1)); echo "  🔴 xprop «not found.» — GOT «$got»"; fi
rm -rf "$B"
bash "$N" nope >/dev/null 2>&1; rc=$?
if [ "$rc" = 2 ]; then PASS=$((PASS+1)); echo "  ok   a usage error exits 2"; else FAIL=$((FAIL+1)); echo "  🔴 usage error exited $rc"; fi
echo "notify selftest: $PASS passed · $FAIL failed"
[ "$FAIL" -eq 0 ]
