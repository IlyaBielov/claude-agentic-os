# ISTL-7789 — [СС] The feedback block should be placed at the bottom of the page

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-10-08** · PR [#907](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/907) → `dev` · branch `feature/ISTL-7789-feedback-block-should-be-placed` · commit `32321fad6`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
On the Coupon Club landing (`/coupon-club`) the paid feedback call card in the right column was always pinned to the top of the screen, under the header. On desktop (992px and wider) it now follows the scroll direction: while the user scrolls down it stays under the header exactly as before, and as soon as the user scrolls up it glides (250ms) to the bottom of the viewport and stays there until they scroll down again, when it glides back under the header. Tablet and mobile keep the existing fixed bar above the bottom navigation, unchanged.

## Why it was built this way
- **Direction-aware, not always-bottom.** A first build pinned the card to the bottom at all times. It was rejected: at the top of the page the card then sat over the hero plan cards, and the top position under the header is the one the design expects while reading down. The direction-aware rule keeps the original layout on the way down and moves the card out of the way of content the user scrolls back to.
- **Glide to the new edge on the first reversal, not carry.** An intermediate build left the card where it was at a reversal and let it reach the bottom only after roughly 600px of upward scroll. In use it felt like the card no longer stuck to the bottom, so the card now moves to the new edge immediately and animates there (FLIP via the Web Animations API). The glide is skipped under `prefers-reduced-motion: reduce`.
- **A spacer pseudo-element, not margin or padding.** The card is `position: sticky` inside a full-height rail. Sticky positioning confines the card's margin box to the rail's content box, so a `margin-top` or `padding-top` offset would forbid the card from moving back up. The offset lives in `:host::before` with `height: var(--fcp-carry)`, which shifts the card's natural position without shrinking the sticky constraint box. Do not simplify it into a margin.
- **Component-local scroll listener, not `HideOnScrollService`.** That service already tracks scroll direction for the mobile bars, but it is disabled from 1200px up, resets on desktop scroll and is provided by `MainComponent` only. Reusing it would have meant changing a core service and its spec; the component copies its pattern instead (passive listener outside the Angular zone, one `requestAnimationFrame` per burst, 10px jitter threshold).
- **The flip runs inside `zone.run`.** Without it the signal writes from the outside-zone frame reached the DOM one frame late, so a quick reversal during a glide painted one frame with the card at the old edge (a visible ~240px flash). Inside the zone, change detection and the glide start land in the same frame.
- **Logic gated on `(min-width: 992px)`.** Below it the column is a fixed bar and the flip state must not exist; crossing the breakpoint (e.g. rotating a tablet) resets direction and offset, otherwise the card could end up above the viewport.
- **Uniform rule near the top of the page.** After scrolling back up to the very top, the card stays at the bottom of the viewport until the next downward scroll. A near-top reset to the resting position was considered and not added. First paint is unchanged: the card still rests 20px above the hero benefits block.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Desktop, scrolling down: the card stays under the header (24px gap), as before.
- Desktop, scrolling up by 10px or more: the card glides to 24px above the bottom of the viewport and stays there while scrolling up.
- Small back-and-forth movements under 10px do not move the card.
- Reversing again during a glide continues smoothly from where the card is drawn, with no jump.
- At the end of the page the card stops 24px above the end of the content sheet in both modes.
- With reduced motion enabled the card moves to the new edge without animation.
- Tablet and mobile (991px and below): unchanged fixed bar above the bottom navigation.
- Dismissing the card (close button) works as before and is remembered in this browser.
- The card never covers the header and the empty part of the column never blocks clicks on the page.

## Visual changes
`/coupon-club`, right-column feedback call card, desktop only: new bottom-of-viewport position while scrolling up, with a 250ms ease-out glide between top and bottom. No change to the card's look or copy. The ticket has no Figma frame.

## Risk & regressions
- Blast radius is one component, `FeedbackCallPopupComponent`, used only by the Coupon Club landing (`CouponClubComponent`). No shared service or style was changed.
- The same landing shell is also mounted inside the subscription Coupon Club dialog; window scroll does not fire there, so the card keeps today's top position in the dialog.
- One passive scroll listener while the card is on screen, throttled to one frame; no effect on first load.
- Accepted corner cases: collapsing an FAQ row while the card is parked at the page end can leave it slightly off until the next scroll; on very short desktop windows (under about 360px tall) the bottom position can slide under the header.
- No feature flag; no backend or data dependency.

## How to verify
1. On `dev`, open `/coupon-club` as any logged-in user at a desktop width (e.g. 1440x900). If the card is not shown, remove the `stl-cc-feedback-call-dismissed` key from localStorage and reload.
2. Scroll down: the card stays under the header.
3. Scroll up a little: the card glides to the bottom of the screen and stays there while you keep scrolling up.
4. Scroll down again: it glides back under the header.
5. Reverse quickly several times: the card always moves smoothly, never jumps or flashes.
6. Enable reduced motion in the OS: the card switches edges without animation.
7. At 991px or narrower (or on a phone): the bar above the bottom navigation behaves exactly as before.
8. Console: no new errors.

Unit suite: 1082 of 1082 passing, including the new component specs for direction flips, offsets, the breakpoint reset and cleanup on destroy.

## Context for whoever picks this up next
- Entry points: `src/app/pages/coupon-club/components/feedback-call-popup/feedback-call-popup.component.ts:137` `trackScrollDirection()` (listener, threshold, flip), `:83` `targetCarry()` (where the card must rest for the new edge, clamped to the rail), `:103` `glideFrom()` (the FLIP animation), `:128` `cancelGlide()`.
- Styles: `feedback-call-popup.component.scss` — the rail `:host` with its `::before` spacer driven by `--fcp-carry`, and the `.feedback-call-popup--bottom` modifier (`top: auto; bottom: var(--padding-xl)`). Below 992px the spacer is switched off.
- The rail top comes from `CouponClubComponent` (`coupon-club.component.ts:70-115`), which measures the hero benefits block and publishes `--cc-side-rail-top`.
- Invariants: read the card's drawn rect BEFORE cancelling a running glide (otherwise a mid-glide reversal starts from the wrong place); keep the flip inside `zone.run`; keep the offset as a spacer, never as a margin or padding on the card or rail.
- Header height and inset come from the `--header-height` and `--padding-xl` CSS variables, with 80px and 24px fallbacks for environments without the stylesheet.
- The initial direction is `down`, so the first paint matches the previous layout and the resting position above the hero benefits block.

## Files changed
- **Modified (4):** `feedback-call-popup.component.html`, `feedback-call-popup.component.scss`, `feedback-call-popup.component.spec.ts`, `feedback-call-popup.component.ts`

<details><summary>diffstat</summary>

```
 .../feedback-call-popup.component.html             |   2 +
 .../feedback-call-popup.component.scss             |  25 +-
 .../feedback-call-popup.component.spec.ts          | 284 +++++++++++++++++++++
 .../feedback-call-popup.component.ts               | 175 ++++++++++++-
 4 files changed, 483 insertions(+), 3 deletions(-)
```
</details>
