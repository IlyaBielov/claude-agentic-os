---
ticket: ISTL-7974
generated: 2026-11-09T12:34:01+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-09T12:33:05+00:00_

ISTL-7974 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: Завжди показувати класичний рядок фільтрів у AI-режимі пошуку LeadFeed
body: Зробити так, щоб в AI-режимі пошуку рядок фільтрів (State / County / Status, «More Filters») був видимий завжди, як у Classic-режимі, і прибрати мертвий код ISTL-7589.
   - Статус: Передісторія — ISTL-7589 (рядок лише після AI-пошуку з фільтрами) та ISTL-6992 (збережені фільтри в AI-режимі), обидва Done · гілки й PR немає, робота не розпочата.
   - Критерії приймання: 1) /leads, AI-режим, пошуку ще не було — рядок і «More Filters» видимі під AI-полем · 2) Перезавантаження з фільтрами в URL показує рядок з попередньо заповненими контролами · 3) Після AI-пошуку з фільтрами значення контролів збігаються з чипами · 4) Після AI-відповіді лише з search, «Clear all» чи пілюлі «All leads» рядок лишається · 5) Зміна значення вручну перезапускає запит, оновлює чипи й URL, текст в AI-полі не змінюється · 6) «More Filters» відкривається в AI-режимі й застосовує значення на Apply · 7) Скрол закріплює компактну панель з кнопкою «Filters» і лічильником; на телефоні (≤767 px) — плаваюча пілюля · 8) Перемикання AI/Classic не ховає й не скидає рядок і не лишає порожню картку · 9) Orders / MyCRM (/my-leads) — без візуальних змін · 10) Без нових помилок консолі, без overflow: hidden після закриття «More Filters» чи виходу зі сторінки.
   - Рішення: Технічно — `showClassicFilters` у search-filters.component.ts стає безумовним, `showCompactFilters`/`showFilterInputs`/`showFilterCard` лишити узгодженими, у `showFloatingActions` прибрати `!aiModeActive()`, зі search-filters.store.ts видалити `aiFiltersApplied`, зберегти очищення body.no-scroll.
context: none
🔴 signals: —
❓ uncertainties: 2
   1. Мокапа немає, а це UI-тікет (default: орієнтуватися на поточний вигляд Classic-режиму)
   2. Умови показу плаваючої пілюлі «як у Classic» не названі в тікеті (default: прочитати з коду `showFloatingActions` і зафіксувати в плані)
design: мокапа немає, вкладень немає
PR: none — not started
completeness: all green
gate: NEEDED (2 відкриті невизначеності)
artifacts: work/ISTL-7974/{ticket.md, research.md, attachments/INDEX.md}

## section: analysis
_updated: 2026-11-09T12:33:04+00:00_

### 3.1 Критичні сигнали
Немає: коментарів нема, у slack-sweep порожньо, PR немає.
### 3.2 Конфлікти скоупу
Немає. Опис і AC узгоджені; «Out of scope» (AI-промпт, ендпоінт, Orders/MyCRM) не суперечить AC 9.
### 3.3 Декларація невизначеностей
❓ Мокапа немає, а це UI-тікет — (жодного Figma-лінка чи вкладення). Recommendation: орієнтуватися на поточний вигляд Classic-режиму, для AI-режиму нових стилів не вигадувати.
❓ «Show the mobile floating Filters pill in AI mode under the same conditions as in Classic mode» — умови не названі в тікеті, лише в коді `showFloatingActions`. Recommendation: прочитати умови з коду і зафіксувати в плані.
### 3.4 Де живе контент
Уся суть в `## Description` (Context · Scope · Technical notes · AC 1–10). Поле Requirements — порожній шаблон (Business/Stakeholder/Solution), реальних вимог не містить.
### 3.5 Передісторія
Фіча виросла з ISTL-7589 (рядок фільтрів в AI-режимі лише після AI-пошуку з фільтрами, стан `aiFiltersApplied`) — його умовну логіку тікет прибирає; а також з ISTL-6992 (збережені фільтри в AI-режимі). Обидва Done.

