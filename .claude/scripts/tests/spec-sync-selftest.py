#!/usr/bin/env python3
"""spec-sync-selftest.py — drives spec-sync.sh through synthetic deltas in a temp dir (no ticket, ~2 s).

Run after touching spec-sync.sh / spec_sync.py:  python3 -I .claude/scripts/tests/spec-sync-selftest.py
Every case builds its own specs/ + scenarios.md, so nothing under .claude/specs/ or .claude/work/ is read or written.
"""
import atexit
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SYNC = os.path.join(HERE, "..", "close", "spec-sync.sh")
PASS, FAIL = 0, 0

SPEC = """# Capability: Demo
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: Alpha
The page SHALL show alpha.

#### Scenario: Alpha shows
- Given a user · When the page loads · Then alpha is shown

_Provenance:_ ISTL-1 · `alpha.component.spec.ts` · unit

### Requirement: Beta
The page SHALL show beta.

#### Scenario: Beta shows
- Given a user · When the page loads · Then beta is shown

_Provenance:_ ISTL-2 · verify · running app `/beta`

## Known gaps (deliberate, not yet derivable)
- nothing yet
"""

README = """# Capability specs

## Registry

| Capability | Requirements | Last-synced ticket | Date |
|------------|--------------|--------------------|------|
| `demo` | 2 | ISTL-2 | 2026-01-01 |
| `other` | 1 | ISTL-3 | 2026-01-02 |
"""


def delta(body, cap="demo", new=False, spec_map=""):
    head = f"**Capability: {cap}** (spec: `.claude/specs/{cap}/spec.md`{' · _new_' if new else ''})\n\n"
    return head + body + ("\n## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n" + spec_map if spec_map else "")


def run(d, *args):
    p = subprocess.run(["bash", SYNC, "ISTL-9", *args, "--specs", f"{d}/specs", "--work", f"{d}/work",
                        "--out", f"{d}/out", "--date", "2026-10-15"], capture_output=True, text=True)
    return p.returncode, p.stdout.strip().split("\n")[-1], p.stdout


def setup(scen, spec=SPEC, cap="demo"):
    d = tempfile.mkdtemp(prefix="spec-sync-selftest.")
    atexit.register(shutil.rmtree, d, True)
    os.makedirs(f"{d}/specs/{cap}", exist_ok=True)
    os.makedirs(f"{d}/work", exist_ok=True)
    if spec is not None:
        open(f"{d}/specs/{cap}/spec.md", "w").write(spec)
    open(f"{d}/specs/README.md", "w").write(README)
    open(f"{d}/work/scenarios.md", "w").write(scen)
    return d


def case(name, cond, detail=""):
    global PASS, FAIL
    if cond:
        PASS += 1
        print(f"  ok   {name}")
    else:
        FAIL += 1
        print(f"  🔴   {name}  {detail[:300]}")


def cand(d, cap="demo"):
    return open(f"{d}/out/{cap}.spec.md").read()


# 1 — ADDED goes before «Known gaps», blank-line layout, provenance from the spec map
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nThe page SHALL show gamma.\n#### Scenario: Gamma shows\n- Given a user · When x · Then gamma\n#### Scenario: Gamma hides\n- Given y · Then no gamma\n",
                spec_map="| Gamma · Gamma shows | AC1 | ★ unit | `src/app/x/gamma.component.spec.ts` (component) | x |\n"
                         "| Gamma · Gamma hides | AC1 | verify·e2e | `new UI-DEMO-FLOW-01` · page | y |\n"
                         "| Gamma · Gamma hides | AC1 | check | `grep -rn \"a|b\" <worktree>/src/app` | 0 hits |\n"))
rc, last, out = run(d, "plan", "--ids", "list:UI-DEMO-FLOW-01")
c = cand(d)
case("ADDED: READY", rc == 0 and last.startswith("READY:"), out)
case("ADDED: inserted before «## Known gaps»", c.index("### Requirement: Gamma") < c.index("## Known gaps") and c.index("### Requirement: Beta") < c.index("### Requirement: Gamma"))
case("ADDED: header then statement, blank before each scenario",
     "### Requirement: Gamma\nThe page SHALL show gamma.\n\n#### Scenario: Gamma shows\n- Given a user · When x · Then gamma\n\n#### Scenario: Gamma hides" in c, c)
