# Capability: Game Mode Access Control
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Game-mode users are confined away from the buyer DealSpeed marketplace
A user in Game Mode (`game_mode_enabled` && !`game_mode_exited_at`), regardless of role, SHALL NOT
reach the real DealSpeed marketplace or DS dashboard; every such navigation redirects to `/game-mode`.

#### Scenario: Game-mode buyer navigating to the marketplace
- Given a logged-in buyer whose user is in Game Mode
- When they navigate to `/deal-speed/properties`
- Then they are redirected to `/game-mode` and the real property list/map never renders.

#### Scenario: Game-mode buyer landing after login
- Given a buyer in Game Mode logging in (auth.guard routes buyers to `/deal-speed`)
- When the app finishes routing
- Then they end on `/game-mode` (Training-Mode banner, demo leads), not the live marketplace.

#### Scenario: Game-mode user opening the DS dashboard
- Given a user in Game Mode
- When they navigate to `/dashboard/deal-speed`
- Then they are redirected to `/game-mode`.

#### Scenario: Regression — normal buyer keeps the marketplace
- Given a buyer NOT in Game Mode (flag false or already exited)
- When they navigate to `/deal-speed/properties`
- Then the real DealSpeed marketplace loads normally (guard is a no-op).

#### Scenario: Regression — wholesaler game-mode gating unchanged
- Given a wholesaler in Game Mode
- When they navigate to `/leads` or `/my-leads`
- Then they are still redirected to `/game-mode` exactly as before.

_Provenance:_ ISTL-7125 · verify · `/deal-speed` + `/dashboard/deal-speed` routes (r6, PR #681)

### Requirement: Exiting Game Mode lands the user on their role home
When a user turns off Game Mode (go-live succeeds), the app SHALL navigate them to their role's
home surface — buyer → `/deal-speed`, wholesaler/other → `/leads` — with that surface's correct
menu (a buyer's menu SHALL include the DealSpeed entry) and the go-live success toast shown.

#### Scenario: Buyer exits Game Mode
- Given a logged-in buyer in Game Mode
- When they click Turn off Game Mode and the go-live call succeeds
- Then they land on `/deal-speed` (DealSpeed marketplace), the sidebar shows the buyer menu incl. DealSpeed, and the success toast appears.

#### Scenario: Regression — wholesaler exits Game Mode
- Given a logged-in wholesaler in Game Mode
- When they click Turn off Game Mode and the go-live call succeeds
- Then they land on `/leads` exactly as before, with the success toast.

_Provenance:_ ISTL-7125 · verify · go-live role-home nav (r7, PR #689)
