## Plan: ISTL-7787 · раунд r3 — очищене поле спільного range-компонента лишає `0`; Reset одразу після обрізаної межі; Max усередині останнього скінченного відра = «без обмеження» (правило QA, всюди); клік у поле очищує показану межу

### Scope
- Files to modify:
  - `src/app/modules/search-filters/components/filters-range/filters-range.component.ts` (`acceptTyped` :503-525, `onBlur` :541-560, `writeFields` :781-812; новий `onFocus(side)`; `cleared` поруч із `boundShown` :245)
  - `src/app/modules/search-filters/components/filters-range/filters-range.component.html` (`(focus)` на двох number-полях, :7-21 / :30-44)
  - `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts` (`bucketSpanOfRange` :337-343 — max-гілка; min-гілка :332-335 без змін)
  - `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts` (нові `describe('Scenario: …')` поруч із :430-454; переписати `:271-283`, `:355-360`, `:362-375`)
  - `src/app/modules/search-filters/components/filters-range/filters-range.utils.spec.ts` (новий блок для `bucketSpanOfRange` — прямих кейсів на нього у файлі нема, :47-150)
  - e2e (гілка `feature/ISTL-7787-add-year-built-filter-leadfeed` у `e2e-tests`, worktree відновлює `e2e.sh setup ISTL-7787` — `rules/e2e-repo.md` § Return; у `main` e2e-репо ні `UI-LEADFEED-FILTER-04..06`, ні `pages/shared-sections/leads-list/filters-more.dialog.ts` немає — тільки на гілці тікета): `pages/shared-sections/leads-list/filters-more.dialog.ts` (локатори Years of ownership / Lot size / Reset / один non-range фільтр), `tests/ISTL/UI/LeadFeed page/year-built-filter.spec.ts` (`UI-LEADFEED-FILTER-07`, `-08`, `-09`; `LEADFEED` і `FILTER` є у словнику `scripts/test-id-registry.json:26, :41` — нової лексики нема), `Documentation/subsystems/ui-leadfeed.md` (freshness-мапа)
- Files to read for context: `filters-range.utils.ts` (:134 `snapBucketRange`, :169-178 `snapMax`, :324-346 `bucketSpanOfRange`), `filters-range.component.ts` (:211-238 `spanToRange`/`normalizeSpan`, :667-701 `finalize`, :706-728 `commitBucketSpan`, :814-822 `boundText`), `filters-more.component.ts` (:618-636 `resetAll` → :630 `updateForm` → :658 — `form.reset` → `writeValue(null)` синхронно в тому ж тіку, що й клік), `filters-more.component.html` (:348 Square footage, :418 Lot size, :444 Years of ownership, :470 Year built — чотири хости `app-filters-range`, усі bucket; :682 `[disabled]="!hasSelection()"`, :683 `(click)="resetAll()"`), `search-filters.utils.ts:68` (Lead price знято, ISTL-7577), `ispeedtolead-be/utils/leadParams.js:47-72, 318-343, 345-369` (enum-и `square`, `owned_years`, `lot_size`, усі `premium: true`), `.claude/specs/search-filters/spec.md:569-589, 2200-2241, 2317-2318`, `.claude/history/ISTL-7787/retro-1.md` § Чиє це, § Регресійний сценарій, `work/ISTL-7787/state.md` (`plan gate:` — обидві відповіді 2026-10-21)
- Acceptance criteria:
  - AC1 «Year built стоїть під Years of ownership, у тому ж стилі» → already true: r1/r2 (`f09c3d6f5`), `filters-more.component.spec.ts:719-747`, e2e `UI-LEADFEED-FILTER-04` зелений на дереві `a545248b4` (`history/ISTL-7787/r2/verify.md:4`); цей раунд не чіпає секцію, стилі чи порядок
  - AC2 «Стопи слайдера <1900 … 2010+» → already true: `filters-range.component.spec.ts:135-160`, `filters-range.utils.spec.ts:50-85`, `UI-LEADFEED-FILTER-04` (`r2/verify.md:6`); шкала не змінюється
  - AC3 «Поля і слайдер поводяться точно як Years of ownership» → this round: дефект 2 QA (очищене поле лишає `0`, далі `02`/`025`; Reset одразу після обрізаної межі лишає `0`) чиниться в спільному `FiltersRangeComponent`; дефект 1 QA (Max 40 → `50` без `50+`) чиниться за рішенням гейту «правило QA, всюди» у `bucketSpanOfRange`; показана межа очищується кліком у поле за рішенням гейту «клік у поле очищує»
  - Out of scope: лічильник «N leads in range» під слайдером (ISTL-7681, Slack 2026-10-19); `migrateLegacyYearBucket.js --apply` (BE, Vladimir); межовий рік у нижньому відрі (Natalia 2026-10-16: Min 1920 звужує, без `<1900` — лишається); `Reset all filters` задізейблений без вибраних фільтрів (`filters-more.component.html:682`, ISTL-7405) — не вмикаємо його для показаної межі (рішення «клік у поле очищує» знімає симптом з боку поля); відсутність підписів тиків у секціях, крім Year built (`spec.md:2184`); 200-мс `ECHO_WINDOW_MS` як число (`filters-range.component.ts:250-251`) — змінюється лише те, ХТО його оновлює (крок 3); `snapBucketRange` (`utils.ts:134-217`) — снап не змінюється, змінюється лише те, що означає снапнутий Max на стелі.

