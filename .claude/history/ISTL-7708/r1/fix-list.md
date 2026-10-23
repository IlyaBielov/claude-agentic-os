## round 1 — from verify · 2026-10-14T12:40:00+03:00
- FAILED · `scripts/check-icons.mjs` · Icon inventory check script · An unknown name fails the check — observed: exit 1 and names `no-such-icon  ←  src/app/shared/components/files-list/files-list.component.html` (file only); expected: the offender line ends in `<file>:<line>`.
  repro: append `<app-icon name="no-such-icon" />` to any template in the worktree, `node scripts/check-icons.mjs`; revert
  expect: output line for no-such-icon ends in `<file>:<line>`
- FAILED · `scripts/check-icons.mjs` · Icon inventory check script · An unused symbol fails the check — observed: a self-closing `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` is not parsed, the script exits 0 (`305 symbols … check-icons: OK`); a non-self-closing orphan does exit 1. Expected: exit 1 and `orphan-symbol` named for the literal self-closing Given too.
  repro: python/sed-insert `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` before the last `</svg>` of src/assets/icons/icons.svg, `node scripts/check-icons.mjs; echo $?`; revert
  expect: exit 1 and `orphan-symbol` listed under (b) symbols nobody uses
closed: implement done 2026-10-14T12:39:26+03:00

## round 2 — from review · 2026-10-14T13:15:00+03:00
- 🟡 non-blocking (user picked fix) · `scripts/check-icons.mjs:109` — names from TS configs (`icon:`, `iconName:`, `inputIcon:` … in .ts files: item.icon, step.icon, option.icon, card.iconName, tab.icon) are never checked as referenced names; a config literal only adds to `used` when it already equals an id, so a typo there passes whenever the correct id is used elsewhere. Failing input: `icon: 'my-leads'` → `icon: 'my-lead'` in src/app/core/components/bottom-nav/bottom-nav.component.ts — script still exits 0, the bottom-nav MyCRM slot renders empty. Fix: flag string literals of icon-bearing config keys in .ts files as referenced names so they go through the unresolved check (a). Keep the clean tree at exit 0 with 305 symbols.
  repro: change `icon: 'my-leads'` to `icon: 'my-lead'` in src/app/core/components/bottom-nav/bottom-nav.component.ts (backup copy first), `node scripts/check-icons.mjs; echo $?`; restore from the backup
  expect: exit 1 and `my-lead` listed under (a) unresolved with `bottom-nav.component.ts:<line>`
- 🟡 non-blocking (user picked fix) · `src/app/pages/coupon-club/sections/coupon-club-motivated-sellers/coupon-club-motivated-seller-card/coupon-club-motivated-seller-card.component.ts:6` — comment still justifies inline SVGs with the cache trap this change removed. Fix: replace lines 5-9 with `// 5 of the 8 spec glyphs (occupancy/ruler/bed/bath/key) have no symbol in icons.svg, so they render as inline SVGs in the template.`
closed: implement done 2026-10-14T13:17:03+03:00

## round 3 — from review · 2026-10-14T13:26:00+03:00
- 🔴 blocking (review round 2) · `scripts/check-icons.mjs:58-63` — the component exemption (`rendersSprites()`: `*.component.ts` checked only if it or its sibling `.html` contains `<app-icon`) skips real sprite consumers: `src/app/core/components/sidebar/sidebar.component.ts` passes `icon: 'affiliation'` (:105), `'provider'` (:230), `'issues'` (:273), `'automated-leads'` (:530) through `<app-sidebar-menu [menu]>` to `sidebar-menu-item.component.html:3` `<app-icon [name]="item()?.icon">`. Fix: drop the sibling heuristic; `NON_SPRITE_CONFIG_FILES = new Set(['issue-category.enum.ts', 'cc-features.component.ts', 'coupon-club-steps.component.ts', 'coupon-club-motivated-sellers.component.ts', 'comping.component.ts'])`; `rendersSprites = path => !NON_SPRITE_CONFIG_FILES.has(basename(path))`; drop the now-unused `existsSync`; widen the set's comment to cover all entries.
  repro: change `icon: 'issues',` to `icon: 'issue',` at src/app/core/components/sidebar/sidebar.component.ts:273 (backup copy first), `node scripts/check-icons.mjs; echo $?`; restore from the backup; then the same with bottom-nav `icon: 'my-leads'` → `'my-lead'`
  expect: exit 1 with `issue ← src/app/core/components/sidebar/sidebar.component.ts:273`; bottom-nav repro still exit 1; clean tree exit 0, 305 symbols, 0 in every group
closed: implement done 2026-10-14T13:27:27+03:00
