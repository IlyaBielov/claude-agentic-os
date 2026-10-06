# Capability: Next purchase banner
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

Seeded from ISTL-7383 (banner, 3 surfaces) with the ISTL-7392 delta applied on top (external-feed
seam, sub-line removal, checkout receipt). Certify was user-skipped on both tickets, so **no unit
spec files exist** — every requirement below is `verify`-routed and its proof is the Phase-5 runtime
evidence in each ticket's `verify.md`.

## Requirements

### Requirement: Banner fetch and eligibility gate
The banner SHALL request `GET /coupons/next_purchase` on load only when self-fetching (no `promo`
input bound) and only for an authenticated user — on the leads list, only on a host that opts in via
`showNextPurchaseBanner` and is not a guest funnel; when the `promo` input is bound it SHALL never
issue any request; and it SHALL render nothing (no placeholder, no skeleton) in every other case.

#### Scenario: Authenticated user on the leads page
- Given an authenticated user and a host with `showNextPurchaseBanner: true`
- When the banner initializes
- Then exactly one `GET /coupons/next_purchase` request is made

#### Scenario: Unauthenticated visitor
- Given no authenticated user (guest on homepage2)
- When the leads list renders
- Then no request is made and the banner element is absent

#### Scenario: Guest-funnel or non-opted-in host
- Given `isGuestFunnel: true` (get-leads) or a host without the flag (bookmarks, leadfeed-frame)
- When the leads list renders
- Then the banner element is absent

#### Scenario: Externally fed instance never requests
- Given the banner is mounted with `[promo]` bound to an available payload
- When it initializes and renders
- Then the banner is visible and `getNextPurchase` is never called

#### Scenario: Externally fed with no promo renders nothing and never requests
- Given `[promo]` bound to `null`
- When the banner initializes
- Then nothing renders and no request is made

_Provenance:_ ISTL-7392 · verify · leads list `/leads` + checkout Order summary (external feed)

### Requirement: Visibility follows availability
The banner SHALL render exactly one visible state when the endpoint returns `available: true`, and
SHALL render nothing on `available: false` regardless of `reason`. A response that is already expired
on arrival (`expires_in_seconds <= 0`) SHALL be treated as unavailable.

#### Scenario: Live coupon
- Given the endpoint returns `available: true` with a coupon payload
- When the response arrives
- Then the banner strip renders with code, countdown, and copy button

#### Scenario: No live coupon
- Given the endpoint returns `available: false` (any `reason`)
- When the response arrives
- Then nothing renders — no placeholder, no empty card, and the empty host is 0px tall

#### Scenario: Boundary response already expired
- Given a response carrying `expires_in_seconds: 0` or less
- When it is applied
- Then the banner is not shown

_Provenance:_ ISTL-7383 · verify · leads list `/leads`

### Requirement: Request failure is silent
The data layer SHALL normalize any failed, timed-out, or errored `next_purchase` request to the
unavailable state, so the banner renders nothing and no error surfaces to the user.

#### Scenario: HTTP error
- Given `GET /coupons/next_purchase` fails (network error / 500)
- When the service observable resolves
- Then it emits `{ available: false, coupon: null }` and the banner element is absent with no
  user-visible error

_Provenance:_ ISTL-7383 · verify · leads list `/leads`

### Requirement: Offer content derivation
The banner SHALL derive its stub from `amount` + `amount_type`, its headline from `amount` +
`amount_type` + `limit`, display `code` verbatim, and show the uses-left pill only when `limit > 1`
and `uses_left` is a real number — as a single content row (stub, headline, uses pill, code chip,
countdown) with no sub-line and no `lead_min_price` disclosure of any kind on any surface.

#### Scenario: Percentage offer stub
- Given `amount: 70, amount_type: 'percentage'`
- When the banner renders
- Then the stub reads "70%" + "OFF"

