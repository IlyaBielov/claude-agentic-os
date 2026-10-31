#!/usr/bin/env bash
# review-bundle.sh — deterministic pre-compute for the review panel.
#
# WHY: every panel finder used to re-derive the SAME facts itself — 3 `git diff`s,
# the rule files, the changed sources, verify.md/specs.red.md/scenarios.md. Measured
# over 24 runs that was 248 Bash calls and ~28.7M cache-read tokens per review, 17×
# duplicated. This writes the shared facts ONCE, to disk, with (almost) no stdout —
# so the precompute costs the main loop ~0 tokens and every agent `cat`s instead of hunting.
#
# Usage: review-bundle.sh <worktree> [base] [outdir] [k=path ...]   (no outdir → a fresh unique dir
#        under ${TMPDIR:-/tmp}/review-bundle/ per run; read the path from the BUNDLE= line)
#        review-bundle.sh --check <outdir>     → FRESH / STALE vs the live worktree
# Prints ONE machine-readable summary line block (kept tiny on purpose): BUNDLE= · FILES= · EXTS= · RULES= · EVIDENCE= · TREE=.
set -uo pipefail
RULES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../rules" && pwd -P)"

# ── throwaway index: the working tree INCLUDING untracked files ─────────────
# `git diff <merge-base>` misses untracked files — a ticket's new files until the Commit step. So
# everything is staged into a PRIVATE index (the real one, and `git status`, stay untouched) built
# ONCE, and every diff reads it.
TMPIDX=""
trap '[ -n "$TMPIDX" ] && rm -f "$TMPIDX"' EXIT
build_index() {   # <worktree>
  TMPIDX=$(mktemp)
  cp "$(git -C "$1" rev-parse --absolute-git-dir)/index" "$TMPIDX"
  GIT_INDEX_FILE="$TMPIDX" git -C "$1" add -A -- . >/dev/null 2>&1
}
idx_diff() {   # <worktree> <base-sha> [extra git-diff args]
  local wt=$1 base=$2; shift 2
  GIT_INDEX_FILE="$TMPIDX" git -C "$wt" diff --cached "$base" "$@"
}

filesums() {   # <worktree> <base-sha> → "<sha> <path>" per changed file, skip list included
  local p
  idx_diff "$1" "$2" --name-only | sort | while IFS= read -r p; do
    printf '%s %s\n' "$(idx_diff "$1" "$2" -- "$p" | grep -v '^index ' | sha256sum | cut -d' ' -f1)" "$p"
  done
}

# --- freshness check: a bundle is a SNAPSHOT; an edit during the review makes its verdict stale ---
if [ "${1:-}" = "--check" ]; then
  CHK=${2:?bundle dir required}
  [ -f "$CHK/.stamp" ] || { echo "STALE: $CHK has no .stamp (built by an older version?) — rebuild"; exit 1; }
  # shellcheck disable=SC1090
  . "$CHK/.stamp"
  build_index "$STAMP_WORKTREE"
  NOW=$(idx_diff "$STAMP_WORKTREE" "${STAMP_MERGEBASE:-$(git -C "$STAMP_WORKTREE" merge-base "$STAMP_BASE" HEAD)}" | sha256sum | cut -d" " -f1)
  if [ "$NOW" = "$STAMP_SHA" ]; then
    echo "FRESH: $CHK still matches $STAMP_WORKTREE (built $STAMP_BUILT)"
    exit 0
  fi
  # A move onto a newer base (the /dev-push pre-flight's worktree-setup.sh fast-forwards the branch
  # under the uncommitted change; a human-approved rebase moves commits) moves the merge-base, so the diff against
  # the OLD one now carries main's commits. Same change on a new base is still the reviewed change.
  CUR_MB=$(git -C "$STAMP_WORKTREE" merge-base "$STAMP_BASE" HEAD 2>/dev/null)
  if [ -n "$CUR_MB" ] && [ "$CUR_MB" != "${STAMP_MERGEBASE:-}" ] \
     && [ "$(idx_diff "$STAMP_WORKTREE" "$CUR_MB" | grep -v '^index ' | sha256sum | cut -d" " -f1)" = "${STAMP_SHA_NOINDEX:-}" ]; then
    echo "FRESH: $CHK — same change, moved onto a newer $STAMP_BASE (built $STAMP_BUILT)"
    exit 0
  fi
  echo "STALE: $STAMP_WORKTREE changed since the bundle was built at $STAMP_BUILT."
  if [ -f "$CHK/.filesums" ]; then   # which files moved, so a gate can weigh a 1-line touch-up vs a rework
    MOVED=$(diff <(filesums "$STAMP_WORKTREE" "${STAMP_MERGEBASE:-$(git -C "$STAMP_WORKTREE" merge-base "$STAMP_BASE" HEAD)}") \
                 "$CHK/.filesums" | sed -n 's/^[<>] [0-9a-f]* *//p' | sort -u | tr '\n' ' ' | sed 's/ *$//')
    echo "  CHANGED_SINCE_REVIEW: ${MOVED:-?}"
  fi
  echo "  Any finding from this bundle may already be fixed, and any NEW defect is unreviewed."
  echo "  Rebuild the bundle and re-run the panel before trusting a verdict."
  exit 1
