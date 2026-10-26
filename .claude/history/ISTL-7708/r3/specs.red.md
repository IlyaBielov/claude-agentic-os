## round 1 · 2026-10-20T13:08:01Z
AC6, all red (fe-check ac 6 FAIL):
- password-eye-icon.spec.ts — «Hidden state maps to eye-off and shown to eye»: red, stub throws 'not implemented' / map empty. Stub: src/app/shared/ui/icon/password-eye-icon.ts (compile-only; implementer replaces).
- change-password.component.spec.ts — «Change-password toggle flips the icon and the input type»: red, no app-icon (href '' — mat-icon today).
- issue-create-select-category.component.spec.ts — «Each category card renders its sprite symbol»: red, no app-icon in cards. Click/selected-class tests are on main behavior (green guards inside the block).
- issue-create-select-subscription.component.spec.ts — «Each subscription card renders its sprite symbol»: red, innerHTML not app-icon.
- info.component.spec.ts — «Info modal picks the error or the success icon»: red, mat-icon today; spinner branch is a green guard.

## round 2 · 2026-10-20T00:00:00Z
Fix round, AC6 regression tests (all red on an assertion; fe-check ac 6 FAIL). No stubs.
- property-sent-inquiry-modal.component.spec.ts — «DealSpeed modals, webview and shared widgets keep their icons»: success check svg is 24, expected 70.
- autorefund-settings.component.spec.ts — «Admin edit screens and settings labels keep their icons»: 7 label icons found; host display is `inline`, expected inline-block.
- info.component.spec.ts (+2 `it`, error and success) — «Info modal picks the error or the success icon»: host display `inline`, expected inline-block.
- bayers-export-modal-error.component.spec.ts — «DealSpeed modals…»: host display `inline`, expected inline-block.
- coupon-club-variant-a.component.spec.ts — «DealSpeed modals…»: `#benefits app-icon` display `inline`, expected inline-block.
- orders-settings-rating.component.spec.ts — «Admin edit screens…»: chip remove svg width 24, expected 18.
- deal-deadline-dialog.component.spec.ts — «DealSpeed modals…»: no button named Clear date / Clear time / Open time picker (3 tests).
guard: should render five 50px benefit icons (coupon-club-variant-a.component.spec.ts) — green by design, the size is already right.

## round 3 · 2026-10-20T00:00:00Z · fix round (regression tests, AC6)
- `property-sent-inquiry-modal.component.spec.ts` — «success icon host has width 70px»: red, `expected 'auto' to be '70px'`.
- `deal-deadline-dialog.component.spec.ts` — «visible focus ring for clear and time picker buttons» (component style text has `:focus-visible` outline 2px): red on the missing rule.
- guard: «should reach Clear date by Tab and clear it with Enter» — green by design (Tab + Enter path already works).
- Not written: global `styles.scss:872` rule — global stylesheet is not loaded in the unit build (probe of document styles showed no such rule), so no red test is possible → regressionLeft.
