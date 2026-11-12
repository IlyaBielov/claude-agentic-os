#!/usr/bin/env bash
# research-report.sh <KEY> — print the research report block the main loop pastes into its message.
#
# Deterministic: no network, no creds, no judgment. It re-presents what the run wrote to work/<KEY>/
# in ONE fixed skeleton so two parses of two tickets read the same way:
#   1. research.md § digest verbatim (the judge's ≤25-line TL;DR)
#   2. `git:` — ONE line from git.md's frontmatter (the fact the judge cannot carry)
#   3. 💭 verdicts — the `→` one-liners only (attachments · related · overall),
#      the detail paragraphs stay on disk in research.md
#   4. attachment captions from attachments/INDEX.md
# stdout = markdown for the assistant message. stderr = `▲ digest:` lint (canon violations the
# caller fixes in research.md) and `▲ verdict:` gaps (a writer that ran but wrote nothing).
# Exit 0 always once research.md has a digest; REFUSED (2) without it.
#
# A report with no `▲` line also STAMPS the fact hashes (.ctx-hashes): every verdict is written by then, so the
# stamp can never suppress one left unwritten (until 2026-11-04 a separate `jira-ctx-changed.sh --stamp` step
# the caller had to remember to run LAST).
#
# 2026-11-06 (rationale/os-2026-11.md § 2): two more things it reads, both deterministic —
#   · `▲ digest: …` (stderr) when the digest replaced an earlier one (`.digest.prev`, kept by research-write.sh) and
#     lost a numbered criterion or its `Рішення:` without naming who removed it — the new base may not be worse;
#   · a `🔗` block (stdout, never a warning) where two writers of research.md do not meet: a mockup flag (`▲` lines of
#     the `attachments` verdict), a person who spoke in Slack about the KEY and is absent from the digest, a related
#     ticket whose verdict says it blocks / is not merged and the digest never names. `overall` (C2) names each.
#
#   research-report.sh <KEY> --changed   → does `overall` need rewriting? (git.md · § slack-sweep · § digest vs
#                                          the last stamp). Last line:  → write: overall   |   → write: none
set -euo pipefail

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
# shellcheck source=_research-sections.sh
source "$SDIR/_research-sections.sh"
KEY="$(jira_key "${1:?usage: research-report.sh <KEY> [--changed]}")" || exit 2
WORK="$(jira_work_dir "$KEY")"

if [[ "${2:-}" == --changed ]]; then
  WORK="$(jira_work_dir "$KEY" --must-exist)" || exit 3
  PY_DIR="$RESEARCH_PY_DIR" python3 - "$WORK" <<'PYEOF'
import os, sys
sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["PY_DIR"])
import _research_md as R
WORK = sys.argv[1]
blocks, _ = R.parse(R.load(os.path.join(WORK, "research.md")))
now, was = R.ctx_hashes(WORK, blocks), R.ctx_stamped(WORK)
# `overall` is a synthesis of all three, so ANY moved fact invalidates it.
moved = [s for s in ("git", "slack", "digest") if now[s] != was.get(s, "")]
if "overall" not in blocks: print("overall: NEEDED — no verdict block yet")
elif moved:                 print(f"overall: NEEDED — {' '.join(moved)} moved")
else:                       print("overall: SKIP — git/slack/digest all unchanged; the synthesis stands")
print("→ write: " + ("overall" if "overall" not in blocks or moved else "none"))
PYEOF
  exit $?
fi
[[ -z "${2:-}" ]] || { echo "usage: research-report.sh <KEY> [--changed]" >&2; exit 2; }

PY_DIR="$RESEARCH_PY_DIR" FACTS="$RESEARCH_FACTS" python3 - "$WORK" "$KEY" <<'PYEOF'
import sys, os, re
sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["PY_DIR"])
import _research_md as R

WORK, KEY = sys.argv[1], sys.argv[2]

def read(name):
    p = os.path.join(WORK, name)
    if not os.path.isfile(p): return None
    return open(p, encoding="utf-8", errors="replace").read()

WARNED = []
def warn(s):
    WARNED.append(s); sys.stderr.write(s + "\n")

# ── 1. digest — verbatim, plus the canon lint ──────────────
BLOCKS, BLOCK_ORDER = R.parse(read("research.md") or "")
if "digest" not in BLOCKS:
    sys.stderr.write(f"REFUSED: no digest in {WORK}/research.md — run the research fan-out first\n"); sys.exit(2)
digest = R.strip_stamp(BLOCKS["digest"]).rstrip("\n")
DG_KEYS = ('parse', 'title', 'body', 'context', '🔴 signals', '❓ uncertainties',
           'design', 'PR', 'completeness', 'gate', 'artifacts')
