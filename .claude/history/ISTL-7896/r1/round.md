---
key: ISTL-7896
round: r1
title: Warm-transfer settings for AutoMatch
origin: 2026-10-31T18:46:04+02:00
archived: 2026-11-06T10:36:13+02:00
branch: feature/ISTL-7896-warm-transfer-settings-automatch
pr: 989
ships: 1
merged: 2026-11-05T14:46:52Z
dev_sha: ef529d722474
capabilities: —
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 9
files: 12
---

# ISTL-7896 · r1 — Warm-transfer settings for AutoMatch

Знімок `work/ISTL-7896/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Гілка — У гілці ISTL-7895 (фікси QA FAIL 7896 комітами в feature/ISTL-7895-warm-transfer-v1-ai-calls; worktree 7896 не створюється)
- research gate: Обсяг — Спершу спитати Oleksii (Artem: лише підказка; Oleksii: публічне налаштування, покупець побачить надбавку як загальну ціну — копі покупця в warm-transfer.copy.ts під стару модель)
- plan gate: Ціна 0 — Прибрати рядки про 0
- plan gate: Реліз — Мержити на дев треба
- plan gate: Опис — Коментар у Jira на push
- ship gate: Коментар — Не додавати (опис тікета лишається зі старою моделлю)
- ship gate: Далі → /dev-merge
- merge gate: Версія — 18.28.0 як у main (--take-feature package.json)
- merge gate: Поки що зупинитися · PR у main відкрито на слово Іллі, не мержити (хотфікс на прод разом із BE Oleksii)
