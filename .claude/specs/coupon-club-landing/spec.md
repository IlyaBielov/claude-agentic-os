# Capability: Coupon Club landing
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Feedback-call popup presence
The Coupon Club landing SHALL render the feedback-call popup on EVERY non-member view of the redesigned landing (variant B) — it is part of that landing, not a separately assigned arm — and never on the legacy landing, the member view, the loading state or the error state. It SHALL be visible by default and stay dismissed once dismissed: the dismissal is persisted in **localStorage** under `stl-cc-feedback-call-dismissed`, so it survives the browsing session rather than lasting only for it.

#### Scenario: Non-member landing shows the popup
- Given a loaded variant-B landing whose coupon club has no `date_end`, with no dismissal in localStorage · When the landing renders · Then the feedback-call popup is present with the title "Open to a paid feedback call?", the body naming the "$100 bonus", and the "Let's chat!" CTA — with no query parameter and no flag beyond `cc-landing-new`

#### Scenario: Member landing never shows the popup
- Given a loaded landing whose coupon club has a `date_end` (member branch) · When the landing renders · Then no feedback-call popup element exists in the DOM, while the same component tree on the non-member branch does render one — so the absence is the branch's doing, not a deleted card

#### Scenario: Dismissal persists in localStorage
- Given the rendered popup · When the close control is activated · Then the popup leaves the DOM and `true` is written to localStorage under `stl-cc-feedback-call-dismissed` · And a later load whose localStorage already carries that key renders no popup at all

_The round-3 scenario "Independent of the gated premium section" is dropped from this requirement: the redesign deleted `coupon-club-premium`, and round 3 already recorded it as vacuous and due for retirement. Its retirement is made explicit here rather than left asserting a section that no longer exists._

_Provenance:_ ISTL-7537 · `coupon-club.component.spec.ts` · unit

### Requirement: Session-scoped dismissal
The popup's close control SHALL remove the popup and persist the dismissal for the browser session, so it stays hidden for the rest of the session and reappears in a new session.

#### Scenario: Close hides and persists
- Given the visible popup · When the user activates the close (×) button · Then the popup is removed from the DOM and the dismissal is written to session storage under `stl-cc-feedback-call-dismissed`

#### Scenario: Pre-dismissed session renders nothing
- Given session storage already carries the dismissal key · When the popup component initializes · Then it renders nothing

#### Scenario: New session shows the popup again
- Given the popup was dismissed · When the landing is opened in a fresh browser session · Then the popup is visible again

_Provenance:_ ISTL-7537 · `feedback-call-popup.component.spec.ts` · unit

### Requirement: Calendly redirect CTA
Clicking the "Let's chat!" button SHALL open the configured Calendly booking link in a new tab, without navigating the landing away.

#### Scenario: CTA opens the Calendly link
- Given the visible popup · When the user clicks "Let's chat!" · Then a new tab is opened at `CC_FEEDBACK_CALL_CALENDLY_URL` (with `noopener`) and the landing itself does not navigate

_Provenance:_ ISTL-7537 · `feedback-call-popup.component.spec.ts` · unit

### Requirement: Persistent on-screen positioning
On desktop (≥992px) the popup SHALL stay on screen while the landing scrolls and SHALL follow the scroll direction: while the user scrolls DOWN it rides up from its rest anchor (top 20px above the hero benefits block, which may be below the fold) and pins below the fixed header at `header height + 24px`, exactly as before; while the user scrolls UP it pins with its bottom edge 24px above the viewport bottom. On a change of direction the card SHALL go to the newly active edge at once, gliding there (about 250ms, ease-out) rather than teleporting — and with no motion at all under `prefers-reduced-motion: reduce` (a reversal shorter than 10px is ignored); near the page top it never rises above its rest anchor and near the page end it never leaves the landing sheet. At the page's end the card parks 24px inside the landing sheet rather than floating over the footer. Its horizontal anchor (right edge on the benefits container's right edge) is unchanged. At tablet/mobile widths it SHALL render as a bar fixed to the bottom of the viewport, unaffected by scroll direction; in both modes it SHALL never sit above the app header and SHALL never intercept clicks outside its own card.

#### Scenario: Desktop pinning through a full scroll
- Given the non-member landing at desktop width (1440×900) · When the user scrolls from top to bottom in steps · Then at scrollY=0 the card's top is 20px above the hero benefits block (unchanged rest anchor), it rides up until it pins with its top at the header's bottom edge + 24px, once pinned its top does not move again on any following downward step, on every step it is wholly on screen and at or below the fixed header, and the pinned state is reached at least once (a card that merely scrolled with the page fails)

#### Scenario: Scrolling up pins the card to the viewport bottom
- Given the landing scrolled to the middle at 1440×900 with the card pinned under the header (top mode) · When the user scrolls UP in 100px steps · Then once the glide settles after the FIRST upward step the card's bottom edge is at `viewport height − 24px` (±1) and holds there on every further upward step, never crossing that line, its top at or below the header's bottom edge throughout · And when the user then scrolls DOWN in 100px steps, once the glide settles after the first downward step the card's top is at `header bottom + 24px` (±1) and holds there

#### Scenario: A direction change glides the card to the new edge
- Given the card pinned under the header at 1440×900 · When the user scrolls up 100px · Then the card does not teleport: sampled about halfway through the glide its top lies strictly between its old top and its final top, and within 400ms it rests at `viewport height − 24px` (±1) · And the reverse flip glides it back to `header bottom + 24px` the same way · And with `prefers-reduced-motion: reduce` emulated the card reaches the new edge with no intermediate position

#### Scenario: Which edge the card sticks to follows the scroll direction
- Given the rendered popup before any scroll event · Then it carries no `feedback-call-popup--bottom` modifier (top mode, the first-paint rest anchor) · When the window scrolls down from 500 to 800 · Then still no modifier · When it scrolls up to 700 · Then the modifier is present · When it scrolls down again to 900 · Then the modifier is gone

#### Scenario: Reversals under the jitter threshold are ignored
- Given the popup in the top mode after a downward scroll (anchor 800) · When the window scrolls up to 791 (9px) · Then no modifier · When it scrolls up to 790 (10px from the anchor — the sub-threshold move did not move the anchor) · Then the modifier is present

