# FE-Impact — `/dev-push` step 8

The ticket's report for the team, attached to Jira right after the PR opens. A LIVING document: a later
round rewrites it in place and re-uploads; never a second file. Nothing team-facing (pure tooling) →
`state-log.sh <KEY> line "report-back skipped (no team impact): <ISO>"`.

1. **Scaffold.** `bash .claude/scripts/ship/dev-impact.sh <KEY> [--force]` writes
   `work/<KEY>/<KEY>-FE-IMPACT.md` from `skills/dev-push/fe-impact.md`: PR, branch, commit, file groups,
   diffstat and `## Entry points`. Its stdout (CI line, `decisions:`) is for the selector only, never the
   doc. An edited doc is kept and this run's render lands in
   `.fe-impact.fresh.md`: copy the changed facts from there and rewrite the affected prose. `--force`
   only when the doc is beyond repair (the old one → `.fe-impact.prev.md`).
2. **Fill every `_fill_`** — from `plan.md`, `qa-cases.md`, `review.md`, `verify.md`, `perf/compare.md`
   and the diff (`git -C .worktrees/<KEY> diff origin/main`):
   - the audience is the team: never a word about how the work was produced (agents, phases, scripts,
     gates, `work/` paths) — the ticket and the code only;
   - `## Why it was built this way` is the point: each decision with the constraint that forced it and
     the alternative rejected; `## Context for whoever picks this up next` — invariants and traps;
   - `## ⚠ Needs from Backend` is machine-read: keep `<!-- BE-ITEMS -->`, one
     `- [ ] BE-<n> — <endpoint / field / service>` per item, or exactly `None.`; resolve each against the
     backend (`mcp__webstorm__search_symbol` / `analyze_calls`; WebStorm closed → grep `istl-monorepo/`);
   - facts only: each expected result in `## How to verify` is one a QA case saw (`verify.md`) or the diff makes; untouched behavior is «as before», no detail (L-094); never a reworded AC, never «PM decision».
3. **🔒 Upload gate.** `state-log.sh <KEY> line "report-back done: <ISO> · agents:<n>"`, then the selector
   `header: "FE-Impact"`: the doc path, the BE items, the CI line and `decisions:` in the question; each BE ask and each
   «why» claim the team will read is a dispute. Options (outward-facing — they name no command):
   `Завантажити в Jira` → `state-log.sh <KEY> approve report-back` +
   `bash .claude/scripts/jira/jira-upload.sh <KEY> .claude/work/<KEY>/<KEY>-FE-IMPACT.md`: exit 0 → done ·
   exit 7 = uploaded, an old copy left → 🟠 with its id · exit 3 = no Jira creds in `.claude/.env`: ask the person to
   create it (never read it), then the same as · exit 2 / 4 / 5 / 6 = NOTHING reached Jira → `state-log.sh <KEY> line "report-back done: <ISO> · agents:0"` (a new round, pending again) and a
   `note:` with the error, then this gate again — an approval must never stand for an upload that failed ·
   `Відредагувати` → edit, present again · `Не завантажувати` →
   `state-log.sh <KEY> line "report-back skipped (upload declined): <ISO>"`.
4. **QA reply.** QA returns (`history.sh show <KEY>`) → a Jira comment, own gate, ADF mention of the QA: «Фейл: <case>» — the change + PR; «Не фейл: <case>» — why (L-096).
