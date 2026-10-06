# Capability: Game Mode Entry
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Header support trigger sheds its label at narrow viewports
The header support dropdown trigger SHALL hide its text label ("Sales/support", or "Get support"
in game mode) below a measured breakpoint, keeping the avatar icon and dropdown affordance with an
unchanged accessible name, so the right header cluster does not clip at any desktop width down to
1200px.

#### Scenario: Support label shown at wide viewports
- Given a logged-in user on `/leads` at a viewport wider than the support-label breakpoint · When the header renders · Then the support trigger shows the avatar icon and its text label as today.

#### Scenario: Support label hidden below the breakpoint
- Given the same user · When the viewport is below the support-label breakpoint (and ≥1200px) · Then the trigger shows the icon without the text, the dropdown still opens, and the header does not clip at any width down to 1200px.

#### Scenario: Support trigger keeps its accessible name
- Given the label-hidden stage · When the trigger is inspected via the accessibility tree · Then its accessible name still reflects the mode-appropriate label.

_Provenance:_ ISTL-7125 · verify · /leads header support trigger

### Requirement: Existing users have no Game Mode entry point
The app SHALL render no Enter-Game-Mode control for a logged-in non-game-mode user on any surface —
desktop header and mobile sidebar — regardless of the `game_mode_allow_existing_users` setting value.

#### Scenario: Desktop header renders no entry button
- Given a logged-in non-admin wholesaler with `game_mode_completed_at` null who is not in Game Mode, on a desktop viewport (≥1200px) · When the header renders · Then no `app-enter-game-mode-banner` element (and no `enter-game-mode-banner-topbar` control) exists in the header, and the referral top bar still renders in the header's left cluster.

#### Scenario: Mobile sidebar renders no entry item
- Given the same user on a mobile viewport (<1200px) with the sidebar open · When the menu renders · Then no Enter-Game-Mode menu item (`enter-game-mode-banner-menu`) exists between the second menu group and the Support CENTER group, and the two groups sit with normal menu spacing (no doubled or collapsed gap where the banner was).

_Provenance:_ ISTL-7203 · verify · /leads header topbar + mobile sidebar menu

### Requirement: Header layout holds without the entry button
The desktop header SHALL NOT clip or overlap any of its items at any width from 1200px up, with the
entry button gone — the referral pill, support trigger (including its label-shedding behavior),
likes, fortune wheel, balance, and user cluster all render intact.

#### Scenario: No clipping across desktop widths after removal
- Given a logged-in wholesaler on `/leads` · When the viewport is swept from wide down to 1200px · Then no header item clips or overlaps at any stage, and the support trigger still sheds its label below its measured breakpoint exactly as this spec pins.

_Provenance:_ ISTL-7203 · verify · /leads header (1920→1200 width sweep)

### Requirement: Game Mode routes stay closed to non-game-mode users
The `/game-mode` routes SHALL redirect any resolved user who is not in Game Mode
(`game_mode_enabled` false or `game_mode_exited_at` set) to `/leads`, leaving no URL backdoor once
the entry button is gone.

#### Scenario: Direct URL is bounced
- Given a logged-in wholesaler not in Game Mode · When they navigate directly to `/game-mode` or `/game-mode/my-crm` · Then they land on `/leads` and no game-mode surface renders.

_Provenance:_ ISTL-7203 · verify · /game-mode route guard

### Requirement: Admin Game Mode settings expose the bonus flag, amount and threshold
The admin settings Game Mode panel SHALL render a "Bonuses enabled" toggle bound to
`game_mode_bonus_enabled`, a "Bonus amount" whole-number field bound to `game_mode_bonus_per_call`, and
the existing "Bonus threshold" field, and SHALL still render no allow-existing-users toggle.

#### Scenario: Panel renders the three controls
- Given an admin on the settings page with the Game Mode panel expanded · When the panel renders · Then a switch named "Bonuses enabled", a spinbutton named "Bonus amount" and a spinbutton named "Bonus threshold" are present, and no `game-mode-allow-existing-users-toggle` control exists.

#### Scenario: Absent flag renders as off
- Given the settings response carries no `game_mode_bonus_enabled` · When the panel renders · Then the toggle is unchecked, the amount and threshold fields are disabled, and the form shows no error.