#### Scenario: The flip re-anchors the card at the new edge
- Given the popup in the top mode, viewport height 900, the card 250px tall with its rect top at 104, the host's rect top at −2000 and the rail tall enough · When the direction flips to up · Then the host carries `--fcp-carry: 2626px` (900 − 24 − 250 + 2000 — the card's natural top on the bottom-pinned line) · And a further scroll in the same direction leaves that value untouched · When the direction flips back to down with the host's rect top at −2100 · Then the host carries `--fcp-carry: 2204px` (104 + 2100 — the natural top on the header line, 80 + 24) · And the carry is never negative (near the page top the card stays at its rest anchor) and never places the card past the rail's content end · And when the card is dismissed before a flip, the flip throws nothing and the offset stays `0px`

#### Scenario: The scroll listener is torn down with the component
- Given the rendered popup · Then the window `scroll` listener was registered with `{ passive: true }` · When the component is destroyed · Then that listener is removed and a later scroll event changes nothing

#### Scenario: Mobile bottom bar
- Given the non-member landing at ≤767px · When the page renders and is scrolled down AND back up (a direction flip happens) · Then the popup is a full-width bar (side insets) fixed to the bottom of the viewport, its bottom never above its anchor and never outside the viewport once the bars-hidden transition settles, visible at every scroll position until dismissed, its CTA clear of the fixed bottom nav — the flip's spacer and modifier have no effect on the bar

#### Scenario: The invisible rail never blocks the page
- Given the desktop rail column overlaying the landing · When the card is pinned at the TOP (after a downward scroll) and the user clicks landing content in that column below the card, and when the card is pinned at the BOTTOM (after an upward scroll) and the user clicks content in the column above the card and in the 24px strip below it, and after dismissal anywhere in the column · Then every such click reaches the underlying content, while a click on the card itself still reaches the card

#### Scenario: Design-position overlap of the benefits text
- Given the hero benefits section scrolled level with the pinned card at desktop width (1440 and 1920) · When the popup and the section are both on screen · Then the popup's right edge aligns with the benefits container's right edge and the card partially covers the benefit rows' text

_Provenance:_ ISTL-7789 · `feedback-call-popup.component.spec.ts` · unit · `ISTL-7789.spec.ts` · e2e · verify · running app `/coupon-club` at 1440×900, 992×700, 991×700 (wheel reversals, breakpoint edge)

### Requirement: Popup design fidelity
The popup card SHALL match Figma node `59934:10270`: 320px wide on desktop, dark navy palette, Poppins typography with the inline-bold "$100 bonus", circular close glyph, full-width CTA, 16px card radius and the designed shadow.

#### Scenario: Desktop card matches the mockup
- Given the rendered popup at desktop width · When compared against the Figma node · Then geometry, colors, type scale and shadow match the design intent (mobile bar is our own adaptive variant, denser paddings accepted)

_Provenance:_ ISTL-7537 · verify · Figma `59934:10270`

### Requirement: Popup accessibility
The popup SHALL be an ARIA-labelled complementary region whose close and CTA controls are real buttons, keyboard reachable with a visible focus ring, the close carrying an accessible name.

#### Scenario: ARIA contract
- Given the rendered popup · Then the root is a labelled `aside`, the close button exposes an `aria-label`, and both controls are native `<button>` elements

#### Scenario: Keyboard operation
- Given keyboard navigation on the landing · When the user tabs to the close/CTA · Then each shows a visible focus ring and activates on Enter and Space

_Provenance:_ ISTL-7537 · `feedback-call-popup.component.spec.ts` · unit

### Requirement: Redesigned landing composition
The redesigned Coupon Club landing (variant B, `app-coupon-club`) SHALL render on its non-member view the redesigned sections in order — hero, savings calculator, how-it-works, AutoMatch, motivated-sellers, Exclusive-vs-Sale comparison, testimonials, FAQ — with the feedback-call banner as an OVERLAY on that same branch, occupying no place in the ordered sequence; and SHALL NOT render the legacy about, lead-prices, premium, Auto-Coupon-Club, standalone-plans or benefits sections. The member and admin views are unchanged.

#### Scenario: Non-member view renders the redesigned sections in order
- Given a loaded landing whose coupon club has no `date_end` · When the non-member branch renders · Then the DOM contains, in document order: the hero, the calculator section, how-it-works, the AutoMatch section, the motivated-sellers section, the Exclusive-vs-Sale comparison, testimonials, the FAQ — the banner overlay is not one of them

#### Scenario: Legacy sections are gone from the non-member view
- Given the rendered non-member view · Then none of `app-coupon-club-about`, `app-coupon-club-premium`, `app-coupun-club-acc`, `app-coupon-club-benefits` exist in the DOM

#### Scenario: Member view is not redesigned
- Given a loaded landing whose coupon club has a future `date_end` · When the landing renders · Then `app-coupon-club-details` renders (with the legacy `app-coupon-club-plans` when the user lacks `coupon_clubs_update` and is not paused) and none of the redesigned marketing sections render

_Provenance:_ ISTL-7537 · `coupon-club.component.spec.ts` · unit

### Requirement: Hero plan cards priced from live settings
The hero's three plan cards SHALL derive every displayed number — the per-month price, the billed-total copy, the save amount and the save percent — from the settings cache (`coupon_club_cost`, `coupon_club_quarter_*`, `coupon_club_year_*`), never from hardcoded design values, and the buy CTA SHALL start the purchase flow for its plan type with the existing analytics payload.

#### Scenario: Plan card view model reflects the settings cache
- Given a settings cache resolving quarter cost 447, quarter monthly cost 149, quarter save 150 and quarter save percent 25 · When the hero renders · Then the quarterly card shows $149/month, billed copy naming $447 and save $150, and a "Save 25%" pill — the design frame's "$600" appears nowhere

#### Scenario: Buy CTA starts the purchase and reports analytics
- Given the rendered hero plans row · When the user activates "Start quarterly plan" · Then `CouponClubStore.onBuyPlan('quarter')` is called and `CouponClubDataLayerService.onActivateClick` receives `{ type: 'quarter', price: <the settings quarterly cost> }`

#### Scenario: Plan prices and trial state survive a late settings load
- Given the settings cache still empty when the store initialises · When `/settings` resolves afterwards · Then the hero's plan prices AND the trial substitution both reflect the loaded settings — neither half stays latched at its first-read value

