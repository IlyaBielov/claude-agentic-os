---
key: ISTL-7918
retro: 3
returns: R3
round: r3
date: 2026-11-12T10:30:00Z
verdict: ours
---
# ISTL-7918 · ретро 3 — у агента вкладки Buyer/Seller у стрічці не перезавантажують список (регресія фіксу F9)

## Що повернули
- R3 · jira · Karmanov.artem0102 · 2026-11-12 — агент на /leads (dev-v1944, `ade3c408d`), тумблер «Hide "on hold" and
  "sold out"» вимкнено: клік по іншій вкладці (Buyer leads ↔ Seller leads) підсвічує вкладку, але POST `/leads/all` не
  йде, у стрічці лишаються ліди іншого типу, «N leads found» не збігається з лічильником вкладки. Те саме з State = WY.
  Очікувалось: на кожне перемикання один запит (`type: "buyer"` для Buyer), список і лічильник вкладки збігаються.
  Тумблер увімкнено — працює. High.

## Чиє це
Наше. Перевірку «фільтри не змінились» додав наш коміт `034f3eee7` (r3, F9) у `leads-list.component.ts` `onFiltersChanged`:
ключ `feedFiltersKey(filters)` будується лише з емітованих фільтрів. На `origin/dev` (ISTL-7906, у dev з 29.10, у main
з ~05.11) тип ліду живе поза фільтрами — сигнал `selectedLeadType`, у запит його додає `withLeadType(...)` у
`getLeadsServiceMethod`; перезавантаження при зміні вкладки йде через повторну емісію `app-search-filters`. Коли тумблер
вимкнено, обидві вкладки емітують однакові фільтри → ключ той самий → `return`. До `034f3eee7` кожна емісія перезапитувала
список. На HEAD гілки (`99daf5a9d`) не відтворюється лише тому, що вкладок там нема; на `origin/dev` (`c961fcb27`) код той
самий — відтворюється.

## Втеча 1 · plan · фікс F9 сплановано й перевірено на дереві гілки без вкладок типу ліду, які dev уже мав у тому самому файлі
- де мали зловити: план r3 (перший план раунду, 15:29) — крок F9 і його `Стани` / `Хто ще це використовує` для
  `leads-list.component.ts`; на `origin/dev` цей файл мав +157/−38 рядків ISTL-7906 (26 рядків з `leadType`), а тікет
  § 3 прямо називає «reset to page 1 on filter / lead type / sort / search change» для стрічки.
- доказ: `r3/research.md:98` — «F9 — регресія `910626c94`; потрібна перевірка «фільтри не змінились», як
  `sameLeadHubFilters`» · `r3/round.md` — `plan gate: Lead type — F7 правимо в коміті мержу в dev (/dev-merge),
  перевірка на dev` · `r3/verify.md:17` — «TC8 — BLOCKED (дані: фільтра Lead type на гілці нема, він у origin/dev
  ISTL-7930…)» · `r2/verify.md:805` — «Перемикача «тип ліду» окремо нема — перевірено фільтрами» · `r3/plan.md:71`
  (другий план того ж раунду) — «роль/флаг/гість — /leads покупця і таблиці адміна однаково» (агента нема).
- чому пропустили: гілка вже в dev, тож за правилом git-flow не ребейзиться на main і не бачить коду, що прийшов у
  dev/main після 03.11. План, кейси, рев'ю й verify читали дерево гілки, де на /leads нема ні вкладок, ні агента; змержене
  дерево перевіряється лише tsc / lint / unit / build. Двічі система вже бачила «контролу, який називає тікет, на гілці
  нема — він у dev» (r2 verify підставив фільтри, r3 TC8 BLOCKED для MyCRM), але читала це як «дані», а не як «наш файл
  у dev інший». Рев'ю r3 тим самим міркуванням знайшло Publish Date поза ключем (`r3/fix-list.md` R2) — тип ліду в
  дереві гілки знайти не було з чого. Перший план r3 в архіві перезаписано другим планом того ж раунду — його `Стани`
  для F9 дослівно процитувати не можна.
