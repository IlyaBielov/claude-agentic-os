---
ticket: ISTL-7699
generated: 2026-10-12T08:05:57+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-12T07:22:06+00:00_

ISTL-7699 · Task · FE In progress · Dmytro Ovcharenko → Ilya Bielov
parse: FULL (first parse)
title: [Refactor&Optimization] Self-host fonts: drop Roboto/Montserrat, serve Poppins/Inter locally, make Typekit non-blocking
body: Прибрати Roboto і Montserrat, віддавати Poppins та Inter зі свого домену, зняти Google Fonts і зробити Typekit неблокуючим. PR змержено в dev, але QA повернув тікет: у Stripe лишився Google-шрифт.
   - Статус: PR #885 змержено в dev 2026-10-07, гілка `feature/ISTL-7699-self-host-fonts` (3 коміти) ще не в main · лейбл Reopen · QA 2026-10-12 підтвердив hashed woff2 з immutable-кешем, два preload, нуль Typekit, Roboto і Montserrat · блокується ISTL-7698 (STG), блокує ISTL-7717, суміжні ISTL-7708 і ISTL-7700.
   - Критерії приймання: у `src` нема Roboto і Montserrat (крім Roboto Mono) · у мережі нема family=Roboto/Montserrat · візуальна перевірка Material, deal-predictor і event-balance-packages · на холодному старті нема запитів до fonts.googleapis.com / fonts.gstatic.com, два preload · Lighthouse mobile на /leads до/після · `build:prod` проходить бюджети · нема стрибка верстки · Bebas без FOIT · lint і тести зелені.
   - Проблема: `stripe-fonts.ts:9` передає Stripe Elements `cssSrc` на fonts.googleapis.com, тож на /coupon-club-checkout три запити до Google; AC 4 через це не закрито, а grep з AC 1 дивиться лише `.scss`/`.html`.
   - Варіанти фіксу: same-origin CSS з посиланням на наші hashed `media/*.woff2` · або прибрати `cssSrc`, і форма піде в системний шрифт.
   - Пул реквести: [#885](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/885) — перший PR: self-host Poppins і Inter, заміна Roboto/Montserrat на Poppins, preload після білда.
context: none
🔴 signals: QA 2026-10-12 (Karmanov.artem0102) — Stripe досі тягне Poppins із Google на 6 типах сторінок; «AC 4 нельзя засчитать».
❓ uncertainties: 6
   1. Доробляти Stripe `cssSrc` у цьому тікеті чи виносити окремо? (default: тут, комітом поверх тієї ж гілки)
   2. Як прибрати Google зі Stripe? (default: same-origin CSS на наші hashed woff2)
   3. Чи покриває правка всіх споживачів Stripe Elements (`address-element.component.ts:71`, `auto-match-subscription-registration-card/*.component.ts:114`)? (default: правка спільного `stripe-fonts.ts` і перевірка всіх шести місць)
   4. Чи підтвердити в тікеті рішення з питань дизайну (Poppins чи Inter для Material, Bebas через Typekit чи заміна), які закриті в PR, але не в тікеті? (default: підтвердити коментарем)
   5. Чи розширити критерій AC 1 на `.ts`? (default: так)
   6. Чи оновити застарілий докстринг у `stripe-fonts.ts` разом із фіксом? (default: так)
design: мокапа немає (рефакторинг шрифтів), Figma-лінків немає
PR: #885 MERGED → dev
completeness: all green
gate: NEEDED (1 🔴 сигнал, відкриті невизначеності, нерозв'язаний конфлікт скоупу «тут чи окремо»)
artifacts: work/ISTL-7699/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-12T08:05:57+00:00_

### 2026-10-12T10:23:19+03:00 — research gate
Скоуп: Stripe-фікс тут, комітом поверх feature/ISTL-7699-self-host-fonts, re-merge у dev.
Підхід: same-origin CSS з @font-face на наші hashed woff2 для Stripe Elements cssSrc (Poppins лишається).

### 2026-10-12T10:44:31+03:00 — plan gate decisions
Stripe отримує наш Poppins як CustomFontSource, зібраний у рантаймі з @font-face (абсолютні хешовані URL).
Прод (S3+CloudFront) не віддає Access-Control-Allow-Origin для статики → у FE-Impact прохання до DevOps додати CORS на /media/*.woff2; до того Stripe-поля в sans-serif fallback, Google-запитів нема.
4 card group без fonts (payment-form, coupon-club-checkout, -b, quiz-payment) лишаються як є.

### 2026-10-12T11:05:57+03:00 — implement gate
jsdom CSSOM губить src/font-display/unicode-range у @font-face → unit-спеки переписуються на фейкові CSSFontFaceRule-подібні об'єкти з повним style.getPropertyValue; асерти ті самі; реальний браузер доводить e2e.

## section: analysis
_updated: 2026-10-12T07:21:18+00:00_

### 3.1 Критичні сигнали
- 🔴 (<7д) Karmanov.artem0102, 2026-10-12, QA: на dev «один запрос к Google Fonts всё ещё остался» — Stripe Elements. `src/app/modules/stripe-payment/stripe-fonts.ts:9` передає `cssSrc: 'https://fonts.googleapis.com/css2?family=Poppins:wght@400;500&display=swap'`. На /coupon-club-checkout три запити до fonts.googleapis.com / fonts.gstatic.com. Далі QA: «Пока вопрос не закрыт, AC 4 нельзя засчитать как пройденный». Рішення ще не прийняте.
- Решта рефакторингу QA підтвердив зеленою: хешовані `media/*.woff2` з immutable-кешем, рівно два preload, нуль Typekit, Roboto і Montserrat.
- Тікет у `FE In progress` з лейблом `Reopen`, хоча PR #885 уже `MERGED` у `dev`. Це повернення з QA на dev, а не з прода (у `main` гілки немає).

### 3.2 Конфлікти скоупу
- AC 1 і AC 4 тікета («no request to fonts.googleapis.com») суперечать буквальному обсягу PR #885: файл `stripe-fonts.ts` до PR не входив, а grep з AC 1 дивиться лише `.scss`/`.html`. QA каже, що це «не регресія, а прогалина»: чи доробляти тут, чи виносити в окремий тікет — рішення за людиною.
- Правило користувача «все в одному таску» радить доробити тут, на тій самій гілці `feature/ISTL-7699-self-host-fonts`.

### 3.3 Декларація невизначеностей
❓ Доробляти Stripe `cssSrc` у цьому тікеті чи виносити окремо? — (QA-коментар 2026-10-12, AC 4 не закривається). Recommendation: тут, комітом поверх тієї ж гілки.
❓ Як саме прибрати Google із Stripe? — (стрипові iframe не бачать наші `@font-face`, потрібен публічний URL у `cssSrc`). Варіанти з коментаря: маленький same-origin CSS з посиланням на наші hashed `media/*.woff2`, або прибрати `cssSrc` зовсім, і форма піде в системний шрифт. Recommendation: same-origin CSS, щоб зберегти вигляд Poppins; hashed-ім'я треба буде отримати з білда.
❓ Чи покриває правка всі споживачів Stripe Elements? — (`address-element.component.ts:71`, `auto-match-subscription-registration-card/*.component.ts:114`, а також /coupon-club-quiz, /auto-match-signup, subscription2-edit, оплата ліда). Recommendation: правити спільний `stripe-fonts.ts` і перевірити всі шість місць.
❓ Відкриті питання дизайну в описі (Poppins чи Inter для Material; Bebas через Typekit чи заміна) — (секція Technical notes). За QA вони вже вирішені в PR (нуль Typekit, Poppins скрізь), але в тікеті не закриті. Recommendation: підтвердити в коментарі, що рішення прийняте.
❓ AC 1 слід розширити на `.ts`? — (grep не знайшов рядок у `.ts`). Recommendation: так, додати `--include='*.ts'` і перевірити `fonts.googleapis` по всьому `src`.
❓ Старий докстринг у `stripe-fonts.ts` («Same Poppins the shell loads in index.html») після фіксу застаріє — оновити разом.

### 3.4 Де живе контент
`## Description` повний (Context, Changes 1–3, Out of scope, Technical notes, Dependencies). Окремо є `Acceptance criteria` із 9 пунктів. `Requirements` — порожній шаблон. Справжній новий вимог живе у єдиному коментарі QA (Stripe), а не в описі. Вкладення — лише `ISTL-7699-FE-IMPACT.md` (уже завантажено; вердикт за `jira-captions`). Figma-посилань немає, мокапа немає, але це рефакторинг шрифтів, а не нова візуалізація.

### 3.5 Передісторія
- Власна робота: PR #885 (`38816606e`, `b47c9b4a4`, `fa6c76603`) змержено в `dev` 2026-10-07; три коміти на гілці `feature/ISTL-7699-self-host-fonts`, у `main` ще немає. Гілка існує, `git.md decision: CONTINUE`.
- ISTL-7698 (index.html cleanup, блокує цей тікет, Ready for test on STG) — той самий регіон `<head>`.
- ISTL-7700 (Third-party CSS, PR #890 `MERGED`) — ділить `event-balance-packages.component.scss`. ISTL-7708 (іконки) і ISTL-7717 (Critical CSS, цей тікет його блокує) — у Ready for FE. ISTL-7711 згадано неформально (власник package.json/lock).
- Деплої/Slack: slack-sweep відсутній, нічого додавати.

## section: slack-sweep
_updated: 2026-10-12T07:21:05+00:00_

searched: 2026-10-12T10:24:00+03:00
queries: "ISTL-7699" · "fonts" (self-host fonts)
results: 32 (10 за ключем, 20 за назвою, 2 деплої)
threads: 1
### Згадки (нові → старі)
- 2026-10-05 · DM: Dmytro Ovcharenko ↔ Ilya Bielov · **Dmytro Ovcharenko**: ревʼю PR #885 — «після злиття з dev білд падає на budget»: `_typography.scss`, 16 `@font-face` дають styles +5.42 kB (192.94 → 198.36 kB), гілка + dev = initial перевищено на 2.32 kB → EXIT 1; PR CI (лише lint+тести) зелений, впаде dev-ci. У треді Ilya: вирішить без зміни конфігів через ISTL-7700 (оптимізація styles.scss)
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план задач — ISTL-7699 четверта в черзі Ilya (після 7696, 7711, 7698); 7717 Маламужа стартує лише після мержу 7699, 7700, 7708 і 7711
### Деплої (#alerts-product-dev)
- 2026-10-07 · DEV · frontend `dev-v1767` · 17:02 — пост згадує ISTL-7699
- 2026-10-07 · DEV · frontend `dev-v1770` · 17:24 — пост згадує ISTL-7699

## section: summary
_updated: 2026-10-12T07:21:18+00:00_

→ PR #885 змержено, але QA 2026-10-12 знайшов Google Fonts у Stripe (stripe-fonts.ts:9) — AC 4 не закрито, потрібне рішення «тут чи окремо».

Решта рефакторингу пройшла QA: hashed woff2, два preload, нуль Typekit, Roboto і Montserrat. Фікс не в одному рядку: Stripe з iframe не бачить наших @font-face. Я б доробив на тій самій гілці через same-origin CSS.

## section: description
_updated: 2026-10-12T07:21:18+00:00_

→ Опис детальний і точний, але його AC 1 (grep лише по .scss/.html) якраз і пропустив .ts-рядок зі Stripe; відкриті питання дизайну в описі вже застаріли.

## section: custom-fields
_updated: 2026-10-12T07:21:19+00:00_

→ AC із 9 пунктів ясні; пункт 4 (немає запитів до Google) не виконано через Stripe, пункт 1 перевіряє надто вузький grep.

## section: comments
_updated: 2026-10-12T07:21:19+00:00_

→ Єдиний коментар — свіжий QA-знахідка (12.10), 🔴 активна: три запити до Google на сторінках зі Stripe; решту QA підтвердив зеленою.

## section: dev-panel
_updated: 2026-10-12T07:21:19+00:00_

→ PR #885 MERGED у dev (7.10), у main гілки ще немає; PR #890 (ISTL-7700) — сусідній, не цього тікета; фікс Stripe піде новим комітом поверх тієї ж гілки.

## section: changelog
_updated: 2026-10-12T07:21:19+00:00_

→ Тікет повернувся з QA (лейбл Reopen, статус FE In progress), assignee 12.10 перейшов до Ilya Bielov; зміст AC редагували лише 29.09, до PR.

## section: attachments
_updated: 2026-10-12T07:21:03+00:00_

→ Єдине вкладення — наш власний FE-IMPACT звіт (PR #885), не вхідні дизайни чи QA-шоти; макетів немає, зовнішнього контексту до тікета він не додає.

Звіт описує вже зроблену роботу: BE-вимог нема, Figma немає. Ризики: конфлікт <head> з ISTL-7698 (PR #884) і переформатування event-balance-packages.scss (ISTL-7700).

## section: related
_updated: 2026-10-12T07:21:24+00:00_

→ Чотири суміжні тікети лише ділять файли (index.html, event-balance-packages.scss); жоден не покриває Stripe cssSrc, тож прогалина належить цьому тікету.

## section: related:ISTL-7698
_updated: 2026-10-12T07:21:24+00:00_

→ Блокуючий index.html cleanup уже на STG; Stripe-фікс його не торкається.

## section: related:ISTL-7700
_updated: 2026-10-12T07:21:24+00:00_

→ PR #890 змержено; ті самі 23 рядки bebas у event-balance-packages уже мають бути узгоджені, на Stripe не впливає.

## section: related:ISTL-7708
_updated: 2026-10-12T07:21:24+00:00_

→ Іконки пов'язані лише спільним index.html; на Stripe-фікс не впливають.

## section: related:ISTL-7717
_updated: 2026-10-12T07:21:24+00:00_

→ Critical CSS блокується цим тікетом; Stripe-прогалину краще закрити до нього, щоб не міняти styles.scss двічі.

## section: git
_updated: 2026-10-12T07:21:12+00:00_

→ PR #885 змержено в dev 2026-10-07, у main немає → продовжуємо feature/ISTL-7699-self-host-fonts; нова робота лише фікс-комітами поверх

3 коміти (38816606e, b47c9b4a4, fa6c76603): self-host Poppins + Inter, Roboto/Montserrat → Poppins, preload 400-х начертань після білда. Нова гілка від main дала б дубль уже змерженого коду.

## section: slack
_updated: 2026-10-12T07:21:12+00:00_

→ Dmytro на ревʼю #885: @font-face у _typography.scss +5.42 kB → гілка + dev ламає initial budget (EXIT 1 у dev-ci); фікс обіцяно через ISTL-7700

PR #890 (ISTL-7700) змержено в dev тим самим днем — треба перевірити, чи dev-ci після обох мержів зелений; деплої dev-v1767 і dev-v1770 від 2026-10-07 кажуть, що збірка пройшла.

## section: overall
_updated: 2026-10-12T07:21:57+00:00_

→ QA повернув тікет: stripe-fonts.ts:9 тягне Poppins з Google у Stripe Elements → фікс-коміт на тій самій гілці, re-merge у dev

Решта AC QA підтвердив 2026-10-12. Відкрито: як саме прибрати Google зі Stripe (same-origin CSS на наші woff2 чи без cssSrc), чи всі 6 споживачів Stripe Elements ідуть через спільний stripe-fonts.ts, і чи dev-ci тримає initial budget після мержу ISTL-7700. Архіву раунду в history/ немає, тому /dev-retro розбирати нічого — одразу Workspace → Plan.