#### Scenario: Trial substitution is preserved
- Given `coupon_club_trial_enabled` is true and the user has no prior subscription · When the hero plans derive · Then the first card's plan type is `trial` rather than `month` · And when the trial setting is false it is `month`

_Provenance:_ ISTL-7537 · `coupon-club-hero.component.spec.ts` · unit

### Requirement: Hero membership benefits list
The hero SHALL render the six "WHAT'S INCLUDED IN THE MEMBERSHIP PLAN" benefit rows as a landing-local component whose sale and exclusive lead prices come live from `CouponClubLeadPricesService`, and the shared `premium-benefits` component SHALL remain byte-for-byte untouched.

#### Scenario: Benefit copy carries live lead prices
- Given the lead-prices service resolving sale 39 and exclusive 199 · When the benefits list renders · Then six benefit rows are present and the price mentions render "$39" and "$199" from the service, not literals

#### Scenario: Membership benefits are no longer gated behind cc_premium_comb
- Given a non-member whose `cc_premium_comb` is falsy · When the redesigned landing renders · Then the hero's benefits list IS shown — the gating the deleted `coupon-club-premium` section applied is intentionally gone, which is a deliberate behavior change against production, not a regression

#### Scenario: Premium landing keeps its shared benefits block
- Given the shipped redesign · When the premium2 landing renders · Then `app-premium-benefits` renders there exactly as before, with zero diff to `shared/components/premium-benefits/`

_Provenance:_ ISTL-7537 · `coupon-club-hero.component.spec.ts` · unit

### Requirement: Hero design fidelity
The hero SHALL match Figma node `60106:12781` with the guarantee banner's body reading, verbatim, `Get a full refund of your subscription if it fails to deliver value` (no trailing period). The banner's eyebrow (`Buy with confidence`), title (`60-day money-back guarantee`), badge image and Terms/Refund strip are unchanged, as is the rest of the hero: eyebrow/H3/sub title stack, three 320-wide plan cards with their ribbons and Save pills, check-tile benefit rows and the social-proof line.

#### Scenario: The guarantee banner carries the design's body copy
- Given the rendered hero · When the guarantee banner renders · Then its body reads `Get a full refund of your subscription if it fails to deliver value`

#### Scenario: Hero matches the mockup
- Given the rendered hero at desktop width · When compared against node `60106:12781` · Then layout, palette, type scale, ribbons/pills, banner and social-proof line match the design intent

_Provenance:_ ISTL-7537 · verify · Figma `60106:12781`

### Requirement: AutoMatch section fidelity
The section's third step SHALL quote the LIVE member Sale-lead price from `CouponClubLeadPricesService` ("it's bought for you at $<sale price>"), never the copy's literal `$39` — its `steps` list is therefore a `computed()`. The headline's `$29/Lead` is a different, AutoMatch-specific rate and stays static. Every user-visible mention of the feature on this landing SHALL read **"Auto Coupon Club"**, not "AutoMatch" — the section headline, its subtitle and the hero's sixth membership-benefit row. ⚠ This is a DELIBERATE deviation from the Figma copy, which says "AutoMatch": the user instructed it directly in round 19 and their instruction wins over the mockup, so review must not read it as design drift. Code identifiers keep the old name on purpose (the `app-coupon-club-automatch` selector, the `coupon-club-automatch__…` SCSS block, the `IAutoMatchStep` interface, folder and file names, test ids) — renaming those is a refactor nobody asked for. Otherwise the section is unchanged: the static four-step layout of node `60106:12948`, no data dependencies.
_Round 20: with the FAQ quoting `$55` from the service and the headline quoting the AutoMatch rate `$29`, the frozen `$39` made the page state three different Sale-lead prices at once._

#### Scenario: The section names Auto Coupon Club
- Given the rendered AutoMatch section · When its headline and subtitle render · Then they read "Get Even More! Set up Auto Coupon Club. Get $29/Lead hands-free" and "…Auto Coupon Club takes you out of that race.", and the string "AutoMatch" appears nowhere in the rendered landing

#### Scenario: Step 3 quotes the live sale price
- Given the lead-prices service resolving a sale price of 55 · When the section renders · Then its third step card reads "it's bought for you at $55 and lands in MyCRM before anyone else opens their feed." and the literal `$39` appears nowhere in it

#### Scenario: The hero benefit row names Auto Coupon Club
- Given the hero's six membership-benefit rows · When the sixth renders · Then it reads "Get more with Auto Coupon Club – set up your custom buy box parameters…", with its `$29` price span unchanged

#### Scenario: AutoMatch matches the mockup
- Given the rendered section · When compared against node `60106:12948` · Then the header and the four step cards match, with equal card heights and Poppins step labels — the wording being the one approved deviation

_Provenance:_ ISTL-7537 · verify · Figma `60106:12948`

### Requirement: Motivated-sellers carousel
The motivated-sellers section SHALL page through its static marketing lead cards with previous/next arrow buttons that disable at the ends, and SHALL hide those arrows entirely while there are no more cards than fit the visible window; it SHALL fetch no live lead data.

#### Scenario: Next and previous page the cards
- Given the carousel at its first page · When the user activates the next arrow · Then the visible card window advances by one card · And activating previous returns it

#### Scenario: Arrows disable at the bounds
- Given the carousel at the first page · Then the previous arrow is disabled · And at the last page the next arrow is disabled

#### Scenario: Cards are static marketing content
- Given the section initializes · Then the lead cards render from a static view model and no HTTP request for leads is made · And the rendered card count equals the static view model's length — the design supplies exactly two cards (`60106:12983`, `60106:13068`), so no card content may be invented to pad it

#### Scenario: Arrows are hidden when there is nothing to page
- Given a card count that does not exceed the visible window · When the section renders · Then neither arrow button is in the DOM — a permanently disabled pair of arrows would read as broken

#### Scenario: Carousel arrows are accessible
- Given the rendered arrows · Then both are native buttons carrying aria-labels, keyboard reachable with a visible focus ring

#### Scenario: Carousel fidelity and responsiveness
- Given the running app at desktop and mobile widths · When compared against node `60106:12970` (card internals against `60106:12983`, pulled at implement time) · Then desktop shows the designed card window with right-aligned arrows · And at ≤767px the row scrolls natively (swipe, scroll-snap) with the arrows hidden — all three cards reachable

