## Plan: ISTL-7708 · крок 4 — FontAwesome → `<app-icon>` у user-facing коді, 3 CSS-гліфи, мапа fa-* → символ

### Scope
- Files to modify:
  - `scripts/fa-icon-map.json` (новий) · `scripts/check-icons.mjs` · `src/assets/icons/icons.svg`
  - shared: `src/app/shared/components/{leads-filters,manage-saved-filters,lead-status,star-rating,csat/csat-table,exports/get-export,globals-coupon-for-status,states-counties,table-sort,bank-cards,social,user-name}/**`
  - modules/properties: `src/app/modules/properties/components/{bank-cards,buyers-modal/buyer-import,property-item/property-item-components/property-item-dates}/**` · `src/app/modules/properties/pages/{buy-box-list,buyers,email-campaigns,reports,subscription-elite,offers,property-subscription/property-subscription-list,property-inquiries,hot-jar-mode}/**`
  - pages/leads: `src/app/pages/leads/lead-edit/**` (lead-edit, certificate-record, conversation-record, sell-ml) · `src/app/pages/leads/leads-list/lead-item/components/lead-item-buy-button/**`
  - pages/my-leads: `src/app/pages/my-leads/order-components/order-send-messenger-link-button/**` · `src/app/pages/my-leads/order-data/order-edit/**` (order-edit :1090, order-notes-item :46,:54)
  - решта: `src/app/core/components/header/header-profile/**` · `src/app/pages/{affiliation2/affiliation2-admin,auto-match-subscription/components/auto-match-subscription-priority,company/company-users,do-not-call/do-not-call-text,game-mode/game-mode-crm,lessons,privacy-policy/privacy-policy-text,syndication-opt-out/syndication-opt-out-text,terms,profile/pages/integrations,subscription2/subscription2-admin,subscription2/subscription2-edit}/**`
  - CSS-гліфи та контекстні правила: `src/styles.scss` (:460-470 blockquote → CSS-маска, :1129-1138 `.table__sort`, :1759-1775 `.subscription-description` → видалити, :2921-2926 `.export__refresh-icon`) · `src/app/pages/learning/learning.component.scss` (:34-49) + `learning.component.html` (:23-40) · `src/app/shared/components/stl-select/stl-select.component.scss` (:59-61) · `src/app/core/services/subscriptions.service.ts` (:68-76 — видалити поле `description`)
  - e2e (гілка тікета): `e2e-tests/.worktrees/ISTL-7708/tests/ISTL/UI/LeadFeed page/app-icon-sprite.spec.ts` · `pages/common/app-icon-audit.ts`
- Files to read for context: `src/app/shared/ui/icon/icon.component.{ts,html,scss}` (host `display:inline`, `svg{display:block}` — `icon.component.scss:1-3`, причина базової лінії з retro-3) · `src/assets/fontawesome/css/all.min.css` (що саме втрачає `<i>`: `.fas{display:inline-block;line-height:1}`, розмір = `font-size` батька) · `.claude/specs/icon-system/spec.md` · `.claude/history/ISTL-7708/retro-3.md` · `.claude/history/ISTL-7708/r2/perf/compare.md:27` (leads-filters-чанк 13.6 КБ існує) · `work/ISTL-7708/research.md` § user-context (блок «plan gate decisions» 2026-10-26 — шість рішень, усі застосовані нижче) · `src/styles.scss:1721-1734` (`.social__link` — монохромне коло 40px, `color:#14142b`)
- Acceptance criteria:
  - AC1 «Жодного `file=` на app-icon, один спрайт» → already true: PR #922, spec `No per-file sprite references in the app` (:32)
  - AC2 «Спрайт 120–180 КБ» → later: крок 5–6; норма 180 КБ лишається, перевищення — відхилення у FE-Impact (plan gate 2026-10-20, research.md:65); розмір записується і цього раунду (рядок `AC2 · user`)
  - AC3 «Один запит спрайта за сесію, порожніх іконок нема» → already true: `UI-LEADFEED-PERF-01/02` на e2e-гілці, spec `One sprite request per session` (:98)
  - AC4 «Скрипт перевірки імен і символів» → already true: `scripts/check-icons.mjs` (spec :62); цього раунду він розширюється мапою — рядки під AC10
  - AC5 «app-svg-icons видалено» → already true: PR #938, spec :126
  - AC6 «mat-icon і Material Icons link — 0» → already true: PR #941, spec :226
  - AC7 «Lighthouse без fonts.googleapis.com/icon» → already true: PR #941, spec fonts :120
  - AC8 «FA-класи — 0 поза admin і *-old; `Font Awesome` у scss — 0» → this round: проміжна форма (`| grep -v -- -old | grep -v pages/admin`, research.md:126) з поіменним винятком РІВНО 5 файлів ISTL-7705, які гілка ще має у `shared/components`, а `origin/main` уже переніс/видалив (Foundation крок 1; 0 на merged tree); 7 неперенесених файлів 7705 — у скоупі (plan gate 2026-10-26); scss-частина — 3 гліфи (learning → `<app-icon>`, blockquote → CSS-маска, subscription-description → видалити); `ls assets/fontawesome`, `index.html` — крок 5
  - AC9 «Network без all.min.css / fa-solid-900.woff2» → later: крок 5 (ticket.md:147 — шрифт і link лишаються)
  - AC10 «Мапа fa-* → символ закомічена» → this round: `scripts/fa-icon-map.json` + валідація в `check-icons.mjs`
  - AC11 «Чанки leads-filters/comping/subscription2 менші, різниця записана» → later: крок 5 (plan gate 2026-10-26) — FA-байти (57 КБ CSS + woff2) живуть у `<link>` в `index.html:84-89`, не в чанках, і підуть лише зі шрифтом; цей раунд лише записує числа трьох чанків до/після у `compare.md` як позакритеріальний рядок `own`, FE-Impact каже «AC11 на цьому PR не done»
  - AC12 «Lint-правило на `<svg>` / `file=`» → later: крок 6 (research.md:75)
  - AC13 «Smoke: кожна іконка через app-icon, жодної зниклої» → this round: user-facing частина (хедер, фільтри і панель керування фільтрами, картка ліда, my-leads і сторінка замовлення з нотатками, підписки, lessons/learning, профіль, game-mode, DealSpeed списки включно з offers / subscription / messages / night-vision-mode, buy-box, імпорт покупців, coupon-club, бейджі `app-user-name`); admin-екрани — крок 5
  - AC14 «lint, test, build:prod зелені» → every commit: `fe-check.sh ISTL-7708 gate` у Check-стадії Implement на гілці; на merged tree (dev + гілка) — dry-run мержа на Push (`own`-рядок під AC14)
- Out of scope: `pages/admin/**` (92 файли, крок 5) · 6 файлів `*-old` (lead-card-old:963, lead-buy-button-old:172, lead-recommendation-old:3, lead-status-old:18, lead-jv-timer-old:9, lead-provider-old:29) · `src/assets/fontawesome` і `<link>` в `index.html` · 5 файлів ISTL-7705, які на гілці ще лежать у `src/app/shared/components/{base-price,base-price/price-reduction-population,setup-user-selection,setup-user-selection/refresh-user-selection,user-selections-select}` (Glob на worktree — є), а `origin/main` (125 комітів попереду) має перші чотири під `pages/admin/shared/components/**` і `user-selections-select` видалений (ISTL-7701): правити їх на гілці = правити файл, якого в merged tree нема; на гілці вони лишаються з FA, на merged tree їх нема (plan gate 2026-10-26: саме ці 5 — єдиний виняток) · `icon.component.scss` (спільний хост 400+ вживань — не чіпаємо) · lint-правило · `.leads2__buy-info-btn i` (`leads-list.component.scss:477` — стара картка) · старі селектори `.table__sort i`, `.table__sort .fa-sort-*`, `.export__refresh-icon i` у `styles.scss` — лишаються поруч із новими до кроку 5 (крок 4б) · `clock-filled` у спрайті — єдиний `fas fa-clock` поза admin живе у `lead-jv-timer-old:9` (*-old), символ без вживання валить `check-icons` (b), тож він іде у `pending` і додається в кроці 5 · «менші чанки» AC11 — крок 5.

