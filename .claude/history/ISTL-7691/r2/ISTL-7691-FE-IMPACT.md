# ISTL-7691 — Implement new filter Design to other user pages

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-12** · PR [#915](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/915) → `dev` (follow-up to [#908](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/908)) · branch `feature/ISTL-7691-implement-new-filter-design-other` · commit `0b3573f43`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
AutoMatch programs (`/auto-match`, `/subscriptions`), My Tickets (`/issues`, `/webview/issues`) and the admin QualityHub (`/lead-hub`) now use the same filter panel as LeadFeed and MyCRM: a search row, a quick-filter bar, a chips row with Clear all, an All filters modal and the sticky compact bar on scroll. The request each page sends to the backend is unchanged except where noted below.

**Update 2026-10-05 (PR #886, after QA):** the Weekend options in the AutoMatch All filters modal read Yes / No, and My Tickets' All filters now holds every filter on the page and is shown to every user.

**Update 2026-10-07 (PR #894, QA round 3):** on AutoMatch, County in All filters appears only once a state is picked and is cleared when the state is emptied; the Use ZIPs section has its info hint back; on QualityHub, Trusted form record and Abandoned read Yes / No inside All filters.

**Update 2026-10-08 (PR #902, QA round 4):** the Tags list (My Tickets) and the Providers list (QualityHub) in All filters open inside the modal instead of on top of it, so the list is no longer cut off, there is one scrollbar and Show results stays visible.

**Update 2026-10-09 (PR #908, QA round 5 — the ten points of the QA comment of 2026-10-08):**
- **Filters live in the URL on all three pages.** Applying a filter on AutoMatch, My Tickets or QualityHub writes it to the address bar; a reload, a shared link and browser Back / Forward restore exactly those filters. Before, these pages read a link once and never wrote back, so a reload lost the filters.
- **A link cannot apply a filter the user is not allowed to use.** Use ZIPs, ZIP codes and Disable reason (AutoMatch) need `subscriptions_list`; Unread needs `issues_list` and Tags needs `tags_managing` (My Tickets). For anyone else such a key in the URL is ignored: no chip, no count, not sent. The modal hides the same sections for the same credentials.
- **Use ZIPs asks for confirmation again** (the ISTL-6998 behaviour), but only when there is something to leave behind: turning it on with a State or County picked, or off with ZIP codes typed. Cancel keeps everything as it was.
- **State and County survive a ZIP round trip.** Turning Use ZIPs on parks the picked State and County instead of clearing them; they are not shown and not sent while ZIP mode is on, and come back when it is turned off.
- **AutoMatch Status is in All filters at every width** (it was missing on desktop), under County.
- **Rate comment is gone from My Tickets**, as on production since ISTL-7687; an old `?user_comment=` link is ignored.
- **`state` is the one deep-link key for states on every page.** `?states=GA` (plural) is no longer read on AutoMatch and QualityHub and is removed from the URL; `?state=GA` works on all three pages.
- **A search with a comma reads back unchanged** from the URL (`Kingman, AZ` stays `Kingman, AZ`; before this round it came back as `Kingman; AZ`). This also applies to LeadFeed and MyCRM.
- **One Back leaves the page.** Opening a filtered page no longer adds an extra history entry, on LeadFeed too; Back between two filter states still works.

**Update 2026-10-12 (PR #915, the two QA returns of 2026-10-12):**
- **QualityHub is closed to users without `leads_create` again.** Since PR #908 a client or wholesaler who typed `/lead-hub` stayed on the admin page (empty list, admin filters visible). The route now checks the credential before the page is created and sends such a user to `/leads`, as production does. No lead data was exposed: the backend never returned the admin list.
- **A provider link to QualityHub clears with one click.** `/lead-hub?provider=<id>` (the links on the provider admin page) now becomes `?page=1&providers=<id>` on arrival, and one × on the Provider chip removes the filter, the chip and the provider from the URL. Before, the first × only dropped `providers`, the chip came back, and `provider=` stayed in the URL.
- The branch also carries the latest `main` (merged 2026-10-12), because part of this ticket reached production with release 18.20.0.

The lines below describe the current behaviour.

- **AutoMatch:** quick bar State · Status; All filters holds Use ZIPs (admin, with an (i) hint), State, County (only once a state is picked), Status, Auto restart, Weekend, Action Required, Disable reason (admin). Weekend's options read Yes / No; the chip reads Weekend: Yes / Weekend: No. Switching ZIP mode asks for confirmation when it would hide something (see above).
- **My Tickets:** quick bar Product Category · Status · Autorefund plus All filters for everyone. All filters holds Product Category, Unread (left) and Status, Autorefund, Tags (right); Unread is shown only to `issues_list` holders and Tags only to `tags_managing` holders, so a customer's modal shows Product Category, Status and Autorefund. The Tags list opens inside the modal.
- **QualityHub:** quick bar State · Include hubtypes · Exclude hubtypes; Rejected leads is a toggle in the results bar (never a chip); All filters holds State, City population, Providers, Include/Exclude hubtypes, Reject Reason (only while Rejected is on) on the left and Verifying By, Orders, Trusted form record, Abandoned, Transcript, Type of property, Provider type on the right. Paging and opening or closing a lead keep the filters in the URL. Seller response, Chat unread messages, Last message from seller and Resurrected were removed on purpose at the request of the head of development (Sergey Maystrenko); this is not a regression.
- **Search hint:** on AutoMatch and My Tickets the hint and the (?) popover list what the backend actually searches for the user role.

## Why it was built this way
- **One shared panel, one page mapper each.** The pages reuse the search-filters module rather than re-skinning their own forms, so every page gets the same chips, modal, mobile layout and sticky bar. Each page keeps a small pure mapper (`toSubscriptionFilters`, `toIssueFilters`, `toLeadHubFilters`) from the panel snapshot to its existing request, so the backend contract did not move.
- **Per-entity config, not branches in templates.** What differs per page (quick fields, modal columns, toggles, URL keys, credential gates, role-specific hint words) is declared in the entity config. LeadFeed and MyCRM configs are unchanged.
- **Each page lists the URL keys it owns (2026-10-09).** A panel that reads the URL but never writes it loses the filters on reload and cannot produce a shareable link, so the three pages now write. Each declares an allow-list (`urlKeys`): only those keys hydrate filters, every other query parameter belongs to the page and is kept untouched when the panel writes (`open`, `page`, `user`, tracking parameters). The allow-list replaced the per-page deny-lists that kept growing (`user_comment`, `opened`, the four removed chat keys). LeadFeed and MyCRM have no list and keep their earlier hydration.
- **The role gate sits at the one door a URL comes through (2026-10-09).** The AutoMatch list endpoint (`GET /autobuy/all`) scopes a non-admin caller to their own programs and on purpose accepts the standard filter set there, `zips` and `disable_reason` included (`autobuy.controller.js`, self-scoped branch of `getAll`). So hiding a section in the modal was not enough: a link could still apply a filter the user has no control for. The credential map (`filterCredentials`) is read both by URL hydration and by the modal, so the two can never disagree.
- **The panel follows the URL continuously (2026-10-09).** It listens to the route's query parameters, not to the browser's popstate event: popstate misses an in-app link to the same page with other parameters. A change that touches only page-owned keys (paging, opening a lead) is ignored, and a change that came from the URL is never written back, so Back never creates a new entry.
- **The pinned compact bar writes through the router (2026-10-09).** It used to rewrite the address bar directly, which left the router holding the old URL; with the panel now following the URL, the next page change or lead open would have restored the old filters. It now navigates like the rest of the panel and keeps the scroll position.
- **The first write after opening a page replaces the history entry (2026-10-09).** Otherwise opening `/auto-match` added `?page=1` as a second entry and Back stayed on the same page. LeadFeed had the same double entry before and now behaves the same way.
- **One spelling for the states key (2026-10-09).** `state` is what the panel writes everywhere. The plural `states` existed only as an AutoMatch alias; nothing in the frontend or the backend produces a `?states=` link, so it was retired instead of being copied to QualityHub. Retired keys are declared per page (`retiredUrlKeys`) and removed from the URL on the first write.
- **ZIP mode parks the geography instead of clearing it (2026-10-09).** QA reported State and County lost after turning Use ZIPs on and off. The confirmation text changed accordingly: turning it on now says the states and counties are kept and come back; turning it off still says the typed ZIP codes are cleared. The dialog appears only when there is something to keep or lose, as on production.
- **Rejected leads is a results-bar toggle, not a chip.** Decided with the product owner to match LeadFeed. It is still sent as `rejected=true|false`; Reject Reason stays a normal chip.
- **My Tickets' All filters holds every filter, for everyone (2026-10-05).** The quick bar stays the one-click shortcut; with the three selects repeated in the modal it is never empty, so it is shown to every user and the support-only sections stay gated inside it.
- **Yes / No only inside the modal (Weekend 2026-10-05, Trusted form record and Abandoned 2026-10-07).** The section title already names the filter; the chip keeps the name, because a bare Yes chip would not say which filter it is.
- **AutoMatch County follows State (2026-10-07).** The pre-redesign panel showed County only once a state was picked; a county list of ~3k entries with nothing to narrow it is not usable. LeadFeed and MyCRM keep County visible without a state.
- **Tags and Providers lists open inside the modal (2026-10-08).** The modal body is the scroll container, so a list floating over it can only be clipped or cover the footer; the lists follow the pattern State and County already use. The shared `istl-select` scrolls the opened list into view only where the modal asks for it (`revealOnOpen`, off by default).
- **QualityHub access is checked on the route, not in the page (2026-10-12).** The page used to redirect from its constructor; once the filter panel started writing the URL on mount (PR #908), that first write cancelled the pending redirect and the user stayed on the page. A route guard runs before the page and its panel exist, so nothing can race it. The shared `credentialGuard` gained an optional `credentialRedirect` in the route data: QualityHub sends to `/leads` to match production, every other credential-gated route still lands on `/404`. The guard is wrapped in `withAuthReady`, so a hard refresh by an admin waits for the user to load instead of being bounced.
- **A deep-link alias is consumed, never carried (2026-10-12).** QualityHub accepts `provider` as an alias of `providers`. The alias was renamed for the filters but, not being in the page's URL allow-list, was also treated as a page-owned parameter and written back on every change, so the panel re-read it after the chip was removed. Alias keys are now dropped from the URL at the first write; the rule lives in the shared URL helper, so any future alias behaves the same. Only QualityHub declares an alias today.
- **Hint words follow the backend per role.** AutoMatch: everyone searches program name; `subscriptions_list` additionally matches program ID, tag and the owner's name/email/phone. My Tickets: subject, description, ticket ID and comments for everyone; `issues_list` adds the ticket owner's name/email/phone and tags.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Filters on the three pages apply the same way as on LeadFeed: quick-bar picks apply immediately; All filters applies on Show results; Reset all filters clears the draft. Every applied change is written to the URL.
- Reload, a copied link and Back / Forward restore the applied filters, chips and list on AutoMatch, My Tickets and QualityHub. One Back from a freshly opened filtered page returns to the previous page.
- A link with a filter the user may not use (for example `/auto-match?zips=30301` as a wholesaler, `/issues?unread=true` as a customer) loads without it: no chip, no count, the request does not carry it. The same link opened by an admin applies it.
- AutoMatch, admin: ticking Use ZIPs with a State or County picked opens Switch to ZIP codes? (Your selected states and counties will be kept and come back when you switch to States.). Cancel leaves the modal as it was; Switch to ZIPs hides State and County and shows the ZIP input. Unticking it with ZIP codes typed opens Switch back to States? (Your entered ZIP codes will be cleared.). With nothing to keep or lose there is no dialog.
- AutoMatch: State and County picked before turning ZIP mode on are back after turning it off; while ZIP mode is on they are neither shown as chips nor sent.
- AutoMatch: Status is in All filters on desktop, tablet and phone, under County; it is the same filter as the Status in the quick bar.
- My Tickets: no Rate comment filter anywhere; `?user_comment=true` is ignored.
- `/auto-match?states=GA` and `/lead-hub?states=GA` load unfiltered and the URL drops `states`; `?state=GA` filters on all three pages.
- QualityHub: paging and opening / closing a lead keep the filter keys in the URL and the chips on screen. With the bar pinned, a filter change survives the next page change or lead open.
- QualityHub without `leads_create` (client, wholesaler, agent): typing `/lead-hub` or following any link to it lands on `/leads` (or `/game-mode` for a user in Game Mode); the QualityHub panel never appears and no admin request is sent. Admins are not affected, including on a hard refresh.
- QualityHub from a provider page: the URL becomes `?page=1&providers=<id>` with the chip Provider: <name>; one × clears the chip, the list filter and the URL (`/lead-hub?page=1`).
- AutoMatch County, Weekend and the (i) hint, QualityHub Rejected leads / Trusted form record / Abandoned, and the Tags / Providers lists behave as described in the earlier updates.

## Visual changes
The three pages take the LeadFeed / MyCRM filter design (no separate Figma frame — the live LeadFeed and MyCRM panels are the reference). 2026-10-09: the Use ZIPs confirm dialog is the existing dialog from the old AutoMatch panel (same look, reworded on-text); AutoMatch All filters gains the Status section under County on desktop; My Tickets All filters loses the Rate comment section.

## Risk & regressions
- The shared panel changed, so LeadFeed and MyCRM are in the blast radius. Their configs did not change. Two things do reach them: a search containing a comma now reads back from the URL verbatim, and opening the page no longer adds a second history entry. Their hydration, chips, counts and Back / Forward were re-checked.
- The pinned compact bar now writes the URL through the router. On LeadFeed the scroll position stays put; on QualityHub the list reloads after a filter change and its height collapses for a moment, so the page scrolls up and the bar unpins — that comes from the list reload, not from the URL write.
- Links with `?states=` stop filtering on AutoMatch and QualityHub. No producer of such a link was found; bookmarks carrying it load unfiltered.
- The confirm dialog component moved from the admin subscriptions folder into the search-filters module; it had no other users.
- Known gap, unchanged by this ticket: LeadFeed and MyCRM have no URL allow-list or credential map, so admin-only keys in their links still hydrate (the modal hides those sections from non-admins).
- 2026-10-12: the shared `credentialGuard` now reads an optional `credentialRedirect`. None of the other ~40 credential-gated routes sets it, so they still land on `/404`.
- 2026-10-12: the lead card link View in QualityHub is shown to `leads_update` holders while the route requires `leads_create`; such a user (if any exists without `leads_create`) is now sent to `/leads`, the same as on production. The VA notification Show link to `/lead-hub?open=…` behaves the same way.
- No feature flags involved.

## How to verify
On `dev`:
1. As an admin open `/auto-match`, pick State Georgia in the quick bar → URL `?page=1&state=GA`, one request with `states=GA`. Reload → the Georgia chip and the filtered list are back. Pick Alabama too, press Back → only Georgia; Forward → both.
2. As a wholesaler open `/auto-match?zips=30301&disable_reason=true&state=GA` → only the Georgia chip, the request carries `states=GA` and neither `zips` nor `disable_reason`. The same link as an admin → ZIP mode, ZIP 30301 and Disable reason applied.
3. As an admin, AutoMatch → All filters: pick a State and a County, tick Use ZIPs → the Switch to ZIP codes? dialog; Cancel → nothing changed; tick again, Switch to ZIPs → ZIP input instead of State / County. Untick Use ZIPs → State and County are back with the same values. Type a ZIP, untick → Switch back to States? dialog.
4. AutoMatch → All filters on a 1440px window: Status is under County.
5. As a support user open `/issues` → All filters: no Rate comment. `/issues?user_comment=true&status=new` → only the Status chip. As a customer, `/issues?unread=true&tags=<id>` → no Unread or Tags chip.
6. `/lead-hub?state=CA` as an admin → change page, open and close a lead → the URL keeps `state=CA`, the chip stays. `/lead-hub?states=GA` → no chip, URL becomes `?page=1`.
7. `/leads`: pick a search suggestion with a comma (for example Kingman, AZ) → the box and the chip keep the comma, the request sends `search=Kingman, AZ`. Open `/leads` from the menu, press Back once → the previous page.
8. Regression: `/leads` and `/my-leads` filters, chips and toggles behave as before; `/my-leads` keeps its own URL keys only.
9. (2026-10-12) As a wholesaler or client open `/lead-hub` → you land on `/leads`; the QualityHub panel never shows, no `/leads/admin` request. As an admin, `/lead-hub` and a hard refresh → the page with its filter panel and one `/leads/admin` request.
10. (2026-10-12) As an admin open a provider page → the QualityHub leads link (`/lead-hub?provider=<id>`) → URL `?page=1&providers=<id>`, chip Provider: <name>. Click × once → chip gone, URL `/lead-hub?page=1`, the list shows all leads.
Unit suite: 973/973 green at PR #878; 1202/1202 on the merged tree of PR #886; 987/987 at PR #894; 995/995 at PR #902; 1045/1045 at PR #908; 1512/1512 at PR #915.

## Context for whoever picks this up next
- Entity configs: `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:40` (Lead Hub, `urlKeys` at `:102`, `retiredUrlKeys` at `:119`), `:276` (AutoMatch, `urlKeys` at `:340`, `filterCredentials` at `:353`, `zipsModeConfirm` at `:358`), Issues `urlKeys` / `filterCredentials` at `:417`–`:418`. The config fields are typed in `models/search-filters.models.ts:127`–`:157`.
- URL contract: `hydrateUrlFilters` (`utils/search-filters.utils.ts:755`) is the one door a URL comes through (alias rename → allow-list → credential gate → `handleFiltersFromApi`); `pageOwnedUrlParams` (`:782`) decides what the panel keeps untouched when it writes. A new filter key on these pages must be added to `urlKeys`, or it will neither hydrate nor be written.
- URL sync in the component: `handleQueryParams` on mount (`search-filters.component.ts:432`), `followUrl` for every later query change (`:489`, subscribed at `:190`), `handleRoute` for the write (`:513`). `moduleQuery` (`:461`) is the shared identity both sides compare; `urlDriven` (`:394`) stops a URL-driven hydration being written back; `mountSynced` (`:396`) makes the first write replace the history entry. Store side: one `hydrate` write replaces the applied set, so exactly one `filtersChanged` fires.
- ZIP mode: `applyZipsMode` (`utils/search-filters.utils.ts:824`) parks State / County; `filtersToAPI` and the chip labels skip parked geography while `use_zips` is on. The confirm flow and `canUse(key)` live in `components/filters-more/filters-more.component.ts:895`–`:906`; texts in `constants/search-filters.constant.ts:31`.
- QualityHub access (2026-10-12): the route at `core/components/main/main.routes.ts:64` carries `canActivate: [withAuthReady(credentialGuard)]` and `data: { credential: 'leads_create', credentialRedirect: '/leads' }`; the guard is `core/guards/credential.guard.ts:5` (redirect at `:14`). The page constructor no longer checks credentials — do not add a redirect back there, it races the panel's first URL write.
- Deep-link aliases (2026-10-12): `deepLinkAliasKeys` in the entity config (QualityHub: `provider → providers`) is renamed in `hydrateUrlFilters` (`utils/search-filters.utils.ts:760`) and skipped in `pageOwnedUrlParams` (`:789`), so an alias never survives the first write.
- QualityHub page navigations go through `navigateQuery` / `closeEditorQuery` (`pages/admin/lead-hub/lead-hub.component.ts:275`, `:284`) with `queryParamsHandling: 'merge'` and `scroll: 'manual'`, so the filter keys survive paging and the editor.
- Page mappers (request parity): `lead-hub-filters.utils.ts`, `auto-match-list-filters.utils.ts`, `issues-filters.utils.ts`; hosts react in `onFiltersChanged`.
- Toggle keys never chip (`getToggleKeys` in the store feeds `handleFiltersChipsLabel`); sibling-key rules run in `dropOrphanDependents`; County visibility is `countySectionVisible` in `filters-more.component.ts`.
- Selects inside the modal carry `filters-more__section--select` and `[revealOnOpen]="true"`; `revealOnOpen` lives in `shared/ui/form/istl-select/istl-select.component.ts`.
- Each host provides its own `SearchFiltersStore` instance, so filters never leak from `/leads`.
- Traps: hosts with `[skipUrlSync]="true"` (MyCRM, `/my-leads`) still hydrate on mount but never write or follow; a new `@case` must live in the right column loop of `filters-more.component.html`; the QualityHub modal has no County section. Writing the URL with `Location.replaceState` bypasses the router and makes `followUrl` revert the filters on the next host navigation — always navigate through the router.

## Files changed
- **Added (11):** `filters-bottom.component.spec.ts`, `filters-chip-group.component.spec.ts`, `search-filters.component.spec.ts`, `lead-hub-filters.utils.spec.ts`, `lead-hub-filters.utils.ts`, `auto-match-list-filters.utils.spec.ts`, `auto-match-list-filters.utils.ts`, `auto-match-list.component.spec.ts`, `issues-filters.utils.spec.ts`, `issues-filters.utils.ts`, `issues.component.spec.ts`
- **Modified (42):** `main.module.ts`, `issue.model.ts`, `issues.service.ts`, `leads.service.ts`, `filters-bottom.component.ts`, `filters-chip-group.component.ts`, `filters-more.component.html`, `filters-more.component.scss`, `filters-more.component.spec.ts`, `filters-more.component.ts`, `filters-search.component.spec.ts`, `filters-search.component.ts` _+30 more_
- **Renamed (3):** `zips-mode-confirm-dialog.component.html`, `zips-mode-confirm-dialog.component.scss`, `zips-mode-confirm-dialog.component.ts`
- **2026-10-12 (PR #915):** added `main.routes.spec.ts`, `credential.guard.spec.ts`; modified `main.routes.ts`, `credential.guard.ts`, `lead-hub.component.ts`, `search-filters.utils.ts`, `lead-hub.component.spec.ts`, `search-filters.utils.spec.ts`, `search-filters.component.spec.ts` (9 files, +78/−9).
- **Deleted (11):** `hub-type-filter.component.html`, `hub-type-filter.component.scss`, `hub-type-filter.component.ts`, `hub-type-filter.module.ts`, `lead-hub-providers-filter.component.html`, `lead-hub-providers-filter.component.scss`, `lead-hub-providers-filter.component.ts`, `zips-mode-confirm-dialog.component.html`, `zips-mode-confirm-dialog.component.scss`, `zips-mode-confirm-dialog.component.ts`, `zips-mode-confirm-dialog.model.ts`

<details><summary>diffstat</summary>

```
 .../store/search-filters.store.spec.ts             | 631 +++++++++++++-
 .../search-filters/store/search-filters.store.ts   | 140 ++-
 .../utils/search-filters.utils.spec.ts             | 490 ++++++++++-
 .../search-filters/utils/search-filters.utils.ts   | 321 ++++++-
 .../hub-type-filter/hub-type-filter.component.html |  26 -
 .../hub-type-filter/hub-type-filter.component.scss |  94 --
 .../hub-type-filter/hub-type-filter.component.ts   |  41 -
 .../hub-type-filter/hub-type-filter.module.ts      |  13 -
 .../admin/lead-hub/lead-hub-filters.utils.spec.ts  | 130 +++
 .../pages/admin/lead-hub/lead-hub-filters.utils.ts |  84 ++
 .../lead-hub-providers-filter.component.html       |  46 -
 .../lead-hub-providers-filter.component.scss       |  44 -
 .../lead-hub-providers-filter.component.ts         | 192 -----
 .../pages/admin/lead-hub/lead-hub.component.html   | 290 +------
 .../pages/admin/lead-hub/lead-hub.component.scss   |  34 +-
 .../admin/lead-hub/lead-hub.component.spec.ts      |  11 +-
 src/app/pages/admin/lead-hub/lead-hub.component.ts | 367 +++-----
 .../auto-match-list-filters.utils.spec.ts          |  75 ++
 .../auto-match-list-filters.utils.ts               |  84 ++
 .../auto-match-list/auto-match-list.component.html | 144 +---
 .../auto-match-list/auto-match-list.component.scss | 175 +---
 .../auto-match-list.component.spec.ts              | 195 +++++
 .../auto-match-list/auto-match-list.component.ts   | 171 ++--
 .../auto-match-list/auto-match-list.constants.ts   |  16 -
 .../pages/auto-match-list/auto-match-list.model.ts |   6 -
 .../pages/auto-match-list/auto-match-list.store.ts | 415 +++------
 .../zips-mode-confirm-dialog.component.html        |  12 -
 .../zips-mode-confirm-dialog.component.scss        |  19 -
 .../zips-mode-confirm-dialog.component.ts          |  15 -
 .../zips-mode-confirm-dialog.model.ts              |   6 -
 src/app/pages/issues/issues-filters.utils.spec.ts  |  83 ++
 src/app/pages/issues/issues-filters.utils.ts       |  79 ++
 src/app/pages/issues/issues.component.html         |  89 +-
 src/app/pages/issues/issues.component.scss         |  11 +-
 src/app/pages/issues/issues.component.spec.ts      | 292 +++++++
 src/app/pages/issues/issues.component.ts           | 260 +++---
 .../ui/form/istl-select/istl-select.component.html |  16 +-
 .../form/istl-select/istl-select.component.spec.ts |  93 +-
 .../ui/form/istl-select/istl-select.component.ts   |  12 +
 67 files changed, 7436 insertions(+), 2326 deletions(-)
```
</details>
