#!/usr/bin/env python3
"""e2e-affected.py — which specs of the company e2e repo a ticket must run, and why.

Called by e2e.sh (never by hand in a phase). Three questions, one per mode:

  own  <e2e-worktree>                  specs the ticket's e2e branch adds or changes, plus every spec that
                                       imports a Page Object / helper the branch changed (a POM edit can
                                       break a test nobody touched)
  fe   <fe-worktree> <e2e-tree>        specs the FE diff can break: the FE diff's selectors, test hooks,
                                       visible texts and routes, looked up in the e2e repo's Page Objects
                                       and UI specs, then followed to the specs that import those objects
  ticket <fe-worktree> <e2e-tree>      own ∪ fe — the CANDIDATE list `e2e.sh affected <KEY>` shows the
                                       planner; since 2026-10-15 no phase runs it as a scope
  planned <plan.md> <e2e-tree>         the specs plan.md names under `### e2e to check` (a spec path, or a
                                       test id resolved to the spec that holds it) — the person approved
                                       them at the Plan gate; `e2e.sh run ticket` = own ∪ planned

Output: one `SPEC <path> ← <reason>` line per spec (paths relative to the e2e tree), then `TOTAL <n>`.
`--paths` prints only the spec paths, one per line (what e2e.sh hands to playwright).

Why a heuristic and not "run everything" (user, 2026-10-12): testing one ticket must not mean running the
whole suite every time — only the ticket's own tests and the tests its change can break. The lookup is
deliberately generous (a token match is a candidate, not a verdict); the verify agent judges a red.
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

UI_PART = "/UI/"
# Only hooks a locator is built from. `id` / `name` are left out: their values ('user', 'status') are
# words every spec contains, and they flooded the list with false candidates on the first try.
ATTR_RE = re.compile(
    r"""(?:data-test(?:id)?|formControlName|formcontrolname|aria-label|placeholder)\s*=\s*["']([^"'{}]{2,80})["']"""
)
TAG_RE = re.compile(r"</?(app-[a-z0-9-]+|istl-[a-z0-9-]+)")
TEXT_RE = re.compile(r">\s*([^<>{}\n]{3,60}?)\s*<")
SELECTOR_RE = re.compile(r"""selector\s*:\s*['"]([a-z][a-z0-9-]*)['"]""")
ROUTE_RE = re.compile(r"""path\s*:\s*['"]([a-z0-9][a-z0-9/:_-]{1,60})['"]""")
IMPORT_RE = re.compile(r"""from\s+['"]([^'"]+)['"]""")
# Button words every dialog has: as a removed text they matched `pages/common/pop-ups.ts`, which every
# spec imports, and turned one admin-page edit into "run the whole UI suite" (ISTL-7683, first try).
GENERIC_TEXTS = {"Yes", "No", "OK", "Ok", "Save", "Cancel", "Close", "Delete", "Edit", "Submit", "Next",
                 "Back", "Done", "Confirm", "Continue", "Apply", "Remove", "Add", "Update", "Create"}


def git(cwd: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(cwd), *args], capture_output=True, text=True, check=False).stdout


def base_of(tree: Path) -> str:
    return git(tree, "merge-base", "origin/main", "HEAD").strip() or "origin/main"


def changed_files(tree: Path) -> list[str]:
    """Tracked changes vs the merge-base (committed or not) + untracked files — nothing is committed before Push (/dev-push)."""
    base = base_of(tree)
    names = set(git(tree, "diff", "--name-only", "-z", base).split("\0"))   # «LeadFeed page/…»: paths carry spaces (L-097)
    names |= set(git(tree, "ls-files", "-z", "--others", "--exclude-standard").split("\0"))
    names.discard("")
    return sorted(names)


# ------------------------------------------------------------------ the e2e repo's use graph

SOURCE_DIRS = ("pages", "utils", "tests", "data", "data-providers", "generators", "dto", "config")
EXPORT_RE = re.compile(   # `export async function` too: the helpers under utils/ are mostly async (missed before 2026-10-18)
    r"export\s+(?:default\s+)?(?:abstract\s+)?(?:async\s+)?(?:class|const|function|interface|type|enum|let)\s+([A-Za-z_]\w*)"
)


def ts_files(e2e: Path, sub: str) -> list[Path]:
    return [p for p in (e2e / sub).rglob("*.ts") if "node_modules" not in p.parts]


