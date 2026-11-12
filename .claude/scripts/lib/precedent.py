#!/usr/bin/env python3
"""precedent.py — «have we done something like this before?» over what the OS already wrote down.

WHY: nothing searched the past by CONTENT. `history.sh lessons brief --cap` finds lessons only by an exact
capability, `jira-related` only Jira links, `history.sh show` only the same KEY. The corpus is small (history/
~4 MB), so plain SQLite FTS5 + BM25 is enough — no embeddings, no service. `unicode61
remove_diacritics 2` + prefix terms search Ukrainian and English alike.

WHY a separate `.claude/precedent.db`, not project.db: claude-reseed.py builds project.db in a .tmp and swaps
it in atomically — a `docs` table there would vanish on every reseed.

Documents (one FTS row each; kind · key · capability · path · text):
  history/<KEY>/r<N>/{ticket,research,plan,qa-cases,review,fix-list}.md  kind = file stem (ticket = title +
      Description + Custom fields only — comments and change history are noise for matching); rounds archived
      before 2026-11-01 also carry scenarios.md, read as one more kind
  history/<KEY>/retro-<n>.md → retro · history/<KEY>/returns.md → returns
  history/lessons.md         → one `lesson` per `## L-<nnn>` (key = its «з: <KEY>» ticket)
  `defect` — ONE row per thing that actually broke (2026-11-10: a finding drowned in a 30 KB plan document):
      a fix-list item (with its sub-lines) · a reviewer's blocking finding · a verify line FAILED · a return from QA
      (returns.md `## R<n>`, not `not-ours` / `dup`; when it has a retro, that retro's «Регресійний QA-кейс для
      фіксу» rides along — a ready, already proven case). path = `<file>#<r<N> · round / R<n>>`.
      `query` / `key` / `eval` never rank them (their tickets are already there); `defects` searches only them.
  capability: round.md `capabilities:` (else an old round's scenarios.md `**Capability: x**`); a lesson → its scope.

Identifiers: `leads-filters-save`, `search-filters.store`, `lot_size_range`, `/my-leads` are split by the tokenizer
into everyday words («leads», «filters», «save») that the df filter then drops — 0 matches. `query` and `defects`
therefore also search every such token as a PHRASE (`"leads filters save"`), which is as specific as the name.

Auto-rebuild: a signature (count + newest mtime of every source) is kept in meta; a query whose sources moved
rebuilds first (~1 s), into a .tmp swapped in atomically — the same shape as claude-reseed.

CLI (wrapped by claude-db.sh):
  precedent.py query "<text>" [--k 5] [--exclude KEY]   # top-k tickets + top lessons
  precedent.py key <KEY> [--k 5]                        # the query = that ticket's title + description + AC
  precedent.py defects --files <KEY> [--k 5]            # what broke before in the files of work/<KEY>/plan.md § Кроки
                                                        #   (the implementer, the reviewer — after the plan)
  precedent.py defects --zone <KEY> [--k 5] [--returns] # … in the ticket's zone, BEFORE there is a plan (the planner,
                                                        #   the QA-case author): the 3 past tickets most like this one
                                                        #   (its title + description + AC and the files, routes and
                                                        #   capabilities work/<KEY>/research.md names), and of THEIR
                                                        #   defects those that share words with it; --returns = only
                                                        #   returns from QA
  precedent.py defects "<text>" [--k 5] [--exclude KEY] # … by the identifiers of a free text
  precedent.py index                                     # full rebuild
  precedent.py eval [--k 5]                              # leave-one-out hit@k (the plan's threshold check)
Last line: `READY: precedent — <n>` · `READY: precedent-defects — <n>` · `READY: precedent-index — <n> docs` ·
`ERROR: <why>` (exit 1). `defects` matches identifiers only (never prose words): no identifier in common with the past
→ `(0 збігів)`, not five loosely similar lines.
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
WORK = os.path.join(CL, "work")
DB = os.environ.get("PRECEDENT_DB", os.path.join(CL, "precedent.db"))

ROUND_KINDS = ("ticket", "research", "plan", "qa-cases", "scenarios", "review", "fix-list")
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
                    out += [os.path.join(p, f"{k}.md") for k in ROUND_KINDS + ("round", "verify")
                            if os.path.isfile(os.path.join(p, f"{k}.md"))]
                elif re.fullmatch(r"retro-\d+\.md|returns\.md", n):
                    out.append(p)
        if os.path.isfile(os.path.join(HIST, "lessons.md")):
            out.append(os.path.join(HIST, "lessons.md"))
    return out


def signature(files):
    # this file counts as a source too: a change in how documents are cut must not be served from an old index
    newest = max((os.stat(p).st_mtime_ns for p in files + [os.path.abspath(__file__)]), default=0)
    return f"{len(files)}:{newest}"


def documents():
    """yield (kind, key, capability, path, text)"""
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
            yield from defect_docs(key, cap_s, kd, rounds)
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


NOT_A_FINDING = re.compile(r"^-\s*\(?\s*(none|нема\w*|немає|нічого|—|-|n/a)\b", re.I)


def retro_case(kd, mark):
    """the «Регресійний QA-кейс для фіксу» section of the retro a return points at"""
    m = re.fullmatch(r"retro-(\d+)", mark)
    if not m:
        return "", ""
    p = os.path.join(kd, f"retro-{m.group(1)}.md")
    c = re.search(r"^## Регресійний QA-кейс[^\n]*\n(.*?)(?=^## |\Z)", read(p), re.S | re.M)
    return (c.group(1).strip(), p) if c else ("", "")


def defect_docs(key, cap_s, kd, rounds):
    """yield one (kind='defect', …) row per fix-list item, blocking finding, FAILED verify line and return"""
    for r in rounds:
        rd = os.path.join(kd, r)
        p = os.path.join(rd, "fix-list.md")
        rnd, item, n = "", None, 0
        for line in read(p).splitlines() + ["## end"]:
            if item is not None and not line.startswith(("  ", "\t")):
                n += 1
                yield ("defect", key, cap_s, f"{p}#{r} · fix-list round {rnd} · {n}", "\n".join(item))
                item = None
            m = re.match(r"## round (\d+)", line)
            if m:
                rnd = m.group(1)
            elif rnd and line.startswith("- "):
                item = [line[2:]]
            elif item is not None:
                item.append(line.strip())
        p = os.path.join(rd, "review.md")
        blocking, n = False, 0
        for line in read(p).splitlines():
            if line.startswith("#"):
                blocking = bool(re.match(r"###\s*(Blocking|Блокуюч)", line))
            elif blocking and line.startswith("- ") and len(line) > 40 and not NOT_A_FINDING.match(line):
                n += 1
                yield ("defect", key, cap_s, f"{p}#{r} · рев'ю · {n}", line[2:])
        p = os.path.join(rd, "verify.md")
        n = 0
        for line in read(p).splitlines():
            if re.match(r"\s*- ", line) and "FAILED" in line and not re.search(r"\b0 FAILED|carried from|^\s*- pending", line):
                n += 1
                yield ("defect", key, cap_s, f"{p}#{r} · verify · {n}", line.strip()[2:])
    p = os.path.join(kd, "returns.md")
    for block in re.split(r"(?m)^(?=## R\d+ )", read(p))[1:]:
        head = block.splitlines()[0]
        mark = head.split("·")[-1].strip()
        if mark == "not-ours" or mark.startswith("dup"):
            continue
        t = re.search(r"^- text:\s*(.+)$", block, re.M)
        if not t:
            continue
        case, cp = retro_case(kd, mark)
        rn = re.match(r"## (R\d+)", head).group(1)
        yield ("defect", key, cap_s, f"{p}#{rn}" + (f" · кейс: {rel(cp)}" if cp else ""),
               "повернення від QA: " + t.group(1).strip() + ("\n" + case if case else ""))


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


# an identifier: words joined by `-` `.` `_` `/` — a file, a component, a store, a route, a field
IDENT = re.compile(r"[^\W_]+(?:[-._/][^\W_]+)+")
EXT = {"ts", "html", "scss", "css", "js", "json", "md", "spec"}
# words a file name shares with every other one: a phrase made only of them («main routes», «filters component»)
# names no place in particular
GENERIC = set("app main index routing routes route module component components service services store utils util "
              "shared core src pages page feature features filters filter list item model models dev".split())


def phrases(text, limit=30):
    """the identifiers of `text` as FTS phrases, the way the tokenizer cuts them: `leads-filters-save` →
    "leads filters save". A path gives its file name (`…/leads-filters-save/leads-filters-save.component.ts` →
    "leads filters save"; a one-word name keeps its folder: `shared/classes/sources.ts` → "classes sources"); a
    one-word identifier is no phrase (the plain terms cover it)."""
    text = "".join(c for c in unicodedata.normalize("NFKD", text) if not unicodedata.combining(c)).lower()
    text = re.sub(r"https?://\S+", " ", text)
    seen, out = set(), []
    for tok in IDENT.findall(text):
        if re.fullmatch(r"[\d.,/-]+", tok):
            continue
        segs = [x for x in tok.split("/") if x]
        name = segs[-1]
        words = [w for w in re.split(r"[-._]", name) if w]
        while len(words) > 1 and words[-1] in EXT:
            words.pop()
        stem = [w for w in re.split(r"[-_]", name.split(".")[0]) if w]   # the name up to its first dot
        cand = stem if len(stem) > 1 else words
        if len(cand) < 2 and len(segs) > 1:
            cand = [w for w in re.split(r"[-._]", segs[-2]) if w][-2:] + cand[:1]
        cand = [w for w in cand if not w.isdigit() or len(cand) > 2]
        if len(cand) < 2 or all(w in STOP or w in GENERIC or len(w) < 3 for w in cand):
            continue
        ph = " ".join(cand)
        if ph not in seen:
            seen.add(ph)
            out.append(ph)
    return out[:limit]


def fts_or(ts, phs):
    return " OR ".join(['"' + t.replace('"', '""') + '"*' for t in ts] + ['"' + p.replace('"', '""') + '"' for p in phs])


def search(text, k=5, exclude=None, with_phrases=False):
    """→ (tickets, lessons); tickets = [(key, caps, best doc row, score)], best first"""
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    try:
        ts = terms(con, text)
        phs = phrases(text) if with_phrases else []
        if not ts and not phs:
            return [], []
        match = fts_or(ts, phs)
        rows = con.execute("""SELECT kind, key, capability, path, bm25(docs) AS s,
                                     snippet(docs, 4, '«', '»', '…', 14)
                                FROM docs WHERE docs MATCH ? AND kind != 'defect' ORDER BY s LIMIT 400""", (match,)).fetchall()
    finally:
        con.close()
    ex = {exclude} if exclude else set()
    tickets, lessons = {}, []
    for r in rows:
        kind, key = r[0], r[1]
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
    return ranked[:k], lessons[:3]


def rel(p):
    return os.path.relpath(p.split("#")[0], WS) + (("#" + p.split("#")[1]) if "#" in p else "")


def oneline(s, n=150):
    s = re.sub(r"\s+", " ", s).strip()
    return s if len(s) <= n else s[:n - 1] + "…"


def show(text, k, exclude, with_phrases=False):
    ensure()
    tickets, lessons = search(text, k, exclude, with_phrases)
    if tickets:
        print("## Схожі тікети")
        for key, caps, best, _ in tickets:
            print(f"- {key} · {caps or '—'} · {best[0]} · {rel(best[3])}")
            print(f"    {oneline(best[5])}")
    if lessons:
        print("## Уроки")
        for r in lessons:
            print(f"- {rel(r[3]).split('#')[-1]} · {r[2]} · з {r[1] or '—'}")
            print(f"    {oneline(r[5])}")
    n = len(tickets) + len(lessons)
    if n == 0:
        print("(0 збігів)")
    print()
    print(f"READY: precedent — {len(tickets)} тікетів · {len(lessons)} уроків")


def plan_files(key):
    """the files work/<KEY>/plan.md § Кроки names in backticks"""
    t = read(os.path.join(WORK, key, "plan.md"))
    m = re.search(r"^## Кроки[^\n]*\n(.*?)(?=^## |\Z)", t, re.S | re.M)
    if not m:
        return None
    return sorted(set(re.findall(r"`([\w./@-]+\.(?:ts|html|scss))(?::[\d-]+)?`", m.group(1))))


def zone_text(key):
    """WHERE the ticket lives, before there is a plan: the ticket's title + description + AC, and from
    work/<KEY>/research.md every backticked identifier, every route and capability (its prose is the person's and
    Slack's words about the ticket, not about the place). None when there is no research.md."""
    t = read(os.path.join(WORK, key, "research.md"))
    if not t.strip():
        return None
    out = [ticket_query(key)]
    out += [x for x in re.findall(r"`([^`\n]{3,120})`", t) if not re.match(r"/?dev-[a-z-]+\b", x)]
    out += [x for x in re.findall(r"(?<![\w.:/])(/[a-z][a-z0-9]*(?:[-/][a-z0-9]+)+)", t) if not x.startswith("/dev-")]
    out += re.findall(r"^capabilit(?:y|ies):\s*(.+)$", t, re.M | re.I)
    out += re.findall(r"^title:\s*(.+)$", t, re.M)
    return "\n".join(out)


def defects(text, k, exclude, returns_only=False, label="", zone=False):
    """the past defects, best first, one line each. By identifiers only (files, a free text): a defect must share
    one with `text`. `zone`: first the 3 past tickets most like `text` (the same ranking `key` / `eval` use), then
    their defects that share a word or an identifier with it."""
    ensure()
    phs = phrases(text, 60)
    rows = []
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    try:
        if zone:
            near = [t[0] for t in search(text, 3, exclude, with_phrases=True)[0]]
            ts = terms(con, text)
            marks = ','.join('?' * len(near))
            if near and (ts or phs):
                rows = con.execute(f"""SELECT key, path, bm25(docs) AS s, text FROM docs
                                        WHERE docs MATCH ? AND kind = 'defect' AND key IN ({marks})
                                        ORDER BY s LIMIT 200""", (fts_or(ts, phs), *near)).fetchall()
            if near and returns_only:
                # a return is two lines of QA's words — it rarely shares a term with the new ticket; in the zone of
                # the nearest tickets every return counts, those that matched first, then by how near the ticket is
                rest = con.execute(f"""SELECT key, path, 0, text FROM docs WHERE kind = 'defect' AND key IN ({marks})
                                        AND path LIKE '%/returns.md#%'""", near).fetchall()
                got = {r[1] for r in rows}
                rows += sorted((r for r in rest if r[1] not in got), key=lambda r: near.index(r[0]))
        elif phs:
            rows = con.execute("""SELECT key, path, bm25(docs) AS s, text FROM docs
                                   WHERE docs MATCH ? AND kind = 'defect' ORDER BY s LIMIT 200""",
                               (fts_or([], phs),)).fetchall()
    finally:
        con.close()
    out, seen = [], set()
    for key, path, _, body in rows:
        is_return = "/returns.md#" in path
        if key == exclude or (returns_only and not is_return):
            continue
        sig = (key, re.sub(r"\W+", "", body)[:80])
        if sig in seen:
            continue
        seen.add(sig)
        low = "".join(c for c in unicodedata.normalize("NFKD", body) if not unicodedata.combining(c)).lower()
        low = re.sub(r"[-._/]+", " ", low)
        hit = next((p for p in phs if p in low), "")
        where = path.split("#", 1)[1]
        case = ""
        if " · кейс: " in where:
            where, case = where.split(" · кейс: ", 1)
        if is_return:
            line = f"- повернення {key} {where} — {oneline(body.split(chr(10))[0].replace('повернення від QA: ', ''), 260)}"
            if case:
                line += f" · готовий кейс: {case} § «Регресійний QA-кейс для фіксу»"
        else:
            line = f"- {key} {where} — {oneline(body, 260)}"
        out.append(line + (f"  [збіг: {hit}]" if hit else ""))
        if len(out) >= k:
            break
    if out:
        print(f"## У цій зоні вже ламалось{label}")
        print("\n".join(out))
    else:
        print("(0 збігів)")
    print()
    print(f"READY: precedent-defects — {len(out)}")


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
    for key, cap in con.execute("SELECT DISTINCT key, capability FROM docs WHERE kind != 'lesson'"):
        caps.setdefault(key, set()).update(cap.split())
    queries = {key for (key,) in con.execute("SELECT DISTINCT key FROM docs WHERE kind='ticket'")}
    con.close()
    hits, top1, total, alone = 0, 0, 0, []
    for key in sorted(queries):
        mine = caps.get(key, set())
        if not any(mine & c for o, c in caps.items() if o != key):
            alone.append(key)
            continue
        tickets, _ = search(ticket_query(key), k, key)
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
        show(text, k, exclude, with_phrases=True)
    elif cmd == "defects":
        returns_only = "--returns" in rest
        rest = [a for a in rest if a != "--returns"]
        if rest and rest[0] in ("--files", "--zone"):
            if len(rest) < 2 or not KEY_RE.fullmatch(rest[1]):
                print(f"ERROR: usage: precedent.py defects {rest[0]} <KEY>")
                return 1
            key = rest[1]
            if rest[0] == "--files":
                files = plan_files(key)
                if files is None:
                    print(f"ERROR: no work/{key}/plan.md with `## Кроки`")
                    return 1
                defects("\n".join(files), k, key, returns_only, f" (файли плану {key}: {len(files)})")
            else:
                text = zone_text(key)
                if text is None:
                    print(f"ERROR: no work/{key}/research.md")
                    return 1
                defects(text, k, key, returns_only, f" (зона {key}: найближчі минулі тікети)", zone=True)
        else:
            text = " ".join(rest).strip()
            if not text:
                print("ERROR: usage: precedent.py defects --files <KEY> | --zone <KEY> [--returns] | \"<text>\"")
                return 1
            defects(text, k, exclude, returns_only)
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
