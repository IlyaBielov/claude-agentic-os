research started: 2026-11-05T14:48:20+02:00
research done: 2026-11-05T14:49:43+02:00 · agents:4 · captions:3
note: research gate: Сторінки — Вирішить план (README архівів + маршрути афіліатів, варіант на плані)
note: research gate: Спліт 50/50 — GrowthBook, варіант закріплений за відвідувачем
note: research gate: Атрибуція — подія аналітики, BE не чіпаємо
note: research gate: Бонус $100 — на прод не раніше ISTL-7957, у dev можна
research gate: approved 2026-11-05T14:51:17+02:00
plan started: 2026-11-05T14:52:08+02:00
note: plan settled — атрибуція: подія аналітики, BE не чіпаємо (research gate 05.11)
note: plan settled — /homepage без коду афіліата лишається як є (тікет: лише афіліатні відвідувачі)
note: plan settled — де живуть сторінки: research gate «Вирішить план» → Angular усередині /homepage, підтверджується на plan gate
plan done: 2026-11-05T15:02:55+02:00 · agents:4 · lane L
note: plan gate: Варіант B — Спитати Natalia (без привітання); до відповіді B з aff-page-c
note: plan gate: Код RJ — Спитати Natalia
note: wait: Natalia Dirieieva since 2026-11-05T15:05:39+02:00
plan gate: approved 2026-11-05T15:05:39+02:00
implement started: 2026-11-05T15:05:46+02:00
note: wait: Pavlo Chikalo since 2026-11-05T15:07:26+02:00 — створення A/B-тесту aff-header-variant у GrowthBook
implement done (clean): 2026-11-05T15:14:53+02:00 · agents:2
note: implement — 22 files · check PASS · notes: хедери спрощені (без анімацій, відео, шрифту Poppins); B з aff-page-c; RJ-код заглушка RJBATES; RJ-фото ttinv.webp, не з RJ.zip
note: plan gate: Other — Natalia відповіла: A = aff-page, B = aff-page-c; RJ.zip оновлює стандартну сторінку (не окремий афіліат RJ Bates)
note: wait: Natalia Dirieieva — answered 2026-11-05T15:15:14+02:00
note: implement gate: Переплан — RJ.zip замінює стандартний банер з фото RJ (поза тестом і коли тест вимкнений); A/B для афіліатів без своєї сторінки; без кодів RJ
plan started: 2026-11-05T15:17:04+02:00
note: plan settled — B = aff-page-c і RJ.zip = стандартний банер: відповідь Natalia 05.11, передана людиною, + вибір «Переплан» 05.11
plan done: 2026-11-05T15:21:04+02:00 · agents:3 · lane M
plan gate: approved 2026-11-05T15:22:52+02:00
implement started: 2026-11-05T15:22:52+02:00
note: implement stopped — людина 05.11: RJ.zip лише для афіліата TITANIUM (у нього hero з конструктора), не для всіх; знімок недоробленого дерева в work/ISTL-7958/r2-partial
note: implement gate: Переплан — RJ.zip лише для TITANIUM (поза A/B, замість його hero з конструктора); стандартний банер як є
plan started: 2026-11-05T15:27:35+02:00
note: plan gate: Other — підтверджено: TITANIUM підміняється кодом (не через конструктор), налаштування конструктора лишаються, але не показуються
note: plan settled — RJ.zip лише для TITANIUM: рішення людини 05.11 (переплан + підтвердження «все правильно»); Watch overview = Wistia як у zip і на /get-leads
plan done: 2026-11-05T15:34:16+02:00 · agents:2 · lane M
plan gate: approved 2026-11-05T15:35:23+02:00
implement started: 2026-11-05T15:35:23+02:00
note: implement gate: Other — людина 05.11: працювати самостійно до кінця (implement → review → push питає як завжди)
implement done (clean): 2026-11-05T15:40:51+02:00 · agents:2
note: implement — 26 files · check PASS · notes: RJ окремим компонентом лише для TITANIUM (не для адміна), стандартний банер = origin/main; спільний aff-watch-overview (Wistia); A підтягнуто до RJ-значень, B лишив свій червоний і перки без картки — звірити з aff-page-c
review started: 2026-11-05T15:41:33+02:00
note: review gate: Other — людина 05.11: плеєр «Watch quick overview» не як у макеті — у нас Wistia-popover на всю ширину, без затемнення хедера, тонкий X; у макеті власна модалка
note: review gate: Other — людина 05.11: під фото RJ у нас відступ до низу хедера, у макеті фото стоїть упритул
note: review gate: Other — людина 05.11: тимчасовий мок варіанта через query-параметр, поки Pavlo не створив прапорець
review done (PASS, 13/14 cases): 2026-11-05T15:55:24+02:00 · agents:2
note: review gate: Виправити → /dev-implement
implement started: 2026-11-05T15:55:47+02:00
implement done (clean): 2026-11-05T16:05:44+02:00 · agents:2
note: implement — 8 files · check PASS · notes: спільна модалка відео перенесена під <body> (z-index 1000) — звірити з хедером; ?ab=a|b лише не на проді; фото RJ упритул
review started: 2026-11-05T16:05:52+02:00
review done (FAIL, 3/4 cases): 2026-11-05T16:09:43+02:00 · agents:2
review gate: auto-fix 2026-11-05T16:09:43+02:00 — 1 item: оверлей відео під хедером (z-index)
implement started: 2026-11-05T16:09:49+02:00
implement done (clean): 2026-11-05T16:12:29+02:00 · agents:2
note: implement — 1 file · check PASS · notes: z-index модалки відео 10000000
review started: 2026-11-05T16:12:36+02:00
note: review gate: Other — людина 05.11 (скрін мобільного A): червоне світіння розтягнуте смугою на всю висоту; має бути кругле біля візуалу, як на десктопі — третій раунд за словом людини
note: review gate: Виправити ще раз → /dev-implement
implement started: 2026-11-05T16:14:51+02:00
implement done (clean): 2026-11-05T16:17:54+02:00 · agents:2
note: implement — 2 files · check PASS · notes: кругле світіння на ≤980px в A і RJ; у B світіння нема
review started: 2026-11-05T16:18:02+02:00
note: review gate: Other — людина 05.11: чому у вікні лідів A нема анімації (у zip feed.js: chrome вікна, search-hint, count-up, підміна картки, кроки з галочками, друк AI-summary; у B — geo.js/стос сповіщень)
note: wait: Pavlo — answered: створив фічу affiliate-headers (dev: boolean, default false, 0 правил; prod — ще нема); код читає aff-header-variant 0/1 — узгодити ключ і тип
review done (PASS, 3/3 cases): 2026-11-05T16:21:30+02:00 · agents:2
note: review gate: Переплан — анімації A (feed.js) і B (geo.js + скрипт сторінки) з макетів, ключ affiliate-headers, розмір світіння на 768–980px
plan started: 2026-11-05T16:22:18+02:00
note: plan settled — атрибуція: Pavlo 05.11 — ціль реєстрація вже трекається, додаткових подій не треба (збігається з research gate)
note: plan settled — тип affiliate-headers: питання вже передано Pavlo людиною 05.11, код толерантний (не питання плану)
plan done: 2026-11-05T16:33:43+02:00 · agents:4 · lane L
plan gate: approved 2026-11-05T16:37:19+02:00
implement started: 2026-11-05T16:37:19+02:00
note: wait: Pavlo — done: affiliate-headers number, experiment 50/50 за anonymous_id (0 / 1) на local-dev/dev/testing-1; defaultValue 1; prod — ще нема
note: review gate: Other — людина 05.11: прибрати стрибок блоку при завантаженні (зарезервувати висоту для кожної сторінки)
note: review gate: Other — людина 05.11: мок ?ab=a|b більше не потрібен (експеримент Pavlo живий) — прибрати
implement done (clean): 2026-11-05T16:57:45+02:00 · agents:6
note: implement — ~36 files · check PASS · notes: анімації A/B, ключ affiliate-headers, резерв висоти (700/1200/1530px), мок ?ab прибрано
review started: 2026-11-05T17:01:51+02:00
review done (CAP, 10/10 cases): 2026-11-05T17:22:32+02:00 · agents:3
note: review gate: Виправити ще раз → /dev-implement
implement started: 2026-11-05T17:25:25+02:00
implement done (clean): 2026-11-05T17:30:24+02:00 · agents:2
note: implement — 5 files · check PASS · notes: фокус модалки (повернення + cdkTrapFocus), видимий фокус кнопки, ліди B по колу
review started: 2026-11-05T17:30:31+02:00
review done (CAP, 0/2 cases): 2026-11-05T17:37:53+02:00 · agents:2
note: review gate: Виправити ще раз → /dev-implement
implement started: 2026-11-05T17:38:26+02:00
implement done (clean): 2026-11-05T17:42:38+02:00 · agents:2
note: implement — 4 files · check PASS · notes: cdkTrapFocus на боксі відео; стос B засівається з хвоста
review started: 2026-11-05T17:42:45+02:00
review done (PASS, 2/2 cases): 2026-11-05T17:47:44+02:00 · agents:2
review gate: approved 2026-11-05T17:47:44+02:00 · auto — PASS — пастка фокусу і стос B виправлені, усі сценарії зелені
ship started: 2026-11-05T17:47:53+02:00
ship gate: approved 2026-11-05T17:55:34+02:00
ship done: 2026-11-05T17:56:10+02:00 · agents:0 · PR #991
report-back done: 2026-11-05T17:56:55+02:00 · agents:0
report-back gate: approved 2026-11-05T17:59:12+02:00
merge started: 2026-11-05T17:59:43+02:00
note: merge stopped — GitHub SSH: Permission denied (publickey); фікс спеку фокусу лежить незакомічений у .worktrees/.merge/ISTL-7958 (afterNextRender у open() фокусує × лише якщо модалка ще відкрита)
merge gate: approved 2026-11-05T18:08:44+02:00
note: merge stopped — push у dev двічі відхилено GitHub: remote rejected (fatal error in commit_refs_rules); dev не рухався (ef529d722); злите дерево з фіксом фокусу зелене, лежить у .worktrees/.merge/ISTL-7958
note: merge gate: Other — людина 05.11: CI PR #991 червоний — aff-watch-overview spec «should return focus to the trigger button after Escape» (той самий збій, що в злитому дереві)
note: merge gate: Виправити → /dev-implement
implement started: 2026-11-05T18:10:58+02:00
note: merge gate: Other — людина 05.11: перевірити, що нічого не падає, і робити push і мерж (згода на push + мерж після зеленої перевірки)
implement done (clean): 2026-11-05T18:16:19+02:00 · agents:2
note: implement — 1 file · check PASS · notes: фокус × лише поки модалка відкрита
ship started: 2026-11-05T18:18:37+02:00
note: ship gate: Рев'ю → /dev-review (правка фокусу після рев'ю)
review started: 2026-11-05T18:20:19+02:00
review done (PASS, 1/1 cases): 2026-11-05T18:22:37+02:00 · agents:2
review gate: approved 2026-11-05T18:22:37+02:00 · auto — PASS — фокус модалки, людина просила push і мерж
ship started: 2026-11-05T18:22:43+02:00
ship gate: approved 2026-11-05T18:22:51+02:00
ship done: 2026-11-05T18:23:03+02:00 · agents:0 · PR #991
report-back skipped (no team impact): 2026-11-05T18:23:03+02:00
merge started: 2026-11-05T18:30:16+02:00
merge gate: approved 2026-11-05T18:30:16+02:00
merge done: 2026-11-05T16:30:30Z · agents:0 · PR #991 → dev a23cf31f3212
note: merge gate: Далі — Поки що зупинитися · NEXT: після деплою dev віддати QA; повернення → /dev-retro ISTL-7958 --return; прийнято → /dev-close ISTL-7958
note: merge gate: FE-Impact — додано посилання dev у How to verify, залито в Jira
note: у dev, FE-Impact з посиланнями dev оновлено в Jira 06.11 · NEXT: віддати QA; повернення → /dev-retro ISTL-7958 --return; прийнято → /dev-close ISTL-7958
research started: 2026-11-09T11:07:45+02:00
note: research gate: Обсяг фіксу — Усі чотири (хвіст після «?» при збереженні коду закриває 1 і 4; числовий /743708; @error-fallback хедера)
note: research gate: Бонус $100 — Спитати Natalia (текст у макетах поки не чіпаємо)
note: wait: Natalia since 2026-11-09T09:11:09Z — чи лишати «$100 bonus» у варіантах, коли ISTL-7957 Won't Do
note: research settled — прапорець affiliate-headers на prod: Pavlo, до релізу; не цей раунд (Toby: на prod вимкнений до деплою 7957)
research done: 2026-11-09T09:12:46Z · agents:4 · captions:8
note: research gate: Розібрати повернення → /dev-retro ISTL-7958 --return
note: retro gate: retro-1 · mixed (R1–R3 ours, R4 not-ours) · уроки L-126, L-127
research gate: approved 2026-11-09T11:24:13+02:00
plan started: 2026-11-09T11:24:13+02:00
note: plan settled — бонус $100: research gate 09.11 (текст не чіпаємо, чекаємо на Natalia); AC8 = крок Д3 плану; запити кейсів GET /api/affiliations/code/<код> = рядок контракту :code
note: plan settled — застарілий код із хвостом у localStorage чиститься при читанні (normalizeCode у getCodeFromLocalStorage) — рішення агента, не продуктове
plan done: 2026-11-09T09:32:43Z · agents:2 · lane S · diff 4
note: plan gate: Числовий RJ — Лише на фронті (другий запит за TITANIUM, порівняння _id; BE не чіпаємо)
plan gate: approved 2026-11-09T11:33:42+02:00
implement started: 2026-11-09T11:33:49+02:00
implement done (clean): 2026-11-09T09:41:13Z · agents:0
note: implement — 5 code files + 4 specs · check PASS · notes: код афіліата без хвоста після «?» (not-found бере сегмент маршруту, сервіс нормалізує на запис і читання); числовий RJ через другий запит за TITANIUM і порівняння _id у hero store; @error у @defer варіантів A/B → стандартний банер
review started: 2026-11-09T11:42:08+02:00
review done (PASS, 5/5 cases): 2026-11-09T09:51:20Z · agents:3
review gate: approved 2026-11-09T11:51:26+02:00 · auto — PASS — 0 blocking, 5/5 cases, design 0 розбіжн.
ship started: 2026-11-09T11:51:34+02:00
ship gate: approved 2026-11-09T11:52:47+02:00
ship done: 2026-11-09T09:53:17Z · agents:0 · PR #996
report-back done: 2026-11-09T09:54:14Z · agents:0
report-back gate: approved 2026-11-09T11:54:59+02:00
note: ship gate: Відповідь QA — Надіслати коментар (Artem, 5 пунктів звіту 09.11, PR #996)
note: ship gate: Далі → /dev-merge
merge started: 2026-11-09T11:57:00+02:00
merge gate: approved 2026-11-09T12:00:24+02:00
merge done: 2026-11-09T10:00:39Z · agents:0 · PR #996 → dev 642a09ef199d
note: merge gate: Нова сесія · NEXT: після деплою dev — перепровірка QA (Artem); повернення → /dev-retro ISTL-7958 --return; прийнято → /dev-close ISTL-7958; відкрите: відповідь Natalia про бонус $100 (повідомлення надсилає Ілля)
note: у dev (PR #996, 09.11), QA Artem отримав коментар, FE-Impact оновлено · NEXT: після деплою dev — перепровірка QA; повернення → /dev-retro ISTL-7958 --return; прийнято → /dev-close ISTL-7958; відкрите: відповідь Natalia про бонус $100 · serve :4202 stopped
