---
key: ISTL-7787
retro: 1
returns: R1, R2
round: r1
date: 2026-10-14T10:04:05+03:00
verdict: ours
---
# ISTL-7787 · ретро 1 — у Min/Max Year built не надрукувати рік, а рік біля краю шкали скидає фільтр

## Що повернули
- R1 · dm + PR review #909 · Dmytro Ovcharenko · 2026-10-09T11:16Z (у PR о 11:20Z, через 7 хв після мержу в dev). Дві різні вади:
  - **R1a, набір з клавіатури.** `/leads` → More Filters → Year built, у поле Min набирають рік по одній цифрі. Очікувано: у полі `1920`. Фактично: перша цифра `1` одразу стає `1900`, наступна дає `19009`, а це обрізається до `2010`. Рік надрукувати неможливо. Цитата: «Чому спеки зелені: хелпер type() у спеку ставить усе число за одну подію».
  - **R1b, рік у крайньому бакеті.** Min `1920` без Max: очікувано від `1900-1950`, фактично фільтр зникає. Min `1920` + Max `1980`: у запит іде ще й `1800-1900` (`<1900`). Max `2005`: фільтр зникає, хоча очікувано до `2000-2010`.
- R2 · dm · Dmytro Ovcharenko · 2026-10-13T15:18Z — «Я в інпути нічого вести не можу, воно просто скидає цифри». Це R1a на гілці Дмитра після мержу dev. Фікс на той момент ще не вийшов (`267fd697f`, 2026-10-14), тож нової втечі тут немає.
- Третю ваду (R1c) знайшли ми самі під час фіксу, 2026-10-14. Коли ручка стоїть на відкритому краї, поле показувало `1900` / `2010`, ту саму цифру, що й підпис сусідньої позначки. Через це `<1900` і стоп `1900` виглядали однаково, хоча запити відрізняються.

