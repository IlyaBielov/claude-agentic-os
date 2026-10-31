#!/usr/bin/env bash
# dev-impact.sh <ISSUE-KEY> [--force | --decisions]
# Generates work/<KEY>/<KEY>-FE-IMPACT.md from .claude/skills/dev-push/fe-impact.md — the FE-impact
# doc attached to Jira at report-back (via jira-upload.sh). Fills the DETERMINISTIC fields
# (PR, branch, commit, changed-file groups, diffstat) from the worktree + state.md; the
# judgment sections stay as "_fill_" for the agent/human to complete before upload.
# Re-run safety: every run renders a fresh scaffold; the copy last written to the doc is kept as
# work/<KEY>/.fe-impact.scaffold.md. Doc == that copy (untouched) → regenerated in place. Doc differs
# (anyone edited it, even one _fill_ section) → kept: prints `SKIPPED (edited; --force to regenerate)`
# and drops the fresh render at work/<KEY>/.fe-impact.fresh.md so the deterministic facts (commit,
# PR, files, diffstat) can be updated IN the edited doc. --force overwrites, saving the old doc as
# work/<KEY>/.fe-impact.prev.md first so its prose can be carried over.
#
# Two more deterministic facts (2026-10-15 — every FE-Impact run used to collect them by hand):
#   - `## Entry points` in the doc: each changed non-spec .ts under src/ as `path:line` of its main
#     exported symbol, a component's selector and the routes that show it (project.db: the component's own
#     route, else the nearest routed ancestor via template edges; a component the index does not know yet
#     → the worktree route file that names it). Code facts only — Jira-bound, so no tooling words.
#   - one `PR #<n>: <state> · mergeable … · checks …` line on STDOUT (never in the doc: it goes stale within
#     the hour) for the gate's question and the `Далі` CI call. gh missing / offline → a line saying so.
#   - a `decisions:` block on STDOUT (2026-10-30, L-121): what people answered — state.md's `note: … settled — …`
#     lines and the `note: <token> gate: <header> — <answer>` answers of the phases that shape the doc (not ship /
#     report-back / merge / close) — and each `note: wait: <who> …` no later settled / gate line names <who>'s
#     first word in (open). The gate shows it, so the person sees which talks went into the doc and what is still
#     open. `dev-impact.sh <KEY> --decisions` prints only that block and writes nothing.
set -euo pipefail

# decisions <state.md> — the stdout block above; nothing when state.md is missing
decisions() {
  [[ -f "$1" ]] || { echo "decisions: none — no state.md"; return 0; }
  python3 -I - "$1" <<'PY'
import re, sys
lines = open(sys.argv[1], encoding="utf-8").read().split("\n")
SKIP = {"ship", "report-back", "merge", "close"}
cut = lambda t: t if len(t) <= 140 else t[:139] + "…"
settled, answers, waits = [], [], []
for i, l in enumerate(lines):
    m = re.match(r"note: (?:(\S+) )?settled — (.*)", l)
    if m:
        settled.append((i, m.group(1) or "", m.group(2))); continue
    m = re.match(r"note: (\S+) gate: (.+? — .*)", l)
    if m and m.group(1) not in SKIP:
        answers.append((i, m.group(1), m.group(2))); continue
    m = re.match(r"note: wait: (\S+)(.*)", l)
    if m:
        waits.append((i, m.group(1), m.group(1) + m.group(2)))
said = settled + answers
open_ = [w for w in waits if not any(j > w[0] and re.search(r"(?<!\w)" + re.escape(w[1]) + r"(?!\w)", t) for j, _, t in said)]
print("decisions: %d settled · %d gate answers · %d open" % (len(settled), len(answers), len(open_)))
for _, tok, t in settled:
    print("  settled%s — %s" % (" · " + tok if tok else "", cut(t)))
for _, tok, t in answers:
    print("  gate · %s — %s" % (tok, cut(t)))
for _, _, t in open_:
    print("  open — wait: %s" % cut(t))
PY
}

FORCE="${2:-}"
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=jira/_jira-lib.sh
source "$SDIR/../jira/_jira-lib.sh"
KEY="$(jira_key "${1:-}" 2>/dev/null)" || { echo "usage: dev-impact.sh <ISSUE-KEY> [--force | --decisions]" >&2; exit 2; }

ROOT="$(jira_root)"
WT="$ROOT/.worktrees/$KEY"
WORK="$(jira_work_dir "$KEY")"
TPL="$ROOT/.claude/skills/dev-push/fe-impact.md"
OUT="$WORK/$KEY-FE-IMPACT.md"
STATE="$WORK/state.md"

