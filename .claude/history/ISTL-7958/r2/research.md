---
ticket: ISTL-7958
generated: 2026-11-09T09:33:42+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-09T09:08:34+00:00_

ISTL-7958 · Task · Ready for FE · Natalia Dirieieva → Ilya Bielov
parse: DELTA (11 змін)
title: A/B-тест нового хедера на сторінці реєстрації афіліатів
body: Запустити A/B-тест двох хедерів стандартної афіліатної сторінки (50/50, GrowthBook `affiliate-headers`) і показувати сторінку з RJ.zip відвідувачам TITANIUM поза тестом; мета — більше реєстрацій. QA 09.11 повернув тікет: посилання `/titanium?utm_…` показує стару сторінку.
   - Статус: Створено 05.11; PR #991 змерджено в dev 05.11, у main ще ні; QA 09.11 — FAIL (5 з 36 перевірок), блокує один пункт; повернення: Karmanov.artem0102 09.11 — `/titanium?utm_source=test` (так само fbclid/gclid) відкриває стару сторінку з конструктора замість сторінки RJ · передісторія: блокер ISTL-7957 (локнутий бонус $100) тепер Canceled / Won't Do, а варіанти досі обіцяють $100.
   - Критерії приймання: 1) Відвідувачі стандартної сторінки діляться 50/50 між A і B (QA: пройдено) · 2) Відвідувачі від афіліатів із кастомною сторінкою не в тесті й бачать свою (пройдено) · 3) Відвідувачі з посилання RJ Bates бачать оновлену сторінку з RJ.zip (FAIL для посилань з query-параметрами) · 4) Відвідувач бачить той самий варіант при кожному візиті (пройдено) · 5) Кожну реєстрацію можна приписати варіанту (пройдено) · 6) Код афіліата та UTM зберігаються при переході на реєстрацію (виконано; у полі «Referral code» видно UTM, Low, було й раніше).
   - Проблема: Код афіліата зберігається разом з усім після «?» (`not-found.component.ts:35-36`), а перевірка RJ (`aff-header-variant.ts:62-66`) порівнює строго з TITANIUM — тому посилання з utm/fbclid/gclid не впізнається; те саме для числової `/743708` (Low) · якщо chunk варіанта не завантажився, лишається порожній блок ~700px без кнопки (немає `@error` у `homepage-banner.component.html:13-26`, Low).
   - Варіанти фіксу: Обрізати все після «?» перед збереженням коду або перед перевіркою RJ — це закриває і пункт з UTM у «Referral code» · за бажанням додати розпізнавання числового id і `@error`-fallback.
   - Рішення: **Natalia: яка сторінка — A/B** → Natalia: A = aff-page, B = aff-page-c · **Людина: де показувати RJ.zip** → Людина 05.11: лише відвідувачам TITANIUM, поза A/B (новіше за опис і відповідь Natalia) · **Людина: мок варіанта** → Людина: прибрати `?ab=`, бо експеримент на dev живий · **Pavlo: тип прапорця і ціль** → Pavlo 05.11: `affiliate-headers` — number, 50/50 за anonymous_id, ціль — реєстрація, додаткових подій не треба.
   - Пул реквести: [#991](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/991) — перший PR: A/B-тест хедера і сторінка TITANIUM, змерджено в dev 05.11.
   - Коментарі: Natalia Dirieieva 05.11: додає aff-page-c.zip і aff-page.zip — не про AC · Natalia Dirieieva 05.11: додає RJ.zip — не про AC · Karmanov.artem0102 09.11: порушує AC3 для посилань з параметрами; AC6 виконано, але UTM потрапляють у поле «Referral code».
context: none
🔴 signals: QA FAIL 09.11 (Karmanov.artem0102, <7д): `/titanium?utm_…` → стара сторінка, блокує приймання (AC3)
❓ uncertainties: 4
   1. ISTL-7957 Canceled / Won't Do, а варіанти обіцяють «$100 bonus» (default: підтвердити з Natalia/Andriy до проду)
   2. Прапорець `affiliate-headers` на prod не створено (default: узгодити з Pavlo перед релізом)
   3. Чи правити числовий `/743708` і `@error`-fallback зараз (default: query-фікс зараз, решта Low — за рішенням людини)
   4. Що робити з UTM у «Referral code» — той самий фікс чи окремий тікет (default: той самий фікс)
design: мокапа немає, 12 вкладень — 3 zip-макети і 8 QA-скріншотів (FAIL/RETEST) + FE-IMPACT
PR: #991 MERGED → dev
completeness: all green
gate: NEEDED (🔴 QA FAIL, 4 відкриті невизначеності)
artifacts: work/ISTL-7958/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-09T09:33:42+00:00_

Plan gate 05.11: варіант B — питаємо Natalia (тікет: aff-page-c; Andrew: «останній», e/f); до відповіді B з aff-page-c, ізольовано в одному компоненті. Код афіліата RJ Bates — питаємо Natalia; до відповіді тестовий код на dev.

Natalia 05.11 (відповідь на питання плану): варіант A = aff-page, варіант B = aff-page-c. RJ.zip — це оновлення стандартної сторінки (теперішнього банера з фото RJ), а не окрема сторінка за кодом афіліата RJ Bates; списку кодів RJ не потрібно.

Людина 05.11 (після скріну проду): TITANIUM — афіліат із hero з конструктора (прод: «1) Create Account 2) Referral: TITANIUM 3) $100…»). RJ.zip показується ЛИШЕ відвідувачам TITANIUM замість цього hero, поза A/B. Стандартний банер для решти не змінюється. Еталон вигляду RJ — скрін людини: бейдж PARTNER INVITE, заголовок «Sellers who asked for a cash offer — or we credit you back», 4 переваги в картці, CTA «Sign up and get a $100 bonus →», «Watch quick overview», фото RJ з картою «Recommended by… RJ Bates III / Titanium Investments», червоне світіння за фото.

