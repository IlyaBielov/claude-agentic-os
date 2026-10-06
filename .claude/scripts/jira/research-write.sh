#!/usr/bin/env bash
# research-write.sh — the ONLY writer (and the sanctioned reader) of .claude/work/<KEY>/research.md
#
# research.md is the whole Research phase in ONE file. Every block is a `## section: <name>`; the file
# is rewritten in a FIXED section order (_research-sections.sh), so two tickets read the same way:
#
#   digest        the ≤25-line digest the human approved (main loop saves it; digest-editor polishes it)
#   user-context  the user's standing steers + gate decisions — APPEND-only (main loop, /dev-plan)
#   analysis      jira-ticket's judgment (### 3.1–3.5) — later judgments are APPENDED, never rewritten
#   slack-sweep   the distilled Slack sweep (main loop)
#   summary … overall   the per-section 💭 verdicts (see jira-verdict.sh — the `→` contract lives there)
#
# Why one script: up to FIVE writers touch this file in one run, concurrently (jira-ticket ·
# jira-captions · jira-related · digest-editor · the main loop). An upsert keyed by section name,
# serialized by flock, is the only write that survives that — a hand-edit drops a co-writer's block.
#
# Usage:
#   … | research-write.sh <KEY> <section>             # replace the block (body on stdin)
#   … | research-write.sh <KEY> <section> --append    # add to the block (user-context, analysis)
#   research-write.sh <KEY> <section> --delete
#   research-write.sh <KEY> <section> --get           # print the body (no _updated stamp); exit 1 if absent
#   research-write.sh <KEY> <section> --age           # minutes since the block was written; exit 1 if absent
#   research-write.sh <KEY> <section> --has           # exit 0 if the block exists
#
# Verdict sections must go through jira-verdict.sh (it enforces the `→` one-liner, then calls this).
set -euo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
# shellcheck source=_research-sections.sh
source "$SDIR/_research-sections.sh"

SECTION="${2:-}"; MODE="${3:-}"
if [[ -z "${1:-}" || -z "$SECTION" ]]; then
  echo "usage: research-write.sh <KEY> <section> [--append|--delete|--get|--age|--has]   # body on stdin" >&2
  echo "  sections: $RESEARCH_SECTIONS" >&2
  exit 2
fi
KEY="$(jira_key "$1")" || exit 2
if ! KIND="$(research_section_kind "$SECTION")"; then
  echo "ERROR: unknown section '$SECTION'" >&2
  echo "  allowed: $RESEARCH_SECTIONS" >&2
  exit 2
fi
case "$MODE" in ""|--append|--delete|--get|--age|--has) ;; *) echo "ERROR: unknown mode '$MODE'" >&2; exit 2;; esac
if [[ -z "$MODE" || "$MODE" == --append ]]; then
  if [[ "$KIND" == verdict && "${RESEARCH_VERDICT_OK:-}" != 1 ]]; then
    echo "REFUSED: '$SECTION' is a verdict — write it with jira-verdict.sh (it enforces the → one-liner)" >&2
    exit 2
  fi
  if [[ "$KIND" == fact && "${RESEARCH_VERDICT_OK:-}" == 1 ]]; then
    echo "REFUSED: '$SECTION' is a fact section, not a verdict — write it with research-write.sh" >&2
    exit 2
  fi
fi

WORK="$(jira_work_dir "$KEY")"
OUT="$WORK/research.md"
export PY_DIR="$RESEARCH_PY_DIR" OUT SECTION MODE KEY

# Read modes: no lock needed — the writer replaces the file atomically (tmp + rename).
if [[ "$MODE" == --get || "$MODE" == --age || "$MODE" == --has ]]; then
  [[ -f "$OUT" ]] || exit 1
  python3 - <<'PYEOF'
