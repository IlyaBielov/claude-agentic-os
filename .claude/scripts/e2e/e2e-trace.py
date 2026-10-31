#!/usr/bin/env python3
"""e2e-trace.py — the living-spec parser (.claude/specs/<capability>/spec.md), imported by e2e-coverage.py.

The capability e2e suite it once traced (`.claude/e2e/`) was removed 2026-10-15 — durable tests live in
the company e2e repo (rules/flow-e2e-repo.md), linked from spec.md by test id — so its suite modes
(coverage · delta · check · promote · counts) went with it (2026-10-26). What stays: `parse_spec` (a
`### Requirement:` with its `#### Scenario:` names and `_Provenance:_` lines), `spec_caps`, `BACKLOG_RE`.
"""
from __future__ import annotations

import os
import re
from dataclasses import dataclass, field

ROOT = os.path.realpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
CLAUDE = os.path.join(ROOT, ".claude")
SPECS = os.path.join(CLAUDE, "specs")

BACKLOG_RE = re.compile(r"e2e-routed \(not yet authored\)|\be2e-todo\b")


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


def spec_caps() -> list[str]:
    if not os.path.isdir(SPECS):
        return []
    return sorted(d for d in os.listdir(SPECS) if os.path.isfile(os.path.join(SPECS, d, "spec.md")))
