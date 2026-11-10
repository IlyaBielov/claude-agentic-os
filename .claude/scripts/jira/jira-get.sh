#!/usr/bin/env bash
# jira-get.sh </rest/...>
# Ad-hoc READ against the Jira REST API — the one sanctioned way for Claude (main loop or the
# jira-ticket agent) to reach an endpoint the other jira scripts don't cover, WITHOUT
# hand-rolling auth into a throwaway script each time. Thin front end over _jira-lib.sh's
# jira_get_json: GET only, by construction. Output: the JSON pretty-printed.
#
# Use it for one-off questions, NOT for anything jira-fetch.sh already writes into ticket.md
# (issue/comments/changelog/attachments/dev-panel/design-links/delta) — re-fetching those by
# hand is exactly the second-parser drift this layer was consolidated to remove.
#
# Examples:
#   jira-get.sh /rest/api/3/issue/ISTL-7393/transitions            # what states are reachable
#   jira-get.sh /rest/api/3/myself                                 # who am I authenticated as
#   jira-get.sh "/rest/api/3/search?jql=key=ISTL-7393&fields=summary,status"
#   jira-get.sh "/rest/dev-status/1.0/issue/summary?issueId=40764"  # dev panel rollup
#   jira-get.sh /rest/api/3/field | grep -i "story point"           # find a custom field id
#
# ⛔ Credentials: this script NEVER echoes JIRA_AUTH / JIRA_API_TOKEN — do not add anything
#    that would (no `set -x`, no printing the curl command). `.jira-creds` stays deny-listed:
#    sourcing it is fine, reading or printing it is not.
# ⛔ Writes are impossible here ON PURPOSE. The only sanctioned write is jira-upload.sh
#    (attach a file, outward-facing → human gate). A rare comment/transition goes through the
#    Atlassian MCP under a gate — never a second write path in bash, never unattended.
set -euo pipefail

API_PATH="${1:-}"

if [[ -z "$API_PATH" || $# -gt 1 ]]; then
  echo "usage: jira-get.sh </rest/...>" >&2
  exit 2
fi

# Guardrail: a REST read path only. A full URL, a bare relative path, or a non-/rest endpoint
# means the caller meant something else — fail loudly rather than hit a surprising host.
if [[ "$API_PATH" != /rest/* ]]; then
  echo "REFUSED: path must start with /rest/ (got: ${API_PATH%%\?*})" >&2
  echo "  the base comes from JIRA_BASE in .claude/.env — pass a PATH, never a full URL" >&2
  exit 2
fi

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
jira_load_creds

jira_get_json "$API_PATH" | python3 -c '
import sys, json
raw = sys.stdin.read()
try:
    d = json.loads(raw)
except Exception:
    # Not JSON (an HTML error page / proxy interstitial) — show it, do not pretend it parsed.
    sys.stderr.write("WARN: response is not JSON — showing the first 2000 chars\n")
    sys.stdout.write(raw[:2000] + "\n"); sys.exit(0)

# Distinguish a real API error from a valid body that merely HAS an "errors" key:
# dev-status returns {"errors": [], ...} on success, so only a NON-EMPTY error field counts.
if isinstance(d, dict):
    msgs = d.get("errorMessages") or []
    errs = d.get("errors")
    if msgs or (isinstance(errs, dict) and errs):
        sys.stderr.write("Jira API error: "
                         + json.dumps({"errorMessages": msgs, "errors": errs}, ensure_ascii=False)[:600]
                         + "\n  (check the key/path and your token access)\n")
        sys.exit(4)

print(json.dumps(d, ensure_ascii=False, indent=1))
'