def specs_reaching(e2e: Path, touched: dict[Path, str]) -> dict[str, str]:
    """touched = {file: reason} → {spec rel path: reason}. Follows USE, not folders: a file that names a class
    or function a touched file exports is touched too, until only specs are left. Folder granularity was
    tried first and failed — every Page Object imports `pages/common`, so one dialog edit reached every spec."""
    texts = {f: f.read_text(errors="replace") for d in SOURCE_DIRS for f in ts_files(e2e, d)}
    reach = dict(touched)
    frontier = list(touched)
    while frontier:
        f = frontier.pop()
        if f.name.endswith(".spec.ts"):
            continue
        names = sorted(set(EXPORT_RE.findall(texts.get(f, ""))))
        if not names:
            continue
        pat = re.compile(r"\b(?:" + "|".join(map(re.escape, names)) + r")\b")
        for g, t in texts.items():
            # index.ts only re-exports: naming a class there is not using it
            if g in reach or g == f or g.name == "index.ts":
                continue
            if pat.search(t):
                reach[g] = reach[f]
                frontier.append(g)
    return {str(f.relative_to(e2e)): why for f, why in reach.items() if f.name.endswith(".spec.ts")}


# ------------------------------------------------------------------ own

# A member-opening line: modifiers, then a name followed by `(` `<` `:` `=` — or a top-level function/class/const.
DECL_RE = re.compile(
    r"^\s*(?:(?:export|default|public|private|protected|static|readonly|async|abstract|override|declare)\s+)*"
    r"(?:(?:get|set)\s+)?(?:(?:class|function|const|let|var|interface|type|enum)\s+)?([A-Za-z_$][\w$]*)\s*[(<:=]"
)
STMT_RE = re.compile(r"^\s*(?:(?:await|if|for|while|return|switch|try|catch|throw|else|new)\b|this\.|super\.|[\}\)\]])")
EXTENDS_RE = re.compile(r"\bclass\s+\w+\s+extends\s+([A-Za-z_$][\w$]*)")


def _indent(line: str) -> int:
    return len(line) - len(line.lstrip(" \t").replace("\t", "    ")) if line.startswith("\t") else len(line) - len(line.lstrip(" "))


def indent_unit(text: str) -> int:
    """The file's own indent step (this repo: 4 spaces; two files use 2) — the smallest positive indent of a
    non-comment line. Nothing indented → 4."""
    steps = [_indent(l) for l in text.splitlines()
             if l.strip() and not l.lstrip().startswith(("*", "//", "/*")) and _indent(l) > 0]
    return min(steps) if steps else 4


def parent_text(e2e: Path, text: str) -> str:
    """The source of the class this file extends (searched in the repo's source dirs) — a new member that already
    exists there is an OVERRIDE, and overriding changes what every importer gets."""
    m = EXTENDS_RE.search(text)
    if not m:
        return ""
    want = re.compile(r"\bclass\s+%s\b" % re.escape(m.group(1)))
    for d in SOURCE_DIRS:
        for f in ts_files(e2e, d):
            t = f.read_text(errors="replace")
            if want.search(t):
                return t
    return ""


def additive_only(e2e: Path, rel: str) -> int | None:
    """None = the edit can break an importer: a line changed or removed, something added inside an existing body,
    a new member that overrides one of the parent class. Else the number of added lines: the file only GAINED
    members — a new method on a Page Object, a new helper, a new export — which no existing spec calls yet, so
    its importers cannot be broken by it (ISTL-7787: one appended method on `leads-feed.page.ts` pulled 21 specs
    into `own`; the user stopped the run). A file nobody tracked before is additive by definition.

    Shape, per hunk of `git diff -U0`: the first added code line must sit at the file's member depth (≤ one indent
    unit) AND look like a declaration (DECL_RE, not a statement); every deeper line after it is that member's body.
    A statement at member depth (`await …` inside a top-level function) or a body line with no member opened →
    not additive. Heuristic, deliberately conservative: unsure → run the importers."""
    base = base_of(e2e)
    if not git(e2e, "ls-tree", "--name-only", base, "--", rel).strip():
        return len((e2e / rel).read_text(errors="replace").splitlines())
    text = (e2e / rel).read_text(errors="replace")
    unit = indent_unit(text)
    parent = parent_text(e2e, text)
    diff = git(e2e, "diff", "-U0", base, "--", rel)
    added, member_open, open_depth = 0, False, 0
    for l in diff.splitlines():
        if l.startswith("@@"):
            member_open = False
            continue
        if l.startswith(("+++", "---", "diff ", "index ")):
            continue
        if l.startswith("-"):
            return None
        if not l.startswith("+"):
            continue
        body = l[1:]
        added += 1
        if not body.strip() or body.lstrip().startswith(("*", "//", "/*")):
            continue
        depth = _indent(body)
        if re.fullmatch(r"[\s\}\)\];,]+", body):
            continue                        # a closer (`}` / `});`) ends the member that opened above
        if member_open and depth > open_depth:
            continue                        # the body of the member that opened above
        if depth > unit:
            return None                     # deeper than a member's line and no member opened: inside an existing body
        m = DECL_RE.match(body)
        bare_call = m and not re.match(r"^\s*(?:export|public|private|protected|static|readonly|async|abstract|override|declare|class|function|const|let|var|interface|type|enum|get|set)\b", body) \
            and re.match(r"^\s*[A-Za-z_$][\w$]*\s*\(.*\)\s*;\s*$", body)
        if not m or bare_call or STMT_RE.match(body) or (depth > 0 and re.match(r"^\s*(?:const|let|var)\b", body)):
            return None                     # a statement at member depth: inside an existing top-level body
        name = m.group(1)
        if parent and re.search(r"\b%s\s*[(<:=]" % re.escape(name), parent):
            return None                     # overrides a parent member: every importer sees different behavior
        member_open, open_depth = True, depth
    return added


