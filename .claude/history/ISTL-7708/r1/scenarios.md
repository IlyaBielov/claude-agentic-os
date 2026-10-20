**Capability: icon-system** (spec: `.claude/specs/icon-system/spec.md` · _new_)
Already true (living spec — gate context, not re-certified): none — new capability

## ADDED Requirements
### Requirement: Single sprite source
The `app-icon` component SHALL render every icon as `<svg><use href="<sprite-url>#<name>">` where `<sprite-url>` is the content-hashed URL of the one sprite `src/assets/icons/icons.svg`, and SHALL expose no `file` input.
#### Scenario: Icon URL is the single sprite plus the symbol fragment
- Given `<app-icon name="wallet" />` · When it renders · Then the `<use>` `xlink:href` equals the imported sprite URL followed by `#wallet`, the URL contains `icons` and `.svg`, and contains no `?ts=` / `?v=` query
#### Scenario: A `file` binding is rejected by the compiler
- Given a rendered `<app-icon>` with `name` set · When `componentRef.setInput('file', 'lucide-icons')` is called · Then it throws NG0303 (`file` is no input of `app-icon`; a `[file]` binding in any template already fails the AOT build with NG8002)
#### Scenario: Size drives the svg box, 24 by default
- Given `<app-icon name="x" />` and `<app-icon name="x" [size]="16" />` · When they render · Then the first `<svg>` has `width="24" height="24"` and the second `width="16" height="16"`

### Requirement: Icons are decorative by default
The `app-icon` component's inner `<svg>` SHALL carry `aria-hidden="true"` and `focusable="false"`, so an icon never enters the accessibility tree or the tab order on its own (a labelled control labels itself).
#### Scenario: Inner svg is hidden from assistive tech
- Given `<app-icon name="x" />` · When it renders · Then its `<svg>` has `aria-hidden="true"` and `focusable="false"`
#### Scenario: Converted partnership-banner help icons stay hidden from AT
- Given the partnership manager banner renders its help list through `<app-icon>` · When assistive tech reads the list · Then every `svg` inside the list still carries `aria-hidden="true"` (the existing `partnership-manager-banner.component.spec.ts:116-118` assertion, untouched)

### Requirement: No per-file sprite references in the app
The app source SHALL contain no `file=` / `[file]` on `<app-icon>`, no `iconFile` / `icon.file` configuration, and no `<use>` pointing at `/assets/icons/` outside the icon component.
#### Scenario: Zero file attributes on app-icon
- Given the worktree after implementation · When `grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l` runs · Then it prints `0`
#### Scenario: Zero dynamic file plumbing
- Given the worktree · When `grep -rnE "iconFile|icon\.file|\[file\]=" src/app --include='*.ts' --include='*.html'` runs · Then the only matches are `files-list.component.html:3` (`<app-files-list-item [file]`, unrelated) — none on `app-icon`
#### Scenario: Zero references to a deleted sprite
- Given the worktree · When `grep -rn "assets/icons/" src` runs · Then the only match is the sprite import in `icon.component.ts`; `ls src/assets/icons` lists exactly `icons.svg`

### Requirement: One sprite file within the size budget
`src/assets/icons` SHALL hold exactly one file, `icons.svg`, between 120 and 180 KB, with one symbol per id and a `viewBox` on every symbol.
#### Scenario: Sprite size is inside the budget
- Given the merged, svgo-optimized sprite · When `ls -l src/assets/icons` (or `stat -c %s src/assets/icons/icons.svg`) runs · Then exactly one file is listed and its size is ≥ 122,880 and ≤ 184,320 bytes
#### Scenario: No duplicate ids and no symbol without a viewBox
- Given the merged sprite · When `node scripts/check-icons.mjs` runs · Then it reports 0 duplicate ids and 0 symbols without `viewBox`

