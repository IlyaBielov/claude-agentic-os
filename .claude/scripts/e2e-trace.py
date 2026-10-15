#!/usr/bin/env python3
"""e2e-trace.py — the ONE place that links the living spec to the capability e2e suite.

The `.claude/e2e/` suite was removed 2026-10-15 (durable tests live in the company e2e repo,
rules/e2e-repo.md): only the living-spec parser below is still used, by e2e-coverage.py. The suite
modes (coverage · check · promote · counts) now find no suite and report empty.

Prose truth lives in .claude/specs/<capability>/spec.md (`### Requirement:` / `#### Scenario:`).
Executable truth lives in .claude/e2e/<capability>/*.spec.ts, where a top-level
`test.describe('Requirement: <name>')` holds `test('Scenario: <name>')` — the names ARE the link.
This script reads both sides and answers every traceability question by NAME, never by "a folder
exists":

  e2e-trace.py coverage [--cap C]        per capability: requirements · scenarios · scenarios with a
                                         test · e2e backlog · orphan tests · pending tests
                                         (--cap C: the per-requirement detail, for the planner)
  e2e-trace.py delta <KEY> [--sections ADDED,MODIFIED,REMOVED]
                                         requirement names of the ticket's scenarios.md delta, one per line
  e2e-trace.py check <KEY>               pending tests vs the ticket's delta + its verify·e2e rows:
                                         every pending test must name a delta requirement/scenario
                                         (exit 1 on a mismatch); lists e2e-routed rows still unauthored
  e2e-trace.py promote <KEY> [--apply]   fold the ticket's pending tests into the suite, the same way
                                         /dev-spec-sync folds the delta into spec.md: describes named by
                                         a MODIFIED/REMOVED requirement are cut from the promoted files,
                                         `<cap>/<KEY>.pending.spec.ts` becomes `<cap>/<KEY>.spec.ts`, a
                                         promoted file left with no test is deleted. Dry run by default;
                                         prints the provenance route per e2e-routed scenario.
  e2e-trace.py counts                    `<cap> <tests> <pending>` per suite dir, for scripts

Pending = a test authored inside a ticket, before its PR is merged: `<cap>/<KEY>.pending.spec.ts`.
It runs only under `e2e.sh run --key <KEY>`, so a test of unmerged work is never red on another
branch, and it enters the suite only at /dev-spec-sync — the moment the delta enters spec.md.

Structural contract the cut relies on (prettier keeps it): a requirement's describe starts at
column 0 (`test.describe(`) and closes with `});` at column 0. A describe not shaped like that is
reported, never guessed at.
"""
from __future__ import annotations

import json
import os
import re
import sys
from dataclasses import dataclass, field

ROOT = os.path.realpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CLAUDE = os.path.join(ROOT, ".claude")
SPECS = os.path.join(CLAUDE, "specs")
E2E = os.path.join(CLAUDE, "e2e")
WORK = os.path.join(CLAUDE, "work")
NOT_CAPS = {"fixtures", "node_modules"}

PENDING_RE = re.compile(r"^([A-Z][A-Z0-9]*-\d+)\.pending\.spec\.ts$")
BACKLOG_RE = re.compile(r"e2e-routed \(not yet authored\)|\be2e-todo\b")


# ---------------------------------------------------------------- names


def norm(title: str) -> str:
    title = re.sub(r"^(Requirement|Scenario):\s*", "", title.strip())
    title = re.sub(r"(\s+@[\w:-]+)+$", "", title)  # trailing tags: @visual, @slow
    return title.strip()


def unescape(s: str) -> str:
    s = re.sub(r"\\u([0-9a-fA-F]{4})", lambda m: chr(int(m.group(1), 16)), s)
    return re.sub(r"\\(.)", r"\1", s)


_STR = r"""(['"`])((?:\\.|(?!\1).)*)\1"""
DESCRIBE_RE = re.compile(r"^test\.describe(?:\.(?:serial|parallel|only|skip|fixme))?\(\s*" + _STR)
TEST_RE = re.compile(r"^\s*test(?:\.(?:only|skip|fixme|fail|slow))?\(\s*" + _STR)


# ---------------------------------------------------------------- living spec


@dataclass
class Requirement:
    name: str
    scenarios: list[str] = field(default_factory=list)
    provenance: str = ""


