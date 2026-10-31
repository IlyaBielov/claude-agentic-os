#!/usr/bin/env python3
"""spec_sync.py — the deterministic half of /dev-close. Front door and contract: spec-sync.sh."""
import datetime
import difflib
import hashlib
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
WS = os.path.realpath(os.path.join(HERE, "..", "..", ".."))
CL = os.path.join(WS, ".claude")

ID_RE = r"(?:UI|API|INT)-[A-Z0-9_]+-[A-Z0-9_]+-\d{2}"
KEY_RE = r"[A-Z][A-Z0-9]+-\d+"
KIND_ORDER = {"unit": 0, "e2e": 1, "e2e-todo": 2, "verify": 3, "check": 4}


class Refused(Exception):
    pass


def die(verdict, msg, code):
    print(f"{verdict}: {msg}")
    sys.exit(code)


def sha(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:16]


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except FileNotFoundError:
        return None


# ---------------------------------------------------------------- the delta (work/<KEY>/scenarios.md)

CAP_LINE = re.compile(r"^\*\*Capability:\s*([a-z0-9][a-z0-9-]*)\*\*(.*)$")
SECTION = re.compile(r"^##\s+(ADDED|MODIFIED|REMOVED)\s+Requirements\s*$")
REQ = re.compile(r"^###\s+Requirement:\s*(.+?)\s*$")


def parse_delta(text):
    """→ (capabilities, spec_map_rows). capabilities: [{name, new, sections: {ADDED|MODIFIED|REMOVED: [(name, lines)]}}]"""
    caps, rows = [], []
    cap, section, req = None, None, None
    in_map, header = False, None

    def close_req():
        nonlocal req
        if req is not None and cap is not None and section:
            cap["sections"][section].append(req)
        req = None

    fence = False
    for raw in text.split("\n"):
        line = raw.rstrip()
        if line.lstrip().startswith("```"):
            fence = not fence
            if req is not None:
                req[1].append(line)
            continue
        if fence:
            if req is not None:
                req[1].append(line)
            continue
        m = CAP_LINE.match(line)
        if m:
            close_req()
            # a capability named in two sections is ONE capability: both fold into the same spec.md
            cap = next((c for c in caps if c["name"] == m.group(1)), None)
            if cap is None:
                cap = {"name": m.group(1), "new": "_new_" in m.group(2), "sections": {"ADDED": [], "MODIFIED": [], "REMOVED": []}}
                caps.append(cap)
            section, in_map = None, False
            continue
        if re.match(r"^##\s+Spec map\s*$", line):
            close_req()
            section, in_map, header = None, True, None
            continue
        if line.startswith("## "):
            close_req()
            in_map = False
            m = SECTION.match(line)
            section = m.group(1) if m else None
            if not m and cap is not None and re.search(r"\b(ADDED|MODIFIED|REMOVED|RENAMED)\b|Requirement", line, re.I):
                raise Refused(f"non-canonical delta heading «{line}» — scenarios-lint.sh names the fix")
            continue
        if in_map:
            if line.startswith("|"):
                cells = [c.strip() for c in split_row(line)]
                if header is None:
                    header = [c.lower() for c in cells]
                elif not set("".join(cells)) <= set("-: "):
                    rows.append(dict(zip(header, cells)))
            continue
        m = REQ.match(line)
        if m and section:
            close_req()
            req = (m.group(1), [])
            continue
        if line.startswith("### ") and section:
            close_req()
            continue
        if req is not None:
            req[1].append(line)
    close_req()
    return caps, rows


def split_row(line):
    """a markdown table row → cells; a `|` inside backticks is text, not a column break"""
    cells, cur, tick = [], [], False
    body = line.strip()
    if body.startswith("|"):
        body = body[1:]
    if body.endswith("|"):
        body = body[:-1]
    i = 0
    while i < len(body):
        ch = body[i]
        if ch == "`":
            tick = not tick
            cur.append(ch)
        elif ch == "\\" and i + 1 < len(body) and body[i + 1] == "|":
            cur.append("|")
            i += 1
        elif ch == "|" and not tick:
            cells.append("".join(cur))
            cur = []
        else:
            cur.append(ch)
        i += 1
    cells.append("".join(cur))
    return cells