## section: slack-sweep
_updated: 2026-11-09T12:33:00+00:00_

searched: 2026-11-09
queries: "ISTL-7974" · "classic filter AI search"
results: 22 (2 за ключем, 20 за назвою)
threads: 1
### Згадки (нові → старі)
- 2026-11-09 · #fe-code-review · **Dmytro Ovcharenko**: постить ISTL-7974 — «термінова задача»
- 2026-11-09 · #99-technical (тред) · **Dmytro Ovcharenko**: у AI-режимі до відповіді AI немає ряду State/County/Status, ховається й кнопка Filters у sticky-панелі та плаваюча Sort/Filter на телефоні; Saved filters видно (ISTL-6992); після відповіді з'являються всі фільтри — «бізнес логіка ui така», лінк на ISTL-7589
- 2026-11-09 · #99-technical (тред) · **Eugene Lohinov**: питає Sergey, чи це виправляли; пересилає Gene Blinkov: «major major problem - dont hide filters during AI search»

## section: summary
_updated: 2026-11-09T12:33:04+00:00_

→ Тікет знімає умовність ISTL-7589: рядок фільтрів завжди видимий в AI-режимі; потім видалити мертвий aiFiltersApplied зі store.

## section: description
_updated: 2026-11-09T12:33:05+00:00_

→ Опис повний: 10 AC, технічні нотатки з файлами; поле Requirements — порожній шаблон, його ігнорувати.

## section: dev-panel
_updated: 2026-11-09T12:33:05+00:00_

→ Dev-панель порожня: PR і гілок немає, роботу не розпочато.

## section: changelog
_updated: 2026-11-09T12:33:05+00:00_

→ Лише зміни виконавця 9 листопада (Dmytro Ovcharenko → Ilya Bielov); змістових правок опису немає.

## section: related
_updated: 2026-11-09T12:32:52+00:00_

→ Обидва пов'язані тікети Done: 7974 доробляє їхню умовну логіку до безумовної, блокерів немає, ризик — регресія в store/saved filters.

## section: related:ISTL-6992
_updated: 2026-11-09T12:32:52+00:00_

→ ISTL-6992 додав збережені фільтри в AI-режим; прямого перетину з AC немає, але setSavedFilters пише aiFiltersApplied, який тут видаляється.

Done; при чистці стору перевірити, що збережені фільтри в AI-режимі працюють як раніше.

## section: related:ISTL-7589
_updated: 2026-11-09T12:32:52+00:00_

→ ISTL-7589 дав умовний показ рядка фільтрів в AI-режимі; саме його aiFiltersApplied і умови ця задача видаляє як мертвий код.

7589 показував рядок лише після AI-пошуку з фільтрами; 7974 робить показ безумовним і прибирає стан aiFiltersApplied у SearchFiltersStore. Cleanup body.no-scroll з 7589 лишається. Закрито (Done), рішення застаріває.

## section: overall
_updated: 2026-11-09T12:34:01+00:00_

→ Терміновий фікс: у AI-режимі рядок фільтрів показувати завжди, як у Classic; гілка нова від main, критерії повні, блокерів нема.

- Привід — скарга Gene Blinkov (через Eugene Lohinov, #99-technical, 09.11): «dont hide filters during AI search»; Dmytro Ovcharenko (09.11) описав нинішню поведінку як логіку ISTL-7589 і сам виставив тікет терміновим — суперечності щодо результату нема, тікет Sergey Maystrenko її знімає.
- Мокапа нема: еталон — нинішній вигляд Classic-режиму (так і в критеріях).
- Умови плаваючої пілюлі на телефоні беремо з коду Classic (showFloatingActions) і фіксуємо в плані.
- Ризик — регресія збережених фільтрів ISTL-6992 і body.no-scroll; Orders / MyCRM мають лишитися без змін.
- Далі: /dev-plan.
