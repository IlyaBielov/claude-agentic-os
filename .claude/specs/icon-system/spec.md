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
`src/assets/icons` SHALL hold exactly one file, `icons.svg`, of at most 290 KB (≤ 296 960 bytes — the AC2 norm Dmytro Ovcharenko set on 2026-10-26 in place of 120–180 KB), with one symbol per id and a `viewBox` on every symbol; its byte size SHALL be recorded in the ticket on every round for both the branch and the tree merged into dev together with the thirty heaviest symbols — the merged tree's number is the one the criterion is judged on; the step-5 svgo pass SHALL run with `cleanupIds: false` and `removeViewBox: false`, SHALL change no drawing visibly, SHALL keep the symbol count, and SHALL delete no symbol for bytes; a size still outside the budget after it SHALL be named as a deviation in the FE-Impact with that breakdown (the 180 KB budget stays — plan gate 2026-10-20; what follows a miss — Open question 1).

_Was: the same without the byte boundary, the merged-tree rule, the breakdown and the svgo clause; steps 3–5 were expected to bring the sprite back — after step 4 it is 271 638 bytes on the branch (407 symbols) and 288 693 bytes on origin/dev._

#### Scenario: Sprite size is inside the budget
- Given спрайт після svgo (precision 2, `cleanupIds: false`, `removeViewBox: false`) і доданих символів кроку 5 · When `ls src/assets/icons` і `stat -c %s src/assets/icons/icons.svg` на гілці і на merged tree · Then рівно один файл і обидва числа ≤ 296 960

#### Scenario: Sprite size is recorded for the branch and the merged tree
- Given спрайт на гілці і merged tree з dry-run мержа на Push · When `stat -c %s src/assets/icons/icons.svg` на обох і `node scripts/check-icons.mjs --sizes` · Then обидва числа у FE-Impact поруч із 271 638 (гілка р.4) і 288 693 (origin/dev на 2026-10-26, `git cat-file -s origin/dev:src/assets/icons/icons.svg`), топ-30 символів у байтах; число merged tree поза ≤ 296 960 назване відхиленням AC2

#### Scenario: No duplicate ids and no symbol without a viewBox
- Given the merged sprite · When `node scripts/check-icons.mjs` runs · Then it reports 0 duplicate ids and 0 symbols without `viewBox`

#### Scenario: No duplicate ids, no symbol without a viewBox, no symbol lost
- Given спрайт після svgo і кількість символів до нього · When `node scripts/check-icons.mjs` і `grep -o '<symbol ' src/assets/icons/icons.svg | wc -l` до/після · Then 0 duplicate ids, 0 під (f); лічильник символів після = до (407 + N); кожен символ, що мав `fill="currentColor"` до svgo (`scratchpad/icons.before.svg`), має його й після (svgo зливає сусідні шляхи, тож загальна кількість входжень може впасти — рахується по символах)

#### Scenario: Optimized drawings look as before
- Given застосунок після svgo і dev поруч · When порівнюються по одному представнику на родину малюнків: `lead-bedrooms`/`lead-bedrooms-premium` (`/game-mode` як `ilya-wholesaler@`), `subscription-fpm` (`/issue-create` → Subscriptions), `svg-source-facebook` (картка ліда), `comping-service-1` (`/comping`), Lucide `settings` (сайдбар) · Then кожен гліф — той самий малюнок у тому самому боксі (±1 px), без обрізаних кривих і зміщених точок

_Provenance:_ ISTL-7708 · check · `ls -l src/assets/icons` · ISTL-7708 · check · `node scripts/check-icons.mjs` · ISTL-7708 · check · `stat -c %s src/assets/icons/icons.svg` · ISTL-7708 · verify · running app vs dev: `/game-mode` , `/issue-create` → Subscriptions, картка ліда, `/comping`, сайдбар · ISTL-7708 · check · `ls src/assets/icons`

### Requirement: Icon inventory check script
`scripts/check-icons.mjs` SHALL exit 0 only when every icon name used in `src/app` — static `name=` and literal `[name]` on `<app-icon>`, raw sprite `<use>`, every kebab-case `icon:` / `iconName:` / `inputIcon:` / `premiumIcon:` config value (including `social.component.ts`, `comping.component.ts`, the lead-detail icon map and `issue-category.enum.ts`) and every `map` value of `scripts/fa-icon-map.json` — resolves to a symbol in `icons.svg`, every symbol is referenced at least once, no id is duplicated, every symbol carries a `viewBox`, `pending` is empty and no `fa[srlb]? fa-*` class remains in any `src/app` template or ts; otherwise it SHALL list the offenders under (a)–(f) and exit 1; `--sizes` SHALL print the thirty heaviest symbols in bytes and the file total.

_Was: the same without (e) and (f) and `--sizes`; `pending` was not checked; `viewBox` was read (`check-icons.mjs:44`) but never reported._

#### Scenario: Clean tree passes
- Given worktree після реалізації · When `node scripts/check-icons.mjs` · Then exit 0, 0 unresolved, 0 unused, 0 duplicates, 0 map-values without a symbol, 0 Font Awesome classes, 0 symbols without viewBox; кількість символів = 407 + N доданих (N ≈ 20, список — у FE-Impact)

#### Scenario: A Font Awesome class in a template fails the check
- Given тимчасово `<i class="fas fa-pen"></i>` у будь-якому шаблоні `src/app` · When скрипт · Then exit 1 і `fas fa-pen  ←  <file>:<line>` під (e); revert

#### Scenario: A symbol without a viewBox fails the check
- Given тимчасово `<symbol id="settings">` без атрибута `viewBox` в `icons.svg` · When скрипт · Then exit 1 і `settings` під (f); revert

#### Scenario: Sizes report names the heaviest symbols
- Given спрайт · When `node scripts/check-icons.mjs --sizes` · Then 30 рядків `<id>  <bytes>` за спаданням і рядок `total <bytes>`, що дорівнює `stat -c %s src/assets/icons/icons.svg`; exit 0

