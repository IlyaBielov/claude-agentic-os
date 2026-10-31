#!/usr/bin/env bash
# research-report.sh <KEY> — print the research report block the main loop pastes into its message.
#
# Deterministic: no network, no creds, no judgment. It re-presents what the run wrote to work/<KEY>/
# in ONE fixed skeleton so two parses of two tickets read the same way:
#   1. research.md § digest verbatim (the judge's ≤25-line TL;DR, polished by digest-editor)
#   2. `git:` — ONE line from git.md's frontmatter (the fact the judge cannot carry)
#   3. 💭 verdicts — the `→` one-liners only (git · slack · attachments · related · overall),
#      the detail paragraphs stay on disk in research.md
#   4. attachment captions from attachments/INDEX.md
# stdout = markdown for the assistant message. stderr = `▲ digest:` lint (canon violations the
# caller forwards to digest-editor) and `▲ verdict:` gaps (a writer that ran but wrote nothing).
# Exit 0 always once research.md has a digest; REFUSED (2) without it.
set -euo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
# shellcheck source=_research-sections.sh
source "$SDIR/_research-sections.sh"
KEY="$(jira_key "${1:?usage: research-report.sh <KEY>}")" || exit 2
WORK="$(jira_work_dir "$KEY")"

PY_DIR="$RESEARCH_PY_DIR" FACTS="$RESEARCH_FACTS" python3 - "$WORK" "$KEY" <<'PYEOF'
import sys, os, re
sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["PY_DIR"])
import _research_md as R

WORK, KEY = sys.argv[1], sys.argv[2]

def read(name):
    p = os.path.join(WORK, name)
    if not os.path.isfile(p): return None
    return open(p, encoding="utf-8", errors="replace").read()

warn = lambda s: sys.stderr.write(s + "\n")

# ── 1. digest — verbatim, plus the canon lint (the digest-editor's contract) ──────────────
BLOCKS, BLOCK_ORDER = R.parse(read("research.md") or "")
if "digest" not in BLOCKS:
    sys.stderr.write(f"REFUSED: no digest in {WORK}/research.md — run the research fan-out first\n"); sys.exit(2)
digest = R.strip_stamp(BLOCKS["digest"]).rstrip("\n")
DG_KEYS = ('parse', 'title', 'body', 'context', '🔴 signals', '❓ uncertainties',
           'design', 'PR', 'completeness', 'gate', 'artifacts')
CANON_LABELS = ('Статус', 'Критерії приймання', 'AC', 'Проблема', 'Варіанти фіксу',
                'Пул реквести', 'Рішення', 'Коментарі')  # 'AC' = legacy alias · 'Коментарі' = PLAN_BUDGET's comment verdicts
dg, cur = {'header': []}, 'header'
for ln in digest.split("\n"):
    if ln.strip().startswith("```"): continue
    hit = next((k for k in DG_KEYS if ln.startswith(k + ":")), None)
    if hit: cur = hit; dg[hit] = [ln[len(hit) + 1:].strip()]
    else:   dg.setdefault(cur, []).append(ln.strip())
for k in DG_KEYS:
    if k not in dg and k != 'artifacts':
        warn(f"▲ digest: missing key `{k}:`")
for x in dg.get('body', []):
    m = re.match(r'^- ([^:\[\]]{1,40}):', (x or '').strip())
    if m and m.group(1) not in CANON_LABELS:
        warn(f"▲ digest: non-canonical body label `{m.group(1)}`")
pv = " ".join(x for x in dg.get('parse', []) if x).strip()
if not re.match(r'^(CACHED|DELTA|FULL|UNVERIFIED)(\s*\([^)]*\))?$', pv):
    warn("▲ digest: `parse:` carries prose beyond the template")

out = [digest, ""]

# ── 2. git: one line from git.md's frontmatter ─────────────────────────────────────────────
git = read("git.md")
if git:
    fm = {}
    m = re.match(r'^---\n(.*?)\n---', git, re.S)
    if m:
        for ln in m.group(1).split("\n"):
            if ":" in ln:
                k, v = ln.split(":", 1); fm[k.strip()] = v.strip()
    in_main = {'yes': 'так', 'no': 'ні', 'partial': 'частково'}.get(fm.get('in_main', ''), fm.get('in_main', '?'))
    out.append(f"git: {fm.get('decision','?')} `{fm.get('branch','?')}` — {fm.get('branches','?')} гілк. · "
               f"{fm.get('commits','?')} ком. · {fm.get('prs','?')} PR · у main: {in_main}")
else:
    out.append("git: ▲ git.md відсутній — git-context.sh не запускався")

# ── 3. verdicts — the `→` one-liners in a fixed order ──────────────────────────────────────
FACTS = os.environ["FACTS"].split()
sections = {}
for name in BLOCK_ORDER:
    if name in FACTS: continue   # facts, not verdicts
    body = R.strip_stamp(BLOCKS[name]).strip()
    arrow = next((l.strip() for l in body.split("\n") if l.strip().startswith("→")), None)
    sections[name] = arrow or (body.split("\n")[0].strip() if body else "")
    if not arrow and body:
        warn(f"▲ verdict: `{name}` has no `→` line — jira-verdict.sh should have refused it")
ORDER = ('git', 'slack', 'attachments', 'related', 'overall')
lines = [f"💭 {s} {sections[s]}" for s in ORDER if sections.get(s)]
if lines:
    out += [""] + lines
if 'overall' not in sections:
    warn("▲ verdict: no `overall` block — the run did not reach the end (D2)")
has_idx = os.path.isfile(os.path.join(WORK, "attachments", "INDEX.md"))
if has_idx and 'attachments' not in sections:
    warn("▲ verdict: attachments exist but no `attachments` verdict — send jira-captions back")

# ── 4. captions ────────────────────────────────────────────────────────────────────────────
idx = read("attachments/INDEX.md")
if idx:
    caps = []
    for m in re.finditer(r'^## (\d+)\. `([^`]+)`\n(.*?)(?=^## \d+\. |\Z)', idx, re.S | re.M):
        cm = re.search(r'^- caption:\s*(.+)$', m.group(3), re.M)
        cap = cm.group(1).strip() if cm else "🟡 підпис ще не написано"
        if len(cap) > 180: cap = cap[:177].rstrip() + "…"
        caps.append(f"- {m.group(1)}. `{m.group(2)}` — {cap}")
    if caps:
        out += ["", f"📎 Вкладення ({len(caps)}):"] + caps[:10]
        if len(caps) > 10:
            out.append(f"- … ще {len(caps) - 10} у `work/{KEY}/attachments/INDEX.md`")

print("\n".join(out))
PYEOF
