#!/usr/bin/env python3
"""history.py — the ticket ledger behind `history.sh` (see its header for the contract).

Everything here is deterministic: copying artifacts, counting state.md lines, parsing the fixed
headers of returns.md / retro-N.md / lessons.md. Judgment (what a return MEANS, which lesson to
learn) belongs to /dev-retro and the `retro` agent; this file only keeps their records honest.
"""
import fcntl, json, os, re, shutil, subprocess, sys, urllib.parse
from datetime import datetime, timedelta, timezone
from fnmatch import fnmatch
from pathlib import Path

HERE = Path(__file__).resolve().parent
WS = HERE.parent.parent.parent
WORK = WS / ".claude" / "work"
HIST = Path(os.environ.get("ISTL_HISTORY_DIR") or WS / ".claude" / "history")
LESSONS = HIST / "lessons.md"
KEY_RE = re.compile(r"^[A-Z][A-Z0-9_]+-[0-9]+$")   # = lib/ws.sh KEY_PAT
ISO_RE = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:[+-]\d{2}:\d{2}|Z)")

# What a round keeps: the decisions and the evidence, not the code (git has it) and not the images
# (INDEX.md has their captions). ticket.md stays — it is the requirement AS WE READ IT, which is what
# tells «we missed it» from «the ticket changed after we shipped».
KEEP = ["state.md", "ticket.md", "research.md", "git.md", "plan.md", "plan-critic.md", "qa-cases.md",
        "design.md", "design-feedback.md", "implement.md", "check.md", "verify.md", "db-writes.md", "fix-list.md", "review.md",
        "perf/compare.md", "attachments/INDEX.md", "session-trace.md", "dev-test-plan.md"]
SOURCES = ["jira", "slack", "dm", "user"]
RETURN_STATUS = re.compile(r"^(open|retro-\d+|not-ours|dup)$")
CLASSES = ["research", "plan", "specs", "implement", "review", "verify", "merge", "env", "not-ours"]
# A session retro (/dev-retro after the merge) classifies FRICTION — what cost time or accuracy while we worked — not escapes.
FRICTION = ["system", "tech", "business", "decision"]
LESSON_STATUS = ["proposed", "applied", "rejected", "retired"]
# why a system friction / an escape happened (agents/retro.md § Cause type): no rule · a rule that did not
# fire · a script or hook bug. `adherence` lessons raise salience or consolidate — never add a paragraph.
CAUSES = ["gap", "adherence", "bug"]
# the lesson kinds a `--change "<kind> · <file> — <what>"` starts with; `consolidate` removes text (`−<n> B`)
KINDS = ["script", "hook", "skill", "agent", "rule", "brief", "consolidate"]
SIGNALS = re.compile(r"\b(bug|bugs|broken|regression|reopen\w*|fail\w*|doesn'?t work|not work\w*|wrong|error)\b"
                     r"|баг|не працю|не работа|помилк|ошибк|зламал|сломал|не так|не відобража|не показу|повернул|верну",
                     re.I)


def die(msg, code=2):
    print(msg)
    sys.exit(code)


def now_iso():
    return datetime.now().astimezone().replace(microsecond=0).isoformat()


def parse_iso(s):
    try:
        return datetime.fromisoformat(s.replace("Z", "+00:00"))
    except Exception:
        return None


def lock(name):
    d = Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "istl-locks"
    d.mkdir(parents=True, exist_ok=True)
    fh = open(d / f"{name}.lock", "w")
    fcntl.flock(fh, fcntl.LOCK_EX)
    return fh


def read(p):
    try:
        return Path(p).read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def check_key(k):
    if not k or not KEY_RE.match(k):
        die(f"REFUSED: '{k}' is not a ticket key (e.g. ISTL-1234)")
    return k


def opt(args, name, default=None):
    if name in args:
        i = args.index(name)
        if i + 1 >= len(args):
            die(f"REFUSED: {name} needs a value")
        v = args[i + 1]
        del args[i:i + 2]
        return v
    return default


def flag(args, name):
    if name in args:
        args.remove(name)
        return True
    return False


# ── state.md → round facts ──────────────────────────────────────────────────────────────────────────
def round_facts(wd: Path, key: str):
    st = read(wd / "state.md")
    lines = st.splitlines()
    origin = next((m.group(0) for l in lines if l.startswith("run start:") for m in [ISO_RE.search(l)] if m), None)
    if not origin:
        origin = next((m.group(0) for l in lines for m in [ISO_RE.search(l)] if m), "")
    ships = [l for l in lines if l.startswith("ship done:")]
    prs = [m.group(1) for l in ships for m in [re.search(r"PR #(\d+)", l)] if m]
    merges = [l for l in lines if l.startswith("merge done:")]
    merged = ISO_RE.search(merges[-1]).group(0) if merges and ISO_RE.search(merges[-1]) else ""
    dev_sha = (re.search(r"→ dev (\w+)", merges[-1]) or [None, ""])[1] if merges else ""
    title = ""
    m = re.search(rf"^# {re.escape(key)} — (.+)$", read(wd / "ticket.md"), re.M)
    if m:
        title = m.group(1).strip()
    branch = (re.search(r"^branch:\s*(\S+)", read(wd / "git.md"), re.M) or [None, ""])[1]
    caps = []   # the living spec's capabilities went with scenarios.md (2026-11-01); --cap still names them by hand
    verify = [l for l in lines if l.startswith("verify done") or l.startswith("review done (")]   # six-step flow: verify runs inside review
    notes = [l[len("note: "):] for l in lines if re.match(r"note: \S+ gate: ", l)]
    return {
        "origin": origin, "ships": len(ships), "pr": prs[-1] if prs else "", "merged": merged,
        "dev_sha": dev_sha or "", "title": title, "branch": branch or "", "capabilities": caps,
        "implement_rounds": sum(l.startswith("implement started") for l in lines),
        "verify_runs": len(verify), "verify_fails": sum("(FAIL" in l for l in verify),
        "review_rounds": sum(l.startswith("review done") for l in lines),
        "gate_notes": notes,
    }


def round_dirs(key):
    d = HIST / key
    if not d.is_dir():
        return []
    rs = [p for p in d.iterdir() if p.is_dir() and re.fullmatch(r"r\d+", p.name)]
    return sorted(rs, key=lambda p: int(p.name[1:]))


