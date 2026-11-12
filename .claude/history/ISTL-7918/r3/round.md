---
key: ISTL-7918
round: r3
title: Add new pagination to istl-table pages and the lead feed
origin: 2026-11-11T15:03:20+02:00
archived: 2026-11-11T19:49:14+02:00
branch: feature/ISTL-7918-add-new-pagination-istl-table
pr: 1009
ships: 2
merged: 2026-11-11T17:47:59Z
dev_sha: d7cce721db86
capabilities: —
implement_rounds: 3
verify_runs: 3
verify_fails: 1
review_rounds: 3
gate_notes: 12
files: 14
---

# ISTL-7918 · r3 — Add new pagination to istl-table pages and the lead feed

Знімок `work/ISTL-7918/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: скоуп раунду — лише 9 функціональних дефектів QA; 11 візуальних лишаються як є
- retro gate: retro-2 · mixed · уроки L-133
- plan gate: Lead type — F7 правимо в коміті мержу в dev (/dev-merge), перевірка на dev
- plan gate: Відступ — лишити «меню + пілюля + 8px» (відхід від тікета, як був)
- plan gate: Бекенд — власнику search-service не писати, обхід у FE
- research gate: Візуальні — справжні 7 (V1 V5 V6 V7 V8 V9 V10) у PR #1009 до мержу
- research gate: Ширина слотів — як у макеті (V3/V4: номер 36, «…» 28, 4-значна 58) — «100% як в дизайні» для цих слотів
- research gate: Планшет — лишити 12px (V11 навмисне, пояснити Артему)
- research gate: Телефон — повернути пагінацію, що виїжджає при скролі на місце нижнього меню (відхід від тікета Dmytro 28.10 і дефекту 3 Artem 11.11; погодити з ними; дефект 2 чинити інакше)
- plan gate: Artem — смугу на телефоні повертаємо; Artem НЕ писати, усе (дефект 3 як погоджено Dmytro в PR #980, відступ меню+пілюля+8px, V11 12px) записати у FE-Impact
- plan gate: Тризначні — 36, квадрат
- implement gate: Далі — Почекати ISTL-7939 (у важкій фазі), рев'ю пізніше