### Requirement: Icon inventory check script
`scripts/check-icons.mjs` SHALL exit 0 only when every icon name used in `src/app` resolves to a symbol in `icons.svg`, every symbol is referenced at least once, and no id is duplicated; otherwise it SHALL list the offenders and exit 1.
#### Scenario: Clean tree passes
- Given the implemented worktree · When `node scripts/check-icons.mjs` runs · Then it exits 0 and prints the counts (symbols, names resolved, 0 unresolved, 0 unused, 0 duplicates)
#### Scenario: An unknown name fails the check
- Given a temporary `<app-icon name="no-such-icon" />` added to any template · When the script runs · Then it exits 1 and names `no-such-icon` with its file:line
#### Scenario: An unused symbol fails the check
- Given a temporary `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` appended to `icons.svg` · When the script runs · Then it exits 1 and names `orphan-symbol`

### Requirement: Canonical drawings for duplicated ids
For each id that was duplicated across the old sprites, the merged sprite SHALL keep one drawing under the bare id (the Lucide drawing where `lucide-icons.svg` had one, else the drawing with the most consumers), drop copies with the same viewBox and body, and keep every visibly different drawing under `<id>-<source-stem>` with its consumers re-pointed — so no page changes its glyph.
#### Scenario: Pages whose id was re-pointed look as before
- Given the untouched tree (origin/main) and the implemented tree, both served · When the header (`wallet`, `cart`, `menu`, `close`, `chevron-down`, `headset`, `heart`), the sidebar (`settings`, `logout`, `cart`, `heart`), filters-more (`close`), the lead card provider `svg-info`, the ai-search `svg-info`, the balance `cart`, the coupon-club quiz icons and the auto-match program card actions are screenshotted on both · Then each icon's glyph is the same drawing at the same size (a changed glyph is a FAILED row, not an aside)
#### Scenario: Consumers of an identical-copy id render the Lucide drawing
- Given an id whose copies were byte-identical after normalization (e.g. `check`, `x`, `chevron-right` across `lucide-icons`/`automatch-icons`/`header-icons`) · When `check-icons.mjs` and the sprite are inspected · Then exactly one `<symbol id="…">` exists for it and the pages using it show the same glyph as before

### Requirement: One sprite request per session
The browser SHALL fetch the sprite once per session — a single 200 for `media/icons-<hash>.svg` on the first page — and SHALL fetch no sprite on later navigations; no request SHALL go to `/assets/icons/*.svg`, and every rendered `<app-icon>` SHALL point at a symbol that exists in the sprite (no empty icon).
#### Scenario: One sprite fetch across the session
- Given a fresh login as the admin-wholesaler e2e user with request capture · When the session opens `/leads`, then `/auto-match`, then the admin users page · Then exactly one request matched `/media/icons-*.svg` (status 200) over the whole session, zero requests matched `/assets/icons/`, and the pages after the first issued no sprite request (a 304 or a memory/disk-cache hit is not a new request)
#### Scenario: Every icon on the route resolves to a symbol
- Given the same session · When on each route the set of `app-icon svg use[href]` fragments is collected and compared with the `<symbol id>` set of the fetched sprite · Then every fragment is in the set (0 unresolved) and no `app-icon svg` has an empty bounding box (`getBBox().width > 0` for every visible icon)
#### Scenario: Game Mode page shows no empty icon
- Given `ilya-wholesaler@` (Game Mode ON on dev) · When `/game-mode` loads · Then the Network panel shows no new sprite request after the first page and no `/assets/icons/` request, and every icon on the page renders non-empty
#### Scenario: Production build emits exactly one hashed sprite
- Given `npm run build:prod` · When it finishes · Then it exits 0, `dist/stl/browser/media/` contains exactly one `icons-*.svg`, the main chunk contains the string `media/icons-`, and no built file references `assets/icons/` other than the unhashed asset copy itself

