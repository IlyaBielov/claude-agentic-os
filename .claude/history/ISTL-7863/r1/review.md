## round 1 · tree c46c13d8702f00551c5e3c95cfb62db19fa0b51a · reviewer

## Review: ISTL-7863 — тоггл «Send registration reminder email» (повний раунд)

Блокуючих проблем немає. Зміни ще не закомічені (`origin/main...HEAD` порожній), тож рев'ю зроблено по робочому дереву, а не по комітах. Змінено 3 файли: `settings.store.ts`, `registration-settings.component.html` і `.spec.ts`. Нових (untracked) файлів немає. `fix-list.md` порожній, бо це перший раунд, і перевірки фіксів немає.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/pages/admin/settings/settings.component.ts:339-361, 401-446` — проблема була й до цієї зміни, але новий slug її зачіпає. `outputData` не очищається після збереження. Сценарій: рядка `registrations_email_enabled` у БД ще немає, адмін вмикає тоггл, тисне Save (іде `POST`) і одразу тисне Save вдруге, нічого не змінивши. Тоді в `outputData` лишається елемент із `method:'add'`, і йде ще один `POST /api/settings` з тим самим slug. Якщо в BE `Set.slug` не унікальний, у БД з'явиться дубль рядка. Якщо унікальний, вийде модалка «The server rejected these settings». Якщо між збереженнями змінити будь-яке поле, debounce знову рахує dirty-контроли вже з оновленим `settings()`, і запит стає `edit`. BE-репозиторію локально немає, тож унікальність не перевірено. Варто перевірити в QA: подвійний Save на чистому середовищі.
- Поведінку AC5/AC6 (ранній вихід із `send()`, `date_send_email` лишається порожнім) і те, що відсутній рядок вважається вимкненим, забезпечує BE PR #973. Локально це не перевірено, у плані це теж позначено. Підпис «Off: nothing is sent and nobody is queued» правдивий лише за умови такої поведінки BE.
- AC1–AC3 (пауза дріпу, news лише для engaged) не входять у скоуп FE. Це погоджено на research gate. Тікет за ними FE не закриває.
- Spec перевіряє тоггл лише на рівні контролу (`value`/`dirty`). Що на Save піде запит із `slug:'registrations_email_enabled'` і boolean-значенням, юніт-тестом не покрито. Це закриває QA-кейс плану.

### Verified OK
- Контракт `GET /api/settings/admin`: `assignForm` перетворює `"false"` на `false`, а `"true"` кладе в контрол як рядок, і `mat-slide-toggle` показує його увімкненим. Якщо рядка немає, лишається default `false` зі стору. Це відповідає AC4: після релізу тоггл вимкнений.
- Контракт збереження: клік робить контрол dirty, `onFormChange` додає його в `outputData`. Якщо рядка немає, іде `create` (`POST /settings` з `{slug, value:false|true}`). `create()` відкидає лише `null`, тож `false` не губиться. Якщо рядок є, іде `update` (`PATCH /settings/:id` з `{value}`). Гілки `else` в `onSubmit` шлють boolean без перетворення, так само як `is_rate_limit_active`. `public` не потрібен, бо slug не входить у `PUBLIC_WARM_TRANSFER_SLUGS`, а крон читає налаштування без `public`.
- Після збереження `updateSettings()` оновлює `settings()`, і наступна зміна вже йде через `edit` з `_id`.
- Шаблон: використано reactive `formControlName`, `MatSlideToggleModule` уже імпортований, Tailwind і template-driven форм немає, `innerHTML` не додано. Тоггл стоїть поруч із полем «Abandon email delay», як просить тікет.
- Тест: роль `switch` з accessible name, перевіряє стан за замовчуванням, `value === true` і `dirty`. Це відповідає кроку плану.
- RxJS і сигнали: нових підписок немає, і нових станів loading/error не з'явилося.
