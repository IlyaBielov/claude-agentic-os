# Capability: Auth infrastructure
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: 401 responses log out authenticated users only
The unauthorized interceptor SHALL trigger a logout when an HTTP response is 401 and a user session
exists, SHALL leave guest (unauthenticated) requests untouched, and SHALL always rethrow the error
to the caller.

#### Scenario: Authenticated 401 triggers logout and rethrows
- Given a logged-in user (`user()._id` set)
- When a request fails with status 401
- Then `LogoutService.logOut()` is called once and the 401 error reaches the subscriber

#### Scenario: Guest 401 does not trigger logout
- Given no user in the store (guest funnel)
- When a request fails with status 401
- Then `logOut()` is NOT called and the 401 error still reaches the subscriber

#### Scenario: Non-401 error passes through without logout
- Given a logged-in user
- When a request fails with status 500
- Then `logOut()` is NOT called and the 500 error reaches the subscriber

#### Scenario: Successful response is untouched
- Given a logged-in user
- When a request succeeds
- Then the response body reaches the subscriber and `logOut()` is never called

_Provenance:_ ISTL-7158 · `unauthorized.interceptor.spec.ts` · unit

### Requirement: Authenticated users are routed by role from the root URL
The auth guard SHALL, for an authenticated user hitting the root URL, route buyers to `/deal-speed`
and all other roles to `/leads`, and SHALL grant access to any deep URL.

#### Scenario: Wholesaler at root is sent to leads
- Given an authenticated user with role `wholesaler` and state URL `/`
- When the auth guard runs
- Then `router.navigate(['/leads'])` is called and the guard returns `false`

#### Scenario: Buyer at root is sent to deal-speed
- Given an authenticated user with role `buyer` and state URL `/`
- When the auth guard runs
- Then `router.navigate(['/deal-speed'])` is called and the guard returns `false`

#### Scenario: Query-only root returns a UrlTree
- Given an authenticated wholesaler and state URL `/?foo=1`
- When the auth guard runs
- Then the guard returns a `UrlTree` serializing to `/leads` (and `/deal-speed` for a buyer)

#### Scenario: Deep URL is granted
- Given an authenticated user and state URL `/leads/123`
- When the auth guard runs
- Then the guard returns `true` with no navigation

_Provenance:_ ISTL-7158 · `auth.guard.spec.ts` · unit

### Requirement: Legacy dealspeed URLs are rewritten for authenticated users
The auth guard SHALL rewrite `/dealspeed/...` URLs to `/deal-speed/...` (preserving query params)
for authenticated users, and block the original navigation.

#### Scenario: dealspeed path is rewritten with query params preserved
- Given an authenticated user and state URL `/dealspeed/foo?x=1` with route query params `{ x: '1' }`
- When the auth guard runs
- Then `router.navigate(['/deal-speed/foo'], { queryParams: { x: '1' } })` is called and the guard returns `false`

_Provenance:_ ISTL-7158 · `auth.guard.spec.ts` · unit

### Requirement: Unauthenticated access is logged out and redirected with return path preserved
The auth guard SHALL, for an unauthenticated user on a protected deep URL, call `logOut()`, persist
the attempted path in `sessionStorage['stl-pathname']` (query params in `stl-queryparam`), and
redirect to `/auth/signup` — or to `/homepage` when any `utm_*` query param is present; a root-URL
guest SHALL be sent to `/homepage` without logout; a `/deal-speed/...` guest URL SHALL be rewritten
to `/dealspeed/...`.

#### Scenario: Guest on a deep URL is logged out and sent to signup
- Given no user and state URL `/leads/123?a=1` with route query params `{ a: '1' }`
- When the auth guard runs
- Then `logOut()` is called, `sessionStorage['stl-pathname']` is `/leads/123`, `sessionStorage['stl-queryparam']` is `{"a":"1"}`, `router.navigate(['/auth/signup'])` is called, and the guard returns `false`

#### Scenario: Guest with UTM params is sent to the homepage instead
- Given no user and route query params `{ utm_source: 'mail' }` on a deep URL
- When the auth guard runs
- Then `router.navigate(['/homepage'])` is called and `/auth/signup` is not navigated to

#### Scenario: Guest at root goes to the homepage without logout
- Given no user and state URL `/`
- When the auth guard runs
- Then `router.navigate(['/homepage'])` is called, `logOut()` is NOT called, and the guard returns `false`