def fm(text):
    """frontmatter of a round.md / retro-N.md → dict (flat `k: v` only)."""
    out = {}
    if text.startswith("---"):
        for l in text.split("---", 2)[1].splitlines():
            if ":" in l:
                k, v = l.split(":", 1)
                out[k.strip()] = v.strip()
    return out


def round_md(key, name, f, nfiles):
    caps = ", ".join(f["capabilities"]) or "—"
    body = [
        "---", f"key: {key}", f"round: {name}", f"title: {f['title'] or '—'}", f"origin: {f['origin']}",
        f"archived: {now_iso()}", f"branch: {f['branch'] or '—'}", f"pr: {f['pr'] or '—'}",
        f"ships: {f['ships']}", f"merged: {f['merged'] or '—'}", f"dev_sha: {f['dev_sha'] or '—'}",
        f"capabilities: {caps}", f"implement_rounds: {f['implement_rounds']}",
        f"verify_runs: {f['verify_runs']}", f"verify_fails: {f['verify_fails']}",
        f"review_rounds: {f['review_rounds']}", f"gate_notes: {len(f['gate_notes'])}", f"files: {nfiles}", "---",
        "", f"# {key} · {name} — {f['title'] or 'без назви'}", "",
        "Знімок `work/" + key + "/` на момент teardown. Код — у PR і git, тут — рішення і докази.", "",
        "## Рішення на гейтах (`note: … gate:` зі state.md)", "",
    ]
    body += [f"- {n}" for n in f["gate_notes"]] or ["- немає"]
    return "\n".join(body) + "\n"


# ── archive ─────────────────────────────────────────────────────────────────────────────────────────
# `archive --rotate` (L-063): a cache kept after the merge («ticket goes on») moves the shipped round's
# files — the proof ledgers too — into r<N>/.work/, so the next round starts clean. The script moves them,
# not an agent's `mv` (path-guard refuses a Bash write that names a ledger). These stay in work/<KEY>/:
STAY = {"state.md", "ticket.md", "research.md", "git.md", "attachments", "db-writes.md",
        ".ticket-state.json", ".ctx-hashes"}   # the fetch caches are the next round's delta base (L-081)


def rotate(wd: Path, target: Path):
    dst_root = target / ".work"
    dst_root.mkdir(exist_ok=True)
    moved = []
    for src in sorted(wd.iterdir()):
        if src.name in STAY:
            continue
        dst, i = dst_root / src.name, 1
        while dst.exists():                        # a second rotation into the same round keeps both
            dst, i = dst_root / f"{src.name}.{i}", i + 1
        shutil.move(str(src), str(dst))
        moved.append(src.name)
    return moved


def cmd_archive(args):
    anyround = flag(args, "--any")
    rot = flag(args, "--rotate")
    key = check_key(args[0] if args else "")
    wd = WORK / key
    if not (wd / "state.md").is_file():
        print(f"SKIP: no work/{key}/state.md — nothing to archive")
        return
    f = round_facts(wd, key)
    if not f["ships"] and not anyround:
        print(f"SKIP: work/{key}/ never shipped (no `ship done:` line) — not archived (--any forces it)")
        return
    with lock(f"history-{key}"):
        (HIST / key).mkdir(parents=True, exist_ok=True)
        # A round is (origin, ships): the same run re-archived replaces itself; a run that shipped
        # again (a fix pushed on the SAME work dir) becomes a new round, so the first snapshot survives.
        target, replaced = None, False
        for r in round_dirs(key):
            h = fm(read(r / "round.md"))
            if h.get("origin") == f["origin"] and h.get("ships") == str(f["ships"]):
                target, replaced = r, True
        if replaced and any(r["round"] == target.name for r in returns_of(key)):
            # A return was filed against this round: it is the evidence of what SHIPPED. The fix round now
            # rewrites plan.md / verify.md in the same work dir — re-archiving would overwrite the evidence.
            print(f"SKIP: {key} {target.name} is frozen — a return names it; the fix round archives as a new round once it ships")
            return
        if target is None:
            rs = round_dirs(key)
            target = HIST / key / f"r{int(rs[-1].name[1:]) + 1 if rs else 1}"
        tmp = target.with_name(f".{target.name}.tmp")
        shutil.rmtree(tmp, ignore_errors=True)
        if target.exists():                        # re-archive after a rotation: keep r<N>/.work/ and what left work/
            shutil.copytree(target, tmp)
        else:
            tmp.mkdir()
        n = 0
        for rel in KEEP + [f"{key}-FE-IMPACT.md"]:
            src = wd / rel
            if src.is_file():
                dst = tmp / rel
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src, dst)
                n += 1
        (tmp / "round.md").write_text(round_md(key, target.name, f, n), encoding="utf-8")
        if target.exists():
            shutil.rmtree(target)
        tmp.rename(target)
    size = sum(p.stat().st_size for p in target.rglob("*") if p.is_file())
    rel = target.relative_to(WS) if target.is_relative_to(WS) else target
    tail = ""
    if rot:
        with lock(f"history-{key}"):
            moved = rotate(wd, target)
        tail = f" · rotated {len(moved)} file(s) → {target.name}/.work/" + (f" ({', '.join(moved)})" if moved else "")
    print(f"ARCHIVED: {rel} — {n} файлів, {size // 1024} KB{' (раунд перезаписано)' if replaced else ''}{tail}")


# ── returns.md ──────────────────────────────────────────────────────────────────────────────────────
RET_HDR = re.compile(r"^## (R\d+) · (\S+) · (\S+) · (.+?) · (\S+)\s*$")


def returns_of(key):
    """→ list of dicts {id, date, source, by, status, body} in file order."""
    out, cur = [], None
    for l in read(HIST / key / "returns.md").splitlines():
        m = RET_HDR.match(l)
        if m:
            cur = {"id": m[1], "date": m[2], "source": m[3], "by": m[4], "status": m[5], "body": []}
            out.append(cur)
        elif cur is not None:
            cur["body"].append(l)
    for r in out:
        b = "\n".join(r["body"])
        r["link"] = (re.search(r"^- link: (\S+)", b, re.M) or [None, ""])[1]
        r["text"] = (re.search(r"^- text: (.+)$", b, re.M) or [None, ""])[1]
        r["round"] = (re.search(r"^- round: (\S+)", b, re.M) or [None, "—"])[1]
        r["at"] = (re.search(r"^- at: (\S+)", b, re.M) or [None, r["date"]])[1]   # the full timestamp: a same-day merge needs the hour
    return out


