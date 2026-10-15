---
name: dev-plan
description: Step 3 of 11 — turn the researched ticket into a file-level implementation plan plus the BDD scenarios (an ADDED/MODIFIED/REMOVED delta against the living capability spec), append the Brief section to plan.md, and hold the plan gate. Spawns the planner agent (read-only). Invoke explicitly as /dev-plan <KEY>; launch only from the user's selector pick (phase-launch-guard.sh).
argument-hint: "<TICKET-KEY>"
---

# /dev-plan — step 3 of 11  🔒 GATE

Follow `.claude/rules/phase-report.md` (resident rule, nothing to read) — report contract, STOP rule.

**First action** (`rules/phase-report.md § Who writes gate: approved`, `rules/state-machine.md § Run-start / Phase-start`):
1. `bash .claude/scripts/state-log.sh <KEY> start` — only when no phase command has run for this KEY in this session;
2. `bash .claude/scripts/state-log.sh <KEY> approve workspace --if-pending` — running this command IS the approval of the previous gate when its round is still `pending` (appends nothing otherwise);
3. `bash .claude/scripts/state-log.sh <KEY> begin plan`.

Workspace is ungated, so step 2 is a no-op there (`SKIP`); the line stays for the uniform shape. (The
research gate, when one was presented, is cleared by `/dev-workspace`.)

KEY = `$0` or parsed from the branch. Needs `work/<KEY>/research.md` with its `digest` + `analysis` sections (step 1). The
worktree need NOT be installed yet — the planner is read-only.

## 1 — Scout pre-pass + index lookups (all BEFORE the planner)

First `bash .claude/scripts/claude-reseed.sh` — a no-op when the index is current, a ~6 s rebuild when
`origin/main` moved since Research (days can pass between the two).

