# Capability: Sidebar Support Center menu

> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Support Center menu order
The Support Center sidebar section SHALL list «Create support ticket» directly above «Refund a lead».

#### Scenario: Create support ticket renders first
- Given a logged-in user whose sidebar renders the Support Center menu
- When the menu items render
- Then exactly two tiles render, the first titled «Create support ticket» and the second titled «Refund a lead»

_Provenance:_ ISTL-7533 · `sidebar-menu.component.spec.ts` · unit

### Requirement: Create support ticket tile content
The «Create support ticket» tile SHALL render the same tile structure as «Refund a lead»: a sprite icon (`issue-create` from the single `icons.svg` sprite), the title, and the subtitle «Get help from support team».

_Was: the icon was the `issue-create` symbol from the `menu-icons` sprite (`/assets/icons/menu-icons.svg?ts=20261006#issue-create`)._

#### Scenario: Subtitle text and shared styling element
- Given the Support Center menu renders · When the «Create support ticket» tile is displayed · Then its subtitle element contains «Get help from support team» and uses the same subtitle element/class as the «Refund a lead» tile's subtitle

#### Scenario: Icon comes from the single sprite
- Given the Support Center menu renders · When the «Create support ticket» tile is displayed · Then its `<use>` href equals the imported sprite URL followed by `#issue-create` and contains no `menu-icons` and no `?ts=`

#### Scenario: Visual parity with the Refund a lead tile
- Given the running app with the sidebar expanded · When the two Support Center tiles are compared · Then the new tile matches the «Refund a lead» tile's box metrics, typography, and icon slot, and the icon glyph renders non-empty (no blank sprite slot)

Also touches: partnership-manager-banner — none of its requirements changes; «Help topics list» still has four items each with a decorative, AT-hidden leading icon, now rendered by `<app-icon>` (its unit spec `partnership-manager-banner.component.spec.ts` is not edited).

_Provenance:_ ISTL-7533 · `sidebar-menu.component.spec.ts` · unit · + verify · Support Center section, ticket screenshot 32869 · ISTL-7708 · `sidebar-menu.component.spec.ts` · unit · ISTL-7708 · verify · running app, sidebar expanded, Support Center

### Requirement: Create support ticket navigation
Clicking «Create support ticket» SHALL navigate to the same page as «Refund a lead», reusing the existing `/issue-create` route without a new route definition.

#### Scenario: Both tiles link to the same route
- Given the Support Center menu renders
- When the two tiles' links are inspected
- Then both anchors point to `/issue-create`

#### Scenario: Click lands on the Refund a lead page
- Given the running app
- When the user clicks «Create support ticket»
- Then the app shows the exact page «Refund a lead» opens (the issue-create page), with no console errors

_Provenance:_ ISTL-7533 · `sidebar-menu.component.spec.ts` · unit · + verify · `/issue-create` via `#create-support-ticket-item`

### Requirement: Tile visibility across roles
The «Create support ticket» tile SHALL be visible to all user roles, including admin.

#### Scenario: Admin user sees both Support Center tiles
- Given a logged-in admin user
- When the Support Center menu renders
- Then both «Create support ticket» and «Refund a lead» tiles are visible

_Provenance:_ ISTL-7533 · `sidebar-menu.component.spec.ts` · unit

### Requirement: Active state on the shared route
When the current URL is `/issue-create`, both Support Center tiles SHALL show the active state (the two tiles share one navigation target, and the URL is the only persisted navigation state).

#### Scenario: Both tiles active on issue-create
- Given the user is on `/issue-create` with no child submenu open
- When the Support Center menu renders
- Then both tiles carry the active class

_Provenance:_ ISTL-7533 · `sidebar-menu.component.spec.ts` · unit
