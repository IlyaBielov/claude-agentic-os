---
key: ISTL-7691
retro: 2
returns: R1, R2
round: r1
date: 2026-10-12T17:56:38+03:00
verdict: ours
---
# ISTL-7691 · ретро 2 — після #908 клієнт бачить /lead-hub, а ?provider= не знімається з першого ×

## Що повернули
- R1 · jira · Oleksii Vasylenko · 2026-10-12 — клієнт без `leads_create` відкриває `/lead-hub`. Очікувано: редірект геть зі сторінки. Фактично: сторінка лишається на `/lead-hub?page=1` з адмінським UI. Причина: перша навігація панелі фільтрів скасовує редірект компонента на `/404`.
- R2 · jira · Oleksii Vasylenko · 2026-10-12 — адмін відкриває `/lead-hub?provider=<id>` і тисне × на чіпі Provider. Очікувано: фільтр знято, в URL немає ні `provider`, ні `providers`. Фактично: чіп повертається, `provider=` лишається в URL, знімається лише з другої спроби.

## Чиє це
Обидва повернення наші. Обидва виникли через те, що r1 увімкнув запис URL на `/lead-hub`: коміт **87065b1ab** (PR #908) прибрав `[skipUrlSync]="true"` з `lead-hub.component.html:4`.
- R1: на базі `a008e3a8e` маршрут `lead-hub` (`main-routing.module.ts:51`) не має `canActivate`. Доступ стеріг лише конструктор: `lead-hub.component.ts:189-190` викликав `this.router.navigate(['/404'])`. Поки панель не писала URL, конкуренції не було. Після #908 її перший `handleRoute` запускає нову навігацію, і Router скасовує ще не завершену ліниву навігацію на `/404`. Тобто нестійкий захист був і раніше, а зламав його наш diff.
- R2: alias `provider → providers` у `LEAD_HUB_CONFIG` існував і до r1. Але з `skipUrlSync` модуль URL не писав. #908 додав `pageOwnedUrlParams` (`utils.ts:782-796`), і ця функція відносить `provider` до page-owned, бо ключа немає ні в `urlKeys`, ні в `URL_MODULE_KEYS`.
- на HEAD не відтворюється (`ca74af4df`, PR #915): гард маршруту `withAuthReady(credentialGuard)` + `credentialRedirect: '/leads'` закриває R1, а `if (config.deepLinkAliasKeys?.has(key)) continue;` у `pageOwnedUrlParams` закриває R2.

## Втеча 1 · plan · вимкнення opt-out `skipUrlSync` не інвентаризувало власних навігацій сторінки-хоста
- де мали зловити: plan — інвентаризація того, що забезпечував прапорець `skipUrlSync`. Він гарантував, що панель ніколи не навігує. На цьому трималася навігація самого хоста в конструкторі: редірект на `/404`. Планер відкривав саме цей файл і перелічив усі його навігації, крім конструктора.
- доказ: `r1/plan.md` — «`src/app/pages/admin/lead-hub/lead-hub.component.ts` — `onPageChange` :235–244, `onCloseLeadHubEdit` :260–268, `onPublishLead` :270–279, `onPostponeLead` :282–294, `onRemoveLead` :296–305, `onCloseLead` :326–336» · `r1/plan.md` § Index — «`lead-hub.component.ts:237–333` navigate writes» (рядки :189–190 з `navigate(['/404'])` не потрапили) · `r1/plan.md` — «`ilya-wholesaler` has `credentials: []` → the exact pair every gate scenario needs». Обліковий запис без кредів був у плані, але жоден рядок не відкривав під ним `/lead-hub`.
- чому пропустили: правило `agents/planner.md` § Do 2 «Removal inventory» існувало з 2026-10-06 (`3c71977`), тобто ще до r1. Воно перелічує «a library, guard, flag, provider or condition». Видалення `[skipUrlSync]="true"` планер прочитав як «увімкнути запис URL», а не як послаблення прапорця. Тому інвентаризацію не запустили, і навігації хоста розглядали лише з одного боку: як не загубити `state=GA` при пагінації (`plan.md` крок 9). Рев'ю бачило саму навігацію на mount (`r1/review.md` — «the first write on mount adds a history entry (?page=1)»). Але фікс на гейті змінив тільки історію (`replaceUrl`), а про конкуренцію з редіректом хоста ніхто не питав. Verify ганяв wholesaler-а лише на `/auto-match`.
- урок: якщо прибирають opt-out input, який не давав спільному компоненту навігувати, треба перелічити кожну навігацію хоста в конструкторі та `ngOnInit`. Новіша навігація скасовує незавершену, тож редірект звідти губиться. Такий редірект переносять у `canActivate` і додають paired-negative рядок для користувача, якого він має зупиняти.
- scope: *
- зміна: agent · `.claude/agents/planner.md` § Do 2 — Removal inventory: додати opt-out inputs до переліку і речення про навігації хоста
  ```diff
     - **Removal inventory.** When the plan deletes, replaces or loosens a library, guard, flag,
  -    provider or condition, list EVERY behavior it provided and EVERY caller/path that relied on it
  +    provider, condition or an opt-out input (`[skipUrlSync]="true"`, `[readonly]`, `disable*`), list
  +    EVERY behavior it provided and EVERY caller/path that relied on it
       (grep its reads, not just its writes). Each is either kept (a scenario) or dropped on purpose (a
       `### Decisions` entry); every other path it gated becomes an ADJACENT paired-negative row
       (`rules/verify-design.md`). ISTL-7683: a removed `appliedFromDraft` check also muted realtime
       refetches — nobody listed that path, and it cost two fix rounds.
  +    An opt-out that kept a shared component from NAVIGATING also protected each host's own
  +    navigations: list every `router.navigate` / `navigateByUrl` in the host's constructor and
  +    `ngOnInit` — the component's newer navigation cancels a pending one, so a redirect done there is
  +    lost. Move it to a `canActivate` guard and add a paired-negative row for the user it must stop.
  +    ISTL-7691: dropping `skipUrlSync` on `/lead-hub` cancelled the constructor's `navigate(['/404'])`.
  ```
- спрацювало б: так. Планер уже відкривав `lead-hub.component.ts` і випискував з нього навігації. Рядок прямо називає конструктор, тому :189–190 потрапили б у інвентар разом із paired-negative рядком «wholesaler відкриває `/lead-hub` → редірект». Акаунт для нього вже був у плані. На verify цей рядок упав би (сторінка відкривалась), і R1 виправили б до мержу.
- існуючий урок: у `lessons.md` такого немає. L-001…L-003 датовані 2026-10-12, тобто після r1 (`archived: 2026-10-09`), і стосуються інших речей: lint capability, заморожування спек, мерж. Але правило «Removal inventory» у `agents/planner.md` існувало до r1 і не спрацювало: «flag» читається як feature flag, а не як input компонента. Тому пропоную виправити це правило, а не дублювати його.

## Втеча 2 · plan · контракт URL зробив alias-ключ page-owned: його перейменовують при читанні, але переносять при записі
- де мали зловити: plan — вимога «Each entity declares the query keys it owns». Вона сама собі суперечила: alias `provider` перейменовується в `providers` при гідрації, а за тим самим текстом будь-який ключ поза `urlKeys` вважається page-owned і переноситься при записі. Сценарій для alias перевіряв лише читання і жодного разу не перевіряв, що лишається в URL після запису чи після ×.
- доказ: `r1/scenarios.md` — «SHALL treat every other query param as page-owned — never a filter, a chip or a count — preserving it untouched whenever the module writes the URL» · `r1/scenarios.md` — «The Lead Hub provider alias still resolves — Given the `lead-hub` config and the query `{ provider: 'p1' }` · When `hydrateUrlFilters` runs · Then the result carries `providers = 'p1'` and no `provider` key» · `r1/fix-list.md` — «Cause from verify: `states` is not in `urlKeys`, so `pageOwnedUrlParams()` treats it as page-owned and carries it through. A legacy/alias key that the entity explicitly retires must be dropped at the write, not preserved as page-owned.»
- чому пропустили: план перевіряв читання і запис кожного ключа окремо і ніде не дивився на них разом. Verify r1 впав рівно на цьому механізмі з `?states=GA`, і fix-list сам назвав клас «legacy/alias key». Але фікс закрив лише перелік `retiredUrlKeys`, а `deepLinkAliasKeys` лишився поза ним. Рев'ю помітило дірку: `r1/review.md` — «pageOwnedUrlParams covered by the retired-key case only … The branches that matter for the URL contract have none». Знахідку записали як неблокуючу spec-quality, і за правилом бюджету циклів її не рекомендували виправляти.
- урок: коли код починає ПИСАТИ query-параметри, які раніше лише читав, кожен ключ, що він читає, разом з alias-ами, legacy та retired варіантами, потребує сценарію: що лежить в URL після першого запису і після одного × чи очищення.
- scope: *
- зміна: agent · `.claude/agents/planner.md` § Do 2 — новий пункт після «Premises are checked, not assumed»
  ```diff
     - **Premises are checked, not assumed.** A Then that claims existing behavior ("as on main",
       "a plain search is not a filter") cites the `file:line` that proves it.
  +  - **URL read ⇄ write.** When the plan makes code WRITE query params it only READ before (or
  +    changes which keys it owns), every key it reads — aliases, legacy and retired spellings
  +    included — gets a scenario for what the URL holds after the first write AND after one chip ×
  +    / clear. A key renamed on read but carried on write comes back on the next URL echo.
  +    ISTL-7691: `?provider=` hydrated as `providers`, stayed as page-owned, and the first × did not clear it.
  ```
- спрацювало б: так. Планер сам виписав alias `provider → providers` і написав для нього сценарій читання. З цим рядком до нього додався б сценарій запису: «`/lead-hub?provider=p1` → перший запис без `provider`, один × → `?page=1`». Unit-спека на `pageOwnedUrlParams` / `handleRoute` була б червоною на `retiredUrlKeys`-only коді. Саме такий сценарій r2 додав як «Alias key is not page-owned» і «First × clears the filter and the URL». Тоді ж зловили б і `states` до verify.
- існуючий урок: немає (L-001…L-003 про інше, датовані після r1).

## Регресійний сценарій для фіксу
Обидва вже додано в r2 (PR #915) і проведено на verify r2 (3/3 PASS).
- R1 · Given користувач без `leads_create` (`ilya-wholesaler@`) / When відкриває `/lead-hub` за URL / Then потрапляє на `/leads`, панель не рендериться, запиту `/leads/admin` немає — verify·e2e · own. Ticket r1 такого AC не мав. У r2 це AC1: «Client is redirected before the page mounts». Unit-підстраховка: «Route guard resolves from the route data» і «The component no longer redirects on its own».
- R2 · Given `/lead-hub?provider=p1` / When стоїть перший запис, а потім знімають чіп Provider одним × / Then URL `?page=1&providers=p1`, після × `?page=1` без `provider` і `providers`, один запит без `providers` — unit · AC11 (r1: «URL ⇄ filters audit … param names, page-owned params»). У r2 це «Alias key is not page-owned» + «First × clears the filter and the URL», а браузерний варіант — «Deep link from the provider page round-trips in the browser».
- Увага: обидва браузерні рядки r2 мають `★ verify·e2e (test deferred — user, research gate 2026-10-12)`. Їх прогнали вручну, тест не написали. Тому сталого e2e-регресу ні для R1, ні для R2 у `e2e-tests` немає, від повторення захищають лише unit-спеки.

## Без уроку
- Окремий урок для фіксу після verify-FAIL («коли fix-list називає клас, наприклад legacy/alias, фікс закриває весь клас, а не один перелік») не пропоную. Це пізніший крок тієї самої втечі 2, і урок плану зловив би її раніше. Два уроки на одну втечу — зайва ціна для кожного тікета.
- Урок для рев'ю («spec-quality знахідку про непокриту гілку URL-контракту рекомендувати виправити») не пропоную. Це суперечить бюджету циклів у `rules/phase-report.md`, а знахідка не називала alias і не давала вхідних даних, на яких користувач побачив би збій.
