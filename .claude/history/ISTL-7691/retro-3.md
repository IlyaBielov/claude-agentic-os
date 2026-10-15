---
key: ISTL-7691
retro: 3
returns: R3
round: r2
date: 2026-10-12T18:16:26+03:00
verdict: not-ours
---
# ISTL-7691 · ретро 3 — той самий deep link `?provider=` на /my-leads: після × provider лишається в URL і в /orders

## Що повернули
- R3 · user · Ilya Bielov · 2026-10-12 — адмін відкриває `/my-leads?provider=<id>` за посиланням зі сторінки провайдера (`provider.component.html`, `[routerLink]="['/my-leads']" [queryParams]="{ provider: currentProvider._id }"`) і тисне × на чіпі Provider. Очікувано: чіп знято, в URL немає `provider`, запит `/orders` іде без нього. Фактично: чіп зникає, але `provider=<id>` лишається в URL і в запиті до `/orders`. Цитата: «Коли видаляю провайдера то не видаляється url».

## Чиє це
Не наше за кодом: це було зламано до нас. Механізм прийшов з ISTL-7443 (`6561f661c`, 2026-08-18): `/my-leads` сам володіє URL (`[skipUrlSync]="true"`), а `onFiltersChanged` зливає `{ ...this.filters, ...toOrderFilters(...) }`. `toOrderFilters` на `origin/main` знає лише `providers` (`my-leads-filters.utils.ts:91`), а `ORDERS_CONFIG.ignoredQueryParams` не містить `provider`. Тому до base `1949e62c02` deny-list гідрація `handleQueryParams` так само робила з `provider` сирий чіп, і злиття повертало значення після ×.
- Жоден коміт тікета не чіпав `src/app/pages/my-leads/**` (`87065b1ab`, `0b3573f43`, `94f8943c0`). r1 залишив гідрацію orders без змін: `r1/scenarios.md` — «Entities without `urlKeys` (leads, orders) SHALL keep today's deny-list hydration unchanged». Отже це pre-existing баг і на prod.
- на HEAD не відтворюється за кодом (`a629889c8`, фікс `1c59c2242`): `toOrderFilters` тепер володіє `provider: asString(source['provider'])`. У браузері цей фікс за флоу не проганяли, verify-рядка в архіві немає.
- Урок усе одно є: r2 був раундом виправлення саме цього симптому для того самого deep link. Файл-джерело посилань r2 вже тримав у руках, і /my-leads стояв у ньому за 75 рядків від прочитаного діапазону. Помітити це було дешево.

