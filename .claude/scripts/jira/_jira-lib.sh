#!/usr/bin/env bash
# _jira-lib.sh — shared Jira helpers, sourced by the jira-*.sh scripts (and dev-impact.sh). Functions only.
#
# Creds (never committed): .claude/.jira-creds
#   JIRA_EMAIL=you@ispeedtolead.com
#   JIRA_API_TOKEN=<token from id.atlassian.com/manage-profile/security/api-tokens>
#   JIRA_BASE=https://ispeedtolead.atlassian.net   # optional, this is the default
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

JIRA_KEY_PAT='[A-Z][A-Z0-9_]+-[0-9]+'
JIRA_DEFAULT_BASE='https://ispeedtolead.atlassian.net'

jira_root() {
  local d="${BASH_SOURCE[0]%/*}"
  [[ "$d" == /* ]] || d="$PWD/$d"
  printf '%s\n' "${d%%/.claude/*}"
}

jira_key() {
  local k="${1^^}"
  if [[ ! "$k" =~ ^${JIRA_KEY_PAT}$ ]]; then
    echo "ERROR: not an issue key: '${1}' (expected e.g. ISTL-1234)" >&2
    return 2
  fi
  printf '%s\n' "$k"
}

jira_work_dir() {
  local w; w="$(jira_root)/.claude/work/$1"
  if [[ "${2:-}" == --must-exist && ! -d "$w" ]]; then
    echo "ERROR: no $w — parse the ticket first (/dev-research $1)" >&2
    return 3
  fi
  printf '%s\n' "$w"
}

jira_base() {
  local f b=""
  f="$(jira_root)/.claude/.jira-creds"
  [[ -f "$f" ]] && b="$(sed -nE "s/^[[:space:]]*(export[[:space:]]+)?JIRA_BASE=[\"']?([^\"'[:space:]#]+).*/\\2/p" "$f" | head -1)"
  b="${b:-$JIRA_DEFAULT_BASE}"
  printf '%s\n' "${b%/}"
}

jira_load_creds() {
  JIRA_ROOT="$(jira_root)"
  local creds="$JIRA_ROOT/.claude/.jira-creds"
  if [[ ! -f "$creds" ]]; then
    echo "ERROR: no $creds — create it with JIRA_EMAIL / JIRA_API_TOKEN" >&2
    echo "  token: https://id.atlassian.com/manage-profile/security/api-tokens" >&2
    return 3
  fi
  # shellcheck disable=SC1090
  source "$creds"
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