#### Scenario: Stored values are displayed
- Given `game_mode_bonus_enabled` loads as "true", `game_mode_bonus_per_call` as "50" and `game_mode_bonus_threshold` as "80" · When the panel renders · Then the toggle is checked and both fields are enabled showing 50 and 80.

_Provenance:_ ISTL-7517 · `game-mode-settings.component.spec.ts` · unit

### Requirement: Bonus inputs are disabled while the flag is off and keep their values
The Game Mode panel SHALL disable the "Bonus amount" and "Bonus threshold" fields whenever the toggle is
off, SHALL keep their control values while disabled, and SHALL re-enable them with the same values when
the toggle is switched back on.

#### Scenario: Switching off disables both fields
- Given the toggle is on with amount 50 and threshold 80 · When the admin switches the toggle off · Then both fields are disabled and the form's raw value still holds 50 and 80.

#### Scenario: Switching back on restores both fields
- Given the toggle was switched off after the fields held 50 and 80 · When the admin switches it back on · Then both fields are enabled and still display 50 and 80.

#### Scenario: A value edited before switching off is still saved
- Given the admin changes the amount to 75 and then switches the toggle off · When they click Save · Then the request for `game_mode_bonus_per_call` carries `value: "75"` and no request is issued for the untouched threshold.

_Provenance:_ ISTL-7517 · `game-mode-settings.component.spec.ts` · unit

### Requirement: Bonus amount validation
The admin Settings form SHALL accept `game_mode_bonus_per_call` only as a whole number of 1 or more while
the toggle is on, SHALL accept it empty while the toggle is off, and SHALL reject zero, negative, decimal
and (while on) empty values with a field-level error that the save dialog names.

#### Scenario: One is accepted
- Given the admin Settings form · When `game_mode_bonus_per_call` is set to 1 · Then the control is valid with no `min` error.

#### Scenario: Zero is rejected
- Given the admin Settings form · When `game_mode_bonus_per_call` is set to 0 · Then the control has a `min` error.

#### Scenario: Negative is rejected
- Given the admin Settings form · When `game_mode_bonus_per_call` is set to -1 · Then the control has a `pattern` error.

#### Scenario: Decimal is rejected
- Given the admin Settings form · When `game_mode_bonus_per_call` is set to 7.5 · Then the control has a `pattern` error.

#### Scenario: Empty is accepted while the flag is off
- Given `game_mode_bonus_enabled` is false · When `game_mode_bonus_per_call` is cleared · Then the control has no `required` error.

#### Scenario: Empty is rejected while the flag is on
- Given `game_mode_bonus_enabled` is true · When `game_mode_bonus_per_call` is cleared · Then the control has a `required` error.

#### Scenario: Field messages match the validators
- Given the Game Mode panel with the toggle on · When the admin types 0 and leaves the amount field · Then "Min 1" is shown; when they type 7.5 and leave it · Then "Whole number" is shown.

#### Scenario: Save dialog names the amount field
- Given the toggle is on and the amount field is cleared · When the admin clicks Save · Then the save is blocked, the error dialog lists "Game Mode Bonus Per Call — is required", and nothing reaches `/settings`.

_Provenance:_ ISTL-7517 · `settings.store.spec.ts` · unit

### Requirement: Bonus settings persistence
The admin Settings form SHALL write `game_mode_bonus_enabled` through the same create-or-update flow as
every other slug, SHALL write `game_mode_bonus_per_call` and `game_mode_bonus_threshold` as stringified
numbers, and SHALL leave the threshold save unchanged.

#### Scenario: First save creates the flag
- Given the settings response carries no `game_mode_bonus_enabled` · When the admin switches the toggle on, enters 50 and saves · Then a `POST /settings` is sent with `{ slug: "game_mode_bonus_enabled", value: true }` and the stored document reads `"true"`.

#### Scenario: Amount is updated as a string
- Given `game_mode_bonus_per_call` exists with value "50" · When the admin changes it to 75 and saves · Then a `PATCH /settings/{id}` is sent with `{ value: "75" }` and the stored document reads "75".

#### Scenario: Save order keeps the bonus pair consistent in both directions
- Given a save batch contains both `game_mode_bonus_enabled` and `game_mode_bonus_per_call` · When the flag is being turned on · Then the amount is written in the first wave and the flag in the second; when the flag is being turned off · Then the flag is written in the first wave and the amount in the second; `burnout_balance_bonus_days` stays in the first wave and every other slug in the second.