def parse_spec(path: str) -> dict[str, Requirement]:
    reqs: dict[str, Requirement] = {}
    cur: Requirement | None = None
    try:
        lines = open(path, encoding="utf-8").read().splitlines()
    except OSError:
        return reqs
    for line in lines:
        m = re.match(r"^### Requirement:\s*(.+?)\s*$", line)
        if m:
            cur = reqs.setdefault(m.group(1), Requirement(m.group(1)))
            continue
        if re.match(r"^#{1,3} ", line):
            cur = None
            continue
        m = re.match(r"^#### Scenario:\s*(.+?)\s*$", line)
        if m and cur:
            cur.scenarios.append(m.group(1))
            continue
        if cur and line.startswith("_Provenance:_"):
            cur.provenance += line
    return reqs


# ---------------------------------------------------------------- suite files


@dataclass
class TestCase:
    file: str  # relative to E2E
    describe: str  # normalised top-level describe ("" when the test sits outside one)
    title: str  # normalised test title


def parse_suite_file(path: str) -> list[TestCase]:
    rel = os.path.relpath(path, E2E)
    out: list[TestCase] = []
    describe = ""
    for line in open(path, encoding="utf-8").read().splitlines():
        m = DESCRIBE_RE.match(line)
        if m:
            describe = norm(unescape(m.group(2)))
            continue
        if line.startswith("});"):
            describe = ""
            continue
        m = TEST_RE.match(line)
        if m:
            out.append(TestCase(rel, describe, norm(unescape(m.group(2)))))
    return out


def suite_caps() -> list[str]:
    if not os.path.isdir(E2E):
        return []
    caps = []
    for d in sorted(os.listdir(E2E)):
        full = os.path.join(E2E, d)
        if d.startswith(".") or d in NOT_CAPS or not os.path.isdir(full):
            continue
        if any(f.endswith(".spec.ts") for f in os.listdir(full)):
            caps.append(d)
    return caps


def suite_files(cap: str) -> tuple[list[str], dict[str, str]]:
    """(promoted files, {KEY: pending file}) of one capability dir."""
    d = os.path.join(E2E, cap)
    promoted, pending = [], {}
    if not os.path.isdir(d):
        return promoted, pending
    for f in sorted(os.listdir(d)):
        if not f.endswith(".spec.ts"):
            continue
        m = PENDING_RE.match(f)
        if m:
            pending[m.group(1)] = os.path.join(d, f)
        else:
            promoted.append(os.path.join(d, f))
    return promoted, pending


def spec_caps() -> list[str]:
    if not os.path.isdir(SPECS):
        return []
    return sorted(d for d in os.listdir(SPECS) if os.path.isfile(os.path.join(SPECS, d, "spec.md")))


# ---------------------------------------------------------------- matching


def covered(reqs: dict[str, Requirement], tests: list[TestCase]) -> tuple[set[tuple[str, str]], list[TestCase]]:
    """Scenarios (req, scenario) that a test certifies, and the tests that match nothing (orphans).

    A test matches when describe == requirement AND title == one of its scenarios. A test titled with
    a requirement's own name (no describe) certifies that requirement as a whole — older suites did that.
    """
    hit: set[tuple[str, str]] = set()
    orphans: list[TestCase] = []
    for t in tests:
        r = reqs.get(t.describe)
        if r and t.title in r.scenarios:
            hit.add((r.name, t.title))
        elif t.title in reqs and not t.describe:
            for s in reqs[t.title].scenarios or [t.title]:
                hit.add((t.title, s))
        else:
            orphans.append(t)
    return hit, orphans


# ---------------------------------------------------------------- ticket delta


@dataclass
class Delta:
    capability: str = ""  # the first one — kept for single-capability callers
    capabilities: list[str] = field(default_factory=list)  # every **Capability:** line of a multi-capability delta
    sections: dict[str, dict[str, list[str]]] = field(default_factory=dict)  # ADDED → {req: [scenarios]}
    e2e_rows: list[str] = field(default_factory=list)  # scenario names routed verify·e2e

    def req(self, name: str) -> tuple[str, list[str]] | None:
        for sec, reqs in self.sections.items():
            if name in reqs:
                return sec, reqs[name]
        return None

    def names(self, sections: list[str]) -> list[str]:
        return [n for s in sections for n in self.sections.get(s, {})]


