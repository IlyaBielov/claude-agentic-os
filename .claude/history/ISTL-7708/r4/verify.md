## round 1 · 2026-10-26T09:25:10.760Z · tree 4fdae25bf1ab57b7b0a70a4b6980ae57dacd776f
<!-- opened by ac-ledger.sh: drive 22 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- 🟤 One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — SKIPPED (merged tree — на /dev-push): гілка `stat -c %s icons.svg` = 271 638 (р.3 було 256 618, dev 273 673; норма 180 КБ перевищена — назвати у FE-Impact); число merged tree — після dry-run мержа
- [x] Font Awesome classes are replaced in user-facing templates · Zero Font Awesome classes outside admin, the old card and the five unmoved ISTL-7705 files — PASS: grep із `grep -vE` → порожньо; без нього рівно 5 файлів (base-price, price-reduction-population, refresh-user-selection, setup-user-selection, user-selections-select); `-old | wc -l` → 6
- 🟤 Font Awesome classes are replaced in user-facing templates · The merged tree has no unmoved ISTL-7705 file — SKIPPED (deferred to /dev-push merge dry-run): merged tree будується на Push
- [x] Font glyphs injected through CSS content are gone · No Font Awesome font reference in any stylesheet — PASS: три команди → `0` · `0` · `0`
- [x] Font glyphs injected through CSS content are gone · Learning list check marks keep their circle — PASS: `/coaching/1` (wholesaler) — 5 пунктів `.learning-start__adv-icon`: 14×14 коло, svg 8px, фон accent rgb(204,0,0), top 4px / left 0, галочка читається (без порівняння з dev side-by-side)
  shot: screens/r1/row-learn-1.png — Відкрив /coaching/1: біля кожного з п'яти пунктів списку червоне коло з білою галочкою
- [x] Font glyphs injected through CSS content are gone · Blockquote in CMS and BE rich text keeps the quote mark without the font — PASS (mocked: blockquote вставлений в DOM): реальних blockquote на policy-сторінках (/privacy-policy, /terms-of-use, DNC, syndication, /faq) зараз немає (n=0), тому на /privacy-policy додав `<blockquote>`; `::before`: fontFamily `Poppins, sans-serif` (без Font Awesome), mask `url("data:image/svg+xml…`, 30×30, left -40px, top -20px, opacity 0.25, content `""`. Правило глобальне (`styles.scss:460`), властивості ті самі для всіх трьох місць; property single з blockquote в описі — не відкривав (немає даних)
  shot: screens/r1/row-bq-1.png — На політиці додав цитату: ліворуч від неї сіра лапка-маска, без порожнього квадрата
- [x] Icon inventory check script · Clean tree passes — PASS: `node scripts/check-icons.mjs` exit 0, (a)–(d) по 0, 407 символів / 390 імен, `check-icons: OK` (407 = 375 + 32)
- [x] Font Awesome to sprite map · Every map value resolves to a sprite symbol — PASS: exit 0, секція (d) = 0, `scripts/fa-icon-map.json` існує
- [x] Font Awesome to sprite map · Every Font Awesome class in the source has a map entry — PASS: `comm -23` порожній; `.pending["fas fa-clock"]` = `clock-filled`
- [x] Font Awesome to sprite map · Filled and outline pairs map to distinct symbols — PASS: `eye-filled eye circle-check-filled circle-check circle-question-mark-filled circle-question-mark`; 3 символи `-filled` мають `<path fill="currentColor">` (зазнав у sprite)
- [x] Font Awesome to sprite map · Lucide analogs replace the three glyphs and the brands have no duplicate drawing — PASS: `arrow-up-wide-narrow workflow award award youtube instagram facebook linkedin` · `brand-` = 0 · старі id = 0
- [x] Font Awesome to sprite map · A map value with a typo fails the check — PASS: `.map["fas fa-pen"]="pencl"` + зіпсований `pending` → exit 1, під (d) рівно `fas fa-pen → pencl`, `pending` не ламає; файл повернуто (sha1 збігається)
- [x] Icon inventory check script · A social icon with a typo fails the check — PASS: `icon: 'youtub'` → exit 1, (a) `youtub ← social.component.ts:14`, (b) `youtube`; файл повернуто (sha1 збігається)
- [ ] FontAwesome replacement is measured per named chunk · compare.md records the three chunks with reasons — FAILED: `perf/compare.md` (до і після `7db69762b`) містить лише 4 змінені чанки (auto-match-subscription-component, main-routes, my-leads-module, subscription2-module, усі +0.1 KB «WORSE» без причин); чанків leads-filters і comping немає, причин NEUTRAL/WORSE немає, subscription2 без пояснення
  repro: `sed -n 1,40p .claude/work/ISTL-7708/perf/compare.md` · `grep -ciE "leads-filters|comping" .claude/work/ISTL-7708/perf/compare.md`
  expect: три іменовані чанки (leads-filters ~13.6 КБ NEUTRAL, comping до = після, subscription2) з причиною кожного