def cmd_return(args):
    key = check_key(args.pop(0) if args else "")
    source = opt(args, "--source")
    by = opt(args, "--by", "—")
    at = opt(args, "--at") or now_iso()
    link = opt(args, "--link", "")
    text = opt(args, "--text")
    if source not in SOURCES:
        die(f"REFUSED: --source must be one of {' | '.join(SOURCES)}")
    if not text or "\n" in text:
        die("REFUSED: --text is required and is ONE line (what was found, a short quote in the original language)")
    if not ISO_RE.search(at) and not re.fullmatch(r"\d{4}-\d{2}-\d{2}", at):
        die("REFUSED: --at must be an ISO date or datetime")
    by = by.replace("·", "-").strip() or "—"
    # The evidence of what SHIPPED must exist before a return is filed against it: a ticket QA bounced
    # before /dev-close still has its work dir — snapshot it now, before the fix round rewrites it.
    if (WORK / key / "state.md").is_file():
        cmd_archive([key])
    with lock(f"history-{key}"):
        (HIST / key).mkdir(parents=True, exist_ok=True)
        rs = returns_of(key)
        for r in rs:
            if (link and r["link"] == link) or (not link and r["date"] == at[:10] and r["by"] == by and r["text"] == text):
                print(f"ALREADY: {key} {r['id']} ({r['status']})")
                return
        rid = f"R{len(rs) + 1}"
        rounds = round_dirs(key)
        p = HIST / key / "returns.md"
        head = "" if p.exists() else f"# {key} — повернення\n\nПише лише `history.sh return` / `history.sh mark`.\n"
        block = [f"", f"## {rid} · {at[:10]} · {source} · {by} · open", f"- at: {at}",
                 f"- round: {rounds[-1].name if rounds else '—'}"]
        if link:
            block.append(f"- link: {link}")
        block.append(f"- text: {text}")
        with open(p, "a", encoding="utf-8") as fh:
            fh.write(head + "\n".join(block) + "\n")
    print(f"RECORDED: {key} {rid} · {source} · {by}")


def cmd_mark(args):
    if len(args) != 3:
        die("usage: history.sh mark <KEY> <R<n>[,R<m>…]> <open|retro-<n>|not-ours|dup>", 1)
    key, ids, status = check_key(args[0]), args[1].split(","), args[2]
    if not RETURN_STATUS.match(status):
        die("REFUSED: status must be open | retro-<n> | not-ours | dup")
    p = HIST / key / "returns.md"
    with lock(f"history-{key}"):
        txt = read(p)
        done = []
        for rid in ids:
            new, n = re.subn(rf"^(## {re.escape(rid)} · .+ · )\S+\s*$", rf"\g<1>{status}", txt, flags=re.M)
            if n:
                txt, done = new, done + [rid]
        if not done:
            die(f"REFUSED: no {', '.join(ids)} in {p.relative_to(WS) if p.is_relative_to(WS) else p}")
        p.write_text(txt, encoding="utf-8")
    print(f"MARKED: {key} {','.join(done)} → {status}")


# ── retros ──────────────────────────────────────────────────────────────────────────────────────────
ESC_HDR = re.compile(r"^## Втеча \d+ · ([a-z-]+) · (.+)$", re.M)
# `## Тертя <n> · <class> · <area> · <one line>` + its `- ціна: ~<n> хв` bullet (agents/retro.md § Session mode)
FRIC_HDR = re.compile(r"^## Тертя \d+ · ([a-z]+) · (\S+) · (.+)$", re.M)


def frictions_of(text):
    out = []
    parts = re.split(r"(?m)^(?=## )", text)
    for part in parts:
        m = FRIC_HDR.match(part)
        if m:
            cost = re.search(r"^- ціна: ~?(\d+)\s*хв", part, re.M)
            cause = re.search(r"^- тип: ([a-z]+)", part, re.M)
            out.append({"cls": m[1], "area": m[2].strip("`"), "text": m[3], "min": int(cost[1]) if cost else 0,
                        "cause": cause[1] if cause and cause[1] in CAUSES else ""})
    return out


def escape_causes(text):
    """the `- тип:` of every `## Втеча` section (older retros have none → '')."""
    out = []
    for part in re.split(r"(?m)^(?=## )", text):
        if ESC_HDR.match(part):
            c = re.search(r"^- тип: ([a-z]+)", part, re.M)
            out.append(c[1] if c and c[1] in CAUSES else "")
    return out


def retros_of(key):
    d = HIST / key
    if not d.is_dir():
        return []
    out = []
    for p in sorted(d.glob("retro-*.md"), key=lambda p: int(re.sub(r"\D", "", p.stem) or 0)):
        t = read(p)
        out.append({"name": p.stem, "fm": fm(t), "escapes": ESC_HDR.findall(t), "escape_causes": escape_causes(t),
                    "frictions": frictions_of(t)})
    return out


def cmd_next_retro(args):
    key = check_key(args[0] if args else "")
    n = len(retros_of(key)) + 1
    p = HIST / key / f"retro-{n}.md"
    print(p.relative_to(WS) if p.is_relative_to(WS) else p)


# ── show / candidates ───────────────────────────────────────────────────────────────────────────────
def shipped_work_keys():
    out = []
    if WORK.is_dir():
        for d in sorted(WORK.iterdir()):
            if KEY_RE.match(d.name) and "ship done:" in read(d / "state.md"):
                out.append(d.name)
    return out


def as_int(v):
    try:
        return int(v)
    except (TypeError, ValueError):
        return 0