#### Scenario: Fixed offer stub
- Given `amount: 70, amount_type: 'fixed'`
- When the banner renders
- Then the stub reads "$70" + "OFF"

#### Scenario: Headline, single use
- Given `amount: 70, amount_type: 'percentage', limit: 1`
- When the banner renders
- Then the headline reads exactly "Get 70% off your next lead" — "your next 1 leads" is never produced

#### Scenario: Headline, multiple uses
- Given `amount: 70, amount_type: 'percentage', limit: 3`
- When the banner renders
- Then the headline reads exactly "Get 70% off your next 3 leads"

#### Scenario: Headline, fixed amount
- Given `amount: 70, amount_type: 'fixed', limit: 1`
- When the banner renders
- Then the headline reads exactly "Get $70 off your next lead"

#### Scenario: Headline does not decrement as uses are spent
- Given `limit: 3, uses_left: 2`
- When the banner renders
- Then the headline still names 3 and only the pill reports "2 of 3 uses left"

#### Scenario: Code verbatim
- Given `code: 'NEXT70-A7K2F'`
- When the banner renders
- Then the chip text is exactly `NEXT70-A7K2F` — hyphen kept, no case/space/truncation changes

#### Scenario: Uses-left pill gating
- Given `limit: 1` · Then no pill renders
- Given `limit: 3, uses_left: 2` · Then the pill renders "2 of 3 uses left", positioned before the chip

#### Scenario: Expiry tooltip
- Given `date_expiration` epoch-ms
- When the banner renders
- Then the countdown's tooltip text is the absolute local time derived from `date_expiration`

#### Scenario: No sub-line or fine print for any payload
- Given a payload with `lead_min_price: 29` (the real stl-dev value) and any `limit`
- When the banner renders
- Then no sub-line node and no "leads from $" text exists anywhere in the component, and no tooltip
  or other disclosure replaces it

#### Scenario: Single row at the unchanged height
- Given the single-row banner on all three surfaces at desktop width
- When measured
- Then the banner is 56px tall (min-height-driven) and nothing below it shifted versus the earlier
  two-line version

_Provenance:_ ISTL-7392 · verify · REV 3 mockup + leads list `/leads`

### Requirement: Deadline-recomputing countdown
The countdown SHALL seed a stored deadline from `expires_in_seconds` (never from a device-clock
difference against `date_expiration`), recompute the remaining time against that deadline on every
tick, and render `HH:MM:SS` with an unbounded hour field. Its rail window SHALL be derived without
requiring `date_created` — falling back to `expires_in_seconds` when absent — so both the
`next_purchase` payload and the apply-response `next_purchase_promo` payload render. A `null`
`expires_in_seconds` is the backend's "never expires" encoding and SHALL suppress the countdown and
rail entirely.

#### Scenario: Seeded from expires_in_seconds
- Given a payload where `date_expiration` disagrees with the client clock by hours but
  `expires_in_seconds: 170528`
- When the banner renders
- Then the countdown shows `47:22:08` — driven by `expires_in_seconds`, not the skewed difference

#### Scenario: No day rounding past 24h
- Given 170528 seconds remaining
- When the label computes
- Then it is `47:22:08` — hours keep counting, no days

#### Scenario: Recomputation after throttled ticks
- Given ticks were suppressed for simulated minutes (background-tab throttling)
- When the next tick fires
- Then the label reflects the true remaining time against the stored deadline, not accumulated ticks

#### Scenario: Payload without date_created
- Given a payload omitting `date_created` with `expires_in_seconds: 172800`
- When the banner renders
- Then the countdown shows `48:00:00`, the rail renders full with no NaN/negative width, and every
  other element renders normally

#### Scenario: Never-expiring promo (null expires_in_seconds)
- Given a payload with `date_expiration: null` and therefore `expires_in_seconds: null`
- When the banner renders
- Then the offer, code chip and copy button render normally and no countdown or rail is shown —
  never `NaN:NaN:NaN`, never a negative rail width