**Звідки дефекти (трасування по коду worktree = main + `f09c3d6f5` + `267fd697f` + `a545248b4`; стан `origin/main` і `origin/dev` — за фактами критика з git):**
- **Дефект 1 — наш, свідомий, затверджений на retro-1 лише для Year built; на гейті плану 2026-10-21 людина обрала правило QA для всіх секцій і Year built.** `267fd697f` прибрав обхід `max >= scale.ceiling` у `bucketSpanOfRange` (`retro-1.md:21`), і спеки `:355-360`, `:362-375` пінять саме те, що бачить QA. Трасування Max 40 (Years of ownership): `onBlur` → `finalize` :675-677 → `dropBounds` (40 < 50, не паркується, :296-301) → `snapBucketRange` → `snapMax(40)` = 50 (`containingClosed` → `30-50`, `utils.ts:169-171`) → `bucketSpanOfRange(null, 50)` → `to` = 7 (`30-50`, :337-343), не 8 → поле `50` (`spanToRange` :223), ручка на boundary 7, payload без `50+`. Year built Max 2005 → 2010 → `to` = 7, без `2010-2025`. Lot size Max 15 → 20 → `10-20`, без `20+`. Обмін місцями Min 2005 / Max 1975 (`:271-283`) → `finalize(1975, 2005, 'both')` → той самий `snapMax(2005)` = 2010 → той самий `to` = 7. **На prod (origin/main `utils.ts:322-324` `max >= scale.ceiling ? count`)** Max 40 без Min давав span `{0, 8}` → `normalizeSpan` → `null` (:237) → фільтра не було взагалі; `50+` потрапляло в URL лише разом із Min.
- **Дефект 2 — давній (ISTL-7443), не регресія #918; Year built його НЕ має.** `BoundDisplay` / `boundShown` / `parked` є на `origin/main` (`filters-range.component.ts:45`, `:221`, `:743-748`) без `openEdge`; `origin/dev` не змінює `filters-range.*`. Кроки QA: Min `10`, Tab, виділити, Delete, Tab: `onMinInput` → `acceptTyped` :504 `parse('')` = `null` → `boundShown.min` не чіпається (:517 пропускає `parsed === null`); `onBlur` :553-554 → `edited = 'min'` → `finalize(null, null, 'min')` → `commitBucketSpan` :706-707 → `writeFields` :796-800: `parked('min', null)` → `openEdge('min')` хибне (`openStartIndex === null`, перше відро `0-1`) → `boundDisplay === 'min'` → `true` → `boundText` :816-822 → `"0"`. Для Year built `openStartIndex = 0` → `parked` одразу `false` → поле порожнє (`:443-447` зелений). Lot size і Square footage (закрита підлога `0`) показують `0` тим самим шляхом. Далі `Reset all filters` задізейблений (draft порожній, `html:682`); набір `2`, `5` у поле з текстом `0` дає `02`, `025` (нативний number input дописує), `parse('025')` = 25 → snap до `20-29` → поле `20`. **Другий шлях:** `Reset` при увімкненій кнопці одразу після обрізаної межі — `onBlur` :543 ставить `lastUserEditAt = Date.now()` ДО перевірки dirty (:544), а клік по Reset сам blur-ить сфокусоване поле; `resetAll` :618 → `updateForm` :630/:658 → `writeValue(null)` синхронно → `writeFields` :790 `echo` = true → :799 повертає `boundShown.min` = true → `0` лишається (Min `-5`, Tab, Reset). **Третій шлях:** ручка Min, перетягнута на закритий край, показує `0` (`:552-554`, наша спека r2; `previewBucketSpan` :605 → `setBucketSpan(…, 'min')` → :796-800) при порожньому draft → Reset задізейблений → набір `2`, `5` → `02`/`025`; те саме після набраного `-5` → `0` (`acceptTyped` :517-521). Рішення гейту: фокус у полі з показаною межею очищує текст, ручка лишається.

