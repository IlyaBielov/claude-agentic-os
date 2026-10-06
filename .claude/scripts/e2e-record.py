#!/usr/bin/env python3
"""Run-history for the capability e2e suite.

Two jobs, both tiny:
  e2e-record.py <runs.json> <raw.json> <scope> <exit> <url>   # fold a finished run in
  e2e-record.py --line <runs.json> <capability>               # one status row for that capability
  e2e-record.py --lines <runs.json> <capability>...           # one row per capability, in order

The history exists for one reason: a local suite that nobody is forced to run must at
least be able to say how stale it is.
"""
from __future__ import annotations

import datetime as dt
import json
import sys


def load(path: str) -> dict:
    try:
        with open(path) as fh:
            return json.load(fh)
    except Exception:
        return {}


def capability_of(file_path: str, fallback: str) -> str:
    # Playwright reports files relative to testDir: "<capability>/<name>.spec.ts".
    head = (file_path or "").split("/")[0]
    return head or fallback


def fold(runs_file: str, raw_file: str, scope: str, code: str, url: str) -> None:
    raw = load(raw_file)
    stats: dict[str, dict] = {}

    def walk(suite: dict, cap: str) -> None:
        for spec in suite.get("specs", []):
            agg = stats.setdefault(cap, {"passed": 0, "failed": 0, "skipped": 0})
            for test in spec.get("tests", []):
                status = test.get("status", "skipped")
                key = "passed" if status == "expected" else "skipped" if status == "skipped" else "failed"
                agg[key] += 1
        for child in suite.get("suites", []):
            walk(child, cap)

    for root in raw.get("suites", []):
        walk(root, capability_of(root.get("file", ""), scope))

    if not stats:  # a run that never produced a report still records its attempt
        stats = {scope: {"passed": 0, "failed": 0, "skipped": 0}}

    db = load(runs_file)
    now = dt.datetime.now().astimezone().isoformat(timespec="seconds")
    for cap, agg in stats.items():
        if cap == "--all":
            continue
        db[cap] = {"at": now, "url": url, "exit": int(code), **agg}

    with open(runs_file, "w") as fh:
        json.dump(db, fh, indent=2, sort_keys=True)
        fh.write("\n")


def age(iso: str) -> str:
    try:
        then = dt.datetime.fromisoformat(iso)
    except Exception:
        return "?"
    delta = dt.datetime.now().astimezone() - then
    mins = int(delta.total_seconds() // 60)
    if mins < 60:
        return f"{mins}m ago"
    if mins < 60 * 24:
        return f"{mins // 60}h ago"
    return f"{mins // (60 * 24)}d ago"


def line(runs_file: str, cap: str, db: dict | None = None) -> None:
    rec = (load(runs_file) if db is None else db).get(cap)
    if not rec:
        print(f"{'never':<22} {'—'}")
        return
    verdict = "PASS" if rec.get("exit") == 0 else "FAIL"
    detail = f"{rec.get('passed', 0)} passed"
    if rec.get("failed"):
        detail += f", {rec['failed']} failed"
    if rec.get("skipped"):
        detail += f", {rec['skipped']} skipped"
    print(f"{age(rec.get('at', '')):<22} {verdict}  ({detail})")


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "--line":
        line(sys.argv[2], sys.argv[3])
    elif len(sys.argv) >= 2 and sys.argv[1] == "--lines":
        runs = load(sys.argv[2])
        for c in sys.argv[3:]:
            line(sys.argv[2], c, runs)
    else:
        fold(*sys.argv[1:6])