_Provenance:_ ISTL-7537 · `coupon-club-motivated-sellers.component.spec.ts` · unit

### Requirement: Exclusive vs Sale comparison section
The landing SHALL render the two-card Exclusive-vs-Sale comparison per node `60106:13158` between the carousel and testimonials, with club prices live from `CouponClubLeadPricesService`, struck-through non-member prices as static copy, and the Sale club price rendered as "$<sale price>" with the dollar sign. BOTH cards' freshness lines SHALL read the SAME live `sale_leads_hours` value the FAQ renders: the Exclusive card's "The freshest (0-<n> hours) verified leads." and the Sale card's "released after <n> hours to up to 5 buyers" are one window described from two sides, so neither may be a literal. The struck-through anchors SHALL come from the shared `EXCLUSIVE_REGULAR_PRICE` / `SALE_REGULAR_PRICE` constants exported beside `CouponClubLeadPricesService`.
_No rendered change to the anchors: `EXCLUSIVE_REGULAR_PRICE = 399` and `SALE_REGULAR_PRICE = 250` are the values the five sites already carried. They stay hardcoded marketing copy — just in one place — and the hero subtitle, the hero benefit row, the calculator's regular column and the FAQ's derived saving now all read them, so the derivation can no longer drift from the anchor it subtracts from._

#### Scenario: Club prices are live and dollar-signed
- Given the lead-prices service resolving sale 77 and exclusive 321 · When the section renders · Then the Exclusive card shows a struck $399 and a club price of $321, and the Sale card shows a struck $250 and a club price of "$77" — dollar sign included

#### Scenario: Both cards describe the same release window
- Given the lead-prices service resolving 72 conversion hours · When the section renders · Then the Exclusive card reads "The freshest (0-72 hours) verified leads." and the Sale card "released after 72 hours to up to 5 buyers", and neither carries the old literal 24

#### Scenario: Comparison matches the mockup
- Given the rendered section · When compared against node `60106:13158` · Then pills, price rows, divider and the HOW FRESH / BEST FOR blocks match the design intent

_Provenance:_ ISTL-7537 · `coupon-club-lead-prices-comparison.component.spec.ts` · unit

### Requirement: Sale-lead naming stays inside the live A/B test
Every "Sale lead" mention the redesign introduces SHALL pass through `SaleStatusABTextPipe`, the same pipe every current section uses, so the running naming experiment cannot fork mid-page — the AutoMatch SUBTITLE included ("Good sale leads go fast – whoever refreshes first, wins."), which carried a standalone lowercase `sale` as plain template text.
_Round 20: the AutoMatch subtitle was the one unpiped sale-lead mention left. Under the variant arm the section read "Good **sale** leads go fast" directly above "When a matching **Non-exclusive** lead drops" — the mid-section fork this requirement exists to prevent. It is now an interpolated, piped binding; the copy is unchanged._
_Decision: the now-inert `| saleStatusABText` STAYS on that headline binding. It costs one pass-through call, it keeps every string in that template going through one path (a reviewer reading the file cannot conclude the section opted out), and the moment the copy regains a `Sale` token the experiment reaches it again with no code change. Dropping it would have to be undone by the next copy revision._

#### Scenario: New sections pipe the sale-lead wording
- Given the A/B pipe resolving the variant wording · When the hero benefits list, the AutoMatch step descriptions and the Exclusive-vs-Sale comparison render · Then each "Sale lead" mention renders the pipe's value, and no new template hardcodes the literal string

#### Scenario: The AutoMatch subtitle pipes the sale-lead wording
- Given the rename resolving `sale` → `non-exclusive` · When the AutoMatch section renders · Then its subtitle reads "Good non-exclusive leads go fast …" and never the control wording, so the subtitle and the step cards below it cannot show two namings at once

#### Scenario: The AutoMatch headline carries no sale-lead mention
- Given the round-15 design copy for the AutoMatch headline · When the AutoMatch section renders under either arm of the naming experiment · Then the headline reads identically in both — it contains no standalone `Sale` token for the pipe to swap — while the section's step descriptions still render the pipe's value

#### Scenario: Calculator labels pipe the sale-lead wording
- Given the A/B pipe resolving the variant wording · When the calculator renders its lead-type labels, helper lines and itemized rows · Then every sale-lead mention renders the pipe's value, never a hardcoded literal

_Provenance:_ ISTL-7537 · `coupon-club-hero.component.spec.ts` · unit

### Requirement: Restyled sections preserve their behavior
The FAQ SHALL render the design's EIGHT questions (frame `59745:252042`), verbatim and in the design's order: "What exactly am I paying $<monthly cost>/month for?", "Are Sale leads lower quality?", "How does Auto Coupon Club work?", "How many leads do I need to close a deal?", "What if a lead is bad?", "How fast does the membership pay for itself?", "Can I cancel my membership?", "How do I get the leads?" — no trial-gated item and no discounts item among them. Each answer is the copy the product owner supplied (Google Doc, 2026-09-14) verbatim, with EVERY figure the backend supplies interpolated rather than hardcoded: the member sale and exclusive prices and the exclusive→sale conversion time come from `CouponClubLeadPricesService`, the FIRST question's membership fee comes from the same `coupon_club_cost` plan the hero's monthly card renders (read through `CouponClubStore.plans()`), and the pay-for-itself saving is DERIVED as `EXCLUSIVE_REGULAR_PRICE − exclusivePrice()`, clamped at 0. Its second sentence ("That's the whole month covered – on your first purchase.") SHALL render only while that saving is at least the live monthly cost; otherwise the answer ends after the first sentence. The how-it-works and testimonials sections keep their existing behavior unchanged.
_Round 20: the first question's `$199/month` was the last frozen backend figure on the page — the hero's plan cards were already rendering `$149` from `coupon_club_cost` — so the page contradicted itself by 4000px of scroll. It is now live off the same plan, with the copy's `199` kept only as the fallback for an absent setting. The saving is clamped and the whole-month claim made conditional because an exclusive price at or above the `$399` anchor rendered `saves you $-21`, and the claim itself is false whenever the saving is under the membership fee. `CouponClubStore` IS read again by this component, for that one plan price only._