### Steps
#### AC3 — Поля і слайдер поводяться точно як Years of ownership
1. У `acceptTyped` (`filters-range.component.ts:503-525`) порожній текст (`parsed === null` через `el.value === ''`) позначає сторону як «очищену» — плоске поле `cleared: { min; max }` поруч із `boundShown` :245 (не сигнал — та сама причина, що в :240-245) — і скидає `boundShown[side]`; непорожній parse знімає позначку. Позначку також знімають `onMinSlide` / `onMaxSlide` :572-600 і slide-commit :617-641 для своєї сторони (ручка на закритому краї далі показує `0`, `:552-554`, живий spec `:2233`) і `writeValue` :428 (зовнішнє значення). — `filters-range.component.ts` — інакше `echo ? this.boundShown[side]` (:799) поверне `0`, показаний раніше обрізанням `-5 → 0`.
2. У `writeFields` (:796-800) `parked(side)` повертає `false`, коли `cleared[side]` — це ЄДИНЕ місце, де «очищене ≠ обрізане» діє. `onBlur`'s `edited` (:553-554) і `finalize`'s `boundDisplay` (:682-683) НЕ змінюються: очищена сторона лишається «відредагованою» для правила «нередагована сторона тримає свою зафіксовану межу» (:678-680), тож ручка Max на стопі 7 (`50` / `2010`) після очищення Min не повертає `50+` / `2010-2025` (рядок-контроль «Очищення Min не повертає відро, виключене ручкою»). Одне правило для трьох живих секцій із закритою підлогою (Square footage :348, Lot size :418, Years of ownership :444) і — за побудовою, бо `writeFields` спільний для обох режимів (:697, :707) — для незмонтованого numeric-режиму; Year built і відкриті краї не змінюються (`openEdge` :797 відпрацьовує раніше у тому ж `parked`). — `filters-range.component.ts`
3. У `onBlur` (:541-544) `lastUserEditAt = Date.now()` переноситься ПІСЛЯ перевірки dirty: blur без редагування — не редагування, і `writeValue(null)` від Reset, що прийшов у тому ж тіку, що й blur, бачить `echo = false` і стирає показану межу (:787-790 — «a reset … blanks it again, which is the at-rest design»). Коментар :246-250 лишається правдивим: round-trip коміту йде тільки після dirty-blur. — `filters-range.component.ts` — рядок «Reset одразу після обрізаної межі».
4. Рішення гейту «клік у поле очищує»: `(focus)="onFocus('min')"` / `(focus)="onFocus('max')"` на обох number-полях (`filters-range.component.html` :7-21, :30-44 — подієвий біндинг у шаблоні, не `@HostListener`, `angular-conventions.md`) → `onFocus(side)`: якщо `boundShown[side]` — текст стає `''` (сигнал `minText`/`maxText` і `el.value`, як у :519-521), `boundShown[side] = false`, `cleared[side] = true`; інакше нічого. Blur без набору нічого не перезаписує (`:544` ранній вихід — `minDirty`/`maxDirty` хибні), ручка лишається де була, `lastUserEditAt` не чіпається. Справжнє значення (Min `2024` → `2010`, `:2217`; Max `1850` → `1900`) не є показаною межею (`boundShown` лише при `value === null`, :518) — фокус його не стирає. — `filters-range.component.ts/.html` — рядки «Клік у поле очищує показану межу».
5. Рішення гейту «правило QA, всюди»: у `bucketSpanOfRange` (`filters-range.utils.ts:337-343`) snapped Max, що дорівнює `scale.ceiling` (`50` / `20` / `5000` / `2010`), дає `to = count` (відкрите відро включене) — тільки max-гілка; min-гілка :332-335 без змін (Min `1920` → від `1900-1950`, `:340-345`, retro-1 § Втеча 1, Natalia 2026-10-16). Єдиний викликач — `finalize` :677 (Grep `bucketSpanOfRange` по `src/app`: :23 import, :677 виклик, :324 визначення); slide-шлях (`commitBucketSpan` зі `spanFromHandle`, :623/:636) його не проходить — ручка на стопі 7 далі виключає відкрите відро (`:181-197`, `:493-528`). Переписати `:355-360` (Max 2005 сам → `onChange(null)`, поле `''`, ручка `8`), `:362-375` (Max 45 сам → `null`; Min 10 + Max 45 → `['10-14','15-19','20-29','30-50','50+']`), `:271-283` (обмін Min 2005 / Max 1975 → Min `1970`, Max `''`, `YEAR_VALUES.slice(3)`); `:377-383` без змін; оновити docblock :317-323 («a snapped 2010 … does not reach the open one» — тепер лише для min-сторони). Новий блок у `filters-range.utils.spec.ts` для `bucketSpanOfRange` (snapped max = ceiling → `to = count`; min на floor → `from` = індекс першого скінченного відра — без змін). — `filters-range.utils.ts`, `*.spec.ts`
6. RED-спеки в `filters-range.component.spec.ts` поруч із `:430-454`: `describe('Scenario: …')` для рядків unit spec map на існуючих `mount`/`typeKeys`/`type`/`blur`/`release`/`el`/`lastValues` (:87-120); Square footage — fixture `['0 - 500','500 - 1000','1000 - 2000','2000 - 3000','3000 - 4000','4000 - 5000','5000+']` (BE `leadParams.js:59-67`, testid `filters-range-square-footage-min`); Lot size — `['0-0.25','0.25-0.5','0.5-1','1-2','2-5','5-10','10-20','20+']` (`leadParams.js:356-365`). Набір `2`, `5` — через `typeKeys` (по клавіші, retro-1 § Втеча 1); перед `typeKeys` ассерт `el(min).value === ''` — бо `type` пише весь префікс (:90-94) і `['2','25']` сам по собі дописування не доводить (критик, advisory). Фокус — `el(min).dispatchEvent(new Event('focus'))`. Для Reset-сценарію — `vi.spyOn(Date, 'now')` (T на dirty-blur, T + 500 на blur без dirty і `writeValue(null)`); fake timers не потрібні (`reference_unit_testing_traps`). Рядок-контроль «Очищення Min не повертає відро, виключене ручкою» зелений на HEAD за задумом — він стереже крок 2. — `filters-range.component.spec.ts`
7. `fe-check.sh ISTL-7787 ac 3`: нові спеки + переписані `:271`, `:355`, `:362` + усі існуючі рядки AC3 (`:286-353`, `:377-556`) зелені — доказ, що решта Year built не зрушила.
#### e2e
8. `e2e.sh setup ISTL-7787` (worktree із запушеної гілки; перед тим `e2e.sh status` — чи гілка на remote, retro-3 § Тертя 2). `filters-more.dialog.ts`: локатори `filters-range-years-of-ownership-min|max|min-handle|max-handle`, `filters-range-lot-size-min|max`, кнопка `Reset all filters` (`getByRole('button', { name: 'Reset all filters', exact: true })`), один non-range фільтр модалки, що вмикає Reset (Occupied → `Owner Occupied`). `year-built-filter.spec.ts`: `UI-LEADFEED-FILTER-07` (★ AC3), `-08` (правило QA на реальному фіді), `-09` (Reset після показаної межі + клік у поле очищує); `Documentation/subsystems/ui-leadfeed.md` — `last_touched` = `date +%F`. Жодного `page.route`: тести читають URL/поля, не дані (лічильники — ISTL-7681, не перевіряються).

