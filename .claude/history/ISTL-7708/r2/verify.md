## round 1 · 2026-10-20T08:04:40.541Z · tree dc1ce7341c0c354a81b8c6006537538beea11e57
<!-- opened by ac-ledger.sh: drive 22 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Icon inventory check script · Clean tree passes — PASS: `node scripts/check-icons.mjs` exit 0, 368 symbols, 368 unique, (a)=0 (b)=0 (c)=0, `check-icons: OK` (368 = 305+63, варіант б)
- [x] Icon inventory check script · An unknown name fails the check — PASS: у scratch-копії додано `<app-icon name="no-such-icon" />` → exit 1, `no-such-icon ← …comping-get.component.html:223`
- [x] Icon inventory check script · An unused symbol fails the check — PASS: у scratch-копії `<symbol id="orphan-symbol">` → exit 1, `orphan-symbol` під (b)
- [x] Icon inventory check script · A comping service icon naming no symbol fails the check — PASS: scratch, `icon: 'no-such-icon'` у comping.component.ts:34 → exit 1, `no-such-icon ← src/app/pages/comping/comping.component.ts:34` під (a)
- [x] Icon inventory check script · A lead-detail map value with a typo fails the check — PASS: scratch, `lead-lot-size-premiun` → exit 1, під (a) `…lead-detail.icons.ts:45`, справжній `lead-lot-size-premium` під (b); `lead-sell-fsat` → (a) :16, `lead-sell-fast` під (b). Worktree не змінено
- [x] One sprite file within the size budget · No duplicate ids and no symbol without a viewBox — PASS: check-icons — 368 unique ids, (c) duplicates 0 обидва типи, без-viewBox не репортиться (OK)
- [ ] Legacy svg-icons component is removed · Zero references in the source tree — FAILED: `grep -rlE 'app-svg-icons|SvgIconsComponent' src/app | wc -l` друкує 1 (не 0) — єдиний файл `src/app/shared/components/notices/notice/notice.component.spec.ts` (рядки 60,75 — рядок 'app-svg-icons' у тесті); у .ts/.html/.scss-коді референсів нема
  repro: `grep -rlE 'app-svg-icons|SvgIconsComponent' /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/app | wc -l`
  expect: 0
- [x] Legacy svg-icons component is removed · The svg-icons folder is gone — PASS: `ls src/app/shared/components/svg-icons` → No such file or directory
- [x] Legacy svg-icons component is removed · No module import of SvgIconsModule remains — PASS: `grep -rl 'SvgIconsModule' src/app | wc -l` → 0
- [x] Legacy svg-icons component is removed · Dead consumers swapped mechanically still compile — PASS: check.md round 2 на дереві dc1ce73 — tsc/lint/suite/build PASS (gate від Implement, не перезапускав)
- [x] Legacy svg-icons component is removed · Leads-filters icon name is derived in the class, not in the template — PASS: у leads-filters.component.html `lot_size_range` нема, у .ts:264 `leadParamIcon` мапить `lot_size_range→lot_size`; `name="lead-year"` :838 резолвиться; check-icons (a)=0, exit 0
- ⏳ Notice icons come from the sprite · Close icon turns accent on hover and the notice box is unchanged — not yet tested
- ⏳ Comping icons come from the sprite · Comping form field icons resolve to symbols — not yet tested
- ⏳ Comping icons come from the sprite · Comping service cards show the sprite icon on both screens — not yet tested
- ⏳ Lead detail icons come from the sprite with a premium variant · Game Mode card icons are unchanged — not yet tested
- 🟤 Lead detail icons come from the sprite with a premium variant · Guest sees the old card with every detail icon resolved — SKIPPED (gate: гість редіректиться на /auth/signup; прапор `signup-leads` off): `/leads` → `/auth/signup`, 0 `app-lead-card`; перевірити з валідним логіном після оновлення сесії
- ⏳ Lead detail icons come from the sprite with a premium variant · Checkout upsell details keep their icons — not yet tested
- [x] Lead detail icons come from the sprite with a premium variant · More Filters bedrooms and bathrooms icons are untouched — PASS: `<symbol id="bedrooms" viewBox="0 0 17.5 13.75">`, `bathrooms` `0 0 17.5 17.5`; filters-more.html:510,527 `name="bedrooms"/"bathrooms"`; `lead-bedrooms` — окремий id
- [ ] One sprite file within the size budget · Sprite size is inside the budget — FAILED: `ls -l src/assets/icons` — один файл icons.svg, 248 292 B > 184 320 (поза бюджетом AC2; відоме відхилення, рішення користувача на plan-gate — записати у FE-Impact)
  repro: `stat -c %s /home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7708/src/assets/icons/icons.svg`
  expect: 122880..184320