#### Scenario: The eight design questions render in the design order
- Given the FAQ section · When it renders · Then exactly eight collapsed rows are present, their texts equal the design's eight questions in the design's order, and no answer body is rendered until a row is opened

#### Scenario: Questions the design does not carry are gone
- Given the FAQ section · When it renders · Then there is no "Is there a free trial?" row, no "How do discounts work?" row and no "Do you refund poor-quality leads?" row

#### Scenario: FAQ answers carry live values
- Given the lead-prices service resolving sale price 45, exclusive price 179 and conversion hours 72 · When the answers are opened · Then the membership answer names "$45 Sale leads" and "$179 flat Exclusives", the Sale-lead answer names "after 72 hours", the leads-per-deal answer names "$45", and the pay-for-itself answer names "saves you $220" — `$399 − $179`, so a hardcoded `$200` cannot satisfy it

#### Scenario: The membership question quotes the live monthly cost
- Given the store's monthly plan priced at 249 · When the FAQ renders · Then its first question reads "What exactly am I paying $249/month for?" and no row quotes `$199/month`

#### Scenario: The pay-for-itself answer never states a saving the prices do not support
- Given an exclusive member price of 420 (above the $399 regular anchor) · When the pay-for-itself answer is opened · Then it reads "saves you $0" and contains no negative figure
- Given an exclusive member price of 299 against a live monthly cost of 149 · When the answer is opened · Then it names "saves you $100" and STOPS — the "whole month covered" sentence is absent, because $100 does not cover $149

#### Scenario: Restyles match the mockups
- Given the restyled how-it-works, testimonials and FAQ · When compared against nodes `60106:12921`, `60106:13194`, `60106:13223` · Then each matches the design intent, the FAQ now showing eight rows

_Provenance:_ ISTL-7537 · `coupon-club-faq.component.spec.ts` · unit

### Requirement: Savings calculator by lead count
The savings calculator SHALL let the visitor enter, per lead type, how many leads they buy each month and SHALL show an itemized monthly comparison: a "without Coupon Club" total priced at the regular per-lead rates, a "with Coupon Club" total priced at the live club rates PLUS the live monthly membership fee, and the resulting monthly saving with its percentage. Each lead type SHALL be independently includable, and the section SHALL carry its own call to action into the plans row. Per-lead club prices and the membership fee SHALL come from live sources, never hardcoded; the regular anchor prices are design constants.

#### Scenario: Itemized totals without the club
- Given 5 exclusive and 15 sale leads at the regular anchor prices $399 and $250 · When the calculator renders · Then it lists `5 Exclusive x $399 = $1,995` and `15 Sale x $250 = $3,750` and a struck-through total of `$5,745/mo`

#### Scenario: Itemized totals with the club use live prices
- Given the lead-prices service resolving an exclusive club price and a sale club price · When the calculator renders · Then each with-club row multiplies the entered count by the LIVE club price, and no row shows the design frame's `$199`/`$39` snapshot unless the service actually returns it

#### Scenario: Membership fee is the live monthly plan cost
- Given the settings cache resolving the monthly coupon-club cost · When the calculator renders · Then a `Membership (Monthly plan)` row shows that live cost as `+$<cost>/mo` and it is INCLUDED in the with-club total

#### Scenario: Membership line is omitted when the monthly cost is unavailable
- Given the settings cache returning no usable monthly cost · When the calculator renders · Then the membership row is absent and the with-club total omits it — never `$NaN` and never a misleading `$0`

#### Scenario: Excluding a lead type removes it from both totals
- Given both lead types included · When the visitor unchecks one lead type · Then its rows disappear from both sides and both totals, the savings recompute, and the other lead type is unaffected

#### Scenario: Stepper adjusts the count and clamps at the bounds
- Given a lead-type count input · When the visitor uses its minus and plus controls · Then the count decrements and increments by one, never below 0 and never above the maximum, and every total recomputes

#### Scenario: The savings figure never contradicts its badge
- Given any combination of included lead types, counts and membership fee — including a fee larger than the savings the included leads produce · When the results card renders · Then the monthly saving is never negative and the badge never shows a negative percent, so the two numbers can never disagree

#### Scenario: The membership fee survives a late settings load
- Given the settings cache still empty at first render (the non-blocking warm start) · When the monthly coupon-club cost resolves afterwards · Then the membership row appears and folds into the with-club total, rather than staying latched at its first-read value

#### Scenario: Savings and percentage derive from the two totals
- Given a without-club total and a with-club total · When the calculator renders · Then the monthly saving is their difference and the badge shows that difference as a whole percentage of the without-club total, and both are 0 when nothing is included

#### Scenario: Start Saving Today scrolls to the plans row
- Given the redesigned landing · When the visitor activates the calculator's `Start Saving Today` CTA · Then the page scrolls to the plans row at `#coupon-club-plans`, the same target and header offset the surviving CTAs use

#### Scenario: Calculator matches the mockup
- Given the calculator section · When compared against node `60106:12840` · Then the two input cards, the dark itemized results card, the savings block with its pill badge and the CTA match the design intent

_Provenance:_ ISTL-7537 · `coupon-club-calculator.component.spec.ts` · unit

### Requirement: Popup re-anchored to the hero benefits list
The popup SHALL keep its full existing contract (presence, dismissal, CTA, pinned positioning, fidelity, accessibility) with its desktop horizontal anchor derived from the hero's 1020px benefits container, which the landing measures and publishes as `--cc-side-rail-top` on every non-member variant-B render.

#### Scenario: Right edge tracks the hero benefits container
- Given the redesigned non-member landing at 1440px and 1920px · When the hero benefits list and the popup are both on screen · Then the card's right edge aligns with the 1020px container's right edge and the card partially covers the benefit rows per the design frame

#### Scenario: Resting position never covers a plan CTA
- Given the redesigned non-member landing at first paint before any scrolling · When the popup rests in its rail · Then it does not overlap any of the three hero plan cards' buy CTAs

#### Scenario: The capability e2e suite runs whole on the bare route
- Given the capability suite on the bare `/coupon-club` route (the query-param overrides it used to force were removed from the app) · When the suite runs against a variant-B session · Then all eight tests execute and pass — none is parked, because the banner is reachable on that route for any non-member variant-B visitor — and any red is diagnosed REGRESSION before a single locator is touched

