## round 1 · tree 833a935b5d54c400651b3bbe348b7048e7066f28 · reviewer

## Review: ISTL-7796 — FE: зняті джерела, `2-story`, санітизація query збереженого фільтра

Перший повний раунд: у `fix-list.md` є тільки заголовок `## plan`, пунктів для перевірки немає. Весь diff — незакомічені зміни у worktree (`origin/main...HEAD` порожній) плюс два нові untracked файли `saved-filter-query.utils.ts` і `.spec.ts`. Gate `check.md` round 1 пройшов: tsc, lint, suite, build — PASS.

### Blocking
Немає. Не знайшов жодного випадку, коли користувач або BE отримують хибний результат на реальних даних і це можна відтворити.

### Notes (not blocking)
- `src/app/shared/components/leads-filters/leads-filters-save/saved-filter-query.utils.ts:3-17` — allow-list FE вужчий, ніж у BE `ALLOWED_KEYS` на `origin/dev`. Там є `county`, `city`, `city_details` та інші. Шлях реальний: `savedFilterQuery` у `search-filters.store.ts:70-83` залишає легасі `county` (id округів), якщо у фільтрі нема `county_slugs`. Коментар у коді прямо каже, що тоді `county` — єдине обмеження за локацією. Далі `filtersToAPI` передає його далі, а новий util на збереженні його мовчки викидає.
  - Що станеться: користувач відкриває такий фільтр і натискає Save → Replace. `PATCH` іде без `county`, і фільтр разом зі сповіщеннями розширюється на всі округи. BE `lostRestrictions` цього не помітить, бо ключ до нього взагалі не дійшов. До цього diff `county` зберігався.
  - Чому не blocking: скрипт BE `updateUserFilters` уже дописав `county_slugs` усім фільтрам, де id округу знайшовся. Тож на проді такий випадок рідкісний, і показати його на реальних даних я не можу.
  - Рекомендація: додати до `FILTER_KEYS` хоча б `county`, або взагалі відкидати лише URL-стан за тим самим правилом, що BE `isUrlStateKey`.
- `src/app/shared/components/leads-filters/leads-filters-save/saved-filter-query.utils.ts:44-51` — `lot_size_range` у старому форматі (`1,5;5,inf`, `0 - 1 acre`) FE просто відкидає. BE `convertOldLotSizeRange` у такому разі перевів би його в нові діапазони. Якщо легасі-значення дійде до діалогу збереження, повторне збереження зніме обмеження за lot size. Чи дійде воно туди через `handleFiltersFromApi`, з коду не видно (cannot tell). Після міграції #943 таких фільтрів не має лишитися.
- `src/app/core/services/settings.service.ts:228-232` — фільтр у `getLeadSourceLabels()` зачіпає не лише три пікери з AC1. Його також читають:
  - адмінська категорія: `category.component.ts:171`, multi-select `ressurected_sources`;
  - купон: `coupon-edit.component.ts:138`;
  - редагування ліда: `lead-edit.component.ts:141`;
  - секція Source у My CRM, бо `filters-more` спільний.

  У multi-select Material, щойно адмін змінить вибір, з контролу зникає значення, якого нема серед опцій. Тож `YouTube Ads` тихо випаде з `categories.ressurected_sources` або з купона. У тікеті прибрати його з `ressurected_sources` дозволено лише «confirm with product first». Лідів 2026 року з цим джерелом нема, тож практичної шкоди не бачу, але це варто погодити з продуктом.