def normalize_block(name, lines):
    """a delta requirement → the living-spec layout: header, statement, _Was_, scenarios, one blank line apart.
    The delta's own _Provenance:_ / _Removed — …_ lines are dropped: provenance is generated, removal is the act."""
    paras, cur = [], []

    def flush():
        nonlocal cur
        while cur and not cur[-1].strip():
            cur.pop()
        if cur:
            paras.append(cur)
        cur = []

    for line in lines:
        s = line.strip()
        if s.startswith("_Provenance:_"):
            continue
        if s == "---":
            continue
        if not s:
            flush()
            continue
        if s.startswith("#### Scenario:") or s.startswith("_Was:"):
            flush()
            cur.append(line)
            if s.startswith("_Was:"):
                flush()
            continue
        cur.append(line)
    flush()
    # the statement follows the header directly; every later paragraph (_Was:_, each scenario) after a blank
    out = [f"### Requirement: {name}"]
    for n, p in enumerate(paras):
        out.extend((p if n == 0 and not p[0].lstrip().startswith(("#### Scenario:", "_Was:")) else [""] + p))
    return out


# ---------------------------------------------------------------- provenance from the spec map

def strip_parens(s):
    """drop top-level (…) groups that are not inside backticks"""
    out, depth, tick = [], 0, False
    for ch in s:
        if ch == "`" and depth == 0:
            tick = not tick
        if not tick:
            if ch == "(":
                depth += 1
                continue
            if ch == ")" and depth:
                depth -= 1
                continue
        if depth == 0:
            out.append(ch)
    return re.sub(r"\s+", " ", "".join(out)).strip(" ·,;—-")


def ref_of(target):
    """a judgment row's reference: the target without its (…) asides — unless the asides ARE the reference
    (nothing backticked would be left, e.g. «running app (Fix Payment deep link)»)"""
    short = strip_parens(target)
    return short if "`" in short or short == re.sub(r"\s+", " ", target).strip() else re.sub(r"\s+", " ", target).strip()


def route_kind(route):
    r = route.replace("★", "").strip().lower()
    deferred = "deferred" in r
    r = strip_parens(r).replace(" ", "")
    if r.startswith("unit"):
        return "unit", False
    if r.startswith("verify·e2e") or r.startswith("verify·e2e") or r in ("e2e", "reuse"):
        return "e2e", deferred
    if r.startswith("verify·manual") or r == "verify" or r.startswith("manual"):
        return "verify", False
    if r.startswith("check"):
        return "check", False
    return None, False


