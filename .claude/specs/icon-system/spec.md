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
`src/assets/icons` SHALL hold exactly one file, `icons.svg`, between 120 and 180 KB, with one symbol per id and a `viewBox` on every symbol; its byte size SHALL be recorded in the ticket on every round for both the branch and the tree merged into dev, and a size outside the budget SHALL be named as a deviation in the FE-Impact rather than silently carried (the 180 KB budget stays — plan gate 2026-10-20; steps 3–5 of ISTL-7708 bring the sprite back).

_Was: between 120 and 180 KB, with no per-round record — the branch sprite is 179 359 bytes (305 symbols), the dev sprite 196 413 bytes (330 symbols) since ISTL-7702/7740._

#### Scenario: Sprite size is inside the budget
- Given the merged, svgo-optimized sprite · When `ls -l src/assets/icons` (or `stat -c %s src/assets/icons/icons.svg`) runs · Then exactly one file is listed and its size is ≥ 122,880 and ≤ 184,320 bytes

#### Scenario: Sprite size is recorded for the branch and the merged tree
- Given спрайт після svgo на гілці і merged tree з `merge-to-dev.sh` (або гілка + 17 054 Б символів 7702/7740) · When `stat -c %s src/assets/icons/icons.svg` на обох · Then обидва числа записано у FE-Impact поруч із 179 359 (гілка р.1) і 196 413 (dev); число поза 122 880–184 320 назване відхиленням AC2 (Open question 4)

#### Scenario: No duplicate ids and no symbol without a viewBox
- Given the merged sprite · When `node scripts/check-icons.mjs` runs · Then it reports 0 duplicate ids and 0 symbols without `viewBox`

_Provenance:_ ISTL-7708 · check · `ls -l src/assets/icons` · ISTL-7708 · check · `node scripts/check-icons.mjs` · ISTL-7708 · check · `stat -c %s src/assets/icons/icons.svg`

### Requirement: Icon inventory check script
`scripts/check-icons.mjs` SHALL exit 0 only when every icon name used in `src/app` — static `name=` and literal `[name]` on `<app-icon>`, raw sprite `<use>`, and every kebab-case `icon:` / `iconName:` / `inputIcon:` / `premiumIcon:` config value including those in `comping.component.ts` and in the lead-detail icon map — resolves to a symbol in `icons.svg`, every symbol is referenced at least once, and no id is duplicated; otherwise it SHALL list the offenders and exit 1.

_Was: `comping.component.ts` was excluded as «a legacy svg-icons switch»; no `premiumIcon` key was read._

#### Scenario: Clean tree passes
- Given worktree після реалізації · When `node scripts/check-icons.mjs` · Then exit 0, 0 unresolved, 0 unused, 0 duplicates, кількість символів = 305 + додані (63 за варіантом б, 41 за варіантом в)

#### Scenario: An unknown name fails the check
- Given a temporary `<app-icon name="no-such-icon" />` added to any template · When the script runs · Then it exits 1 and names `no-such-icon` with its file:line

#### Scenario: An unused symbol fails the check
- Given a temporary `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` appended to `icons.svg` · When the script runs · Then it exits 1 and names `orphan-symbol`

#### Scenario: A comping service icon naming no symbol fails the check
- Given тимчасово `icon: 'no-such-icon'` у `comping.component.ts:34` · When скрипт · Then exit 1 і `no-such-icon ← src/app/pages/comping/comping.component.ts:34` під (a)

#### Scenario: A lead-detail map value with a typo fails the check
- Given тимчасово `premiumIcon: 'lead-lot-size-premiun'` у `lead-detail.icons.ts` (і окремо `icon: 'lead-sell-fsat'`) · When скрипт · Then exit 1, назва з друкарською помилкою під (a) з `file:line`, а справжній `lead-lot-size-premium` (відповідно `lead-sell-fast`) під (b)

_Provenance:_ ISTL-7708 · check · `node scripts/check-icons.mjs` · ISTL-7708 · check · `<app-icon name="no-such-icon" />` · ISTL-7708 · check · `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` · ISTL-7708 · check · тимчасова правка `comping.component.ts:34` → скрипт → revert · ISTL-7708 · check · тимчасова правка `lead-detail.icons.ts` → скрипт → revert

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

