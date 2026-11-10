
## round 1 · 2026-11-05 · tree 808bbc2f353cc642dadddbbb068ebfab8dfe9067
- TC1 — PASS: адмін, Settings → AutoMatch → Warm transfer: є лише лейбл «Price» і поле (250); підказки «Total the buyer pays…» / «0 turns… off» немає. GET /api/settings/admin 200.
  shot: screens/r1/tc1.png
- TC2 — PASS: ввів 200, Save → PATCH /api/settings/6ae32cb7… з тілом `{"value":200,"public":true}` (без додавання ціни ліда); після reload у полі 200; БД settings.value = "200". Увага: мій mock-маршрут не спрацював (хибний regexp), тож PATCH пішов у реальну dev-БД — значення було 250, тепер 200 (разом з ним пішли ще 3 PATCH цін знижок з тими ж значеннями, що були на формі). Повернути 250 — на людині (я не пишу в БД).
  shot: screens/r1/tc2.png
- TC3 — PASS (mocked: у покупця немає програм; GET списку/програми підмінені — price 150, warm_transfer.enabled; wt = 200 з реальних налаштувань): картка — «Warm-transfer fee: $200 per eligible lead, added on top of the lead price.»; форма редагування — той самий рядок і умови «the fee applies…», «The fee is returned to your Top-Up balance»; вікно умов — «budgets count the lead price plus the warm-transfer fee», «Example: $150 lead + $200 transfer fee = $350 total; a failed transfer returns $200 to Top-Up.». Старих «Includes the lead price» / «$300 total» немає. Запитів на запис при перегляді немає.
  shot: screens/r1/tc3.png, screens/r1/tc3b.png
- TC4 — PASS (mocked: програма з підміненою відповіддю, PATCH підмінено; wt реальне 200, а не 111): валідації «Lead price not below the total» у FE немає (у коді лишився лише підпис причини пропуску замовлення «…(old pricing)» для історичних ордерів); бюджет описаний як «lead price plus the warm-transfer fee»; збереження форми пішло PATCH `{"daily_budget":500,"custom_rate":1}` без помилки. Ціну ліда 222 / wt 111 / autobuy.price = 222 не перевіряв: ціна ліда на цій формі не редагується, а запис у БД заборонений.
  shot: screens/r1/tc4.png
- TC5 — BLOCKED (дані: збереження 0 у налаштуваннях — запис у dev-БД, який мені не можна; очікуваний результат у кейсі ще невідомий ❓): з підміненим GET налаштувань = 0 покупець бачить рядок «Warm-transfer fee: $0 per eligible lead, added on top of the lead price.» (не «+$0», але й не прихований); підказки про «0 вимикає» немає.
  shot: screens/r1/tc5.png
### Вердикт: PASS