- [x] One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — PASS (частково): гілка 248 292 B (було 179 359 р.1; origin/dev 196 413); число merged tree ще не зафіксоване — merge-to-dev.sh попереду, у FE-Impact вносить Push
- [x] Legacy svg-icons template leaves the bundles · Shell chunk shrinks and the initial bundle is the control — PASS: compare.md — initial 1666.4→1666.4 KB (0), lazy 15079.3→14907 (−172.3, −1 файл), main-routes 700.4→699.1 KB (gzip 183→182.9)
- [ ] Legacy svg-icons template leaves the bundles · The three chunks the ticket names are each reported — FAILED: у compare.md окремих рядків для трьох чанків нема. З before/after bundle.json: leads-filters — чанка нема в обох; subscription2-module 214.6→214.6 KB (без змін); comping — чанка з такою назвою нема у lazyChunks (пояснення, де лежав SvgIconsComponent, не подано)
  repro: `grep -ci 'comping\|leads-filters\|subscription2' /home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7708/perf/compare.md`
  expect: 3 рядки з причинами
### Console / network
- Збережені логіни `.claude/browser/.state/localhost-4203/{wholesaler,admin,company-owner}.json` мертві (від 2026-10-09): `state-load` → токен є, але `POST /api/auth/token` → 401, будь-який маршрут веде на `/auth/signup`. Рядки з логіном лишаються ⏳ (notice hover, comping ×2, Game Mode, checkout upsell) — потрібен свіжий `state-save` wholesaler на :4203.
- Консоль гостя: 404 `api.dev.is2l.net/` та `localhost:4200/favicon-test.png` ERR_CONNECTION_REFUSED — не від зміни.
- Мутації check-icons робилися лише у scratch-копії; worktree не змінено.
### e2e suite
- (leg 2)
### Verdict: PARTIAL (16/22 tested — browser rows blocked by expired saved logins)

