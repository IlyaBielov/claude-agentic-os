# Capability: Realtime socket
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: The socket connects over websocket first
The app SHALL open its single socket.io connection with `transports: ['websocket', 'polling']` (the order origin/main already used) and `tryAllTransports: true`, keeping the `/api/socket.io` path, the `domain` query and the credentials flag unchanged; engine.io opens the first listed transport, so when websocket is reachable the first request to the socket host is the websocket upgrade and no long-polling handshake precedes it, and every reconnect starts from websocket again.

#### Scenario: Websocket first with polling behind it
- Given the socket factory is provided · When `WebSocketService` is constructed · Then the factory is called once with `transports` equal to `['websocket', 'polling']` in that order, `tryAllTransports: true`, `path: '/api/socket.io'` and `query.domain` set to the environment's socket domain

#### Scenario: Local start opens the socket over websocket only
- Given `ilya-admin` signs in on the ticket's serve · When `/leads` loads and the socket connects · Then the first request to the socket path is the websocket upgrade (`transport=websocket`) and no `transport=polling` request precedes it

_Provenance:_ ISTL-7706 · `web-socket.service.spec.ts` · unit · ISTL-7706 · `UI-LEADFEED-PERF-03` · e2e

### Requirement: A blocked websocket falls back to polling inside the connection attempt
When the websocket transport fails while the connection is opening, engine.io (`tryAllTransports`) SHALL move on to polling within the same attempt, so a network that blocks websocket keeps working. When the websocket instead hangs without an error (a proxy swallowing the upgrade) and the first connection attempt ends with a `timeout` `connect_error` before any `connect`, the service SHALL switch `socket.io.opts.transports` to `['polling']` once; it SHALL NOT reassign transports for any other error, nor after the socket has connected once (a later drop reconnects from websocket again).

#### Scenario: A websocket that times out falls back to polling
- Given the service constructed and no `connect` yet · When `connect_error` fires with `Error('timeout')` · Then `socket.io.opts.transports` is assigned `['polling']` exactly once

#### Scenario: Other errors and later drops keep the transport list
- Given the service constructed · When `connect_error` fires with a non-timeout error, or `connect` fires and then `connect_error` fires with `Error('timeout')` · Then `socket.io.opts.transports` is never reassigned

#### Scenario: Blocked websocket still delivers events
- Given websocket upgrades are blocked (proxy / the test aborting the `transport=websocket` request) · When `ilya-admin` loads the app and an issues event is produced · Then the socket connects over polling and the sidebar issues badge updates

#### Scenario: Aborted websocket keeps the app connected over polling
- Given the test aborts every `transport=websocket` request · When `ilya-admin` loads `/leads` · Then socket.io requests go out with `transport=polling` and succeed, and the page keeps working with no socket console error

_Provenance:_ ISTL-7706 · `web-socket.service.spec.ts` · unit · ISTL-7706 · `UI-LEADFEED-PERF-04` · e2e · ISTL-7706 · verify · running app with websocket aborted (needs an event trigger from a second account; shared data)

### Requirement: Socket listeners detach when their subscription ends
`WebSocketService.listen()` SHALL register one handler per subscription and remove it from the shared socket on unsubscribe, so a page that leaves adds no handlers to the next visit.

#### Scenario: Unsubscribe removes the handler
- Given a subscription to `listen('issues/new')` · When it is unsubscribed · Then `socket.off('issues/new', handler)` is called with the same handler and a later `issues/new` event reaches no subscriber

_Provenance:_ ISTL-7706 · `web-socket.service.spec.ts` · unit

### Requirement: The My Tickets page holds one set of socket listeners per visit
The `/issues` page SHALL subscribe once to `issues/new`, `issues/read`, `issue_messages/new`, `issue_messages/read` for users with `issues_list`, run exactly one silent refetch per event with the current filters, and release the listeners when the page is destroyed, so repeated visits never multiply the refetches.

#### Scenario: One silent refetch per event
- Given `/issues` rendered for a user with `issues_list` and Status = New applied · When one `issue_messages/new` event arrives · Then `IssuesService.getAll` is called exactly one more time, carrying `status=new`

#### Scenario: Leaving the page releases the listeners
- Given the page rendered and then destroyed · When any of the four events arrives · Then no further `IssuesService.getAll` call is made

#### Scenario: No listeners without issues_list
- Given `/issues` rendered for a user without `issues_list` · When the page initialises · Then `listen()` is not called for any issue event

#### Scenario: Three visits, one refetch per event
- Given `ilya-admin` enters `/issues` three times (via another route in between) · When an issue event is produced by a second account · Then exactly one `/issues/all` request fires and the sidebar issues badge updates

_Provenance:_ ISTL-7706 · `issues.component.spec.ts` · unit · ISTL-7706 · verify · running app `/issues` ×3 as admin + a second account producing an issue event

### Requirement: The header chat badge tracks socket updates and releases its listeners
The header messenger badge SHALL, for users with `chats_managing`, show the unviewed-chat count from the initial REST read and then from every `chats/unviewed` / `chats/viewed` socket event, hide at zero, and on destroy detach both socket listeners and leave the unviewed room; without the credential it SHALL render nothing and subscribe to nothing.

#### Scenario: Badge shows the initial count
- Given a user with `chats_managing` and `getUnviewedMessages` answering `{ unviewed: 2 }` · When the component renders · Then `chats/subscribeUnviewed` is emitted with the user's token and the badge reads `2`

#### Scenario: Socket events drive the badge
- Given the rendered badge at `2` · When `chats/unviewed` emits `5` · Then the badge reads `5` · And when `chats/viewed` emits `0` · Then no badge element is rendered

#### Scenario: Destroy releases the chat listeners
- Given the rendered component · When it is destroyed · Then `chats/unsubscribeUnviewed` is emitted with the token, both `listen()` subscriptions are closed, and a later `chats/unviewed` emission is not observed by anyone

#### Scenario: No credential, no subscription
- Given a user without `chats_managing` · When the component renders · Then no messenger link exists, `getUnviewedMessages` is not called, nothing is emitted and `listen()` is never called

_Provenance:_ ISTL-7706 · `header-messenger.component.spec.ts` · unit
