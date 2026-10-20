# Capability: Icon system
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Single sprite source
The `app-icon` component SHALL render every icon as `<svg><use href="<sprite-url>#<name>">` where `<sprite-url>` is the content-hashed URL of the one sprite `src/assets/icons/icons.svg`, and SHALL expose no `file` input.

#### Scenario: Icon URL is the single sprite plus the symbol fragment
- Given `<app-icon name="wallet" />` · When it renders · Then the `<use>` `xlink:href` equals the imported sprite URL followed by `#wallet`, the URL contains `icons` and `.svg`, and contains no `?ts=` / `?v=` query

#### Scenario: A `file` binding is rejected by the compiler
- Given a rendered `<app-icon>` with `name` set · When `componentRef.setInput('file', 'lucide-icons')` is called · Then it throws NG0303 (`file` is no input of `app-icon`; a `[file]` binding in any template already fails the AOT build with NG8002)

#### Scenario: Size drives the svg box, 24 by default
- Given `<app-icon name="x" />` and `<app-icon name="x" [size]="16" />` · When they render · Then the first `<svg>` has `width="24" height="24"` and the second `width="16" height="16"`

_Provenance:_ ISTL-7708 · `icon.component.spec.ts` · unit

### Requirement: Icons are decorative by default
The `app-icon` component's inner `<svg>` SHALL carry `aria-hidden="true"` and `focusable="false"`, so an icon never enters the accessibility tree or the tab order on its own (a labelled control labels itself).

#### Scenario: Inner svg is hidden from assistive tech
- Given `<app-icon name="x" />` · When it renders · Then its `<svg>` has `aria-hidden="true"` and `focusable="false"`

#### Scenario: Converted partnership-banner help icons stay hidden from AT
- Given the partnership manager banner renders its help list through `<app-icon>` · When assistive tech reads the list · Then every `svg` inside the list still carries `aria-hidden="true"` (the existing `partnership-manager-banner.component.spec.ts:116-118` assertion, untouched)

_Provenance:_ ISTL-7708 · `icon.component.spec.ts` · unit · ISTL-7708 · `partnership-manager-banner.component.spec.ts` · unit

### Requirement: No per-file sprite references in the app
The app source SHALL contain no `file=` / `[file]` on `<app-icon>`, no `iconFile` / `icon.file` configuration, and no `<use>` pointing at `/assets/icons/` outside the icon component.

#### Scenario: Zero file attributes on app-icon
- Given the worktree after implementation · When `grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l` runs · Then it prints `0`

#### Scenario: Zero dynamic file plumbing
- Given the worktree · When `grep -rnE "iconFile|icon\.file|\[file\]=" src/app --include='*.ts' --include='*.html'` runs · Then the only matches are `files-list.component.html:3` (`<app-files-list-item [file]`, unrelated) — none on `app-icon`

#### Scenario: Zero references to a deleted sprite
- Given the worktree · When `grep -rn "assets/icons/" src` runs · Then the only match is the sprite import in `icon.component.ts`; `ls src/assets/icons` lists exactly `icons.svg`

_Provenance:_ ISTL-7708 · check · `grep -rEo '<app-icon[^>]*\bfile=' src/app | wc -l` · ISTL-7708 · check · `grep -rn "assets/icons/" src` · ISTL-7708 · check · `grep -rnE "iconFile|icon\.file|\[file\]=" src/app`

### Requirement: One sprite file within the size budget
`src/assets/icons` SHALL hold exactly one file, `icons.svg`, between 120 and 180 KB, with one symbol per id and a `viewBox` on every symbol.

#### Scenario: Sprite size is inside the budget
- Given the merged, svgo-optimized sprite · When `ls -l src/assets/icons` (or `stat -c %s src/assets/icons/icons.svg`) runs · Then exactly one file is listed and its size is ≥ 122,880 and ≤ 184,320 bytes

#### Scenario: No duplicate ids and no symbol without a viewBox
- Given the merged sprite · When `node scripts/check-icons.mjs` runs · Then it reports 0 duplicate ids and 0 symbols without `viewBox`