def mode_own(e2e: Path) -> dict[str, str]:
    files = changed_files(e2e)
    out = {f: "added/changed in this ticket's e2e branch" for f in files if f.endswith(".spec.ts")}
    touched: dict[Path, str] = {}
    for f in files:
        if not (f.endswith(".ts") and not f.endswith(".spec.ts") and f.split("/")[0] in SOURCE_DIRS and (e2e / f).exists()):
            continue
        n = additive_only(e2e, f)
        if n is None:
            touched[e2e / f] = f"imports {f}, changed in this ticket's e2e branch"
        else:
            importers = len(specs_reaching(e2e, {e2e / f: ""}))
            print(f"▲ additive-only edit of {f} (+{n} lines, nothing changed or removed) — its {importers} importer spec(s) "
                  f"not run: only the ticket's own specs call the new member", file=sys.stderr)
    for spec, why in specs_reaching(e2e, touched).items():
        out.setdefault(spec, why)
    return out


# ------------------------------------------------------------------ fe

def fe_tokens(fe: Path) -> list[tuple[str, str, str]]:
    """(token, kind, fe file) the FE diff can break: removed/changed attributes, tags, texts, routes, and the
    selector of every component whose template or class changed."""
    base = base_of(fe)
    toks: list[tuple[str, str, str]] = []
    files = [f for f in changed_files(fe) if f.endswith((".html", ".ts")) and not f.endswith(".spec.ts")]
    for f in files:
        path = fe / f
        comp = path if f.endswith(".component.ts") else path.with_name(path.name.replace(".component.html", ".component.ts"))
        if comp.name.endswith(".component.ts") and comp.exists():
            m = SELECTOR_RE.search(comp.read_text(errors="replace"))
            if m:
                toks.append((m.group(1), "selector", f))
        diff = git(fe, "diff", "-U0", base, "--", f)
        removed = [l[1:] for l in diff.splitlines() if l.startswith("-") and not l.startswith("---")]
        for line in removed:
            for v in ATTR_RE.findall(line):
                toks.append((v, "attribute", f))
            for v in TAG_RE.findall(line):
                toks.append((v, "tag", f))
            if f.endswith(".html"):
                for v in TEXT_RE.findall(line):
                    v = v.strip()
                    # one word ('Address', 'Status') names a dozen screens; a phrase names one
                    if " " in v and v not in GENERIC_TEXTS and not v.startswith(("@", "}", "{")):
                        toks.append((v, "text", f))
            if "rout" in f:
                for v in ROUTE_RE.findall(line):
                    toks.append((v, "route", f))
    seen: set[tuple[str, str]] = set()
    uniq = []
    for t in toks:
        if (t[0], t[1]) not in seen:
            seen.add((t[0], t[1]))
            uniq.append(t)
    return uniq


def mentions(text: str, token: str, kind: str) -> bool:
    if kind in ("selector", "tag"):
        return re.search(rf"(?<![a-z0-9-]){re.escape(token)}(?![a-z0-9-])", text) is not None
    if kind == "route":
        return re.search(rf"/{re.escape(token)}(?![a-z0-9-])", text) is not None
    t = re.escape(token)
    if kind == "attribute":
        # a whole string literal (`getByTestId('x')`, `{ name: 'x' }`) or an attribute selector (`[data-test="x"]`)
        return re.search(rf"""(['"`]){t}\1|=\s*\\?["']{t}\\?["']""", text) is not None
    # a visible text counts only as a WHOLE string literal or regex — a word inside a longer string or a
    # comment is not a locator
    return re.search(rf"""(['"`]){t}\1|/\^?{t}\$?/""", text) is not None


