# Уроки Agentic OS

Кожен урок — висновок ретро (`/dev-retro`) з повернутого тікета, затверджений на гейті. Пише лише
`history.sh lessons add|set`. Заголовок: `## L-<nnn> · <клас> · <scope: capability | glob | *> · <статус>`.
Статуси: proposed (запропоновано) · applied (діє) · rejected (відхилено) · retired (прибрано).
`brief`-уроки читає planner через `plan.md § Brief`; урок, що правив файл системи, живе в тому файлі.

## L-001 · system · scenarios-lint · applied
- з: ISTL-7691 retro-1 · 2026-10-12
- урок: A spec-map spec cited by another capability's living spec needs that capability's block or an Also touches line; lint checks each Capability block against its own spec
- зміна: script · .claude/scripts/scenarios-lint.sh — per-block capability parsing + § 6 UNDECLARED? via provenance

## L-002 · system · dev-implement · applied
- з: ISTL-7691 retro-1 · 2026-10-12
- урок: With no RED baseline, freeze the specs (spec-tamper snapshot) before the implementer, so the gate shows only this round's spec changes
- зміна: skill · .claude/skills/dev-implement/SKILL.md § 1 — No RED baseline paragraph

## L-003 · system · merge-to-dev · applied
- з: ISTL-7691 retro-1 · 2026-10-12
- урок: For each CONTENT conflict with dev, print whether the branch's own commits touch the file and mark --take-dev candidates
- зміна: script · .claude/scripts/merge-to-dev.sh § report_categories — own-commit count per CONTENT file

## L-004 · system · lead-hub-filters · applied
- з: ISTL-7691 retro-2 · 2026-10-12
- урок: Removing an opt-out input that kept a shared component from navigating also drops the host's own constructor/ngOnInit redirects; inventory them, move them to canActivate, add a paired-negative row
- зміна: agent · .claude/agents/planner.md § Do 2 — Removal inventory: opt-out inputs + host navigations

## L-005 · system · search-filters · applied
- з: ISTL-7691 retro-2 · 2026-10-12
- урок: When code starts WRITING query params it only read before, every key it reads (aliases, legacy, retired) gets a scenario for the URL after the first write and after one ×
- зміна: agent · .claude/agents/planner.md § Do 2 — new URL read ⇄ write bullet

## L-006 · system · * · applied
- з: ISTL-7691 retro-3 · 2026-10-12
- урок: A return's fix round sweeps every producer of the broken input and every destination it reaches; each destination that mounts the same component/flow gets the return's scenario as its own row, or a Decisions entry
- зміна: agent · .claude/agents/planner.md § Do 8 — new paragraph «Sweep the trigger, not the mechanism»

## L-007 · system · agent · applied
- з: ISTL-7793 retro-1 · 2026-10-14
- урок: A choice for the person is never a Risk: BE merged on dev but missing locally becomes an Open question (sync or mock), sync recommended
- зміна: agent · .claude/agents/planner.md § Hard rules 3 + § Open questions — how to write them (sync-or-mock); critic § Lesson checks

## L-008 · system · script · applied
- з: ISTL-7793 retro-1 · 2026-10-14
- урок: A scenario name holds no em-dash separator: verify rows are name — verdict, so lint refuses it at Plan
- зміна: script · scripts/scenarios-lint.sh § 4b — refuse ' — ' in #### Scenario names

## L-009 · system · script · applied
- з: ISTL-7793 retro-1 · 2026-10-14
- урок: On a re-merged branch, ac-ledger unmapped counts only commits not yet in origin/dev
- зміна: script · scripts/lib/ac-ledger.ts § unmapped — range origin/dev..HEAD

## L-010 · system · * · applied
- з: ISTL-7787 retro-1 · 2026-10-14
- урок: a typing scenario is driven one character at a time; setting the whole value proves only the paste path
- зміна: agent · .claude/agents/spec-author.md — Do 2: Typing is key by key

## L-011 · system · * · applied
- з: ISTL-7787 retro-1 · 2026-10-14
- урок: a mirrored boundary whose branch the diff adds is introduced; on a snapped scale near-inside is a raw value that lands on the boundary, and its Then names the payload
- зміна: rule · .claude/rules/verify-design.md — Technique per shape

## L-012 · tech · e2e · applied
- з: ISTL-7684 retro-1 · 2026-10-14
- урок: A known BE time-of-day gate is checked by the runner before the run: specs seeding a published lead are ENV-SKIPped by name while no US publish window is open
- зміна: script · .claude/scripts/e2e.sh § cmd_run — publish-window gate

## L-013 · system · plan · applied
- з: ISTL-7684 retro-1 · 2026-10-14
- урок: Every rule the Plan gate checks by script is also written in the planner's instructions: no invented AC numbers, Also touches for specs other living specs cite
- зміна: agent · .claude/agents/planner.md § Hard rules 7 + § Spec map — AC numbering, Also touches; critic § Lesson checks

## L-014 · system · verify · applied
- з: ISTL-7684 retro-1 · 2026-10-14
- урок: When verify authoring edits an existing e2e file, own re-runs before the gate and the gate names the edited files with their users' tally
- зміна: skill · .claude/skills/dev-review/SKILL.md § 2 — re-run own after an edited existing file

## L-015 · system · planner · applied
- з: ISTL-7706 retro-1 · 2026-10-14
- урок: A scope cut is never the default on an unproven premise: a disproven premise re-asks with the AC in this round; a measured mismatch is diagnosed before it decides scope
- зміна: agent · .claude/agents/planner.md — paragraph under ### Open questions

## L-016 · system · planner · applied
- з: ISTL-7706 retro-1 · 2026-10-14
- урок: A changed shared method lists every caller on origin/main (a unit row with its input) or the change is opt-in
- зміна: agent · .claude/agents/planner.md § Do 2 — Changed shared method → every caller

## L-017 · system · dev-hud · applied
- з: ISTL-7706 retro-1 · 2026-10-14
- урок: The AC parser judges only by evidence that can exist at that step: unjudged only after a verify round begun after the latest plan; every-commit ticks on ship done
- зміна: script · .claude/scripts/lib/criteria.ts — shippedGreen + isVerifyAfterPlan

## L-018 · system · verify · applied
- з: ISTL-7706 retro-1 · 2026-10-14
- урок: Mock before you skip: a write/event the agent may not cause is proven via page.route or an injected transport event; 🟤 only when no mock reaches the Then
- зміна: agent · .claude/agents/verify.md — Mock before you skip

