#!/usr/bin/env python3
"""fix_list.py — the one writer of work/<KEY>/fix-list.md (CLI and the why: scripts/check/fix-list.sh).

A fix item exists only for a real defect, and the item says which kind it is by its tag:
  - fe-check · <step>: <error> — <file:line>              a red tsc / lint / suite / build
  - TC<n> · код — <що зробили> → <що побачили> (очікувалось: <що>)   a QA case that failed because of the code
  - R<n> · код — `<file:line>` — <що ламається> — відтворення: <кроки або вхід> — fix: <як>
  - D<n> · код — <екран> <ширина> — <що не так> (очікувалось: <макет | як до>)   design-check: a mismatch a picture shows
                                                           a reviewer's blocking finding with a concrete repro
Anything else (data on dev, the environment, a non-blocking note, a style remark) is refused: it goes into
review.md / verify.md as a note, never into a fix round.

Modes:
  round <work> --from review|check|push [--person]   items on stdin, one per line (`  - …` lines continue the item
                                                     above); writes `## round N — from <src> · <ISO>`; `--from check`
                                                     while a round is open adds its items to that round
  close <work> <verdict>                             `closed: <verdict> · <ISO>` under the open round
  open  <work>                                       print the open round (nothing when none)
  plan  <work>                                       `## plan · <ISO>` — a new plan starts a new count
The cap: at most 2 rounds `from review` after the last `## plan` line; the third needs `--person` (the person's
answer at the review gate). The second needs the failures to fall: when every `TC<n>` of the last review round
fails again, it is refused as `cap — not falling` (also `--person` to pass). An open round is closed `superseded` before a new one opens.
"""
import re
import sys
from datetime import datetime
from pathlib import Path

ITEM = re.compile(r"^- (fe-check|TC\d+|R\d+|D\d+) · ")
CODE_TAG = re.compile(r"^- (TC\d+|R\d+|D\d+) · код — ")
CAP = 2


def now():
    return datetime.now().astimezone().isoformat(timespec="seconds")


def read(p: Path) -> str:
    return p.read_text(encoding="utf-8") if p.exists() else ""


def append(p: Path, text: str, block: str):
    sep = "" if not text else ("\n" if text.endswith("\n") else "\n\n")
    p.write_text(text + sep + block.rstrip("\n") + "\n", encoding="utf-8")


def last_section(text: str):
    parts = re.split(r"(?m)^(?=## )", text)
    return parts[-1] if parts and parts[-1].startswith("## ") else ""


def is_open(text: str) -> bool:
    tail = last_section(text)
    return tail.startswith("## round ") and not re.search(r"(?m)^closed: ", tail)


def review_rounds_since_plan(text: str) -> int:
    """`from review` rounds after the last `## plan` line. A fix-list from before 2026-11-01 has no `## plan`: then only
    rounds in the new item format count — an old round (`- AC<n> · …` items) never spends the new cap."""
    at = [m.end() for m in re.finditer(r"(?m)^## plan · .*$", text)]
    tail = text[at[-1]:] if at else text
    rounds = [r for r in re.split(r"(?m)^(?=## )", tail) if re.match(r"## round \d+ — from review ", r)]
    if at:
        return len(rounds)
    return sum(1 for r in rounds if any(ITEM.match(l) for l in r.splitlines()[1:]))


def last_review_cases(text: str) -> set:
    """The `TC<n>` ids of the last `from review` round after the last `## plan` line (empty when there is none)."""
    at = [m.end() for m in re.finditer(r"(?m)^## plan · .*$", text)]
    tail = text[at[-1]:] if at else text
    rounds = [r for r in re.split(r"(?m)^(?=## )", tail) if re.match(r"## round \d+ — from review ", r)]
    return set(re.findall(r"(?m)^- (TC\d+) · код — ", rounds[-1])) if rounds else set()


