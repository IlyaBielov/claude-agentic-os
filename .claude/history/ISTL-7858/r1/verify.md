## round 1 · 2026-10-23T08:58:01.923Z · tree 080433c0bc3adfe84d4d74bfbe66bb60c982868b
<!-- opened by ac-ledger.sh: drive 5 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [ ] Locked lead price for a custom-price program · Браузер, заблоковане поле для програми з кастомною ціною — FAILED: (mocked GET/PATCH з `use_custom_price:true, custom_price:100` на власній програмі 6adb21dabaed561f842bc4be) поле `100`, `disabled`, title «Lead price» без «min.», hint «Your lead price is a custom rate set by our team, so it can't be changed here. Contact us if you have questions.», Setup Summary «$100» — усе ок; АЛЕ іконка замка (`i.fas.fa-lock.ams-input__lock`, 14x14 у DOM) візуально НЕ малюється: self-hosted subset `src/assets/fontawesome/webfonts/fa-solid-900.woff2` (6.7 KB, ISTL-7127) не має гліфа `\f023` (поруч `fa-user`/`fa-check` малюються, `fa-lock` порожній)
  repro: `playwright-cli -s=ISTL-7858 goto <url>/auto-match/<id-програми-з-кастомною-ціною>?step=budget&edit=true` → `screenshot` поля Lead price; у DOM `.ams-input__lock` є, на скріні праворуч у полі порожньо; тест: у консолі сторінки додати `<i class="fas fa-lock">` поруч із `<i class="fas fa-user">` — замок не видно
  expect: сірий замок праворуч у полі (мокап). swept: 1 місце (`fa-lock` використовується лише в `auto-match-subscription-input.component.html:21`), 1 failing. fix: додати glyph lock у subset або взяти SVG/Material-іконку
  note: адмін-токен (`admin.json`) дає 401 від BE, тож кастомну ціну виставлено мокою (route.fetch + підміна полів у GET/PATCH), не реальним адмін-PATCH
  e2e: UI-AUTOMATCH-READ-01 зелений (замок перевіряється за `.ams-input__lock`, не за гліфом, тож НЕ ловить дефект шрифта) — рядок лишається FAILED за ручною перевіркою гліфа
- [ ] Locked lead price for a custom-price program · Вигляд за мокапом — FAILED: порівняно з `attachments/34242_image-20261022-070040.png` @ 1440x900: розкладка збігається (hint двома рядками під title, сіре поле «$ 100», Priority «Low» на одній лінії, висота 44px як у редагованого), але замка праворуч у полі НЕМАЄ (мокап його має) — див. рядок вище
  repro: як у рядку вище; expect: видимий замок
