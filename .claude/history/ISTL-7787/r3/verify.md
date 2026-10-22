## round 1 · 2026-10-21T13:28:15.292Z · tree 812554ee8799544d121ca62daa26a004e1942dc9
<!-- opened by ac-ledger.sh: drive 6 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Range sections with two-way inputs and slider · Очищене поле лишається порожнім на закритому краї — PASS (e2e: UI-LEADFEED-FILTER-07; перед тим by hand, :4208, wholesaler)): Years of ownership Min `10`+Tab → поле `10`, ручка 3; `fill('')`+Tab → Min `''`, placeholder `Min years`, ручка 0, Max `''`; клік у поле → `''`; `2` → `2`, `25` → `25`; Tab → `20`, ручка 5; Show results → запит/URL `lead_details[owned_years]=20-29;30-50;50+`, чіп `Years of ownership: 20 - 50+`
- [x] Range sections with two-way inputs and slider · Reset одразу після обрізаної межі — PASS (e2e: UI-LEADFEED-FILTER-09; перед тим by hand)): Owner occupied ✓ (Reset увімкнений), Min `-5`+Tab → поле `0`, фокус у Max; пауза 700 мс, клік Reset all filters → Min `''`, placeholder `Min years`, ручки 0 і 8, чіпів Years of ownership 0. Нюанс: клік Reset швидше за 200 мс (ECHO_WINDOW_MS) після Tab лишає `0` — програмний клік Playwright, не людський темп; сценарій це вікно не вимагає
- [x] Range sections with two-way inputs and slider · Reset all стирає поле діапазону — PASS (e2e: UI-LEADFEED-FILTER-07; перед тим by hand)): Min `10`+Tab → Reset увімкнений (ручка 3); клік Reset → Min `''`, placeholder `Min years`, ручка 0, чіпів 0, Reset знову disabled
- [x] Range sections with two-way inputs and slider · Клік у поле очищує показану межу — PASS (e2e: UI-LEADFEED-FILTER-09; перед тим by hand)): ручка Min ArrowRight → поле `2`/ручка 1, ArrowLeft → `0`/0; клік у поле → `''`; `2`,`25`; Tab → `20` (ручка 5; емісія 20-29;30-50;50+ підтверджена в рядку 1); Min `-5`+Tab → `0`, клік → `''`, blur без набору → `''`, ручка 0; повторно `0` + клік + Tab без набору → `''`; Year built Min `2024`+Tab → `2010`, клік у поле → `2010` лишається, blur `2010`. Нюанс: Reset був увімкнений (Owner occupied лишився від попереднього кроку), попередня умова «Reset disabled» не відтворена
- [x] Range sections with two-way inputs and slider · Max усередині останнього скінченного відра означає «без обмеження» (на реальному фіді) — PASS (e2e: UI-LEADFEED-FILTER-08; перед тим by hand, реальний фід)): Max `40` → поле `''`, права ручка 8, aria-valuetext `50+`, Show results disabled, URL без `lead_details[owned_years]`; Min `10`+Max `40` → URL `lead_details[owned_years]=10-14;15-19;20-29;30-50;50+`, чіп `Years of ownership: 10 - 50+`, Min `10`, Max `''`; Max `99` → `''`, ручка 8; Lot size Min `1`+Max `15` → URL `lot_size_range=1-2;2-5;5-10;10-20;20+`, чіп `Lot size: 1 - 20+`; Year built Min `1950`+Max `2005` → URL закінчується `2010-2025`, чіп `Year built: 1950 - 2010+`
- [x] Year built filter on the deployed backend · Рік набирається по одній цифрі і фільтр починається з 1900-1950 — PASS (e2e: UI-LEADFEED-FILTER-06)
### Console / network
- Leg 1 (:4208): лише dev-шум (ERR_CONNECTION_REFUSED localhost:4200/favicon-test.png, 404 /api/settings/slug/custom_html_banner_active, Optibase/vite-client, Amplitude); помилок фільтра немає; запити /leads/all з очікуваними `lead_details[...]` / `lot_size_range`, без 4xx/5xx на них.
- Логін: стан wholesaler з :4207 перенесено на :4208 (token 381 символ, /leads відкрився).
### e2e suite
- own: 6 passed / 0 failed (FILTER-04, -05, -06 з suite; -07, -08, -09 авторовані і пройшли першим запуском, 58 с)
- planned: UI-LEADFEED-FLOW-01/02 ✓, UI-HOMEPAGE-READ-01 ✓. UI-LEADFEED-FLOW-03/04/05 (checkout-payment-error.spec.ts) ✘ — не цього тікета (потрапили в запуск через розбиття шляху «LeadFeed page» по пробілу), не чіпав
- authored: +3 tests in e2e-tests (UI-LEADFEED-FILTER-07, -08, -09 → tests/ISTL/UI/LeadFeed page/year-built-filter.spec.ts) · PO pages/shared-sections/leads-list/filters-more.dialog.ts (ownedYearsRange, lotSizeRange, ownerOccupiedChip, resetAllWithHumanClick, RangeSection.typeInto) · map: Documentation/subsystems/ui-leadfeed.md (last_touched оновлено)
- -09: шлях Reset через Tab-first і утримання кнопки 250 мс (без waitForTimeout); шлях без Tab (-5 і одразу клік Reset) не закодовано і не перевірено — відомий блокер рев'ю
- не автоматизовано: нічого з рядків spec map
- red-proof: не робився (final-eligible: no)
### Verdict: PASS (6/6 criteria tested)

