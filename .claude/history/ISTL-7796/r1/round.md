---
key: ISTL-7796
round: r1
title: Clean up dead parameters in saved lead filters and stop saving new ones
origin: 2026-11-03T10:15:44+02:00
archived: 2026-11-04T09:50:58+02:00
branch: feature/ISTL-7796-clean-up-dead-parameters-saved
pr: 982
ships: 1
merged: 2026-11-04T07:50:05Z
dev_sha: e34253438993
capabilities: —
implement_rounds: 3
verify_runs: 2
verify_fails: 1
review_rounds: 2
gate_notes: 11
files: 11
---

# ISTL-7796 · r1 — Clean up dead parameters in saved lead filters and stop saving new ones

Знімок `work/ISTL-7796/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: 2-story — спитати Sergey з варіантами, повідомлення показати перед відправкою
- research gate: Мобільний — скоуп лише веб; поставити Євгенія і написати йому, що на телефоні теж треба подивитись
- research gate: Yevhen — коментар у Jira з @-згадкою (comment 37691), мобільний клієнт перевіряє він
- research gate: Sergey — Відредагувати (чекаю правки тексту)
- research gate: Sergey — повідомлення не надіслано (людина перейшла до /dev-plan); 2-story лишається відкритим питанням плану
- plan gate: 2-story — Надіслати Sergey (DM надіслано)
- plan gate: URL-сміття — Лише збереження
- plan gate: План — Поки що зупинитися
- plan gate: BE 2-story — Напишу сам: вписати BE-запит у FE-Impact, передати на бекенд після завершення
- review gate: Рев'ю — Я перелогіню WARP
- research gate: Гілка — Підтягнути main (ISTL-7907 видалив hidden-lead-filter-values.ts), перенести приховування 2-story