- `src/app/core/services/leads.service.ts:596` — `typeOfPropertyOptions` спільний для Lead Feed і My CRM (`filters-more.component.ts:691`). У My CRM старі куплені ліди з `2-story` (до ISTL-6605) тепер не відфільтруєш за цим типом. Це в межах рішення Sergey «прибирайте», просто фіксую побічний ефект.
- `src/app/shared/classes/sources.ts:28-35` — старі ліди з `YouTube Ads` / `Retargeting Leads` (наприклад, куплені в My CRM) втратили іконку й фон чипа. За планом так і задумано, текст лишається.
- `src/app/pages/auto-match-subscription/features/with-lead-sources.feature.ts:95-98` — `hasNoSources` дивиться на сирі `sources`, а `selectedSources` / `excludedSources` — на відфільтровані. Якщо в підписці лише зняті джерела, у summary всі джерела показані як excluded, але `hasNoSources` = false. Це крайній випадок, на дані не впливає.
- `src/app/shared/components/leads-filters/leads-filters-save/leads-filters-save.component.ts:154-158, 174-178` — показ `errorMsg` на 400 від BE не покритий жодним тестом. Це визнає і нотатка implement.
- AI-пошук (`applyAiFilters`) кладе у `filters` ключі, які віддає OpenAI. Промпт на BE в коді не знайдено. Якщо там з'явиться ключ поза allow-list, його тихо приберуть на збереженні (cannot tell).

### Verified OK
- **Контракт `POST/PATCH /api/user_filters`:**
  - `query` з діалогу тепер містить лише ключі контролів Lead Feed: `state`, `county_slugs`, `status`, `search`, `source`, `predictor_rate`, `lot_size_range`, `lead_details[*]`, `unbought`, `unholded`, `visible`, `resurrected`, `providers`, `refund_soldout`.
  - Я звірив їх із `LEADS_CONFIG` (`search-filters-schema.constant.ts`), з `formControlName` і `form.controls[...]` у `filters-more.component.html`, з `TOGGLE_OPTION_BY_KEY` і з варіантом під прапорцем ISTL-7618, який пише ті самі `state` і `county_slugs`.
  - Усі ці ключі є в BE `ALLOWED_KEYS` (`origin/dev`, `user_filter_query.validator.js`).
  - `null` з `filtersToAPI` (state поруч з округами) відкидається, як і раніше, коли `undefined` губився при серіалізації в JSON.
- **AC3:** `utm_*`, `_gl`, `page`, `sort_*`, `open_lead`, `bookmark`, `amp;*` не проходять allow-list. Spec це покриває. Якщо після фільтрації нічого не лишилося → `null` → `Validators.required` блокує кнопку, як і було.
- **AC4:**
  - Токени `a-b`, `a+`, `<a` відповідають BE `VALID_RANGES` (`0-0.25`…`20+`), а `filtersToAPI` склеює їх через `;`.
  - Об'єкт або масив об'єктів дає `null`, ключ відкидається. Тож `[object Object]` більше не з'явиться.
  - Масив для `lead_details[*]` склеюється через `;`, як цього чекає матчер BE.
- **Помилка BE:** 400 від #943 повертає `{ message }`, `ApiService.post/patch` не переписують помилку. Тепер `errorMsg` показується у вже наявному слоті шаблону, а `formLoad` і `markForCheck` скидаються.
- **AC1:**
  - Lead Feed Source бере `getLeadSourceLabels()`, зняті джерела відфільтровані.
  - AutoMatch: `DIGITAL_SOURCES` = 3 живі джерела, `mapSourcesToUI` пропускає зняті, `mapSourcesToAPI` їх не шле.
  - subscription2: `digitalSources` = 3 джерела, `leadSources` відкидає зняті, тож вони не повернуться через `handleLeadSourcesForApi`.
- **AC7:** SMS і три Call Verified на місці в `SOURCES`, `LeadSources.sourcesNew` і `LEAD_SOURCES`. Існуючі spec з SMS не змінені.
- `2-story` прибрано тільки з `LeadsService.typeOfPropertyOptions`. `properties.service.ts` і `lead-params-ab.ts` не чіпали, як і вирішено в плані.
- **Безпека та заборонені патерни:** нових `innerHTML`, URL чи секретів немає, Tailwind і template-driven форм теж. Нових підписок diff не додає: змінено лише error-колбеки наявних.


## round 3 · tree 8234323555aaac61012da4b84ec3836913d1ba74 · fix delta

## Review: ISTL-7796, раунд фіксів 1 (дельта 833a935 → 8234323)

Блокуючих проблем немає. TC14 виправлено, точкові spec-и проходять.