### Requirement: Converted raw sprite references
The partnership manager banner's three help icons and the header minicart's cart icon SHALL render through `<app-icon>` from the single sprite instead of raw `<use xlink:href="/assets/icons/lucide-icons.svg#…">` / an inlined `<svg>`.
#### Scenario: Partnership banner help icons come from the sprite
- Given the partnership manager banner renders · When the help list is inspected · Then it contains three `app-icon` hosts with `name` `settings`, `file-text`, `target` (plus the untouched fourth item), each `use` href is the sprite URL + `#<name>`, and the list has no `xlink:href` containing `lucide-icons`
#### Scenario: Minicart cart icon is the sprite's cart
- Given the mobile header renders the minicart link · When its icon is inspected · Then it is `<app-icon name="cart">` whose `<use>` resolves to the sprite, the inline `<path d="M7.31768 …">` is gone, and the icon renders white (inherited `currentColor`) with the badge in place, as before

**Capability: sidebar-support-menu** (spec: `.claude/specs/sidebar-support-menu/spec.md`)
Already true (living spec — gate context, not re-certified): Support Center lists «Create support ticket» above «Refund a lead», same tile structure, same `/issue-create` route, visible to all roles, both active on that route

## MODIFIED Requirements
### Requirement: Create support ticket tile content
The «Create support ticket» tile SHALL render the same tile structure as «Refund a lead»: a sprite icon (`issue-create` from the single `icons.svg` sprite), the title, and the subtitle «Get help from support team».
_Was: the icon was the `issue-create` symbol from the `menu-icons` sprite (`/assets/icons/menu-icons.svg?ts=20261006#issue-create`)._
#### Scenario: Subtitle text and shared styling element
- Given the Support Center menu renders · When the «Create support ticket» tile is displayed · Then its subtitle element contains «Get help from support team» and uses the same subtitle element/class as the «Refund a lead» tile's subtitle
#### Scenario: Icon comes from the single sprite
- Given the Support Center menu renders · When the «Create support ticket» tile is displayed · Then its `<use>` href equals the imported sprite URL followed by `#issue-create` and contains no `menu-icons` and no `?ts=`
#### Scenario: Visual parity with the Refund a lead tile
- Given the running app with the sidebar expanded · When the two Support Center tiles are compared · Then the new tile matches the «Refund a lead» tile's box metrics, typography, and icon slot, and the icon glyph renders non-empty (no blank sprite slot)

Also touches: partnership-manager-banner — none of its requirements changes; «Help topics list» still has four items each with a decorative, AT-hidden leading icon, now rendered by `<app-icon>` (its unit spec `partnership-manager-banner.component.spec.ts` is not edited).

