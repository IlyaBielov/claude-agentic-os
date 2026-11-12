# План — ISTL-7863
Смуга: S — 3 файли, без нового екрана (html + store + spec у вже існуючій формі Registration settings)

## Розуміння
- Що змінюється для користувача: в Admin → Settings → Registration settings, поруч із полем «Abandon email delay», з'являється тоггл «Send registration reminder email». Поки він вимкнений, платформа не шле «Finish Your Registration in 24 Hours – Get $100…» тим, хто кинув реєстрацію; увімкнений — нагадування йде як раніше, через `registrations_email_delay` хвилин. Після релізу тоггл вимкнений скрізь: рядка `registrations_email_enabled` у БД нема, а BE (PR #973) трактує відсутність як «вимкнено» — FE нічого не сіє.
- Чого не робимо: пункти 1–2 тікета (пауза онбординг-дріпу на 14 днів, news-розсилки лише engaged-сегменту) — не код FE: опис каже «може бути конфігурацією», Sergey 02.11 каже, що auto_send зупиняється через адмінку, а інші листи при реєстрації ще треба знайти (адресовано Stanislav). Дні 15–29 дріпу і «вмикати лише для нових реєстрацій» — маркетинг / BE, FE не чіпає. Поле затримки не блокуємо при вимкненому тогглі (тікет цього не просить). Незавершені реєстрації, GHL / Zoho — не чіпаємо (AC7 — BE).
- Суперечності: нема. Опис (Sergey, редагування 23.10) і коментар Sergey 02.11 говорять одне: тоггл — код, дріп і news — конфігурація / пошук листів поза цим тікетом.

## Контракт FE↔BE
| Запит | FE шле / читає | BE робить | Доказ |
|---|---|---|---|
| `GET /api/settings/admin` | читає `registrations_email_enabled.value` — `"true"` / `"false"` / рядка нема; `"false"` → `false`, інший рядок → у контрол як є (mat-slide-toggle приймає `"true"` як увімкнено, так само як `is_rate_limit_active`) | віддає всі рядки Set | FE `settings.component.ts:192-199`; BE `controllers/settings.js:104`; stl-dev `settings`: рядка `registrations_email_enabled` НЕМА (06.11), є `registrations_email_delay="1"`, `is_rate_limit_active="false"` |
| `POST /api/settings` `{slug:'registrations_email_enabled', value:true\|false}` — перше збереження, бо рядка нема (`method:'add'`) | boolean із контролу як є (`false !== null`, тож не відкидається) | `new Set({slug, value})`, Mongoose приводить boolean до String `"true"`/`"false"`; `public:false` за замовчуванням — крон читає `Sett.findOne` без `public`, тож public не потрібен | FE `settings.component.ts:339-354, 475-482`, `settings.service.ts:385-393`; BE `controllers/settings.js:148-171`, `models/Set.js:12-19` |
| `PATCH /api/settings/:id` `{value}` — наступні збереження (`method:'edit'`) | те саме значення | `$set value`, `date_updated`, запис у логи | FE `settings.component.ts:468-486`; BE `controllers/settings.js:173-250` |
| крон `cron/registrations.js send()` (раз на 30 хв; на dev — лише `POST /api/crons/start {type:'registrations'}` адміном) | — | за PR #973: читає `registrations_email_enabled`, виходить одразу, якщо не `'true'`; відсутній рядок = вимкнено; поки вимкнено, `date_send_email` не ставиться | **не перевірено локально**: checkout `ispeedtolead-be` на `main` — `cron/registrations.js:13` читає лише `registrations_email_delay`, `controllers/crons.js:169-171` тригер; поведінка — з Technical notes тікета і PR #973 (merged → dev 05.11) |

Збереження сторінки — один запит на змінений slug: тоггл сам по собі = один запит. Якщо адмін змінив і затримку, і тоггл — два незалежні запити; невдалий потрапляє в модалку «The server rejected these settings» (`settings.component.ts:496-503`), другий лягає. Ок, нічого нового не треба.

