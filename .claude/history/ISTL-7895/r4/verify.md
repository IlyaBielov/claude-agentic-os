
## round 1 · 2026-11-04 · tree 7aad714586fd6e3f347a02b283d9100575d7cabf
Сервер :4207 піднятий (200). Збережений вхід admin (`localhost-4207/admin.json`) мертвий: `POST /api/auth/token?platform=web` → 401 (curl і браузер), застосунок чистить токен і редіректить на /auth. Хелпера `istl login` у середовищі нема (команда не знайдена), пароль адміна я не читаю, тож увійти як адмін не вийшло. Усі кейси потребують адміна.
- TC1 — BLOCKED (дані: токен admin відхилений BE (401), логін-хелпера нема)
- TC2 — BLOCKED (дані: той самий вхід адміна)
- TC3 — BLOCKED (дані: той самий вхід адміна)
- TC4 — BLOCKED (дані: той самий вхід адміна)
- TC5 — BLOCKED (дані: той самий вхід адміна; /auto-match недоступний без сесії)
- TC6 — BLOCKED (дані: той самий вхід адміна)
- TC7 — BLOCKED (дані: той самий вхід адміна)
### Вердикт: PASS (жодного FAILED (код); усе BLOCKED через дані — потрібен свіжий admin-логін: оновити `admin.json` через state-save)

## round 2 · 2026-11-04 · tree 7aad714586fd6e3f347a02b283d9100575d7cabf
Мок через page.route: GET /api/orders/id/:id (patch order.warm_transfer без checked_at/callr_number/from_number) і GET /api/v2/auto-connect/admin/warm-transfer/order/:id (на dev немає замовлення в стані до дзвінка).
- TC1 — PASS (mocked admin details 200): вкладка «Warm transfer», блок Admin показує «Callr +15550001111 · From +15550002222» — значення з admin details; в order цих полів не було. Запит GET …/admin/warm-transfer/order/:id → 200.
  shot: screens/r2/tc1.png
- TC2 — PASS (mocked order без трьох полів): Status/Settled/SMS/fee/total/paid_from/call-результат відображаються, «undefined» немає, checked_at ніде; консоль без помилок від фічі (лише сторонні: favicon :4200, Optibase, adora, order_notes 403).
  shot: screens/r2/tc1.png
- TC3 — PASS (mocked from_number: null): Callr видно, сегмент «From» не рендериться (як у v1), «null» немає.
  shot: screens/r2/tc3.png
- TC4 — PASS (mocked 404): «Callr —», решта даних на місці, один GET → 404, без тосту/модалки, без ретраїв.
  shot: screens/r2/tc4.png
- TC5 — PASS: /auto-match → картка → Settings, діалог «Admin settings»; 1280×720 і 1440×900: єдиний скрол-контейнер `.mat-mdc-dialog-surface` (844/648 і 844/810), вкладених нема; Save досяжна після прокрутки (610–654 при vh 720); × видно на старті (50–94). Запит при відкритті — лише GET як раніше. Примітка: × є частиною скрол-контенту і йде вгору при прокрутці.
  shot: screens/r2/tc5.png
- TC6 — PASS: 390×844 — один скрол (1585/760) у `.mat-mdc-dialog-surface`, діалог 42–802 у viewport 844 (≤90vh), Save досяжна (631–675).
  shot: screens/r2/tc6.png
- TC7 — PASS (mocked save, БД не писалась): custom_rate 1→7, Save → рівно один PATCH /api/subscriptions/6ae4a3f5e77949e1b63034c4 з тілом, що містить custom_rate: 7 та решту полів програми. Відповідь замокана `{}`, тож діалог лишився відкритим (закриття залежить від _id у відповіді); перевірка БД — BLOCKED (дані: запис у dev-БД заборонено).
  shot: screens/r2/tc7.png
### Вердикт: PASS

## round 3 · 2026-11-04 · tree 2310b1aafc4b1e02bca96dbdf2976b57ba2d5e4f
Вхід admin зі збереженого стану (токен є). Мок через page.route: GET /api/orders/id/:id (з реальної відповіді прибрано checked_at/callr_number/from_number з warm_transfer) і GET …/admin/warm-transfer/order/:id (200 / from_number null / 404) — на dev немає замовлення в стані до дзвінка. Замовлення 6ae72430c90db100f02a7e7a, MyCRM `?open_order=`.
- TC1 — PASS (mocked admin details): вкладка «Warm transfer», блок ADMIN: «Callr +15550001111 · From +15550002222»; з реальною відповіддю замовлення (там були свої callr/from +1210…/+1810…) показано саме значення admin details. GET …/admin/warm-transfer/order/:id → 200.
  shot: screens/r3/tc1.png
- TC2 — PASS (mocked order без трьох полів): Status Settled · Settled Nov 1 · SMS refused (sms_disabled), результат дзвінка/аналіз на місці; «undefined»/«null»/checked_at у тексті немає; консоль без помилок фічі (лише favicon :4200, Optibase, adora, order_notes 403).
  shot: screens/r3/tc2.png
- TC3 — PASS (mocked from_number null): «Callr +15550001111» без сегмента From, «null» нема.
  shot: screens/r3/tc3.png
- TC4 — PASS (mocked 404): «Callr —», решта даних на місці, один GET → 404, без тосту/модалки, без повторів.
  shot: screens/r3/tc4.png
- TC5 — PASS: «Admin settings» 1280×720 і 1440×900: єдиний скрол-контейнер `.automatch-admin-settings-dialog__content` (927/600, 927/762), `.mat-mdc-dialog-surface` не скролиться, вкладених нема; Save після прокрутки у viewport (610–654 / 781–825); × зафіксований (50–94 / 59–103) і не їде при прокрутці. Запит при відкритті — лише GET. Fix R1: картка ⓘ відкрита, діалог прокручений — картка перепозиціонується разом з ⓘ і лишається поруч (завжди перекриває/межує з вертикальним діапазоном ⓘ); через висоту 544px вона притиснута до меж viewport (push), тож не завжди рівно під ⓘ — відокремлення від ⓘ не бачив.
  shot: screens/r3/tc5.png, screens/r3/r1-after.png
- TC6 — PASS: 390×844 — один скрол (1680/712) у `__content`, діалог 42–802 у viewport 844, Save після прокрутки 631–675, × видно (56–100) і зафіксований.
  shot: screens/r3/tc6.png
- TC7 — PASS (mocked save, БД не писалась): custom_rate 1→7, Save → рівно один PATCH /api/subscriptions/6aea256f621d9647562fa9d3 з тілом (providers, tags, only_*, use_custom_price, custom_price, daily_budget, custom_rate: 7). БД — BLOCKED (дані: запис у dev-БД заборонено), відповідь замокана.
  shot: screens/r3/tc7.png
### Вердикт: PASS
