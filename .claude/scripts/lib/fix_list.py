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
