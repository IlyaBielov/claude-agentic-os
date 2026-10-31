#!/usr/bin/env python3
"""floor_guard.py <worktree> <base sha> — the findings of scripts/check/floor-guard.sh, one per line:
`<category>\t<file>\t<line>\t<text>`. WHY and the contract live in floor-guard.sh's header; this file is
the parsing.

Input: `git diff -M --unified=0 <base>` of the worktree as it is on disk (staged + unstaged) plus every
untracked file (as all-added). Owned elsewhere, so skipped: specs and test helpers (spec-tamper.sh), generated
files (package-lock.json), docs (*.md). A line counts only when it is NEW: an added line whose text (whitespace
squeezed) was removed elsewhere in the same diff is a move, not a loosening.

What eslint already refuses in this repo is not repeated (typescript-eslint recommended + stylistic:
`ban-ts-comment` takes @ts-ignore / @ts-nocheck / a bare @ts-expect-error, `no-empty` an empty catch block,
`no-empty-function` an empty `() => {}`); a config change that switches one of those rules off is.
`no-explicit-any` is OFF in this repo, so `any` is ours.
"""
import json
import os
import re
import subprocess
import sys
from collections import Counter

CODE = (".ts", ".js", ".mjs", ".cjs", ".html", ".scss", ".css")
SKIP_PATH = re.compile(
    r"(\.spec\.ts$|\.test\.ts$|(^|/)testing/|(^|/)__mocks__/|\.mock\.ts$|\.stub\.ts$|(^|/)test-setup[^/]*$"
    r"|(^|/)package-lock\.json$|(^|/)yarn\.lock$|(^|/)pnpm-lock\.yaml$|\.md$|\.snap$)")

LINE_RULES = [
    # (category, file suffixes, regex, skip comment-only lines)
    ("eslint-disable", (".ts", ".js", ".mjs", ".cjs", ".html"), re.compile(r"eslint-disable"), False),
    ("ts-expect-error", (".ts", ".js", ".mjs", ".cjs", ".html"), re.compile(r"@ts-expect-error"), False),
    ("coverage-ignore", (".ts", ".js", ".mjs", ".cjs", ".html"), re.compile(r"\b(v8|istanbul|c8)\s+ignore\b"), False),
    ("any", (".ts",), re.compile(r"\bas\s+any\b|:\s*any\b(?![\w$-])|<any>|\bany\[\]|\bArray<any>|,\s*any>"), True),
    ("swallowed-error", (".ts", ".js"), re.compile(
        r"catchError\(\s*\(\s*\w*\s*\)\s*=>\s*(EMPTY|of\(\s*(null|undefined|\[\]|\{\}|false)?\s*\))"
        r"|\.catch\(\s*\(\s*\w*\s*\)\s*=>\s*(null|undefined|void 0)\s*\)"), False),
    ("todo", CODE, re.compile(r"\b(TODO|FIXME|XXX|HACK)\b"), False),
    ("not-implemented", (".ts", ".js"), re.compile(r"throw\s+new\s+\w*Error\(.*not\s+implemented", re.I), False),
]
COMMENT_ONLY = re.compile(r"^\s*(//|/\*|\*|<!--)")
# the multi-line form of swallowed-error: `catchError(() => {` whose block returns a quiet value and never rethrows,
# logs or tells the user
BLOCK_OPEN = re.compile(r"catchError\(\s*\(\s*\w*\s*\)\s*=>\s*\{\s*$|\.catch\(\s*\(\s*\w*\s*\)\s*=>\s*\{\s*$")
BLOCK_QUIET = re.compile(r"return\s+(EMPTY|of\(\s*(null|undefined|\[\]|\{\}|false|\[\]\s+as\s+[\w<>\[\]]+)?\s*\)|null|undefined)\s*;")
BLOCK_LOUD = re.compile(r"throw|throwError|console\.|log\w*\(|notif|snack|toast|alert|error\$|\.next\(")

# tsconfig: true here = stricter; turned false or removed = looser. skipLibCheck is the other way round.
STRICT_KEY = re.compile(r"^(strict\w*|noImplicit\w*|noUnused\w*|noFallthrough\w*|noUnchecked\w*|"
                        r"noPropertyAccessFromIndexSignature|exactOptionalPropertyTypes|alwaysStrict|"
                        r"forceConsistentCasingInFileNames|useUnknownInCatchVariables|extendedDiagnostics)$")
