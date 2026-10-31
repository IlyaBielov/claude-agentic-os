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
  owns <scenarios.md> <n> <entries>
                                  fe-check.sh `ac <n>` on a spec file several criteria share: the entries (from `extract`)
                                  whose owner — the longest map title they start with, `check`'s matching — is a unit
                                  row of AC<n> (any `AC<n>…` key, `own` guards and `(existing` tests included). Prints
                                  them one per line; nothing → the file's red is another criterion's (L-049).
  extract-tests <log> <spec>…     every failed TEST (not only its scenario) in these spec files, `|`-joined: cold
                                  ` FAIL  <file> > … > <it>` gives `<it>`; warm `   × <fullName>` gives the whole name
                                  (ancestors joined by spaces — a test title then ends it). fe-check.sh `ac <n>` and
                                  spec-tamper prove-new --base record them.
  regress <worktree> <base tree> <specs.red.md> <entries> <spec>…
                                  red-proof.sh --regression: the tests the spec files gained since <base tree> (titles,
                                  counted per file) that no entry names — a regression test that stayed green on the old
                                  code. One the last specs.red.md round calls a «guard» (a positive control, green by
                                  design) is not held to it. Prints the misses one per line; `NONE-ADDED` when the files
                                  gained no test (nothing to judge per test).
  added <frozen copy> <spec> <entries>
                                  spec-tamper prove-new --after-green (os-rebuild 4.8): the tests <spec> gained over its frozen
                                  RED copy (the non-★ tests written after Green) that no entry (`extract-tests` on the origin/main
                                  run) names — an after-green test that stays green without the feature. Prints them one per line;
                                  `NONE-ADDED` when the file gained no test.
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


def extract_tests(log, mine):
    out, cur = [], None
    try:
        lines = open(log, encoding="utf-8", errors="replace").read().splitlines()
    except OSError:
        return ""
    mine = set(mine)
    for l in lines:
        l = re.sub(r"\x1b\[[0-9;]*m", "", l)
        m = re.match(r"^\s*FAIL\s+(?:\|[^|]*\|\s+|(?!\S+\.spec\.ts)\S+\s+)?(\S+)(.*)$", l)
        if m:
            cur = m.group(1) if m.group(1) in mine else None
            if cur and " > " in m.group(2):
                out.append(m.group(2).rsplit(" > ", 1)[-1])
            continue
        if re.match(r"^\s*(PASS|✓)\s", l) or re.match(r"^\s*(Test Files|Tests)\s", l):
            cur = None
            continue
        x = re.match(r"^   × (.*)$", l)
        if cur and x:
            out.append(re.sub(r"\s+\d+(?:\.\d+)?\s*m?s$", "", x.group(1)))
    seen, uniq = set(), []
    for e in out:
        k = norm(e)
        if k and k not in seen:
            seen.add(k)
            uniq.append(e.replace("|", "/").replace("·", "-").strip())
    return "|".join(uniq)


TEST_TITLE = re.compile(r"""(?<![\w.$])(?:it|test)\s*\(\s*(['"`])((?:\\.|(?!\1).)*?)\1""", re.S)


def test_titles(text):
    """every plain `it('…')` / `test('…')` title (an `.each` or a `${}` title cannot be matched by name: left out)"""
    return [norm(t) for _, t in TEST_TITLE.findall(text or "") if "${" not in t]


def regress(wt, base, red_md, entries, specs):
    import subprocess
    from collections import Counter
    got = [norm(e) for e in entries.split("|") if e.strip()]
    added = []
    for p in specs:
        try:
            now = open(f"{wt}/{p}", encoding="utf-8").read()
        except OSError:
            continue
        r = subprocess.run(["git", "-C", wt, "show", f"{base}:{p}"], capture_output=True, text=True)
        before = Counter(test_titles(r.stdout if r.returncode == 0 else ""))
        for t, n in Counter(test_titles(now)).items():
            added += [t] * max(0, n - before.get(t, 0))
    if not added:
        print("NONE-ADDED")
        return 0
    try:
        rounds = open(red_md, encoding="utf-8").read().split("\n## round")
        last = [norm(l) for l in rounds[-1].splitlines() if "guard" in l.lower()]
    except OSError:
        last = []
    for t in dict.fromkeys(added):
        if any(g == t or g.endswith(" " + t) for g in got):
            continue
        if any(t in l for l in last):
            continue
        print(t)
    return 0


def added(frozen, spec, entries):
    from collections import Counter
    got = [norm(e) for e in entries.split("|") if e.strip()]
    try:
        before = Counter(test_titles(open(frozen, encoding="utf-8").read()))
        now = Counter(test_titles(open(spec, encoding="utf-8").read()))
    except OSError:
        print("NONE-ADDED")
        return 0
    new = [t for t, n in now.items() if n > before.get(t, 0)]
    if not new:
        print("NONE-ADDED")
        return 0
    for t in new:
        if not any(g == t or g.endswith(" " + t) for g in got):
            print(t)
    return 0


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


def ac_titles(scen_md, n):
    """every unit spec-map title under AC<n>, whatever its key's tail (`*`, `· user`, `· own`, `— plan gate…`)"""
    try:
        lines = open(scen_md, encoding="utf-8").read().splitlines()
    except OSError:
        return []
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
        if len(c) < 3 or not re.match(r"AC%s(?!\d)" % n, c[1]) or "unit" not in c[2]:
            continue
        out.append(norm(c[0].rsplit(" · ", 1)[-1]))
    return out


def main(a):
    if len(a) >= 3 and a[1] == "extract":
        print(extract(a[2], a[3:]))
        return 0
    if len(a) >= 3 and a[1] == "extract-tests":
        print(extract_tests(a[2], a[3:]))
        return 0
    if len(a) >= 7 and a[1] == "regress":
        return regress(a[2], a[3], a[4], a[5], a[6:])
    if len(a) == 5 and a[1] == "added":
        return added(a[2], a[3], a[4])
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
    if len(a) == 5 and a[1] == "owns":
        mine = set(ac_titles(a[2], a[3]))
        titles = sorted(set(all_titles(a[2]) + list(mine)), key=len, reverse=True)
        owner = lambda g: next((t for t in titles if g == t or g.startswith(t + " ")), g)
        for e in (e for e in a[4].split("|") if e.strip()):
            if owner(norm(e)) in mine:
                print(e.strip())
        return 0
    print("usage: red-scenarios.py extract|extract-tests <log> <spec>… | check <scenarios.md> <specs.red.md> <n> <entries> | "
          "owns <scenarios.md> <n> <entries> | "
          "regress <worktree> <base tree> <specs.red.md> <entries> <spec>… | added <frozen> <spec> <entries>", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
