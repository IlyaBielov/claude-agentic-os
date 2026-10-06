#!/usr/bin/env bash
# jira-ctx-changed.sh — decide WHICH main-loop verdicts actually need rewriting this run.
#
# The main loop owns three verdict blocks (`git`, `slack`, `overall`). A verdict is an opinion ABOUT
# facts: if the facts (git.md · research.md § slack-sweep · § digest) are identical to the run that
# produced the verdict, the opinion stands and costs nothing — an unconditional rewrite is three Opus
# generations on every cached resume. This script is that comparison — deterministic, no network.
#
# Usage:
#   bash .claude/scripts/jira/jira-ctx-changed.sh <KEY>            # report only
#   bash .claude/scripts/jira/jira-ctx-changed.sh <KEY> --stamp    # record current hashes
#
# Call it AFTER git.md / the slack-sweep / the digest are final for the run and BEFORE writing any
# verdict; obey the `→ write:` line literally; call it again with --stamp once the verdicts
# are written (a stamp with a verdict left unwritten would suppress it forever).
#
# Last line is machine-readable:  → write: git slack overall   |   → write: none
set -euo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
# shellcheck source=_research-sections.sh
source "$SDIR/_research-sections.sh"

MODE="${2:-}"
if [[ -z "${1:-}" ]]; then
  echo "usage: jira-ctx-changed.sh <KEY> [--stamp]" >&2; exit 2
fi
KEY="$(jira_key "$1")" || exit 2
WORK="$(jira_work_dir "$KEY" --must-exist)" || exit 3
case "$MODE" in ""|--stamp) ;; *) echo "usage: jira-ctx-changed.sh <KEY> [--stamp]" >&2; exit 2 ;; esac

WORK="$WORK" MODE="$MODE" PY_DIR="$RESEARCH_PY_DIR" python3 <<'PYEOF'
import hashlib, os, re, sys
from datetime import datetime
sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["PY_DIR"])
import _research_md as R

WORK, MODE = os.environ["WORK"], os.environ["MODE"]
STAMP = os.path.join(WORK, ".ctx-hashes")
# Volatile keys carry a fresh ISO stamp on every run; hashed raw, every fact would look moved.
VOLATILE = re.compile(rb'^(generated|searched|fetched|scanned|refreshed|stamped|updated|now):')

def digest(lines):
    return hashlib.sha1(b"".join(l + b"\n" for l in lines)).hexdigest()[:12]

def split_lines(data):
    lines = data.split(b"\n")
    if lines[-1] == b"": lines.pop()
    return lines

def file_hash(path):
    # Only the leading `---` frontmatter block is filtered — a body line starting with one of the words stays.
    try: data = open(path, "rb").read()
    except FileNotFoundError: return "-"
    out, fm = [], False
    for i, ln in enumerate(split_lines(data)):
        if i == 0 and ln == b"---": fm = True; out.append(ln); continue
        if fm and ln == b"---": fm = False; out.append(ln); continue
        if fm and VOLATILE.search(ln): continue
        out.append(ln)
    return digest(out)

blocks, _ = R.parse(R.load(os.path.join(WORK, "research.md")))

PROD_ERR = "### Прод-помилки".encode("utf-8")
CODE_SPAN = re.compile(rb'`[^`]+`')

def stable(lines):
    # The slack-sweep's `### Прод-помилки` block restates a Datadog digest whose counts move every
    # day; hashed raw, the slack + overall verdicts would regenerate on every daily refresh. Inside it
    # only WHICH endpoint fails with WHICH code is a fact (its backticked spans); counts, clients,
    # p50 and the report date are not.
    out, prod = [], False
    for l in lines:
        if l.startswith(b"#"):
            prod = l.startswith(PROD_ERR)
            out.append(PROD_ERR if prod else l); continue
        out.append(b" ".join(CODE_SPAN.findall(l)) if prod else l)
    return out

def section_hash(name):
    # A section has no frontmatter of its own: volatile lines are dropped wherever they sit.
    if name not in blocks: return "-"
    body = R.strip_stamp(blocks[name]).rstrip("\n").encode("utf-8")
    return digest(stable([l for l in split_lines(body + b"\n") if not VOLATILE.search(l)]))

now = {"git": file_hash(os.path.join(WORK, "git.md")),
       "slack": section_hash("slack-sweep"),
       "digest": section_hash("digest")}

if MODE == "--stamp":
    with open(STAMP, "w", encoding="utf-8") as f:
        f.write(f"git {now['git']}\nslack {now['slack']}\ndigest {now['digest']}\n"
                f"stamped {datetime.now().astimezone().isoformat(timespec='seconds')}\n")
    print(f"→ stamped: git {now['git']} · slack {now['slack']} · digest {now['digest']}")
    sys.exit(0)

was = {}
try:
    for ln in open(STAMP, encoding="utf-8"):
        p = ln.split()
        if len(p) >= 2 and p[0] not in was: was[p[0]] = p[1]
except FileNotFoundError:
    pass

write = []
def check(sec, src, block):
    n, w = now[sec], was.get(sec, "")
    if n == "-":
        print(f"{sec}: n/a — no {src} this run (nothing to judge)")
    elif block not in blocks:
        print(f"{sec}: NEEDED — no verdict block yet"); write.append(sec)
    elif n != w:
        print(f"{sec}: NEEDED — {src} moved ({w or '-none'} → {n})"); write.append(sec)
    else:
        print(f"{sec}: SKIP — {src} unchanged bar its timestamp ({n}); the existing verdict stands")

check("git", "git.md", "git")
check("slack", "the slack-sweep", "slack")

# `overall` is a synthesis of all three, so ANY moved fact invalidates it.
moved = [s for s in ("git", "slack", "digest") if now[s] != was.get(s, "")]
if "overall" not in blocks:
    print("overall: NEEDED — no verdict block yet"); write.append("overall")
elif moved:
    print(f"overall: NEEDED — {' '.join(moved)} moved"); write.append("overall")
else:
    print("overall: SKIP — git/slack/digest all unchanged; the synthesis stands")

print("→ write: " + (" ".join(write) if write else "none"))
PYEOF
