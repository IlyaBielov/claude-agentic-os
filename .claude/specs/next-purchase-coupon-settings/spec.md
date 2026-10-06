# Capability: Next purchase coupon settings
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

The admin-side configuration panel behind the `next-purchase-banner` promo. Certify was
user-skipped on both contributing tickets, so no unit spec files exist — every requirement is
`verify`-routed against the running Settings → LeadFeed page.

## Requirements

### Requirement: The LeadFeed settings SHALL expose the next-purchase coupon configuration
The admin Settings → LeadFeed page SHALL carry a "Next purchase coupon" section holding an Enabled
toggle plus seven configuration slugs — trigger codes, code prefix, discount, discount type, TTL
hours, limit per user and lead min price — and SHALL collapse everything but the toggle when
`next_purchase_coupon_enabled` is off.

#### Scenario: The panel exposes all eight controls
- Given an admin on Settings → LeadFeed
- When the "Next purchase coupon" section is expanded with the feature enabled
- Then the Enabled toggle, "Trigger coupon codes", "Coupon code prefix", "Coupon discount", "Coupon
  discount type", "Coupon TTL hours", "Coupon limit per user" and "Coupon lead min price" all render,
  each with its default documented in a hint

#### Scenario: Turning the feature off collapses the block
- Given the panel is expanded
- When the admin turns `next_purchase_coupon_enabled` off
- Then all seven fields are removed and only the toggle and its note remain

#### Scenario: The toggle gates issuance, not redemption
- Given coupons already issued to users
- When the admin reads the toggle's note
- Then it states that turning it off stops new issuance while coupons already issued stay redeemable

_Provenance:_ ISTL-7383 · verify · Settings → LeadFeed → Next purchase coupon

### Requirement: The admin SHALL choose which coupon codes trigger the next-purchase promo
The panel SHALL carry a full-width "Trigger coupon codes" input as the first field under the Enabled
note, loading and persisting the `next_purchase_coupon_trigger_codes` slug through the page's generic
save path — queued as an edit when the slug exists on the server and as an add when it does not.

#### Scenario: The trigger-codes field is the first field in the expanded panel
- Given an admin is on Settings → LeadFeed → "Next purchase coupon" with the feature enabled
- When the panel renders
- Then a full-width "Trigger coupon codes" input appears directly under the Enabled note and above
  "Coupon code prefix", with the hint "Comma-separated coupon codes, matched case-insensitively.
  Applying one of them at checkout issues the coupon. Empty means it is never issued. Example: FIRST90."

#### Scenario: The field hides with the rest of the block when the feature is off
- Given the panel is open
- When the admin turns `next_purchase_coupon_enabled` off
- Then the trigger-codes input is removed along with the other six fields

#### Scenario: An existing value loads into the field
- Given the settings response contains
  `{ slug: 'next_purchase_coupon_trigger_codes', value: 'FIRST90' }`
- When the settings page finishes loading
- Then the trigger-codes input shows `FIRST90`

#### Scenario: Editing the field queues the slug for save
- Given the field currently holds `DieAnt2`
- When the admin types `FIRST90` and the debounce elapses
- Then the queued payload carries an entry for `next_purchase_coupon_trigger_codes` with the new
  value, saved through the `method: 'edit'` path against the same document `_id`

#### Scenario: A slug absent from the server is queued as an add, not an edit
- Given the settings response has no `next_purchase_coupon_trigger_codes` document
- When the admin fills the field
- Then the queued entry is `{ method: 'add', slug: 'next_purchase_coupon_trigger_codes', _id: null }`

#### Scenario: The setting is private
- Given the persisted `next_purchase_coupon_trigger_codes` document
- Then it carries `public: false` and never reaches the anonymous settings response

_Provenance:_ ISTL-7392 · verify · Settings → LeadFeed → Next purchase coupon (persistence confirmed
by read-back on stl-dev)

### Requirement: The trigger-codes field SHALL accept every code shape the backend honours
The control SHALL accept a single code, a comma-separated list with arbitrary surrounding spaces, and
an empty value (meaning the promo is never issued), and SHALL reject anything else with a readable
`pattern` error that blocks the save through the existing invalid-form guard.