def show_json(key, caps, rounds, rets, retros):
    """`show --json`: the same ledger for a machine reader, plus the applied
    `brief` lessons for the ticket's capabilities — given by --cap, else the latest round's.
    No capability known → only the `*` lessons."""
    heads = [fm(read(r / "round.md")) for r in rounds]
    if not caps and heads:
        caps = [c.strip() for c in heads[-1].get("capabilities", "").split(",") if c.strip() not in ("", "—")]
    ls = [x for x in lessons() if x["status"] == "applied" and x["change"].startswith("brief")
          and (x["scope"] == "*" or (caps and scope_match(x["scope"], caps)))]
    nil = lambda v: "" if v in (None, "—") else v
    print(json.dumps({
        "key": key,
        "capabilities": caps,
        "rounds": [{
            "name": h.get("round", r.name), "origin": h.get("origin", ""), "pr": nil(h.get("pr")),
            "merged": nil(h.get("merged")), "at": nil(h.get("at") or h.get("merged")),
            "capabilities": [c.strip() for c in h.get("capabilities", "").split(",") if c.strip() not in ("", "—")],
            "implementRounds": as_int(h.get("implement_rounds")), "verifyRuns": as_int(h.get("verify_runs")),
            "verifyFails": as_int(h.get("verify_fails")), "reviewRounds": as_int(h.get("review_rounds")),
            "gateNotes": as_int(h.get("gate_notes")),
        } for r, h in zip(rounds, heads)],
        "returns": [{k: r[k] for k in ("id", "date", "source", "by", "status", "text", "link")} for r in rets],
        "retros": [{"name": t["name"], "kind": t["fm"].get("kind", "return"), "verdict": t["fm"].get("verdict", ""),
                    "escapes": [{"step": c, "text": x} for c, x in t["escapes"]],
                    "frictions": [{"class": f["cls"], "area": f["area"], "text": f["text"], "minutes": f["min"]}
                                  for f in t["frictions"]]} for t in retros],
        "lessons": [{"id": x["id"], "step": x["cls"], "scope": x["scope"], "lesson": x["lesson"]} for x in ls],
    }, ensure_ascii=False))


def cmd_show(args):
    brief = flag(args, "--brief")
    as_json = flag(args, "--json")
    caps = []
    while "--cap" in args:
        caps.append(opt(args, "--cap"))
    key = check_key(args[0] if args else "")
    rounds, rets, retros = round_dirs(key), returns_of(key), retros_of(key)
    if as_json:
        return show_json(key, caps, rounds, rets, retros)
    st = read(WORK / key / "state.md")
    live = "ship done:" in st or "merge done:" in st
    if brief:
        # an archived round that never shipped (`archive --any`: a restart from zero, a rework) is not a return —
        # research-collect would otherwise run scan-jira with `PR #—` and read the ticket as «came back» (2026-11-06,
        # ISTL-7951). Only a round with a `ship done:` counts as shipped before.
        shipped_rounds = [r for r in rounds if (fm(read(r / "round.md")).get("ships") or "0").strip() not in ("0", "")]
        if not (shipped_rounds or rets or retros):
            if rounds:
                print(f"archived: {len(rounds)} незавершений(их) раунд(и) без ship — не повернення")
            print("history: live-shipped (shipped from a live work dir, not archived yet)" if live else "history: none")
            return
        rounds = shipped_rounds or rounds
        last = fm(read(rounds[-1] / "round.md")) if rounds else {}
        opn = sum(r["status"] == "open" for r in rets)
        # a shipped live ticket with a retro but no archived round is still shipped — «0 раунд(и)» read as «never
        # returned» and research skipped L-021's scan-jira (ISTL-7706, L-034)
        bits = [f"{len(rounds)} раунд(и)" if rounds or not live else "live-shipped"]
        if last:
            bits.append(f"останній {last.get('round')} PR #{last.get('pr')} merged {last.get('merged', '—')[:10]}")
        bits.append(f"повернень {len(rets)} (відкритих {opn})")
        bits.append(f"ретро {len(retros)}")
        print("history: " + " · ".join(bits))
        return
    if not (rounds or rets or retros):
        print(f"{key}: історії немає" + (" — work dir shipped, ще не архівовано (архів пише teardown)" if live else ""))
        return
    print(f"{key} — історія")
    for r in rounds:
        h = fm(read(r / "round.md"))
        print(f"  {r.name} · {h.get('origin', '')[:10]} · PR #{h.get('pr')} · merged {h.get('merged', '—')} · "
              f"{h.get('capabilities')} · implement×{h.get('implement_rounds')} verify FAIL {h.get('verify_fails')}/"
              f"{h.get('verify_runs')} review×{h.get('review_rounds')} · гейт-нотаток {h.get('gate_notes')}")
    for r in rets:
        print(f"  {r['id']} · {r['at']} · {r['source']} · {r['by']} · {r['status']} · names {r['round']} — {r['text'][:140]}")
    for t in retros:
        if t["fm"].get("kind") == "session":
            fr = "; ".join(f"{f['cls']} {f['area']}: {f['text'][:70]}" for f in t["frictions"]) or "без тертя"
            print(f"  {t['name']} · сесія — {fr}")
            continue
        esc = "; ".join(f"{c}: {s[:80]}" for c, s in t["escapes"]) or "без втеч"
        print(f"  {t['name']} · {t['fm'].get('verdict', '?')} — {esc}")


def cmd_candidates(args):
    days = int(opt(args, "--days", "45"))
    since = datetime.now(timezone.utc) - timedelta(days=days)
    seen = set()
    for key in shipped_work_keys():
        f = round_facts(WORK / key, key)
        print(f"{key} · work · shipped · PR #{f['pr'] or '—'} · merged {f['merged'][:10] or '—'} · "
              f"{', '.join(f['capabilities']) or '—'} · {f['title']}")
        seen.add(key)
    if HIST.is_dir():
        for d in sorted(HIST.iterdir()):
            if d.name in seen or not KEY_RE.match(d.name):
                continue
            rs = round_dirs(d.name)
            if not rs:
                continue
            h = fm(read(rs[-1] / "round.md"))
            when = parse_iso(h.get("merged") or "") or parse_iso(h.get("archived") or "")
            if when and when.astimezone(timezone.utc) < since:
                continue
            print(f"{d.name} · {rs[-1].name} · archived · PR #{h.get('pr')} · merged {h.get('merged', '—')[:10]} · "
                  f"{h.get('capabilities')} · {h.get('title')}")


# ── scan-jira: comments after our ship + bugs that name the KEY ─────────────────────────────────────
def adf_text(node):
    if isinstance(node, dict):
        if node.get("type") == "text":
            return node.get("text", "")
        if node.get("type") == "mention":
            return (node.get("attrs") or {}).get("text", "")
        return " ".join(adf_text(c) for c in node.get("content") or [])
    if isinstance(node, list):
        return " ".join(adf_text(c) for c in node)
    return str(node or "")


def jira_get(path):
    r = subprocess.run(["bash", str(HERE.parent / "jira" / "jira-get.sh"), path], capture_output=True, text=True, timeout=60)
    if r.returncode != 0:
        raise RuntimeError((r.stderr or r.stdout).strip().splitlines()[-1] if (r.stderr or r.stdout).strip() else "jira-get failed")
    return json.loads(r.stdout)


