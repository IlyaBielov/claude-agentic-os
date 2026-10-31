#!/usr/bin/env bash
# cdt-prep.sh — everything a chrome-devtools MCP diagnosis needs before its first tool call, checked by a script.
#
# The chrome-devtools MCP explains WHY a number is bad (rules/flow-measurement.md § Diagnosis); perf.sh owns the numbers.
# A diagnosis run under other conditions than perf.sh's, on a page the login never reached, or next to a build
# explains a different load — and reads just as convincing. This script refuses those starts:
#   · the ticket's serve (port from .worktrees/.ports, never :4200) must answer;
#   · no perf.sh run and no heavy job (cold suite · ng build · e2e) may hold its lock — CPU contention inflates
#     every long task the trace attributes;
#   · a role's saved login (.claude/browser/.state/, this port else the newest — the JWT is not origin-bound) must
#     not be expired. The token goes into a JS file (0600, /tmp/claude-<uid>/istl-cdt/ — inside the server's
#     --filesystem-root=/tmp) that `evaluate_script {sourcePath, format: "script"}` runs, so it is never a tool
#     argument. localStorage AND the non-HttpOnly localhost cookies are carried: the GrowthBook sticky-bucket
#     cookie decides which experiment arm renders, the same arm perf.sh and playwright-cli see.
# A server-side dead token (a Log Out ends one) passes here and is caught by the landing check the
# rule demands: after navigating, `location.pathname` must be the route, not /auth/*.
#
# Usage: cdt-prep.sh <KEY> <role|guest>
# Prints the origin, the injection page, the emulate arguments that match perf.sh vitals (Pixel 7, CPU ×4) and the
# output dir work/<KEY>/perf/diag/. Last line: `READY: <login js | guest>` · `NEEDS-DECISION (busy: …)` · `ERROR: …`.
set -euo pipefail

SDIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="${SDIR%%/.claude/*}"
. "$SDIR/../lib/ws.sh"

KEY="${1:-}"; ROLE="${2:-}"
[[ -n "$KEY" && -n "$ROLE" ]] || { echo "ERROR: usage: cdt-prep.sh <KEY> <role|guest>"; exit 2; }
KEY="${KEY^^}"
[[ -d "$ROOT/.claude/work/$KEY" ]] || { echo "ERROR: no work/$KEY — /dev-research $KEY first"; exit 3; }

PORT="$(port_of "$KEY")"
[[ -n "$PORT" ]] || { echo "ERROR: $KEY has no port in .worktrees/.ports"; exit 3; }
port_listening "$PORT" || { echo "ERROR: the $KEY serve is not listening on :$PORT — /dev-serve $KEY"; exit 3; }

for l in perf heavy; do
  f="$(lock_path "$l")"
  if ! flock -n "$f" true 2>/dev/null; then
    echo "NEEDS-DECISION (busy: $l lock — $(cat "$f.holder" 2>/dev/null || echo '?')) — wait for it to end, then re-run"
    exit 0
  fi
done

ORIGIN="http://localhost:$PORT"
OUT="$ROOT/.claude/work/$KEY/perf/diag"; mkdir -p "$OUT"
echo "origin:   $ORIGIN  (inject on $ORIGIN/favicon.ico — no app boots there to overwrite the storage)"
echo "emulate:  {viewport: \"412x839x2.625,mobile,touch\", userAgent: \"Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.7827.55 Mobile Safari/537.36\", cpuThrottlingRate: 4}  (= perf.sh vitals)"
echo "files:    $OUT/  (absolute paths only — a relative one resolves outside the server's roots)"

if [[ "${ROLE,,}" == guest ]]; then echo "READY: guest"; exit 0; fi

STATES="$ROOT/.claude/browser/.state"
src="$STATES/localhost-$PORT/$ROLE.json"
[[ -f "$src" ]] || src="$(ls -t "$STATES"/localhost-*/"$ROLE".json 2>/dev/null | head -1 || true)"
[[ -n "$src" && -f "$src" ]] || { echo "ERROR: no saved '$ROLE' login on any port — log in once with playwright-cli and state-save it"; exit 3; }

left_h="$(python3 -I - "$src" <<'PY'
import base64, json, sys, time
s = json.load(open(sys.argv[1]))
tok = next((kv["value"] for o in s.get("origins", []) for kv in o.get("localStorage", []) if kv["name"] == "stl-auth-token"), "")
try:
    p = tok.strip('"').split(".")[1]; p += "=" * (-len(p) % 4)
    print(round((json.loads(base64.urlsafe_b64decode(p))["exp"] - time.time()) / 3600, 1))
except Exception:
    print("none")
PY
)"
[[ "$left_h" != none ]] || { echo "ERROR: $src holds no readable stl-auth-token"; exit 3; }
python3 -I -c 'import sys; sys.exit(0 if float(sys.argv[1]) > 0.25 else 1)' "$left_h" \
  || { echo "ERROR: the '$ROLE' token in $src expired (${left_h} h) — log in with playwright-cli and state-save it"; exit 3; }

dir="/tmp/claude-$(id -u)/istl-cdt"; mkdir -p -m 700 "$dir"
js="$dir/$KEY-$ROLE.js"
umask 077
jq -r '
  ([.origins[] | select(.origin | startswith("http://localhost:")) | .localStorage[]] | unique_by(.name)
     | map("localStorage.setItem(\(.name | tojson), \(.value | tojson));")[]),
  (.cookies[] | select(.domain == "localhost" and (.httpOnly | not))
     | "document.cookie = \((.name + "=" + .value + "; path=" + .path + "; SameSite=" + .sameSite
         + (if .expires > 0 then "; max-age=" + ((.expires - now) | floor | tostring) else "" end)) | tojson);")' "$src" > "$js"
echo "login:    '$ROLE' from ${src#"$ROOT/"} · token valid ${left_h} h more"
echo "READY: $js"
