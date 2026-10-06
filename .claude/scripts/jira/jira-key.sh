#!/usr/bin/env bash
# jira-key.sh <jira-url | KEY>
# Normalizes whatever the user pasted into a bare issue KEY on stdout (exit 0), or REFUSES
# with a reason on stderr (exit 2). Offline — no API call; the host check reads only JIRA_BASE
# (jira_base: the one key from the creds file, else the default host), never the token.
#
# Accepts, among others:
#   https://ispeedtolead.atlassian.net/browse/ISTL-7393
#   https://…/browse/ISTL-7393?focusedCommentId=12345
#   https://…/jira/software/c/projects/ISTL/boards/12?selectedIssue=ISTL-7393
#   https://…/jira/software/projects/ISTL/issues/ISTL-7393
#   istl-7393        → ISTL-7393        (case-normalized)
#   ISTL-7393
set -euo pipefail

ARG="${1:-}"
if [[ -z "$ARG" ]]; then
  echo "usage: jira-key.sh <jira-url | KEY>" >&2
  exit 2
fi

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"

# Host guard: a link from a DIFFERENT Jira site would silently resolve against our base and
# fetch the wrong issue (or 404 confusingly). Refuse instead of guessing.
if [[ "$ARG" =~ ^https?:// ]]; then
  ARG_HOST="$(printf '%s' "$ARG" | sed -E 's#^https?://([^/]+).*#\1#')"
  BASE_HOST="$(jira_base | sed -E 's#^https?://([^/]+).*#\1#')"
  if [[ -n "$BASE_HOST" && "${ARG_HOST,,}" != "${BASE_HOST,,}" ]]; then
    echo "REFUSED: link points at '$ARG_HOST' but this workspace is wired to '$BASE_HOST'." >&2
    echo "  If that is intentional, pass the bare KEY instead." >&2
    exit 2
  fi
fi

# Match against an upper-cased copy so a lower-cased paste still resolves.
UP="${ARG^^}"
KEYRE="$JIRA_KEY_PAT"

KEY=""
# Ordered by how explicitly each shape names the issue — a board URL can contain the project
# key AND the issue key, so `selectedIssue=` must win over a loose scan.
for pat in \
  "/BROWSE/($KEYRE)" \
  "[?&]SELECTEDISSUE=($KEYRE)" \
  "[?&]ISSUEKEY=($KEYRE)" \
  "/ISSUES/($KEYRE)" \
  "^($KEYRE)$" \
  "($KEYRE)"
do
  if [[ "$UP" =~ $pat ]]; then
    KEY="${BASH_REMATCH[1]}"
    break
  fi
done

if [[ -z "$KEY" ]]; then
  echo "REFUSED: no issue key found in: $ARG" >&2
  echo "  expected a KEY like ISTL-7393 or a Jira issue URL containing one" >&2
  exit 2
fi

printf '%s\n' "$KEY"