LOOSE_KEY = re.compile(r"^(skipLibCheck|allowUnreachableCode|allowUnusedLabels|suppressImplicitAnyIndexErrors)$")


def git(wt, *args):
    return subprocess.run(["git", "-C", wt, "-c", "core.quotePath=false", *args],
                          capture_output=True, text=True, errors="replace").stdout


def squeeze(s):
    return re.sub(r"\s+", " ", s).strip()


def diff_lines(wt, base):
    """→ added [(file, lineno, text)], removed [(file, text)], files touched {path: old path}"""
    out = git(wt, "diff", "-M", "--unified=0", "--no-color", "--no-ext-diff", base)
    added, removed, files = [], [], {}
    cur = old = None
    n = 0
    header = False
    for line in out.splitlines():
        if line.startswith("diff --git "):
            cur = old = None
            header = True
            continue
        if header and line.startswith("--- "):
            old = line[6:] if line.startswith("--- a/") else None
            continue
        if header and line.startswith("+++ "):
            cur = line[6:] if line.startswith("+++ b/") else None
            if cur:
                files[cur] = old or cur
            continue
        m = re.match(r"@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@", line)
        if m:
            n = int(m.group(1))
            header = False
            continue
        if line.startswith("+") and cur:
            added.append((cur, n, line[1:]))
            n += 1
        elif line.startswith("-") and old:
            removed.append((old, line[1:]))
    for f in git(wt, "ls-files", "--others", "--exclude-standard", "-z").split("\0"):
        if not f:
            continue
        p = os.path.join(wt, f)
        try:
            if os.path.getsize(p) > 1_000_000:
                continue
            with open(p, encoding="utf-8") as fh:
                text = fh.read()
        except (OSError, UnicodeDecodeError):
            continue
        files[f] = None
        for i, t in enumerate(text.splitlines(), 1):
            added.append((f, i, t))
    return added, removed, files


def line_findings(added, removed):
    moved = Counter(squeeze(t) for _, t in removed if squeeze(t))
    out = []
    by_line = {(f, n): t for f, n, t in added}
    for f, n, t in added:
        if f.endswith((".ts", ".js")) and not SKIP_PATH.search(f) and BLOCK_OPEN.search(t) and not moved[squeeze(t)]:
            body, depth, i = [], 1, n + 1
            while (f, i) in by_line and depth > 0 and i <= n + 12:
                b = by_line[(f, i)]
                depth += b.count("{") - b.count("}")
                body.append(b)
                i += 1
            text = "\n".join(body)
            if depth <= 0 and BLOCK_QUIET.search(text) and not BLOCK_LOUD.search(text):
                out.append(("swallowed-error", f, n, t.strip() + " … " + BLOCK_QUIET.search(text).group(0)))
        if SKIP_PATH.search(f) or not f.endswith(CODE):
            continue
        key = squeeze(t)
        if key and moved[key] > 0:
            moved[key] -= 1
            continue
        for cat, exts, rx, skip_comments in LINE_RULES:
            if f.endswith(exts) and rx.search(t) and not (skip_comments and COMMENT_ONLY.match(t)):
                out.append((cat, f, n, t.strip()))
    return out


def jsonc(text):
    """JSON with // and /* */ comments and trailing commas (tsconfig, angular.json) → a Python value, or None"""
    if text is None:
        return None
    out, i, n, q = [], 0, len(text), None
    while i < n:
        c = text[i]
        if q:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(text[i + 1])
                i += 2
                continue
            if c == q:
                q = None
        elif c == '"':
            q = c
            out.append(c)
        elif text.startswith("//", i):
            while i < n and text[i] != "\n":
                i += 1
            continue
        elif text.startswith("/*", i):
            j = text.find("*/", i + 2)
            i = n if j == -1 else j + 2
            continue
        else:
            out.append(c)
        i += 1
    s = re.sub(r",(\s*[}\]])", r"\1", "".join(out))
    try:
        return json.loads(s)
    except ValueError:
        return None


def base_text(wt, base, path):
    r = subprocess.run(["git", "-C", wt, "show", f"{base}:{path}"], capture_output=True, text=True, errors="replace")
    return r.stdout if r.returncode == 0 else None


