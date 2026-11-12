#!/usr/bin/env bash
# board.sh — the ticket board as JSON, for the cockpit mod (.claude/mods/istl-cockpit).
#
#   board.sh            → one JSON object: { "tickets": [ … ], "repo": "<gh url>", "remote": "up|vpn|down", "be": { … }, "at": <epoch> }
#                         (`be` = the cockpit header's BE row: remote · v1 · v2 · rabbit (up|starting|down) · swagger ·
#                         phase (v2 booting) · svc { ready, total, unhealthy, uptime, down[] } | null · ports)
#                         (each ticket carries its own "jira" link; `status` + `statusCat` = its column on the Jira
#                         board from istl-cache/jira-status — "" when Jira did not answer; `branch` = the worktree's
#                         git ref; `codex` = { role, since } while codex-run.sh runs for it, else null)
#
# One ticket per .worktrees/<KEY>, newest state.md first — the same set and order as the status line's
# worktree rows. Phase, 🔒 and PR come from lib/board-rows.awk (+ lib/state-machine.awk), the very program
# statusline.sh runs, so the board and the cockpit agree by construction. It reads the caches
# (${XDG_RUNTIME_DIR}/istl-cache: pr-status, git-state, probes, be-svc, jira-status, codex/run-*) and
# work/<KEY>/{state,ticket,research}.md; a call costs one awk and one python.
# It also KEEPS the caches fresh (2026-11-10, lib/board-cache.sh): the ticket rows left the status line, so the
# board starts the due PR (300 s) / git (45 s) / probe (10 s) / BE-services (30 s) refreshers itself — in the background, throttled, one
# flock per cache shared with the status line, so nothing is refreshed twice and this call never waits for the
# network (only the very first probe of a boot runs in the foreground). BOARD_NO_REFRESH=1 → read-only (tests).
#
# `cmd` — the command a person would type next, by the resume rule (CLAUDE.md § Entry points, the
# SessionStart "Resume state" block): a 🔒 gate → the SAME step's command (it shows the gate again);
# a /dev-exit `NEXT: /dev-…` note newer than the last phase line → that; a step started and not
# reported → that step; else the step after the last one done. The mod only puts it in the prompt —
# the person presses Enter, which is the typed command phase-launch-guard.sh counts as the approval.
set -uo pipefail

_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
WS=$(cd "$_here/../../.." && pwd -P)
C="${XDG_RUNTIME_DIR:-/tmp}/istl-cache"

KEYS=()
for d in "$WS"/.worktrees/*/; do
  [[ -d "$d" ]] || continue; k=${d%/}; k=${k##*/}; [[ "$k" == .* ]] && continue; KEYS+=("$k")
done

