---
name: dev-impact
description: "Step 10 of 12 (FE-Impact) — write or REFRESH the ticket's FE report for the team (QA · BE · PM) and attach it to Jira: what changed, why it was decided that way, what the backend still owes, and the context another engineer needs to pick it up cold. Living document — re-run it whenever the ticket is reworked so the Jira attachment never goes stale. Invoke explicitly as /dev-impact <KEY>; launch only from the user's selector pick (phase-launch-guard.sh)."
argument-hint: "<TICKET-KEY> [--no-upload] [--force]"
---

# /dev-impact — step 10 of 12 (FE-Impact)  🔒 GATE

In the ticket flow, follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.
The 🔒 is **before the Jira upload**: the attachment is outward-facing, so the user sees the doc first.
Nothing to report (a ticket with no team-facing impact) → mark the step `🟤 skipped` with the reason:
`bash .claude/scripts/state-log.sh <KEY> line "report-back skipped (no team impact): <ISO>"`.

**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve ship --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise);
3. `bash .claude/scripts/state-log.sh <KEY> begin report-back`.

Ship's gate normally precedes its done (`SKIP: ship approved`); step 2 only catches an older done-first round. Ticket flow only.

Runs in MAIN context. Build the
FE-impact summary (for QA · BE · PM) and attach it to the Jira issue. Deterministic fields are
filled by a script; the judgment sections are completed from the ticket's cached artifacts.

## Steps
1. **Resolve KEY.** First positional `[A-Z]+-[0-9]+` → else the branch name in the current worktree
   → else the newest `.claude/work/*/state.md`. If none → ask. The worktree must exist
   (`.worktrees/<KEY>`); if not, tell the user to run `/dev-workspace <KEY>` first.
