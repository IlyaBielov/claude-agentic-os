#!/usr/bin/env bash
# scout-bash-guard.sh — PreToolUse(Bash) guard: the scout agent's Bash is the project index, nothing else.
#
# WHY. The scout needs Bash for the project index. ⚠ Claude Code does NOT hand the Grep / Glob tools to
# an agent that has Bash (verified 2026-10-15: a scout's tool list is Read + Bash only; no Bash-holding
# agent has called Grep since 2026-10-02), so its text search is `git -C <tree> grep` and its file
# listing `git -C <tree> ls-files` — both read-only, no stdin, cannot hang. With an open Bash it
# composed everything from shell instead: on ISTL-7711 (2026-10-15) it ran
# 14 `cd $W; grep …` pipelines and 0 `claude-db.sh` calls despite `agents/scout.md` saying «index
# FIRST» and «never cd», and one stdin-less `cat > ~/.scout_tmp_placeholder` hung for 39 minutes as a
# backgrounded shell, keeping a finished scout «running» in the HUD. Prose did not bind; this does.
# The planner, which has no Bash, used Grep/Glob/Read cleanly in the same session.
#
# Allowed for agent_type == scout (one command, optionally piped into plain filters):
#   [VAR=… ] bash <…>/.claude/scripts/index/claude-db.sh …
#   [VAR=… ] bash <…>/.claude/scripts/index/claude-reseed.sh --repo <worktree>
#   git -C <dir> log|show|diff|grep|ls-files|blame|rev-parse|status …
#   … | head | tail | grep | wc | sort | uniq | cut          (`2>/dev/null` / `2>&1` are fine)
# Everything else is refused with exit 2 + a hint: `cd`, `;` / `&&` / `||`, redirection, heredoc,
# `$(…)` / backticks, temp files, raw grep/find/sed/cat.
#
# Who is the scout: `agent_type` in the hook input; failing that, `agent_id` → the subagent's
# `<session>/subagents/agent-<id>.meta.json`. Neither present (the main loop, every other agent) →
# exit 0 untouched. Fail-OPEN on parse errors. Judges TEXT only, never runs anything.
# Fixtures for both directions live in scripts/health/hooks-contract-test.sh — run it after any edit.
set -uo pipefail