**Про дельту.** Обидва хеші — це дерева, не коміти. За цей час HEAD воркдерева переїхав на свіжий `main` (`e8fb1ef`, той самий, що й `origin/main`). Тому повна дельта зачіпає 169 файлів, і майже всі вони прийшли з `main`: checkout, upsell, AutoMatch pricing, ISTL-7907. Рев'ю я обмежив файлами тікета, тобто тим, що показує `git status --porcelain`, і окремо звірив робочий diff проти нового HEAD. Зміна `enumsSignal` у `settings.service.ts` теж прийшла з `main`, тікет її не додавав.

### Fix-round check
- **R1 / TC14** (у Lead Feed → All filters → Property type досі є 2-story) — **fixed**.
  - `filters-more.component.ts:511-518`: `leadParams` тепер відкидає значення з `HIDDEN_LEAD_FILTER_VALUES[param.field]` ще до побудови опцій.
  - `hidden-lead-filter-values.ts`: `{ multifamily: ['2-story'] }`.
  - `multifamilyParam()` бере опції саме з `leadParams`, тож секція `filters-more.component.html:504-519` (Lead Feed) пункту `2-story` вже не показує.
  - Секція Lead Hub (`html:910-921`) бере опції з `leadsService.typeOfPropertyOptions`, звідки `2-story` прибрано раніше. Отже чисті обидва шляхи.
  - Spec `filters-more.component.spec.ts:1739-1755` перевіряє, що з BE-enum `['2-story','Bungalow','Duplex']` лишаються `['Bungalow','Duplex']`.
  - Прогін `ng test --include filters-more.component.spec.ts --include settings.service.spec.ts`: 2 файли, 111 тестів, усе зелене. Збірка теж пройшла, тож типи сходяться: `ILeadParam.enum` — це `string[]`.

### Blocking
Немає.

### Notes (not blocking)
- **`hidden-lead-filter-values.ts`.** У `main` цей файл видалили в ISTL-7907 (`9b598b82f`), коли repairs «move-in ready» знову стали окремим значенням. Тікет створює його заново, лише з `multifamily`, без старого `repairs`. Це правильно: інакше повернулося б приховування «No renovation needed», яке ISTL-7907 свідомо прибрав. Варто стежити за конфліктом при мерджі в гілку, де файл ще існує в старому вигляді.
- **`leads-filters.component.ts:111-117`.** Фільтр за `HIDDEN_LEAD_FILTER_VALUES` додано в компонент, який план називає мертвим кодом (модуль ніде не імпортується). Шкоди немає, але для користувача це нічого не змінює.
- **Збережений фільтр, де вже є `2-story`.** У плані сказано: «при відкритті не показує вибраним; повторне збереження його не пише». З коду цього не видно.
  - `search-filters.utils.ts:495-517` для значення, якого немає в enum, будує сирий чип. Тому користувач, найімовірніше, побачить чип «2-story», а значення й далі піде в `/leads` і в повторне збереження, доки чип не прибрати.
  - Ліди з 2-story не з'являються з часів ISTL-6605, тож такий фільтр і до цього фіксу давав порожню видачу.
  - Чистка 2 027 таких фільтрів — завдання BE, воно вже в розділі FE-Impact. Це нотатка, не блокер.

### Verified OK
- Фільтр стоїть до `.map`, тому `_id` та `label` інших опцій не змінилися. Ключ `param.field` перевіряється до перейменування `lot_size` → `lot_size_range`, що для `multifamily` не має значення.
- `HIDDEN_LEAD_FILTER_VALUES[param.field]?.includes` безпечний для полів без запису.
- Секція Lead Hub і секція Lead Feed беруть опції з різних джерел, і після змін обидві без `2-story`.
- Решта змін тікета в робочому дереві не змінилася відносно попереднього раунду і проти нового `main` чиста: `RETIRED_LEAD_SOURCES` у `getLeadSourceLabels`, spec налаштувань без YouTube Ads, видалення `2-story` з `typeOfPropertyOptions`.
- Нових RxJS-підписок, `innerHTML`, Tailwind чи template-driven форм у дельті немає.

Основні файли:
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7796/src/app/modules/search-filters/components/filters-more/filters-more.component.ts`
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7796/src/app/shared/constants/hidden-lead-filter-values.ts`
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7796/src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts`
