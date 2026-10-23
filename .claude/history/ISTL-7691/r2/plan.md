## Plan: ISTL-7691 — fix round (returns R1, R2 after PR #908)

### Scope
- Files to modify:
  - `src/app/core/components/main/main.routes.ts` (R1 — guard on the `lead-hub` route, :63-67)
  - `src/app/core/guards/credential.guard.ts` (R1 — optional `data.credentialRedirect`, default `/404`)
  - `src/app/pages/admin/lead-hub/lead-hub.component.ts` (R1 — delete the constructor check, :221-223)
  - `src/app/modules/search-filters/utils/search-filters.utils.ts` (R2 — `pageOwnedUrlParams`, :781-795)
  - specs: `src/app/core/components/main/main.routes.spec.ts` (new), `src/app/core/guards/credential.guard.spec.ts` (new), `src/app/pages/admin/lead-hub/lead-hub.component.spec.ts`, `src/app/modules/search-filters/utils/search-filters.utils.spec.ts`, `src/app/modules/search-filters/search-filters.component.spec.ts`
- Files to read for context: `src/app/core/guards/credential.guard.ts`, `src/app/core/guards/with-auth-ready.ts`, `src/app/core/services/auth.service.ts:57-60` (`authReady()`), `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:102-129` (LEAD_HUB_CONFIG url contract), `src/app/modules/search-filters/search-filters.component.ts:185-191, 433-546` (queryParams → followUrl / handleRoute), `src/app/pages/admin/providers/provider/provider.component.html:640-669` (the two `?provider=` links), `src/app/core/guards/cart-webview-redirect.guard.spec.ts` (guard-spec pattern), `search-filters.component.spec.ts:128-224` (`renderSettled` / `pushUrl` harness)
- Acceptance criteria (the ticket has none; numbered from the two returns in `.claude/history/ISTL-7691/returns.md`):
  - AC1 «Клієнт без leads_create не бачить /lead-hub — редірект» → this round: `canActivate: [withAuthReady(credentialGuard)]` + `data: { credential: 'leads_create', credentialRedirect: '/leads' }` on the `lead-hub` route (user, plan gate: land on `/leads` as prod does); the constructor `navigate(['/404'])` removed
  - AC2 «?provider= знімається з першого ×, URL без provider/providers» → this round: `pageOwnedUrlParams` drops the alias keys of `config.deepLinkAliasKeys`, so `provider` is consumed at the first URL write instead of being carried as page-owned
