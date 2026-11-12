#!/usr/bin/env python3
"""rule_scan.py <worktree> <base sha> <file>… — project rules a reviewer used to catch, checked on the ADDED lines
of the ticket's changed .ts and .html files (fe-check.sh step_lint). One hit per line: `<file>:<line> — rules/<rule>.md (<check>)`.
Exit 0 clean · 1 hits · 2 usage. WHY: rationale/fe-check.md § L-120. Selftest: tests/rule_scan-selftest.sh.

Added lines: `git diff --unified=0 <base>` of the worktree as it is on disk (staged + unstaged); an untracked file
is all added. Specs (*.spec.ts) are skipped (the reviewer reads them).
  deep-relative  an import specifier starting `../../` that lands in another top-level `src/app/<dir>` than the
                 importing file's (rules/code-naming-structure.md — path aliases across feature boundaries)
  effect-writes  inside an `effect(` callback (parentheses matched, strings and comments masked) a `patchState(`
                 or a `.set(` / `.update(` on a signal the file declares (`signal(` `model(` `linkedSignal(`)
                 (rules/code-async-signals.md — an effect never writes signals)
  inline-styles  a `styles:` key inside `@Component(…)` on an added line of a .ts file (rules/code-component-patterns.md —
                 all styles live in the component's .scss; ISTL-7951)
  defer-error    a `@defer` block on an added line (a .html template, or an inline template in a .ts) that has a
                 `@placeholder` but no `@error` (rules/code-component-patterns.md — `@error` renders what the block
                 replaces; ISTL-7958: a chunk that never loaded left an empty 700px reserve)
"""
import os
import posixpath
import re
import subprocess
import sys

SPEC = re.compile(r"\.spec\.ts$")
IMPORT = re.compile(r"""(?:\bfrom\s*|\bimport\s*\(\s*|^\s*import\s+)(['"])(\.\./\.\./[^'"]*)\1""")
EFFECT = re.compile(r"(?<![\w$])effect\s*(?:<[^>()]*>)?\s*\(")
SIGNAL_DECL = re.compile(r"([A-Za-z_$][\w$]*)\s*(?::[^=;]+)?=\s*(?:signal|model|linkedSignal)\s*(?:<[^;]*?>)?\s*\(")


def git(wt, *args):
    return subprocess.run(["git", "-C", wt, *args], capture_output=True, text=True).stdout


def added_lines(wt, base, files):
    """{file: set(line numbers)} — the added lines per file."""
    out = {f: set() for f in files}
    untracked = set(git(wt, "ls-files", "--others", "--exclude-standard", "--", *files).split("\n")) - {""}
    tracked = [f for f in files if f not in untracked]
    cur = None
    if tracked:
        for line in git(wt, "diff", "--no-color", "--no-ext-diff", "--unified=0", base, "--", *tracked).split("\n"):
            if line.startswith("+++ "):
                p = line[4:]
                cur = p[2:] if p.startswith("b/") else None
            elif line.startswith("@@") and cur in out:
                m = re.match(r"@@ -\S+ \+(\d+)(?:,(\d+))? @@", line)
                start, n = int(m.group(1)), int(m.group(2) or "1")
                out[cur].update(range(start, start + n))
    for f in untracked:
        try:
            with open(os.path.join(wt, f), encoding="utf-8", errors="replace") as fh:
                out[f].update(range(1, fh.read().count("\n") + 2))
        except OSError:
            pass
    return out


def mask(src):
    """strings, template literals and comments → spaces (newlines kept), so brackets and calls inside them do not count"""
    o, i, n = list(src), 0, len(src)
    while i < n:
        c = src[i]
        if c == "/" and i + 1 < n and src[i + 1] == "/":
            j = src.find("\n", i)
            j = n if j < 0 else j
        elif c == "/" and i + 1 < n and src[i + 1] == "*":
            j = src.find("*/", i + 2)
            j = n if j < 0 else j + 2
        elif c in "'\"`":
            j = i + 1
            while j < n and src[j] != c and not (c != "`" and src[j] == "\n"):
                j += 2 if src[j] == "\\" else 1
            j = min(j + 1, n)
            for k in range(i + 1, j - 1):
                if o[k] != "\n":
                    o[k] = " "
            i = j
            continue
        else:
            i += 1
            continue
        for k in range(i, j):
            if o[k] != "\n":
                o[k] = " "
        i = j
    return "".join(o)


def line_of(src, pos):
    return src.count("\n", 0, pos) + 1