### Steps
#### Foundation
1. Зафіксувати стан дерева: гілка відстає від `origin/main` на 125 комітів; `git ls-files src/app/shared/components/base-price src/app/shared/components/setup-user-selection src/app/shared/components/user-selections-select` на гілці — непорожній; на `origin/main` перші два під `pages/admin/shared/components/**`, третій видалений. Правило git flow (CLAUDE.md § 3: rebase лише поки жоден коміт гілки не в dev — PR #922/#938/#941 уже там; dev у фічу не вливається) — ці 5 файлів не чіпаємо, `scenarios.md` рахує їх поіменно, merged tree їх не має — `src/app/shared/components/**` — AC8: ★-рядок без хибної передумови про дерево (L-015)
2. Зібрати повний перелік класів `grep -rhoE '\bfa[srlb]? fa-[a-z0-9-]+' src/app | sort -u` (разом з admin і *-old — тікет: «map of the 89 fa-* names») і записати `scripts/fa-icon-map.json` у формі `{ "map": { "fas fa-pen": "pencil", … }, "pending": { "fas fa-clock": "clock-filled", … } }`: `map` — класи, які замінюються цим раундом (ключ = префікс + клас, бо `far`/`fas` одного імені — різні малюнки й різні символи), `pending` — admin/*-old/5-файлів-7705 класи з запланованим символом, які крок 5 переносить у `map`, додаючи символ — `scripts/fa-icon-map.json` — AC10; крок 5 запускає codemod по `map`
3. Відповідність для класів у скоупі (Lucide, коли є прямий аналог; FA-шлях як символ ЛИШЕ коли аналога нема — research.md:68 і plan gate 2026-10-26; заливні `fas`-пари — заливний варіант, вигляд 1:1 — plan gate 2026-10-26):
   - є у спрайті (375 символів на гілці, `grep -oE '<symbol\b' icons.svg | wc -l`): `fas fa-pen`→`pencil` · `fas fa-trash`,`fa-trash-alt`→`trash` · `far fa-question-circle`→`circle-question-mark` · `fas fa-sync-alt`→`refresh-cw` · `fas fa-cog`→`settings` · `far fa-check-circle`→`circle-check` · `fas fa-ellipsis-v`→`menu-vert` · `fas fa-search`→`search` · `far fa-eye`→`eye` · `fas fa-angle-down`→`chevron-down` · `far fa-clock`→`clock` · `fas fa-bell`→`bell` · `fas fa-file-download`→`download` · `fas fa-users`→`users` · `fas fa-crown`→`crown` · `fas fa-exclamation-triangle`→`triangle-alert` (user-name :17,:58)
   - заливні варіанти (plan gate 2026-10-26, OQ5), Lucide-шлях із `fill="currentColor"`, id `<lucide>-filled`: `fas fa-eye`→`eye-filled` (lead-item-buy-button:89, zapier:36, lessons:46, game-mode-crm:75, leads-filters:1022,1037,1052) · `fas fa-check-circle`→`circle-check-filled` (zapier:68 — зелене заливне коло «ключ існує» лишається заливним) · `fas fa-question-circle`→`circle-question-mark-filled` (lead-edit:644, company-users:30, subscription2-param:29); `clock-filled` — у `pending` (єдине `fas fa-clock` поза admin — `lead-jv-timer-old:9`, крок 5), бо символ без вживання валить `check-icons` (b)
   - додати в стилі Lucide (svgo, viewBox 0 0 24 24, `stroke="currentColor"`): `recycle`, `circle-play`, `toggle-right` (`fas fa-toggle-on` — affiliation2-admin:20, property-subscription-list:40, email-campaigns:74, reports:29, subscription-elite-list:38, buyers-import:74), `arrow-left`, `bell-off`, `sliders-horizontal`, `file-signature`, `star`, `star-filled` (Lucide `star` з `fill="currentColor"` — `fas fa-star` у star-rating), `message-circle-more`, `file-spreadsheet`, `globe`, `accessibility`, `circle-plus`, `calendar-plus`, `square-pen` (`far fa-edit` — property-item-dates:35, order-notes-item:46), `send`, `ticket` (`fas fa-ticket-alt`, user-name:25); за plan gate 2026-10-26 (OQ6) також `arrow-up-wide-narrow` (← `fas fa-sort-amount-up`, subscription2-admin:92), `workflow` (← `fas fa-project-diagram`, leads-filters:951,972,1078; subscription2-admin:76), `award` (← `fa-certificate` fas/far, certificate-record:4,6 — ОДИН символ: `certificate-record.component.scss:1-3` `.fa-certificate{font-weight:900}` перебиває `.far`, тож обидві гілки сьогодні заливні й різняться лише `color-accent` — plan-critic.md:80)
   - бренди (plan gate 2026-10-26: наявні `svg-source-*` або Lucide-шляхи, без дублів `brand-*`): Lucide-шляхи з Lucide-іменами `youtube`, `instagram`, `facebook` (← `fab fa-facebook-square`), `linkedin` (← `fab fa-linkedin-in`) — не `svg-source-youtube`/`svg-source-facebook`: ті несуть жорсткі бренд-заливки (`fill="red"`, `fill="#1877F2"`, viewBox 14 — `icons.svg`, рядки `id="svg-source-youtube"`, `id="svg-source-facebook"`) і перефарбували б монохромний футер (`styles.scss:1726-1734`: `color:#14142b` на колі `#a0a3bd`); `facebook-f` є лише на dev (plan-critic.md:16, на гілці не доведено) — гілка має бути зелена сама по собі; жодного `id="brand-*"` у спрайті
   - FA-шлях як символ (аналога в Lucide нема, вигляд незмінний): `sort-up`, `sort-down`, `caret-up`, `caret-down` (заливні трикутники — у Lucide лише контурний `triangle`)
   - `quote-left` у спрайт НЕ додається: жоден `<app-icon>` його не вживає і `check-icons` (b) впав би; шлях живе лише в data-URI маски (`styles.scss:460-470`)
   — `src/assets/icons/icons.svg` — кожен новий символ має ≥ 1 вживання, інакше `check-icons` (b) падає; база 375, додається ≈ 32 (20 Lucide + 3 заливні + 4 FA-трикутники + 4 бренди + `ticket`) → ≈ 407, точне число і список — у FE-Impact
4. `scripts/check-icons.mjs`: читати `scripts/fa-icon-map.json`, кожне значення `map` → символ спрайта, інакше секція «(d) fa-icon-map values without a symbol» і exit 1; `pending` не перевіряється — `scripts/check-icons.mjs` — AC10: друкарська помилка в мапі ламає Check, а не крок 5
4а. Інвентар того, що втрачає `<i class="fas …">` → `<app-icon>` (L-060), і куди це переходить:
   - розмір гліфа = `font-size` батька (`.fas{line-height:1}`, `all.min.css:5`) → кожен `<app-icon>` отримує `[size]` = той `font-size` (у px, за SCSS батька або глобальним правилом; відомі: `stl-select.component.scss:59-61` 18px для всіх `appStlSelectIcon` у leads-filters; `buyer-import.component.scss:18-20` 18px; `<big>` у get-export :18,:39 = 1.2 × батьківський; `learning.component.scss:47` 8px у колі 14px; `styles.scss:464` 30px; `order-notes-item__action` 24×24 кнопка — `font-size` кнопки зняти на dev перед заміною; `.user-label` — успадкований розмір `user-name__main`); host `app-icon` — `display:inline` зі `svg{display:block}` (`icon.component.scss:1-3`), тому там, де іконка стоїть у рядку з текстом (lead-item-buy-button:89 «View details», lead-edit:750 «Resurrect», email-campaigns-start:4, company-users:3, company-users-invite:33, buyers:556/558, property-inquiries:367/369, hot-jar-mode:438/440, buyer-import:55, get-export:18/39, user-name:59 `refund-rate`) батьківська кнопка/посилання/span отримує в BEM-SCSS компонента `display:inline-flex; align-items:center; gap:5px` замість `&nbsp;` (`.cb-table_show-btn` у property-inquiries:148 / hot-jar-mode:145 / buyers:576 уже `display:flex; align-items:center` — там лише `gap`)
   - `transform` не діє на inline-бокс: `.export__refresh-icon i {transition; rotate on hover}` (`styles.scss:2921-2926`) → нове правило цілить у `.export__refresh-icon app-icon svg` (svg — `display:block`, трансформується), не в host; рядок verify «refresh обертається на hover» перевіряє саме обертання
   - `.fa-fw`, `.fa-spin`, `.fa-lg`, `.fa-2x`, `.fa-pull-*`: 0 вживань поза admin (grep) — нічого не переносити
   - контекстні правила на `i` → додати селектор на `app-icon` ПОРУЧ зі старим (крок 4б), або прибрати, коли старий селектор більше ніхто не читає: `stl-select.component.scss:59-61` → `[size]="18"`, правило прибрати (інші `appStlSelectIcon` у deal-marketplace-filter мають inline `<svg>`, не `<i>`); `bank-cards.component.scss:64-68` (обидві копії: `.bank-card__check i{display:none}` / `.active … {display:inline-block}`) → селектор `app-icon`, старий прибрати (компонент цілком у скоупі); `buyer-import.component.scss:18-20` → `[size]`, прибрати; `conversation-record.component.scss:25-27` (`i{cursor:pointer}`) → `app-icon`; `certificate-record.component.scss:1-3` (`.fa-certificate{font-weight:900}`) → видалити; `styles.scss:451 i{font-style:italic}` — на гліф не впливав, лишається; `order-notes-item.component.scss:79-85` `&__icon{opacity:.6; &:hover{opacity:1}}` — клас переходить на host, правило без змін
   - класи-утиліти й директиви з `<i>` переходять на host `<app-icon>`: `color-accent/red/black/green`, `color-hover-accent`, `pointer`, `m-l-10`, `inline-block`, `[class.color-green]` (zapier:69), `[tooltip]` (auto-match-subscription-priority:15, lead-status:48), BEM `star-rating__icon`, `order-notes-item__icon`, `priority__info`; `aria-hidden="true"` (csat-table:17, star-rating:18,20) — зайвий, svg уже `aria-hidden` (spec :21); у user-name іконка лишається всередині `<span class="user-label premium-label">` з `tooltip` — тултіп і колір (`styles.scss:1907-1913` `.premium-label{color:#ffca00}`, `--purple`) на span, не на іконці
   — `src/styles.scss`, `src/app/shared/components/stl-select/**`, `src/app/shared/components/bank-cards/**`, `src/app/modules/properties/components/bank-cards/**`, `src/app/pages/leads/lead-edit/**`, `src/app/modules/properties/components/buyers-modal/buyer-import/**`, `src/app/pages/my-leads/order-data/order-edit/**`, `src/app/shared/components/user-name/**` — retro-3: кожне таке правило було фікс-раундом
4б. Глобальні правила в `styles.scss`, які читає код поза скоупом цього раунду (L-004) — старі селектори ЛИШАЮТЬСЯ поруч із новими до кроку 5:
   - `.table__sort i, .table__sort .table__sort-icon {position:relative}` · `.table__sort .fa-sort-down, .table__sort .table__sort-icon--desc {top:-2px}` · `.table__sort .fa-sort-up, .table__sort .table__sort-icon--asc {bottom:-3px}` — старий селектор тепер читає лише `pages/admin/subscription-conflicts/subscription-conflict/subscription-conflict.component.html:29-37` (і на origin/dev); offers :65-115 і property-subscription-list :62-140 переходять на новий у цьому раунді (plan gate 2026-10-26); новий — table-sort :9,:11, company-users:20-44, subscription-elite-list:60-138, offers, property-subscription-list
   - `.export__refresh-icon i, .export__refresh-icon app-icon svg {transition…}` + hover-rotate — старий читають `pages/admin/{affiliations:31-40,dashboard:72-80,referrals:32-41,upsale-orders:27-36}` і `shared/components/setup-user-selection/refresh-user-selection/refresh-user-selection.component.html:3-8` (`<big><i class="fas fa-sync-alt">`, один із 5 виняткових файлів); новий — get-export :39
   — `src/styles.scss` — paired-negative: admin-хости виглядають як на dev (рядок verify·manual під AC13); крок 5 знімає старі селектори разом із шрифтом
4в. Замір чанків (plan gate 2026-10-26 — AC11 відкладено, числа записуються): `perf.sh ISTL-7708 before --only bundle` на дереві до кроку 1 (Implement крок 1), `after` + `compare` на Review; у `compare.md` — leads-filters (число PERF_TRACK до/після, ~13.6 КБ як у `r2/perf/compare.md:27`; каталог у чанку через змонтований `app-leads-filters-save`, `selected-filters.component.html:168`, і price-filter-body, яких заміни не торкаються), comping (FA там нема — до = після), subscription2 (3 шаблони `<i>` → `<app-icon>`: очікувано ±1 КБ gz), initial — контроль; будь-який ріст > 1 КБ gz — WORSE з причиною (довший шаблон, `IconComponent` в `imports`), заміна не відкочується, число йде у FE-Impact як є з рядком «AC11 — крок 5, FA-байти в `index.html:84-89`» — `work/ISTL-7708/perf/**` — рядок `own` у Spec map, не критерій

#### AC8 — FA-класи — 0 поза admin і *-old; `Font Awesome` у scss — 0
5. shared/components (порядок тікета): leads-filters (17: bell/bell-off :25,:28; sliders-horizontal :195,:362,:548,:713; file-signature :213,:234,:686; settings :775; `workflow` :951,:972,:1078; star :988; message-circle-more :1004; `eye-filled` :1022,:1037,:1052 — усі в `appStlSelectIcon` по 18px; `style="color: #b1b1b1"` на :28 → клас у SCSS, inline `style=` заборонений) · manage-saved-filters :46,:51,:233 · lead-status :48 `recycle` · star-rating :18,:20 (`star-filled`/`star`) · csat-table :17 · get-export :18,:39 · globals-coupon-for-status :26,:36 · states-counties :54,:167 (`matPrefix`) · table-sort :9,:11 · bank-cards :17,:30 (`circle-check` контурний — `far`) · social (`socials[].icon` → id символу `youtube`/`instagram`/`facebook`/`linkedin`, `[innerHTML]="soc.icon | safe"` → `<app-icon [name]="soc.icon">`, `DomSanitizer` з конструктора (`social.component.ts:31`) і pipe `safe` прибрати, якщо більше не вживаються) · user-name :17 `crown`, :25 `ticket`, :58 `triangle-alert` з `color-red` (plan gate 2026-10-26: файл у скоупі; видно лише адміну — `user-name.component.html:14`) — `src/app/shared/components/**` — leads-filters не змонтований (spec :222, `LeadsFiltersModule` без імпортерів), тож його доказ — лише unit
6. modules/properties: bank-cards :17,:30 · buyer-import :55 `file-spreadsheet` · property-item-dates :5 (`eye` — `far`),:26 (`calendar-plus`),:35 (`square-pen`) · buy-box-list :28,:120,:132 · buyers-import :59,:74,:336 · buyers :365,:556,:558 (`caret-up/down`) · email-campaigns :59,:74,:248,:257 + email-campaigns-start :4 + restart-campaign :13 · reports :16,:29,:125 (`accessibility`) · subscription-elite-list :22,:38,:60-138 (сортування, клас `table__sort-icon table__sort-icon--asc/--desc`),:201,:212 · за plan gate 2026-10-26 також offers :34 (`search` у `mat-icon-button`), :65-115 (3 пари `sort-up`/`sort-down` з `table__sort-icon--asc/--desc`; :115 `<ng-template #sortDesc2>` без `ngTemplateOutlet` — мертва гілка, `<i>` у ній замінюється механічно, DOM не змінюється), :247 `trash` · property-subscription-list :22 `search`, :40 `toggle-right` у `matPrefix`, :62-140 (7 пар карет), :233 `pencil`, :244 `trash` · property-inquiries :367,:369 і hot-jar-mode :438,:440 (`caret-up/down` + «Hide/Show Buyer's Purchase List» у `.cb-table_show-btn`, уже flex — додати `gap`) — `src/app/modules/properties/**` — `matPrefix`-іконки (`toggle-right`, `search`) лишаються в `<span matPrefix>`, щоб Material-відступ не втратити (retro-3 Тертя 1)
7. pages/leads: lead-edit :212-376 (pen/trash ×6), :644 (`circle-question-mark-filled` з `m-l-10 inline-block color-black`), :750 (`recycle` + «Resurrect»), :883 · certificate-record :4,:6 (один `award`, стан — класом `color-accent`) · conversation-record :21,:25,:63 · sell-ml :77 · lead-item-buy-button :89 (`eye-filled`) — `src/app/pages/leads/**`
8. pages/my-leads: order-send-messenger-link-button :15 `send` · за plan gate 2026-10-26: order-edit :1090 `trash` у `mat-flat-button color="warn"` (за `checkCredentials('orders_remove')`) · order-notes-item :46 `square-pen`, :54 `trash` з класом `order-notes-item__icon` на host (кнопка 24×24, `opacity` на hover — `order-notes-item.component.scss:79-85`) — `src/app/pages/my-leads/order-components/**`, `src/app/pages/my-leads/order-data/order-edit/**`
9. решта: header-profile :107 `settings` · affiliation2-admin :20 `toggle-right` · auto-match-subscription-priority :15 (`circle-question-mark` — `far`) · company-users :3,:30 (`circle-question-mark-filled`),:74,:106 + :20-44 карети (на гілці замінюємо на `app-icon` з `table__sort-icon--*`, щоб гілка була зелена сама по собі; на `origin/dev` цей шаблон уже на `<app-table-sort>` — у merge-коміті береться dev-версія плюс нова іконка `circle-plus` :3) + company-users-invite :33 · do-not-call-text :15 · game-mode-crm :75 (`eye-filled`) · lesson-edit :60,:65 (`clock`) · lesson :13,:24 · lessons :34,:46 (`eye-filled`) · privacy-policy-text :15 · syndication-opt-out-text :15 · terms :16 · webhook :40,:73,:83 (`globe`) · zapier :36 (`eye-filled`),:68 (`circle-check-filled` з `[class.color-green]`) · subscription2-admin :76 (`workflow`),:92 (`arrow-up-wide-narrow`),:186 · subscription2-param :29 (`circle-question-mark-filled`) · subscription2-lead-sources :42 — `src/app/core/components/header/header-profile/**`, `src/app/pages/**` — 3 html із цих змінені й на dev (company-users, company-users-invite, subscription2-admin) — конфлікти в merge-коміті, як у раунді 3
10. CSS-гліфи (plan gate 2026-10-26): `learning.component.html:23-40` — у кожен `<li>` `<app-icon name="check" [size]="8" class="learning-start__adv-icon">`, правило `:before` (:34-49) → `.learning-start__adv-icon` з тим самим боксом (14px коло, `--color-accent`, `top:4px;left:0`); `styles.scss:460-470` blockquote → `content:''`, бокс 30×30px, `background-color:#000; opacity:.25`, `-webkit-mask`/`mask: url("data:image/svg+xml,…quote-left…") center / contain no-repeat`, та сама позиція `left:-40px; top:-20px` — без `font-family`, малюнок той самий (видно на policy-сторінках з `[innerHTML]`, в описі нерухомості DealSpeed і FAQ); `styles.scss:1759-1775` + `subscriptions.service.ts:68-76` — видалити (мертве поле без читачів: grep `SubscriptionsService.description` → 0; відхід від «replace» — у FE-Impact) — `src/styles.scss`, `src/app/pages/learning/**`, `src/app/core/services/subscriptions.service.ts` — має піти до кроку 5 (шрифт) і до ISTL-7717 (переписує styles.scss)
11. `grep -rlE '\bfa[srlb]?\s+fa' src/app | grep -v -- -old | grep -v pages/admin | grep -vE 'shared/components/(base-price|setup-user-selection|user-selections-select)/'` → порожньо і `grep -rnE 'Font Awesome' src --include='*.scss'` → 0; `node scripts/check-icons.mjs` exit 0 — `src/app/**`, `src/styles.scss` — AC8 проміжна форма; без `grep -vE` вивід гілки = рівно 5 файлів, merged tree — 0

#### AC10 — Мапа fa-* → символ закомічена
12. Кожен клас із кроку 2 — ключ у `map` або `pending`; `comm -23 <(grep … | sort -u) <(jq -r '(.map,.pending)|keys[]' scripts/fa-icon-map.json | sort -u)` → порожньо; `node scripts/check-icons.mjs` exit 0 з новою секцією (d) = 0; рішення гейту видно в мапі: `fas fa-eye`→`eye-filled` / `far fa-eye`→`eye`, `fas fa-check-circle`→`circle-check-filled` / `far`→`circle-check`, `fas fa-question-circle`→`circle-question-mark-filled` / `far`→`circle-question-mark`, `fas fa-sort-amount-up`→`arrow-up-wide-narrow`, `fas fa-project-diagram`→`workflow`, `fas|far fa-certificate`→`award`, `fab fa-youtube`→`youtube`, `fab fa-instagram`→`instagram`, `fab fa-facebook-square`→`facebook`, `fab fa-linkedin-in`→`linkedin`, `fas fa-clock`→`clock-filled` лише в `pending` — `scripts/fa-icon-map.json`, `scripts/check-icons.mjs`

#### AC13 — Smoke: кожна іконка через app-icon
13. Перевірка в браузері за рядками Spec map: розмір і місце «як на dev» з числами з кроку 4а — рядки `verify·manual`, включно з іконками за панеллю/умовою (Saved filters → Manage, order-modal-lead з resurrected лідом, сторінка замовлення з нотатками, coupon-club details, buy-box, buyers import), чотирма DealSpeed-сторінками 7705, бейджами `app-user-name` і paired-negative для admin-хостів старих селекторів (крок 4б); маршрути з admin-wholesaler — e2e (крок 14) — `src/app/**`

#### e2e
14. `app-icon-sprite.spec.ts`: новий `UI-LEADFEED-PAGE-03` з `STEP4_ROUTES` = `/leads`, `/my-leads`, `/profile/integrations`, `/lessons`, `/issues`, `/auto-match`, `/leads/create`, `/terms-of-use`, `/privacy-policy`, `/do-not-call-policy-and-procedure`, `/syndication-opt-out`, `/deal-speed/properties`, `/deal-speed/buyers`, `/deal-speed/email-campaigns`, `/deal-speed/reports`, `/deal-speed/subscription-elite`, і за plan gate 2026-10-26 `/deal-speed/offers`, `/deal-speed/subscription/list`, `/deal-speed/messages`, `/deal-speed/night-vision-mode` (`pages-routing.module.ts:70,80,88,113`) — 20 маршрутів; `AppIconAudit.countFontAwesomeGlyphs(excludedHosts)` = `i.fa, i.fas, i.far, i.fab, i.fal`, що НЕ лежать усередині `EXCLUDED_HOSTS = ['app-lead-card']` (`el.closest(hosts) === null`): лише стара картка (`lead-card-old.component.ts:86`, 963 FA; на `/leads` рендериться, коли `leadRedesign()` false — `leads-list.component.ts:205`, `.html:57`); `app-user-name` з винятків знято — він у скоупі, і адмін-бейджі (crown/ticket/triangle-alert на buyers:263,275, buy-box-list:82,105, buyers-import:259, email-campaigns:165, reports:68,77, subscription-elite-list:152, offers:158,179, property-subscription-list:158, property-inquiries:85, hot-jar-mode:130,188) тепер зі спрайта; e2e-користувач — «AQA Admin» (`user-data-provider.ts:48-51`). На кожному маршруті 0 FA-гліфів поза винятком, 0 нерозв'язаних фрагментів, 0 порожніх іконок, `iconErrors` порожній — `e2e-tests/.worktrees/ISTL-7708/tests/ISTL/UI/LeadFeed page/app-icon-sprite.spec.ts`, `pages/common/app-icon-audit.ts` — розширюємо файли раунду 3, не дублюємо; Subsystem Map у тому ж коміті (`rules/e2e-repo.md`)

### Decisions
- 7 неперенесених файлів ISTL-7705 (user-name, offers, property-subscription-list, property-inquiries, hot-jar-mode, order-edit, order-notes-item) — у скоупі цього раунду; виняток — рівно 5 файлів, які `origin/main` переніс/видалив — user, plan gate 2026-10-26 (OQ1): AC8 проміжна форма = порожньо на гілці поза 5 файлами, `app-user-name` зникає з винятків e2e · альтернатива «виключити» лишала б 7 файлів з FA до кроку 5 і ще один цикл план → implement → review
- blockquote: той самий малюнок `quote-left` через CSS `mask-image` з data-URI, без шрифту, той самий бокс (30px, `left:-40px; top:-20px`, opacity .25), перевірка в браузері на всіх трьох місцях (policy-пост через `[innerHTML]`, опис нерухомості `property-single-description.component.html:11` / `property-view.component.html:194`, FAQ `faq-component.component.html:103`) — user, plan gate 2026-10-26 (OQ2) · «прибрати» лишило б цитати без лапок у CMS-текстах і описах
- subscription-description: видалити мертве поле `SubscriptionsService.description` (`subscriptions.service.ts:68-76`, 0 читачів) і правило `styles.scss:1759-1775` — user, plan gate 2026-10-26 (OQ3); відхід від правила тікета «replace» (ticket.md:110) — записати у FE-Impact · «маска» зберегла б розмітку, яку ніхто не рендерить
- AC11 відкладено до кроку 5; цей раунд записує числа трьох чанків до/після як позакритеріальний рядок `own`, без ★; `### Measurement` лишається (bundle) — user, plan gate 2026-10-26 (OQ4) · «вважати виконаним за чесним записом» дало б зелений AC11 без зменшення жодного чанка (plan-critic.md:4-7)
- Заливні `fas` із контурною `far`-парою — окремі заливні символи `eye-filled`, `circle-check-filled`, `circle-question-mark-filled` (Lucide-шлях із `fill="currentColor"`), вигляд 1:1; `clock-filled` — лише у `pending` до кроку 5 — user, plan gate 2026-10-26 (OQ5); виняток `clock-filled` — мій: єдине `fas fa-clock` поза admin у `lead-jv-timer-old:9`, а символ без вживання валить `check-icons` (b) · «один контурний символ» дав би контурне коло біля Zapier замість заливного
- FA-шлях як символ ЛИШЕ без Lucide-аналога: `sort-amount-up`→`arrow-up-wide-narrow`, `project-diagram`→`workflow`, `certificate`→`award` (один символ, стан — класом) — user, plan gate 2026-10-26 (OQ6) і research gate 2026-10-20 (research.md:68) · FA-шлях 1:1 зберіг би малюнок на 3 місцях ціною 3 символів поза стилем
- Бренди — Lucide-шляхи `youtube`, `instagram`, `facebook`, `linkedin` (у межах рішення гейту «наявні svg-source-* / facebook-f або Lucide») — chose Lucide over `svg-source-youtube`/`svg-source-facebook`: ті символи мають жорсткі заливки `fill="red"` / `fill="#1877F2"` і viewBox 14 (`icons.svg`), тобто перефарбували б монохромний футер (`styles.scss:1726-1734`); `facebook-f` є лише на dev (plan-critic.md:16) — гілка має бути зелена сама по собі, а 4 іконки футера в одному стилі · `svg-source-*` дали б 0 нових символів, але кольоровий футер — видима зміна, якої ніхто не просив
- Мапа — JSON з двома ключами `map` / `pending` (`scripts/fa-icon-map.json`) — chose JSON over скрипт: крок 5 читає його з codemod без імпорту коду, `check-icons.mjs` валідує лише `map` · скрипт-мапа дав би те саме, але без машинної перевірки значень до кроку 5
- 5 файлів ISTL-7705 (base-price, price-reduction-population, setup-user-selection, refresh-user-selection, user-selections-select) не правимо і `origin/main` у гілку не вливаємо — chose поіменний виняток у ★ AC8 over «влити origin/main перед кроком 1»: коміти гілки вже в dev (PR #922/#938/#941), rebase заборонений (CLAUDE.md § 3), а конфлікти з dev вирішує merge-коміт; merged tree цих файлів не має · merge-in дав би 0 на гілці, але змінив би git-історію гілки проти правила
- `quote-left` не входить у спрайт, лише в data-URI маски — chose data-URI over символ: символ без `<app-icon>`-вживання валить `check-icons` (b) · символ у спрайті = +1 КБ і фальшивий «unused»
- Розмір і рядок із текстом — per-site (`[size]` + `inline-flex` на батьку в BEM-SCSS), `icon.component.scss` не чіпаємо — chose локальні правила over глобальний `app-icon{display:inline-block}`: глобальна зміна хоста торкнула б 400+ місць без перевірки · локально — більше рядків, але кожен під рядком verify з числом
- `.table__sort` і `.export__refresh-icon`: нові селектори на `app-icon` ПОРУЧ зі старими на `i`/`.fa-sort-*` у `styles.scss` до кроку 5 — chose «обидва селектори» over перейменування: старі ще читають admin subscription-conflict, admin dashboard/affiliations/referrals/upsale-orders і refresh-user-selection (крок 4б) · перейменування зняло б офсети −2/−3px і rotate на цих хостах без жодного рядка verify (L-004); конфлікт з ISTL-7717 — ті самі 2 ділянки
- rotate у get-export цілить у `.export__refresh-icon app-icon svg`, не в host — chose svg over `display:inline-block` на host: `transform` не діє на inline-бокс (`icon.component.scss:1-3` дає `display:block` лише svg), svg уже блочний · локальний `inline-block` на host теж працював би, але це другий спосіб для одного й того ж
- `bank-cards`: селектор `i` → `app-icon`, без `@if` у шаблоні — chose мінімальну правку over умовний рендер: однаковий бокс і DOM, обидві копії компонента · `@if` чистіший, але змінює DOM під верифікацію без потреби
- user-name: `crown`, `ticket`, `triangle-alert` — контурні Lucide без заливних варіантів — chose правило research gate (аналог є → Lucide) over 1:1: рішення OQ5 назвало чотири `fas`/`far`-пари, цих три пари не мають; бейджі видно лише адміну (`user-name.component.html:14`), колір і тултіп лишаються на `span.user-label` · заливні варіанти = +3 символи поза рішенням гейту
- AC13 ★ = новий `UI-LEADFEED-PAGE-03` (0 FA-гліфів поза `EXCLUDED_HOSTS = ['app-lead-card']` + аудит спрайта на 20 user-facing маршрутах) — chose окремий тест з одним винятком over розширення `ICON_ROUTES` у PAGE-01: PAGE-01 ходить і admin-маршрутами (`/users`, `/settings`, `/lead-hub`), де FA цього раунду лишається; без винятку `app-lead-card` тест падав би на `/leads` без GrowthBook-піну · GrowthBook-пін на нову картку додає залежність від флага в e2e-репо (reference_e2e_traps) — виняток на селектор простіший і зникає в кроці 5
- company-users:20-44 на гілці замінюємо, у merge беремо dev-версію (`<app-table-sort>`) + `circle-plus` — chose «гілка зелена сама по собі» over «не чіпати, бо dev перепише»: AC8-grep на гілці має дати порожньо поза винятками · не чіпати = FA у гілці до мержа і 1 файл у ★-винятках більше
- Маршрути з особливою умовою (`/game-mode` з Game Mode, `/company` як власник компанії, `/autobuy-coupon-club` і `/affiliation` з credential, `/coaching/:id`, мобільний футер із social, панелі/модалки, бейджі user-name для premium/CC/refund-alert користувача у списку, `orders_remove` на сторінці замовлення) — `verify·manual` під AC13 — chose ручний рядок over e2e: shared dev-акаунти (`verify-design.md` § Shared dev data), e2e-користувач admin-wholesaler не має Game Mode/компанії, а бейджі залежать від того, хто саме є у списках на stl-dev
- Unit-рядки лише там, де іконка залежить від стану (sort, star, certificate, bell, social) — chose 5 нових/розширених spec over spec на кожен файл: решта (включно з 7 файлами 7705 — карети offers/property-subscription-list повторюють шаблон subscription-elite-list) — механічна заміна, яку доводить grep + e2e · spec на 65 файлів сертифікував би fake, не поведінку
- `fe-check` на merged tree — через dry-run мержа на Push (`/dev-push`: «merge dry-run», verified merged tree), не окремий прогін на гілці — chose наявний механізм over ручного `git merge` у worktree: dev у фічу не вливається (hook) · ручний merge дав би ту саму відповідь раніше, але проти правила

### Risks
- 3 html у скоупі змінені й на dev (`git diff HEAD origin/dev --stat`: company-users, company-users-invite, subscription2-admin; для header-profile, game-mode-crm, lead-edit, zapier, leads-filters змінені лише `.ts`) → конфлікти в merge-коміті `merge-to-dev.sh` на рівні символів, як 5 конфліктів раунду 3; company-users — dev-версія з `<app-table-sort>` + наш `circle-plus`; `icons.svg` і `check-icons.mjs` — знову «лишити обидва»; чи змінені на dev 7 файлів 7705 (offers, property-subscription-list, …) — не перевірено, той самий механізм merge-коміту
- ISTL-7717 (Ready for FE) переписує `styles.scss` цілком → крок 4 мержити першим (ticket.md:213); наші правки — 4 ділянки (:460, :1129, :1759 видалення, :2921), конфлікт розв'язний
- Lucide `check` при `[size]="8"` (learning, 14px коло) може бути тоншим за FA-галочку → рядок verify «як на dev»; при провалі — `[size]="10"` у тому ж колі
- `mask-image` для blockquote: гліф FA при `font-size:30px` займає ~30×27px; маска `contain` у боксі 30×30 може дати лапки на 1–3px інакше по висоті → рядок verify ±1px; при розбіжності — підігнати висоту боксу, не позицію
- `leads-filters` не змонтований (spec :222) → 17 замін без браузерного доказу; unit-рядок на bell + `check-icons` exit 0 — єдиний доказ, компіляція через gate
- Розмір спрайта зросте на ≈ 32 символи (~7–9 КБ): 256 618 Б → ~265 КБ на гілці, dev ще більший — відхилення AC2 записати у FE-Impact (plan gate 2026-10-20)
- Чанк subscription2 може вирости (довший шаблон, `IconComponent` в imports) → `compare.md` WORSE з причиною, число у FE-Impact як є; критерій AC11 — крок 5, тож на вердикт раунду не впливає
- Бейджі `app-user-name` на DealSpeed-списках видно лише, якщо у списку є premium / coupon-club / refund-alert користувач (shared dev data) → verify·manual, не e2e; e2e PAGE-03 доводить лише «0 FA» на тих же маршрутах
- Dev DB не потрібна: шаблони і SCSS, без даних

### Уроки
- L-055 → `### Steps` крок 11 і ★ check AC8: `ship-preflight` скан `fa-icon` на доданих рядках — у доданих рядках жодного `fa-*`, а мапа лежить у `scripts/`, не в `src/`
- L-060 → `### Steps` кроки 4а/4б (Removal inventory з числами: 18px stl-select, 18px buyer-import, 8px/14px learning, 30px blockquote-маска, офсети −2/−3px `.table__sort`, `display:none`/`inline-block` bank-cards, rotate get-export на svg, 24px кнопки order-notes-item, `.premium-label` колір на span) і рядки `verify·manual` AC13 з цими числами, включно з paired-negative для admin-хостів, що лишаються з `<i>`; `lib-css-lost.mjs` у Check працює по `<mat-icon` — для `<i class="fa…">` таблиця контекстів ручна, тому в плані

### Measurement
measure: needed — глобальні стилі (`styles.scss`) у диффі (`rules/measurement.md` § first-load path) і рішення гейту 2026-10-26 записати числа трьох чанків до/після, хоч AC11 відкладено
modules: bundle
routes: none — лише bundle (без serve, без vitals/net)
expect: leads-filters ~13.6 КБ → ~13.6 КБ (NEUTRAL: у чанку leads-filters-save/price-filter-body, FA-замін там нема — `r2/perf/compare.md:27`), subscription2 ±1 КБ gz (3 шаблони, `<i>` → `<app-icon>`; ріст > 1 КБ = WORSE з причиною, не відкочується), comping без змін (FA там нема); initial у межах шуму; реальне зменшення (57 КБ CSS + woff2 з `index.html`) — крок 5, у `compare.md` і FE-Impact це сказано рядком «AC11 на цьому PR не done»

### BDD Scenarios + Spec map

Сценарії і spec map → work/ISTL-7708/scenarios.md

### Open questions (block implementation until answered)
- none — усі шість питання гейту 2026-10-26 закриті (research.md:77-83) і перенесені в `### Decisions` як «user, plan gate 2026-10-26»

## Brief

**Orientation:** `work/ISTL-7708/research.md` — `digest` (що людина затвердила на Research) · `user-context` (рішення, зокрема «plan gate decisions» 2026-10-26).

**Binding rules:** `rules/angular-conventions.md` · `rules/typescript.md` · `rules/async-signals.md` · `rules/forms-data.md` · `rules/component-patterns.md` · `rules/accessibility.md` · `rules/naming-structure.md` · `rules/scss-bem.md` · `rules/figma.md` · `rules/domain-knowledge.md` (lead/order/subscription шляхи) · `rules/e2e-repo.md` · `rules/verify-design.md` · `rules/tdd-bdd.md`.

### Index
Index is origin/main (pre-#938), so it is stale for the icon consumers. Every row below was confirmed with `git grep` in the worktree. Per-file lines are the first FA hit only, and totals were not counted per file.

**Symbols and styles**
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/icon.component.ts:5 — `app-icon` (IconComponent), sprite URL import at :2; 401 refs on origin/main (200 imports, 201 template)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/styles.scss:461 — `blockquote:before` `content: '\f10d'` (ticket said 509; line moved)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/styles.scss:1765 — `.subscription-description li:before` `content: '\f058'` (ticket said 1949)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/learning/learning.component.scss:35 — `content: "\f00c"` (`.learning-start__adv li:before`)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/social/social.component.ts:15,19,23,27 — `fab fa-youtube/instagram/facebook-square/linkedin-in` as HTML strings in `icon:` fields (not template markup)
- /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/assets/fontawesome/css/all.min.css:5 — vendored FA CSS, kept until step 5

**User-facing FA files in the worktree (excludes `-old`, `pages/admin`); first hit per file**
Excluded as ISTL-7705 files, per research: user-name, setup-user-selection, base-price, user-selections-select, offers, hot-jar-mode, property-inquiries, property-subscription-list, order-edit (`my-leads/order-data/order-edit`).

shared/components:
- …/shared/components/leads-filters/leads-filters.component.html:25 — `fas fa-bell`; about 17 hits in file (sliders-h, file-signature, eye, project-diagram)
- …/shared/components/manage-saved-filters/manage-saved-filters.component.html:46 — `fas fa-bell`
- …/shared/components/lead-status/lead-status.component.html:48 — `fas fa-recycle`
- …/shared/components/star-rating/star-rating.component.html:18 — `fas fa-star`
- …/shared/components/csat/csat-table/csat-table.component.html:17 — `fas fa-comment-dots`
- …/shared/components/exports/get-export/get-export.component.html:18 — `fas fa-file-download`
- …/shared/components/globals-coupon-for-status/globals-coupon-for-status.component.html:26 — `fas fa-pen`
- …/shared/components/states-counties/states-counties.component.html:54 — `fas fa-search`
- …/shared/components/table-sort/table-sort.component.html:9 — `fas fa-sort-up`
- …/shared/components/bank-cards/bank-cards.component.html:17 — `far fa-check-circle`
- …/shared/components/base-price/price-reduction-population/price-reduction-population.component.html:19 — `fas fa-users`
- …/shared/components/setup-user-selection/refresh-user-selection/refresh-user-selection.component.html:8 — `fas fa-sync-alt`

modules/properties:
- …/modules/properties/components/bank-cards/bank-cards.component.html:17 — `far fa-check-circle`
- …/modules/properties/components/buyers-modal/buyer-import/buyer-import.component.html:55 — `fas fa-file-csv`
- …/modules/properties/components/property-item/property-item-components/property-item-dates/property-item-dates.component.html:5 — `far fa-eye`
- …/modules/properties/pages/buy-box-list/buy-box-list.component.html:28 — `fas fa-search`
- …/modules/properties/pages/buyers/buyers-import/buyers-import.component.html:59 — `fas fa-search`
- …/modules/properties/pages/buyers/buyers.component.html:365 — `fas fa-trash`
- …/modules/properties/pages/email-campaigns/email-campaigns-start/email-campaigns-start.component.html:4 — `fas fa-arrow-left`
- …/modules/properties/pages/email-campaigns/email-campaigns.component.html:59 — `fas fa-search`
- …/modules/properties/pages/email-campaigns/restart-campaign/restart-campaign.component.html:13 — `fas fa-recycle`
- …/modules/properties/pages/reports/reports.component.html:16 — `fas fa-search`
- …/modules/properties/pages/subscription-elite/subscription-elite-list/subscription-elite-list.component.html:22 — `fas fa-search`

pages/leads and pages/my-leads:
- …/pages/leads/lead-edit/lead-edit.component.html:212 — `fas fa-pen`; also trash, question-circle, recycle (file-wide)
- …/pages/leads/lead-edit/certificate-record/certificate-record.component.html:4 — `fas fa-certificate`
- …/pages/leads/lead-edit/conversation-record/conversation-record.component.html:21 — `fas fa-play-circle`
- …/pages/leads/lead-edit/sell-ml/sell-ml.component.html:77 — `fas fa-sync-alt`
- …/pages/leads/leads-list/lead-item/components/lead-item-buy-button/lead-item-buy-button.component.html:89 — `fas fa-eye`
- …/pages/my-leads/order-components/order-send-messenger-link-button/order-send-messenger-link-button.component.html:15 — `fas fa-paper-plane`
- …/pages/my-leads/order-data/order-edit/order-notes/order-notes-item/order-notes-item.component.html:46 — `far fa-edit`

core, pages (rest):
- …/core/components/header/header-profile/header-profile.component.html:107 — `fas fa-cog`
- …/pages/affiliation2/affiliation2-admin/affiliation2-admin.component.html:20 — `fas fa-toggle-on`
- …/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.html:15 — `far fa-question-circle`
- …/pages/company/company-users/company-users-invite/company-users-invite.component.html:33 — `fas fa-angle-down`
- …/pages/company/company-users/company-users.component.html:3 — `fas fa-plus-circle`
- …/pages/do-not-call/do-not-call-text/do-not-call-text.component.html:15 — `fas fa-pen`
- …/pages/game-mode/game-mode-crm/game-mode-crm.component.html:75 — `fas fa-eye`
- …/pages/lessons/lesson-edit/lesson-edit.component.html:60 — `far fa-clock`
- …/pages/lessons/lesson/lesson.component.html:13 — `fas fa-pen`
- …/pages/lessons/lessons.component.html:34 — `fas fa-search`
- …/pages/privacy-policy/privacy-policy-text/privacy-policy-text.component.html:15 — `fas fa-pen`
- …/pages/syndication-opt-out/syndication-opt-out-text/syndication-opt-out-text.component.html:15 — `fas fa-pen`
- …/pages/terms/terms.component.html:16 — `fas fa-pen`
- …/pages/profile/pages/integrations/webhook/webhook.component.html:40 — `fas fa-globe-americas`
- …/pages/profile/pages/integrations/zapier/zapier.component.html:36 — `fas fa-eye`
- …/pages/subscription2/subscription2-admin/subscription2-admin.component.html:76 — `fas fa-project-diagram`
- …/pages/subscription2/subscription2-edit/subscription2-edit-params/subscription2-param/subscription2-param.component.html:29 — `fas fa-question-circle`
- …/pages/subscription2/subscription2-edit/subscription2-lead-sources/subscription2-lead-sources.component.html:42 — `fas fa-search`

**Out of round scope (admin or `-old`, excluded by the research gate)**
- `pages/admin/**`: about 92 files, the codemod targets for step 5
- `*-old` lead card: lead-card-old, lead-provider-old, lead-buy-button-old, lead-jv-timer-old, lead-status-old, lead-recommendation-old

**Not yet checked**
- Per-file total counts, and dynamic `[class]`/`ngClass` FA bindings, were not enumerated.

### Тести поруч
#### unit
## Unit-test map for ISTL-7708 (worktree read; no judgement)

Specs in the worktree total 155. Only four source-adjacent specs exist for the listed files. Every other listed source file has no `*.spec.ts` in its directory (`none`).

### `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/icon.component.ts`
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/icon.component.spec.ts`
- :2 real sprite import `../../../../assets/icons/icons.svg` (not mocked); :15 `url = computed(() => `${spriteUrl}#${name}`)`
- :19 "should point the use element at the single sprite plus the symbol fragment" → name `wallet` gives href matching `/icons[-.\w]*\.svg#wallet$/` (:24)
- :27 "should carry no cache-busting query and no sprite stem other than icons" → href has no query; stem is `icons` (:35)
- :41 "should reject it with NG0303 (Can't bind to 'file')" → `file` binding set via `TestBed.createComponent` (:43) is rejected
- :51 "should default the svg box to 24 by 24" → name `x`, no size → 24×24
- :60 "should drive the svg box from size" → `size: 16` drives the box (title only, body not read)
- :71 "should hide the inner svg from assistive tech and the tab order" → title only, body not read
- Fakes: none. Uses `render(IconComponent, { inputs })` from `@testing-library/angular` (:2, :20), no providers.

### `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/ui/icon/password-eye-icon.spec.ts` (sibling, not in the list)
- :5 `passwordEyeIcon(true)` → eye-off; :11 `passwordEyeIcon(false)` → eye; :17 the map holds the exact symbol ids. Plain function tests, no DOM, no fakes.

### `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/leads-filters/leads-filters.component.html:25` (`fas fa-bell`)
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/leads-filters/leads-filters.component.spec.ts`
- :126 "should warm the cache via the full fetch, never the default-limit getCounties()" → getCounty on incomplete cache uses the full fetch
- :148 "should warm the cache via the full fetch before onFilterBy proceeds" → onSearch on incomplete cache warms first
- :174 "should render no app-icon and no use pointing at #undefined in its select" → param field absent from `LEAD_DETAIL_ICON` renders no app-icon (asserted :212)
- No FA-class assertions in this spec (grep found none).
- Source lookup exercised: `leads-filters.component.ts:264` `LEAD_DETAIL_ICON[...]?.icon`
- Fakes: `TestBed` providers at :80-102 (`UserStore` with `signal(null)`, `SettingsService` as `Mocked<Pick<…,'getEnumsCache'>>` at :75, `AISearchStore` results signal, `CitiesService` `Mocked` fake at :25, `EmptyFake<…>` for UsersService, LeadsService, UserFiltersService, MatDialog, DatalayerEventsService, PremiumsService, ProvidersService, `ScrollService` `{saveScrollPosition: vi.fn()}` at :96). Second providers block at :183-205 for the icon case.

### `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/game-mode/game-mode-crm/game-mode-crm.component.html:75` (`fas fa-eye`)
Spec: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/game-mode/game-mode-crm/game-mode-crm.component.spec.ts`
- :227 comment: IconComponent is stubbed because it renders unconditionally in the table
- :279 inline stub `@Component({selector:'app-icon', Eager, template:''})`. No icon assertions in the spec.
- :317 "Dial target is the selected lead's agent phone" (dial behavior)
- :369 "Pre-call dialog carries the number that will be dialed"
- :456 "No dial without a lead phone"
- :517 "MyCRM 'Best score' column"
- :585 "MyCRM Call column analyzed/analyzing sub-line"
- :636 "Call sub-line and Best score cell show a skeleton while attempts are loading"
- :740 "The Best-score cell keeps one fixed content box across every branch"
- Fakes: `Mocked<…>` `GameModeStoreActions` (:99), providers :300-304 (`GameModeStore`, `GameModeDataLayer`, `UserStore`, `DialogService` via `deps.*`). Helpers from `@testing-library/angular` and `user-event` (:12-13).
- Sibling `game-mode.component.spec.ts` exists but is not in the list.

### `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/social/social.component.ts`
none

### Files with no spec (one line each)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/manage-saved-filters/manage-saved-filters.component.html:46`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/lead-status/lead-status.component.html:48`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/star-rating/star-rating.component.html:18`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/csat/csat-table/csat-table.component.html:17`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/exports/get-export/get-export.component.html:18`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/globals-coupon-for-status/globals-coupon-for-status.component.html:26`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/states-counties/states-counties.component.html:54`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/table-sort/table-sort.component.html:9`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/bank-cards/bank-cards.component.html:17`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/base-price/price-reduction-population/price-reduction-population.component.html:19`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/setup-user-selection/refresh-user-selection/refresh-user-selection.component.html:8`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/components/bank-cards/bank-cards.component.html:17`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/components/buyers-modal/buyer-import/buyer-import.component.html:55`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/components/property-item/property-item-components/property-item-dates/property-item-dates.component.html:5`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/buy-box-list/buy-box-list.component.html:28`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/buyers/buyers-import/buyers-import.component.html:59`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/buyers/buyers.component.html:365`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/email-campaigns/email-campaigns-start/email-campaigns-start.component.html:4`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/email-campaigns/email-campaigns.component.html:59`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/email-campaigns/restart-campaign/restart-campaign.component.html:13`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/reports/reports.component.html:16`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/properties/pages/subscription-elite/subscription-elite-list/subscription-elite-list.component.html:22`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/leads/lead-edit/lead-edit.component.html:212`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/leads/lead-edit/certificate-record/certificate-record.component.html:4`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/leads/lead-edit/conversation-record/conversation-record.component.html:21`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/leads/lead-edit/sell-ml/sell-ml.component.html:77`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/leads/leads-list/lead-item/components/lead-item-buy-button/lead-item-buy-button.component.html:89`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/my-leads/order-components/order-send-messenger-link-button/order-send-messenger-link-button.component.html:15`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/my-leads/order-data/order-edit/order-notes/order-notes-item/order-notes-item.component.html:46`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/core/components/header/header-profile/header-profile.component.html:107`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/affiliation2/affiliation2-admin/affiliation2-admin.component.html:20`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.html:15`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/company/company-users/company-users-invite/company-users-invite.component.html:33`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/company/company-users/company-users.component.html:3`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/do-not-call/do-not-call-text/do-not-call-text.component.html:15`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/lessons/lesson-edit/lesson-edit.component.html:60`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/lessons/lesson/lesson.component.html:13`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/lessons/lessons.component.html:34`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/privacy-policy/privacy-policy-text/privacy-policy-text.component.html:15`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/syndication-opt-out/syndication-opt-out-text/syndication-opt-out-text.component.html:15`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/terms/terms.component.html:16`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/profile/pages/integrations/webhook/webhook.component.html:40`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/profile/pages/integrations/zapier/zapier.component.html:36`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.html:76`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/subscription2/subscription2-edit/subscription2-edit-params/subscription2-param/subscription2-param.component.html:29`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/subscription2/subscription2-edit/subscription2-lead-sources/subscription2-lead-sources.component.html:42`: none
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/styles.scss:461, :1765` and `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/learning/learning.component.scss:35`: no spec (stylesheets)

### Cross-spec consumers of `app-icon` (outside the list, for the icon step)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/notices/notice/notice.component.spec.ts` :51, :80, :92, :102 (real IconComponent, :29)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/shared/components/modals/info/info.component.spec.ts` :32, :54, :72
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/modules/search-filters/search-filters.component.spec.ts` :96-100 (`FakeIconComponent`), :187 (`overrideComponent` replace)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app/pages/leads/leads-list/partnership-manager-banner/partnership-manager-banner.component.spec.ts` :123 (app-icon from sprite, "no lucide-icons reference")

### Living specs citing these spec files
- `icon.component.spec.ts`: `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/icon-system/spec.md:19, :30`
- `password-eye-icon.spec.ts`: `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/icon-system/spec.md:258`
- `leads-filters.component.spec.ts`: `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/icon-system/spec.md:150`; `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/fonts/spec.md:128`; `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/search-filters/spec.md:902`
- `game-mode-crm.component.spec.ts`: `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/game-mode-dialing/spec.md:30, :55, :70`; `/home/ilya/WebstormProjects/ispeedtolead/.claude/specs/game-mode-results/spec.md:154, :170`

Caveat: "none" comes from matching spec paths by directory against the worktree's 155 spec files. A spec placed outside its source directory would be missed.

#### e2e
## E2E reach for ISTL-7708 (read only)

Scope: the FA-to-icon files in the ticket's list. The e2e repo has no test that targets a Font Awesome class (`fa-*`), so every icon row reduces to its surrounding component. Components with no Page Object or spec are marked `no test reaches it`.

**Selectors and components**
- `app-icon` (shared icon component): `pages/common/app-password-straightness.ts:26` locates `app-icon` inside the password-straightness list. That is the only e2e reference to the icon component. Reached by the registration password step (`pages/registration/step-2-create-password.step.ts`, used by `tests/ISTL/UI/Registration/registration.spec.ts:33` UI-REGISTRATION-FLOW-01). Confirming that the spec drives that step was not done.
- `app-lead-status` (lead-status.component.html:48 `fas fa-recycle`): `pages/shared-sections/leads-list/leads.section.ts:30` `app-lead-status>div.lead-status`. Asserted visible in `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:67` (UI-HOMEPAGE-READ-01, unauth homepage lead list).
- Lead buy control (`app-lead-buy-button`, lead-item-buy-button.component.html:89 `fas fa-eye`): `leads.section.ts:32` `app-lead-buy-button>*`; `pages/lead-feed/leads-feed.page.ts:21-22` `app-lead-card, app-lead-item` and role button "Buy lead now". Used by `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:36-38` (UI-LEADFEED-FLOW-01) and `homepage-ui-elements.spec.ts:69` (visible).
- Leads filters (leads-filters.component.html:25, about 17 FA hits): `pages/shared-sections/leads-list/search-filters.section.ts:13-15` maps `app-filters-search>section`, `app-filters`, `app-filters-bottom>div`. Locators at `:34-88` cover combobox, "Search", "State & County", "All filters", `istl-select[formcontrolname="status"]`, `istl-select[placeholder="Sort by"]`, and the "hide on hold/sold out" switch. Used by `homepage-ui-elements.spec.ts:35-49` (asserts the search, filters and sort-by dropdown are visible). The FE selector of leads-filters itself was not confirmed against those POM selectors.
- States and counties (states-counties.component.html:54 `fas fa-search`): `pages/registration/state-counties.table.ts:18-25` (`div.geo-settings-wrap`, mat-label "Search state" / "Search counties"); `step-9-select-your-states-and-counties.step.ts:16` `//app-states-counties`; `registration.page.ts:46`. No spec references `stateCountiesStep` directly (grep of `tests/`), so `no test reaches it` for the component unless the registration flow calls it (not verified).
- Guest buy and checkout (not in ticket's FA list, listed for context): `pages/get-leads/get-leads.page.ts:16-19` `app-get-leads`, buttons "Buy lead" / "Get leads!"; `pages/lead-feed/lead-checkout.dialog.ts:31` `app-lead-checkout`. Used by `tests/ISTL/UI/Guest Buy/guest-buy-smoke.spec.ts:17`.
- Everything else in the ticket's list (csat-table, get-export, globals-coupon-for-status, star-rating, bank-cards, table-sort, manage-saved-filters, buy-box, buyers, email-campaigns, reports, subscription-elite, lesson, company-users, do-not-call, terms, privacy, syndication, webhook, zapier, subscription2-*, lead-edit, certificate-record, conversation-record, sell-ml, order-*, header-profile, affiliation2, auto-match-subscription-priority, price-reduction-population, refresh-user-selection): `no test reaches it` (no selector, route or label match in `pages/`, `tests/` or `utils/`).

**Specs reaching the above (UI, with test ids)**
- `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:7` UI-HOMEPAGE-READ-01: unauth homepage; asserts search, filters, sort-by, banner, lead count, first card status/date/buy/city visible.
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16` UI-LEADFEED-FLOW-01: after login, feed shows a card and a Buy control. `:42` UI-LEADFEED-FLOW-02: exclusive Buy opens checkout and reaches payment.
- `tests/ISTL/UI/Guest Buy/guest-buy-smoke.spec.ts:17` UI-GUESTBUY-FLOW-01: guest checkout account to payment.
- `tests/ISTL/UI/Registration/registration.spec.ts:33` UI-REGISTRATION-FLOW-01 (email signup), `:65` UI-REGISTRATION-FLOW-02 (disqualified user lands on feed).
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:231,262,292` UI-LEADFEED-FLOW-03/04/05: refused and failed payments; not ticket-relevant (checkout, not FA glyphs).

**Test-id vocabulary**
- `scripts/test-id-registry.json:3` grammar `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.
- Domains that fit (`scripts/test-id-registry.json:4-32`): `LEAD` (:8), `LEAD_SRCH` (:10), `LEAD_SAVED_FILTER` (:14), `LEADFEED` (:26), `HOMEPAGE` (:29), `REGISTRATION` (:27), `GUESTBUY` (:31). `LEAD_SAVED_FILTER` has no UI spec, only the API spec below.
- Groups (`scripts/test-id-registry.json:33-47`): `READ` (:35), `LIST` (:36), `FILTER` (:41), `SEARCH` (:40), `ACTION` (:39), `FLOW` (:46), `PAGE` (:42).
- Used in specs today: `UI-HOMEPAGE-READ-01`, `UI-LEADFEED-FLOW-0x`, `UI-GUESTBUY-FLOW-01`, `UI-REGISTRATION-FLOW-0x`. API: `API-LEAD_SRCH-SEARCH-0x` / `-FILTER-0x` in `tests/ISTL/API/crud/leads/search-filter/admin-search-filters.spec.ts:48-168`.
- No `data-testid` locator exists in the POMs listed above; they use roles, text, and CSS (`app-*`, `istl-select[...]`).

**API client methods for arranging data**
- Leads: `utils/clients/http/ispeedtolead/routes/api/leads/leads.ts:62-95` (`getAllLeads`, `getLeadById`, `getLeadsByProvider`, `updateLead`, `bulkUpdateLeadStatus`, `publishLead`-style verify/take, `deleteLead`).
  - `requests.ts:120-143` `UpdateLeadBody`: `status?: 'exclusive' | 'active' | 'sale' | 'soldout'`. It lacks `raw`, and it still admits `active`, which the domain rules (`.claude/rules/domain-knowledge.md`) say is gone. `predictor` is stripped per the comment at :141-142.
  - `requests.ts:336-339` `BulkUpdateLeadStatusRequest` carries only the lead id and two statuses; no filter or body.
  - `requests.ts:10` `LeadsQueryParams`; `:359-366` export request.
- Saved filters: `utils/clients/http/ispeedtolead/routes/api/user-filters/user-filters.ts:31-74` (`getAllUserFilters`, `getUserFiltersByUser`, `getUserFilterById`, `getUserFilterByName`, `createUserFilter`, `updateUserFilterById`, `deleteUserFilterById`).
  - `requests.ts:29-35` `CreateUserFilterBody`: `name`, `query: Record<string, unknown>` (untyped), `notification_*`. Lacks any typed query shape, so a test cannot validate the saved query.
  - `requests.ts:40-46` `UpdateUserFilterBody`: all fields optional.
- Legacy axios (deprecated, still exported): `utils/clients/http/ispeedtolead/axios-deprecated/user-filters/user-filters.service.ts:5` `getUserFilterByName`, `:15` `removeUserFilter`; `axios-deprecated/leads/leads.service.ts:5-35` `getLeadsByProvider`, `publishLead`.
- Users and seeding: `utils/clients/http/ispeedtolead/axios-deprecated/users/users.service.ts` (not read for this pass).

**Limits**
- The FE worktree was not re-checked against these selectors; the rows above reflect the e2e repo only.
- The ticket's own FE files and `app-icon` usage beyond the password straightness were not reconciled.
- Specs were located by grep, not run.
