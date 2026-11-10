---
key: ISTL-7895
round: r3
title: Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer
origin: 2026-10-31T18:50:41+02:00
archived: 2026-11-01T15:27:14+02:00
branch: feature/ISTL-7895-warm-transfer-v1-ai-calls
pr: 978
ships: 2
merged: 2026-11-01T13:24:02Z
dev_sha: cca3893781f4
capabilities: —
implement_rounds: 6
verify_runs: 6
verify_fails: 3
review_rounds: 6
gate_notes: 31
files: 12
---

# ISTL-7895 · r3 — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

Знімок `work/ISTL-7895/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Далі — /dev-plan без /dev-retro --return (4 повернення відкриті)
- plan gate: Вікно — Мерж разом із BE (FE готуємо зараз; /dev-merge лише після мержу BE-правки вікна дзвінків у продажі, BE needs № 1)
- plan gate: Нова сесія
- implement gate: Спек застарів — оновити (utils.spec callingHoursLine, card spec warmTransferCallingHours)
- implement gate: Повторити
- review gate: Відомий червоний — UI-AUTOMATCH-FILTER-01 (seed: нема orders warm_transfer=needs_review на stl-dev)
- review gate: Тест AC23 — Прийняти ручну перевірку («Вікно дзвінків на картці покупця без контролю»: автотест потребує запису в stl-dev)
- review gate: Виправити
- ship gate: Тільки коміт, без push — FE 44f577242 + 546c6ae65, e2e ff98c82; e2e не пушити
- ship gate: Other — глобальні години дзвінків у /settings не потрібні, години беруться з AutoConnect покупця (відхід від ISTL-7896 :162 / D5)
- ship gate: Вікно — Прибрати, PM погоджено (глобальні години з /settings прибрати, години = AutoConnect покупця)
- ship gate: Адмін — Справжні години (BE): адмінський маршрут на години AutoConnect покупця, до того рядок у діалозі прихований; мерж чекає на BE
- ship gate: Other — виправлення: прибрати глобальні години погодив Сергій, не PM
- review gate: Збій годин — Залишити (catchError → of(null) → «not set yet», floor-guard auto-match-list.component.ts:85)
- review gate: Other — «Звідки Profile → AutoConnect?»: сторінка /profile/autoconnect є (Control Center → AutoConnect, меню «My Profile»), але за GrowthBook auto-connect default=false (1 rule) — без прапора guard редиректить на /profile/account
- review gate: Підказка — Лише з прапорцем (GrowthBook auto-connect on → «Change them in My Profile → AutoConnect.»; off → без підказки)
- review gate: Виправити
- review gate: Other — «Роби вже коміт і пуш» (7 рядків verify round 4 недогнані — агент e2e впав; людина приймає раунд без них)
- ship gate: Докази — комітити без нового прогону (людина: причину в коміт не писати)
- report-back gate: Без годин — Те, що робить бекенд (без prefs: 8:00 AM – 9:00 PM у таймзоні профілю щодня, AutoConnect default; без таймзони — any time; buyerHours, warm-transfer-window.util.ts origin/dev)
- report-back gate: FE-Impact — Завантажити в Jira (після раунду виправлень; документ оновити під нове копі, BE-5 зняти)
- ship gate: Спершу виправити
- ship gate: Other — «Роби вже мерж задачі» (людина хоче мерж зараз; раунд 4 «8–21 як BE» відкритий, рішення «мерж разом із BE» від 31.10)
- merge gate: FE-Impact — FE-Impact → /dev-push (завантажити як є)
- merge gate: Конфлікт — Обидва боки (order-edit.component.ts: linkedSignal currentOrder + isBuyerLead з ISTL-7905)
- merge gate: PR тестів — Поки що не відкривати
- merge gate: Далі — Поки що зупинитися (відкладено: раунд 4 «8–21 як BE», e2e-гілка не запушена, dev-smoke не запускався)
- research gate: AC 22/23 — Сам напишу Artem; у FE-Impact записати: години дзвінків = AutoConnect покупця (Sergey 01.11), AC 22/23 ISTL-7896 про глобальне вікно застарілі
- research gate: Поза вікном — Так, follow-up (skipped / outside_calling_window без повідомлення покупцю прийнятно для v1; повідомлення — окремий тікет)
- retro gate: retro-2 · mixed (R1 not-ours, R2–R4 ours/Plan; R1 R3 R4 закрито в dev, R2 відкрите) · уроки L-122
- plan gate: Години — У r3, як бекенд (покупець без AutoConnect prefs: адмін і покупець бачать 8:00 AM – 9:00 PM у таймзоні профілю щодня, default; без таймзони — як BE: any time) → переплан, гейт ще раз
