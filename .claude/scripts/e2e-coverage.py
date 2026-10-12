#!/usr/bin/env python3
"""e2e-coverage.py — which living-spec requirements are proven by a browser test, and where that test lives.

Since 2026-10-12 a ticket's durable tests live in the company e2e repo (rules/e2e-repo.md) and the living
spec links them by TEST ID: `_Provenance:_ <KEY> · `UI-<DOMAIN>-<GROUP>-<NN>` · e2e` (/dev-spec-sync step 4b).
This reads both sides and says, per capability, where each cited id actually is:

  on main   — the id is a tag in the e2e repo's origin/main (merged by QA, runs in their stage CI)
  in review — not on main yet, but on the ticket's e2e branch (origin/*<KEY>*) or in its e2e worktree:
              the PR waits for the feature to reach stage — expected, not a gap
  missing   — cited in spec.md, found nowhere: a renamed / retired id, or a branch deleted unmerged

The frozen `.claude/e2e/<capability>/` suite (not ported, user 2026-10-12) is still counted, by NAME, through
e2e-trace.py — its tests stay valid history until a ticket replaces them.

  e2e-coverage.py                 the per-capability table
  e2e-coverage.py --cap <cap>     the per-requirement detail

Read-only. Reads origin/main as of the last fetch (`e2e.sh setup` fetches) — never the main checkout's files,
so a stale or busy checkout cannot skew it. No network.
"""
from __future__ import annotations

import importlib.util
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.realpath(os.path.join(HERE, "..", ".."))
E2E_REPO = os.environ.get("ISTL_E2E_REPO") or os.path.join(ROOT, "e2e-tests")

_spec = importlib.util.spec_from_file_location("e2e_trace", os.path.join(HERE, "e2e-trace.py"))
trace = importlib.util.module_from_spec(_spec)
sys.modules["e2e_trace"] = trace  # its @dataclass looks itself up there
_spec.loader.exec_module(trace)  # parse_spec, suite_files, covered, BACKLOG_RE — one parser for prose

ID_RE = re.compile(r"\b((?:UI|API)-[A-Z0-9]+-[A-Z0-9]+-\d+)\b")
KEY_RE = re.compile(r"(?<![\w-])([A-Z][A-Z0-9]+-\d+)\b")   # not the tail of a test id (FLOW-01)


def git(*args: str) -> str:
    try:
        return subprocess.run(["git", "-C", E2E_REPO, *args], capture_output=True, text=True, timeout=60).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def ids_in(ref: str) -> set[str]:
    out = git("grep", "-h", "-ohE", r"@(UI|API)-[A-Z0-9]+-[A-Z0-9]+-[0-9]+", ref, "--", "tests")
    return {line.lstrip("@").strip() for line in out.splitlines() if line.strip()}


def worktree_ids(key: str) -> set[str]:
    """Ids in the ticket's e2e worktree, uncommitted files included (nothing is committed before /dev-push)."""
    tests = os.path.join(E2E_REPO, ".worktrees", key, "tests")
    found: set[str] = set()
    for dirpath, _, files in os.walk(tests):
        for f in files:
            if f.endswith(".spec.ts"):
                try:
                    text = open(os.path.join(dirpath, f), encoding="utf-8", errors="replace").read()
                except OSError:
                    continue
                found |= {m.group(1) for m in re.finditer(r"@((?:UI|API)-[A-Z0-9]+-[A-Z0-9]+-\d+)\b", text)}
    return found


class Index:
    def __init__(self) -> None:
        self.main = ids_in("origin/main")
        self.remote = [r.strip() for r in git("for-each-ref", "--format=%(refname:short)", "refs/remotes/origin").splitlines()]
        self._review: dict[str, set[str]] = {}

    def review(self, key: str) -> set[str]:
        if key not in self._review:
            found = worktree_ids(key)
            for ref in self.remote:
                if re.search(rf"(?<![\w-]){re.escape(key)}(?!\d)", ref) and ref != "origin/main":
                    found |= ids_in(ref)
            self._review[key] = found
        return self._review[key]

    def status(self, test_id: str, keys: list[str]) -> str:
        if test_id in self.main:
            return "main"
        if any(test_id in self.review(k) for k in keys):
            return "review"
        return "missing"


def cited(provenance: str) -> tuple[list[str], list[str]]:
    return ID_RE.findall(provenance), KEY_RE.findall(provenance)


