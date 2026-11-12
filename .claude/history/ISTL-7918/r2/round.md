---
key: ISTL-7918
round: r2
title: Add new pagination to istl-table pages and the lead feed
origin: 2026-10-28T15:03:15+02:00
archived: 2026-11-05T18:20:28+02:00
branch: feature/ISTL-7918-add-new-pagination-istl-table
pr: 980
ships: 2
merged: 2026-11-05T16:19:02Z
dev_sha: 4d3e7c8ce927
capabilities: —
implement_rounds: 11
verify_runs: 11
verify_fails: 8
review_rounds: 11
gate_notes: 50
files: 15
---

# ISTL-7918 · r2 — Add new pagination to istl-table pages and the lead feed

Знімок `work/ISTL-7918/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: PR: один PR у dev, три коміти (компонент → 48 таблиць → стрічка)
- plan gate: e2e Users: без durable-тестів для Admin → Users і MyCRM, лише ручний прогін у Review
- plan gate: Телефон: на /leads відступ = меню + пілюля + 8px
- plan gate: Доступність: axe через Lighthouse руками в Review, без нової залежності в e2e
- implement gate: Повторити → /dev-implement
- implement gate: Повторити → /dev-implement
- implement gate: Other — workflow скасовано людиною; «Треба знову почати» → перезапуск (AC1 першим)
- implement gate: Повторити → /dev-implement
- review gate: Типи any — Прибрати → fix item
- review gate: Виправити
- research gate: Other — Я не розумію про що це. Зроби скріншоти з описов і дай детальніший текст
- research gate: Per page — Ні, як у тікеті (page size 24, без Per page)
- research gate: Кнопки — З текстом («‹ Previous» / «Next ›», 120×36, як K2KGZ; відступ від тікета і i375jR)
- review gate: Головна — Відомий червоний (UI-HOMEPAGE-READ-01)
- review gate: Виправити
- implement gate: Other — «пагінація на всю ширину завжди» (від краю сайдбару до правого краю viewport, замість ширини колонки стрічки з design.md Placement)
- implement gate: Other — «В автоматч також пагінацію треба підключити» (auto-match-list — amendment, AC14)
- implement gate: Other — «Через зміни чисел зміщається панель» → failing-input під AC3 centering item раунду 3
- implement gate: Спек застарів — оновити (istl-pagination.component.spec.ts:505 — фокус поля Go to page: рамка #1B2132 замість кільця)
- implement gate: Other — «Дмитро відповів що треба на ширину контейнера а не на всю. Я помилився» → AC1 full-width item знято (resolved at gate), plan/scenarios/design оновлено
- implement gate: Other — «треба ось цей блок пофіксить висоту» (пілюля Show N new leads над баром) → AC10 item у раунд 3, піде окремим запуском після поточного
- implement gate: Other — «три крапки → зсув» → AC2 item (стала ширина pager: слот трикрапки = слот сторінки, мін. ширина за найширшим номером) у раунд 3, разом з AC10 окремим запуском
- implement gate: Телефон — На всю ширину (лише <768; десктоп/планшет — контейнер) → AC3 item: full-bleed, 20px від картки, стрілка↔сторінки 12, сторінки ≥40×44; піде наступним запуском після AC2/AC10
- implement gate: Повторити → /dev-implement (панель вибраних рядків завжди над баром, і в кінці прокрутки — зміна спільного istl-table-bulk-bar на 4 сторінках)
- review gate: Go to page — Стрілки у вузькому барі (Previous / Next 36×36, коли бар вузький: 1280 із сайдбаром; з текстом там, де вміщається)
- review gate: Виправити
- ship gate: Тест main — Окремий коміт-фікс (sidebar-menu spec ts 20261009 → 20261029, червоний на main після ec15eeab4)
- ship gate: e2e — Не пушити
- ship gate: Push і PR — Тільки коміт, без push
- research gate: Гілка — Rebase на origin/main
- research gate: Other — Запусти сервер. Покажи всі сторінки з новою пагінацією, потестую руками
- research gate: Далі — Поки що зупинитися (ручний тест на :4204; NEXT: /dev-push ISTL-7918 --push)
- research gate: Телефон — Other: «Так, це теж ховається Sort By / Filter» → робимо липку пагінацію на телефоні, коли меню сховане (відхід від рішення власника в тікеті: not sticky < 768px)
- research gate: Підстриб — Сенсор — це воно, лишаємо (overscroll-stretch Chrome у кінці стрічки; колесом зсув 0,2px)
- ship gate: Рев'ю — Спершу рев'ю (9 файлів після рев'ю 29.10)
- ship gate: Коміт — Так, комітити (повідомлення style(pagination): polish the sticky bar after hands-on review) · Push і PR — Push + PR → dev; чекає на рев'ю
- ship gate: Рев'ю — Рев'ю → /dev-review ISTL-7918
- review gate: Other — «якщо немає пагінації то її взагалі не показувати»: одна сторінка → бару нема (відхід від AC 9 «range only»), host без pagination--sticky; спеки pagination + auto-match оновлено (77/77); /auto-match wholesaler (8 програм) без бару, admin з баром; FE-Impact доповнено; раунд рев'ю зупинено до правки
- ship gate: Далі — Поки що зупинитися (PR #980 відкрито, FE-Impact у Jira; NEXT: /dev-merge ISTL-7918 — 41 конфлікт з dev)
- research gate: Гілка — Перебазувати зараз (rebase на origin/main, 22 позаду; PR #980 потребуватиме force-push)
- research gate: Дослідження — Розібрати повернення → /dev-retro ISTL-7918 --return
- retro gate: retro-1 · mixed · уроки L-124 L-125 (L-123 відхилено) · AC9 — суперечність Ilya ↔ Dmytro, питати на plan-gate
- plan gate: AC9 — Як у Dmytro (AC9): одна сторінка → лише «Showing 1–N of N», без пейджера і Go to page; 0 → бару нема
- plan gate: Scope — Лишити як є (перемикач категорії Upsales / Prices не скидає сторінку)
- review gate: Serve — Поки що зупинитися (res-cap: 5 GB RAM, serve ISTL-7895 живий; :4204 зупинено)
- ship gate: Повторити push → /dev-push ISTL-7918 --push (з /dev-research)
- merge gate: Стоп — 41 конфлікт з dev (ISTL-7708/7706/7895), людина зупинила мерж
- merge gate: Почекати 7958 → мерж — рев'ю ISTL-7958 уже скінчилось (ship), запускаю /dev-merge
- merge gate: Розв'язати разом — 41 конфлікт, обидві сторони зберігаються
- merge gate: fixes folded — ask again (41 конфлікт розв'язано обома сторонами; 2 lint-правки no-useless-assignment; leads-list spec — фейки LeadFilterCounts)