- Out of scope: everything else in ISTL-7691 (Rate comment, `?states=GA`, Use ZIPs dialogs — closed by rounds #886–#908); the bare `credentialGuard` on `/banners`, `/ios-modals` (:83, :104, :113) not wrapped in `withAuthReady` (pre-existing, not reported); migrating `LeadHubComponent`'s constructor injection to `inject()`; the company e2e repo (user: no e2e this round).

### Root causes (checked, with lines)
- **R1.** `LeadHubComponent` constructor (`lead-hub.component.ts:221-223`) calls `router.navigate(['/404'])`, but the route has no guard (`main.routes.ts:63-67`). Since #908 removed `[skipUrlSync]` from `<app-search-filters entity="lead-hub">`, the panel's first `handleRoute()` write (`search-filters.component.ts:545`, `replaceUrl` on mount) fires while the lazy `/404` navigation is still pending and the Router cancels the older navigation. The client stays on `/lead-hub?page=1` with the admin UI mounted.
- **R2.** `/lead-hub?provider=X`: `hydrateUrlFilters` (`utils.ts:760-763`) renames `provider → providers` for the filters, but `pageOwnedUrlParams` (`utils.ts:789-791`) classifies `provider` as page-owned (in neither `urlKeys` nor `URL_MODULE_KEYS`) — so every module write carries it. First × → `handleRoute` writes `?provider=X&page=1`; `followUrl` re-aliases `provider → providers` → `store.hydrate({ providers: X })` — the chip comes back. Second × → same URL, Router ignores it, `provider=` stays.

### Steps
1. Let `credentialGuard` take an optional redirect — `credential.guard.ts:13` — `router.createUrlTree([route.data['credentialRedirect'] ?? '/404'])`; every route without the key keeps `/404`.
1a. Add the guard to the `lead-hub` route — `main.routes.ts:63-67` — `canActivate: [withAuthReady(credentialGuard)], data: { credential: 'leads_create', credentialRedirect: '/leads' }`, same shape as `dashboard/supply-and-demand` at :38-46. `withAuthReady` because a typed URL is a cold load and the bootstrap auth check is non-blocking (`auth.service.ts:57`). Both symbols already imported (:4, :9).
2. Delete the constructor check — `lead-hub.component.ts:221-223`. Keep `checkCredentials()` (:292-294, used at :487 and in the template :181, :269). Leave the constructor parameters as they are. Removal inventory: one behavior (the /404 redirect), one caller; the guard takes it over (paired-negative scenario).
3. Consume alias keys at the first URL write — `search-filters.utils.ts:781-795` — in `pageOwnedUrlParams`, skip a key that is an alias in `config.deepLinkAliasKeys` (next to the `retiredUrlKeys` skip at :788); extend the :787 comment to "a retired or alias key is neither module- nor page-owned".
4. Update the deep-link comment at `search-filters-schema.constant.ts:126` only if it still reads as "carried": one WHY line, no ticket key.
5. Specs (RED first, step 4): the four files in the Spec map. Routes spec: find `path === 'lead-hub'` in `MAIN_ROUTES[0].children`, check `data.credential === 'leads_create'`, run `canActivate[0]` in `TestBed.runInInjectionContext` with `provideRouter([])`, a `UserStore` fake and an `AuthService` fake (`authReady: () => Promise.resolve(true)`); `await` the result → `UrlTree` serializing to `/leads` for `[]`, `true` for `['leads_create']`. Guard spec: `/404` without `credentialRedirect`, the given path with it.

### Decisions
- Generic fix in `pageOwnedUrlParams` over a config-only patch — "alias keys are consumed, never page-owned" in the util, over adding `provider` to `urlKeys`/`retiredUrlKeys` of LEAD_HUB_CONFIG: the rename and the consumption are one contract · the config patch is one token, but the next host with an alias repeats the bug.
- `withAuthReady(credentialGuard)` over bare `credentialGuard` — matches the newest gated route (`supply-and-demand` :40) and survives a cold load.
- Landing on `/leads` like prod (user, plan gate) via an optional `credentialRedirect` in the shared `credentialGuard`, over a lead-hub-only guard — one guard, other gated routes keep `/404` (paired-negative unit scenario).

### Risks
- `main.routes.ts:12` eagerly imports `MainComponent`; if that graph errors in jsdom, certify `withAuthReady(credentialGuard)` + route data in a new `credential.guard.spec.ts` and prove the route wiring by `check`. Spec-author decides on the first RED run.
- DB: provider `69937630d00985778225f8a6` ("Hack provider", `removed: false`) exists in `stl-dev.providers` → QA's exact deep link is reproducible as `ilya-admin@`; no seeding.
- Verify AC1 needs an account WITHOUT `leads_create`: `ilya-wholesaler@` (Game Mode irrelevant for `/lead-hub`).
- `ac-status.sh` expects a `★` on `verify·e2e` or `check`; the user's directive (no e2e this round) puts both headline rows on `verify·manual`. Expected.
- `lead-hub.component.spec.ts` harness seeds `credentials: ['leads_create']` (:48-54); the paired-negative needs a `credentials` parameter on `createHarness`.

### Уроки
- немає

### Measurement
measure: not needed — one `canActivate` on an already-lazy admin route with symbols already imported, plus a one-line util condition; nothing on the first-load path moves.

### e2e at risk: none
(`e2e-tests/pages/**` and `tests/ISTL/UI/**` contain no `lead-hub` locator.)

Сценарії і spec map → work/ISTL-7691/scenarios.md

### Open questions (block implementation until answered)
- [ ] none — both fixes follow the research-gate decisions (guard on the route, prod-like single ×, no e2e this round).

## Brief
- **Orientation:** `work/ISTL-7691/research.md` — `digest` (what the human approved at Research) · `user-context` (standing decisions: guard on the route; no e2e tests this round).
- **Binding rules:** `tdd-bdd.md` · `verify-design.md` · `angular-conventions.md` · `typescript.md` · `async-signals.md` · `forms-data.md` · `naming-structure.md` · `component-patterns.md` · `accessibility.md` · `domain-knowledge.md` · `measurement.md` (`*.routes.ts`).

### Index
- `src/app/core/components/main/main.routes.ts:63-67` — lead-hub route, no canActivate; `credentialGuard` import :4; usages :40 (`withAuthReady(credentialGuard)`, data :41), :83, :104, :113
- `src/app/core/guards/credential.guard.ts:5-15` (redirect at :13) — `route.data['credential']` vs `UserStore.user()?.credentials`, else `createUrlTree(['/404'])`
- `src/app/core/guards/with-auth-ready.ts:12`
- `src/app/pages/admin/lead-hub/lead-hub.component.ts:212-224` constructor (check :221-223) · `checkCredentials` :292-294 · ngOnInit route sub :233 · navigateQuery :279-283
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:41` LEAD_HUB_CONFIG · urlKeys :104-120 · retiredUrlKeys :121 · ignoredQueryParams :122 · deepLinkAliasKeys :126-127 · exclusiveKeys :129 · registered :475
- `src/app/modules/search-filters/models/search-filters.models.ts:137-143, :167-170`
- `src/app/modules/search-filters/utils/search-filters.utils.ts` — applyDeepLinkAliases :249-262 · UrlContractConfig :741-743 · URL_MODULE_KEYS :745-746 · hydrateUrlFilters :754-778 (alias :760-763) · pageOwnedUrlParams :781-796 (isPageOwned :789-791)
- `src/app/modules/search-filters/search-filters.component.ts` — queryParams → followUrl :186-191 · handleQueryParams :431-436 · readUrl :441-458 · moduleQuery :466-486 · followUrl :490-511 · handleRoute :514-547
- `src/app/pages/admin/providers/provider/provider.component.html:641-643, :665-667` — `?provider=` links
- specs: `lead-hub.component.spec.ts` (credentials :54, router mock :48-51) · `search-filters.utils.spec.ts` (provider alias :559-570, pageOwnedUrlParams :856) · `search-filters.component.spec.ts` (URL door :377, entity-owned keys :394-432, followUrl :433+) · guard-spec pattern `src/app/core/guards/cart-webview-redirect.guard.spec.ts`
