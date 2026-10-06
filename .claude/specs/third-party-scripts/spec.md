# Capability: Third-Party Scripts
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Script loader inserts each URL once
The ScriptLoaderService SHALL insert at most one `<script>` per URL, resolve when it loads, reject when it errors, and forget a failed URL so the next call can retry.

#### Scenario: First load appends one script and resolves on load
- Given no script for `https://example.test/a.js` is in the document
- When `load('https://example.test/a.js')` is called and the inserted tag fires `load`
- Then exactly one `script[src="https://example.test/a.js"]` exists in `document.head` with `async` set, and the promise resolves

#### Scenario: Repeated load returns the cached promise without a second tag
- Given `load(url)` was called once (pending or resolved)
- When `load(url)` is called again
- Then the same Promise instance is returned and the document still holds exactly one tag for that URL

#### Scenario: Failed load rejects and clears the cache so the next call retries
- Given `load(url)` is pending
- When the tag fires `error`
- Then the promise rejects, and a subsequent `load(url)` inserts a NEW tag and returns a different promise

#### Scenario: Attributes are applied to the inserted tag
- Given `load(url, { crossorigin: 'anonymous' })`
- When the tag is inserted
- Then it carries `crossorigin="anonymous"`

_Provenance:_ ISTL-7698 · `script-loader.service.spec.ts` · unit

### Requirement: Dead Google platform.js is gone
The served page SHALL NOT load `apis.google.com/js/platform.js` on any route and SHALL expose no `gapi` global.

#### Scenario: No request to apis.google.com and no gapi global on leads and auth
- Given a logged-in wholesaler on `/leads`, and separately a guest on `/auth/login`
- When the page has settled (≥5 s)
- Then no request to `apis.google.com` was made and `window.gapi` is `undefined`

_Provenance:_ ISTL-7698 · verify · running app /leads, /auth/login network capture

### Requirement: Google One Tap loads GSI on demand
The One Tap component SHALL load `accounts.google.com/gsi/client` itself and SHALL call `google.accounts.id.initialize`/`prompt` only after that load resolves; no other route SHALL request GSI.

#### Scenario: Initialize and prompt run only after GSI resolves
- Given a fake ScriptLoaderService whose `load` resolves and a fake `google.accounts.id`
- When the component initializes
- Then `load` was called with `https://accounts.google.com/gsi/client` before `initialize`, `initialize` received `client_id` = `ApiService.GOOGLE_CLIENT_ID` and `auto_select: false`, and `prompt` was called once

#### Scenario: GSI load failure leaves One Tap silent without throwing
- Given `load` rejects
- When the component initializes
- Then neither `initialize` nor `prompt` is called and no error escapes

#### Scenario: Guest homepage requests GSI exactly once while leads and auth never do
- Given a guest on `/` (→ `/homepage`)
- When the page settles
- Then exactly one request to `accounts.google.com/gsi/client` occurred; and on `/leads` (logged in) and `/auth/login` (guest) zero such requests occurred

#### Scenario: One Tap prompt and Google OAuth login still work
- Given a real browser session
- When a guest opens the homepage and, separately, clicks "Continue with Google" on `/auth/login`
- Then the One Tap prompt is attempted (GSI_LOGGER / FedCM activity or the prompt UI) and the OAuth redirect completes a login

_Provenance:_ ISTL-7698 · `auth-google-one-tap.component.spec.ts` · unit · verify · running app /, /leads, /auth/login

### Requirement: Calendly widget loads on demand per consumer
Each Calendly consumer SHALL load `assets.calendly.com/assets/external/widget.js` through the ScriptLoaderService and initialize its inline widget explicitly inside its own container after the load resolves; no non-consumer route SHALL request Calendly.

#### Scenario: Book-call initializes the widget in its own host with the random link after load
- Given `HelpersService.getRandomBookLink()` returns `https://calendly.com/d/cryq-gm6-7cp/…` and `load` resolves
- When `/book-call` renders
- Then `Calendly.initInlineWidget` is called once with `{ url: that link, parentElement: the component's own host div }` and no `script` element is appended inside the component

#### Scenario: Book-call renders the widget again on a second visit
- Given a logged-in wholesaler who opened `/book-call` once (iframe `calendly.com/d/cryq-gm6-7cp/…` present)
- When they navigate to `/leads` and back to `/book-call`
- Then exactly one Calendly iframe is present again and `assets.calendly.com/…/widget.js` was requested only once in the session

#### Scenario: Signup step initializes inside its host after load and never twice
- Given register data with name, surname, email and a rendered `#calendlyHost`
- When the effect fires and `load` resolves, and the store's `registerData` changes again before/after
- Then `initInlineWidget` is called exactly once with `parentElement` = the host element (never `document.body`), and `isCalendlyLoaded()` is `true`

