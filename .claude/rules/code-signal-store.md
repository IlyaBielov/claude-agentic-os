---
paths:
  - "**/*.store.ts"
---

# State — NgRx Signal Store (CRITICAL — overrides training defaults)

All **shared / feature / app** state lives in a `signalStore`, not in component fields. Genuinely local, ephemeral view state may stay in component signals — a `toSignal()` bridge (`code-async-signals.md`), reactive-form control state (`code-forms-data.md`), or a purely-local open/closed toggle. The rule targets domain/shared state, not every signal. One store per feature, named `*.store.ts`.

## Shape
- Pattern: `signalStore(withState(), withComputed(), withMethods())`.
- **Scope deliberately:** `{ providedIn: 'root' }` for state shared across features; provide the store at the route/component level for state that lives and dies with a feature (so it resets on leave). Don't make everything a root singleton.
- Collections use `withEntities` — don't hand-roll id→entity maps or parallel arrays.

## Rules
- `patchState(store, …)` ONLY — never mutate state, never `mutate` a signal; use `update` / `set`.
- Selectors/derived state live in `withComputed`. Components read those computed signals — they do NOT reach into raw state internals or re-derive downstream.
- Async: `rxMethod` when there's cancelation or a stream (choose `switchMap` for cancelable, `mergeMap` for parallel per-item); a plain method for simple one-shot sync updates. Don't wrap trivial synchronous setters in `rxMethod`.
- Keep effects/side effects at the store boundary, not scattered in components.
