#!/usr/bin/env bash
# fix-scope.sh <KEY> [--from <tree-sha>] [--to <tree-sha>] — did a fix round stay inside its fix list? Decided from files.
#
# WHY: the implement gate asks one thing — scope. On a fix round the scope is the open round of
# work/<KEY>/fix-list.md, so the question has a mechanical answer: which files moved since the round
# the phase that wrote the round judged (review or verify), and are they the files the fix-list items cite? Answered here for 0
# tokens, the gate on a clean fix round is the launch question alone (rules/phase-report.md § 4:
# a point the phase would not change is not a question) — ISTL-7707 paid 10 scope gates for 10
# one-file fixes.
#
# Inputs:  the LAST `## round N` of fix-list.md (its `- ` items; every `src/…` path in them, with or without
#          backticks and `:line`), the tree id of the code the round's source judged — `from review` → the last
#          `## round N · … · tree <sha>` of review.md, `from verify` → the same in verify.md, any other source → the
#          newer of the two — and the worktree's tree id now (lib/ws.sh tree_id — tracked edits + untracked).
#          --from / --to override the two trees (a replay of an archived round, a test).
# In scope: a cited file, anything under a cited directory, the sibling spec of a cited file (`x.ts` → `x.spec.ts`)
#          and the source of a cited spec, and work-dir / .md files (never runtime).
# Output:  IN-SCOPE / DRIFT lists, then the verdict line:
#          READY: no drift · NEEDS-DECISION (<n> file(s) outside the fix list) · SKIP: <why no verdict> · ERROR: <why>
# Exit: 0 (any verdict) · 2 usage.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/ws.sh"

KEY=${1:-}; shift || true
[[ "$KEY" =~ ^[A-Z][A-Z0-9]*-[0-9]+$ ]] || { echo "ERROR: usage: fix-scope.sh <KEY> [--from <tree>] [--to <tree>]"; exit 2; }
FROM=""; TO=""
while [ $# -gt 0 ]; do
  case "$1" in
    --from) FROM=${2:-}; shift 2 ;;
    --to)   TO=${2:-}; shift 2 ;;
    *) echo "ERROR: unknown argument: $1"; exit 2 ;;
  esac
done
WS=$(ws_root); WT="$WS/.worktrees/$KEY"; WORK="$WS/.claude/work/$KEY"
[ -e "$WT/.git" ] || { echo "ERROR: no ticket worktree $WT"; exit 2; }
[ -f "$WORK/fix-list.md" ] || { echo "SKIP: no fix-list.md — not a fix round, the plan is the scope"; exit 0; }

# ── the open (last) fix-list round and the paths its items cite ────────────────────────────────────
ROUND=$(awk '/^## round /{n=NR} END{print n+0}' "$WORK/fix-list.md")
[ "$ROUND" -gt 0 ] || { echo "SKIP: fix-list.md has no '## round' header"; exit 0; }
HEADER=$(sed -n "${ROUND}p" "$WORK/fix-list.md")
RAW=$(tail -n +"$ROUND" "$WORK/fix-list.md")
EXT='(spec\.ts|ts|html|scss|json|svg|png|webp|jpg|jpeg|mjs|js)'
# full paths (`src/app/x/y.component.ts:12`, `src/assets/img/**`) and bare file names (`y.component.scss:86-95`) —
# review findings and verify rows cite both forms
mapfile -t CITED < <({ grep -oE "src/[A-Za-z0-9_./@+-]+\.$EXT" <<<"$RAW"
                       grep -oE 'src/[A-Za-z0-9_./@+-]+/\*{1,2}' <<<"$RAW" | sed -E 's#/\*{1,2}$##'; } | sort -u)