### Decisions
- Обидва Open question закрито на гейті плану 2026-10-21 (`state.md` `plan gate:`): «правило QA, всюди» і «клік у поле очищує» — план і сценарії несуть лише обрані варіанти; рядки «варіант коду» і «ручка на краї → порожнє» знято.
- Фікс у `writeFields` через позначку «очищено» («очищене ≠ обрізане») — chose це over «не показувати межу після blur взагалі»: показ обрізаної межі — розгорнутий контракт (`spec.md:580` «Обрізання до меж», `:2217` Min 2024 → `2010`, спеки `:396`, `:417`) і відповідь на попередній репорт «clears instead of clamping» (`filters-range.component.ts:513-516`) · B повернув би той баг.
- Позначка діє тільки в показі (`writeFields`), не в `edited`/`finalize` — chose over «очищена сторона = `null` у `boundDisplay`»: `finalize` :682-683 читає той самий токен як «яку сторону редагували», і `null` перерахував би `to` з показаного `50`/`2010` → `dropBounds` (:296-297, `max >= hi`) → `null` → `bucketSpanOfRange` дав би `to = count` і повернув `50+`/`2010-2025` (саме те, від чого стереже :678-680) · B зламав би `:493-528` і потребував би ще одного блокувального сценарію.
- Правило «Max на стелі = без обмеження» живе в max-гілці `bucketSpanOfRange` (`utils.ts:337-343`), не в `finalize` — chose over гілку в компоненті: одне місце, один викликач (:677), і обмін місцями (`:271-283`) проходить через нього сам — пара Min 2005 / Max 1975 після свопу дає Max на стелі, отже `2010-2025` включене (наше читання рішення гейту для свопу, рядок «Обмін місцями на blur») · B лишив би обмін на старому правилі і два правила на один типед-шлях.
- Набраний Max, що снапиться на стелю, лишає поле ПОРОЖНІМ і ручку на відкритому краї (Max 40 → поле `''`, ручка на `50+`) — chose over «показати `50`, як на prod»: так уже поводиться набрана стеля (`:2227` Min 1900 сам → `null`, поле порожнє; `:362-375` Max 50 → `null`) і ручка на відкритому краї (`:2232`), і саме так це описано в Open question 1, яке людина затвердила · B вимагав би окремого `boundShown` для «снапнуто на стелю» і суперечив `:2232`.
- Фокус-очищення — подієвий `(focus)` у шаблоні + метод `onFocus(side)` — chose over `effect`/`HostListener`: `angular-conventions.md` забороняє декоратори, а стан `boundShown` уже імперативний (:240-245) · B додав би сигнал у каскад, який має лишатися інертним (:253-260).
- Одне правило для трьох живих секцій із закритою підлогою (Square footage, Lot size, Years of ownership; хости `filters-more.component.html:348, :418, :444`) — chose over bucket-only гілку для однієї секції: AC3 каже «як Years of ownership», тобто компонент, не одна секція · Lead price не є секцією LeadFeed (`search-filters.utils.ts:68`, ISTL-7577), numeric-режим `app-filters-range` ніде не змонтований — окремого рядка нема; він покритий за побудовою, бо `writeFields` спільний.
- ★ AC3 у тому ж `year-built-filter.spec.ts` і `filters-more.dialog.ts` (гілка тікета) — chose over новий spec-файл: один Page Object на модалку (r2 plan § Decisions), та сама мапа `ui-leadfeed.md` · B дав би два файли на одну модалку.
- Reset-шлях QA — і unit (`vi.spyOn(Date,'now')`, крок 6), і e2e (`FILTER-09` із увімкненим Reset): unit пінить, що blur без dirty не оновлює `lastUserEditAt`; e2e — що людина після Min `-5`, Tab, Reset бачить порожнє поле.
- Регресійний сценарій retro-1 (`AC3 — retro-1`): п. 1 (Min 1920 → від `1900-1950`, без `<1900`) лишається в контракті (`:340-353`, `FILTER-06`); п. 2 (Max 2005 → без `2010-2025`) скасовано рішенням гейту — рядок `Рік усередині крайнього відра звужує фільтр` переписано, не знято.
- DB не потрібна: відра `square`/`owned_years`/`lot_size` — константи BE (`utils/leadParams.js:59-67, 329-338, 356-365`), приходять через `GET /api/settings/enums`; фікс — логіка показу і межі span.

### Risks
- origin/dev несе чужі зміни лише у `filters-more.*` (ISTL-7681: «N leads in range» під слайдером; `filters-range.*` на dev = main) → цей раунд не редагує `filters-more.*`, конфлікту мержу на наших файлах нема; злите дерево перевірить QA на dev → у FE-Impact назвати кроки QA як тест-план.
- BE-приймання `50+` для `owned_years` на Mongo-шляху не доведено: ключ `premium: true` (`leadParams.js:325`), `controllers/leads.js:469-479` будує регекс із `\b` після `.`, який рядок `50+` не матчить, і відкидає ключ для non-premium; search-service-шлях (`:937-955`) передає значення як є; який шлях обслуговує `/leads` — не встановлено. Для `lot_size` через `$in` доведено (BE-contract). → у FE-Impact не обіцяти, що запит із `50+` повертає лідів 50+ для non-premium чи на Mongo-шляху; `FILTER-08` читає URL/запит, не видачу.
- Правило QA робить Max сам по собі (Max 40 / Max 2005 / Lot size Max 15 без Min) фільтром «без обмеження» — так було на prod; QA може репортити порожнє поле з ручкою на `50+` як «значення зникло» → у FE-Impact пояснити: порожнє поле = «без обмеження» (`spec.md:2232`), ключа в URL немає, з Min — `…;30-50;50+`.
- Нижня і верхня сторони тепер несиметричні (Min 1920 звужує, Max 2005 розширює) — свідоме рішення людини (гейт 2026-10-21) і Natalia 2026-10-16 для нижньої → у FE-Impact одним реченням, щоб QA не завів баг на асиметрію.
- Гілка e2e на remote після teardown: якщо `e2e.sh setup` не знайде `feature/ISTL-7787-add-year-built-filter-leadfeed` в `e2e-tests`, тести `FILTER-04..06` і PO треба відтворити → перевірити `e2e.sh status` першим кроком verify.