def parse_delta(key: str) -> Delta:
    path = os.path.join(WORK, key, "scenarios.md")
    d = Delta()
    try:
        text = open(path, encoding="utf-8").read()
    except OSError:
        return d
    for m in re.finditer(r"\*\*Capability:?\*\*:?\s*`?([a-z0-9-]+)`?|\*\*Capability:\s*([a-z0-9-]+)\*\*", text):
        cap = m.group(1) or m.group(2)
        if cap not in d.capabilities:
            d.capabilities.append(cap)
    if d.capabilities:
        d.capability = d.capabilities[0]
    sec, req = "", ""
    in_map = False
    for line in text.splitlines():
        m = re.match(r"^## (ADDED|MODIFIED|REMOVED) Requirements\b", line)
        if m:
            sec, req, in_map = m.group(1), "", False
            d.sections.setdefault(sec, {})
            continue
        if line.startswith("## "):
            sec, req = "", ""
            in_map = line.startswith("## Spec map")
            continue
        if sec:
            m = re.match(r"^### Requirement:\s*(.+?)\s*$", line)
            if m:
                req = m.group(1)
                d.sections[sec].setdefault(req, [])
                continue
            m = re.match(r"^#### Scenario:\s*(.+?)\s*$", line)
            if m and req:
                d.sections[sec][req].append(m.group(1))
        if in_map and line.startswith("|"):
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            # the route is the cell's leading word (an optional ★ before it), never a word in its note
            if len(cells) >= 3 and re.match(r"\s*★?\s*verify\s*·\s*e2e", cells[2]):
                d.e2e_rows.append(cells[0].split(" · ")[-1].strip())
    return d


# ---------------------------------------------------------------- commands


def cmd_counts() -> int:
    for cap in suite_caps():
        promoted, pending = suite_files(cap)
        n = sum(len(parse_suite_file(f)) for f in promoted)
        p = sum(len(parse_suite_file(f)) for f in pending.values())
        print(f"{cap} {n} {p}")
    return 0


def cmd_coverage(only: str | None) -> int:
    caps = sorted(set(spec_caps()) | set(suite_caps()))
    if only:
        if only not in caps:
            print(f"no capability '{only}' (neither specs/ nor e2e/)", file=sys.stderr)
            return 2
        return detail(only)

    rows = []
    tot = dict(req=0, scen=0, hit=0, todo=0, orph=0, pend=0)
    for cap in caps:
        reqs = parse_spec(os.path.join(SPECS, cap, "spec.md"))
        promoted, pending = suite_files(cap)
        tests = [t for f in promoted for t in parse_suite_file(f)]
        hit, orphans = covered(reqs, tests)
        tested_reqs = {r for r, _ in hit}
        todo = sum(1 for r in reqs.values() if BACKLOG_RE.search(r.provenance) and r.name not in tested_reqs)
        pend = sum(len(parse_suite_file(f)) for f in pending.values())
        scen = sum(len(r.scenarios) for r in reqs.values())
        rows.append((cap, len(reqs), scen, len(hit), todo, len(orphans), pend, cap in spec_caps()))
        for k, v in zip(("req", "scen", "hit", "todo", "orph", "pend"), rows[-1][1:7]):
            tot[k] += v

    print(f"{'CAPABILITY':<34} {'REQS':>4} {'SCEN':>5} {'TESTED':>7} {'E2E-TODO':>8} {'ORPHAN':>6} {'PENDING':>7}")
    for cap, r, s, h, todo, o, p, has_spec in sorted(rows, key=lambda x: (-x[3], -x[1])):
        name = cap if has_spec else f"{cap} ⚠no-spec"
        pct = f"{h}/{s}" if s else f"{h}"
        print(f"{name:<34} {r:>4} {s:>5} {pct:>7} {todo or '-':>8} {o or '-':>6} {p or '-':>7}")
    print()
    share = (100 * tot["hit"] / tot["scen"]) if tot["scen"] else 0
    print(f"Living specs: {len(spec_caps())} capabilities · {tot['req']} requirements · {tot['scen']} scenarios")
    print(f"Scenarios with an e2e test: {tot['hit']} ({share:.0f}%) · requirements routed e2e but unauthored: {tot['todo']}")
    if tot["orph"]:
        print(f"⚠ {tot['orph']} orphan test(s): promoted tests whose names match no requirement/scenario — "
              f"`coverage --cap <cap>` lists them (renamed requirement, or a test promoted outside /dev-spec-sync).")
    if tot["pend"]:
        print(f"{tot['pend']} pending test(s) wait for their ticket's /dev-spec-sync (run only under --key <KEY>).")
    return 0


