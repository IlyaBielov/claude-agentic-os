#!/usr/bin/env bash
# board.sh — the ticket board as JSON, for the cockpit mod (.claude/mods/istl-cockpit).
#
#   board.sh            → one JSON object: { "tickets": [ … ], "repo": "<gh url>", "remote": "up|vpn|down", "at": <epoch> }
#                         (each ticket carries its own "jira" link)
#
# One ticket per .worktrees/<KEY>, newest state.md first — the same set and order as the status line's
# worktree rows. Phase, 🔒 and PR come from lib/board-rows.awk (+ lib/state-machine.awk), the very program
# statusline.sh runs, so the board and the cockpit agree by construction. It only READS: the status line's
# caches (${XDG_RUNTIME_DIR}/istl-cache: pr-status, git-state, probes — refreshed by its 1 Hz render) and
# work/<KEY>/{state,ticket,research}.md. No network, no git: a call costs one awk and one python.
#
# `acs` — the ticket's acceptance criteria as ac-status.sh --json ticks them (lib/criteria.ts, the one parser
# every gate reads), slimmed for reading: each criterion's short title, the ticket's own text, its state and
# fate, and the tests under it. ac-status costs ~0.7 s a ticket, so its answer is cached per ticket in
# istl-cache/board-ac/<KEY>.json under a signature of work/<KEY>/'s files and the worktree's git counts, and
# re-run when that moves or the cache is older than AC_TTL seconds (a spec run can go stale without either).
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
import json, os, re, subprocess, time
from concurrent.futures import ThreadPoolExecutor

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

serving, backend, remote = {}, {}, ""
for line in read(os.path.join(c, "probes")).splitlines():
    f = line.split()
    if len(f) >= 3 and f[0] == "SV":
        serving[f[1]] = f[2] == "🟢"
        backend[f[1]] = f[3] if len(f) > 3 else "local"
    elif len(f) >= 2 and f[0] == "RM":
        remote = f[1]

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
    })

# ── acceptance criteria (ac-status.sh --json), cached per ticket
acdir = os.path.join(c, "board-ac")
os.makedirs(acdir, exist_ok=True)
ttl = int(os.environ.get("AC_TTL", "300"))
DONE = {"pass", "skipped"}

def signature(t):
    d = os.path.join(work, t["key"])
    try:
        names = sorted(n for n in os.listdir(d) if os.path.isfile(os.path.join(d, n)))
    except OSError:
        return ""
    stamp = ",".join(f"{n}:{os.stat(os.path.join(d, n)).st_mtime_ns}" for n in names)
    # verify's media dirs too: a video lands after its `clip:` line, and a link is drawn only once its file exists
    shots = os.path.join(d, "screens")
    try:
        stamp += "," + ",".join(f"{r}:{os.stat(os.path.join(shots, r)).st_mtime_ns}" for r in sorted(os.listdir(shots))
                                if os.path.isdir(os.path.join(shots, r)))
    except OSError:
        pass
    return f"{stamp}|{t['git']['dirty']}/{t['git']['ahead']}"

# verify's screenshots and videos (`shot:` / `clip:` under a row), as absolute paths the pane links to;
# a file gone (a pruned round, a teardown) is dropped, never linked
def media(key, items):
    out = [{"path": os.path.join(work, key, m.get("path", "")), "caption": m.get("caption", "")} for m in items or []]
    return [m for m in out if os.path.isfile(m["path"])]

def slim(raw, key):
    items = []
    for a in raw.get("items", []):
        tests = [{"name": s.get("name", ""), "state": s.get("state", ""), "route": s.get("route", ""),
                  "headline": s.get("headline") is True, "note": s.get("note", "") if s.get("state") != "pass" else "",
                  "shots": media(key, s.get("shots")), "clips": media(key, s.get("clips"))}
                 for s in [*a.get("scenarios", []), *(a.get("children") or [])]]
        items.append({"n": a.get("n"), "title": a.get("title", ""), "text": a.get("text", ""),
                      "state": a.get("state", ""), "fate": a.get("fate", ""), "fateNote": a.get("fateNote", ""),
                      "note": a.get("note", ""), "tests": tests})
    live = [a for a in items if a["state"] != "deferred"]
    return {"source": raw.get("source", ""), "verdict": raw.get("verdict") or "",
            "done": sum(a["state"] in DONE for a in live), "total": len(live),
            "likely": sum(a["state"] == "likely" for a in live), "failed": sum(a["state"] in ("fail", "partial") for a in live),
            "later": len(items) - len(live), "items": items}

def criteria(t):
    # one ticket's trouble (a file renamed under the scan, a full disk, an odd ac-status answer) costs that
    # ticket its criteria, never the whole board
    try:
        return criteria_of(t)
    except Exception:
        return None

def criteria_of(t):
    sig, cache, held = signature(t), os.path.join(acdir, f"{t['key']}.json"), {}
    try:
        with open(cache, encoding="utf-8") as f:
            held = json.load(f)
        if held.get("sig") == sig and time.time() - held.get("at", 0) < ttl:
            return held["acs"]
    except (OSError, ValueError, KeyError):
        pass
    try:
        out = subprocess.run(["bash", os.path.join(ws, ".claude", "scripts", "check", "ac-status.sh"), t["key"], "--json"],
                             capture_output=True, text=True, timeout=30).stdout  # exit 1 = findings, JSON still printed
        acs = slim(json.loads(out), t["key"])
    except (subprocess.TimeoutExpired, ValueError):
        return held.get("acs")       # a slow or broken run keeps the last good criteria, never «no criteria yet»
    tmp = f"{cache}.tmp.{os.getpid()}"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump({"sig": sig, "at": time.time(), "acs": acs}, f, ensure_ascii=False)
    os.replace(tmp, cache)
    return acs

with ThreadPoolExecutor(max_workers=4) as pool:
    for t, acs in zip(tickets, pool.map(criteria, tickets)):
        t["acs"] = acs if acs and acs["items"] else None

tickets.sort(key=lambda t: (t["touched"], t["key"]), reverse=True)
print(json.dumps({"tickets": tickets, "repo": repo, "remote": remote, "at": int(time.time())}, ensure_ascii=False))
PY