#### Scenario: An issue category icon with a typo fails the check
- Given тимчасово `icon: 'refresh-cww'` у `issue-category.enum.ts:21` · When скрипт · Then exit 1, `refresh-cww ← src/app/pages/issue-create/enums/issue-category.enum.ts:21` під (a) unresolved (`refresh-cw` під (b) не з'являється — його вживає `recipient-row.component.html:38`); revert

#### Scenario: An unknown name fails the check
- Given a temporary `<app-icon name="no-such-icon" />` added to any template · When the script runs · Then it exits 1 and names `no-such-icon` with its file:line

#### Scenario: An unused symbol fails the check
- Given a temporary `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` appended to `icons.svg` · When the script runs · Then it exits 1 and names `orphan-symbol`

#### Scenario: A comping service icon naming no symbol fails the check
- Given тимчасово `icon: 'no-such-icon'` у `comping.component.ts:34` · When скрипт · Then exit 1 і `no-such-icon ← src/app/pages/comping/comping.component.ts:34` під (a)

#### Scenario: A lead-detail map value with a typo fails the check
- Given тимчасово `premiumIcon: 'lead-lot-size-premiun'` у `lead-detail.icons.ts` (і окремо `icon: 'lead-sell-fsat'`) · When скрипт · Then exit 1, назва з друкарською помилкою під (a) з `file:line`, а справжній `lead-lot-size-premium` (відповідно `lead-sell-fast`) під (b)

#### Scenario: A social icon with a typo fails the check
- Given тимчасово `icon: 'youtub'` у `social.component.ts:15` · When скрипт · Then exit 1, `youtub ← src/app/shared/components/social/social.component.ts:15` під (a) і `youtube` під (b); revert

_Provenance:_ ISTL-7708 · check · `node scripts/check-icons.mjs` · ISTL-7708 · check · `<app-icon name="no-such-icon" />` · ISTL-7708 · check · `<symbol id="orphan-symbol" viewBox="0 0 24 24"/>` · ISTL-7708 · check · тимчасова правка `comping.component.ts:34` → скрипт → revert · ISTL-7708 · check · тимчасова правка `lead-detail.icons.ts` → скрипт → revert · ISTL-7708 · check · тимчасова правка `issue-category.enum.ts:21` → скрипт → revert · ISTL-7708 · check · тимчасова правка `social.component.ts:15` → скрипт → revert · ISTL-7708 · check · `<i class="fas fa-pen"></i>` · ISTL-7708 · check · `<symbol id="settings">` · ISTL-7708 · check · `node scripts/check-icons.mjs --sizes`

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

### Requirement: Material icon ligatures are replaced by sprite symbols
The app source SHALL contain no `<mat-icon>` element and no import of `@angular/material/icon`; every former Material ligature SHALL render through `<app-icon name="…">` from the single sprite (`close`/`clear` → `x`, `check_circle` → `circle-check`, `info_outline` → `info`, `check` → `check`, `content_copy` → `copy`, `schedule` → `clock`, `phone` → `phone`, `mail` → `mail`, `cancel` → `x-circle`, `attach_money` → `dollar-sign`, `person_outline` → `user-profile`, `description` → `file-text`, `arrow_upward` → `arrow-up`, `explore_nearby` → `compass`, `settings` → `settings`, `verified_user` → `shield-check`, `add_circle` → `plus`); a ligature a library renders on its own (the `ngx-mat-select-search` clear button, the MatStepper `done` header icon) SHALL be replaced by a projected sprite icon (`<app-icon ngxMatSelectSearchClear name="x">`, `<ng-template matStepperIcon="done"><app-icon name="check">`), and the dead `exit-intent-dialog` folder SHALL not exist.

#### Scenario: Zero mat-icon elements and no Material Icons link
- Given worktree після реалізації · When `grep -rEo '<mat-icon\b' src/app | wc -l` і `grep -n 'Material+Icons' src/index.html` · Then перша друкує `0`, друга — порожній вивід; `ls src/app/shared/components/modals/exit-intent-dialog` → «No such file or directory»

#### Scenario: No MatIconModule import remains
- Given той самий worktree · When `grep -rlE "MatIconModule|@angular/material/icon" src/app | wc -l` · Then друкує `0`

#### Scenario: Every select-search and the checkout stepper project a sprite icon
- Given той самий worktree · When `grep -rho '<ngx-mat-select-search' src/app | wc -l` і `grep -rho 'ngxMatSelectSearchClear' src/app | wc -l` · Then обидва друкують одне число (32); `grep -c 'matStepperIcon="done"' src/app/pages/coupon-club-checkout/components/coupon-club-checkout-b/coupon-club-checkout-b.component.html` → `1`

#### Scenario: Select-search clear button shows the sprite x, not the word close
- Given `ilya-admin@`, `/lead-hub/<id>` (ngx-mat-select-search :441) · When у поле пошуку селекта введено текст · Then праворуч у кнопці Clear видно символ `x` 24px (не слово «close»), клік очищає пошук; те саме на `/profile/account` (state/city) як wholesaler

#### Scenario: Checkout stepper marks a completed step with the sprite check
- Given гість, `/coupon-club-checkout` варіант B (GrowthBook закріплено) · When крок «Your info» заповнено валідно і натиснуто далі · Then у хедері степера кружечок кроку 1 показує гліф `check` 16px, не слово «done»; крок 2 показує номер

#### Scenario: Step-3 screens render every icon from the sprite
- Given вхід admin-wholesaler з записом запитів (локальний `UI-LEADFEED-PAGE-01`) · When обхід `ICON_ROUTES` + `/issue-create`, `/profile/account`, `/profile/integrations` · Then на кожному маршруті 0 нерозв'язаних `use[href]`-фрагментів, 0 порожніх `app-icon svg`, 0 запитів `/assets/icons/`, 0 помилок спрайта в консолі

_Provenance:_ ISTL-7708 · `UI-LEADFEED-PAGE-01` · e2e · ISTL-7708 · verify · running app as `ilya-admin@` `/lead-hub/<id>` , as wholesaler `/profile/account`, running app, guest `/coupon-club-checkout` варіант B · ISTL-7708 · check · `grep -rEo '<mat-icon\b' src/app | wc -l` · ISTL-7708 · check · `grep -rho '<ngx-mat-select-search' src/app | wc -l` · ISTL-7708 · check · `grep -rlE "MatIconModule|@angular/material/icon" src/app | wc -l`

### Requirement: Password visibility toggle icon comes from the sprite
`passwordEyeIcon(hidden)` SHALL return `eye-off` when the password is hidden and `eye` when it is shown (both Material Symbols glyphs of one family), and the seven password fields (`new-password` ×2, `set-password`, `first-time-set-password`, `coupon-club-set-password`, `coupon-club-checkout-b`, `change-password`) plus the motivated-leads API-key field SHALL bind `<app-icon [name]="eyeIcon()">` to a `computed()` over that helper, so the toggle button never names a Material ligature.

#### Scenario: Hidden state maps to eye-off and shown to eye
- Given `passwordEyeIcon` · When викликано з `true` і з `false` · Then повертає рівно `'eye-off'` і `'eye'`; `PASSWORD_EYE_ICON.hidden === 'eye-off'`, `.visible === 'eye'` (точні значення — це і є захист від друкарської помилки в мапі)

#### Scenario: Change-password toggle flips the icon and the input type
- Given `ChangePasswordComponent` з `UserStore` (`user` сигнал без `password_assigned`), `MatDialogRef` і `UsersService` як typed fakes · When рендер · Then у кнопці `matSuffix` є `app-icon` з `use` href, що закінчується `#eye-off`, `input[formControlName="newPassword"]` має `type="password"`, `mat-icon` у DOM нема; When клік по кнопці · Then href закінчується `#eye`, `type="text"`, `aria-pressed="false"`

_Provenance:_ ISTL-7708 · `change-password.component.spec.ts` · unit · ISTL-7708 · `password-eye-icon.spec.ts` · unit

### Requirement: Issue category icons come from the sprite
`ISSUE_CATEGORY_OPTIONS` SHALL carry sprite symbol ids as `icon` (`refresh-cw`, `archive`, `credit-card`, `settings`, `circle-question-mark`), the category card SHALL render `<app-icon [name]="category.icon" [size]="20">`, and `scripts/check-icons.mjs` SHALL check that enum like any other `icon:` config.

#### Scenario: Each category card renders its sprite symbol
- Given `IssueCreateSelectCategoryComponent` з `IssueCreateStore` як `{ categories: signal(ISSUE_CATEGORY_OPTIONS), selectedCategory: signal(null), selectCategory: vi.fn() }` · When рендер · Then 5 `.category-card__icon app-icon`, їхні `use` href закінчуються `#refresh-cw`, `#archive`, `#credit-card`, `#settings`, `#circle-question-mark` у порядку enum, кожен `svg` `width="20" height="20"`, `mat-icon` нема, жодна картка не має `category-card--selected`; When клік по другій картці · Then `selectCategory` викликано з `'subscriptions'`; Given `selectedCategory: signal('subscriptions')` · Then лише друга картка має `category-card--selected` і `aria-checked="true"` (її обгортка `.category-card__icon` — та, що несе білий колір іконки за SCSS)

_Provenance:_ ISTL-7708 · `issue-create-select-category.component.spec.ts` · unit

### Requirement: Subscription type icons come from the sprite
`SUBSCRIPTION_TYPE_ICONS` SHALL map each subscription entity name to a sprite symbol id (`subscription-fpm`, `subscription-coupon-club`, `subscription-premium`, `subscription-dealspeed`), the issue-create subscription card SHALL render `<app-icon [name]="type.icon" [size]="24">` instead of injecting SVG markup, and `scripts/check-icons.mjs` SHALL check those values like any other icon config.

#### Scenario: Each subscription card renders its sprite symbol
- Given `IssueCreateSelectSubscriptionComponent` з `IssueCreateStore` як typed fake `{ subscriptionTypes: signal([...4 опції з іменами символів...]), selectedSubscriptionType: signal(null), selectSubscriptionType: vi.fn() }` · When рендер · Then у кожній `.subscription__card-icon` рівно один `app-icon`, `use` href закінчуються `#subscription-fpm`, `#subscription-coupon-club`, `#subscription-premium`, `#subscription-dealspeed` у порядку опцій, жодного inline `<svg>` поза `app-icon`; When клік по першій картці · Then `selectSubscriptionType` викликано з її `value`; Given опція з `icon: ''` · Then її картка без `app-icon`

#### Scenario: Subscription cards keep their gold icons
- Given `ilya-wholesaler@` на `/issue-create`, крок вибору підписки · When картки відрендерились · Then 4 золоті іконки того самого вигляду і розміру, що на dev, обрана картка міняє лише рамку/радіо

_Provenance:_ ISTL-7708 · `issue-create-select-subscription.component.spec.ts` · unit · ISTL-7708 · verify · running app as `ilya-wholesaler@` `/issue-create` → категорія Subscriptions

### Requirement: Replaced icons keep their box and color
Each replaced icon SHALL render in the box its old `mat-icon` rule gave (70 px in the info, buyers-export-error and buy-premium-details modals; 50 px in the coupon-club variant A benefits; 20 px in issue-create category, help links and refund banner, and the deal-deadline time prefix; 18 px in the tag chip remove; 16 px in the deal-deadline clear and the stepper header; 24 px elsewhere) via `[size]`, SHALL take its color from the host's class or its BEM wrapper (`color-red`, `color-green`, `category-card__icon`, `refund-info__icon--green/--orange`, the BEM element class), and SHALL keep its place inside `mat-icon-button`, `matPrefix`/`matSuffix` and `mat-label`.

#### Scenario: Info modal picks the error or the success icon
- Given `InfoComponent` через `InfoModule` з `MAT_DIALOG_DATA = { msg: 'x', error: true }` · When рендер · Then у `.site-info__icons` рівно один `app-icon` з класом `color-red`, href закінчується `#info`, `svg` 70×70; Given `{ success: true }` · Then один `app-icon.color-green` з `#circle-check`; Given `{ showProgress: true }` · Then `app-icon` нема, є `mat-spinner`

#### Scenario: Issue-create keeps category, help and refund-banner icons
- Given `ilya-wholesaler@`, `/issue-create` · When крок 1 відкрито · Then 5 карток з іконкою 20px кольору `--text-sub-500` у 40px-обгортці з фоном `--color-bg`; When картку обрано · Then її іконка біла на `--color-accent`; help-card показує `phone`/`mail` у своєму боксі (24/20px за SCSS) поруч із текстом; When обрано «Lead refund» · Then банер показує два зелені (`#22c55e`) `check` і помаранчевий (`#f59e0b`) `info`, кожен 20px у 20px-обгортці, без порожнього квадрата

#### Scenario: Password pages show the eye at the field suffix
- Given запущений застосунок: `/set-password`, `/coupon-club-checkout` (гість, поле пароля варіанта B), `/profile/account` → «Change password», `/auth/new-password/<token>`, `/first-time-set-password/<token>`, `/coupon-club-set-password/<token>`, `/settings` → Motivated leads key · When око натискається · Then іконка в суфіксі поля, 24px, той самий колір кнопки, що на dev, гліф міняється `eye-off` ↔ `eye` (обидва заливні, один стиль), поле міняє `type`; сторінка з невалідним токеном, що редіректить, — `🟤 SKIPPED (precondition)`

#### Scenario: Admin edit screens and settings labels keep their icons
- Given `ilya-admin@` · When `/settings` (autorefund: `info` у `mat-label` і біля toggle з тултіпом; orders → rating: `x-circle`, `plus`), `/users-selections/<id>` (5 × `x`), `/upsales/<id>` (2 × `x`), `/lead-hub/<id>` (`?` у `.phone-help` як суфікс, `copy` у clipboard-кнопці) · Then кожна іконка на своєму місці і в тому самому боксі, що на dev, тултіп на `info` відкривається, жодного порожнього 24px-квадрата

#### Scenario: DealSpeed modals, webview and shared widgets keep their icons
- Given `ilya-wholesaler@` · When deal-deadline dialog на property single (`clock` 20px prefix, `x` 16px clear після вибору дати/часу, клік скидає поле), property-create general info (`clock` suffix відкриває timepicker), buyers export error modal (`info` 70px червоний), sent-inquiry modal (`circle-check` зелений), `/webview/buy-premium-details/<id>` (70px), chat (`x` закриває), tag-add chip (`x-circle` 18px видаляє тег), `/profile/integrations` zapier (`copy` ×2), `/closer-program` config (prefix `user-profile`, `file-text`, `dollar-sign`), `/coupon-club` варіант A (3 × `circle-check` у flags, 5 бенефітів 50px, hero-іконки приховані на мобільному) · Then бокс, колір і поведінка кліку як на dev

_Provenance:_ ISTL-7708 · `info.component.spec.ts` · unit · ISTL-7708 · verify · running app as `ilya-wholesaler@` `/issue-create`, running app: `/set-password`, `/coupon-club-checkout` , `/profile/account` → Change password, `/auth/new-password/<token>`, `/first-time-set-password/<token>`, `/coupon-club-set-password/<token>`, `/settings` ML key, running app as `ilya-admin@`: `/settings` , `/users-selections/<id>`, `/upsales/<id>`, `/lead-hub/<id>`, running app as `ilya-wholesaler@`: deal-deadline dialog, property-create, buyers export error, sent-inquiry, `/webview/buy-premium-details/<id>`, chat, tag-add, `/profile/integrations`, `/closer-program`, `/coupon-club` variant A

### Requirement: Font Awesome classes are replaced in user-facing templates
Every template under `src/app` — `pages/admin/**`, the six `*-old` lead-card components and the five former ISTL-7705 files included — SHALL render its former `fa fa-*` / `fas` / `far` / `fab` icon through `<app-icon name="<mapped symbol>" [size]="<the font-size the glyph inherited, one per layout family>">` — a Lucide symbol when Lucide has the drawing (an outline for a `fas` glyph with no `far` pair in use), a filled `<lucide>-filled` variant for a `fas` glyph whose `far` pair is also used, the Font Awesome path only for a glyph Lucide lacks, an existing sprite symbol only when it is the same drawing — keeping the host's utility classes, directives and the box the icon had, and SHALL contain no Font Awesome class; the tree merged into dev SHALL hold the five ISTL-7705 files only under `pages/admin/shared/components/**` (or deleted), never a second copy under `shared/components/**`.

_Was: the same outside `src/app/pages/admin/**`, the six `*-old` components and the five ISTL-7705 files the branch still held under `shared/components/**`; admin hosts kept `<i>` with the global `.table__sort i` / `.export__refresh-icon i` selectors. Разом із винятками зникають три сценарії: «Zero Font Awesome classes outside admin, the old card and the five unmoved ISTL-7705 files» (винятків більше нема — замість нього «Zero Font Awesome classes anywhere»); «Admin hosts that still use Font Awesome keep the global offsets and the hover rotation» (жоден admin-хост FA не вживає, селектори для `<i>` зняті — офсети −2/−3 px і обертання на hover тепер на `.table__sort-icon--asc/--desc` і `.export__refresh-icon app-icon svg`, доводить «Admin layout families keep the glyph box and the line» у `Icon host lays out inline-flex`); «Step-4 routes render no Font Awesome glyph outside the old card and every icon from the sprite» (виняток `app-lead-card` знято — замість нього «Step-4 routes render no Font Awesome glyph anywhere and every icon from the sprite»)._

#### Scenario: Zero Font Awesome classes anywhere
- Given worktree після реалізації · When `grep -rlE '\bfa[srlb]?\s+fa' src/app | wc -l`, `grep -rlE '\bfa[srlb]?\s+fa' src/app | grep -- -old | wc -l`, `grep -rnE 'Font Awesome' src --include='*.scss' | wc -l` · Then `0`, `0`, `0` — без винятків `-old`, `pages/admin` і 7705

#### Scenario: The merged tree has no unmoved ISTL-7705 file
- Given verified merged tree dry-run мержа на Push (`/dev-push`) · When `git ls-files src/app/shared/components/base-price src/app/shared/components/setup-user-selection src/app/shared/components/user-selections-select` на ньому і `grep -rlE '\bfa[srlb]?\s+fa' src/app/pages/admin/shared | wc -l` · Then порожній вивід (rename на `pages/admin/shared/components/**` розпізнано, `user-selections-select` видалено як на main) і `0` — правки гілки переїхали разом із файлами

#### Scenario: Saved filter bell follows the notification flag
- Given `LeadsFiltersComponent` з providers як у `leads-filters.component.spec.ts:183-206`, але `UserStore` = `{ user: signal({ _id: 'u1', role: 'wholesaler' }), token: signal('t') }` (не mover — `leads-filters.component.html:2` вимагає `savedFilters?.length && !isMover()`; `getByUser` викликається лише за `getUser()?._id` — `leads-filters.component.ts:1183-1184`) і `UserFiltersService.getByUser` = `of({ docs: [{ name: 'A', notification_active: true }, { name: 'B', notification_active: false }] })` · When рендер списку збережених фільтрів · Then у рядку «A» один `app-icon` з `use` href, що закінчується `#bell`, у рядку «B» — `#bell-off` у span з класом приглушеного кольору; жодного `<i>` у компоненті

#### Scenario: Table sort caret follows the sort direction
- Given `TableSortComponent` з `name: 'price'`, `title: 'Price'`, `sort: { field: 'price', value: 'asc' }` · When рендер · Then кнопка має клас `active`, один `app-icon` з href `#sort-up` і класами `table__sort-icon table__sort-icon--asc`; Given `sort.value = 'desc'` (або інше `field`) · Then href `#sort-down`, клас `--desc`; When клік · Then `sortChange` емітить `{ field: 'price', value: 'desc' }` для asc-стану і `{ field: 'price', value: 'asc' }` для desc

#### Scenario: Star rating fills the stars up to the active rate
- Given `StarRatingComponent` з `ratingCount: 5`, `currentRate: 3` · When рендер · Then 5 `app-icon`, перші три `#star-filled` у `span.star-rating__star--filed`, решта `#star`, кожен host має клас `star-rating__icon`; When `mouseenter` на 5-ту зірку · Then усі 5 — `#star-filled`; When `mouseleave` · Then знову 3/2; When клік по 4-й · Then `rate` емітить `4` і 4 заповнені; Given `disabled: true` · Then hover і клік нічого не міняють

#### Scenario: Certificate record shows the accent badge only with a certificate url
- Given `CertificateRecordComponent` з `lead = { activeprospect_certificate_url: 'https://x/c.pdf' }` · When рендер · Then один `app-icon` з href `#award` і класом `color-accent`, посилання «Open» на той url; Given `lead = {}` · Then той самий href `#award` без `color-accent`, текст «Empty», посилання нема (один символ — обидві гілки сьогодні заливні, `certificate-record.component.scss:1-3`; стан — класом)

#### Scenario: Social links render brand symbols from the sprite
- Given `SocialComponent` · When рендер · Then 4 `a.social__link` з `href` youtube / instagram / facebook / linkedin (як у `social.component.ts:14-27`), у кожному рівно один `app-icon` з href `#youtube`, `#instagram`, `#facebook`, `#linkedin` у цьому порядку, жодного `<i>` і жодної `innerHTML`-розмітки

#### Scenario: Replaced icons keep their glyph box, color and place
- Given запущений застосунок і dev поруч · When порівнюються (admin-wholesaler, якщо не сказано інше): `/leads` — хедер-меню профілю шестерня (header-profile:107, як власник компанії), «View details» на купленому ліді (заливне `eye-filled` у рядку з текстом, кнопка `inline-flex`), exports (download 1.2×, refresh обертається на hover — правило на `app-icon svg`); `/my-leads` — csat-зірки (`#FBBF24`/`#D1D5DB`, `padding:0 1px`), кнопка «Send messenger link» (`send`), сторінка замовлення (`app-order-data` → `app-order-edit`, `order-data.component.html:5`): нотатка на hover — `square-pen`/`trash` у кнопках 24×24 з `opacity .6 → 1`, кнопка «Remove» з `trash` (за `orders_remove`); `/profile/integrations` — webhook `globe` у `matPrefix`, pen/trash, zapier `eye-filled` і ЗАЛИВНЕ `circle-check-filled` з `color-green` при наявному ключі; `/lessons` (`eye-filled` у matPrefix), `/lessons/<id>`, lesson-edit (`clock` контурний у matPrefix); `/coaching/<id>` — 4 пункти списку з білою галочкою 8px у колі 14px `--color-accent` (learning.component.scss:42-47); `/deal-speed/buyers` — caret-up/down у «Hide/Show purchase list» у рядку з текстом, ellipsis у bank-cards, контурний `circle-check` на активній картці; `/deal-speed/email-campaigns` + `/start` (`arrow-left` + «Back to DealSpeed», `recycle` у restart), `/deal-speed/reports` (`accessibility`), `/deal-speed/subscription-elite` (14 карет сортування з офсетами −2/−3px, pen/trash); `/deal-speed/offers` — `search` у `mat-icon-button`, 3 пари карет (офсети −2/−3px), `trash`; `/deal-speed/subscription/list` — `search`, `toggle-right` у matPrefix, 7 пар карет, pen/trash; `/deal-speed/messages` і `/deal-speed/night-vision-mode` — caret-up/down + «Hide/Show Buyer's Purchase List» у `.cb-table_show-btn`; бейджі `app-user-name` у будь-якому DealSpeed-списку з premium / coupon-club / refund-alert користувачем — `crown` жовтий (`.premium-label`), `ticket` (фіолетовий за `--purple`), `triangle-alert` червоний перед `refund-rate`, тултіпи на span; property single — dates контурне `eye`/`calendar-plus`/`square-pen`; `/leads/create` — lead-edit pen/trash ×6, заливне `circle-question-mark-filled` з `m-l-10`, «Resurrect» `recycle`, sell-ml `refresh-cw`, conversation `circle-play`/trash з `cursor:pointer`, бейдж сертифіката `award`; `/company` (власник) — «Invite team member» `circle-plus`, карети сортування, заливне `circle-question-mark-filled`, `chevron-down` «About roles»; `/auto-match/<id>` — subscription2-admin `workflow`/`arrow-up-wide-narrow`/`users` у matPrefix (Lucide-малюнки замість FA-діаграми й FA-сортування — plan gate 2026-10-26), priority контурне `circle-question-mark` з тултіпом; `/autobuy-coupon-club/<id>` — param заливне `circle-question-mark-filled`, lead-sources `search`; `/affiliation` (credential) — `toggle-right`; `/terms-of-use`, `/privacy-policy`, `/do-not-call-policy-and-procedure`, `/syndication-opt-out` — pen для admin; `/game-mode` як `ilya-wholesaler@` — «Details» `eye-filled`; `/auth/signup` крок штатів — `search` у matPrefix ×2; `/issues` — csat `message-circle-more`; мобільний футер (375px) — 4 монохромні Lucide бренд-іконки в колі 40px · Then кожна іконка в тому самому боксі (±1px), тому ж кольорі й на тому ж місці в рядку, що на dev; заливні `fas`-місця лишаються заливними, `far`-місця — контурними; текст поруч не переноситься на новий рядок; жодного порожнього квадрата

#### Scenario: Icons behind a panel, a modal or a condition keep their box
- Given той самий застосунок і dev поруч · When відкриваються: `/leads` → Saved filters → Manage (`saved-filters.component.html:130,134` → manage-saved-filters :46,:51,:233 — pen/trash/іконка у списку); `/my-leads` → замовлення з resurrected лідом (`order-modal-lead.component.html:20`, умова `lead?.resurrected_to && checkCredentials('leads_list')` → lead-status :48 `recycle` з тултіпом); `/autobuy-coupon-club/<id>` → деталі купона (`coupon-club-details.component.html:186` → globals-coupon-for-status :26,:36); `/deal-speed/buy-box` (buy-box-list :28,:120,:132); `/deal-speed/buyers` → Import (buyers-import :59,:74,:336, buyer-import :55 `file-spreadsheet` 18px) · Then кожна іконка в тому самому боксі (±1px), тому ж кольорі й місці, що на dev, тултіп на `recycle` відкривається, жодного порожнього квадрата

#### Scenario: Old lead card renders its six icons from the sprite
- Given вхід як `ilya-admin@` (має `leads_list` — Edit і resurrected у старій картці показні лише за ним, lead-card-old:961-965, lead-status-old), відповідь GrowthBook SDK мокнута через `playwright-cli` route (`environment.growthBook.apiHost` + `/api/features/<clientKey>`: `lead-redesign` → `false`; override у коді нема — growthbook.service.ts: 0 `forcedFeatures|localStorage`), так що `leadRedesign()` false (`leads-list.component.ts:205`) і `/leads` показує стару картку; dev поруч з тим самим моком; дані — TVC-лід через фільтр джерела «Triple Verified Call Leads» (8 515 видимих опублікованих на dev 2026-10-26), resurrected — єдиний видимий лід з `resurrected_to` (DB count 1; id read-only `find` на Review) · When читаються lead-card-old «Edit» (`pencil` 12px у `.lead__edit`, `lead-card-old.component.scss:691-707`), lead-buy-button-old «View details» (`eye-filled` + текст в одному рядку, 5px відступ), lead-recommendation-old «Our Recommendation ?» (`circle-question-mark` 10px, тултіп на батьку), lead-jv-timer-old (`clock-filled` 19px зелений з opacity .5 у `.jv-msg__icon`), lead-status-old resurrected (`recycle` на чорному), lead-provider-old TVC (`info` з `pointer`), і картка розгортається — `app-lead-details` (lead-card-old:115,486,766 → `lead-details-old` → `app-lead-detail`, символи `lead-*` з кроку 2) · Then кожна в тому самому боксі (±1 px), кольорі й місці, що на dev; у розгорнутій картці кожен рядок деталей має свою `lead-*` іконку; `i.fa*` у картці → 0; жодного порожнього квадрата; 0 запитів `/assets/fontawesome/`

#### Scenario: Step-4 routes render no Font Awesome glyph anywhere and every icon from the sprite
- Given вхід wholesaler (`provideWholesalerUser`) із записом запитів (`AppIconAudit`), без винятків хостів (`app-icon-audit.ts:39` — фільтр `app-lead-card`/`*-old` знято), `openRoute` повертає `page.url()` · When обхід `WHOLESALER_ROUTES` (`/leads`, `/my-leads`, `/deal-speed/buyers`, `/auto-match`, `/autobuy-coupon-club`) · Then на кожному маршруті шлях збігся із запитаним, `i.fa, i.fas, i.far, i.fab, i.fal` → 0 включно зі старою карткою, 0 нерозв'язаних `use[href]`-фрагментів, 0 порожніх `app-icon svg`, 0 запитів `/assets/icons/`

#### Scenario: Admin routes render no Font Awesome glyph and every icon from the sprite
- Given вхід `UserDataProvider.provideAdminWholesalerUser()` (`user-data-provider.ts:48-56`) із записом запитів (`AppIconAudit`: `fontAwesomeRequests`, `legacyIconRequests`, `spriteRequests`) · When обхід admin-маршрутів — кожен шлях існує в `main.routes.ts` (e2e-author підтверджує): `/leads`, `/dashboard`, `/users` + відкритий users-edit діалог (`pages/users/users.page.ts` `findUserByEmail`, `user-edit.dialog.ts`), `/lead-hub`, `/settings`, `/admin/closer-program`, `/upsale-orders`, `/upsales`, `/providers`, `/provider-pings`, `/conflicts` (:420), `/conflict/<id>` (:434), `/subscription-cancellations`, `/affiliations`, `/referrals`, `/transactions`, `/categories`, `/coupons` (:144) + coupon-edit, `/newsletters`, `/newsletters/create` (:450), `/notifications`, `/notifications/create` (:549), `/logs`, `/email-tracking`, `/users-selections`, `/banners`, `/cities`, `/premiums`, `/prices` (:520), `/prices-category` (:527), `/autobuy-coupon-club-list` (:413), `/texts` (:659), `/posts` (:563), `/slots` (:828), `/spinwheel` (:835), `/ios-modals` (:105), `/coupon-club-list` (:808), `/game-mode-subscription-list` (:799), `/companies` (:861), `/purchase-attempts` (:887) і маршрути тек `top-up-balance-*` з `main.routes.ts`; теки без власного маршруту названі в коментарі тесту · Then на кожному `page.url()` збігся із запитаним шляхом (не wildcard), `fontAwesomeGlyphs` 0, `unresolvedSymbols` `[]`, `emptyIcons` 0, `appIcons` > 0, `legacyIconRequests` `[]`, `fontAwesomeRequests` `[]`; за всю сесію `spriteRequests.length === 1`

_Provenance:_ ISTL-7708 · `certificate-record.component.spec.ts` · unit · ISTL-7708 · `leads-filters.component.spec.ts` · unit · ISTL-7708 · `social.component.spec.ts` · unit · ISTL-7708 · `star-rating.component.spec.ts` · unit · ISTL-7708 · `table-sort.component.spec.ts` · unit · ISTL-7708 · `UI-LEADFEED-PAGE-03` · e2e · ISTL-7708 · verify · running app vs dev: маршрути й ролі зі сценарію (admin-wholesaler, `ilya-wholesaler@` для `/game-mode`, власник компанії для `/company`, 375px для футера; DealSpeed offers / subscription/list / messages / night-vision-mode; сторінка замовлення з нотатками; бейджі user-name для premium/CC/refund-alert користувача у списку), running app vs dev: Saved filters → Manage, order-modal-lead з resurrected лідом, coupon-club details, `/deal-speed/buy-box`, buyers → Import, running app як admin vs dev: `/admin/subscription-conflicts`, `/admin/dashboard`, `/admin/affiliations` · ISTL-7708 · check · `git ls-files …` · ISTL-7708 · check · `grep -nE '^\s*\.table__sort (i|\.fa-sort-(up|down))\b' src/styles.scss` · ISTL-7708 · check · `grep -rlE '\bfa[srlb]?\s+fa' src/app | grep -v -- -old | grep -v pages/admin | grep -vE 'shared/components/(base-price|setup-user-selection|user-selections-select)/'` · ISTL-7708 · `UI-LEADFEED-PAGE-05` · e2e · ISTL-7708 · verify · running app vs dev як `ilya-admin@` з моком GrowthBook на `/leads`; TVC через фільтр джерела, resurrected — єдиний лід з `resurrected_to` · ISTL-7708 · check · `git ls-files src/app/shared/components/{base-price,setup-user-selection,user-selections-select}` · ISTL-7708 · check · `grep -rlE '\bfa[srlb]?\s+fa' src/app | wc -l`

### Requirement: Font Awesome to sprite map
The repository SHALL hold `scripts/fa-icon-map.json` with a `map` object (every `<prefix> fa-<name>` class the ticket replaced → the sprite symbol id it became) and an empty `pending` object, and `scripts/check-icons.mjs` SHALL exit 1 when a `map` value names no symbol in `icons.svg`, when `pending` is not empty, or when any Font Awesome class remains in `src/app`.

_Was: `pending` held every remaining class in `pages/admin/**`, `*-old` and the five unmoved ISTL-7705 files → its planned symbol id; only `map` values were checked. Сценарій «Every Font Awesome class in the source has a map entry» зникає: у `src/app` не лишається жодного FA-класу, а його Then вимагав непорожній `pending` (`fas fa-clock`, `fas fa-eye-slash`, `fas fa-info-circle`) — замість нього «Every class ever replaced is in map and pending is empty» (кожен ключ кроку 4 і колишнього `pending` — у `map`)._

#### Scenario: Every class ever replaced is in map and pending is empty
- Given worktree після реалізації · When `jq '.pending|length' scripts/fa-icon-map.json`, `jq '.map|length' scripts/fa-icon-map.json` і `comm -13 <(jq -r '.map|keys[]' scripts/fa-icon-map.json | sort -u) <(git show 7f3359dc0:scripts/fa-icon-map.json | jq -r '(.map,.pending)|keys[]' | sort -u)` · Then `0`, ≥ 88 (50 кроку 4 + 38 `pending`), порожній вивід — жоден ключ кроку 4 не зник

#### Scenario: Every map value resolves to a sprite symbol
- Given той самий worktree · When `node scripts/check-icons.mjs` · Then exit 0, «(d) fa-icon-map values without a symbol: 0», «(e) Font Awesome classes in templates: 0», «(f) symbols without viewBox: 0», кількість символів = 407 + N доданих (N ≈ 20, список у FE-Impact); `quote-left` серед символів нема

#### Scenario: Filled and outline pairs map to distinct symbols
- Given `scripts/fa-icon-map.json` · When `jq -r '.map["fas fa-eye"], .map["far fa-eye"], .map["fas fa-check-circle"], .map["far fa-check-circle"], .map["fas fa-question-circle"], .map["far fa-question-circle"], .map["fas fa-clock"], .map["far fa-clock"], .map["fas fa-comment-alt"], .map["far fa-comment-alt"]' scripts/fa-icon-map.json` і `grep -oE 'id="(eye|circle-check|circle-question-mark|clock|message-square)-filled"[^>]*' src/assets/icons/icons.svg` · Then перший друкує `eye-filled`, `eye`, `circle-check-filled`, `circle-check`, `circle-question-mark-filled`, `circle-question-mark`, `clock-filled`, `clock`, `message-square-filled`, `message-square`; другий — п'ять символів, кожен з `fill="currentColor"`

#### Scenario: Lucide analogs replace the three glyphs and the brands have no duplicate drawing
- Given той самий файл і спрайт · When `jq -r '.map["fas fa-sort-amount-up"], .map["fas fa-project-diagram"], .map["fas fa-certificate"], .map["far fa-certificate"], .map["fab fa-youtube"], .map["fab fa-instagram"], .map["fab fa-facebook-square"], .map["fab fa-linkedin-in"]' scripts/fa-icon-map.json` і `grep -o 'id="brand-' src/assets/icons/icons.svg | wc -l` · Then перший друкує `arrow-up-wide-narrow`, `workflow`, `award`, `award`, `youtube`, `instagram`, `facebook`, `linkedin`; другий — `0`; символи `sort-amount-up`, `project-diagram`, `certificate`, `certificate-outline` у спрайті відсутні

#### Scenario: Near-duplicates get the same drawing, never a repurposed one
- Given той самий файл і спрайт · When `jq -r '.map["fas fa-user"], .map["fas fa-info-circle"], .map["fas fa-map-marker-alt"], .map["fas fa-sitemap"], .map["fas fa-network-wired"], .map["fas fa-dharmachakra"], .map["fas fa-user-clock"], .map["fas fa-user-tag"]' scripts/fa-icon-map.json`, `grep -oE 'id="(user|info|map-pin)"' src/assets/icons/icons.svg | wc -l` і `grep -oE 'id="(user-filled|dharmachakra|sitemap|network-wired|map-marker-alt)"' src/assets/icons/icons.svg | wc -l` · Then перший друкує `user`, `info`, `map-pin`, `network`, `network`, `ship-wheel`, `user-clock`, `user-tag`; другий — `3` (`info` був у спрайті, `user` і `map-pin` додані, усі монохромні `currentColor`); третій — `0`; `user-profile`, `info-circle`, `map-pin-filled` лишаються для своїх теперішніх вживань і не з'являються серед значень `map`

#### Scenario: A map value with a typo fails the check
- Given тимчасово `"fas fa-pen": "pencl"` у `scripts/fa-icon-map.json` · When скрипт · Then exit 1 і `pencl  ←  fas fa-pen` під (d); revert. Given тимчасово `"pending": { "fas fa-clock": "clock-filled" }` · Then exit 1 з рядком «pending is not empty» під (d); revert

_Provenance:_ ISTL-7708 · check · `comm -23 <(grep -rhoE '\bfa[srlb]? fa-[a-z0-9-]+' src/app | sort -u) <(jq -r '(.map,.pending)|keys[]' scripts/fa-icon-map.json | sort -u)` · ISTL-7708 · check · `jq -r '.map["fas fa-eye"], .map["far fa-eye"], .map["fas fa-check-circle"], .map["far fa-check-circle"], .map["fas fa-question-circle"], .map["far fa-question-circle"]' scripts/fa-icon-map.json` · ISTL-7708 · check · `jq -r '.map["fas fa-sort-amount-up"], .map["fas fa-project-diagram"], .map["fas fa-certificate"], .map["far fa-certificate"], .map["fab fa-youtube"], .map["fab fa-instagram"], .map["fab fa-facebook-square"], .map["fab fa-linkedin-in"]' scripts/fa-icon-map.json` · ISTL-7708 · check · `node scripts/check-icons.mjs` · ISTL-7708 · check · тимчасова правка `scripts/fa-icon-map.json` → скрипт → revert · ISTL-7708 · check · `jq '.pending|length'` · ISTL-7708 · check · `jq -r '.map["fas fa-eye"], … .map["far fa-comment-alt"]' scripts/fa-icon-map.json` · ISTL-7708 · check · `jq -r '.map["fas fa-user"], … .map["fas fa-user-tag"]' scripts/fa-icon-map.json`

### Requirement: Font glyphs injected through CSS content are gone
No stylesheet under `src` SHALL declare `font-family: 'Font Awesome …'` or a `\fXXX` content glyph; the learning advantages list SHALL draw its check marks with `<app-icon name="check" [size]="8">` inside the same 14 px accent circle; the `blockquote:before` quote mark SHALL be drawn by a font-free CSS mask of the same `quote-left` path in the same 30 px box wherever CMS or BE rich text renders a `<blockquote>`; and the dead `.subscription-description li:before` rule and `SubscriptionsService.description` SHALL not exist.

#### Scenario: No Font Awesome font reference in any stylesheet
- Given worktree після реалізації · When `grep -rnE 'Font Awesome' src --include='*.scss' | wc -l` і `grep -rnE "content:\s*['\"]\\\\f[0-9a-f]{3}" src --include='*.scss' | wc -l` і `grep -nE '(^|[^-])subscription-description' src/styles.scss src/app/core/services/subscriptions.service.ts | wc -l` · Then усі три друкують `0` (голий grep `subscription-description` по `src` дав би ~30 через `app-auto-match-subscription-description` у `pages/auto-match-subscription/**`, тому команда обмежена двома файлами)

#### Scenario: Learning list check marks keep their circle
- Given `/coaching/<id>` стартовий екран · When читаються 4 `li.learning-start__adv > li` · Then у кожному `app-icon` 8×8 всередині 14×14 кола з `background-color: var(--color-accent)`, білий гліф, `top:4px; left:0`, галочка читається (не тонша за FA-версію на dev більш ніж на око — інакше `[size]="10"`)

#### Scenario: Blockquote in CMS and BE rich text keeps the quote mark without the font
- Given `styles.scss:460-470` як CSS-маска `quote-left` (data-URI, бокс 30×30, `left:-40px; top:-20px`, `#000` з opacity .25) · When порівнюються з dev: policy-сторінка з `<blockquote>` у CMS-пості (`privacy-policy-text:19` / `do-not-call-text:19` / `syndication-opt-out-text:19` / `cookies-text:8`, `[innerHTML]="post().content"`), property single з описом, що містить `<blockquote>` (`property-single-description.component.html:11`, `property-view.component.html:194` — `currentProperty?.description | domPurifySanitize | safe`, `blockquote` дозволений у `dom-purify-sanitize.service.ts:21`), і FAQ (`faq-component.component.html:103`) · Then на кожному з трьох місць сірі лапки того самого малюнка в тому ж боксі (±1px) і на тому ж місці, що на dev; жодного порожнього квадрата і зсуву тексту; `getComputedStyle(blockquote, '::before').fontFamily` не містить `Font Awesome`

_Provenance:_ ISTL-7708 · verify · running app `/coaching/<id>` vs dev · ISTL-7708 · check · `getComputedStyle(el, '::before')` · ISTL-7708 · check · `grep -rnE 'Font Awesome' src --include='*.scss' | wc -l`

### Requirement: FontAwesome replacement is measured per named chunk
The before/after comparison for the step-5 round SHALL report leads-filters, comping and subscription2 each with a number or an explicit reason («FA-байти не в чанках», «у межах шуму», a WORSE cause), SHALL keep the initial bundle within noise, SHALL show the first load of every route without `all.min.css`, `fa-solid-900.woff2` and `fa-regular-400.woff2` — from a request record, since `perf.sh net` counts third-party hosts only — SHALL never revert a replacement to fit a number, and the FE-Impact SHALL carry the ticket-wide table (step 2: the 191.1 KB svg-icons chunk gone, lazy −172.9 KB; steps 4–5: the three chunks unchanged with the reason; step 5: −58 516 B css and −9 552 B of woff2 on every first load) — never claiming a chunk shrank because Font Awesome left.

_Was: the step-4 round's report, which said the Font Awesome bytes leave `index.html` only in step 5. Сценарій «compare.md records the three chunks with reasons» зникає: він описував `compare.md` раунду кроку 4 (`history/ISTL-7708/r4/perf/compare.md`) з приміткою «AC11 — крок 5: all.min.css … живуть в `index.html:84-89`», яка після кроку 5 неправдива — замість нього «Step-5 compare records the chunks and the first-load bytes» (ті самі три чанки з причинами плюс байти першого завантаження із запису запитів)._

#### Scenario: Step-5 compare records the chunks and the first-load bytes
- Given `perf.sh ISTL-7708 before --only bundle` на дереві до кроку 1 і `after` на реалізованому, запис запитів `UI-LEADFEED-PAGE-04` на обох деревах · When `perf.sh ISTL-7708 compare` → `work/ISTL-7708/perf/compare.md` · Then рядки: leads-filters — число до/після (~13.6 КБ) NEUTRAL з причиною «FA-байти (all.min.css + woff2) жили в `<link>` `index.html`, не в чанку»; comping — до = після; subscription2 — NEUTRAL (±1 КБ); initial — NEUTRAL; CSS KB — NEUTRAL або менше (5 селекторів); мережа — з запису запитів: до — `all.min.css` 58 516 Б, `fa-solid-900.woff2` 6 724 Б, `fa-regular-400.woff2` 2 828 Б на `/leads` і `/my-leads`; після — 0 запитів; зведена таблиця тікета у FE-Impact з `r2/perf/compare.md:19-28` і рядком «AC11 — done за зведеною таблицею: три чанки іконок не тримали» (plan gate 2026-10-26)

_Provenance:_ ISTL-7708 · check · `bash .claude/scripts/perf/perf.sh ISTL-7708 compare` · ISTL-7708 · check · `grep -nE '58 ?516|6 ?724|2 ?828|leads-filters|comping|subscription2' .claude/work/ISTL-7708/perf/compare.md`

### Requirement: Icon host lays out inline-flex
The `app-icon` host SHALL be `display: inline-flex; vertical-align: middle` with a block `<svg>` inside, so an icon next to text in a non-flex parent stays on the line and sits at the text's middle without per-consumer compensation, and SHALL keep rendering as before wherever a consumer's own rule sets the host's `display`.

#### Scenario: Host rule is declared once in the icon component
- Given `src/app/shared/ui/icon/icon.component.scss` після реалізації · When `grep -cE '^\s*display: inline-flex;' src/app/shared/ui/icon/icon.component.scss` і `grep -cE '^\s*vertical-align: middle;' …` · Then обидва друкують `1`, а `grep -c 'display: block' …` → `1` (svg)

#### Scenario: Admin layout families keep the glyph box and the line
- Given запущений застосунок як `ilya-admin@` і dev поруч · When порівнюються по родинах: (1) icon-only кнопки — `/users` search у `mat-icon-button` (users:19-26), `/lead-hub/<id>` pen/trash у `.button-small` (lead-hub-edit:772-790), users-edit діалог — `x` у `mat-stroked-button` (:9-11) і `pencil` у `.button-icon` (:33-40), `/prices` і `/prices-category` — `app-base-price` pen/trash у `.button-small` (base-price:62-81, prices:3, prices-category:3); (1b) кнопка з текстом + іконка — `/newsletters/create` і `/notifications/create` → `app-setup-user-selection` (newsletter:218, notification:60) з refresh-кнопкою `&nbsp;<refresh-cw>` (refresh-user-selection:8) і `user-selections-select:50`, coupon-edit із `/coupons` (coupon-edit:179) — іконка того самого розміру, що текст кнопки, без 1.25×; (2) prefix/suffix — `/users` `user-tag`/`tablet` у `<span matPrefix>` з `&nbsp;&nbsp;` (users:43,56), `/providers` `toggle-right` ×4 (providers:35-59), `/settings` premium `history` з `&nbsp;&nbsp;&nbsp;` (premium-settings:12,66), `/provider/<id>` `?` у `mat-hint` з тултіпом (provider:179-184) і `user` (Lucide) у matPrefix (provider:178), `/cities` і `/autobuy-coupon-club-list` — `map-pin` у matPrefix (cities:18, autobuy-coupon-club-list:55,85) сірого кольору поля, не червоний; (3) рядок із текстом у не-flex блоці — users-edit `E-mail:`/`Phone:`/`Certificate url:` (:17,:45,:113), `/dashboard` stat card `(<user> N)` (dashboard-stat-card:22), `/conflict/<id>` карети `sort-up`/`sort-down` з офсетами −2/−3 px (subscription-conflict:33-38); (4) `<big>`-експорт — `/dashboard`, `/affiliations`, `/referrals`, `/upsale-orders` download 1.25× і refresh, що обертається на hover (`styles.scss:2909-2915`); (5) бейдж/тултіп — `/provider/<id>` `pointer`; (7) `/leads` під admin-логіном з новою карткою — фільтри, картка, кнопки · Then кожна іконка в тому самому боксі (±1 px), на тому самому місці в рядку, того самого кольору, що на dev; текст поруч не переноситься; жодного порожнього квадрата

#### Scenario: User-facing families keep their place after the host change
- Given той самий застосунок як admin-wholesaler і dev поруч · When порівнюються родини, які кроки 3–4 компенсували по місцях: хедер і сайдбар (flex), фільтри `/leads` (`appStlSelectIcon` 18px), matPrefix кроків 3–4 — `/profile/integrations` webhook `globe`, `/lessons` `eye-filled`, `/auto-match/<id>` `workflow`/`arrow-up-wide-narrow`; «Invite team member» на `/company` і «Resurrect» на `/leads/create`; нотис 48px; `trash` у coupon-summary чекауту (`position:absolute`); око в суфіксі поля пароля (`/profile/account` → Change password); `/issue-create` картки категорій 20px · Then бокс ±1 px, місце в рядку і колір як на dev; жодна іконка не зсунулась на новий рядок і не втратила відступ

_Provenance:_ ISTL-7708 · verify · running app як `ilya-admin@` vs dev: `/leads`, `/users` + users-edit, `/lead-hub/<id>`, `/providers`, `/provider/<id>`, `/settings`, `/dashboard`, `/conflict/<id>`, `/affiliations`, `/referrals`, `/upsale-orders`, `/prices`, `/prices-category`, `/newsletters/create`, `/notifications/create`, coupon-edit з `/coupons`, `/cities`, `/autobuy-coupon-club-list`, running app як admin-wholesaler vs dev: хедер/сайдбар, `/leads` фільтри, `/profile/integrations`, `/lessons`, `/auto-match/<id>`, `/company`, `/leads/create`, нотис, чекаут coupon-summary, `/profile/account` → Change password, `/issue-create` · ISTL-7708 · check · `grep -cE '^\s*display: inline-flex;' src/app/shared/ui/icon/icon.component.scss`

### Requirement: Font Awesome assets are gone
The repository SHALL hold no `src/assets/fontawesome` folder, `src/index.html` SHALL carry no FontAwesome `<link>` or subset comment, `angular.json` and `ngsw-config.json` SHALL not mention `fontawesome` or `font-awesome`, `maintenance/maintenance.html` SHALL load no Font Awesome stylesheet and carry no Font Awesome class, and no page — the maintenance page included — SHALL request `all.min.css`, `all.css` or any `fa-*.woff2`; the tree merged into dev SHALL carry no Font Awesome class either, so a class dev gained meanwhile is converted in the merge commit, never shipped as an empty square.

#### Scenario: Font files, link and config references are gone
- Given worktree після реалізації · When `ls src/assets/fontawesome`, `grep -ciE 'font-?awesome' src/index.html`, `grep -ciE 'font-?awesome' angular.json ngsw-config.json`, `grep -n 'Deferred CSS' src/index.html` · Then «No such file or directory», `0`, `0` і `0` (рядок `ngsw-config.json:23` з `font-awesome/**` зник), порожній вивід

#### Scenario: Maintenance page has no Font Awesome
- Given `maintenance/maintenance.html` після реалізації · When `grep -ciE 'fontawesome|font-awesome|fa[srlb]? fa-' maintenance/maintenance.html` і файл відкрито в браузері як `file://` · Then `0`; у `.maintenance__icon` inline-`<svg>` з малюнком Lucide `settings` того самого розміру й кольору, що шестерня `fa-cog` на dev-версії файлу; жодного запиту на `use.fontawesome.com`

#### Scenario: No Font Awesome request on any page
- Given wholesaler (`UserDataProvider.provideWholesalerUser()`), свіжа сесія із записом запитів (`AppIconAudit.fontAwesomeRequests`) · When відкривається `/leads`, сторінка перезавантажується, потім `/my-leads` · Then жоден запит не матчить `/assets/fontawesome/|all\.min\.css|fa-(solid|regular|brands)-`, жоден — `/assets/icons/`, і на кожному маршруті `appIcons > 0`; той самий запис на дереві до кроку 12 показує `all.min.css` (58 516 Б), `fa-solid-900.woff2` (6 724 Б), `fa-regular-400.woff2` (2 828 Б) — числа для FE-Impact

#### Scenario: The merged tree carries no Font Awesome class
- Given verified merged tree dry-run мержа на Push (`/dev-push`) · When `grep -rlE '\bfa[srlb]?\s+fa' src/app | wc -l` і `node scripts/check-icons.mjs` на ньому · Then `0` і exit 0 (секція (e) = 0) — класи, які dev додав після ISTL-7893/7707, конвертовані в merge-коміті

#### Scenario: Stored HTML on dev carries no Font Awesome markup
- Given `stl-dev` read-only через `mongodb` MCP (`dev-db.md`) · When `count` з `{$regex: "fa[srlb]? fa-|fontawesome", $options: "i"}` по полях, які FE рендерить через `innerHTML`: `settings.value`, `posts.content`, `upsales.description`, `balance_packages.{description,info,features}`, `texts.content`, `banners.{content,text,html,description}`, `email_templates.{content,body,html,template}`, `notifications.{content,text,body,message}`, `email_trackings.{body,html,content}` · Then `0` у кожній (так само, як 2026-10-26 на Plan) — жоден збережений HTML не втрачає іконку після видалення шрифта

_Provenance:_ ISTL-7708 · `UI-LEADFEED-PAGE-04` · e2e · ISTL-7708 · check · `grep -ciE 'fontawesome|font-awesome|fa[srlb]? fa-' maintenance/maintenance.html` · ISTL-7708 · check · `grep -rlE '\bfa[srlb]?\s+fa' src/app | wc -l` · ISTL-7708 · check · `ls src/assets/fontawesome` · ISTL-7708 · check · `{$regex: "fa[srlb]? fa-|fontawesome", $options: "i"}`

### Requirement: Template lint flags inline svg and file on app-icon
The FE ESLint configuration SHALL report an inline `<svg>` element and a `file` attribute or binding on `<app-icon>` in any Angular template (an `.html` file or an inline `template:`) as a `warn`-level `no-restricted-syntax` finding whose message names `<app-icon name="…">` and the sprite, SHALL exempt only the icon host's own template (`src/app/shared/ui/icon/icon.component.html`), SHALL keep `npm run lint` at exit 0 on the existing tree, and the convention SHALL be written down in the repository's committed developer documentation.

#### Scenario: A new template with an inline svg or a file attribute gets a warning
- Given тимчасовий шаблон `src/app/_lint-fixture/x.component.html` з `<svg viewBox="0 0 24 24"><path d="M0 0h24v24H0z" /></svg>`, `<app-icon file="lucide" name="x" />` і `<app-icon [file]="f" name="x" />` · When `npx eslint src/app/_lint-fixture/x.component.html` · Then exit 0 і рівно 3 рядки `warning` від `no-restricted-syntax` — для `<svg>` з текстом про `<app-icon name="…">` і `assets/icons/icons.svg`, для `file="…"` і для `[file]` з текстом «one sprite: drop»; жодного `error`; файл видалено

#### Scenario: An inline template in a component class gets the same warning
- Given `src/app/pages/closers-community/icons/cc-icon-1.component.ts` з `<svg` у `template:` · When `npx eslint src/app/pages/closers-community/icons/cc-icon-1.component.ts` · Then у виводі ≥ 1 `warning` `no-restricted-syntax` з ім'ям цього файлу, exit 0

#### Scenario: The icon host itself is not flagged
- Given `src/app/shared/ui/icon/icon.component.html` з `<svg><use …>` без змін · When `npx eslint src/app/shared/ui/icon/icon.component.html` · Then 0 знахідок `no-restricted-syntax`, exit 0

#### Scenario: Existing inline svgs are warnings, never errors
- Given дерево після кроків 24–25 · When `npx eslint "src/**/*.html" "src/**/*.ts"` і `fe-check.sh ISTL-7708 lint` · Then обидва exit 0, у підсумку `0 errors`, кількість `warning` від `no-restricted-syntax` = 730 (720 html + 10 inline `template:`; закоментовані `<svg>` і хост не рахуються) — число у FE-Impact; `npx lint-staged` із staged `.html` правило не запускає (`.lintstagedrc.json:3` — лише prettier)

#### Scenario: The icon convention is written down
- Given `README.md` після кроку 28 (або файл за відповіддю на OQ 5) · When `grep -nE '^## Icons' README.md` і `grep -cE 'app-icon|icons\.svg|inline `?<svg>|check-icons' README.md` · Then заголовок знайдено, лічильник ≥ 4; у секції: один спрайт, `<app-icon name>` only, no `file=`, no inline `<svg>`, no FontAwesome / mat-icon, як додати іконку, правило lint і чому `warn`

_Provenance:_ ISTL-7708 · check · `grep -nE '^## Icons' README.md` · ISTL-7708 · check · `npx eslint "src/**/*.html" "src/**/*.ts"` · ISTL-7708 · check · `npx eslint <file>` · ISTL-7708 · check · `npx eslint src/app/pages/closers-community/icons/cc-icon-1.component.ts` · ISTL-7708 · check · `npx eslint src/app/shared/ui/icon/icon.component.html`