## round 2 · 2026-10-21T14:32:38.252Z · tree ec59fffac33a2aedcc9e73b66e53817448b00a98
<!-- opened by ac-ledger.sh: drive 6 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- ⏳ Range sections with two-way inputs and slider · Очищене поле лишається порожнім на закритому краї — not yet tested
- [ ] Range sections with two-way inputs and slider · Reset одразу після обрізаної межі — FAILED (частково): Owner occupied ✓, Min `-5` без Tab, одразу клік Reset all filters. Клік із утриманням ≥50 мс → Min `''`, placeholder `Min years`, ручка 0 (ОК, 3 прогони по 80 мс + 600 мс очікування). Клік без утримання / ≤30 мс (звичайний `click()` Playwright, також швидкий тап) → Min лишається `0`, ручка 0, при цьому Reset вже disabled (модель очищена, поле показує `0` — розсинхрон). Шлях Tab: `-5`+Tab → `0`, Reset (80 мс) → `''` ОК. Фікс перекрив 200 мс-вікно лише частково: поріг тепер ~30-50 мс між mousedown (blur) і click.
  repro: `/leads` → All filters → Owner Occupied → у Min Years of ownership `pressSequentially('-5')` → `getByTestId('filters-more-reset').click({delay: 0})` (те саме з delay 5/10/30) → через 600 мс `getByTestId('filters-range-years-of-ownership-min').inputValue()`
  expect: `''` (placeholder `Min years`); observed: `0`, Reset disabled
  swept: 2 range-секції з тим самим компонентом (Years of ownership, Lot size/Year built) — перевірено лише Years of ownership
- ⏳ Range sections with two-way inputs and slider · Reset all стирає поле діапазону — not yet tested
- ⏳ Range sections with two-way inputs and slider · Клік у поле очищує показану межу — not yet tested
- ⏳ Range sections with two-way inputs and slider · Max усередині останнього скінченного відра означає «без обмеження» (на реальному фіді) — not yet tested
- ⏳ Year built filter on the deployed backend · Рік набирається по одній цифрі і фільтр починається з 1900-1950 — not yet tested
### Console / network
- Leg 1 (:4208): лише dev-шум (404 api.dev.is2l.net, localhost:4200 refused); помилок фільтра немає.
- Попутно вручну (без вердикту, рядки чекають e2e): Min `10`+Tab → ручка 3, Reset → `''`/0; `-5`+Tab → `0`, клік у поле → `''`, blur → `''`; `25`+Tab → `20`, ручка 5; Max `40` → `''`, Show results disabled.
### e2e suite
- ticket run зупинено до завершення: раунд уже FAIL (рядок «Reset одразу після обрізаної межі»), код іде в fix round 3; ⏳-рядки драйвить наступний раунд.
### Verdict: FAIL (1 FAILED, 5 not driven)