## Втеча 1 · plan · раунд виправлення узагальнив фікс за механізмом (alias-ключ), а не за тригером (deep link і всі його адресати)
- де мали зловити: plan r2. Повернення R2 описувало симптом «`?provider=` не знімається з першого ×». Джерело цього входу — сторінка провайдера, і вона веде той самий `?provider=` у `/leads` (:618), `/lead-hub` (:641, :665, :692, :718, :1378, :1391), `/my-leads` (:743) і `/logs` (:843). `/my-leads` монтує ту саму панель `app-search-filters`. Один grep по джерелу дав би рядок сценарію для `/my-leads`, і verify r2 упав би на ньому.
- доказ: `r2/plan.md` — «`src/app/pages/admin/providers/provider/provider.component.html:640-669` (the two `?provider=` links)» · `r2/plan.md` § Decisions — «the config patch is one token, but the next host with an alias repeats the bug» · `r2/plan.md` § Out of scope — «everything else in ISTL-7691» · `r2/research.md` — «Яка очікувана поведінка deep-link ?provider=? (default: як на prod — один × знімає фільтр і чистить URL)» · `r2/review.md` — «alias skip affects lead-hub only; … all four `?provider=` links normalise»
- чому пропустили: повернення назвало один хост (QualityHub), а дослідження r2 сформулювало і питання, і фікс для QualityHub. Планер думав про «наступний хост», але лише як про хост із тим самим МЕХАНІЗМОМ (`deepLinkAliasKeys`). Хост, що отримує той самий ВХІД через інший механізм (orders гідрує `provider` сирим ключем, сторінка зливає фільтри), під таке узагальнення не підпадав. Рев'ю перевірило «чотири посилання» лише на `/lead-hub`, а verify прогнав три рядки, і всі на `/lead-hub`. Правило з `agents/planner.md` § Do 8 «A returned ticket's fix round» каже не повторити ВТЕЧУ, але не каже шукати інших адресатів того самого тригера. Ретро R2 (`retro-2.md`, 17:56) з'явилося вже ПІСЛЯ мержу r2 (17:37), тож r2 його не бачив. Його регресійний сценарій теж назвав лише `/lead-hub`.
- урок: раунд виправлення повернення шукає всіх адресатів тригера, а не всіх власників механізму. Треба перелічити кожного продюсера входу, що зламався (посилання з `queryParams`, подія, поле API), і кожне місце, куди він веде. Адресат з тим самим компонентом чи флоу отримує власний рядок сценарію повернення. Адресата, якого не беруть у раунд, записують у `### Decisions`, щоб гейт його побачив.
- scope: *
- зміна: agent · `.claude/agents/planner.md` § Do 8 — після абзацу «A returned ticket's fix round …»
  ```diff
     **A returned ticket's fix round** also gets its retro path: read its `## Регресійний сценарій для
     фіксу` — that scenario is in your delta, AC cell `AC<n> · user — retro-<n>` (the criterion the return
     breaks; a return that breaks none: bare `own — retro-<n>`, a regression in «Поза AC»), and the escape it
     names is the first thing your plan must not repeat.
  +  **Sweep the trigger, not the mechanism.** A return names one place; the input that broke it rarely
  +  goes to one place. Grep every producer of that input (the link's `[queryParams]` / `routerLink`, the
  +  emitted event, the API field) and list every destination it reaches. Each destination that mounts
  +  the same component or flow gets the return's scenario as its own row — its root cause may differ;
  +  one you leave out is a `### Decisions` entry, so the gate sees it. ISTL-7691 r2 fixed `?provider=`
  +  on `/lead-hub` through the alias mechanism; the same provider-page link into `/my-leads` (orders,
  +  no alias) still kept `provider` in the URL and in `/orders` after × (R3).
  ```
- спрацювало б: так. Планер r2 уже відкрив `provider.component.html` на :640–669. Grep `provider: currentProvider` у тому ж файлі видає `/my-leads` (:743–744), а `/my-leads` монтує `app-search-filters`. Тому з'явився б рядок «`/my-leads?provider=<id>` як `ilya-admin@`: один × → URL і `/orders` без `provider`». Verify r2 проганяв рядки вручну, проганяв би і цей, і він упав би на pre-existing злитті. Фікс в один рядок (`1c59c2242`) увійшов би в #915. Інший можливий результат: користувач свідомо вирішує на гейті винести `/my-leads` за межі раунду, і тоді це рішення, а не втеча.
- існуючий урок: немає. L-005 («URL read ⇄ write», `planner.md` § Do 2) застосовано після r2 (`retro-2`, 2026-10-12 17:56; r2 `archived: 17:51`), тож у r2 він спрацювати не міг. Та й не спрацював би: він вмикається, коли код починає ПИСАТИ query-ключі, а `/my-leads` у r2 нічого нового не писав (`skipUrlSync` лишився). L-004 про інше.

## Регресійний сценарій для фіксу
- Given `ilya-admin@` на `/my-leads?provider=<id>` (посилання зі сторінки провайдера, провайдер з `orders_count > 0`) / When сторінка встановилась і користувач тисне × на чіпі Provider / Then чіп зник, в URL немає `provider`, а наступний запит `/orders` іде без `provider` — verify·e2e · AC2 (r2: «?provider= знімається з першого ×, URL без provider/providers»).
- Unit-підстраховка вже є в `1c59c2242` (`my-leads-filters.utils.spec.ts`, «should clear the provider once its chip is removed…»). Але вона перевіряє лише маппер, а не злиття `{ ...this.filters, ...toOrderFilters(...) }` в `onFiltersChanged`. Повний доказ дасть verify·e2e або component-спека на `onFiltersChanged`.
- Решта адресатів того самого посилання, перевірено статично: `/leads` пише URL сам модуль (`provider` не page-owned, бо його немає в `ignoredQueryParams` LEADS), тож × його знімає. Варто прогнати разом. `/logs` не монтує `app-search-filters`, тож він поза класом.

## Без уроку
- r1 не втеча: він явно лишив `/my-leads` і гідрацію orders без змін (`r1/scenarios.md` — «`/my-leads` SHALL keep owning its URL exactly as today»). Знахідка 🟣 рев'ю r1 про deny-list гідрацію orders (`r1/round.md` — `review gate: Старі баги — Відкинути (leads/orders admin deep-link keys…)`) стосувалась іншого дефекту: адмінські ключі в URL для не-адміна. R3 вона не називала.
- Окремий урок для рев'ю r2 («all four `?provider=` links normalise» — перевірено лише `/lead-hub`) чи для регресійного сценарію ретро не пропоную. Це пізніші кроки тієї самої втечі, і рядок у планера зловив би її раніше.