Людина 05.11: підтверджено — для TITANIUM сторінка з конструктора підміняється макетом RJ.zip у коді; налаштування конструктора не чіпаємо (вони просто не показуються, поки код у константі).

Людина 05.11 (скрін плеєра з макета): «Watch quick overview» має відкривати модалку як у zip (aff-page/index.html:65-73,144,163-172): fixed-оверлей rgba(5,8,16,.86) поверх усього (і хедера), бокс 16:9 шириною min(1000px, 100%, (100dvh-88px)*16/9), radius 12px, iframe fast.wistia.net/embed/iframe/xqs0agu3ee?autoPlay=true; кругла кнопка закриття 42px над правим верхнім кутом бокса (border 1px rgba(255,255,255,.28), bg rgba(20,24,34,.9), hover #e3121a); закриття по Esc і кліку поза відео; блок прокрутки body; фокус на кнопку закриття. Наш Wistia-popover (майже на весь екран, хедер не затемнений, тонкий X) — не відповідає.

Людина 05.11: та сама модалка відео у варіанті B (aff-page-c) і в RJ — CSS .vm/.vm-box/.vm-frame/.vm-x однакові в усіх трьох zip; один спільний компонент модалки для A, B і RJ (світла сторінка B — той самий темний оверлей і кнопка).

Людина 05.11: фото RJ має стояти упритул до низу хедера, без відступу. У RJ.zip це .rj{margin-bottom: calc(-1 * clamp(32px,3.8vw,56px)); align-self:end} — від'ємний нижній відступ гасить нижній padding hero; на ≤980px .rj{justify-self:center; width:min(100%,440px); margin-top:8px}. Перевірити те саме для фото/телефона в A і B за їхніми zip.

Людина 05.11: поки Pavlo не створив прапорець aff-header-variant — мок варіанта через query-параметр, напр. /homepage?aff=0gjL&ab=a | &ab=b (без регістру). Працює ЛИШЕ коли environment.production === false (local / dev), на проді параметр ігнорується. Параметр перебиває GrowthBook і не шле експозицію; без параметра — як і було (GrowthBook).

Pavlo 05.11: фіча в GrowthBook називається affiliate-headers (не aff-header-variant), для незареєстрованих. На dev зараз boolean, defaultValue false, правил нема; на prod не створена. Ключ у коді має бути affiliate-headers; тип/значення варіантів узгоджуються з Pavlo (boolean false за замовчуванням не відрізняє «поза тестом» від варіанта A).

Людина 05.11 (переплан r4): у вікні лідів A і на телефоні B мають бути анімації як у zip (A: assets/feed.js + feed.css — chrome вікна з URL і Live feed, search-hint ZIP/City/County/State, count-up leads found, підміна картки, кроки з галочками, друк AI-summary, зсув рядків, цикл; B: assets/geo.js + inline-скрипт index.html — дата/годинник, сповіщення по одному в стос, картка AI Call Summary під останній лід, фон hood-line). prefers-reduced-motion → статичний стан. Ключ GrowthBook — affiliate-headers. Світіння на 620–980px обмежити (напр. min(110%, 640px)).

Pavlo 05.11: ціль тесту — реєстрація, вона вже трекається; додаткових подій не потрібно (стандартний трекінг експерименту GrowthBook достатній).

Pavlo 05.11: affiliate-headers тепер number; experiment 50/50 за anonymous_id, variations [0,1] (0 = A «Control», 1 = B) на dev / testing-1; defaultValue 1 (поза експериментом → B); на prod не подано. AC1/AC4/AC5 на dev тепер перевіряються живим прапорцем.

Людина 05.11: хедер не має «скакати» при завантаженні. Зараз афіліат без hero спершу бачить стандартний банер, а через ≤5 с (поки GrowthBook відповідає) — A/B через @defer без плейсхолдера. Треба: поки варіант не вирішено (default + код афіліата), показувати порожній/skeleton-блок хедера з висотою A/B на кожному брейкпоінті (а не стандартний банер); A, B, RJ мають фіксовану мінімальну висоту за брейкпоінтами з CSS zip; @defer з @placeholder тієї ж висоти; анімація всередині вікна лідів/телефона не змінює висоту блоку.

Людина 05.11: мок ?ab=a|b прибрати повністю (код, spec), бо експеримент affiliate-headers на dev уже живий.

### 2026-11-09T09:11:09Z — research gate (повернення від QA 09.11)
Обсяг фіксу: усі чотири дефекти Artem — 1) посилання з параметрами (utm/fbclid/gclid) → стара сторінка (блокер); 2) числове /743708 → стара сторінка; 3) порожній блок без кнопки, коли chunk варіанта не завантажився (@error-fallback); 4) UTM у полі «Referral code». Фікс 1 і 4 — обрізати хвіст після «?» при збереженні коду афіліата.
Бонус $100: текст у варіантах і на сторінці RJ поки не чіпаємо; Ілля питає Natalia (чекаємо на відповідь).
Прапорець affiliate-headers на prod: не цей раунд — Pavlo, до релізу.
Гілка: CONTINUE feature/ISTL-7958-b-test-new-header-affiliate — коміти вже в dev, фікс комітом зверху, потім /dev-merge знову; без rebase.

