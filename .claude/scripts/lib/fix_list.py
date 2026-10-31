#!/usr/bin/env python3
"""fix_list.py — fix-list.md rounds written from structured results, never by the main loop (os-rebuild 3.3).

CLI: scripts/check/fix-list.sh (the why and the usage live in its header). Modes:
  failed <work-dir>                       the last verify.md round's FAILED rows as fix items (stdout)
  round  <work-dir> --from review|check|push [--review <json>] [--verify]
                                          append `## round N — from <src> · <ISO>` with one item per 🔴 / ⚠
                                          unverified blocking finding of the review result (failing input
                                          under it) and, with --verify, one per FAILED verify row
  add    <work-dir> <line>                one more item (`- AC<n> · …`) in the open (last) round
  sub    <work-dir> <line>                one sub-line (`  - …`) under the last item of the open round
  micro-check <work-dir> --review <json>  MICRO_ROUNDS=1 (os-rebuild 5.1): may these findings go as a micro fix — not a
                                          round? READY: micro <n> · <k> item(s) · SKIP: round — <why>   (read-only)
  micro-check <work-dir> --replay         the same rule over every archived `## round … from review` (a dry check)
  micro  <work-dir> --review <json>       append `## micro <n> — from review · <ISO>` (refused when micro-check says SKIP);
                                          prints the items, then WROTE: … — a micro fix is never a `## round`
  micro-close <work-dir> <n> <verdict>    `closed: micro <n> · <ISO> · <verdict>` under that (last) micro section
A micro fix (rules: skills/dev-review/procedure.md § Micro rounds): every item a confirmed / unverified blocking finding
anchored at `file:line`, none a spec (`.spec.ts`, `🔴 red:`), a FAILED row or a new test (`red-spec:`, «unit spec»), none
of the `requirements` dimension (a criterion missing is no small fix), 1–5 items, no FAILED row in verify.md's last
round, and fewer than MICRO_CAP (3) `## micro` sections since the last `## round` — the 4th is a normal round.
Item shape (rules/flow-phase-report.md § 4): `- AC<n> · <severity> <file:line> — <what> — fix: <how>`; a FAILED
row `- AC<n> · 🔴 FAILED «<row>» — <observed vs expected>` with its `repro:` / `expect:` lines verbatim.
The criterion of a finding is the spec-map row whose `Files` cell covers its file (else `own`); of a row,
the map row with that very title.
"""
import fnmatch
import json
import re
import sys
from datetime import datetime
from pathlib import Path

AC_RE = re.compile(r"\bAC(\d+)\b")


def map_rows(work: Path):
    """[(title, ac or None, files[])] from scenarios.md's spec-map table (header starts `| Requirement`)."""
    p = work / "scenarios.md"
    if not p.exists():
        return []
    rows, cols = [], None
    for line in p.read_text(encoding="utf-8").splitlines():
        if not line.startswith("|"):
            cols = None if not line.strip() else cols
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if cells and cells[0].startswith("Requirement"):
            cols = [c.lower() for c in cells]
            continue
        if cols is None or set(line) <= set("|-: "):
            continue
        get = lambda name: cells[cols.index(name)] if name in cols and cols.index(name) < len(cells) else ""
        m = AC_RE.search(get("ac"))
        files = re.findall(r"`([^`]+)`", get("files"))
        rows.append((cells[0], f"AC{m.group(1)}" if m else None, files))
    return rows


def ac_of_file(rows, path: str) -> str:
    path = path.lstrip("./")
    for _, ac, files in rows:
        for f in files:
            f = f.lstrip("./")
            if ac and (f == path or fnmatch.fnmatch(path, f) or (f.endswith("/**") and path.startswith(f[:-2]))):
                return ac
    return "own"


def ac_of_title(rows, title: str) -> str:
    for t, ac, _ in rows:
        if t == title and ac:
            return ac
    return "own"


def last_round(text: str, head: str):
    """the text of the last `## round` section of a ledger file."""
    parts = re.split(r"(?m)^(?=## round )", text)
    return parts[-1] if len(parts) > 1 else ""


def failed_items(work: Path):
    v = work / "verify.md"
    if not v.exists():
        return []
    rows = map_rows(work)
    out, cur = [], None
    for line in last_round(v.read_text(encoding="utf-8"), "verify").splitlines():
        m = re.match(r"^- \[[ x]\] (.+?) — FAILED: (.*)$", line)
        if m:
            cur = [f"- {ac_of_title(rows, m.group(1))} · 🔴 FAILED «{m.group(1)}» — {m.group(2)}"]
            out.append(cur)
            continue
        # the row's `repro:` / `expect:` sub-lines verbatim (they often share one line: kept as one)
        if cur is not None and re.match(r"^  (repro|expect):", line):
            cur.append("  - " + line.strip())
            continue
        if not line.startswith("  "):
            cur = None
    return ["\n".join(item) for item in out]


