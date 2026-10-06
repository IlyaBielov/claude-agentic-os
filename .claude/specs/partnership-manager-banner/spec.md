# Capability: Partnership Manager Banner
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Partnership manager banner placement
The leads list SHALL render the partnership manager banner directly above the search filters only for a host that opts in via `showManagerBanner`, and the LeadFeed page `/leads` SHALL opt in only when the signed-in user is assigned to a provider entity (`GET /providers/is-user-provider` answers `isProvider: true`). Every other signed-in user — an admin with no provider record included — SHALL see no banner; until the check answers, or when it fails, the banner SHALL stay hidden; and it SHALL render nowhere else, including the provider page.

#### Scenario: Shown on the LeadFeed page above the filters for a provider-assigned user
- Given a signed-in user on `/leads` whose provider check answers `isProvider: true`
- When the page renders
- Then the banner is visible and its bottom edge is at or above the top edge of the search-filters card, with no other element between them

#### Scenario: Hidden on the LeadFeed page for a user without a provider
- Given a signed-in user on `/leads` (any role, admins included) whose provider check answers `isProvider: false`
- When the page renders
- Then no banner element is present and the leads list is asked not to show it (`showManagerBanner` false)

#### Scenario: Hidden while the provider check is pending or fails
- Given a signed-in user on `/leads`
- When the provider check has not answered yet, or answers with an HTTP error
- Then the leads list is asked not to show the banner (`showManagerBanner` false) and the rest of the page renders as before

#### Scenario: Not rendered for a host that does not opt in
- Given a leads list mounted by a host whose options lack `showManagerBanner` (guest visitor on `/homepage`; also `/get-leads`, `/leadfeed-frame`, `/bookmarks-leads`)
- When the leads list renders
- Then no banner element is present

#### Scenario: No longer shown on the provider page
- Given a logged-in user whose account owns a provider record
- When they open Provider Hub (`/provider`) and the provider loads
- Then no banner element is present and the Webhook URL row is the first element of the form fields

_Provenance:_ ISTL-7546 · `leads.component.spec.ts` · unit · `partnership-manager-banner.spec.ts` · e2e

### Requirement: Manager identity copy
The partnership manager banner SHALL display the eyebrow YOUR PARTNERSHIP MANAGER, the name Jenny, and the byline Typically replies within 1 business day.
_Was: eyebrow YOUR DEDICATED MANAGER and byline Provider Manager · replies within a few hours._

#### Scenario: Exact copy renders
- Given the banner is rendered
- When the user reads it
- Then the eyebrow «YOUR PARTNERSHIP MANAGER», the name «Jenny» and the byline «Typically replies within 1 business day» are present exactly as specified, and the old strings «YOUR DEDICATED MANAGER» and «Provider Manager · replies within a few hours» are absent

_Provenance:_ ISTL-7546 · `partnership-manager-banner.component.spec.ts` · unit

### Requirement: Manager photo avatar
The partnership manager banner SHALL show Jenny's portrait as a 72x72 circular optimized image loaded from the app's own assets, treated as decorative, with a green online dot hidden from assistive tech.

#### Scenario: Portrait image attributes
- Given the banner is rendered
- When the avatar is inspected
- Then it is an `<img>` driven by `ngSrc` whose resolved `src` ends with `/assets/img/jenny-avatar.webp`, with `width="72"`, `height="72"` and `alt=""`, and the online dot element carries `aria-hidden="true"`

#### Scenario: Portrait renders as a circle with the online dot
- Given `/leads` shows the banner with the real portrait file in place
- When the user looks at the banner
- Then the photo is circular (cover-cropped, no distortion) and the green dot sits on its bottom-right edge with a ring in the banner's own surface colour

_Provenance:_ ISTL-7546 · `partnership-manager-banner.component.spec.ts` · unit

### Requirement: Help topics list
The partnership manager banner SHALL present, under the label «Jenny can help with:», a semantic list of exactly four topics — «Lead quality & rejection trends», «Payouts & invoices», «Delivery volume & targeting», «Account or integration changes» — each with a decorative leading icon.

#### Scenario: Four topics render as a labelled list
- Given the banner is rendered
- When assistive tech reads the help section
- Then there is a list named «Jenny can help with:» (via `aria-labelledby`) containing exactly four list items whose texts are the four topics, and every icon inside it is hidden from AT

#### Scenario: Help list is two columns on desktop and one on mobile
- Given `/leads` shows the banner
- When the banner is at least 700px wide
- Then the four topics lay out as two columns of two; and when the viewport is 375px wide they lay out as a single column of four

_Provenance:_ ISTL-7546 · `partnership-manager-banner.component.spec.ts` · unit

### Requirement: Telegram action
The partnership manager banner SHALL offer a Message on Telegram link that opens `https://t.me/iSpeedToLeadProvidersBot` in a new tab.
_Was: the same link, offered by the provider page's manager contact block._

#### Scenario: Telegram link target and new tab
- Given the partnership manager banner is rendered
- When the user inspects the Message on Telegram action
- Then it is an anchor with `href="https://t.me/iSpeedToLeadProvidersBot"` and `target="_blank"`, carrying `rel="noopener noreferrer"` and a visually hidden note that it opens in a new tab