def segments_for(key, rows, shipped, warn, req):
    segs, verify, todo = set(), [], []
    for row in rows:
        kind, deferred = route_kind(row.get("route", ""))
        target = row.get("target", "")
        if kind is None:
            continue
        if kind == "unit":
            files = sorted(set(re.findall(r"([\w.-]+\.spec\.ts)", target)))
            if not files:
                warn.append(f"{req}: unit row without a *.spec.ts target «{target[:60]}»")
            for f in files:
                segs.add(("unit", f"{key} · `{f}` · unit"))
        elif kind == "e2e":
            ids = [(bool(n), i) for n, i in re.findall(r"(new\s+)?(" + ID_RE + ")", target)]
            legacy = re.findall(r"([\w-]+)\.pending\.spec\.ts", target)
            if not ids and legacy:
                # a pre-2026-10-15 delta naming the removed `.claude/e2e/` suite's `.pending` file
                for name in sorted(set(legacy)):
                    segs.add(("e2e", f"{key} · `{name}.spec.ts` · e2e"))
                continue
            fams = sorted(set(re.findall(r"new\s+((?:UI|API|INT)-[A-Z0-9_]+-[A-Z0-9_]+)\b(?!-\d)", target)))
            if not ids and fams:
                # the planner names a NEW test by its family (`new UI-LEADFEED-FILTER`); verify picks the number
                for fam in fams:
                    hits = sorted(i for i in (shipped or ()) if i.startswith(fam + "-"))
                    if hits and not deferred:
                        for i in hits:
                            segs.add(("e2e", f"{key} · `{i}` · e2e"))
                    else:
                        segs.add(("e2e-todo", f"{key} · e2e-todo · `{fam}-NN` (planned)"))
                        if not deferred:
                            warn.append(f"{req}: new e2e family `{fam}` — no shipped test id starts with it")
                continue
            if not ids:
                if re.search(r"living spec|unchanged|already (true|covered)|inherited|existing", target, re.I):
                    continue  # a row pointing at behaviour another requirement already proves — no new proof
                todo.append(ref_of(target) or "no test id in the spec map")
                continue
            for is_new, i in ids:
                if deferred or (is_new and shipped is not None and i not in shipped):
                    segs.add(("e2e-todo", f"{key} · e2e-todo · `{i}` (planned)"))
                else:
                    if is_new and shipped is None:
                        warn.append(f"{req}: `{i}` stamped e2e without an e2e branch to confirm it")
                    segs.add(("e2e", f"{key} · `{i}` · e2e"))
        elif kind == "verify":
            verify.append(ref_of(target))
        elif kind == "check":
            spans = [c for c in re.findall(r"`([^`]+)`", target) if " " in c.strip()]
            if spans:
                cmd = spans[0].replace("<worktree>/", "").replace("<wt>/", "")
                segs.add(("check", f"{key} · check · `{cmd}`"))
            else:
                segs.add(("check", f"{key} · check · {ref_of(target).replace('<worktree>/', '')}"))
    # judgment refs (verify, a todo without an id) fold into ONE segment each — never one per scenario
    for kind, refs in (("verify", verify), ("e2e-todo", todo)):
        refs = [r for n, r in enumerate(refs) if r and r not in refs[:n]]
        if refs:
            segs.add((kind, f"{key} · {kind} · {', '.join(refs)}"))
    # an e2e id that also shows up as todo (two rows, one deferred) is a todo only when no row proves it
    proven = {s for k, s in segs if k == "e2e"}
    segs = {(k, s) for k, s in segs if not (k == "e2e-todo" and any(f"`{i}`" in s for i in re.findall(ID_RE, " ".join(proven))))}
    return [s for _, s in sorted(segs, key=lambda ks: (KIND_ORDER[ks[0]], ks[1]))]


def assign_owners(caps, rows, warn):
    """stamp each spec-map row with the (capability, requirement) it proves. The cell is «<Requirement> ·
    <Scenario>», but planners abbreviate the requirement («Provider list fetched once per session» for «The
    provider option list is fetched once per session»), so: the exact name (longest wins) → the scenario
    name, unique in the delta → the requirement part as a prefix of exactly one name. A row that looks like a
    requirement row and matches nothing is a warning, never a guess."""
    reqs, scen = [], {}
    for c in caps:
        for sec in ("ADDED", "MODIFIED"):
            for n, body in c["sections"][sec]:
                reqs.append((c["name"], n))
                for l in body:
                    m = re.match(r"^####\s+Scenario:\s*(.+?)\s*$", l)
                    if m:
                        scen.setdefault(m.group(1), set()).add((c["name"], n))
    last_spec = None
    for row in rows:
        # «same spec» / «same pending spec file» points at the previous row's file
        t = row.get("target", "")
        files = re.findall(r"[\w.-]+\.spec\.ts", t)
        if files:
            last_spec = files[-1]
        elif last_spec and re.match(r"^\s*same\b", t, re.I):
            row["target"] = f"{t} `{last_spec}`"
    by_head, pending = {}, []
    for row in rows:
        cell = row.get("requirement · scenario", "") or row.get("requirement", "")
        exact = [r for r in reqs if cell == r[1] or cell.startswith(r[1] + " · ")]
        owner = None
        if exact:
            top = max(len(r[1]) for r in exact)
            exact = [r for r in exact if len(r[1]) == top]
            if len(exact) == 1:
                owner = exact[0]
            else:  # one name in two capabilities: the row's scenario says which
                tail = cell.split(" · ", 1)[1].strip() if " · " in cell else ""
                hits = [r for r in exact if r in scen.get(tail, set())]
                if len(hits) == 1:
                    owner = hits[0]
                else:
                    warn.append(f"spec-map row «{cell[:70]}» — «{exact[0][1]}» exists in {', '.join(r[0] for r in exact)}; its scenario does not say which, proof not stamped")
                    row["_owner"] = None
                    continue
        head = cell.split(" · ", 1)[0].strip().rstrip("…. ").strip()
        if owner is None and " · " in cell:
            tail = cell.split(" · ", 1)[1]
            hits = set()
            for name in re.split(r"\s+/\s+", tail.strip()):
                hits |= scen.get(name.strip(), set())
            if len(hits) == 1:
                owner = next(iter(hits))
            elif head:
                pre = [r for r in reqs if r[1].lower().startswith(head.lower())]
                if len(pre) == 1:
                    owner = pre[0]
        row["_owner"] = owner
        if owner:
            if head:
                by_head.setdefault(head, set()).add(owner)
        elif " · " in cell and not cell.startswith("("):
            pending.append((row, head, cell))
    # a row whose scenario is not in the delta still shares its requirement part with resolved rows
    for row, head, cell in pending:
        owners = by_head.get(head, set())
        if len(owners) == 1:
            row["_owner"] = next(iter(owners))
        else:
            warn.append(f"spec-map row «{cell[:70]}» matches no requirement of the delta — its proof is not stamped")


