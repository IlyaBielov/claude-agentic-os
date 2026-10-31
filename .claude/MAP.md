# Agentic OS — карта

Згенеровано `bash .claude/scripts/health/system-doctor.sh --map > .claude/MAP.md`; руками не правити —
доктор (`--map --check`) тримає файл свіжим. Скрипти й артефакти — ті, що називають SKILL.md і файли поруч із ним.

| крок | команда | SKILL.md | workflow | агенти | скрипти | артефакти work/<KEY>/ |
|---|---|---|---|---|---|---|
| 1 Research | `/dev-research` | skills/dev-research/SKILL.md | — | jira-ticket, jira-captions, jira-related, digest-editor | jira-key.sh, history.sh, jira-ctx-changed.sh, research-report.sh, worktree-setup.sh, worktree-serve.sh, git-branch.sh, research-write.sh, state-log.sh, git-context.sh, claude-reseed.sh, jira-fetch.sh, jira-attachments.sh, jira-slice.sh, jira-verdict.sh, deps-store.sh | research.md, .ticket-state.json, git.md |
| 2 Plan | `/dev-plan` | skills/dev-plan/SKILL.md | plan-panel.js | scout, planner, verify | worktree-setup.sh, claude-reseed.sh, history.sh, claude-db.sh, freshness.sh, e2e.sh, research-write.sh, scenarios-lint.sh, ac-status.sh, state-log.sh | research.md, ticket.md, design.md, plan.result.json, plan-critic.md, scenarios.md, fix-list.md |
| 3 Implement | `/dev-implement` | skills/dev-implement/SKILL.md | implement-flow.js | implementer, spec-author, scout, impl-critic | worktree-setup.sh, freshness.sh, worktree-serve.sh, fe-check.sh, red-proof.sh, be-status.sh, scenarios-lint.sh, perf.sh, epoch.sh, design-check.sh, ac-status.sh, spec-tamper.sh, ac-ledger.sh | ac-runs.md, fix-list.md, implement.result.json |
| 4 Review | `/dev-review` | skills/dev-review/SKILL.md | review-flow.js, review-panel.js, verify-flow.js | reviewer, verify | review-bundle.sh, ac-ledger.sh, be-status.sh, worktree-stop.sh, worktree-serve.sh, e2e.sh, baseline.sh, floor-guard.sh, fix-scope.sh, coderabbit.sh, spec-tamper.sh | ticket.md, plan.md, coderabbit.md, design.md, review.md, fix-list.md |
| 5 Push | `/dev-push` | skills/dev-push/SKILL.md | — | — | worktree-setup.sh, freshness.sh, review-bundle.sh, ship-preflight.sh, fe-check.sh, state-log.sh, merge-to-dev.sh, phase-times.sh, dev-impact.sh, jira-upload.sh | state.md, <KEY>-FE-IMPACT.md |
| 6 Merge | `/dev-merge` | skills/dev-merge/SKILL.md | — | verify, implementer | merge-to-dev.sh, state-log.sh, deps-store.sh, e2e.sh, dev-smoke.sh | state.md, verify.md |

**Поза потоком**

| команда | SKILL.md | workflow | агенти | скрипти | артефакти work/<KEY>/ |
|---|---|---|---|---|---|
| `/dev-close` | skills/dev-close/SKILL.md | — | retro, verify | state-log.sh, spec-sync.sh, e2e.sh, history.sh, worktree-teardown.sh, baseline.sh | state.md, session-trace.md |
| `/dev-serve` | skills/dev-serve/SKILL.md | — | — | worktree-serve.sh, worktree-stop.sh | — |
| `/dev-be-serve` | skills/dev-be-serve/SKILL.md | — | — | be-serve.sh, be-status.sh, claude-be-index.sh | — |
| `/dev-figma` | skills/dev-figma/SKILL.md | — | — | design-tokens.sh, claude-db.sh | design.md |
| `/dev-retro` | skills/dev-retro/SKILL.md | — | retro | history.sh, session-trace.sh, research-write.sh, system-doctor.sh, hooks-contract-test.sh | session-trace.md, ticket.md |
| `/dev-sweep` | skills/dev-sweep/SKILL.md | — | — | ws.sh, git-branch.sh, e2e.sh, history.sh, worktree-teardown.sh | — |
| `/dev-exit` | skills/dev-exit/SKILL.md | — | — | state-log.sh, e2e.sh, be-status.sh, worktree-stop.sh, be-stop.sh, session-note.sh | state.md |

**Hooks** (`.claude/hooks/`, wired in `settings.local.json`)

- `dangerous-actions-blocker.sh` — PreToolUse (Bash)
- `path-guard.sh` — PreToolUse (Write|Edit|MultiEdit|NotebookEdit|Bash)
- `phase-launch-guard.sh` — PreToolUse (Skill)
- `scout-bash-guard.sh` — не в settings (frontmatter агента)
- `secrets-read-blocker.sh` — PreToolUse (Read|Grep|Bash|mcp__webstorm__read_file|mcp__webstorm__search_text|mcp__webstorm__search_regex|mcp__webstorm__search_file)
- `session-handoff-end.sh` — SessionEnd
- `session-resume-start.sh` — SessionStart (startup|resume|clear|compact)
- `spec-nudge.sh` — PostToolUse (Write|Edit)

**Mods** (`.claude/mods/`)

- `istl-cockpit` — команди: /dev-cockpit, /dev-notify

**Rules** (`.claude/rules/`)

- flow: artifacts · dev-db · e2e-repo · figma · measurement · os-internals · phase-report · state-machine · tdd-bdd · verify-design · verify-media
- code: accessibility · angular-conventions · async-signals · component-patterns · domain-knowledge · forms-data · naming-structure · scss-bem · signal-store · typescript
