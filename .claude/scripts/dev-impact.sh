#!/usr/bin/env bash
# dev-impact.sh <ISSUE-KEY>
# Generates work/<KEY>/<KEY>-FE-IMPACT.md from .claude/skills/dev-impact/fe-impact.md — the FE-impact
# doc attached to Jira at report-back (via jira-upload.sh). Fills the DETERMINISTIC fields
# (PR, branch, commit, changed-file groups, diffstat) from the worktree + state.md; the
# judgment sections stay as "_fill_" for the agent/human to complete before upload.
# Re-run safety: every run renders a fresh scaffold; the copy last written to the doc is kept as
# work/<KEY>/.fe-impact.scaffold.md. Doc == that copy (untouched) → regenerated in place. Doc differs
# (anyone edited it, even one _fill_ section) → kept: prints `SKIPPED (edited; --force to regenerate)`
# and drops the fresh render at work/<KEY>/.fe-impact.fresh.md so the deterministic facts (commit,
# PR, files, diffstat) can be updated IN the edited doc. --force overwrites, saving the old doc as
# work/<KEY>/.fe-impact.prev.md first so its prose can be carried over.
set -euo pipefail

FORCE="${2:-}"
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=jira/_jira-lib.sh
source "$SDIR/jira/_jira-lib.sh"
KEY="$(jira_key "${1:-}" 2>/dev/null)" || { echo "usage: dev-impact.sh <ISSUE-KEY> [--force]" >&2; exit 2; }

ROOT="$(jira_root)"
WT="$ROOT/.worktrees/$KEY"
WORK="$(jira_work_dir "$KEY")"
TPL="$ROOT/.claude/skills/dev-impact/fe-impact.md"
OUT="$WORK/$KEY-FE-IMPACT.md"
STATE="$WORK/state.md"

[[ -d "$WT" ]]  || { echo "ERROR: no worktree at $WT — run worktree-setup.sh $KEY first" >&2; exit 4; }
[[ -f "$TPL" ]] || { echo "ERROR: template missing at $TPL" >&2; exit 4; }
mkdir -p "$WORK"

[[ -z "$FORCE" || "$FORCE" == --force ]] || { echo "usage: dev-impact.sh <ISSUE-KEY> [--force]" >&2; exit 2; }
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
  DIFFSTAT="$(g diff --stat origin/main...HEAD | tail -40)"
else
  CHANGES="$(g status --porcelain)"
  DIFFSTAT="$(g diff --stat | tail -40)"
fi

RENDER="$(mktemp "$WORK/.fe-impact.render.XXXXXX")"
trap 'rm -f "$RENDER"' EXIT
export KEY SUMMARY DATE BRANCH COMMIT PR_MD DIFFSTAT CHANGES TPL RENDER
python3 - <<'PY'
import os, collections
tpl = open(os.environ["TPL"], encoding="utf-8").read()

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
    "{{DIFFSTAT}}": os.environ["DIFFSTAT"] or "(none)", "{{FILES}}": files_md,
}
for k, v in repl.items():
    tpl = tpl.replace(k, v)
open(os.environ["RENDER"], "w", encoding="utf-8").write(tpl)
PY

# Decide: write, or keep an edited doc. "Untouched" = byte-identical to the scaffold copy last written
# (no copy yet — a doc from before this rule — → only a doc identical to this render counts as untouched).
[[ "$PR_MD" == \[* ]] && echo "PR: $GH_REPO/pull/$PRN"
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
