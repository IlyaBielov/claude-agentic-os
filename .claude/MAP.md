# Agentic OS — карта

Згенеровано `bash .claude/scripts/health/system-doctor.sh --map > .claude/MAP.md`; руками не правити —
доктор (`--map --check`) тримає файл свіжим. Скрипти й артефакти — ті, що називають SKILL.md і файли поруч із ним.

| крок | команда | SKILL.md | workflow | агенти | скрипти | артефакти work/<KEY>/ |
|---|---|---|---|---|---|---|
| 1 Research | `/dev-research` | skills/dev-research/SKILL.md | — | jira-ticket, jira-captions, jira-related | jira-key.sh, history.sh, jira-ctx-changed.sh, research-report.sh, worktree-setup.sh, worktree-serve.sh, git-branch.sh, research-write.sh, state-log.sh, git-context.sh, claude-reseed.sh, jira-fetch.sh, jira-attachments.sh, jira-slice.sh, jira-verdict.sh, deps-store.sh | research.md, .ticket-state.json, git.md |
| 2 Plan | `/dev-plan` | skills/dev-plan/SKILL.md | plan-panel.js | planner, qa-cases, plan-critic | claude-reseed.sh, fix-list.sh | research.md, qa-cases.md, plan.md |
| 3 Implement | `/dev-implement` | skills/dev-implement/SKILL.md | implement-flow.js | implementer | fix-list.sh, worktree-setup.sh, freshness.sh, worktree-serve.sh, ship-preflight.sh, fe-check.sh | — |
| 4 Review | `/dev-review` | skills/dev-review/SKILL.md | review-flow.js | reviewer, verify, qa-cases | ws.sh, fix-list.sh | qa-cases.md, review.md |
| 5 Push | `/dev-push` | skills/dev-push/SKILL.md | — | — | worktree-setup.sh, freshness.sh, ship-preflight.sh, fe-check.sh, state-log.sh, merge-to-dev.sh, phase-times.sh, dev-impact.sh, jira-upload.sh | state.md, <KEY>-FE-IMPACT.md |
| 6 Merge | `/dev-merge` | skills/dev-merge/SKILL.md | — | implementer | merge-to-dev.sh, state-log.sh, deps-store.sh | state.md |

**Поза потоком**

| команда | SKILL.md | workflow | агенти | скрипти | артефакти work/<KEY>/ |
|---|---|---|---|---|---|
| `/dev-close` | skills/dev-close/SKILL.md | — | — | state-log.sh, history.sh, worktree-teardown.sh, baseline.sh | — |
| `/dev-serve` | skills/dev-serve/SKILL.md | — | — | worktree-serve.sh, worktree-stop.sh | — |
| `/dev-be-serve` | skills/dev-be-serve/SKILL.md | — | — | be-serve.sh, be-status.sh, claude-be-index.sh | — |
| `/dev-figma` | skills/dev-figma/SKILL.md | — | — | design-tokens.sh, claude-db.sh | design.md |
| `/dev-retro` | skills/dev-retro/SKILL.md | — | retro | history.sh, phase-times.sh, research-write.sh, system-doctor.sh, hooks-contract-test.sh, session-trace.sh | ticket.md, session-trace.md |
| `/dev-sweep` | skills/dev-sweep/SKILL.md | — | — | ws.sh, git-branch.sh, history.sh, worktree-teardown.sh | — |
| `/dev-exit` | skills/dev-exit/SKILL.md | — | — | state-log.sh, be-status.sh, worktree-stop.sh, be-stop.sh, session-note.sh | state.md |

**Hooks** (`.claude/hooks/`, wired in `settings.local.json`)

- `dangerous-actions-blocker.sh` — PreToolUse (Bash)
- `path-guard.sh` — PreToolUse (Write|Edit|MultiEdit|NotebookEdit|Bash)
- `phase-launch-guard.sh` — PreToolUse (Skill)
- `scout-bash-guard.sh` — не в settings (frontmatter агента)
- `secrets-read-blocker.sh` — PreToolUse (Read|Grep|Bash|mcp__webstorm__read_file|mcp__webstorm__search_text|mcp__webstorm__search_regex|mcp__webstorm__search_file)
- `session-handoff-end.sh` — SessionEnd
- `session-resume-start.sh` — SessionStart (startup|resume|clear|compact)

**Mods** (`.claude/mods/`)

- `istl-cockpit` — команди: /dev-cockpit, /dev-notify

**Rules** (`.claude/rules/`)

- flow: artifacts · dev-db · figma · measurement · os-internals · phase-report · state-machine · verify-design
- code: accessibility · angular-conventions · async-signals · component-patterns · domain-knowledge · forms-data · naming-structure · scss-bem · signal-store · typescript