## L-019 · system · ac-ledger · applied
- з: ISTL-7706 retro-1 · 2026-10-14
- урок: After a rebase only files of the ticket's own diff (merge-base → tree) re-drive a verify row
- зміна: script · .claude/scripts/lib/ac-ledger.ts § changedSince — ownFiles filter

## L-020 · system · claude-db · applied
- з: ISTL-7706 retro-1 · 2026-10-14
- урок: An unindexed name is never reported as unused: uses shows its text call sites on origin/main
- зміна: script · .claude/scripts/claude-db.sh § uses — git grep fallback

## L-021 · system · * · applied
- з: ISTL-7787 retro-2 · 2026-10-14
- урок: scan-jira also lists human reviews and comments on the ticket's PR after the ship, and research A4 runs it for a returning ticket
- зміна: script · .claude/scripts/history.py § cmd_scan_jira — PR reviews/comments via gh api; skills/dev-research/SKILL.md § A4 — Pass B runs scan-jira --key

## L-022 · system · * · proposed
- з: ISTL-7787 retro-2 · 2026-10-14
- урок: A hook's python body lives in a quoted heredoc (read -r -d '' PY <<'PY'), never in python3 -c '…', so an apostrophe cannot break a fail-closed hook
- зміна: hook · .claude/hooks/path-guard.sh § judge body (also secrets-read-blocker, spec-nudge, session-handoff-end) — applies only on the user's own typed words

## L-023 · system · planner · applied
- з: ISTL-7689 retro-1 · 2026-10-15
- урок: A departure from a ticket people's user-visible rule (description, AC, BE handoff, QA) is an Open question to the reporter, ticket rule recommended, with a per-viewer example — never a Decision
- зміна: agent · .claude/agents/planner.md § Hard rules 4 + § Open questions — people's rule never a Decision; critic § Lesson checks

## L-024 · system · planner · applied
- з: ISTL-7689 retro-1 · 2026-10-15
- урок: A Decision or Open question resting on BE behavior cites the BE guard file:line, or says the premise is unproven
- зміна: agent · .claude/agents/planner.md § Do 2 Premises — BE premises

## L-025 · system · phase-report · applied
- з: ISTL-7689 retro-1 · 2026-10-15
- урок: Обговорити re-presents the same selector with the question rewritten as an example, consequences and who decides — never a prose answer
- зміна: rule · .claude/rules/phase-report.md § 5 — Обговорити re-presents the same call with the question rewritten

## L-026 · system · rule · applied
- з: ISTL-7787 retro-3 · 2026-10-19
- урок: An option that hands a question to a person carries the ready message in preview; picked → the text is shown to send that turn and note: wait is recorded
- зміна: rule · rules/phase-report.md § 3 — Спитати <who> carries the message · −11 B
- причина: gap

