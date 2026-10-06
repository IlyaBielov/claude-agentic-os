#!/usr/bin/env bash
# verification-gate.sh — PostToolUse (Write|Edit) independent-evaluator gate.
# AUTO-FIXES the changed Angular file first (eslint --fix + prettier --write, in place), then
# re-lints. Silent on success, exit 2 + stderr only on errors that survive --fix (genuinely
# non-auto-fixable), shown to Claude so it self-corrects. Auto-fixing here keeps every edit
# CI-clean (lint + prettier) instead of leaving formatting/fixable debt for the Ship-phase gate.
# EXCEPTION: prettier --write is SKIPPED when the file's committed (HEAD) version is already
# non-prettier-compliant — reindenting legacy debt explodes the diff with pure-whitespace lines
# that bury the real change. New/untracked and already-clean files are still formatted.
# Path-agnostic: finds the Angular root (angular.json) by walking up from the file,
# so it works with any project without hardcoding a path. No jq dependency (uses python3).
#
# Fast by design: lints ONLY the changed file (not the whole project, no test run).
# Full unit tests belong in the review/verify phase, not on every edit.
set -uo pipefail

INPUT=$(cat)

# Extract tool_input.file_path from the hook JSON without jq (python3 is always present).
FILE_PATH=$(printf '%s' "$INPUT" | python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
except Exception:
    print(""); sys.exit()
ti = d.get("tool_input") or {}
print(ti.get("file_path") or "")
' 2>/dev/null)

[ -n "$FILE_PATH" ] || exit 0
[ -f "$FILE_PATH" ] || exit 0
# Absolute paths only — the root-walk below relies on it; a relative path would
# bottom out at "." (never "/") and spin until the hook times out.
case "$FILE_PATH" in /*) ;; *) exit 0 ;; esac

# Only gate front-end source files
case "$FILE_PATH" in
  *.ts|*.html|*.scss) ;;
  *) exit 0 ;;
esac
case "$FILE_PATH" in *.d.ts) exit 0 ;; esac

# Walk up to the Angular project root (directory containing angular.json)
dir=$(dirname "$FILE_PATH")
root=""
while [ "$dir" != "/" ] && [ -n "$dir" ]; do
  if [ -f "$dir/angular.json" ]; then root="$dir"; break; fi
  dir=$(dirname "$dir")
done
[ -n "$root" ] || exit 0                       # not an Angular project → skip

ESLINT="$root/node_modules/.bin/eslint"
[ -x "$ESLINT" ] || exit 0                      # no local eslint → skip (never false-block)
PRETTIER="$root/node_modules/.bin/prettier"

# LEGACY-DEBT GUARD: both `eslint --fix` and `prettier --write` rewrite the WHOLE file, so touching
# a file whose committed (HEAD) version is already formatting-dirty explodes the diff with hundreds
# of pure-whitespace lines that bury the real change (and there is no CI prettier/lint gate to
# justify it). If the base is already dirty, leave formatting alone AND don't run the blocking
# re-lint (we can't cheaply separate pre-existing debt from a newly-introduced error — that's the
# reviewer/verify job). New/untracked files and files whose base is already clean get the full
# auto-fix + gate below. Dirtiness is judged with the project's own prettier config, resolved from
# the file's path via --stdin-filepath (no temp files, no serve-watch triggers).
if [ -x "$PRETTIER" ]; then
  rel=$(git -C "$root" ls-files --full-name --error-unmatch -- "$FILE_PATH" 2>/dev/null)
  if [ -n "$rel" ]; then
    base=$(git -C "$root" show "HEAD:$rel" 2>/dev/null)
    if [ -n "$base" ]; then
      formatted=$(printf '%s' "$base" | (cd "$root" && "$PRETTIER" --stdin-filepath "$FILE_PATH") 2>/dev/null)
      if [ -n "$formatted" ] && [ "$formatted" != "$base" ]; then
        MSG="verification-gate: $FILE_PATH is already formatting-dirty at HEAD — skipped whole-file auto-format so the diff stays minimal (lint is still checked at review/Ship)."
        MSG="$MSG" python3 -c 'import os,json;print(json.dumps({"systemMessage":os.environ["MSG"]}))' 2>/dev/null
        exit 0
      fi
    fi
  fi
fi

# Auto-fix FIRST (user rule): eslint --fix, then prettier --write — both edit the file in place.
# Failures here never block (|| true); the re-check below is the gate. Prettier last so its
# formatting wins, mirroring the Ship-phase lint-parity gate.
(cd "$root" && "$ESLINT" --fix "$FILE_PATH") >/dev/null 2>&1 || true
if [ -x "$PRETTIER" ]; then (cd "$root" && "$PRETTIER" --write "$FILE_PATH") >/dev/null 2>&1 || true; fi

# Re-lint: whatever survives --fix is NOT auto-fixable → block on it.
OUT=$( (cd "$root" && "$ESLINT" "$FILE_PATH") 2>&1 ); CODE=$?

if [ "$CODE" -eq 1 ]; then
  # eslint exit 1 = non-auto-fixable lint errors remain → block
  printf 'verification-gate: non-auto-fixable eslint errors remain in %s (after eslint --fix + prettier --write)\n\n%s\n' "$FILE_PATH" "$OUT" >&2
  exit 2
fi

if [ "$CODE" -ne 0 ]; then
  # exit 2+ = eslint config/runtime problem → surface but DON'T block legit edits.
  # Build the JSON via python so a quote/backslash in the path can't produce invalid JSON.
  MSG="verification-gate: eslint could not run on $FILE_PATH (exit $CODE); not blocking."
  MSG="$MSG" python3 -c 'import os,json;print(json.dumps({"systemMessage":os.environ["MSG"]}))'
fi

exit 0