case("provenance: unit · e2e · check, `|` inside backticks kept, <worktree>/ stripped",
     "_Provenance:_ ISTL-9 · `gamma.component.spec.ts` · unit · ISTL-9 · `UI-DEMO-FLOW-01` · e2e · ISTL-9 · check · `grep -rn \"a|b\" src/app`" in c, c[c.find("_Provenance:_ ISTL-9"):][:300])
case("untouched blocks verbatim", SPEC.split("## Known gaps")[0].strip() in c)
case("registry row bumped", "| `demo` | 3 | ISTL-9 | 2026-10-15 |" in open(f"{d}/out/README.md").read())

# 2 — a new id the e2e branch does not carry is a todo; a deferred one too; a shipped id is e2e
d = setup(delta("## ADDED Requirements\n### Requirement: Delta\nSHALL d.\n#### Scenario: D1\n- x\n#### Scenario: D2\n- y\n",
                spec_map="| Delta · D1 | AC1 | verify·e2e | `new UI-DEMO-FLOW-02` | x |\n| Delta · D2 | AC1 | verify·e2e (test deferred — user) | `new UI-DEMO-FLOW-03` | y |\n"))
rc, last, out = run(d, "plan", "--ids", "list:UI-DEMO-FLOW-03")
c = cand(d)
case("e2e: unshipped new id → e2e-todo (planned)", "ISTL-9 · e2e-todo · `UI-DEMO-FLOW-02` (planned)" in c, c[-300:])
case("e2e: deferred → e2e-todo even when shipped", "ISTL-9 · e2e-todo · `UI-DEMO-FLOW-03` (planned)" in c, c[-300:])

# 3 — MODIFIED keeps other tickets' provenance, replaces its own; _Was:_ kept
d = setup(delta("## MODIFIED Requirements\n### Requirement: Beta\nThe page SHALL show beta twice.\n_Was: once._\n#### Scenario: Beta shows twice\n- Given a user · Then beta ×2\n",
                spec_map="| Beta · Beta shows twice | AC1 | unit | `beta.component.spec.ts` | x |\n"))
rc, last, out = run(d, "plan")
c = cand(d)
case("MODIFIED: replaced in place", "SHALL show beta twice" in c and "SHALL show beta.\n" not in c and c.index("Requirement: Beta") < c.index("## Known gaps"))
case("MODIFIED: _Was:_ paragraph kept", "The page SHALL show beta twice.\n\n_Was: once._\n\n#### Scenario" in c, c)
case("MODIFIED: other ticket's segment kept first", "_Provenance:_ ISTL-2 · verify · running app `/beta` · ISTL-9 · `beta.component.spec.ts` · unit" in c, c)

# 4 — REMOVED deletes the block without leaving a double blank line
d = setup(delta("## REMOVED Requirements\n### Requirement: Alpha\n_Removed — reason: gone._\n"))
rc, last, out = run(d, "plan")
c = cand(d)
case("REMOVED: block gone, registry count 1", "Requirement: Alpha" not in c and "| `demo` | 1 |" in open(f"{d}/out/README.md").read())
case("REMOVED: no double blank lines", "\n\n\n" not in c)

# 5 — phantoms and duplicates are refused
for kind in ("MODIFIED", "REMOVED"):
    d = setup(delta(f"## {kind} Requirements\n### Requirement: Nope\nSHALL nope.\n"))
    rc, last, out = run(d, "plan")
    case(f"phantom {kind} → REFUSED, exit 2", rc == 2 and last.startswith("REFUSED:") and "phantom" in last, out)
d = setup(delta("## ADDED Requirements\n### Requirement: Alpha\nSHALL a.\n"))
rc, last, out = run(d, "plan")
case("ADDED of an existing name → REFUSED", rc == 2 and "already exists" in last, out)
rc, last, out = run(d, "plan", "--resync")
case("--resync replaces it: one block, old text gone", rc == 0 and "SHALL a." in cand(d) and cand(d).count("### Requirement: Alpha") == 1
     and "The page SHALL show alpha." not in cand(d), out)