def finding_items(review_json: Path, rows):
    r = json.loads(review_json.read_text(encoding="utf-8"))
    r = r.get("full", r)   # a workflow's fallback return carries the whole result under `full`
    items = []
    for f in r.get("findings", []):
        blocking = f.get("severity") == "blocking"
        confirmed = bool(f.get("verdict")) and f["verdict"].get("isReal", True)
        unverified = f.get("verdict") is None and blocking
        if not blocking or not (confirmed or unverified):
            continue
        loc = f"{f.get('file', '?')}{':' + str(int(f['line'])) if f.get('line') else ''}"
        sev = "🔴" if confirmed else "⚠ unverified"
        line = f"- {ac_of_file(rows, f.get('file', ''))} · {sev} `{loc}` — {f.get('summary', '').strip()}"
        if f.get("suggestedFix"):
            line += f" — fix: {f['suggestedFix'].strip()}"
        if f.get("failingInput"):
            line += f"\n  - failing-input `{loc}`: {f['failingInput'].strip()}"
        items.append(line)
    return items


MICRO_CAP = 3
MICRO_MAX_ITEMS = 5
ANCHOR = re.compile(r"[\w./@-]+\.(?:ts|html|scss|css|js|mjs|json|svg|sh|py):\d+")
ASKS_SPEC = re.compile(r"^\s+- red-spec:|\bunit[- ]spec\s*:\s*(?!n/?a\b|none\b|no\b|not\b)\S|\b(?:add|write|with|needs?|plus)\s+(?:a\s+)?(?:new\s+)?unit[- ]spec\b", re.I | re.M)


def micro_count(text: str) -> int:
    """`## micro` sections since the last `## round` (the whole file when there is none)."""
    at = [m.start() for m in re.finditer(r"(?m)^## round ", text)]
    return len(re.findall(r"(?m)^## micro ", text[at[-1]:] if at else text))


def item_why_not(item: str, dims=()) -> str:
    """'' when one fix item may ride in a micro fix, else why not."""
    first = item.split("\n")[0]
    if "FAILED «" in first:
        return "a FAILED verify row"
    if "· 🔴 red:" in first or re.search(r"\.spec\.ts\b", first):
        return "a spec item — the spec-author's, never a micro implementer's"
    if not ANCHOR.search(first):
        return "no file:line anchor"
    if ASKS_SPEC.search(item):
        return "asks a new test (red-spec / unit spec) — Red runs only in a round"
    if "requirements" in dims:
        return "a requirements finding — a criterion is not built"
    return ""


def micro_check(items, dims_of, failed_rows: int, count: int):
    """(ok, why) for a set of items."""
    if count >= MICRO_CAP:
        return False, f"micro cap: {count} micro fix(es) since the last round — a normal round"
    if failed_rows:
        return False, f"{failed_rows} FAILED verify row(s) — a contract miss, a normal round"
    if not items:
        return False, "no blocking finding to fix"
    if len(items) > MICRO_MAX_ITEMS:
        return False, f"{len(items)} items > {MICRO_MAX_ITEMS}"
    for it, dims in zip(items, dims_of):
        why = item_why_not(it, dims)
        if why:
            return False, f"«{it.split(chr(10))[0][:70]}» — {why}"
    return True, ""


def review_items(review_json: Path, rows):
    """(items, dims per item) — finding_items plus each finding's dimension(s)."""
    r = json.loads(review_json.read_text(encoding="utf-8"))
    r = r.get("full", r)
    dims = []
    for f in r.get("findings", []):
        blocking = f.get("severity") == "blocking"
        confirmed = bool(f.get("verdict")) and f["verdict"].get("isReal", True)
        if blocking and (confirmed or f.get("verdict") is None):
            dims.append(tuple(f.get("dimensions") or [f.get("dimension") or ""]))
    return finding_items(review_json, rows), dims


def write_round(work: Path, src: str, items):
    p = work / "fix-list.md"
    text = p.read_text(encoding="utf-8") if p.exists() else ""
    n = len(re.findall(r"(?m)^## round ", text)) + 1
    head = f"## round {n} — from {src} · {datetime.now().astimezone().isoformat(timespec='seconds')}"
    block = head + "\n" + "".join(i + "\n" for i in items)
    sep = "" if not text else ("\n" if text.endswith("\n") else "\n\n")
    p.write_text(text + sep + block, encoding="utf-8")
    return n


def open_round(work: Path):
    p = work / "fix-list.md"
    text = p.read_text(encoding="utf-8") if p.exists() else ""
    tail = last_round(text, "fix")
    if not tail or re.search(r"(?m)^closed: ", tail):
        return None, None
    return p, text


