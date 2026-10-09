#!/usr/bin/env python3
"""Run-history for the capability e2e suite.

  e2e-record.py fold <runs.json> <raw.json> <scope> <exit> <url> <grep> <key> <diff:0|1>
                                              # fold a finished run in; with diff=1 also print the
                                              # NEW-vs-KNOWN red verdict and exit 0 (no new red) / 1
  e2e-record.py status <runs.json>            # the `e2e.sh status` table
  e2e-record.py stale-reds <runs.json> [days] # capabilities red longer than <days> (7), one line each
  e2e-record.py has-results <raw.json>         # exit 0 when the run produced test results and no global
                                              # error (globalSetup, login): only such a run is cached
  e2e-record.py quarantine <runs.json> [days] [--json]
                                              # promoted tests red on 2+ trees for <days> (2) and green
                                              # nowhere since: the list `e2e.sh run` skips (JSON for the
                                              # fixture, else one line each)

The history exists because a local suite that nobody is forced to run must at least be able to say
how stale it is — and it must not lie about it:
  - a `--grep` run proves a subset, so it is kept as `partial` and never overwrites the capability's
    full verdict;
  - a run that produced no test result at all (env / setup failure) is ERROR, not FAIL;
  - every test keeps its own result per tree (`--key`, or `-` for none) plus `since` = the start of
    its current red streak, which is what makes "red for 29 days" and the ship-time diff possible;
  - entries whose capability dir or spec file is gone are dropped on every fold (no ghosts).

Quarantine (2026-10-09): a promoted test red on two or more trees for two days, and green on none of
them since, is broken for every ticket — usually shared stl-dev data drifted under it. Each verify
round paid an agent to re-prove it was "not ours" (ISTL-7691: 16 such reds a round), so it is skipped
outside the `--diff` gate, visibly, and that gate still runs it: a quarantined test that turns green
there leaves quarantine on its own. Only capability-named files qualify — a ticket-named
`<KEY>.spec.ts` is gated by the tree's base instead (`e2e.sh`), and its reds elsewhere were that.
"""
from __future__ import annotations

import datetime as dt
import importlib.util
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MAX_TREES = 8  # per-test results kept for this many trees (keys), newest first


def trace():
    spec = importlib.util.spec_from_file_location("e2e_trace", os.path.join(HERE, "e2e-trace.py"))
    mod = importlib.util.module_from_spec(spec)
    sys.modules["e2e_trace"] = mod  # dataclasses resolve their module through sys.modules
    spec.loader.exec_module(mod)  # type: ignore[union-attr]
    return mod


def load(path: str) -> dict:
    try:
        with open(path) as fh:
            return json.load(fh)
    except Exception:
        return {}


def now() -> str:
    return dt.datetime.now().astimezone().isoformat(timespec="seconds")


def parse_time(iso: str) -> dt.datetime | None:
    try:
        return dt.datetime.fromisoformat(iso)
    except Exception:
        return None