def detail(cap: str) -> int:
    reqs = parse_spec(os.path.join(SPECS, cap, "spec.md"))
    promoted, pending = suite_files(cap)
    tests = [t for f in promoted for t in parse_suite_file(f)]
    hit, orphans = covered(reqs, tests)
    print(f"# {cap} — requirement → e2e test (by name)")
    bare = 0
    for r in reqs.values():
        n = sum(1 for s in r.scenarios if (r.name, s) in hit)
        mark = "🟢" if r.scenarios and n == len(r.scenarios) else "🟡" if n else "🟠" if BACKLOG_RE.search(r.provenance) else "·"
        if mark == "·":
            bare += 1
            continue
        print(f"{mark} {r.name} — {n}/{len(r.scenarios)}" + (" · e2e-todo" if mark == "🟠" else ""))
        for s in r.scenarios:
            if (r.name, s) in hit:
                print(f"    ✓ {s}")
    if bare:
        print(f"· {bare} more requirement(s) with no e2e test and no e2e claim (unit / manual / never routed)")
    if orphans:
        print("\n⚠ orphan tests (no matching requirement/scenario in spec.md):")
        for t in orphans:
            print(f"    {t.file}: {t.describe or '-'} › {t.title}")
    for key, f in pending.items():
        print(f"\n⏳ pending {key} ({os.path.basename(f)}) — enters the suite at /dev-spec-sync {key}:")
        for t in parse_suite_file(f):
            print(f"    {t.describe or '-'} › {t.title}")
    print("\nLegend: 🟢 every scenario tested · 🟡 some · 🟠 routed e2e, not authored · · no e2e claim")
    return 0


def pending_of(key: str) -> dict[str, str]:
    out = {}
    for cap in suite_caps():
        p = suite_files(cap)[1].get(key)
        if p:
            out[cap] = p
    return out


def cmd_delta(key: str, sections: list[str]) -> int:
    d = parse_delta(key)
    if not d.sections:
        print(f"no delta in work/{key}/scenarios.md", file=sys.stderr)
        return 1
    for n in d.names(sections):
        print(n)
    return 0


def check(key: str, quiet: bool = False) -> tuple[bool, Delta, dict[str, str]]:
    d = parse_delta(key)
    pend = pending_of(key)
    ok = True
    say = (lambda *_: None) if quiet else print
    if not d.sections and pend:
        say(f"MISMATCH no delta in work/{key}/scenarios.md, but pending tests exist: {', '.join(pend.values())}")
        return False, d, pend
    authored: set[str] = set()
    for cap, f in pend.items():
        if d.capabilities and cap not in d.capabilities:
            say(f"MISMATCH {os.path.relpath(f, E2E)} sits in '{cap}', the delta targets '{', '.join(d.capabilities)}'")
            ok = False
        for t in parse_suite_file(f):
            hit = d.req(t.describe)
            if not hit:
                say(f"MISMATCH {t.describe or '-'} › {t.title} — describe is not an ADDED/MODIFIED requirement of {key}")
                ok = False
            elif hit[0] == "REMOVED":
                say(f"MISMATCH {t.describe} › {t.title} — that requirement is REMOVED by {key}")
                ok = False
            elif t.title not in hit[1]:
                say(f"MISMATCH {t.describe} › {t.title} — not a scenario of that requirement in the delta")
                ok = False
            else:
                authored.add(t.title)
    # an e2e-routed scenario may also be certified by a test that is already promoted (reuse)
    promoted_titles = {t.title for c in d.capabilities for f in suite_files(c)[0] for t in parse_suite_file(f)}
    todo = [s for s in d.e2e_rows if s not in authored and s not in promoted_titles]
    if ok and not quiet:
        say(f"OK {sum(len(parse_suite_file(f)) for f in pend.values())} pending test(s) of {key} match the delta")
    for s in todo:
        say(f"TODO verify·e2e row without a test: {s}")
    return ok, d, pend


def drop_leading_comment(out: list[str]) -> None:
    """A comment sitting directly on top of a cut describe belongs to it — `//` lines or one /** */ block."""
    while out and out[-1].lstrip().startswith("//"):
        out.pop()
    if out and out[-1].strip() == "*/":
        k = len(out) - 1
        while k >= 0 and not out[k].lstrip().startswith("/*"):
            k -= 1
        if k >= 0:
            del out[k:]


def cut_describes(text: str, names: set[str]) -> tuple[str, list[str], list[str]]:
    """Remove top-level describes named in `names`. Returns (text, cut names, unshaped names)."""
    lines = text.splitlines(keepends=True)
    out, cut, unshaped = [], [], []
    i = 0
    while i < len(lines):
        m = DESCRIBE_RE.match(lines[i])
        if m and norm(unescape(m.group(2))) in names:
            name = norm(unescape(m.group(2)))
            j = i + 1
            while j < len(lines) and not lines[j].startswith("});"):
                if DESCRIBE_RE.match(lines[j]):
                    break
                j += 1
            if j >= len(lines) or not lines[j].startswith("});"):
                unshaped.append(name)
                out.append(lines[i])
                i += 1
                continue
            cut.append(name)
            drop_leading_comment(out)
            i = j + 1
            if i < len(lines) and not lines[i].strip() and out and not out[-1].strip():
                i += 1  # do not leave a double blank line behind
            continue
        out.append(lines[i])
        i += 1
    return "".join(out), cut, unshaped