[[ "${2:-}" != --decisions ]] || { decisions "$STATE"; exit 0; }
[[ -d "$WT" ]]  || { echo "ERROR: no worktree at $WT — run worktree-setup.sh $KEY first" >&2; exit 4; }
[[ -f "$TPL" ]] || { echo "ERROR: template missing at $TPL" >&2; exit 4; }
mkdir -p "$WORK"

[[ -z "$FORCE" || "$FORCE" == --force ]] || { echo "usage: dev-impact.sh <ISSUE-KEY> [--force | --decisions]" >&2; exit 2; }
SCAFF="$WORK/.fe-impact.scaffold.md"   # the scaffold as last written to $OUT (the "untouched" fingerprint)
FRESH="$WORK/.fe-impact.fresh.md"      # this run's render, left behind when the doc is kept
PREV="$WORK/.fe-impact.prev.md"        # the doc as it was before a --force overwrite

g() { git -C "$WT" "$@" 2>/dev/null || true; }
BRANCH="$(g rev-parse --abbrev-ref HEAD)"
COMMIT="$(g rev-parse --short HEAD)"
DATE="$(date +%Y-%m-%d)"

# ticket summary from ticket.md (first heading / summary line), else the key
SUMMARY="$KEY"
if [[ -f "$WORK/ticket.md" ]]; then
  s="$(grep -m1 -E '^#[[:space:]]+' "$WORK/ticket.md" | sed -E 's/^#+[[:space:]]*//' || true)"
  [[ -n "$s" ]] && SUMMARY="$s"
fi
# drop a leading "KEY — " if the heading already starts with the key (avoids "KEY — KEY — title")
SUMMARY="$(printf '%s' "$SUMMARY" | sed -E "s/^${KEY}[[:space:]]*[—:-]+[[:space:]]*//")"

# PR = the LATEST `ship done: … PR #<n>` line (the grammar's one PR carrier); the link is built from the
# cached repo URL, re-derived from the worktree's origin when the tmpfs cache is gone (as worktree-setup.sh does).
PRN="$(grep -E '^ship done: .* PR #[0-9]+' "$STATE" 2>/dev/null | tail -1 | grep -oE 'PR #[0-9]+' | tail -1 | tr -dc '0-9' || true)"
GHCACHE="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/gh-repo"
# userinfo (`https://<token>@github.com/…`) is stripped on both paths: the URL lands in a Jira attachment.
GH_REPO="$(sed -E 's#//[^@/]*@#//#; s#/+$##; s#\.git$##' "$GHCACHE" 2>/dev/null | head -1 || true)"
if [[ -z "$GH_REPO" ]]; then
  GH_REPO="$(g remote get-url origin | sed -E 's#^git@([^:]+):#https://\1/#; s#//[^@/]*@#//#; s#\.git$##; s#/+$##')"
  [[ -n "$GH_REPO" ]] && mkdir -p "${GHCACHE%/*}" && printf '%s\n' "$GH_REPO" > "$GHCACHE"