# ── keep the caches fresh: whoever draws them refreshes them (lib/board-cache.sh)
if [[ "${BOARD_NO_REFRESH:-0}" != 1 ]]; then
  . "$_here/../lib/ws.sh"; . "$_here/../lib/board-cache.sh"
  SLCACHE=$C; [[ -d "$C" ]] || mkdir -p "$C" 2>/dev/null
  printf -v NOW '%(%s)T' -1; BC_ENV=$_here; BE_ROW=1; declare -A MT=() PORT_OF=(); WTKEYS=("${KEYS[@]}")
  PRCACHE="$C/pr-status"; GITCACHE="$C/git-state"; PROBECACHE="$C/probes"; BESVCCACHE="$C/be-svc"
  if [[ -f "$WS/.worktrees/.ports" ]]; then
    while IFS= read -r _l; do
      _k=${_l%%=*}; [[ "$_l" == *=* && -z "${PORT_OF[$_k]+x}" ]] || continue
      _p=${_l#*=}; PORT_OF[$_k]=${_p%%[^0-9]*}
    done < "$WS/.worktrees/.ports"
  fi
  bc_gh_repo
  bc_refresh pr git probe besvc
fi

files=()
[[ -f "$C/pr-status" ]] && files+=("$C/pr-status")
[[ -f "$C/git-state" ]] && files+=("$C/git-state")
for k in "${KEYS[@]}"; do
  [[ -f "$WS/.claude/work/$k/state.md" ]] && files+=("$WS/.claude/work/$k/state.md")
  [[ -f "$WS/.claude/work/$k/ticket.md" ]] && files+=("$WS/.claude/work/$k/ticket.md")
done

SM_AWK=""; IFS= read -r -d '' SM_AWK < "$_here/../lib/state-machine.awk" || :
BOARD_AWK=""; IFS= read -r -d '' BOARD_AWK < "$_here/../lib/board-rows.awk" || :
ROWS=""
(( ${#KEYS[@]} > 0 )) && ROWS=$(awk -v keys="${KEYS[*]}" -v gs=1 "$SM_AWK$BOARD_AWK" "${files[@]}" /dev/null 2>/dev/null)

ROWS="$ROWS" WS="$WS" C="$C" AC_TTL="${AC_TTL:-300}" python3 -I - <<'PY'
import json, os, re, time

ws, c = os.environ["WS"], os.environ["C"]
work = os.path.join(ws, ".claude", "work")

def read(p):
    try:
        with open(p, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return ""

def first(p):
    return read(p).strip().splitlines()[0] if read(p).strip() else ""

repo, jira = first(os.path.join(c, "gh-repo")), first(os.path.join(c, "jira-base"))
jira = (jira or "https://ispeedtolead.atlassian.net").rstrip("/")

ports = {}
for line in read(os.path.join(ws, ".worktrees", ".ports")).splitlines():
    k, _, p = line.partition("=")
    m = re.match(r"\d+", p)
    if k and m and k not in ports:
        ports[k] = int(m.group())

# the backends (the cockpit header's BE row — the same probe cache the status line's fallback row reads):
# BE/MO/RB carry a dot (🟢 up · 🟠 starting · else down), MO also the boot phase, SW up|down, RM up|vpn|down
DOT = {"🟢": "up", "🟠": "starting"}
serving, backend, remote = {}, {}, ""
be = {"remote": "", "v1": "down", "v2": "down", "rabbit": "down", "swagger": False, "phase": "", "svc": None,
      "ports": {"v1": int(os.environ.get("ISTL_BE_PORT") or 3000), "v2": int(os.environ.get("ISTL_MONO_PORT") or 3001),
                "swagger": int(os.environ.get("ISTL_SWAGGER_PORT") or 8080)}}
for line in read(os.path.join(c, "probes")).splitlines():
    f = line.split()
    if len(f) >= 3 and f[0] == "SV":
        serving[f[1]] = f[2] == "🟢"
        backend[f[1]] = f[3] if len(f) > 3 else "local"
    elif len(f) >= 2 and f[0] == "RM":
        remote = be["remote"] = f[1]
    elif len(f) >= 3 and f[0] in ("BE", "MO"):
        be["v1" if f[0] == "BE" else "v2"] = DOT.get(f[2], "down")
        if f[0] == "MO" and len(f) > 3 and f[3] != "-" and be["v2"] != "up":
            be["phase"] = f[3]
    elif len(f) >= 2 and f[0] == "RB":
        be["rabbit"] = DOT.get(f[1], "down")
    elif len(f) >= 2 and f[0] == "SW":
        be["swagger"] = f[1] == "up"
# the monorepo services be-serve.sh selected: "RUNNING TOTAL UNHEALTHY UPTIME DOWNLIST" (empty = the stack is not up)
f = read(os.path.join(c, "be-svc")).split()
if len(f) >= 5 and f[0].isdigit() and f[1].isdigit() and int(f[1]) > 0:
    be["svc"] = {"ready": int(f[0]), "total": int(f[1]), "unhealthy": int(f[2]) if f[2].isdigit() else 0,
                 "uptime": "" if f[3] == "-" else f[3],
                 "down": [] if f[4] == "-" else [d.replace("-service", "") for d in f[4].split(",")]}

# the Jira board column per ticket (jira/jira-status.sh fills the cache once per session): KEY \t status \t category
jstatus = {}
for line in read(os.path.join(c, "jira-status")).splitlines():
    f = line.split("\t")
    if len(f) >= 2 and f[0] and f[1]:
        jstatus[f[0]] = (f[1], f[2] if len(f) > 2 else "")

# a Codex run in flight (codex/codex-run.sh's marker run-<KEY>-<role> = model|effort|epoch; one older than 15 min
# is a killed run's leftover)
codex = {}
try:
    for name in os.listdir(os.path.join(c, "codex")):
        m = re.fullmatch(r"run-([A-Z][A-Z0-9_]+-\d+)-([a-z-]+)", name)
        if not m:
            continue
        f = read(os.path.join(c, "codex", name)).strip().split("|")
        if len(f) >= 3 and f[2].isdigit() and time.time() - int(f[2]) <= 900:
            codex[m.group(1)] = {"role": m.group(2), "since": int(f[2])}
except OSError:
    pass

STEP = {1: "Research", 2: "Plan", 3: "Implement", 4: "Review", 5: "Push", 6: "Merge", 7: "Close", 8: "Close"}
SAME = {1: "/dev-research", 2: "/dev-plan", 3: "/dev-implement", 4: "/dev-review", 5: "/dev-push", 6: "/dev-merge",
        7: "/dev-close", 8: "/dev-close"}
AFTER = {1: "/dev-plan", 2: "/dev-implement", 3: "/dev-review", 4: "/dev-push --push", 5: "/dev-merge",
         6: "/dev-close", 7: "/dev-close", 8: "/dev-close"}
TOKEN = re.compile(r"^[a-z-]+ (started:|done|gate: |skipped)")
NEXT = re.compile(r"NEXT:\s*(.+?)\s*$")

tickets = []
for row in os.environ.get("ROWS", "").splitlines():
    f = row.split("\x1f")
    if len(f) < 16 or not f[0]:
        continue
    key, pr, prstate, synced, rank, gate, title, dirty, ahead, behind, hasgit, ref, ci, review, merge, base = f[:16]
    rank = int(rank or 0)
    state_p = os.path.join(work, key, "state.md")
    lines = read(state_p).splitlines()
    try:
        touched = int(os.path.getmtime(state_p))
    except OSError:
        touched = 0

    # The last /dev-exit `NEXT:` note counts only when no phase line came after it.
    nxt, last_tok, last_next = "", -1, -1
    for i, l in enumerate(lines):
        if TOKEN.match(l.lower()):
            last_tok = i
        m = NEXT.search(l) if l.startswith("note:") else None
        if m:
            nxt, last_next = m.group(1), i
    if last_next < last_tok:
        nxt = ""

    if gate == "gate":
        cmd = SAME.get(rank, "")
    elif nxt and (m := re.search(r"/dev-[a-z-]+(?: ([A-Z][A-Z0-9]+-\d+))?(?: --[a-z-]+)?", nxt)) and m.group(1) in (None, key):
        cmd = m.group()                       # a NEXT naming ANOTHER ticket's command is not this card's button
    elif prstate == "MERGED" and rank < 7 and gate != "active":   # a merged PR from an earlier round while this
        cmd = "/dev-close"                                          # round ships is not a close yet
    elif gate == "active":
        cmd = SAME.get(rank, "/dev-research")
    else:
        cmd = AFTER.get(rank, "/dev-research")
    if cmd and not re.search(r" [A-Z][A-Z0-9]+-\d+", cmd):
        verb, _, flag = cmd.partition(" ")
        cmd = f"{verb} {key}" + (f" {flag}" if flag else "")

    m = re.search(r"^title:\s*(.+)$", read(os.path.join(work, key, "research.md")), re.M)
    tickets.append({
        "key": key,
        "title": re.sub(r"^\[[^\]]*\]\s*", "", (m.group(1).strip() if m else title)),
        "rank": rank,
        "step": STEP.get(rank, ""),
        "gate": gate,
        "pr": ({"num": int(pr), "state": prstate, "ci": ci, "review": review, "merge": merge, "base": base,
                "url": f"{repo}/pull/{pr}" if repo else ""} if pr.isdigit() else None),
        "git": {"dirty": int(dirty or 0), "ahead": int(ahead or 0), "behind": int(behind or 0)},
        "port": ports.get(key),
        "serving": serving.get(key, False),
        "backend": backend.get(key, ""),
        "next": nxt,
        "cmd": cmd,
        "touched": touched,
        "jira": f"{jira}/browse/{key}",
        "status": jstatus.get(key, ("", ""))[0],
        "statusCat": jstatus.get(key, ("", ""))[1],
        "branch": "" if ref in ("", "?") else ref,
        "codex": codex.get(key),
    })

tickets.sort(key=lambda t: (t["touched"], t["key"]), reverse=True)
print(json.dumps({"tickets": tickets, "repo": repo, "remote": remote, "be": be, "at": int(time.time())}, ensure_ascii=False))
PY
