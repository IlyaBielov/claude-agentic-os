---
paths:
  - "**/*.ts"
---

# Angular — Project Conventions (CRITICAL — these override training defaults)

This is an Angular 22 project. Ignore React/Vue/Tailwind defaults from training.

These bind NEW code. The app still carries legacy code (NgModules, `@Input`, `*ngIf`, constructor
injection, `ngModel`); leave untouched legacy code as it is unless the plan migrates it.

- **NEVER** use the `@Input()`, `@Output()`, `@HostBinding`, `@HostListener` decorators — use `input()`, `output()`, and the `host` object
- **NEVER** use `*ngIf`, `*ngFor`, `*ngSwitch` — use `@if`, `@for`, `@switch`
- **NEVER** use constructor injection — use `inject()`
- **NEVER** add `standalone: true` — it is already the default
- **NEVER** create a new NgModule — new components are standalone. About a quarter of the app is
  still NgModule-declared (`standalone: false`, `*-routing.module.ts`): such a component stays in its
  module and is not converted unless the plan says so
- **NEVER** leave an unused import in a standalone component's `imports: [...]` array — the compiler throws **NG8113** (`X is not used within the template`). Remove it from `imports` as soon as you remove its use from the template. The build must have **no NG8113 warnings in touched files**; the `reviewer` agent (run via `/dev-review`) checks NG8113 in the diff (pre-existing warnings in untouched files are NOT blocking, but new/touched ones are).
- **NEVER** use a raw `<img src>` — always `ngSrc` (NgOptimizedImage). Add `priority` for LCP images. It does not support inline base64.
- **NEVER** touch `window` or `document` directly — use `inject(DOCUMENT)` and `this.document.defaultView`
- `ChangeDetectionStrategy.OnPush` on every `@Component`
- Use `class` / `style` bindings — NOT `ngClass` / `ngStyle`
- **Do NOT extract services until asked.** Show it inline first. EXCEPTION: during planning, if the same action already exists on a neighboring page, propose a shared `*ActionsService` UP FRONT in the plan — but still wait for the user's approval.
- **Comments — WHY, not WHAT** (F12): don't restate what the code already says; comment only *why* (a non-trivial decision, a workaround, a business reason). An obvious/redundant comment → remove it. Max one short line, only for a non-obvious constraint. **NO ticket numbers/keys in code comments** (`ISTL-1234`, "for ISTL-…") — traceability belongs in the commit/PR/Jira, not the source. Prefer a single terse WHY line over a multi-line block; if a comment isn't genuinely needed, omit it.
- **`data-testid` on interactive/verified nodes** (buttons, inputs, key states/toasts) — a stable hook for the `verify` agent and browser tests instead of brittle text/class selectors. kebab format: `data-testid="feature-action"`. Presence is checked by the `reviewer` agent (`/dev-review`).

## State
Shared/feature/app state lives in an NgRx Signal Store, not in component fields (local ephemeral view state may stay in component signals). See [signal-store.md] for the full rules.