_Provenance:_ ISTL-7392 · verify · leads list `/leads` + checkout Order summary

### Requirement: Unlimited-use promo renders without a use count
When the payload reports no personal limit (`limit: null`, `uses_left: null` — the backend's
"unlimited" encoding), the banner SHALL render the singular headline noun and SHALL omit the
uses-left pill, never printing a null or NaN count.

#### Scenario: Null limit
- Given a payload with `limit: null, uses_left: null`
- When the banner renders
- Then the headline reads "Get 70% off your next lead" (never "your next null leads") and no uses
  pill is present

_Provenance:_ ISTL-7392 · verify · leads list `/leads`

### Requirement: Amber final-hours state
The countdown, stub and rail SHALL switch to amber at or below 21600 seconds remaining, as a
**colour-only** change — headline, sizes, weights, layout and layer count are unchanged, and nothing
blinks.

#### Scenario: Threshold boundary
- Given 21601 seconds remaining · Then the state is red (not amber)
- Given exactly 21600 seconds remaining · Then the amber state applies

#### Scenario: Colour-only change
- Given the amber state applies
- When compared against the red state
- Then the stub gradient, clock, label and rail (fill + glow) recolour while box metrics stay
  identical; red and amber never render together

#### Scenario: One headline string only
- Given the amber state applies
- When the headline is read
- Then it is byte-identical to the default-state headline — there is no urgency copy variant anywhere
  in the component

_Provenance:_ ISTL-7383 · verify · leads list `/leads` (measured at 21800s / 21600s)

### Requirement: Zero-crossing removal and single refetch
When the countdown reaches zero the banner SHALL be removed; a self-fetching instance SHALL re-fetch
the endpoint exactly once **per displayed coupon** — a refetch that returns the next live chain step
re-arms one further zero-crossing refetch, while a refetch returning `available: false` (or an
already-expired payload) keeps the banner hidden with no further requests; an externally-fed instance
SHALL remove itself without issuing any request.

#### Scenario: Chain advances at zero-crossing
- Given a self-fetching banner showing a coupon with `expires_in_seconds: 3`
- When 3 ticks elapse and the refetch returns `available: true` with a `promo_type: 'next_purchase_60'`
  payload
- Then the new coupon's numbers render and, when *its* countdown later reaches zero, exactly one more
  `GET /coupons/next_purchase` fires

#### Scenario: Unavailable refetch stays terminal
- Given a zero-crossing refetch returns `{ available: false, coupon: null }`
- When further time elapses
- Then the banner stays hidden and no additional request is ever made (the tick stream has completed)

#### Scenario: Countdown hits zero (externally fed)
- Given `[promo]` bound with `expires_in_seconds: 3`
- When 3 ticks elapse
- Then the banner is removed and no request of any kind is made

_Provenance:_ ISTL-7451 · verify · running app `/leads` banner chain zero-crossing + checkout Order summary (Certify voided — spec files deleted on user instruction)

### Requirement: Copy to clipboard with local confirmation
Clicking copy SHALL place the byte-identical coupon code on the clipboard, flip the button icon to a
check for ~1.8s (resetting, not stacking, on a repeat click), and confirm through the app-wide
snackbar — "Coupon code copied!" on success and "Press Ctrl+C to copy" on failure — never a silent
no-op.

#### Scenario: Successful copy
- Given a rendered banner with `code: 'NEXT70-A7K2F'`
- When the copy button is clicked
- Then the clipboard receives exactly `NEXT70-A7K2F`, the icon shows a check, and the snackbar reads
  "Coupon code copied!"

#### Scenario: Icon reset and repeat click
- Given the check icon is showing
- When ~1.8s elapses · Then the icon reverts to the copy glyph
- When the button is clicked again before that · Then the timer resets and only one confirmation runs

