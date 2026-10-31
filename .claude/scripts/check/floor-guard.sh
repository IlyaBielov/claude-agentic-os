#!/usr/bin/env bash
# floor-guard.sh <KEY> — did the ticket LOOSEN a check in code or config? Deterministic, read-only on the tree.
#
# WHY: specs have a mechanical guard (spec-tamper.sh); code and configs had only the reviewer's judgment, and
# eslint-disable, @ts-expect-error, coverage ignores, `any`, a swallowed error or a raised budget were named
# nowhere. Tightening passes silently, loosening is said out loud — then a person decides at the Review gate
# whether it was meant («послаблено перевірку — так задумано?»); it is never an automatic FAIL.
#
# Input: the worktree as it is on disk vs its merge-base with origin/main (`git diff -M --unified=0`) + every
# untracked file. Skipped as owned elsewhere: specs and test helpers (spec-tamper.sh), lockfiles, *.md. A line
# moved (removed and added again in the same diff) is not new. What this repo's eslint already refuses
# (@ts-ignore / @ts-nocheck, empty catch / empty function) is not repeated — switching those rules off is.
# Categories (lib/floor_guard.py has the patterns):
#   eslint-disable · ts-expect-error · coverage-ignore · any (no-explicit-any is off here) · swallowed-error
#   (catchError → EMPTY / of(null), .catch(() => null)) · todo (TODO / FIXME / XXX / HACK) · not-implemented
#   tsconfig (strict* / noImplicit* … true → false or removed; skipLibCheck → true; extends changed)
#   eslint-config (a rule → off / warn, an error rule removed, ignores / extends changed)
#   budgets (angular.json maximumWarning / maximumError raised or removed) · coverage (new exclude, a lower
#   or removed threshold — angular.json or vitest / vite config). A direction it cannot tell → «(змінено)».
#
# Output: one `## round <N> · <ISO> · tree <id> · base <sha12> · <n>` block appended to work/<KEY>/floor-guard.md,
# a line a finding:  - <category> `file:line` — <the line, cut to 120 chars>
# A run with the same tree, merge-base and finding count as the last round appends nothing (idempotent) and
# prints that round again; a moved origin/main or a changed guard on the same tree is a new round.
# Last line: READY: floor clean · NEEDS-DECISION (floor: <n>) · ERROR: <why>. Exit 0 / 0 / 1.
#
# Env (the selftest): FLOOR_GUARD_WT = the tree instead of .worktrees/<KEY>, FLOOR_GUARD_OUT = the report file.
set -uo pipefail

KEY="${1:-}"
[ -n "$KEY" ] || { echo "ERROR: usage: floor-guard.sh <KEY>"; exit 1; }
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/../lib/ws.sh"
ROOT="$(ws_root)" || { echo "ERROR: no workspace root"; exit 1; }
WT="${FLOOR_GUARD_WT:-$ROOT/.worktrees/$KEY}"
OUT="${FLOOR_GUARD_OUT:-$ROOT/.claude/work/$KEY/floor-guard.md}"

git -C "$WT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: no worktree at $WT"; exit 1; }
MB="$(git -C "$WT" merge-base HEAD origin/main 2>/dev/null)" || { echo "ERROR: no merge-base of HEAD and origin/main in $WT"; exit 1; }
TREE="$(tree_id "$WT")" || { echo "ERROR: cannot read the tree of $WT"; exit 1; }

found="$(python3 -I "$SDIR/../lib/floor_guard.py" "$WT" "$MB")" || { echo "ERROR: floor_guard.py failed"; exit 1; }
n="$(grep -c . <<<"$found")"

mkdir -p "$(dirname "$OUT")" || { echo "ERROR: cannot create $(dirname "$OUT")"; exit 1; }
last="$(grep -E '^## round [0-9]+ ' "$OUT" 2>/dev/null | tail -1)"
if [ -n "$last" ] && [[ "$last" == *" · tree $TREE · base ${MB:0:12} · $n" ]]; then
  echo "(the last round already judged tree ${TREE:0:12} — unchanged)"
  sed -n "/^$(sed 's/[][\.*^$/]/\\&/g' <<<"$last")\$/,\$p" "$OUT"
else
  round=$(( $(grep -cE '^## round [0-9]+ ' "$OUT" 2>/dev/null || true) + 1 ))
  {
    [ -s "$OUT" ] && echo
    echo "## round $round · $(date -u +%Y-%m-%dT%H:%M:%SZ) · tree $TREE · base ${MB:0:12} · $n"
    if [ "$n" -eq 0 ]; then echo "- (нічого не послаблено)"
    else
      while IFS=$'\t' read -r cat f line text; do
        echo "- $cat \`$f:$line\` — $text"
      done <<<"$found"
    fi
  } >> "$OUT"
  sed -n "/^## round $round · /,\$p" "$OUT"
fi

echo
if [ "$n" -eq 0 ]; then echo "READY: floor clean"
else echo "NEEDS-DECISION (floor: $n): $KEY — each finding is a question at the Review gate: was the loosening meant?"; fi
exit 0