#### Scenario: Pause-modal steps flag calendlyError when the script fails and initialize when it loads
- Given want-to-cancel on the `calendly` step (after `onContinue`) and call-with-expert after view init
- When `load` rejects
- Then `calendlyError()` is `true` and `initInlineWidget` is not called
- When `load` resolves and `window.Calendly` exists
- Then `calendlyError()` is `false` and `initInlineWidget` is called with `parentElement` = `#calendly-want-to-cancel-widget` / `#calendly-call-with-expert-widget` and the non-production URL `https://calendly.com/maystrenkoworkmail/30min`

#### Scenario: Leads after login makes no Calendly request
- Given a logged-in wholesaler on `/leads`
- When the page settles
- Then no request to `assets.calendly.com` or `calendly.com` occurred and `window.Calendly` is `undefined`

#### Scenario: Signup Calendly step and pause-modal widgets render for a real user
- Given a fresh signup reaching the demo-booking step, and a subscriber opening `/subscription` → pause → want-to-cancel → continue, and call-with-expert
- When each step renders
- Then a Calendly inline iframe appears inside the step's container and `calendlyError` UI is not shown

_Provenance:_ ISTL-7698 · `book-call.component.spec.ts`, `signup-calendly.component.spec.ts`, `want-to-cancel.component.spec.ts`, `call-with-expert.component.spec.ts` · unit · verify · running app /book-call, /leads, signup demo step, /subscription pause modal

### Requirement: Dealspeed tracker loads only on dealspeed.co pages that use it
The dealspeed tracker (`mm-uxrv.com/js/mm_abf514c0-…js`) SHALL be requested only when the document hostname is exactly `dealspeed.co` and only by the homepage and get-leads pages, through the ScriptLoaderService; `index.html` SHALL NOT inject it.