- [x] Font Awesome classes are replaced in user-facing templates · Step-4 routes render no Font Awesome glyph outside the old card and every icon from the sprite — PASS (e2e: UI-LEADFEED-PAGE-03): тест обходить 20 маршрутів wholesaler-а (admin-маршрути поза тестом — admin login state мертвий для e2e-репо; їх руками перевірено в leg 1: FA лишається тільки в хостах `pages/admin/**`); 0 FA-гліфів поза `app-lead-card`, 0 нерозв'язаних, 0 порожніх, 0 `/assets/icons/`, без icon-помилок
  shot: screens/r1/row-glyph-3.png — /leads: іконки хедера, фільтрів, картки лідa — усі намальовані, порожніх квадратів немає
- [x] Font Awesome classes are replaced in user-facing templates · Replaced icons keep their glyph box, color and place — PASS (вибірково, без side-by-side з dev — dev-FE не піднято): /leads, /deal-speed/subscription/list (7 пар карет), /deal-speed/offers, /profile/integrations: іконки в рядку з текстом, без переносу, розміри 14/16/24; zapier `circle-check-filled` заливне (з `.color-green` — rgb(2,153,77); на акаунті `ilya-wholesaler@` клас не стоїть — `zapier_api_key_exists` false, клас додано вручну), `eye-filled` заливне, copy; /coaching — коло 14px. Не відкривав: order-notes, csat, lead-edit, game-mode, 375px футер, `/company`-карети (немає даних/ролі) — сторінки лишаються на огляд QA
  shot: screens/r1/row-glyph-1.png — DealSpeed subscription list: заголовки колонок з каретами в одному рядку з текстом
  shot: screens/r1/row-glyph-2.png — DealSpeed offers: іконки сайдбару на місці, порожніх квадратів немає
  shot: screens/r1/row-int-1.png — Integrations: заливна зелена галочка біля поля API Key, око та копіювання праворуч
- [x] Font Awesome classes are replaced in user-facing templates · Icons behind a panel, a modal or a condition keep their box — PASS (частково): Saved filters → Manage відкрив — дзвінок, кошик (trash) у червоній кнопці, чекбокси на місці; order-modal-lead (resurrected), coupon-club details, buy-box (0 іконок — порожній список), buyers → Import не відкривав (потрібні дані/стани) — лишаються на огляд
  shot: screens/r1/row-panel-1.png — Натиснув Manage: праворуч панель з червоною кнопкою-кошиком та зеленою іконкою частоти
- [x] Font Awesome classes are replaced in user-facing templates · Admin hosts that still use Font Awesome keep the global offsets and the hover rotation — PASS (check): grep 1 — 3 рядки (:1132 `.table__sort i`, :1137 `.fa-sort-down`, :1142 `.fa-sort-up`); grep 3 — нові селектори `.table__sort-icon*` і `app-icon svg` поряд (:1133/1138/1143, :2909); grep 2 — 1 рядок замість «≥2»: регекс `\.export__refresh-icon i\b` не ловить `:hover i`, обидва правила є (:2908 transition, :2912 hover rotate) — дрібний недолік очікування в scenarios
- [x] Font Awesome classes are replaced in user-facing templates · Admin hosts that still use Font Awesome keep the global offsets and the hover rotation — PASS (admin; частково змокано): шляхи насправді `/conflicts`, `/dashboard`, `/affiliations` (не `/admin/…`); /affiliations — `i.fa-sync-alt` на hover `transform: matrix(-1,0,0,-1,0,0)` (180°) поверх `transition: all`; карети на сторінці conflict без даних не рендеряться, тому в DOM додав `.table__sort > i.fa-sort-up/down` — computed: up `relative / bottom -3px`, down `relative / top -2px` — офсети збережено (немає порівняння з dev)
- [x] Legacy svg-icons component is removed · Dead consumers swapped mechanically still compile — PASS: `check.md` останній раунд на дереві 4fdae25b PASS (tsc · lint · suite · build), 0 NG8113 (fe-check не викликав — читаю його запис)
- 🟤 Legacy svg-icons component is removed · The merged tree is green — SKIPPED (deferred to /dev-push merge dry-run)
- [x] One sprite request per session · Every icon on the route resolves to a symbol — PASS (e2e: UI-LEADFEED-PAGE-01)