### 2026-11-09T09:33:42Z — plan gate
Числове посилання RJ (/743708): лагодимо лише на фронті — для коду з самих цифр другий запит GET /api/affiliations/code/TITANIUM і порівняння _id; BE не чіпаємо. План затверджено.

## section: analysis
_updated: 2026-11-09T09:08:34+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів лише два (обидва — вкладення від Natalia Dirieieva, 2026-11-05), слів-сигналів немає. Опис двічі редагувала авторка того ж дня (уточнено, що фото RJ Bates зараз бачать усі афіліати, додано виняток для кастомних сторінок і оновлення сторінки RJ).

### 3.2 Конфлікти скоупу
Немає прямого конфлікту. Зауваження: у скоуп входять три різні речі — A/B-тест стандартної сторінки, виняток для кастомних сторінок афіліатів і неA/B-оновлення сторінки RJ Bates (RJ.zip). Остання не є частиною тесту, тож її не можна рахувати у вибірці.

### 3.3 Декларація невизначеностей
❓ Як визначити «стандартну» афіліатну сторінку та афіліатів із кастомною — (у тікеті немає списку чи ознаки; приклад лише `/titanium`). Recommendation: звіряти з наявними маршрутами кастомних сторінок у коді, список узгодити з Natalia.
❓ Чим робити спліт 50/50 і зберігати варіант — («A visitor sees the same variant on every visit», лейбл Growthbook). Recommendation: GrowthBook-експеримент зі стійким ідентифікатором (cookie), якщо SDK уже є у FE.
❓ Як приписувати реєстрацію варіанту — («Each signup can be attributed to the variant the user saw»): чи потрібне поле на BE, чи достатньо події/аналітики. Recommendation: передавати варіант в аналітику та, за потреби, окремою таскою на BE.
❓ Як інтегрувати статичні сторінки (index.html + assets/) у SPA — (README у zip-архівах, ми їх не читали в цьому шарі). Recommendation: прочитати README у плані.
❓ Залежність від ISTL-7957 — (BE IN PROGRESS; обидва варіанти обіцяють $100 бонус). Recommendation: не викочувати на прод до деплою ISTL-7957.
❓ Мокапа немає — (UI-тікет без Figma, макет лише у zip-архівах). Recommendation: вважати HTML з архівів еталоном.

