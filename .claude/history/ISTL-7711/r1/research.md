---
ticket: ISTL-7711
generated: 2026-10-15T09:49:23+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-15T09:17:40+00:00_

ISTL-7711 · Task · FE In progress · Dmytro Ovcharenko → Ilya Bielov
parse: FULL (first parse)
title: [Refactor&Optimization] Dead code and dependencies: unreachable files, unused npm packages, semver updates, tooling majors, firebase 12, bookmarks-leads, unreferenced new code
body: Прибрати недосяжний код і оновити залежності FE кількома малими PR (7 кроків у порядку виконання), без видимих змін для користувача.
   - Статус: роботи ще не почато (git: 0 гілок, 0 комітів, 0 PR) · передісторія: план Refactor&Optimization, спирається на ISTL-7622 (Done — angular2-text-mask, @firebase/messaging, MyHammerConfig уже прибрано) · блокує ISTL-7712, ISTL-7713, ISTL-7717 (кроки 1–2 мають закритися до 7713/7717) · пов'язані ISTL-7710 (Code review, той самий main-routing.module.ts) і ISTL-7702 (FE In progress, теж чіпає package.json)
   - Критерії приймання: (1) для кожного видаленого шляху grep по src без специфікацій дає 0 живих збігів · (2) subscription-cards і micro-survey-widget: 0 збігів поза власними папками, рішення з автором/таскою записано в тікеті · (3) підтвердження продукту щодо /bookmarks-leads; якщо видалено — чанка немає, /bookmarks-leads показує 404 · (4) zod, crypto-js, memoize-one: 0 у package.json і 0 слідів у dist до і після · (5) npm audit до/після для кожного PR із package.json (зараз 11 high / 3 critical), prettier-eslint, protobufjs і @grpc/grpc-js зникають після відповідних кроків · (6) patch для ngx-material-timepicker застосовується при npm ci · (7) pre-commit запускає eslint і prettier · (8) push-сповіщення на testing-1 працюють (дозвіл, токен, foreground, service worker, webview) · (9) ng build --stats-json: розміри чанків не більші, розмір чанка з firebase/messaging записано · (10) npm ci, build:prod, lint, test зелені після кожного PR · (11) smoke на testing-1: signup, issue-create refund, admin provider, event-balance-packages, subscription2, premium2, upsells, Amplitude, Uploadcare, driver.js, GrowthBook, сокети, Intercom
   - Рішення: Out of scope — flag-based-preloading (ISTL-7710), lead-card-old і *-old, auto-match-signup (живий), TypeScript 7, ckeditor5/@syncfusion, swiper (ISTL-7702)