def rows_of(cap, req, rows):
    return [r for r in rows if r.get("_owner") == (cap, req)]


def split_provenance(line):
    body = line.strip()[len("_Provenance:_"):].strip()
    return [p.strip() for p in re.split(r" · (?=" + KEY_RE + r" · )", body) if p.strip()]


# ---------------------------------------------------------------- the living spec

def parse_spec(text):
    """→ (lines, [(name, start, end)]) — a requirement block runs to the next heading of level 1–3 (`### Requirement:`,
    a hand-written `### Notes`, `## `, `# `): a heading that is not a requirement belongs to no block, so a
    REMOVED / MODIFIED never takes it along"""
    lines = text.rstrip("\n").split("\n")
    blocks, cur, fence = [], None, False
    for i, line in enumerate(lines):
        if line.lstrip().startswith("```"):
            fence = not fence
            continue
        if fence:
            continue
        m = REQ.match(line)
        if m or line.startswith(("### ", "## ", "# ")):
            if cur:
                blocks.append((cur[0], cur[1], i))
                cur = None
            if m:
                cur = (m.group(1), i)
    if cur:
        blocks.append((cur[0], cur[1], len(lines)))
    return lines, blocks


def trim(block):
    while block and not block[-1].strip():
        block = block[:-1]
    return block


def title_of(cap):
    words = cap.replace("-", " ").split()
    return " ".join([words[0].capitalize()] + words[1:]) if words else cap


def skeleton(cap):
    return (f"# Capability: {title_of(cap)}\n"
            "> Living behavioral spec — deployed truth as of the last /dev-close.\n"
            "> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.\n\n"
            "## Requirements\n")