_Provenance:_ ISTL-7537 · `coupon-club-landing.spec.ts` · e2e

### Requirement: Micro-survey widget (survey-box variant of the side card)
The micro-survey widget SHALL remain a mockup that is **entirely unreferenced**: no route, flag, landing or template mounts it any more — the `?widget=survey` override that was its only entry point is gone, and the side-card vocabulary that briefly could have assigned it does not exist. The component and its specs stay on disk, carrying a comment that says so, awaiting a product decision on how it should be reached. Its behaviour when it IS mounted by hand is unchanged: a dark card with a `COUPON CLUB` brand label and a close control, a question with five emoji reactions and a `Skip survey` link; tapping a reaction SHALL switch the card to a follow-up state (selected reaction highlighted, `Thanks! Want to tell us more?`, a free-text comment field and a `Submit` button). It remains a mockup — submit and dismiss both hide it for the browser session and the answer is emitted as an output, not sent anywhere.

#### Scenario: Question state renders the survey
- Given the survey widget mounts with no dismissal in the session · When it renders · Then it shows the brand label `COUPON CLUB`, the question `How's your Coupon Club experience so far?`, the subtext `Tap a reaction to share your quick feedback.`, five reaction buttons (angry · sad · neutral · happy · love) with accessible names, the `Skip survey` link and the close button; no comment field and no `Submit`

#### Scenario: Tapping a reaction opens the follow-up state
- Given the question state · When the user activates the `neutral` reaction · Then the five reactions stay visible with `neutral` marked pressed, the copy becomes `Thanks! Want to tell us more?` + `Your feedback helps us improve Coupon Club.`, a comment field with placeholder `Share your thoughts...` and a `Submit` button appear, and the `Skip survey` link is gone

#### Scenario: Changing the reaction re-highlights
- Given the follow-up state with `neutral` pressed · When the user activates `love` · Then only `love` is pressed and the follow-up state stays

#### Scenario: Submit emits the answer and closes the card
- Given the follow-up state with `happy` pressed and `Great deals` typed in the comment field · When the user activates `Submit` · Then the component emits `submitted` with `{ reaction: 'happy', comment: 'Great deals' }`, the card is removed and the dismissal is written to session storage under `stl-cc-micro-survey-dismissed`

#### Scenario: Skip and close dismiss for the session
- Given the question state · When the user activates `Skip survey` (or the close button) · Then the card is removed, nothing is emitted, and the dismissal is written to session storage under `stl-cc-micro-survey-dismissed`

#### Scenario: Pre-dismissed session renders nothing
- Given session storage already carries `stl-cc-micro-survey-dismissed` · When the widget initializes · Then it renders nothing

#### Scenario: Survey widget accessibility
- Given the rendered widget · When inspected · Then the root is a labelled `aside`, every reaction is a native button with an `aria-label` and `aria-pressed`, the close button has an `aria-label`, and focus is handed to the host on dismiss

#### Scenario: Survey widget matches the mockups
- Given the widget in both states at desktop width, mounted by hand (nothing in the app reaches it any more) · When compared against Figma `60073:28498` (question) and `60116:14204` (follow-up) · Then card geometry, colours, type, emoji buttons, selected highlight, input and Submit match

_Provenance:_ ISTL-7537 · `micro-survey-widget.component.spec.ts` · unit

### Requirement: Calculator motion
The savings calculator SHALL animate with restrained, purposeful motion: the section's header, input cards and results card reveal once (fade + 16px rise, staggered) when they first enter the viewport; every money figure (row totals, both totals, the savings amount) tweens from its previous value to the new one instead of jumping; a row whose amount changed is briefly highlighted; the savings amount and badge give a subtle pop; rows entering/leaving on a lead-type toggle fade and slide; the stepper buttons give press feedback. Under `prefers-reduced-motion: reduce` every effect is disabled and figures update instantly.

#### Scenario: Money figures tween between values
- Given the results card showing a total · When an input changes the total · Then the displayed figure moves through intermediate values and settles on the new total within ~300ms (ease-out), never showing a value outside the [old, new] range

#### Scenario: Tween helper math
- Given the pure tween helper · When asked for the value at 0%, 50% and 100% of the duration with ease-out-cubic · Then it returns exactly the start, a value past the linear midpoint (ease-out front-loads the change), and exactly the end; a zero or negative duration returns the end immediately

#### Scenario: Reduced motion disables the tween
- Given the user agent reports `prefers-reduced-motion: reduce` · When a figure changes · Then the new value is shown immediately with no intermediate frames

#### Scenario: Rows and controls animate
- Given the calculator on screen · When a lead type is toggled off/on, a stepper is pressed, or an amount changes · Then the row leaves/enters with a fade + slide, the pressed stepper button scales down briefly, and the changed row's amount flashes; the savings amount pops

#### Scenario: Section reveals once on scroll
- Given the calculator below the fold · When it first scrolls into view · Then header → inputs → results reveal in a stagger, and never re-animate on later scrolls

_Provenance:_ ISTL-7537 · `tween.spec.ts` · unit

### Requirement: Landing motion
Every section of the redesigned (variant B) non-member landing SHALL reveal once as it enters the viewport (fade + 16px rise, ease-out, 400ms) with its children staggered (header → items → CTA, 80ms apart); cards (plan cards, AutoMatch cards, motivated-seller cards, Exclusive-vs-Sale cards, testimonials) SHALL lift subtly on hover (2px rise + deeper shadow, 200ms); primary CTAs SHALL give hover and press feedback; the FAQ answer keeps its slide-down and the chevron its rotation; the side card (popup or survey) SHALL fade in on first paint instead of popping. Under `prefers-reduced-motion: reduce` every effect is disabled and content is simply visible. The legacy landing (variant A) carries none of this motion.

#### Scenario: Reveal directive reveals once
- Given an element with the reveal directive and an IntersectionObserver reporting it off-screen · When the observer later reports it intersecting · Then the host gains the revealed class, the observer is disconnected, and a later non-intersecting report does not remove the class

#### Scenario: Reveal directive degrades to visible
- Given a runtime without IntersectionObserver (or a reduced-motion user agent) · When the element renders · Then it carries the revealed class immediately, so nothing can stay hidden

#### Scenario: Reveal directive cleans up
- Given a revealed-pending element · When the host is destroyed before it intersects · Then the observer is disconnected

