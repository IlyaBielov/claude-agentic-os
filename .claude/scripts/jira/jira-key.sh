#!/usr/bin/env bash
# jira-key.sh <jira-url | KEY>
# Normalizes whatever the user pasted into a bare issue KEY on stdout (exit 0), or REFUSES
# with a reason on stderr (exit 2). Offline — no API call; the host check reads only JIRA_BASE.
# The parser is _jira-lib.sh jira_key_from (scripts that source the lib call it without a fork).
#
# Accepts, among others:
#   https://ispeedtolead.atlassian.net/browse/ISTL-7393
#   https://…/browse/ISTL-7393?focusedCommentId=12345
#   https://…/jira/software/c/projects/ISTL/boards/12?selectedIssue=ISTL-7393
#   https://…/jira/software/projects/ISTL/issues/ISTL-7393
#   istl-7393        → ISTL-7393        (case-normalized)
#   ISTL-7393
set -euo pipefail
# shellcheck source=_jira-lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/_jira-lib.sh"
jira_key_from "${1:-}"