def fold(key, cap, current, rows, shipped, warn, resync):
    """→ (new_text, counts) — raises Refused on a phantom MODIFIED / REMOVED or a duplicate ADDED"""
    text = current if current is not None else skeleton(cap["name"])
    lines, blocks = parse_spec(text)
    names = {b[0] for b in blocks}
    sec = cap["sections"]
    if current is None and (sec["MODIFIED"] or sec["REMOVED"]):
        raise Refused(f"{cap['name']}: MODIFIED/REMOVED against a spec that does not exist")
    both = {n for n, _ in sec["MODIFIED"]} & {n for n, _ in sec["REMOVED"]}
    if both:
        raise Refused(f"{cap['name']}: «{sorted(both)[0]}» is both MODIFIED and REMOVED — the delta contradicts itself")
    for n, body in sec["MODIFIED"]:
        if len(trim(normalize_block(n, body))) <= 1:
            raise Refused(f"{cap['name']}: MODIFIED «{n}» has no statement and no scenario — it would wipe the requirement")
    gone = set()
    for n, _ in sec["MODIFIED"] + sec["REMOVED"]:
        if n not in names:
            if resync and any(n == r for r, _ in sec["REMOVED"]):
                gone.add(n)  # a re-sync after an apply: this REMOVED already happened
                warn.append(f"{cap['name']}: REMOVED «{n}» is already gone (--resync) — nothing to remove")
                continue
            raise Refused(f"{cap['name']}: phantom {'MODIFIED' if any(n == m for m, _ in sec['MODIFIED']) else 'REMOVED'} «{n}» — no such requirement in the living spec")
    for n, _ in sec["ADDED"]:
        if n in names and not resync:
            raise Refused(f"{cap['name']}: ADDED «{n}» already exists in the living spec (already synced? --resync replaces it)")

    def render(name, body, old_block=None):
        out = trim(normalize_block(name, body))
        segs = segments_for(key, rows_of(cap["name"], name, rows), shipped, warn, name)
        if old_block is not None:
            prov = [l for l in old_block if l.strip().startswith("_Provenance:_")]
            # a re-sync of this round regenerates the ticket's own segments; a returning ticket's NEW round keeps
            # its earlier ones (round 1's unit spec and e2e id still prove the scenarios it restated)
            kept = [s for s in (split_provenance(prov[0]) if prov else []) if not (resync and s.startswith(key + " · "))]
            was = sum(1 for l in old_block if l.startswith("#### Scenario:"))
            now = sum(1 for l in body if l.startswith("#### Scenario:"))
            if now < was:
                warn.append(f"{name}: MODIFIED keeps {now} of the living spec's {was} scenario(s) — a scenario left out is deleted; restate the ones that still hold")
            segs = kept + [s for s in segs if s not in kept]
        if not segs:
            warn.append(f"{name}: no spec-map row — the requirement gets no provenance line")
            return out
        return out + ["", "_Provenance:_ " + " · ".join(segs)]

    replace = {}
    for n, body in sec["MODIFIED"]:
        replace[n] = body
    added = []
    for n, body in sec["ADDED"]:
        if n in names:
            replace[n] = body
        else:
            added.append((n, body))
    removed = {n for n, _ in sec["REMOVED"]} - gone

    # Untouched lines are copied byte for byte — a block keeps its own trailing blank lines; a replaced
    # block keeps the old block's trailing blank count; a removed block goes with its trailing blanks.
    # ADDED goes right after the last requirement — the end of `## Requirements`, before a later `## `
    # section such as «Known gaps»; into a spec without requirements, at the end of that section.
    def trailing(block):
        n = 0
        while n < len(block) and not block[len(block) - 1 - n].strip():
            n += 1
        return n
    out, i, ins = [], 0, None
    for name, start, end in blocks:
        out.extend(lines[i:start])
        old = lines[start:end]
        if name in replace:
            out.extend(render(name, replace[name], old) + [""] * max(1, trailing(old)) if end < len(lines) else render(name, replace[name], old))
        elif name not in removed:
            out.extend(old)
        ins = len(out)
        i = end
    tail = lines[i:]
    if ins is None:
        j = next((n for n, l in enumerate(lines) if l.strip() == "## Requirements"), None)
        if j is None:
            out, tail = trim(lines) + ["", "## Requirements"], []
            ins = len(out)
        else:
            k = next((n for n in range(j + 1, len(lines)) if lines[n].startswith(("## ", "# "))), len(lines))
            body_end = k
            while body_end > j + 1 and not lines[body_end - 1].strip():
                body_end -= 1
            out, tail = lines[:body_end], lines[body_end:]
            ins = len(out)
    out.extend(tail)
    if added:
        new_blocks = []
        for n, body in added:
            new_blocks.extend(render(n, body) + [""])
        # one blank line before the new blocks (unless the line above already is one), one after them
        # (unless the next line already is one, or nothing follows)
        before = [""] if ins > 0 and out[ins - 1].strip() else []
        if ins >= len(out) or not out[ins].strip():
            new_blocks = trim(new_blocks)
        out = out[:ins] + before + new_blocks + out[ins:]
    final = out
    new_text = "\n".join(trim(final)) + "\n"
    counts = {"added": len(added) + sum(1 for n, _ in sec["ADDED"] if n in names),
              "modified": len(sec["MODIFIED"]), "removed": len(removed),
              "before": len(blocks) if current is not None else 0,
              "after": sum(1 for l in final if REQ.match(l))}
    return new_text, counts


# ---------------------------------------------------------------- shipped e2e ids

def expand_ids(text):
    """UI-LEADFEED-FILTER-01..03 → 01, 02, 03"""
    ids = set()
    for base, a, b in re.findall(r"((?:UI|API|INT)-[A-Z0-9_]+-[A-Z0-9_]+-)(\d{2})\.\.(?:\1)?(\d{2})", text):
        for n in range(int(a), int(b) + 1):
            ids.add(f"{base}{n:02d}")
    ids.update(re.findall(ID_RE, text))
    return ids