**Skip the scout** when either holds — the map then comes from what is already on disk:
- `plan.md` already has a `### Index` and the digest said `parse: CACHED` (a re-plan) → reuse that Index;
- `research.md`'s `analysis` section already cites ≥3 `path:line` rows into the FE repo → those rows are
  the map (the planner searches only for what they don't cover).

Otherwise spawn `scout` (haiku, read-only): "Read `work/<KEY>/ticket.md`; locate in the ticket worktree
`<workspace>/.worktrees/<KEY>` the components/services/stores/routes/styles the ticket touches — index
first (`claude-db.sh find/component/uses`), grep only for what it can't answer; return a `file:line`
map, one line each."
**Then, still before the planner, run the index lookups** (0 tokens, scripts only): for each symbol in
the map `bash .claude/scripts/claude-db.sh component|service|uses <name>`, and `be-trace <path>` for any
endpoint the ticket names — `file:line` rows verbatim, deduplicated. Match the map's files against the
`paths:` globs of `.claude/rules/*.md` frontmatter → the **binding-rule list**.
Keep map + lookups + rule list in the main loop: they go INLINE into the planner's prompt (step 2) and
are then saved as `### Index` / `Binding rules` in plan.md's Brief (step 3) — no separate file, no
second lookup pass. The planner starts from this map instead of re-discovering code at fable rates.
**Lessons from returned tickets, same call:** `bash .claude/scripts/history.sh lessons brief --cap <c>…`
for the capabilities research / the map point at (unknown yet → no `--cap`: every applied `brief`
lesson), and `bash .claude/scripts/history.sh show <KEY>` — a retro of THIS ticket means this is a fix
round and its newest `retro-<n>.md` path goes to the planner too. `state.md` ← `bash .claude/scripts/state-log.sh <KEY> line "analyze done: <ISO> · agents:<n>"`
— `n` = 1 when the scout was spawned, 0 when it was skipped (the map came from disk).

## 2 — Planner

Spawn `planner` (fable, read-only). **Small-ticket lane:** when the step-1 map names ≤ 3 FE files, the
ticket has ≤ 2 acceptance criteria, no Figma link and no measurement trigger (`rules/measurement.md`),
spawn it with `model: "sonnet"`, `effort: "medium"` instead — a one-file fix does not need the strongest
model reading the whole neighbourhood (measured: Plan took 6–24 min on every ticket regardless of size),
and the Plan gate still judges the same plan + scenarios. Say `🔵 малий тікет — планувальник sonnet` in
the launch question; a plan that comes back with > 3 files or an open architectural question is re-run on
fable before the gate (one re-spawn, never two). Pass it:

"Read `work/<KEY>/research.md` FIRST — ONE file, in order: `digest` (the ticket's oriented summary — що
просять · PR-и · рішення · передісторія, the orientation the human approved) · `user-context` (the
user's standing decisions from earlier gates — **they bind the plan**) · `analysis` (the full judgment)
· the 💭 verdicts, `overall` last. THEN `work/<KEY>/ticket.md` for the full detail. Start from the file:line
map and index lookups below — jump straight to the cited files instead of broad discovery. <map + claude-db rows inline>
Binding rules for these files: <rule list inline> — read those plus your always-read set (planner.md § Project rules). For mockups consult
`work/<KEY>/attachments/INDEX.md` (captions + where each file is referenced) and `Read` only the
relevant images. **If `work/<KEY>/design.md` exists (step 1's Figma pull), read it — its tokens, reuse
candidates and asset list are your source of design truth over hand-reading a screenshot.**
**Identify the capability this ticket touches and read `.claude/specs/<capability>/spec.md` if it
exists (deployed truth — the baseline your scenarios diff against; see `rules/tdd-bdd.md`).** Durable
browser tests live in the company e2e repo (`e2e-tests/`, read-only for you): read `rules/e2e-repo.md`
and map the screens the plan touches to its Page Objects and UI specs — `verify·e2e` Targets and
`### e2e at risk` (planner.md § Spec map).
Lessons from returned tickets (`planner.md` § Do 8 — account for each in `### Уроки`): <the `lessons brief`
lines inline>. <A fix round: `Retro: .claude/history/<KEY>/retro-<n>.md` — its regression scenario is in
your delta.> Produce a
file-level plan **plus the BDD scenarios (as an ADDED/MODIFIED/REMOVED delta against the living
capability spec) + spec map** (per `rules/tdd-bdd.md`)."

Save to `plan.md`, then **MOVE** (cut, not copy) the region **between the `<!-- scenarios.md -->` and
`<!-- /scenarios.md -->` delimiters** verbatim into `scenarios.md` (the Capability line + the delta in
living-spec block shape + the Spec map — the contract step 4 certifies AND the delta `/dev-spec-sync`
merges back). Strip the delimiter comments. In `plan.md` the region becomes ONE line,
`Сценарії і spec map → work/<KEY>/scenarios.md` — the contract lives in one place, so a gate edit can
never leave two copies that disagree. A gate change to the scenarios is made in `scenarios.md`, and
a scenario the answer adds or rewrites gets its criterion in the AC cell: `AC<n> — plan gate: <the pick>`
when it proves the ticket's criterion (it may be the `★`), `AC<n> · user — plan gate: <the pick>` when it
exists only because of the decision (`rules/tdd-bdd.md` § The loop).
Pass the user's answers to a re-plan as such, so the planner tags what they decided `user`.

## 3 — Append `## Brief` to plan.md (in the SAME turn as presenting the gate)

Use the gate wait — it is read-only, no code is written. The moment the user approves, the
spec-author/implementer/reviewer start with zero discovery instead of a re-exploration burst. The Brief
is the LAST section of `plan.md` (never a separate file, never a copy of another artifact — point,
don't paste). Pre-digested, with provenance — never paraphrase code:
- **Orientation:** one line — `work/<KEY>/research.md` (`digest` = what the human approved at
  Research · `user-context` = standing decisions): downstream agents read those two sections.
- **Binding rules:** the step-1 rule list, re-matched against the plan's FINAL touched files (a plan may
  add a file kind the map lacked, e.g. a new `.scss`) → the exact rule FILES that bind (+ `tdd-bdd.md`
  always). The agents still read those files themselves; the Brief only removes the glob-matching step.
- **`### Index`:** the step-1 map + lookups, plus `claude-db.sh` rows only for plan files step 1 did not
  cover — `file:line` rows verbatim, deduplicated.
- **`### Уроки з повернень`** (only when lessons were passed): re-run `history.sh lessons brief --cap <c>…` with the
  plan's FINAL capabilities and keep the lines verbatim — spec-author and verify see the same traps.

The plan's own file list IS the plan pointer — do not restate it. If the gate outcome changes the plan,
refresh the Brief before any agent is spawned — a stale Brief misdirects them. A gate decision that
changes direction is APPENDED to research.md's `user-context` (`printf '%s\n' "### <ISO> — plan gate
decisions" "<…>" | bash .claude/scripts/jira/research-write.sh <KEY> user-context --append`), so every
later agent sees it.

## 4 — 🔒 GATE

Show the plan **and** the BDD scenarios; get explicit approval before any spec or code is written.
Render the scenarios as a delta *against deployed truth* — lead with what the living capability spec
**already guarantees** (the planner's "Already true" line), then this ticket's **ADDS / MODIFIES /
REMOVES** — so the user signs off on *what behavior will be certified* and on any change to existing
behavior (a MODIFIED/REMOVED is a deliberate regression the human owns), not just a file list. Open
questions → resolve with the user first.

**Measurement — the system proposes, the human decides.** Read the plan's `### Measurement` block
(`rules/measurement.md`). Put its `measure:` line in the gate question as its own line, e.g.
`Заміри до/після: потрібні — index.html і стартові скрипти (bundle + net, 3 маршрути)` or
`Заміри: не потрібні — логіка одного lazy-компонента`. Approving the plan approves that choice; a
user who disagrees answers `Змінити — …` and the block is edited before the gate closes. On `needed`,
write the routes to `work/<KEY>/perf/routes.json` (`[{"role":"guest","path":"/"}, …]`) right after
approval, so `/dev-implement` can take `before` without re-reading the plan.

Before presenting, run `bash .claude/scripts/scenarios-lint.sh <KEY>` and
`bash .claude/scripts/ac-status.sh <KEY>` (0 tokens each) and put both verdicts in the gate question.
`ac-status.sh` checks the criteria side: a ticket AC with no `- AC<n> → <fate>` line, a spec-map row
citing an AC the ticket lacks, an AC this round owes with no scenario, and the tree (`rules/verify-design.md`
§ One headline test per criterion): a criterion of the round without a `★` (`no-headline`) or with two, a `★`
that does not count (`bad-headline` — ours, a hand check, under a criterion this round does not prove), a
deferral in the wrong form (`bad-deferral`), a decision of the person's under no criterion (`no-ac`), a
sub-criterion of ours that is no test (`no-test`) — the `/dev-hud` pane shows the same findings. A finding the
planner can fix goes back to it; one only the person can settle — no browser can reach the criterion
(`★ unit (no e2e: …)`), the person put e2e off, a criterion left without a `★` — is a § 4 dispute at this
gate, never a re-plan loop. `scenarios-lint.sh` makes three checks: a malformed delta heading (dropped SILENTLY at spec-sync),
a phantom MODIFIED/REMOVED (names a requirement the living spec does not have — spec-sync STOPs), and a
scenario-less requirement (nothing to certify or prove). Findings → send the planner back to fix
`scenarios.md` before the gate, not after it.

Write `plan done: <ISO> · agents:1` (`state-log.sh <KEY> line "…"`) BEFORE the selector, present the gate as the `plan` selector — `AskUserQuestion`, option set
and answer handling per `rules/phase-report.md § The selector`; the question itself carries the Already true / ADDS /
MODIFIES / REMOVES counts and the artifact paths. Before the launch question, every `### Open questions` item and every
`### Decisions` entry of `plan.md` is its own dispute question (`rules/phase-report.md` § 4 Спірне). A `[fork]` entry's
question also offers `Порівняти 3 варіанти` (third, before `Обговорити`) with the cost line `Це ~3× токенів кроку plan і
~10 хв.`; picked → `/dev-best-of-n <KEY> plan`, then this gate again on the rewritten plan. An untagged Decision never
gets that option — the tag is the planner's judgment against the skill's four conditions. The launch option
`Затвердити → /dev-specs` (0 unit scenarios: `→ /dev-implement`) records the approval and launches in one pick. The `plan gate: approved <ISO>`
line is appended when the answer arrives (`bash .claude/scripts/state-log.sh <KEY> approve plan`) — or,
if the user just runs the next command, by its first action (`approve plan --if-pending`); never a raw
echo (`rules/phase-report.md`, "Who writes `gate: approved`").
`▸ Next: /dev-specs <KEY>` — or `/dev-implement <KEY>` if the spec map has ZERO `unit` scenarios: the
Specs step is then skipped and `/dev-implement`'s first action records it
(`certify skipped (0 unit scenarios): <ISO>`, right after the plan approval) — this command writes no
`certify` line itself, so a plan the user rejects never leaves a phantom skip behind.