def main(argv):
    if len(argv) < 2:
        print("ERROR: usage: fix_list.py failed|round|add|sub <work-dir> …")
        return 2
    mode, work = argv[0], Path(argv[1])
    if mode == "failed":
        for it in failed_items(work):
            print(it)
        return 0
    if mode == "round":
        src, rj, with_verify = "review", None, False
        a = argv[2:]
        while a:
            if a[0] == "--from" and len(a) > 1:
                src, a = a[1], a[2:]
            elif a[0] == "--review" and len(a) > 1:
                rj, a = Path(a[1]), a[2:]
            elif a[0] == "--verify":
                with_verify, a = True, a[1:]
            else:
                print(f"ERROR: unknown argument {a[0]}")
                return 2
        rows = map_rows(work)
        items = (finding_items(rj, rows) if rj else []) + (failed_items(work) if with_verify else [])
        # the ticket's order: by criterion number, `own` last; stable inside one criterion
        key = lambda it: (int(m.group(1)) if (m := re.match(r"- AC(\d+)", it)) else 10**6)
        items.sort(key=key)
        n = write_round(work, src, items)
        print(f"WROTE: fix-list.md round {n} — from {src} · {len(items)} item(s)")
        return 0
    if mode in ("micro-check", "micro"):
        a = argv[2:]
        p = work / "fix-list.md"
        text = p.read_text(encoding="utf-8") if p.exists() else ""
        if mode == "micro-check" and a[:1] == ["--replay"]:
            # every archived review round, judged as if it were a micro candidate (failed rows: its FAILED items)
            rounds = [x for x in re.split(r"(?m)^(?=## round )", text) if x.startswith("## round ") and "from review" in x.split("\n")[0]]
            ok_n = 0
            for x in rounds:
                body = re.split(r"(?m)^closed: ", x)[0]
                items = ["\n".join(b.rstrip("\n").splitlines()) for b in re.split(r"(?m)^(?=- )", body) if b.startswith("- ")]
                failed = sum(1 for i in items if "FAILED «" in i.split("\n")[0])
                fixes = [i for i in items if "FAILED «" not in i.split("\n")[0]]
                ok, why = micro_check(fixes, [()] * len(fixes), failed, 0)
                ok_n += ok
                print(f"- {x.split(chr(10))[0][:60]} · {len(items)} item(s) — {'micro' if ok else 'round: ' + why}")
            print(f"READY: replay — {ok_n} of {len(rounds)} review round(s) would have been a micro fix")
            return 0
        if a[:1] != ["--review"] or len(a) < 2 or not Path(a[1]).exists():
            print(f"ERROR: {mode} needs --review <existing review result json>")
            return 2
        rows = map_rows(work)
        items, dims = review_items(Path(a[1]), rows)
        failed = len(failed_items(work))
        count = micro_count(text)
        ok, why = micro_check(items, dims, failed, count)
        n = len(re.findall(r"(?m)^## micro ", text)) + 1
        if mode == "micro-check":
            for it in items:
                print(it)
            print(f"READY: micro {n} · {len(items)} item(s) · {count + 1} of {MICRO_CAP} since the last round" if ok else f"SKIP: round — {why}")
            return 0
        if not ok:
            print(f"REFUSED: not a micro fix — {why}")
            return 2
        head = f"## micro {n} — from review · {datetime.now().astimezone().isoformat(timespec='seconds')}"
        sep = "" if not text else ("\n" if text.endswith("\n") else "\n\n")
        p.write_text(text + sep + head + "\n" + "".join(i + "\n" for i in items), encoding="utf-8")
        for it in items:
            print(it)
        print(f"WROTE: fix-list.md micro {n} — {len(items)} item(s)")
        return 0
    if mode == "micro-close":
        if len(argv) < 4:
            print("ERROR: micro-close <n> <verdict>")
            return 2
        p = work / "fix-list.md"
        text = p.read_text(encoding="utf-8") if p.exists() else ""
        tail = re.split(r"(?m)^(?=## )", text)[-1] if text else ""
        if not re.match(rf"## micro {re.escape(argv[2])} ", tail):
            print(f"REFUSED: the last section of fix-list.md is not micro {argv[2]}")
            return 2
        if re.search(r"(?m)^closed: ", tail):
            print(f"REFUSED: micro {argv[2]} is already closed")
            return 2
        p.write_text(text + ("" if text.endswith("\n") else "\n") + f"closed: micro {argv[2]} · {datetime.now().astimezone().isoformat(timespec='seconds')} · {' '.join(argv[3:])}\n", encoding="utf-8")
        print(f"WROTE: fix-list.md — micro {argv[2]} closed")
        return 0
    if mode in ("add", "sub"):
        if len(argv) < 3 or not argv[2].strip():
            print(f"ERROR: {mode} needs a line")
            return 2
        p, text = open_round(work)
        if p is None:
            print("REFUSED: no open fix-list round (none yet, or the last one is closed)")
            return 2
        line = argv[2].rstrip()
        if mode == "add" and not line.startswith("- "):
            line = "- " + line
        if mode == "sub" and not line.startswith("  - "):
            line = "  - " + line.lstrip("- ").strip()
        p.write_text(text + ("" if text.endswith("\n") else "\n") + line + "\n", encoding="utf-8")
        print(f"WROTE: fix-list.md — {mode} {line.strip()[:80]}")
        return 0
    print(f"ERROR: unknown mode {mode}")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
