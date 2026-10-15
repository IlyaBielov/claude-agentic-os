**Capability: lead-hub-filters** (spec: `.claude/specs/lead-hub-filters/spec.md`)
Already true (living spec — gate context, not re-certified): the panel, chips, payload mapper, single initial request with deep links (incl. `provider=<id>` → `providers=<id>` in the request and a `Provider: <name>` chip), the removed hub-type filter and the separate store instance — six requirements, unchanged by this round.
Also touches: automatch-list-filters — the shared `search-filters.utils.spec.ts` is cited there, but only QualityHub declares `deepLinkAliasKeys`, so no AutoMatch requirement changes

## ADDED Requirements
### Requirement: QualityHub route is gated by the leads_create credential
The `lead-hub` route SHALL refuse activation for a user whose credentials do not include `leads_create` by redirecting to `/leads` (as prod does) before the page or its filter panel is created, and SHALL activate for a user who holds it; the page component SHALL NOT perform its own credential redirect.
#### Scenario: Client is redirected before the page mounts
- Given a signed-in user without `leads_create` (e.g. `ilya-wholesaler@`) · When they open `/lead-hub` by URL · Then the browser lands on `/leads`, no filter panel (`data-testid="lead-hub-filters"`) ever renders, and no `/leads/admin` request is issued
#### Scenario: Route guard resolves from the route data
- Given the `lead-hub` entry of `MAIN_ROUTES` and a resolved auth state · When its `canActivate` guard runs for a user with credentials `[]` and then for `['leads_create']` · Then the first result is a `UrlTree` for `/leads` and the second is `true`, and the route's data carries `credential: 'leads_create'` and `credentialRedirect: '/leads'`
#### Scenario: Admin still reaches the page
- Given `ilya-admin@` · When they open `/lead-hub` · Then the panel renders and exactly one `/leads/admin` request fires (the living-spec load behavior)
#### Scenario: The component no longer redirects on its own
- Given `LeadHubComponent` created for a user whose credentials are `[]` · When the component is constructed · Then `Router.navigate` is not called (the guard owns the redirect; a second navigation would race the panel's URL write again)

### Requirement: The provider deep link clears with one ×
On `/lead-hub?provider=<id>` (the provider admin page's link) the page SHALL normalise the address to the canonical `providers=<id>`, and one × on the Provider chip SHALL clear the filter, the chip and both keys from the URL.
#### Scenario: Deep link from the provider page round-trips in the browser
- Given `ilya-admin@` on `/lead-hub?provider=69937630d00985778225f8a6` · When the page settles and the user clicks × on the chip `Provider: Hack provider` · Then after settle the URL is `/lead-hub?page=1&providers=69937630d00985778225f8a6`; after the × the chip is gone, the URL is `/lead-hub?page=1`, and one `/leads/admin` request fires without `providers`

**Capability: auth-infrastructure** (spec: `.claude/specs/auth-infrastructure/spec.md`)

## MODIFIED Requirements
### Requirement: Credential-gated routes require the route's credential
The credential guard SHALL allow activation only when the current user's `credentials` array
contains the route's `data['credential']`, and otherwise SHALL return a UrlTree for the route's
`data['credentialRedirect']` when the route declares one, else for `/404`.

#### Scenario: User holding the credential passes
- Given a user with `credentials: ['leads_list']` and route data `{ credential: 'leads_list' }`
- When the credential guard runs
- Then it returns `true`

#### Scenario: User with empty credentials is sent to 404
- Given a user with `credentials: []` (the dominant real-world shape)
- When the credential guard runs
- Then it returns a `UrlTree` serializing to `/404`

#### Scenario: No user is sent to 404
- Given no user in the store
- When the credential guard runs
- Then it returns a `UrlTree` serializing to `/404` without throwing

#### Scenario: A route's own redirect replaces the 404
- Given a user with `credentials: []` and route data `{ credential: 'x', credentialRedirect: '/leads' }`
- When the credential guard runs
- Then it returns a `UrlTree` serializing to `/leads`, while the same user on a route with `{ credential: 'x' }` only still gets `/404`

**Capability: search-filters** (spec: `.claude/specs/search-filters/spec.md`)

## MODIFIED Requirements
### Requirement: Each entity declares the query keys it owns
For an entity that declares `urlKeys`, the search-filters module SHALL hydrate from the route only those keys (after the entity's `deepLinkAliasKeys` rename; `search`, the saved-filter `filter` id and `page` keep their special handling) and SHALL treat every other query param as page-owned — never a filter, a chip or a count — preserving it untouched whenever the module writes the URL, except an alias key of `deepLinkAliasKeys`, which is consumed into its canonical filter and dropped from the address at the first write. Entities without `urlKeys` (leads, orders) SHALL keep today's deny-list hydration unchanged.

#### Scenario: Unlisted and legacy keys never hydrate
- Given the `issues` config (which declares `urlKeys`) and the query `{ status: 'new', user_comment: 'true', opened: '1', entity_id: 'e1', utm_source: 'x' }` · When `hydrateUrlFilters` runs · Then the result holds `status` only — no `user_comment`, `opened`, `entity_id` or `utm_source` key

#### Scenario: Page-owned keys survive a module write
- Given the panel mounted for `automatch` with the route snapshot `{ user: 'u1', utm_source: 'x' }` and applied `state = GA` · When the result effect runs `handleRoute` · Then the navigation's `queryParams` equal `{ user: 'u1', utm_source: 'x', page: 1, state: 'GA' }`

#### Scenario: Leads hydration is unchanged
- Given the `leads` config (no `urlKeys`) and the query `{ state: 'GA', foo: 'bar' }` · When `hydrateUrlFilters` runs · Then both `state` and `foo` hydrate exactly as `handleFiltersFromApi` produced them before, and for `orders` the `ignoredQueryParams` keys (`is_archived`, …) are still the only ones dropped

#### Scenario: The Lead Hub provider alias still resolves
- Given the `lead-hub` config and the query `{ provider: 'p1' }` (the provider admin page's link) · When `hydrateUrlFilters` runs · Then the result carries `providers = 'p1'` and no `provider` key

#### Scenario: Alias key is not page-owned
- Given the lead-hub config · When `pageOwnedUrlParams({ provider: 'p1', open: 'l1' }, config)` runs · Then it returns `{ open: 'l1' }`

#### Scenario: Landing URL is normalised to the canonical key
- Given the panel mounted on `/lead-hub` with `{ provider: 'p1' }`, and separately with `{ provider: 'p1', rejected: 'true' }` (the two provider-page links) · When the mount write happens · Then `Router.navigate` is called once with `queryParams` containing `page: 1` and `providers: 'p1'` (and `rejected` in the second case) and no `provider` key, and the single `filtersChanged` emission carries `providers: 'p1'`

#### Scenario: First × clears the filter and the URL
- Given the panel mounted on `/lead-hub` with `{ provider: 'p1' }` · When the Provider chip is removed (`store.removeFilter` / `clearFilters`) and the browser echoes the new query (`pushUrl({ page: '1' })`) · Then the next `Router.navigate` carries `queryParams` equal to `{ page: 1 }` (no `providers`, no `provider`), the store has no selected filters, and the echo produces no further emission carrying `providers`

## Spec map
| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| QualityHub route is gated by the leads_create credential · Client is redirected before the page mounts | AC1 | ★ verify·e2e (test deferred — user, research gate 2026-10-12) | running app `/lead-hub` as `ilya-wholesaler@` (driven, not authored — user directive, research gate 2026-10-12: no e2e this round) | final URL `/leads?page=1`, no `[data-testid="lead-hub-filters"]`, no `/leads/admin` in network | `src/app/core/components/main/main.routes.ts`, `src/app/core/guards/credential.guard.ts`, `src/app/pages/admin/lead-hub/**` |
| QualityHub route is gated by the leads_create credential · Route guard resolves from the route data | AC1 | unit | `src/app/core/components/main/main.routes.spec.ts` (new · route/guard) | awaited guard result: `UrlTree` → `/leads` for `[]`, `true` for `['leads_create']`; `data.credential === 'leads_create'`, `data.credentialRedirect === '/leads'` | `src/app/core/components/main/main.routes.ts`, `src/app/core/guards/credential.guard.ts`, `src/app/core/guards/with-auth-ready.ts` |
| QualityHub route is gated by the leads_create credential · Admin still reaches the page | AC1 · own — positive control that the guard does not lock admins out (cold load through `withAuthReady`) | verify·e2e (test deferred — user, research gate 2026-10-12) | running app `/lead-hub` as `ilya-admin@` | panel visible, exactly one `/leads/admin` request | `src/app/core/components/main/main.routes.ts`, `src/app/pages/admin/lead-hub/**` |
| QualityHub route is gated by the leads_create credential · The component no longer redirects on its own | AC1 · own — paired negative of the removed constructor check | unit | `src/app/pages/admin/lead-hub/lead-hub.component.spec.ts` (component) | `router.navigate` not called after construction with `credentials: []` | `src/app/pages/admin/lead-hub/**` |
| Credential-gated routes require the route's credential · A route's own redirect replaces the 404 | AC1 · user — plan gate 2026-10-12: land on /leads as prod | unit | `src/app/core/guards/credential.guard.spec.ts` (new · guard) | `UrlTree` serializes to `/404` with `data: { credential: 'x' }` only; to `/leads` with `credentialRedirect: '/leads'` | `src/app/core/guards/credential.guard.ts` |
| The provider deep link clears with one × · Deep link from the provider page round-trips in the browser | AC2 | ★ verify·e2e (test deferred — user, research gate 2026-10-12) | running app `/lead-hub?provider=69937630d00985778225f8a6` as `ilya-admin@` (driven, not authored — user directive) | URL after settle `?page=1&providers=…`, chip `Provider: Hack provider`; after one × chip gone, URL `/lead-hub?page=1`, one `/leads/admin` request without `providers` | `src/app/modules/search-filters/**`, `src/app/pages/admin/lead-hub/**` |
| Each entity declares the query keys it owns · Alias key is not page-owned | AC2 | unit | `src/app/modules/search-filters/utils/search-filters.utils.spec.ts` (util) | return value `toEqual({ open: 'l1' })` | `src/app/modules/search-filters/utils/**`, `src/app/modules/search-filters/constants/**` |
| Each entity declares the query keys it owns · Landing URL is normalised to the canonical key | AC2 | unit | `src/app/modules/search-filters/search-filters.component.spec.ts` (component, `renderSettled` harness) | `routerFake.navigate` queryParams `objectContaining({ page: 1, providers: 'p1' })` and `not.toHaveProperty('provider')`; `emissions` length 1 | `src/app/modules/search-filters/**` |
| Each entity declares the query keys it owns · First × clears the filter and the URL | AC2 | unit | `src/app/modules/search-filters/search-filters.component.spec.ts` (component) | last `routerFake.navigate` queryParams `toEqual({ page: 1 })`; `store.hasSelectedFilters()` false; no emission with `providers` after `pushUrl` | `src/app/modules/search-filters/**` |
| Each entity declares the query keys it owns · Page-owned keys survive a module write | own — regression guard: hosts without `deepLinkAliasKeys` keep carrying page-owned keys through `pageOwnedUrlParams` | unit | existing `search-filters.component.spec.ts:394-415` and `search-filters.utils.spec.ts:851-862` — reuse, no new spec | unchanged green | `src/app/modules/search-filters/utils/**` |
