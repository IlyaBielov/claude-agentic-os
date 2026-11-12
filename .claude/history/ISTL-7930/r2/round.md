---
key: ISTL-7930
round: r2
title: [Support request] [MyCRM] Add lead type filter to orders table
origin: 2026-11-05T13:32:55+02:00
archived: 2026-11-05T14:19:56+02:00
branch: feature/ISTL-7930-add-lead-type-filter-orders
pr: 988
ships: 1
merged: 2026-11-05T12:17:41Z
dev_sha: c46c7344c4a2
capabilities: —
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 10
files: 12
---

# ISTL-7930 · r2 — [Support request] [MyCRM] Add lead type filter to orders table

Знімок `work/ISTL-7930/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Підсвітка — Синя іконка (сіра в спокої, синя без підкладки коли фільтр увімкнено)
- plan gate: Мокап — Лишити як на мокапі; нотатка: звичайний стан сірий (скриншот) → у спокої сіра без підкладки, активний — світло-синя підкладка як на мокапі (замінює відповідь research gate «Синя іконка»)
- plan gate: План — Затвердити; відповідь «Мокап» змінила активний стан → план і TC3 поправлено, гейт показано знову
- plan gate: Other — активний стан: світло-синя підкладка + синя крапка у верхньому правому куті (скриншот людини) → план і TC3 поправлено
- plan gate: Other — меню відкрите без вибору: сіра воронка на світло-синій підкладці, без крапки (скриншот людини) → план і TC2 поправлено
- implement gate: Other — чип «Lead type: …» перенести в рядок тулбара праворуч перед Customize Columns (скриншот людини) → план і TC3 доповнено, зроблено в цьому ж раунді
- review gate: Other — іконку на 1px меншою (12→11), скриншот людини; рев'ю зупинено, нове дерево
- review gate: Other — людина: все добре, можна заливати (рев'ю ще йде)
- review gate: Other — чип у кольорі активної іконки (світло-синій фон, синій текст), скриншот людини; рев'ю зупинено, нове дерево
- ship gate: Далі → /dev-merge
