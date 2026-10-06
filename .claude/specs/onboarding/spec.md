# Capability: Onboarding
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Auto-registered login redirects to post-auth onboarding
The login success handler SHALL redirect a user whose `reg_source` is `auto_register` and whose
onboarding is incomplete (`deals_per_month` or `budget` empty) to `/auth/signup` (the signup wizard
in post-auth onboarding mode), overriding the role/domain default and any stored `stl-pathname`
redirect, for every login method.

#### Scenario: Manual login with incomplete onboarding lands on onboarding
- Given a login response whose user has `reg_source: 'auto_register'`, `deals_per_month: null`, `budget: null`
- When `handleLoginSuccess` processes it
- Then navigation goes to `/auth/signup` (not `/leads`/`/deal-speed`) and the platform onboarding modal is not triggered

#### Scenario: Stored redirect pathname is overridden and cleared
- Given the same user and a sessionStorage `stl-pathname` of `/leads/some-lead`
- When `handleLoginSuccess` processes the login
- Then navigation goes to `/auth/signup` and `stl-pathname`/`stl-queryparam` are removed from sessionStorage

#### Scenario: Standard-registration user login is unchanged
- Given a login response whose user has `reg_source: 'basic'` and `deals_per_month: null`
- When `handleLoginSuccess` processes it
- Then the existing redirect behavior runs (wholesaler → `/leads`) and the post-auth signup wizard is never entered

_Provenance:_ ISTL-7347 · verify · login → `/auth/signup` redirect

### Requirement: Platform access is blocked while auto-register onboarding is incomplete
The platform routes SHALL redirect an auto-registered user with incomplete onboarding to
`/auth/signup` on any activation attempt.

#### Scenario: Direct platform navigation is intercepted
- Given an authenticated user with `reg_source: 'auto_register'` and `budget` empty
- When the platform root route guard runs for `/leads`
- Then it returns a UrlTree to `/auth/signup`

#### Scenario: Completed auto-registered user passes through
- Given an authenticated `auto_register` user with both `deals_per_month` and `budget` set
- When the guard runs
- Then it returns `true`

#### Scenario: Standard user with missing profile fields is not redirected
- Given an authenticated user with `reg_source: 'basic'` and `deals_per_month: null` (a real ~45% cohort on dev)
- When the guard runs
- Then it returns `true`

#### Scenario: Hard-reload deep link is blocked end-to-end
- Given an auto-registered incomplete user with a valid stored token
- When they open `/leads` directly in a fresh tab (app bootstrap via `/auth/token`)
- Then they land on `/auth/signup` showing the deals step (proves the token-check payload carries `reg_source`)

_Provenance:_ ISTL-7347 · verify · `/leads` guard → `/auth/signup`

### Requirement: Authenticated signup-page access is restricted to auto-register onboarding
`/auth/signup` SHALL admit an authenticated user only while they are an auto-registered user with
incomplete onboarding (the `isGuestGuard` early-allow); any other authenticated user keeps today's
bounce to the platform home for their role. Guests are unaffected.

#### Scenario: Completed or standard authenticated user cannot open the signup page
- Given an authenticated user for whom auto-register onboarding is not needed
- When `isGuestGuard` runs for `/auth/signup`
- Then the existing bounce to `/leads` (or `/deal-speed` for a buyer) happens

#### Scenario: Cohort user is admitted to the signup page
- Given an authenticated `auto_register` user with incomplete onboarding
- When `isGuestGuard` runs for `/auth/signup`
- Then it returns `true` and the post-auth wizard renders

#### Scenario: Guest signup is unchanged
- Given a guest (no user in the store)
- When they open `/auth/signup`
- Then the standard registration wizard renders exactly as before (no post-auth branch, registration draft machinery intact)

_Provenance:_ ISTL-7347 · verify · `/auth/signup` guard admission

### Requirement: Each onboarding step persists immediately to the user profile
The onboarding SHALL save each completed step via the authenticated profile-update endpoint
(`PATCH /users/{id}`) at the moment the step is answered, reflect the saved value in the user store,
and only then advance.

#### Scenario: Deals answer is saved and flow advances to budget
- Given the post-auth wizard on the `deals` step
- When the user selects a deals-per-month option
- Then `UsersService.update` is called with `{ deals_per_month: <value> }` for the current user id, the user store's user gains that value, and the step advances to `budget` (derived from the profile)

#### Scenario: Budget answer is saved and concludes the wizard on the demo calendar
- Given the `budget` step with `deals_per_month` already saved
- When the user selects a budget option
- Then `UsersService.update` is called with `{ budget: <value> }`, the store user is patched, and navigation goes to `/book-demo`

#### Scenario: Failed save keeps the user on the step
- Given the `deals` step
- When the profile update errors
- Then the step stays `deals`, an error message is exposed, and no user-store patch happens

