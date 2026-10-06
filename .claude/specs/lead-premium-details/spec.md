# Capability: Lead Premium Details
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Unlogged public premium unlock
The lead-details component SHALL, when marked as an unlogged public surface and no user is authenticated, render a lead's premium params unlocked (never blurred) and merged with the free params into a single grid, provided the lead has premium params and is not an `agent` lead.

#### Scenario: Unlogged public lead with premium params shows one merged grid
- Given a lead with a non-empty `premium_details` (category not `agent`) and no authenticated user
- When the component renders with `publicUnlocked` set
- Then the single merged grid renders (`data-testid="lead-details-merged-grid"`) and the blurred hidden-premium upsell block is absent

#### Scenario: Empty premium params shows free params only, no blurred upsell
- Given an unlogged public lead with empty `premium_details` and `premium_exist=false` and no authenticated user
- When the component renders with `publicUnlocked` set
- Then only the free-params block renders and the blurred `!user()` upsell branch is suppressed

_Provenance:_ ISTL-7352 · verify · homepage `/` public feed (Certify skipped — no unit spec)

### Requirement: Unlogged public premium chrome is gray
The lead-details component SHALL drop the gold premium chrome (render gray icons) for the unlogged public unlocked state, matching the discontinued-cohort treatment.

#### Scenario: showPremiumChrome is false for unlogged public
- Given no authenticated user
- When the component renders with `publicUnlocked` set
- Then `showPremiumChrome()` is `false` (premium rows render with `isPremium=false` → gray)

_Provenance:_ ISTL-7352 · verify · homepage `/` public feed (Certify skipped — no unit spec)

### Requirement: Authenticated users unaffected by publicUnlocked
The lead-details component SHALL ignore the `publicUnlocked` input when a user is authenticated, leaving the logged-in premium and discontinued-cohort behavior unchanged.

#### Scenario: Authenticated user ignores publicUnlocked
- Given an authenticated user whose `premium_end` is not the discontinued sentinel
- When the component renders with `publicUnlocked` set
- Then `isMergedParamsGrid()` is `false` and `showPremiumChrome()` is `true` (unchanged logged-in render)

#### Scenario: Discontinued cohort still merged and gray
- Given an authenticated user with `premium_end === DISCONTINUED_PREMIUM_END` and a lead with premium params
- When the component renders (with or without `publicUnlocked`)
- Then `isMergedParamsGrid()` is `true` and `showPremiumChrome()` is `false` (existing cohort behavior preserved)

_Provenance:_ ISTL-7352 · verify · homepage `/` public feed (Certify skipped — no unit spec)

### Requirement: Public surfaces render premium unlocked gray single-list
The homepage public feed and the first-time (registration-via-purchase) page SHALL render lead premium details for unlogged visitors as an unlocked, gray, single-list grid matching the discontinued cohort.

#### Scenario: Homepage feed (unlogged) shows gray one-list premium
- Given an unlogged visitor on the homepage feed (`/api/leads/public`)
- When leads with premium params load
- Then each card shows premium params merged into one gray list, no blur

#### Scenario: First-time page (unlogged) shows gray one-list premium
- Given an unlogged visitor on the first-time page (`/api/leads/first-time`)
- When leads with premium params load
- Then each card shows premium params merged into one gray list (not the prior gold two-column render)

_Provenance:_ ISTL-7352 · verify · homepage `/` + first-time page (Certify skipped — no unit spec)