def age(iso: str) -> str:
    then = parse_time(iso)
    if not then:
        return "?"
    mins = int((dt.datetime.now().astimezone() - then).total_seconds() // 60)
    if mins < 60:
        return f"{mins}m"
    if mins < 60 * 24:
        return f"{mins // 60}h"
    return f"{mins // (60 * 24)}d"


# ---------------------------------------------------------------- raw report


def results(raw: dict) -> list[tuple[str, str, str]]:
    """(capability, test id, passed|failed|skipped) for every test in a Playwright JSON report."""
    out: list[tuple[str, str, str]] = []

    def walk(suite: dict, file: str, titles: list[str]) -> None:
        for spec in suite.get("specs", []):
            for test in spec.get("tests", []):
                status = test.get("status", "skipped")
                verdict = "passed" if status in ("expected", "flaky") else "skipped" if status == "skipped" else "failed"
                tid = f"{file}::{' › '.join(titles + [spec.get('title', '')])}"
                out.append((file.split("/")[0], tid, verdict))
        for child in suite.get("suites", []):
            walk(child, file, titles + [child.get("title", "")])

    for root in raw.get("suites", []):
        file = root.get("file", "") or root.get("title", "")
        walk(root, file, [])
    return out


# ---------------------------------------------------------------- fold


def latest_other(entry: dict, key: str) -> dict | None:
    # a skip (superseded, quarantined) says nothing about the test: the last real result stands
    others = [v for k, v in entry.items() if k != key and v.get("status") != "skipped"]
    return max(others, key=lambda v: v.get("at", ""), default=None)


def fold(runs_file: str, raw_file: str, scope: str, code: str, url: str, grep: str, key: str, diff: str) -> int:
    e2e_dir = os.path.dirname(runs_file)
    tree = key or "-"
    raw = load(raw_file)
    res = results(raw)
    db = load(runs_file)
    tests: dict = db.get("_tests", {})
    stamp = now()

    # --- the diff is judged against the history BEFORE this run is folded in
    new_red, known_red = [], []
    for cap, tid, verdict in res:
        if verdict != "failed":
            continue
        if ".pending.spec.ts::" in tid:
            new_red.append((tid, "the ticket's own pending test"))
            continue
        other = latest_other(tests.get(tid, {}), tree)
        if other and other.get("status") == "failed":
            known_red.append((tid, other))
        else:
            new_red.append((tid, "green elsewhere" if other else "never ran on another tree"))

    # --- per-test history
    for cap, tid, verdict in res:
        entry = tests.setdefault(tid, {})
        prev = entry.get(tree, {})
        if verdict == "skipped" and prev:
            continue  # keep the tree's last real result: a quarantine skip must not erase its red
        rec = {"status": verdict, "at": stamp, "key": key}
        if verdict == "failed":
            rec["since"] = prev.get("since", stamp) if prev.get("status") == "failed" else stamp
        entry[tree] = rec
        if len(entry) > MAX_TREES:
            for k, _ in sorted(entry.items(), key=lambda kv: kv[1].get("at", ""))[: len(entry) - MAX_TREES]:
                del entry[k]

    # --- per-capability verdict
    stats: dict[str, dict] = {}
    for cap, tid, verdict in res:
        agg = stats.setdefault(cap, {"passed": 0, "failed": 0, "skipped": 0})
        agg[verdict] += 1
    if not stats and scope != "--all":
        stats = {scope: {"passed": 0, "failed": 0, "skipped": 0}}
    for cap, agg in stats.items():
        # per capability, from its OWN tests: one red capability must not paint an --all run's others FAIL
        if agg["failed"]:
            verdict = "FAIL"
        elif int(code) != 0 and agg["passed"] + agg["failed"] == 0:
            verdict = "ERROR"
        else:
            verdict = "PASS"
        rec = {"at": stamp, "url": url, "exit": 0 if verdict == "PASS" else int(code) or 1, "verdict": verdict, "key": key, **agg}
        cur = db.get(cap, {})
        if grep:
            cur["partial"] = {**rec, "grep": grep}
            db[cap] = cur
        else:
            db[cap] = rec

    # --- no ghosts: drop what no longer exists on disk
    for cap in [c for c in db if not c.startswith("_")]:
        if not os.path.isdir(os.path.join(e2e_dir, cap)):
            del db[cap]
    for tid in list(tests):
        if not os.path.isfile(os.path.join(e2e_dir, tid.split("::")[0])):
            del tests[tid]
    db["_tests"] = tests

    with open(runs_file, "w") as fh:
        json.dump(db, fh, indent=2, sort_keys=True)
        fh.write("\n")

    if diff != "1":
        return int(code)
    if int(code) != 0 and not res:
        print("DIFF ERROR — the run produced no test results (environment / setup); nothing to compare")
        return 3
    print(f"DIFF new-red={len(new_red)} known-red={len(known_red)}")
    for tid, why in new_red:
        print(f"  🔴 NEW    {tid} — {why}")
    for tid, other in known_red:
        print(f"  🟠 KNOWN  {tid} — red on {other.get('key') or '-'} too, since {age(other.get('since', other.get('at', '')))} ago")
    return 1 if new_red else 0


# ---------------------------------------------------------------- views


def red_since(db: dict, cap: str) -> str | None:
    """Start of the oldest current red streak among the capability's tests (latest result per test)."""
    starts = []
    for tid, entry in db.get("_tests", {}).items():
        if not tid.startswith(cap + "/") or ".pending.spec.ts::" in tid:
            continue
        last = max(entry.values(), key=lambda v: v.get("at", ""), default=None)
        if last and last.get("status") == "failed":
            # the streak is as old as the oldest tree that is still red on it
            starts.append(min(v.get("since", v.get("at", "")) for v in entry.values() if v.get("status") == "failed"))
    return min(starts) if starts else None


def verdict_of(rec: dict) -> str:
    if rec.get("verdict"):
        return rec["verdict"]
    if rec.get("exit") == 0:
        return "PASS"
    return "ERROR" if rec.get("passed", 0) + rec.get("failed", 0) == 0 else "FAIL"


def describe(rec: dict) -> str:
    verdict = verdict_of(rec)
    detail = f"{rec.get('passed', 0)} passed"
    if rec.get("failed"):
        detail += f", {rec['failed']} failed"
    if rec.get("skipped"):
        detail += f", {rec['skipped']} skipped"
    on = f" @{rec['key']}" if rec.get("key") else ""
    return f"{verdict} ({detail}){on}"


def status(runs_file: str) -> int:
    t = trace()
    db = load(runs_file)
    caps = t.suite_caps()
    if not caps:
        print("no capability is covered yet — author the first one with /dev-e2e author")
        return 0
    print(f"{'CAPABILITY':<34} {'TESTS':>5} {'PEND':>4}  {'LAST FULL RUN':<14} RESULT")
    for cap in caps:
        promoted, pending = t.suite_files(cap)
        n = sum(len(t.parse_suite_file(f)) for f in promoted)
        p = sum(len(t.parse_suite_file(f)) for f in pending.values())
        rec = db.get(cap, {})
        line = f"{cap:<34} {n:>5} {p or '-':>4}  "
        if rec.get("at"):
            line += f"{age(rec['at']) + ' ago':<14} {describe(rec)}"
            since = red_since(db, cap)
            if verdict_of(rec) == "FAIL" and since:
                line += f" · red {age(since)}"
        else:
            line += f"{'never':<14} —"
        part = rec.get("partial")
        if part and part.get("at", "") > rec.get("at", ""):
            line += f"  · grep {age(part['at'])} ago: {describe(part)}"
        print(line)
    q = quarantined(db, 2)
    if q:
        print(f"quarantined: {len(q)} test(s) — skipped outside --diff; list: e2e.sh quarantine · heal: /dev-e2e heal <capability>")
    return 0


def stale_reds(runs_file: str, days: int) -> int:
    db = load(runs_file)
    cutoff = dt.datetime.now().astimezone() - dt.timedelta(days=days)
    for cap, rec in sorted(db.items()):
        if cap.startswith("_") or not os.path.isdir(os.path.join(os.path.dirname(runs_file), cap)):
            continue
        if verdict_of(rec) != "FAIL":
            continue
        since = red_since(db, cap) or rec.get("at", "")
        t = parse_time(since)
        if t and t < cutoff:
            print(f"{cap} red {age(since)} ({rec.get('failed', '?')} failed)")
    return 0


TICKET_FILE = re.compile(r"(?:^|/)[A-Z][A-Z0-9]*-\d+(?:-\d+)?\.spec\.ts$")


def quarantined(db: dict, days: int) -> list[tuple[str, int, str]]:
    """(test id, red trees, red since) of every promoted capability-file test that is quarantined."""
    cutoff = dt.datetime.now().astimezone() - dt.timedelta(days=days)
    out = []
    for tid, entry in db.get("_tests", {}).items():
        file = tid.split("::")[0]
        if ".pending.spec.ts" in file or TICKET_FILE.search(file):
            continue
        reds = [v for v in entry.values() if v.get("status") == "failed"]
        if len({v.get("key") or "-" for v in reds}) < 2:
            continue
        since = min(v.get("since", v.get("at", "")) for v in reds)
        t = parse_time(since)
        if t is None or t > cutoff:
            continue
        if any(v.get("status") == "passed" and (parse_time(v.get("at", "")) or cutoff) > t for v in entry.values()):
            continue
        out.append((tid, len(reds), since))
    return sorted(out)


def quarantine(runs_file: str, days: int, as_json: bool) -> int:
    rows = quarantined(load(runs_file), days)
    if as_json:
        print(json.dumps([{"file": tid.split("::")[0], "title": tid.split("::", 1)[1], "trees": n, "since": since}
                          for tid, n, since in rows]))
        return 0
    for tid, n, since in rows:
        print(f"  🟤 {tid} — red on {n} trees, since {age(since)} ago")
    return 0


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "fold" and len(a) == 9:
        sys.exit(fold(*a[1:9]))
    if a and a[0] == "status" and len(a) == 2:
        sys.exit(status(a[1]))
    if a and a[0] == "stale-reds" and len(a) in (2, 3):
        sys.exit(stale_reds(a[1], int(a[2]) if len(a) == 3 else 7))
    if a and a[0] == "has-results" and len(a) == 2:
        raw = load(a[1])
        sys.exit(0 if results(raw) and not raw.get("errors") else 1)
    if a and a[0] == "quarantine" and 2 <= len(a) <= 4:
        rest = [x for x in a[2:] if x != "--json"]
        sys.exit(quarantine(a[1], int(rest[0]) if rest else 2, "--json" in a))
    print(__doc__, file=sys.stderr)
    sys.exit(2)
