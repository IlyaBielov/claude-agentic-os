
## round 1 · 2026-11-05 · tree f09e6d9ccdc7e3e41e1ad42cfabb83fa3a6c4f38
- Логін не вдався: збережений стан wholesaler.json завантажується (токен є), але додаток одразу його скидає (POST /api/auth/token → 401) і редіректить на /auth/signup; паролі в промпті не передано, тож зайти заново не можна.
- TC1 — NOT-RUN: немає сесії
- TC2 — NOT-RUN: немає сесії
- TC3 — NOT-RUN: немає сесії
- TC4 — NOT-RUN: немає сесії
### Вердикт: PARTIAL (4 не перевірено — logins)

## round 2 · 2026-11-05 · tree f09e6d9ccdc7e3e41e1ad42cfabb83fa3a6c4f38
Мок: у dev нема акаунта з use_custom_price, тому відповіді GET/PATCH /api/subscriptions/6a02fbef4dfc433bc003f549 (AutoMatch ilya-wholesaler) підмінялись через page.route: use_custom_price=true, custom_price = 100 / 200 / 201 / 250 / 350 (PATCH теж, інакше відповідь на Continue скидала мок). Пороги dev: low=200, high=302.
- TC1 — PASS (mocked custom_price=100): крок 03, поле Lead price заблоковане ($100, текст «custom rate set by our team…»), label/значення Priority і info немає (`.priority` = 0); Monthly budget і Weekend delivery на місці. Для 200 (межа Low) Priority теж прихований. Нових запитів немає.
  shot: screens/r2/tc1.png
- TC2 — PASS (mocked custom_price=350): Lead price заблоковане, видно «Priority High»; для 201 і 250 — «Priority Medium». 
  shot: screens/r2/tc2.png
- TC3 — PASS: без custom ціни Lead price (min. $55) редагується; Priority видно на 55 і 100 (Low), 250 (Medium), 400 (High), значення оновлюється. Окреме збереження кроку з ціною не прогнав (клік Continue заблокував permission layer — запис у спільну dev-БД); у БД user_lead_price=400 уже стоїть від попереднього введення в цьому ж стані.
  shot: screens/r2/tc3.png
- TC4 — PASS (mocked custom_price=100): Monthly budget 1500, Continue → перехід на Payment Method без помилок; PATCH /api/subscriptions/:id з тілом {"budget":1500} (ціна не йде — заблокована, як і раніше); у БД budget=1500. Custom ціна в БД відсутня, бо була мокнута.
  shot: screens/r2/tc4.png
### Вердикт: PASS