# 6 — non-canonical heading refused
d = setup(delta("## ADDED Requirement\n### Requirement: X\nSHALL x.\n"))
rc, last, out = run(d, "plan")
case("non-canonical «## ADDED Requirement» → REFUSED", rc == 2 and "non-canonical" in last, out)

# 7 — a new capability: skeleton, registry row added; without _new_ → NEEDS-DECISION
d = setup(delta("## ADDED Requirements\n### Requirement: First\nSHALL f.\n#### Scenario: F\n- f\n", cap="brand-new-cap", new=True,
                spec_map="| First · F | AC1 | unit | `f.spec.ts` | x |\n"), spec=None, cap="brand-new-cap")
rc, last, out = run(d, "plan")
c = cand(d, "brand-new-cap")
case("new capability: skeleton title", c.startswith("# Capability: Brand new cap\n> Living behavioral spec") and "## Requirements\n\n### Requirement: First\nSHALL f." in c, c)
case("new capability: registry row appended after the last row", open(f"{d}/out/README.md").read().rstrip().endswith("| `brand-new-cap` | 1 | ISTL-9 | 2026-10-15 |"))
d = setup(delta("## ADDED Requirements\n### Requirement: First\nSHALL f.\n#### Scenario: F\n- f\n", cap="nameless",
                spec_map="| First · F | AC1 | unit | `f.spec.ts` | x |\n"), spec=None, cap="nameless")
rc, last, out = run(d, "plan")
case("new capability without _new_ → NEEDS-DECISION", last.startswith("NEEDS-DECISION"), out)
case("… and the warning is the _new_ one (the row exists)", "does not say _new_" in out and "no spec-map row" not in out, out)
d = setup(delta("## ADDED Requirements\n### Requirement: Lonely\nSHALL l.\n"))
rc, last, out = run(d, "plan")
case("a requirement without a spec-map row → warned", "no spec-map row" in out and last.startswith("NEEDS-DECISION"), out)

# 8 — apply: refuses on a changed input, writes on a fresh plan, the re-plan then refuses the duplicate
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nSHALL g.\n#### Scenario: G\n- g\n", spec_map="| Gamma · G | AC1 | unit | `g.spec.ts` | x |\n"))
run(d, "plan")
open(f"{d}/specs/demo/spec.md", "a").write("\n")
rc, last, out = run(d, "apply")
case("apply after the spec moved → REFUSED", rc == 2 and "changed since the plan" in last, out)
run(d, "plan")
rc, last, out = run(d, "apply")
spec_now = open(f"{d}/specs/demo/spec.md").read()
case("apply on a fresh plan → APPLIED, spec + registry written", rc == 0 and last.startswith("APPLIED:") and "Requirement: Gamma" in spec_now
     and "| `demo` | 3 | ISTL-9 |" in open(f"{d}/specs/README.md").read(), out)
rc, last, out = run(d, "plan")
case("re-plan after apply → REFUSED duplicate (the sync is not repeated)", rc == 2 and "already exists" in last, out)
rc, last, out = run(d, "apply")
case("apply of a stale plan after apply → REFUSED", rc == 2, out)

# 9 — idempotent planning: the same inputs give the same candidate
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nSHALL g.\n"))
run(d, "plan")
a1 = cand(d)
run(d, "plan")
case("plan twice → identical candidate", a1 == cand(d))

# 10 — spec-map rows that abbreviate the requirement are owned by scenario name / shared head
d = setup(delta("## ADDED Requirements\n### Requirement: The option list is fetched once per session\nSHALL o.\n#### Scenario: Cached\n- c\n#### Scenario: Refetch\n- r\n",
                spec_map="| Option list fetched once · Cached | AC1 | unit | `o.spec.ts` | x |\n| Option list fetched once · Logout clears it | AC1 | unit | same spec | x |\n"
                         "| … · Refetch | AC1 | check | `npm run x` | x |\n"))
rc, last, out = run(d, "plan")
c = cand(d)
case("abbreviated rows: owned by scenario / shared head, «same spec» inherits the file",
     last.startswith("READY:") and "ISTL-9 · `o.spec.ts` · unit · ISTL-9 · check · `npm run x`" in c, out + c[-200:])