def e2e_head(key):
    """the e2e worktree's HEAD sha + dirty flag — part of the plan's inputs (provenance depends on it)"""
    wt = os.path.join(WS, "e2e-tests", ".worktrees", key)
    if not os.path.exists(os.path.join(wt, ".git")):
        return "absent"
    h = subprocess.run(["git", "-C", wt, "rev-parse", "HEAD"], capture_output=True, text=True, timeout=30).stdout.strip()
    return h or "unknown"


def shipped_ids(key, work, mode, note, warn):
    """the ids that really exist. The e2e branch diff vs origin/main is the evidence; verify.md's
    authored/changed lines are the fallback once the e2e worktree is gone. When both exist and disagree
    (the branch already merged into the e2e repo's main, an uncommitted test, a failed git) the union is
    used and the disagreement is a warning — a human decides at the gate, the script never guesses."""
    if mode and mode.startswith("list:"):
        return set(x for x in mode[5:].split(",") if x)
    v = read(os.path.join(work, "verify.md")) or ""
    vlines = [l for l in v.split("\n") if re.match(r"^\s*[-*]?\s*(authored|changed):", l)]
    vids = set()
    for l in vlines:
        vids |= expand_ids(l)
    wt = os.path.join(WS, "e2e-tests", ".worktrees", key)
    if mode != "verify" and os.path.exists(os.path.join(wt, ".git")):
        try:
            r = subprocess.run(["git", "-C", wt, "diff", "origin/main...HEAD"], capture_output=True, text=True, timeout=60)
        except Exception as e:  # noqa: BLE001
            r = None
            warn.append(f"e2e ids: the branch diff failed ({e}) — using verify.md's {len(vids)} id(s)")
        if r is not None and r.returncode != 0:
            warn.append(f"e2e ids: `git diff origin/main...HEAD` failed in {wt} ({r.stderr.strip()[:80]}) — using verify.md's {len(vids)} id(s)")
        elif r is not None:
            ids = set()
            for l in r.stdout.split("\n"):
                if l.startswith("+") and not l.startswith("+++"):
                    ids.update(re.findall(r"\b(" + ID_RE + r")\b", l))
            note.append(f"e2e ids: {len(ids)} from the e2e branch ({wt})")
            missing = sorted(vids - ids)
            if missing:
                warn.append(f"e2e ids: verify.md names {len(missing)} id(s) the e2e branch diff does not carry "
                            f"({', '.join(missing[:4])}{'…' if len(missing) > 4 else ''}) — merged into the e2e main already, or never committed? "
                            "stamped as e2e; check before apply")
            return ids | vids
        return vids if vlines else None
    note.append(f"e2e ids: {len(vids)} from verify.md authored/changed lines (no e2e worktree to confirm them)")
    return vids if vlines else None


# ---------------------------------------------------------------- registry (specs/README.md)

def bump_registry(text, cap, count, key, date):
    """update the capability's row — columns 2–4 (requirements, last ticket, date); any further column the
    table grew (an owner, a note) is kept; a new row is padded to the header's width"""
    lines = text.rstrip("\n").split("\n")
    pat = re.compile(r"^\|\s*`" + re.escape(cap) + r"`\s*\|")
    for i, l in enumerate(lines):
        if pat.match(l):
            cells = [c.strip() for c in l.strip().strip("|").split("|")]
            cells[1:4] = [str(count), key, date]
            lines[i] = "| " + " | ".join(cells) + " |"
            return "\n".join(lines) + "\n"
    rows = [i for i, l in enumerate(lines) if re.match(r"^\|\s*`[a-z0-9-]+`\s*\|", l)]
    if not rows:
        raise Refused("specs/README.md has no registry table to add the row to")
    width = len([c for c in lines[rows[0]].strip().strip("|").split("|")])
    cells = [f"`{cap}`", str(count), key, date] + [""] * max(0, width - 4)
    lines.insert(rows[-1] + 1, "| " + " | ".join(cells) + " |")
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------- commands

