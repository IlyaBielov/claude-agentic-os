#!/usr/bin/env bash
# _jira-lib.sh — shared Jira helpers, sourced by the jira-*.sh scripts (and dev-impact.sh). Functions only.
#
# Creds (never committed): .claude/.env — the one secrets file of the Agentic OS (2026-11-05)
#   JIRA_EMAIL=you@ispeedtolead.com
#   JIRA_API_TOKEN=<token from id.atlassian.com/manage-profile/security/api-tokens>
#   JIRA_BASE=https://ispeedtolead.atlassian.net   # optional, this is the default
#   (the ISTL_* test-account lines beside them: rules/flow-dev-db.md § Test accounts)
# The file is PARSED, never sourced: only the JIRA_* lines are read, so other secrets in .env never enter
# a Jira script's environment and a non-shell line cannot run.
# Auth = Basic (email:api_token), works headless.
#
#   jira_root                       workspace root (parent of .claude/) — string cut, no git fork
#   jira_key <arg>                  upper-cased KEY on stdout, or an error + return 2 (also guards path escapes)
#   jira_work_dir <KEY> [--must-exist]  .claude/work/<KEY>; --must-exist → error + return 3 when absent
#   jira_base                       JIRA_BASE without sourcing the creds file (narrow read of that one key)
#   jira_load_creds                 exports JIRA_EMAIL JIRA_API_TOKEN JIRA_BASE JIRA_AUTH JIRA_ROOT
#   jira_curl <curl args…>          curl with auth, timeouts, transient retries (timeout/408/429/5xx — never a 4xx),
#                                   --fail-with-body; JIRA_MAX_TIME (s) overrides 30; JIRA_RETRY=0 disables retries
#   jira_curl_body <curl args…>     jira_curl whose body reaches stdout exactly once, retries or not
#   jira_get_json <path?query>      GET JSON from $JIRA_BASE<path>

# shellcheck source=../lib/ws.sh
. "${BASH_SOURCE[0]%/*}/../lib/ws.sh"   # ws_root · lock_path · KEY_PAT — one definition for every script
JIRA_KEY_PAT="$KEY_PAT"
JIRA_DEFAULT_BASE='https://ispeedtolead.atlassian.net'

jira_root() { ws_root; }

jira_key() {
  local k="${1^^}"
  if [[ ! "$k" =~ ^${JIRA_KEY_PAT}$ ]]; then
    echo "ERROR: not an issue key: '${1}' (expected e.g. ISTL-1234)" >&2
    return 2
  fi
  printf '%s\n' "$k"
}

