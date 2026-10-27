
## round 1 · 2026-10-26T11:05:31+02:00
AC13 unit specs (all red on assertions: no app-icon rendered yet, FA <i> still in templates; 11 red, the 2 emit-on-click tests of table-sort and the rest of existing specs are green guards of behavior that works today):
- src/app/shared/components/leads-filters/leads-filters.component.spec.ts — Saved filter bell follows the notification flag — red: no app-icon in saved-filter rows
- src/app/shared/components/table-sort/table-sort.component.spec.ts — Table sort caret follows the sort direction — red: no app-icon/#sort-up; the two click-emit its are guards (green)
- src/app/shared/components/star-rating/star-rating.component.spec.ts — Star rating fills the stars up to the active rate — red: 0 app-icon of 5
- src/app/pages/leads/lead-edit/certificate-record/certificate-record.component.spec.ts — Certificate record badge — red: no app-icon
- src/app/shared/components/social/social.component.spec.ts — Social links render brand symbols — red: no app-icon in links
No stubs.

## round 2 · 2026-10-26T12:30:49+02:00
Fix-round regression tests, AC13 (all 6 red on assertions; no guards, no stubs). Each sits in a `Scenario: Social links render brand symbols from the sprite - icons stay on the text line` block: the `Replaced icons keep…` scenarios are verify-routed, so fe-check/red-proof do not attribute their blocks to AC13; this unit title is the nearest owned one. Specs assert DOM/computed-style invariants any listed fix satisfies (jsdom has no layout, global styles.scss is not loaded).
- src/app/pages/company/company-users/company-users.component.spec.ts — invite button: red, app-icon lacks matButtonIcon; roles hint: red, no inline-block / icon-label flex row
- src/app/pages/leads/lead-edit/lead-edit.component.spec.ts — Resurrect: red, no matButtonIcon on recycle icon (reads the template file; lead-edit is too heavy to render)
- src/app/modules/properties/components/property-item/property-item-components/property-item-dates/property-item-dates.component.spec.ts — 4 badges not icon-label/flex: red
- src/app/pages/subscription2/subscription2-edit/subscription2-edit-params/subscription2-param/subscription2-param.component.spec.ts — «?» not inline-block / icon-label: red
- src/app/modules/properties/components/buyers-modal/buyer-import/buyer-import.component.spec.ts — file name sits in the icon-label div, no own ellipsis box: red

## round 3 · 2026-10-26T12:37:12+02:00
Review-gate rewrite of a weak spec, AC13. The other fix items (company-users invite and roles hint, lead-edit Resurrect, subscription2-param, buyer-import) were written in round 2 and are not written twice.
- src/app/modules/properties/components/property-item/property-item-components/property-item-dates/property-item-dates.component.spec.ts — now asserts the three icon badges (views, Created, Publish) with their sprite symbol, text and one-line layout; the Posted badge stays text-only. Green on the current tree (template already has icon-label), red on origin/main on an assertion. No stubs, no guards.

## round 4 · 2026-10-26T13:10:00+02:00
Fix-round regression tests, AC13 (4 red on assertions; no guards, no stubs). All in the `Scenario: Social links render brand symbols from the sprite - icons stay on the text line` block (nearest unit-owned title). jsdom has no layout, so the prefix-icon specs scan document.styleSheets for the class rule's own `display` (the ng-deep flex rule would mask a computed-style check).
- closer-program-choose-lead.component.spec.ts — `.choose-lead__field-icon` rule has no `display: block` (red: [''])
- closer-program-submission.component.spec.ts (new) — `.closer-program-submission__field-icon` rule has no `display: block` (red: [''])
- company-users.component.spec.ts — invite icon margin-right is 0, expected 8px
- lead-edit.component.spec.ts — recycle icon has no `lead-edit__resurrect-icon` class / margin-right 8px rule (reads template + scss)
