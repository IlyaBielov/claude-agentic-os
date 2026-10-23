#!/usr/bin/env python3
"""precedent.py — «have we done something like this before?» over what the OS already wrote down.

WHY: nothing searched the past by CONTENT. `history.sh lessons brief --cap` finds lessons only by an exact
capability, `jira-related` only Jira links, `history.sh show` only the same KEY. The corpus is small (history/
~4 MB, specs/ ~1 MB), so plain SQLite FTS5 + BM25 is enough — no embeddings, no service. `unicode61
remove_diacritics 2` + prefix terms search Ukrainian and English alike.

WHY a separate `.claude/precedent.db`, not project.db: claude-reseed.py builds project.db in a .tmp and swaps
it in atomically — a `docs` table there would vanish on every reseed.

Documents (one FTS row each; kind · key · capability · path · text):
  history/<KEY>/r<N>/{ticket,research,plan,scenarios,review,fix-list}.md  kind = file stem (ticket = title +
      Description + Custom fields only — comments and change history are noise for matching)
  history/<KEY>/retro-<n>.md → retro · history/<KEY>/returns.md → returns
  specs/<cap>/spec.md        → one `requirement` per `### Requirement:` block (key = the Provenance tickets)
  history/lessons.md         → one `lesson` per `## L-<nnn>` (key = its «з: <KEY>» ticket)
  capability: round.md `capabilities:` (else scenarios.md `**Capability: x**`); a ticket with no round → the
  specs whose Provenance names it; a requirement → its spec folder; a lesson → its scope.

Auto-rebuild: a signature (count + newest mtime of every source) is kept in meta; a query whose sources moved
rebuilds first (~1 s), into a .tmp swapped in atomically — the same shape as claude-reseed.

CLI (wrapped by claude-db.sh):
  precedent.py query "<text>" [--k 5] [--exclude KEY]   # top-k tickets + top requirements + top lessons
  precedent.py key <KEY> [--k 5]                        # the query = that ticket's title + description + AC
  precedent.py index                                     # full rebuild
  precedent.py eval [--k 5]                              # leave-one-out hit@k (the plan's threshold check)
Last line: `READY: precedent — <n>` · `READY: precedent-index — <n> docs` · `ERROR: <why>` (exit 1).
"""
import os
import re
import sqlite3
import sys
import time
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
WS = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
CL = os.path.join(WS, ".claude")
HIST = os.environ.get("PRECEDENT_HISTORY", os.path.join(CL, "history"))
SPECS = os.environ.get("PRECEDENT_SPECS", os.path.join(CL, "specs"))
WORK = os.path.join(CL, "work")
DB = os.environ.get("PRECEDENT_DB", os.path.join(CL, "precedent.db"))

ROUND_KINDS = ("ticket", "research", "plan", "scenarios", "review", "fix-list")
# a Jira key standing alone — not the tail of a test id like `UI-AUTOMATCH-READ-01`
KEY_RE = re.compile(r"(?<![\w-])[A-Z][A-Z0-9]+-\d+(?![\w-])")
TICKET_SECTIONS = ("## Description", "## Custom fields")
# words every ticket says — kept out of the query so BM25 weighs what is specific (df filtering does the rest)
STOP = set("""
the and for with that this from are was were has have not but you your our its into when then than them they
will shall should would can could does did done also only just any all each per via out off use used using
what which who how why where here there been being both other more most some such very same new old
given then scenario requirement ticket round step file files line lines see check checks note notes
що як для або але від при щоб цей ця це ці там тут коли тоді його її їх вже ще лише також бути може треба
""".split())