def my_jira_id():
    try:
        people = json.loads(read(WS / ".claude" / "team" / "team.json")).get("people", [])
        return next((p.get("jiraAccountId") for p in people if "(me)" in (p.get("role") or "")), None)
    except Exception:
        return None


def cmd_scan_jira(args):
    days = int(opt(args, "--days", "45"))
    only = opt(args, "--key")
    since_floor = datetime.now(timezone.utc) - timedelta(days=days)
    keys, prs = {}, {}
    for key in shipped_work_keys():
        f = round_facts(WORK / key, key)
        st = read(WORK / key / "state.md")
        first_ship = next((m.group(0) for l in st.splitlines() if l.startswith("ship done:") for m in [ISO_RE.search(l)] if m), "")
        keys[key] = parse_iso(first_ship) or since_floor
        prs[key] = f["pr"]
    if HIST.is_dir():
        for d in HIST.iterdir():
            rs = round_dirs(d.name) if KEY_RE.match(d.name) else []
            if rs and d.name not in keys:
                h = fm(read(rs[-1] / "round.md"))
                t = parse_iso(h.get("merged") or "") or parse_iso(h.get("archived") or "")
                if t and t.astimezone(timezone.utc) >= since_floor:
                    keys[d.name] = t
                    prs[d.name] = str(h.get("pr") or "")
    if only:
        keys = {k: v for k, v in keys.items() if k == check_key(only)}
    if not keys:
        print("SCAN: no shipped tickets in the window — nothing to check")
        return
    me = my_jira_id()
    hits = 0
    try:
        q = {"jql": f"key in ({','.join(sorted(keys))})", "fields": "summary,status,comment", "maxResults": "100"}
        data = jira_get("/rest/api/3/search/jql?" + urllib.parse.urlencode(q))
    except Exception as e:
        die(f"ERROR: Jira search failed — {e}", 1)
    for it in data.get("issues") or []:
        key, fl = it.get("key"), it.get("fields") or {}
        since = keys.get(key, since_floor)
        status = (fl.get("status") or {}).get("name", "?")
        for c in ((fl.get("comment") or {}).get("comments") or []):
            when = parse_iso(c.get("created") or "")
            who = (c.get("author") or {})
            if not when or when < since or who.get("accountId") == me:
                continue
            text = re.sub(r"\s+", " ", adf_text(c.get("body"))).strip()
            mark = "🔴" if SIGNALS.search(text) else "🟡"
            hits += 1
            print(f"{mark} {key} · jira-comment · {when.date()} · {who.get('displayName', '?')} · status {status} — {text[:200]}")
    # A bug QA filed as its own ticket that names ours (in text or by link).
    earliest = min(keys.values()).date().isoformat()
    names = " OR ".join(f'text ~ "{k}"' for k in sorted(keys))
    try:
        q = {"jql": f"issuetype = Bug AND created >= \"{earliest}\" AND ({names})",
             "fields": "summary,status,reporter,created,issuelinks", "maxResults": "50"}
        bugs = jira_get("/rest/api/3/search/jql?" + urllib.parse.urlencode(q)).get("issues") or []
    except Exception as e:
        bugs = []
        print(f"▲ bug search failed — {e}")
    for b in bugs:
        fl = b.get("fields") or {}
        text = fl.get("summary", "")
        named = [k for k in keys if k in json.dumps(fl.get("issuelinks") or []) or k in text] or ["(у тексті)"]
        created = parse_iso(fl.get("created") or "")
        # a bug filed BEFORE our ship is context (a sibling, a blocker), not a return
        if created and all(created < keys.get(k, min(keys.values())) for k in named):
            continue
        hits += 1
        print(f"🔴 {','.join(named)} · jira-bug {b.get('key')} · {(fl.get('created') or '')[:10]} · "
              f"{(fl.get('reporter') or {}).get('displayName', '?')} · {(fl.get('status') or {}).get('name', '?')} — {text[:200]}")
    # A review / comment on OUR PR after the ship — QA often reports there first (ISTL-7787: a 🔴
    # review 7 min after the merge; the research 15 min later said «повернень немає»).
    hits += scan_pr_feedback(keys, prs)
    print(f"SCAN: {len(keys)} тікет(ів) перевірено, {hits} кандидат(ів)")


def scan_pr_feedback(keys, prs):
    """Human reviews, review comments and issue comments on each ticket's PR after its ship time."""
    repo = re.sub(r"^https?://github\.com/|\.git$", "",
                  read(Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "istl-cache" / "gh-repo").strip())
    if not repo:
        print("▲ PR reviews not checked — no gh-repo cache (istl-cache/gh-repo)")
        return 0
    try:
        me_gh = subprocess.run(["gh", "api", "user", "--jq", ".login"], capture_output=True, text=True, timeout=30).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        me_gh = ""
    hits = 0
    for key, since in sorted(keys.items()):
        pr = prs.get(key)
        if not pr:
            continue
        for path, at in ((f"pulls/{pr}/reviews", "submitted_at"), (f"pulls/{pr}/comments", "created_at"),
                         (f"issues/{pr}/comments", "created_at")):
            try:
                r = subprocess.run(["gh", "api", f"repos/{repo}/{path}?per_page=100"], capture_output=True, text=True, timeout=60)
            except (OSError, subprocess.SubprocessError) as e:
                print(f"▲ {key} · PR #{pr} {path} не прочитано — {e}")
                continue
            if r.returncode != 0:
                print(f"▲ {key} · PR #{pr} {path} не прочитано — {(r.stderr or '').strip()[:120]}")
                continue
            try:
                items = json.loads(r.stdout or "[]")
            except ValueError:
                items = []
            for c in items:
                who, when = c.get("user") or {}, parse_iso(c.get(at) or "")
                body = re.sub(r"\s+", " ", c.get("body") or "").strip()
                if not body or not when or when < since or who.get("type") == "Bot" or who.get("login") == me_gh:
                    continue
                hits += 1
                print(f"{'🔴' if SIGNALS.search(body) else '🟡'} {key} · pr-review #{pr} · {when.date()} · "
                      f"{who.get('login', '?')} — {body[:200]}")
    return hits


