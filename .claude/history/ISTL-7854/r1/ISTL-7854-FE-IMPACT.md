# ISTL-7854 — Show a Game Mode subscription icon next to the user's name for admins

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-12** · PR [#1014](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1014) → `dev` · branch `feature/ISTL-7854-show-game-mode-subscription-icon` · commit `a2952b169`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Admins could not tell from a user list who has Game Mode, and the Game Mode row of the Edit user modal showed an empty space where its icon should be (the gamepad glyph is not in the bundled FontAwesome subset). Now every admin table that renders the shared user name component shows a red Game Mode icon next to the name, on the same line as the Premium and Coupon Club icons, with the tooltip Game Mode subscriber, while the subscription has not ended. The Edit user modal shows the same Game Mode icon in its row, in the gold of the neighbouring rows.

## Why it was built this way
- One rule for who is a subscriber: the new `isGameModeSubscriber` pipe calls the existing `hasGameModeAccess()`, so the icon and the app's own Game Mode access never disagree (trial users included, no separate trial badge). Rejected: a second date comparison in the template.
- The icon is the app sprite symbol `closer-academy` (the one the sidebar uses for Game Mode) via `app-icon`, not a FontAwesome glyph: FontAwesome is being removed and its subset does not ship the gamepad.
- Red next to the name was asked for explicitly; the icon has its own class `game-mode-label` instead of reusing `premium-label`, so the gold of the other badges and of the modal stays unchanged.
- The sprite icon sits in an inline line of text; without `inline-block` + `vertical-align: -3px` its bottom lands on the text baseline and it renders a few pixels above the FontAwesome badges.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Admin, user whose `game_mode_end` is in the future: Game Mode icon next to the name, tooltip Game Mode subscriber.
- `game_mode_end` empty or in the past: no icon, no empty gap.
- Non-admins: as before (no subscription badges at all).
- Several subscriptions: Premium, Coupon Club and Game Mode stay on one line, also at 375 px width.

## Visual changes
- Admin user name (Users, Transactions, Premium details orders): new red two-tone Game Mode icon after the other subscription badges. No Figma frame; the icon is the sidebar's Game Mode icon.
- Edit user modal, Game Mode row: the empty icon slot now shows the same icon in gold.

## Risk & regressions
Small: the user name component is shared, but the change only adds one conditional badge for admins and a class scoped to that component. Other badges, the email line and click behaviour are untouched. No feature flag. When merging into dev, ISTL-7708 changed the same Edit user row (its sprite) — the conflict is resolved in the merge commit by keeping one icon.

## How to verify
1. Log in on dev as an admin, open Users and search a user with an active Game Mode subscription (for example one that also has Premium and Coupon Club).
2. The red Game Mode icon is next to the name, on the same line as the crown and the Coupon Club icon; hover shows Game Mode subscriber.
3. A user with an expired or missing Game Mode subscription has no icon.
4. Transactions and Premium details orders show the icon for the same users.
5. Click Details: the Game Mode row of the Edit user modal shows the icon.
Unit suite: green (user name component spec covers admin / non-admin, active / expired / missing end date).

## Context for whoever picks this up next
- Subscriber status must stay on `hasGameModeAccess()` (user store); do not compare `game_mode_end` by hand elsewhere.
- Do not bring the gamepad glyph back into the FontAwesome subset; icons come from the sprite via `app-icon`.
- The sprite symbol is two-tone (part of its paths use 40% fill opacity), so a solid colour renders partly pale; that is the symbol, not a CSS bug.
- Companies have no `game_mode_end` from the backend, so the badge does not appear there.

## Entry points
- `src/app/pages/admin/users/users-edit/users-edit.component.ts:145` — `UsersEditComponent` (`app-users-edit`)
- `src/app/shared/pipes/is-game-mode-subscriber/is-game-mode-subscriber.pipe.ts:8` — `IsGameModeSubscriberPipe`
- `src/app/shared/components/user-name/user-name.module.ts:34` — `UserNameModule`

## Files changed
- **Added (2):** `user-name.component.spec.ts`, `is-game-mode-subscriber.pipe.ts`
- **Modified (5):** `users-edit.component.html`, `users-edit.component.ts`, `user-name.component.html`, `user-name.component.scss`, `user-name.module.ts`

<details><summary>diffstat</summary>

```
 .../users/users-edit/users-edit.component.html     |  4 +-
 .../admin/users/users-edit/users-edit.component.ts |  2 +
 .../components/user-name/user-name.component.html  |  8 +++
 .../components/user-name/user-name.component.scss  |  9 +++
 .../user-name/user-name.component.spec.ts          | 66 ++++++++++++++++++++++
 .../components/user-name/user-name.module.ts       |  4 ++
 .../is-game-mode-subscriber.pipe.ts                | 12 ++++
 7 files changed, 104 insertions(+), 1 deletion(-)
```
</details>
