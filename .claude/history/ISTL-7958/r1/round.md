---
key: ISTL-7958
round: r1
title: [ACTIVATION] [HOT FEATURE] A/B test new header on the affiliate signup page
origin: 2026-11-05T14:48:20+02:00
archived: 2026-11-09T11:09:34+02:00
branch: feature/ISTL-7958-b-test-new-header-affiliate
pr: 991
ships: 2
merged: 2026-11-05T16:30:30Z
dev_sha: a23cf31f3212
capabilities: —
implement_rounds: 10
verify_runs: 7
verify_fails: 1
review_rounds: 7
gate_notes: 29
files: 12
---

# ISTL-7958 · r1 — [ACTIVATION] [HOT FEATURE] A/B test new header on the affiliate signup page

Знімок `work/ISTL-7958/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Сторінки — Вирішить план (README архівів + маршрути афіліатів, варіант на плані)
- research gate: Спліт 50/50 — GrowthBook, варіант закріплений за відвідувачем
- research gate: Атрибуція — подія аналітики, BE не чіпаємо
- research gate: Бонус $100 — на прод не раніше ISTL-7957, у dev можна
- plan gate: Варіант B — Спитати Natalia (без привітання); до відповіді B з aff-page-c
- plan gate: Код RJ — Спитати Natalia
- plan gate: Other — Natalia відповіла: A = aff-page, B = aff-page-c; RJ.zip оновлює стандартну сторінку (не окремий афіліат RJ Bates)
- implement gate: Переплан — RJ.zip замінює стандартний банер з фото RJ (поза тестом і коли тест вимкнений); A/B для афіліатів без своєї сторінки; без кодів RJ
- implement gate: Переплан — RJ.zip лише для TITANIUM (поза A/B, замість його hero з конструктора); стандартний банер як є
- plan gate: Other — підтверджено: TITANIUM підміняється кодом (не через конструктор), налаштування конструктора лишаються, але не показуються
- implement gate: Other — людина 05.11: працювати самостійно до кінця (implement → review → push питає як завжди)
- review gate: Other — людина 05.11: плеєр «Watch quick overview» не як у макеті — у нас Wistia-popover на всю ширину, без затемнення хедера, тонкий X; у макеті власна модалка
- review gate: Other — людина 05.11: під фото RJ у нас відступ до низу хедера, у макеті фото стоїть упритул
- review gate: Other — людина 05.11: тимчасовий мок варіанта через query-параметр, поки Pavlo не створив прапорець
- review gate: Виправити → /dev-implement
- review gate: Other — людина 05.11 (скрін мобільного A): червоне світіння розтягнуте смугою на всю висоту; має бути кругле біля візуалу, як на десктопі — третій раунд за словом людини
- review gate: Виправити ще раз → /dev-implement
- review gate: Other — людина 05.11: чому у вікні лідів A нема анімації (у zip feed.js: chrome вікна, search-hint, count-up, підміна картки, кроки з галочками, друк AI-summary; у B — geo.js/стос сповіщень)
- review gate: Переплан — анімації A (feed.js) і B (geo.js + скрипт сторінки) з макетів, ключ affiliate-headers, розмір світіння на 768–980px
- review gate: Other — людина 05.11: прибрати стрибок блоку при завантаженні (зарезервувати висоту для кожної сторінки)
- review gate: Other — людина 05.11: мок ?ab=a|b більше не потрібен (експеримент Pavlo живий) — прибрати
- review gate: Виправити ще раз → /dev-implement
- review gate: Виправити ще раз → /dev-implement
- merge gate: Other — людина 05.11: CI PR #991 червоний — aff-watch-overview spec «should return focus to the trigger button after Escape» (той самий збій, що в злитому дереві)
- merge gate: Виправити → /dev-implement
- merge gate: Other — людина 05.11: перевірити, що нічого не падає, і робити push і мерж (згода на push + мерж після зеленої перевірки)
- ship gate: Рев'ю → /dev-review (правка фокусу після рев'ю)
- merge gate: Далі — Поки що зупинитися · NEXT: після деплою dev віддати QA; повернення → /dev-retro ISTL-7958 --return; прийнято → /dev-close ISTL-7958
- merge gate: FE-Impact — додано посилання dev у How to verify, залито в Jira