### Уроки
- L-004 → рядок «Очищення Min не повертає відро, виключене ручкою» (контроль, зелений на HEAD) і Decision «позначка діє тільки в показі»: `edited` для `finalize` не змінюється; рядок «Набране значення не чіпає нередаговану сторону» стереже, що правило QA діє лише на набраний Max, не на ручку.
- L-006 → Decision про три живі секції (Square footage замість Lead price у сценарії «Порожнє після очищення в кожній секції»); numeric-режим без рядка, бо не змонтований.
- L-023 → правило QA (Oleksii 2026-10-21, ticket.md:136) було поставлене першим і рекомендованим в Open question 1; людина його обрала — план несе його для всіх секцій і Year built, наслідок за prod-кодом (Max сам → без фільтра, ключ відсутній) записаний у сценарії й Risks.
- L-015 → обидві відповіді мали готові сценарії; після гейту лишається один набір (крок 5, рядки `AC3 — plan gate: правило QA`) — зайвого циклу план → implement → review не було.
- L-013 → Files рядка «Reset all стирає поле діапазону» звужені до `filters-range/**` + два файли `filters-more` без spec; `Also touches:` для чотирьох capability, що цитують `filters-more.component.spec.ts`.

### Measurement
measure: n/a — логіка показу в одному lazy-компоненті модалки, перший екран не чіпаємо.

### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7787/scenarios.md

## Brief

- **Orientation:** `work/ISTL-7787/research.md` — `digest` (що людина затвердила на Research) · `user-context` (рішення, включно з гейтом плану 2026-10-21: правило QA всюди; клік у поле очищує).
- **Binding rules:** `rules/angular-conventions.md` · `rules/typescript.md` · `rules/async-signals.md` · `rules/forms-data.md` · `rules/component-patterns.md` · `rules/accessibility.md` · `rules/naming-structure.md` · `rules/figma.md` (html/component.ts) · `rules/domain-knowledge.md` (lead) · `rules/e2e-repo.md` (e2e) · `rules/tdd-bdd.md` · `rules/verify-design.md`

### Index
The ticket touches the shared range slider (`FiltersRangeComponent`) and its bucket utils, plus the More Filters section that hosts it. Year built is wired through `FiltersMoreComponent` and the `year_built`/`year` key mapping. The index describes origin/main, and the worktree already has the Year built commits, so every row below is confirmed by grep in the worktree.

**Component and template**
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:53` — selector `app-filters-range`
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:66` — `FiltersRangeComponent` class (ControlValueAccessor); used by FiltersMoreComponent (imports + template)
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:376` — `testIdSlug` per-instance data-testid
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:676` — `snapBucketRange` call on parked min/max
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:731-739` — chip label via `formatBucketRangeLabel`
- `src/app/modules/search-filters/components/filters-range/filters-range.component.html:12` — min input `filters-range-<slug>-min`
- `src/app/modules/search-filters/components/filters-range/filters-range.component.html:35` — max input `filters-range-<slug>-max`
- `src/app/modules/search-filters/components/filters-range/filters-range.component.html:60` — ticks container
- `src/app/modules/search-filters/components/filters-range/filters-range.component.html:70` — tick labels
- `src/app/modules/search-filters/components/filters-range/filters-range.component.html:97` — min slider handle
- `src/app/modules/search-filters/components/filters-range/filters-range.component.html:114` — max slider handle
- `src/app/modules/search-filters/components/filters-range/filters-range.component.scss:1` — `.filters-range` styles (only stylesheet referencing the component)

**Bucket utils**
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:17` — `RANGE_GROUP_KEYS` (square, lotSize, ownedYears, yearBuilt)
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:33` — `clampAndSwap` (the Max clamp the QA defect concerns)
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:85` — `bucketBounds`
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:99` — `bucketsToRange`
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:134` — `snapBucketRange`
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:226` — `bucketStep`
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:267` — `bucketScale`
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:291-324` — `bucketOptionsInSpan` / `bucketSpanOfSelection` / `bucketSpanOfRange`
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:357` — `formatBucketRangeLabel`
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:378-389` — `isOpenEndedBucket` / `isOpenStartBucket` / `withOpenEdges` (the `2010+` and `<1900` edges)

**More Filters host**
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:99` — `FiltersMoreComponent`; used by FiltersComponent (imports + template)
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:225` — form control `year_built`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:388-457` — lot size key mapping and `ownedYearsParam` (437)
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:440-443` — `yearBuiltParam` (key `year`) and `yearBuiltBuckets` filter
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:502` — `yearBuilt` computed from `ORDERS_YEAR_BUILT`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:681` — `lot_size_range` payload branch
- `src/app/modules/search-filters/components/filters-more/filters-more.component.html:294-302` — `year_built` select section (`filters-field-year_built`)
- `src/app/modules/search-filters/components/filters-more/filters-more.component.html:406-431` — Lot size range section
- `src/app/modules/search-filters/components/filters-more/filters-more.component.html:432-457` — Years of ownership range section (`filters-field-owned_years`, control `lead_details[owned_years]`)
- `src/app/modules/search-filters/components/filters-more/filters-more.component.html:458-476` — Year built range section (`filters-field-year-built-range`-side, `rangeGroupKeys.yearBuilt`, `[buckets]="yearBuiltBuckets()"`)
- `src/app/modules/search-filters/components/filters-more/filters-more.component.scss` — More Filters styles
- `src/app/modules/search-filters/components/filters/filters.component.ts:57` — `FiltersComponent` (app-filters); used by SearchFiltersComponent
- `src/app/modules/search-filters/search-filters.component.ts` — `SearchFiltersComponent` renders FiltersComponent (per `uses`)

**Year values and constants**
- `src/app/shared/constants/year-built-filter-options.ts:2` — `YEAR_BUILT_FILTER_OPTIONS` (the slider stops)
- `src/app/modules/search-filters/constants/search-filters.constant.ts:3` — import of the year options
- `src/app/modules/search-filters/constants/search-filters.constant.ts:30` — `ORDERS_YEAR_BUILT` built from the options
- `src/app/modules/search-filters/models/search-filters.models.ts:18` — `FILTER_MORE_SECTION`
- `src/app/modules/search-filters/models/search-filters.models.ts:40-41` — `ownedYears: 'owned-years'`, `yearBuiltRange: 'year-built-range'`
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:47` — leads schema lists `yearBuiltRange` after `ownedYears`
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:132` — orders schema `yearBuilt`
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:165` — `year_built` chip label map
- `src/app/modules/search-filters/utils/search-filters.utils.ts:38-50` — payload key to group and label map (`lot_size_range`, `owned_years`, `year` → Year built)
- `src/app/shared/components/leads-filters/leads-filters.component.ts:217` — `yearBuiltOptions` from the shared constant
- `src/app/shared/components/leads-filters/leads-filters.component.ts:712` — year chip text via `YEAR_BUILT_FILTER_OPTIONS`