### 3.4 Де живе контент
Опис і AC — у `## Description`; кастомні поля майже порожні (Requirements — лише заголовки). Реальний вміст — у трьох zip-вкладеннях (aff-page.zip — варіант A, aff-page-c.zip — варіант B, RJ.zip — сторінка RJ Bates) та їхніх README.

### 3.5 Передісторія
Блокується ISTL-7957 (локнутий бонус $100 для реєстрацій через афіліатне посилання, BE IN PROGRESS, Oleksii Tupota). Гілок, комітів і PR у git немає.

### 🆕 Delta judgment 2026-11-09
- 🔴 **QA FAIL 09.11 (Karmanov.artem0102), після shipped 2026-11-05 (PR #991) — це повернення.** Блокер: `/titanium?utm_source=…` (також `fbclid`, `gclid`) відкриває стару сторінку з конструктора замість RJ. Код афіліата зберігається разом з query (`not-found.component.ts:35-36`), а перевірка `aff-header-variant.ts:62-66` порівнює строго з `TITANIUM`. Порушує AC3. Скріншоти: TC-3.4 FAIL / RETEST fbclid / control-plain.
- Не блокують: числова ссылка RJ `/743708` → стара сторінка (Low, AC3); якщо chunk варіанта не завантажився — порожній блок ~700px без CTA, немає `@error` у `homepage-banner.component.html:13-26`, NG0750 (Low); UTM у полі «Referral code» (Low, було до тікета, AC6 по суті виконано; той самий фікс — обрізати все після «?»); блимання старого банера — не дефект.
- 3.2: застаріла рамка «RJ = окрема сторінка за посиланням» — за рішенням людини 05.11 (новіше за Natalia) RJ.zip показується лише відвідувачам TITANIUM; фікс має покривати query і, за бажанням, числовий id.
- 3.3 (оновлення): ❓ ISTL-7957 тепер **Canceled / Won't Do**, а обидва варіанти обіцяють «$100 bonus» — копірайт лишається без бекенд-логіки. Recommendation: підтвердити з Natalia/Andriy перед продом. ❓ Прапорець `affiliate-headers` на prod не створено (Pavlo, 05.11). Recommendation: узгодити перед релізом. ❓ Чи правити `/743708` і `@error`-fallback зараз чи окремо — Recommendation: query-фікс зараз, решта Low за рішенням людини.
- 3.5: PR #991 MERGED у `dev` 2026-11-05 (2 коміти: `cc06ff0fe`, `6bea5addc`); у main ще ні. Статус Ready for FE після QA.

## section: slack-sweep
_updated: 2026-11-09T09:08:21+00:00_

searched: 2026-11-09T09:10:00Z
queries: "ISTL-7958" · "header affiliate signup"
results: 34 (13 за ключем, 2 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-11-09 · DM: Sergey Maystrenko з Ilya Bielov · **Sergey Maystrenko**: після шипу — «тут якісь фікси треба» + лінк на ISTL-7958 (що саме не так, не сказано)
- 2026-11-09 · DM: Karmanov Artem з Ilya Bielov · **Karmanov Artem**: лінк на коментар Jira (focusedCommentId=37883) без тексту
- 2026-11-06 · DM: Karmanov Artem з Ilya Bielov · **Ilya Bielov**: «Це ж тобі?» — уточнює, чи тікет Artem-а
- 2026-11-05 · #marketing · **Toby Smith**: фідбек до сторінок A-F: C і E найсильніші, F найслабший; перемогу не по signups, а по першій покупці/30-day spend/refund rate (бонус $100 притягує халявників)
- 2026-11-05 · DM: Ilya Bielov з Pavlo Chikalo · **Ilya Bielov**: прохання створити тест у GrowthBook на dev і prod (на prod вимкнений, доки не задеплоєно ISTL-7957), трекінг Amplitude + dataLayer
- 2026-11-05 · DM: Ilya Bielov з Pavlo Chikalo · **Ilya Bielov**: за порадою Claude — affiliate-headers не boolean, а number/string (0=A, 1=B, дефолт null), щоб відрізнити «поза тестом» від варіанта A
- 2026-11-05 · DM: Ilya Bielov з Natalia Dirieieva · **Ilya Bielov**: питання — у тікеті другий варіант aff-page-c, а Andrew писав «option 1 and the last option» (e чи f?); який affiliate code у RJ Bates на prod; чи /titanium редирект на /homepage?aff=<код>. Відповіді не знайдено
- ~ 2026-11-06 · #marketing · **Andrew Vytvytskyi**: «Affiliate page header A/B test started, RJ Bates page updated»
- ~ 2026-11-05 · #marketing · **Andrew Vytvytskyi**: у треді варіантів хедера — «We're starting an A/B test with option 1 and the last option» (точно не названо), + оновлена сторінка для RJ Bates
- ~ 2026-11-05 · #marketing · **Andrew Vytvytskyi**: «5 header concepts to replace RJ on the standard affiliate page» на promo.ispeedtolead.com/aff-page (також -c, -d, -e, -f)
- ~ 2026-11-04 · #marketing · **Andrew Vytvytskyi**: «A couple of options for a new affiliate page header» (aff-page, -f, -c, -d, -e), макети = promo-сторінки
### Деплої (#alerts-product-dev)
- 2026-11-05 · PRODUCTION · monolith/frontend/monorepo `v18.29.0` · автор мержу не видно — пост згадує ISTL-7958 (рядок Tasks не отримано); dev: monolith `dev-v1196`, frontend `dev-v1907`

## section: summary
_updated: 2026-11-09T09:08:35+00:00_

→ Тікет уже в dev (PR #991), але QA 09.11 повернув: `/titanium?utm_…` дає стару сторінку замість RJ (`aff-header-variant.ts:62-66`); решта — Low.

## section: description
_updated: 2026-11-09T09:08:35+00:00_

→ Опис застарів: «RJ-сторінка за посиланням» замінено рішенням людини 05.11 — RJ.zip лише для TITANIUM; ISTL-7957 у описі Canceled.

## section: comments
_updated: 2026-11-09T09:08:35+00:00_

→ Єдиний коментар по суті — QA-звіт 09.11: FAIL 5/36, блокує лише пункт 1 (AC3); решта Low або не дефект тікета.

## section: dev-panel
_updated: 2026-11-09T09:08:35+00:00_

→ PR #991 змерджено в dev 05.11 (`cc06ff0fe`, `6bea5addc`), у main ще ні; QA перевіряв збірку bb348b55a.

## section: changelog
_updated: 2026-11-05T12:48:54+00:00_

→ Два зміни опису за день: уточнено, що фото RJ зараз у всіх, додано виняток для кастомних сторінок і оновлення RJ — читати останню версію.

## section: attachments
_updated: 2026-11-09T09:08:24+00:00_

→ QA-шоти показують: код з query (utm/fbclid) іде в поле реферального коду та у фільтри лідів; hero RJ є лише на новій сторінці, на старій — ні.

▲ №4,№6: поле коду містить сирий хвіст query (titanium?utm_source=…, titanium?fbclid=…) — код не очищений від параметрів.
▲ №8: у форму реєстрації потрапляє QA7437?utm_source=…&utm_medium=… — код з query ламає реферальний код.
▲ №9,№11: порожній hero і код/«0» як чипи у фільтрах лідів («QA7437», «0») — код трактується як фільтр.
▲ №2 vs №5: dev-стан сторінок розходиться — стара сторінка-конструктор без RJ-hero проти нової з фото RJ; шоти нових і старих перемішані.
▲ №10: тротлінг-ретест показує лише скелетон, фінального стану немає.

## section: related
_updated: 2026-11-09T09:08:10+00:00_

→ Єдиний зв'язок — скасований блокер ISTL-7957 (бонус $100); спліт технічно вільний, але текст варіантів обіцяє неіснуючий бонус.

Перед релізом уточнити, чи варіанти хедера мають бути змінені. ▲ Вміст архівів у слайсі не видно.

## section: related:ISTL-7957
_updated: 2026-11-09T09:08:10+00:00_

→ Блокер ISTL-7957 скасовано (Won't Do): бонус $100 не робитимо, а обидва варіанти хедера його обіцяють.

Тікет не можна сертифікувати як є: копія в варіантах A/B і RJ.zip суперечить реальності. Потрібне рішення Natalia/бізнесу: прибрати обіцянку з архівів чи відновити бонус. Це не впливає на AC спліту, але впливає на текст сторінки.

## section: overall
_updated: 2026-11-09T09:09:45+00:00_

→ Повернення від QA 09.11: /titanium з utm/fbclid/gclid показує стару сторінку — обрізати хвіст після «?» при збереженні коду, зафіксувати поверх гілки в dev.

- Гілка CONTINUE: обидва коміти вже в dev (PR #991), main ще ні — фікс комітом зверху, потім /dev-merge знову; rebase заборонено.
- Повернень 4 (Karmanov Artem 09.11): блокує лише посилання з параметрами; числове /743708, порожній блок без @error і UTM у «Referral code» — Low (останнє було й до тікета). Мерехтіння старої шапки QA не вважає дефектом.
- Два джерела про другий варіант: Natalia 05.11 у тікеті — B = aff-page-c; Andrew у Slack — «option 1 and the last option». Не вирішено — питання плану.
- Два джерела про бонус: опис тікета 05.11 — обидва варіанти обіцяють «$100 bonus»; ISTL-7957 (бонус) — Canceled / Won't Do; Toby у Slack — прапорець на prod лишається вимкненим до деплою 7957. Хто прибирає текст або коли вмикати — не вирішено.
- Прапорець affiliate-headers на prod не створено (Pavlo); Toby: перемогу міряти першою покупкою, 30-day spend і refund rate, не signups — поза FE.
- Sergey Maystrenko 09.11 у DM: «тут якісь фікси треба» без деталей — та сама QA-перепровірка, окремого бага немає.
