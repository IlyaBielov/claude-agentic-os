# Capability: Game Mode Layout
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Game Mode layout reserves the pinned sidebar width
The app shell SHALL, while the user is in Game Mode on a desktop viewport (≥1200px), size the page container and the fixed header to the open-sidebar width regardless of the stored sidebar preference, so no page or header content sits under the sidebar.
#### Scenario: Collapsed preference carried into Game Mode
- Given a `game_mode_test` wholesaler outside Game Mode who collapsed the sidebar on `/leads`
- When they enter Game Mode and land on `/game-mode`
- Then the page container's left edge equals the sidebar's right edge (280px), its width is viewport − 280px, the header starts at 280px, and the "You're in Game Mode" banner and "Update your registered number" alert are fully visible.
#### Scenario: Collapsed preference restored on reload
- Given a user in Game Mode with `isOpenSidebar` stored as `"false"`
- When `/game-mode` is hard-reloaded at 1536px
- Then the page container starts at 280px and nothing is clipped on the left.
#### Scenario: Open preference is unchanged
- Given a user in Game Mode with `isOpenSidebar` stored as `"true"`
- When `/game-mode` renders
- Then the container starts at 280px exactly as before the fix.
#### Scenario: MyCRM and the lead drawer share the geometry
- Given the same collapsed-preference user
- When they open `/game-mode/my-crm` and then a demo lead's details drawer
- Then the page container starts at 280px and the drawer's left edge is flush with the sidebar's right edge, its width viewport − 280px.
#### Scenario: Mobile layout is unaffected
- Given a user in Game Mode
- When the viewport is below 1200px
- Then the sidebar is off-canvas and the page container spans 100% of the viewport, as today.

_Provenance:_ ISTL-7599 · verify · `/game-mode` · `/game-mode/my-crm` · QA screenshot 33420

### Requirement: Game Mode sidebar renders as open
The sidebar SHALL render its open state — full logo, item titles visible, no title tooltips — whenever it is pinned to the open width in Game Mode, regardless of the stored preference.
#### Scenario: Collapsed preference shows an open sidebar in Game Mode
- Given a user in Game Mode whose stored preference is collapsed
- When the sidebar renders on `/game-mode`
- Then it is 280px wide, shows the full wordmark logo and the "Leads" / "My leads" / "Affiliate program" titles, and hovering an item shows no tooltip.

_Provenance:_ ISTL-7599 · verify · `/game-mode` sidebar

### Requirement: Sidebar preference survives Game Mode
Game Mode SHALL NOT rewrite the stored sidebar preference; on exit the sidebar and the layout return to the stored state.
#### Scenario: Exit with a collapsed preference
- Given a `game_mode_test` wholesaler in Game Mode whose stored preference is collapsed
- When they turn Game Mode off and land on `/leads`
- Then the sidebar is 80px wide and the page container starts at 80px — the collapsed preference was preserved.

_Provenance:_ ISTL-7599 · verify · Turn off Game Mode → `/leads`

### Requirement: Layout follows the sidebar toggle outside Game Mode
Outside Game Mode the page container and header SHALL track the sidebar toggle — 80px when collapsed, 280px when open — on every shell page, as the reference behavior this fix matches.
#### Scenario: LeadFeed collapse and expand
- Given a wholesaler outside Game Mode on `/leads` (and `/my-leads`)
- When they collapse and re-open the sidebar with the top-left arrow
- Then the page container's left edge moves 280 → 80 → 280 and always equals the sidebar's right edge, with no clipping in either state.

_Provenance:_ ISTL-7599 · verify · `/leads` · `/my-leads`