def capability_rows(idx: Index, cap: str) -> dict:
    reqs = trace.parse_spec(os.path.join(trace.SPECS, cap, "spec.md"))
    promoted, _ = trace.suite_files(cap)
    legacy_hit, _ = trace.covered(reqs, [t for f in promoted for t in trace.parse_suite_file(f)])
    row = dict(reqs=len(reqs), scen=sum(len(r.scenarios) for r in reqs.values()), main=0, review=0,
               missing=0, legacy=len(legacy_hit), todo=0, detail=[])
    legacy_reqs = {r for r, _ in legacy_hit}
    for r in reqs.values():
        ids, keys = cited(r.provenance)
        states = [(i, idx.status(i, keys)) for i in ids]
        for _, s in states:
            row[s] += 1
        if trace.BACKLOG_RE.search(r.provenance) and not ids and r.name not in legacy_reqs:
            row["todo"] += 1
        n_legacy = sum(1 for s in r.scenarios if (r.name, s) in legacy_hit)
        row["detail"].append((r, states, n_legacy))
    return row


def table(idx: Index) -> int:
    caps = trace.spec_caps()
    print(f"{'CAPABILITY':<34} {'REQS':>4} {'SCEN':>5} {'ON MAIN':>7} {'REVIEW':>6} {'MISSING':>7} {'LEGACY':>6} {'E2E-TODO':>8}")
    tot = dict(reqs=0, scen=0, main=0, review=0, missing=0, legacy=0, todo=0)
    rows = []
    for cap in caps:
        row = capability_rows(idx, cap)
        rows.append((cap, row))
        for k in tot:
            tot[k] += row[k]
    for cap, r in sorted(rows, key=lambda x: (-(x[1]["main"] + x[1]["review"]), -x[1]["legacy"], -x[1]["reqs"])):
        cell = lambda v: v or "-"
        print(f"{cap:<34} {r['reqs']:>4} {r['scen']:>5} {cell(r['main']):>7} {cell(r['review']):>6} "
              f"{cell(r['missing']):>7} {cell(r['legacy']):>6} {cell(r['todo']):>8}")
    print()
    print(f"Living specs: {len(caps)} capabilities · {tot['reqs']} requirements · {tot['scen']} scenarios")
    print(f"Company e2e ids cited: {tot['main']} on main · {tot['review']} in review · {tot['missing']} missing"
          f"  ({len(idx.main)} ids on {E2E_REPO.rsplit('/', 1)[-1]} origin/main)")
    print(f"Frozen .claude/e2e suite: {tot['legacy']} scenario(s) matched by name · routed e2e, no test yet: {tot['todo']}")
    if tot["missing"]:
        print(f"⚠ {tot['missing']} cited id(s) exist nowhere — `--cap <cap>` names them (renamed or retired there, or the branch was dropped).")
    return 0


def detail(idx: Index, cap: str) -> int:
    if cap not in trace.spec_caps():
        print(f"no living spec '{cap}'", file=sys.stderr)
        return 2
    row = capability_rows(idx, cap)
    print(f"# {cap} — requirement → test")
    bare = 0
    mark = {"main": "🟢", "review": "🔵", "missing": "🔴"}
    for r, states, n_legacy in row["detail"]:
        if not states and not n_legacy and not trace.BACKLOG_RE.search(r.provenance):
            bare += 1
            continue
        print(f"{r.name}")
        for i, s in states:
            print(f"    {mark[s]} {i} — {'on main' if s == 'main' else 'in review (ticket branch)' if s == 'review' else 'MISSING in the e2e repo'}")
        if n_legacy:
            print(f"    🟤 frozen suite — {n_legacy}/{len(r.scenarios)} scenario(s) by name")
        if not states and not n_legacy:
            print("    🟠 routed e2e, no test yet")
    if bare:
        print(f"· {bare} more requirement(s) with no e2e claim (unit / verify-only / never routed)")
    print("\nLegend: 🟢 on main · 🔵 in review · 🔴 cited but missing · 🟤 frozen legacy suite · 🟠 e2e-todo")
    return 0


def main(argv: list[str]) -> int:
    if argv and argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if not os.path.isdir(os.path.join(E2E_REPO, ".git")) and not os.path.isfile(os.path.join(E2E_REPO, ".git")):
        print(f"no e2e repo at {E2E_REPO} — the company ids cannot be resolved (rules/e2e-repo.md § Layout)", file=sys.stderr)
        return 3
    idx = Index()
    if len(argv) >= 2 and argv[0] == "--cap":
        return detail(idx, argv[1])
    return table(idx)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