## Spec map
| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| No per-file sprite references · Zero file attributes on app-icon | AC1 | ★ check | `grep -rEo '<app-icon[^>]*\bfile=' src/app \| wc -l` | prints `0` — not e2e: a source grep, no browser sees it | `src/app/**/*.html`, `src/app/**/*.component.ts` |
| No per-file sprite references · Zero dynamic file plumbing | AC1 | check | `grep -rnE "iconFile\|icon\.file\|\[file\]=" src/app` | only `files-list.component.html:3` | `src/app/shared/ui/tab-group/**`, `src/app/pages/profile/**`, `src/app/pages/leads/leads-list/leads-auto-match-banner/**`, `src/app/pages/auto-match-subscription/**` |
| No per-file sprite references · Zero references to a deleted sprite | AC1 | check | `grep -rn "assets/icons/" src` + `ls src/assets/icons` | one match (`icon.component.ts` import); `icons.svg` only | `src/assets/icons/**`, `src/app/shared/ui/icon/**`, `src/app/pages/leads/leads-list/partnership-manager-banner/**`, `src/app/shared/components/shopping-cart/leads-minicart/**`, `src/app/pages/coupon-club-quiz/quiz-step.model.ts` |
| Single sprite source · A `file` binding is rejected by the compiler | AC1 · own — the compiler, not only the grep, guards the removal; rewritten at the implement gate 2026-10-14 | unit | `src/app/shared/ui/icon/icon.component.spec.ts` (component) | `componentRef.setInput('file', …)` throws `/NG0303/` | `src/app/shared/ui/icon/**` |
| One sprite file within the size budget · Sprite size is inside the budget | AC2 | ★ check | `ls -l src/assets/icons` / `stat -c %s src/assets/icons/icons.svg` | one file, 122,880 ≤ bytes ≤ 184,320 — not e2e: a source-tree size | `src/assets/icons/**` |
| One sprite file within the size budget · No duplicate ids and no symbol without a viewBox | AC2* — the budget is met by dedupe + svgo, not by dropping symbols | check | `node scripts/check-icons.mjs` | 0 duplicates, 0 without viewBox | `src/assets/icons/**`, `scripts/check-icons.mjs` |
| One sprite request per session · One sprite fetch across the session | AC3 | ★ verify | running app, DevTools Network across `/leads → /auto-match → users` (local e2e PERF-01 never committed — user) | `page.on('request')` count of `/media/icons-*.svg` === 1 (200), `/assets/icons/` === 0 across `/leads → /auto-match → users` | `src/app/shared/ui/icon/**`, `src/assets/icons/**`, `angular.json` |
| One sprite request per session · Every icon on the route resolves to a symbol | AC3 | verify | running app, `use[href]` audit (local e2e PERF-02 never committed — user) | `use[href]` fragments ⊆ sprite `<symbol id>` set; `getBBox().width > 0` for every visible `app-icon svg` | `src/app/**`, `src/assets/icons/**` |
| One sprite request per session · Game Mode page shows no empty icon | own — AC3 names /game-mode, but a fresh e2e user has no Game Mode and `ilya-wholesaler@` does; hand evidence, not a test | verify·manual | running app `/game-mode` as `ilya-wholesaler@`, DevTools Network | 0 new sprite / `assets/icons` requests after the first page; every icon non-empty | `src/app/modules/game-mode/**`, `src/app/pages/game-mode/**`, `src/assets/icons/**` |
| One sprite request per session · Production build emits exactly one hashed sprite | AC3 · own — Decision 1 must be proven on the real build, not assumed | check | `npm run build:prod` + `ls dist/stl/browser/media/icons-*.svg` + `grep -l "media/icons-" dist/stl/browser/main-*.js` | exit 0; exactly one file; main chunk references it | `angular.json`, `src/app/shared/ui/icon/**`, `src/assets/icons/**` |
| Single sprite source · Icon URL is the single sprite plus the symbol fragment | AC3 · own — the unit seam behind the request count | unit | `src/app/shared/ui/icon/icon.component.spec.ts` (component) | `use` `xlink:href` === `${spriteUrl}#wallet`, no `?ts=` | `src/app/shared/ui/icon/**` |
| Single sprite source · Size drives the svg box, 24 by default | AC3 · own — characterization of the only existing behavior app-icon keeps | unit | `src/app/shared/ui/icon/icon.component.spec.ts` (component) | `svg[width][height]` 24 / 16 | `src/app/shared/ui/icon/**` |
| Icon inventory check script · Clean tree passes | AC4 | ★ check | `node scripts/check-icons.mjs` | exit 0, 0 unresolved / 0 unused / 0 duplicates — not e2e: a source-tree audit | `scripts/check-icons.mjs`, `src/assets/icons/**`, `src/app/**` |
| Icon inventory check script · An unknown name fails the check | AC4* — a script that never fails proves nothing | check | `node scripts/check-icons.mjs` with a temporary `name="no-such-icon"` | exit 1, names the file:line | `scripts/check-icons.mjs` |
| Icon inventory check script · An unused symbol fails the check | AC4* — the "every symbol used" half | check | `node scripts/check-icons.mjs` with a temporary orphan `<symbol>` | exit 1, names `orphan-symbol` | `scripts/check-icons.mjs` |
| One sprite request per session · Every icon on the route resolves to a symbol (AC13 route walk) | AC13 | ★ verify | running app, AC13 route walk as admin-wholesaler (local e2e PAGE-01 never committed — user) | on every route: 0 unresolved `use` fragments, 0 empty `app-icon` boxes, 0 console errors | `src/app/**`, `src/assets/icons/**` |
| Canonical drawings for duplicated ids · Pages whose id was re-pointed look as before | own — Decision 2 promises zero glyph change; a screenshot pair is hand evidence, not a test | verify·manual | running app vs origin/main serve: header, sidebar, filters-more, lead card, ai-search, balance, coupon-club quiz, auto-match program card | before/after screenshot pairs, same glyph at same size | `src/assets/icons/**`, `src/app/core/components/**`, `src/app/modules/search-filters/**`, `src/app/pages/leads/leads-list/lead-item/**`, `src/app/pages/coupon-club-quiz/**`, `src/app/pages/auto-match-list/**`, `src/app/shared/components/balance/**` |
| Canonical drawings for duplicated ids · Consumers of an identical-copy id render the Lucide drawing | AC13* — the dedupe half of Decision 2 | check | `node scripts/check-icons.mjs` + `grep -c 'id="check"' src/assets/icons/icons.svg` | exactly one symbol per id | `src/assets/icons/**` |
| Converted raw sprite references · Partnership banner help icons come from the sprite | AC13 · own — the three raw `<use>` the ticket names | unit | `src/app/pages/leads/leads-list/partnership-manager-banner/partnership-manager-banner.component.spec.ts` (component; a new `it`, existing ones untouched) | three `app-icon[name]` in the list, `use` href = sprite + `#name`, no `lucide-icons` | `src/app/pages/leads/leads-list/partnership-manager-banner/**` |
| Icons are decorative by default · Converted partnership-banner help icons stay hidden from AT | AC13 · own — the existing living-spec assertion must stay green through the conversion | unit | `partnership-manager-banner.component.spec.ts:106-119` (existing, unchanged) | every `svg` in the list has `aria-hidden="true"` | `src/app/pages/leads/leads-list/partnership-manager-banner/**`, `src/app/shared/ui/icon/**` |
| Icons are decorative by default · Inner svg is hidden from assistive tech | AC13 · user — Decision 3 at the plan gate | unit | `src/app/shared/ui/icon/icon.component.spec.ts` (component) | `svg[aria-hidden="true"][focusable="false"]` | `src/app/shared/ui/icon/**` |
| Converted raw sprite references · Minicart cart icon is the sprite's cart | own — the inlined icon the ticket moves back; hand evidence at 375px | verify·manual | running app, mobile viewport (375px) header minicart | `app-icon[name=cart]` present, white glyph + badge as before, no inline path | `src/app/shared/components/shopping-cart/leads-minicart/**`, `src/assets/icons/**` |
| Create support ticket tile content · Icon comes from the single sprite | AC14 · own — the sidebar-menu spec AC14 names asserts the sprite URL | unit | `src/app/core/components/sidebar/sidebar-menu/sidebar-menu.component.spec.ts:114-123` (component, assertion updated) | `use` href === `${spriteUrl}#issue-create` | `src/app/core/components/sidebar/sidebar-menu/**`, `src/app/shared/ui/icon/**` |
| (build + suite green) | AC14 | ★ check | `bash .claude/scripts/fe-check.sh ISTL-7708 lint tsc suite` + `npm run build:prod` | `RESULT: PASS`; build exit 0, no budget ERROR/WARNING — not e2e: CI commands | `*` |
| Create support ticket tile content · Visual parity with the Refund a lead tile | own — living-spec regression of `sidebar-support-menu` | verify·manual | running app, sidebar expanded, Support Center | both tiles same metrics, icon non-empty | `src/app/core/components/sidebar/**`, `src/assets/icons/**` |

Unit rows exist (7) → the Specs step (`/dev-specs`) runs: `icon.component.spec.ts` (new, 5 specs), `partnership-manager-banner.component.spec.ts` (+1), `sidebar-menu.component.spec.ts` (1 assertion). Note for the spec-author: the sidebar assertion and the icon URL specs import `spriteUrl` from the same `.svg` module the component does — the `svg-url.d.ts` + `angular.json` loader must land in the same step (RED today because `file`/`?ts=` are still in the URL, not because the import is missing; if the loader is not in place at Specs time, assert on `/icons[-.\w]*\.svg#wallet$/` and the absence of `?ts=` instead).
