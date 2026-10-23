## round 1 · 2026-10-14T13:10:00+03:00 · panel · 9 dimensions · bundle FRESH

Blocking: 0 · non-blocking: 2 (not adversarially refuted) · pre-existing: 0 · coverage gaps: none
Dimensions clean: rxjs-signals, security, a11y, ui-parity, spec-quality, spec-tamper, spec-delta

### 🟡 Non-blocking (optional — recorded, fixed only if the gate picks it; NOT adversarially refuted)
- `scripts/check-icons.mjs:109` — The guard only checks names that are written on an <app-icon> tag or a raw sprite URL. Icon names that come from TS configs (item.icon, step.icon, option.icon, card.iconName, tab.icon) are never checked against the sprite, so a typo there passes whenever the correct id is still used somewhere else. `referenced` is filled only from static `name="…"`, string literals inside `[name]="…"`, and `assets/icons/*.svg#…` URLs (lines 86-96); a config literal only ever adds to `used` (lines 98-100), and only when it already equals an id. Current tree checked: no such typo. → **failing input:** change `icon: 'my-leads'` to `icon: 'my-lead'` in src/app/core/components/bottom-nav/bottom-nav.component.ts — `node scripts/check-icons.mjs` still exits 0 (my-leads is still used by the sidebar configs), the bottom-nav MyCRM slot renders an empty 16px icon. → **fix:** also flag literals in icon-bearing config keys (`icon:`, `iconName:`, `inputIcon:` in .ts files) as referenced names, or narrow the header comment to template names only. _[correctness]_
- `src/app/pages/coupon-club/sections/coupon-club-motivated-sellers/coupon-club-motivated-seller-card/coupon-club-motivated-seller-card.component.ts:6` — Comment rewritten by this diff still justifies inline SVGs with a cache trap this change removes (the sprite is now content-hashed); the first sentence names a single sprite but still says «in any existing sprite». → **fix:** one-line WHY: `// 5 of the 8 spec glyphs (occupancy/ruler/bed/bath/key) have no symbol in icons.svg, so they render as inline SVGs in the template.` _[rules-conformance]_

## round 2 · 2026-10-14T13:30:00+03:00 · single reviewer · fix delta only (check-icons.mjs + seller-card comment)

### Blocking
- 🔴 `scripts/check-icons.mjs:58-63` — the new component exemption (`rendersSprites()`: a `*.component.ts` is checked only if it or its sibling `.html` contains `<app-icon`) skips a real sprite consumer: `src/app/core/components/sidebar/sidebar.component.ts` builds `INavMenu` items with `icon: 'affiliation'` (:105), `'provider'` (:230), `'issues'` (:273), `'automated-leads'` (:530), passed via `<app-sidebar-menu [menu]>` to `sidebar-menu-item.component.html:3` `<app-icon [name]="item()?.icon">`. Same class as round 1's finding, one nesting level away. → **failing input:** `icon: 'issues'` → `icon: 'issue'` at sidebar.component.ts:273 → `check-icons: OK`, exit 0; admins see an empty icon in «My Tickets» (likewise Provider Hub, Auto Coupon Club, Affiliate rows). → **fix (validated in a scratch mirror):** drop the sibling heuristic; list the non-sprite components explicitly in `NON_SPRITE_CONFIG_FILES` (`issue-category.enum.ts`, `cc-features.component.ts`, `coupon-club-steps.component.ts`, `coupon-club-motivated-sellers.component.ts`, `comping.component.ts`) and check every other `.ts`; `rendersSprites = path => !NON_SPRITE_CONFIG_FILES.has(basename(path))`; drop the now-unused `existsSync`. Mirror result: clean tree exit 0, 305 symbols, 288 names; `issue` typo → exit 1 `sidebar.component.ts:273`; bottom-nav `my-lead` still fires.

### Noted
- `check-icons.mjs:74/91` — `*.spec.ts` are scanned; a future spec fixture `icon: 'test-icon'` would fail the check (none today).
- `check-icons.mjs:53` — quoted keys, optional-typed keys, template literals not matched (missed checks only); a union `icon: 'a' | 'b'` notes only the first literal.
- `check-icons.mjs:57` — the comment on `NON_SPRITE_CONFIG_FILES` describes only `issue-category.enum.ts`; widen it if the set grows.
- Seller-card comment matches the fix-list text verbatim.

## closure · 2026-10-14T13:33:00+03:00 · no new round (review-round cap: 2)
- Round 2's 🔴 `scripts/check-icons.mjs:58-63` (component exemption) — RESOLVED in fix round 3 with the reviewer's own validated patch (explicit `NON_SPRITE_CONFIG_FILES`, heuristic dropped). Proven by verify round 4: the sidebar `issue` typo → exit 1 at `sidebar.component.ts:273`; bottom-nav `my-lead` → exit 1; clean tree exit 0, 305 symbols. Suite 1521/1521, spec-tamper CLEAN.
- Open: none blocking. Noted items of rounds 1–2 stay recorded above.
- The review bundle is the round-2 snapshot; `scripts/check-icons.mjs` changed after it (fix round 3) — /dev-push's freshness check will name it.