#### Scenario: Guest deal-speed URL is rewritten to dealspeed
- Given no user and state URL `/deal-speed/foo?x=1`
- When the auth guard runs
- Then `router.navigate(['/dealspeed/foo'], { queryParams: { x: '1' } })` is called and the guard returns `false`

_Provenance:_ ISTL-7158 · `auth.guard.spec.ts` · unit

### Requirement: CSAT email-link ratings are submitted during the guest redirect
The auth guard SHALL, during the unauthenticated signup redirect, submit an order rating when
`rating_token` + `star_rating` query params are present, an issue rating when `csat_token` +
`csat_rating` are present, and no rating otherwise.

#### Scenario: Order rating token submits an order rating
- Given no user and query params `{ rating_token: 't1', star_rating: '5' }`
- When the auth guard runs
- Then `csatService.rateByToken('order', 't1', { rating: '5', source: 'email', status: 'rated' })` is called

#### Scenario: Issue rating token submits an issue rating
- Given no user and query params `{ csat_token: 't2', csat_rating: '4' }`
- When the auth guard runs
- Then `csatService.rateByToken('issue', 't2', { rating: '4', source: 'email', status: 'rated' })` is called

#### Scenario: No rating tokens means no rating call
- Given no user and no rating-related query params
- When the auth guard runs
- Then `rateByToken` is never called

_Provenance:_ ISTL-7158 · `auth.guard.spec.ts` · unit

### Requirement: Child route activation delegates to the auth guard
The `canActivateChild` guard SHALL apply exactly the auth guard's behavior to child routes.

#### Scenario: Guest child navigation is redirected like a top-level one
- Given no user and a child state URL `/leads/123`
- When `canActivateChild` runs
- Then `logOut()` is called and `router.navigate(['/auth/signup'])` is called, as for `authGuard`

_Provenance:_ ISTL-7158 · `auth.guard.spec.ts` · unit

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

_Provenance:_ ISTL-7158 · `credential.guard.spec.ts` · unit · ISTL-7691 · `credential.guard.spec.ts` · unit

### Requirement: Authenticated-only routes redirect guests to auth
The is-authenticated guard SHALL return `true` for a user with an `_id` and SHALL navigate guests to
`/auth` returning `false`.

#### Scenario: Authenticated user passes
- Given a user with an `_id`
- When the is-authenticated guard runs
- Then it returns `true` with no navigation

#### Scenario: Guest is redirected to auth
- Given no user
- When the is-authenticated guard runs
- Then `router.navigate(['/auth'])` is called and it returns `false`

_Provenance:_ ISTL-7158 · `is-authenticated.guard.spec.ts` · unit

### Requirement: Guest-only routes redirect authenticated users by role
The is-guest guard SHALL return `true` for guests, and for authenticated users SHALL navigate
buyers to `/deal-speed` and other roles to `/leads`, returning `false`.

#### Scenario: Guest passes
- Given no user
- When the is-guest guard runs
- Then it returns `true` with no navigation

#### Scenario: Authenticated buyer is sent to deal-speed
- Given a user with role `buyer`
- When the is-guest guard runs
- Then `router.navigate(['/deal-speed'])` is called and it returns `false`

#### Scenario: Authenticated wholesaler is sent to leads
- Given a user with role `wholesaler`
- When the is-guest guard runs
- Then `router.navigate(['/leads'])` is called and it returns `false`

_Provenance:_ ISTL-7158 · `is-guest.guard.spec.ts` · unit

### Requirement: Session lifecycle populates and clears user state
The user store SHALL, on `login`, patch user/token/company_users, persist the token to
`localStorage['stl-auth-token']`, clear inquiry/referral keys, emit `checkUserState`, reset stripe
payment state, close dialogs, and init the user data layer; on `logout` it SHALL null the session
state, clear the company (removing `stl-company`), destroy the Survicate visitor, remove session
storage keys, and emit `null` on every user BehaviorSubject.

#### Scenario: Login persists the session and fires side effects
- Given a fresh store
- When `login(user, 'tok', companyUsers)` is called
- Then `user()`/`token()`/`company_users()` reflect the arguments, `localStorage['stl-auth-token']` is `'tok'`, `checkUserState` emitted the user, and `resetState`/`closeAll`/`initUser(user)` were each called