fi
if [[ -n "$PRN" && "$GH_REPO" == https://* ]]; then PR_MD="[#$PRN]($GH_REPO/pull/$PRN)"
elif [[ -n "$PRN" ]]; then PR_MD="#$PRN"; else PR_MD="—"; fi

# changed files: committed range vs origin/main if ahead, else the working tree
AHEAD="$(g rev-list --count origin/main..HEAD || echo 0)"
if [[ "${AHEAD:-0}" != "0" ]]; then
  CHANGES="$(g diff --name-status origin/main...HEAD)"
  NUMSTAT="$(g diff --numstat origin/main...HEAD)"
  DIFFSTAT="$(g diff --stat origin/main...HEAD | tail -40)"
else
  CHANGES="$(g status --porcelain)"
  NUMSTAT="$(g diff --numstat)"
  DIFFSTAT="$(g diff --stat | tail -40)"
fi

RENDER="$(mktemp "$WORK/.fe-impact.render.XXXXXX")"
trap 'rm -f "$RENDER"' EXIT
PDB="${CLAUDE_DB:-$ROOT/.claude/project.db}"
export KEY SUMMARY DATE BRANCH COMMIT PR_MD DIFFSTAT CHANGES NUMSTAT TPL RENDER WT PDB
python3 - <<'PY'
import os, re, collections, sqlite3, glob
tpl = open(os.environ["TPL"], encoding="utf-8").read()
WT, PDB = os.environ["WT"], os.environ["PDB"]

# ── entry points: changed non-spec .ts under src/ → `path:line` · main export · selector · routes ──
DECL = re.compile(r"^export\s+(?:default\s+)?(?:abstract\s+)?(class|function|const|enum|interface|type)\s+([A-Za-z_$][\w$]*)")
SEL = re.compile(r"""selector:\s*['"]([^'"]+)['"]""")
db = None
try:
    if os.path.isfile(PDB):
        db = sqlite3.connect(f"file:{PDB}?mode=ro", uri=True)
except Exception:
    db = None

def routes_for(name):
    if db is None:
        return []
    try:
        rows = db.execute(
            "WITH RECURSIVE up(name,d) AS (SELECT ?,0 UNION SELECT e.src,up.d+1 FROM edges e JOIN up ON e.dst=up.name "
            "WHERE e.rel='template' AND e.src_kind='component' AND up.d<5) "
            "SELECT r.full_path, MIN(up.d) FROM up JOIN routes r ON r.component=up.name "
            "GROUP BY r.full_path ORDER BY MIN(up.d), r.full_path LIMIT 4", (name,)).fetchall()
        return [r[0] for r in rows if r[0]]
    except Exception:
        return []

route_files = None
def routed_in(name):
    """a symbol project.db does not know (new in this ticket) → the worktree route file:line that names it"""
    global route_files
    if route_files is None:
        route_files = sorted(set(glob.glob(f"{WT}/src/**/*.routes.ts", recursive=True)
                                 + glob.glob(f"{WT}/src/**/*routing*.ts", recursive=True)))
    pat = re.compile(r"\b%s\b" % re.escape(name))
    for f in route_files:
        try:
            for i, ln in enumerate(open(f, encoding="utf-8", errors="replace"), 1):
                if pat.search(ln) and not ln.lstrip().startswith(("import", "//")):
                    return f"{os.path.relpath(f, WT)}:{i}"
        except Exception:
            pass
    return None

# lines changed per path: within a rank the most-changed file comes first (a 90-file sweep shows its core)
churn = {}
for ln in os.environ.get("NUMSTAT", "").splitlines():
    p = ln.split("\t")
    if len(p) == 3:
        dst = re.sub(r"\{[^{}]* => ([^{}]*)\}", r"\1", p[2]).split(" => ")[-1].replace("//", "/")
        churn[dst] = sum(int(x) for x in p[:2] if x.isdigit())
eps = []
for raw in os.environ["CHANGES"].splitlines():
    parts = raw.split("\t") if "\t" in raw else [raw[:2].strip() or "?", raw[3:].strip()]
    code, path = parts[0][:1], parts[-1]
    if code == "D" or not path.startswith("src/") or not path.endswith(".ts") or path.endswith(".spec.ts"):
        continue
    try:
        lines = open(os.path.join(WT, path), encoding="utf-8", errors="replace").read().splitlines()
    except Exception:
        continue
    decls = [(i, m.group(1), m.group(2)) for i, ln in enumerate(lines, 1) for m in [DECL.match(ln)] if m]
    if not decls:
        continue
    # the main symbol: the first class, else the first function/const, else whatever is exported first
    main = next((d for d in decls if d[1] == "class"), None) or next((d for d in decls if d[1] in ("function", "const")), None) or decls[0]
    line, kind, name = main
    sel = next((m.group(1) for ln in lines for m in [SEL.search(ln)] if m), None) if path.endswith((".component.ts", ".directive.ts")) else None
    rank = 0 if path.endswith(".component.ts") else 1 if re.search(r"\.(service|store|guard|resolver|interceptor)\.ts$", path) else 2
    bits = [f"`{path}:{line}` — `{name}`"]
    if sel:
        bits[0] += f" (`{sel}`)"
    if path.endswith(".component.ts"):
        rs = routes_for(name)
        if rs:
            bits.append("shown on " + ", ".join(f"`{r}`" for r in rs))
        else:
            ri = routed_in(name)
            if ri:
                bits.append(f"routed in `{ri}`")
    eps.append((rank, -churn.get(path, 0), path, " · ".join(bits)))
eps.sort(key=lambda e: e[:3])
CAP = 15
ep_lines = [f"- {e[3]}" for e in eps[:CAP]]
if len(eps) > CAP:
    ep_lines.append(f"- _+{len(eps) - CAP} more changed source files — see Files changed_")
entry_md = "\n".join(ep_lines) if ep_lines else "- _(no changed TypeScript source outside specs)_"

# normalise change lines (name-status  OR  porcelain) → (status, path)
groups = collections.OrderedDict([("Added", []), ("Modified", []), ("Renamed", []), ("Deleted", [])])
label = {"A": "Added", "M": "Modified", "R": "Renamed", "C": "Added", "D": "Deleted", "?": "Added"}
for raw in os.environ["CHANGES"].splitlines():
    if not raw.strip():
        continue
    if "\t" in raw:                       # git diff --name-status
        parts = raw.split("\t")
        code, path = parts[0][0], parts[-1]
    else:                                 # git status --porcelain
        code, path = (raw[:2].strip() or "?")[0], raw[3:].strip()
        if raw[:2] == "??":
            code = "?"
    g = label.get(code, "Modified")
    groups[g].append(path)

def fmt(names, cap=12):
    base = [n.split("/")[-1] for n in names]
    shown = ", ".join(f"`{b}`" for b in base[:cap])
    if len(base) > cap:
        shown += f" _+{len(base) - cap} more_"
    return shown

lines = [f"- **{g} ({len(v)}):** {fmt(v)}" for g, v in groups.items() if v]
files_md = "\n".join(lines) if lines else "- _(no changes detected vs origin/main)_"

repl = {
    "{{KEY}}": os.environ["KEY"], "{{SUMMARY}}": os.environ["SUMMARY"], "{{DATE}}": os.environ["DATE"],
    "{{BRANCH}}": os.environ["BRANCH"], "{{COMMIT}}": os.environ["COMMIT"], "{{PR_MD}}": os.environ["PR_MD"],
    "{{DIFFSTAT}}": os.environ["DIFFSTAT"] or "(none)", "{{FILES}}": files_md, "{{ENTRY_POINTS}}": entry_md,
}
for k, v in repl.items():
    tpl = tpl.replace(k, v)
open(os.environ["RENDER"], "w", encoding="utf-8").write(tpl)
PY

# Decide: write, or keep an edited doc. "Untouched" = byte-identical to the scaffold copy last written
# (no copy yet — a doc from before this rule — → only a doc identical to this render counts as untouched).
[[ "$PR_MD" == \[* ]] && echo "PR: $GH_REPO/pull/$PRN"

# pr_ci — one stdout line: the PR's state, mergeability and CI checks (the gate names it, the doc does not).
# A PR GitHub sees as CONFLICTING has no pr-ci run at all — said so, so «0 checks» never reads as «green».
pr_ci() {
  [[ -n "$PRN" ]] || { echo "PR: none yet — no \`ship done … PR #<n>\` line in state.md"; return 0; }
  command -v gh >/dev/null 2>&1 || { echo "PR #$PRN: CI unknown — gh is not installed"; return 0; }
  local js err
  err="$(mktemp)"
  js="$(cd "$WT" && timeout 30 gh pr view "$PRN" --json state,mergeable,mergeStateStatus,statusCheckRollup 2>"$err")" \
    || { echo "PR #$PRN: CI unknown — gh: $(head -1 "$err" | cut -c1-120)"; rm -f "$err"; return 0; }
  rm -f "$err"
  PRN="$PRN" python3 -c '
import json, os, sys, collections
d = json.loads(sys.stdin.read() or "{}")
chk = d.get("statusCheckRollup") or []
c = collections.Counter(); bad = []
for x in chk:
    v = (x.get("conclusion") or x.get("state") or x.get("status") or "").upper()
    k = "ok" if v in ("SUCCESS", "NEUTRAL", "SKIPPED") else "fail" if v in ("FAILURE", "ERROR", "CANCELLED", "TIMED_OUT", "ACTION_REQUIRED", "STARTUP_FAILURE") else "pending"
    c[k] += 1
    if k == "fail":
        bad.append(x.get("name") or x.get("context") or "?")
m = d.get("mergeable") or "?"
s = "PR #%s: %s · mergeable %s" % (os.environ["PRN"], d.get("state") or "?", m)
if d.get("mergeStateStatus"):
    s += " (%s)" % d["mergeStateStatus"]
if not chk:
    s += " · no CI checks" + (" — GitHub sees a conflict with the base, so pr-ci was not dispatched" if m == "CONFLICTING" else " yet")
else:
    s += " · checks %d ok · %d failed · %d pending" % (c["ok"], c["fail"], c["pending"])
    if bad:
        s += " (failed: " + ", ".join(bad[:4]) + ")"
print(s)' <<<"$js" || echo "PR #$PRN: CI unknown — unreadable gh output"
}
pr_ci
decisions "$STATE"
if [[ -f "$OUT" && -z "$FORCE" ]] && ! cmp -s "$OUT" "$RENDER" \
   && ! { [[ -f "$SCAFF" ]] && cmp -s "$OUT" "$SCAFF"; }; then
  cp "$RENDER" "$FRESH"
  echo "SKIPPED (edited; --force to regenerate): $OUT"
  echo "▲ fresh deterministic fields (commit · PR · files · diffstat): $FRESH — update them IN the doc"
  echo "$OUT"
  exit 0
fi
if [[ -f "$OUT" && -n "$FORCE" ]] && ! cmp -s "$OUT" "$RENDER"; then
  cp "$OUT" "$PREV"
  echo "▲ --force: previous doc saved as $PREV — carry its decisions over"
fi
cp "$RENDER" "$OUT"; cp "$RENDER" "$SCAFF"; rm -f "$FRESH"
echo "OK: wrote $OUT"
echo "▲ complete the _fill_ sections, then: bash .claude/scripts/jira/jira-upload.sh $KEY $OUT"
echo "$OUT"
