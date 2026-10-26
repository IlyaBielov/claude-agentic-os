
## round 3 · 2026-10-26T11:03:54+02:00
- src/app/core/components/main/main.routes.spec.ts — describe «Requirement: Dead route bookmarks-leads is gone»:
  - Scenario «Route table has no bookmarks-leads entry»: RED — `mainChild('bookmarks-leads')` is still defined (AssertionError, expected undefined). Guard (green by design): saved-leads/saved-properties stay declared.
  - Scenario «Admin direct navigation is blocked»: guard, green from the start (own) — saved-leads/saved-properties canActivate contains nonAdminGuard and an admin is redirected to /404.
- No stubs.
