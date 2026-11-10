---
key: ISTL-7951
round: r1
title: Email validation during registration
origin: 2026-11-09T12:56:53+02:00
archived: 2026-11-09T16:38:49+02:00
branch: feature/ISTL-7951-replace-sms-activation-email-confirmation
pr: 999
ships: 1
merged: 2026-11-09T14:38:12Z
dev_sha: c86c86887e57
capabilities: —
implement_rounds: 7
verify_runs: 8
verify_fails: 4
review_rounds: 8
gate_notes: 13
files: 13
---

# ISTL-7951 · r1 — Email validation during registration

Знімок `work/ISTL-7951/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Вимикач — Так, у цей тікет (AC 18–20: пропуск кроку + тумблер в адмінці)
- plan gate: Крок — Обговорити: спитати Sergey (опис «після телефону» vs макет «одразу після email»); до відповіді — дефолт плану, після телефону
- plan gate: Сокет — Спитати Stanislav
- implement gate: Перепланування — Дати добудувати: після implement короткий re-plan порядку кроків (Sergey), gate, доробка; рев'ю — після доробки
- review gate: Перевірити ще раз
- ship gate: Перечитати тікет → /dev-research
- research gate: SMS — Спитати Stanislav (sms_verification разом з email_verification_id?)
- plan gate: SMS — Чекати Stanislav (блок Profile → Account не повертаємо до відповіді)
- review gate: Рев'ю — Поки що зупинитися
- review gate: Перевірити ще раз — повний раунд усіх 25 сценаріїв у новій сесії, потім push
- review gate: Нова сесія
- review gate: SMS гостя — Так, як у реєстрації (гостьова покупка: SMS-код лише при phone_validation_active=true; коментар Stanislav 09.11, BE checkGuestSmsVerification)
- review gate: Оновити план → /dev-plan (SMS гостя за phone_validation_active + R1 fix-list round 4)