mapfile -t NAMES < <(grep -oE "[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)*\.$EXT" <<<"$RAW" | sed -E 's#^.*/##' | sort -u)
[ ${#CITED[@]} -gt 0 ] || [ ${#NAMES[@]} -gt 0 ] || { echo "SKIP: the open round cites no file — nothing mechanical to compare ($HEADER)"; exit 0; }
stem() { local n=${1##*/}; n=${n%.spec.ts}; n=${n%.ts}; n=${n%.html}; n=${n%.scss}; printf '%s' "$n"; }   # x.component.scss → x.component

# ── the two trees ──────────────────────────────────────────────────────────────────────────────────
# Review runs before Verify (2026-10-15): a fix round is compared with the tree its own source judged.
last_tree() {   # <file> → the tree id of its last `## round N … tree <sha>` header, else empty
  [ -f "$1" ] || return 0
  grep -oE '^## round [0-9]+ .*\btree [0-9a-f]{40}' "$1" | tail -1 | grep -oE '[0-9a-f]{40}$' || true
}
SRC=$(grep -oE 'from (review|verify|scope)' <<<"$HEADER" | head -1 | cut -d' ' -f2)
if [ -z "$FROM" ]; then
  case "$SRC" in
    review) FROM=$(last_tree "$WORK/review.md"); SRCF=review.md ;;
    verify) FROM=$(last_tree "$WORK/verify.md"); SRCF=verify.md ;;
    *)      # the later header of the two files wins
            if [ "$WORK/review.md" -nt "$WORK/verify.md" ]; then FROM=$(last_tree "$WORK/review.md"); SRCF=review.md
            else FROM=$(last_tree "$WORK/verify.md"); SRCF=verify.md; fi ;;
  esac
  # a header written before the tree id was recorded there (an older review.md) → the other file's tree
  if [ -z "$FROM" ] && [ "${SRCF:-}" = review.md ]; then FROM=$(last_tree "$WORK/verify.md"); [ -n "$FROM" ] && SRCF=verify.md; fi
fi
[ -n "$FROM" ] || { echo "SKIP: no ${SRCF:-review/verify} round with a tree id to compare against — the gate judges by hand"; exit 0; }
[ -n "$TO" ] || TO=$(tree_id "$WT" 2>/dev/null) || TO=""
[ -n "$TO" ] || { echo "ERROR: cannot compute the worktree's tree id"; exit 2; }
git -C "$WT" cat-file -e "$FROM^{tree}" 2>/dev/null || { echo "SKIP: tree $FROM is not in this repo (an older round, a rebuilt worktree)"; exit 0; }
mapfile -t CHANGED < <(git -C "$WT" diff-tree -r --name-only "$FROM" "$TO" 2>/dev/null | sort -u)

# ── classify ───────────────────────────────────────────────────────────────────────────────────────
in_scope() {   # <changed path> → 0 when a cited path or name covers it
  local f=$1 c n fs
  case "$f" in *.md|.claude/*|work/*) return 0 ;; esac
  for c in "${CITED[@]}"; do
    [ "$f" = "$c" ] && return 0
    case "$f" in "$c"/*) return 0 ;; esac                    # a cited directory
    [ "$(stem "$f")" = "$(stem "$c")" ] && [ "${f%/*}" = "${c%/*}" ] && return 0   # the component's own files
  done
  fs=$(stem "$f")
  for n in "${NAMES[@]}"; do [ "$fs" = "$(stem "$n")" ] && return 0; done   # a bare name: same stem, any dir
  return 1
}
IN=(); DRIFT=()
for f in "${CHANGED[@]}"; do [ -n "$f" ] || continue; if in_scope "$f"; then IN+=("$f"); else DRIFT+=("$f"); fi; done

echo "fix-scope $KEY · fix-list line $ROUND: $HEADER"
echo "cited: ${#CITED[@]} path(s) ${CITED[*]} · ${#NAMES[@]} name(s) ${NAMES[*]}"
echo "trees: ${FROM:0:9} (last ${SRCF:-given} round) → ${TO:0:9} (now) · ${#CHANGED[@]} file(s) changed"
echo "IN-SCOPE ${#IN[@]}"; for f in "${IN[@]}"; do echo "- $f"; done
echo "DRIFT ${#DRIFT[@]}"; for f in "${DRIFT[@]}"; do echo "- $f"; done
if [ ${#CHANGED[@]} -eq 0 ]; then echo "READY: no file changed since the last ${SRCF:-given} round (${FROM:0:9})"
elif [ ${#DRIFT[@]} -eq 0 ]; then echo "READY: no drift — every changed file is cited by the open fix-list round"
else echo "NEEDS-DECISION (${#DRIFT[@]} file(s) outside the fix list — each is a dispute at the implement gate)"; fi
