---
ticket: ISTL-7856
generated: 2026-10-22T11:08:59+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-22T07:17:11+00:00_

ISTL-7856 · Task · FE In progress · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: Миттєві підказки пошуку в лід-фіді без мигання панелі
body: Потрібно прискорити підказки пошуку (istl-search): панель не закривається під час набору, рядки оновлюються на місці, результати з'являються майже миттєво. Робота лише на FE; бекенд, ранжування і візуальний редизайн поза скоупом.
   - Статус: Тікет створено 2026-10-21, у роботі; гілок, комітів і PR немає. Передісторія: поверх ISTL-7398 (еластик-підказки, Done) і ISTL-7632 (обмеження висоти панелі, Done).
   - Критерії приймання: 1) Під час набору при фокусі панель не закривається і не відкривається, немає блимання чи анімації входу між натисканнями · 2) Панель закривається лише при втраті фокуса, Escape або після застосування підказки, recent search чи пошуку · 3) Раніше отримані запити (напр. Backspace) показуються одразу без мережі; для нового запиту рядки з'являються не пізніше ~100 мс після відповіді · 4) Анімація відкриття відбувається лише при першому відкритті, ≤ ~100 мс, без затримки каскаду рядків · 5) Те саме перевірено на iOS Safari та Android Chrome без додаткової затримки · 6) Клавіатурна навігація, Recent Searches, Enter по Combined і наявні тести istl-search.component.spec.ts проходять.
context: none
🔴 signals: —
❓ uncertainties:
   1. AC3 плутає два інтервали («keystroke→старт запиту» і «відповідь→рендер», ≤ ~100 мс) (default: ≤ ~50 мс кожен, зафіксувати в плані)
   2. AC5 потребує реальних iOS/Android пристроїв (default: ручна перевірка людиною, не автотест)
   3. Кеш «для недавніх запитів»: розмір, інвалідація, спільність між filters-search і istl-select-mobile не задані (default: обмежений in-memory кеш у search-suggestions.service.ts, ключ — нормалізований запит, до перезавантаження)
   4. UI-тікет без макета, лише референс rozetka.com.ua (default: візуал не міняти, тривалості добирати за AC4)
   5. Поле Requirements порожнє (лише заголовки) (default: Description — єдине джерело)
design: мокапа немає, 0 QA-скріншотів
PR: none — not started
completeness: all green
gate: NEEDED (5 відкритих невизначеностей)
artifacts: work/ISTL-7856/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-22T11:08:59+00:00_

### 2026-10-22T10:59:25+03:00 — plan gate decisions
- Порожня відповідь для нового тексту: відкрите питання до Sergey Maystrenko (чекаємо).
- AC5 (iOS Safari / Android Chrome) → later: QA перевіряє на stage після мерджу; у FE-Impact про це сказати. Телефонний e2e (375×667, тапи) лишається як доказ поведінки, не як закриття AC5.
- AC6: три наявні тести istl-search.component.spec.ts (:1135, :1161, :733) переписуються під нову поведінку; решта файлу не чіпається.
- Кнопка × при фокусі: очищає поле, фокус лишається, панель показує Recent Searches (не закривається).

### 2026-10-22T11:17:35+03:00 — Sergey Maystrenko (Slack DM), відповідь на відкрите питання плану
- Набраний текст без жодної підказки: панель НЕ закривається, а показує Recent Searches — так само, як при кліку в порожнє поле. Референс — rozetka.com.ua. Це замінює варіант A і правило ISTL-7398 «A typed query with no suggestions opens no panel». Ilya підтвердив («+»).

### 2026-10-22T13:38:37+03:00 — user (after manual test)
- AC5: перевіряємо мобільну версію в браузері (Playwright-емуляція iPhone/WebKit і Pixel/Chrome + e2e FLOW-05); реальні iOS Safari / Android Chrome — QA на девайсах. Замість «AC5 → later».
- AC2: довести в браузері через playwright-cli кожен шлях закриття явно (втрата фокуса, Escape, застосування підказки, recent, пошуку) і що набір не закриває — не «≈ за словами».

### 2026-10-22T13:55:27+03:00 — user (manual test)
- Поки йде запит і для тексту ще немає рядків: панель відкривається одразу і показує скелетони під «Instant Results» (Recent нижче); рядки замінюють скелетон на місці; панель зі старими рядками лишає їх (AC1).
- Підсвічення рядка Recent — на всю ширину рядка разом із ×; × — білий чип на підсвіченому рядку (CSS був до тікета, виправляємо на прохання).

### 2026-10-22 — user (mid-implement)
Пошук лідів не в реальному часі: набір не оновлює список; застосування лише на втрату фокуса, Escape, Enter, кнопку Search, вибір підказки чи Recent.

## section: analysis
_updated: 2026-10-22T07:16:30+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів нуль, статус «FE In progress», reopen-ів немає, PR-ів немає.

### 3.2 Конфлікти скоупу
Немає. Скоуп чіткий: лише FE, без змін бекенду, ранжування та візуального редизайну. Тільки напруга між пунктом 3 («shorter or no debounce») і AC3 («для нового запиту ≤ ~100 мс після відповіді»): кількісно виміряти можна лише частину шляху, бо 300 мс бекенду не залежать від FE.