def cmd_promote(key: str, apply: bool) -> int:
    ok, d, pend = check(key, quiet=True)
    if not ok:
        check(key)
        print(f"REFUSED: pending tests of {key} do not match its delta — fix the names first (nothing changed)")
        return 1
    replaced = set(d.names(["MODIFIED", "REMOVED"]))
    own = f"{key}.spec.ts"
    if not pend and any(os.path.basename(f) == own for c in suite_caps() for f in suite_files(c)[0]):
        print(f"ALREADY: {key} is promoted ({own} exists, nothing pending) — no-op")
        return 0
    caps = sorted(set(pend) | (set(d.capabilities) if replaced else set()))
    actions: list[tuple[str, str, str]] = []  # (kind, path, payload)
    for cap in caps:
        for f in suite_files(cap)[0]:
            if os.path.basename(f) == own:
                continue
            text = open(f, encoding="utf-8").read()
            new, cut, unshaped = cut_describes(text, replaced)
            for n in unshaped:
                print(f"REFUSED: '{n}' in {os.path.relpath(f, E2E)} is not a column-0 describe closed by a column-0 `}});` — cut it by hand at the gate")
                return 1
            if cut:
                left = [t for t in parse_suite_file(f) if t.describe not in replaced]
                if not left:
                    actions.append(("delete", f, ", ".join(cut)))
                else:
                    actions.append(("cut", f, json.dumps({"text": new, "names": cut})))
        if cap in pend:
            actions.append(("rename", pend[cap], os.path.join(os.path.dirname(pend[cap]), f"{key}.spec.ts")))

    new_tests = {t.title for f in pend.values() for t in parse_suite_file(f)}
    after = set()
    for cap in caps:
        for f in suite_files(cap)[0]:
            after |= {t.title for t in parse_suite_file(f) if t.describe not in replaced}
    after |= new_tests

    print(f"{'APPLY' if apply else 'DRY RUN'} — e2e promotion of {key}")
    if not actions:
        print("  nothing to promote (no pending tests, no superseded describes)")
    for kind, path, payload in actions:
        rel = os.path.relpath(path, E2E)
        if kind == "rename":
            print(f"  promote  {rel} → {os.path.relpath(payload, E2E)}")
        elif kind == "cut":
            print(f"  cut      {rel}: {', '.join(json.loads(payload)['names'])}")
        else:
            print(f"  delete   {rel} (only superseded describes left: {payload})")
    lost = [n for n in replaced if d.req(n) and d.req(n)[0] == "MODIFIED" and not any(t.describe == n for f in pend.values() for t in parse_suite_file(f))]
    for n in lost:
        print(f"  🟠 MODIFIED '{n}' had its old test cut but the ticket authored no new one — e2e-todo")
    print("PROVENANCE (route per e2e-routed scenario, for spec.md):")
    for s in d.e2e_rows:
        print(f"  {'e2e' if s in after else 'e2e-todo'} · {s}")

    if not apply:
        return 0
    for kind, path, payload in actions:
        if kind == "rename":
            if os.path.exists(payload):
                print(f"REFUSED: {os.path.relpath(payload, E2E)} already exists — a re-promotion? nothing renamed")
                return 1
            os.rename(path, payload)
        elif kind == "cut":
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(json.loads(payload)["text"])
        else:
            os.remove(path)
    print("PROMOTED")
    return 0


def main(argv: list[str]) -> int:
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0 if argv else 2
    cmd, rest = argv[0], argv[1:]
    if cmd == "counts":
        return cmd_counts()
    if cmd == "coverage":
        cap = rest[rest.index("--cap") + 1] if "--cap" in rest else None
        return cmd_coverage(cap)
    if cmd == "delta" and rest:
        secs = ["ADDED", "MODIFIED", "REMOVED"]
        if "--sections" in rest:
            secs = rest[rest.index("--sections") + 1].split(",")
        return cmd_delta(rest[0], secs)
    if cmd == "check" and rest:
        return 0 if check(rest[0])[0] else 1
    if cmd == "promote" and rest:
        return cmd_promote(rest[0], "--apply" in rest)
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
