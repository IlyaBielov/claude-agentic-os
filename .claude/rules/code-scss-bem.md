---
paths:
  - "**/*.scss"
---

# SCSS — BEM (CRITICAL — these override training defaults)

- **NEVER** Tailwind, CSS-in-JS, styled-components (inline `style=` in templates and `styles:`-array CSS are banned too — see `code-component-patterns.md`, which covers HTML/TS)
- **NEVER** an ID or a raw tag selector in a component's SCSS
- **NEVER** nest BEM elements (`block__el__el` is wrong)
- One BEM block per `.component.scss`; the block name = the component name without the `app-` / `istl-` prefix
- Elements: `&__element` · Modifiers: `&--modifier` (always paired with the base class in the HTML)
- `::ng-deep` — only within the BEM block
- **Plain px values only** — no `em`/`rem`/`calc()` unless the file already uses them. New `em`/`rem`/`calc()` in a diff is a `reviewer` finding (user rule, 2026-07-07).
