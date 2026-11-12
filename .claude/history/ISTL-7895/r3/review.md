## round 1 · tree 6c103307c52cfbe53dbb83891852080b66168e53 · reviewer

## Review: ISTL-7895: раунд r3 (некомічена дельта: розкриття телефону власника, години AutoConnect власника в адмін-діалозі, дефолт годин як на BE) і повний діф `origin/main...HEAD`

Головний обсяг рев'ю — некомічена дельта з 14 файлів. Решта `origin/main...HEAD` уже пройшла 4 раунди й змерджена в dev (PR #977). Там я окремо проглянув лише безпекові місця.

### Blocking
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts:289`: `isKnownTimezone` питає `Intl` браузера, а Firefox відповідає не так, як Node на BE.
  - **Що перевірено:** локально в headless Firefox 158 `CST` і `PST` дають RangeError. У Chrome 156 і в Node 22 (тобто на BE) обидві зони приймаються як `America/Chicago` та `America/Los_Angeles`.
  - **Що бачить користувач:** покупець або адмін у Firefox бачить «any time — default», хоча BE дзвонить лише 8:00–21:00.
  - **Відтворення:** покупець без prefs, таймзона профілю `PST`, Firefox, `/auto-match` → на картці «Calling hours: any time — default…».
  - **Чому тест не ловить:** юніт-тест біжить під Node ICU.
  - **Fix:** статичний список того, що приймає BE: `EST`, `CST`, `MST`, `PST`, `HST`; Intl лишити лише для IANA-рядків. Плюс тест, який не залежить від рушія.

### Notes (not blocking)
- `subscription2-admin.component.ts:109`: `revealedOwnerPhone` не скидається, коли в тому самому екземплярі компонента змінюється `subscription().user._id`. На `/auto-match/:id` маршрут читає `snapshot`, тож без перестворення компонента це навряд чи трапиться. У діалозі зі списку кожне відкриття створює новий екземпляр. Захисту від того, що телефон підставиться з чужого власника, все ж нема: можна скидати сигнал разом зі зміною id (той самий `distinctUntilChanged`, що для годин).
- `subscription2-admin.component.ts:457`: якщо розкриття падає, `revealedOwnerPhone` лишається `undefined`. Кожне наступне вмикання тоглу шле новий `GET /users/sensitive`, і BE щоразу пише лог `sensitive_data_request`. План це дозволяє («збій не кешується»), просто треба знати.
- `warm-transfer-program-fields.component.ts:119`: `prefillPhone` робить `setValue` з подією, тож `valueChange` пішов з новим payload. У батька прив'язки на `(valueChange)` нема, а Save читає `payload()` напряму, тому поведінка коректна.
- Таймзону з профілю BE (Node) трактує так: `EST` → `America/Panama`, тобто фіксований UTC-5 без переходу на літній час. Влітку 8–21 «Eastern standard time» означає 9–22 за місцевим EDT. Копі «Eastern standard time» формально чесне, але це питання до BE, не до FE.
- Рядок «Calling hours…» в адмінському діалозі (`warm-transfer-program-fields.component.ts:84`) викликає `callingHoursViewLine` без прапорця. Для `owner` прапорець ні на що не впливає, отже це не баг.

### Verified OK
- **Контракт, R2:** запит `GET /users/sensitive/:id?type=phone` іде лише за трьома умовами з плану (тогл on, поле порожнє, `ownerPhone === 'locked'`), і за умови, що програма ще не має збереженого телефону. Запит у польоті не дублюється. Відписка є в `ngOnDestroy`.
  - Відповідь прийшла, коли тогл уже вимкнено: нічого не заповнюється.
  - Адмін уже набрав номер: його номер не затирається.
  - Збій: поле порожнє, Save блокує модалка «Form invalid…».
- **Контракт, BE-1:** запит `GET {baseUrlV2}/user/admin/auto-connect-preferences/:userId` іде один раз на власника (`distinctUntilChanged`). Після Save (`subscription.set(res)`) він не повторюється, для coupon club не надсилається. Збій ховає рядок, а `null` дає дефолт у таймзоні `subscription().user.timezone`.
- **Картка покупця (`auto-match-list.component.ts`):** prefs → `shown`, `null` → `default` з таймзоною `UserStore.user()?.timezone`, збій → `unknown` («not set yet»), що відповідає рішенню гейта 01.11. Адмін бачить `hidden`, поки запит у польоті — теж `hidden`.
- **Типи:** `TCallingHoursView` став дискримінованим об'єднанням. Усі споживачі (read-only-block, terms-popover, program-fields) ідуть через `callingHoursViewLine` із вичерпним `switch`. Інших перевірок `kind === 'shown'` нема.
- **Копі:** тексти відповідають плану; підказка «Set your own in My Profile → AutoConnect.» показується лише для `self` з прапорцем `auto-connect`.
- **Безпека:** у `format-transcript.pipe.ts` HTML екранується до розмітки. Нових `innerHTML`, `bypassSecurityTrust*` чи небезпечних URL у діфі нема.
- **Спеки дельти:** покривають один запит розкриття, повторний тогл, збій розкриття плюс Save, збережений телефон, години з prefs, дефолт, збій і coupon club, повторний запит після Save. За `check.md` round 1 (tsc, lint, suite, build) — PASS.
## round 2 · tree 682503dc7fa3b79b21d377a546810684bc346f6e · fix delta

## Review: ISTL-7895, фікс-раунд 1 (дельта 6c10330..682503d)

Блокуючих проблем немає. Обидва пункти раунду 1 виправлені, перевірені тести зелені.

### Fix-round check
- **TC10 — fixed.** Нова функція `usableCallingHours` у `src/app/core/services/warm-transfer/warm-transfer.utils.ts:305` повторює умову BE. Я звірив її з `WarmTransferWindowUtil.buyerHours` в istl-monorepo origin/dev (`warm-transfer-window.util.ts:28-44`): там `isValidTimezone(prefs.timezone) && prefs.work_days?.length && end > start`. Функцію викликають обидва місця, що будують `kind: 'shown'`:
  - картка покупця, `auto-match-list.component.ts:89`;
  - адмінський діалог, `subscription2-admin.component.ts:462`.

  Інших місць, що будують `shown`-view, немає (grep). Усі три випадки з репро ('Not/AZone', `[]`, 18→9) тепер дають `default` з таймзоною профілю, і на кожен є spec-кейс.
- **R1 — fixed.** `isKnownTimezone` працює так:
  - EST/CST/MST/PST/HST вважаються валідними за статичним `BE_VALID_PROFILE_ZONES`, без Intl;
  - решта абревіатур із `Timezones.timezones` (EDT, CDT, MDT, PDT, AKST, AKDT) вважаються невалідними. Це збігається з тим, що BE `validTimezone` (`warm_transfer.sale.js:39-46`) робить під Node;
  - IANA-рядки йдуть через Intl, і Firefox їх приймає.

  Spec, що підміняє `Intl.DateTimeFormat` на такий, що кидає помилку, перевіряє рядок 8–21 для PST незалежно від рушія.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts:309` — `hours.work_days.length` без `?.`, а BE пише `prefs.work_days?.length`. У моделі `user-auto-connect-preference.model.ts` в `work_days` стоїть `default: undefined`, тож старий документ без `work_days` теоретично можливий. Що тоді станеться:
  - на картці покупця вилетить TypeError, `catchError` його перехопить, і користувач побачить «not set yet» замість 8–21;
  - в адмінці рядок годин зникне (HIDDEN).

  Це не регресія: `daysLabel(hours.work_days)` у `callingHoursLine` і раніше падав би на таких даних. Чи існують такі документи, я не перевіряв. Виправлення дешеве: `hours.work_days?.length`.
- Перевірка prefs.timezone на BE йде через luxon (`DateTime.setZone`), а не напряму через Intl. Але luxon для IANA так само питає Intl, а prefs за DTO мають тип `UsTimezone` (IANA), тож розбіжності я не бачу.

### Verified OK
- Дельта з 4 файлів прочитана повністю; робоче дерево збігається з деревом 682503d.
- Перевірено, що умова BE `buyerHours` і перевірка таймзони `validTimezone` / `DateUtil.isValidTimezone` в ispeedtolead-be та istl-monorepo (origin/dev) збігаються з FE.
- RxJS: `usableCallingHours` викликається всередині наявного `map`. `catchError` і `startWith` не змінилися, нових підписок немає.
- `npx ng test --no-watch` для `warm-transfer.utils.spec.ts`, `auto-match-list.component.spec.ts` і spec-ів `subscription2-admin`: 3 файли, 153 тести, усі пройшли.
- Безпека: дельта не додає innerHTML, URL чи секретів.
