# Capability: Header saved-lists
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Saved-lists entry icon
The top-bar saved-lists entry, wherever it renders — i.e. for every role except `admin`, which does
not get the entry at all (see "Saved-lists entry hidden for admin") — SHALL render the bookmark
glyph, the same `bookmark-filled` asset family used by the lead "Add to list" action, filled on
desktop and outline on mobile, replacing the heart.

#### Scenario: Desktop filled bookmark
- Given a signed-in non-admin user and a viewport width of 1200px or more
- When the header saved-lists entry renders
- Then the icon resolves to `icons.svg#bookmark-filled` (and no heart icon is rendered)

#### Scenario: Mobile outline bookmark
- Given a signed-in non-admin user and a viewport width under 1200px
- When the header saved-lists entry renders
- Then the icon resolves to `icons.svg#bookmark-outline` (and no heart icon is rendered)

#### Scenario: Glyph unified with Add to list
- Given the lead details page with its "Add to list" bookmark visible
- When comparing it with the top-bar saved-lists icon
- Then both show the same bookmark glyph shape (per the ticket mockup), with the top-bar
  icon at 24px inside its existing chip

_Provenance:_ ISTL-7400 · verify · non-admin scoping (icon truth from ISTL-7381 · mockup image-20260724-065915.png)

### Requirement: Saved-lists entry slot parity
The saved-lists entry SHALL keep its existing chip box, count badge, and navigation
behavior unchanged after the icon swap.

#### Scenario: Badge and navigation preserved
- Given a signed-in wholesaler with at least one bookmarked lead
- When the header renders and the entry is clicked
- Then the red count dot is shown on the chip and clicking navigates to `/saved-leads`
  (`/saved-properties` for a buyer)

#### Scenario: Chip box metrics unchanged
- Given the header on desktop and on mobile
- When the entry renders with the bookmark icon
- Then the chip keeps its 38×38 (desktop) / 44×44 (mobile) box, background, radius, and
  colors with no layout shift against neighboring header items

_Provenance:_ ISTL-7381 · verify · header route /saved-leads

### Requirement: Saved-lists entry hidden for admin
The header saved-lists entry SHALL NOT render for a user with role `admin`, while remaining unchanged
for all other roles.

#### Scenario: Admin sees no saved-lists entry
- Given a signed-in user with role `admin`
- When the header renders (desktop width ≥1200px)
- Then no saved-lists entry (`data-testid="header-saved-lists-link"`) is in the header and the remaining header items keep their spacing with no stray divider or gap

#### Scenario: Admin sees no saved-lists entry on mobile
- Given a signed-in user with role `admin` on a viewport under 1200px
- When the mobile topbar renders
- Then no saved-lists entry is rendered in the topbar-right group

#### Scenario: Non-admin roles keep the entry
- Given a signed-in user with role `wholesaler`
- When the header renders
- Then the saved-lists entry renders with its bookmark glyph and count badge, and clicking it navigates to `/saved-leads`

_Provenance:_ ISTL-7400 · verify · running app as `ilya-admin@` vs `ilya-wholesaler@`, desktop ≥1200px + mobile topbar

### Requirement: Saved-lists pages inaccessible to admin
The saved-lists page routes (`/saved-leads`, `/saved-properties`) SHALL redirect a user with role `admin` to the 404 page instead of activating; `/bookmarks-leads` is no longer a route and lands every visitor on the wildcard 404 page.

_Was: the list named `/bookmarks-leads` as a third saved-lists route guarded by `nonAdminGuard`; ISTL-7711 r3 removed that route (product: Sergey Maystrenko 2026-10-26, Datadog RUM 0 views/30 days)._

#### Scenario: Admin direct navigation is blocked
- Given a signed-in user with role `admin`
- When they navigate directly to `/saved-leads` by URL
- Then the route does not activate and they land on `/404`

#### Scenario: Non-admin navigation is unaffected
- Given a signed-in user with role `wholesaler` (or `buyer`)
- When they navigate to `/saved-leads` (`/saved-properties`)
- Then the bookmarks page activates as it does today

#### Scenario: Saved leads page still renders after the route removal
- Given `ilya-wholesaler@` залогінений · When він відкриває `/saved-leads` · Then сторінка активується: кнопка «Back», заголовок «My list» і `app-leads-list` видимі, консоль без помилок

_Provenance:_ ISTL-7400 · verify · direct-URL `/saved-leads` + `/saved-properties` as `ilya-admin@`, then `ilya-wholesaler@` · ISTL-7711 · `main.routes.spec.ts` · unit · ISTL-7711 · `UI-LEAD-PAGE-03` · e2e
