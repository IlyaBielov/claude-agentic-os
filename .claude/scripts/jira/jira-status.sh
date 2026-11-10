#!/usr/bin/env bash
# jira-status.sh — each local ticket's column on the Jira board, for the cockpit (env/board.sh `status`) and the
# status line's fallback rows.
# Run ONCE per session, detached, by hooks/session-resume-start.sh (startup only); never on a timer,
# never mid-session (the person's call, 2026-11-09: a status seen at the start is enough).
# Keys: every .worktrees/<KEY>/ and .claude/work/<KEY>/ — ONE search request for all of them.
# Writes ${XDG_RUNTIME_DIR:-/tmp}/istl-cache/jira-status, one line per key:
#   KEY<TAB>status name<TAB>status category key (new | indeterminate | done)
# board.sh and statusline.sh only READ that file. A failed or empty answer keeps the old file (tmp + mv).
# Read-only by construction: goes through jira-get.sh (GET only, creds never printed).
set -uo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="${SDIR%/.claude/scripts/jira}"
CACHE="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/jira-status"
mkdir -p "${CACHE%/*}" 2>/dev/null

keys=()
for d in "$ROOT"/.worktrees/*/ "$ROOT"/.claude/work/*/; do
  [[ -d "$d" ]] || continue; k=${d%/}; k=${k##*/}
  [[ "$k" =~ ^[A-Z]+-[0-9]+$ ]] || continue
  [[ " ${keys[*]} " == *" $k "* ]] || keys+=("$k")
done
(( ${#keys[@]} )) || { echo "READY: no tickets"; exit 0; }

list=$(IFS=,; echo "${keys[*]}")
tmp="$CACHE.tmp.$$"
timeout 20 bash "$SDIR/jira-get.sh" "/rest/api/3/search/jql?jql=key%20in%20(${list})&fields=status&maxResults=100" 2>/dev/null \
  | python3 -c '
import json, sys
try: d = json.load(sys.stdin)
except Exception: sys.exit(1)
rows = []
for i in d.get("issues") or []:
    st = (i.get("fields") or {}).get("status") or {}
    name = (st.get("name") or "").replace("\t", " ").strip()
    cat = (st.get("statusCategory") or {}).get("key") or ""
    key = i.get("key") or ""
    if key and name: rows.append(key + "\t" + name + "\t" + cat)
if not rows: sys.exit(1)
print("\n".join(rows))
' > "$tmp" && [[ -s "$tmp" ]] && mv "$tmp" "$CACHE"
rc=$?
rm -f "$tmp" 2>/dev/null
(( rc == 0 )) && echo "READY: ${#keys[@]} ticket(s)" || echo "ERROR: Jira status not refreshed (old cache kept)"
exit 0