# 12 — one capability in two sections folds BOTH into one candidate (review 2026-10-15: the second used to win)
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nSHALL g.\n") + "\n" +
          delta("## MODIFIED Requirements\n### Requirement: Beta\nSHALL b2.\n"))
rc, last, out = run(d, "plan")
c = cand(d)
case("capability named twice: ADDED and MODIFIED both in the candidate", "Requirement: Gamma" in c and "SHALL b2." in c and "+1 ~1" in last, out)
case("registry rows are in diff.md (the gate sees what apply writes)", "README.md" in open(f"{d}/out/diff.md").read())

# 13 — one requirement name in two capabilities: the scenario name picks the owner
two = (delta("## MODIFIED Requirements\n### Requirement: Alpha\nSHALL a2.\n#### Scenario: Alpha twice\n- x\n") + "\n" +
       "**Capability: other** (spec: `.claude/specs/other/spec.md` · _new_)\n\n## ADDED Requirements\n### Requirement: Alpha\nSHALL oa.\n#### Scenario: Other alpha\n- y\n" +
       "\n## Spec map\n| Requirement · Scenario | AC | Route | Target | Assert via |\n|---|---|---|---|---|\n"
       "| Alpha · Alpha twice | AC1 | unit | `demo-alpha.spec.ts` | x |\n| Alpha · Other alpha | AC1 | unit | `other-alpha.spec.ts` | y |\n")
d = setup(two)
rc, last, out = run(d, "plan")
cd, co = cand(d), cand(d, "other")
case("same name in two capabilities: each gets its own row's proof",
     "`demo-alpha.spec.ts` · unit" in cd and "other-alpha" not in cd and "`other-alpha.spec.ts` · unit" in co, out + cd[-200:] + co[-200:])

# 14 — a fenced block inside a requirement keeps its `## ` line as text, the next requirement survives
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nSHALL g.\n```bash\n## not a heading\n```\n### Requirement: Delta\nSHALL d.\n"))
rc, last, out = run(d, "plan")
c = cand(d)
case("fenced `## ` line is text; the requirement after the fence is kept", "## not a heading" in c and "Requirement: Delta" in c and "+2 ~0" in last, out)

# 15 — a check row whose backticks hold a path, not a command, is stamped with its text
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nSHALL g.\n#### Scenario: G\n- g\n",
                spec_map="| Gamma · G | AC1 | check | response size of `/providers/all` | ≤ 50 KB |\n"))
rc, last, out = run(d, "plan")
case("check without a command span → its target text, not `/providers/all` as a command",
     "ISTL-9 · check · response size of `/providers/all`" in cand(d), cand(d)[-200:])

# 16 — second review 2026-10-15: apply integrity, contradictions, layout, registry
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nSHALL g.\n#### Scenario: G\n- g\n", spec_map="| Gamma · G | AC1 | unit | `g.spec.ts` | x |\n"))
run(d, "plan")
open(f"{d}/out/demo.spec.md", "a").write("injected after the gate\n")
rc, last, out = run(d, "apply")
case("apply of an edited candidate → REFUSED", rc == 2 and "changed after the plan" in last and "injected" not in open(f"{d}/specs/demo/spec.md").read(), out)
run(d, "plan")
open(f"{d}/work/verify.md", "w").write("- authored: UI-DEMO-FLOW-09\n")
rc, last, out = run(d, "apply")
case("verify.md changed after the plan → REFUSED (it feeds provenance)", rc == 2 and "verify.md" in last, out)
open(f"{d}/out/plan.json", "w").write("{not json")
rc, last, out = run(d, "apply")
case("corrupt plan.json → REFUSED line, no traceback", rc == 2 and last.startswith("REFUSED:") and "Traceback" not in out, out)

d = setup(delta("## MODIFIED Requirements\n### Requirement: Beta\nSHALL b2.\n\n## REMOVED Requirements\n### Requirement: Beta\n_Removed — x._\n"))
rc, last, out = run(d, "plan")
case("the same name MODIFIED and REMOVED → REFUSED", rc == 2 and "both MODIFIED and REMOVED" in last, out)
d = setup(delta("## MODIFIED Requirements\n### Requirement: Beta\n"))
rc, last, out = run(d, "plan")
case("a MODIFIED with no text → REFUSED (it would wipe the requirement)", rc == 2 and "no statement" in last, out)