### 3.3 Декларація невизначеностей
❓ AC3 каже «no later than ~100 ms after the suggestions response arrives (time from keystroke to request start + time from response to render)» — формулювання плутає два інтервали (до старту запиту і від відповіді до рендеру) — (неоднозначне формулювання). Recommendation: трактувати як «keystroke → старт запиту» + «відповідь → рендер», кожен ≤ ~50 мс, і зафіксувати це в плані.
❓ AC5 вимагає перевірки на реальних iOS Safari та Android Chrome — (агент/CI не має реальних пристроїв). Recommendation: перевірку робить людина; у плані позначити як ручний крок, а не автотест.
❓ «Caching results for recent queries … in this session» — не сказано про розмір кешу, інвалідацію та спільність між хостами (filters-search і istl-select-mobile) — (неоднозначне формулювання). Recommendation: кеш в пам'яті сервісу `search-suggestions.service.ts`, обмежений за розміром, живе до перезавантаження сторінки, ключ — нормалізований запит.
❓ UI-тікет без макета — (Figma-лінків і вкладень немає; лише референс rozetka.com.ua). Recommendation: візуал не міняти (redesign поза скоупом), еталон — поточна панель; тривалості анімацій добирати за AC4 (≤ ~100 мс).
❓ Поле Requirements містить лише порожні заголовки Business/Stakeholder/Solution — (реальна вимога лише в Description). Recommendation: вважати Description єдиним джерелом.

### 3.4 Де живе контент
Весь зміст у `## Description`: Context, Scope (5 пунктів), Out of scope, Technical notes, 6 критеріїв приймання. Кастомні поля порожні. Файли: `ispeedtolead-fe/src/app/shared/ui/form/istl-search/` та `src/app/core/services/search-suggestions.service.ts`. Інваріант з Technical notes: наявний guard `cachedQuery` має працювати, щоб Enter не застосовував застарілі рядки.

### 3.5 Передісторія
Побудовано поверх ISTL-7398 (оригінальні еластик-підказки, Done) та ISTL-7632 (обмеження висоти панелі, Done) — їхню клавіатурну навігацію, aria-activedescendant, Recent Searches і Combined-Enter не можна зламати. Гілок, комітів і PR-ів по ISTL-7856 ще немає (git.md: NEW).

## section: slack-sweep
_updated: 2026-10-22T07:16:31+00:00_

searched: 2026-10-22T10:18:00+03:00
queries: "ISTL-7856" · "search suggestions flicker"
results: 21 raw hits (1 за ключем — лише Jira-бот, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- ~ 2026-09-23 · #announcements · **Viktor** (бот Build Trap): питає Yevhen, яка базова «time-to-first-lead» для «Elastic search suggestions» і яка ціль — без відповіді в пошуку
- ~ 2026-09-23 · #announcements · **Yevhen Chernyshov**: реліз мобільного 2.0.4 — «[HOT FEATURE] Improve elastic search suggestions»: вводиш текст і одразу бачиш, скільки лідів збігається (мобільний клієнт, не FE)

## section: summary
_updated: 2026-10-22T07:16:30+00:00_

→ Чисте FE-прискорення istl-search: тримати панель відкритою, оновлювати рядки in-place, кеш і коротші анімації; AC3 і мобільна перевірка нечіткі.

## section: description
_updated: 2026-10-22T07:16:30+00:00_

→ Опис повний і конкретний (скоуп, out of scope, 6 AC), але AC3 про ~100 мс сформульовано плутано.

## section: custom-fields
_updated: 2026-10-22T07:16:30+00:00_

→ Кастомні поля порожні (Requirements — лише заголовки), усе живе в Description.

## section: comments
_updated: 2026-10-22T07:16:30+00:00_

→ Коментарів немає — жодних уточнень чи змін скоупу після створення 2026-10-21.

## section: dev-panel
_updated: 2026-10-22T07:16:30+00:00_

→ PR-ів і гілок немає — роботу ще не розпочато в git.

## section: changelog
_updated: 2026-10-22T07:16:30+00:00_

→ Лише призначення на Ilya Bielov (2026-10-21) і 2 переходи статусу — змін змісту не було.

## section: git
_updated: 2026-10-22T07:16:35+00:00_

→ чистий старт: гілок, комітів і PR із ключем немає — нова гілка feature/ISTL-7856-make-lead-feed-search-suggestions від origin/main.

## section: slack
_updated: 2026-10-22T07:16:31+00:00_

→ поза Jira тікет не обговорювали; є лише мобільний реліз 2.0.4 «Improve elastic search suggestions» — та сама фіча на мобільному, не FE.

За ключем — тільки DM-сповіщення Jira-бота. Деплоїв із ключем немає. Прод-помилки за добу не зачіпають ендпоінти підказок пошуку.

## section: overall
_updated: 2026-10-22T07:17:08+00:00_

→ чиста FE-оптимізація istl-search: панель без мигання, кеш підказок, коротка анімація; невизначеності закрито дефолтами, AC5 — на Plan.

1. AC3: розбити на два інтервали в плані, заміряти perf.sh до/після.
2. AC5 (iOS Safari / Android Chrome): реальних пристроїв агент не має — спосіб доказу вирішується на Plan-гейті.
3. Кеш: обмежений in-memory у search-suggestions.service.ts, ключ — нормалізований запит.
4–5. Візуал не міняємо; Description — єдине джерело.
Далі: worktree + /dev-plan.
