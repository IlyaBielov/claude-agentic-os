
## round 1 · 2026-11-06 · tree c46c13d8702f00551c5e3c95cfb62db19fa0b51a
- TC1 — PASS: /settings → Registration: тоггл «Send registration reminder email» стоїть OFF, поле delay (1) і bonus (100) на місці; у БД slug registrations_email_enabled був відсутній, помилок на сторінці нема
  shot: screens/r1/tc1.png
- TC2 — PASS: тоггл ON, Save → POST /api/settings {"slug":"registrations_email_enabled","value":true} (окремо PATCH трьох інших налаштувань сторінки — існуюча поведінка Save); після reload тоггл ON; у БД створено Set value "true"
  shot: screens/r1/tc2.png
- TC3 — PASS (лише FE-частина): тоггл OFF, Save → PATCH /api/settings/<id> {"value":false}; після reload OFF; у БД value "false". Частину про крон і date_send_email не перевіряв: тригер крону без згоди людини
  shot: screens/r1/tc3.png
- TC4 — BLOCKED (дані: потрібна нова незавершена реєстрація = запис у БД dev і синк GHL/Zoho; запис заборонений)
- TC5 — PASS: змінено лише тоггл, один запит збереження; delay (1) і bonus (100) у БД без змін. У тілі запиту delay/bonus нема, бо їх не змінювали (форма шле лише змінене)
- TC6 — BLOCKED (середовище: тригер крону без згоди людини)
- Наприкінці registrations_email_enabled = false на dev (вимкнено через UI, підтверджено в БД).
### Вердикт: PASS