fi

WORKTREE=${1:?worktree path required}
BASE=${2:-origin/main}
OUT=${3:-}
shift $(( $# < 3 ? $# : 3 ))

[ -d "$WORKTREE/.git" ] || [ -f "$WORKTREE/.git" ] || { echo "REFUSED: $WORKTREE is not a git worktree"; exit 2; }
# NEVER default inside the worktree: an untracked 400KB dir there shows up in `git status`
# and lands in the NEXT review's own diff. Default to tmp; refuse an explicit in-worktree path.
# The default is UNIQUE PER RUN (mktemp -d): a fixed path + the rm -rf below let two sessions reviewing
# the same worktree name clobber each other's bundle mid-panel. Callers read the path from BUNDLE=.
FRESH_OUT=0
if [ -z "$OUT" ]; then
  mkdir -p "${TMPDIR:-/tmp}/review-bundle" \
    && OUT="$(mktemp -d "${TMPDIR:-/tmp}/review-bundle/$(basename "$WORKTREE").XXXXXX")" \
    || { echo "REFUSED: could not create a bundle dir under ${TMPDIR:-/tmp}/review-bundle"; exit 2; }
  FRESH_OUT=1
fi
case "$(cd "$(dirname "$OUT")" 2>/dev/null && pwd -P)/$(basename "$OUT")" in
  "$(cd "$WORKTREE" && pwd -P)"/*)
    echo "REFUSED: outdir '$OUT' is inside the worktree — it would pollute git status and the next diff"; exit 2 ;;
esac

git -C "$WORKTREE" rev-parse --verify -q "$BASE" >/dev/null || {
  echo "REFUSED: base ref '$BASE' not found — run 'git -C $WORKTREE fetch origin main' first"; exit 2; }

MB=$(git -C "$WORKTREE" merge-base "$BASE" HEAD) || { echo "REFUSED: no merge-base with $BASE"; exit 2; }

[ "$FRESH_OUT" = 1 ] || rm -rf "$OUT"   # an explicit outdir is rebuilt; a fresh mktemp dir is already empty
mkdir -p "$OUT/sources" "$OUT/rules" "$OUT/evidence"

# ── the ONE diff that is the whole truth ────────────────────────────────────
# the throwaway index compares the WORKING TREE **including untracked files** to the base — it unions
# committed + staged + unstaged + new. The old prompt made every agent run three separate
# diffs and mentally merge them; this is both cheaper and less error-prone.
build_index "$WORKTREE"
# Skip list: machine-written files no finder can judge. A lockfile bump alone is thousands of lines that
# every finder would read; it stays visible as one MANIFEST row, and the freshness stamp still covers it.
# Pathspec `*` matches across `/`, so each entry also catches nested copies.
NOISE=(':(exclude)*package-lock.json' ':(exclude)*yarn.lock' ':(exclude)*pnpm-lock.yaml'
       ':(exclude)*.min.js' ':(exclude)*.min.css' ':(exclude)*.map')
idx_diff "$WORKTREE" "$MB" -- . "${NOISE[@]}" > "$OUT/diff.patch"
idx_diff "$WORKTREE" "$MB" --stat -- . "${NOISE[@]}" > "$OUT/stat.txt"
idx_diff "$WORKTREE" "$MB" --name-status -- . "${NOISE[@]}" > "$OUT/files.txt"
idx_diff "$WORKTREE" "$MB" --name-only -- . "${NOISE[@]}" > "$OUT/.names"
SKIPPED=$(comm -23 <(idx_diff "$WORKTREE" "$MB" --name-only | sort) <(sort "$OUT/.names") | tr '\n' ' ' | sed 's/ *$//')

NFILES=$(wc -l < "$OUT/.names" | tr -d ' ')
NLINES=$(awk '/^[+-]/ && !/^(\+\+\+|---)/' "$OUT/diff.patch" | wc -l | tr -d ' ')

# ── full text of every changed file (context without grep-hunting) ──────────
TRUNCATED=""
while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  src="$WORKTREE/$rel"
  [ -f "$src" ] || continue                      # deleted files live in the patch only
  case "$(file -b --mime-encoding "$src" 2>/dev/null)" in binary) continue;; esac
  mkdir -p "$OUT/sources/$(dirname "$rel")"
  if [ "$(wc -c < "$src")" -gt 400000 ]; then
    head -c 400000 "$src" > "$OUT/sources/$rel"
    printf '\n\n… TRUNCATED at 400KB — read the real file at %s\n' "$src" >> "$OUT/sources/$rel"
    TRUNCATED="$TRUNCATED $rel"
  else
    cp "$src" "$OUT/sources/$rel"
  fi
done < "$OUT/.names"

# ── extensions + the rule files that actually bind to them ─────────────────
EXTS=$(sed 's/.*\.//' "$OUT/.names" | grep -v '/' | sort -u | tr '\n' ' ' | sed 's/ *$//')
has() { grep -qE "$1" "$OUT/.names"; }

pick() { [ -f "$RULES_DIR/$1" ] && cp "$RULES_DIR/$1" "$OUT/rules/"; }
pick flow-tdd-bdd.md                                             # always — governs the delivery loop
has '\.ts$'          && { pick code-angular-conventions.md; pick code-async-signals.md; pick code-forms-data.md; pick code-typescript.md; pick code-naming-structure.md; }
has '\.scss$'        && { pick code-scss-bem.md; pick code-naming-structure.md; pick flow-figma.md; }
has '\.html$'        && { pick code-accessibility.md; pick code-component-patterns.md; pick code-naming-structure.md; pick flow-figma.md; }
has '\.component\.ts$' && { pick code-accessibility.md; pick code-component-patterns.md; pick flow-figma.md; }
has '\.store\.ts$'   && pick code-signal-store.md
RULES=$(cd "$OUT/rules" && ls 2>/dev/null | tr '\n' ' ' | sed 's/ *$//')

# ── evidence artifacts, copied in so no agent walks the workspace ──────────
EVID=""
for kv in "$@"; do
  case "$kv" in
    *=*) k=${kv%%=*}; p=${kv#*=}
         if [ -f "$p" ]; then cp "$p" "$OUT/evidence/$k.md"; EVID="$EVID $k"; fi ;;
  esac
done

# ── hex audit: new hex literals that duplicate an existing CSS token (rules/flow-figma.md § Tokens) ──
# Computed here, not by a finder, so the token table is derived once and every finder reads the result.
if has '\.(scss|css|html)$'; then
  bash "$(dirname "${BASH_SOURCE[0]}")/../plan/design-tokens.sh" audit "$WORKTREE" --patch "$OUT/diff.patch" \
    > "$OUT/evidence/hexAudit.md" 2>/dev/null
  if [ -s "$OUT/evidence/hexAudit.md" ]; then EVID="$EVID hexAudit"; else rm -f "$OUT/evidence/hexAudit.md"; fi
fi

# ── MANIFEST: the single entry point every agent reads first ───────────────
{
  echo "# Review bundle — PRE-COMPUTED. Do NOT run \`git diff\`; do NOT re-derive any of this."
  echo
  echo "Repo under review: \`$WORKTREE\`  ·  base \`$BASE\` (merge-base \`${MB:0:12}\`)"
  echo "Scope: **$NFILES files, $NLINES changed lines**, extensions: ${EXTS:-none}"
  echo
  echo "| what | where |"
  echo "|---|---|"
  echo "| **The complete diff** (committed + staged + unstaged, already unioned) | \`$OUT/diff.patch\` |"
  echo "| Per-file stat | \`$OUT/stat.txt\` |"
  echo "| Changed files + status | \`$OUT/files.txt\` |"
  echo "| **Full current text of every changed file** | \`$OUT/sources/<same relative path>\` |"
  echo "| Project rules binding to THIS diff (authoritative, override any framework default) | \`$OUT/rules/\` — ${RULES:-none} |"
  [ -n "$EVID" ] && echo "| Ticket evidence |\`$OUT/evidence/\` —$EVID |"
  echo
  echo "Unchanged files you need for context are NOT in the bundle — read them from"
  echo "\`$WORKTREE/<path>\` directly. Everything above is already here: reading it again"
  echo "from git or the worktree is pure waste."
  [ -n "$TRUNCATED" ] && { echo; echo "⚠ Truncated at 400KB:$TRUNCATED"; }
  [ -n "$SKIPPED" ] && { echo; echo "Also changed, left out as machine-written (lockfile / minified / sourcemap): $SKIPPED"; }
} > "$OUT/MANIFEST.md"

rm -f "$OUT/.names"

# Snapshot identity, for `review-bundle.sh --check <outdir>`.
{
  echo "STAMP_WORKTREE=$(cd "$WORKTREE" && pwd -P)"
  echo "STAMP_BASE=$BASE"
  echo "STAMP_MERGEBASE=$MB"
  # Stamped over the FULL diff, skip list included: a lockfile edited after the review is still a change.
  echo "STAMP_SHA=$(idx_diff "$WORKTREE" "$MB" | sha256sum | cut -d' ' -f1)"
  echo "STAMP_SHA_NOINDEX=$(idx_diff "$WORKTREE" "$MB" | grep -v '^index ' | sha256sum | cut -d' ' -f1)"
  echo "STAMP_BUILT=$(date -Is)"
} > "$OUT/.stamp"
filesums "$WORKTREE" "$MB" > "$OUT/.filesums"

# stdout: deliberately tiny — this is read by the main loop, so it must cost ~nothing.
echo "BUNDLE=$OUT"
echo "FILES=$NFILES LINES=$NLINES${SKIPPED:+ SKIPPED=$(wc -w <<<"$SKIPPED" | tr -d ' ')}"
echo "EXTS=${EXTS:-none}"
echo "RULES=${RULES:-none}"
echo "EVIDENCE=${EVID:-none}"
# the reviewed code's tree id — /dev-review writes it into review.md's `## round N` header, fix-scope.sh reads it
echo "TREE=$(. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh" && tree_id "$WORKTREE" 2>/dev/null)"
