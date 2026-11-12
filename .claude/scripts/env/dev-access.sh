#!/usr/bin/env bash
# dev-access.sh — is the remote dev API reachable from this machine RIGHT NOW? One probe, before any agent starts.
#
# WHY (2026-11-10, ISTL-0796 run 2): dev sat behind the Cloudflare Access login for the whole run. The QA-case author
# saw it at the rehearsal (0 of 10), the plan gate called it a 🟠 and advised to approve, the implementer built
# without a screen, and only Review asked — twice; after «WARP увімкнено» the probe was closed again and the round
# ran anyway: 0 of 15 cases. Now /dev-plan, /dev-implement and /dev-review ask this script FIRST and, when dev is
# closed, the person ONCE — before the agents that need the browser are spent.
#
# Not a second probe: the answer is env/be-lib.sh `remote_state` (the one be-status.sh, worktree-serve.sh and the
# board's probe cache use) + `remote_access`, which tells a WARP that is off from an Access session that expired.
#
#   dev-access.sh          → the last line is the verdict, exit 0 always (read the line):
#     READY: dev API відкритий (<host>)
#     NEEDS-DECISION (warp-off): <what to do>          WARP is not connected → `warp-cli connect`
#     NEEDS-DECISION (access-login): <what to do>      WARP is on, the Access session expired → `warp-cli debug
#                                                      access-reauth` + the Google login in the browser it opens
#     NEEDS-DECISION (dev-down): <what it is>          no answer at all — not a WARP matter
#
# What the phase does with NEEDS-DECISION (rules/flow-phase-report.md § 3 — a person's action): ONE AskUserQuestion
# with the line in plain words: `Увімкнув — перевір ще раз` · `Продовжити без браузера` (the phase goes on, every
# browser step is skipped and SAID: no rehearsal / no look at the screen / cases BLOCKED → the round PARTIAL) ·
# `Поки що зупинитися`. After «увімкнув» the script runs again: still NEEDS-DECISION → no browser agent starts,
# the same question again with the new line (it may now be access-login instead of warp-off).
# The agent never runs `warp-cli connect` / `access-reauth` itself: a VPN and a login are the person's.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=be-lib.sh
. "$HERE/be-lib.sh" || { echo "NEEDS-DECISION (dev-down): be-lib.sh не завантажився — стан dev невідомий"; exit 0; }
st="$(remote_access)"
case "$st" in
  up) echo "READY: dev API відкритий (${DEV_ACCESS_HOST:-$(remote_api 2>/dev/null)})" ;;
  warp-off|access-login) echo "NEEDS-DECISION ($st): dev API закритий входом Cloudflare Access — $(remote_hint "$st")" ;;
  *) echo "NEEDS-DECISION (dev-down): $(remote_hint down)" ;;
esac
exit 0
