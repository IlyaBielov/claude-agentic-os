# Capability: Balance burnout warning
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Burnout data retrieval
The FE SHALL fetch burnout data from `GET /users/balances` whenever an authenticated user state is emitted, and SHALL derive the burnout warning solely from that response — never from fields on the serialized User object.

#### Scenario: Fetch on user emission
- Given an authenticated user in the store
- When the user state (re)emits (login, token check, post-purchase refresh)
- Then `GET /users/balances` is requested once and the store holds the typed response

#### Scenario: Unrelated user patches do not refetch
- Given burnout data is already loaded
- When the user object is patched without any balance change (banner dismissal, A/B variant assignment, onboarding flag)
- Then no new request is made and the displayed warning is unchanged

#### Scenario: Logout clears burnout state
- Given burnout data is loaded
- When the user state emits null (logout)
- Then no request is made and the stored balances reset to null, hiding the warning

#### Scenario: Endpoint failure degrades silently
- Given the balances request errors
- When the response is an error
- Then the warning is hidden, no raw error reaches the component, and a subsequent user emission triggers a fresh fetch

_Provenance:_ ISTL-7378 · verify · header balance dropdown, network log

### Requirement: Burnout warning visibility
The burnout warning — the wallet pill's expiry chip on both viewports and, on surfaces embedding the full balance card, the card's warning line — SHALL show only when BOTH `next_burnout_amount` AND `next_burnout_days` are non-null, and only when the displayed bonus balance belongs to the authenticated user. With any null field no chip element exists and no space is reserved for it; the pill's `min-height` floor keeps its height identical in both states on both viewports.
_Was: the chip rendered on the desktop pill only; the narrow header's pill rendered no chip in either state._
#### Scenario: Chip shown for a pending burnout
- Given the endpoint returns a non-null burnout amount and day count · When the desktop wallet renders · Then the expiry chip is visible on the amount's own line, rendered inside the Sale-leads value element immediately after the figure
#### Scenario: Chip shown on the narrow header pill
- Given the same response at a viewport below 1200px · When the mobile pill renders · Then `wallet-burnout-chip` is rendered inside the Sale-leads value element after the figure, in the badge appearance
#### Scenario: Any null burnout field hides the chip with no reserved space
- Given the endpoint returns null burnout fields · When the wallet renders on either viewport · Then no chip element exists, the value line shrinks to the amount alone, and the pill height is identical to the with-chip state
#### Scenario: Any null burnout field hides the card line
- Given the same null response on a surface embedding the full card (top-up page, cart, checkout header, or the balances modal) · When the card renders · Then no warning line is rendered and the slot collapses to zero height
#### Scenario: Company-member context suppresses the warning
- Given a selected company whose owner is NOT the authenticated user · When the wallet and card render · Then neither the chip nor the card line is shown
#### Scenario: Company-owner context keeps the warning
- Given a selected company whose owner IS the authenticated user · When the wallet renders · Then the chip is shown

_Provenance:_ ISTL-7524 · `balances.store.spec.ts` · `header-balance.component.spec.ts` · unit · ISTL-7565 · `header-balance.component.spec.ts` · unit