#### Scenario: Bonus threshold save is unaffected
- Given an admin edits the bonus threshold to a valid value (0–100) and submits · When the save completes · Then `game_mode_bonus_threshold` is updated to the stringified value and no write is issued for `game_mode_allow_existing_users`.

_Provenance:_ ISTL-7517 · `settings-write-order.utils.spec.ts` · unit

### Requirement: Bonus figures follow the public bonus flag
The client SHALL derive a single per-call bonus amount from the public settings cache that is the
configured whole-number amount only when `game_mode_bonus_enabled` is "true" and
`game_mode_bonus_per_call` is a whole number of 1 or more, and SHALL treat every other state — flag
false, flag absent, amount missing or below 1 — as bonuses off with no fallback amount.

#### Scenario: Enabled with a valid amount
- Given the settings cache holds `game_mode_bonus_enabled` "true" and `game_mode_bonus_per_call` "75" · When two demo leads are completed · Then the store's `bonusPerCall` is 75, `bonusEnabled` is true and `totalCredits` is 150.

#### Scenario: Flag false yields no figures
- Given the cache holds `game_mode_bonus_enabled` "false" and `game_mode_bonus_per_call` "75" · When results load · Then `bonusPerCall` and `totalCredits` are null and `bonusEnabled` is false.

#### Scenario: Flag absent yields no figures
- Given the cache holds `game_mode_bonus_per_call` "50" but no `game_mode_bonus_enabled` · When results load · Then `bonusPerCall` and `totalCredits` are null — nothing falls back to 50.

#### Scenario: Unreadable amount yields no figures
- Given the cache holds `game_mode_bonus_enabled` "true" and `game_mode_bonus_per_call` absent, "0" or "abc" · When results load · Then `bonusPerCall` is null.

#### Scenario: Settings arriving after the user still switch figures on
- Given the user emitted before the settings cache was filled · When the cache later receives the flag "true" and amount "50" · Then `bonusPerCall` becomes 50 without a second user emission.

#### Scenario: Completion still fires for every demo lead with bonuses off
- Given bonuses are off and every demo lead (`GAME_TOTAL_CALLS`, 7 today) returns `bonus_credited: true` · When results load · Then `callsCompleted` equals `GAME_TOTAL_CALLS` and `isComplete` is true.

#### Scenario: Completion waits for the settings cache
- Given results report every demo lead completed but the settings cache has not loaded · When the store derives completion readiness · Then `completionReady` is false; when the cache loads (or the fetch fails terminally) · Then `completionReady` is true and the hosts open the completion modal once.

_Provenance:_ ISTL-7517 · `game-mode.store.spec.ts` · unit

### Requirement: Game Mode surfaces hide bonus figures while bonuses are off
Every Game Mode surface SHALL render its bonus figure only while bonuses are on, and SHALL keep its
non-bonus content — progress, score, feedback, actions — intact when they are off.

#### Scenario: Banner hides the Bonus credits inset
- Given the banner receives `perCall` null and `totalCredits` null · When it renders · Then no `game-banner-bonus-inset` exists, the "Progress" inset shows "N / <total> calls" with its track, and the How-it-works button is present.

#### Scenario: Banner shows the figures when on
- Given the banner receives `perCall` 75 and `totalCredits` 150 · When it renders · Then the inset shows "$150" and "+$75 per completed call".

#### Scenario: Lead card renders no bonus line in any state when off
- Given `bonus` is null · When the card is not called, scored below the threshold, or scored with the bonus credited · Then the resolved bonus line is null and no `game-lead-card-bonus` node renders.

#### Scenario: Lead card bonus line branches when on
- Given `bonus` is 75 and threshold 80 · When the card is not called · Then the line is "+$75 bonus credit after this call"; when scored and credited · Then "Bonus earned"; when scored and not credited · Then "No bonus — score below 80".

#### Scenario: CloserCoach hides the chip and note when off
- Given the store reports `bonusEnabled` false and threshold 80 and the result has `bonusCredited` false · When the coach renders a scored result · Then no `bonus-not-earned-chip` and no `bonus-not-earned-note` exist while the score ring and breakdown render.