### Requirement: Legacy svg-icons component is removed
The app source SHALL contain no `app-svg-icons` element, no `SvgIconsComponent` and no `SvgIconsModule`, the folder `src/app/shared/components/svg-icons` SHALL not exist, and every former consumer SHALL render its icon through `<app-icon>`.

#### Scenario: Zero references in the source tree
- Given worktree після реалізації · When `grep -rlE 'app-svg-icons|SvgIconsComponent' src/app | wc -l` · Then друкує `0` (команда тікета без `-E` шукає літерал із `|` — виконуємо з `-E`, це її намір)

#### Scenario: The svg-icons folder is gone
- Given той самий worktree · When `ls src/app/shared/components/svg-icons` · Then «No such file or directory»

#### Scenario: No module import of SvgIconsModule remains
- Given той самий worktree · When `grep -rl 'SvgIconsModule' src/app | wc -l` · Then друкує `0`

#### Scenario: Dead consumers swapped mechanically still compile
- Given `leads-filters`, `filters.component.ts`, `subscription2-notification` після заміни і `premium-welcome` за Open question 2 (видалений або замінений) · When `fe-check.sh ISTL-7708 gate` (tsc · lint · build) · Then exit 0 і жодного NG8113 у змінених файлах

#### Scenario: Leads-filters icon name is derived in the class, not in the template
- Given `leads-filters.component.html:748-750` після заміни · When `grep -n "lot_size_range" src/app/shared/components/leads-filters/leads-filters.component.html` і `node scripts/check-icons.mjs` · Then у шаблоні `lot_size_range` не зустрічається всередині `<app-icon [name]="…">` (лише в `leadParamIcon(...)` у `.ts`), статичний `name="lead-year"` (:840) резолвиться, скрипт не показує `lot_size_range`/`year` під (a), exit 0

#### Scenario: Filter field without an icon renders no icon element
- Given `leads-filters` з `lead_params: [{ field: 'square_range', filter: true }]` (поля нема в `LEAD_DETAIL_ICON`) · When рендер · Then у `#filter-square_range` нема `app-icon` і нема `use` з `#undefined` (review gate 2026-10-20: «Виправити тут»)

#### Scenario: Service without an icon renders no icon element
- Given `<app-comping-service>` без `service` · When рендер · Then нема `app-icon` і нема `#undefined`; Given `service.icon = 'comping-service-1'` · Then рівно один `app-icon` з `#comping-service-1`

_Provenance:_ ISTL-7708 · `comping-service.component.spec.ts` · unit · ISTL-7708 · `leads-filters.component.spec.ts` · unit · ISTL-7708 · check · `fe-check.sh ISTL-7708 gate` · ISTL-7708 · check · `grep -n 'lot_size_range' src/app/shared/components/leads-filters/leads-filters.component.html` · ISTL-7708 · check · `grep -rl 'SvgIconsModule' src/app | wc -l` · ISTL-7708 · check · `grep -rlE 'app-svg-icons|SvgIconsComponent' src/app | wc -l` · ISTL-7708 · check · `ls src/app/shared/components/svg-icons`

### Requirement: Notice icons come from the sprite
The notice SHALL render its type icon (`success` for `book-a-call`, `norm`, `warn`, `error`) and its close icon through `<app-icon>` from the single sprite, in the same 48 px and 15 px boxes as before, and the close icon SHALL turn accent on hover.

#### Scenario: Book-a-call notice shows the success icon
- Given `<app-notice>` з `notice.type = 'book-a-call'` · When рендер · Then у `.notice__type` один `app-icon`, його `use` href = sprite URL + `#success`, `svg` 48×48

#### Scenario: Norm, warn and error notices show their own icon
- Given `notice.type` по черзі `'norm'`, `'warn'`, `'error'` · When рендер · Then `use` href закінчується відповідно `#norm`, `#warn`, `#error`, по одному `app-icon` на нотис

#### Scenario: Close icon renders when close_icon is set
- Given `notice.close_icon = true` · When рендер · Then у `.notice__buttons-close-icon` є `app-icon` з href `#close-icon`, `svg` 15×15; Given `close_icon` відсутній · Then `app-icon` у `.notice__buttons-close-icon` нема

#### Scenario: Facebook notice keeps its inline svg
- Given `notice.type = 'facebook'` · When рендер · Then у `.notice__type` нема `app-icon`, є inline `<svg>` з `rect fill="#3B5998"` (не чіпаємо, крок 6)

