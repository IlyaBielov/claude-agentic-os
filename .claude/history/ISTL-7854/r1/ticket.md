---
ticket: ISTL-7854
type: Task
generated: 2026-11-10T08:35:17+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7854 — Show a Game Mode subscription icon next to the user's name for admins

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7854

**Type:** Task  |  **Status:** Ready for FE  |  **Priority:** Medium
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-10-21  |  **Updated:** 2026-10-26  |  **Labels:** —

## Description

#### Context

Admins see small icons next to a user's name that show which paid subscriptions the user has: Premium (crown), Coupon Club (ticket), DealSpeed, Elite ("E"). They appear everywhere the shared user name component is used: Users list, orders, transactions, refunds and other admin tables.

Game Mode is a paid subscription too, but it has no icon. To see if a user has it, an admin has to open the user's profile or the Game Mode Subscriptions list.

The same gap shows up in the admin "Edit user" modal, where admins extend subscriptions: the Premium, Coupon Club and DealSpeed rows have icons, but the Game Mode row shows an empty space instead of one.

#### Scope

FE only:

- Add a Game Mode icon to the shared user name component, next to the other subscription icons, shown to admins only (same rule as the other icons).

- Show it when the user has an active Game Mode subscription: game_mode_end is in the future. This includes users on a trial, and they get the same icon.

- Tooltip: "Game Mode subscriber".

- Add an isGameModeSubscriber pipe in the same style as isCouponClub / isDealspeedSubscriber. It can reuse the existing hasGameModeAccess() helper from core/interfaces/user.model.ts.

- Admin "Edit user" modal (pages/admin/users/users-edit/users-edit.component.html): the Game Mode row has no icon, while Premium, Coupon Club and DealSpeed rows do. Replace the FontAwesome fa-gamepad there with the same Game Mode app-icon used next to the user's name.

#### Out of scope

- Backend changes. game_mode_end is already returned with the user in admin lists (ispeedtolead-be/utils/userFields.js).

- A separate icon or tooltip for trial users.

- A separate "Game Mode" filter toggle in the admin Users list.

- Redesigning the existing subscription icons.

#### Technical notes

- Component: ispeedtolead-fe/src/app/shared/components/user-name/user-name.component.html.

- Existing pipes to copy from: shared/pipes/is-coupon-club, shared/pipes/is-dealspeed-subscriber.

- Icon: use the app-icon component, not FontAwesome. The admin sidebar already uses closer-academy for "Game Mode Subscriptions". The designer confirms the final icon.

- Whether the user has entered or exited Game Mode (game_mode_enabled / game_mode_exited_at) does not matter here. The icon shows that the subscription is paid, not that the user is in Game Mode right now.

- Why the Game Mode icon is missing in the "Edit user" modal: FontAwesome is self-hosted as a subset of the icons that were in use when it was built (ISTL-7127, 4bbd4e9799, June 29). The Game Mode row was added later (ISTL-7641, 2cfd5656f, Sep 21) with fas fa-gamepad, which is not in src/assets/fontawesome/webfonts/fa-solid-900.woff2, so it renders as an empty space. Don't add it back to the FontAwesome subset: FontAwesome is being removed in ISTL-7708.

#### Acceptance criteria

1. In the admin Users list, a user with game_mode_end in the future has a Game Mode icon next to their name, alongside any other subscription icons.

2. Hovering over the icon shows the tooltip "Game Mode subscriber".

3. A user whose game_mode_end is empty or in the past has no Game Mode icon.

4. The icon appears in every admin table that uses the shared user name component (e.g. Users, Orders, Transactions), not only in the Users list.

5. Non-admin users never see the icon.

6. A user with several subscriptions (e.g. Premium + Coupon Club + Game Mode) shows all the icons in one row, and the layout does not break.

7. In the admin "Edit user" modal, the Game Mode row shows the Game Mode icon, the same way the Premium, Coupon Club and DealSpeed rows show theirs.

#### Possible conflicts

- ISTL-7708 (FE In progress) — (assumed, branch does not touch these files yet) it moves all icons to a single sprite and removes FontAwesome. The subscription icons in shared/components/user-name/user-name.component.html and pages/admin/users/users-edit/users-edit.component.html are FontAwesome, so both tasks will edit the same markup. Use app-icon for the new icon so 7708 has nothing to migrate.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
To Do

