# Capability: AutoMatch Notification Settings
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Unmatched-lead webhook URL configuration
The AutoMatch settings "Events and errors notifications" section SHALL expose a single always-visible
"Send not matched information on webhook" URL field, bound to the setting slug
`subscription_lead_not_match_notice_webhook`, that loads its saved value, persists edits, and rejects
an invalid URL on save. A non-empty value enables the backend "Lead Not Matched" webhook (presence-
driven, no toggle).

#### Scenario: Field is visible in the notifications section
- Given an admin on Settings → AutoMatch
- When the "Events and errors notifications" panel is expanded
- Then a "Send not matched information on webhook" URL field is shown right after the
  "lead not matched by params" e-mails field

#### Scenario: Existing saved value loads into the field
- Given the setting `subscription_lead_not_match_notice_webhook` has a stored value
- When the settings page loads
- Then that value is populated in the webhook URL field

#### Scenario: A valid URL saves
- Given the admin enters a valid URL (e.g. https://example.com/webhook)
- When the settings are saved
- Then the value persists to the `subscription_lead_not_match_notice_webhook` setting (create if new, edit if it existed)

#### Scenario: An invalid URL blocks save
- Given the admin enters an invalid URL
- When they attempt to save
- Then save is blocked and the field is flagged as an invalid format

_Provenance:_ ISTL-7227 · manual QA · mockup 30708 / route `/settings` AutoMatch (Certify skipped — no unit spec)
