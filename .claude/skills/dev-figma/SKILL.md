---
name: dev-figma
description: Pull design context for a Figma node into the Agentic OS — fetch reference code + screenshot + tokens via the local figma MCP, summarize for implementation, optionally cache to a ticket's work dir. Read-only against Figma. Use PROACTIVELY whenever a node-scoped figma.com link (one carrying a node-id) shows up in a ticket or the conversation and the design matters for the work — start from real tokens and reuse candidates instead of eyeballing a screenshot. A file-only link with no node-id → ask the user for a node link, do not fetch.
argument-hint: "<figma-node-url>... [TICKET-KEY]"
---

# /dev-figma — design-to-code context puller (Angular FE)

Runs in MAIN context. A thin front door to the **`figma`** MCP (local scope in `~/.claude.json`, remote
`https://mcp.figma.com/mcp`) for the design-to-code direction. It does NOT write code — it fetches and
digests the design so a later implement step (or you) starts with real tokens/components, not guesses.
Governed by `.claude/rules/figma.md`.

**Fetch once, read many.** Every later consumer — planner, implementer, the verify agent — reads the
cache this skill writes, never Figma. The verify agent has no MCP tools at all, so a design that is
not cached here cannot be checked at step 6; and re-fetching the same node is wasted calls against
whatever limit the plan has (`mcp__figma__whoami` names it).

## Preconditions
- The local `figma` MCP must be authenticated. If `mcp__figma__*` tools error with auth/permission,
  run `/mcp` to complete the one-time OAuth (debug with `mcp__figma__whoami`; a rate-limit error →
  stop and tell the user, never loop).
- Every URL **must** carry a `node-id`. A file-only link → STOP and ask the user for a node-specific
  link (right-click a frame/selection in Figma → Copy link to selection). Never guess an empty node.
- Already cached? `work/<KEY>/design.md` has a `## <node-id>` section and `design/<node-id>.png`
  exists → reuse it; re-fetch only when the user says the design changed.

## Steps (per node)
1. **No skill prerequisite.** The server's mandatory-skill rule covers `use_figma`, which WRITES into
   Figma; this flow only reads.
2. **Pull context.** `mcp__figma__get_design_context` on the node — one call returns reference code
   (React+Tailwind, treat as REFERENCE only) and hints. Then `get_variable_defs` for the design
   tokens. `get_metadata` only to orient (frame sizes, child frames) when the node is a whole page.
3. **Cache the screenshot (KEY given).** `mcp__figma__get_screenshot` with `maxDimension: 2048`
   returns a short-lived URL; download it right away with curl to
   `.claude/work/<KEY>/design/<node-id with : → ->.png`. Record the response's `original_width` ×
   `original_height` — the frame's real size, which decides the breakpoint below.
4. **Resolve tokens.** Save the `get_variable_defs` JSON to the scratchpad and run
   `bash .claude/scripts/design-tokens.sh resolve <worktree> --json <file>`. Its table maps every
   Figma variable to our CSS custom property (by name, then by value) and flags `⚠ value differs`
   and `no token`. `<worktree>` = `.worktrees/<KEY>` — never the main FE checkout (CLAUDE.md §
   Constraint). No worktree yet → cache the screenshot and digest now, write `### Tokens` as
   `pending — /dev-workspace`, and fill it once the worktree exists (still before Plan).
5. **Breakpoint.** Classify the frame by `original_width` against the FE's media-query ladder:
   `≤ 767` mobile · `768–991` tablet · `992–1199` laptop · `≥ 1200` desktop.
6. **Digest for OUR stack**, per `rules/figma.md`:
   - **Tokens** — the `design-tokens.sh` table as-is; a `no token` row is a question for the plan,
     never a reason to hard-code.
   - **Reuse** — existing Angular components/layout patterns that match the design intent
     (`bash .claude/scripts/claude-db.sh find <name>` / the scout map); what to reuse vs build.
   - **Assets** — icons/images to export (remote URLs expire ~7d → download the bytes for committed code).
   - **Structure** — the component/section breakdown and state variants.
   - **Hints applied** — Code Connect snippet → component docs → design annotation → token → raw hex.

## Cache format — `.claude/work/<KEY>/design.md`
One section per node; a re-run appends a new section, prior nodes are never overwritten:
```
## <node-id> · <frame name> · <breakpoint> <w>×<h> · <ISO>
url: <figma node url>
screenshot: .claude/work/<KEY>/design/<node-id>.png
### Tokens
<design-tokens.sh resolve table>
### Reuse · Assets · Structure · Hints
…
```
No KEY → report the digest inline and cache nothing.

## Breakpoint coverage — ask before Plan, not at Verify
After all nodes are cached, compare the breakpoints present with what the ticket touches. Ask only
when a desktop-only design meets real responsive code or an explicit mobile ask: the SCSS of the
components the ticket touches already carries `@media` rules (`grep -l '@media'` on them in the
worktree), or the ticket / AC mentions mobile, tablet or a breakpoint. Otherwise record
`breakpoints: <present> · mobile: not asked — no responsive code touched` and move on. When it does
apply, ask the user ONE `AskUserQuestion` (header `Брейкпоінти`): `Дам посилання на мобільний фрейм` · `Мобільний — на
розсуд, як у суміжних екранах` · `Тільки десктоп`. Record the answer in `design.md` as
`breakpoints: <present> · mobile: <answer>`. The planner routes responsive scenarios from that line,
and the verify agent knows which widths have a reference and which are judgment.

## Reliability rules
- Output is a REFERENCE and a plan, never final code — this skill never edits app files.
- SCSS + BEM, typed reactive forms, Signal Store are non-negotiable in any code the digest suggests
  (`rules/figma.md` overrides the Figma skill's Tailwind/React output).
- On a `get_design_context` error, STOP and read the message before retrying; on a timeout, retry a
  smaller node/selection — don't hand-write the screen from the screenshot alone.
