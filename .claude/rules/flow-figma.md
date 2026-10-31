---
paths:
  - "**/*.component.ts"
  - "**/*.html"
  - "**/*.scss"
---

# Figma → code (CRITICAL — governs design-to-code; overrides the Figma skill's generic output)

When a ticket carries a Figma node link and you implement UI from it, the Figma MCP is the source of
design truth — but **this project's rules win on HOW the code is written**. The rules below bind the
MCP's output to our stack.
This rule is read by the **implementer** and **verify** agents (and the `/dev-figma` skill).

## MCP wiring
- The design-to-code tools live on the local **`figma`** MCP server (local scope in `~/.claude.json`, remote
  `https://mcp.figma.com/mcp`, OAuth). Tool names are `mcp__figma__*` (the account-level
  `mcp__claude_ai_Figma__*` connector is the same backend but does NOT propagate into subagents).
  Who can call it: the main loop and agents WITHOUT a `tools:` allow-list (the implementer inherits
  every tool). The planner, reviewer and **verify** agents have allow-lists without `mcp__figma__*`, so
  they read the cache `/dev-figma` writes (`work/<KEY>/design.md` + `design/*.png`), never Figma.
- **Fetch once.** One `/dev-figma` pass per node, cached; every later step reads the cache (the
  verify agent cannot call Figma at all, and repeat calls only spend the plan's limit).
- A Figma URL **must** carry a `node-id` (a node/selection link, not a file-only link). No `node-id`
  → STOP and ask the user for a node-specific link; never guess or pass an empty node.

## Mandatory workflow (do NOT skip)
1. **`get_design_context` needs NO skill prerequisite** — the Figma server's mandatory-skill rule
   covers only `use_figma` (writing into Figma), which this flow never does.
2. **`get_design_context` is the primary call** — one call returns reference code + screenshot +
   hints. Do NOT substitute `get_metadata`/`get_screenshot` for it (those only orient or validate).
3. **The returned code is a REFERENCE, never paste-verbatim.** It comes back as React + Tailwind. You
   MUST re-express it in OUR stack — Angular 22 standalone, typed reactive forms, NgRx Signal Store,
   and **SCSS + BEM only (no Tailwind, no inline styles)** per `code-scss-bem.md` / `code-component-patterns.md`.
   A pasted Tailwind/React artifact is a BLOCKING review finding.

## Tokens & reuse (the two things that make Figma output production-grade)
- **Map design variables to OUR tokens, don't hardcode.** Pull them with `get_variable_defs` and resolve
  them with `bash .claude/scripts/plan/design-tokens.sh resolve <worktree> --json <file>` — the FE's global
  CSS custom properties are named after the design system (`text/main-900` → `var(--text-main-900)`),
  and the script matches by name, then by value. `design-tokens.sh map <worktree>` lists them all;
  a single value resolves with `design-tokens.sh resolve <worktree> <figma-var|#hex>…`.
  Raw hex / absolute positioning from the reference is a fallback for *intent* only — lean on the screenshot, then express it in our tokens
  and layout primitives. Hardcoded colors/spacing that duplicate an existing token = review finding;
  `review-bundle.sh` runs `design-tokens.sh audit` over the diff (`evidence/hexAudit.md`) so the
  reviewer sees every new hex next to the token it duplicates. Legacy hex the diff does not touch is
  out of scope.
- **Reuse existing components before generating new ones.** Search the project (plan.md's
  `### Index` / `claude-db.sh find`) for a component, layout pattern, or token that already matches
  the design intent and use it. Honor hints by priority: Code Connect snippet → component docs link →
  design annotation → design token → raw hex.

## Assets (icons / images)
- Render every icon/image **from its exported asset** — never redraw, omit, or replace with a
  placeholder. Reuse a project icon component only if its glyph clearly matches.
- Remote asset URLs from Figma **expire (~7 days)** — for committed code, download the bytes (or use
  the project's asset pipeline), never reference the expiring URL.
- Preserve designed geometry: keep the outer asset box and inner leaf dimensions explicit; don't
  stretch unlike assets with one global size or a broad descendant rule.

## Verify = the certification for visual fidelity (see `flow-tdd-bdd.md`)
A unit spec cannot certify Figma match (jsdom doesn't evaluate CSS). Visual/`verify`-routed scenarios
prove out at Review's browser verify: `/dev-review` hands the **verify** agent the cached frames from
`work/<KEY>/design.md` (PNG path + breakpoint + size + token table); the agent sets the viewport to the
frame's width, screenshots the running app, `Read`s both images and compares — spacing, color, type,
layout — reporting deviations as FAILED criteria, not asides. A breakpoint with no frame is judged
against `design.md`'s `mobile:` answer, never against an invented reference.

## Responsive frames
A desktop-only design for components whose SCSS already has `@media` rules (or a ticket that asks for
mobile) needs a mobile frame or an explicit answer — `/dev-figma` asks before Plan (`breakpoints:`
line in `design.md`); otherwise it records that it did not ask. The FE's ladder: `≤ 767` mobile · `768–991`
tablet · `992–1199` laptop · `≥ 1200` desktop.

## Design checklist (`PLAN_BUDGET=warn|block`; unset → not written)
`/dev-figma` writes under each node of `design.md` a `### Checklist` table — what a design check measures, one
row per element × breakpoint × state × property:
`| елемент | селектор або data-testid | брейкпоінт | стан | властивість | очікуване |` (e.g.
`| кнопка «Go» | [data-testid=pager-go] | 991 | default | height | 40px |`).
- **Breakpoints** — the ones the design names, plus every `@media` width the repo's SCSS uses ≥ 20 times
  (`grep -rhoE "@media[^{]*[0-9]+px" src --include=*.scss | sort | uniq -c` in the worktree; today 767, 991, 1199).
- **States** — only those the frame has: default, hover, focus, active, disabled, empty, loading, error.
- **Values** in our units (SCSS px, tokens by name); a row with no frame behind it is never written.
The planner adds one `check` row «design-check PASS» under each UI criterion; the check itself runs in step 4.6.

