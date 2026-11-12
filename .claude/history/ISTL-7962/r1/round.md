---
key: ISTL-7962
round: r1
title: Include Game Mode for free for Coupon Club and active AutoMatch members
origin: 2026-11-10T10:35:55+02:00
archived: 2026-11-11T11:24:45+02:00
branch: feature/ISTL-7962-include-game-mode-free-coupon
pr: 1005
ships: 1
merged: 2026-11-11T09:20:55Z
dev_sha: e32bff6bf083
capabilities: —
implement_rounds: 1
verify_runs: 1
verify_fails: 0
review_rounds: 1
gate_notes: 6
files: 14
---

# ISTL-7962 · r1 — Include Game Mode for free for Coupon Club and active AutoMatch members

Знімок `work/ISTL-7962/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: вхід для included (user-service enter пускає лише платних) — людина: бекенд ще не зроблено; поки думаємо, що треба на FE
- research gate: нотатка замість CTA — спитати автора (Sergey Maystrenko), спершу показати повідомлення
- research gate: Нотатка — повідомлення Sergey: людина надішле сама
- plan gate: Other — чекаємо, поки бекенд буде готовий (вхід у user-service, create); план не затверджено
- research gate: скасування платної підписки для included — сторінка підписки лишається тим, хто має активну платну підписку або тріал; ховаємо лише тим, у кого доступ тільки безкоштовний
- plan gate: Оновлення — Після перезавантаження: користувача після зміни членства не перечитуємо (без C4), кнопка з'являється чи зникає після перезавантаження або наступного входу