# jira_key_from <jira-url | KEY | text> → the bare KEY (exit 0), or REFUSED on stderr (exit 2). Offline; a link to
# another Jira host is refused (it would resolve against our base and fetch the wrong issue). jira-key.sh wraps it.
jira_key_from() {
  local arg="${1:-}" up pat ah bh
  [[ -n "$arg" ]] || { echo "usage: jira-key.sh <jira-url | KEY>" >&2; return 2; }
  if [[ "$arg" =~ ^https?:// ]]; then
    ah="$(sed -E 's#^https?://([^/]+).*#\1#' <<<"$arg")"; bh="$(jira_base | sed -E 's#^https?://([^/]+).*#\1#')"
    if [[ -n "$bh" && "${ah,,}" != "${bh,,}" ]]; then
      echo "REFUSED: link points at '$ah' but this workspace is wired to '$bh'." >&2
      echo "  If that is intentional, pass the bare KEY instead." >&2
      return 2
    fi
  fi
  up="${arg^^}"   # a lower-cased paste still resolves
  # ordered by how explicitly each shape names the issue: a board URL holds the project key AND the issue key
  for pat in "/BROWSE/($JIRA_KEY_PAT)" "[?&]SELECTEDISSUE=($JIRA_KEY_PAT)" "[?&]ISSUEKEY=($JIRA_KEY_PAT)" \
             "/ISSUES/($JIRA_KEY_PAT)" "^($JIRA_KEY_PAT)$" "($JIRA_KEY_PAT)"; do
    [[ "$up" =~ $pat ]] && { printf '%s\n' "${BASH_REMATCH[1]}"; return 0; }
  done
  echo "REFUSED: no issue key found in: $arg" >&2
  echo "  expected a KEY like ISTL-7393 or a Jira issue URL containing one" >&2
  return 2
}

jira_work_dir() {
  local w; w="$(jira_root)/.claude/work/$1"
  if [[ "${2:-}" == --must-exist && ! -d "$w" ]]; then
    echo "ERROR: no $w — parse the ticket first (/dev-research $1)" >&2
    return 3
  fi
  printf '%s\n' "$w"
}

# jira_creds_file → .claude/.env; returns 1 (path still printed) when it is missing or has no JIRA_API_TOKEN line.
jira_creds_file() {
  local f; f="$(jira_root)/.claude/.env"
  printf '%s\n' "$f"
  [[ -f "$f" ]] && grep -qE '^[[:space:]]*(export[[:space:]]+)?JIRA_API_TOKEN=' "$f"
}

# _jira_env_val <file> <NAME> → the value of the last NAME= line (export prefix and quotes stripped); never sourced
_jira_env_val() {
  sed -nE "s/^[[:space:]]*(export[[:space:]]+)?$2=[\"']?([^\"'[:space:]#]*).*/\\2/p" "$1" | tail -1
}

jira_base() {
  local f b=""
  f="$(jira_creds_file)" && b="$(_jira_env_val "$f" JIRA_BASE)"
  b="${b:-$JIRA_DEFAULT_BASE}"
  printf '%s\n' "${b%/}"
}

jira_load_creds() {
  JIRA_ROOT="$(jira_root)"
  local creds
  if ! creds="$(jira_creds_file)"; then
    echo "ERROR: no Jira creds in $creds — add JIRA_EMAIL / JIRA_API_TOKEN lines" >&2
    echo "  token: https://id.atlassian.com/manage-profile/security/api-tokens" >&2
    return 3
  fi
  JIRA_EMAIL="${JIRA_EMAIL:-$(_jira_env_val "$creds" JIRA_EMAIL)}"
  JIRA_API_TOKEN="${JIRA_API_TOKEN:-$(_jira_env_val "$creds" JIRA_API_TOKEN)}"
  JIRA_BASE="${JIRA_BASE:-$(_jira_env_val "$creds" JIRA_BASE)}"
  JIRA_BASE="${JIRA_BASE:-$JIRA_DEFAULT_BASE}"; JIRA_BASE="${JIRA_BASE%/}"
  if [[ -z "${JIRA_EMAIL:-}" || -z "${JIRA_API_TOKEN:-}" ]]; then
    echo "ERROR: $creds is missing JIRA_EMAIL or JIRA_API_TOKEN" >&2
    return 3
  fi
  JIRA_AUTH="$JIRA_EMAIL:$JIRA_API_TOKEN"
  export JIRA_EMAIL JIRA_API_TOKEN JIRA_BASE JIRA_AUTH JIRA_ROOT
}

# Never echo the command or JIRA_AUTH (no set -x here). An unbounded curl hangs a whole /dev-research run.
jira_curl() {
  curl -sS --connect-timeout 10 --max-time "${JIRA_MAX_TIME:-30}" --retry "${JIRA_RETRY:-2}" \
       --fail-with-body -u "$JIRA_AUTH" "$@"
}

# jira_curl_body <curl args…> → the response body on stdout, curl's exit code as status. The body goes
# through a file: curl truncates a file on retry, but appends every retried error body to stdout.
jira_curl_body() {
  local tmp rc=0
  tmp="$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/jira-body.XXXXXX")" || return 1
  jira_curl -o "$tmp" "$@" || rc=$?
  cat "$tmp"; rm -f "$tmp"
  return "$rc"
}

jira_get_json() {
  jira_curl_body -H "Accept: application/json" "$JIRA_BASE$1"
}