_Provenance:_ ISTL-7347 · verify · `/auth/signup` steps 5–6 (`PATCH /users/{id}`)

### Requirement: Onboarding resumes from the first incomplete step
The onboarding SHALL derive its starting step from the user profile — first empty field wins — so
previously completed steps are never shown again.

#### Scenario: Fresh auto-registered user starts at deals
- Given a user with `deals_per_month: null` and `budget: null` (the real dev `auto_register` fixture shape)
- When the post-auth wizard initializes
- Then the step is `deals`

#### Scenario: Relogin after completing deals resumes at budget
- Given a user with `deals_per_month` set and `budget: null`
- When the post-auth wizard initializes
- Then the step is `budget` and the deals step is not rendered

#### Scenario: Runtime resume after abandoning mid-flow
- Given an auto-registered user who answered deals then closed the tab
- When they log in again in the running app
- Then the signup page (`/auth/signup`) shows the budget question directly

_Provenance:_ ISTL-7347 · verify · `/auth/signup` profile-derived resume

### Requirement: The default demo calendar page concludes onboarding
After the budget step saves, the user SHALL land on the platform's existing default Book-a-demo page
(`/book-demo`) — no bespoke demo-choice screen. That page carries both conclusions itself: the
Calendly demo embed (prefilled from the saved profile) and the "Explore without a demo" link, which
persists the user as onboarded and reaches the Leadfeed (existing page behavior, unchanged).

#### Scenario: Budget completion opens the default demo calendar page
- Given the `budget` step
- When the budget PATCH succeeds
- Then navigation goes to `/book-demo` and the default page renders (Speed To Lead × DealSpeed header, "Book a demo" title, Calendly "iSpeedToLead Closers Call" embed prefilled from the profile, "Explore without a demo" link)

#### Scenario: Skipping on the calendar page reaches the Leadfeed
- Given an auto-registered user on `/book-demo` after completing steps 5–6
- When they click "Explore without a demo"
- Then `onboarded: true` is persisted and they land on `/leads` and can browse the platform freely thereafter

_Provenance:_ ISTL-7347 · verify · budget → `/book-demo` conclusion

### Requirement: Demo Calendar is auto-skipped once steps 5–6 are complete
On any login where an auto-registered user's `deals_per_month` and `budget` are both set, the user
SHALL be routed directly to the Leadfeed — the Demo Calendar is offered only in-session immediately
after the budget step, so leaving without booking or skipping counts as skipped.

#### Scenario: Relogin with completed steps goes straight to Leadfeed
- Given a login response for an `auto_register` user with both `deals_per_month` and `budget` set and `onboarded` still false (abandoned at the demo)
- When `handleLoginSuccess` processes it
- Then navigation goes to `/leads` and the post-auth signup wizard is not offered

_Provenance:_ ISTL-7347 · verify · relogin → `/leads` (demo auto-skip)

### Requirement: Post-auth steps render inside the real signup wizard shell
The post-auth onboarding SHALL render inside the signup wizard's own shell at `/auth/signup` —
signup header with the step copy, counter reading "Step 5 of 6" (deals) / "Step 6 of 6" (budget),
step-line progress, leads sidebar as applicable — option pills keeping the wizard's styling and
metrics (the saving progress bar appears below the list without changing pill box metrics),
keyboard-operable labeled radios, on desktop and mobile.

#### Scenario: Step screens render in the signup shell
- Given the running app on `/auth/signup` in post-auth mode at desktop and mobile widths
- When each of the two steps renders (including the saving state)
- Then the signup shell chrome is present with the specified counter framing, pills match the wizard styling, options are real labeled radios reachable by keyboard, and the console is clean

_Provenance:_ ISTL-7347 · verify · `/auth/signup` shell, desktop+mobile

### Requirement: Post-auth mode never engages the registration machinery
While an authenticated auto-registered user completes steps on `/auth/signup`, the pre-registration
wizard machinery SHALL stay dormant and the UI mode stable.

#### Scenario: Mid-flow stability after budget saves
- Given the instant just after the budget PATCH succeeded (the needs-onboarding predicate is now false, navigation to `/book-demo` in flight)
- When the signup page keeps rendering during that window
- Then the post-auth wizard remains (mode keys on the immutable cohort marker, never swaps to the standard wizard mid-flow)

#### Scenario: No registration draft or signup analytics
- Given post-auth mode on `/auth/signup`
- When steps are completed
- Then `createRegistration`/`register` are never called, no `registration_step_*`/`new_registration` events fire, and the TrustedForm script is not loaded

#### Scenario: Login link hidden for the authenticated user
- Given post-auth mode
- When the auth-have-account area renders
- Then the "Already have an account? Log in" link is not shown

_Provenance:_ ISTL-7347 · verify · `/auth/signup` post-auth isolation