## Кроки
### AC4 — тоггл «Send registration reminder email» у Registration settings
- `src/app/pages/admin/settings/settings.store.ts` — у групі `// Registration` (рядок ~304) додати `registrations_email_enabled: [false]` поряд із `registrations_email_delay`. Default `false` = вигляд «вимкнено», коли рядка в БД нема.
- `src/app/pages/admin/settings/registration-settings/registration-settings.component.html` — перед `form-row form-row-2` (рядок 31) блок `div.form-element` за зразком `is_rate_limit_active` (рядки 2–9): `<mat-slide-toggle formControlName="registrations_email_enabled" color="primary" data-testid="registration-reminder-toggle">Send registration reminder email</mat-slide-toggle>` + підпис `p.m-t-5.m-b-15.color-gray`: «"Finish Your Registration" email to sign-ups left unfinished longer than the delay below. Off: nothing is sent and nobody is queued.» `MatSlideToggleModule` уже в imports (`.component.ts:32`). SCSS не чіпаємо — `.registration-settings mat-slide-toggle` уже стилізований (`.scss:1-5`).
- `src/app/pages/admin/settings/registration-settings/registration-settings.component.spec.ts` — один кейс: тоггл рендериться вимкненим і клік ставить `store.form.controls.registrations_email_enabled` у `true` + `dirty` (саме dirty робить slug частиною збереження — `settings.component.ts:328-334`).

### AC5–AC7 — поведінка крону, GHL / Zoho
- Код FE не чіпається: це BE (PR #973 у dev). У плані лише як QA-кейси на dev.

### AC1–AC3 — дріп, news engaged
- Поза FE (див. «Чого не робимо» і Open questions).

## Тести
- AC4 ★ unit: `registration-settings.component.spec.ts` — тоггл є, за замовчуванням вимкнений, клік → контрол `true` і `dirty` | QA: TC «перше збереження з увімкненим тогглом → `POST /api/settings` зі slug `registrations_email_enabled`, у `stl-dev.settings` рядок `"true"`; вимкнути → `PATCH …/:id` `"false"`; перезавантаження — стан тримається»
- AC5 ★ QA (BE, за згодою людини на тригер крону): тоггл вимкнений, тригер `registrations` → у `registrations` зі `status:'incompleted'` `date_send_email` лишається `null`; без згоди — BLOCKED (середовище), не код FE
- AC6 ★ QA: тоггл увімкнений, той самий тригер → `date_send_email` ставиться (на dev `registrations_email_delay="1"` хв)
- AC7 ★ QA: незавершена реєстрація й далі створюється в `registrations` — FE-кодом не зачеплено, лише читання БД
- AC1–AC3 ★ не перевіряються в цьому тікеті (поза FE)

## Рішення
- Той самий патерн, що `is_rate_limit_active`: boolean у контролі, без конвертації — `settings.component.ts:437` шле boolean, Mongoose зберігає `"true"`/`"false"`, читання `"false"`→`false` уже є (`:196`). Нового коду в батьківській сторінці не треба.
- `public` не ставимо: крон читає `Sett.findOne` без `public`, а для користувачів ця настройка не потрібна.
- Поле затримки не вимикаємо при вимкненому тогглі — тікет просить лише вимикач; підпис під тогглом пояснює зв'язок.
- Нічого не сіємо в БД: відсутній рядок = «вимкнено» за BE, це і є «off after release on all environments».

## Measurement
measure: not needed — один тоггл у адмін-формі, жодного шляху рендера чи запиту, що залежить від обсягу даних.

## Open questions
- (settled — research gate 06.11: FE лише тоггл) Скоуп: чи закриваємо цей тікет з боку FE лише тогглом (пункт 3), а пункти 1–2 (пауза дріпу на 14 днів, news лише engaged) і «інші листи при реєстрації» (Sergey → Stanislav, 02.11) лишаються за BE / маркетингом поза цим тікетом? Рекомендую так: у коді FE ні дріпу, ні news нема, а дні 15–29 і «вмикати лише для нових реєстрацій» чекають маркетинг (Nane / Andrew).