#### Scenario: Close icon turns accent on hover and the notice box is unchanged
- Given запущений застосунок з нотисом типу `warn` і `close_icon` (мок відповіді нотисів через `page.route` або акаунт з нотисом) · When hover на хрестик · Then колір `#828D9E` → `var(--color-accent)`, бокс нотиса і 48px-іконка візуально як на dev

_Provenance:_ ISTL-7708 · `notice.component.spec.ts` · unit · ISTL-7708 · verify · запущений застосунок, нотис `warn` + `close_icon`

### Requirement: Comping icons come from the sprite
The comping page SHALL render the six form field icons (`input-radar`, `input-bedrooms`, `input-bathrooms`, `input-square`, `input-sale-date-range`, `input-year`) at 23 px and the service cards' `comping-service-1` icon at 28 px through `<app-icon>` from the single sprite, on both the about screen (`services1`) and the form screen (`services2`).

#### Scenario: Comping form field icons resolve to symbols
- Given свіжий зареєстрований користувач на `/comping`, натиснуто Start · When читаються `app-stl-input app-icon svg` і їхні `use[href]` · Then 6 фрагментів = `#input-radar … #input-year`, усі в наборі `<symbol id>` спрайта, кожен `svg` має `width="23" height="23"`, `getBBox().width > 0`, 0 запитів `/assets/icons/`

#### Scenario: Comping service cards show the sprite icon on both screens
- Given той самий користувач на about-екрані до натискання Start (`comping.component.html:10-12`, `services1` — 3 картки, `comping.component.ts:33-47`) · When читаються `app-comping-services app-comping-service app-icon svg` і їхні `use[href]` · Then 3 фрагменти `#comping-service-1`, кожен `svg` `width="28" height="28"`, іконка кольору `var(--color-accent)` (currentColor з `.comping-service__icon`, `comping-service.component.scss:23`); When натиснуто Start (`comping.component.html:14-21`, `services2` — 3 картки, `comping.component.ts:51-66`) · Then у другому блоці `app-comping-services` ще 3 фрагменти `#comping-service-1` по 28×28, видимі, поруч із 6 `#input-*`

_Provenance:_ ISTL-7708 · verify · running app as wholesaler on `/comping`, running app as wholesaler on `/comping`, both screens

### Requirement: Lead detail icons come from the sprite with a premium variant
`app-lead-detail` SHALL map `detail.field` to a sprite symbol `lead-<field-kebab>` through a literal map, SHALL pick the `lead-<field-kebab>-premium` symbol when `isPremium` or `isHiddenPremium` is set and the field has a premium drawing, SHALL render no icon for a field the map does not know, and SHALL leave the pre-existing `bedrooms` / `bathrooms` symbols of More Filters untouched.

#### Scenario: Basic field renders the grey symbol
- Given `detail = { field: 'bedrooms' }`, `isPremium = false` · When рендер · Then `use` href = sprite URL + `#lead-bedrooms`, `svg` 25×25

#### Scenario: Premium field renders the premium symbol
- Given `field: 'bedrooms'` і `isPremium = true` (також окремо `isHiddenPremium = true`) · When рендер · Then href закінчується `#lead-bedrooms-premium`

#### Scenario: Field without a premium drawing keeps the basic one
- Given `field: 'goal'` і `isPremium = true` · When рендер · Then href закінчується `#lead-goal` (у svg-icons `goal` не мав premium-гілки, `svg-icons.component.html:1`)

#### Scenario: Unknown field renders no icon
- Given `field: 'no_such_field'` · When рендер · Then `.lead-detail__icon` без `app-icon`, текст деталі рендериться

#### Scenario: Every Game Mode detail field has a map entry
- Given `DETAIL_ICON_FIELD` (`game-mode.constants.ts:19-37`) · When для кожного `Object.values(DETAIL_ICON_FIELD)` читається `LEAD_DETAIL_ICON[value]` · Then запис є для кожного; для `bedrooms`, `year`, `lot_size`, `contract_details`, `price_house` (права колонка Game Mode, коментар :32-33) є `premiumIcon`

#### Scenario: Game Mode card icons are unchanged
- Given `ilya-wholesaler@` (Game Mode ON) на `/game-mode` · When порівняння з dev · Then ліва колонка — сірі іконки (`lead-goal`, `lead-owner`, `lead-occupied`, `lead-sell-fast`…), права — коричневі premium (`lead-bedrooms-premium`, `lead-year-premium`, `lead-contract-details-premium`, `lead-price-house-premium`), жодного порожнього 25px-квадрата, без нових запитів спрайта

