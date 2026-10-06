# Capability: Closer Program notification
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7388 (round 1, PR #740), extended by round 2 (PR #791) and round 3 (PR #826).
**Prior deployed truth (ISTL-7035):** the toast itself already existed (`.stl-snackbar-closer`,
top-right, 10s, MatSnackBar) but was gated behind a dead update-toast delay and was lost entirely
when the review happened while the user was logged out.

**Live-socket path: end-to-end functional on `dev` since 2026-09-04.** The earlier silence was a socket
room-prefix mismatch — the BE `notification-service` derived its emit prefix from `NODE_ENV` (`dev:`)
while the client joins `test:` on the dev stand — fixed backend-side with `SOCKET_ENVIRONMENT`
(istl-monorepo `54cb6bac`) and verified by a real approve/reject. The websocket server's
`closer_program/notification/subscribe` handler always existed (`stl-websocket/utils/io.js:439-457`);
the "no handler" statement earlier versions of this spec carried was wrong. Production still needs
`SOCKET_ENVIRONMENT=production` (open item in the ticket's FE-impact doc). The 30s pending-scoped poll
below remains the safety net for any missed socket event. Certify was user-skipped in rounds 1–2, so
those requirements carry `verify` / `review only` provenance; round 3 landed the first unit spec file
(`closer-program-notification.service.spec.ts`, 18 scenarios) and its requirements say `unit`.

## Requirements

### Requirement: Immediate live review toast
The app SHALL show the Closer Program review toast immediately when a `closer_program/notification`
socket event arrives, without waiting on any update-toast state.

#### Scenario: Live approval event
- Given an authenticated user with the notification service initialized
- When a socket event `{status: 'approved', message}` arrives
- Then the snackbar opens immediately with that message, panel class `stl-snackbar-closer`, 10s duration, top-right — with no delay timer involved

_Provenance:_ ISTL-7388 · verify · live socket path env-blocked locally; BE emit + review only

### Requirement: Offline review detected on login
The app SHALL, when authentication becomes active, fetch the user's contracts and show the review
toast if a contract was reviewed (approved/declined) since the last stored per-user snapshot.

#### Scenario: Approval while logged out
- Given a stored snapshot marking contract X as `pending`
- When init runs and the contracts fetch returns X as `approved`
- Then the snackbar opens with "Your Closer Program request has been approved."

#### Scenario: Rejection while logged out
- Given a stored snapshot marking contract X as `pending`
- When init runs and the fetch returns X as `declined`
- Then the snackbar opens with "Your Closer Program request has been rejected."

#### Scenario: No status change
- Given a stored snapshot matching the fetched contract statuses
- When init runs
- Then no toast is shown

#### Scenario: Contracts fetch fails
- Given a stored snapshot exists
- When init runs and the contracts request errors
- Then no toast is shown, the stored snapshot is left untouched, and the socket subscription still works

_Provenance:_ ISTL-7388 · verify · localStorage-staged snapshot, login on a worktree serve

### Requirement: Only the newest offline event
The app SHALL show at most one toast per login when several approve/reject decisions happened while the user was offline, choosing the contract with the most recent decision time — `date_reviewed`, falling back to `date_created` when the review time is `null` or absent — and, on an equal decision time, the contract with the newer `date_created`.

#### Scenario: Two contracts reviewed offline
- Given a snapshot with contracts X and Y both `pending`, X submitted and reviewed earlier than Y
- When init runs and the fetch returns X `approved` and Y `declined`, each with its own `date_reviewed`
- Then exactly one snackbar opens, with Y's message ("…rejected.")

#### Scenario: Older submission decided later wins
- Given a snapshot with X (`date_created` 1000) and Y (`date_created` 2000) both `pending`
- When the fetch returns X `declined` with `date_reviewed` 5000 and Y `approved` with `date_reviewed` 3000
- Then exactly one snackbar opens, with X's message ("…rejected."), not Y's

#### Scenario: Review time absent on an older backend
- Given a snapshot with X (`date_created` 1000) and Y (`date_created` 2000) both `pending`
- When the fetch returns X `approved` and Y `declined` with `date_reviewed` `undefined` on both (and again with `null` on both)
- Then exactly one snackbar opens, with Y's message — identical to the pre-change behavior

#### Scenario: Mixed review-time availability
- Given a snapshot with X and Y both `pending`
- When the fetch returns X `declined` with `date_reviewed` 5000 and Y `approved` with no `date_reviewed` and `date_created` 6000
- Then Y's message is shown (Y was submitted after X was decided, so it was decided later); and when Y's `date_created` is instead 4000, X's message is shown

#### Scenario: Equal decision time
- Given a snapshot with X (`date_created` 1000) and Y (`date_created` 2000) both `pending`
- When the fetch returns X `declined` and Y `approved` with the same `date_reviewed`
- Then Y's message ("…approved.") is shown

#### Scenario: Pending rows never compete
- Given a snapshot with X `pending` and Z `pending`
- When the fetch returns X `approved` (`date_reviewed` set) and Z still `pending` (`date_reviewed` `null`)
- Then exactly one snackbar opens with X's message and Z is ignored

_Provenance:_ ISTL-7388 · `closer-program-notification.service.spec.ts` · unit (6 pure-fn scenarios) · verify · runtime A/B pair (declined later / approved earlier) on a worktree serve, `date_reviewed` present in the response

### Requirement: Silent baseline on first visit
The app SHALL seed the per-user snapshot silently, without any toast, when no snapshot exists on this
browser yet.

#### Scenario: First visit with historical reviews
- Given no stored snapshot for the user
- When init runs and the fetch returns already-approved contracts
- Then no toast is shown and the snapshot is persisted with the current statuses

_Provenance:_ ISTL-7388 · verify · cleared localStorage, first login

### Requirement: Seen-state persistence
The app SHALL persist the reviewed statuses per user once a decision has been RECONCILED against the contract list — at login, or when a live event's resync settles — so a reconciled decision is never re-toasted, neither on a later login nor by a poll tick later in the same session, regardless of the dedupe window. A live toast alone does not reconcile anything (the socket payload carries no contract id), so where the resync never settles — it failed, timed out, or was cancelled by teardown or a pipeline error — nothing is persisted and the decision MAY be announced once more by the next poll tick or the next login. The invariant is the snapshot, not the toast count.

#### Scenario: Re-login after an offline toast
- Given an offline-review toast was shown and the snapshot persisted
- When init runs again with unchanged contract statuses
- Then no toast is shown

#### Scenario: Live event resyncs the snapshot
- Given a live socket toast was shown
- When the service resyncs and init later runs with unchanged statuses
- Then no duplicate toast is shown

#### Scenario: Poll tick after a live toast, outside the dedupe window
- Given the service is initialized with contract X `pending` in the snapshot and a poll fetch in flight
- When a live `approved` event arrives, its resync returns X `approved` and is persisted, and the poll fetch then resolves with X `approved` more than 5 seconds after the live toast
- Then the snackbar opened exactly once and the stored snapshot holds X as `approved`

#### Scenario: Poll response resolves after the dedupe window, before the live resync persists
- Given the service is initialized with X `pending` and a poll fetch in flight
- When a live `approved` event arrives, more than 5 seconds pass, and the poll fetch resolves with X `approved` before the resync response
- Then the snackbar opened exactly once (the in-flight live resync owns the decision) and, once the resync resolves, the snapshot ends with X `approved`

#### Scenario: Two live events overlap before the first resync settles
- Given the service is initialized with X and Y `pending` and a poll fetch in flight
- When a live `approved` event arrives (resync #1 in flight), then a live `declined` event arrives before resync #1 settles (resync #2 in flight), more than 5 seconds pass, and the poll fetch resolves with both decided before resync #2 responds
- Then the snackbar opened exactly twice (the two live toasts) and never a third time; once resync #2 resolves the snapshot holds both decisions

#### Scenario: Poll toast resumes once the live resync has settled
- Given a live `approved` event for X was toasted and its resync has resolved and persisted X
- When a later poll response carries a new decision Y `declined` that the snapshot still holds as `pending`
- Then the snackbar opens for Y's message (the live guard was released with the resync)

#### Scenario: Failed live resync releases the poll path
- Given a live `approved` event for X was toasted and its resync request fails
- When more than 5 seconds pass and a poll response resolves X `approved` with the snapshot still `pending`
- Then the snackbar opens a second time for X (nothing was persisted by the failed resync — the accepted network-error residual) and the snapshot ends with X `approved`

#### Scenario: Live resync surfaces a decision the socket never announced
- Given the service is initialized with X and Y `pending` and a poll fetch in flight
- When a live `approved` event for X arrives and its resync resolves with X `approved` and Y `declined` (Y reviewed later), then the poll fetch resolves with the same list
- Then the snackbar opened exactly twice — X's live message, then Y's message from the resync — and the snapshot holds X `approved` and Y `declined`

#### Scenario: Guarded poll response, then the resync fails
- Given the service is initialized with X `pending` and a poll fetch in flight
- When a live `approved` event for X arrives, the poll response with X `approved` lands while that resync is in flight, and the resync then fails
- Then the poll is re-armed (a further contracts fetch is issued) and, once it resolves within the dedupe window, the snackbar opened exactly once and the snapshot holds X `approved`

#### Scenario: Live payload text differs from the local copy
- Given the service is initialized with X `pending` and a poll fetch in flight
- When a live `approved` event arrives whose message text differs from the app's own approval text, and its resync resolves with X `approved`
- Then the snackbar opened exactly once (the live toast) and the snapshot holds X `approved`

#### Scenario: Resync settled for a stale user still releases the guard
- Given the service is initialized for user U1 with X `pending` and a poll fetch in flight, and a live `approved` event for X has put a resync in flight
- When the current user changes before that resync settles, the resync then resolves (and is ignored for the stale user), the user changes back, and the poll fetch resolves X `approved` more than 5 seconds later
- Then the poll response is handled — the snackbar opened a second time and the snapshot holds X `approved` — because a settled resync always releases the guard

#### Scenario: Poll keeps ticking past a response skipped under a live resync
- Given a poll fetch is in flight and a live resync for the same decision is still reconciling
- When the poll response lands (and is skipped) and the resync then settles with a staler page that leaves a decision `pending`
- Then the poll has not ended — its next tick handles the decision

#### Scenario: Teardown releases the live guard
- Given a live `approved` event for X was toasted and its resync is still in flight
- When the service is destroyed (logout) and initialized again, and the login check returns X `approved` with the snapshot still `pending`
- Then the login check toasts X (the guard did not survive teardown) and the snapshot holds X `approved`

#### Scenario: Late poll response for a logged-out user is ignored
- Given the service is initialized with X `pending` and a poll fetch in flight
- When the user logs out (user signal cleared) before the poll response lands, and the response then resolves X `approved`
- Then no snackbar opens and nothing is persisted

#### Scenario: Socket pipeline error releases the live guard
- Given a live `approved` event for X was toasted (guard up, resync in flight) and a poll fetch is in flight
- When a second live event makes the toast call throw, killing the socket pipeline, and the poll fetch then resolves X `approved`
- Then the poll response is handled — the snackbar opens for X and the snapshot holds X `approved` — because the pipeline error released the guard

_Provenance:_ ISTL-7388 · `closer-program-notification.service.spec.ts` · unit (11 service scenarios, mutation-tested) · verify · re-login round-trip on a worktree serve; the live/poll runtime pair and the 30s-tick scenario are code-reading only (dev-stand socket path)

### Requirement: Toast visible on any page
The review toast SHALL be visible regardless of the route the user is on, for both the after-login and
live cases.

#### Scenario: Login landing on an arbitrary page
- Given a review happened while the user was logged out
- When the user logs in and lands on any route (e.g. homepage or a lead page)
- Then the toast appears top-right above the page content

#### Scenario: Live event on an arbitrary page
- Given an authenticated user browsing any route
- When an admin approves/rejects their contract
- Then the toast appears on that page and is announced politely to screen readers

_Provenance:_ ISTL-7388 · verify · ≥2 routes on a worktree serve (login case); live case env-blocked

### Requirement: Notification room re-joined on every socket connect
The app SHALL emit `closer_program/notification/subscribe` with the user's token on every socket
connection — the initial one and each reconnect — so a dropped connection never leaves the client
outside the notification room.

#### Scenario: Initial connection after login
- Given an authenticated user with the notification service initialized
- When the socket is connected
- Then `closer_program/notification/subscribe` is emitted with the current token

#### Scenario: Reconnect after a dropped connection
- Given the notification service is initialized and the socket drops
- When the socket reconnects
- Then the subscribe event is emitted again with the current token (rooms live on the server-side
  socket and are not restored automatically)

_Provenance:_ ISTL-7388 · review only · the websocket server's existing `closer_program/notification/subscribe` handler (`stl-websocket/utils/io.js:439-457`) joins the room; live delivery verified end-to-end on `dev` 2026-09-04 by the BE

### Requirement: Review outcome polled while a contract is pending
The app SHALL re-fetch the user's contracts every 30 seconds while at least one contract is awaiting
review, and SHALL stop polling once none is — judged on the responses the poll itself handles: a
response that lands while a live-event resync is still reconciling the same decision is skipped and
does not end the poll — so an approval/rejection surfaces without a page reload.

#### Scenario: Decision taken while the tab stays open
- Given an authenticated user with a `pending` contract and the tab open
- When an admin approves or declines that contract
- Then within one 30s poll interval the toast is shown, with no page reload

#### Scenario: Polling winds down once nothing is pending
- Given polling is running for a `pending` contract
- When a fetch returns that contract as `approved`/`declined` and no other contract is `pending`
- Then that response is still handled (toast + snapshot persisted) and no further poll runs

#### Scenario: Nothing pending at login
- Given an authenticated user with no `pending` contract
- When the service initializes
- Then exactly one contracts fetch runs (the login check) and no polling follows

#### Scenario: Response skipped under a live resync does not end the poll
- Given polling is running and a live-event resync for the same decision is in flight
- When a poll response with no pending contract lands while that resync is still reconciling
- Then the response is skipped and polling continues; the next tick or the resync's failure re-arm handles the decision

#### Scenario: Failed poll tick does not kill the pipeline
- Given an authenticated user with X `pending`
- When a poll tick's contracts fetch fails, and a later tick (tab restored) returns X `approved`
- Then the failed tick shows no toast and persists nothing, and the later tick toasts X and persists it

_Provenance:_ ISTL-7388 · `closer-program-notification.service.spec.ts` · unit («Failed poll tick does not kill the pipeline») · review only for the 30s cadence scenarios (a second tick cannot be driven without fake timers)

### Requirement: Polling gated on tab visibility
The app SHALL poll only while the tab is visible, and SHALL run an immediate check when a hidden tab
becomes visible again.

#### Scenario: Tab hidden
- Given polling is running for a `pending` contract
- When the tab becomes hidden
- Then no further contracts request is made while it stays hidden

#### Scenario: Tab restored
- Given the tab was hidden while a contract was `pending`
- When the tab becomes visible again
- Then a contracts fetch runs immediately and the 30s cadence resumes

_Provenance:_ ISTL-7388 · review only · `visibilitychange` seam, not runtime-proven

### Requirement: Duplicate toast collapsed
The app SHALL suppress an identical toast message raised within 5 seconds of the previous one, so a
live socket event and a poll tick carrying the same decision are shown to the user once.

#### Scenario: Live event and poll tick race
- Given a live socket event has just shown the approval toast
- When a poll tick resolves the same decision within 5 seconds
- Then no second snackbar opens

#### Scenario: Dedupe state cleared on teardown
- Given a toast was shown
- When the service is destroyed (logout)
- Then the remembered last-toast is cleared, so a later session is never silently suppressed

_Provenance:_ ISTL-7388 · review only