_Provenance:_ ISTL-7708 · check · `ls -l src/assets/icons` · ISTL-7708 · check · `node scripts/check-icons.mjs`

### Requirement: Icon inventory check script
`scripts/check-icons.mjs` SHALL exit 0 only when every icon name used in `src/app` resolves to a symbol in `icons.svg`, every symbol is referenced at least once, and no id is duplicated; otherwise it SHALL list the offenders and exit 1.

#### Scenario: Clean tree passes
- Given the implemented worktree · When `node scripts/check-icons.mjs` runs · Then it exits 0 and prints the counts (symbols, names resolved, 0 unresolved, 0 unused, 0 duplicates)

#### Scenario: An unknown name fails the check
- Given a temporary `<app-icon name="no-such-icon" />` added to any template · When the script runs · Then it exits 1 and names `no-such-icon` with its file:line

#### Scenario: An unused symbol fails the check
- Given a temporary `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` appended to `icons.svg` · When the script runs · Then it exits 1 and names `orphan-symbol`

_Provenance:_ ISTL-7708 · check · `node scripts/check-icons.mjs`

### Requirement: Canonical drawings for duplicated ids
For each id that was duplicated across the old sprites, the merged sprite SHALL keep one drawing under the bare id (the Lucide drawing where `lucide-icons.svg` had one, else the drawing with the most consumers), drop copies with the same viewBox and body, and keep every visibly different drawing under `<id>-<source-stem>` with its consumers re-pointed — so no page changes its glyph.

#### Scenario: Pages whose id was re-pointed look as before
- Given the untouched tree (origin/main) and the implemented tree, both served · When the header (`wallet`, `cart`, `menu`, `close`, `chevron-down`, `headset`, `heart`), the sidebar (`settings`, `logout`, `cart`, `heart`), filters-more (`close`), the lead card provider `svg-info`, the ai-search `svg-info`, the balance `cart`, the coupon-club quiz icons and the auto-match program card actions are screenshotted on both · Then each icon's glyph is the same drawing at the same size (a changed glyph is a FAILED row, not an aside)

#### Scenario: Consumers of an identical-copy id render the Lucide drawing
- Given an id whose copies were byte-identical after normalization (e.g. `check`, `x`, `chevron-right` across `lucide-icons`/`automatch-icons`/`header-icons`) · When `check-icons.mjs` and the sprite are inspected · Then exactly one `<symbol id="…">` exists for it and the pages using it show the same glyph as before

_Provenance:_ ISTL-7708 · verify · running app vs origin/main serve: header, sidebar, filters-more, lead card, ai-search, balance, coupon-club quiz, auto-match program card · ISTL-7708 · check · `node scripts/check-icons.mjs`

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

_Provenance:_ ISTL-7708 · verify · running app, DevTools Network across `/leads → /auto-match → users`, running app, `use[href]` audit, running app `/game-mode` as `ilya-wholesaler@`, DevTools Network, running app, AC13 route walk as admin-wholesaler (local e2e PAGE-01 never committed — user) · ISTL-7708 · check · `npm run build:prod`

### Requirement: Converted raw sprite references
The partnership manager banner's three help icons and the header minicart's cart icon SHALL render through `<app-icon>` from the single sprite instead of raw `<use xlink:href="/assets/icons/lucide-icons.svg#…">` / an inlined `<svg>`.

#### Scenario: Partnership banner help icons come from the sprite
- Given the partnership manager banner renders · When the help list is inspected · Then it contains three `app-icon` hosts with `name` `settings`, `file-text`, `target` (plus the untouched fourth item), each `use` href is the sprite URL + `#<name>`, and the list has no `xlink:href` containing `lucide-icons`

#### Scenario: Minicart cart icon is the sprite's cart
- Given the mobile header renders the minicart link · When its icon is inspected · Then it is `<app-icon name="cart">` whose `<use>` resolves to the sprite, the inline `<path d="M7.31768 …">` is gone, and the icon renders white (inherited `currentColor`) with the badge in place, as before

_Provenance:_ ISTL-7708 · `partnership-manager-banner.component.spec.ts` · unit · ISTL-7708 · verify · running app, mobile viewport (375px) header minicart
