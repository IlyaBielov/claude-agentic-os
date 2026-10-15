## round 1 — fix round for returns R1/R2 · 2026-10-12 · single reviewer · scope: uncommitted diff vs HEAD (9 files, 227 lines)

### Blocking
- 🔴 Undeclared change to living spec `auth-infrastructure` «Credential-gated routes require the route's credential» (`credential.guard.ts:13-15` vs `specs/auth-infrastructure/spec.md:132-134`): guard now returns `data.credentialRedirect` when set; scenarios.md declared nothing for that capability. Fix: MODIFIED block in scenarios.md (contract only, no code). → APPLIED in scenarios.md at the gate (auth-infrastructure MODIFIED + search-filters MODIFIED «Each entity declares the query keys it owns»); scenarios-lint reads only the first Capability line, so its 2 PHANTOM findings are lint false positives for the two other capability blocks.

### Non-blocking (recorded, not fixed)
- 🟠 search-filters «Each entity declares the query keys it owns» says every non-urlKeys param is page-owned; alias keys are now dropped — folded into the same MODIFIED.
- 🟡 `main.routes.spec.ts:33-35,43` — `withAuthReady` not proven (authReady fake resolves at once); parent authGuard already waits.
- 🟡 `credential.guard.spec.ts:19-23` — no `user: null` case.
- 🟡 `search-filters.component.spec.ts:451` — URL echo hard-coded `{page:'1'}` instead of the last written query.
- 🟡 `main.routes.spec.ts` RED proof was `TypeError: guard is not a function`, not an assertion.

### Pre-existing (🟣)
- 🟣 `lead-edit.component.html:852-856` shows «View in QualityHub» on `leads_update` while the route needs `leads_create`; `main.component.ts:860` VA notification navigates any recipient to `/lead-hub?open=…` — such users now land on `/leads` (same as prod).

### Verified OK
Guard default `/404`; ~40 other credentialGuard routes unaffected; no redirect loop; constructor removal safe; alias skip affects lead-hub only; `open` preserved; all four `?provider=` links normalise; specs typed, fail without the feature; rules OK.