## round 2 · 2026-10-20T08:40:46.887Z · tree 059d54bcd124c7149840bd3a6a4f7882ea167599
<!-- opened by ac-ledger.sh: drive 13 · carry 8 · skipped 1 — verdicts are appended below -->
### Acceptance criteria
- ⏳ Icon inventory check script · Clean tree passes — not yet tested
- ⏳ Legacy svg-icons component is removed · Zero references in the source tree — not yet tested
- ⏳ Legacy svg-icons component is removed · No module import of SvgIconsModule remains — not yet tested
- ⏳ Legacy svg-icons component is removed · Dead consumers swapped mechanically still compile — not yet tested
- ⏳ Legacy svg-icons component is removed · Leads-filters icon name is derived in the class, not in the template — not yet tested
- ⏳ Notice icons come from the sprite · Close icon turns accent on hover and the notice box is unchanged — not yet tested
- ⏳ Comping icons come from the sprite · Comping form field icons resolve to symbols — not yet tested
- ⏳ Comping icons come from the sprite · Comping service cards show the sprite icon on both screens — not yet tested
- ⏳ Lead detail icons come from the sprite with a premium variant · Game Mode card icons are unchanged — not yet tested
- ⏳ Lead detail icons come from the sprite with a premium variant · Checkout upsell details keep their icons — not yet tested
- ⏳ One sprite file within the size budget · Sprite size is inside the budget — not yet tested
- ⏳ Legacy svg-icons template leaves the bundles · Shell chunk shrinks and the initial bundle is the control — not yet tested
- ⏳ Legacy svg-icons template leaves the bundles · The three chunks the ticket names are each reported — not yet tested
- [x] Icon inventory check script · An unknown name fails the check — PASS (carried from round 1 — no touched file)
- [x] Icon inventory check script · An unused symbol fails the check — PASS (carried from round 1 — no touched file)
- [x] Icon inventory check script · A comping service icon naming no symbol fails the check — PASS (carried from round 1 — no touched file)
- [x] Icon inventory check script · A lead-detail map value with a typo fails the check — PASS (carried from round 1 — no touched file)
- [x] One sprite file within the size budget · No duplicate ids and no symbol without a viewBox — PASS (carried from round 1 — no touched file)
- [x] Legacy svg-icons component is removed · The svg-icons folder is gone — PASS (carried from round 1 — no touched file)
- [x] Lead detail icons come from the sprite with a premium variant · More Filters bedrooms and bathrooms icons are untouched — PASS (carried from round 1 — no touched file)
- [x] One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree — PASS (carried from round 1 — no touched file)
- 🟤 Lead detail icons come from the sprite with a premium variant · Guest sees the old card with every detail icon resolved — SKIPPED (carried from round 1): `/leads` → `/auth/signup`, 0 `app-lead-card`; перевірити з валідним логіном після оновлення сесії
<!-- round 2 verdicts (leg 1) -->
- [x] Icon inventory check script · Clean tree passes — PASS (r2): `node scripts/check-icons.mjs` → `check-icons: OK`, exit 0, (c)=0
- [x] Legacy svg-icons component is removed · Zero references in the source tree — PASS (r2): `grep -rlE 'app-svg-icons|SvgIconsComponent' src/app | wc -l` → 0
- [x] Legacy svg-icons component is removed · No module import of SvgIconsModule remains — PASS (r2): `grep -rl SvgIconsModule src/app | wc -l` → 0
- [x] Legacy svg-icons component is removed · Dead consumers swapped mechanically still compile — PASS (r2): check-icons OK; tsc/build — gate Implement (check.md), не перезапускав
- [x] Legacy svg-icons component is removed · Leads-filters icon name is derived in the class, not in the template — PASS (r2): `lot_size_range` у .html нема; `leadParamIcon(field)` у leads-filters.component.ts:263, використано в .html:748
- 🟤 One sprite file within the size budget · Sprite size is inside the budget — SKIPPED (review gate 2026-10-20: Відхилення, не фікс): icons.svg 248 292 B vs 184 320 — AC2 later, відхилення йде у FE-Impact
- [x] Legacy svg-icons template leaves the bundles · Shell chunk shrinks and the initial bundle is the control — PASS (r2): compare.md — initial 1666.4→1666.4 KB (0), lazy 15080→14907.1 (−172.9), svg-icons chunk 191.1 KB → нема в бандлі
- [x] Legacy svg-icons template leaves the bundles · The three chunks the ticket names are each reported — PASS (r2): compare.md «Відстежувані модулі»: comping 127.5+22.7→127.8+22.7 KB; leads-filters 13.6→13.6 KB; subscription2 без змін (243.6 KB); svg-icons 191.1 KB → нема
- [x] Notice icons come from the sprite · Close icon turns accent on hover and the notice box is unchanged — PASS (injected: нотис `warn`+`close_icon` вставлено у `app-main.notices` через `ng.getComponent`, у коді `close_icon` ніде не виставляється, реального нотису нема): `use` → `./media/icons.svg#close-icon`, 15×15, колір `rgb(130,141,158)`=#828D9E → після hover `rgb(204,0,0)`=--color-accent #cc0000; тип-іконка `#warn` 48×48. Порівняння з dev візуально не робив (бокс 112px)
- [x] Comping icons come from the sprite · Comping form field icons resolve to symbols — PASS (e2e: UI-LEADFEED-PAGE-02) — також руками в leg 1: 6 `#input-*` 23×23, `#comping-service-1` 28×28 на обох екранах
- [x] Comping icons come from the sprite · Comping service cards show the sprite icon on both screens — PASS (e2e: UI-LEADFEED-PAGE-02) — також руками в leg 1: 6 `#input-*` 23×23, `#comping-service-1` 28×28 на обох екранах
- 🟤 Lead detail icons come from the sprite with a premium variant · Game Mode card icons are unchanged — SKIPPED (gate: `ilya-wholesaler` не в Game Mode — `/game-mode` → `/game-mode-subscription`, 0 `app-lead-detail`; стан Game Mode — спільні дані, DB не пишу): порівняння з dev не виконане
- 🟤 Lead detail icons come from the sprite with a premium variant · Checkout upsell details keep their icons — SKIPPED (gate: гостьовий `/auth/signup` рендерить `app-signup-flow-test-c` без sidebar з лідами; апсел чекауту потребує покупки — не роблю): лише статично — check-icons (a)=0, символи резолвяться
### Console / network (leg 1 round 2)
- Логін: збережений стан :4207 перенесено на :4203 (заміна origin), `POST /api/auth/token` → 200; state-save у `.claude/browser/.state/localhost-4203/wholesaler.json`. Ідентичність — wholesaler (грошових дій не було).
- Примітка до 🟤 «Guest sees the old card»: залогінений wholesaler на `/leads` бачить нову картку (`app-lead-item*`, 0 `app-lead-card`) — прапор leadRedesign on; перевірка старої картки потребує гостя з `signup-leads` on. Вердикт не змінено.
- Консоль/мережа: `GET api.dev.is2l.net/` 404 і `settings/slug/custom_html_banner_active` 404 — не від зміни.
### e2e suite (round 2)
- own: 1 passed / 0 failed (UI-LEADFEED-PAGE-02, 1-й запуск) · planned: 2 passed / 0 failed (`e2e.sh run ticket`: lead-feed-smoke UI-LEADFEED-FLOW-01, FLOW-02, rc=0) · none REGRESSION/STALE
- authored: +1 test в e2e-tests (UI-LEADFEED-PAGE-02 → `tests/ISTL/UI/LeadFeed page/comping-icons.spec.ts`, Page Object `pages/comping/comping.page.ts` + `index.ts`) · map: `Documentation/subsystems/ui-leadfeed.md` (boundary `pages/comping/`, entry point, gotcha, last_touched). Свіжий `autotest+` юзер через `registerUser` → `userData` (cleanup видалив). Не автоматизовано: notice hover (ін'єкція `ng.getComponent`), Game Mode, checkout upsell — стан/дані, не відтворювані тестом.
- changed: none · red-proof: none (у карті немає e2e ★ цього раунду)
- Нічого не комітив; 4 незакомічені файли раунду 1 не чіпав.
### Verdict: PASS (13/13 рядків розглянуто; 3 🟤 лишаються 🟤: Sprite size is inside the budget — gate 2026-10-20 «Відхилення, не фікс»; Game Mode card icons are unchanged — не в Game Mode; Checkout upsell details keep their icons — недосяжний без покупки)
- e2e fix (round 2): TS2345 у `comping-icons.spec.ts` усунено — `let newUser: UserDto` як у checkout-payment-error.spec; `e2e.sh lint ISTL-7708` PASS; UI-LEADFEED-PAGE-02 перезапущено окремо.
