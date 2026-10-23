---
ticket: ISTL-7799
generated: 2026-10-09T12:20:03+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-09T12:11:57+00:00_

parse: FULL (first parse)
title: Wrong error message shown on Target Area step when saving subscription
body: На кроці Target Area кнопка Continue показує «Select at least one county», хоча округи вибрані. Треба показувати помилку, що відповідає справжній причині збою.
   - Статус: Тікет створено 2026-10-09, роботу не почато (PR і гілок немає), передісторії немає.
   - Проблема: Continue показує «Select at least one county» при вибраних Adair і Barren (Kentucky). Реальна причина — POST /api/subscriptions повертає `{message: "Automatch owner was removed"}`, а фронтенд підміняє її текстом валідації округів.
   - Критерії приймання: Помилка для користувача відповідає причині збою. Якщо у відповіді API є `message`, показати зрозумілий текст для цього випадку або загальний fallback, але не помилку валідації округів.
context: none
🔴 signals: —
❓ uncertainties: 3
   1. Який текст показувати, коли API повертає message? (default: показувати message з відповіді як є, а без нього — загальний fallback)
   2. Де показується помилка: тост чи інлайн? (default: як інші помилки збереження підписки на цьому кроці, без текстів валідації округів)
   3. Чи це чисто FE-фікс, якщо причину «Automatch owner was removed» повертає BE? (default: лише FE-обробка помилки, BE не чіпати)
design: мокапа немає, QA-скріншотів немає
PR: none — not started
completeness: all green
gate: NEEDED (3 відкриті невизначеності)
artifacts: work/ISTL-7799/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-09T12:20:03+00:00_

### 2026-10-09T15:20:03+03:00 — research gate
Текст: message з BE як є, без нього — загальний fallback · Місце: як інші помилки збереження підписки на кроці · Скоуп: тільки FE, BE не чіпаємо

## section: analysis
_updated: 2026-10-09T12:11:24+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів немає, тікет створено сьогодні (2026-10-09), reopen-ів немає.

### 3.2 Конфлікти скоупу
Немає. Єдине джерело вимог — Bug Description, суперечностей з іншими полями чи коментарями нема.

### 3.3 Декларація невизначеностей
❓ Який текст показувати, коли відповідь API містить `message`? — «show a clear text for this case or a generic fallback» не фіксує формулювання. Recommendation: показувати `message` з відповіді як є, а за його відсутності — загальний fallback; окремого перекладу для «Automatch owner was removed» не вводити.
❓ Де саме показується помилка: тост чи інлайн під полем країв/округів? — у тікеті не сказано. Recommendation: так само, як інші помилки збереження підписки на цьому кроці, але без текстів валідації округів.
❓ Це чисто FE-фікс? — причина «Automatch owner was removed» (POST /api/subscriptions) йде з BE, скріншотів і PR немає. Recommendation: лише FE-обробка помилки; BE-поведінку не чіпати.

### 3.4 Де живе контент
Description порожній. Вся суть — у кастомному полі Bug Description: крок Target Area, Continue показує «Select at least one county» при вибраних Adair і Barren (Kentucky), хоча реальний збій — відповідь POST /api/subscriptions `{message: "Automatch owner was removed"}`. Очікування: помилка відповідає причині, не валідації округів. Критеріїв приймання, мокапів і вкладень немає.

### 3.5 Передісторія
Немає зв'язаних тікетів, PR і комітів (git.md: decision NEW). Гілки на кроці Target Area / AutoMatch — предмет ISTL-7793 у кеші, але прямого зв'язку в Jira немає.

## section: slack-sweep
_updated: 2026-10-09T12:11:25+00:00_

searched: 2026-10-09T15:13:00+03:00
queries: "ISTL-7799" · "target area error subscription"
results: 22 (2 за ключем, 20 за назвою)
threads: 1
### Згадки (нові → старі)
- 2026-10-09 · #99-technical (тред «Хто зламав на деві?») · **Danylo Lozenko**: заводить тікет на прохання Ilya «щоб правильну помилку з бекенда показуть на фронті»; у треді: AutoMatch-програма, чий власник видалений з БД, при Save на Target Area кидає помилку, в Network пише, що «овнера програми немає» (Dmytro Ovcharenko); з живим юзером усе ок
- 2026-10-09 · #99-technical (той самий тред) · **Vladimir Timonin**: на деві об'єкти видаляються з БД без каскаду, тому програма без юзера — норма для dev; на проді можлива лише як наслідок диверсії; **Sergey Maystrenko**: на проді юзер може сам видалити акаунт, тож кейс реальний
- 2026-10-09 · #99-technical (той самий тред) · **Sergey Maystrenko**: «то може писати щось інше в помилці?» — Ilya: «Можна»; каскадне видалення в Mongo відкинули (Vladimir: «в коді можна», але втрачається історія)

## section: summary
_updated: 2026-10-09T12:11:24+00:00_

→ FE ловить будь-яку помилку POST /api/subscriptions і мапить її на «Select at least one county»; фікс — показати message або fallback.

## section: description
_updated: 2026-10-09T12:11:24+00:00_

→ Description порожній, вся суть у Bug Description; критеріїв приймання немає.

## section: custom-fields
_updated: 2026-10-09T12:11:24+00:00_

→ Bug Description задає очікування, але не формулювання тексту — його доведеться вибрати самому.

## section: comments
_updated: 2026-10-09T12:11:24+00:00_

→ Коментарів немає — уточнень від репортера (Danylo Lozenko) поки нема.

## section: dev-panel
_updated: 2026-10-09T12:11:24+00:00_

→ PR і гілок немає — робота не почата, гілка буде нова від origin/main.

## section: changelog
_updated: 2026-10-09T12:11:25+00:00_

→ Лише 2 переходи статусу, змістовних правок немає — тікет свіжий і стабільний.

## section: git
_updated: 2026-10-09T12:11:31+00:00_

→ чистий старт: слідів у git немає, нова гілка feature/ISTL-7799-wrong-error-message-shown-target від origin/main

## section: slack
_updated: 2026-10-09T12:11:31+00:00_

→ баг відтворюється лише на програмі з видаленим власником; BE уже віддає зрозумілу причину, FE має показати її замість загального тексту

Тред #99-technical 2026-10-09: з живим юзером Save на Target Area працює (Danylo). На деві програма без власника — наслідок видалення без каскаду, на проді юзер може сам видалити акаунт (Sergey), тож кейс реальний. Каскадне видалення відкинули — фікс суто у тексті помилки на FE.

## section: overall
_updated: 2026-10-09T12:11:48+00:00_

→ малий FE-баг: обробник помилки Save на Target Area підміняє будь-який збій POST /api/subscriptions текстом «Select at least one county»; показати message з BE

Причина відома й відтворювана: AutoMatch-програма з видаленим власником (на dev — без каскаду, на проді юзер може видалити акаунт сам), BE повертає «Automatch owner was removed». Відкрите лише формулювання (як є чи людський текст) і місце показу — відповідь за замовчуванням: message з відповіді, інакше загальний fallback, у тому ж місці, де інші помилки збереження. BE не чіпаємо. Для перевірки на dev потрібна програма без власника — мокати відповідь через page.route, а не писати в БД.