#### Scenario: Copy fails
- Given the clipboard write returns failure
- When the copy button is clicked
- Then the snackbar reads "Press Ctrl+C to copy", telling the user how to copy manually

#### Scenario: Confirmation is never clipped
- Given repeated copy clicks in the running app
- Then the confirmation is the app's own snackbar, which owns its live region and sits outside the
  banner's box — so no ancestor overflow, mask hole, or Intercom launcher can clip or occlude it

_Provenance:_ ISTL-7383 · verify · leads list `/leads` (clipboard read-back + icon stroke-width)

### Requirement: Copy button accessibility
The copy button SHALL be the banner's only focus stop, show a visible focus ring, carry an
`aria-label` naming the code, and the ticking clock SHALL be `aria-live="off"` so the banner is not
re-announced every second. On the checkout surface the always-present host SHALL carry
`role="status"` / `aria-live="polite"` / `aria-atomic="false"`, since that instance appears
mid-interaction. Under `prefers-reduced-motion` no transitions or entry animation run.

#### Scenario: ARIA contract
- Given a rendered banner
- Then the copy button's `aria-label` is "Copy coupon code <code>", it is the only focusable element
  inside the banner, and the countdown block carries `aria-live="off"`

#### Scenario: Checkout host announces the arriving promo
- Given the checkout Order summary
- Then the banner host pre-exists the promo and carries `role="status"`, `aria-live="polite"` and
  `aria-atomic="false"`, so only the arriving content is read — not the whole region on every tick

#### Scenario: Keyboard and motion fidelity
- Given keyboard navigation in the running app
- Then the button shows a visible focus ring (2px outline, 2px offset) and activates on Enter and
  Space; with `prefers-reduced-motion` set, the entry animation and the copy/rail transitions do not run

_Provenance:_ ISTL-7383 · verify · leads list `/leads`; checkout host attributes ISTL-7392

### Requirement: Apply-response promo capture
The lead-checkout coupon store SHALL capture `next_purchase_promo` from every successful
coupon-apply response — on both apply paths — into `nextPurchasePromo`, and SHALL never clear it on a
later apply that carries no promo, on a failed apply, or via the client-side acceptability gate.

#### Scenario: Captured on the rxMethod apply path
- Given `getByCode` resolves 200 with an applied coupon carrying
  `next_purchase_promo: { available: true, code: 'NEXT70-A7K2F', … }`
- When `getCouponByCode('QWERTY')` completes
- Then `nextPurchasePromo()` equals that payload and `coupon()` is the applied trigger coupon

#### Scenario: Captured on the callback apply path
- Given the same 200 response
- When `applyCouponWithCallback('QWERTY', onSuccess)` completes
- Then `nextPurchasePromo()` equals the payload and `onSuccess` was still called

#### Scenario: Non-trigger apply leaves an issued promo intact
- Given `nextPurchasePromo()` already holds a live promo
- When a second apply resolves 200 with `next_purchase_promo: null`
- Then `nextPurchasePromo()` is unchanged — the promo is issued and counting down

#### Scenario: Failed apply leaves the promo intact
- Given `nextPurchasePromo()` holds a live promo
- When a later `getByCode` errors (403/404)
- Then `couponError` is set, `coupon()` is null, and `nextPurchasePromo()` is unchanged

#### Scenario: Capture is independent of the client-side acceptability gate
- Given a 200 response carrying an available `next_purchase_promo` but a coupon `isCouponAcceptable`
  rejects for the current lead
- When the apply handler runs
- Then `coupon()` is null with the acceptability error, yet `nextPurchasePromo()` holds the promo

_Provenance:_ ISTL-7392 · verify · checkout coupon apply (runtime proof NOT REACHED — no purchasable
lead on stl-dev; shipped code, store contract uncertified)

### Requirement: Promo survives trigger-coupon removal
`removeCoupon()` SHALL clear the applied coupon, the coupon code and the price-filter coupon, and
SHALL leave `nextPurchasePromo` intact.