# ── lessons.md ──────────────────────────────────────────────────────────────────────────────────────
L_HDR = re.compile(r"^## (L-\d{3}) · ([a-z-]+) · (\S+) · ([a-z]+)\s*$")
LESSONS_HEAD = """# Уроки Agentic OS

Кожен урок — висновок ретро (`/dev-retro`) з повернутого тікета, затверджений на гейті. Пише лише
`history.sh lessons add|set`. Заголовок: `## L-<nnn> · <клас> · <scope: capability | glob | *> · <статус>`.
Статуси: proposed (запропоновано) · applied (діє) · rejected (відхилено) · retired (прибрано).
`- причина:` gap | adherence | bug (необов'язково). Вид зміни — перше слово `- зміна:`; `consolidate` прибирає текст.
`brief`-уроки читає planner через `plan.md § Brief`; урок, що правив файл системи, живе в тому файлі.
"""


def lessons():
    out, cur = [], None
    for l in read(LESSONS).splitlines():
        m = L_HDR.match(l)
        if m:
            cur = {"id": m[1], "cls": m[2], "scope": m[3], "status": m[4], "body": []}
            out.append(cur)
        elif l.startswith("## "):
            cur = None
        elif cur is not None:
            cur["body"].append(l)
    for x in out:
        b = "\n".join(x["body"])
        x["lesson"] = (re.search(r"^- урок: (.+)$", b, re.M) or [None, ""])[1]
        x["change"] = (re.search(r"^- зміна: (.+)$", b, re.M) or [None, ""])[1]
        x["src"] = (re.search(r"^- з: (.+)$", b, re.M) or [None, ""])[1]
        x["cause"] = (re.search(r"^- причина: ([a-z]+)", b, re.M) or [None, ""])[1]
        x["kind"] = (re.match(r"[a-z]+", x["change"]) or [""])[0]
    return out


def lesson_hits():
    """L-id → sorted KEYs whose plan.md cites it (archived rounds + live work dirs)."""
    hits = {}
    plans = list(HIST.glob("*/r*/plan.md")) + list(WORK.glob("*/plan.md"))
    for p in plans:
        key = p.parent.parent.name if p.parent.name.startswith("r") and p.parent.parent.parent == HIST else p.parent.name
        # `### Уроки` lines: `- L-001 → <how applied>`; «не стосується» is an account, not a hit
        for lid in set(re.findall(r"^- (L-\d{3}) → (?!не стосується)", read(p), re.M)):
            hits.setdefault(lid, set()).add(key)
    return {k: sorted(v) for k, v in hits.items()}


def hits_for(x, hits):
    """a lesson's hits minus its own source ticket (the fix round that learned it cites it too)."""
    src = (re.match(r"[A-Z][A-Z0-9]+-\d+", x["src"]) or [""])[0]
    return [k for k in hits.get(x["id"], []) if k != src]


def scope_match(scope, caps):
    return scope == "*" or not caps or any(fnmatch(c, scope) for c in caps)


def cmd_lessons(args):
    sub = args.pop(0) if args else "list"
    if sub == "add":
        cls, scope = opt(args, "--class"), opt(args, "--scope", "*")
        src, text, change = opt(args, "--from"), opt(args, "--lesson"), opt(args, "--change", "brief")
        status = opt(args, "--status", "proposed")
        cause = opt(args, "--cause")
        if cause is not None and cause not in CAUSES:
            die(f"REFUSED: --cause must be one of {' | '.join(CAUSES)}")
        kind = (re.match(r"[a-z0-9]+", change or "") or [""])[0]
        if change and kind not in KINDS:
            die(f"REFUSED: --change must start with one of {' | '.join(KINDS)} (got «{kind}»)")
        allowed = [c for c in CLASSES if c != "not-ours"] + FRICTION
        if cls not in allowed:
            die(f"REFUSED: --class must be one of {' | '.join(allowed)}")
        if status not in LESSON_STATUS:
            die(f"REFUSED: --status must be one of {' | '.join(LESSON_STATUS)}")
        if not re.fullmatch(r"\*|[a-z0-9*?-]+", scope or ""):
            die("REFUSED: --scope is a capability name, a glob (automatch-*) or *")
        for v, n in ((src, "--from"), (text, "--lesson"), (change, "--change")):
            if not v or "\n" in v:
                die(f"REFUSED: {n} is required and is ONE line")
        with lock("lessons"):
            HIST.mkdir(parents=True, exist_ok=True)
            ls = lessons()
            for x in ls:
                if x["lesson"].strip().lower() == text.strip().lower():
                    print(f"ALREADY: {x['id']} ({x['status']})")
                    return
            lid = f"L-{max([int(x['id'][2:]) for x in ls] or [0]) + 1:03d}"
            head = "" if LESSONS.exists() else LESSONS_HEAD
            with open(LESSONS, "a", encoding="utf-8") as fh:
                fh.write(head + f"\n## {lid} · {cls} · {scope} · {status}\n- з: {src} · {now_iso()[:10]}\n"
                                f"- урок: {text}\n- зміна: {change}\n" + (f"- причина: {cause}\n" if cause else ""))
        print(f"ADDED: {lid} · {cls} · {scope} · {status}")
    elif sub == "set":
        # `--change` re-points a lesson whose target section moved (a consolidation); status is optional then
        change = opt(args, "--change")
        if change is not None:
            kind = (re.match(r"[a-z0-9]+", change) or [""])[0]
            if kind not in KINDS or "\n" in change:
                die(f"REFUSED: --change must be ONE line starting with one of {' | '.join(KINDS)} (got «{kind}»)")
        if not (len(args) == 2 and args[1] in LESSON_STATUS) and not (len(args) == 1 and change is not None):
            die(f"usage: history.sh lessons set <L-nnn> [<{'|'.join(LESSON_STATUS)}>] [--change \"<kind> · <file> — what\"]", 1)
        lid = args[0]
        status = args[1] if len(args) == 2 else None
        with lock("lessons"):
            txt = read(LESSONS)
            if not re.search(rf"^## {re.escape(lid)} · ", txt, re.M):
                die(f"REFUSED: no {lid} in lessons.md")
            if status:
                txt = re.sub(rf"^(## {re.escape(lid)} · \S+ · \S+ · )[a-z]+\s*$", rf"\g<1>{status}", txt, flags=re.M)
            if change is not None:
                lines, inside = txt.split("\n"), False
                for i, l in enumerate(lines):
                    if l.startswith("## "):
                        inside = l.startswith(f"## {lid} · ")
                    elif inside and l.startswith("- зміна: "):
                        lines[i] = f"- зміна: {change}"
                        inside = False
                txt = "\n".join(lines)
            LESSONS.write_text(txt, encoding="utf-8")
        print(f"SET: {lid}" + (f" → {status}" if status else "") + (f" · зміна: {change}" if change is not None else ""))
    elif sub in ("list", "brief"):
        caps = []
        while "--cap" in args:
            caps.append(opt(args, "--cap"))
        status = opt(args, "--status", "applied" if sub == "brief" else None)
        ls = [x for x in lessons() if (status is None or x["status"] == status) and scope_match(x["scope"], caps)]
        if sub == "brief":
            # planner food: the applied capability lessons (`зміна: brief`) this ticket's capabilities fall
            # under, one line each. A lesson that edited a system file already binds through that file.
            ls = [x for x in ls if x["change"].startswith("brief")]
            if not ls:
                print("Уроків для цих capability немає.")
            for x in ls:
                print(f"- {x['id']} · {x['cls']} · {x['scope']} — {x['lesson']}")
            return
        hits = lesson_hits()
        for x in ls:
            h = hits_for(x, hits)
            print(f"{x['id']} · {x['cls']} · {x['scope']} · {x['status']} · спрацював {len(h)}× — {x['lesson'][:150]}")
        if not ls:
            print("уроків немає")
    else:
        die("usage: history.sh lessons add|set|list|brief …", 1)