def deep_relative(path, lines, added):
    parts = path.split("/")
    if len(parts) < 4 or parts[0] != "src" or parts[1] != "app":
        return []
    hits = []
    for no, text in enumerate(lines, 1):
        if no not in added:
            continue
        for m in IMPORT.finditer(text):
            target = posixpath.normpath(posixpath.join(posixpath.dirname(path), m.group(2))).split("/")
            if len(target) >= 3 and target[0] == "src" and target[1] == "app" and target[2] != parts[2]:
                hits.append((no, "code-naming-structure", "deep-relative"))
    return hits


def effect_writes(src, added):
    masked = mask(src)
    signals = set(SIGNAL_DECL.findall(masked))
    names = "|".join(re.escape(s) for s in sorted(signals))
    write = re.compile(r"(?<![\w$.])patchState\s*\(" + (r"|(?<![\w$])(?:this\.)?(?:" + names + r")\s*\.\s*(?:set|update)\s*\(" if names else ""))
    hits, seen = [], set()
    for m in EFFECT.finditer(masked):
        depth, j = 1, m.end()
        while j < len(masked) and depth:
            depth += {"(": 1, ")": -1}.get(masked[j], 0)
            j += 1
        for w in write.finditer(masked, m.end(), j):
            no = line_of(masked, w.start())
            if no in added and no not in seen:
                seen.add(no)
                hits.append((no, "code-async-signals", "effect-writes"))
    return hits


STYLES = re.compile(r"(?<![\w$.])styles\s*:")
COMPONENT = re.compile(r"@Component\s*\(")
DEFER = re.compile(r"@defer\b")
DEFER_TAIL = re.compile(r"\s*@(placeholder|loading|error)\b")


def inline_styles(src, added):
    masked = mask(src)
    lines = set()
    for c in COMPONENT.finditer(masked):   # only inside the decorator's own parentheses
        depth, j = 1, c.end()
        while j < len(masked) and depth:
            depth += {"(": 1, ")": -1}.get(masked[j], 0)
            j += 1
        lines.update(line_of(masked, m.start()) for m in STYLES.finditer(masked, c.end(), j))
    return [(no, "code-component-patterns", "inline-styles") for no in sorted(lines) if no in added]


def block_end(src, i):
    """src[i:] starts (after spaces) with an optional `(…)` then `{…}` — the index after the closing brace, or -1"""
    n = len(src)
    while i < n and src[i].isspace():
        i += 1
    if i < n and src[i] == "(":
        depth = 0
        while i < n:
            depth += {"(": 1, ")": -1}.get(src[i], 0)
            i += 1
            if depth == 0:
                break
        while i < n and src[i].isspace():
            i += 1
    if i >= n or src[i] != "{":
        return -1
    depth = 0
    while i < n:
        depth += {"{": 1, "}": -1}.get(src[i], 0)
        i += 1
        if depth == 0:
            return i
    return -1


def defer_error(src, added):
    src = re.sub(r"<!--.*?-->", lambda m: re.sub(r"[^\n]", " ", m.group(0)), src, flags=re.S)
    hits = []
    for m in DEFER.finditer(src):
        no = line_of(src, m.start())
        j = block_end(src, m.end())
        if no not in added or j < 0:
            continue
        tails = set()
        while True:
            t = DEFER_TAIL.match(src, j)
            if not t:
                break
            k = block_end(src, t.end())
            if k < 0:
                break
            tails.add(t.group(1))
            j = k
        if "placeholder" in tails and "error" not in tails:
            hits.append((no, "code-component-patterns", "defer-error"))
    return hits


def scan(wt, base, files):
    files = [f for f in files if (f.endswith(".ts") or f.endswith(".html")) and not SPEC.search(f) and os.path.isfile(os.path.join(wt, f))]
    if not files:
        return []
    added = added_lines(wt, base, files)
    out = []
    for f in files:
        if not added[f]:
            continue
        with open(os.path.join(wt, f), encoding="utf-8", errors="replace") as fh:
            src = fh.read()
        if f.endswith(".html"):
            hits = defer_error(src, added[f])
        else:
            hits = (deep_relative(f, src.split("\n"), added[f]) + effect_writes(src, added[f])
                    + inline_styles(src, added[f]) + defer_error(src, added[f]))
        out += [f"{f}:{no} — rules/{rule}.md ({check})" for no, rule, check in sorted(hits)]
    return out


def main(argv):
    if len(argv) < 3:
        print("usage: rule_scan.py <worktree> <base sha> <file>…", file=sys.stderr)
        return 2
    hits = scan(argv[1], argv[2], argv[3:])
    for h in hits:
        print(h)
    return 1 if hits else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