## round 3 · 2026-10-21T14:54:25.413Z · tree 48ffba1a87da94fa0f76d0cea367b961c74ed380
<!-- opened by ac-ledger.sh: drive 6 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- ⏳ Range sections with two-way inputs and slider · Очищене поле лишається порожнім на закритому краї — not yet tested
- [ ] Range sections with two-way inputs and slider · Reset одразу після обрізаної межі — FAILED: шлях без Tab (Owner Occupied → Min `-5` → Reset `click({delay})` → 600 мс), Years of ownership, по 5 прогонів, свіжа сторінка кожен раз: delay 0 → 0/5 ок, delay 5 → 0/5, delay 10 → 0/5, delay 30 → 1/5, delay 80 → 5/5. У збоях Min `0`, placeholder `Min years`, ручка 0, чіпів 0 (Reset уже disabled — розсинхрон поля й моделі). Lot size delay 0 → Min `0` (placeholder `Min acres`) — збій; Year built delay 0 → 1/1 ок (`-5` там, ймовірно, не обрізається до тієї ж межі, не доказ). Шлях Tab: `-5`+Tab → `0`, Reset (80 мс) → `''` ок. Фікс MessageChannel не змінив поведінку порівняно з раундом 2.
  repro: `/leads` → All filters → Owner Occupied → у `filters-range-years-of-ownership-min` `pressSequentially('-5')` → `getByTestId('filters-more-reset').click({delay: 0})` → 600 мс → `inputValue()`; те саме для `lot-size`
  expect: `''`, placeholder `Min years`/`Min acres`; observed: `0`
  swept: 3 секції, 2 failing (Years of ownership, Lot size)
- ⏳ Range sections with two-way inputs and slider · Reset all стирає поле діапазону — not yet tested
- ⏳ Range sections with two-way inputs and slider · Клік у поле очищує показану межу — not yet tested
- ⏳ Range sections with two-way inputs and slider · Max усередині останнього скінченного відра означає «без обмеження» (на реальному фіді) — not yet tested
- ⏳ Year built filter on the deployed backend · Рік набирається по одній цифрі і фільтр починається з 1900-1950 — not yet tested
### Console / network
- Leg 1 (:4208): помилок фільтра немає, лише dev-шум.
### e2e suite
- ticket run зупинено до завершення: раунд FAIL, код іде в fix round 4.
### Verdict: FAIL (1/6 judged, 5 чекають e2e)

## round 4 · 2026-10-21T15:23:43.593Z · tree 914040e846842d76654e24b5e6cd08b0ac8efb0e
<!-- opened by ac-ledger.sh: drive 6 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- ⏳ Range sections with two-way inputs and slider · Очищене поле лишається порожнім на закритому краї — not yet tested
- [x] Range sections with two-way inputs and slider · Reset одразу після обрізаної межі — PASS (by hand; чекає e2e -09): без Tab (Owner Occupied → Min `-5` → Reset `click({delay})` → 600 мс) Years of ownership: delay 0 → 5/5, delay 10 → 5/5, delay 80 → 5/5; щоразу Min `''`, placeholder `Min years`, ручка 0, чіпів 0. Delay 0: Lot size `-5` → ок, Year built `1800` → ок, Year built `-5` → ок. Шлях Tab: `-5`+Tab → `0`, через 500 мс лишається `0`; Reset → `''` (раніше підтверджено).
- ⏳ Range sections with two-way inputs and slider · Reset all стирає поле діапазону — not yet tested
- ⏳ Range sections with two-way inputs and slider · Клік у поле очищує показану межу — not yet tested
- ⏳ Range sections with two-way inputs and slider · Max усередині останнього скінченного відра означає «без обмеження» (на реальному фіді) — not yet tested
- ⏳ Year built filter on the deployed backend · Рік набирається по одній цифрі і фільтр починається з 1900-1950 — not yet tested
### Console / network
- Сусідні шляхи без вердикту (вручну, Years of ownership, Min показує обрізане `0` після Tab): (c) клік у поле → `''`, blur → `''` ок. (a) перемикання Owner Occupied вимк/увімк → поле лишається `0`, ручка 0. (b) Show results (URL `?page=1&unholded=true&lead_details[occupied]=Owner Occupied`, без `owned_years`) → повторне відкриття модалки: Min `0`, placeholder `Min years`, ручка 0.
- Увага: у (a) і (b) поле показує `0`, хоча модель нічого не тримає (в URL/запиті немає owned_years). Це показана обрізана межа за задумом сценарію «Клік у поле очищує показану межу», але після Show results і повторного відкриття `0` лишається — розсинхрон поля й застосованого фільтра, на рішення каллера.
- Помилок фільтра в консолі немає.
### Verdict: PARTIAL (1/6 judged by hand, 5 чекають e2e)