#### Scenario: Sections reveal with a stagger
- Given the landing loaded above the fold · When the user scrolls through hero → calculator → steps → AutoMatch → motivated sellers → Exclusive vs Sale → testimonials → FAQ · Then each section's header, items and CTA rise in sequence, once, and nothing re-animates on scrolling back

#### Scenario: Cards and CTAs respond to the pointer
- Given any card or primary CTA · When hovered or pressed · Then it lifts / darkens / scales as specified with no layout shift, and focus-visible rings stay static

#### Scenario: Motion honours reduced motion
- Given `prefers-reduced-motion: reduce` · When the landing loads · Then every section is visible without transitions and the side card appears without a fade

_Provenance:_ ISTL-7537 · `reveal-on-scroll.directive.spec.ts` · unit

### Requirement: Landing variant assignment
The routed Coupon Club shell SHALL choose the landing from the GrowthBook flag `cc-landing-new` once both the flag definitions and the user attributes are initialised: `false` (the flag's default, also the value when the user cannot be bucketed) SHALL mount the legacy landing (`app-coupon-club-legacy`, variant A) and `true` SHALL mount the redesigned landing (`app-coupon-club`, variant B); until the flag is resolved the shell SHALL render only a pending sheet with the landing's loading spinner and mount neither variant (so no store and no page-view exist yet); the chosen variant SHALL be latched for the lifetime of the shell so a later flag re-evaluation never swaps landings mid-view; exactly one variant SHALL be in the DOM at any time.

#### Scenario: Flag false mounts the legacy landing
- Given GrowthBook definitions loaded and attributes initialised with `cc-landing-new` resolving `false` · When the shell renders · Then `app-coupon-club-legacy` is in the DOM, `app-coupon-club` is not, and the pending sheet is gone

#### Scenario: Flag true mounts the redesigned landing
- Given GrowthBook definitions loaded and attributes initialised with `cc-landing-new` resolving `true` · When the shell renders · Then `app-coupon-club` is in the DOM, `app-coupon-club-legacy` is not, and the pending sheet is gone

#### Scenario: Pending until GrowthBook is ready
- Given attributes initialised but definitions not yet loaded (or the reverse) · When the shell renders · Then the pending sheet with the spinner is shown and neither variant selector exists in the DOM

#### Scenario: Assignment latches for the visit
- Given a shell that resolved to the legacy landing · When `cc-landing-new` later flips to `true` and GrowthBook re-renders its signals · Then the legacy landing stays mounted and the redesign never appears

#### Scenario: Definitions failure degrades to the control
- Given the GrowthBook CDN unreachable (the init promise rejects or the SDK keys are absent) · When the landing is opened · Then the shell leaves the pending state within the normal load, mounts the legacy landing, and the console shows the SDK's own init error and nothing else

_Provenance:_ ISTL-7537 · `coupon-club-shell.component.spec.ts` · unit


### Requirement: Shell at every mount point
Every host of the Coupon Club landing — the `coupon-club`, `coupon-club/:id` and `couponclub` routes, the `webview/coupon-club` route and the subscription2 `coupon-club-dialog` — SHALL load the variant shell rather than a landing directly; the shell SHALL re-emit each variant's `couponClubActive` output unchanged; and inside the app webview the shell SHALL mount the legacy landing immediately without consulting GrowthBook, because the webview never initialises GrowthBook attributes and cannot be bucketed.

#### Scenario: Activation output is re-emitted
- Given the shell hosting a variant · When the mounted landing emits `couponClubActive` with `true` · Then the shell emits `couponClubActive` with `true` exactly once (captured outside any callback)

#### Scenario: Webview mounts the legacy landing without waiting
- Given `WebviewService.checkWebView()` reporting a webview and GrowthBook never becoming ready · When the shell renders · Then `app-coupon-club-legacy` is in the DOM at once and no pending sheet is shown

#### Scenario: Web routes render the shell
- Given a logged-in wholesaler · When `/coupon-club`, `/couponclub` and (as admin) `/coupon-club/<id>` are opened · Then each page contains `app-coupon-club-shell` with exactly one landing variant inside it

#### Scenario: Dialog and webview hosts render the shell
- Given the subscription2 page's coupon-club dialog and the `/webview/coupon-club` route with a platform set · When each opens · Then the dialog shows the same variant the flag gives the user and closes on activation as before, and the webview shows the legacy landing with no side card

_Provenance:_ ISTL-7537 · `coupon-club-shell.component.spec.ts` · unit

### Requirement: Legacy landing parity
The legacy landing (variant A, `app-coupon-club-legacy`) SHALL be the `origin/main` Coupon Club page unchanged in behaviour and look: its non-member view renders, in order, about (with the slider calculator), lead-prices, premium (still gated on `cc_premium_comb`), how-it-works, Auto-Coupon-Club, plans, testimonials, FAQ and benefits; it SHALL render no feedback-call popup, no micro-survey widget and no side rail whatever the side-card flag resolves to (it reads no query parameter at all, and none exists any more); it SHALL carry no reveal animation and no `overflow: clip` sheet; and its member and admin views SHALL be the same `coupon-club-details`/`coupon-club-plans` composition as the redesigned landing.

#### Scenario: Legacy non-member view renders the old sections in order
- Given a loaded legacy landing whose coupon club has no `date_end` · When the non-member branch renders · Then the DOM contains, in document order: `app-coupon-club-about`, `app-coupon-club-legacy-lead-prices`, `app-coupon-club-premium`, `app-coupon-club-legacy-steps`, `app-coupun-club-acc`, `app-coupon-club-plans`, `app-coupon-club-legacy-reviews`, `app-coupon-club-legacy-faq`, `app-coupon-club-benefits` — and none of the redesigned section selectors

#### Scenario: Legacy landing has no side card
- Given the loaded legacy non-member landing · When it renders · Then neither `app-feedback-call-popup` nor `app-micro-survey-widget` exists in the DOM, while the legacy marketing sections do

#### Scenario: Legacy member view is unchanged
- Given a loaded legacy landing whose coupon club has a future `date_end` · When it renders · Then `app-coupon-club-details` renders (with `app-coupon-club-plans` when the user lacks `coupon_clubs_update` and is not paused) and no marketing section renders

#### Scenario: Legacy premium section keeps its gating
- Given the legacy landing (`cc-landing-new` resolving false) · When viewed as a non-member whose `cc_premium_comb` is false and then as one whose flag is true · Then the premium/benefits block is absent for the first and present for the second

#### Scenario: Legacy landing looks like production
- Given `/coupon-club` with `cc-landing-new` resolving false, at 1440px and 375px · When compared side by side with the deployed `origin/main` landing · Then sections, copy, live prices, spacing and the white sheet match, nothing animates on scroll, and no rail or bottom bar is present

#### Scenario: Legacy CTAs still scroll to the plans row
- Given the legacy landing · When the visitor activates a `Join Coupon Club` button · Then the page scrolls to the legacy plans section at `#coupon-club-plans`

_Provenance:_ ISTL-7537 · `coupon-club-legacy.component.spec.ts` · unit

### Requirement: Page-view analytics unaffected by the variant switch
Loading the landing SHALL push exactly one `coupon_club_page_view` event per visit whichever variant mounts, and none while the shell is pending; the shell SHALL introduce no additional dataLayer events. (Attaching the variant to the event is pending the analytics owner — the seam is `CouponClubDataLayerService.onPageInit`, which can read `GrowthBookService.ccLandingNew()`; GrowthBook's own `ab-test-id: cc-landing-new:<0|1>` push and `exp_id` cookie already carry the assignment.)

#### Scenario: Exactly one page view per landing load
- Given `/coupon-club` with `cc-landing-new` resolving true, and then `/coupon-club` with `cc-landing-new` resolving false · When each finishes loading · Then `window.dataLayer` holds exactly one `custom_event` with `event_name: 'coupon_club_page_view'` per load

_Provenance:_ ISTL-7537 · `coupon-club-landing.spec.ts` · e2e

### Requirement: Flag exposure is scoped to sessions that can see the variant
The shell SHALL evaluate `cc-landing-new` only on the GrowthBook resolution path — exactly once per resolved session and nowhere else — so no exposure fires for a webview or timed-out session; and the flag SHALL NOT be evaluated by `GrowthBookService.loadAllFeatureFlags()`, whose login/background refresh would otherwise fire an exposure for every logged-in user app-wide. The landing variant is the shell's ONLY decision: there is no second experiment flag on this page, and the feedback banner is part of the redesigned landing rather than an arm of its own.

#### Scenario: A resolved session evaluates the variant flag exactly once
- Given the GrowthBook resolution path · When the shell latches, under either arm of `cc-landing-new` · Then `isFeatureEnabled` is called exactly once, with `cc-landing-new`, and with no other key

#### Scenario: Short-circuit paths evaluate no flag
- Given the webview short-circuit or the bounded resolution timeout · When the shell latches · Then `isFeatureEnabled` is never called

#### Scenario: The bulk flag refresh does not touch the experiment flag
- Given the GrowthBook service · When `loadAllFeatureFlags()` runs · Then it does not evaluate `cc-landing-new`, and the key does not appear in the flags it publishes

_Provenance:_ ISTL-7537 · `coupon-club-landing.spec.ts` · e2e
### Requirement: FAQ rows are operable and visible from the keyboard
Each FAQ row SHALL expose the panel it controls via `aria-controls` pointing at that panel's own unique `id`, and SHALL render its own `:focus-visible` ring — the global `styles.scss` clears `outline` on `body *` and `body *:focus`, so a row that relies on the user-agent default is keyboard-operable but gives no visible focus indicator at all. Answers SHALL be rendered as text, not as HTML: no answer carries markup any more.

#### Scenario: Each row owns the panel it expands
- Given the eight FAQ rows · When they render · Then every row carries a non-empty `aria-controls`, no two rows share one, and the panel a row expands carries exactly that `id`

#### Scenario: A focused row is visibly focused
- Given the FAQ section · When a row takes keyboard focus · Then the component's own `:focus-visible` rule paints a 2px ring, because the app-wide stylesheet removes outlines

_Provenance:_ ISTL-7537 · `coupon-club-landing.spec.ts` · e2e
### Requirement: Calculator section header copy
The savings calculator section's header eyebrow SHALL read exactly `CALCULATE YOUR SAVINGS`, as Figma node `60106:12840` spells it — the shipped `CALCULETE` was a typo, not a product decision, and the template SHALL carry no comment asserting otherwise.

#### Scenario: The eyebrow reads CALCULATE YOUR SAVINGS
- Given the redesigned (variant-B) non-member landing loaded with its store resolved · When the calculator section renders · Then the section header's eyebrow text is exactly `CALCULATE YOUR SAVINGS` and the string `CALCULETE` appears nowhere in the rendered landing's text

_Provenance:_ ISTL-7537 · `coupon-club-landing.spec.ts` · e2e
### Requirement: Lead counters centred on the results card
On desktop widths the savings calculator's inputs column (intro text + the lead-type cards with their counters) SHALL be vertically centred against the dark results card beside it, not pinned to its top. Below the calculator's existing mobile breakpoint the stacked layout is unchanged.

#### Scenario: The inputs column is centred against the results card
- Given the redesigned (variant-B) non-member landing at a desktop viewport (1280px wide) · When the calculator section renders · Then the vertical centre of the inputs column lies within 4px of the vertical centre of the results card

_Provenance:_ ISTL-7537 · `coupon-club-landing.spec.ts` · e2e
### Requirement: Lead-type rows share one layout
On desktop widths both lead-type cards of the savings calculator (Exclusive and Non-exclusive/Sale) SHALL lay out the same way — checkbox, label and count stepper on ONE row — regardless of the label's length; the stepper SHALL NOT wrap below its label for one card while staying inline for the other, and both steppers SHALL keep the same width with aligned right edges — a longer label wraps its own text instead. Below the calculator's existing mobile breakpoint the current stacked behavior is unchanged.

#### Scenario: The Non-exclusive stepper stays on its label's row
- Given the redesigned (variant-B) non-member landing at a desktop viewport (1280px wide) · When the calculator section renders with both lead types · Then each card's count stepper is vertically aligned with its own label row (the stepper's vertical centre lies within the label's row box) for both the Exclusive and the Non-exclusive card, and the two steppers' widths and right edges match within 1px

_Provenance:_ ISTL-7537 · `coupon-club-landing.spec.ts` · e2e
