run start: 2026-10-31T18:46:04+02:00
research started: 2026-10-31T18:46:04+02:00
note: research settled — вікно дзвінків глобальне (ticket Update 26 Oct (2)); ISTL-7897 — BE-продаж, AC 22/23 лишаються тут; "locked" телефон — BE, Oleksii (Artem у Slack 31.10); у кінці — Jira-коментар для Oleksii
research done: 2026-10-31T18:48:21+02:00 · agents:3 · captions:6
note: research gate: Гілка — У гілці ISTL-7895 (фікси QA FAIL 7896 комітами в feature/ISTL-7895-warm-transfer-v1-ai-calls; worktree 7896 не створюється)
research gate: approved 2026-10-31T18:49:08+02:00
note: робота йде як ISTL-7895 (код у гілці 7895) · NEXT: /dev-plan ISTL-7895
run start: 2026-11-02T09:38:18+02:00
research started: 2026-11-02T09:38:18+02:00
research done: 2026-11-02T09:40:22+02:00 · agents:1
note: research done (DELTA, ретест 01.11 — 54/58 PASS, 3 FAIL лише AC 22/23/D5 — розбіжність AC із домовленістю 01.11, коду FE нуль); гейт дослідження не відповіли, worktree не створено · NEXT: /dev-research ISTL-7896
research started: 2026-11-05T16:01:38+02:00
note: research settled — код FE warm transfer у origin/main (warm-transfer.copy.ts, гілка 7895, реліз 18.28.0); нова гілка від origin/main правильна
research done: 2026-11-05T16:03:32+02:00 · agents:4 · captions:1
note: research gate: Обсяг — Спершу спитати Oleksii (Artem: лише підказка; Oleksii: публічне налаштування, покупець побачить надбавку як загальну ціну — копі покупця в warm-transfer.copy.ts під стару модель)
note: wait: Oleksii since 2026-11-05T16:14:03+02:00 · NEXT: відповідь Oleksii → /dev-research ISTL-7896 з нею як контекстом
note: research settled — Oleksii 05.11 16:15: ціна warm transfer = надбавка поверх ліда (150+200=350); FE: підказка + копі покупця під нову модель
research gate: approved 2026-11-05T16:16:38+02:00
plan started: 2026-11-05T16:16:45+02:00
plan done: 2026-11-05T16:21:00+02:00 · agents:2 · lane M
note: plan settled — модель «надбавка» і обсяг (підказка + копі покупця) прийняті людиною на research-гейті 05.11 після відповіді Oleksii 16:15
note: plan gate: Ціна 0 — Прибрати рядки про 0
note: plan gate: Реліз — Мержити на дев треба
note: plan gate: Опис — Коментар у Jira на push
plan gate: approved 2026-11-05T16:23:02+02:00
implement started: 2026-11-05T16:23:09+02:00
implement done (clean): 2026-11-05T16:29:05+02:00 · agents:2
note: implement — 6 files · check PASS · notes: priceOff/priceHint прибрано, 0 = звичайна надбавка $0, lead_price_not_below_total лейбл «(old pricing)»
review started: 2026-11-05T16:29:16+02:00
review done (PASS, 4/5 cases): 2026-11-05T16:35:47+02:00 · agents:2
review gate: approved 2026-11-05T16:35:47+02:00 · auto — PASS — 0 blocking, 4 PASS, TC5 BLOCKED (дані)
ship started: 2026-11-05T16:35:57+02:00
ship gate: approved 2026-11-05T16:37:38+02:00
ship done: 2026-11-05T16:38:02+02:00 · agents:0 · PR #989
report-back done: 2026-11-05T16:38:44+02:00 · agents:0
report-back gate: approved 2026-11-05T16:40:03+02:00
note: ship gate: Коментар — Не додавати (опис тікета лишається зі старою моделлю)
note: ship gate: Далі → /dev-merge
merge started: 2026-11-05T16:40:38+02:00
note: merge gate: Версія — 18.28.0 як у main (--take-feature package.json)
merge gate: approved 2026-11-05T16:46:37+02:00
merge done: 2026-11-05T14:46:52Z · agents:0 · PR #989 → dev ef529d722474
note: merge gate: Поки що зупинитися · PR у main відкрито на слово Іллі, не мержити (хотфікс на прод разом із BE Oleksii)
note: влито в dev (PR #989), PR у main #990 відкрито — НЕ мержити до релізу BE Oleksii (надбавка); serve зупинено · NEXT: після мержу #990 → /dev-close ISTL-7896; повернення QA → /dev-retro ISTL-7896 --return
note: відкат з dev 06.11 — коміт 0169d9412 скасовує вливання ef529d722 (PR #989), версія лишилась 18.28.0; PR #990 у main закрито
note: фікс відкочено з dev 06.11 (0169d9412), PR #990 закрито · NEXT: якщо фікс повертається — скасувати відкат 0169d9412 у dev, інакше /dev-close ISTL-7896
