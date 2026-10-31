---
paths:
  - "**/*.ts"
  - "**/*.html"
  - "**/*.scss"
---

# Naming & Structure (CRITICAL — overrides training defaults)

## Folders — by feature, not by type
- Group files by the feature they belong to, not into global `components/` / `services/` buckets: `modules/<feature>/` (feature areas — `search-filters`, `ai-search`, …) and `pages/<page>/` (routed pages).
- `core/` = app-wide singletons (interceptors, guards, root config). `shared/` = reusable pieces (`shared/ui`, `shared/components`, pipes, directives, validators, …). Everything else lives in its feature.

## Imports
- Use path aliases (`@core/…`, `@shared/…`, `@ui/…` = `shared/ui`, `@components/…` = `shared/components`, `@modules/…`, `@properties/…`) for cross-feature imports. **No deep relative climbs** (`../../../`) across feature boundaries — `fe-check lint` refuses.
- Import order, blank line between groups: (1) Angular, (2) RxJS / third-party, (3) aliased app imports, (4) relative imports.
- Avoid re-export barrel `index.ts` files that create import cycles; prefer direct imports.

## File & symbol naming
- kebab-case filenames with role suffix: `*.component.ts`, `*.service.ts`, `*.store.ts`, `*.guard.ts`, `*.resolver.ts`, `*.pipe.ts`, `*.directive.ts`, `*.spec.ts` (spec alongside its subject).
- PascalCase classes, camelCase members, `SCREAMING_SNAKE` for module-level constants.
- One public concept per file.
- Selectors are prefixed (`app-` / `istl-`); the SCSS BEM block name = component name **without** that prefix (see [code-scss-bem.md]).
