---
key: ISTL-7918
round: r1
title: Add new pagination to istl-table pages and the lead feed
origin: 2026-10-28T15:03:15+02:00
archived: 2026-11-04T09:28:47+02:00
branch: feature/ISTL-7918-add-new-pagination-istl-table
pr: 980
ships: 1
merged: —
dev_sha: —
capabilities: —
implement_rounds: 9
verify_runs: 9
verify_fails: 7
review_rounds: 9
gate_notes: 39
files: 15
---

# ISTL-7918 · r1 — Add new pagination to istl-table pages and the lead feed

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