INPUT=$(cat)
SG_WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"; export SG_WS
MSG=$(printf '%s' "$INPUT" | python3 -c '
import sys, json, os, re, shlex
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit()
if d.get("tool_name") != "Bash":
    sys.exit()
agent = d.get("agent_type") or ""
if not agent and d.get("agent_id"):
    tp, sid = d.get("transcript_path") or "", d.get("session_id") or ""
    for base in (os.path.join(os.path.dirname(tp), sid), os.path.splitext(tp)[0], os.path.dirname(tp)):
        f = os.path.join(base, "subagents", "agent-%s.meta.json" % d["agent_id"])
        try:
            agent = json.load(open(f)).get("agentType") or ""
            break
        except Exception:
            pass
if agent != "scout":
    sys.exit()

cmd = str((d.get("tool_input") or {}).get("command") or "")
def refuse(why):
    print(why); sys.exit()

if "\n" in cmd.strip():
    refuse("a multi-line command")
if "`" in cmd or "$(" in cmd or "<(" in cmd:
    refuse("command substitution")
clean = re.sub(r"\s*(?:2>\s*/dev/null|2>&1)", " ", cmd)
# Split on UNQUOTED shell operators only: a quoted `&&`, `;` or `()` is a grep pattern, not an operator
# (review 2026-10-15). One `|` separates pipeline stages; every other operator outside quotes is refused.
raw_segs, cur, q, i = [], [], None, 0
while i < len(clean):
    ch = clean[i]
    if q:
        if ch == "\\" and q == "\x22" and i + 1 < len(clean):
            cur.append(clean[i:i + 2]); i += 2; continue
        if ch == q:
            q = None
        cur.append(ch); i += 1; continue
    if ch in "\x22\x27":
        q = ch; cur.append(ch); i += 1; continue
    if ch == "\\" and i + 1 < len(clean):
        cur.append(clean[i:i + 2]); i += 2; continue
    if ch == "|" and clean[i + 1:i + 2] != "|":
        raw_segs.append("".join(cur)); cur = []; i += 1; continue
    if ch in ";&|<>()":
        refuse("the shell operator `%s`" % clean[i:i + 2].strip())
    cur.append(ch); i += 1
if q:
    refuse("an unparsable command")
raw_segs.append("".join(cur))
try:
    segs = [shlex.split(s) for s in raw_segs]
except ValueError:
    refuse("an unparsable command")
if any(not s for s in segs):
    refuse("an empty pipeline stage")

first = segs[0]
# Only CLAUDE_DB= may prefix the call (the per-tree index): GIT_EXTERNAL_DIFF, GIT_CONFIG_*, BASH_ENV and
# friends turn a read into a program run (review 2026-10-15)
while first and re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", first[0]):
    if not first[0].startswith("CLAUDE_DB="):
        refuse("the environment prefix `%s`" % first[0].split("=")[0])
    first = first[1:]
WS = os.environ.get("SG_WS") or ""
CWD = str(d.get("cwd") or WS)
def ws_script(p, name):
    # the workspace copy only — a look-alike path elsewhere is a script the scout could have written
    real = os.path.realpath(os.path.join(CWD, p))
    return bool(WS) and real == os.path.join(WS, ".claude", "scripts", "index", name)
# long options git would accept abbreviated (`--out=` = `--output=`): any >= 4-char prefix counts
BAD_LONG = ("--open-files-in-pager", "--output", "--ext-diff", "--textconv")
ok = False
if len(first) >= 2 and first[0] == "bash":
    s = first[1]
    if ws_script(s, "claude-db.sh"):
        ok = True
    elif ws_script(s, "claude-reseed.sh") and "--repo" in first[2:]:
        ok = True
elif len(first) >= 4 and first[0] == "git" and first[1] == "-C":
    ok = first[3] in ("log", "show", "diff", "grep", "ls-files", "blame", "rev-parse", "status")
    # the flags that turn a read into a write or a command run (review 2026-10-15): `grep -O<cmd>` /
    # `--open-files-in-pager` runs a program on every hit, `--output=<f>` writes a file, `--ext-diff` and
    # `--textconv` run configured drivers. (`log/diff -O<orderfile>` is a read — only grep refuses -O.)
    for t in first[4:]:
        opt = t.split("=")[0]
        if (opt.startswith("--") and len(opt) >= 4 and any(b.startswith(opt) for b in BAD_LONG)) \
           or (first[3] == "grep" and re.match(r"^-[a-zA-Z]*O", t)):
            refuse("`git %s %s` (runs a program or writes a file)" % (first[3], t[:30]))
if not ok:
    refuse("`%s`" % " ".join(first)[:80])
# A filter stage reads stdin only: no file argument (a path, or any positional where none belongs), no
# output file (`sort -o`, `uniq IN OUT`), no follow (`tail -f` never ends), no recursion (`grep -r`)
VAL = {"head": "nc", "tail": "nc", "cut": "dfcb", "sort": "kt", "grep": "eABCm", "wc": "", "uniq": "fs"}
FLAGS = {"head": "nqv", "tail": "nqv", "wc": "lwcmL", "sort": "unrhVfbsk t", "uniq": "cdui", "cut": "dfcbs",
         "grep": "nviwxcloEFPHhsqABCe m"}
for s in segs[1:]:
    c = s[0]
    if c not in VAL:
        refuse("the pipe into `%s`" % c)
    pos, i = [], 1
    while i < len(s):
        t = s[i]
        if t.startswith("--"):
            if not re.match(r"^--(count|ignore-case|invert-match|word-regexp|line-regexp|files?-with(out)?-matches|only-matching|extended-regexp|fixed-strings|perl-regexp|line-number|no-filename|with-filename|quiet|silent|max-count=\d+|regexp=.*|lines=\S+|bytes=\S+|unique|numeric-sort|reverse|delimiter=.*|fields=\S+|characters=\S+|complement|only-delimited|key=\S+|field-separator=.*)$", t):
                refuse("`%s %s` in a pipe" % (c, t[:30]))
        elif re.match(r"^-\d+$", t) or (re.match(r"^\+\d+$", t) and c == "tail"):
            pass
        elif t.startswith("-") and len(t) > 1:
            for k, ch in enumerate(t[1:]):
                if ch not in FLAGS[c]:
                    refuse("`%s -%s` in a pipe (writes, follows or recurses)" % (c, ch))
                if ch in VAL[c]:
                    if k == len(t) - 2:
                        i += 1          # the value is the next token
                    break               # or the rest of this token
        else:
            pos.append(t)
        i += 1
    allowed = 1 if c == "grep" and not any(x == "-e" or x.startswith("--regexp") or re.match(r"^-[a-zA-Z]*e", x) for x in s[1:]) else 0
    if len(pos) > allowed or any("/" in p and c != "grep" for p in pos):
        refuse("`%s %s` in a pipe (a file argument — a filter reads its stdin only)" % (c, " ".join(pos)[:40]))
' 2>/dev/null)
[ -n "$MSG" ] || exit 0
printf 'scout-bash-guard: refused — %s is not a scout command.\nThe scout'"'"'s Bash runs ONLY `bash /abs/.claude/scripts/index/claude-db.sh <find|uses|component|route|…>`, `bash /abs/.claude/scripts/index/claude-reseed.sh --repo <worktree>` or `git -C <dir> log|show|diff|grep|ls-files|blame|rev-parse|status`, optionally piped into head/tail/grep/wc/sort/uniq/cut reading stdin only.\nText search: `git -C /abs/worktree grep -n --untracked -e <pattern> -- src`. File list: `git -C /abs/worktree ls-files --cached --others --exclude-standard -- '\''src/**/name*.ts'\''`. Read: the Read tool, absolute path. No cd, no ; / &&, no redirection, no heredoc, no temp files.\n' "$MSG" >&2
exit 2
