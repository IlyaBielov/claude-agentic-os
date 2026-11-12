# ISTL-7962 — Include Game Mode for free for Coupon Club and active AutoMatch members

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-11** · PR [#1005](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1005) → `dev` · branch `feature/ISTL-7962-include-game-mode-free-coupon` · commit `7478aa5ca`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Coupon Club members and users with an active AutoMatch program get Game Mode without a paid subscription. The frontend reads the `game_mode_included` flag from the `/api/auth/*` responses: with it the "Enter Game Mode" button shows in the header (and in the mobile menu), and the user enters Game Mode and stays in it with no charge. On `/game-mode-subscription` a user whose access is only the included one sees the note "Game Mode is included with your Coupon Club or AutoMatch membership." instead of the purchase landing. A user who also has a live paid subscription or trial keeps the subscription details with "Cancel subscription", without the purchase buttons.

## Why it was built this way
- **One flag, no rule on the frontend.** Whether a Coupon Club membership or an AutoMatch program counts is decided by the backend; the frontend only reads `game_mode_included`. `hasGameModeAccess` is true when the paid window is open or the flag is `true`, so the header, the mobile menu, the banner and the Game Mode guard pick it up without changes of their own.
- **The flag survives responses that do not carry it.** Only `/api/auth/*` responses include `game_mode_included`; enter, go-live, profile and subscription responses do not. `setUser` keeps the stored value when the key is absent and takes the payload value when it is present — otherwise the user would lose access right after entering Game Mode.
- **The subscription page stays for paying users.** Cancellation lives on that page, so a user with a live paid subscription or trial still sees the details. Purchase actions ("Activate", "Start paid plan now", the plan card) are hidden for included users, because the backend refuses start and upgrade for them.
- **Backend refusals correct a stale flag.** A 403 on enter sets the flag to `false` before the redirect to the purchase page; a 400 `game_mode_included` on start or upgrade sets it to `true` and the page switches to the note with no error dialog. In the admin view of another user's subscription the admin's own flag is not applied and the backend message is shown as before.
- **No refetch of the user after a membership change.** The flag updates on login, page reload, a cart purchase (which already refetches the user) and on the two refusals above. After buying Coupon Club on `/coupon-club`, or starting, pausing or stopping an AutoMatch program, the button appears or disappears after a page reload.
- **One wording for the note.** The text is a single constant (`GMS_INCLUDED_NOTE`), the same sentence the backend returns in the 400 message.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Included access, no paid Game Mode: "Enter Game Mode" in the header at desktop width and in the menu on mobile; a click enters Game Mode, "Turn off Game Mode" returns to live leads and the button is available again.
- `/game-mode-subscription`, included access only: the note in place of the purchase landing, no purchase buttons, no purchase request is sent.
- `/game-mode-subscription`, included access plus a live paid subscription or trial: subscription details with "Cancel subscription" and the same note; no "Activate", no "Start paid plan now", no plan card.
- Included access with an old inactive subscription: the note; "Activate" and the plan are not shown.
- Purchase started from a page that was open before the access appeared: the backend answers 400 `game_mode_included`, the page shows the note, no payment error dialog.
- Access lost: no button; `/game-mode` leads to the purchase landing. A 403 on enter redirects to `/game-mode-subscription`.
- Enter fails with a server error: the toast "Game mode is unavailable", the user stays where they were, no redirect to the purchase page.
- No included access: the purchase flow as before.

## Visual changes
One new block: the included note on `/game-mode-subscription` — a centred paragraph in place of the landing (same height and spacing as the page's error state), and an inline variant inside the subscription details. No mockup exists for it.

## Risk & regressions
- `hasGameModeAccess` is read by the header, the sidebar, the banner and the guards — a wrong flag would show or hide Game Mode everywhere at once. Without the flag in the payload everything behaves as before.
- An included user whose document still has `game_mode_enabled: true` with no `game_mode_exited_at` (a paid window that ended without "Go live") is taken from `/leads` into Game Mode by the existing live-only guard; "Go live" exits it.
- The first purchase request (`POST /api/game_mode_subscriptions`) is not refused for included users, so a purchase started from a stale tab leaves an empty subscription record without `date_end`; the page ignores such a record.
- Users who register and buy Coupon Club or start an AutoMatch program in the same tab get the button after a page reload (the register response carries no flag).

## How to verify
On `dev` (the backend part is deployed there):
1. A Coupon Club member without paid Game Mode: `/leads` shows "Enter Game Mode" in the header (1280) and in the opened menu (390); `POST /api/auth/token` returns `user.game_mode_included: true`.
2. Click the button: `POST /api/v2/user/game-mode/enter` → 200, `/game-mode` opens and stays open. "Turn off Game Mode" → `/leads`, the button is back.
3. The same user on `/game-mode-subscription` (1280 and 390): the note, no landing, no "Try Game Mode now" / "Start free trial"; `GET /api/game_mode_subscriptions/user` → 404, no create or start request.
4. A user with no Coupon Club and no active program (`game_mode_included: false`): no button; `/game-mode-subscription` shows the landing as before.
5. Checked with substituted responses (no such account on dev): an active AutoMatch program giving the same access; a trial plus included access showing "Subscription details" with "Cancel subscription"; an inactive old subscription showing the note; start answering 400 `game_mode_included`; enter answering 503 (toast, URL unchanged) and 403 (redirect to `/game-mode-subscription`).

Unit suite: 3720 tests pass, including new specs for the access rule, the flag surviving payloads without the key, the 403 / 500 handling on enter and the page view resolution.

## Context for whoever picks this up next
- `game_mode_included` comes only with `/api/auth/*`; never treat a user payload without the key as "no access" — `setUser` merges on purpose. `UserStore.login` replaces the user, and auth responses carry the flag, so that path is correct too.
- `resolveGmsView` in the subscription store is the single place that picks the page state (loading, error, details, included, landing); without the flag it must keep returning the pre-existing branches.
- A load error of the subscription record shows "Try again" for included users as well — a paid record with cancellation may be behind the error.
- The flag is the owner's: in the admin view (`/game-mode-subscription/:id`) the admin's own flag must not change what is shown for another user's record.

## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
- `src/app/pages/game-mode-subscription/included/gms-included.component.ts:12` — `GmsIncludedComponent` (`app-gms-included`)
- `src/app/pages/game-mode-subscription/details/gms-details.component.ts:31` — `GmsDetailsComponent` (`app-gms-details`) · shown on `/game-mode-subscription`, `/game-mode-subscription/:id`
- `src/app/pages/game-mode-subscription/game-mode-subscription.component.ts:26` — `GameModeSubscriptionComponent` (`app-game-mode-subscription`) · shown on `/game-mode-subscription`, `/game-mode-subscription/:id`
- `src/app/pages/game-mode-subscription/game-mode-subscription.store.ts:79` — `resolveGmsView`
- `src/app/modules/game-mode/store/game-mode.store.ts:148` — `GameModeStore`
- `src/app/core/store/user.store.ts:33` — `hasGameModeAccess`
- `src/app/core/interfaces/user.model.ts:9` — `IUserCards`

## Files changed
- **Added (4):** `game-mode-subscription.store.spec.ts`, `gms-included.component.html`, `gms-included.component.scss`, `gms-included.component.ts`
- **Modified (10):** `user.model.ts`, `user.store.spec.ts`, `user.store.ts`, `game-mode.store.spec.ts`, `game-mode.store.ts`, `gms-details.component.html`, `gms-details.component.ts`, `game-mode-subscription.component.html`, `game-mode-subscription.component.ts`, `game-mode-subscription.store.ts`

<details><summary>diffstat</summary>

```
 src/app/core/interfaces/user.model.ts              |  1 +
 src/app/core/store/user.store.spec.ts              | 35 +++++++++++++-
 src/app/core/store/user.store.ts                   |  5 +-
 .../game-mode/store/game-mode.store.spec.ts        | 51 +++++++++++++++++++--
 src/app/modules/game-mode/store/game-mode.store.ts |  6 +++
 .../details/gms-details.component.html             | 13 +++++-
 .../details/gms-details.component.ts               |  3 ++
 .../game-mode-subscription.component.html          | 43 +++++++++++-------
 .../game-mode-subscription.component.ts            |  2 +
 .../game-mode-subscription.store.spec.ts           | 53 ++++++++++++++++++++++
 .../game-mode-subscription.store.ts                | 52 +++++++++++++++++++++
 .../included/gms-included.component.html           |  8 ++++
 .../included/gms-included.component.scss           | 18 ++++++++
 .../included/gms-included.component.ts             | 15 ++++++
 14 files changed, 279 insertions(+), 26 deletions(-)
```
</details>