#### Scenario: A single mixed-case code is valid
- Given the trigger-codes field
- When the admin enters `DieAnt2`
- Then the control is valid and no `pattern` error shows

#### Scenario: A comma-separated list with spaces is valid
- When the admin enters `FIRST90, DieAnt2 , QWERTY`
- Then the control is valid

#### Scenario: An empty value is valid and means the promo is never issued
- When the admin clears the field
- Then the control is valid, the form can be saved, and the fail-safe posture is preserved

#### Scenario: Junk input is rejected with a readable error
- When the admin enters `FIRST90;;`
- Then the control is invalid with a `pattern` error, the field shows "Use letters, digits, - or _,
  separated by commas", and the save is blocked by the existing invalid-form guard

_Provenance:_ ISTL-7392 · verify · Settings → LeadFeed (pattern exercised over 19 cases)

### Requirement: Setting the trigger code SHALL make the promo issue on apply
With the feature enabled, applying a coupon whose code is listed in
`next_purchase_coupon_trigger_codes` at checkout SHALL make the apply response carry a non-null
`next_purchase_promo`, which the checkout receipt banner renders — no redeploy or restart required,
since the backend reads the setting per call.

#### Scenario: Saving FIRST90 makes an applied FIRST90 issue the NEXT70 promo
- Given the admin saves `FIRST90` into the trigger-codes field and `next_purchase_coupon_enabled` is on
- When a user applies `FIRST90` at checkout
- Then the apply response carries a non-null `next_purchase_promo` and the promo banner renders in the
  Order summary column

_Provenance:_ ISTL-7392 · verify · checkout coupon apply (NOT REACHED — needs a purchasable lead on
stl-dev; the backend half is covered by its own integration test)

### Requirement: The LeadFeed settings SHALL expose the NEXT60 coupon configuration
The admin Settings → LeadFeed page SHALL carry a "Next purchase NEXT60 coupon" panel directly below
the existing "Next purchase coupon" panel, holding an Enabled toggle plus eight fields — trigger
codes, code prefix, discount, discount type, TTL hours, limit per user, lead min price and chain
start — each bound to its `next_purchase_coupon_60_*` slug so the page's generic save path persists
it (edit when the slug exists on the server, add when it does not), and SHALL collapse everything
but the toggle and its note — the chain-start block included — when
`next_purchase_coupon_60_enabled` is off.

#### Scenario: All eleven new controls are registered with NEXT70-parity validators
- Given the settings form
- When the controls are inspected
- Then all nine `next_purchase_coupon_60_*` and both `coupon_issuance_webhook_*` controls exist,
  with `min(1)` on discount/TTL/usage-limit, `min(29)` on lead min price, the NEXT70 charset pattern
  on trigger codes, the `^[A-Z0-9]{2,12}$` pattern on prefix, and digits-only on chain start

#### Scenario: Lead min price below the platform floor is rejected
- Given the NEXT60 lead-min-price control
- When the admin enters `28`
- Then the control is invalid (`min`) and the save is blocked by the existing invalid-form guard;
  `29` is valid

#### Scenario: Turning the feature off collapses the block
- Given the NEXT60 panel is expanded with the toggle on
- When the admin turns `next_purchase_coupon_60_enabled` off
- Then the eight fields are removed from the DOM and only the toggle and its note remain

#### Scenario: Panel placement and structural parity with the NEXT70 sibling
- Given Settings → LeadFeed
- When the accordion renders
- Then a parent panel "Next purchase promo" holds, in order, "Next purchase coupon", "Next purchase
  NEXT60 coupon" and "Coupon issuance webhook" as nested panels (the same nesting the "AI
  Integration" panel already uses), and the NEXT60 panel keeps identical panel metrics, row grid and
  field styling as its NEXT70 sibling

_Provenance:_ ISTL-7451 · verify · running app Settings → Main → LeadFeed → Next purchase promo (Certify voided — spec files deleted on user instruction)

### Requirement: The NEXT60 trigger-codes hint SHALL state the inverted empty semantics
The NEXT60 trigger-codes field SHALL carry a hint explicitly stating that an empty value means **any**
NEXT70 promotes to NEXT60 and that filling it only narrows which NEXT70 codes may promote — the opposite
of the NEXT70 section, where empty disables issuance.

