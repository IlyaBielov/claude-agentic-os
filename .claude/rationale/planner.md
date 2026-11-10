# planner — why the rules are as they are

## L-125 · Inventory by grep covers per-page behavior (ISTL-7918 retro-1, 2026-11-04)
Місця для `resetPage()` (AC8) план шукав grep-ом за старим скиданням сторінки (`updatePage(1)`). `referrals sortIn` і
`game-mode clearFilters`, де скидання ніколи не було, у такий grep не потрапили. Рев'ю r1 знаходило цей клас чотири рази,
а після ship ще двічі — Дмитро. Два пункти Do («Removal inventory», «Changed shared method») злито в один «Inventory by grep»,
і він покриває ще й третій випадок: поведінку, яку тікет хоче на кожній сторінці. Тоді план перелічує кожен обробник дії
на кожній сторінці, а не старі місця виклику. Замінено, не додано: −38 B.

## L-128
ISTL-7930 r1 прибрав `lead_status` з `filters` сторінки, бо його читав `hydrateFromQueryParams`. Панель
`app-search-filters` для orders (без `urlKeys`) читала той самий параметр за denylist і далі показувала
«Selected (1): Sale» при незафільтрованій таблиці — QA повернув 09.11. Grep за назвою ключа такого читача не
знаходить. Рядок «The costliest bug class here: 7708 — 19 items, 7918 — 10 rounds» перенесено сюди, його місце в
planner.md зайняло правило про читачів URL-ключа. Замінено, не додано: −1 B.
