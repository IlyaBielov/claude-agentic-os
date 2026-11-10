---
paths:
  - "**/*.component.ts"
  - "**/*.html"
---

# Angular — Component Design Patterns (CRITICAL — overrides training defaults)

## Smart / presentational split
- **Presentational (dumb) components** take `input()` / `output()` (and `model()` for two-way) ONLY. They do NOT inject the store or data services, hold no cross-feature state, and cause no side effects. Pure render + emit.
- **Container (smart) components** — routed or feature-root — inject the store/services, wire data down and events up. Keep them thin: no rendering logic that belongs in a child.
- Deviating (a dumb component reaching for the store) is a `reviewer` finding.

## Control flow (templates)
- Every `@for` has a `track` on a stable identity (an id), NOT `$index` — unless the list is static and primitive. Wrong/missing `track` causes needless re-renders.
- Lists get `@empty { }`, not `@if (items.length === 0)`.
- Use `@defer` + `@placeholder` for heavy or below-the-fold blocks, `@error` rendering what it replaces (`fe-check lint` refuses an added `@defer` + `@placeholder` without it). It code-splits only in a
  standalone host; an NgModule-declared host lazy-loads via `import()` + `ngComponentOutlet` (L-039).

## Keep templates thin
- No logic in template expressions beyond a property/`computed()` read and simple comparisons. Derive with `computed()`; don't call methods that recompute on every change detection.
- Required inputs use `input.required<T>()`. Two-way binding uses `model()`, never a manual `@Input`+`@Output` pair.

## Routing & structure
- New routes lazy-load with `loadComponent` / `loadChildren`. Existing `*-routing.module.ts` files stay;
  add a route to the routing module that owns the path, and never eager-import a feature module.
- One component = one responsibility. When a template grows past ~one screen or a component juggles multiple concerns, extract a presentational child rather than adding flags.
- Reusable wrappers project content with `<ng-content>`; don't pass HTML strings.

## Styling in templates
- **No inline `style=`** in templates and **no `styles:`-array CSS** in `@Component` — all styles live in the component's `.scss` file per `code-scss-bem.md`. Use `class`/`style` bindings for dynamic values, not literal inline styles.

## UI state parity (canonical — user rule, 2026-07-07)
When you add or change an ALTERNATE STATE of an existing UI slot (empty / no-data / error / loading variant of a row, cell, badge, or button area):
- The new state **inherits the original's effective height, padding, and alignment.** Name what drives the original's height (a button, a pill, line-height) and match it — e.g. a `min-height` on the shared row container.
- **Similar things in the same place default to the SAME size/shape.** Deviate only when a design mockup explicitly shows different metrics AND the user asked for pixel-perfect fidelity ("make it 100% like the design") — then the design wins 100%.
- Spec **adjacency/grouping** too: which elements sit together as one flex child vs. get spread apart by the container's `justify-content`. Sibling states with different effective heights, or elements that should read as one group but are separate flex children, are `reviewer` findings.