#### Scenario: Remove the trigger after issuance
- Given a captured `nextPurchasePromo` and an applied trigger coupon
- When `removeCoupon()` is called (the live trash control in the Order summary, non-guest only)
- Then `coupon()` and `couponCode()` are null, `priceFilter.coupon` is null, `getLeadPrice` was
  re-invoked, and `nextPurchasePromo()` still holds the promo

_Provenance:_ ISTL-7392 · verify · checkout Order summary (runtime proof NOT REACHED)

### Requirement: Second surface — the order-complete screen
The identical component SHALL render on the order-complete screen directly under the "Your order is
complete" card at full width, with no variant flag, no duplicated markup and no second copy set; it
self-fetches, SHALL observe the coupon the just-completed purchase created, and SHALL never block or
delay the confirmation.

#### Scenario: Renders under the confirmation card
- Given a live coupon and the order-complete screen
- When it renders
- Then the banner is the element directly after the "Your order is complete" card and before the
  21-day refund strip, spanning the full screen width with 24px below it

#### Scenario: One component, no variants
- Given both self-fetching surfaces
- When the rendered markup is compared
- Then it is the same component type with no surface-specific flag, class, or copy

#### Scenario: Sees the coupon its own purchase created
- Given a user completing their first purchase
- When the order-complete screen first renders
- Then the endpoint has been called after the order response and the banner shows the freshly issued
  coupon

#### Scenario: Confirmation is never blocked
- Given the endpoint is slow or failing
- When the order-complete screen renders
- Then the confirmation card, its buttons and the order summary appear and work normally, and no
  error surfaces

#### Scenario: Does not collide with the upsell timer
- Given the order-complete screen with the upsell card present
- Then the coupon's hour countdown is never rendered beside the upsell's minute timer, and the upsell
  keeps its existing position and size

_Provenance:_ ISTL-7383 · verify · order-complete screen (runtime proof NOT REACHED in round 1 —
needs a real purchase)

### Requirement: Third surface — checkout Order-summary receipt
The identical banner component SHALL render inside the Order-summary receipt between the
applied-coupon block and the total/breakdown, fed exclusively by the store's `nextPurchasePromo`
through its `promo` input — issuing no `next_purchase` request on this screen — stacked at the
receipt's column width, without disturbing the receipt's dashed separators or notch idiom, and SHALL
contribute no box (no gap, no padding artefact) when no promo exists.

#### Scenario: Renders from the apply response in the same render
- Given the checkout Order summary and a configured trigger coupon
  (`next_purchase_coupon_trigger_codes` naming it, `next_purchase_coupon_enabled: 'true'`)
- When the user applies that code and it returns 200 with `next_purchase_promo`
- Then the banner appears directly under the "Coupon applied:" block and above "Charged to card
  today:", with zero `GET /coupons/next_purchase` requests recorded for this screen

#### Scenario: Non-trigger apply advertises nothing
- Given a valid coupon whose code is NOT in `next_purchase_coupon_trigger_codes`
- When it is applied successfully
- Then the response carries `next_purchase_promo: null` and no banner renders in the receipt

#### Scenario: Re-applying the trigger returns the existing promo
- Given the account already holds a live `promo_type: 'next_purchase'` coupon
- When the trigger code is applied again
- Then the response carries that existing promo (not `null`) and the banner renders with its original
  deadline — the partial unique index mints no second coupon

#### Scenario: Placement inside the card's rules
- Given the rendered checkout banner
- Then it sits between the coupon block and the total inside the dashed rules with 12px above and
  below, the receipt's separators and side notches are unmoved, and no negative margins exist

#### Scenario: No promo, no footprint
- Given `nextPurchasePromo()` is null
- When the Order summary renders
- Then the banner host produces no visible box and the spacing between the coupon block and the
  total/breakdown is unchanged

