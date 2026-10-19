#!/usr/bin/env python3
"""red-scenarios.py — which SCENARIOS went red, and does a criterion's red cover its own scenarios.

  extract <ac.log> <spec file>…   fe-check.sh `ac <n>` on a red run: the `Scenario:` titles of the failed tests in
                                  THIS criterion's spec files, `|`-joined, one entry per scenario. Cold vitest prints
                                  ` FAIL  <file> > [Outer > ]Scenario: <t> > <it>`; the warm reader prints a
                                  ` FAIL  <file>` block whose `   × <fullName>` lines join the ancestors with spaces
                                  (`[Outer ]Scenario: <t> <it>`) — the title then runs into the test name, so an
                                  entry is the whole remainder and `check` matches a title as its prefix.
  check <scenarios.md> <specs.red.md> <n> <entries>
                                  red-proof.sh: every NEW unit scenario of AC<n> (spec-map rows `AC<n>` / `AC<n>*`
                                  or `AC<n> · user — …`, routed unit — not an `AC<n> · own` guard, not an
                                  `(existing` test) must start one recorded entry (the longest map title it starts with).
                                  Prints the titles that do not, one per line.
Case-folding is Python's (Cyrillic included): GNU tr lowercases ASCII only.
"""
import re
import sys


def norm(t):
    return re.sub(r"\s+", " ", t).strip().lower().replace("|", "/").replace("·", "-")


def extract(log, mine):
    out, cur = [], None
    try:
        lines = open(log, encoding="utf-8", errors="replace").read().splitlines()
    except OSError:
        return ""
    mine = set(mine)
    for l in lines:
        l = re.sub(r"\x1b\[[0-9;]*m", "", l)
        # cold vitest names its project first (` FAIL  |stl| src/…spec.ts > …`, the Angular builder sets it); warm prints none
        m = re.match(r"^\s*FAIL\s+(?:\|[^|]*\|\s+|(?!\S+\.spec\.ts)\S+\s+)?(\S+)(.*)$", l)
        if m:
            cur = m.group(1) if m.group(1) in mine else None
            if cur and " > " in m.group(2):
                s = re.search(r"(?:^| > )Scenario: (.*)$", m.group(2))
                if s:   # the title may hold ` > ` itself («Price > 0 shown»): only the last segment is the `it`
                    t = s.group(1)
                    out.append(t.rsplit(" > ", 1)[0] if " > " in t else t)
            continue
        if re.match(r"^\s*(PASS|✓)\s", l) or re.match(r"^\s*(Test Files|Tests)\s", l):
            cur = None
            continue
        x = re.match(r"^   × (.*)$", l)
        if cur and x:
            s = re.search(r"\bScenario: (.*)$", x.group(1))
            if s:
                out.append(s.group(1))
    seen, uniq = set(), []
    for e in out:
        k = norm(e)
        if k and k not in seen:
            seen.add(k)
            uniq.append(e.replace("|", "/").replace("·", "-").strip())
    return "|".join(uniq)


def all_titles(scen_md):
    """every scenario title of the map — an entry belongs to the LONGEST title it starts with («Shows the count
    twice …» is that scenario's, never proof for «Shows the count»)"""
    try:
        lines = open(scen_md, encoding="utf-8").read().splitlines()
    except OSError:
        return []
    out = [norm(l[len("#### Scenario:"):]) for l in lines if l.startswith("#### Scenario:")]
    for l in lines:
        if l.startswith("|") and " · " in l and not re.match(r"^\|\s*Requirement", l):
            out.append(norm(l.strip().strip("|").split("|")[0].rsplit(" · ", 1)[-1]))
    return sorted(set(t for t in out if t), key=len, reverse=True)


def wanted(scen_md, red_md, n):
    try:
        lines = open(scen_md, encoding="utf-8").read().splitlines()
    except OSError:
        return []
    try:
        red = [l.lower() for l in open(red_md, encoding="utf-8").read().splitlines()]
    except OSError:
        red = []
    out, inmap = [], False
    for l in lines:
        if re.match(r"^## Spec [Mm]ap", l):
            inmap = True
            continue
        if inmap and re.match(r"^##? ", l):
            inmap = False
        if not inmap or not l.startswith("|") or re.match(r"^\|\s*Requirement", l) or re.match(r"^\|[-:| ]+$", l):
            continue
        c = [x.strip() for x in l.strip().strip("|").split("|")]
        # `AC<n>`, `AC<n>*` (our reading), `AC<n> · user — …` (the person's decision): new behavior, red first.
        # `AC<n> · own — …` is a guard of existing behavior (green from the start) and an `(existing` test is reused
        if len(c) < 4 or not re.fullmatch(r"AC%s\*?(\s+·\s+user)?(\s+—.*)?" % n, c[1]) or "unit" not in c[2] or "verify" in c[2] \
                or "(existing" in c[3].lower():
            continue
        out.append(norm(c[0].rsplit(" · ", 1)[-1]))
    return out


def main(a):
    if len(a) >= 3 and a[1] == "extract":
        print(extract(a[2], a[3:]))
        return 0
    if len(a) == 6 and a[1] == "check":
        got = [norm(e) for e in a[5].split("|") if e.strip()]
        want = wanted(a[2], a[3], a[4])
        titles = sorted(set(all_titles(a[2]) + want), key=len, reverse=True)
        owner = lambda g: next((t for t in titles if g == t or g.startswith(t + " ")), g)
        owned = {owner(g) for g in got}
        for t in want:
            if t not in owned:
                print(t)
        return 0
    print("usage: red-scenarios.py extract <ac.log> <spec>… | check <scenarios.md> <specs.red.md> <n> <entries>", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
