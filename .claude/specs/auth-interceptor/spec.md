# Capability: Auth interceptor
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Authorization header restricted to internal API origins
The auth interceptor SHALL attach the `Authorization: Bearer <session token>` header only to
requests whose URL origin matches an internal API origin derived from `environment` constants
(`baseUrl`, `baseUrlV2`, `dataUrl`, `msgUrl`, `export`, `dealSpeed`), and SHALL pass all other
requests through unmodified.

#### Scenario: Third-party host passes through without Authorization
- Given a logged-in user with a session token
- When an HTTP request is made to `https://third-party.example.com/data`
- Then the request reaches the backend without an `Authorization` header

#### Scenario: Internal request carries the session bearer token
- Given a logged-in user with session token `session-token`
- When an HTTP request is made to `${environment.baseUrl}/leads`
- Then the request carries `Authorization: Bearer session-token`

#### Scenario: All other internal API origins receive the header
- Given a logged-in user with a session token
- When an HTTP request is made to each of `environment.baseUrlV2`, `dataUrl`, `msgUrl`, `export`, `dealSpeed`
- Then each request carries `Authorization: Bearer <session token>`

#### Scenario: Relative URLs pass through without Authorization
- Given a logged-in user with a session token
- When an HTTP request is made to the relative URL `/assets/spam_words.json`
- Then the request reaches its handler without an `Authorization` header

_Provenance:_ ISTL-7154 · `auth.interceptor.spec.ts` · unit

### Requirement: Per-request token override honors the allowlist
The auth interceptor SHALL use a per-request `AUTH_TOKEN_OVERRIDE` context value in place of the
session token for internal requests, and SHALL NOT attach the override token to non-internal hosts.

#### Scenario: Override token replaces the session token on an internal request
- Given a request context with `AUTH_TOKEN_OVERRIDE` set to `override-token` and a live session token
- When an HTTP request is made to `${environment.baseUrl}/setup`
- Then the request carries `Authorization: Bearer override-token`

#### Scenario: Override token is not leaked to a third-party host
- Given a request context with `AUTH_TOKEN_OVERRIDE` set to `override-token`
- When an HTTP request is made to `https://third-party.example.com/data`
- Then the request reaches the backend without an `Authorization` header

_Provenance:_ ISTL-7154 · `auth.interceptor.spec.ts` · unit

### Requirement: No Authorization header without a token
The auth interceptor SHALL pass an internal request through without an `Authorization` header when
no session token exists and no override is set.

#### Scenario: Logged-out internal request has no header
- Given no session token (token is `null`)
- When an HTTP request is made to `${environment.baseUrl}/leads`
- Then the request reaches the backend without an `Authorization` header

_Provenance:_ ISTL-7154 · `auth.interceptor.spec.ts` · unit

### Requirement: First-party API requests carry credentials
Internal API requests SHALL be sent with `withCredentials: true` when the request host is a
first-party domain (`is2l.net` / `ispeedtolead.com`, per `isFirstPartyApi()`), so the Cloudflare
Access cookie reaches our own API hosts; requests to non-internal hosts SHALL remain uncredentialed
(pass-through untouched).

#### Scenario: Internal API request is credentialed
- Given a logged-in user with a session token
- When an HTTP request is made to `${environment.baseUrl}/leads`
- Then the request is sent with `withCredentials` set to `true` (and the `Authorization` header intact)

#### Scenario: Third-party request remains uncredentialed
- Given a logged-in user with a session token
- When an HTTP request is made to `https://third-party.example.com/data`
- Then the request is sent with `withCredentials` `false` and no `Authorization` header

#### Scenario: Logged-out internal request is still credentialed
- Given no session token (token is `null`)
- When an HTTP request is made to `${environment.baseUrl}/leads`
- Then the request carries no `Authorization` header but `withCredentials` is `true`

_Provenance:_ ISTL-7154 · `auth.interceptor.spec.ts` · unit
