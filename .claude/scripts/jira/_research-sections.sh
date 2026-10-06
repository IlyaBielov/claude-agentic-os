#!/usr/bin/env bash
# _research-sections.sh — the closed section list of work/<KEY>/research.md. Sourced by research-write.sh,
# jira-verdict.sh, research-report.sh, jira-ctx-changed.sh; defines variables + one function only.
# Order = the fixed order research-write.sh writes the file in (facts first, then verdicts).

RESEARCH_FACTS="digest user-context analysis slack-sweep"
RESEARCH_VERDICTS="summary description custom-fields comments dev-panel changelog attachments related git slack overall"
RESEARCH_SECTIONS="$RESEARCH_FACTS $RESEARCH_VERDICTS related:<KEY>"
RESEARCH_PY_DIR="${BASH_SOURCE[0]%/*}"     # holds _research_md.py, the one `## section:` parser

# research_section_kind <name> → prints fact | verdict (related:<KEY> is a verdict); return 1 when unknown.
research_section_kind() {
  if [[ " $RESEARCH_FACTS " == *" $1 "* ]]; then echo fact
  elif [[ " $RESEARCH_VERDICTS " == *" $1 "* || "$1" =~ ^related:${JIRA_KEY_PAT:-[A-Z][A-Z0-9_]+-[0-9]+}$ ]]; then echo verdict
  else return 1; fi
}
