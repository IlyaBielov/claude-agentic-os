---
paths:
  - "**/*.html"
  - "**/*.component.ts"
---

# Accessibility (CRITICAL — overrides training defaults)

The `verify` agent drives keyboard and focus paths, so these are enforced, not aspirational.

- **Semantics first.** Use the real element — `<button>`, `<a>`, `<nav>`, `<label>`, `<h1..h6>`. ARIA fills gaps in native semantics; it never replaces them. A `<div>` with a click handler acting as a button is a finding.
- **Keyboard reachable.** Every interactive control is focusable and operable by keyboard (Enter/Space/arrows as appropriate) with a **visible focus ring**. No click-only handlers.
- **Labels.** Every input has an associated `<label for>` or an `aria-label`/`aria-labelledby`. Icon-only buttons carry an `aria-label`.
- **Images.** Meaningful `alt` text; decorative images get `alt=""` (recall: `ngSrc`, never raw `<img>`).
- **Announce dynamic changes.** Toasts, inline errors, and async results use `aria-live` (`polite`/`assertive`) so they reach screen readers.
- **Color is never the only signal** — pair it with text, an icon, or a shape (ties into the same state-parity thinking the `reviewer` applies).
- Manage focus on route change / modal open-close: move focus into the new context, restore it on close, and trap it inside modals.