## L-027 · system · skill · applied
- з: ISTL-7787 retro-3 · 2026-10-19
- урок: A repo the push gate did not ask about is not pushed: the e2e branch leaves only on an explicit e2e answer (push gate Q3 or the merge gate's PR тестів)
- зміна: skill · skills/dev-push/SKILL.md § 4/§ 6 — Q3 e2e at the push gate, no backup push · −3 B
- причина: gap

## L-028 · system · script · applied
- з: ISTL-7787 retro-3 · 2026-10-19
- урок: A cosmetic scan hit (ticket-key comment) on a line already in origin/dev is not reported: editing shipped code only risks a dev conflict
- зміна: script · scripts/ship-preflight.sh § scan — filter after scan_added
- причина: gap

## L-029 · tech · fe-check · applied
- з: ISTL-7711 retro-1 · 2026-10-19
- урок: tsc pass flags TS6133/6138 (declared, never read) in diff-modified files as 🟠, never a failure
- зміна: script · .claude/scripts/fe-check.sh — --noUnusedLocals on the app pass, unused hits advisory
- причина: gap

## L-030 · system · merge · applied
- з: ISTL-7711 retro-1 · 2026-10-19
- урок: a *.component.html CONTENT conflict names every method the feature side calls that dev's .ts no longer has, before the gate (extends L-003)
- зміна: script · .claude/scripts/merge-to-dev.sh — report_categories consequence line
- причина: gap

## L-031 · system · spec · applied
- з: ISTL-7711 retro-1 · 2026-10-19
- урок: scenarios-lint fails a MODIFIED block that neither restates a living scenario verbatim nor names it in _Was:_
- зміна: script · .claude/scripts/scenarios-lint.sh — flush_req completeness check · consolidate planner.md · −201 B
- причина: gap

## L-032 · system · merge · applied
- з: ISTL-7708 retro-1 · 2026-10-19
- урок: On the merged tree run the feature's own guard scripts (scripts/check-* the branch added or changed); a non-zero exit makes the tree red
- зміна: script · .claude/scripts/merge-to-dev.sh — run_checks runs the feature's scripts/check-*
- причина: gap

## L-033 · system · specs · applied
- з: ISTL-7708 retro-1 · 2026-10-19
- урок: A removed input/output is asserted with componentRef.setInput -> NG0303, never with a host-template binding
- зміна: agent · .claude/agents/spec-author.md — Do 3 rule line, ISTL-7787 story and two remarks to rationale · −18 B
- причина: gap

## L-034 · system · ship · applied
- з: ISTL-7706 retro-2 · 2026-10-20
- урок: A human review or comment on the open PR newer than our last push is a red line in every script that reads the PR (push, research) and NEEDS-DECISION before pushing over it
- зміна: script · ship-preflight.sh § pr + git-context.sh § PR + history.py show --brief live-shipped
- причина: bug

## L-035 · system · git · applied
- з: ISTL-7706 retro-2 · 2026-10-20
- урок: An approved git rewrite (a file back to origin/main, a push after an approved rebase) runs through a script that checks safety itself; an agent neither bypasses the hook nor hands the command to the person
- зміна: script · new file-revert.sh + ship-preflight.sh --pre-push push: line + dev-push/SKILL.md § 6 · −75 B
- причина: gap

## L-036 · system · verify · applied
- з: ISTL-7706 retro-2 · 2026-10-20
- урок: A ★ e2e proof is the e2e.sh run log tied to the test's own spec file plus the shared support code; editing another spec does not void it, and a PASS row without a cited id takes the Target ids
- зміна: script · e2e.sh e2e_code_id + lib/e2e-results.py + lib/ac-status.ts --ship
- причина: gap

## L-037 · system · plan · applied
- з: ISTL-7710 retro-1 · 2026-10-20
- урок: A change that loads or starts code sooner or elsewhere gets a critic question on that code's module-scope side effects and what the page still fetches then
- зміна: agent · .claude/agents/plan-critic.md — questions mode: «what runs sooner»; intro to rationale · −58 B
- причина: gap

## L-038 · system · merge · applied
- з: ISTL-7710 retro-1 · 2026-10-20
- урок: A human-approved conflict resolution (--resolve/--rm) persists in work/<KEY>/merge/ and is re-applied while both sides of the file are unchanged
- зміна: script · .claude/scripts/merge-to-dev.sh — persist approved --resolve/--rm with side blobs, re-apply when unchanged
- причина: gap

## L-039 · tech · angular · applied
- з: ISTL-7710 retro-1 · 2026-10-20
- урок: @defer code-splits only in a standalone host; an NgModule-declared host lazy-loads via import() + ngComponentOutlet
- зміна: rule · .claude/rules/component-patterns.md — @defer line rewritten, intro line dropped · −36 B
- причина: gap

## L-040 · system · plan · applied
- з: ISTL-7708 retro-2 · 2026-10-20
- урок: After the gap merger a false premise belongs to the planner again (the merger's person-if-any-copy rule must not undo it)
- зміна: script · .claude/workflows/plan-panel.js — re-own false-premise gaps after the merge
- причина: bug

## L-041 · system · implement · applied
- з: ISTL-7708 retro-2 · 2026-10-20
- урок: The Red stage gets every unit row without a test (ac-specs ! / ? lines) of every criterion by name, not only the own rows
- зміна: script · .claude/workflows/implement-flow.js + .claude/skills/dev-implement/SKILL.md — missing arg · −40 B
- причина: gap

## L-042 · system · implement · applied
- з: ISTL-7708 retro-2 · 2026-10-20
- урок: In an open fix round a criterion's specs are its spec map plus the sibling specs of the files its items name
- зміна: script · .claude/scripts/lib/ac-specs.ts — fix-round sibling specs
- причина: gap

## L-043 · system · implement · applied
- з: ISTL-7793 retro-2 · 2026-10-21
- урок: After a suite FAIL in the same implement round, a changed non-test file turns the gate red (FAIL after-red): the Check agent fixes types, lint and build, never behavior
- зміна: script · .claude/scripts/fe-check.sh — after-red check before the gate steps
- причина: adherence

## L-044 · system · review · applied
- з: ISTL-7793 retro-2 · 2026-10-21
- урок: A fix direction a project rule forbids is caught by fix-scope.sh before the round starts; the main loop adds departs (agent: <rule> — <how>)
- зміна: script · .claude/scripts/fix-scope.sh — RULE_FIX table, RULE-FIX → NEEDS-DECISION
- причина: adherence

## L-045 · system · implement · applied
- з: ISTL-7793 retro-2 · 2026-10-21
- урок: A state a round adds (flag, optimistic copy, listener) is checked by the impl-critic for a reset on success, on error, on a second action while set, and on another route
- зміна: consolidate · .claude/agents/implementer.md → .claude/agents/impl-critic.md — state lifecycle line moves to the critic · −16 B
- причина: adherence

## L-046 · system · fix-scope · applied
- з: ISTL-7787 retro-4 · 2026-10-22
- урок: A fix direction that tells two writers apart by time or task order (setTimeout, MessageChannel, afterNextRender, Date.now windows) stops before the round; the initiator signals explicitly
- зміна: script · .claude/scripts/fix-scope.sh — RULE_FIX row for timing/task-order fixes
- причина: gap

## L-047 · system · implement · applied
- з: ISTL-7787 retro-4 · 2026-10-22
- урок: A fix item with repro: gets the serve port's saved login in the implementer prompt; an answer with no playwright-cli output in evidence is a gap, not a critic's judgment
- зміна: script · .claude/workflows/implement-flow.js — login recipe in the FIX prompt + unproven-repro guard before critique · consolidate .claude/agents/implementer.md repro paragraph · −160 B
- причина: gap

## L-048 · system · e2e · applied
- з: ISTL-7787 retro-4 · 2026-10-22
- урок: An added e2e line that waits out app timing (waitForTimeout, a click held >=100 ms) fails e2e.sh lint unless it ends with // e2e-hold: <why>
- зміна: script · .claude/scripts/e2e.sh — cmd_lint timing-hold check
- причина: adherence

## L-049 · system · fe-check · applied
- з: ISTL-7856 retro-1 · 2026-10-22
- урок: A red test in a spec file several criteria share counts against a criterion only when it belongs to one of that criterion's own scenarios; the rest is judged by the suite at Check
- зміна: script · `.claude/scripts/fe-check.sh` — ac <n> keeps a shared red spec only when one of AC<n>'s scenarios went red (red-scenarios.py owns), the rest prints as red elsewhere
- причина: bug

## L-050 · system · phase-report · applied
- з: ISTL-7856 retro-1 · 2026-10-22
- урок: A behavioral amendment mid-round is written by a planner spawn, so its Do 2 checklist and Open questions apply to what the person added mid-round too
- зміна: rule · `.claude/rules/phase-report.md` — § 4 an amendment is one planner spawn (plan.md ### Amendments, scenarios, Open questions), not the main loop · −25 B
- причина: adherence

## L-051 · system · plan-critic · applied
- з: ISTL-7856 retro-1 · 2026-10-22
- урок: For a removed or loosened condition the inventory walks every transition that reads it (open, update, close, clear, navigate), and each gets a scenario, a Decision or a paired negative
- зміна: consolidate · `.claude/agents/plan-critic.md` — § Lesson checks the L-004 line names the transitions to walk instead of examples · −110 B
- причина: adherence

## L-052 · system · implement-flow · applied
- з: ISTL-7856 retro-1 · 2026-10-22
- урок: A stillRed spec whose file or source sibling the plan names in Scope/Steps or a MODIFIED/REMOVED Target is rewritten in-flow by a spec-author and Check runs again; only the rest reaches the selector
- зміна: script · `.claude/workflows/implement-flow.js` — § Check rewrites stillRed specs the plan names (spec-author, no freeze), re-runs the gate, returns them in outdated; dev-implement SKILL § Stopped 2 bullet dropped
- причина: gap

## L-053 · system · criteria · applied
- з: ISTL-7856 retro-1 · 2026-10-22
- урок: An every-commit criterion is green once the last check.md round is PASS on the current tree, and a verify row that names another scenario of the map belongs to that scenario
- зміна: script · `.claude/scripts/lib/criteria.ts` — checkedGreen ticks every-commit on a PASS check.md round on the current tree; looseRow leaves a row naming another scenario to it (+ lib/ac-status.ts)
- причина: bug

## L-054 · system · fix-scope · applied
- з: ISTL-7856 retro-1 · 2026-10-22
- урок: A fix round's drift is only files of the ticket's own diff (merge-base with origin/main to the worktree); what came in with origin/main does not count
- зміна: script · `.claude/scripts/fix-scope.sh` — CHANGED keeps only files of the ticket's own diff (merge-base with origin/main → worktree, untracked included)
- причина: bug

## L-055 · system · ship-preflight · applied
- з: ISTL-7858 retro-1 · 2026-10-23
- урок: A new Font Awesome icon in added src/ lines is a scan hit (fa-icon); Check replaces it with <app-icon> of the same glyph before verify
- зміна: script · .claude/scripts/ship-preflight.sh — scan kind fa-icon (before key-comment) + .claude/workflows/implement-flow.js CHECK_PROMPT item 1 fixes a focus, key-comment or fa-icon hit · −2 B
- причина: gap

## L-056 · system · e2e · applied
- з: ISTL-7858 retro-1 · 2026-10-23
- урок: Before verify, e2e.sh doctor checks every saved login of the ticket's port opens the app; a dead one is replaced by the newest live state from another port, else a ✗ before verify
- зміна: script · .claude/scripts/e2e.sh — cmd_doctor login_lands per saved state, a dead one ported from another port, ✗ when dead everywhere
- причина: gap

## L-057 · system · phase-report · applied
- з: ISTL-7858 retro-1 · 2026-10-23
- урок: A question handed to a person about something on screen (a Спитати option or a typed «спитай X») carries a screenshot saved in .claude/work/<KEY>/screens/ and linked by its full file:// path; the person attaches it
- зміна: consolidate · .claude/rules/phase-report.md — § 3 Спитати line names the screenshot in work/<KEY>/screens/ (file:// link, attached by the person); three historical parentheticals moved to rationale/phase-report.md (+ history.py KEEP screens/, rules/artifacts.md row)
- причина: gap

## L-058 · system · e2e · applied
- з: ISTL-7858 retro-1 · 2026-10-23
- урок: e2e.sh runs the e2e checks the push would fail already on verify's uncommitted tree, and a single-test rerun takes along same-file tests whose ledger proof is on an older code id
- зміна: script · .claude/scripts/e2e.sh — cmd_lint runs map freshness --staged on a throwaway index of the uncommitted tree; cmd_run with --grep adds same-file ids whose last e2e-runs.tsv code id is stale
- причина: bug

## L-059 · system · scenarios-lint · applied
- з: ISTL-7858 retro-1 · 2026-10-23
- урок: A unit Target that resolves to no spec file while exactly one longer *.spec.ts in the worktree ends with that name is a lint finding at the Plan gate
- зміна: script · .claude/scripts/scenarios-lint.sh — new check 5b' after 5b: a shortened unit Target (resolved as lib/ac-specs.ts does) names the one full path
- причина: gap

## L-060 · system · ship-preflight · applied
- з: ISTL-7708 retro-3 · 2026-10-26
- урок: When a template replaces a library element with an own component, every library rule tied to the old element's class through context (an attribute directive or an ancestor) is a scan hit before verify
- зміна: script · .claude/scripts/lib/lib-css-lost.mjs + ship-preflight.sh scan kind lib-css + implement-flow.js CHECK_PROMPT · −19 B
- причина: adherence

## L-061 · system · dev-push · applied
- з: ISTL-7708 retro-3 · 2026-10-26
- урок: The gate that is the person's only look at a round shows what changed for the user and the pages to test by hand as links, generated by a script from the verify rows
- зміна: script · ac-status.sh --howto + dev-push § 4 Q1 · −56 B
- причина: gap

## L-062 · system · fix-scope · applied
- з: ISTL-7708 retro-3 · 2026-10-26
- урок: A failing input present in the round by file:line but rewritten is named REPRO-REWRITTEN with the exact paste command, not a gate dispute; a waiver signed by the agent is named WAIVER-NOT-USER
- зміна: script · fix-scope.sh § REPRO-DROPPED + verdict
- причина: adherence

## L-063 · system · history · applied
- з: ISTL-7708 retro-3 · 2026-10-26
- урок: When the cache is kept after a merge, the shipped round's evidence is rotated by a script (history.sh archive --rotate), never moved by an agent's mv
- зміна: script · history.py cmd_archive --rotate + dev-close § 4.4 line replaced
- причина: gap

## L-064 · system · merge-to-dev · applied
- з: ISTL-7706 retro-3 · 2026-10-26
- урок: A merge that changes the lint toolchain (lint-tool versions in the lock, eslint/prettier config) lints the whole src/, not only the files it changed
- зміна: script · .claude/scripts/merge-to-dev.sh — run_lint: lint_tools diff HEAD^1..HEAD → whole tree
- причина: gap

## L-065 · tech · merge-to-dev · applied
- з: ISTL-7706 retro-3 · 2026-10-26
- урок: A red merged tree re-runs each failing spec (≤5) on HEAD^1 with the same deps and labels it red on origin/dev too or green there (this merge breaks it)
- зміна: script · .claude/scripts/merge-to-dev.sh — red_on_base after unit suite RED
- причина: gap

## L-066 · system · phase-launch-guard · proposed
- з: ISTL-7706 retro-3 · 2026-10-26
- урок: A selector whose option the launch checks would refuse (command in the description not the label, or another KEY than the session holds) is refused while it is built
- зміна: hook · .claude/hooks/phase-launch-guard.sh — PreToolUse(AskUserQuestion) branch + 2 hooks-contract fixtures
- причина: adherence

## L-067 · system · dev-merge · applied
- з: ISTL-7706 retro-3 · 2026-10-26
- урок: Fixing a red merged tree is no dispute: no selector before the fix; the person sees the diff at the re-asked Merge gate
- зміна: consolidate · .claude/skills/dev-merge/SKILL.md — exit 4 red-tree selector removed · −334 B
- причина: adherence

## L-068 · system · * · applied
- з: ISTL-7711 retro-2 · 2026-10-26
- урок: коли версії eslint / prettier / їхніх плагінів у lock або їхній конфіг відрізняються від бази, fe-check lint у worktree лінтить увесь src/ — те саме правило, що L-064 дав мержу, з однієї спільної функції
- зміна: script · `.claude/scripts/lib/lint-tools.sh` + `fe-check.sh` step_lint + `merge-to-dev.sh` run_lint — lint_tool_moved
- причина: gap

## L-069 · system · * · applied
- з: ISTL-7711 retro-2 · 2026-10-26
- урок: ★, чий When — FE-IMPACT або інший крок /dev-push, стає знахідкою scenarios-lint на гейті плану: ★ доводиться артефактом на дереві, запис у FE-IMPACT — під-рядком
- зміна: script · `.claude/scripts/scenarios-lint.sh` § 5d
- причина: gap

## L-070 · system · * · applied
- з: ISTL-7711 retro-2 · 2026-10-26
- урок: кожен person-owned блокуючий пункт критика плану питають на гейті, як Open questions, по 4 за виклик — рядок «див. plan-critic.md» нічого не питає
- зміна: script · `.claude/workflows/plan-panel.js` + consolidate `skills/dev-plan/SKILL.md`, `rules/phase-report.md` § 3 · −55 B
- причина: gap

## L-071 · system · angular-conventions · applied
- з: ISTL-7707 retro-1 · 2026-10-26
- урок: An ngSrc fill image has no size of its own: its wrapper gets position: relative and the old img's height at every breakpoint, its skeleton the same
- зміна: rule · rules/angular-conventions.md — fill wrapper/skeleton height; NG8113 and data-testid clauses compressed · −203 B
- причина: gap

## L-072 · system · fix-scope · applied
- з: ISTL-7707 retro-1 · 2026-10-26
- урок: A fix round that cites a file outside src/ (script, config) counts it in scope like any cited path
- зміна: script · scripts/fix-scope.sh — EXT gains cjs, sh, py, yml
- причина: bug

## L-073 · system · dangerous-actions-blocker · applied
- з: ISTL-7707 retro-1 · 2026-10-26
- урок: The hook resolves a relative script path against the last cd target (else ROOT) before checking it is tracked
- зміна: hook · hooks/dangerous-actions-blocker.sh — normpath relative script paths + hooks-contract-test fixture
- причина: bug

## L-074 · system · * · applied
- з: ISTL-7711 retro-3 · 2026-10-26
- урок: лінт-тулчейн «рухався», лише якщо змінився після останнього коміту гілки, що вже в dev (merge-base origin/dev HEAD) — що вже в dev, те перелінтував мерж (L-064); виправлення бази L-068
- зміна: script · `.claude/scripts/fe-check.sh` § step_lint — база lint_tool_moved = merge-base origin/dev HEAD
- причина: bug

## L-075 · system · * · applied
- з: ISTL-7711 retro-3 · 2026-10-26
- урок: результат warm runner'а дійсний, лише якщо цикл ПОЧАВСЯ після найновішої правки; правка посеред збірки без наступного циклу → rc 6 (перезапуск)
- зміна: script · `.claude/scripts/lib/fe-warm.py` § wait loop — began = cycle_start
- причина: bug

## L-076 · system · * · applied
- з: ISTL-7711 retro-3 · 2026-10-26
- урок: рядок стану, що засвідчує дію скрипта, пише сам скрипт за своїм вердиктом — spec-sync APPLIED пише spec-sync done
- зміна: script · `.claude/scripts/spec-sync.sh` apply + consolidate `skills/dev-close/SKILL.md` § 4.2 · −106 B
- причина: adherence

## L-077 · decision · icon-system · applied
- з: ISTL-7708 retro-4 · 2026-10-26
- урок: app-icon host is inline with a block svg: step 5 decides the host once (inline-flex; vertical-align: middle) and verifies one row per layout family, not per-site compensation
- зміна: brief · lessons.md — icon-system host decision before step 5

## L-078 · system · verify · proposed
- з: ISTL-7708 retro-4 · 2026-10-26
- урок: a playwright-cli run-code or loop with no timeout >= 300000 is refused by a hook: over 120 s it drifts into the background and the agent never ends
- зміна: hook · dangerous-actions-blocker.sh — refuse run-code/loop without timeout · −40 B verify.md:102
- причина: adherence

## L-079 · system · review · applied
- з: ISTL-7708 retro-4 · 2026-10-26
- урок: the lost-library-CSS scan stays silent on explicitly compensated sites, knows the Material button context and scans every changed template with an added app-icon
- зміна: script · lib/lib-css-lost.mjs — settled hits, button context, app-icon files
- причина: bug

## L-080 · system · e2e · applied
- з: ISTL-7708 retro-4 · 2026-10-26
- урок: e2e teardown refuses even with --force while the ticket is mid-phase (last phase line started); only --force-live overrides
- зміна: script · e2e.sh — cmd_teardown mid-phase guard
- причина: gap

## L-081 · system · history · applied
- з: ISTL-7708 retro-4 · 2026-10-26
- урок: archive --rotate keeps in work/ everything the next round stands on, the ticket's fetch caches included
- зміна: script · history.py — STAY += .ticket-state.json .ctx-hashes
- причина: bug

## L-082 · system · static-assets · applied
- з: ISTL-7707 retro-2 · 2026-10-27
- урок: Видалення/перейменування файлу в src/assets лишає його в задеплоєному бакеті (deploy-s3: s3 sync без --delete, terraform-managed). Критерій про 404 / звільнене місце на середовищі = not FE (DevOps): питати на гейті плану, писати в FE-IMPACT; перевіряти за content-type (SPA-fallback дає 200 text/html).
- зміна: brief · lessons.md — static-assets; зняти, коли --delete з'явиться в terraform-шаблоні deploy-s3
- причина: gap

## L-083 · system · * · applied
- з: ISTL-7708 retro-5 · 2026-10-27
- урок: fe-check takes the files for prettier --check from .lintstagedrc.json's prettier globs among the changed files (any directory); eslint stays on CI's scope; whole-tree mode widens eslint only
- зміна: script · `.claude/scripts/fe-check.sh` — step_lint: prettier list = changed files matching lint-staged prettier globs, no src/ filter
- причина: bug

## L-084 · system · * · applied
- з: ISTL-7708 retro-5 · 2026-10-27
- урок: The lib-css scan compares against the branch's last commit already in dev (merge-base origin/dev HEAD) when it is newer than the main base; lines the round cannot change are not a hit
- зміна: script · `.claude/scripts/ship-preflight.sh` — scan: lib-css-lost.mjs base = dev merge-base when it descends from the main one
- причина: gap

## L-085 · system · * · applied
- з: ISTL-7708 retro-5 · 2026-10-27
- урок: An account red is explained by role and credentials read from stl-dev users; a route lacking the credential is excluded naming it; a role is never inferred from a fixture name
- зміна: agent · `.claude/agents/e2e-author.md` — tools + mcp__mongodb__find, § Write «Account reds» bullet; description and § Record shortened · −45 B
- причина: gap

## L-086 · system · * · applied
- з: ISTL-7708 retro-5 · 2026-10-27
- урок: perf.sh compare rewrites only the ## sections it prints itself; any other section of the old compare.md (a criterion's hand summary) is carried over
- зміна: script · `.claude/scripts/perf/perf.sh` — compare: carry over ## sections compare.mjs does not print
- причина: gap

## L-087 · system · * · applied
- з: ISTL-7708 retro-5 · 2026-10-27
- урок: Two runtime spec-map rows with one title on one route are a scenarios-lint finding at the plan gate: the own check goes into the ★ row's Assert or gets its own Scenario; the ac-ledger rowsOf exception becomes unnecessary
- зміна: script · `.claude/scripts/scenarios-lint.sh` — new § 5c one title per runtime route; consolidate `.claude/scripts/lib/ac-ledger.ts` rowsOf exception removed · −197 B
- причина: gap

## L-088 · system · dev-plan · applied
- з: ISTL-7911 retro-1 · 2026-10-28
- урок: Gate answers and lint findings are point edits; a re-plan spawn after the gate returns only the changed sections and spec-map rows, never whole files
- зміна: skill · .claude/skills/dev-plan/SKILL.md — point edits after the gate · −68 B
- причина: gap

## L-089 · system · reviewer · applied
- з: ISTL-7911 retro-1 · 2026-10-28
- урок: A fix: that swaps an RxJS operator or adds an error branch names what queued items see meanwhile and which step's error it catches
- зміна: agent · .claude/agents/reviewer.md — async fix direction · −5 B
- причина: gap

## L-090 · system · implement-flow · applied
- з: ISTL-7911 retro-1 · 2026-10-28
- урок: A criterion's Implement scope includes every plan.md Amendments line that names one of its steps; the amendment overrides the step
- зміна: script · .claude/workflows/implement-flow.js — Amendments in green and critic scope
- причина: gap

## L-091 · system · e2e · applied
- з: ISTL-7911 retro-1 · 2026-10-28
- урок: e2e lint runs every gate even after a red one, and its last line lists every gate that failed
- зміна: script · .claude/scripts/e2e.sh — cmd_lint collects failures
- причина: bug

## L-092 · system · implement-flow · applied
- з: ISTL-7911 retro-1 · 2026-10-28
- урок: A Green stop on an existing spec whose source sibling a fix item of the round anchors is an outdated spec: spec-author rewrites it in-flow and Green runs again (extends L-052)
- зміна: script · .claude/workflows/implement-flow.js — in-flow outdated rewrite on Green
- причина: gap

## L-093 · system · istl-cockpit · applied
- з: ISTL-7911 retro-1 · 2026-10-28
- урок: A reloaded cockpit module first stops the previous instance's heartbeat and drops its claim, then starts its own
- зміна: script · .claude/mods/istl-cockpit/hooks/register.tsx — one instance per process + pane.test fixture
- причина: bug

## L-094 · system · dev-push · applied
- з: ISTL-7710 retro-2 · 2026-10-28
- урок: An expected result in FE-IMPACT How to verify is one a verify row saw or the diff makes; untouched behavior is as before, no detail
- зміна: consolidate · .claude/skills/dev-push/impact.md — facts-only line sharpened, header why to rationale · −76 B
- причина: adherence

## L-095 · system · fe-check · applied
- з: ISTL-7710 retro-2 · 2026-10-28
- урок: A warm-runner result is no verdict when any file changed during its first full build: rc 6 and a restart
- зміна: script · .claude/scripts/lib/fe-warm.py — edited_between + cmd_test check
- причина: bug

## L-096 · system · dev-push · applied
- з: ISTL-7710 retro-2 · 2026-10-28
- урок: Returns from a person closed by this round get one Jira reply at Push: an ADF mention of the reporter, Фейл / Не фейл per item, own gate
- зміна: skill · .claude/skills/dev-push/impact.md — step 4 QA reply; pr-ci why to rationale · −4 B
- причина: gap

## L-097 · system · e2e · applied
- з: ISTL-7710 retro-2 · 2026-10-28
- урок: git output with paths is read with -z and split on NUL, never .split(): e2e repo paths carry spaces
- зміна: script · .claude/scripts/e2e-affected.py — changed_files reads -z
- причина: bug

## L-098 · system · freshness · applied
- з: ISTL-7708 retro-6 · 2026-10-28
- урок: A branch already in dev and behind main gets a merge-tree count of merging main in, plus the files our dev merges changed by hand — never a guess
- зміна: script · .claude/scripts/freshness.sh — merge-in probe for a shipped branch behind main
- причина: gap

## L-099 · system · dev-research · applied
- з: ISTL-7708 retro-6 · 2026-10-28
- урок: An open return's items are not fix-or-explain disputes until /dev-retro sorts them into ours, pre-existing and decided at a gate, each with git or history evidence
- зміна: consolidate · .claude/skills/dev-research/returning.md — D9 rewritten · −16 B
- причина: adherence

## L-100 · system · merge-to-dev · applied
- з: ISTL-7708 retro-6 · 2026-10-28
- урок: --apply restores a path the merge deleted when one side still has it
- зміна: script · .claude/scripts/merge-to-dev.sh — apply_provided accepts a deleted path present in dev or the feature
- причина: bug

## L-101 · system · fe-check · applied
- з: ISTL-7708 retro-6 · 2026-10-28
- урок: A package-lock that moved under the tree relinks node_modules from the deps store before fe-check's first step
- зміна: script · .claude/scripts/fe-check.sh — deps_current check, relink before steps
- причина: gap

## L-102 · system · * · applied
- з: ISTL-7911 retro-2 · 2026-10-28
- урок: Decision, що відступає від критерію тікета або зважує один AC проти іншого без відповіді з гейту, ловить scenarios-lint — її переносять в Open questions
- зміна: script · .claude/scripts/scenarios-lint.sh — § 7
- причина: adherence

## L-103 · system · * · applied
- з: ISTL-7911 retro-2 · 2026-10-28
- урок: Компонент, який план замінює, — теж removal: кожен його виклик зберігає джерело аргументів, або план записує зміну
- зміна: consolidate · .claude/agents/plan-critic.md — лінза L-004 на замінений компонент і аргументи викликів · −56 B
- причина: adherence

## L-104 · system · * · applied
- з: ISTL-7911 retro-2 · 2026-10-28
- урок: Decision на передумові, яку сама називає недоведеною, ловить scenarios-lint — довести (код BE, документ stl-dev) або спитати
- зміна: script · .claude/scripts/scenarios-lint.sh — § 7b
- причина: adherence

## L-105 · system · * · applied
- з: ISTL-7858 retro-2 · 2026-10-28
- урок: Перед кодом і перед push тікет перевіряють на зміни після research: новий коментар, вкладення, правка опису чи поля → NEEDS-DECISION, поки дельту не прочитано.
- зміна: script · .claude/scripts/freshness.sh — рядок тікет + ticket-changed; dev-implement/SKILL.md § 1.2, dev-push/SKILL.md § (a) — будь-який інший NEEDS-DECISION → STOP · −41 B
- причина: gap

## L-106 · tech · * · applied
- з: ISTL-7858 retro-3 · 2026-10-28
- урок: Якщо повний набір тестів на merged tree червоний і в лозі є таймаути, червоні файли один раз проганяють окремо; усі зелені → 🟠 flaky під навантаженням; набір іде під heavy-локом.
- зміна: script · .claude/scripts/merge-to-dev.sh — run_checks: heavy lock + rerun of timed-out reds
- причина: bug

## L-107 · system · * · applied
- з: ISTL-7858 retro-3 · 2026-10-28
- урок: Наявний (?) спек-файл свого критерію, що перестав компілюватись на Green (TSxxxx), — застарілий: spec-author переписує його в тому ж прогоні, як L-092 у fix-раундах.
- зміна: script · .claude/workflows/implement-flow.js — Green stale branch on a first round
- причина: gap

## L-108 · system · * · applied
- з: ISTL-7858 retro-3 · 2026-10-28
- урок: Прогноз конфліктів із dev на push — рядок «Зверни увагу» з файлами, а не диспут; сторону обирають раз, на /dev-merge.
- зміна: consolidate · .claude/skills/dev-push/SKILL.md — § 1(a) dev-conflicts · −17 B
- причина: adherence

## L-109 · system · implement · applied
- з: ISTL-7911 retro-3 · 2026-10-30
- урок: A spec-map row marking an existing spec MODIFIED is owed a test until its file moved since the round's base; Red rewrites it before Green
- зміна: script · .claude/scripts/lib/ac-specs.ts — MODIFIED row untouched since implement-base emitted as ?<path>
- причина: gap

## L-110 · system · verify · applied
- з: ISTL-7911 retro-3 · 2026-10-30
- урок: Cheap static checks of test code run before the run that proves it: lint and its fixes before the one own-suite run
- зміна: script · .claude/workflows/verify-flow.js — lint and author:lint before certifyOwn()
- причина: gap

## L-111 · system · e2e · applied
- з: ISTL-7911 retro-3 · 2026-10-30
- урок: A test interrupted or never started proves nothing: recorded skipped, the run ends PARTIAL with the ids still owed
- зміна: script · .claude/scripts/lib/e2e-results.py + .claude/scripts/e2e.sh — interrupted → skipped, PARTIAL verdict
- причина: bug

## L-112 · system · implement-flow · applied
- з: ISTL-7895 retro-1 · 2026-10-30
- урок: A Green or Check stop on a spec the ticket's spec map owns (any criterion's Target) or whose source a fix item names is outdated: the spec-author rewrites it in-flow given the failing line; still red after the rewrite → stop without re-running the gate
- зміна: script · .claude/workflows/implement-flow.js — one outdated-spec rule (spec-map Target or fix-item source) replaces the L-092/L-107 branches; rewrite gets the failing line, a red rewrite stops
- причина: gap

## L-113 · system · automatch-* · applied
- з: ISTL-7895 retro-1 · 2026-10-30
- урок: Capability trap (AutoMatch buyer page): the buyer's program in the new design is the automatch-program-card on /auto-match; subscription2-view is the old design the user never sees, and new blocks never go there
- зміна: brief · lessons.md — planner reads it through plan.md § Brief for automatch-* tickets
- причина: gap

## L-114 · system · reviewer · applied
- з: ISTL-7895 retro-1 · 2026-10-30
- урок: A fix: for state stale after a mutation names the refresh path another mutation of that component already uses, with every step, not one field
- зміна: agent · .claude/agents/reviewer.md — § Output fix: rule merged into the L-089 line; duplicate -C rule dropped from Start with the diff (+24 B net)
- причина: gap

## L-115 · system · scenarios-lint · applied
- з: ISTL-7895 retro-1 · 2026-10-30
- урок: An Amendments line ends with '· scenarios: <changed titles> | none — <why>'; scenarios-lint flags a line without that tail, and Implement does not start until the planner adds it
- зміна: script · .claude/scripts/scenarios-lint.sh — § 7c amendment without a scenarios sweep; consolidate phase-report.md § 4 + skills/dev-implement/SKILL.md § 1 step 2 and § 3
- причина: adherence

## L-116 · system · verify · applied
- з: ISTL-7895 retro-1 · 2026-10-30
- урок: An own e2e test red while every row it carries PASSes by hand is STALE: the e2e-author updates it in the same review round, and the own re-run certifies it
- зміна: script · .claude/workflows/verify-flow.js — own test red with all its rows PASS by hand joins stale for the author
- причина: gap

## L-117 · system · merge-to-dev · applied
- з: ISTL-7895 retro-1 · 2026-10-30
- урок: The merged-tree verify runs ng build in dev-ci's configuration: tsc never type-checks templates, so a .ts taken from one side with its .html merged clean from the other only fails in the build
- зміна: script · .claude/scripts/merge-to-dev.sh run_checks — ng build after the suite; skills/dev-merge/SKILL.md copies
- причина: gap

## L-118 · system · reviewer · applied
- з: ISTL-7923 retro-1 · 2026-10-30
- урок: A fix: that changes an RxJS pipe (an operator, its order, an error branch) walks the states the pipe starts from (value set · unset · its request failed) and the retry after a failure, a red-spec: each
- зміна: consolidate · `.claude/agents/reviewer.md` — § Output L-089 fix: line widened to the pipe start states; duplicate Tests: hunt line and the Start-with-the-diff context phrase dropped · −43 B
- причина: gap

## L-119 · system · phase-report · applied
- з: ISTL-7923 retro-1 · 2026-10-30
- урок: A question handed to a person (Спитати <who>) stays open until that person answers; no approval binds its recommended option
- зміна: rule · `.claude/rules/phase-report.md` — § 3 Спитати line: no approval binds its options; two parentheticals dropped · −7 B
- причина: gap

## L-120 · system · fe-check · applied
- з: ISTL-7923 retro-1 · 2026-10-30
- урок: A rule whose violation shows in the added lines is checked by fe-check lint at implement, not by the reviewer
- зміна: script · `.claude/scripts/fe-check.sh` — § step_lint runs new lib/rule_scan.py (deep-relative, effect-writes) on added lines; async-signals.md:13 and naming-structure.md:15 point at it · −1 B
- причина: adherence

## L-121 · system · dev-push · applied
- з: ISTL-7923 retro-1 · 2026-10-30
- урок: The FE-Impact gate shows which answers of people went into the doc and which questions are still open
- зміна: script · `.claude/scripts/dev-impact.sh` — stdout decisions: block from state.md settled / gate: / open wait: lines; impact.md § 3 puts it in the question; fe-impact.md header QA · BE · −8 B
- причина: gap

## L-122 · plan · qa-cases · applied
- з: ISTL-7895 retro-2 · 2026-11-01
- урок: кожен список приймання тікета (UX acceptance, Additional) — це AC у нумерації QA, кожен пункт отримує QA-кейс
- зміна: consolidate · .claude/agents/qa-cases.md — «every AC» замінено на кожен список приймання; прибрано дужку про автора/дату і хвіст історії в рядку Запит/БД · −6 B

## L-123 · system · review · rejected
- з: ISTL-7918 retro-1 · 2026-11-04
- урок: відхід від тікета вільним текстом на гейті — спір § 3, першою опцією Спитати <reporter>
- зміна: consolidate · .claude/rules/flow-phase-report.md — § 3 ticket departure охоплює відповідь на гейті, дубль у § 5 прибрано · −5 B

## L-124 · system · verify · applied
- з: ISTL-7918 retro-1 · 2026-11-04
- урок: кейс PASS лише коли пройдено кожну сторінку, роль і дію, що він називає; пропущена частина — NOT-RUN, і фікс-раунд її проганяє
- зміна: consolidate · .claude/agents/verify.md, skills/dev-review/SKILL.md, workflows/review-flow.js — PASS визначено, NOT-RUN = не прогнано повністю, cases фікс-раунду = його пункти + останні NOT-RUN · −43 B

## L-125 · system · plan · applied
- з: ISTL-7918 retro-1 · 2026-11-04
- урок: поведінка, яку тікет хоче на кожній сторінці, інвентаризується grep-ом кожного обробника дії, а не старих місць виклику
- зміна: consolidate · .claude/agents/planner.md — Removal inventory + Changed shared method злито в Inventory by grep, що покриває й поведінку на кожній сторінці · −38 B

## L-126 · plan · * · applied
- з: ISTL-7958 retro-1 · 2026-11-09
- урок: кожне посилання, яке називає тікет, відкривається в кейсі дослівно, потім з URL-параметрами з інших AC; інший маршрут до екрана його не замінює
- зміна: consolidate · .claude/agents/qa-cases.md — історію ISTL-7895 у § Read 1 і рядок «No such file» у § Read 5 прибрано, правило про посилання з тікета в § Write · −7 B
- причина: gap

## L-127 · implement · * · applied
- з: ISTL-7958 retro-1 · 2026-11-09
- урок: @defer разом з @placeholder дає @error, який показує те, що блок замінює
- зміна: consolidate · .claude/rules/code-component-patterns.md — § Control flow: (with @placeholder / @loading) замінено на @error-fallback, рядок про @empty стиснуто · −8 B
- причина: gap

## L-128 · plan · plan · applied
- з: ISTL-7930 retro-1 · 2026-11-09
- урок: Читачі URL-ключа — кожен компонент на маршруті, що читає queryParams, а не лише ті, де ключ названо
- зміна: consolidate · `.claude/agents/planner.md` — § Do 5: рядок про 7708/7918 замінено правилом про читачів URL-ключа · −1 B
- причина: gap

## L-129 · system · qa-cases · applied
- з: ISTL-7974 retro-1 · 2026-11-10
- урок: A case that applies a value from a source (BE answer, URL) starts from a state without it and checks the screen and the request against the source, not one view against another
- зміна: consolidate · agents/qa-cases.md — template lines Кроки and Запит replaced · −5 B

## L-130 · system · reviewer · applied
- з: ISTL-7951 retro-1 · 2026-11-11
- урок: розбіжність із тікетом, яку можна показати кроками, блокує, навіть коли повтор чи очікування її обходить
- зміна: consolidate · agents/reviewer.md — § Severity, визначення Blocking замінено коротшим і прив'язаним до тікета · −75 B

## L-131 · system · verify · applied
- з: ISTL-7951 retro-1 · 2026-11-11
- урок: Екран кейсу оцінюється на скріншоті proving state: названий текст читається, введені значення на місці
- зміна: consolidate · agents/verify.md — § Per case, кроки 2 і 5 злито; історія ISTL-0796 → rationale · −10 B

## L-132 · system · qa-cases · applied
- з: ISTL-7951 retro-1 · 2026-11-11
- урок: кожне правило опису тікета — критерій, і кожна гілка «або» в ньому отримує свій кейс
- зміна: consolidate · agents/qa-cases.md — § Read 2, рядок L-122 розширено на правила опису; історія ISTL-7858 → rationale · −3 B

## L-133 · decision · planner · applied
- з: ISTL-7918 retro-2 · 2026-11-11
- урок: відповідь на гейті, що суперечить правилу людей тікета, — суперечність двох людей, а не вирішене питання
- зміна: consolidate · .claude/agents/planner.md — Hard rules 3–4 замінено: гейт-відповідь проти правила тікета названо в правилі 3, правило 4 звужено; історія ISTL-7895 → rationale/planner.md · −124 B

## L-134 · system · planner · applied
- з: ISTL-7918 retro-3 · 2026-11-12
- урок: файл, який план змінює і який dev теж змінив, планувальник читає як у dev; ролі й контролі звідти — у Стани
- зміна: consolidate · .claude/agents/planner.md — § Do 3 рядок про git diff HEAD...origin/dev замість трьох прикладів-історій (перенесено в rationale) · −49 B