import os, sys
from datetime import datetime, timezone
sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["PY_DIR"])
import _research_md as R
blocks, _ = R.parse(R.load(os.environ["OUT"]))
sec, mode = os.environ["SECTION"], os.environ["MODE"]
if sec not in blocks: sys.exit(1)
body = blocks[sec]
if mode == "--has": sys.exit(0)
if mode == "--age":
    st = R.stamp(body)
    if not st: print("-"); sys.exit(0)
    print(int((datetime.now(timezone.utc) - datetime.fromisoformat(st)).total_seconds() // 60)); sys.exit(0)
print(R.strip_stamp(body))
PYEOF
  exit $?
fi

WORK="$(jira_work_dir "$KEY" --must-exist)" || exit 3

# The body goes through a temp file, not the environment (an env var caps at 128 KB).
BODY_FILE="$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/research-body.XXXXXX")"
trap 'rm -f "$BODY_FILE"' EXIT
if [[ "$MODE" != --delete ]]; then
  cat > "$BODY_FILE"
  grep -q '[^[:space:]]' "$BODY_FILE" || { echo "ERROR: empty body for '$SECTION' (use --delete to remove)" >&2; exit 2; }
fi

# SERIALIZE — read-modify-write of the WHOLE file; concurrent writers are the normal case.
LOCK="${XDG_RUNTIME_DIR:-/tmp}/istl-locks/research-$KEY.lock"; mkdir -p "${LOCK%/*}"
if command -v flock >/dev/null 2>&1; then
  exec 9>"$LOCK"
  flock -w 30 9 || { echo "ERROR: timed out (30s) waiting for the research.md lock" >&2; exit 4; }
fi

BODY_FILE="$BODY_FILE" FACTS="$RESEARCH_FACTS" VERDICTS="$RESEARCH_VERDICTS" KIND="$KIND" python3 <<'PYEOF'
import os, re, sys
from datetime import datetime, timezone
sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["PY_DIR"])
import _research_md as R

KEY, SECTION, OUT, MODE = os.environ["KEY"], os.environ["SECTION"], os.environ["OUT"], os.environ["MODE"]
FACTS, VERDICTS = os.environ["FACTS"].split(), os.environ["VERDICTS"].split()
now = datetime.now(timezone.utc).isoformat(timespec="seconds")

blocks, seen = R.parse(R.load(OUT))

if MODE == "--delete":
    if SECTION not in blocks: sys.stderr.write(f"· no '{SECTION}' block — nothing to delete\n")
    blocks.pop(SECTION, None)
else:
    text = open(os.environ["BODY_FILE"], encoding="utf-8").read().strip("\n")
    if os.environ["KIND"] == "verdict":
        # a verdict body is prose: a heading inside it would nest under the section header
        text = re.sub(r'^#{1,6}\s.*$', lambda m: m.group(0).lstrip('# '), text, flags=re.M)
    else:
        # a fact body may carry structure, but only BELOW the section level (### and deeper)
        text = re.sub(r'^(#{1,2})(\s)', r'###\2', text, flags=re.M)
    if MODE == "--append" and SECTION in blocks:
        text = R.strip_stamp(blocks[SECTION]).rstrip("\n") + "\n\n" + text
    blocks[SECTION] = f"_updated: {now}_\n\n{text}"

# FIXED order: facts → verdicts (related:<KEY> right after related) → anything unknown, as found
order = [s for s in FACTS if s in blocks]
for v in VERDICTS:
    if v in blocks: order.append(v)
    if v == "related": order += sorted(s for s in blocks if s.startswith("related:"))
order += [s for s in seen if s in blocks and s not in order]

tmp = OUT + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    f.write(f"---\nticket: {KEY}\ngenerated: {now}\nsource: research-write.sh\nschema: 2\n---\n")
    f.write("<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->\n")
    for name in order:
        f.write(f"\n## section: {name}\n{blocks[name]}\n")
os.replace(tmp, OUT)
verb = {"--delete": "deleted", "--append": "appended"}.get(MODE, "saved")
sys.stderr.write(f"→ research '{SECTION}' {verb} · {len(order)} section(s) in {OUT}\n")
PYEOF