def read(p):
    try:
        with open(p, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def strip_front(t):
    if t.startswith("---\n"):
        end = t.find("\n---", 4)
        if end != -1:
            return t[end + 4:]
    return t


def sections(t, wanted):
    """the H1 title line + the bodies of the `## ` sections whose heading starts with one of `wanted` (the heading
    itself is left out: «Custom fields» in every ticket would make «custom» match them all)"""
    out, keep = [], False
    for line in t.splitlines():
        if line.startswith("# "):
            out.append(line[2:])
            continue
        if line.startswith("## "):
            keep = line.startswith(wanted)
            continue
        if keep:
            out.append(line)
    return "\n".join(out)


def round_caps(rdir):
    m = re.search(r"^capabilities:\s*(.+)$", read(os.path.join(rdir, "round.md")), re.M)
    if m:
        return {c.strip() for c in m.group(1).split(",") if c.strip()}
    return set(re.findall(r"\*\*Capability:\s*([a-z0-9-]+)\*\*", read(os.path.join(rdir, "scenarios.md"))))


def sources():
    """every file the index reads — the auto-rebuild signature is taken over exactly these"""
    out = []
    if os.path.isdir(HIST):
        for key in sorted(os.listdir(HIST)):
            kd = os.path.join(HIST, key)
            if not os.path.isdir(kd):
                continue
            for n in sorted(os.listdir(kd)):
                p = os.path.join(kd, n)
                if re.fullmatch(r"r\d+", n) and os.path.isdir(p):
                    out += [os.path.join(p, f"{k}.md") for k in ROUND_KINDS + ("round",)
                            if os.path.isfile(os.path.join(p, f"{k}.md"))]
                elif re.fullmatch(r"retro-\d+\.md|returns\.md", n):
                    out.append(p)
        if os.path.isfile(os.path.join(HIST, "lessons.md")):
            out.append(os.path.join(HIST, "lessons.md"))
    if os.path.isdir(SPECS):
        for cap in sorted(os.listdir(SPECS)):
            p = os.path.join(SPECS, cap, "spec.md")
            if os.path.isfile(p):
                out.append(p)
    return out


def signature(files):
    # this file counts as a source too: a change in how documents are cut must not be served from an old index
    newest = max((os.stat(p).st_mtime_ns for p in files + [os.path.abspath(__file__)]), default=0)
    return f"{len(files)}:{newest}"


def documents():
    """yield (kind, key, capability, path, text)"""
    spec_keys = {}   # capability → the tickets its Provenance lines name
    spec_docs = []
    if os.path.isdir(SPECS):
        for cap in sorted(os.listdir(SPECS)):
            p = os.path.join(SPECS, cap, "spec.md")
            if not os.path.isfile(p):
                continue
            t = read(p)
            for block in re.split(r"(?m)^(?=### Requirement:)", t)[1:]:
                keys = sorted(set(KEY_RE.findall(" ".join(re.findall(r"_Provenance:_[^\n]*", block)))))
                spec_keys.setdefault(cap, set()).update(keys)
                spec_docs.append(("requirement", " ".join(keys), cap, p, block.strip()))
    ticket_caps = {}
    if os.path.isdir(HIST):
        for key in sorted(os.listdir(HIST)):
            kd = os.path.join(HIST, key)
            if not os.path.isdir(kd) or not KEY_RE.fullmatch(key):
                continue
            rounds = sorted((n for n in os.listdir(kd) if re.fullmatch(r"r\d+", n)), key=lambda n: int(n[1:]))
            caps = set()
            for r in rounds:
                caps |= round_caps(os.path.join(kd, r))
            if not caps:
                caps = {c for c, ks in spec_keys.items() if key in ks}
            ticket_caps[key] = caps
            cap_s = " ".join(sorted(caps))
            for r in rounds:
                rd = os.path.join(kd, r)
                for kind in ROUND_KINDS:
                    p = os.path.join(rd, f"{kind}.md")
                    if not os.path.isfile(p):
                        continue
                    t = strip_front(read(p))
                    if kind == "ticket":
                        t = sections(t, TICKET_SECTIONS)
                    yield (kind, key, cap_s, p, t)
            for n in sorted(os.listdir(kd)):
                if re.fullmatch(r"retro-\d+\.md", n):
                    yield ("retro", key, cap_s, os.path.join(kd, n), strip_front(read(os.path.join(kd, n))))
                elif n == "returns.md":
                    yield ("returns", key, cap_s, os.path.join(kd, n), strip_front(read(os.path.join(kd, n))))
        lp = os.path.join(HIST, "lessons.md")
        for block in re.split(r"(?m)^(?=## L-\d+)", read(lp))[1:]:
            head = block.splitlines()[0]
            m = re.match(r"## (L-\d+) · [^·]+ · ([^·]+) · ", head)
            src = re.search(r"^- з: ([A-Z][A-Z0-9]+-\d+)", block, re.M)
            yield ("lesson", src.group(1) if src else "", m.group(2).strip() if m else "",
                   f"{lp}#{m.group(1) if m else head[3:12]}", block.strip())
    yield from spec_docs


def build():
    files = sources()
    sig = signature(files)
    tmp = f"{DB}.{os.getpid()}.tmp"   # per process: two sessions rebuilding at once never share a file
    try:
        n = fill(tmp, sig)
        os.replace(tmp, DB)
    finally:
        for p in (tmp, tmp + "-journal"):
            if os.path.exists(p):
                os.remove(p)
    return n


def fill(tmp, sig):
    con = sqlite3.connect(tmp)
    con.executescript("""
      CREATE VIRTUAL TABLE docs USING fts5(kind UNINDEXED, key UNINDEXED, capability UNINDEXED,
                                           path UNINDEXED, text, tokenize = 'unicode61 remove_diacritics 2');
      CREATE VIRTUAL TABLE vocab USING fts5vocab(docs, row);
      CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
    """)
    n = 0
    for d in documents():
        con.execute("INSERT INTO docs VALUES (?,?,?,?,?)", d)
        n += 1
    con.executemany("INSERT INTO meta VALUES (?,?)",
                    [("signature", sig), ("built_at", str(int(time.time()))), ("docs", str(n))])
    con.commit()
    con.close()
    return n


def ensure():
    """the index, rebuilt first when any source moved (or appeared / disappeared) since it was built"""
    sig = signature(sources())
    if os.path.isfile(DB):
        try:
            con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
            row = con.execute("SELECT value FROM meta WHERE key='signature'").fetchone()
            con.close()
            if row and row[0] == sig:
                return False
        except sqlite3.Error:
            pass
    build()
    return True


def terms(con, text, limit=40):
    """the query's words as FTS prefix terms, the most specific first: common words (df > 35 % of docs) and
    words absent from the index are dropped; a long word is cut to a stem so inflections still match"""
    total = int(con.execute("SELECT value FROM meta WHERE key='docs'").fetchone()[0]) or 1
    seen, out = set(), []
    # fold diacritics the way the index's tokenizer does (remove_diacritics 2), so «café» finds «cafe»
    text = "".join(c for c in unicodedata.normalize("NFKD", text) if not unicodedata.combining(c))
    for w in re.findall(r"[^\W_]{3,}", text.lower()):
        if w in STOP or w.isdigit():
            continue
        stem = w if len(w) <= 5 else w[:max(5, len(w) - 2)]
        if stem in seen:
            continue
        seen.add(stem)
        df = con.execute("SELECT COALESCE(SUM(doc), 0) FROM vocab WHERE term >= ? AND term < ?",
                         (stem, stem + "\U0010ffff")).fetchone()[0]
        if 0 < df <= 0.35 * total:
            out.append((df, stem))
    out.sort()
    return [s for _, s in out[:limit]]


def search(text, k=5, exclude=None):
    """→ (tickets, requirements, lessons); tickets = [(key, caps, best doc row, score)], best first"""
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    try:
        ts = terms(con, text)
        if not ts:
            return [], [], []
        match = " OR ".join('"' + t.replace('"', '""') + '"*' for t in ts)
        rows = con.execute("""SELECT kind, key, capability, path, bm25(docs) AS s,
                                     snippet(docs, 4, '«', '»', '…', 14)
                                FROM docs WHERE docs MATCH ? ORDER BY s LIMIT 400""", (match,)).fetchall()
    finally:
        con.close()
    ex = {exclude} if exclude else set()
    tickets, reqs, lessons = {}, [], []
    for r in rows:
        kind, key = r[0], r[1]
        if kind == "requirement":
            if not (ex & set(key.split())):
                reqs.append(r)
            continue
        if key in ex:
            continue
        if kind == "lesson":
            lessons.append(r)
            continue
        # a ticket's score = its best document's plus half its second best: one lucky file does not outrank a
        # ticket whose several artifacts all match
        t = tickets.setdefault(key, {"caps": r[2], "rows": []})
        t["rows"].append(r)
    ranked = []
    for key, t in tickets.items():
        ss = sorted(x[4] for x in t["rows"])
        ranked.append((key, t["caps"], min(t["rows"], key=lambda x: x[4]), ss[0] + 0.5 * (ss[1] if len(ss) > 1 else 0)))
    ranked.sort(key=lambda x: x[3])
    return ranked[:k], reqs[:3], lessons[:3]


def rel(p):
    return os.path.relpath(p.split("#")[0], WS) + (("#" + p.split("#")[1]) if "#" in p else "")


def oneline(s, n=150):
    s = re.sub(r"\s+", " ", s).strip()
    return s if len(s) <= n else s[:n - 1] + "…"


def show(text, k, exclude):
    ensure()
    tickets, reqs, lessons = search(text, k, exclude)
    if tickets:
        print("## Схожі тікети")
        for key, caps, best, _ in tickets:
            print(f"- {key} · {caps or '—'} · {best[0]} · {rel(best[3])}")
            print(f"    {oneline(best[5])}")
    if reqs:
        print("## Вимоги живої специфікації")
        for r in reqs:
            print(f"- {r[2]} · {rel(r[3])}{' · ' + r[1] if r[1] else ''}")
            print(f"    {oneline(r[5])}")
    if lessons:
        print("## Уроки")
        for r in lessons:
            print(f"- {rel(r[3]).split('#')[-1]} · {r[2]} · з {r[1] or '—'}")
            print(f"    {oneline(r[5])}")
    n = len(tickets) + len(reqs) + len(lessons)
    if n == 0:
        print("(0 збігів)")
    print()
    print(f"READY: precedent — {len(tickets)} тікетів · {len(reqs)} вимог · {len(lessons)} уроків")


def ticket_query(key):
    """title + description + custom fields (the AC) of the ticket — its live work dir first, else its last round"""
    p = os.path.join(WORK, key, "ticket.md")
    if not os.path.isfile(p):
        kd = os.path.join(HIST, key)
        rounds = sorted((n for n in os.listdir(kd) if re.fullmatch(r"r\d+", n)), key=lambda n: int(n[1:])) \
            if os.path.isdir(kd) else []
        p = next((os.path.join(kd, r, "ticket.md") for r in reversed(rounds)
                  if os.path.isfile(os.path.join(kd, r, "ticket.md"))), "")
    if not p:
        return ""
    return sections(strip_front(read(p)), TICKET_SECTIONS)


def evaluate(k):
    """leave-one-out: each history ticket with a round is the query (its ticket.md), its own docs excluded; a hit
    = a ticket sharing a capability among the top k. Tickets with no capability neighbour are out of the
    denominator and named."""
    ensure()
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    caps = {}
    for key, cap in con.execute("SELECT DISTINCT key, capability FROM docs WHERE kind NOT IN ('requirement','lesson')"):
        caps.setdefault(key, set()).update(cap.split())
    queries = {key for (key,) in con.execute("SELECT DISTINCT key FROM docs WHERE kind='ticket'")}
    con.close()
    hits, top1, total, alone = 0, 0, 0, []
    for key in sorted(queries):
        mine = caps.get(key, set())
        if not any(mine & c for o, c in caps.items() if o != key):
            alone.append(key)
            continue
        tickets, _, _ = search(ticket_query(key), k, key)
        ok = [t[0] for t in tickets if mine & set(t[1].split())]
        total += 1
        hits += bool(ok)
        top1 += bool(tickets) and tickets[0][0] in ok
        print(f"{'🟢' if ok else '🔴'} {key} [{' '.join(sorted(mine))}] → {' '.join(t[0] for t in tickets) or '—'}")
    print(f"поза знаменником (нема сусіда за capability): {' '.join(alone) or '—'}")
    print()
    pct = round(100 * hits / total) if total else 0
    print(f"READY: precedent-eval — hit@{k} {hits}/{total} = {pct} % · hit@1 {top1}/{total}")


def main(argv):
    if not argv:
        print(__doc__.split("CLI")[1].split("Last line")[0])
        print("ERROR: no command")
        return 1
    cmd, rest = argv[0], argv[1:]
    k = 5
    exclude = None
    for flag in ("--k", "--exclude"):
        if flag in rest:
            i = rest.index(flag)
            if i + 1 >= len(rest) or (flag == "--k" and not rest[i + 1].isdigit()):
                print(f"ERROR: {flag} needs a value")
                return 1
            if flag == "--k":
                k = int(rest[i + 1])
            else:
                exclude = rest[i + 1]
            del rest[i:i + 2]
    if cmd == "index":
        n = build()
        print(f"READY: precedent-index — {n} docs")
    elif cmd == "query":
        text = " ".join(rest).strip()
        if not text:
            print("ERROR: empty query")
            return 1
        show(text, k, exclude)
    elif cmd == "key":
        if not rest:
            print("ERROR: usage: precedent.py key <KEY>")
            return 1
        key = rest[0]
        text = ticket_query(key)
        if not text.strip():
            print(f"ERROR: no ticket.md for {key} (work/{key}/ or history/{key}/r<N>/)")
            return 1
        show(text, k, key)
    elif cmd == "eval":
        evaluate(k)
    else:
        print(f"ERROR: unknown command '{cmd}'")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