### Requirements
Business
Stakeholder
Solution

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **блокує** `ISTL-7708` — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule *(Ready for Deploy on STG)*

### `ISTL-7708` — [Refactor&Optimization] One icon system: single sprite, replace mat-icon / FontAwesome / app-svg-icons, lint rule

**блокує**  |  Task  |  Ready for Deploy on STG  |  пріоритет Medium  |  Ilya Bielov

#### Context

The codebase has five ways of rendering an icon, and each one costs a request or a chunk. Icons rendered through app-icon come from 14 separate sprites in src/assets/icons (400 KB in total; menu-icons.svg alone is 135 KB for 73 symbols — unoptimized paths straight from an editor). 200 of the 419 <app-icon> usages pass file="…" (lucide-icons 59, header-icons 33, automatch-icons 22, icons 22, base-icons 21, lead-item-icons 17, menu-icons 12, the rest minor), and 6 more use a dynamic [file]. 31 id}}s are duplicated across files with different drawings ({{plus ×5, wallet ×4, settings / close / chevron-right / question / minus / phone / heart / cart ×3). The browser fetches each …

**Acceptance criteria:**
1. grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l → 0; ls src/assets/icons → 1 (or 2) files; grep -rn "assets/icons/" src shows no reference to a deleted sprite.

2. ls -l src/assets/icons — the whole set is 120–180 KB.

3. DevTools Network on /leads → /auto-match → /game-mode → admin: one icons.svg request per session, then from cache; no empty icon anywhere.

4. Verification script: every name= in the templates has a symbol in the sprite; every symbol is used at least once.

5. grep -rl 'app-svg-icons|SvgIconsComponent' src/app returns 0 files; the svg-icons folder no longer exists.

6. grep -rEo '<mat-icon\b' src/app | wc -l → 0; grep -n 'Material+Icons' src/index.html → 0. …

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34226` image-20261021-081255.png — image/png — 20068 B — Description #1

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-10-21)*
  - before: h2. Context

Admins see small icons next to a user's name that show which paid subscriptions the user has: Premium (crown), Coupon Club (ticket), DealSpeed, Elite ("E"). They appear everywhere the shared user name component is used: Users list, orders, transactions, refunds and other admin tables.


  - after:  h2. Context

Admins see small icons next to a user's name that show which paid subscriptions the user has: Premium (crown), Coupon Club (ticket), DealSpeed, Elite ("E"). They appear everywhere the shared user name component is used: Users list, orders, transactions, refunds and other admin tables.


- **description** edited by Sergey Maystrenko *(2026-10-21)*
  - before: h2. Context

Admins see small icons next to a user's name that show which paid subscriptions the user has: Premium (crown), Coupon Club (ticket), DealSpeed, Elite ("E"). They appear everywhere the shared user name component is used: Users list, orders, transactions, refunds and other admin tables.


  - after:  h2. Context

Admins see small icons next to a user's name that show which paid subscriptions the user has: Premium (crown), Coupon Club (ticket), DealSpeed, Elite ("E"). They appear everywhere the shared user name component is used: Users list, orders, transactions, refunds and other admin tables.


- **description** edited by Sergey Maystrenko *(2026-10-21)*
  - before: h2. Context

Admins see small icons next to a user's name that show which paid subscriptions the user has: Premium (crown), Coupon Club (ticket), DealSpeed, Elite ("E"). They appear everywhere the shared user name component is used: Users list, orders, transactions, refunds and other admin tables.


  - after:  h2. Context

Admins see small icons next to a user's name that show which paid subscriptions the user has: Premium (crown), Coupon Club (ticket), DealSpeed, Elite ("E"). They appear everywhere the shared user name component is used: Users list, orders, transactions, refunds and other admin tables.


- 👤 assignee changed 1× — latest — → **Ilya Bielov** by Sergey Maystrenko *(2026-10-21)*

_Status: 5 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Informal ticket mentions (not formal links)

- `ISTL-7127`
- `ISTL-7641`

## Comments (chronological, full — raw)

_(none)_

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 0/0
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 0 PR(s), 0 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 3 kept, 2 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 15 events, 3 content edit(s), 1 assignee move(s), 0 reopen(s), 5 status toggles
- [x] Attachments listed — 1 (downloaded after the parse)
- [x] Attachment context map — 1/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 0 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 2 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
