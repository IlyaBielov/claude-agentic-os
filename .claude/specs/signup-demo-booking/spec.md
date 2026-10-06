# Capability: Signup Demo Booking
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: The signup Calendly demo widget mounts inside its own step and never leaks to the page body
The signup demo-booking step SHALL mount the Calendly inline widget inside its own container element
and SHALL NOT append Calendly nodes to `document.body`; on step teardown no Calendly widget SHALL
remain on subsequent routes.

#### Scenario: Widget init always targets the component's own container
- Given the signup-calendly step with register data (name, surname, email) present
- When the Calendly widget initializes
- Then the widget mounts inside the component's own host element (inside `<app-root>`), never as a
  direct child of `<body>`.

#### Scenario: Teardown leaves no stray body-level Calendly nodes
- Given a Calendly spinner/iframe that is a direct child of `<body>` (the leak signature)
- When the signup-calendly component is destroyed
- Then those direct-body Calendly nodes are removed, and any widget nested inside `<app-root>` is left untouched.

#### Scenario: New registrant reaching my-buy-box sees only the standard footer
- Given a brand-new buyer who has just gone through the signup demo-booking step
- When they land on `/deal-speed/my-buy-box` and scroll to the footer
- Then only the standard site footer renders — no Calendly booking widget appears below it.

_Provenance:_ ISTL-7356 · verify · signup-calendly step + `/deal-speed/my-buy-box` (PR #695)