### Requirement: Burnout warning content
The burnout warning SHALL read "`<amount>` burns in `<N>` day(s)" · "`<amount>` burns tomorrow" ·
"`<amount>` burns today", the tier derived from the **local-calendar-day difference** between
`next_burnout_date` and the store's coarse time signal — both truncated to local midnight
(`Math.round` of the midnight-to-midnight difference, DST-safe): a difference of 0 or negative (an
overdue burn) → today; exactly 1 → tomorrow; otherwise the N-days form using `next_burnout_days`
verbatim from the API (the BE's `Math.max(1, …)` clamp deliberately left in place). Urgency SHALL be
derived from the effective day count (today = 0, tomorrow = 1, else N): safe (green) above 14 days,
warning (amber) at 14 or fewer, critical (red) at 2 or fewer.

_Was: "expires" copy, with today/tomorrow derived from rolling ≤24h / ≤48h windows against the time signal._

#### Scenario: N-days tier from the API
- Given an amount of 12 and `next_burnout_days` of 17 with a date more than one calendar day past tomorrow · When the warning renders · Then it reads "$12 burns in 17 days" in the safe (green) treatment, the day count taken from `next_burnout_days` rather than re-derived from the date

#### Scenario: Tomorrow is the next local calendar day even when under 24 hours away
- Given a `next_burnout_date` early on the next local calendar day (e.g. local midnight + 1 minute, well under 24h from a typical now) · When the warning renders · Then it reads "$`<amount>` burns tomorrow" in the critical (red) treatment — never "today"

#### Scenario: Today is the current local calendar day only
- Given a `next_burnout_date` before the upcoming local midnight — or already past (overdue) · When the warning renders · Then it reads "$`<amount>` burns today" in the critical (red) treatment

#### Scenario: Under 48 hours away but two calendar days out is the N-days tier
- Given a `next_burnout_date` early on the day after tomorrow (local midnight + 2 days + 1 minute, under 48h from a typical now) and a non-null `next_burnout_days` · When the warning renders · Then it reads "burns in `<N>` day(s)" — not "tomorrow"

#### Scenario: Threshold boundaries
- Given day counts of 15, 14, and 2 (dates two or more calendar days out where applicable) · When each warning renders · Then 15 is safe (green), 14 is warning (amber), and 2 is critical (red)

#### Scenario: Missing burnout date keeps the day-count wording
- Given a non-null amount and day count but a null `next_burnout_date` · When the warning renders · Then it reads "burns in `<N>` day(s)" from `next_burnout_days` (singular "1 day" when N is 1) — a missing date never costs the user the notice

#### Scenario: Tier re-derives while the tab stays open
- Given a loaded burnout whose `next_burnout_date` crosses the local-midnight boundary while no user or balance patch fires · When the store's coarse time signal advances past that boundary · Then `burnoutWarning()` re-derives — the tier moves from tomorrow to today — without any new network request

_Provenance:_ ISTL-7524 · `balances.store.spec.ts` · `burnout-label.component.spec.ts` · unit

### Requirement: Burnout warning presentation
The burnout warning SHALL render as a clock-icon chip on the Sale-leads amount's own line — nested inside the value element, centred against the figure, 6px from it — on the wallet pill of BOTH viewports: plain coloured text on the desktop pill, the tinted badge appearance on the narrow header's dark pill; inside a polite live region so late arrival is announced. On every surface embedding the full balance card it SHALL remain a clock-icon line under the Sale leads row. Both renderings SHALL come from one shared label component and color SHALL never be the only signal.
_Was: the narrow header's own pill carried no burnout chip at all._
#### Scenario: Wallet chip placement and grouping
- Given a pending burnout · When the desktop wallet renders · Then the chip renders on the amount's line, inside the value element, led by an 11×11 clock icon, and the pill's 56px `min-height` holds across the with-chip and chip-less states
#### Scenario: Narrow pill chip placement
- Given a pending burnout at a viewport below 1200px · When the mobile pill renders · Then the badge chip sits on the amount's line right after the figure with the 11×11 clock icon, and at ≤374px a chip that would overflow wraps beneath the amount instead of clipping
#### Scenario: Full-card surfaces keep the warning line
- Given the same user on the top-up balance page · When the card renders · Then the clock-icon warning line appears under the Sale leads balance row with the "burns" copy ladder
#### Scenario: Late-arriving chip is announced
- Given a screen-reader user whose focus has moved past the header · When the balances response resolves after first paint and the chip appears · Then it is announced via a polite live region

_Provenance:_ ISTL-7524 · `balance.component.spec.ts` · unit · verify (chip placement, mockup in ticket) · ISTL-7565 · verify · narrow header `/leads` @390px vs Figma (rounds 1–7, 2026-09-07)

### Requirement: Wallet balance visibility
The header wallet SHALL always display the Money amount and the Sale leads amount directly in the wallet pill on every viewport — the desktop pill (≥1200px) and, in a dark-themed pill, the narrow header (<1200px) — visible without hover or tap, labelled "Money" / "Sale leads" on the narrow header with the Sale-leads label passed through the A/B rename pipe, and SHALL NOT render a "Total balance" tap target nor a balance-breakdown dropdown for users without a pending affiliate bonus.
_Was: the narrow header showed a single "Total balance" tap target (sum of both amounts) with no inline Money/Sale-leads segments._
#### Scenario: Both amounts always visible
- Given an authenticated non-affiliate user with a money balance of $167 and a Sale leads balance of $600 · When the header renders on desktop · Then the wallet pill shows a "Money balance" segment reading $167 and a "Sale leads balance" segment reading $600, with no hover required
#### Scenario: Narrow header shows both amounts inline
- Given the same user at a viewport below 1200px · When the header renders · Then the mobile pill shows a Money segment reading $167 and a Sale leads segment reading $600 (`wallet-money-balance` / `wallet-sale-leads-balance`), and no "Total balance" element exists in the DOM
#### Scenario: No dropdown for non-affiliate users
- Given a user whose `affiliate_bonus_pending` is false or absent · When the desktop wallet is hovered anywhere · Then no breakdown dropdown exists in the DOM (the dropdown branch is not rendered at all, not merely hidden)
#### Scenario: Sale leads label follows the A/B rename
- Given a user in the "Non-exclusive" GrowthBook cohort · When the wallet renders on desktop or on the narrow header · Then the Sale-leads label reads "Non-exclusive leads balance" (desktop) / "Non-exclusive leads" (narrow), via the same rename pipe the balance card uses
#### Scenario: Narrow pill matches the mockup
- Given the narrow header at 390px · When the wallet renders · Then the pill is a bordered dark card with a Money column and a Sale-leads column split by a 1px divider, no wallet icon, muted labels above bold amounts, matching the mobile balance widget mockup
#### Scenario: Company context shows the selected profile's amounts
- Given a selected company profile · When the wallet renders · Then the Money and Sale leads amounts derive from the company document, matching what the balance card would show — ⚠ inherited UNVERIFIED (see the living spec's note); not changed by this delta

_Provenance:_ ISTL-7524 · `header-balance.component.spec.ts` · unit · ISTL-7565 · `header-balance.component.spec.ts` · unit · verify · narrow header `/leads` @390px vs Figma (rounds 1–7, 2026-09-07)

### Requirement: Affiliate wallet lock and breakdown hover
When the authenticated user's `affiliate_bonus_pending` is true, the wallet SHALL show a padlock beside the Sale leads label on both viewports: a decorative padlock with an accessible label on desktop (≥1200px), and on the narrow header (<1200px) a padlock **button** (`aria-haspopup="dialog"`, ≥24×24 hit area that does not overlap the ⓘ trigger) that opens the balances modal. Desktop SHALL keep the hover breakdown — spanning the wallet width, opening from anywhere on the wallet, omitting the Money and Sale-leads rows while keeping the pending-bonus box, the Total balance row and the unlock hint. The narrow header SHALL NOT render a hover breakdown; the balances modal serves that user instead.
_Was: on the narrow header the padlock sat beside the "Total balance" label of a tap target that opened the modal for every user._
#### Scenario: Padlock for a pending affiliate bonus
- Given a user with `affiliate_bonus_pending` true · When the wallet renders on desktop · Then a padlock icon with an accessible label sits beside the Sale leads label in the pill
#### Scenario: Padlock on the narrow header opens the balances modal
- Given the same user at a viewport below 1200px · When the header renders · Then a padlock button with an accessible name containing "lock" sits in the Sale-leads label row; When it is activated · Then the balances modal dialog opens
#### Scenario: No padlock without a pending bonus
- Given a user whose `affiliate_bonus_pending` is false or absent · When the wallet renders on either viewport · Then no padlock and no modal trigger is rendered
#### Scenario: Hover card omits the balance rows
- Given a pending-affiliate user on desktop · When the wallet breakdown opens · Then it contains no Money-balance or Sale-leads-balance rows, while the pending-bonus box with its CTA, the Total balance row and the unlock hint render unchanged
#### Scenario: Hover spans the wallet width
- Given a pending-affiliate user on desktop · When the breakdown opens · Then it spans the whole wallet widget
#### Scenario: Hover opens from anywhere on the wallet
- Given a pending-affiliate user on desktop · When the pointer rests on any part of the wallet including the Add-funds button · Then the breakdown opens
#### Scenario: Narrow header has no hover breakdown branch
- Given a pending-affiliate user at a viewport below 1200px · When the header renders and the pill is hovered or tapped outside the padlock · Then no hover-breakdown element exists in the DOM and no modal opens
#### Scenario: Padlock and info triggers do not overlap
- Given a pending-affiliate user at 390px · When the Sale-leads label row renders · Then the padlock button's hit area is ≥24×24 and does not intersect the ⓘ trigger's hit area

_Provenance:_ ISTL-7524 · `header-balance.component.spec.ts` · `balances-modal.component.spec.ts` · unit · ISTL-7565 · `header-balance.component.spec.ts` · unit · verify · narrow header `/leads` @390px vs Figma (rounds 1–7, 2026-09-07)

### Requirement: Sale leads balance explainer popup
The wallet SHALL render an info (ⓘ) trigger immediately after the Sale leads label on the wallet pill of both viewports — anchored panel on desktop, bottom sheet on the narrow header — and inside the narrow header's balances modal card, opening on click/tap or Enter/Space, never on hover, closing on Esc, outside click or its × button with focus returned to the trigger, and firing `sale_leads_balance_info_click` with `source` `header_wallet` from either pill and `mobile_modal` from inside the modal. For a pending-affiliate user inside the modal the trigger SHALL sit after the "Total balance" label.
_Was: on the narrow header the trigger lived only inside the balances modal._
#### Scenario: Click opens, hover does not
- Given the wallet is rendered · When the pointer hovers the ⓘ trigger · Then no popup appears; When the trigger is clicked · Then the popup opens
#### Scenario: Narrow pill trigger opens the bottom sheet
- Given the narrow header · When the pill's ⓘ trigger is clicked · Then a dialog opens as a bottom sheet and `sale_leads_balance_info_click` fires exactly once with `source: 'header_wallet'`
#### Scenario: Keyboard open
- Given focus is on the ⓘ trigger · When Enter or Space is pressed · Then the popup opens and `aria-expanded` flips to true
#### Scenario: Esc closes and restores focus
- Given the popup is open · When Esc is pressed · Then it closes and focus returns to the ⓘ trigger
#### Scenario: Close button closes and restores focus
- Given the popup is open · When the × button is activated · Then it closes and focus returns to the ⓘ trigger
#### Scenario: Outside click closes
- Given the popup is open · When the user clicks outside the trigger and panel · Then it closes; clicks inside do not close it
#### Scenario: Opens at zero balance
- Given a user whose Sale leads balance is $0 · When the ⓘ trigger is activated · Then the same popup opens
#### Scenario: Wallet breakdown stays open
- Given a pending-affiliate user with the desktop breakdown revealed · When the popup is opened · Then the breakdown remains open behind it
#### Scenario: Pending affiliates keep the explainer inside the modal
- Given a pending-affiliate user below 1200px · When the balances modal opens · Then the ⓘ trigger is present after the "Total balance" label and firing it emits `source: 'mobile_modal'`
#### Scenario: Analytics carries the surface source
- Given the desktop or narrow pill · When the popup opens · Then the event fires with `source: 'header_wallet'`; inside the balances modal with `source: 'mobile_modal'` — one event per open

_Provenance:_ ISTL-7524 · `sale-leads-info-popover.component.spec.ts` · `balances-modal.component.spec.ts` · unit · ISTL-7565 · `balances-modal.component.spec.ts` · `header-balance.component.spec.ts` · unit · `balance-burnout-warning.spec.ts` · e2e

### Requirement: Explainer popup content
The explainer popup SHALL show the verbatim approved copy — title "Sale leads balance" and three
sections in the order What it is, Refunds, When it expires — with **every user-facing "Sale leads"
occurrence inside the popup passed through the same A/B rename the wallet label uses** (the trigger's
accessible label, the title, the subtitle, all three section bodies, and the credits-history link
text), so a user in the "Non-exclusive" cohort reads "Non-exclusive leads balance" throughout the
popup while a control-cohort user sees the approved copy unchanged; interpolating the configured
`burnout_period_days` from the balances response into the expiry section, hiding that section entirely
when the period is null, and SHALL never contain the string "Bonus balance". The rename SHALL apply to
visible copy only — routes, `data-testid` values, class names and hrefs are unaffected.

_Was: the popup's copy was hardcoded "Sale leads …" for every cohort, so a B-cohort user saw the
wallet label renamed to "Non-exclusive leads balance" while the popup it opens still said
"Sale leads balance" — the two names disagreed on one screen._

#### Scenario: Three sections in order
- Given the popup opens with a non-null burnout period · When it renders · Then the headings "What it is", "Refunds", "When it expires" appear in that order under the title "Sale leads balance", each with its verbatim body copy

#### Scenario: Expiry window is interpolated, not hardcoded
- Given `burnout_period_days` of 50 · When the expiry section renders · Then it reads "Credit expires 50 days after it's added, and a new credit doesn't extend the credit you already have. …" — the number sourced from the store, no literal in the template

#### Scenario: Disabled burnout hides the expiry section
- Given `burnout_period_days` is null · When the popup renders · Then the "When it expires" heading and its body are absent entirely, the other two sections unchanged

#### Scenario: The old name never appears
- Given the popup in any state · When its content renders · Then the string "Bonus balance" appears nowhere in the popup

#### Scenario: The Non-exclusive cohort renames the whole popup
- Given a user in the "Non-exclusive" A/B cohort · When the popup opens · Then the trigger's accessible label, the title, the subtitle, all three section bodies and the credits-history link text all read "Non-exclusive leads …" — no "Sale leads" string remains anywhere in the popup's visible copy

#### Scenario: The control cohort keeps the approved copy
- Given a user who is not in the "Non-exclusive" cohort · When the popup opens · Then every string reads "Sale leads …" exactly as approved — the rename is inert

#### Scenario: The rename never reaches routes or test hooks
- Given a user in the "Non-exclusive" cohort · When the popup renders · Then the credits-history link's `href` is still `/profile/sale-leads-credits` and every `data-testid` (`sale-leads-info-trigger`, `sale-leads-info-close`, `sale-leads-info-badge`, `sale-leads-info-history-link`) is unchanged — only visible copy is renamed

_Provenance:_ ISTL-7524 · `sale-leads-info-popover.component.spec.ts` · unit

### Requirement: Explainer popup presentation
The explainer popup SHALL render as a fixed `min(392px, 100vw - 32px)` panel right-aligned to the wallet (`right: 0`, offset `calc(100% + 12px)` below it — not stretched to the wallet-widget width) when anchored on desktop, and as a full-width bottom sheet on the narrow header, with a 15×15 circular info glyph (10px/700 white "i" glyph) in a 44×44px touch target, 15px title / 12.5px section headings / 13px body at 1.55 line-height, header padding `16px 18px 12px` and body padding `2px 18px 16px` — the trigger leaving the wallet pill's own `min-height` floor unchanged.

#### Scenario: Desktop popup matches the wallet width
- Given the desktop wallet · When the popup opens · Then it renders at `min(392px, 100vw - 32px)`, right-aligned to the wallet (`right: 0`), offset `calc(100% + 12px)` below it — wider than the shipped build, but a fixed panel rather than one stretched to the widget

#### Scenario: Mobile bottom sheet
- Given the narrow header (<1200px) · When the popup opens · Then it presents as a full-width bottom sheet with a backdrop, scrollable within 80% of the viewport height

#### Scenario: Trigger touch target without pill distortion
- Given the wallet pill · When the ⓘ trigger renders · Then the glyph is 16px inside a 44×44px hit area and the pill keeps its 48px height and label-row alignment, matching the lock icon's box treatment

#### Scenario: Info trigger matches the design
- Given the wallet renders
- When the ⓘ trigger is displayed
- Then it is a 15×15 filled circle — `#8d95a3` background, white `i` glyph at 10px/700 — turning `#d3161d` while the popup is open (`aria-expanded="true"`), with a `2px #d3161d` focus ring at 2px offset, and it still carries a 44×44 hit area

#### Scenario: Refunds section carries its badge and emphasis
- Given the popup is open
- When the Refunds section renders
- Then a `NOT REFUNDABLE` badge sits beside the heading — 9.5px/600, uppercase, `.04em` tracking, `#fdeceb` background, `#d3161d` text, 3px 7px padding, 5px radius — and the body copy renders its key terms in `#1f2532` semibold emphasis rather than as flat text

#### Scenario: Readable type and breathing room
- Given the open popup · When compared against the prototype · Then the header reads 15px/600 with a 12px `#8d95a3` subtitle "Credit for buying Sale leads", section headings 12.5px/600, body 13px at 1.55 line-height in `#5b6474`, header padding 16px 18px 12px and body padding 2px 18px 16px, each section separated by a 1px `#eceff3` divider

_Provenance:_ ISTL-7524 · unit + verify

### Requirement: Mobile balances modal
On the narrow header (<1200px), the balances modal (bottom sheet) SHALL exist only for a user with a pending affiliate bonus and SHALL open from the padlock button beside the Sale leads label, showing through the shared balance card the pending-bonus box, the Total balance row, the unlock hint and the ⓘ explainer — closing on Esc, backdrop tap, navigation, or its × control, with focus moved into the modal on open and returned to the padlock trigger on Esc/× close. Users without a pending bonus SHALL have no modal and no trigger: the pill already shows their Money, Sale leads and expiry chip inline.
_Was: every narrow-header user had a "Total balance" tap target opening the modal with the full Money/Sale leads/chip/Total breakdown._
#### Scenario: Padlock tap opens the modal with the affiliate breakdown
- Given a pending-affiliate user below 1200px · When the padlock button is tapped · Then a dialog opens containing the pending-bonus box, the Total balance row, the unlock hint and the ⓘ trigger after "Total balance", with no Money or Sale-leads rows
#### Scenario: Modal close paths restore focus
- Given the modal is open · When Esc is pressed or × is activated · Then it closes and focus returns to the padlock trigger; a backdrop tap closes it without stealing focus
#### Scenario: Non-affiliate users have no modal
- Given a non-affiliate user below 1200px · When the header renders · Then no element with `aria-haspopup="dialog"` other than the ⓘ trigger exists and no balances-modal dialog can be opened
#### Scenario: Other card surfaces gain no info trigger
- Given the top-up balance page · When the card renders · Then no ⓘ explainer trigger appears there

_Provenance:_ ISTL-7524 · `balances-modal.component.spec.ts` · unit · verify (bottom-sheet fidelity, no e2e suite yet) · ISTL-7565 · `balances-modal.component.spec.ts` · `header-balance.component.spec.ts` · unit

### Requirement: Burnout warning loading placeholder
While the balances request is in flight, the header wallet SHALL render a skeleton placeholder in the burnout slot instead of an empty gap — ONLY for a user whose Sale leads balance is already above zero — occupying the same box as the chip, marked `aria-hidden`, replaced by the chip when both burnout fields are non-null and by nothing otherwise. The placeholder belongs to the header wallet only: the desktop pill, the narrow header's pill, and the balances modal; card surfaces outside the header SHALL NOT render it.
_Was: the header wallet meant the desktop pill and the balances modal only — the narrow pill had no burnout slot._
#### Scenario: Placeholder while the balances request is in flight
- Given an authenticated user whose Sale leads balance is above zero and whose balances request has not settled · When the wallet renders on either viewport · Then `wallet-burnout-chip-skeleton` occupies the burnout slot, is `aria-hidden`, and reserves the chip's box
#### Scenario: Placeholder is replaced by the chip
- Given that placeholder is showing · When the response arrives with non-null burnout fields · Then it is replaced by the chip with no change in slot height
#### Scenario: Placeholder is replaced by nothing when there is no burnout
- Given that placeholder is showing · When the response arrives with a null field or fails · Then it is removed and no chip is rendered
#### Scenario: No placeholder without a bonus balance
- Given a user whose Sale leads balance is zero · When the wallet renders on either viewport before the request settles · Then no placeholder is rendered at any point
#### Scenario: Card surfaces outside the header render no placeholder
- Given the top-up balance page with the request in flight · When the balance card renders · Then no placeholder appears

_Provenance:_ ISTL-7524 · `burnout-label.component.spec.ts` · `header-balance.component.spec.ts` · unit · verify (measured, no layout shift) · ISTL-7565 · SHALL text amended (scenarios unchanged)

### Requirement: Narrow header Add-funds call to action
The narrow header (<1200px) SHALL render the "Add funds & get up to $5000 bonus" link as a single-line, full-width button on its own row directly beneath the wallet pill — at least 40px tall, 10px corner radius, `#d90000` background, ≈13.5px/600 white label — carrying `data-testid="wallet-add-funds"`, routing to `/packages` and firing the header menu analytics event `Top-Up Balance` on click; the label SHALL stay on one line down to a 320px viewport.
#### Scenario: CTA routes to packages and fires analytics
- Given the narrow header renders for an authenticated user · When the `wallet-add-funds` link is clicked · Then its `href` is `/packages` and `HeaderService.onHeaderMenuClickDataLayer` is called exactly once with `'Top-Up Balance'`
#### Scenario: CTA sits on its own row beneath the pill
- Given the narrow header at 390px · When the wallet renders · Then the CTA spans the bar's inner width below the pill, is ≥40px tall with a 10px radius and a single-line label, and the desktop pill's two-line in-pill button is not rendered
#### Scenario: CTA label survives the narrowest viewport
- Given a 320px viewport · When the wallet renders · Then the CTA label is fully visible on one line with no truncation or wrap

_Provenance:_ ISTL-7565 · `header-balance.component.spec.ts` · unit · `balance-burnout-warning.spec.ts` · e2e

### Requirement: Burnout chip badge appearance
The shared burnout label SHALL support a `badge` appearance — the chip's text and icon on a tinted rounded background matching its severity — selected by the host via a `variant` input that defaults to the plain `text` appearance, so the desktop pill and the balance card render exactly as before.
#### Scenario: Badge variant adds the modifier
- Given `variant` is `'badge'` and a pending burnout · When the label renders · Then the chip element carries `burnout-label--badge` alongside its severity modifier
#### Scenario: Default stays plain text
- Given `variant` is not set · When the label renders · Then no `burnout-label--badge` class is present
#### Scenario: Badge tints follow the severity ladder on the dark bar
- Given the narrow header with a 17-day, a 7-day, a tomorrow and a today burnout · When each chip renders · Then the badge is green-, amber-, red- and red-tinted respectively, the text keeps ≥4.5:1 contrast against its tint, and the copy reads "$12 burns in 17 days" / "$1 burns in 7 days" / "$400 burns tomorrow" / "$58 burns today"

_Provenance:_ ISTL-7565 · `burnout-label.component.spec.ts` · unit · verify · narrow header `/leads` @390px vs Figma (rounds 1–7, 2026-09-07)

### Requirement: Narrow header bar height
The mobile balance bar SHALL hold one height across the chip, chip-less and skeleton states — the pill's `min-height` floor (56px, mirroring the desktop pill) plus the CTA row — and `--header-height-mobile` SHALL equal the fixed topbar (60px) plus that bar height so every consumer of the variable stays aligned.
#### Scenario: Bar height is state-independent
- Given the narrow header · When the wallet renders with a pending burnout, with none ($0 Sale leads), and while the balances request is in flight · Then the bar's rendered height is identical in all three states
#### Scenario: Header-height variable stays in sync
- Given the shipped build · When the bar's height is measured · Then `--header-height-mobile` equals 60px plus that height, and the Sale-leads-credits table's scroll-margin and the fortune wheel's mobile max-height still clear the header

_Provenance:_ ISTL-7565 · verify · narrow header `/leads` @390px vs Figma (rounds 1–7, 2026-09-07)