2. **Scaffold.** `bash .claude/scripts/dev-impact.sh <KEY> [--force]` → writes
   `work/<KEY>/<KEY>-FE-IMPACT.md` with the deterministic fields (PR, branch, commit, changed-file
   groups, diffstat, and `## Entry points` — each changed source file as `path:line` of its main export,
   a component's selector and the routes that show it) from the worktree + `state.md` + the project
   index. On stdout it also prints ONE line for the gate: `PR #<n>: OPEN · mergeable … · checks <ok> ok ·
   <n> failed · <n> pending` (or `no CI checks — GitHub sees a conflict with the base, so pr-ci was not
   dispatched` · `CI unknown — gh: …`). That line is for the selector and the `Далі` CI call only — it
   never goes into the doc (it is stale within the hour). No hand `gh pr checks` / `gh pr view`. An untouched scaffold (byte-identical to the
   `.fe-impact.scaffold.md` copy it last wrote) is regenerated in place; a doc anyone has edited —
   even one `_fill_` section — is kept: `SKIPPED (edited; --force to regenerate)`, with this run's
   render left at `work/<KEY>/.fe-impact.fresh.md`. That is the normal REFRESH path: copy the changed
   deterministic facts (commit, PR, files, diffstat) from `.fe-impact.fresh.md` INTO the doc, then
   rewrite the affected prose. `--force` only when the doc is beyond repair; it saves the old doc as
   `work/<KEY>/.fe-impact.prev.md` — carry its decisions over from there.
3. **Complete the `_fill_` sections** — What changed · Why it was built this way · ⚠ Needs from
   Backend · Behaviour for the user · Visual changes · Risk & regressions · How to verify · Context
   for whoever picks this up next — from `work/<KEY>/plan.md`, `scenarios.md`, `review.md`, `verify.md`, `perf/compare.md` (if present — the before/after table, deltas only)
   and the actual diff (`git -C .worktrees/<KEY> diff origin/main`). Leave NO `_fill_` behind.
   Three rules govern the prose:
   - **The audience is the TEAM, not this Agentic OS.** Never mention how the work was produced —
     no agents, phases, MCP servers, scripts, skills, gates or `work/<KEY>/` paths. A reader must
     not be able to tell which tooling wrote it. Write about the TICKET and the CODE.
   - **`## Why it was built this way` is the point of the document.** Record each decision with the
     constraint that forced it and the alternative rejected — that is what stops the next person
     reopening a settled debate. Same for `## Context for whoever picks this up next`: invariants and
     the traps that cost time — enough for an engineer (or another Claude) to work on this cold. The
     `path/file.ts:line` entry points are already in `## Entry points` (generated): point at the ones that
     matter and say why, never collect line numbers or routes by hand; on a refresh copy that block from
     `.fe-impact.fresh.md` like the other deterministic fields.
   - **Name the real endpoint/service, not a guess.** Before writing a BE item, resolve it against the
     indexed backend repos: `mcp__webstorm__search_symbol` to find the service/handler,
     `mcp__webstorm__analyze_calls` (`INCOMING_CALLS`) to see who already calls it (often the ask is
     "extend this", not "build this"). Pass `projectPath: /home/ilya/WebstormProjects/ispeedtolead`.
     This works with the local BE **down**, unlike `claude-db.sh be-*`. WebStorm closed → the call
     fails, which is normal: grep `istl-monorepo/` and move on, never block the report on it.
   - **`## ⚠ Needs from Backend` is machine-read.** Keep the `<!-- BE-ITEMS -->` marker comment and
     emit one `- [ ] BE-<n> — <what is needed>` line per item, each naming the endpoint, field or
     service concretely; write exactly `None.` when the FE needs nothing. BE work must NEVER be
     buried in prose in another section — if it belongs to the backend it belongs in this block.
   Non-visual ticket → "None" for Visual changes; pure-infra → "None — internal only" for Behaviour.
4. **🔒 GATE, then upload** (unless `--no-upload`): first write the close-out `done` line (§ Close-out) —
   the doc is finished, and `state-log.sh approve report-back` is REFUSED until a `done` exists. Then
   present the `report-back` selector (`AskUserQuestion`, shape per
   `rules/phase-report.md § The selector`; the doc path, the `## ⚠ Needs from Backend` items and the
   script's `PR #<n>: …` line IN the question). **Спірне:** each BE ask and each «why it was decided»
   claim the team will read — one dispute each. Options: `Завантажити в Jira` · `Відредагувати перед
   завантаженням` · `Не завантажувати` (an outward-facing gate: they name no command). Answer:
   `Завантажити в Jira` → `bash .claude/scripts/state-log.sh <KEY> approve report-back`, then
   `bash .claude/scripts/jira/jira-upload.sh <KEY> .claude/work/<KEY>/<KEY>-FE-IMPACT.md` ·
   `Відредагувати перед завантаженням` → `… line "note: report-back gate: Відредагувати — <what>"`, edit,
   re-present (the gate stays 🔒) · `Не завантажувати` →
   `bash .claude/scripts/state-log.sh <KEY> line "report-back skipped (upload declined): <ISO>"` — a decided
   outcome, not an open gate: the status line shows 🟤 and `/dev-merge`'s `approve report-back --if-pending`
   answers `SKIP`, so a declined upload is never approved on the user's behalf.
   Attaching to Jira is outward-facing — if the ship/PR hasn't happened yet, say so in the question.
   The upload REPLACES: after the new file lands, the script deletes this API user's older
   `<KEY>-FE-IMPACT.md` copies (never a same-name file someone else attached — it prints `kept`) and
   prints each `deleted old copy` id. Exit `7` = uploaded, but an old copy could not be deleted →
   report it `🟠` with the id for a hand delete; do NOT re-run the upload. Exit `6` = nothing was
   uploaded (pre-read failed).
5. **Report** — in the closing `Далі` question, not as chat text (`rules/phase-report.md` § 1): the doc
   path, the attachment id, and any section you couldn't fully fill (`🟠`).

## Reliability rules
- **The doc is LIVING — update it, never duplicate it.** Returning to a ticket (reopen, follow-up
  fix, review round after upload) means re-running this command and REWRITING the affected sections
  in place, then re-uploading, so the attachment on Jira always matches what is deployed. Refresh
  the `Last updated` date and say what changed since. Never create a second `-FE-IMPACT` file, and
  never leave a section describing behaviour that a later commit replaced. **Read the existing doc
  before editing it** — it carries decisions from the earlier round that must survive the update
  unless the code actually reversed them.
- Never invent PR/commit/branch facts — those come from the script; only the judgment prose is yours.
- Re-running is safe: an edited doc is never overwritten without `--force`. After a new commit/push
  update the deterministic fields from `.fe-impact.fresh.md` in place; `--force` is the last resort
  (old doc → `.fe-impact.prev.md`, every judgment section re-filled afterward).
- `--no-upload` writes/updates the doc locally without touching Jira (draft/preview).
- If `jira-upload.sh` errors with no `.jira-creds` → STOP and ask the user to create it; never read
  the creds file yourself.

## Close-out
`state.md` ← `bash .claude/scripts/state-log.sh <KEY> line "report-back done: <ISO> · agents:<n>"` (token unchanged), written at the start of step 4, BEFORE the selector. A `--no-upload` draft run writes NO `done`: it writes
`bash .claude/scripts/state-log.sh <KEY> line "note: report-back draft (no upload) · <ISO>"` instead, so the round
is not `pending` and `/dev-merge`'s `approve report-back --if-pending` answers `SKIP` rather than approving an
upload that never happened; the real upload run writes the `done` and holds the gate. The phase runs BEFORE the merge on purpose: the team — BE especially — needs
the `## ⚠ Needs from Backend` block as soon as the PR exists, not after a merge that may wait a day
on CI or a reviewer. Then fold in
`bash .claude/scripts/phase-times.sh <KEY>` — the per-phase work-vs-gate-wait breakdown — so every
ticket ends by saying where the wall-clock actually went. The closing `Далі` selector: `Далі → /dev-merge` (step 11) once CI is green — re-read it from `dev-impact.sh <KEY>`'s `PR #<n>:` line · `Поки що зупинитися` (CI still red → the honest pick).
