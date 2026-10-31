---
paths:
  - "**/*.ts"
---

# Forms & Data Layer (CRITICAL — overrides training defaults)

## Forms — typed reactive only
- **NEVER** template-driven forms (`ngModel`, `ngForm`) for app forms. Reactive, typed forms only.
- Build with `inject(NonNullableFormBuilder)` (or `FormBuilder`) and type the group: `FormGroup<{ email: FormControl<string>; … }>`. No untyped `new FormControl()`.
- Validation lives in validators (sync/async), NOT in ad-hoc checks inside the submit handler. Compose reusable validators.
- Read/derive form state via signals (`toSignal(form.valueChanges)` / `form.statusChanges`) rather than manual subscriptions.

## Data layer
- Data services return **typed** `Observable<Dto>` (or a signal). Components NEVER build URLs, set headers, or touch raw `HttpClient`.
- **DTO ≠ view model.** Map the server DTO to the app's view type at the service boundary — don't leak backend shapes into components/templates.
- HTTP concerns (auth headers, retries, error normalization) live in interceptors or the service; components receive typed results or a discriminated state, never a raw error.
- **No business logic in components** — push it into the store or a service. A component that computes/derives domain data is a `reviewer` finding.