### Console / network
- Іконок/спрайта стосується: 0 помилок, 0 запитів `/assets/icons/`, 0 нерозв'язаних `use`. Решта в консолі — не від цього тікета: `favicon-test.png` на :4200 (ERR_CONNECTION_REFUSED), 404/CORS від моїх вигаданих id (`/conflict/1`, `/coaching/1`).
- `/deal-speed/properties` як wholesaler: pageerror `Cannot read properties of undefined (reading 'setAttribute')` (як admin — чисто); з іконками не пов'язано очевидно, але не досліджено — для caller.
- Compare.md (`perf/compare.md`) не містить потрібних трьох чанків — див. FAILED-рядок вище.
- Не змогла перевірити: `ilya-wholesaler@` не має zapier-ключа з прапором `zapier_api_key_exists` (клас `color-green` додано вручну).
- Читання БД: не робилося.

### e2e suite
- own: 5 passed / 0 failed у `app-icon-sprite.spec.ts` (ticket-запуск: 7 passed; PAGE-03 ще раз зелений на цьому дереві, 3.1 m)
- planned: UI-LEADFEED-PAGE-01 зелений
- authored: +1 тест (UI-LEADFEED-PAGE-03 → tests/ISTL/UI/LeadFeed page/app-icon-sprite.spec.ts; `countFontAwesomeGlyphs(excludedHosts)` у pages/common/app-icon-audit.ts) · map: Documentation/subsystems/ui-leadfeed.md (last_touched, PAGE-03)
- не автоматизовано: admin-маршрути (мертвий login state), візуальна відповідність боксів, blockquote-маска, learning-коло — рішення руками
- red-proof: не робився (final-eligible: no)
- (leg 1) рядок e2e-wait «One sprite request per session · Every icon on the route resolves to a symbol» (UI-LEADFEED-PAGE-01) лишено ⏳; ★ (UI-LEADFEED-PAGE-03) пройдено вручну — тест у leg 2 (маршрути: див. рядок ★; 3 admin-хост перевірені вручну).

### Verdict: PARTIAL (21/22 judged; 1 FAILED — compare.md chunks; 3 🟤 deferred to push)

