# ISTL-7707 — RED baseline, round 2 (2026-10-12)

Combined run: `fe-check.sh ISTL-7707 tsc test <7 specs>` → 🟢 tsc clean · 🔴 Test Files 7 failed (7) · Tests 17 failed | 9 passed (26). Every failure is an `AssertionError`; no compile / import / setup error. Round-1 baseline kept in `specs.red.r1.md`.

| Spec file | Scenario | red / green | Red reason (today's tree) | Green guards |
|---|---|---|---|---|
| shared/components/lead-ai-analyzed-text-dialog/…spec.ts (NEW) | AI dialog sphere · Dialog renders the sphere through ngSrc | 4 / 1 | no `img.lead-ai-summary-header-title__image` (GIF inside `@defer`); placeholder div has inline `style` | summary heading still renders |
| shared/components/upsells-offer/lead-checkout-upsell-item/…spec.ts (NEW) | Dynamic image in a fixed box uses fill | 2 / 1 | no `fill`, no `ngsrc` | no width/height (negative half) |
| shared/components/provider-info/…spec.ts (NEW, renders through ProviderInfoModule) | NgModule-declared component renders through the directive | 2 / 1 | no `ng-img`, no `fill` | `src` = logo URL (turns red if ngSrc lands without the module import) |
| pages/coupon-club-quiz/…/quiz-paywall.component.spec.ts (UPDATED) | Quiz paywall photo · Template references the WebP with its dimensions | 1 / 3 | `width` is `1024`, expected `800` | no `priority`; WebP src; non-empty alt (round 1) |
| pages/auth/components/auth-header/…spec.ts (NEW) | Static asset tag migrated | 2 / 1 | no `ng-img`; no `width` | non-empty alt |
| pages/homepage2/…/homepage-default-banner/…spec.ts (NEW) | Landing hero is the only priority image | 4 / 1 | no `ng-img`; `width="auto"` vs 900 (ttinv.png IHDR 900×900); no `fetchpriority`; 0 `priority` in template (template read via `fs`) | no `loading` in template (via `fs`) |
| pages/event-balance-packages/…/event-balance-packages-package/…spec.ts (NEW) | Package badge binds ngSrc with dimensions | 2 / 1 | no `ng-img`; no `width` (badge CDN webp VP8X 296×157) | no `priority` |

Notes
- Hero: `priority` makes NgOptimizedImage set `loading="eager"` in the DOM, so «no `loading` attribute» and «exactly one `priority`» are asserted against the template source (`fs`), not the rendered DOM.
- provider-info: an `IProvider` fake missing fields broke tsc on the authors' first runs; fixed by its author — tsc is clean in the combined run.
- Verify-routed scenarios still owed to step 6: 12 of round 2 (2 e2e in the company repo `UI-ASSETS-PAGE-01/02`, 10 manual).
