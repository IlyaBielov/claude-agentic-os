# dev-diff — the ticket's diff pane

A Claude Code mod (a function-hooks plugin) for the Agentic OS. The built-in `/diff`
follows the session's cwd, and the workspace root is not a git repo, so it shows
nothing here. This pane follows the ticket worktree the session works on.

## How it loads

It lives in `.claude/skills/dev-diff/`. Claude Code adopts a plugin folder from the
project's `.claude/skills/` by itself (origin `dev-diff@skills-dir`) in an interactive
session of a **trusted** workspace; `claude -p` never loads it. Saving a file here
hot-reloads it in every running session of this workspace.

Turn it off for yourself with `"enabledPlugins": { "dev-diff@skills-dir": false }`
in `~/.claude/settings.json`.

## What it shows

- Opens when a session works on a ticket: any `/dev-<command> KEY` from `/dev-research` to `/dev-spec-sync`
  (typed or launched from a gate; a Jira link counts as the KEY), an Edit/Write in a git repo, or
  `/dev-diff [KEY|path|main|head|off]`. A new session, a question about a ticket and `/dev-exit` open nothing.
- The tab is named by the KEY, or by the repo outside a ticket (the workspace root is the Agentic OS
  repo, so its edits show here too).
- Before the ticket has a worktree (Research, Plan) the pane is the card alone — phase, title, Jira,
  the gate line; the diff joins on the next refresh after `/dev-workspace` makes the worktree.
- Card: KEY · phase k/10 (amber with 🔒 while a gate waits) · title · branch with `N unpushed` / `main +N`.
- Links: serve (dot from the status line's probes) · PR · Jira.
- `◆` gate line: open questions (Plan) · fix round (Implement) · verdict, criteria, e2e (Verify) · blocking / non-blocking (Review).
- Scope check: `▲` not in the plan · `✗` / `~` RED spec touched since the freeze · `≠` conflicts with `origin/dev`
  (Review onwards; a merge-tree probe in a throwaway index, nothing in the worktree changes).
- `●N` review / fix-round findings per file; in the file view `:line` opens WebStorm there.
- Keys: `b` vs HEAD / vs main · `r` refresh · `a` all diffs · `f` flagged only · `g` lockfiles · `n` `p` `l` in a file · `o` WebStorm.

It reads what the OS already writes — `work/<KEY>/` (ticket, state, plan, fix-list, scenarios,
specs.red, spec-tamper, verify, review), `.worktrees/.ports` and the status line's caches in
`$XDG_RUNTIME_DIR/istl-cache/` — and writes nothing.

## Changing it

Every save reloads it in every running session, half-done edits included. So: copy the
folder to a scratch dir, change and check it there, then move the changed files back,
`hooks/register.tsx` last.

```bash
claude plugin test <folder>       # the specs in tests/
claude plugin validate <folder>   # manifest, hooks, state contract
<a worktree>/node_modules/.bin/tsc -p <folder> --noEmit
```

A new field must tolerate the state an older version left behind (`snap.x ?? null`):
a reload keeps the session's `$.state`. `hooks/ticket.ts` ports `scripts/lib/state-machine.awk`
and parses the artifacts' current formats — change them together.
