# ISTL-7699 — RED baseline (fix round: Stripe fonts)

Combined run 2026-10-12 · `fe-check.sh ISTL-7699 test <2 specs>` · tsc clean · **10 red / 1 green** (11 tests, 2 files)

## src/app/modules/stripe-payment/stripe-fonts.spec.ts — 8 red
Imports the module namespace and calls `stripeFontSources` through a cast to the plan's signature
`(Pick<Document,'baseURI'|'styleSheets'>) => CustomFontSource[]`, so tsc stays clean and the missing
export fails at run time (`TypeError: (void 0) is not a function`) — missing implementation, not setup.
Real `CSSFontFaceRule`s from `<style>` elements, wrapped as `{href, cssRules}` sheets.
- Stripe font sources are the shell's Poppins faces with absolute hashed URLs → 5 tests: exactly four Poppins 400/500 entries · style/display/unicodeRange copied · `src` absolute hashed regex · no Google host · Inter and Poppins 300/600/700 absent
- An inline stylesheet resolves font URLs against the document base → `href` null, `baseURI` `https://host/coupon-club-checkout` → `https://host/media/poppins-latin-400-normal-h1.woff2`
- A cross-origin stylesheet is skipped, not fatal → throwing `cssRules` getter first, then the shell sheet; no throw, 4 entries
- No Poppins rule yields no font source and never a third-party fallback → `[]`, no `cssSrc`

## src/app/modules/stripe-payment/components/address-element/address-element.component.spec.ts — 2 red · 1 green
Template overridden to `''`, typed fakes of `StripePaymentState` / `UserStore`, a real `<style>` with the Poppins 400 face (relative `src`).
- The Address Element hands the resolved sources to its Elements group:
  - 🔴 `elementsOptions().fonts` is one same-origin custom source → `AssertionError: expected { Object (cssSrc) } to match object { family: 'Poppins', weight: '400' }`
  - 🔴 no `cssSrc` entry → `AssertionError: expected { Object (cssSrc) } to not have property "cssSrc"`
  - 🟢 `appearance.variables.fontFamily` stays `'Poppins, sans-serif'` — regression guard, green by design

## Owed to step 6 (verify)
3 `verify·e2e` (coupon-club-checkout · auto-match-signup · card groups without fonts) + 4 `verify·manual` (2 greps · build:prod · authed /subscription2-edit).

---
# Round 2 — fixtures rewritten (implement gate: jsdom CSSOM drops `src` / `font-display` / `unicode-range` from `@font-face`)

Same 11 tests, same assertions and expected values; only fixtures changed:
- `stripe-fonts.spec.ts` — fake `CSSFontFaceRule`-like rules (`Pick<CSSFontFaceRule,'type'> & { style: Pick<CSSStyleDeclaration,'getPropertyValue'> }`) in fake `{ href, cssRules }` sheets inside a fake `{ baseURI, styleSheets }` document; direct named import of `stripeFontSources`.
- `address-element.component.spec.ts` — `vi.spyOn(document, 'styleSheets', 'get')` returns one fake sheet with a Poppins 400 rule (relative src); Angular DOCUMENT and TestBed untouched.

RED proof (`spec-tamper.sh prove-new`, detached origin/main tree, control `fortune-wheel.utils.spec.ts` passed in the same run):
- 🔴 `address-element.component.spec.ts` — red on an assertion without the feature (`fonts` is the Google `cssSrc`)
- 🔴 `stripe-fonts.spec.ts` — red because `stripeFontSources` does not exist without the ticket's files (round 1 showed the same as `is not a function`)

Against the current worktree implementation: 11/11 green, tsc + lint clean (`fe-check.sh tsc lint test`, 69 s).