def cur_text(wt, path):
    try:
        with open(os.path.join(wt, path), encoding="utf-8", errors="replace") as fh:
            return fh.read()
    except OSError:
        return None


def line_of(text, needle):
    for i, t in enumerate((text or "").splitlines(), 1):
        if needle in t:
            return i
    return 0


def size(v):
    """an Angular budget size → (number, unit family) — kb / mb / gb / b in bytes, % as percent"""
    m = re.fullmatch(r"\s*([\d.]+)\s*(b|kb|mb|gb|%)?\s*", str(v).lower())
    if not m:
        return None
    x = float(m.group(1))
    u = m.group(2) or "b"
    if u == "%":
        return (x, "%")
    return (x * {"b": 1, "kb": 1024, "mb": 1024 ** 2, "gb": 1024 ** 3}[u], "b")


def walk(v, path=()):
    if isinstance(v, dict):
        for k, x in v.items():
            yield path + (k,), x
            yield from walk(x, path + (k,))
    elif isinstance(v, list):
        for i, x in enumerate(v):
            yield from walk(x, path + (i,))


def tsconfig_findings(f, old, new, text):
    out = []
    for sect in ("compilerOptions", "angularCompilerOptions"):
        o = (old or {}).get(sect) or {}
        c = (new or {}).get(sect) or {}
        for k, v in o.items():
            if STRICT_KEY.match(k) and v is True and c.get(k) is not True:
                now = "прибрано" if k not in c else json.dumps(c.get(k))
                out.append(("tsconfig", f, line_of(text, f'"{k}"'), f"{sect}.{k}: true → {now}"))
        for k, v in c.items():
            if LOOSE_KEY.match(k) and v is True and o.get(k) is not True:
                out.append(("tsconfig", f, line_of(text, f'"{k}"'), f"{sect}.{k}: {json.dumps(o.get(k))} → true"))
    if old and (old or {}).get("extends") != (new or {}).get("extends"):   # a new tsconfig has nothing to loosen
        out.append(("tsconfig", f, line_of(text, '"extends"'),
                    f"extends: {json.dumps((old or {}).get('extends'))} → {json.dumps((new or {}).get('extends'))} (змінено)"))
    return out


def angular_findings(f, old, new, text):
    out = []
    old_b, new_b = {}, {}
    for side, tree in ((old_b, old), (new_b, new)):
        for path, v in walk(tree or {}):
            if path and path[-1] == "budgets" and isinstance(v, list):
                for b in v:
                    if isinstance(b, dict):
                        side[(path[:-1], b.get("type"), b.get("name") or b.get("baseline"))] = b
    for key, ob in old_b.items():
        nb = new_b.get(key)
        label = f"budgets {key[1]}{' ' + str(key[2]) if key[2] else ''} @ {'.'.join(map(str, key[0][-3:]))}"
        if nb is None:
            out.append(("budgets", f, line_of(text, '"budgets"'), f"{label}: прибрано"))
            continue
        for lim in ("maximumWarning", "maximumError"):
            a, b = size(ob.get(lim)), size(nb.get(lim))
            if a and not b and nb.get(lim) is None:
                out.append(("budgets", f, line_of(text, f'"{lim}"'), f"{label} {lim}: {ob.get(lim)} → прибрано"))
            elif a and b and a[1] == b[1] and b[0] > a[0]:
                out.append(("budgets", f, line_of(text, f'"{nb.get(lim)}"'), f"{label} {lim}: {ob.get(lim)} → {nb.get(lim)}"))
            elif a and b and a[1] != b[1]:
                out.append(("budgets", f, line_of(text, f'"{lim}"'), f"{label} {lim}: {ob.get(lim)} → {nb.get(lim)} (змінено)"))
    out += coverage_findings(f, old, new, text)
    return out