context: none
🔴 signals: —
❓ uncertainties: 5
   1. subscription-cards і micro-survey-widget: wire up, keep чи delete? (default: delete subscription-cards після підтвердження власника; micro-survey-widget — спершу узгодити з власником гілки coupon-club)
   2. Чи є зовнішні посилання на /bookmarks-leads (емейли, support, Intercom)? (default: перевірити Amplitude/GA за 90 днів; крок 3 не починати без підтвердження продукту)
   3. eslint 10 / vitest 5 / prettier-eslint 17: брати в роботу чи відкласти? (default: deferred окремими тікетами; prettier-eslint@17 лише якщо закриває high в audit)
   4. Порядок володіння package.json (ISTL-7702 теж його чіпає) (default: кроки 1–3 першими, пакетні кроки 4–7 після мержу ISTL-7702)
   5. @angular/* 22.2 у тому самому PR, що й крок 5, чи окремо? (default: окремий PR)
design: мокапа немає (немає ні Figma, ні вкладень; тікет не UI)
PR: none — not started (PR #884 у dev-панелі належить ISTL-7698, не цьому тікету)
completeness: all green
gate: NEEDED (≥1 open uncertainty: 5 відкритих питань до власників/продукту/FE lead)
artifacts: work/ISTL-7711/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-15T09:49:23+00:00_

### 2026-10-15T09:19:45Z — research gate decisions
- /bookmarks-leads (крок 3): чекати підтвердження продукту; кроки 1–2 першими
- package.json: кроки 1–3 першими, пакетні кроки 4–7 окремими PR після мержу ISTL-7702
- subscription-cards / micro-survey-widget: видалити після підтвердження власників (micro-survey-widget — узгодити з автором coupon-club)
- за замовчуванням: eslint 10 / vitest 5 / prettier-eslint 17 відкладено окремими тікетами; @angular/* 22.2 — окремий PR

### 2026-10-15T09:49:23Z — plan gate decisions
- micro-survey-widget: видалити в раунді 1 (власник — Ilya, ISTL-7537); FOCUS_REVEAL-рядок і it.each у hide-on-scroll.service.spec.ts ідуть разом; REMOVED у coupon-club-landing, MODIFIED у search-filters
- subscription-cards: dev-only (Dmytro Ovcharenko, 83e5c985f / 8adefd445, PRDT-49) — у FE-IMPACT записати, з цієї гілки не видаляти, не чіпати в merge-коміті
- /bookmarks-leads: Ilya питає Dmytro/PM зараз; крок 8 — раунд 2 на цій же гілці після відповіді й мержу раунду 1
- план затверджено: раунд 1 = кроки 1–2 одним PR із трьома комітами; measure: needed (bundle; wholesaler /leads, guest /auth/login)

## section: analysis
_updated: 2026-10-15T09:16:54+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів нуль, reopen-ів нуль, слів-сигналів (wait/blocked/revert) у тікеті немає. Тікет — Task у статусі `FE In progress`, виконавець Ilya Bielov (призначено 2026-09-28).

### 3.2 Конфлікти скоупу
Явного конфлікту AC і Notes немає. Але є нестиковки, які треба тримати в голові:
- Тікет — це 7 окремих PR (кроки 1–7), а не один. Кроки 4→5→6→7 торкаються package.json по черзі; крок 3 і ISTL-7710 редагують один файл `main-routing.module.ts`; крок 7 і `main.component.ts` перетинаються з ISTL-7697/7693 (обидва Done).
- AC посилаються на «sub-task 55 / 58 / 59 / 44» — це номери з плану, не ключі Jira; у тікеті сабтасків немає (0), тож прив'язки до реальних тікетів немає.
- Крок 6 пропонує eslint 10 / vitest 5 «або окремі тікети, або deferred» — рішення за FE lead, а не за виконавцем.

### 3.3 Декларація невизначеностей
❓ Що робити з `subscription-cards` і `micro-survey-widget`: wire up, keep чи delete — (Open question у тікеті; потрібен автор/таска з `git log`). Recommendation: delete `subscription-cards` після підтвердження власника; `micro-survey-widget` — спершу узгодити з власником гілки coupon-club.
❓ Чи ведуть зовнішні посилання на `/bookmarks-leads` (емейли, support, Intercom) — (AC 3 вимагає підтвердження продукту; без нього не видаляти). Recommendation: перевірити Amplitude/GA за 90 днів; до відповіді крок 3 не починати.
❓ eslint 10 / vitest 5 / prettier-eslint 17: брати в роботу чи deferred — (Open question для FE lead). Recommendation: deferred, окремими тікетами, окрім prettier-eslint@17 якщо закриває high в audit.
❓ Порядок і власник package.json цього спринту — (ISTL-7702 `FE In progress` теж чіпає package.json, swiper). Recommendation: кроки 1–3 першими (не чіпають package.json), пакети лише після мержу ISTL-7702.
❓ Чи `@angular/*` 22.2 іде в той самий PR, що й крок 5 — («same PR or a separate one»). Recommendation: окремий PR.
❓ Ролі/доступ: не стосується. Мокапа немає — тікет не UI.

### 3.4 Де живе контент
`## Description` повний (Context, Changes 1–7, Out of scope, Technical notes, Dependencies). Поле `Acceptance criteria` містить 11 пунктів; `Requirements` (Business/Stakeholder/Solution) — лише порожні мітки. Вкладень, Figma, коментарів немає. Опис редагувався 2026-09-29 (Dmytro Ovcharenko) — AC і description уточнено до призначення; актуальна версія в ticket.md.

### 3.5 Передісторія
Тікет — частина плану Refactor&Optimization від Dmytro Ovcharenko. Спирається на ISTL-7622 (Done: уже прибрано angular2-text-mask, @firebase/messaging, MyHammerConfig), ISTL-7639 (amplitude pinned exact), ISTL-7698 (Done, PR #884 — index.html cleanup; це чужий тікет, не наш PR). Блокує ISTL-7712, ISTL-7713, ISTL-7717 (кроки 1–2 мають закритися до 7713/7717). Пов'язані: ISTL-7710 (Code review, спільні файли), ISTL-7702 (FE In progress, видаляє @fortawesome і swiper), ISTL-7705 (hub-type-filter може вже видалено). У git слідів немає: гілки/коміти/PR відсутні (decision NEW).

## section: slack-sweep
_updated: 2026-10-15T09:17:04+00:00_

searched: 2026-10-15T09:20:00Z
queries: "ISTL-7711" · "dead code unreachable"
results: 25 (5 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план перф-епіку по виконавцях — у Ilya 7711 (dead code) другий після 7696; Andrii бере 7712 і 7713 лише після мержу 7711; Firebase 12 з 7711 робиться після мержу shell-гілки Andrii (main.component.ts); 7717 стартує після мержу 7699, 7700, 7708 і 7711; package.json правлять по черзі, кожен PR мержиться одразу.
- За назвою («dead code») — усі 20 хітів про інше (ISTL-5424, Game Mode, Amplitude, фільтри); жодного не лишено.

## section: summary
_updated: 2026-10-15T09:16:54+00:00_

→ Парасолька з 7 окремих PR (чистка мертвого коду, 2 рішення, пакети, firebase 12), а не одна зміна; роботи ще не почато (git: 0 комітів).

## section: description
_updated: 2026-10-15T09:16:54+00:00_

→ Опис повний і конкретний; ризик — числа/шляхи верифіковані на dev bbc557a58 від 2026-09-25, перед видаленням кожен шлях перегрепати.

## section: custom-fields
_updated: 2026-10-15T09:16:54+00:00_

→ 11 AC, але посилаються на «sub-task 55/58/59/44» з плану, не на ключі Jira; AC 3 і 2 потребують рішення людей, а не коду.

## section: dev-panel
_updated: 2026-10-15T09:16:54+00:00_

→ Єдиний PR у панелі (#884) — це ISTL-7698, не наш; для ISTL-7711 роботи в git ще немає.

## section: changelog
_updated: 2026-10-15T09:16:54+00:00_

→ Лише правка опису/AC 2026-09-29 і передача Ilya 2026-09-28; змісту після призначення не змінювали.

## section: related
_updated: 2026-10-15T09:16:54+00:00_

→ Зв'язки про порядок: крок 3 і ISTL-7710 ділять main-routing.module.ts, пакети — package.json з ISTL-7702; мерж послідовно, не паралельно.

## section: git
_updated: 2026-10-15T09:17:13+00:00_

→ Слідів у git немає — нова гілка від origin/main; index.html уже почищено в PR #884 (ISTL-7698), тут скоуп — залежності й файли.

**#884** `feature/ISTL-7698-index-html-cleanup-dead-scripts` змержено в dev 2026-10-05 — нечіткий збіг, але він визначає межу: мертві скрипти index.html вже зняті, повторювати не треба.
Гілок, комітів і PR з ключем 7711 — нуль, тож нічого продовжувати й нічого воскрешати.

## section: slack
_updated: 2026-10-15T09:17:13+00:00_

→ Dmytro 2026-09-29: на мерж 7711 чекають Andrii (7712, 7713) і 7717; Firebase 12 — лише після мержу shell-гілки Andrii (main.component.ts).

Три наслідки для плану: (1) 7711 блокує чужі тікети — тягнути не можна; (2) Firebase 12 у цьому тікеті залежить від main.component.ts, яку править shell-гілка Andrii (7697+7693) — перевірити, чи вона вже в dev, інакше цю частину відкласти; (3) package.json правлять по черзі — PR мержиться одразу, без накопичення.
Хіти за назвою фічі («dead code») усі про інше; поза цим планом тікет у Slack не обговорювали. Деплоїв з ключем і прод-помилок по ендпоінтах тікета немає — тікет ендпоінтів не чіпає.

## section: overall
_updated: 2026-10-15T09:17:41+00:00_

→ 7 малих PR, яких чекають 7712/7713/7717; з 5 відкритих питань блокують лише /bookmarks-leads (продукт) і черга package.json з ISTL-7702.

Тікет — не фіча, а серія чисток; користувач нічого не побачить, тож перевірка — build/lint/test/audit до-після та smoke на testing-1, не e2e-сценарії. Що справді відкрито, за вагою: (1) крок 3 /bookmarks-leads не починати без слова продукту (Dmytro/PM); (2) package.json правлять по черзі — кроки 4–7 після мержу ISTL-7702, інакше конфлікт у dev; (3) Firebase 12 залежить від main.component.ts, яку править shell-гілка Andrii (7697+7693) — перевірити в dev перед кроком; (4) subscription-cards / micro-survey-widget — спитати власників, дефолт: видалити з підтвердженням; (5) eslint 10 / vitest 5 — відкласти, це не блокер. Наступний крок: /dev-workspace на новій гілці від origin/main, кроки 1–2 першими — саме їх чекає Andrii.
