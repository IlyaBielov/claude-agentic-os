# Capability: Lead details
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Details tab is first and default
The lead-details view SHALL render the Details tab as the first tab and open with it selected, with the Live Call Battle Card tab placed after it, reachable by click, and carrying no NEW badge.

#### Scenario: Opens on Details
- Given a wholesaler opens a purchased lead's details (any battle-card flag state)
- When the lead-details view renders
- Then the first tab is "Details", it is selected, and its content (Contact details first) is shown

#### Scenario: Battle Card reachable but not default
- Given the lead-details view is open on Details
- When the user clicks the "Live Call Battle Card" tab
- Then the battle card content renders; and the tab label shows no "NEW" badge

_Provenance:_ ISTL-7528 · verify · `/my-leads?page=1&open_order=<id>` — lead-details tab bar

### Requirement: Contact details is the default section
The Details tab SHALL render the Contact details section first (above Notes), with the "Contact details" nav button first in the section nav and marked active on open, while Notes remains reachable below and via its nav button.

#### Scenario: Contact details first on open
- Given a lead-details view opens on the Details tab
- When first paint settles
- Then the Contact details section (lead field table) is the first section on screen and the "Contact details" nav button is highlighted active

#### Scenario: Notes still reachable
- Given the Details tab is open on Contact details
- When the user clicks the "Notes" nav button
- Then the view scrolls to the Notes section and its button becomes active

#### Scenario: Consistent on reload and direct link
- Given a direct link `/my-leads?page=1&open_order=<id>` (or a reload of an open lead)
- When the page loads
- Then the same default applies: Details tab selected, Contact details section first

#### Scenario: Reopening the same lead resets the active section
- Given a lead-details panel was closed while the "Notes" nav button was active
- When the user reopens the same lead without a page reload
- Then the Details tab is selected, the panel is scrolled to the top, and the "Contact details" nav button is active (not the stale "Notes")

_Provenance:_ ISTL-7528 · verify · `/my-leads?page=1&open_order=<id>` — Details tab section nav

### Requirement: Property address in the header
The lead-details header SHALL display the opened order's property address above the tab bar — visible on every tab and section — whenever the order's form contains a non-empty, unlocked address, and SHALL omit the address line otherwise.

#### Scenario: Address shown
- Given a header receiving address "7102 qa bravo ave, Kingman, AZ 86401, USA"
- When it renders
- Then the address text is visible in the header (testid `lead-details-address`)

#### Scenario: Address absent or locked
- Given a header receiving an empty address or the value "locked"
- When it renders
- Then no address element is rendered (no empty placeholder)

#### Scenario: Revealing a withheld address updates the header
- Given a lead whose address field is withheld (`value: 'locked'`) and a user holding the `orders_list` credential
- When the user clicks "View" on the address row in the contact table
- Then the contact table shows the revealed address AND the header address line appears with the same text

#### Scenario: Withheld address is never printed as a heading
- Given a lead whose address field is withheld (`value: 'locked'`)
- When the lead-details view renders, on the Details tab and on the Info tab
- Then no element anywhere renders the literal string `locked`, and no address line is shown in the header

#### Scenario: Address persists across tabs and sections
- Given a lead with an address is open
- When the user switches to the Live Call Battle Card or Info tab, or scrolls to any Details section
- Then the address stays visible in the header above the tab bar

_Provenance:_ ISTL-7528 · verify · `/my-leads?page=1&open_order=<id>` — lead-details header (`lead-details-address`). ⚠ "Revealing a withheld address updates the header" is DECLARED but never runtime-proven: both `value: 'locked'` fixtures on stl-dev return `{"value":"locked"}` from `GET /api/orders/sensitive/<id>?type=address`, so the reveal write-back path has no certification.