notes = SPEC.replace("## Known gaps", "### Notes (hand-written)\nkeep me\n\n## Known gaps")
d = setup(delta("## REMOVED Requirements\n### Requirement: Beta\n_Removed — x._\n"), spec=notes)
rc, last, out = run(d, "plan")
case("a `### ` heading after a removed requirement survives", "### Notes (hand-written)\nkeep me" in cand(d) and "Requirement: Beta" not in cand(d), cand(d))

gaps = SPEC.replace("_Provenance:_ ISTL-1 · `alpha.component.spec.ts` · unit\n", "_Provenance:_ ISTL-1 · `alpha.component.spec.ts` · unit\n\n\n")
d = setup(delta("## MODIFIED Requirements\n### Requirement: Beta\nSHALL b2.\n"), spec=gaps)
rc, last, out = run(d, "plan")
case("untouched lines byte for byte (three blank lines stay three)", "`alpha.component.spec.ts` · unit\n\n\n\n### Requirement: Beta" in cand(d), cand(d)[:600])

intro = SPEC.split("### Requirement: Alpha")[0] + "Intro paragraph of the capability.\n"
d = setup(delta("## ADDED Requirements\n### Requirement: First\nSHALL f.\n"), spec=intro)
rc, last, out = run(d, "plan")
c = cand(d)
case("ADDED into a spec without requirements lands after its intro", c.index("Intro paragraph") < c.index("### Requirement: First"), c)

d = setup(delta("## REMOVED Requirements\n### Requirement: Alpha\n_Removed — x._\n"))
run(d, "plan"); run(d, "apply")
rc, last, out = run(d, "plan", "--resync")
case("--resync after an applied REMOVED → not a phantom", rc == 0 and "already gone" in out, out)

reg = README.replace("| Date |", "| Date | Owner |").replace("|------|", "|------|-------|").replace("| 2026-01-01 |", "| 2026-01-01 | qa |")
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nSHALL g.\n"))
open(f"{d}/specs/README.md", "w").write(reg)
run(d, "plan")
case("a registry with an extra column keeps it", "| `demo` | 3 | ISTL-9 | 2026-10-15 | qa |" in open(f"{d}/out/README.md").read(), open(f"{d}/out/README.md").read())
d = setup(delta("## ADDED Requirements\n### Requirement: Gamma\nSHALL g.\n"))
os.remove(f"{d}/specs/README.md")
rc, last, out = run(d, "plan")
case("no registry README → NEEDS-DECISION", last.startswith("NEEDS-DECISION") and "registry rows are not bumped" in out, out)
p2 = subprocess.run(["bash", SYNC, "ISTL-9", "plan", "--scenarios", f"{d}/work/scenarios.md", "--specs", f"{d}/specs"], capture_output=True, text=True)
case("--scenarios without --out → REFUSED (never writes a live work dir)", p2.returncode == 2 and "--out" in p2.stdout, p2.stdout)

# 11b — a delta without any requirement section is not READY
d = setup(delta("Already true: everything.\n"))
rc, last, out = run(d, "plan")
case("no ADDED/MODIFIED/REMOVED at all → NEEDS-DECISION", last.startswith("NEEDS-DECISION (nothing to fold)"), out)

# 11 — no scenarios.md → SKIP; bad usage → exit 1
d = setup("")
os.remove(f"{d}/work/scenarios.md")
rc, last, out = run(d, "plan")
case("no scenarios.md → SKIP", rc == 0 and last.startswith("SKIP:"), out)
p = subprocess.run(["bash", SYNC, "nokey", "plan"], capture_output=True, text=True)
case("bad usage → exit 1, ERROR line", p.returncode == 1 and p.stdout.strip().startswith("ERROR"), p.stdout + p.stderr)

print(f"\nspec-sync selftest: {PASS} passed · {FAIL} failed")
sys.exit(1 if FAIL else 0)
