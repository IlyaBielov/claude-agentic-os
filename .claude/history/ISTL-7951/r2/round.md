---
key: ISTL-7951
round: r2
title: Email validation during registration
origin: 2026-11-11T10:04:46+02:00
archived: 2026-11-11T13:35:40+02:00
branch: feature/ISTL-7951-replace-sms-activation-email-confirmation
pr: 1007
ships: 1
merged: 2026-11-11T11:35:05Z
dev_sha: 41061799a20d
capabilities: —
implement_rounds: 4
verify_runs: 4
verify_fails: 1
review_rounds: 4
gate_notes: 13
files: 13
---

# ISTL-7951 · r2 — Email validation during registration

Знімок `work/ISTL-7951/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Макет — Відкрию файл у Pencil
- retro gate: retro-1 · mixed (5 наші, 1 не наш) · уроки L-130, L-131, L-132
- plan gate: Перемикач — Нова панель «Email settings → Email validation»
- plan gate: Google — Робимо зараз (Google без email_verified проходить «Check your inbox»)
- plan gate: Старий код — Старий код працює (до 30 хв нова вкладка новий лист сама не шле)
- review gate: Обсяг — Текст помилки зараз: після рев'ю re-plan з вимогою 1 (зрозумілий текст + кнопка на початок signup замість «Email verification id is required») у той самий PR; вимога 2 (вкладка сама перевіряє підтвердження) чекає BE-ендпоінта
- review gate: Перепланувати → /dev-plan (PASS 11/11; нова вимога Danylo 11.11 — текст помилки — у цей PR)
- plan gate: Текст — Текст Danylo + Start again
- plan gate: AutoMatch — Так, і в AutoMatch (текст під формою, наступний клік — Check your inbox)
- plan gate: Спитати — Не зараз (гостьова покупка «Missing required fields»; /set-password і coupon-club без email-доказу)
- ship gate: Коміт зараз, push після доробки — c419bef62 (дерево 46534ca92 = check PASS), не запушено; самоперевірка вкладки (ендпоінт статусу на dev, Stanislav 11.11) — переплан перед push
- ship gate: Далі — Перепланувати → /dev-plan (самоперевірка вкладки)
- merge gate: Конфлікт — Розв'язати разом (signupEmail — версія гілки, решта dev)
