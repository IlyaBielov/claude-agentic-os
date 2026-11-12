research started: 2026-11-05T10:34:13+02:00
note: research settled — деплой BE на dev: Timonin, Slack DM 04.11; ліди без типу/Raw лише під All: Timonin, Jira 03.11; /count·/kanban і прихована колонка — рішення реалізації (Plan); мокап — скріншоти + AC
research done (no gate): 2026-11-05T10:35:58+02:00 · agents:3 · captions:2
plan started: 2026-11-05T10:38:36+02:00
plan done: 2026-11-05T10:44:49+02:00 · agents:2 · lane M
note: plan gate: Телефон — Окрема кнопка (кнопка «Lead type» над картками на <768px)
note: plan gate: Дошка — Скинути на All
note: plan gate: План — Затвердити; відповідь «Окрема кнопка» додала поведінку → план і QA-кейси доповнено (TC16, TC17), гейт показано знову
plan gate: approved 2026-11-05T11:06:04+02:00
implement started: 2026-11-05T11:06:09+02:00
implement done (clean): 2026-11-05T11:16:05+02:00 · agents:2
note: implement — 8 files · check PASS · notes: мобільна кнопка в toolbar-right лише <768px; istlEmpty без фільтра лишає наявний leadsNotFound; unit-spec лише для lead-type-filter, сторінку покривають QA-кейси
review started: 2026-11-05T11:16:12+02:00
note: review gate: Пам'ять — Зупинити сайт ISTL-7952
review done (FAIL, 17/17 cases): 2026-11-05T11:25:54+02:00 · agents:2
review gate: auto-fix 2026-11-05T11:25:54+02:00 — 1 item
implement started: 2026-11-05T11:26:01+02:00
note: implement gate: Other — дизайн фільтра як на макеті (#1): воронка в світло-синьому квадраті, заголовок меню, галочка й підсвічений рядок вибраного
implement done (clean): 2026-11-05T11:33:17+02:00 · agents:3
note: implement — 3 files · check PASS · notes: R1 — кнопка за isCardMode таблиці; дизайн фільтра за макетом (на прохання людини): квадрат воронки, панель меню в src/theme/stl-material-menu.scss, галочка на вибраному
review started: 2026-11-05T11:33:24+02:00
review done (FAIL, 16/17 cases): 2026-11-05T11:40:29+02:00 · agents:2
review gate: auto-fix 2026-11-05T11:40:29+02:00 — 1 item
implement started: 2026-11-05T11:40:36+02:00
implement done (clean): 2026-11-05T11:43:45+02:00 · agents:0
note: implement — 1 file · check PASS · notes: іконка лійки filter-funnel з icons.svg замість lucide filter (повзунки)
review started: 2026-11-05T11:43:52+02:00
review done (PASS, 17/17 cases): 2026-11-05T11:46:01+02:00 · agents:2
review gate: approved 2026-11-05T11:46:01+02:00 · auto — PASS
ship started: 2026-11-05T11:46:09+02:00
ship gate: approved 2026-11-05T11:56:54+02:00
ship done: 2026-11-05T11:57:21+02:00 · agents:0 · PR #987
report-back done: 2026-11-05T11:57:56+02:00 · agents:0
report-back gate: approved 2026-11-05T12:02:05+02:00
note: ship gate: Далі → /dev-merge
merge started: 2026-11-05T12:05:56+02:00
note: merge gate: Конфлікт — Розв'язати так (dev + LeadTypeFilter/Chip у my-leads.module.ts)
merge gate: approved 2026-11-05T12:22:09+02:00
merge done: 2026-11-05T10:25:09Z · agents:0 · PR #987 → dev 1ac17d06a74f
note: merge gate: Далі — Закрити → /dev-close
