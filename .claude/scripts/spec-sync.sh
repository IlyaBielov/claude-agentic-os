#!/usr/bin/env bash
# spec-sync.sh — fold a shipped ticket's delta into the living capability specs, as a script.
#
# WHY. /dev-spec-sync (now /dev-close) step 4 was done by hand every run: the model rebuilt each merged spec.md in a
# scratchpad, normalized blank lines, looked up the `_Was:_` and provenance conventions, re-diffed and
# bumped the registry row — ~36 commands and ~20k output tokens per run (measured 2026-10-15, 19 runs),
# for a merge that is pure text: ADDED appended, MODIFIED replaced by name, REMOVED deleted by name. The
# human diff gate stays the correctness backstop; this script only makes the diff it shows exact and cheap.
#
# Usage:
#   spec-sync.sh <KEY> plan  [--resync] [--ids verify|list:ID,ID] [--date YYYY-MM-DD]
#                            reads work/<KEY>/scenarios.md (every **Capability:** section + the Spec map),
#                            folds it into a COPY of each specs/<cap>/spec.md and the registry row of
#                            specs/README.md under work/<KEY>/spec-sync/, writes diff.md there. Writes no spec.
#   spec-sync.sh <KEY> apply writes the planned files into specs/ — REFUSED when scenarios.md, a spec.md or
#                            README.md changed since the plan (the gate approved that exact diff).
#   (tests) --scenarios <f> --specs <dir> --work <dir> --out <dir> point it anywhere.
#
# Provenance (one line per requirement, specs/README.md): generated from the Spec map — `unit` → the bare
# *.spec.ts name · `verify·e2e` → the test id when the ticket's e2e branch carries it (verify.md's
# authored/changed lines when the e2e worktree is gone), else `e2e-todo · <id> (planned)` · deferred → todo ·
# `verify·manual` → `verify · <target>` · `check` → `check · <command>`. A MODIFIED requirement keeps the
# other tickets' segments of its old line and replaces this ticket's own.
#
# Last line: READY · NEEDS-DECISION (warnings: a requirement without a spec-map row, an id that could not be
# confirmed, a capability created without `_new_`) · REFUSED (phantom MODIFIED/REMOVED, ADDED that already
# exists, inputs changed since the plan) · APPLIED · SKIP (no scenarios.md) · ERROR.
# Exit: 0 ok · 1 usage · 2 REFUSED. Logic lives in spec_sync.py; this is the front door.
set -uo pipefail
_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
exec python3 -I "$_here/spec_sync.py" "$@"