CANON_LABELS = ('Статус', 'Критерії приймання', 'AC', 'Проблема', 'Варіанти фіксу',
                'Пул реквести', 'Рішення', 'Коментарі')  # 'AC' = legacy alias · 'Коментарі' = the comment verdicts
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

# ── 1b. the digest replaced an earlier one: nothing may vanish silently ────────────────────
def body_label(text, labels):
    # the `- <Label>:` item of the digest body with its wrapped continuation lines
    m = re.search(r'^\s*- (?:' + '|'.join(labels) + r'):(.*?)(?=^\s*- [^\s:]{1,40}:|^[^\s]|\Z)', text, re.S | re.M)
    return m.group(1) if m else ""
prev_path = os.path.join(WORK, ".digest.prev")
prev_digest = read(".digest.prev")
if prev_digest and prev_digest.strip() != digest.strip():
    def ac_count(t): return max([int(n) for n in re.findall(r'(?:^|[\s·(])(\d{1,2})\)', body_label(t, ('Критерії приймання', 'AC')))] or [0])
    was, now = ac_count(prev_digest), ac_count(digest)
    # a removal is named next to the criterion it removes («AC8 знято (Sergey 05.11)»), never by a stray verb elsewhere
    # («зняття мертвих джерел» in an AC's own text is not a removal)
    REM = r'знят|прибран|видален|скасован|більше не|не актуальн'
    removal = re.search(r'(AC\s?\d+|критері\w*)[^\n]{0,60}(' + REM + r')|(' + REM + r')[^\n]{0,60}(AC\s?\d+|критері)', digest, re.I)
    if was and now < was and not removal:
        warn(f"▲ digest: критеріїв приймання було {was}, стало {now} — назвіть, хто і коли зняв критерій (Коментарі / Рішення), або поверніть його")
    if body_label(prev_digest, ('Рішення',)).strip() and not body_label(digest, ('Рішення',)).strip() and not removal:
        warn("▲ digest: попередній дайджест мав `Рішення:`, новий — ні; рішення не зникає без того, хто його скасував")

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
        warn(f"▲ verdict: `{name}` has no `→` line — research-write.sh should have refused it")
ORDER = ('attachments', 'related', 'overall')
has_idx = os.path.isfile(os.path.join(WORK, "attachments", "INDEX.md"))
# no INDEX.md (nothing attached, or only our own FE-IMPACT doc) → an `attachments` verdict on disk is stale
lines = [f"💭 {s} {sections[s]}" for s in ORDER if sections.get(s) and (s != 'attachments' or has_idx)]
if lines:
    out += [""] + lines
if 'overall' not in sections:
    warn("▲ verdict: no `overall` block — the run did not reach the end (C2)")
if has_idx and 'attachments' not in sections:
    warn("▲ verdict: attachments exist but no `attachments` verdict — send jira-captions back")

# ── 3b. cross — where two writers of research.md do not meet (stdout: `overall` names each, the planner reads it)
cross = []
digest_l = digest.lower()
att = R.strip_stamp(BLOCKS.get("attachments", "")) if has_idx else ""
for l in att.split("\n"):
    if l.strip().startswith("▲"):
        cross.append(f"вкладення: {l.strip().lstrip('▲').strip()}")
BOTS = re.compile(r'github|jira|datadog|actions|bot\b', re.I)
sweep = R.strip_stamp(BLOCKS.get("slack-sweep", ""))
for m in re.finditer(r'^- (\d{4}-\d{2}-\d{2}) · ([^·\n]+?) · \*\*([^*]+)\*\*:\s*(.*)$', sweep, re.M):
    date, chan, who, text = m.groups()
    if BOTS.search(who): continue
    tokens = [t for t in re.split(r'\s+', who.strip()) if len(t) >= 3]
    if tokens and not any(t.lower() in digest_l for t in tokens):
        cross.append(f"Slack {date} · {chan.strip()} · {who.strip()}: «{text.strip()[:90]}» — у дайджесті цієї людини нема")
for name in BLOCK_ORDER:
    if not name.startswith("related:"): continue
    rk = name.split(":", 1)[1]
    arrow = sections.get(name, "")
    if re.search(r'блок|не влит|не змердж|not merged|чека|open\b|in progress|to do', arrow, re.I) and rk.lower() not in digest_l:
        cross.append(f"зв'язаний {rk}: {arrow.lstrip('→').strip()[:110]} — у дайджесті не згадано")
if cross:
    out += ["", "🔗 Джерела не сходяться:"] + [f"- {c}" for c in cross[:6]]
    if len(cross) > 6: out.append(f"- … ще {len(cross) - 6}")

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

# every verdict is on disk and the digest is clean → stamp the facts `overall` was written against
if not WARNED:
    R.ctx_stamp(WORK, R.ctx_hashes(WORK, BLOCKS))
PYEOF