#### Scenario: dealspeed.co host requests the tracker once via the loader
- Given a DOCUMENT whose `location.hostname` is `dealspeed.co`
- When `DealspeedTrackerService.load()` is called twice
- Then `ScriptLoaderService.load` was called with the mm-uxrv URL (the loader's own cache makes the second call a no-op) and the returned promise resolves even if the loader rejects

#### Scenario: Other hosts never request the tracker
- Given `location.hostname` is `app.ispeedtolead.com` (and separately `localhost`)
- When `load()` is called
- Then `ScriptLoaderService.load` is never called and the promise resolves

#### Scenario: Localhost guest homepage and get-leads make no mm-uxrv request
- Given a guest on `http://localhost:<port>/` and on `/get-leads`
- When each page settles
- Then no request to `mm-uxrv.com` occurred and `/leads` after login has none either

#### Scenario: dealspeed.co homepage fires exactly one tracker request
- Given the deployed app opened at `https://dealspeed.co/`
- When the homepage settles
- Then exactly one request for `mm_abf514c0-ffe9-4f6a-a447-e16121c46202-64225019.js` occurred

_Provenance:_ ISTL-7698 · `dealspeed-tracker.service.spec.ts` · unit · verify · running app /, /get-leads; https://dealspeed.co/ after deploy

### Requirement: Facebook SDK is loaded and initialized only by facebook-connect
The facebook-connect component SHALL load `connect.facebook.net/en_US/sdk.js` on demand, call `FB.init` once per page with `{ appId: '890348135694563', version: 'v21.0', xfbml: false, autoLogAppEvents: false }`, parse XFBML inside its own host, subscribe to `messenger_checkbox`, and SHALL never reference `FB` when the SDK is absent.

#### Scenario: First mount loads the SDK, inits once with the pinned payload, parses the host and subscribes
- Given no `FB` global and a fake loader that defines a fake `FB` when `load` resolves
- When the component initializes
- Then `load` was called with `https://connect.facebook.net/en_US/sdk.js` and `{ crossorigin: 'anonymous' }`, `FB.init` was called exactly once with exactly `{ appId: '890348135694563', version: 'v21.0', xfbml: false, autoLogAppEvents: false }`, `FB.XFBML.parse` received the component's host element, and `FB.Event.subscribe('messenger_checkbox', fn)` was called once

#### Scenario: Re-mount after a previous init skips init but parses and subscribes
- Given a previous mount already initialised the SDK
- When it initializes
- Then `FB.init` is NOT called, `FB.XFBML.parse(host)` and `FB.Event.subscribe` are

#### Scenario: Checked checkbox saves fb_user_ref and disconnect clears it
- Given the subscribed handler and a user `_id` `u1`
- When the handler receives `{ event: 'checkbox', state: 'checked', user_ref: 'ref-1' }`
- Then `UsersService.update([{ key: 'fb_user_ref', value: 'ref-1' }], 'u1')` is called and `UserStore.setUser` receives the response
- When `disconnect()` is called
- Then `update([{ key: 'fb_user_ref', value: null }], 'u1')` is called and `loading()` returns to `false`; an `unchecked` state calls nothing

#### Scenario: Destroy before the SDK arrives neither throws nor subscribes; destroy after unsubscribes the same handler
- Given `load` is still pending and no `FB` global
- When the component is destroyed and the load later resolves
- Then no error is thrown, `FB.Event.subscribe` is never called
- Given a mounted component after a resolved load
- When destroyed
- Then `FB.Event.unsubscribe('messenger_checkbox', sameHandler)` is called once

#### Scenario: Leads makes no request to the Facebook SDK
- Given a logged-in wholesaler on `/leads`
- When the page settles (12 s)
- Then no request whose path is `/en_US/sdk.js` occurred and `window.FB` is `undefined` (the Pixel's `fbevents.js` at ~10 s is allowed and expected)

#### Scenario: Profile account loads the SDK, renders the Messenger checkbox and keeps the console clean
- Given a logged-in wholesaler
- When `/profile/account` settles
- Then `connect.facebook.net/en_US/sdk.js` was requested, `div.fb-messenger-checkbox` is in the DOM, `window.FB` is an object, and no console error contains `FB is not defined`

#### Scenario: Messenger checkbox click persists fb_user_ref and disconnect works on an allowed domain
- Given the app on a domain allow-listed in the FB app (dev/prod), logged in as a test account
- When the Messenger checkbox renders and is checked
- Then `users.fb_user_ref` is saved for that user and the "Problems connecting…" button appears and clears it on click

_Provenance:_ ISTL-7698 · `facebook-connect.component.spec.ts` · unit · verify · running app /leads, /profile/account

### Requirement: Marker clusterer ships from npm inside the lazy properties chunk
The properties map modules SHALL provide the `markerClusterer` global from the npm package `@googlemaps/markerclusterer` when their lazy injector is created, `index.html` SHALL NOT load it from unpkg, and the package SHALL appear only in lazy chunks.

#### Scenario: Lazy properties injector installs window.markerClusterer from the package
- Given a TestBed configured with `provideMarkerClustererGlobal()` and a DOCUMENT fake whose `defaultView` is an empty object
- When the environment injector initializes
- Then `defaultView.markerClusterer.MarkerClusterer` is the package's `MarkerClusterer` class and `defaultOnClusterClickHandler` is a function

#### Scenario: Map pages expose the clusterer without unpkg while leads has neither
- Given a logged-in wholesaler on `/deal-speed/properties` and on `/deal-speed/buyers`
- When each page settles
- Then no request to `unpkg.com` occurred, `typeof window.markerClusterer?.MarkerClusterer === 'function'`, and no console error contains `MarkerClusterer class not found`; on `/leads` no `unpkg.com` request and `window.markerClusterer` is `undefined`

#### Scenario: Clusters render and expand on zoom
- Given the map pages on a host the Maps key allows
- When markers load and the user zooms in on a cluster
- Then cluster bubbles render and split into markers

#### Scenario: Stats-json keeps markerclusterer out of the initial bundle
- Given a production build with stats
- When chunk membership of `node_modules/@googlemaps/markerclusterer` is read
- Then it appears only in non-initial chunks and the initial total is not larger than the baseline

_Provenance:_ ISTL-7698 · `marker-clusterer-global.provider.spec.ts` · unit · verify · running app /deal-speed/properties, /deal-speed/buyers, /leads; build stats

### Requirement: index.html carries no dead third-party blocks
The served `index.html` SHALL contain none of the removed scripts or commented blocks, while the remaining trackers keep their baseline timing.

#### Scenario: Removed markers are absent from the served document
- Given `GET /` of the running app
- When the HTML is searched
- Then there is no `platform.js`, `useproof.com`, `natively`, `v14.0`, `hs-script-loader`, `maps/api/js?key=` comment, `gsi/client`, `assets.calendly.com`, `mm-uxrv.com`, `unpkg.com`, `connect.facebook.net/en_US/sdk.js`, or `gtag/js?id=AW-848586815` string

#### Scenario: Remaining trackers keep their baseline timing and gtag is gone
- Given every route captured before and after the change
- When the request timelines are compared
- Then no request to `googletagmanager.com/gtag/js?id=AW-848586815` is made on any route, `window.dataLayer` is an array from page start, `gtm.js` still loads only after the first interaction, and `fbevents.js`/`signals/config` still start at ≈10.2–10.7 s

_Provenance:_ ISTL-7698 · verify · served index.html; per-route network timeline before/after