def coverage_findings(f, old, new, text):
    """new coverage excludes, lowered or removed thresholds — anywhere in a JSON config"""
    out = []
    o = {p: v for p, v in walk(old or {})}
    for p, v in walk(new or {}):
        name = str(p[-1]) if p else ""
        in_cov = any("coverage" in str(x).lower() for x in p)
        if (name == "coverageExclude" or (name == "exclude" and in_cov)) and isinstance(v, list):
            before = o.get(p) if isinstance(o.get(p), list) else []
            for x in v:
                if x not in before:
                    out.append(("coverage", f, line_of(text, json.dumps(x)), f"{name} + {x}"))
        if in_cov and isinstance(v, (int, float)) and not isinstance(v, bool):
            ov = o.get(p)
            if isinstance(ov, (int, float)) and not isinstance(ov, bool) and v < ov:
                out.append(("coverage", f, line_of(text, f'"{name}"'), f"{'.'.join(map(str, p[-2:]))}: {ov} → {v}"))
    for p, ov in o.items():
        name = str(p[-1]) if p else ""
        if any("coverage" in str(x).lower() for x in p) and isinstance(ov, (int, float)) and not isinstance(ov, bool):
            if p not in {q for q, _ in walk(new or {})}:
                out.append(("coverage", f, 0, f"{'.'.join(map(str, p[-2:]))}: {ov} → прибрано"))
    return out


RULE_LINE = re.compile(r"""['"]([@\w/.-]+)['"]\s*:\s*\[?\s*(['"]?)(off|warn|error|0|1|2)\2""")


def eslint_findings(f, added, removed, text):
    out = []
    mine_added = [(n, t) for g, n, t in added if g == f]
    mine_removed = [t for g, t in removed if g == f]
    gone = Counter(squeeze(t) for t in mine_removed)
    now_rules = {}
    for n, t in mine_added:
        m = RULE_LINE.search(t)
        if m:
            now_rules[m.group(1)] = m.group(3)
    for n, t in mine_added:
        if gone[squeeze(t)] > 0:
            gone[squeeze(t)] -= 1
            continue
        m = RULE_LINE.search(t)
        if m and m.group(3) in ("off", "warn", "0", "1"):
            out.append(("eslint-config", f, n, f"{m.group(1)} → {m.group(3)}"))
        elif re.search(r"\bignores?\b", t):
            out.append(("eslint-config", f, n, f"{squeeze(t)} (змінено)"))
    for t in mine_removed:
        m = RULE_LINE.search(t)
        if m and m.group(3) in ("error", "2") and m.group(1) not in now_rules:
            out.append(("eslint-config", f, 0, f"{m.group(1)}: {m.group(3)} → прибрано (змінено)"))
        elif re.search(r"configs\.|\.\.\.\w+", t) and squeeze(t) not in {squeeze(x) for _, x in mine_added}:
            out.append(("eslint-config", f, 0, f"{squeeze(t)} → прибрано (змінено)"))
    return out


def vitest_findings(f, added, removed):
    out = []
    keys = re.compile(r"\b(thresholds?|lines|branches|functions|statements|exclude|coverage)\b")
    gone = Counter(squeeze(t) for g, t in removed if g == f)
    for g, n, t in added:
        if g == f and keys.search(t):
            if gone[squeeze(t)] > 0:
                gone[squeeze(t)] -= 1
                continue
            out.append(("coverage", f, n, f"{squeeze(t)} (змінено)"))
    return out


def config_findings(wt, base, added, removed, files):
    out = []
    for f, old_path in files.items():
        name = os.path.basename(f)
        if re.fullmatch(r"tsconfig[\w.-]*\.json", name):
            text = cur_text(wt, f)
            out += tsconfig_findings(f, jsonc(base_text(wt, base, old_path or f)) if old_path else {}, jsonc(text), text)
        elif name == "angular.json":
            text = cur_text(wt, f)
            out += angular_findings(f, jsonc(base_text(wt, base, old_path or f)) if old_path else {}, jsonc(text), text)
        elif re.fullmatch(r"eslint\.config\.\w+|\.eslintrc(\.\w+)?", name):
            out += eslint_findings(f, added, removed, cur_text(wt, f))
        elif re.fullmatch(r"(vitest|vite)\.config\.\w+", name):
            out += vitest_findings(f, added, removed)
    return out


def main(argv):
    if len(argv) != 2:
        print("usage: floor_guard.py <worktree> <base sha>", file=sys.stderr)
        return 2
    wt, base = argv
    added, removed, files = diff_lines(wt, base)
    found = line_findings(added, removed) + config_findings(wt, base, added, removed, files)
    for cat, f, n, t in found:
        t = re.sub(r"\s+", " ", t)
        print(f"{cat}\t{f}\t{n}\t{t[:120]}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
