---
ticket: ISTL-7974
generated: 2026-11-10T07:09:26+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-10T07:08:42+00:00_

ISTL-7974 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: Завжди показувати класичний рядок фільтрів у AI-режимі LeadFeed
body: Зробити класичний рядок фільтрів (State/County/Status, «More Filters») завжди видимим в AI-режимі, як у Classic; після релізу #998 на dev губиться Status з AI-відповіді — це треба виправити.
   - Статус: PR #998 змерджено в dev 09.11 (коміт 7309ec843), у main ще ні · фіча поверх ISTL-7589 і ISTL-6992 · повернення: Oleksii Vasylenko 09.11 — Status з AI-відповіді не потрапляє у поле, чип і запит на dev.
   - Критерії приймання: 1) AI-режим без пошуку: рядок і «More Filters» видимі · 2) Перезавантаження з фільтрами в URL: контроли заповнені · 3) Після AI-відповіді значення контролів збігаються з чипами · 4) Після відповіді лише з search, «Clear all» і «All leads» рядок лишається · 5) Зміна значення перезапускає запит, оновлює чипи й URL, текст в AI-полі не чіпається · 6) «More Filters» відкривається й застосовує значення · 7) Скрол показує compact bar з Filters і лічильником, на ≤767 px — плаваюча піла · 8) Перемикання AI/Classic не ховає й не скидає рядок, без порожньої картки · 9) Orders/MyCRM без змін · 10) Без нових помилок консолі й без overflow: hidden.
   - Проблема: на dev запит «exclusive leads in Florida» дає лише чип Florida, поле Status порожнє, /api/leads/all без status; через URL status відновлюється; на prod працює.
   - Пул реквести: [#998](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/998) — перший PR : завжди показує класичний рядок фільтрів в AI-режимі.
   - Коментарі: Oleksii Vasylenko 09.11: змінює AC3 — Status з AI-відповіді губиться на dev.
context: none
🔴 signals: Oleksii Vasylenko 2026-11-09 — Status з AI-відповіді губиться на dev після #998 (повернення).
❓ uncertainties: 3
   1. Причина втрати status не підтверджена (гіпотеза: updateForm/istl-select writeValue → setFilters) (default: відтворити й перевірити порядок подій перед фіксом)
   2. Чи є на dev інша свіжа зміна, окрім #998 (default: порівняти dev з prod за комітами)
   3. Мобільний сценарій (375 px) AC7 після фіксу (default: окремий QA-кейс)
design: мокапа немає, 1 вкладення (ISTL-7974-FE-IMPACT.md, не скріншот)
PR: #998 MERGED → dev
completeness: all green
gate: NEEDED (🔴 повернення після релізу · 3 відкриті невизначеності)
artifacts: work/ISTL-7974/{ticket.md, research.md, attachments/INDEX.md}

## section: analysis
_updated: 2026-11-10T07:08:34+00:00_

### 3.1 Критичні сигнали
- 🔴 Oleksii Vasylenko, 2026-11-09: «Баг: на dev Status з AI-відповіді губиться (на prod працює)» — після PR #998 (merge-коміт 562662406) запит «exclusive leads in Florida» дає лише чип Florida, поле Status порожнє, `POST /api/leads/all` іде без status. Це повернення після релізу, тікет не готовий.
- Контроль: status через URL відновлюється коректно, губиться лише шлях AI-відповіді.

### 3.2 Конфлікти скоупу
- Немає. Баг прямо порушує Scope «Застосування AI-відповіді працює як зараз» та AC3.

### 3.3 Декларація невизначеностей
❓ Причина втрати status не підтверджена — гіпотеза: `updateForm()` (form.reset + patchValue) та асинхронний `writeValue` в istl-select записують порожнє значення назад через `form.valueChanges → store.setFilters` (`search-filters.store.ts:549`). — (коментар Oleksii: «гіпотеза, не підтверджено»). Recommendation: відтворити на живій формі та перевірити порядок подій перед фіксом.
❓ Чи це лише наслідок #998, чи є інша свіжа зміна на dev — («іншу зміну на dev повністю не виключено»). Recommendation: порівняти dev з prod за комітами.
❓ Ширину 375 px та роль (wholesaler/admin) баг зачіпає однаково — AC7 для телефону після фіксу потребує окремої перевірки. Recommendation: додати QA-кейс на мобільний.

### 3.4 Де живе контент
Вимоги — в Description (Context/Scope/AC 1–10); `Requirements` у custom fields порожній за змістом. Баг-репорт живе тільки в коментарі Oleksii. Вкладення — лише ISTL-7974-FE-IMPACT.md; мокапа немає, це не новий UI.

### 3.5 Передісторія
Побудовано поверх ISTL-7589 (рядок фільтрів у AI-режимі після відповіді з фільтрами, його умовну логіку aiFiltersApplied прибрано) та ISTL-6992 (збережені фільтри в AI-режимі). Баг-регресія введена PR #998 (коміт 7309ec843).

## section: slack-sweep
_updated: 2026-11-10T07:08:33+00:00_

searched: 2026-11-10
queries: "ISTL-7974" · "classic filter row LeadFeed"
results: 7 (7 за ключем, 0 за назвою)
threads: 1
### Згадки (нові → старі)
- 2026-11-09 · #99-technical · **Ilya Bielov**: анонс «Хот фіча» ISTL-7974 (@here)
- 2026-11-09 · #fe-code-review · **Dmytro Ovcharenko**: ISTL-7974 «термінова задача»
- 2026-11-09 · #99-technical (тред) · **Dmytro Ovcharenko**: у треді Eugene Lohinov (пересилає від Gene Blinkov: «major major problem - dont hide filters during AI search») Dmytro пояснив: після перемикання в AI-режим, поки AI не відповів, рядка State/County/Status немає; так само ховається Filters у compact-панелі та плаваюча Sort/Filter на телефоні; Saved filters видно (ISTL-6992); коли відповідь прийшла, фільтри з'являються — «бізнес логіка ui така» (ISTL-7589)
### Деплої (#istl-deploy)
- 2026-11-09 · DEV · згадка ISTL-7974 у GitHub Actions посту 15:22 IST (текст посту не отримано; поруч frontend dev-v1919/dev-v1921, monolith dev-v1209..1213)

## section: summary
_updated: 2026-11-10T07:08:34+00:00_

→ Тікет — це вже реліз #998, а реальна робота тепер — регрес: status з AI-відповіді губиться на dev (updateForm/istl-select, гіпотеза).

## section: comments
_updated: 2026-11-10T07:08:34+00:00_

→ Єдиний коментар — баг-репорт Oleksii 09.11 про втрату Status після #998; гіпотеза причини не підтверджена, не вважати її фактом.

## section: dev-panel
_updated: 2026-11-10T07:08:34+00:00_

→ PR #998 MERGED у dev (09.11), але у main гілки немає; фікс піде комітами на ту ж гілку.

## section: related
_updated: 2026-11-10T07:08:21+00:00_

→ Обидва пов'язані Done: 7974 — продовження 7589, що знімає його умову; блокерів і конфліктів скоупу немає.

Ризик: код 7589 (aiFiltersApplied, showClassicFilters, no-scroll) уже в main, його треба прибрати, не зламавши showCompactFilters/showFilterCard.

## section: related:ISTL-6992
_updated: 2026-11-10T07:08:21+00:00_

→ Тікет прямо дочищає ISTL-6992: 6992 лише додав saved filters в AI, а видимість рядка вже вирішувала 7589.

## section: related:ISTL-7589
_updated: 2026-11-10T07:08:21+00:00_

→ 7589 показав рядок у AI лише після відповіді з фільтрами; 7974 знімає цю умову і видаляє aiFiltersApplied та його скиди.

Саме 7589 ввів aiFiltersApplied у SearchFiltersStore і body.no-scroll cleanup (cleanup лишається за scope). Done, рішення застаріває повністю.

## section: overall
_updated: 2026-11-10T07:09:26+00:00_

→ Повернення: після #998 на dev Status з AI-відповіді не доходить до поля, чипа й запиту — знайти причину й докомітити фікс у ту ж гілку.

- Гілка feature/ISTL-7974-always-show-classic-filter-row уже в dev (не в main): фікс — новий коміт поверх неї, далі повторний /dev-merge; без rebase.
- Повернення R1: Oleksii Vasylenko, 09.11, Jira — «exclusive leads in Florida» дає лише чип Florida, Status порожній; через URL відновлюється; на prod працює. Отже регресія, найімовірніше, наша (#998 прибрав умову aiFiltersApplied з ISTL-7589 — рядок тепер рендериться до відповіді AI і може перезаписати status).
- Причина не підтверджена: спершу відтворити на http://localhost:4201 і порівняти порядок подій (updateForm / writeValue селекта → setFilters).
- Slack: Gene Blinkov (через Eugene Lohinov, #99-technical) — ініціатор, «не ховати фільтри під час AI-пошуку»; Dmytro Ovcharenko (#fe-code-review, 09.11) позначив задачу терміновою й описав стару поведінку. Суперечностей щодо того, що бачить користувач, немає.
- Перевірити також мобільний compact bar (≤767 px) після фіксу.