#### Scenario: Guest sees the old card with every detail icon resolved
- Given гість (без логіну) відкриває `/leads` (`liveOnlyGuard`, `main.routes.ts:48-49`; стара картка для гостя завжди, `leads-list.component.ts:203-206`) · When на першій видимій `app-lead-card` читаються `app-lead-detail app-icon svg use[href]` (`lead-card-old.component.html:114-115` → `lead-details-old.component.html:43-53`) · Then є ≥ 1 іконка, кожен фрагмент починається з `#lead-` і є в наборі `<symbol id>` спрайта, рядки прихованих premium (`isHiddenPremium`, `:50-53`) резолвляться у `-premium`-варіант, коли мапа його має, `getBBox().width > 0` для кожної, 0 запитів `/assets/icons/`

#### Scenario: Checkout upsell details keep their icons
- Given апсел у чекауті ліда або сайдбар `/auth/signup` з лідами (`auth-signup-sidebar.component.html:22-33`) · When відкрито деталі · Then кожне поле з DB-набору (goal, listed, zip, multifamily, sell_fast, year, repairs, occupied, square, owned_years, bedrooms, bathrooms) має іконку як на dev

#### Scenario: More Filters bedrooms and bathrooms icons are untouched
- Given спрайт із доданими `lead-*` символами · When `grep -o '<symbol id="bedrooms"[^>]*>' src/assets/icons/icons.svg` і те саме для `bathrooms`, плюс `grep -n 'name="bedrooms"\|name="bathrooms"' src/app/modules/search-filters/components/filters-more/filters-more.component.html` · Then по одному символу з `viewBox="0 0 17.5 13.75"` / `viewBox="0 0 17.5 17.5"` (як на origin/main), filters-more :510,527 далі вказують на `bedrooms`/`bathrooms`, у спрайті жодного `lead-bedrooms` під id `bedrooms`

_Provenance:_ ISTL-7708 · `lead-detail.component.spec.ts` · unit · ISTL-7708 · verify · запущений застосунок `/game-mode` як `ilya-wholesaler@` vs dev, not reachable: a guest on `/leads` is redirected to `/auth/signup`, апсел у чекауті ліда або сайдбар `/auth/signup` · ISTL-7708 · check · `grep -o '<symbol id="bedrooms"[^>]*>' src/assets/icons/icons.svg`

### Requirement: Legacy svg-icons template leaves the bundles
After the removal, the lazy `main.routes` shell chunk (which holds `NoticesModule → SvgIconsModule`, `main.component.ts:90`, loaded by `app-routing.module.ts:17`) SHALL be smaller than before the change, the initial bundle SHALL stay within noise as a control, and the before/after numbers for every chunk the ticket names (leads-filters, comping, subscription2) SHALL be recorded in the ticket — an absent or unchanged chunk with its reason, never claimed to shrink.

#### Scenario: Shell chunk shrinks and the initial bundle is the control
- Given `perf.sh ISTL-7708 before --only bundle` на дереві до кроку 3 (після кроку 14) і `perf.sh ISTL-7708 after --only bundle` після кроку 12 · When `perf.sh ISTL-7708 compare` → `work/ISTL-7708/perf/compare.md` (initial/lazy-підсумки + ліниві чанки за Names) · Then чанк main.routes після < до (очікувано −10…−25 КБ gz), lazy total після < до, initial у межах шуму, різниця перенесена у FE-Impact

#### Scenario: The three chunks the ticket names are each reported
- Given той самий `compare.md` · When читаються рядки лінивих чанків · Then leads-filters — «чанка нема» в обох stats (`LeadsFiltersModule` без імпортерів, grep `src/app`); subscription2 — «без змін / у межах шуму» (`subscription2-notification.module.ts:8` імпортує лише `CommonModule`, svg-icons там не було); comping — число до/після, і якщо він не зменшився — рядок пояснює, у якому чанку (колонка Names у `before`) лежав `SvgIconsComponent`; усі три рядки з причинами у FE-Impact поруч із main.routes і initial

_Provenance:_ ISTL-7708 · check · `perf.sh ISTL-7708 compare` · ISTL-7708 · check · той самий `compare.md`
