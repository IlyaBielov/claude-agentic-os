## round 1 · 2026-10-21T00:00:00Z

Файли (worktree `src/app/pages/…`), сценарій → причина red:

- `subscription2/subscription2-admin/subscription2-admin.component.spec.ts` (новий; справжній шаблон форми в OnPush-хості, `MatDialog.open` — spy на екземпляр, що інжектує форма):
  - Увімкнення Active zips на активній програмі відхилено — red: немає `[data-testid=subscription-admin-loader]` (+ `formLoad` ще не сигнал).
  - Вимкнення Active zips на активній ZIP-програмі відхилено — red: контрол `active_zips` не повертається в true після 400 `target_area_required`.
  - Лоадер зникає під OnPush-хостом — red: немає `subscription-admin-loader`.
  - Інша відмова лишає правки адміна (400 validation_error, 409) — red: `formLoad()` — ще не функція (сигнал не реалізований); guard парного негатива, після реалізації зелений.
  - Прийняте збереження лишає тогл у новому положенні (чернетка; активна без geo) — red: `formLoad()` ще не сигнал; guard контролю успішного шляху.
- `auto-match-list/components/automatch-program-card/automatch-program-card.component.spec.ts`:
  - Порожні та пробільні штати не рахуються · Лише counties без придатного штату не показуються — red: немає `data-testid=automatch-geo` і лічильник рахує сирі масиви.
  - Пробільний ZIP не рахується, один ZIP в однині — red: немає testid, «1 Zips».
  - Top cities рахуються лише від одиниці · Придатне значення поруч із порожнім · Придатна geo показується як раніше — red лише через відсутній `automatch-geo` (guard-поведінка, текст не змінюється).
- `auto-match-subscription/components/auto-match-subscription-zips/auto-match-subscription-zips.component.spec.ts`:
  - Пробільний ZIP не стає чипом — red: поле малює другий (порожній) чип.
  - Наступне збереження не несе пробільний ZIP — red: `update` несе `['90001','  ','85002']`.
  - Відхилене видалення єдиного придатного ZIP поруч із пробільним повертає лише придатний чип — red: поле повертає і порожній чип (рядок spec map помилково прив'язаний парсером до файлу view, тест лежить у zips-спеку).
- `…/auto-match-subscription-summary-geo/auto-match-subscription-summary-geo.component.spec.ts`:
  - Зведення рахує лише придатні ZIP — red: лічильник «2» замість «1».
- `auto-match-subscription/steps/auto-match-subscription-target-area/…component.spec.ts` (новий):
  - Continue без придатного ZIP показує помилку кроку — red: `setCurrentStepError('Enter at least one ZIP code')` не викликано (контроль з придатним ZIP — зелений guard).
- `auto-match-subscription/components/auto-match-subscription-summary/…summary.component.spec.ts` (новий):
  - Секція geo у зведенні ховається при лише пробільних ZIP — red: секція 02 відкривається (контроль з придатним ZIP — зелений guard).
- `subscription2/subscription2-view/subscription2-view.component.spec.ts` (новий):
  - Перегляд не рахує порожні штати · Перегляд не показує пробільний ZIP — red: рядок States/Zips показується, «2 (1)», «Zips: 90001,».

Compile-only stubs: немає.

## round 2 · 2026-10-21T18:00:00Z

Файли (worktree `src/app/pages/…`):

- `auto-match-subscription/steps/auto-match-subscription-target-area/…component.spec.ts` — Scenario «Continue у режимі штатів без придатного штату показує selectCounty»: states [''] + counties [c1] → red: `setCurrentStepError('Select at least one county')` не викликано, `goToNextStep` викликано. Контроль states ['AZ'] — guard (зелений).
- `auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.spec.ts` (новий; справжній store, `SubscriptionsService` — фейк із settleable-запитом) — Scenario «Клік по джерелу видно одразу, поки PATCH у дорозі»: «ticked at once» і «refused → ticked in flight, then back» — red: чекбокс одразу повертається в непозначений. guard: «When the PATCH answers with the new list should keep the checkbox ticked».
- `auto-match-list/components/automatch-program-card/…component.spec.ts` — переписано: `geoText()` шукає значення за підписом «Geo» (`nextElementSibling`), а не за testid `automatch-geo`, який додає фіча. Тепер на origin/main червоні (на твердженні тексту): «Порожні та пробільні штати», «Пробільний ZIP», «Лише counties…», «Придатне значення поруч із порожнім». Top cities і «Придатна geo як раніше» — guard (зелені на main).

Compile-only stubs: немає.

## round 3 · 2026-10-21T19:00:00Z

Fix round, регресійні тести (AC5). Файл `auto-match-subscription/components/auto-match-subscription-sources/…component.spec.ts`, у блоці Scenario «Клік по джерелу видно одразу, поки PATCH у дорозі»; Space через focus + keyboard (під час PATCH сітка має pointer-events: none):

- «same source toggled again while PATCH in flight → should untick and send list without it» — red: другий PATCH несе Triple (рахується від store, не від shownSources).
- «another source toggled while PATCH in flight → should send both changes» — red: другий PATCH не містить Triple.
- «refused source followed by another control's request → not ticked again in flight» — red: Triple знову позначений (optimisticSources не скидається).

Compile-only stubs: немає.

## round 4 · 2026-10-21T20:00:00Z

Fix round, AC5: пункт «effect() пише в інший сигнал у sources.component.ts:45» — тест не додано. Фікс (effect → linkedSignal) зберігає поведінку: шість тестів sources spec (3 з round 2, 3 з round 3) уже покривають її і мають лишитися зеленими. Спостережуваної різниці між effect і linkedSignal через публічну поверхню нема (обидва скидають optimistic при isLoading=false; guard `isLoading() &&` у shownSources однаковий), а перевірка тексту файла — white-box. Спеки не змінювались, freeze пропущено.

## round 5 · 2026-10-21T21:00:00Z

Fix round, пункт `own` (sources.component.ts:34, гостьовий оптимістичний набір). Файл `auto-match-subscription/components/auto-match-subscription-sources/…component.spec.ts`, блок Scenario «Клік по джерелу видно одразу, поки PATCH у дорозі», новий хелпер `setupGuest` (store.setIsGuest(true), справжній store):

- «guest unticks a source and another control then writes every source to the store → ticked again, next toggle of another source keeps it» — red на твердженні `toBeChecked`: чекбокс лишається непозначеним (optimistic не скидається, бо isLoading гостя не змінюється).

`fe-check ac 5` цей файл не бере (пункт `own`, поза мапою AC5; `ac own` не підтримується) — червоне підтверджено через `fe-check test <файл>`: 1 failed | 6 passed.

Compile-only stubs: немає.
