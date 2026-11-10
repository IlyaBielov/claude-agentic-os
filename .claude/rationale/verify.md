# verify — why the rules are as they are

## L-124 · PASS means the whole case (ISTL-7918 retro-1, 2026-11-04)
TC15 «скидання сторінки» отримав PASS, хоча прогнали лише пошук на Users, а /leads не відкривали («Фільтр/сорт/ /leads не
гонив»); TC6 і TC18 так само стали «PASS (частково)». Раунд закінчився FAIL, фікс-раунд прогнав лише TC з фікс-пунктів, а
P1-кейси TC7 і TC17 лишилися NOT-RUN, тож авто-PASS пустив гілку до push. Потім Дмитро в PR знайшов зайвий getLeads на /leads
при зміні фільтра, а TC15 мав би його показати. Тепер PASS визначено (кожна сторінка, роль і дія кейсу), пропущена частина
дає NOT-RUN з назвою, а `cases` фікс-раунду = його пункти + останні NOT-RUN (`skills/dev-review/SKILL.md`, `workflows/review-flow.js`).
Замінено, не додано: −43 B.