_Provenance:_ ISTL-7392 · verify · REV 3 receipt mockup (runtime proof NOT REACHED — no purchasable
lead on stl-dev)

### Requirement: Placement and layout fidelity
On the leads list the banner SHALL render as the first element of the content column above the search
card, edge-aligned with the search and filter cards, 14px above it, and 56px tall on desktop; it
SHALL move nothing else on the page except by its own height.

#### Scenario: Desktop placement
- Given a live coupon on the leads page at desktop width
- Then the banner is the first content-column element above the search card, its left/right edges
  align pixel-for-pixel with the cards below (measured `leftDelta: 0`, `rightDelta: 0` at 1440px),
  its height is exactly 56px, and 14px of rhythm separates it from the search card

#### Scenario: Hidden banner contributes nothing
- Given `available: false`
- Then no root element exists, the host is 0px tall, and the surface keeps its own rhythm — the gap
  lives on the root, not the host

_Provenance:_ ISTL-7383 · verify · leads list `/leads` at 1440px / 900px

### Requirement: Container-query responsive layout
The banner SHALL respond to its own container width, not the viewport: a single row above 620px, two
rows at or below 620px (copy on row one; pill, code chip and countdown sharing row two with the
countdown label inline), type-only shrinks at 430px and 380px, and a full-width code chip row at or
below 330px so the code is never truncated.

#### Scenario: Two-row layout below 620px
- Given a container of 596px
- Then the banner wraps to two rows at 98px total, the title drops to 13.5px, the pill rides beside
  the title and the countdown sits right-aligned on row two

#### Scenario: Narrow type shrink
- Given a container of 356px
- Then the code font drops to 12.5px and the clock to 13px so code and countdown stay paired

#### Scenario: Stacked at the receipt / sidebar width
- Given a container of 260–330px (the Order-summary column)
- Then the code chip takes a full-width row of its own with the code and copy button pushed apart,
  and the code is not truncated

#### Scenario: Height in the narrow band is design-driven, not capped
- Given a container around 356px **with** a uses pill present
- Then the banner may wrap to three rows and exceed 100px (measured 139px) — this is faithful to the
  design's own flex rules and is an accepted deviation from the ticket's "<100px below 620px" clause;
  without a pill it lands near 90px

_Provenance:_ ISTL-7383 · verify · leads list `/leads` at 596/430/380/356px containers

### Requirement: Theming including perforation notches
The banner SHALL render as one dark-ink ticket in both light and dark themes — lifting only its panel
and edge alpha under `body.dark` — and its ticket bites SHALL be genuine mask holes rather than
page-coloured patches, so whatever page background sits behind shows through in either theme. The
2px perforation column SHALL be punched as dashes with both ends forced opaque, so the tear line
renders identically at every banner height.

#### Scenario: Bites read as holes in both themes
- Given the banner in light theme and in dark theme (`body.dark`)
- Then each bite is a mask cut-out on the adjacent background layer and takes the page's own
  lightness — measured light-theme notch colour equals the nearest opaque ancestor's background, so
  the bites genuinely disappear rather than reading as light dots

#### Scenario: Tear line at any height
- Given the 56px desktop banner and the ~90px narrow banner
- Then the 2px perforation renders as the same punched dash pattern with opaque caps at both ends —
  no dash merges into a bite and no transparent tail hangs off the bottom

#### Scenario: Rail glow is contained
- Given the countdown rail
- Then its three-layer neon bloom rises into the dark body only, clipped inside the banner by the
  rail's own overflow, and the amber state swaps the bloom colour without changing the layer count

_Provenance:_ ISTL-7383 · verify · leads list `/leads`, light + `body.dark`; perforation 2px and the
rail glow are user-approved design deviations (2026-07-30)

### Requirement: Backend consistency after redemption
The banner SHALL only advertise a coupon the checkout would accept, and the next leads-page load
after a redemption SHALL reflect the new `uses_left` or hide the banner when exhausted.

