---
name: dev-figma
description: Pull design context for a Figma node into the Agentic OS — fetch reference code + screenshot + tokens via the local figma MCP, summarize for implementation, optionally cache to a ticket's work dir. Read-only against Figma. Use PROACTIVELY whenever a node-scoped figma.com link (one carrying a node-id) shows up in a ticket or the conversation and the design matters for the work — start from real tokens and reuse candidates instead of eyeballing a screenshot. A file-only link with no node-id → ask the user for a node link, do not fetch.
argument-hint: "<figma-node-url>... [TICKET-KEY]"
---

# /dev-figma — design-to-code context puller (Angular FE)

Runs in MAIN context. A thin front door to the **`figma`** MCP (local scope in `~/.claude.json`, remote
`https://mcp.figma.com/mcp`) for the design-to-code direction. It does NOT write code — it fetches and
digests the design so a later implement step (or you) starts with real tokens/components, not guesses.
Governed by `.claude/rules/flow-figma.md`.

**Fetch once, read many.** Every later consumer — planner, implementer, the verify agent — reads the
cache this skill writes, never Figma. The verify agent has no Figma MCP tools (only the read-only
mongodb ones), so a design that is not cached here cannot be checked at Review's browser verify; and re-fetching the same node is wasted calls against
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
Which MCP calls, how their output is read (reference only, tokens over hex, reuse before new, assets
downloaded) and the breakpoint ladder are `rules/flow-figma.md` § Mandatory workflow / Tokens & reuse /
Assets / Responsive frames. This skill's own steps:
1. **Pull context.** `mcp__figma__get_design_context` on the node, then `get_variable_defs` for the
   design tokens; `get_metadata` only to orient when the node is a whole page.
2. **Cache the screenshot (KEY given).** `mcp__figma__get_screenshot` with `maxDimension: 2048`
   returns a short-lived URL; download it right away with curl to
   `.claude/work/<KEY>/design/<node-id with : → ->.png`. Record the response's `original_width` ×
   `original_height` — the frame's real size, which decides the breakpoint.
3. **Resolve tokens.** Save the `get_variable_defs` JSON to the scratchpad and run
   `bash .claude/scripts/plan/design-tokens.sh resolve <worktree> --json <file>`; its table flags
   `⚠ value differs` and `no token`. `<worktree>` = `.worktrees/<KEY>` — never the main FE checkout
   (CLAUDE.md § Constraint). No worktree yet → cache the screenshot and digest now, write `### Tokens`
   as `pending — /dev-research`, and fill it once the worktree exists (still before Plan).
4. **Breakpoint.** Classify the frame by `original_width` against the ladder in `rules/flow-figma.md`.
5. **Digest** — what `design.md` records for the planner, implementer and verify agent:
   - **Tokens** — the `design-tokens.sh` table as-is; a `no token` row is a question for the plan,
     never a reason to hard-code.
   - **Reuse** — existing Angular components/layout patterns that match the design intent
     (`bash .claude/scripts/index/claude-db.sh find <name>` / the scout map); what to reuse vs build.
   - **Assets** — icons/images to export.
   - **Structure** — the component/section breakdown and state variants.
   - **Hints applied** — which hint source each choice came from, in `rules/flow-figma.md`'s priority order.
6. **Design checklist** — only when `echo "${PLAN_BUDGET:-}"` prints `warn` or `block` (os-rebuild step 2.7;
   unset → no table): `### Checklist` per node, the table `rules/flow-figma.md` § Design checklist defines —
   `елемент · селектор або data-testid · брейкпоінт · стан · властивість · очікуване`. Breakpoints = the ones the
   design names plus the repo's own (`grep -rhoE "@media[^{]*[0-9]+px" src --include=*.scss | sort | uniq -c` in
   the worktree, ≥ 20 uses — today 767, 991, 1199); states only those the frame has (default, hover, focus,
   active, disabled, empty, loading, error). The planner hangs one `design-check PASS` row on it per UI criterion.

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
### Checklist            ← PLAN_BUDGET only (step 6)
| елемент | селектор або data-testid | брейкпоінт | стан | властивість | очікуване |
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
  (`rules/flow-figma.md` overrides the Figma skill's Tailwind/React output).
- On a `get_design_context` error, STOP and read the message before retrying; on a timeout, retry a
  smaller node/selection — don't hand-write the screen from the screenshot alone.
