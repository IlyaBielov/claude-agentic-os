# Capability: AutoMatch Signup
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Existing-account error shown at the Password field
The AutoMatch signup registration step SHALL, when the entered email belongs to an existing account and the automatic login attempt with the entered password fails (wrong password, social-only account, or lockout), show the Password field in an error state (red border, pink fill) and show the message "You already have an account with this email, but that password doesn’t match." directly under that field. The password control SHALL remain valid, so a repeat submit still re-issues the request.

#### Scenario: Wrong-password failure marks the Password field
- Given the registration form was submitted and the store flags the email as belonging to an existing account
- When the component reflects that state
- Then the field renders in the error state and the verbatim message renders under it, while the password control itself stays valid (no injected validation error)

#### Scenario: Error-state visuals match the design
- Given the existing-account error state on the running registration step
- When compared against mockup `31869_image-20260729-091905.png`
- Then the field shows the red border and pink fill, the message and "Reset password" link sit grouped under the field, the field keeps its normal 38px height, and the message is announced (`role="alert"`)

_Provenance:_ ISTL-7250 · verify · mockup `31869_image-20260729-091905.png` (Certify skipped — no unit spec)

### Requirement: Existing-password placeholder
The Password field SHALL swap its placeholder to "Enter your existing password" while the existing-account error state is active, and restore "At least 8 characters" otherwise.

#### Scenario: Placeholder swaps with the error state
- Given the existing-account error state is active
- When the placeholder computed is read
- Then it returns "Enter your existing password"; and after the state clears it returns "At least 8 characters"

_Provenance:_ ISTL-7250 · verify · running app (Certify skipped — no unit spec)

### Requirement: Step-error bars do not report the existing-account error
No step-error surface — neither the registration step's own footer line nor the mobile summary-preview bar — SHALL render the existing-account error or any "Log in" CTA. Error reporting for every other step error is preserved, on every step and at every viewport.

#### Scenario: Both error surfaces suppressed for the existing-account case
- Given the store holds `currentStepErrorMessage: "User already exists"` with the existing-account flag set on the registration step
- When the step renders at desktop and at ≤767px
- Then no footer error paragraph, no mobile summary-preview error bar, and no "Log in" button are in the DOM

#### Scenario: Other errors on the registration step still report
- Given the existing-account error state is active and the user then submits with invalid card details
- When the step re-validates
- Then the existing-account state is retired and the footer (and mobile bar) show "Please enter valid card details."

#### Scenario: A stale flag never blanks another step's error
- Given the existing-account error state was raised, then the user goes Back to an earlier step
- When that step sets its own step error
- Then that error still renders (the suppression is scoped to the registration step)

_Provenance:_ ISTL-7250 · verify · running app, desktop + ≤767px (Certify skipped — no unit spec)