- [x] Priority next to the locked price · Браузер, Low поруч із заблокованими $100 — PASS (e2e: UI-AUTOMATCH-READ-02); вручну (mocked): aria-label «Priority level: low», тултіп без «Raise your lead price…»
- [x] Locked price does not block the setup · Браузер, зміна бюджету, вихідні, Continue, запуск, картка $100 — PASS (e2e: UI-AUTOMATCH-FLOW-02): реальний адмін-PATCH на власній програмі тесту; PATCH-і до Continue без final_lead_price/custom_price/use_custom_price, launch PATCH без custom-ключів, картка «$100», GET: custom_price 100, use_custom_price true, budget 1500, weekend true (раніше вручну: частково на моку)
- [x] Admin change of the custom price shows on the next open · Браузер, після зміни і зняття адміном — PASS (e2e: UI-AUTOMATCH-UPDATE-06): 100→120 заблоковано, після use_custom_price:false поле редаговане, «(min. $», без замка і «custom rate»
### Console / network
- Консоль: лише `ERR_CONNECTION_REFUSED localhost:4200/favicon-test.png` і 404 на `api.dev.is2l.net/` — не від зміни. Мережа: PATCH-і підписок 200.
- Адмін-сесія `admin.json` (15 жовт) → 401 на dev API; тому AC4 і частина AC3 — на моку. Для leg 2 потрібен робочий адмін-логін (e2e-набір логіниться сам).
- Фікстура: власна програма wholesaler-а 6adb21dabaed561f842bc4be («AutoMatch #8», AL/Autauga), створена через POST /api/subscriptions; запущена один раз, потім призупинена; видалити може лише адмін. Чужі програми не чіпались.
### e2e suite
- own: 4 passed / 0 failed (UI-AUTOMATCH-READ-01, READ-02, FLOW-02, UPDATE-06; повторний прогін після виправлення lint: final_lead_price у responses.ts лишено `number`, `e2e.sh lint` PASS)
- planned: 1 passed / 0 failed (UI-AUTOMATCH-FLOW-01) · none red
- admin-PATCH на власній програмі тесту спрацював (реальний, без page.route); fallback не потрібен
- FLOW-02: перший прогін був червоним (weekend=false у GET): тест тиснув тогл до завершення budget-PATCH — пізня відповідь перезаписала тогл; тест тепер чекає budget-PATCH. Це гонка в тесті; якщо людина так само швидко клацає, FE теж так поводиться (не перевірялось)
- authored: +4 tests in e2e-tests (UI-AUTOMATCH-READ-01/02, FLOW-02, UPDATE-06 → tests/ISTL/UI/Auto-Match/ISTL-7858.pending.spec.ts) · map: Documentation/subsystems/ui-auto-match.md · також змінено pages/auto-match/auto-match.page.ts, utils/…/subscriptions/requests.ts + responses.ts (нові поля)
- changed: none
- red-proof: не робилось (final-eligible: no)
### Verdict: FAIL (2 FAILED — lock glyph; 3 PASS)

## round 2 · 2026-10-23T09:21:51.340Z · tree 93763e1b0c320dd2c5c62cff1c7de319d31617d8
<!-- opened by ac-ledger.sh: drive 2 · carry 3 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Locked lead price for a custom-price program · Браузер, заблоковане поле для програми з кастомною ціною — PASS (e2e: UI-AUTOMATCH-READ-01); вручну (mocked): lock = `<app-icon lucide lock>` без `fa-` класу, видимий пікселями
- [x] Locked lead price for a custom-price program · Вигляд за мокапом — PASS: (mocked custom_price=100 на власній програмі 6adb21da…, адмін-логін досі мертвий) @1920x1080 замок видно пікселями праворуч усередині сірого поля «$ 100» (14x14, x=720 у полі 551–751), hint двома рядками, Priority «Low» на одній лінії, висота 44px. Нотатка: у мокапі замок бурштиновий/залитий, у нас сірий контурний lucide — стиль іконки відрізняється, позиція й розмір збігаються; сценарій колір не вимагає
- [x] Priority next to the locked price · Браузер, Low поруч із заблокованими $100 — PASS (carried from round 1 — no touched file)
- [x] Locked price does not block the setup · Браузер, зміна бюджету, вихідні, Continue, запуск, картка $100 — PASS (carried from round 1 — no touched file)
- [x] Admin change of the custom price shows on the next open · Браузер, після зміни і зняття адміном — PASS (carried from round 1 — no touched file)
### Console / network
- clean (нового немає); адмін-логін saved-state досі мертвий, e2e-набір логіниться сам
### e2e suite
- own: 4 passed / 0 failed (READ-01, READ-02, FLOW-02, UPDATE-06) · planned: UI-AUTOMATCH-FLOW-01 passed
- FLOW-02 у прогоні ticket був червоним один раз (Summary лишився «$900 / Leads/month 9» — бюджет 1500 не дійшов до Summary за 10 с); DIAGNOSIS: flake/гонка (раунд змінив лише іконку замка; той самий тест 2x зелений поспіль без змін, потім ще 2x після зміни). Тест посилено: перед тоглом чекає «$1500» у Summary. Справжню FE-гонку (пізня відповідь PATCH перетирає стор) не виключено, але не відтворено
- changed: none (лише наш власний тест FLOW-02 посилено)
- red-proof: UI-AUTOMATCH-READ-01 ✓ (`[locked]="isLeadPriceLocked()"` → `[locked]="false"` у price-budget.component.html:34: тест RED на `toBeVisible` замка; відновлено, tree_id до/після 93763e1b0c32… збігається, тест знову зелений)
### Verdict: PASS
