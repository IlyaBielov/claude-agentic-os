---
ticket: ISTL-7962
type: Task
generated: 2026-11-11T08:04:28+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7962 — Include Game Mode for free for Coupon Club and active AutoMatch members

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7962

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-11-06  |  **Updated:** 2026-11-10  |  **Labels:** —

## 🆕 Delta

- 🆕 **new comment** by Vladimir Timonin *(2026-11-10)*
- 🔀 status: BE IN PROGRESS → **FE In progress**
- 🔗 new PR #131 (MERGED)
- 🔗 new PR #130 (DECLINED)
- 🔗 new PR #996 (MERGED)

## Description

#### Context

Game Mode is sold as a separate subscription: $40/mo, collection game_mode_subscriptions. We want to give it for free to our most engaged buyers:

- users with an active Coupon Club subscription;

- users with an active AutoMatch program.

Today every Game Mode gate looks only at user.game_mode_end, which only the paid subscription flow writes. These users therefore don't see Game Mode unless they buy it.

#### Scope

Entitlement rule. Game Mode access is granted when any of these is true:

1. Paid or trial Game Mode: game_mode_end > now. This is the current behaviour and stays unchanged.

2. Active Coupon Club: coupon_club_end > now.

3. Active AutoMatch: the user has at least one AutoMatch program (collection subscriptions) that is not removed and meets the activity rule of AutobuyUtils.isAutobuyProgramActive(). That means:

- active: true (not paused or stopped);

- budget and stripe_card set;

- a positive base_lead_price, final_lead_price or custom_price (with use_custom_price);

- at least one geo rule (states, top cities or zips).

AutoMatch Coupon Club programs (autobuy_coupon_clubs) don't count as AutoMatch here. Those users already have Coupon Club, so they're covered by rule 2.

Included access is free. No Stripe subscription or game_mode_subscriptions document is created for it, and nothing is stored on the user.

How the AutoMatch part is checked. Live, at the moment of the access check, with no stored flag on the user:

hasGameModeAccess(user) =
game_mode_end > now                  // paid Game Mode, no query
|| coupon_club_end > now                // Coupon Club, no query
|| Autobuy.exists({ user, removed != true, ...activity rule })  // query only if both above are false

There is nothing to keep in sync: pausing, stopping or removing a program takes effect on the next check. subscriptions.user is indexed, and the query runs only for users without paid Game Mode or Coupon Club.

BE (ispeedtolead-be)

- Add one helper, hasGameModeAccess(user), implementing the rule above. Use it in place of hasActiveGameModeSubscription wherever the question is "may this user use Game Mode".

- Build the AutoMatch activity condition once as a Mongo query, in autobuy.utils.js next to isAutobuyProgramActive() and on top of hasActiveGeoRuleQuery(). Don't add yet another inline copy.

- Return the access result to FE in the user payload (e.g. game_mode_included: true | false), so FE doesn't duplicate the rule.

Monorepo (istl-monorepo)

- Extend UserUtil.hasActiveGameModeSubscription with the same rule. It is used by:

- user-service POST user/game-mode/enter and go-live (including the atomic re-check on game_mode_end);

- the lead-service demo-lead bonus.

- The AutoMatch part needs a lookup of the user's programs (collection subscriptions): a direct read or an s2s call to the service that owns it. The developer picks the approach; the activity rule must be identical to BE.

FE (ispeedtolead-fe)

- user.store.ts: hasGameModeAccess also accepts game_mode_included from the user payload. This turns on the "Enter Game Mode" banner, the menu entry and game-mode.guard for entitled users.

- Users with included access don't see the "buy Game Mode" CTA or the purchase landing (/game-mode-subscription). Instead they see a note that Game Mode is included with their Coupon Club or AutoMatch.

- When the membership ends (Coupon Club expires, the last AutoMatch program is paused or stopped, etc.) and the user has no paid Game Mode, access is gone. The menu entry and banner disappear, and a user in Game Mode is taken out of it by the existing guard on the next navigation or user refresh.

Current paid subscribers. Existing paid Game Mode subscriptions are left as is: we don't cancel or refund them, and users can cancel themselves. Only new purchases are blocked for users who already have included access.

#### Out of scope

- Cancelling, refunding or emailing current paid Game Mode subscribers.

- Changes to Game Mode pricing or the paid purchase flow.

- AutoMatch Coupon Club programs as a separate source of entitlement.