def parse_items(lines):
    items, bad = [], []
    for raw in lines:
        line = raw.rstrip()
        if not line.strip():
            continue
        if line.startswith("  - ") and items:
            items[-1] += "\n" + line
            continue
        if not line.startswith("- "):
            line = "- " + line.lstrip("- ").strip()
        if not ITEM.match(line):
            bad.append(f"{line[:90]} — no tag: an item starts `- fe-check · `, `- TC<n> · код — `, `- R<n> · код — ` or `- D<n> · код — `")
            continue
        if not line.startswith("- fe-check · ") and not CODE_TAG.match(line):
            bad.append(f"{line[:90]} — only a code defect is a fix item (`· код — `); data / environment / notes go to the report")
            continue
        items.append(line)
    return items, bad


def main(argv):
    if len(argv) < 2:
        print("ERROR: usage: fix_list.py round|close|open|plan <work-dir> …")
        return 2
    mode, work = argv[0], Path(argv[1])
    p = work / "fix-list.md"
    text = read(p)
    if mode == "open":
        if is_open(text):
            print(last_section(text).rstrip("\n"))
        return 0
    if mode == "plan":
        if is_open(text):
            text += f"closed: superseded by a new plan · {now()}\n"
        append(p, text, f"## plan · {now()}")
        print("WROTE: fix-list.md — a new plan, the round count starts again")
        return 0
    if mode == "close":
        if not is_open(text):
            print("REFUSED: no open fix-list round")
            return 2
        verdict = " ".join(argv[2:]).strip() or "done"
        p.write_text(text + ("" if text.endswith("\n") else "\n") + f"closed: {verdict} · {now()}\n", encoding="utf-8")
        print(f"WROTE: fix-list.md — round closed ({verdict})")
        return 0
    if mode == "round":
        src, person, a = "review", False, argv[2:]
        while a:
            if a[0] == "--from" and len(a) > 1 and a[1] in ("review", "check", "push"):
                src, a = a[1], a[2:]
            elif a[0] == "--person":
                person, a = True, a[1:]
            else:
                print(f"ERROR: unknown argument {a[0]} (round --from review|check|push [--person])")
                return 2
        items, bad = parse_items(sys.stdin.read().splitlines())
        if bad:
            print("\n".join(f"✗ {b}" for b in bad))
            print(f"REFUSED: {len(bad)} line(s) are not fix items — nothing written")
            return 2
        if not items:
            print("REFUSED: no items — a round without a code defect is no round")
            return 2
        n_review = review_rounds_since_plan(text)
        if src == "review" and n_review >= CAP and not person:
            print(f"REFUSED: cap — {n_review} fix rounds from review since the plan; the third is the person's call (--person after their answer)")
            return 2
        # the second round only while it falls (rationale/os-2026-11.md § 8, step 20): every case the last round sent
        # back FAILED (код) again → the fix did not work, another round is a loop — the person's call, like the cap
        prev = last_review_cases(text)
        again = prev & set(re.findall(r"(?m)^- (TC\d+) · код — ", "\n".join(items)))
        if src == "review" and n_review >= 1 and prev and again == prev and not person:
            print(f"REFUSED: cap — not falling: {', '.join(sorted(again, key=lambda t: int(t[2:])))} failed again after the fix round; another round is the person's call (--person after their answer)")
            return 2
        if src == "check" and is_open(text):
            # a red gate inside an open round: its items join that round — superseding it would drop the review items
            p.write_text(text + ("" if text.endswith("\n") else "\n") + "\n".join(items) + "\n", encoding="utf-8")
            print(f"WROTE: fix-list.md — {len(items)} check item(s) added to the open round")
            return 0
        if is_open(text):
            text += f"closed: superseded · {now()}\n"
        n = len(re.findall(r"(?m)^## round ", text)) + 1
        append(p, text, f"## round {n} — from {src} · {now()}\n" + "\n".join(items))
        print(f"WROTE: fix-list.md round {n} — from {src} · {len(items)} item(s){' · person' if person else ''}")
        return 0
    print(f"ERROR: unknown mode {mode}")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