def plan(key, a):
    work = a.get("work") or os.path.join(CL, "work", key)
    specs = a.get("specs") or os.path.join(CL, "specs")
    if a.get("scenarios") and not a.get("out"):
        raise Refused("--scenarios points outside the work dir — give --out too, so the plan never lands in a live work/<KEY>/")
    scen_path = a.get("scenarios") or os.path.join(work, "scenarios.md")
    scen = read(scen_path)
    if scen is None:
        die("SKIP", f"no {scen_path} — nothing to sync (no contract)", 0)
    caps, rows = parse_delta(scen)
    if not caps:
        raise Refused(f"{scen_path} names no «**Capability: <name>**» line")
    note, warn = [], []
    shipped = shipped_ids(key, work, a.get("ids"), note, warn)
    assign_owners(caps, rows, warn)
    out_dir = a.get("out") or os.path.join(work, "spec-sync")
    os.makedirs(out_dir, exist_ok=True)
    readme_path = os.path.join(specs, "README.md")
    readme = read(readme_path)
    date = a.get("date") or datetime.date.today().isoformat()
    inputs = {scen_path: sha(scen)}
    if readme is not None:
        inputs[readme_path] = sha(readme)
    else:
        warn.append(f"no {readme_path} — the registry rows are not bumped")
    vpath = os.path.join(work, "verify.md")
    inputs[vpath] = sha(read(vpath)) if read(vpath) is not None else "absent"   # provenance depends on it
    ids_state = "list:" + a["ids"] if (a.get("ids") or "").startswith("list:") else ("verify" if a.get("ids") == "verify" else e2e_head(key))
    outputs, diffs, summary = {}, [], []
    tot = {"added": 0, "modified": 0, "removed": 0}
    for cap in caps:
        if not any(cap["sections"].values()):
            summary.append(f"🟤 {cap['name']} — the delta holds no ADDED/MODIFIED/REMOVED, nothing to fold")
            continue
        path = os.path.join(specs, cap["name"], "spec.md")
        cur = read(path)
        if cur is None and not cap["new"]:
            warn.append(f"{cap['name']}: no living spec yet — created from the skeleton, though the delta does not say _new_")
        inputs[path] = sha(cur) if cur is not None else "absent"
        new, c = fold(key, cap, cur, rows, shipped, warn, a.get("resync", False))
        cand = os.path.join(out_dir, f"{cap['name']}.spec.md")
        with open(cand, "w", encoding="utf-8") as f:
            f.write(new)
        outputs[path] = cand
        rel = os.path.relpath(path, WS)
        diffs.append("".join(difflib.unified_diff((cur or "").splitlines(True), new.splitlines(True),
                                                  "a/" + rel, "b/" + rel, n=2)))
        for k in tot:
            tot[k] += c[k]
        summary.append(f"🟢 {cap['name']} — {'new · ' if cur is None else ''}+{c['added']} ~{c['modified']} -{c['removed']} · "
                       f"requirements {c['before']} → {c['after']} · {rel}")
        if readme is not None:
            readme = bump_registry(readme, cap["name"], c["after"], key, date)
    if readme is not None and outputs:
        cand = os.path.join(out_dir, "README.md")
        with open(cand, "w", encoding="utf-8") as f:
            f.write(readme)
        outputs[readme_path] = cand
        # the registry rows apply writes are part of what the gate approves — so they are in diff.md too
        rel = os.path.relpath(readme_path, WS)
        diffs.append("".join(difflib.unified_diff(read(readme_path).splitlines(True), readme.splitlines(True),
                                                  "a/" + rel, "b/" + rel, n=0)))
    with open(os.path.join(out_dir, "diff.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(d for d in diffs if d))
    with open(os.path.join(out_dir, "plan.json"), "w", encoding="utf-8") as f:
        json.dump({"key": key, "inputs": inputs, "outputs": outputs, "date": date, "ids_state": ids_state,
                   "ids_mode": a.get("ids") or "",
                   "candidates": {c: sha(read(c)) for c in outputs.values()}}, f, indent=1)
    for l in note + summary:
        print(l)
    for w in warn:
        print(f"🟠 {w}")
    print(f"diff: {os.path.join(out_dir, 'diff.md')} ({sum(d.count(chr(10)) for d in diffs)} lines)")
    n = len(outputs) - (1 if readme_path in outputs else 0)
    verdict = f"{n} capabilit{'y' if n == 1 else 'ies'} · +{tot['added']} ~{tot['modified']} -{tot['removed']}"
    if n == 0:
        print(f"NEEDS-DECISION (nothing to fold) — no capability section of {os.path.basename(scen_path)} holds an ADDED/MODIFIED/REMOVED requirement")
    elif warn:
        print(f"NEEDS-DECISION ({len(warn)} warning(s)) — {verdict}; read the warnings, then apply or fix the delta")
    else:
        print(f"READY: {verdict} — show diff.md at the gate, then `spec-sync.sh {key} apply`")


def apply(key, a):
    work = a.get("work") or os.path.join(CL, "work", key)
    pj = os.path.join(a.get("out") or os.path.join(work, "spec-sync"), "plan.json")
    p = read(pj)
    if p is None:
        raise Refused(f"no {pj} — run `spec-sync.sh {key} plan` and show its diff at the gate first")
    try:
        p = json.loads(p)
    except ValueError:
        raise Refused(f"{pj} is not a plan (corrupt JSON) — run plan again")
    for path, h in p["inputs"].items():
        cur = read(path)
        now = sha(cur) if cur is not None else "absent"
        if now != h:
            raise Refused(f"{os.path.relpath(path, WS)} changed since the plan — run plan again and re-show the diff")
    # the gate approved diff.md as planned: an edited candidate is not what was approved
    for cand, h in (p.get("candidates") or {}).items():
        body = read(cand)
        if body is None or sha(body) != h:
            raise Refused(f"{os.path.basename(cand)} changed after the plan — the gate approved the planned text; run plan again")
    mode = p.get("ids_mode") or ""
    if not mode.startswith("list:") and mode != "verify" and e2e_head(key) != p.get("ids_state"):
        raise Refused("the e2e branch moved since the plan (its test ids feed the provenance) — run plan again")
    # all or nothing: every file is staged next to its target first, then swapped in; a failure while
    # swapping restores the files already replaced, so a half-applied sync never stays behind
    staged, done = [], []
    try:
        for path, cand in p["outputs"].items():
            os.makedirs(os.path.dirname(path), exist_ok=True)
            tmp = path + ".spec-sync.tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                f.write(read(cand))
            staged.append((path, tmp, read(path)))
        for path, tmp, old in staged:
            os.replace(tmp, path)
            done.append((path, old))
    except Exception as e:  # noqa: BLE001
        for path, old in reversed(done):
            if old is None:
                os.remove(path)
            else:
                with open(path, "w", encoding="utf-8") as f:
                    f.write(old)
        for _, tmp, _ in staged:
            if os.path.exists(tmp):
                os.remove(tmp)
        raise Refused(f"apply failed ({e}) — every file was restored to its state before apply")
    for path, _ in done:
        print(f"🟢 wrote {os.path.relpath(path, WS)}")
    # the line that records this verdict is written here, on APPLIED only — never by the caller's next command (L-076)
    if not a.get("work") and os.path.isfile(os.path.join(work, "state.md")):
        iso = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
        r = subprocess.run(["bash", os.path.join(HERE, "..", "ticket", "state-log.sh"), key, "line", f"spec-sync done: {iso}"],
                           capture_output=True, text=True, timeout=30)
        print((r.stdout or r.stderr).strip().splitlines()[-1] if (r.stdout or r.stderr).strip() else f"state-log rc={r.returncode}")
    print(f"APPLIED: {len(done)} file(s) — `spec-sync done:` recorded in state.md")


def main(argv):
    if len(argv) < 2 or not re.fullmatch(KEY_RE, argv[0]) or argv[1] not in ("plan", "apply"):
        print(open(os.path.join(HERE, "spec-sync.sh"), encoding="utf-8").read().split("set -uo")[0].split("# Usage:")[-1].rstrip(), file=sys.stderr)
        print("ERROR: usage — spec-sync.sh <KEY> plan|apply [options]")
        return 1
    key, cmd, a, rest = argv[0], argv[1], {}, argv[2:]
    i = 0
    while i < len(rest):
        o = rest[i]
        if o == "--resync":
            a["resync"] = True
            i += 1
            continue
        if o in ("--scenarios", "--specs", "--work", "--out", "--ids", "--date") and i + 1 < len(rest):
            a[o[2:]] = rest[i + 1]
            i += 2
            continue
        print(f"ERROR: unknown option {o}")
        return 1
    try:
        (plan if cmd == "plan" else apply)(key, a)
    except Refused as e:
        print(f"REFUSED: {e}")
        return 2
    except Exception as e:  # noqa: BLE001 — a crash still ends in the script's verdict grammar
        print(f"ERROR: {type(e).__name__}: {e}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