- User.is_fpm_active. This task doesn't read or fix it; its values are unreliable (written per program, not per user) and are a separate issue.

#### Technical notes

- Current gates that read only game_mode_end:

- BE: helpers/user.helper.js hasActiveGameModeSubscription;

- monorepo: libs/common/src/utils/user.util.ts, apps/user-service/.../game-mode/game-mode.service.ts, apps/lead-service/.../game-mode/game-mode.service.ts;

- FE: core/store/user.store.ts (hasGameModeAccess, isGameModeUser), core/guards/game-mode.guard.ts, sidebar.component, enter-game-mode-banner.

- The program-activity rule already exists as AutobuyUtils.isAutobuyProgramActive() in modules/autobuy/autobuy.utils.js. The inline Mongo copies in autobuy.controller.js have already drifted from it (see the ISTL-7545 note in autobuy.utils.js), so the new query must follow the helper, not those copies.

- Coupon Club check: helpers/user.helper.js hasActiveCouponClubSubscription and user-service hasActiveCouponClub.

- Don't write game_mode_end for included access. It stays the paid-subscription field, so the paid flow, Stripe webhooks and the expiry cron are not affected.

- Known gap: deleting all payment cards (payment2.js deleteAllPaymentMethodsInner) doesn't clear stripe_card on AutoMatch programs. Such a program still counts as active.

#### Acceptance criteria

1. A user with coupon_club_end in the future and no paid Game Mode sees Game Mode in the menu and the "Enter Game Mode" banner. They can enter Game Mode and go live, with no charge.

2. A user with at least one AutoMatch program that meets all activity conditions (not paused) gets the same access, with no charge.

3. A user whose only AutoMatch program is paused, stopped, removed, or has no budget, card, price or geo doesn't get included access.

4. A user with two programs, one active and one paused, keeps access. Pausing the second one too removes access (if there is no paid Game Mode or Coupon Club).

5. When Coupon Club expires, or the last active AutoMatch program is paused or removed, a user without paid Game Mode loses access. The menu entry and banner disappear, and opening /game-mode redirects them out.

6. A user with included access doesn't see the buy CTA. A user without it still sees the current purchase flow unchanged.

7. Existing paid Game Mode subscriptions keep working and billing as before.

8. POST user/game-mode/enter returns 200 (not 403 "Game mode subscription required") for a Coupon Club or active AutoMatch user without paid Game Mode, and 403 once that membership ends.

9. No new field is added to the user document for this feature.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Requirements
Business
Stakeholder
Solution

### Assigned BE
Vladimir Timonin

### Assigned FE
Ilya Bielov


## Development (PRs / branches — Jira dev panel)

- **#131** `MERGED` — ISTL-7962 - Include Game Mode for free for Coupon Club and active AutoMatch members
  - https://github.com/iSpeedToLead/istl-monorepo/pull/131  ·  `feature/ISTL-7962/include-game-mode-for-free` → `dev`  ·  updated 2026-11-10
- **#130** `DECLINED` — ISTL-7962 - Include Game Mode for free for Coupon Club and active AutoMatch members
  - https://github.com/iSpeedToLead/istl-monorepo/pull/130  ·  `feature/ISTL-7962/include-game-mode-for-free` → `dev`  ·  updated 2026-11-10
- **#996** `MERGED` — ISTL-7962 - Include Game Mode for free for Coupon Club and active AutoMatch members
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/996  ·  `feature/ISTL-7962/include-game-mode-for-free` → `dev`  ·  updated 2026-11-10
- branch `feature/ISTL-7962/include-game-mode-for-free` — iSpeedToLead/istl-monorepo

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-11-06)*
  - before: h2. Context

Game Mode is sold as a separate subscription: $40/mo, collection {{game_mode_subscriptions}}. We want to give it for free to our most engaged buyers:

* users with an active Coupon Club subscription;
* users with an active AutoMatch program.

