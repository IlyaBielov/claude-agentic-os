#!/usr/bin/env python3
"""e2e-results.py <results.json> <fe tree> <ledger.tsv> [<e2e worktree> <e2e tree>] — one line per test of a Playwright JSON report.

The proof an e2e ★ ran green is this ledger, written by e2e.sh after every real run, never by an agent:
`<test id>\t<passed|failed|flaky|skipped>\t<FE tree id>\t<ISO>\t<spec file>\t<e2e code id>` (the test code that ran:
a test rewritten after its green run proves nothing). The e2e code id is per SPEC FILE — the shared support code
plus that test's own spec, hashed by `e2e.sh code-id` (e2e_code_id, the one implementation) from <e2e tree>, the
tree e2e.sh wrote at the run's start; another test's spec edited later never voids it (L-036). Lines written before
2026-10-20 carry the whole-repo id and match no per-spec id. ac-status.sh --ship accepts a
verify row's `PASS (e2e: <id>)` only when a `passed` / `flaky` line of that id stands on code the ★'s files
have not moved from. The id is the title's first token (`UI-<DOMAIN>-<GROUP>-<NN>`, the e2e repo's grammar);
a test without one is skipped. A missing or unreadable report writes nothing (exit 0: never fails a run).
"""
import datetime
import json
import os
import re
import subprocess
import sys

E2E_SH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "e2e", "e2e.sh")

ID = re.compile(r"^((?:UI|API|INT)-[A-Z0-9_]+(?:-[A-Z0-9_]+)*-\d+[a-z]?)\b")


def walk(suite, out):
    for s in suite.get("suites") or []:
        walk(s, out)
    for spec in suite.get("specs") or []:
        m = ID.match((spec.get("title") or "").strip())
        if not m:
            continue
        tests = spec.get("tests") or []
        states = [t.get("status") for t in tests]
        # a run cut short (the caller's timeout → SIGINT, Playwright's interrupt) proves nothing either way:
        # a test whose results are all `interrupted`, or none, did not run → skipped, never failed (L-111)
        ran = [r for t in tests for r in (t.get("results") or []) if r.get("status") != "interrupted"]
        if not states or not ran or all(s == "skipped" for s in states):
            st = "skipped"
        elif any(s == "unexpected" for s in states) or any(t.get("expectedStatus", "passed") != "passed"
                                                            for t in tests if t.get("status") != "skipped"):
            st = "failed"   # `test.fail()` reports a failure as «expected»: it proves the OPPOSITE of the criterion
        elif any(s == "flaky" for s in states):
            st = "flaky"
        else:
            st = "passed"
        out.append((m.group(1), st, spec.get("file") or ""))


RANK = {"failed": 3, "flaky": 2, "passed": 1, "skipped": 0}   # a skipped variant never hides the ones that ran


def merged(rows):
    """One line per id per run: a parametrised test writes one title per variant under the same id —
    any red variant makes the id red (a green sibling never hides it)."""
    by = {}
    for i, st, spec in rows:
        if i not in by or RANK[st] > RANK[by[i][0]]:
            by[i] = (st, spec)
    return [(i, st, spec) for i, (st, spec) in by.items()]


def code_ids(wt, tree, specs):
    """{spec file: its e2e code id} from e2e.sh code-id — never a second copy of the hash; {} on any failure."""
    if not wt or not specs:
        return {}
    try:
        out = subprocess.run(["bash", E2E_SH, "code-id", wt, "--tree", tree, *specs],
                             capture_output=True, text=True, timeout=60, check=True).stdout
    except (OSError, subprocess.SubprocessError):
        return {}
    return dict(reversed(l.split("\t", 1)) for l in out.splitlines() if "\t" in l)


def main(argv):
    if len(argv) not in (4, 6):
        print("usage: e2e-results.py <results.json> <fe tree> <ledger.tsv> [<e2e worktree> <e2e tree>]", file=sys.stderr)
        return 2
    try:
        with open(argv[1], encoding="utf-8") as f:
            rep = json.load(f)
    except (OSError, ValueError):
        return 0
    rows = []
    for s in rep.get("suites") or []:
        walk(s, rows)
    rows = merged(rows)
    if not rows or not re.fullmatch(r"[0-9a-f]{40}", argv[2]):
        return 0
    at = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
    ids = code_ids(argv[4], argv[5], sorted({spec for _, _, spec in rows if spec})) if len(argv) == 6 else {}
    with open(argv[3], "a", encoding="utf-8") as f:
        for i, st, spec in rows:
            f.write(f"{i}\t{st}\t{argv[2]}\t{at}\t{spec}\t{ids.get(spec, '')}\n")
    print(f"  e2e-runs: {len(rows)} test(s) recorded ({sum(1 for r in rows if r[1] in ('passed', 'flaky'))} green)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