## round 5 · 2026-10-21T15:38:55.915Z · tree 18c845ad048410b7ec6a6c2ce017d9043460dd5f
<!-- opened by ac-ledger.sh: drive 6 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Range sections with two-way inputs and slider · Очищене поле лишається порожнім на закритому краї — PASS (e2e: UI-LEADFEED-FILTER-07)
- [x] Range sections with two-way inputs and slider · Reset одразу після обрізаної межі — PASS (by hand; чекає e2e -09): без Tab, Years of ownership: delay 0 ×3 і delay 80 ×3 → щоразу Min `''`, placeholder `Min years`, ручка 0; Lot size delay 0 ×1 → `''`, `Min acres`, ручка 0.
- [x] Range sections with two-way inputs and slider · Reset all стирає поле діапазону — PASS (e2e: UI-LEADFEED-FILTER-07)
- [x] Range sections with two-way inputs and slider · Клік у поле очищує показану межу — PASS (e2e: UI-LEADFEED-FILTER-09)
- [x] Range sections with two-way inputs and slider · Max усередині останнього скінченного відра означає «без обмеження» (на реальному фіді) — PASS (e2e: UI-LEADFEED-FILTER-08)
- [x] Year built filter on the deployed backend · Рік набирається по одній цифрі і фільтр починається з 1900-1950 — PASS (e2e: UI-LEADFEED-FILTER-06)
### Console / network
- Сусідні шляхи (без вердикту, вручну; `-5`+Tab → `0`): Years of ownership і Lot size: після перемикання Owner Occupied вимк/увімк поле лишається `0` (поки модалка відкрита); Show results → повторне відкриття → Min `''`, placeholder `Min years`/`Min acres`, ручка 0 (раунд 4 (b) виправлено). З застосованим Owner Occupied: Clear all над списком → reopen → `''`; x чіпа Owner occupied → reopen → `''` (обидві секції).
- Контроль: реальне значення лишається: Min `10`+Tab → Show results → reopen → Min `10`, ручка 3; завантаження URL `lead_details[owned_years]=10-14;15-19;20-29;30-50;50+` → відкриття → Min `10`, ручка 3.
- Помилок фільтра в консолі не бачив.
### e2e suite
- own: 5 passed / 0 failed (FILTER-04, -06, -07, -08, -09; FILTER-05 — червоний у повному прогоні, зелений при окремому перезапуску, див. нижче)
- planned: FLOW-01/02, FLOW-05, HOMEPAGE-READ-01 ✓. FLOW-04 (gateway HTML, aborted) ✓
- UI-LEADFEED-FILTER-05: FLAKE, не регресія. Червоний у повному прогоні (`2000-2010;2010-2025` замість `2010-2025` — на 1 ArrowRight менше з 7, ручка Min на 6). Окремий повторний прогін — зелений (29.8 с); вручну 2 цикли (Max ArrowLeft×7 → Show results → свіжий /leads → модалка: Min h=0, Max h=8, поля порожні → Min ArrowRight×7) → щоразу запит `lead_details[year]=2010-2025`. Нічого не лишається від попереднього застосування. Імовірна причина — натискання клавіші до того, як модалка встигла ініціалізуватися під навантаженням (suite йшла паралельно з ручним прогоном). Test-код не чіпав.
- known-red: UI-LEADFEED-FLOW-03 — env/stale-awaiting-heal — checkout-payment-error.spec.ts, платіжний сценарій, не цього тікета (червоний і в раунді 1)
- known-red: UI-LEADFEED-FLOW-04 ×3 (checkout-payment-error.spec.ts) — env/stale-awaiting-heal — те саме, потрапили через розбиття шляху «LeadFeed page»
- authored: 0 (кожен рядок уже має тест)
- red-proof: UI-LEADFEED-FILTER-07 ✓ (закоментовано `this.store.clearDraftFilters()` у filters-more.component.ts → `Reset all should empty the Min field`, Expected "" Received "10"; відновлено, tree_id до і після = 18c845ad048410b7ec6a6c2ce017d9043460dd5f). Примітка: перша спроба — закоментований `clearShownBounds()` у Reset — FILTER-07 НЕ зловив (цей шлях покриває лише ручна перевірка та FILTER-09 не в разі Tab-first); тест червоніє лише на скиданні реального значення
### Verdict: PASS (6/6 criteria tested)