def mode_fe(fe: Path, e2e: Path) -> dict[str, str]:
    toks = fe_tokens(fe)
    if not toks:
        return {}
    touched: dict[Path, str] = {}
    out: dict[str, str] = {}
    poms = ts_files(e2e, "pages")
    ui_specs = [p for p in (e2e / "tests").rglob("*.spec.ts") if UI_PART in f"/{p.relative_to(e2e)}"]
    for f in poms + ui_specs:
        text = f.read_text(errors="replace")
        for token, kind, src in toks:
            if mentions(text, token, kind):
                why = f"{f.relative_to(e2e)} uses {kind} '{token}' (fe: {src})"
                if f.name.endswith(".spec.ts"):
                    out.setdefault(str(f.relative_to(e2e)), why)
                else:
                    touched.setdefault(f, why)
                break
    for spec, why in specs_reaching(e2e, touched).items():
        out.setdefault(spec, why)
    return out


# ------------------------------------------------------------------ planned

PLANNED_HEAD = re.compile(r"^#{2,4}\s+e2e (?:to check|at risk)\b", re.I)   # `at risk`: plans before 2026-10-15
SPEC_TOKEN = re.compile(r"[\w@./-]+\.spec\.ts\b")
ID_TOKEN = re.compile(r"\b[A-Z][A-Z0-9]*(?:-[A-Z0-9]+)*-\d+[a-z]?\b")


def mode_planned(plan: Path, e2e: Path) -> dict[str, str] | None:
    """None = neither plan.md nor the scenarios.md beside it has a `### e2e to check` section. The planner
    writes it inside the scenarios block, which /dev-plan cuts into scenarios.md (ISTL-7787: plan.md had
    none, so the approved list never ran) — both files are read."""
    lines, start = [], None
    for f in (plan, plan.with_name("scenarios.md")):
        try:
            lines = f.read_text(encoding="utf-8").splitlines()
        except OSError:
            continue
        start = next((i for i, l in enumerate(lines) if PLANNED_HEAD.match(l)), None)
        if start is not None:
            break
    if start is None:
        return None
    # a spec or id named ON the heading line (`### e2e to check: `a.spec.ts``) counts like a bullet below it
    body = [lines[start].split(":", 1)[1]] if ":" in lines[start] else []
    for l in lines[start + 1:]:
        if re.match(r"^#{1,4}\s", l):
            break
        body.append(l)
    out: dict[str, str] = {}
    specs = [p for p in git(e2e, "ls-files", "--", "*.spec.ts").splitlines() if p]
    for l in body:
        # a backticked path may hold spaces (their folders do: `tests/ISTL/UI/Guest Buy/…`)
        toks = re.findall(r"`([^`]+\.spec\.ts)`", l) or SPEC_TOKEN.findall(l)
        for tok in toks:
            tok = tok.lstrip("./")
            hit = [s for s in specs if s == tok or s.endswith("/" + tok)]
            if len(hit) == 1:
                out.setdefault(hit[0], "named in plan.md § e2e to check")
            else:
                print(f"▲ plan.md § e2e to check: «{tok}» is {'ambiguous' if hit else 'not a spec of the e2e repo'}", file=sys.stderr)
        if SPEC_TOKEN.search(l):
            continue
        for tid in ID_TOKEN.findall(l):
            if re.match(r"^(?:ISTL|PRDT|AC)-", tid):
                continue   # a ticket key or a criterion, not a test id
            hit = [s for s in specs if tid in (e2e / s).read_text(encoding="utf-8", errors="ignore")]
            if len(hit) == 1:
                out.setdefault(hit[0], f"holds {tid}, named in plan.md § e2e to check")
            else:
                print(f"▲ plan.md § e2e to check: test id {tid} {'is in several specs: ' + ', '.join(hit) if hit else 'is in no spec of the e2e repo'}", file=sys.stderr)
    return out


def main(argv: list[str]) -> int:
    paths_only = "--paths" in argv
    argv = [a for a in argv if a != "--paths"]
    if len(argv) < 2 or argv[0] not in ("own", "fe", "ticket", "planned"):
        print(__doc__.strip().split("\n\n")[1], file=sys.stderr)
        return 2
    mode = argv[0]
    if mode == "own":
        res = mode_own(Path(argv[1]))
    elif mode == "planned":
        if len(argv) < 3:
            print("planned needs <plan.md> <e2e-tree>", file=sys.stderr)
            return 2
        planned = mode_planned(Path(argv[1]), Path(argv[2]))
        if planned is None:
            print("no `### e2e to check` section in plan.md or scenarios.md — nothing planned", file=sys.stderr)
            return 4
        res = planned
    else:
        if len(argv) < 3:
            print("fe/ticket need <fe-worktree> <e2e-tree>", file=sys.stderr)
            return 2
        fe, e2e = Path(argv[1]), Path(argv[2])
        res = mode_fe(fe, e2e)
        if mode == "ticket" and (e2e / ".git").exists() and e2e.parent.name == ".worktrees":
            for k, v in mode_own(e2e).items():
                res[k] = v
    for spec in sorted(res):
        print(spec if paths_only else f"SPEC {spec} ← {res[spec]}")
    if not paths_only:
        print(f"TOTAL {len(res)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
