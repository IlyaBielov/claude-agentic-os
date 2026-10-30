## round 1 · 2026-10-28T14:35:38.354Z · tree fc0ffce5aef76883fd5776fad2522834bc5d8a36
<!-- opened by ac-ledger.sh: drive 2 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Priority next to the locked price · Браузер, Low поруч із заблокованими $100 — PASS (mocked GET+PATCH програми 6adb21dabaed561f842bc4be: use_custom_price=true, custom_price=100; PATCH повністю підмінений, на сервер не йшов): крок 03 — поле ціни заблоковане зі значенням 100(disabled), `[role=status]` з aria-label «Priority level: low» видимий, текст «Priority / Low»; `i, app-icon, [aria-describedby]` усередині app-auto-match-subscription-priority = 0; після hover кожного з 7 нащадків + самого status `getByRole('tooltip')` = 0 і `[role=tooltip]/mat-tooltip` = 0.
  shot: screens/r1/row1-1.png — крок 03 з заблокованою ціною 100 і Priority Low без іконки «?»
  clip: screens/r1/row1.webm — Continue×2 до кроку 03 → Priority Low, hover по нащадках без tooltip
- [x] Priority next to the locked price · Браузер, звичайний користувач без іконки «?» біля Priority — PASS: програма 6adb21dabaed561f842bc4be без custom price (use_custom_price=false, ціна 55 редагована), крок 03: заголовок «Lead price (min. $55)», `[role=status]` «Priority level: low» видимий; `i, app-icon, [aria-describedby]` = 0; hover по status і всіх нащадках — `getByRole('tooltip')` = 0. PATCH підмінений відповіддю GET, на сервер не йшов.
  shot: screens/r1/row2-1.png — крок 03 зі звичайною ціною, Priority без «?»
  clip: screens/r1/row2.webm — Continue×2 до кроку 03 → Priority Low, hover без tooltip

### Console / network
- Під час розвідки два натискання Continue на кроці 1-2 без мока надіслали один реальний PATCH /api/subscriptions/6adb21dabaed561f842bc4be на dev (автозбереження застосунку); далі PATCH мокався повністю. Консольні помилки: лише favicon-test.png на :4200 та 404 api root — не стосуються фічі.
- Row 2 перевірено на програмі без custom price замість нового візарда (шлях той самий — крок 03).

### Verdict: PASS (2/2 judged · 0 FAILED · 0 🟤 · 0 carried)