# ── stats ───────────────────────────────────────────────────────────────────────────────────────────
# Per-ticket metrics (rebuild plan step 1.1): what the loop cost, read from a round's files (or a live work dir).
UI_WORDS = re.compile(r"scss|px\b|відступ|padding|width|ширин|брейкпоінт|hover|focus|sticky|тултіп|дизайн", re.I)


def ticket_metrics(d: Path):
    """→ dict of the loop metrics of one round dir / work dir; a missing file gives None for its metric."""
    def rd(name):
        for p in (d / name, d / ".work" / name):
            if p.is_file():
                return read(p)
        return None
    st, qa, sc, pl, ck, fx, tr = (rd(n) for n in ("state.md", "qa-cases.md", "scenarios.md", "plan.md", "check.md",
                                                 "fix-list.md", "session-trace.md"))
    m = {}
    rev = re.findall(r"^review done \((PASS|FAIL|PARTIAL|CAP)", st or "", re.M)
    m["review"] = len(rev)
    m["review_fail"] = sum(r == "FAIL" for r in rev)
    # false `screen:` claims of the implementer (impl-ledger.sh --verdicts → `review done … · claims:<n>`, since 2026-11-12)
    cl = re.findall(r"^review done \(.*· claims:(\d+)", st or "", re.M)
    m["claims"] = sum(int(c) for c in cl) if cl else None
    # cases: qa-cases.md's `## TC<n>` (rounds archived before 2026-11-01: scenarios.md's `#### Scenario:`)
    if qa is not None:
        m["scenarios"] = len(re.findall(r"^## TC\d+", qa, re.M))
    else:
        m["scenarios"] = len(re.findall(r"^#### Scenario:", sc or "", re.M)) if sc is not None else None
    # criteria: the plan's `- Acceptance criteria:` list (`  - AC<n> «…» → …`), else `#### AC<n>` headings
    acs = set(re.findall(r"^\s+- AC(\d+)\b", pl or "", re.M)) or \
        set(re.findall(r"^#### AC(\d+)\b", (sc or "") + "\n" + (pl or ""), re.M))
    if not acs:   # plans since 2026-11-06: `## Кроки` → `### AC1, AC2 (C1) — …` (ids before the dash; a return's `### Д1 — AC3: …` after it)
        steps = re.search(r"^## Кроки[^\n]*\n(.*?)(?=^## |\Z)", pl or "", re.S | re.M)
        for h in re.findall(r"^### ([^\n]*)", steps.group(1) if steps else "", re.M):
            acs |= set(re.findall(r"\bAC\s?(\d+)\b", h.split("—")[0]) or re.findall(r"\bAC\s?(\d+)\b", h))
    m["acs"] = len(acs)
    m["acs_round"] = len(set(re.findall(r"^\s+- AC(\d+)\b[^\n]*→ this round", pl or "", re.M)))
    # a gate run = a `## round` of check.md with at least one step that really ran (not `(cached)`)
    if ck is not None:
        blocks = re.split(r"^## round ", ck, flags=re.M)[1:]
        m["gate_runs"] = sum(any(re.match(r"- \w+: (PASS|FAIL|TIMEOUT)(?! \(cached\))", l) for l in b.splitlines())
                             for b in blocks)
    else:
        m["gate_runs"] = None
    items = re.findall(r"^- (.+)$", fx or "", re.M)
    m["fix_items"] = len(items)
    m["fix_ui"] = sum(bool(UI_WORDS.search(i)) for i in items)
    m["heavy_timeouts"] = sum("TIMEOUT" in l and "heavy lock" in l for l in (st or "").splitlines())
    cm = re.search(r"Контекст по ходах[^\n]*max (\d+) · avg (\d+)", tr or "")
    m["ctx_max"], m["ctx_avg"] = (int(cm.group(1)), int(cm.group(2))) if cm else (None, None)
    return m


def metrics_row(label, m):
    na = lambda v: "—" if v is None else v
    fail = f"{100 * m['review_fail'] // m['review']}%" if m["review"] else "—"
    per = f"{m['scenarios'] / m['acs']:.1f}" if m["scenarios"] and m["acs"] else "—"
    ui = f"{100 * m['fix_ui'] // m['fix_items']}% ({m['fix_ui']}/{m['fix_items']})" if m["fix_items"] else "—"
    ctx = f"{m['ctx_max'] // 1000}k / {m['ctx_avg'] // 1000}k" if m["ctx_max"] is not None else "—"
    acs = f"{m['acs']}" + (f" ({m['acs_round']} цей раунд)" if m["acs_round"] and m["acs_round"] != m["acs"] else "")
    return (f"| {label} | {m['review']} | {fail} | {na(m['scenarios'])} на {acs} AC · {per}/AC | {na(m['gate_runs'])} "
            f"| {ui} | {na(m['claims'])} | {m['heavy_timeouts']} | {ctx} |")


