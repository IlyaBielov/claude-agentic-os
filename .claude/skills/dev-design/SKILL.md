---
name: dev-design
description: The ticket's design and screenshots — gathers every mockup (Figma node, pen.dev file, Jira screenshots, images the person gives) into work/<KEY>/design.md, maps each screen to its route and components, and takes «before» shots of the running app the same way every time (design-shots.sh); `--check` takes «after» shots by the same manifest and compares (design-img.py diff → the design-check agent). Run by /dev-research for every UI ticket and by hand any time; Use PROACTIVELY whenever a mockup link (Figma node, pen.dev) or a design image shows up for a ticket. Replaces /dev-figma. Read-only against the app's code and against Figma / pen.
argument-hint: "<посилання | ISTL-XXXX | istl-xxxx> [посилання на макети, шляхи до картинок] [--check]"
---

# /dev-design — mockups, «before» shots, the screen map (Angular FE)

Runs in the MAIN context (the figma MCP and the pencil MCP live here). Input: `rules/flow-phase-report.md` § 6 —
links and image paths in the context are design sources. WHY (2026-11-06, `os-dev-design-2026-11-06.md`): ≈30 of
~80 defects in the history were design mismatches and unplanned states; the plan never saw the screen it changes.
This skill makes the planner, the QA cases, the implementer and Review look at the same pictures.

**Writers:** this skill writes `work/<KEY>/design.md` and `design/shots.json` (the manifest — frozen once the
first «before» is checked, so «after» matches «before»). The shots are `design-shots.sh`'s, the diff and the
labelled copies `design-img.py`'s. Rules for HOW design becomes code: `rules/flow-figma.md`.

## Mode 1 — gather (default)
Needs `work/<KEY>/research.md` and the ticket's serve (`worktree-serve.sh <KEY>`; down → start it, plain call).
Run the independent parts in ONE parallel message:
1. **Mockups → `design/target-<screen>-<w>.png`**, one per screen and width it shows:
   - Figma node link (must carry `node-id`; a file-only link → ask for a node link) — `rules/flow-figma.md`
     § Mandatory workflow: `get_design_context`, `get_variable_defs` → `design-tokens.sh resolve`, `get_screenshot`
     (`maxDimension: 2048`) downloaded with curl at once (the URL expires). Already cached (`## <node-id>` in
     `design.md`) → reuse.
   - pen.dev — the pencil MCP reaches only a file OPEN in the Pencil desktop app, and the app opens only a
     downloaded `.pen` file. So: `mcp__pencil__get_app_state`; not connected or another file open → ask the person
     once (`AskUserQuestion`): «скачай <file / pen link> і відкрий у Pencil» · «дам PNG кадру» (a path or a paste).
     Connected → `mcp__pencil__read_skill` (`execute.md`) for the export call, then export each frame the ticket
     names to `design/target-<screen>-<w>.png` with `mcp__pencil__execute` (`filePath` = the open file); the frame
     id from a pen link (ISTL-7951: `x73yVh`). Never read a `.pen` file with Read (it is encrypted).
   - Jira screenshots — `attachments/INDEX.md` names them; copy the ones that show a target screen.
   - Images the person gave — `rules/flow-phase-report.md` § 6 (copied into `design/`, never left in `/tmp`).
2. **The screen map** — which screens the ticket touches (the digest's ACs + the mockups): route →
   component (`claude-db.sh route <path>` / `component <name>`) → the component's files in the worktree, and the
   shared components already on that screen (`claude-db.sh uses`). One row per screen, and one CSS selector per
   block an AC touches (the planner draws its changes on those; the 2026-11-06 test planner could not place an AC
   whose block had no selector).
3. **The manifest `design/shots.json`** (format: `scripts/design/design-shots.py` header): per screen `id`, `route`,
   `role` (`guest` · `wholesaler` · `company-owner` · `admin` … — a saved login in `.claude/browser/.state/`),
   `selector` (the block the ticket is about → an element shot; null = the viewport), `widths` (the widths a mockup
   exists for + `390` when the touched SCSS has `@media` rules or the ticket names mobile — usually 2, never all
   four), `states` (`default` + the states the ticket or mockups name and a `page.route` mock can reach: empty
   list, BE error; never a write to the dev DB), `mask` (dates, counters, rotating hints, avatars — anything that
   changes by itself), `target` (width → the mockup png). Probe a selector once on the page before writing it.
4. **«Before»** — `bash .claude/scripts/design/design-shots.sh <KEY> before` (plain call; 6 shots ≈ 15 s, 3 in
   parallel). Then OPEN every state shot once: a `🟠 … схоже на незавантажений екран` or `landed on …` line means
   the state's mock broke the page (a pattern too broad — ISTL-7958: `**/api/leads/**` blanked the whole page) →
   narrow the pattern and re-shoot that screen (`--only <id>`). The manifest freezes after this check. A ticket that comes back (the worktree already holds its code): keep the first round's `before/`;
   none → skip it and say so in `design.md` — a «before» of changed code is not a «before».
5. **`design.md`** — one section per screen (a re-run appends; earlier sections stay):
   ```
   ## <screen id> · <route> · <role> · <ISO>
   target: design/target-<id>-1280.png (Figma <node-id> | pen <frame> | Jira <file> | людина) · 390: <png | «mobile: <answer>»>
   before: design/shots/before/<id>--default--1280.png (+ states: empty, error)
   components: <selector> — <file> · reused: <shared components on the screen>
   tokens: <design-tokens.sh table rows that matter> · sizes: <spacing / type / colors read from the mockup>
   not in the mockup: <states, widths> → питання для плану
   conflicts: <mockup vs ticket / a person's words — who, when> → суперечність для gate
   ```
   The `breakpoints:` question of `rules/flow-figma.md` § Responsive frames is asked here, once, when it applies.
Return ≤ 5 lines: screens · mockups found (by source) · shots `ok/total` · conflicts · what is missing.

## Mode 2 — `--check` (Review runs it through the `design-check` agent; by hand the same steps)
1. `bash .claude/scripts/design/design-shots.sh <KEY> after` — the same manifest on the current tree (`SKIP:` when
   the tree did not change since the last «after»; a fix round passes `--only <screens the fix touched>`).
2. `python3 -I .claude/scripts/design/design-img.py diff <KEY>` — the changed pairs and their zones (`diff.json`).
3. Judge (the agent, never the script): «after» vs the mockup (layout, spacing, size, color, type, the width);
   every zone of the diff: planned (the plan's `## Дизайн` names it) or not — not planned is a regression.
   A mismatch that can be shown → `- D<n> · код — <screen> <width> — <what> (очікувалось: <mockup / before>)`;
   a doubt → a note. Labelled copies for the person: `design-img.py annotate` (green planned · red not planned ·
   grey masked).

## Speed
Only the ticket's screens, usually 2 widths, element shots where the ticket is one block; masks instead of
re-shooting noise; «after» is skipped on an unchanged tree; the agent opens only the pairs `diff.json` marks
`changed` plus the mockups. Gathering runs inside Research (the serve is already up); the plan waits for nothing.

## Reliability
- Never edits app code, never writes to Figma / pen / the dev DB. A shot `login-lost` or `error` is reported,
  never retried in a loop (the script reports per shot; one bad screen does not sink the rest).
- A selector that the page does not have is fixed in the manifest BEFORE the first «before» — after it the
  manifest is frozen; a new screen later gets its own `--only` «before» on a clean tree or is judged without one.