#### Scenario: CloserCoach keeps the chip when on
- Given the store reports `bonusEnabled` true and threshold 80 and the result has `bonusCredited` false · When the coach renders · Then the chip "Bonus not earned, try again" is present.

#### Scenario: Completion modal omits the bonus stat when off
- Given the modal opens with `bonusEarned` null · When it renders · Then no `completion-bonus-stat` exists, "Calls completed" and "Avg. score" render, and all three actions are present.

#### Scenario: Completion modal shows the bonus stat when on
- Given the modal opens with `bonusEarned` 300 · When it renders · Then a stat "$300 / Bonus earned" is present.

#### Scenario: Screens stay usable end to end with bonuses off
- Given a game-mode user on dev with `game_mode_bonus_enabled` absent or "false" · When they open `/game-mode`, a lead, and a scored result · Then the banner, cards, drawer and CloserCoach show progress, score and feedback with no dollar figure anywhere and no console error.

#### Scenario: Off-state layout keeps sibling metrics
- Given the same user · When the banner, a lead card CTA column and the completion modal render without their bonus node · Then the Progress inset keeps its 220px box, the two remaining modal stats share one divider at the same height, and the card's button column shows no collapsed gap.

_Provenance:_ ISTL-7517 · `game-mode-banner.component.spec.ts` · unit

### Requirement: Bonus analytics carry no phantom amounts while bonuses are off
Game Mode analytics SHALL report 0 for bonus amounts and balance while bonuses are off, SHALL not send
`game_mode_bonus_earned` while off, SHALL still record credited lead ids so re-enabling does not
back-fire them, and SHALL send the configured amount when on.

#### Scenario: Banner view reports zero when off
- Given the banner receives `totalCredits` null and results are loaded · When the view event fires · Then `game_mode_banner_view` carries `bonus_credits_earned: 0` alongside the real calls counts.

#### Scenario: Completion view reports zero when off
- Given the modal opens with `bonusEarned` null · When it constructs · Then `game_mode_completion_modal_view` carries `total_bonus_earned: 0`.

#### Scenario: User property balance is zero when off
- Given bonuses are off · When results load · Then `game_mode_user_props_update` carries `game_mode_bonus_balance: 0` and the real `game_mode_calls_completed`.

#### Scenario: Bonus earned is not sent but the lead is recorded when off
- Given a persisted fired-set for the user and a newly credited lead · When `trackBonusCredited` runs with a null amount · Then no `game_mode_bonus_earned` is pushed and the lead id is appended to the fired-set.

#### Scenario: No fired-set write before the settings cache is loaded
- Given the public settings cache has not loaded yet and results return a newly credited lead · When results load · Then `trackBonusCredited` is not called and the fired-set is untouched; when the cache then loads with the flag "true" and amount "50" · Then `trackBonusCredited` runs once for that lead with amount 50.

#### Scenario: User property sync waits for the settings cache
- Given the public settings cache has not loaded yet and results return one credited lead · When results load · Then `gameModeUserPropsSync` is not called; when the cache then loads with the flag "true" and amount "50" · Then it is called once with `callsCompleted` 1 and `bonusBalance` 50.

#### Scenario: Banner view event waits for bonus data
- Given the banner has `resultsLoaded` true but its bonus inputs are not yet resolved (`bonusResolved` false) · When it renders · Then no `game_mode_banner_view` is sent; when `bonusResolved` turns true with `totalCredits` null (bonuses off) · Then the event is sent once with `bonus_credits_earned: 0`.

#### Scenario: User property sync fires once per results load
- Given the settings cache is already loaded with the flag "true" and amount "50" · When results load with one credited lead · Then `gameModeUserPropsSync` is called exactly once (the readiness replay does not re-fire it).

#### Scenario: Deferred analytics still fire when the settings fetch fails
- Given the public settings fetch fails terminally (timeout + retry exhausted) · When results load · Then the store reports settings resolved, the banner view event fires once with `bonus_credits_earned: 0`, and the user-property sync fires once with balance 0.

#### Scenario: Bonus earned is sent with the configured amount when on
- Given the same fired-set and newly credited lead · When `trackBonusCredited` runs with amount 75 and balance 150 · Then one `game_mode_bonus_earned` is pushed with `bonus_amount: 75` and `total_bonus_balance: 150`.

_Provenance:_ ISTL-7517 · `game-mode.data-layer.spec.ts` · unit