### Requirement: Existing-account error clears on edit or on the next submit
The registration step SHALL clear the existing-account error state — message, CTA, field styling, and the stored step error — as soon as the user edits any form field, and also at the start of every subsequent submit (Stripe's fields live outside the form group, so an edit there raises no `valueChanges`), without resurfacing the stale message anywhere.

#### Scenario: Editing the form resets the error state
- Given the existing-account error state is active
- When the user edits a form field
- Then the store flag and step error message are cleared, the field leaves the error state, and no step error appears

#### Scenario: Re-submitting retires the previous attempt's state
- Given the existing-account error state is active and only a Stripe field was changed (no `valueChanges`)
- When the user submits again
- Then the existing-account state is cleared before validation, so this attempt's own outcome is what renders

_Provenance:_ ISTL-7250 · verify · running app (Certify skipped — no unit spec)

### Requirement: Reset password CTA
The existing-account error state SHALL offer a "Reset password" CTA that opens the forgot-password dialog in place — preserving the user's filled wizard form — with the entered email passed as dialog data.

#### Scenario: Reset password opens the forgot-password dialog with the email
- Given the existing-account error state with email "user@example.com" entered
- When the user clicks "Reset password"
- Then the dialog service is called with `ForgotPasswordComponent` and a config of `maxWidth: 550`, `panelClass: 'forgot-password-dialog'`, `width: 'calc(100% - 50px)'`, `data: { email: 'user@example.com' }` — and `autoFocus` is left at Material's default so keyboard focus lands inside the dialog

#### Scenario: Wizard state survives the dialog
- Given a fully filled registration step in the error state
- When the user opens and closes the Reset password dialog
- Then the wizard is still on the registration step with all entered values intact (no navigation)

_Provenance:_ ISTL-7250 · verify · running app (Certify skipped — no unit spec)

### Requirement: Forgot-password dialog email prefill
The forgot-password dialog SHALL prefill its email field from optional dialog data and SHALL remain empty when opened without data.

#### Scenario: Opened with an email
- Given the dialog is opened with `data: { email: 'user@example.com' }`
- When it initializes
- Then the email control's value is "user@example.com"

#### Scenario: Opened without data (login page path)
- Given the dialog is opened with no dialog data
- When it initializes
- Then the email control is empty and the form behaves as before

_Provenance:_ ISTL-7250 · verify · running app, both open paths (Certify skipped — no unit spec)

### Requirement: The existing-account error describes the submitted email
The account fields stay editable while the registration request is in flight, so the existing-account error state SHALL be tied to the email that was SUBMITTED: it is claimed only while that address is still the one in the field, and the Reset password CTA SHALL request the reset for the rejected address, never for whatever the field holds at click time.

#### Scenario: Email corrected while the request is in flight
- Given the form was submitted with "a@example.com" and the user changes the email to "b@example.com" before the response arrives
- When the 409 for "a@example.com" lands
- Then the Password field shows no existing-account error for "b@example.com" and the generic step error reports the failure instead

#### Scenario: Reset is requested for the rejected address
- Given the existing-account error state raised for "a@example.com"
- When the user clicks "Reset password"
- Then the dialog receives `data.email = 'a@example.com'`

_Provenance:_ ISTL-7250 · verify · running app, in-flight edit race (Certify skipped — no unit spec)

### Requirement: Billing name comes from the account's Full Name
The registration step SHALL collect the billing name once, as the account's Full Name, and SHALL NOT show Stripe's own billing-name row (which it cannot omit). The name sent with the card token SHALL be that Full Name, and the submit gate SHALL NOT depend on Stripe's hidden name field.

#### Scenario: One name field on the step
- Given the registration step with the Stripe address block mounted
- When the step renders
- Then only the account's Full Name field is visible and Stripe's billing-name row is not

#### Scenario: The token carries Full Name
- Given "Ilya Test" in Full Name and a complete address
- When the step submits
- Then the address payload sent to Stripe carries `name: 'Ilya Test'`

#### Scenario: The hidden row cannot block the submit
- Given a complete address (line 1, city, country present) while Stripe reports its own form incomplete because its hidden name row was emptied
- When the user submits
- Then the submit proceeds instead of failing with "Please fill in your billing address."

_Provenance:_ ISTL-7250 · verify · running app (Certify skipped — no unit spec)

### Requirement: Account, card and address fields share one field design
Every field on the registration step — the account inputs we draw, the card fields drawn by card-wrapper, and the address fields Stripe draws inside its iframe — SHALL read as one design: the same box (59px tall, 4px radius, `--color-border`), the same left and right edges, and the same 21px label-to-value pitch. Stripe's iframes SHALL render in the app typeface.

#### Scenario: Boxes share both edges
- Given the registration step at 1440px with the address block filled
- When each field box is measured
- Then every box starts and ends at the same x as the account fields (the global `iframe { max-width: 100% }` reset must not clip Stripe's outset iframe)

#### Scenario: One label-to-value pitch
- Given labels in their raised state with values present
- When the label and value cap-tops are measured on the account, card and address rows
- Then the pitch is 21px on all three

#### Scenario: Stripe fields use the app font
- Given the card and address iframes
- When their text renders
- Then it is Poppins, matching the fields around them

_Provenance:_ ISTL-7250 · verify · running app @ 1440px, pixel-scan (Certify skipped — no unit spec)

### Requirement: Target-area picker keeps long state names inside the card
The state column SHALL keep long names inside its card — truncated with an ellipsis rather than spilling over the count badge and chevron — and SHALL make the full name reachable without a mouse (the row reveals it on keyboard focus, with a visible focus ring).

#### Scenario: A long name stays inside the card
- Given a state whose name is wider than the column
- When the list renders
- Then the name truncates with an ellipsis and the badge and chevron stay in place

#### Scenario: Keyboard focus reveals the full name
- Given a truncated state name
- When the row receives keyboard focus
- Then the full name is shown and the row draws a focus ring

_Provenance:_ ISTL-7250 · verify · running app (Certify skipped — no unit spec)

### Requirement: Setup summary scrolls its target-area list, not the whole panel
The desktop Setup Summary panel SHALL NOT scroll as a whole. Its target-area state list SHALL take the scroll instead, so the panel header, the price row, the "Target area" toggle and the sections below it stay in place. The list SHALL be keyboard-scrollable. On mobile the summary is inside a bottom sheet and keeps scrolling as one.

#### Scenario: The list scrolls, the panel does not
- Given a desktop viewport and more selected states than the list can show
- When the summary renders
- Then the state list scrolls within its own bounds while the panel header, price row and the sections below remain visible without a page scroll

#### Scenario: The list is reachable by keyboard
- Given the scrollable state list
- When a keyboard user tabs to it
- Then it takes focus with a visible ring and scrolls with the arrow keys

#### Scenario: Mobile keeps one scroll
- Given a ≤767px viewport
- When the summary opens in its bottom sheet
- Then the sheet scrolls as one and the list has no inner scroll of its own

_Provenance:_ ISTL-7250 · verify · running app, desktop + ≤767px (Certify skipped — no unit spec)

### Requirement: Existing-account takeover on matching password
When guest signup fails with 409 (email already registered), the store SHALL first attempt to log in with the entered credentials. On success it SHALL clear any existing-account error state and apply the guest AutoMatch config to the existing account — creating the program as a draft first (so the 10-program limit is checked before the card is attached) and reusing the account's existing card when Stripe reports a fingerprint-duplicate 409. On reaching the program limit, the guest config is dropped, an info modal is shown, and the user lands on the program list. Only a FAILED login falls through to the password-field error state.

#### Scenario: Password matches — config applied to the existing account
- Given a guest submits the registration step with an email that already has an account and the CORRECT password
- When the 409 lands and the automatic login succeeds
- Then no password-field error appears, the config is created on the existing account (draft first, then card, then activate), and the user proceeds as logged in

#### Scenario: Duplicate card on the existing account is reused
- Given the takeover flow attaches a card whose fingerprint already exists on the account
- When Stripe answers 409 with the existing card id
- Then that card id is reused and the flow continues instead of failing

#### Scenario: Program limit reached
- Given the existing account already has 10 programs
- When the draft-first creation hits the limit
- Then the guest config is dropped, an info modal explains it, and the user lands on the program list

#### Scenario: Login failure falls through to the field error
- Given the automatic login attempt fails (wrong password, social-only account, or lockout)
- When the failure lands
- Then the store records the SUBMITTED normalized email as the existing-account claim and the password-field error state renders (see: Existing-account error shown at the Password field)

_Provenance:_ ISTL-7250 · code review of dev commit 6e933b496 + merge 98d542029 (union resolution) — takeover path NOT runtime-verified this cycle

### Requirement: Monthly-budget helper copy
The step 3 "Price & Budget" screen SHALL describe the monthly budget as "Rolling monthly budget. You're charged per lead as delivered up to your limit every 30 days, until you pause."

#### Scenario: New copy under the Monthly budget field
- Given the wizard is on step 3
- When the Monthly budget field renders
- Then the helper line under the "Monthly budget (min. $X)" title reads the new copy verbatim and the old "Set your 30-day spending limit…" text appears nowhere

_Provenance:_ ISTL-7518 · verify · mockup `32850`

### Requirement: Launch requires explicit confirmation
The "Save and launch AutoMatch" action SHALL open a confirmation modal instead of launching, and SHALL send the activation request (`PATCH /subscriptions/:id` with `active: true`) via the dedicated `store.activateSubscription` only after the modal closes confirmed — never via the shared `store.updateSubscription` autosave method.

#### Scenario: Existing card — modal opens, request held back
- Given a loaded subscription and a selected saved card
- When the user clicks "Save and launch AutoMatch"
- Then the confirmation dialog opens with the program's data and `store.activateSubscription` has NOT been called

#### Scenario: Go back cancels without launching
- Given the confirmation dialog is open
- When it closes with a falsy result (Go back, Esc, backdrop)
- Then `store.activateSubscription` is never called and the user remains on step 4

#### Scenario: Confirm launches with the activation payload
- Given the confirmation dialog is open for card "card_1"
- When it closes confirmed
- Then `store.activateSubscription` is called exactly once with a payload carrying `{ key: 'stripe_card', value: 'card_1' }`, `{ key: 'active', value: true }`, `{ key: 'reset', value: true }` and the final lead price, and `store.updateSubscription` is not called at all

_Provenance:_ ISTL-7518 · `auto-match-subscription-save-button.component.spec.ts` · unit

### Requirement: New-card launch confirms exactly once
When the user launches while adding a new card, the card SHALL be saved first and the confirmation modal SHALL then open exactly once for the newly saved card; a card-save failure SHALL NOT open the modal.

#### Scenario: Modal opens once after the card saves
- Given the add-card form is complete and the user clicked "Save and launch AutoMatch"
- When Stripe reports the card saved and selected
- Then the confirmation dialog opens exactly once and launching still waits for the confirmed close

#### Scenario: Card-save failure shows no modal
- Given the add-card path is waiting for the card
- When the Stripe payment state reports an error
- Then no confirmation dialog opens and no activation request fires

_Provenance:_ ISTL-7518 · `auto-match-subscription-save-button.component.spec.ts` · unit

### Requirement: Confirm & launch is gated by the mandatory checkbox
The confirmation modal SHALL render its consent checkbox unchecked, and the "Confirm & launch" button SHALL be disabled until the checkbox is checked (re-disabling if unchecked again). Only the enabled button can close the dialog confirmed.

#### Scenario: Initial state blocks confirmation
- Given the dialog just opened
- When its state is read
- Then the checkbox is unchecked and "Confirm & launch" is disabled while "Go back" is enabled

#### Scenario: Checking the box enables Confirm & launch
- Given the open dialog
- When the user checks the consent checkbox
- Then "Confirm & launch" becomes enabled; and unchecking disables it again

#### Scenario: Confirming closes with a confirmed result
- Given the checkbox is checked
- When the user clicks "Confirm & launch"
- Then the dialog closes with `true`

_Provenance:_ ISTL-7518 · `auto-match-subscription-confirm-launch-dialog.component.spec.ts` · unit

### Requirement: The confirmation modal shows the program's own numbers
The modal SHALL present the wizard's already-computed values — leads per month, lead price, monthly budget, target-area state names and the program name (falling back to "AutoMatch" when unnamed) — plus a next-cycle date equal to the confirmation moment + 30 days, formatted like "Sep 25, 2026". The checkbox label SHALL carry the budget amount.

#### Scenario: Values are a direct substitution from the store
- Given the store holds display price 175, budget 900, 5 leads/month, states ["AZ"] and name "AutoMatch #10"
- When the save button composes the dialog data
- Then the dialog receives exactly those values, `programName: "AutoMatch #10"`, `stateNames: ["Arizona"]`, and `nextCycleDate` = now + 30 days

#### Scenario: Rendered bullets and checkbox label carry the values
- Given dialog data with price 175, budget 900, 5 leads/month and a next-cycle date
- When the dialog renders
- Then the bullets show "5 a month", "$175", "$900 in a 30-day cycle" and the date as "MMM d, y", and the checkbox label reads "I understand I'll be charged per lead, up to $900 every 30 days, until I pause AutoMatch."

#### Scenario: Unnamed program falls back
- Given a subscription with no `name`
- When the dialog data is composed
- Then `programName` is "AutoMatch"

_Provenance:_ ISTL-7518 · `auto-match-subscription-save-button.component.spec.ts` + `auto-match-subscription-confirm-launch-dialog.component.spec.ts` · unit

### Requirement: Validation precedes confirmation
The existing step-4 validations SHALL run before the modal, so a user can never confirm and then hit a validation error.

#### Scenario: No selected card means no modal
- Given no card is selected and no card is being added
- When the user clicks "Save and launch AutoMatch"
- Then the select-payment-method step error is set and no dialog opens

_Provenance:_ ISTL-7518 · `auto-match-subscription-save-button.component.spec.ts` · unit

### Requirement: Launch success toast
After a confirmed launch succeeds, a success toast SHALL announce "<program name> is live. Confirmation recorded." (name falling back to "AutoMatch"), styled as the green success toast, announced politely to screen readers, and surviving the post-launch navigation.

#### Scenario: Toast after confirmed launch
- Given the user confirmed the modal and the activation PATCH succeeded
- When the app reacts to the activation
- Then the green toast with the program's name and "Confirmation recorded." appears and remains visible across the navigation to the program list

_Provenance:_ ISTL-7518 · verify · running app, real launch on an `ilya-*` account

### Requirement: Confirmation modal visual fidelity and a11y
The modal SHALL match the mockup — title, subtitle "AutoMatch #N · <state>", intro line, four icon bullets with bold values, grey checkbox panel, right-aligned "Go back"/"Confirm & launch" pair sharing one button height (disabled Confirm differs only in color) — at a `maxWidth` of 580px on desktop, falling back to `calc(100% - 30px)` on narrow screens — trap focus while open, restore it on close, and keep the checkbox keyboard-operable.

#### Scenario: Layout matches the mockup
- Given the open modal on desktop
- When compared against the mockup screenshot `32852`
- Then structure, grouping, spacing rhythm and the disabled/enabled button states match, with both footer buttons the same height, and the panel measures 580px wide

#### Scenario: Keyboard-only confirmation
- Given the open modal
- When operated by keyboard only
- Then focus is trapped inside, Space toggles the labelled checkbox, Enter on the enabled Confirm & launch confirms, and focus returns to the launch button on close

_Provenance:_ ISTL-7518 · verify · mockup `32852` + keyboard drive on the running app

### Requirement: Launch progress is visible and the page is inert while it runs
Because the modal closes before the activation request is sent, the wizard SHALL show a blocking progress overlay for as long as the activation is in flight — a spinner plus "Launching AutoMatch…", announced politely — and SHALL remove the obscured controls from the keyboard tab order while it is shown. The "Save and launch AutoMatch" button SHALL likewise show a progress indicator while it waits for a card to be saved.

#### Scenario: Overlay while the activation is in flight
- Given the user confirmed the modal
- When the activation request has been sent and has not yet settled
- Then `store.isLaunching()` is true, the overlay `automatch-launching-overlay` is rendered with `role="status"` and `aria-live="polite"`, and the wizard content carries `inert`

#### Scenario: Overlay settles on every outcome
- Given an activation in flight
- When it succeeds, fails, or its stream is torn down
- Then `store.isLaunching()` is false again, so the overlay can never strand

#### Scenario: In-button indicator while waiting for the card
- Given the add-card path was launched and Stripe has not yet returned the card
- When the button state is read
- Then the `automatch-card-spinner` indicator is present, it stays out of the accessibility tree (`aria-hidden`) so the button keeps its accessible name, and it disappears once the card arrives

_Provenance:_ ISTL-7518 · `auto-match-subscription.store.spec.ts` + `auto-match-subscription-save-button.component.spec.ts` · unit; overlay/inert also verify (running app)

### Requirement: Activation is isolated from the wizard's autosaves
The activation request SHALL NOT share the latest-wins autosave stream: a debounced price/budget save must never cancel a charge already in flight, and a second launch while one is running SHALL be ignored rather than replacing it.

#### Scenario: A second launch does not re-send the charge
- Given an activation already in flight
- When another launch is requested
- Then the subscriptions service is called exactly once and `store.isLaunching()` stays true

#### Scenario: Activation carries its own error message
- Given an activation in flight
- When the request fails
- Then the store's error reads the backend message and `justActivated` stays false

_Provenance:_ ISTL-7518 · `auto-match-subscription.store.spec.ts` · unit (operator + finalize mutation-checked)