_Provenance:_ ISTL-7546 · `partnership-manager-banner.component.spec.ts` · unit

### Requirement: Email Jenny action
The partnership manager banner SHALL offer an Email Jenny link that opens `mailto:jenny.c@ispeedtolead.com`.
_Was: the same link, offered by the provider page's manager contact block._

#### Scenario: Email link target
- Given the partnership manager banner is rendered
- When the user inspects the Email Jenny action
- Then it is an anchor with `href="mailto:jenny.c@ispeedtolead.com"`

_Provenance:_ ISTL-7546 · `partnership-manager-banner.component.spec.ts` · unit

### Requirement: WhatsApp coming-soon state
The partnership manager banner SHALL render WhatsApp as a non-interactive element labelled exactly «WhatsApp — Coming soon» — no anchor, no href, `aria-disabled="true"`, not keyboard-focusable.
_Was: WhatsApp label plus a separate Coming soon badge text, inside the manager contact block._

#### Scenario: WhatsApp is not a link
- Given the banner is rendered
- When the user inspects the WhatsApp action
- Then it contains no anchor or button and carries no `href`

#### Scenario: WhatsApp is disabled and unfocusable
- Given the banner is rendered
- When assistive tech or keyboard navigation reaches the actions
- Then the WhatsApp element has `aria-disabled="true"`, has no `tabindex`, and its visible text is exactly «WhatsApp — Coming soon»

_Provenance:_ ISTL-7546 · `partnership-manager-banner.component.spec.ts` · unit

### Requirement: Keyboard operability of the contact actions
The partnership manager banner's Telegram and Email actions SHALL be the only focusable controls in the banner, activate natively on Enter (no host form intercepts it, so no keydown handling is needed), and show a 2px white focus outline with a 2px offset; the WhatsApp element SHALL stay out of the tab order.
_Was: the actions stopped the Enter keydown from reaching the provider form's Enter-cancel, and the focus outline was accent (red) coloured._

#### Scenario: Only the two channel links are focusable
- Given the banner is rendered
- When the focusable elements inside it are enumerated
- Then exactly two links exist (Telegram, Email), neither carries a keydown handler attribute, and the WhatsApp element is not focusable

#### Scenario: Focus indicator is visible on the dark banner
- Given the user Tabs onto the Telegram action and then the Email action on `/leads`
- When focus lands, despite the app-wide reset that removes outlines
- Then each shows a 2px white outline offset 2px, and the next Tab skips the WhatsApp element

_Provenance:_ ISTL-7546 · `partnership-manager-banner.component.spec.ts` · unit

### Requirement: Responsive action row
The partnership manager banner SHALL adapt in three tiers driven by its own width (container queries): at >=1240px one row of three columns (identity | help list | stacked actions); between 700px and 1239px two rows (identity + stacked actions, then the full-width help list); below 700px a single column with full-width actions at least 44px tall, the byline remaining visible.
_Was: a single 768px viewport breakpoint that stacked the three actions and hid the byline._

#### Scenario: Desktop banner is one row of three columns
- Given `/leads` shows the banner at a 1920px-wide viewport with the sidebar closed
- When the layout is measured
- Then the identity group, the help list and the action column share one horizontal band (overlapping vertical extents), ordered left-to-right, with the three actions stacked vertically at equal width and height in the right column

#### Scenario: Mid-width banner is two rows
- Given `/leads` shows the banner at a 1280px-wide viewport
- When the layout is measured
- Then the identity group and the stacked action column share the first band, and the help list sits entirely below both, spanning the banner width

#### Scenario: Mobile stacking
- Given `/leads` shows the banner at a 375px-wide viewport
- When the layout is measured
- Then identity, help list and actions are stacked in that order, each action is full width and at least 44px tall, and the byline «Typically replies within 1 business day» is visible

_Provenance:_ ISTL-7546 · verify · `/leads` at 1920 / 1280 / 375px

### Requirement: Partnership manager banner visual treatment
The partnership manager banner SHALL render as a dark full-width banner (surface `--color-background`, 14px radius matching the sibling next-purchase banner, 24px padding, 14px gap to the filters) spanning the leads container width, holding the circular photo avatar with a green dot, a light-blue eyebrow, a large white name, a subtle divider before the help list, and three stacked equal-size actions: Telegram (white background, light-blue text), Email (dark-navy `--color-dark-new` background, white text) and the greyed, outlined WhatsApp placeholder.

#### Scenario: Banner spans the leads container width
- Given `/leads` shows the banner at a 1920px-wide viewport
- When the banner's box is measured
- Then its width equals the search-filters card's width and the three actions have equal width and height

#### Scenario: Banner matches the approved mockup
- Given `/leads` shows the banner on desktop
- When compared against the ticket's «Current (greyed-out WhatsApp)» mockup
- Then the dark surface, avatar, eyebrow/name/byline typography, the divider + 2x2 help list and the three stacked action styles match its intent (+- fidelity — generated art, tokens over pixels), with the WhatsApp row grey and visibly disabled

_Provenance:_ ISTL-7546 · verify · mockup 33062 against `/leads`