#### Scenario: The inverted-semantics hint is visible
- Given the NEXT60 panel expanded
- When the trigger-codes field renders
- Then its hint states that empty = "any NEXT70 promotes", distinguishing it from the section above

_Provenance:_ ISTL-7451 · verify · running app Settings → LeadFeed, NEXT60 trigger-codes hint (Certify voided — spec files deleted on user instruction)

### Requirement: Chain start SHALL be picked from a calendar and transported as epoch-ms
The chain-start (`next_purchase_coupon_60_start_ts`) field SHALL be chosen from a calendar (never typed by
hand), rendering the stored instant as a human-readable date and transporting it as an epoch-milliseconds
**string** set to the START of the chosen day; a value the calendar cannot represent — `""`, `"0"`, or one
outside a plausible window — SHALL surface a fail-closed note stating that no NEXT60 is issued, never a
1970 date and never `NaN`; and any change SHALL require a plain-language confirmation explaining the
forward/backward consequences before it can be queued for save, declining SHALL restore the previous
value. The preview line appears ONLY for the states the calendar itself cannot express, and the whole
chain-start block is hidden while the feature is toggled off.

#### Scenario: Valid epoch renders a human preview
- Given the chain-start control holds `1755777600000`
- When the preview derives
- Then it shows the formatted local date-time for that instant

#### Scenario: Zero and empty render the fail-closed preview
- Given the control holds `"0"` (or `""`)
- When the preview derives
- Then it reads that no NEXT60 is issued — never a 1970 date, never "NaN"

#### Scenario: Declining the confirmation reverts the value
- Given the field held `1755777600000` and the admin changes it to `1755000000000`
- When the confirmation dialog is declined
- Then the control is restored to `1755777600000` and marked pristine, so the generic save queue never
  receives the change

#### Scenario: Accepting the confirmation keeps the new value
- Given the same change
- When the confirmation is accepted
- Then the control keeps the new value (dirty) and flows to the generic save path unchanged, as a string

_Provenance:_ ISTL-7451 · verify · running app Settings → LeadFeed, NEXT60 chain-start calendar + confirmation dialog (Certify voided — spec files deleted on user instruction)

### Requirement: Coupon issuance webhook settings SHALL sit under the promo parent with an https-only URL
The "Next purchase promo" parent SHALL carry a nested "Coupon issuance webhook" panel holding an
Enabled toggle (`coupon_issuance_webhook_enabled`) and a URL field (`coupon_issuance_webhook_url`)
reusing the shared url-input, whose validator SHALL accept only `https://` URLs (empty allowed —
webhook silent), never plain `http`. The URL field and its hint SHALL be removed from the DOM while
the toggle is off, leaving only the toggle — the same collapse behaviour as the NEXT60 panel. The
generic LeadFeed "Webhooks" panel keeps the unrelated "Thank you webhook URL" and no longer carries
any coupon field.

#### Scenario: https URL is valid, http is rejected, empty is allowed
- Given the webhook URL control
- When the admin enters `https://esp.example.com/hooks/coupon`
- Then it is valid
- When the admin enters `http://esp.example.com/hooks/coupon`
- Then it is invalid and the save is blocked
- When the field is cleared
- Then it is valid

#### Scenario: The webhook panel renders inside the promo parent
- Given Settings → LeadFeed
- When "Next purchase promo" is expanded
- Then a "Coupon issuance webhook" panel renders below the NEXT60 panel, using the same url-input
  component, and the generic "Webhooks" panel contains only "Thank you webhook URL"

#### Scenario: Turning the webhook off collapses its URL
- Given the "Coupon issuance webhook" panel expanded with the toggle on
- When the admin turns `coupon_issuance_webhook_enabled` off
- Then the hint and the URL field are removed from the DOM and only the toggle remains

#### Scenario: The panel header is the only issuance-webhook label
- Given the "Coupon issuance webhook" panel
- When it renders
- Then the heading reads exactly "Coupon issuance webhook" — the earlier in-body "Coupon issuance
  webhook (NEXT70 + NEXT60)" title is gone, since the hook is no longer next-purchase-specific
  (ISTL-7462)

_Provenance:_ ISTL-7451 · verify · running app Settings → Main → LeadFeed → Next purchase promo (Certify voided — spec files deleted on user instruction)