Today every Game Mode gate looks only at {{u
  - after:  h2. Context

Game Mode is sold as a separate subscription: $40/mo, collection {{game_mode_subscriptions}}. We want to give it for free to our most engaged buyers:

* users with an active Coupon Club subscription;
* users with an active AutoMatch program.

Today every Game Mode gate looks only at {{u
- 👤 assignee changed 2× — latest Vladimir Timonin → **Ilya Bielov** by Vladimir Timonin *(2026-11-10)*

_Status: 6 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7545`

## Comments (chronological, full — raw)

- **Vladimir Timonin** *(2026-11-10)*: #### Done: backend (ispeedtolead-be, PR #996 (https://github.com/iSpeedToLead/ispeedtolead-be/pull/996), merged into dev)

- Included access means an active Coupon Club (coupon_club_end > now) or at least one active AutoMatch program. It is checked live and nothing is stored on the user. game_mode_end stays the paid / trial field (AC9).

- The AutoMatch activity rule is built once, as a Mongo query next to isAutobuyProgramActive() in modules/autobuy/autobuy.utils.js, on top of hasActiveGeoRuleQuery(). A parity test feeds the same programs to both.

- Every /api/auth response that returns the user now carries user.game_mode_included: true | false. That covers email login, Google, Facebook, Apple, checkToken, password setup and GHL SSO. The flag is true only for included access (Coupon Club or AutoMatch), not for paid Game Mode. If the lookup fails, the login still succeeds and the flag is false.

- POST /api/game_mode_subscriptions/start/:id and POST /api/game_mode_subscriptions/upgrade/:id refuse a user with included access before any charge. They answer 400 {{
{ type: 'game_mode_included', message: 'Game Mode is included with your Coupon Club or AutoMatch membership.' }
}}. Swagger is updated.

- Existing paid subscriptions and running trials are not touched (AC7). They keep billing, and the user can still cancel them with POST /api/game_mode_subscriptions/stop/:id.

- There is no combined hasGameModeAccess on the backend, because no backend code asks "may this user use Game Mode". The only reader of hasActiveGameModeSubscription is the paid-subscription cancellation, and it must stay paid-only.

#### Done: monorepo (istl-monorepo, PR #131 (https://github.com/iSpeedToLead/istl-monorepo/pull/131), approved, not merged yet)

- subscription-service owns subscriptions. It answers a new RMQ call, autobuy.hasActiveProgram.v1 with {{
{ userId }
}}: does the user have an active AutoMatch program? Its filter is the same as the backend query.

- UserUtil.hasGameModeAccess grants access for paid Game Mode or Coupon Club, read from the user document. The AutoMatch lookup runs only when neither applies.

- user-service POST user/game-mode/enter answers 200 for paid Game Mode, Coupon Club or an active AutoMatch program, and 403 "Game mode subscription required" otherwise (AC8). If subscription-service can't be reached, a user without paid Game Mode or Coupon Club gets a 5xx, not a 403. go-live does not require access.

- lead-service applies the same rule to the demo-lead bonus and to completion.

#### To do: frontend (ispeedtolead-fe)

1. core/store/user.store.ts: hasGameModeAccess becomes game_mode_end > now || game_mode_included. isGameModeUser, game-mode.guard, the sidebar, the header and enter-game-mode-banner all read it (AC1, AC2, AC5).

2. setUser must keep game_mode_included when an incoming payload omits it, the same way it keeps the other game_mode_* keys. Only /api/auth responses carry the flag; the enter response and getById don't. Without this, a Coupon Club or AutoMatch user loses access right after entering Game Mode, because the enter response is stored through setUser.

3. Users with included access don't see the buy CTA or the purchase landing (/game-mode-subscription) (AC6). They see a note that Game Mode is included with their Coupon Club or AutoMatch. The flag is a plain boolean, so pick the wording from coupon_club_end > now.

4. Keep cancellation reachable. Cancelling lives on /game-mode-subscription. A user who had a paid subscription or a running trial before getting included access must still be able to cancel it ("users can cancel themselves"). Otherwise a trial turns into the $40 subscription with no way to stop it from the UI.

5. Handle 400 type: 'game_mode_included' from start / upgrade. This happens on a page opened before access appeared. Show the "included" note instead of an error.

6. enter: a 403 goes to the purchase page as today. A 5xx shows an error or a retry and does not redirect to purchase.

7. Recommended, not required by the ticket: only /api/auth responses refresh the flag. After a Coupon Club purchase, or after an AutoMatch program is started, paused or stopped, call checkToken again. The menu entry and the banner then update without a reload.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 1/1
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 3 PR(s), 1 branch(es)
- [x] Custom fields scanned — 4 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 11 events, 1 content edit(s), 2 assignee move(s), 0 reopen(s), 6 status toggles
- [x] Attachments listed — 0 (downloaded after the parse)
- [x] Attachment context map — 0/0 referenced in ticket text
- [x] attachments/manifest.tsv written — 0 row(s)
- [x] Informal mention scan — 1 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — 5 change(s) vs the previous fetch