#### Scenario: Copied code redeems
- Given the owning user copies the banner code
- When it is entered at checkout
- Then it is accepted; after redemption, the next leads-page load shows updated `uses_left` or no
  banner

_Provenance:_ ISTL-7383 · verify · checkout redemption round-trip (DEFERRED — never proven; the BE
half landed 2026-07-31, the FE round-trip still needs a purchasable lead on stl-dev)

### Requirement: Chain-step-agnostic rendering
The banner SHALL render whichever chain step the endpoint returns purely from the payload fields, with
`promo_type` carried on the typed contract for identification only — no step-specific copy, style, or
branching, and never any inspection of the code prefix.

#### Scenario: NEXT60 payload renders through the same renderer
- Given a payload `{ promo_type: 'next_purchase_60', amount: 60, amount_type: 'percentage', limit: 5,
  uses_left: 5, code: 'NEXT60-AB12C', expires_in_seconds: 360000 }`
- When the banner renders
- Then the stub reads "60%", the headline "Get 60% off your next 5 leads", the chip exactly
  `NEXT60-AB12C`, and the rendered markup is structurally identical to a NEXT70 render (no step-specific
  class or copy variant)

_Provenance:_ ISTL-7451 · verify · running app `/leads` banner with a NEXT60 payload (Certify voided — spec files deleted on user instruction)

### Requirement: Cross-host refresh of the LeadFeed banner
The data layer SHALL expose a shared refresh seam (`CouponsService.requestNextPurchaseRefresh()` /
`nextPurchaseRefresh$`) that every self-fetching banner instance folds into its own fetch pipeline
on a latest-wins basis, and the lead-checkout modal SHALL emit on it when it is DESTROYED — so a
promo minted, spent, or chain-promoted during checkout is reflected without a page reload,
regardless of which host opened the modal or how it was dismissed. An externally-fed instance
(`[promo]` bound) SHALL make no request of any kind, because it never subscribes to the pipeline at
all.

#### Scenario: Checkout modal close refreshes the LeadFeed banner
- Given an authenticated user on the leads list with the banner rendered
- When the lead-checkout modal closes (after a purchase or an apply-then-abandon)
- Then exactly one additional `GET /coupons/next_purchase` is observed and the banner reflects the
  returned state (updated `uses_left`, the promoted NEXT60, or removal)

#### Scenario: A dismissal that never reaches the close handler still refreshes
- Given the lead-checkout modal open over the leads list
- When it is dismissed by ESC (or by a backdrop click where the overlay exposes one) rather than by
  the close control
- Then exactly one additional `GET /coupons/next_purchase` is observed — the trigger is the modal's
  destruction, not its `close()` call

#### Scenario: The refresh reaches the banner from any checkout host
- Given the checkout modal opened from a host other than the leads list itself (`lead-buy-button`,
  `lead-buy-button-old`, `email-lead-modal`)
- When it closes
- Then the rendered LeadFeed banner refreshes exactly as it does for a leads-list-opened modal — no
  host holds a reference to the banner

#### Scenario: Refresh on an externally-fed instance is a no-op
- Given a banner mounted with `[promo]` bound
- When the shared refresh is emitted
- Then that instance makes no request of any kind

#### Scenario: Refresh replaces an exhausted step with the next one
- Given a self-fetching banner rendering a `promo_type: 'next_purchase'` coupon with `uses_left: 1`
- When the shared refresh is emitted and the endpoint returns `available: true` with a `promo_type:
  'next_purchase_60'` payload (60 / percentage / limit 5 / 100h)
- Then the banner renders the NEXT60 content wholesale (stub "60%", headline "…your next 5 leads",
  fresh countdown)

_Provenance:_ ISTL-7451 · verify · running app `/homepage` LeadFeed + lead-checkout modal close and ESC, network capture (Certify voided — spec files deleted on user instruction)
