# Capability: AutoMatch Pause/Resume
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Resume action label
The AutoMatch program card SHALL label the resume action "Resume Now" (disambiguating it from automatic resumption).

#### Scenario: Paused non-admin sees Resume Now
- Given a paused program viewed by a non-admin user
- When the card renders
- Then the resume button reads "Resume Now"

_Provenance:_ ISTL-7252 · manual QA · mockup 30663 (Certify skipped — no unit spec)

### Requirement: Paused-until label visibility
The AutoMatch program card SHALL show the "Paused until [date]" badge to all users (not only admins) when a resume date exists, and SHALL fall back to "Paused" when none exists.

#### Scenario: Non-admin with resume date
- Given a paused program with a resume date, viewed by a non-admin user
- When the card renders
- Then the paused badge reads "Paused until <formatted date>"

#### Scenario: Non-admin without resume date
- Given a paused program with no resume date, viewed by a non-admin user
- When the card renders
- Then the paused badge reads "Paused"

#### Scenario: Admin with resume date
- Given a paused program with a resume date, viewed by an admin
- When the card renders
- Then the paused badge reads "Paused until <formatted date>"

_Provenance:_ ISTL-7252 · manual QA · mockup 30663 (Certify skipped — no unit spec)

### Requirement: Pause-started admin-only visibility
The AutoMatch program card SHALL show the "Pause started: [date]" line only to admins.

#### Scenario: Non-admin hidden
- Given a paused program with a pause-started date, viewed by a non-admin user
- When the card renders
- Then no "Pause started:" text is present

#### Scenario: Admin visible
- Given a paused program with a pause-started date, viewed by an admin
- When the card renders
- Then the "Pause started: <formatted date>" line is present

_Provenance:_ ISTL-7252 · manual QA · mockup 30663 (Certify skipped — no unit spec)

### Requirement: Pause-modal subheader copy
The temporarily-pause modal SHALL display the subheader "Your AutoMatch will automatically resume on the date you select. Lead buying will restart on its own — no action needed from you.", with the product name conditional on subscription type (Auto Coupon Club for coupon-club, otherwise AutoMatch).

#### Scenario: Subheader text
- Given the temporarily-pause modal for an AutoMatch subscription
- When it opens
- Then the subheader shows the new auto-resume sentence

_Provenance:_ ISTL-7252 · manual QA · mockup 30664 (Certify skipped — no unit spec)

### Requirement: Auto-resume pill label
The temporarily-pause modal SHALL label the selected-date pill "Auto-resumes on: [date]".

#### Scenario: Resume pill text
- Given the temporarily-pause modal with a selected date
- When it renders
- Then the pill reads "Auto-resumes on: <formatted date>"

_Provenance:_ ISTL-7252 · manual QA · mockup 30664 (Certify skipped — no unit spec)

### Requirement: Pause-modal subheader color
The temporarily-pause modal subheader SHALL render in dark navy rgb(30, 53, 78), scoped to this modal only (other modals' descriptions unchanged).

#### Scenario: Subheader color fidelity
- Given the temporarily-pause modal open in the running app
- When compared to mockup 30664
- Then the subheader text is dark navy rgb(30, 53, 78) and the pause-scheduled / want-to-cancel / pause-menu modal descriptions remain the original gray

_Provenance:_ ISTL-7252 · verify · mockup 30664

### Requirement: Resume pill background color
The temporarily-pause modal resume pill SHALL use background #D3E4F5.

#### Scenario: Pill background fidelity
- Given the temporarily-pause modal open in the running app
- When compared to mockup 30664
- Then the "Auto-resumes on:" pill background is #D3E4F5

_Provenance:_ ISTL-7252 · verify · mockup 30664

### Requirement: Admin pause control visibility
The AutoMatch program card viewed by an admin SHALL show a Pause button only when the program is pausable (active, budget-low, or budget-reached) and SHALL hide it for incomplete (draft), action-required, cancelled, and already-paused programs.

#### Scenario: Admin sees Pause on an active configured program
- Given an admin viewing a program whose derived status is active
- When the card renders
- Then a Pause button (`data-testid="automatch-pause"`) is present

#### Scenario: Admin does not see Pause on an incomplete program
- Given an admin viewing a program whose derived status is draft (missing budget/geo/card)
- When the card renders
- Then no Pause button is present

#### Scenario: Admin does not see Pause on an action-required program
- Given an admin viewing a program whose derived status is action-required
- When the card renders
- Then no Pause button is present

_Provenance:_ ISTL-7251 · verify · video 30623 (Certify skipped — no unit spec)

### Requirement: Admin resume control visibility
The AutoMatch program card viewed by an admin SHALL show a Resume button (and no Pause button) when the program is paused.

#### Scenario: Admin sees Resume on a paused program
- Given an admin viewing a paused program (active false, autorestart set)
- When the card renders
- Then a Resume button (`data-testid="automatch-resume"`) is present and no Pause button is present

_Provenance:_ ISTL-7251 · verify · video 30623 (Certify skipped — no unit spec)

### Requirement: Admin pause confirmation modal
When an admin clicks Pause the card SHALL emit a pause request that opens a one-step confirmation modal titled "Pause AutoMatch program?" with body "The user will stop receiving new AutoMatch leads until the program is resumed.", a secondary Cancel action, and a destructive Pause action.

#### Scenario: Pause opens the confirmation modal with the AC copy
- Given the admin pause flow is invoked for a program
- When the flow runs
- Then a confirm dialog is opened whose title is "Pause AutoMatch program?", whose body is "The user will stop receiving new AutoMatch leads until the program is resumed.", whose primary destructive label is "Pause" and secondary label is "Cancel"

_Provenance:_ ISTL-7251 · verify · mockup 30624 (Certify skipped — no unit spec)

### Requirement: Admin pause cancel is a no-op
When an admin dismisses the pause confirmation via Cancel, the program SHALL remain unchanged and no update request SHALL be sent.

#### Scenario: Cancel leaves the program active
- Given the admin pause confirmation modal is open
- When the admin chooses Cancel
- Then no subscription update is dispatched and the flow yields no updated program

_Provenance:_ ISTL-7251 · verify · mockup 30624 (Certify skipped — no unit spec)

### Requirement: Admin pause transitions the program to Paused
When an admin confirms Pause, the flow SHALL send an update setting the program inactive with a resume date so the program's derived status becomes Paused.

#### Scenario: Confirm pauses the program
- Given the admin pause confirmation modal is open
- When the admin chooses Pause
- Then a subscription update is dispatched with active=false, an empty disable_reason, and a future autorestart date, and the returned program is applied to the list

#### Scenario: Paused card renders the paused affordances for admin
- Given an admin viewing a program with active=false, a resume date, and a pause-started date
- When the card renders
- Then a Resume button replaces the Pause button (the paused badge and "Pause started:" line render per the existing "Paused-until label visibility" and "Pause-started admin-only visibility" requirements)

_Provenance:_ ISTL-7251 · verify · browser + `stl-dev` read-back (Certify skipped — no unit spec)

### Requirement: Admin resume is immediate and unconfirmed
When an admin clicks Resume, the program SHALL be reactivated immediately with no confirmation modal.

#### Scenario: Resume reactivates without a dialog
- Given an admin viewing a paused, fully-configured program
- When the admin clicks Resume
- Then the program is updated with active=true and no confirmation dialog is opened

_Provenance:_ ISTL-7251 · verify · browser + `stl-dev` read-back (Certify skipped — no unit spec)