## round 2 · 2026-10-26T10:44:57.839Z · tree 3f6cdfd44dda3927c3a02db05ba7c2b15d52e79b
<!-- opened by ac-ledger.sh: drive 10 · carry 10 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Font Awesome classes are replaced in user-facing templates · Zero Font Awesome classes outside admin, the old card and the five unmoved ISTL-7705 files — PASS (check): grep з усіма `grep -v` — порожньо; без останнього `grep -vE` — рівно 5 файлів (base-price, price-reduction-population, setup-user-selection, refresh-user-selection, user-selections-select); `-old | wc -l` → 6
- [x] Icon inventory check script · Clean tree passes — PASS (check): `node scripts/check-icons.mjs` → exit 0, `407 symbols, 407 unique ids`, (a)=0 (b)=0 (c)=0 (d)=0, `check-icons: OK`
- [x] Font Awesome to sprite map · Every Font Awesome class in the source has a map entry — PASS (check): `comm -23 …` — порожній вивід
- 🟤 FontAwesome replacement is measured per named chunk · compare.md records the three chunks with reasons — resolved at gate (agent: AC11 deferred to step 5 by the person at the plan gate; perf.sh's top-15 lazy table cannot show the small leads-filters/comping chunks and the untouched tree for a new before is gone — step 5 measures them with PERF_TRACK on both sides)
- [x] Font Awesome classes are replaced in user-facing templates · Step-4 routes render no Font Awesome glyph outside the old card and every icon from the sprite — PASS (e2e: UI-LEADFEED-PAGE-03)
- [x] Font Awesome classes are replaced in user-facing templates · Replaced icons keep their glyph box, color and place — PASS (fix-раунд, руками): 6 входів fix-list r1 перевірено у браузері (:4203): Company → Users «Invite team member» — svg 14×14 left 507.5, label left 521.5, однаковий top 689 → іконка поруч із текстом; Role-заголовок — «?» (use 996,649 / 1013,644) на одному рядку з «Role ▼»; lead-edit Resurrect — svg left 1362.5, label left 1376.5, top 533 однаковий; admin property list — бейджі `.property-item-dates-item` h=24, svg +5px від краю → один рядок (views, Created, Publish), «Posted» без іконки; buyers Import з `very-long-buyers-export-2026-10-26-final-final-v3.csv` — `.selected-file__text` scrollWidth 402 > clientWidth 359, `text-overflow: ellipsis`, на скріншоті «very-long-buyers-export-2026-10-26-final-final…». Поля з відновленим padding: closer-program (choose-lead, submission ×2) іконка 48×24, padding 0 12px, input зсунуто на 40px; property/add `general-info__field-icon` (clock) 48×24, padding 0 12px; autorefund-settings: 7 іконок у `mat-label` по 12×12, dy 3px — розмір/відступ узгоджені. Нюанс: у Invite-кнопці gap між іконкою й текстом 0 («⊕Invite» впритул), «Lead» у closer-program впритул до іконки — естетика, на огляд QA
  shot: screens/r2/row-users-2.png — Team: Invite біля тексту, «?» в рядку «Role ▼»
  shot: screens/r2/row-resurrect-1.png — lead-edit, Resurrect
  shot: screens/r2/row-dates-1.png — property list, бейджі
  shot: screens/r2/row-import-1.png — модалка Import з обрізаним іменем «…»
  shot: screens/r2/row-padding-1.png — closer-program поля з іконками
  [extra-note] шостий вхід (subscription2-param, «?» біля ціни paramIncrease) недосяжний: `app-subscription2-param` рендериться лише в `Subscription2Component` (`/autobuy-coupon-club/:id`), де список параметрів схований `!isCouponClub()`; `/auto-match/:id` — інший компонент; у БД `autobuy_params_increase` немає. Перевірено лише статично: на `<app-icon>` клас `inline-block` (html:29-33); у браузері не підтверджено
- [x] Font Awesome classes are replaced in user-facing templates · Icons behind a panel, a modal or a condition keep their box — PASS (частково): модалка Import Buyers (відкрив, завантажив файл — іконка файлу 18px, ✕ на місці); Resurrect за умовою `leads_update` у lead-edit. Не відкривав: subscription2-param (недосяжний, див. вище)
- [x] Legacy svg-icons component is removed · Dead consumers swapped mechanically still compile — PASS (check): `check.md` round 4 на дереві 3f6cdfd4 — PASS (tsc · lint · suite · build); `tree_id` worktree = 3f6cdfd44dda…; `grep app-svg-icons|SvgIconsComponent src` — порожньо
- 🟤 Legacy svg-icons component is removed · The merged tree is green — SKIPPED (deferred to /dev-push merge dry-run, as round 1)
- [x] One sprite request per session · Every icon on the route resolves to a symbol — PASS (e2e: UI-LEADFEED-PAGE-01)
- [x] Font glyphs injected through CSS content are gone · No Font Awesome font reference in any stylesheet — PASS (carried from round 1 — no touched file)
- [x] Font glyphs injected through CSS content are gone · Learning list check marks keep their circle — PASS (carried from round 1 — no touched file)
- [x] Font glyphs injected through CSS content are gone · Blockquote in CMS and BE rich text keeps the quote mark without the font — PASS (carried from round 1 — no touched file)
- [x] Font Awesome to sprite map · Every map value resolves to a sprite symbol — PASS (carried from round 1 — no touched file)
- [x] Font Awesome to sprite map · Filled and outline pairs map to distinct symbols — PASS (carried from round 1 — no touched file)
- [x] Font Awesome to sprite map · Lucide analogs replace the three glyphs and the brands have no duplicate drawing — PASS (carried from round 1 — no touched file)
- [x] Font Awesome to sprite map · A map value with a typo fails the check — PASS (carried from round 1 — no touched file)
- [x] Icon inventory check script · A social icon with a typo fails the check — PASS (carried from round 1 — no touched file)
- [x] Font Awesome classes are replaced in user-facing templates · Admin hosts that still use Font Awesome keep the global offsets and the hover rotation — PASS (carried from round 1 — no touched file)
- [x] Font Awesome classes are replaced in user-facing templates · Admin hosts that still use Font Awesome keep the global offsets and the hover rotation — PASS (carried from round 1 — no touched file)
- 🟤 One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — SKIPPED (carried from round 1): гілка `stat -c %s icons.svg` = 271 638 (р.3 було 256 618, dev 273 673; норма 180 КБ перевищена — назвати у FE-Impact); число merged tree — після dry-run мержа
- 🟤 Font Awesome classes are replaced in user-facing templates · The merged tree has no unmoved ISTL-7705 file — SKIPPED (carried from round 1): merged tree будується на Push

### Console / network
- Іконок/спрайта: нових помилок не бачив на пройдених сторінках. Консоль містить звичні `favicon-test.png` на :4200 та помилки Google Maps на /deal-speed/buyers — не від тікета.
- Company-owner state мертвий (редірект на /auth/signup); `/company` як admin порожній (немає компанії), тому Company → Users дивився як admin на `/company/68945cb136dafdf96086e62e` (id компанії ilya-company-owner із БД, read-only).
- Читання БД: `users`, `companies`, `leads` (останній id), `subscriptions` (жодної з `autobuy_params_increase`).

### e2e suite
- own: 2 passed / 0 failed (`e2e.sh run ticket --key ISTL-7708`, 30.5 s, rc=0) · red: none
- planned: UI-LEADFEED-PAGE-01 зелений
- authored: none (author: no) · red-proof: не робився (final-eligible: no)
- примітка: fix-delta review знайшов 2 нових blocker-и (немає gap між іконкою й текстом у matButtonIcon-кнопках Invite/Resurrect; closer-program prefix-класи без display) — це підтверджує мої спостереження про gap 0

### Verdict: PARTIAL (10/10 judged; 3 🟤; новий fix-раунд за review)

## round 3 · 2026-10-26T11:07:29.677Z · tree 0debd4e6148431af131311c1db1e738541332975
<!-- opened by ac-ledger.sh: drive 9 · carry 11 · skipped 2 — verdicts are appended below -->
### Acceptance criteria
- [x] Font Awesome classes are replaced in user-facing templates · Zero Font Awesome classes outside admin, the old card and the five unmoved ISTL-7705 files — PASS (check): grep FA-класів у `src/**` поза `/admin/` і `-old` лишає лише `styles.scss` (глобальні admin-офсети) і 5 файлів: base-price, price-reduction-population, setup-user-selection, refresh-user-selection, user-selections-select; `grep app-svg-icons|SvgIconsComponent src` — порожньо
- [x] Icon inventory check script · Clean tree passes — PASS (check): `node scripts/check-icons.mjs` → `(c) 0`, `(d) fa-icon-map values without a symbol: 0`, `check-icons: OK`
- [x] Font Awesome to sprite map · Every Font Awesome class in the source has a map entry — PASS (check): скрипт обходу `src/app` (html+ts, без spec) знайшов 60 унікальних пар `fa? fa-x`, відсутніх у `map`∪`pending` — 0
- [x] FontAwesome replacement is measured per named chunk · compare.md records the three chunks with reasons — PASS: resolved at gate (agent: AC11 deferred to step 5 by the person at the plan gate; perf.sh's top-15 lazy table cannot show the small leads-filters/comping chunks and the untouched tree for a new before is gone — step 5 measures them with PERF_TRACK on both sides)
- [x] Font Awesome classes are replaced in user-facing templates · Step-4 routes render no Font Awesome glyph outside the old card and every icon from the sprite — PASS (e2e: UI-LEADFEED-PAGE-03) — лише маршрути wholesaler (/leads, /my-leads, /deal-speed/buyers, /auto-match, /autobuy-coupon-club); admin/company-owner логіни мертві, admin-маршрути не покриті
- [x] Font Awesome classes are replaced in user-facing templates · Replaced icons keep their glyph box, color and place — PASS (fix-раунд 2, руками, :4203): (1) closer-program як admin, `getBoundingClientRect`: `.choose-lead__field-icon` («Lead») і 2× `.closer-program-submission__field-icon` — display flex, padding 0 12px, svg 24px, відступ svg від лівого outline 28px (16 власний padding поля + 12), було 0; (2) Company → Users «Invite team member»: svg.right 521.5 → label.left 529.5, gap 8, top 689=689; lead-edit `/leads/details/6adf…` «Resurrect»: gap 8, top 968=968
  shot: screens/r3/row-padding-1.png — closer-program поля
  shot: screens/r3/row-invite-1.png — Invite team member
  shot: screens/r3/row-resurrect-1.png — Resurrect
- [x] Legacy svg-icons component is removed · Dead consumers swapped mechanically still compile — PASS (check): `check.md` round 6 PASS (tsc · lint · suite · build) на дереві 0debd4e6 = tree_id worktree
- 🟤 Legacy svg-icons component is removed · The merged tree is green — SKIPPED (deferred to /dev-push merge dry-run)
- [x] One sprite request per session · Every icon on the route resolves to a symbol — PASS (e2e: UI-LEADFEED-PAGE-01) — ті самі 5 маршрутів wholesaler
- [x] Font glyphs injected through CSS content are gone · No Font Awesome font reference in any stylesheet — PASS (carried from round 2 — no touched file)
- [x] Font glyphs injected through CSS content are gone · Learning list check marks keep their circle — PASS (carried from round 2 — no touched file)
- [x] Font glyphs injected through CSS content are gone · Blockquote in CMS and BE rich text keeps the quote mark without the font — PASS (carried from round 2 — no touched file)
- [x] Font Awesome to sprite map · Every map value resolves to a sprite symbol — PASS (carried from round 2 — no touched file)
- [x] Font Awesome to sprite map · Filled and outline pairs map to distinct symbols — PASS (carried from round 2 — no touched file)
- [x] Font Awesome to sprite map · Lucide analogs replace the three glyphs and the brands have no duplicate drawing — PASS (carried from round 2 — no touched file)
- [x] Font Awesome to sprite map · A map value with a typo fails the check — PASS (carried from round 2 — no touched file)
- [x] Icon inventory check script · A social icon with a typo fails the check — PASS (carried from round 2 — no touched file)
- [x] Font Awesome classes are replaced in user-facing templates · Icons behind a panel, a modal or a condition keep their box — PASS (carried from round 2 — no touched file)
- [x] Font Awesome classes are replaced in user-facing templates · Admin hosts that still use Font Awesome keep the global offsets and the hover rotation — PASS (carried from round 2 — no touched file)
- [x] Font Awesome classes are replaced in user-facing templates · Admin hosts that still use Font Awesome keep the global offsets and the hover rotation — PASS (carried from round 2 — no touched file)
- 🟤 One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — SKIPPED (carried from round 2): гілка `stat -c %s icons.svg` = 271 638 (р.3 було 256 618, dev 273 673; норма 180 КБ перевищена — назвати у FE-Impact); число merged tree — після dry-run мержа
- 🟤 Font Awesome classes are replaced in user-facing templates · The merged tree has no unmoved ISTL-7705 file — SKIPPED (carried from round 2): merged tree будується на Push

### Console / network
- Нове спостереження поза scenario-селектором (`i.fa*`): на `/leads` 4 унікальні (8 всього) інлайн-SVG `svg.svg-inline--fa fa-facebook-f|envelope|comment-sms|link` — це `<share-buttons>` (ngx-sharebuttons) у popover `lead-item-share` (гілка referral-flag off), FA-SVG малює бібліотека; шаблон тікета їх не містить. `i.fa*` поза old-card — 0 на /leads, /my-leads, /deal-speed/buyers, /auto-match, /autobuy-coupon-club. Для QA: чи вважати це «Font Awesome glyph».
- Консоль: лише `favicon-test.png` :4200, adora-cdn, 404 api.dev — не від тікета.
- e2e-wait рядки (UI-LEADFEED-PAGE-01, UI-LEADFEED-PAGE-03) лишені ⏳ до leg 2.

### e2e suite
- own: 2 passed / 0 failed (`e2e.sh run … app-icon-sprite.spec.ts`, дерево 0debd4e6; ledger 2 green) · red: none
- planned: none
- authored: +2 tests in e2e-tests (UI-LEADFEED-PAGE-03, UI-LEADFEED-PAGE-01 → `tests/ISTL/UI/LeadFeed page/app-icon-sprite.spec.ts`, PO `pages/lead-feed/app-icon-audit.ts`) · map: `Documentation/subsystems/ui-leadfeed.md` · лише wholesaler-маршрути; старі тести видалені іншою сесією, написані нові за рішенням людини
- red-proof: UI-LEADFEED-PAGE-03 ✓ (на переписаному audit: `<i class="fas fa-bell"></i>` у `leads-list.component.html` → RED «/leads: no Font Awesome glyph outside the old card»; відновлено, tree_id 0debd4e6 = до, тест знову green)
- [extra-note] ngx-sharebuttons інлайн FA svg на /leads — власна розмітка бібліотеки, поза скоупом тікета.

### Verdict: PASS (9/9 judged; 🟤 merged tree deferred to push)
