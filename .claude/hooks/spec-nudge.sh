#!/usr/bin/env bash
# spec-nudge.sh — PostToolUse(Write|Edit) NON-BLOCKING nudge.
# When an Angular source file (component/service/pipe/directive) is written/edited and
# has NO sibling *.spec.ts, emit an advisory note asking for a spec. NEVER blocks: always
# exits 0; when it has something to say it returns additionalContext so Claude relays it.
# Reads the PostToolUse hook JSON on stdin ({ tool_input: { file_path } }).
set -euo pipefail

IN="$(cat)"
# python3 (always present) — NOT node, which is nvm-only and absent from a bare PATH,
# where the two node calls silently no-op'd. Matches the other hooks' python3 convention.
FILE="$(printf '%s' "$IN" | python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit()
ti = d.get("tool_input") or {}
sys.stdout.write(ti.get("file_path") or ti.get("path") or "")
' 2>/dev/null || true)"

# Only care about real Angular source .ts (skip specs, d.ts, non-ts).
case "$FILE" in
  ""|*.spec.ts|*.d.ts) exit 0 ;;
  *.ts) ;;
  *) exit 0 ;;
esac
[ -f "$FILE" ] || exit 0

# Classify by decorator; only nudge for the four testable kinds.
kind=""
grep -qE '@Component\(' "$FILE" && kind=component
[ -z "$kind" ] && grep -qE '@Injectable\(' "$FILE" && kind=service
[ -z "$kind" ] && grep -qE '@Pipe\(' "$FILE" && kind=pipe
[ -z "$kind" ] && grep -qE '@Directive\(' "$FILE" && kind=directive
[ -n "$kind" ] || exit 0

SPEC="${FILE%.ts}.spec.ts"
[ -f "$SPEC" ] && exit 0   # already tested — silent

# Guard against an unset CLAUDE_PROJECT_DIR (set -u) — fall back to this hook's own location.
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJ_DIR="${CLAUDE_PROJECT_DIR:-$(cd "$SDIR/../.." && pwd -P)}"
SKILL_SCAFFOLD="$PROJ_DIR/.claude/skills/angular-unit-testing/scripts/scaffold-spec.sh"
MSG="No unit test for this ${kind}: $(basename "$FILE") has no sibling $(basename "$SPEC"). Consider scaffolding one — bash ${SKILL_SCAFFOLD} ${FILE} — and use the /angular-unit-testing skill for the correct Vitest pattern. (Non-blocking reminder.)"

# Emit as PostToolUse additionalContext so Claude sees it; exit 0 = never blocks.
MSG="$MSG" python3 -c '
import os, json
sys_msg = os.environ.get("MSG", "")
print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": sys_msg}}))
' 2>/dev/null || true
exit 0
