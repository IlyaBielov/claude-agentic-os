#!/usr/bin/env bash
# research-write.sh — the ONLY writer (and the sanctioned reader) of .claude/work/<KEY>/research.md
#
# research.md is the whole Research phase in ONE file. Every block is a `## section: <name>`; the file
# is rewritten in a FIXED section order (_research-sections.sh), so two tickets read the same way:
#
#   digest        the ≤25-line digest the human approved (jira-ticket saves it)
#   user-context  the user's standing steers + gate decisions — APPEND-only (main loop, /dev-plan)
#   analysis      jira-ticket's judgment (### 3.1–3.5) — later judgments are APPENDED, never rewritten
#   slack-sweep   the distilled Slack sweep (jira-slack)
#   summary … overall   the per-section 💭 verdicts — each LEADS with one `→ ` line ≤160 chars (enforced below)
#
# Why one script: up to FIVE writers touch this file in one run, concurrently (jira-ticket · jira-slack ·
# jira-captions · jira-related · the main loop). An upsert keyed by section name,
# serialized by flock, is the only write that survives that — a hand-edit drops a co-writer's block.
#
# Usage:
#   … | research-write.sh <KEY> <section>             # replace the block (body on stdin)
#   … | research-write.sh <KEY> <section> --append    # add to the block (user-context, analysis)
#   research-write.sh <KEY> <section> --get           # print the body (no _updated stamp); exit 1 if absent
#   research-write.sh <KEY> <section> --has           # exit 0 if the block exists
#
#   echo "→ …" | research-write.sh <KEY> overall     # a verdict: the same call, the `→` contract is checked
set -euo pipefail
export LC_ALL=C.UTF-8     # ${#FIRST} must count characters, not bytes (Ukrainian is 2 bytes a letter)

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
# shellcheck source=_research-sections.sh
source "$SDIR/_research-sections.sh"

SECTION="${2:-}"; MODE="${3:-}"
if [[ -z "${1:-}" || -z "$SECTION" ]]; then
  echo "usage: research-write.sh <KEY> <section> [--append|--get|--has]   # body on stdin" >&2
  echo "  sections: $RESEARCH_SECTIONS" >&2
  exit 2
fi
KEY="$(jira_key "$1")" || exit 2
if ! KIND="$(research_section_kind "$SECTION")"; then
  echo "ERROR: unknown section '$SECTION'" >&2
  echo "  allowed: $RESEARCH_SECTIONS" >&2
  exit 2
fi
case "$MODE" in ""|--append|--get|--has) ;; *) echo "ERROR: unknown mode '$MODE'" >&2; exit 2;; esac
WORK="$(jira_work_dir "$KEY")"
OUT="$WORK/research.md"
export PY_DIR="$RESEARCH_PY_DIR" OUT SECTION MODE KEY

# Read modes: no lock needed — the writer replaces the file atomically (tmp + rename).
if [[ "$MODE" == --get || "$MODE" == --has ]]; then
  [[ -f "$OUT" ]] || exit 1
  python3 - <<'PYEOF'
import os, sys
sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["PY_DIR"])
import _research_md as R
blocks, _ = R.parse(R.load(os.environ["OUT"]))
sec, mode = os.environ["SECTION"], os.environ["MODE"]
if sec not in blocks: sys.exit(1)
body = blocks[sec]
if mode == "--has": sys.exit(0)
print(R.strip_stamp(body))
PYEOF
  exit $?
fi

# user-context may come first on a ticket's first visit (/dev-research KEY "контекст" — A2 runs before A3 creates
# the work dir; until 2026-11-05 that call ended in exit 3). Every other section needs a researched ticket.
[[ "$SECTION" == user-context ]] && mkdir -p "$WORK"
WORK="$(jira_work_dir "$KEY" --must-exist)" || exit 3

# The body goes through a temp file, not the environment (an env var caps at 128 KB).
BODY_FILE="$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/research-body.XXXXXX")"
trap 'rm -f "$BODY_FILE"' EXIT
cat > "$BODY_FILE"
grep -q '[^[:space:]]' "$BODY_FILE" || { echo "ERROR: empty body for '$SECTION'" >&2; exit 2; }

# A VERDICT must LEAD with ONE `→ ` line, ≤160 characters — the single sentence research-report.sh prints;
# detail goes after a blank line and stays on disk. (Until 2026-11-04 this lived in jira-verdict.sh, a
# second writer every agent had to remember; one writer, one contract.)
if [[ "$KIND" == verdict ]]; then
  [[ "$MODE" != --append ]] || { echo "REFUSED: a verdict is replaced, never appended — drop --append" >&2; exit 2; }
  FIRST="$(awk '/[^[:space:]]/{print; exit}' "$BODY_FILE")"
  if [[ "$FIRST" != "→ "* ]]; then
    echo "REFUSED: verdict '$SECTION' must LEAD with a one-line takeaway." >&2
    echo "  expected first line:  → <одне речення, ≤160 символів>" >&2
    echo "  got:                  ${FIRST:0:70}" >&2
    echo "  Detail goes AFTER a blank line; the report shows the → line and hides the rest." >&2
    exit 2
  fi
  N=${#FIRST}     # characters, not bytes: LC_ALL=C.UTF-8 at the top
  if (( N > 162 )); then
    echo "REFUSED: verdict '$SECTION' takeaway is $((N-2)) chars — max 160." >&2
    echo "  ${FIRST:0:80}…" >&2
    echo "  Cut it to one sentence; move the rest below a blank line." >&2
    exit 2
  fi
fi

# SERIALIZE — read-modify-write of the WHOLE file; concurrent writers are the normal case.
# No flock → no write: an unserialized upsert is exactly the lost block this script exists to prevent.
command -v flock >/dev/null 2>&1 || { echo "ERROR: flock missing — research.md is never written unlocked" >&2; exit 4; }
exec 9>"$(lock_path "research-$KEY")"
flock -w 30 9 || { echo "ERROR: timed out (30s) waiting for the research.md lock" >&2; exit 4; }

BODY_FILE="$BODY_FILE" FACTS="$RESEARCH_FACTS" VERDICTS="$RESEARCH_VERDICTS" KIND="$KIND" python3 <<'PYEOF'
import os, re, sys
from datetime import datetime, timezone
sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["PY_DIR"])
import _research_md as R

KEY, SECTION, OUT, MODE = os.environ["KEY"], os.environ["SECTION"], os.environ["OUT"], os.environ["MODE"]
FACTS, VERDICTS = os.environ["FACTS"].split(), os.environ["VERDICTS"].split()
now = datetime.now(timezone.utc).isoformat(timespec="seconds")

blocks, seen = R.parse(R.load(OUT))
# the digest being replaced is kept beside the file: research-report.sh checks the new one dropped no criterion
# and no decision without naming who removed it (2026-11-06, rationale/os-2026-11.md § 2, P5 — the new base may not be worse)
if SECTION == "digest" and MODE != "--append" and "digest" in blocks:
    with open(os.path.join(os.path.dirname(OUT), ".digest.prev"), "w", encoding="utf-8") as f:
        f.write(R.strip_stamp(blocks["digest"]).rstrip("\n") + "\n")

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
    f.write("<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->\n")
    for name in order:
        f.write(f"\n## section: {name}\n{blocks[name]}\n")
os.replace(tmp, OUT)
verb = {"--append": "appended"}.get(MODE, "saved")
sys.stderr.write(f"→ research '{SECTION}' {verb} · {len(order)} section(s) in {OUT}\n")
PYEOF