**Owned years and lot size data layer**
- `src/app/core/services/leads.service.ts:490` — `field: 'owned_years'` mapping
- `src/app/core/services/leads.service.ts:313` — `lot_size_range` payload field
- `src/app/core/services/leads.service.ts:739`, `:773`, `:1101` — `ownedYearsOptions`, `ownedYearsOptions2`, `OwnedyearsOptions`
- `src/app/core/services/leads.service.ts:271` and `src/app/core/interfaces/leads.model.ts:260` — `lead_details[owned_years]` typings
- `src/app/core/services/orders.service.ts:229`, `:251`, `:258` — orders `year_built`, `owned_years`, `lot_size` typings

**Routes**
- `src/app/pages/leads/leads-routing.module.ts:5` — `/leads` → LeadsComponent
- `src/app/core/components/main/main.routes.ts:49` — `/leads` lazy load of LeadsModule

**Specs covering this area**
- `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts:26-27`, `:155-260` — year-built min/max inputs, handles, blur snapping, owned_years buckets
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.spec.ts:91-151` — `snapBucketRange` and `formatBucketRangeLabel` cases
- `src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts:234-247`, `:720-775` — owned_years and year_built section order and test ids

**Not in FE scope**
- `migrateLegacyYearBucket.js` (Notes for DEV) is a BE/monorepo script; no FE hit.

### Тести поруч

#### Unit
Root for all paths: `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7787/` (src paths below are relative to it). Living-spec citations are relative to `/home/ilya/WebstormProjects/ispeedtolead/`.

**filters-range.component.ts / .html / .scss**: spec `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts`
- Fakes: TestBed imports only `FiltersRangeComponent` (:128), no providers or Mocked objects. Drives the DOM through helpers `el`/`type`/`blur`/`release` (:87-115), `onChange = vi.fn` via `registerOnChange` (:72-73), and `captions()` on `.filters-range__bound` (:122-125).
- `setPlannedInput` try/catch around `tickLabels`/`labelGrouping` (:49-55), so unknown inputs don't throw.
- Local fixtures `YEAR_BUCKETS` (:15-24) and `OWNED_YEARS_BUCKETS` (:27-36); not shared.
- :135 given year buckets with tickLabels on → captions `<1900` and `2010+`
- :139 → seven interior boundaries labelled in order, no thousands separators
- :154 → both number inputs carry min=1900 / max=2010
- :167 owned_years with tickLabels default → tick marks, no tick-label container
- :172 owned_years → captions 0 and 50+
- :184 max released on boundary 7 → emits buckets up to 2000-2010, no edge bucket, tagged `range:year`
- :189 same → Max field shows 2010, Min empty
- :194 same → group chip `<1900 - 2010`
- :202 min released on boundary 1 → emits 1900-1950 through the open bucket
- :210 same → chip `1900 - 2010+`
- :222 typed Min 1960 / Max 1995 + blur → snaps to 1950/2000, four buckets
- :234 then Max 2030 → field emptied, reaches open 2010-2025 bucket
- :248 Min 1900 / Max 1980 → includes the `<1900` bucket
- :252 same → Min field empty, handle at far left
- :264 only Min 1900 + blur → no constraint, empty filter emitted
- :278 Min 2005 / Max 1975 → swapped and snapped to 1970/2010
- :297 / :301 Min 1920 typed key by key → each keystroke kept; blur emits 1900-1950 up, no `<1900`
- :314 / :318 Max 1980 key by key → emits up to 1970-1980, shows 1980
- :330 Min left on "19" + blur → parks on `<1900`, no filter
- :340 Min 1920 alone → 1900-1950 only
- :347 Min 1920 + Max 1980 → no `<1900` added
- :355 Max 2005 → up to 2000-2010, no 2010+
- :362 owned_years Max 45 → 30-50; Max 50 → 50+
- :377 Max 2010 → no limit
- :396 Min 2024 + blur → clamps Min to 2010 in place
- :402 same → emits 2010-2025, chip `2010+`
- :417 Max 1850 + blur → clamps Max to 1900, not cleared
- :423 same → emits 1800-1900, chip `<1900`
- :443 Min cleared + blur → Min empty, handle 0, Max stays 1980
- :449 same → emits from `<1900` to 1970-1980, chip `<1900 - 1980`
- :465 / :470 Min 1850 + Max 2030 → both fields empty, handles on outer stops, empty filter
- :487 min handle on boundary 1, Max 1990 typed → `<1900` excluded, Min field 1900
- :501 max handle on boundary 7, Min 1950 typed → 2010-2025 excluded
- :525 owned_years max one stop below 50+, Min typed → 50+ excluded
- :532 handles on open edges → 1900 field shows 1900, `<1900` shows nothing; 2010 / 2010+ same
- :545 owned_years Max on 50+ → field empty, Min 0 kept
- :561 screen-reader text → reads `<1900` and `2010+`, not raw spans

**filters-range.utils.ts**: spec `src/app/modules/search-filters/components/filters-range/filters-range.utils.spec.ts`
- Namespace import, no mocks. :6-21 `loose` cast `as unknown as` to reach planned members; its comment says they do not exist yet.
- Local fixtures `rawYearOptions` (:34-35) and `openEdgeYearOptions` (:38-45).
- :50 `withOpenEdges` → first bucket open-start, last open-end, backend value kept
- :62 `bucketScale` → floor 1900, ceiling 2010, open indexes at both ends
- :71 → starts and ends on the nine-boundary axis
- :78 → backend strings kept as option values
- :85 `bucketBounds` → 1900 to 2010
- :92 `snapBucketRange(1960,1995)` → 1950 / 2000
- :99 Max 2030 → clamped to 2010
- :106 Min 1800 → clamped to 1900
- :113 swapped 2005 / 1975 → ordered range
- :122 `formatBucketRangeLabel` open-start only → `<1900`
- :128 open-start range → `<` prefix, no thousands separator
- :134 range reaching open end → `2000 - 2010+`
- :140 open-end only → `2010+`
- :144 middle range → `1950 - 2010`, no separators
- :150 default → keeps thousands separator (square footage)
- Not named by any describe/it here: `clampAndSwap` (:33), `bucketsToRange` (:99), `bucketStep` (:226), `bucketSpanOfSelection` / `bucketSpanOfRange` (:291-324), `isOpenEndedBucket` / `isOpenStartBucket` (:378-389). They are only reached through the component spec.

**filters-more.component.ts / .html / .scss**: spec `src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts`
- Range component is replaced by `FakeFiltersRangeComponent` (:84 `useExisting`, :89 class, :318-335 `overrideComponent`).
- Typed fakes: `Mocked<Pick<…>>` for `UserFiltersService` (:269), `DriverJsService` (:272), `ProvidersService` (:291), `SaleStatusABService` (:300), `SearchFiltersDatalayerService` (:303), `LeadParamsABTextPipe` (:310). Providers at :343-356 include `UserStore`, `SettingsService`, `GrowthBookService`.
- `leadParamsWithYear(yearFilter)` (:246-249) builds the `year` enum param with a filter flag and local `YEAR_VALUES`.
- :719 `year` param filter true → `filters-field-year` directly after `filters-field-owned_years`; fake range is mode bucket, label Year built, groupKey `range:year`, placeholders "Min year"/"Max year"; `lead_details[year]` control defined
- :748 `year` filter false → Years of ownership renders, no year section, no control
- :759 no `year` param → same absence
- :768 entity orders → `filters-field-year_built` chip group renders, no `filters-field-year` range section
- Matching DOM: `filters-more.component.html:295` (`filters-field-year_built`), :434 (`filters-field-owned_years`), :460 (`filters-field-year`).

**search-filters.utils.ts** (year payload / chip): spec `src/app/modules/search-filters/utils/search-filters.utils.spec.ts`
- Imports `RANGE_GROUP_KEYS` from `filters-range.utils` (:4); `GrowthBookService` fake `{ leadParamWording: signal(...) }` (:25-29); real `LEAD_PARAMS_AB` and `LeadParamsABTextPipe`.
- :392-396 `YEAR_GROUP = 'range:year'` and `yearBucket` helper.
- :407 slider buckets → `lead_details[year]` is semicolon-joined backend values
- :422 `test.each` raw strings → exactly one `range:year` chip
- :432 removing the chip with a raw string → `lead_details[year]` null, other keys untouched
- :444 same with the slider option array → nulled
- :465 `handleFiltersFromApi` → raw `1950-1970;1970-1980` kept
- :476-479 `filtersToAPI` → value kept, no `<` or `+`

**Other source files**
- `filters.component.ts`: `src/app/modules/search-filters/components/filters/filters.component.spec.ts`. Fakes: `Mocked<Pick<…>>` for `UserFiltersService` (:216) and `DriverJsService` (:219), `CitiesService` (:115), `makeStore` (:189-197), `DOCUMENT` (:197). Only year-related hit is :163 `lotSizePayloadKey: 'lot_size_range'`. No year_built/year test.
- `leads.service.ts`: `src/app/core/services/leads.service.spec.ts` has describes only for postpone (:30-61). Nothing pins `owned_years` (:490), `lot_size_range` (:313) or the typings.
- `leads-filters.component.ts`: `src/app/shared/components/leads-filters/leads-filters.component.spec.ts` has no year, owned_years or lot_size hits.
- `orders.service.ts`: none.
- Constants and models (`year-built-filter-options.ts`, `search-filters.constant.ts`, `search-filters-schema.constant.ts`, `search-filters.models.ts`): none.
- `leads-routing.module.ts`: no spec; `pages/leads/leads.component.spec.ts` exists (not inspected).
- `main.routes.ts`: none.

**Living specs citing these spec files** (`.claude/specs`, relative to `/home/ilya/WebstormProjects/ispeedtolead`)
- `filters-range.component.spec.ts`: `search-filters/spec.md:589`, `:2198`, `:2241`
- `filters-range.utils.spec.ts`: `search-filters/spec.md:2198`, `:2241`, `:2263`
- `filters-more.component.spec.ts`: `search-filters/spec.md:2181`, `:2198`, plus 30+ others in the same file (e.g. `:1392`, `:1466`, `:2043`); also `automatch-list-filters/spec.md:137`, `:152`, `issues-list-filters/spec.md:37`, `orders-list-filters/spec.md:424`
- `search-filters.utils.spec.ts`: `search-filters/spec.md:63`, `:608`, `:1232`, `:2020`, `:2043`, `:2162`, `:2263`
- `filters.component.spec.ts`: `search-filters/spec.md:92`, `:878`, `:943`, `:1246`, `:1303`, `:1376`, `:1451`, `:1532`
- `leads-filters.component.spec.ts`: `search-filters/spec.md:878`; `icon-system/spec.md:147`
- `leads.service.spec.ts`, `filters-search`, `search-filters.store.spec.ts`: no citation for year-built work in the matches above.

#### e2e
## E2E coverage for the year-built / range-slider / More Filters area

**Verdict: no test reaches the ticket's UI.** Every selector and label in the filters-range, filters-more and year/owned/lot-size rows below resolves to `no test reaches it`. The only UI touchpoint is the closed "All filters" button.

### Component selectors and labels
- `app-filters-range`, `filters-range-<slug>-min|max`, ticks, tick labels, slider handles, chip label: no test reaches it.
- `app-filters-more`, `filters-field-year_built`, `filters-field-owned_years`, `filters-field-year-built-range`: no test reaches it. Grep for `filters-more|filters-range|year.?built|owned.?years|lot.?size|more.?filters` under `pages/` and `tests/ISTL/UI/` finds nothing.
- Labels "Year built", "Years of ownership", "Lot size", "More filters": no test reaches it.
- `app-filters` (FiltersComponent): `pages/shared-sections/leads-list/search-filters.section.ts:14` (`FiltersSection`), wrapped by `leads-list.section.ts:14` (`app-search-filters>section`).
- "All filters" button (`getByRole('button', { name: 'All filters', exact: true })`): `pages/shared-sections/leads-list/search-filters.section.ts:64-66`. It is the only entry point to FiltersMoreComponent, and it is never clicked.
  - `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:44` asserts it is visible. The test's path is the home page's search, filter and sort bar; it asserts the search input and button (`:36-37`), State & County, Status and All filters visibility (`:42-44`), and the Sort-by dropdown and "leads found" text (`:49-50`).
- `/leads` route (LeadsComponent, `main.routes.ts:49`): `pages/lead-feed/leads-feed.page.ts:50-51` opens `${baseUrl}/leads`.
  - Specs using it: `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:170-175`. That spec drives search (`buyLeadBySearch`, `leads-feed.page.ts`), not the filters, and asserts the checkout payment failure.

### Page Object locators that touch this area
- `pages/shared-sections/leads-list/search-filters.section.ts:53-55` (`stateCountyField`), `:56` (`statusDropdown`, `istl-select[formcontrolname="status"]`), `:80` (`sortByDropdown`), `:87-89` (`hideOnHoldAndSoldOutToggle`).
- `pages/lead-feed/leads-feed.page.ts:67` and `:98` consume these. No UI spec reads `hideOnHoldAndSoldOutToggle`.

### API client arrange methods (`utils/clients/http/ispeedtolead/`)
- `routes/api/leads/leads.ts:62` (interface) and `:102` (impl): `getAllLeads(GetAllLeadsRequest)`.
- `routes/api/leads/requests.ts:190-191`: `GetAllLeadsRequest.queryParams: LeadsQueryParams`.
- `routes/api/leads/requests.ts:10`: `LeadsQueryParams`. It has `lot_size_range` (`:95`) and a generic `lead_details?: Record<string,string>` (`:60`).
  - Fields lacking: no `year_built`, `year`, `owned_years` or `square_footage` key, so year-built and owned-years filters can only go through the generic `lead_details` record.
- `routes/api/leads/requests.ts:132-134`: `lead_details` / `form` / `premium_details` as `LeadDetailField[]`. `LeadDetailField` is at `routes/api/leads/responses.ts:9`.
- `routes/api/leads/requests.ts:240-241`: `GetLeadCountRequest` (count under the same query params).
- `routes/api/subscriptions/requests.ts:33-34`: `year_built_min` / `year_built_max`. These are the only typed year-built fields in the client.
- `routes/api/premiums/` and `utils/clients/database/mongo/`: not checked for year fields.

Lead data helpers (not clients): `utils/helpers/lead.helpers.ts:54` (`ownedYears`), `:66-67` (`squareFootage`, `yearBuilt`), `:130-134` (fixed values).

### Test-id vocabulary (`scripts/test-id-registry.json`)
- Grammar: `:3`, `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.
- Domains that fit: `LEAD_SRCH` (`:10`), `LEADFEED` (`:26`), `HOMEPAGE` (`:29`), `LEAD_SAVED_FILTER` (`:14`).
- Groups that fit: `FILTER` (`:41`), `SEARCH` (`:40`), `PAGE` (`:42`), `FLOW` (`:46`).
- No `data-testid` locator for filters exists in `pages/`. Existing locators use roles and text, so a `data-testid` hook like `filters-range-<slug>-min` would be new to the Page Object layer.

### Notes
- A new Page Object for FiltersMoreComponent would have to open the "All filters" modal via `pages/shared-sections/leads-list/search-filters.section.ts:64`.
- The `year`/`owned_years` mapping cannot be checked end to end from the e2e side: no spec sends those keys.
