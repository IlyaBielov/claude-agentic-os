#!/usr/bin/env bash
# session-resume-start.sh — SessionStart hook (matchers startup|resume|clear).
# SessionStart stdout is injected into the new session as context, so this prints the
# last session's work/_session.md (written by session-handoff-end.sh: /dev-exit's `## note` + the
# mechanical `## handoff`) — turning /exit → next start into a real handoff.
# Fail-OPEN: always exit 0. Prints NOTHING when there is no recent open work. No jq.
# Also names the OTHER live sessions and their tickets (os-rebuild 3.6) — the cockpit's claims, see below.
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
SESSION_ID=$(printf '%s' "$INPUT" | python3 -c '
import sys, json
try:
    print(json.load(sys.stdin).get("session_id") or "")
except Exception:
    print("")
' 2>/dev/null)

ROOT="${CLAUDE_PROJECT_DIR:-}"
if [ -z "$ROOT" ]; then
  SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
  ROOT="${SDIR%/.claude/hooks}"
fi
WORK="$ROOT/.claude/work"
SESSION="$WORK/_session.md"

# (The "capability suites red for > 7 days" block went with the frozen .claude/e2e suite, 2026-10-12:
#  nothing in the flow runs it any more, so its last reds would stand forever. A ticket's tests in the
#  company e2e repo surface through the handoff rows below — `e2e-tests N uncommitted · M unpushed`.)

# A new session starts on fresh local main / dev in every workspace repo (scripts/ticket/sync-refs.sh): detached,
# so the network never delays the start; ff-only, a checked-out branch moves only in the clean FE checkout.
if [ "$SOURCE" = "startup" ] && [ -f "$ROOT/.claude/scripts/ticket/sync-refs.sh" ]; then
  ( setsid bash "$ROOT/.claude/scripts/ticket/sync-refs.sh" --quiet >/dev/null 2>&1 & ) 2>/dev/null || true
fi
# Each ticket's column on the Jira board for the cockpit (and the status line's fallback rows) — once per session, detached (scripts/jira/jira-status.sh).
if [ "$SOURCE" = "startup" ] && [ -f "$ROOT/.claude/scripts/jira/jira-status.sh" ]; then
  ( setsid bash "$ROOT/.claude/scripts/jira/jira-status.sh" >/dev/null 2>&1 & ) 2>/dev/null || true
fi

# Other live sessions (os-rebuild 3.6): the cockpit's claims (mods/istl-cockpit — a heartbeat every 15 s, a claim
# older than 90 s is a session that is gone), each with its ticket's last phase line from state.md. The rules they
# bind: CLAUDE.md § What binds — one KEY in one session, no OS edits beside a live ticket, one heavy phase at a time.
others="$(python3 - "${XDG_RUNTIME_DIR:-/tmp}/istl-cache/claims" "$WORK" "$SESSION_ID" <<'PY' 2>/dev/null || true
import json, os, re, sys, time
d, work, me = sys.argv[1], sys.argv[2], sys.argv[3]
out = []
for n in (sorted(os.listdir(d)) if os.path.isdir(d) else []):
    if not n.endswith(".json") or n[:-5] == me:
        continue
    try:
        c = json.load(open(os.path.join(d, n), encoding="utf-8"))
    except Exception:
        continue
    key = c.get("key") or ""
    if not re.fullmatch(r"[A-Z]+-[0-9]+", key) or time.time() - float(c.get("at") or 0) > 90:
        continue
    phase = ""
    try:
        for line in open(os.path.join(work, key, "state.md"), encoding="utf-8"):
            m = re.match(r"^([a-z-]+ (?:started|done|gate)\b[^:]*):", line)
            if m:
                phase = m.group(1)
    except Exception:
        pass
    out.append(f"{key} — {phase or 'фаза невідома'}")
print("; ".join(out))
PY
)"
if [ -n "$others" ]; then
  echo "▸ Інші сесії: $others."
  echo "Один KEY — в одній сесії; правки OS не під час тікета в іншій сесії; checkout-тікети не у verify одночасно; один тікет у важкій фазі (implement · review · merge), другий — у research / plan / на гейті (CLAUDE.md § What binds)."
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
    echo "Each row ends with its ticket's last state.md phase line — or /dev-exit's 'note: … NEXT: …' when that is newer. Continue with the NEXT it names, else the phase command after that line (the cockpit card and the status line's ticket row carry it, k/6) — except a gated step's done with no gate answer (plan / review done, the 🔒 on its card): run that SAME step's command, which shows its gate again, never the next one (its first action would approve what the person never saw); /dev-close after a merge (retro, spec, teardown), /dev-sweep to sweep the cache."
  fi
fi
exit 0