## Чиє це
Наше. Year built увесь прийшов із нашого диффу `f09c3d6f5` (PR #909, у dev `cba8ff357`).
- R1a. Посимвольне обрізання в `acceptTyped` уже було на `origin/main` (`filters-range.component.ts:472-487`, «An out-of-range number is corrected in place»). Поки нижня межа кожної шкали дорівнювала 0, воно нічого не ламало. Шкалу з нижньою межею 1900 (`withOpenEdges`) дав наш дифф, і з нею будь-яка перша цифра опиняється нижче межі.
- R1b. Гілку `min <= scale.floor ? 0` у `bucketSpanOfRange` додав наш дифф (`r1/review.md` — «the new `min <= scale.floor ? 0` shortcut»). Дзеркальна гілка `max >= scale.ceiling` була на `main` ще до нас, тож Years of ownership мав той самий латентний баг: набраний Max 45 захоплював `50+`. Фікс прибрав обидві (`267fd697f`, спека «should end typed Max 45 on Years of ownership at 30-50»).
- На HEAD не відтворюється: `267fd697f` (PR #918, у dev `f3b931fb7`, 2026-10-14). Цифри друкуються по одній, `dropBounds` спрацьовує до snap, а поле на відкритому краї лишається порожнім.

## Втеча 1 · specs · «користувач набирає» в спеках = одне значення за одну подію `input`, тож посимвольне обрізання лишилось зеленим
- де мали зловити: Specs (certify). Сценарій каже «types», тобто набір з клавіатури. Спека, що ганяє його по символу, впала б на першій цифрі: `1` → `1900`.
- доказ: `r1/scenarios.md` — «When the user types Min `1960` and Max `1995` and blurs» · `r1/specs.red.md` — «Technique: `TestBed.createComponent(FiltersRangeComponent)` … DOM-only driving (input/blur, range input/change)» · `r1/specs.red.md` — «🟢 snap 1960/1995 → 1950/2000» · дифф `f09c3d6f5`, `filters-range.component.spec.ts` — `input.value = text; input.dispatchEvent(new Event('input', { bubbles: true }));`
- чому пропустили: `agents/spec-author.md` § Do 2 і так вимагає `userEvent`, але як частину «як рендерити» («components via `@testing-library/angular` `render`/`screen`/`userEvent`»). Спек-автор відмовився від `render`, бо `TestBed.createComponent` не дає NG8002, і разом з `render` пішов і `userEvent`: його замінив саморобний `type()`, що ставить усе число однією подією. Правила, що набір означає символ за символом, немає ніде. Verify повторив ту саму сліпу пляму: `r1/verify.md` — «typed Max 1990 + blur», «driven via run-code». Значення ставились цілком, і завжди це були стопи (1900, 1950, 1980, 1990). Рев'ю дивилось на `onBlur`/commit, а не на `input`. 5-хвилинна ручна перевірка, про яку просив Дмитро («попробуй шось вести в інпути»), знайшла б це одразу.
- урок: сценарій «користувач набирає» спека ганяє по одному символу. Ціле значення за одну подію `input` доводить лише вставку, а вади обрізання, маски й формату живуть саме в префіксах.
- scope: *
- зміна: agent · `.claude/agents/spec-author.md` § Do 2 — новий абзац після «Write **black-box** specs …»
  ```
     **Typing is key by key.** A scenario where the user types into a field is driven one character at
     a time — `userEvent.type(input, '1960')`, or a helper that appends each character and dispatches
     one `input` event per character — never `input.value = '1960'` plus ONE `input` event, whatever
     the render style (`TestBed.createComponent` included). A component that handles `input` sees every
     prefix (`1`, `19`, `196`), and clamp / mask / format bugs live there; setting the whole value at
     once proves only the paste path — name it a paste scenario if that is what it is. Assert the field
     text after the last key as well as the emitted value. ISTL-7787: `type()` set `1960` in one event,
     so the per-keystroke clamp that turned the first `1` into `1900` (then `19009` → `2010`) stayed green.
  ```
- спрацювало б: так. На скоупі з межею 1900 спека «Typed values snap and clamp» з `userEvent.type('1960')` після implement показала б у полі `2010`, а не `1950`, і implement не пройшов би. Фікс `267fd697f` додав саме такі спеки: «Year built typed one digit at a time», «should keep every keystroke as typed».
- існуючий урок: немає в `lessons.md` (L-001…L-009 датовані 2026-10-12 і пізніше, round `archived: 2026-10-09`). Рядок `userEvent` у `spec-author.md` § Do 2 вже був (`3c71977`, 2026-10-06), але не спрацював: він прив'язаний до `render`, а коли спека йде в обхід `render`, зникає й він.

## Втеча 2 · plan · для нової нижньої межі шкали немає сценарію «трохи всередині»: набраний рік у крайньому бакеті після snap стає межею і читається як «без обмеження»
- де мали зловити: Plan. `rules/verify-design.md` § Technique вимагає для межі, яку вводить тікет, «near-inside + near-outside». Нижня межа 1900 нова, її гілку `min <= scale.floor` додав дифф. Рядок «Min `1920` → payload від `1900-1950`, без `1800-1900`» став би RED-спекою, і implement на ній упав би.
- доказ: `r1/scenarios.md` — «a typed value at or beyond the floor/ceiling includes it». Вимога сама правильна: 1920 не «at or beyond». Проте приклади сценаріїв беруть лише точно на межі (`1900`), далеко за нею (`1850`/`2030`) і внутрішні бакети (`1960`/`1995`): «When the user types Min `1960` and Max `1995`». · `r1/plan.md` § Decisions — «it is the exact mirror of the deployed open-END rule … (typed `Min 1900` includes `<1900`, as typed `Max 50` includes `50+`)». · `r1/scenarios.md` — «Swap on blur … Then the values swap to Min `1970` / Max `2010` after snapping»: Then без payload. Спек-автор доповнив його неправильно: дифф `f09c3d6f5` — «should swap and snap to Min 1970 / Max 2010, the max edge including the open bucket» (набраний 2005 → `2010+`), і `r1/specs.red.md` — «🔴 swap … incl. open bucket — emission stops at `2000-2010`». Тобто до реалізації поведінка була правильною, а спека вимагала дефекту.
- чому пропустили: відкритий нижній край планер вважав дзеркалом розгорнутого верхнього («a copied boundary → one in-window control»), хоча код для нього новий. На шкалі зі snap «трохи всередині» межі перестає існувати після округлення: 1920 стає 1900, і `<=` її захоплює. Правило про межі цього не каже. Далі вада пройшла рев'ю. `r1/review.md` раунд 1 назвав її прямо: «Also: type 1920 in Min year and blur. Pre-1900 is included, when 1900-1950 onward was intended». `r1/fix-list.md` переніс це як «Typing Min 1900–1949 has the same effect», але змінив напрям фіксу: «the reviewer's suggestion (`min < floor` …) would rewrite the certify-gate scenario … do NOT take it», а замість того «a side whose field the user did not edit keeps its current `bucketSpan` boundary». Цей напрям лагодить лише шлях «ручка + набір». Три обов'язкові спеки фікс-листа на 1920 не перевіряють. Рев'ю раунду 2 дивиться тільки дельту фіксу (`skills/dev-review/SKILL.md` § 5, «raises only blocking findings the delta caused») і записало «Specs 1–3 fail without the fix», тож вхід 1920 ніхто не прогнав повторно. Правильний фікс (`dropBounds` до snap) зберіг би й контракт гейту certify «typed Min 1900 alone → null».
- урок: межа, яку тікет «віддзеркалює» з розгорнутої, але чию гілку додає дифф, вважається новою. На шкалі зі snap / округленням «трохи всередині» означає СИРЕ значення, яке після snap падає НА межу, і Then такого рядка називає payload, а не лише текст поля.
- scope: *
- зміна: rule · `.claude/rules/verify-design.md` § Technique — правка пункту «Technique per shape, with caps» (існуюче правило, яке не спрацювало)
  ```diff
  -- **Technique per shape, with caps.** A boundary this ticket introduced → near-inside + near-outside
  -  (+ far only when far has its own branch); a copied boundary → one in-window control. States (lead
  +- **Technique per shape, with caps.** A boundary this ticket introduced → near-inside + near-outside
  +  (+ far only when far has its own branch); a copied boundary → one in-window control. A boundary
  +  «mirrored» from a deployed one is INTRODUCED when the diff adds its branch. When the input is
  +  snapped / rounded / clamped before the comparison, near-inside is a RAW value that lands ON the
  +  boundary after the snap (year `1920` → stop `1900`), and its Then names the payload, not only the
  +  field text — ISTL-7787: typed Min 1920 snapped to the floor and dropped the filter. States (lead
  ```
- спрацювало б: так. Гілку `min <= scale.floor` додав дифф, тож за новим рядком межа рахується введеною. Планер мусив би написати «Min `1920` → від `1900-1950`». А оскільки та сама вимога описує обидва краї, найімовірніше й «Max `2005` → до `2000-2010`». Спека впала б на implement. Найпростіший фікс, `dropBounds` до snap (як у `267fd697f`), симетричний і закриває обидва краї разом із неправильною спекою swap.
- існуючий урок: немає в `lessons.md`. Сам рядок у `rules/verify-design.md` діяв ще до раунду (`3c71977`, 2026-10-06; планер читає цей файл завжди). Не спрацював він із двох причин: край пішов як «copied», а «near-inside» на шкалі зі snap ніхто не розгортав у значення до snap.

## Втеча 3 · plan · на відкритому краї поле показувало цифру сусіднього стопу, і `<1900` не відрізнити від `1900`
- де мали зловити: Plan. Два рядки сценаріїв із різним payload мають однаковий видимий стан.
- доказ: `r1/scenarios.md` — «the min side is parked (field shows `1900`, handle at the far left) and the emission starts at `1800-1900`» проти «when the min handle is released on boundary 1 the emission starts at `1900-1950` and the Min field reads `1900`». · `r1/plan.md` § Decisions — «the clamp display (`Max 2030 → 2010`, like `Max 99 → 50`) … all come from one rule». · `r1/review.md` раунд 1 — «the component shows 1900 in the Min field when that bucket is EXCLUDED».
- чому пропустили: це свідоме рішення плану, віддзеркалене з розгорнутого `50+`. Там та сама двозначність (`r1/verify.md` R11 — «valuetext `30-50`, Max 50»). Рев'ю бачило її лише як причину R1b, а не як ваду відображення.
- урок: немає (див. § Без уроку).
- scope: search-filters
- зміна: —
- спрацювало б: ні → урок не пропоную
- існуючий урок: немає

## Регресійний сценарій для фіксу
- Given слайдер Year built на `/leads` → More Filters / When користувач набирає `1920` у Min по одній цифрі й знімає фокус / Then після кожної клавіші поле показує набране (`1`, `19`, `192`, `1920`), а на blur payload починається з `1900-1950` без `1800-1900` — unit (уже в `267fd697f`: «Year built typed one digit at a time») + verify·e2e (клавіатурою, `pressSequentially`, у репо e2e) · AC3
- Given слайдер Year built / When набрано лише Max `2005` / Then `lead_details[year]` закінчується на `2000-2010` без `2010-2025`, а набраний Max `2010` і далі означає «без обмеження» — unit (уже в `267fd697f`) · AC3
- Given ручка min на `<1900` (boundary 0) / When поле відрендерилось / Then поле Min порожнє, а на стопі `1900` (boundary 1) показує `1900` — unit (уже в `267fd697f`) · AC2

## Без уроку
- Втеча 3 (R1c) без уроку. Її повернув не QA: ми знайшли її, коли фіксили R1. Це судження про UX, свідомо віддзеркалене з розгорнутого `50+`, і дешевої детермінованої перевірки «два стани виглядають однаково» немає. Рядок для планера був би розмитим. Якщо таке повториться на іншому тікеті, це вже буде урок.
- Другу ланку втечі 2 окремим уроком не пропоную: фікс-лист звузив напрям фіксу й загубив вхід 1920, а рев'ю раунду 2 його не прогнало. Можлива зміна — рядок у `skills/dev-review/SKILL.md` § 5: «review round ≥ 2 спершу проганяє кожен failing input з фікс-листа попереднього раунду; той, що досі падає, блокує». Він зловив би Min 1920, але не обов'язково Max 2005, а рядок плану ловить обидва раніше. Якщо загублений failing input трапиться ще раз, це наступний урок.
- R2 нової втечі не має: це R1a до виходу фіксу. 13.10 в `#istl-fe` прозвучало «Все ок по фронту… ще не тестилась», хоча R1 у `returns.md` мав статус `open` з 09.10. Це комунікація поза системою, і урок для Agentic OS тут не дешевий.