- тип: gap
- урок: файл, який план змінює і який dev теж змінив, план читає таким, яким його має dev — його ролі й контроли йдуть у `Стани`
- зміна: replace · `.claude/agents/planner.md` § Do 3 (+ історії з § Do 2, 3, 6 → `.claude/rationale/planner.md`) — читати змінюваний файл як у dev замість трьох історій у тексті правил · −53 B
  ```diff
  -   (`attachments/`) — open them too; the `INDEX.md` caption is only a pointer (ISTL-7921: the planner and the QA
  -   cases repeated one wrong caption). No `design.md` on a UI ticket → say it under Open questions.
  -3. Read the code in the worktree the prompt names (Read / Grep / Glob). The BE: the WebStorm MCP
  -   (`projectPath: /home/ilya/WebstormProjects/ispeedtolead`; `.worktrees/**` is not indexed) or Grep in
  -   `ispeedtolead-be` / `istl-monorepo`.
  +   (`attachments/`) — open them too; the `INDEX.md` caption is only a pointer. No `design.md` on a UI ticket → say
  +   it under Open questions.
  +3. Read the code in the worktree the prompt names (Read / Grep / Glob); a file you change that dev changed
  +   too (`git -C <worktree> diff HEAD...origin/dev -- <file>`) is read as dev has it — the tree it lands in; its roles
  +   and controls go into Стани. (L-134) The BE: the WebStorm MCP
  +   (`projectPath: /home/ilya/WebstormProjects/ispeedtolead`; `.worktrees/**` is not indexed) or Grep in
  +   `ispeedtolead-be` / `istl-monorepo`.
  @@ § Do 3, кінець абзацу «The ticket's entries»
  -   the code answers is answered from the code, never left as «спитати <людину>». (ISTL-7958 `/titanium` →
  -   `NotFoundComponent`; ISTL-7796 a list fed from the BE enum, not from the options the plan removed.)
  +   the code answers is answered from the code, never left as «спитати <людину>».
  @@ § Do 6
  -   mockup, the BE, or today's app when we keep it), «не стосується», or a question. 22 returned bugs were a state
  -   nobody planned.
  +   mockup, the BE, or today's app when we keep it), «не стосується», or a question.
  ```
  `.claude/rationale/planner.md`:
  ```markdown
  ## L-134 — файл, який dev теж змінив, план читає як у dev
  ISTL-7918: гілка вже в dev і не ребейзиться на main, тож вкладок Buyer/Seller агента (ISTL-7906) у дереві плану, рев'ю
  й verify не було. Фікс F9 «ті самі фільтри — не перезавантажувати» не знав, що тип ліду живе поза фільтрами, і на dev
  вкладки агента перестали міняти список (QA, High, четвертий раунд). Код ляже в дерево dev — його план і читає.

  Звідки приклади, прибрані з § Do 2, 3, 6: ISTL-7921 — план і кейси повторили один хибний підпис скріншота; ISTL-7958
  `/titanium` вів у `NotFoundComponent`; ISTL-7796 — список із BE-енума, а не з опцій, які план прибрав; 22 повернені
  баги були станом, якого ніхто не спланував.
  ```
- спрацювало б: так — `git diff HEAD...origin/dev -- leads-list.component.ts` на базі r3 показує 26 рядків з
  `leadType` / `withLeadType` / `isAccountAgent` у тому самому файлі, де F9 ставить `return` на «той самий ключ»; обхід
  `Стани` → «роль» дає агента з вкладками, а тікет § 3 уже називає «lead type change». Звідси або тип у ключі, або,
  як F7, правка в коміті мержу з кейсом на dev. Той самий рядок закрив би й R2 F7 (retro-2, Втеча 6, «ловила б лише нова
  перевірка на змерженому дереві») — повтор класу.
- існуючий урок: немає. `planner.md` § Do 1 («the worktree is NOT the code before the change») — про власні коміти
  гілки, не про код dev; L-128 (читачі URL-ключа) — тип ліду не URL-ключ і в дереві гілки його не було.

## Регресійний QA-кейс для фіксу
`qa-cases.md` фікс-раунду:

```markdown
## TC<n> · P1 · AC8 — Агент: вкладки Buyer/Seller перезавантажують стрічку і при вимкненому «Hide on hold»
- Хто: агент на dev (роль `agent` серед `ilya-wholesaler2…14`, знайти read-only у `users`) — на гілці нема: вкладок
  Buyer/Seller (ISTL-7906 лише в dev) → прогін на змерженому дереві / на dev у /dev-close
- Кроки: 1440×900, /leads, фільтри не чіпати. 1. Вкладка Seller leads. 2. Вимкнути «Hide "on hold" and "sold out"»,
  дочекатися списку. 3. Клік «2» у барі. 4. Buyer leads. 5. Seller leads. 6. State = WY, потім Buyer leads.
- Екран: після 4 — картки покупців, «N leads found» = лічильник вкладки Buyer, підсвічено 1, URL без `page`; після 5 —
  картки продавців, число = лічильник Seller; після 6 — покупці у WY.
- Запит: на кожне перемикання вкладки рівно один POST /api/leads/all з `page: "1"`: крок 4 — `type: "buyer"`; крок 5 —
  без `type`; крок 6 — `state: WY` і `type: "buyer"`. Повторна емісія тих самих фільтрів без зміни вкладки запиту не шле.
- БД: `users.show_unholded` агента = `false` після кроку 2 (read-only find), повернути як було.
- Запис: змінює `users.show_unholded` тестового агента — через тумблер у застосунку, повернути наприкінці
```
Unit у тому ж раунді: друга однакова емісія фільтрів після `onLeadTypeChange` → один новий запит з новим типом.
