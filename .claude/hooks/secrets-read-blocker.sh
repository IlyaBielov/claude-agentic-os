#!/usr/bin/env bash
# secrets-read-blocker.sh — PreToolUse(Read|Grep|Bash + the WebStorm MCP readers) guard for credential files.
#
# WHY A HOOK AND NOT `permissions.deny: Read(**/.env)`. Under auto mode a `Read()` deny rule makes
# the permission layer prompt on EVERY Bash command it cannot resolve statically — `cd <dir>; grep
# <pattern> <relative-file>` is the classic shape ("a Read() deny rule is configured; only you can
# approve running it anyway"). That prompt fires on ordinary read-only work and cannot be allow-listed
# away. So the Read() deny rules were removed (2026-09-03) and this hook now does their job: same
# protected basenames, exit 2 + stderr so the agent self-corrects, ZERO prompts for everything else.
#
# Protected basenames: .env / .env.<anything> (except .env.example|.env.sample|.env.template),
# .jira-creds, .istl-creds, *.pem, id_rsa, id_ed25519 (their .pub halves are NOT protected).
# Fail-OPEN on parse errors; judges TEXT only, never runs anything. Backstop, not a vault.
# Fixtures for both directions live in scripts/hooks-contract-test.sh — run it after any edit.
set -uo pipefail

INPUT=$(cat)
# Prose is not a read. Two shapes are dropped from a Bash command before it is judged, because they
# NAME a file without opening it: a DATA heredoc body (`cat > note.md <<EOF` / `tee f <<EOF` — a
# heredoc fed to a shell or interpreter is kept) and the quoted text of `state-log.sh <KEY> line "…"`
# (the sanctioned state.md writer). Both were real false blocks: a session note and a review-gate note
# that mentioned `apps/lead-service/.env` (2026-09-14).
PARSED=$(printf '%s' "$INPUT" | python3 -c '
import sys, json, re
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit()
ti = d.get("tool_input") or {}
if str(d.get("tool_name") or "").startswith("mcp__"):
    # an MCP reader (WebStorm read_file / search_*): every string argument is a potential path or mask
    arg = " ".join(str(v) for v in ti.values() if isinstance(v, str))
elif d.get("tool_name") == "Grep":
    # path AND glob: `Grep {path: <repo>, glob: ".env*"}` reads the files the glob selects
    arg = " ".join(str(ti.get(k) or "") for k in ("path", "glob"))
else:
    arg = ti.get("command") or ti.get("file_path") or ti.get("path") or ""
if d.get("tool_name") == "Bash":
    HD = re.compile(r"<<(-?)[ \t]*([\x27\x22]?)([A-Za-z_][A-Za-z0-9_]*)\2")
    EXEC = re.compile(r"\|\s*(sudo\s+)?(bash|sh|zsh|python3?|node|perl|ruby)\b")
    out, lines, i = [], arg.split("\n"), 0
    while i < len(lines):
        ln = lines[i]; out.append(ln); i += 1
        m = HD.search(ln)
        if not m:
            continue
        seg = re.split(r"\$\(|;|&&|\|\||\(", ln[:m.start()])[-1].strip()
        if re.match(r"(cat|tee)\b", seg) and not EXEC.search(ln):
            term, dash = m.group(3), m.group(1) == "-"
            while i < len(lines) and (lines[i].lstrip("\t") if dash else lines[i]) != term:
                i += 1
            i += 1
    arg = "\n".join(out)
    arg = re.sub(r"(state-log\.sh\s+\S+\s+line\s+)(\x22(?:[^\x22\\]|\\.)*\x22|\x27[^\x27]*\x27)", lambda m: m.group(1) + "\x22\x22", arg)
print(d.get("tool_name") or "")
print(arg.replace("\n"," "))
' 2>/dev/null)
TOOL=$(printf '%s' "$PARSED" | sed -n '1p')
ARG=$(printf '%s' "$PARSED" | sed -n '2p')
[ -n "$ARG" ] || exit 0

# One basename alternation; `.env` may carry a suffix (.env.local, .env.production) but the
# example/sample/template variants are documentation, not secrets.
SECRET='(\.env(\.[A-Za-z0-9_.-]+)?|\.jira-creds|\.istl-creds|[A-Za-z0-9_.-]*\.pem|id_rsa|id_ed25519)'
NOTSECRET='\.env\.(example|sample|template)$'

block() {
  printf 'secrets-read-blocker: refused — %s names a protected credential file (%s).\nThese files are user-owned and never read by an agent; ask the user for the value you need instead.\n' "$TOOL" "$1" >&2
  exit 2
}

case "$TOOL" in
  Read)
    BASE=$(basename -- "$ARG")
    if printf '%s' "$BASE" | grep -Eq "^${SECRET}$" && ! printf '%s' "$BASE" | grep -Eq "$NOTSECRET"; then
      block "$BASE"
    fi
    ;;
  Grep|Bash|mcp__*)
    # Dequote so `cat ".env"` is still seen; then take every path-looking word whose basename is a
    # protected one. A word is delimited by whitespace / ; & | ( ) = , so `FOO=.env`, `(cat .env)` and
    # `os.path.join("/x/.claude", ".jira-creds")` all count, while `process.env` (no delimiter before
    # `.env`) does not. An MCP reader's arguments (pathInProject, fileMask, query) are judged the same way.
    DEQ=$(printf '%s' "$ARG" | tr -d "\"'")
    HIT=$(printf '%s' "$DEQ" | tr ';&|()=,' '       ' | tr -s '[:space:]' '\n' \
          | grep -E "(^|/)${SECRET}$" | grep -Ev "$NOTSECRET" | grep -Ev '\.pub$' | head -1)
    [ -n "$HIT" ] && block "$HIT"
    # A glob that can only resolve to protected files is a read of them: `.env*`, `--include=.env*`,
    # `.jira-cred?`, `.istl-c*`, `id_rsa*` (the shell or the tool expands it after we have judged the text).
    GLOB=$(printf '%s' "$DEQ" | tr ';&|()=,' '       ' | tr -s '[:space:]' '\n' \
          | grep -E '(^|/)(\.env|\.jira-c|\.istl-c|id_rsa|id_ed25519)[A-Za-z0-9_.-]*[*?]' | head -1)
    [ -n "$GLOB" ] && block "$GLOB"
    ;;
esac
exit 0