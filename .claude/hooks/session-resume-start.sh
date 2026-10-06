#!/usr/bin/env bash
# session-resume-start.sh — SessionStart hook (matchers startup|resume|clear).
# SessionStart stdout is injected into the new session as context, so this prints the
# last session's work/_session.md (written by session-handoff-end.sh: /dev-exit's `## note` + the
# mechanical `## handoff`) — turning /exit → next start into a real handoff.
# Fail-OPEN: always exit 0. Prints NOTHING when there is no recent open work. No jq.
set -uo pipefail

INPUT=$(cat 2>/dev/null || true)
SOURCE=$(printf '%s' "$INPUT" | python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
except Exception:
    print(""); sys.exit()
print(d.get("source") or "")
' 2>/dev/null)

ROOT="${CLAUDE_PROJECT_DIR:-}"
if [ -z "$ROOT" ]; then
  SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
  ROOT="${SDIR%/.claude/hooks}"
fi
WORK="$ROOT/.claude/work"
SESSION="$WORK/_session.md"

# (0) Capability e2e suites red for more than 7 days. Nothing forces a local suite to run, so a red
#     one can sit for a month (balance-burnout-warning: 29 d on 2026-10-06) and every later run reads
#     "red as usual". One line per capability, only when there is one.
reds="$(python3 "$ROOT/.claude/scripts/e2e-record.py" stale-reds "$ROOT/.claude/e2e/.last-run.json" 7 2>/dev/null || true)"
if [ -n "$reds" ]; then
  echo "▸ e2e suites red for more than 7 days — /dev-e2e heal <capability> (REGRESSION vs STALE), or e2e.sh status:"
  printf '%s\n' "$reds" | sed 's/^/  🔴 /'
  echo
fi

[ -f "$SESSION" ] || exit 0
# age in days of a section, from the ISO stamp in its `## <name> — <ISO>` header; 999 when unknown
age() {
  python3 - "$SESSION" "$1" <<'PY' 2>/dev/null || echo 999
import re, sys
from datetime import datetime, timezone
m = re.search(r'^## ' + sys.argv[2] + r' — (\S+)', open(sys.argv[1], encoding="utf-8").read(), re.M)
t = datetime.fromisoformat(m.group(1).replace("Z", "+00:00"))
print(int((datetime.now(timezone.utc) - t).total_seconds() // 86400))
PY
}
section() { awk -v s="^## $1" '$0 ~ s {f=1; next} /^## /{f=0} f' "$SESSION" 2>/dev/null; }

# Build the resume block from two sources; print only what exists. Fail-open throughout.

# (1) Curated session note from /dev-exit — the session-level voice (survives non-worktree work).
#     Shown FIRST; only if fresh (<14d) and non-empty. Stale notes self-expire so they never mislead.
note="$(section note)"
if [ "$(age note)" -lt 14 ] && printf '%s' "$note" | grep -q '[^[:space:]]'; then
  echo "▸ Left by /dev-exit last session ($(grep -m1 -o '^## note — [^ ]*' "$SESSION" | cut -d' ' -f4)):"
  printf '%s\n\n' "$note"
fi

# (2) Mechanical open-work snapshot from session-handoff-end.sh — recent (<21d), real open work only.
if [ "$(age handoff)" -lt 21 ]; then
  open="$(section handoff | grep '^- ' | grep -v '^- (none)$' || true)"
  if [ -n "$open" ]; then
    echo "▸ Resume state from your last session:"
    printf '%s\n' "$open"
    echo "Each row ends with its ticket's last state.md phase line — or /dev-exit's 'note: … NEXT: …' when that is newer. Continue with the NEXT it names, else the phase command after that line (the status line carries it, k/10); /dev-spec-sync after a merge, /dev-ticket-close to sweep the cache."
  fi
fi
exit 0
