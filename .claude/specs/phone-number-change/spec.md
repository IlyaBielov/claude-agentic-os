# Capability: Phone Number Change
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Immediate phone change when platform validation is off
The phone-change dialog SHALL update the user's phone number immediately without SMS verification when the platform setting `phone_validation_active` is not `'true'`.

#### Scenario: Save with validation disabled changes the number directly
- Given the dialog is open on the phone step and `phone_validation_active` is off
- When the user enters a valid 10-digit number and submits
- Then `UsersService.changePhone` is called with the `+1`-prefixed number and the step never advances to `code`

#### Scenario: Successful immediate change closes the dialog with the updated user
- Given validation is off and `changePhone` succeeds
- When the response returns the updated user
- Then the store user is updated, `checkUserState` emits, and the dialog closes with `{ user }`

_Provenance:_ ISTL-7348 · verify · profile → notifications phone row (Certify skipped — no unit spec; runtime verify deferred, synced on user OK)

### Requirement: SMS confirmation required when platform validation is on
The phone-change dialog SHALL require an SMS code confirmation before saving when `phone_validation_active` is `'true'`.

#### Scenario: Save with validation enabled requests an SMS and advances to the code step
- Given the dialog is open on the phone step and `phone_validation_active` is on
- When the user submits a valid number and `sendPhoneUser` succeeds
- Then no immediate `changePhone` call is made and the step advances to `code`

#### Scenario: Confirming the code posts the pending phone and code
- Given the dialog is on the code step with pending phone `+1XXXXXXXXXX`
- When the user enters a valid 4-digit code and confirms
- Then `AuthService.sendCodeUser` is called with `new_phone` = the pending phone and `code` = the entered code, and on success the dialog closes with the response

_Provenance:_ ISTL-7348 · verify · profile → notifications phone row (Certify skipped — no unit spec; runtime verify deferred, synced on user OK)

### Requirement: Invalid phone input is rejected before any network call
The phone-change dialog SHALL NOT call any change or SMS service when the phone form is invalid.

#### Scenario: Submitting an invalid number performs no service call
- Given the phone form holds fewer than 10 digits
- When the user submits
- Then neither `changePhone` nor `sendPhoneUser` is called and the dialog stays on the phone step

_Provenance:_ ISTL-7348 · verify · profile → notifications phone row (Certify skipped — no unit spec; runtime verify deferred, synced on user OK)

### Requirement: Contact-row action label reflects validation state
The phone contact row SHALL show `Change` when platform validation is off or the number is already validated, and `Verify` only when validation is on and the number is unvalidated.

#### Scenario: Label is Change when validation is off
- Given `phone_validation_active` is off
- When the contact row renders
- Then the action label is `Change` (not an empty string)

#### Scenario: Label is Verify when validation on and number unvalidated
- Given `phone_validation_active` is on and `phone_validated` is false
- When the contact row renders
- Then the action label is `Verify`

_Provenance:_ ISTL-7348 · verify · profile → notifications phone row (Certify skipped — no unit spec; runtime verify deferred, synced on user OK)
