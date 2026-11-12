#!/usr/bin/env bash
# session-handoff-end.sh — SessionEnd hook (fires on /exit, logout, clear, …).
# SessionEnd CANNOT block and its stdout is NOT shown to the user — it is side-effects
# only. This hook:
#   (A) rewrites the `## handoff` section of work/_session.md — an open-work snapshot surfaced next
#       time by session-resume-start.sh — keeping its `## note` section (/dev-exit's) untouched,
#       plus a `- sweep:` row naming work/<KEY>/ caches no phase ever ran in (→ /dev-sweep),
#   (B) reconciles .worktrees/.ports — drops entries whose worktree dir is gone.
# `--note` mode (called by /dev-exit): stdin is the curated note body instead of the hook JSON; it
# replaces the `## note` section and refreshes the handoff in the same write. work/_session.md is the
# ONE session-to-session file (it replaced _session-note.md + _session-handoff.md, 2026-10-02).
# Fail-OPEN and SILENT: always exit 0; never print noise. No jq (python3).
set -uo pipefail

NOTE_MODE=0; [ "${1:-}" = "--note" ] && NOTE_MODE=1
INPUT=$(cat 2>/dev/null || true)
NOTE_BODY=""; if [ "$NOTE_MODE" = 1 ]; then NOTE_BODY="$INPUT"; INPUT='{"reason":"dev-exit note"}'; fi
REASON=$(printf '%s' "$INPUT" | python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
except Exception:
    print(""); sys.exit()
print(d.get("reason") or "")
' 2>/dev/null)

# Workspace root: prefer the hook-provided var, else derive from this script location.
ROOT="${CLAUDE_PROJECT_DIR:-}"
if [ -z "$ROOT" ]; then
  SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
  ROOT="${SDIR%/.claude/hooks}"
fi
WORK="$ROOT/.claude/work"
WT="$ROOT/.worktrees"
PORTS="$WT/.ports"
NOW="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || echo unknown)"
mkdir -p "$WORK" 2>/dev/null || true

# No worktrees → nothing to snapshot/reconcile.
[ -d "$WT" ] || exit 0

# (B) reconcile .ports — keep only lines whose worktree dir still exists (under the
# same lock worktree-serve.sh uses, so we don't race an allocate-append).
if [ -f "$PORTS" ]; then
  (
    flock -w 3 9 2>/dev/null || true
    tmp="$PORTS.tmp"
    : > "$tmp"
    while IFS='=' read -r k p; do
      [ -n "$k" ] || continue
      [ -d "$WT/$k" ] && printf '%s=%s\n' "$k" "$p" >> "$tmp"
    done < "$PORTS"
    mv "$tmp" "$PORTS" 2>/dev/null || rm -f "$tmp"
  ) 9>"$(mkdir -p "${XDG_RUNTIME_DIR:-/tmp}/istl-locks" && echo "${XDG_RUNTIME_DIR:-/tmp}/istl-locks/ports.lock")" 2>/dev/null || true
fi

# (A) open-work snapshot — the note section is carried over (or replaced in --note mode)
SESSION="$WORK/_session.md"
if [ "$NOTE_MODE" = 1 ]; then
  NOTE_SEC="$(printf '## note — %s\n%s\n' "$NOW" "$(printf '%s' "$NOTE_BODY" | sed '/^# Session note/d')")"
else
  NOTE_SEC="$(awk '/^## note/{f=1} /^## handoff/{f=0} f' "$SESSION" 2>/dev/null)"
fi
{
  echo "# Session — read by session-resume-start.sh; written only by session-handoff-end.sh"
  if [ -n "$NOTE_SEC" ]; then echo; printf '%s\n' "$NOTE_SEC"; fi
  echo
  echo "## handoff — $NOW (ended: ${REASON:-?})"
  echo "Open ticket work (worktrees + work/<KEY>/state.md):"
  found=0
  for d in "$WT"/*/; do
    [ -d "$d" ] || continue
    git -C "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1 || continue
    found=1
    key="$(basename "$d")"
    br="$(git -C "$d" branch --show-current 2>/dev/null || echo '?')"
    dirty="$(git --no-optional-locks -C "$d" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
    unpushed=0
    if git -C "$d" rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
      unpushed="$(git -C "$d" rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0)"
    fi
    # The row's status: the last phase line (never a bare `run start:`), unless a `note: … NEXT …` line
    # (/dev-exit's resume line) was appended after it — then that note, which names the next action.
    phase="$(awk '/^[[:space:]]*$/ || /^run start:/ { next }
                  /^note:/ { if ($0 ~ /NEXT/) { n = $0; nl = NR }; next }
                  { p = $0; pl = NR }
                  END { if (nl > pl) print n; else if (pl) print p; else print "no phase yet" }' \
             "$WORK/$key/state.md" 2>/dev/null)"
    [ -n "$phase" ] || phase="no state"
    port="$(grep "^$key=" "$PORTS" 2>/dev/null | cut -d= -f2)"
    live=""
    if [ -n "$port" ]; then
      if ss -ltn 2>/dev/null | grep -qE "[:.]$port\b"; then live=" · serve :$port live"; else live=" · serve :$port stopped"; fi
    fi
    printf -- '- %s  branch %s · %s uncommitted · %s unpushed · %s%s\n' \
      "$key" "$br" "$dirty" "$unpushed" "$phase" "$live"
  done
  [ "$found" = "1" ] || echo "- (none)"
  # work/<KEY>/ caches no phase ever ran in (no state.md, or no `<token> done|started` line): /dev-sweep's
  stale=""
  for d in "$WORK"/*-[0-9]*/; do
    [ -d "$d" ] || continue
    grep -qE '^[a-z-]+ (done|started)' "$d/state.md" 2>/dev/null && continue
    stale="$stale $(basename "$d")"
  done
  [ -n "$stale" ] && printf -- '- sweep:%s  work/ cache with no phase line (no state.md or no done/started) · NEXT: /dev-sweep\n' "$stale"
} > "$SESSION.tmp" 2>/dev/null || true
# Atomic publish: a mid-loop kill (SessionEnd's ~1.5s budget, raised to timeout:15 in settings.local.json)
# leaves the .tmp, never a truncated _session.md the next session would read.
mv "$SESSION.tmp" "$SESSION" 2>/dev/null || rm -f "$SESSION.tmp" 2>/dev/null || true

exit 0
