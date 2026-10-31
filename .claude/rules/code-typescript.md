---
paths:
  - "**/*.ts"
---

# TypeScript — Typing Discipline (CRITICAL — overrides training defaults)

Assume `strict` and `strictTemplates` are on. Types are a design tool, not decoration.

- **NEVER** `any`. Use `unknown` and narrow, or a real type. An `any` leak is a `reviewer` finding.
- **NEVER** the non-null assertion `!` to silence the compiler — handle the null (`?`, guard, early return, `??`). `!` is only acceptable where nullability is provably impossible and commented WHY.
- **NEVER** an unsound cast. `as X` only when the narrowing is provable; never `as unknown as X` to force a shape.
- `readonly` by default — injected deps, class fields that don't reassign, and array/object inputs (`readonly T[]`, `ReadonlyArray<T>`).
- `import type { … }` for type-only imports — keeps them out of the JS output and avoids cycles.
- **No enums** — use a `const` object `as const` plus a derived union type (`type X = typeof X[keyof typeof X]`). Matches the "const-object over enum" convention.
- **Model view/async state as a discriminated union**, not a bag of optional booleans: `{ status: 'loading' } | { status: 'loaded'; data: T } | { status: 'error'; error: E }`. The template `@switch`es on `status`.
- Explicit return types on public service/store methods and anything non-trivial — don't rely on inference across a module boundary.
- Prefer `interface` for object shapes you extend/implement, `type` for unions, intersections, and mapped/utility types.
- No `Function`, `Object`, `{}` as types. Type the real signature.