#### Scenario: Logout clears state, storage, and subjects
- Given a logged-in store with a selected company
- When `logout()` is called
- Then `user()`/`token()`/`company_users()` are `null`, `localStorage` no longer holds `stl-auth-token`/`stl-company`, `destroyVisitor` was called, and `checkUserState`/`companyUsersSource`/`companySource`/`checkUserBalance` all emitted `null`

_Provenance:_ ISTL-7158 · `user.store.spec.ts` · unit

### Requirement: Authentication and subscription status derive from user state
The user store SHALL derive `isAuth` from the presence of both token and user,
`isPremiumSubscriber` from the premium flag/id or an unexpired `premium_end`/`premium_trial_end`,
and `isCouponClubSubscriber` from `coupon_club_id` or an unexpired `coupon_club_end`.

#### Scenario: isAuth requires both token and user
- Given combinations of token/user (both set · token only · user only · neither)
- When `isAuth()` is read
- Then it is `true` only when both are set

#### Scenario: Future premium end date grants premium status
- Given a user whose only premium field is `premium_end` = now + 1 day
- When `isPremiumSubscriber()` is read
- Then it is `true`

#### Scenario: Expired premium dates do not grant premium status
- Given a user whose `premium_end` and `premium_trial_end` are both in the past, with no `premium` flag or `premium_id`
- When `isPremiumSubscriber()` is read
- Then it is `false`

#### Scenario: Coupon club derives from id or unexpired end
- Given a user with only `coupon_club_id` (and separately, only a future `coupon_club_end`; and separately, only a past end)
- When `isCouponClubSubscriber()` is read
- Then it is `true`, `true`, and `false` respectively

_Provenance:_ ISTL-7158 · `user.store.spec.ts` · unit

### Requirement: Company context selection and role resolution
The user store SHALL, on `setCompany`, copy the owner's balances onto the company, persist
`stl-company` (removing it when company is null), emit `companySource`, and recalculate the balance;
`getCompanyRole` SHALL resolve the company_user role for the current or given company and return
`null` when unresolvable; `canAccessBilling` SHALL be `false` only for company `buyer`/`observer`
roles; `getCompanyUsers` SHALL return a defensive copy.

#### Scenario: Selecting a company persists it and mirrors owner balances
- Given company_users in the store and a company whose owner has `balance_bonus: 10, balance_card: 5, balance_refund: 0`
- When `setCompany(company)` is called
- Then `localStorage['stl-company']` is the company id, `companySource` emitted the company, and the company carries the owner's balance values

#### Scenario: Company buyer cannot access billing
- Given a selected company whose matching company_user has `company_role: 'buyer'` (and separately `'observer'`)
- When `canAccessBilling()` is read
- Then it is `false`; for `company_role: 'owner'` or no selected company it is `true`

#### Scenario: Company role resolves by id and defaults to null
- Given company_users containing a role for company `c1`
- When `getCompanyRole()` (current company `c1`) and `getCompanyRole('unknown')` are called
- Then they return the role and `null` respectively

#### Scenario: getCompanyUsers returns a copy
- Given company_users in the store
- When the array returned by `getCompanyUsers()` is mutated
- Then the store's `company_users()` is unchanged

_Provenance:_ ISTL-7158 · `user.store.spec.ts` · unit

### Requirement: Balance is calculated from the active profile
The user store SHALL sum `balance_bonus` + `balance_refund` + `balance_card` from the explicit
profile argument or, absent one, from the selected company or user (emitting `checkUserBalance`),
patch `balance`/`totalBalance`, and return `0` untouched when no authenticated user exists.

#### Scenario: Balance sums the current profile and emits
- Given a logged-in user with `balance_bonus: 10.5, balance_refund: 2, balance_card: 0` and no company
- When `calculateBalance()` is called
- Then it returns `12.5`, `totalBalance()` is `12.5`, `balance()` is `{ bonus: 10.5, refund: 2, card: 0 }`, and `checkUserBalance` emitted `12.5`

#### Scenario: Explicit profile argument wins
- Given a logged-in user and a profile argument with `balance_card: 7`
- When `calculateBalance(profile)` is called
- Then it returns `7` and the store's balance reflects the argument, not the user

#### Scenario: No authenticated user yields zero
- Given no user in the store
- When `calculateBalance()` is called
- Then it returns `0` and the store's balance state is unchanged

_Provenance:_ ISTL-7158 · `user.store.spec.ts` · unit
