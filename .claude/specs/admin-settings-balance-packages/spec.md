# Capability: Admin Settings — Balance Packages
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Burnout window admin limit
The admin Settings form SHALL accept a `burnout_balance_bonus_days` value from 0 to 90 inclusive, and
SHALL surface a validation error only for values outside that range — never for the boundary values
themselves.

#### Scenario: Ninety days is accepted
- Given the admin Settings form
- When `burnout_balance_bonus_days` is set to 90
- Then the control is valid and no "Max" error is shown

#### Scenario: Above ninety is rejected
- Given the admin Settings form
- When `burnout_balance_bonus_days` is set to 91
- Then the control is invalid with a `max` error and the form shows "Max 90"

#### Scenario: Zero is accepted
- Given the admin Settings form
- When `burnout_balance_bonus_days` is set to 0
- Then the control is valid and no "Min" error is shown — 0 disables burnout and is a legitimate value

#### Scenario: Below zero is rejected
- Given the admin Settings form
- When `burnout_balance_bonus_days` is set to -1
- Then the control is invalid with a `min` error and the form shows "Min 0"

#### Scenario: Boundary values render no error message
- Given the admin Settings form rendered with `burnout_balance_bonus_days` at exactly 0, and again at exactly 90
- When the field renders
- Then neither the "Min 0" nor the "Max 90" message is displayed — the message conditions match the validators, which are inclusive
  _(this is the off-by-one defect the ticket's numeric bump would otherwise carry forward: the template gated the errors on `<= 0` and `>= 60` while the validators are `min(0)`/`max(60)`)_

_Provenance:_ ISTL-7532 · `settings.store.spec.ts` + `balance-packages-settings.component.spec.ts` · unit

### Requirement: Expiration notification period field
The Balance packages settings block SHALL present exactly one numeric field for the reminder period,
labelled "Expiration notification period (days)", bound to the `burnout_balance_bonus_reminder_days`
setting and accompanied by explanatory text, and SHALL no longer render the hourly reminder table.

#### Scenario: Field renders beside the burnout window
- Given the admin Settings form · When the Balance packages block renders · Then a spinbutton named "Expiration notification period (days)" is present in the same row as "Bonuses burn out"

#### Scenario: Hourly reminder table is gone
- Given the admin Settings form · When the Balance packages block renders · Then no "+ Add reminder" button, no "Hours before burnout" header and no "Burnout notifications" heading are rendered

#### Scenario: Absent setting renders as off
- Given the settings response carries no `burnout_balance_bonus_reminder_days` · When the Balance packages block renders · Then the field is empty, the control is valid and no error message is shown

#### Scenario: Stored value is displayed
- Given `burnout_balance_bonus_reminder_days` loads as the stored string "7" · When the Balance packages block renders · Then the field displays 7 and the control is valid

#### Scenario: Explanatory text sits under the field
- Given the admin Settings form · When the Balance packages block renders · Then the hint "In days. 0 turns the notifications off." is inside the field and the paragraph "A reminder email is sent once a day for all Sale Leads (Bonus) balance transactions that will expire within the configured number of days. If no balance is due to expire within this period, no email is sent." is shown below the row

#### Scenario: Field matches its sibling's metrics
- Given the Balance packages block at desktop width · When both fields render · Then the new field has the same height, appearance, prefix-icon slot and one-line subscript as "Bonuses burn out", and the two read as one row

_Provenance:_ ISTL-7539 · `balance-packages-settings.component.spec.ts` · unit · verify · Settings → Balance packages panel vs ticket mockup

### Requirement: Expiration notification period validation
The admin Settings form SHALL accept `burnout_balance_bonus_reminder_days` as empty or 0 (notifications
off) or as a whole number from 1 up to one day SHORT of the current `burnout_balance_bonus_days`
value, SHALL reject negative, non-integer, equal-to-window and above-window values with a
field-level error, and SHALL re-evaluate the upper
bound whenever the burnout window changes.

#### Scenario: Zero is accepted
- Given the admin Settings form · When `burnout_balance_bonus_reminder_days` is set to 0 · Then the control is valid with no `min` error

#### Scenario: Empty is accepted
- Given the admin Settings form · When `burnout_balance_bonus_reminder_days` is cleared to empty · Then the control is valid with no error

#### Scenario: Seven inside a ninety-day window is accepted
- Given `burnout_balance_bonus_days` is 90 · When `burnout_balance_bonus_reminder_days` is set to 7 · Then the control is valid with no `reminderDaysOutsideWindow` error

#### Scenario: Negative is rejected
- Given the admin Settings form · When `burnout_balance_bonus_reminder_days` is set to -1 · Then the control has a `min` error

#### Scenario: Negative shows Min 0
- Given the Balance packages block · When the admin types -1 into the period field and leaves it · Then the message "Min 0" is shown

#### Scenario: Decimal is rejected
- Given the admin Settings form · When `burnout_balance_bonus_reminder_days` is set to 7.5 · Then the control has a `pattern` error

#### Scenario: Decimal shows whole-number message
- Given the Balance packages block · When the admin types 7.5 into the period field and leaves it · Then the message "Whole number of days" is shown

#### Scenario: Above the window is rejected
- Given `burnout_balance_bonus_days` is 90 · When `burnout_balance_bonus_reminder_days` is set to 91 · Then the control has a `reminderDaysOutsideWindow` error equal to `{ windowDays: 90 }`

#### Scenario: Equal to the window is rejected
- Given `burnout_balance_bonus_days` is 30 · When `burnout_balance_bonus_reminder_days` is set to 30 · Then the control has a `reminderDaysOutsideWindow` error equal to `{ windowDays: 30 }`

#### Scenario: Shrinking the window re-validates the period
- Given `burnout_balance_bonus_days` is 90 and `burnout_balance_bonus_reminder_days` is a valid 7 · When `burnout_balance_bonus_days` is changed to 5 · Then the period control has a `reminderDaysOutsideWindow` error equal to `{ windowDays: 5 }` and the window control itself stays valid

#### Scenario: Widening the window clears the error
- Given `burnout_balance_bonus_days` is 5 and `burnout_balance_bonus_reminder_days` is 7 (invalid) · When `burnout_balance_bonus_days` is changed back to 30 · Then the period control has no `reminderDaysOutsideWindow` error and is valid

#### Scenario: Above the window shows the shorter-than message
- Given the Balance packages block with `burnout_balance_bonus_days` at 5 · When the admin types 7 into the period field and leaves it · Then the message "Shorter than the burnout window (5 days)" is shown

#### Scenario: Window switched off skips the upper bound
- Given `burnout_balance_bonus_days` is 0 · When `burnout_balance_bonus_reminder_days` is set to 7 · Then the control has no `reminderDaysOutsideWindow` error

#### Scenario: Save dialog names the period field
- Given the period field holds 7 and the window holds 5 · When the admin clicks Save · Then the save is blocked and the error dialog lists "Burnout Balance Bonus Reminder Days — must be shorter than the burnout window (5 days)"

_Provenance:_ ISTL-7539 · `settings.store.spec.ts` + `balance-packages-settings.component.spec.ts` · unit · `admin-settings-balance-packages.spec.ts` · e2e

### Requirement: Expiration notification period persistence
The admin Settings form SHALL write `burnout_balance_bonus_reminder_days` as a string value — creating the
setting when it does not exist and updating it when it does — SHALL send "0" for an empty field, SHALL keep
writing `burnout_balance_bonus_days` in the write-first wave ahead of it, and SHALL no longer hold or write
a `burnout_balance_bonus_reminder_hours` control.

#### Scenario: Hourly control no longer exists
- Given the admin Settings form · When the form group is inspected · Then it has no `burnout_balance_bonus_reminder_hours` control and has a `burnout_balance_bonus_reminder_days` control

#### Scenario: First save creates the setting
- Given the settings response carries no `burnout_balance_bonus_reminder_days` · When the admin enters 7 and saves · Then a `POST /settings` is sent with body `{ slug: "burnout_balance_bonus_reminder_days", value: "7" }`

#### Scenario: Existing setting is updated
- Given `burnout_balance_bonus_reminder_days` exists with value "7" · When the admin changes it to 3 and saves · Then a `PATCH /settings/{id}` is sent with body `{ value: "3" }` and the stored document reads "3"

#### Scenario: Empty saves as zero
- Given `burnout_balance_bonus_reminder_days` exists · When the admin clears the field and saves · Then the request body carries `value: "0"`, not a missing or null value

#### Scenario: Window is written before the period
- Given the admin changes both `burnout_balance_bonus_days` and `burnout_balance_bonus_reminder_days` · When the form saves · Then the window's request completes before the period's request is sent

_Provenance:_ ISTL-7539 · `settings.store.spec.ts` · unit · verify · request interception on POST /settings and PATCH /settings/{id}