METRICS_HEAD = ["| тікет | раундів рев'ю | FAIL | QA-кейсів | gate без cached | UI у fix-list "
                "| хибні «бачив на екрані» | TIMEOUT heavy lock | контекст max / avg |", "|---|---|---|---|---|---|---|---|---|"]


def print_metrics(key=None, work=False):
    if work:   # the live work dir of one ticket (/dev-close before the archive, phase-times.sh)
        d = WORK / key
        if not (d / "state.md").is_file():
            die(f"ERROR: no work/{key}/state.md", 1)
        rows = [(f"{key} (work)", d)]
    else:
        keys = [key] if key else (sorted(x.name for x in HIST.iterdir() if KEY_RE.match(x.name)) if HIST.is_dir() else [])
        rows = [(f"{k} {r.name}", r) for k in keys for r in round_dirs(k)]
    print("Метрики циклу на тікет:")
    print("\n".join(METRICS_HEAD))
    for label, d in rows:
        print(metrics_row(label, ticket_metrics(d)))


def cmd_stats(args):
    key = opt(args, "--key")
    if key:
        check_key(key)
    work = flag(args, "--work")
    if key or work:
        if not key:
            die("usage: history.sh stats --key <KEY> [--work]", 1)
        print_metrics(key, work=work)
        return
    keys = sorted(d.name for d in HIST.iterdir() if KEY_RE.match(d.name)) if HIST.is_dir() else []
    shipped = [k for k in keys if round_dirs(k)]
    rounds = sum(len(round_dirs(k)) for k in keys)
    rets = {k: returns_of(k) for k in keys}
    ours = [k for k, rs in rets.items() if any(r["status"] not in ("not-ours", "dup") for r in rs)]
    by_status, by_source, by_class = {}, {}, {}
    for rs in rets.values():
        for r in rs:
            st = "retro" if r["status"].startswith("retro-") else r["status"]
            by_status[st] = by_status.get(st, 0) + 1
            by_source[r["source"]] = by_source.get(r["source"], 0) + 1
    by_fric, by_area, sessions, by_cause = {}, {}, 0, {}
    for k in keys:
        for t in retros_of(k):
            for c, _ in t["escapes"]:
                by_class[c] = by_class.get(c, 0) + 1
            for c in t["escape_causes"]:
                by_cause[c or "?"] = by_cause.get(c or "?", 0) + 1
            sessions += t["fm"].get("kind") == "session"
            for f in t["frictions"]:
                by_fric[f["cls"]] = by_fric.get(f["cls"], 0) + 1
                if f["cls"] == "system":
                    by_cause[f["cause"] or "?"] = by_cause.get(f["cause"] or "?", 0) + 1
                    a = by_area.setdefault(f["area"], {"n": 0, "min": 0, "keys": set()})
                    a["n"] += 1
                    a["min"] += f["min"]
                    a["keys"].add(k)
    fmt = lambda d: " · ".join(f"{k} {v}" for k, v in sorted(d.items(), key=lambda kv: -kv[1])) or "—"
    rate = f"{len(ours)}/{len(shipped)} ({100 * len(ours) // len(shipped)}%)" if shipped else "—"
    print(f"Тікетів в історії: {len(keys)} · раундів: {rounds} · ще живих shipped work/: {len(shipped_work_keys())}")
    print(f"Повернуто (наші): {rate}")
    print(f"Повернення за статусом: {fmt(by_status)}")
    print(f"Повернення за джерелом: {fmt(by_source)}")
    print(f"Втечі за кроком: {fmt(by_class)}")
    print(f"Ретро сесій: {sessions} · тертя за класом: {fmt(by_fric)}")
    if by_cause:
        # `?` = a retro written before `- тип:` existed; adherence = a rule that existed and did not fire
        print(f"Причина (system-тертя + втечі): {fmt(by_cause)}")
    if by_area:
        print("Де болить Agentic OS (system-тертя за файлом, найдорожчі першими):")
        for area, a in sorted(by_area.items(), key=lambda kv: (-kv[1]["min"], -kv[1]["n"]))[:10]:
            print(f"  {area} · {a['n']}× · ~{a['min']} хв · {', '.join(sorted(a['keys'])[-4:])}")
    ls, hits = lessons(), lesson_hits()
    print(f"Уроки: {fmt({s: sum(x['status'] == s for x in ls) for s in LESSON_STATUS if any(x['status'] == s for x in ls)})}")
    applied = [x for x in ls if x["status"] == "applied"]
    if applied:
        kinds = {}
        for x in applied:
            kinds[x["kind"] or "?"] = kinds.get(x["kind"] or "?", 0) + 1
        removed = sum(int(m) for x in applied if x["kind"] == "consolidate"
                      for m in re.findall(r"[−-](\d+) B\b", x["change"]))
        print(f"Уроки за видом: {fmt(kinds)}" + (f" · прибрано тексту −{removed} B" if removed else ""))
    for x in ls:
        if x["status"] == "applied":
            h = hits_for(x, hits)
            fired = f"спрацював {len(h)}×{(' — ' + ', '.join(h[-5:])) if h else ''}" if x["change"].startswith("brief") \
                else f"діє через {x['change'][:60]}"
            print(f"  {x['id']} · {x['scope']} · {fired}")
    # only `brief` lessons are cited by plans; a lesson that edited a file fires inside that file, unseen
    stale = [x["id"] for x in ls if x["status"] == "applied" and x["change"].startswith("brief") and not hits_for(x, hits)
             and (parse_iso((re.search(r'\d{4}-\d{2}-\d{2}', x['src']) or [''])[0] + 'T00:00:00+00:00') or datetime.now(timezone.utc))
             < datetime.now(timezone.utc) - timedelta(days=60)]
    if stale:
        print(f"🟤 Жодного разу не спрацювали за 60 днів — кандидати прибрати: {', '.join(stale)}")
    print()
    print_metrics()


def main():
    args = sys.argv[1:]
    cmd = args.pop(0) if args else ""
    table = {"archive": cmd_archive, "show": cmd_show, "return": cmd_return, "mark": cmd_mark,
             "candidates": cmd_candidates, "scan-jira": cmd_scan_jira, "next-retro": cmd_next_retro,
             "lessons": cmd_lessons, "stats": cmd_stats}
    if cmd not in table:
        die("usage: history.sh archive|show|return|mark|candidates|scan-jira|next-retro|lessons|stats … (header of history.sh)", 1)
    table[cmd](args)


if __name__ == "__main__":
    main()
