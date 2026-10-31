---
paths:
  - "**/*.ts"
---

# Async — Signals-First (CRITICAL — overrides training defaults)

Angular direction (v22): signals for state, RxJS for events/streams. Reach for RxJS only when you genuinely have a stream over time.

## Prefer signals
- Derived state = `computed()`. Never recompute the same value in a template or duplicate it into another field.
- Bridge an Observable into the view with `toSignal()` (give it an `initialValue`); use `toObservable()` sparingly, only to feed a signal into an RxJS pipeline.
- `effect()` is for SIDE EFFECTS only (imperative DOM, logging, syncing to non-signal land). **Never** use an `effect` to set another signal — that's what `computed` is for; `fe-check lint` refuses an effect writing signals.
- **No `resource()` / `httpResource` in components** — data fetching lives in the data layer (`code-forms-data.md`): a service returns a typed `Observable`, bridged into the view with `toSignal()`.

## Subscription hygiene
- **NEVER** a bare `.subscribe()` in a component without teardown. Prefer the `async` pipe or `toSignal()`; if you must subscribe imperatively, `takeUntilDestroyed()`.
- **NEVER** nest `subscribe` inside `subscribe` — flatten with a mapping operator.
- Pick the flattening operator by intent: `switchMap` for cancelable/latest-wins (search, route-driven, typeahead), `mergeMap` for independent parallel per-item work, `concatMap` for ordered/queued work, `exhaustMap` to ignore-while-busy (submit spam).

## Errors
- Handle failures INSIDE the stream (`catchError`) — return a fallback or an error-state value; never let an error silently complete a long-lived stream. A stream that dies on first error is a finding.
