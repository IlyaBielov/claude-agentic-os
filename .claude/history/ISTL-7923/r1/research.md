---
ticket: ISTL-7923
generated: 2026-10-30T15:00:10+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-30T09:34:17+00:00_

ISTL-7923 · Task · FE In progress · Natalia Dirieieva → Ilya Bielov
parse: DELTA (5 changes)
title: Додати список лідів і суму до сплати в події кошика та чекауту (для листів про покинутий кошик)
body: Додати в cart_page_view і cart_start_checkout_click масив cart_leads (топ-3 за ціною) і cart_amount_due, а в payment_popup_view — amount_due та нові поля картки ліда, щоб Customer.io показував людині її реальну ціну.
   - Статус: Тікет перейшов з To Do у FE In progress (виконавець Ilya Bielov). Гілки й комітів немає (git.md: NEW). Опис оновлено 29.10 (розділ 3) і 30.10 (лише посилання). Епік ISTL-7860. Суміжні: ISTL-7911 (тепер Dev test) і ISTL-7853 (Ready for Deploy on STG).
   - Критерії приймання: 1) Кошик із 5 лідами шле 3 ліди в cart_leads і cart_leads_count = 5; кошик з 1 лідом шле 1. · 2) amount_due і cart_amount_due збігаються з тим, що показують кошик і чекаут. · 3) Те саме на payment_popup_view для учасника Coupon Club, не-учасника з купоном і не-учасника без купона. · 4) payment_popup_view і кожен лід у cart_leads мають 13 нових полів картки (provider_*, verification, off_market, lead_source, seller_motivation, selling_urgency, occupancy, repair_scope, coupon_club_price, discount_pct), як на картці, для in-house і partner. · 5) Події з'являються в activity log Customer.io з новими властивостями.
   - Рішення: Подія надсилається через window.dataLayer → GTM-MLSZKJV (Customer.io-тег поза репозиторієм, потребує підтвердження); бекенд не потрібен.
context: none
🔴 signals: —
❓ uncertainties: 6
   1. Тег Customer.io живе в GTM, у FE-коді його немає — які поля він пересилає? (default: підтвердити в GTM до змін)
   2. Чи пропустить GTM-тег вкладений масив cart_leads? (default: перевірити Data Layer-змінні, за потреби розплющити lead_1_id…)
   3. Чи всі 13 нових полів є в даних кошика (cart-service), а не лише на картці листингу? (default: звірити модель; відсутні — у «nice to have» або до BE)
   4. Розбіжність ціни Unlimited hold для Coupon Club між cart-service і legacy BE (Slack, Ilya, ~27.10) зачіпає amount_due/hold_extra (default: брати те, що реально показують кошик/чекаут)
   5. Порядок відносно ISTL-7911 і ISTL-7853 (default: будувати поверх того, що змерджиться першим)
   6. Критерій 5 перевіряється лише в Customer.io (default: попросити Marketing перевірити activity log)
design: мокапа немає, вкладень немає (подія без UI)
PR: none — not started
completeness: all green
gate: NEEDED (відкриті невизначеності; скоуп зріс після правки 29.10 — «small» від маркетингу застарів)
artifacts: work/ISTL-7923/{ticket.md, research.md}

## section: user-context
_updated: 2026-10-30T15:00:10+00:00_

### 2026-10-29T13:51:50+02:00 — user context
Перевір як ми відправляються івенти на  Customer.io. Це робиться через datalayer?

### 2026-10-30T11:37:40+02:00 — research gate
Павло (GTM) підтвердив: Customer.io-тег бере події з dataLayer, вкладений масив cart_leads дійде — розплющувати не треба.

### 2026-10-30T11:42:16+02:00 — user context
ISTL-7923 і ISTL-7924 робимо як один тікет. Будь уважним: зараз Stripe напряму підключають до «Sync customers from Stripe to Customer.io» (https://docs.customer.io/messaging/send/automations/data-workflows/stripe-data-automation/).
Факти з документації: workflow шукає людину за email (customer.created), оновлює або створює профіль і пише Stripe customer id (cus_…) в атрибут id; злиття профілів не описане.
Наш FE шле в dataLayer user_id = Mongo _id (cart-datalayer.service.ts:97) і email (:377). Ризик для 7924 AC3 (один профіль, без дублікатів) і для 7923 (події мають лягти на той самий профіль): якщо GTM-тег ідентифікує за user_id, а Stripe пише свій id — два профілі або перезаписаний id. На Plan: з'ясувати, за чим ідентифікує тег (у Павла), і не покладатися на атрибут id.

### 2026-10-30T12:41:58+02:00 — plan gate decisions
Затверджено з рекомендованими варіантами до відповіді Nane (її відповіді — амендментами): (1) cart_leads — FE довантажує топ-3 ліди через GET /leads/id/:id, усі поля; помилка → null. (2) amount_due у payment_popup_view = Lead Price після CClub/купона, без холду й балансу — як у кошику. (3) payment_popup_view відображає момент відкриття; купон, введений вручну пізніше, не потрапляє. (4) Nice to have — додати всі сім полів (beds, baths, sqft_range, property_type, buyers_in_city, buyers_in_county, orders_count) у той самий хелпер. (5) GTM eager-load у webview — не в цьому раунді, спершу діагностика. (6) AC6/AC7 — головний доказ вручну в емульованому webview. Питання Павлу (ідентифікатор тега, умови тригера, власник застосунку) — Ilya надсилає сам.

### 2026-10-30T12:44:42+02:00 — user context
Нативний застосунок (iOS & Android, webview) веде Yevhen Chernyshov (Slack U03NVHLMQKF). Питання про WKWebView/WebView (cookies, localStorage, UA, закриття webview після оплати, як відкривається /buy-lead і з якими параметрами) — до нього; Павлу лишаються лише тег і тригер.

### 2026-10-30T12:54:02+02:00 — Pavlo (GTM), відповідь
1. Тег Customer.io ідентифікує людину за user_id (Mongo _id).
2. Умова тригера: у події є event_properties і юзер залогінений. Інших умов (хост/шлях/UA) не названо.
Висновки: гостьові події (user_id null) у Customer.io не йдуть — для гостя нічого не робимо. Для 7924 головна FE-гіпотеза: у webview умова «залогінений» не виконується в момент події (user_initialize ще не в dataLayer або змінна логіну порожня) — перевірити першим. Ризик AC8: Stripe-sync матчить за email і пише cus_… в атрибут id, а тег веде профіль за user_id — можливий перезапис id або другий профіль; це налаштування Stripe-workflow (Nane), не FE.

### 2026-10-30T13:04:44+02:00 — Nane (Marketing), відповідь на 3 питання — BINDING, замінює рішення plan gate 30.10 п.1 і п.3
1. cart_leads — варіант Б: лише те, що є в знімку кошика: ціна (list_price/amount_due), холд (hold_extra), phone verified (verification), плюс lead_id, локація, тип і грейд ліда (deal_score). Поля провайдера НЕ слати зовсім (in-house від partner за знімком не відрізнити, внутрішнє ім'я не можна). Решта полів картки — окремий BE-тікет пізніше. FE НЕ довантажує ліди (GET /leads/id/:id не робимо).
   payment_popup_view (один лід): поля картки вже є на сторінці — слати їх одразу (усі 20).
2. amount_due = ціна після CClub чи купона, без холду й балансу (як у кошику). ПЛЮС нове поле charged_to_card = скільки реально спишуть з картки (ціна + холд − баланс, рядок «Charged to card today»).
3. user_added_coupon: додати нову суму (amount_due після купона), код купона і lead_id (або cart_id). Якщо складно — можна лишити як є (у листах пишуть, що підсумок видно на чекауті).
Павло 30.10: гостьові події (user_id null) у Customer.io не йдуть — для гостя нічого спеціального.

### 2026-10-30T13:33:05+02:00 — Yevhen Chernyshov (mobile), відповідь (файл у Slack F0CDJ3ARQ4S)
- LeadFeed і кнопка Buy у застосунку НАТИВНІ: lead_buy_click майже ніколи не йде з вебу (лише upsell-блок), leadfeed_page_view/lead_view із застосунку «не прийде ніколи» за його словами. Webview відкривається одразу на /buy-lead/:id?token&platform=ios|android (також /cart з автокліком «Continue to checkout», /packages, /webview/*).
- УВАГА (код FE): buy-lead.component.ts після checkToken робить completeLogin (→ user_initialize) і router.navigate(['/leads']) — тобто веб-/leads у webview таки вантажиться, а чекаут відкривається там із sessionStorage.buy_lead (leads-list.component.ts:773-775). Чи йде leadfeed_page_view у цій сесії — перевірити діагностикою.
- Застосунок НЕ блокує сторонні скрипти (GTM, *.customer.io), content blockers немає, cookies/localStorage персистентні (окремий від браузера jar), third-party cookies вимкнені (Android дефолт, iOS ITP), нічого не чиститься. Webview сам не закривається після оплати; visibilitychange→hidden при закритті не гарантований. Customer.io SDK у застосунках немає.
- iOS UA жорстко = Safari iOS 15 без маркера застосунку; Android — дефолтний WebView (; wv). Надійна ознака — sessionStorage.platform або body.webview-mode.
- 2.0.8 (ще не в сторах): прод-webview переходить на app.ispeedtolead.co — Customer.io site/allowed domains і тригери GTM мають не залежати від .com.
- Дебаг: Android debug-збірка + chrome://inspect; iOS потребує webView.isInspectable під DEBUG (зараз немає, Yevhen може додати).
Наслідок для AC6/AC7: частина подій (lead_buy_click, лідфід) у застосунку нативна — FE їх не дасть; якщо потрібні в Customer.io — мобільна сторона (SDK/HTTP API) або BE, окремий тікет. payment_popup_view на /buy-lead → /leads у dataLayer має бути — це і перевіряє діагностика.

### 2026-10-30T13:36:09+02:00 — plan gate decisions
lead_buy_click, leadfeed_page_view, lead_view із застосунку нативні — FE їх не дає; окремий мобільний тікет (Natalia → Yevhen). У 7924 на FE: події вебу в webview (payment_popup_view на /buy-lead → /leads) + діагностика. user_added_coupon відновлюємо в цьому раунді.

### 2026-10-30T17:00:10+02:00 — Nane (Marketing), відповідь про нативні події і домен .co
1. Для листів abandoned checkout / cart достатньо варіанту а: payment_popup_view і події кошика з вебу в застосунку. Відмови оплати прийдуть зі Stripe.
2. Мобільний тікет потрібен, але не терміново (освітній флоу, грудень): (а) відкриття застосунку — подія або атрибут з датою останньої активності, прив'язані до нашого user_id; (б) lead_view з ID ліда. lead_buy_click і leadfeed_page_view із застосунку НЕ потрібні (після Buy відкривається веб-чекаут, його покриває payment_popup_view).
3. Домен .co: у Customer.io сегменти, тригери й фільтри кампаній до .com не прив'язані. Перевірити поза Customer.io: тригери GTM без умови на ispeedtolead.com (Павло вже сказав: умови лише event_properties + залогінений юзер); на .co при завантаженні має йти identify з user_id — без старих cookies події інакше будуть анонімні (FE: webview входить через /buy-lead?token → completeLogin → user_initialize з user_id).

## section: analysis
_updated: 2026-10-30T09:33:42+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів немає, тікет створено сьогодні (2026-10-29). Пріоритет Highest, але це не сигнал блокування.

### 3.2 Конфлікти скоупу
Немає прямого конфлікту. Є залежність за формою даних: `hold_extra` залежить від ISTL-7911 (Ready for FE, прибирає 48-годинний холд і змінює опції), а `payment_popup_view` — від ISTL-7853 (Ready for Deploy on STG, новий чекаут). Описано в тікеті як «build on top of whichever lands first», тож порядок мерджу треба узгодити.

### 3.3 Декларація невизначеностей
❓ Як саме події потрапляють у Customer.io: у FE-коді немає жодного згадування Customer.io. Події йдуть у `window.dataLayer` (GTM-MLSZKJV), тож CIO-тег, найімовірніше, живе в GTM-контейнері, який у репозиторії не видно — (перевірка ґатунку шляху за запитом користувача). Recommendation: підтвердити в GTM, які поля `event_properties` тег пересилає в Customer.io, перш ніж додавати масив `cart_leads`.
❓ Чи пропустить GTM-тег вкладений масив об'єктів `cart_leads` — (масив із 3 об'єктів не плоска властивість). Recommendation: перевірити змінні Data Layer у GTM / поточний маппінг, за потреби розплющити до `lead_1_id` тощо.
❓ Звідки брати `amount_due` — «what the cart and checkout show» — (ціна для Coupon Club / купона / non-member, до холду). Recommendation: використати вже обчислені значення («Estimated total», «Charged to card today»), нових розрахунків не вводити.
❓ Порядок відносно ISTL-7911 і ISTL-7853 — (обидва змінюють холд і чекаут-попап). Recommendation: будувати поверх того, що змерджиться першим.
❓ Опис тікета не містить макета для UI, але це подія без UI-змін — мокап не потрібен.
❓ Критерій 4 (активність у Customer.io) перевіряється лише в самому Customer.io, поза репозиторієм. Recommendation: попросити Marketing перевірити activity log на STG/PROD.

### 3.4 Де живе контент
Усе в `## Description` (Context, Scope, AC). Власні поля порожні (лише Requirements-заголовки). Вкладень немає; посилання на Google Drive (source doc, plan) не читалися.

**Відповідь на питання користувача (як події йдуть у Customer.io).** Браузерні події — так, через dataLayer:
- `DatalayerEventsService.setEvent` (`src/app/core/services/datalayer-events.service.ts`) бере подію, збагачує UTM/A-B-атрибуцією, шле в Amplitude та AppsFlyer (iOS WebView), а потім робить `window.dataLayer.push(enrichedData)`.
- `cart_page_view` і `cart_start_checkout_click` формуються в `src/app/shared/components/shopping-cart/cart-datalayer.service.ts` (`pageView()` ~рядок 112; зараз лише `cart_leads_count`, `cart_subtotal`, `cart_total`, `cart_membership_charge`). `payment_popup_view` — у `lead-checkout/features/analytics.feature.ts` (~137), також у `purchase-data-layer.service.ts` і `lead-checkout-order-complete-upsells-datalayer.service.ts`.
- GTM контейнер `GTM-MLSZKJV` завантажується в `src/index.html` (~рядок 203). У FE-коді немає Customer.io SDK/`cdp.customer.io`/`analytics.track` — тож пересилання в Customer.io налаштоване в GTM (тег), цього в репозиторії не видно. Висновок підтверджений лише частково, потребує перевірки в GTM.
- Окремий серверний шлях: бекенд `ispeedtolead-be/utils/integrationUtils.js` напряму шле `identify`/`track` у `https://cdp.customer.io/v1/...` (реєстрація користувача, підписки на email). Це не події кошика/чекауту.
- ISTL-7924 узгоджується з цим: браузерні події з мобільного WebView не доходять до Customer.io (веб-шлях через dataLayer/GTM).
Для цього тікета: нові поля додаються в `event_properties` цих трьох подій у FE, бекенд не потрібен.

### 3.5 Передісторія
Аналітика кошика — ISTL-7096 (коментар у `cart-datalayer.service.ts`). Батьківський епік — ISTL-7860. Пов'язані: ISTL-7911, ISTL-7853, ISTL-7924. Гілки/коміти за ключем немає.

### 🆕 Context judgment 2026-10-29
Нотатка: «Перевір як ми відправляються івенти на Customer.io. Це робиться через datalayer?» Перевірено читанням коду FE і BE (без змін): браузерні події — через `window.dataLayer` → GTM-MLSZKJV (імовірно, тег Customer.io у GTM, поза репозиторієм, потребує підтвердження); серверні `identify`/`track` — напряму з BE через CDP. Деталі в §3.4, відповідні невизначеності в §3.3.

### 🆕 Delta judgment 2026-10-30
- Статус: To Do → FE In progress; виконавець Ilya Bielov. Гілки й комітів ще немає (git.md: NEW).
- Опис оновлено 29.10 і 30.10 (Natalia Dirieieva): додано розділ 3 — 13 полів нової картки ліда (provider_type, provider_name, provider_level, provider_rank, verification, off_market, lead_source, seller_motivation, selling_urgency, occupancy, repair_scope, coupon_club_price, discount_pct) у payment_popup_view і в кожен лід cart_leads, плюс «nice to have» (beds, baths, sqft_range, property_type, buyers_in_city, buyers_in_county, orders_count). Критерій 4 новий. Правка 30.10 — лише посилання на source doc.
- Скоуп зріс: «small» від маркетингу застарів; оцінка 3 SP, а подія тепер значно ширша. Дані полів мають бути вже в моделі картки ліда; питання, чи всі вони є в cart-service/відповіді кошика, а не лише в UI картки лісингу.
- ISTL-7911 тепер Dev test (не Ready for FE): зміна холду вже майже готова — hold_extra будувати поверх неї. ISTL-7853 досі Ready for Deploy on STG.
- ISTL-7924 (той самий власник, FE In progress) — пов'язаний лише тим, що без нього браузерні події з мобільного WebView не дійдуть до Customer.io (~16% чекаутів); прямого конфлікту скоупу немає.
- Нова невизначеність: ❓ Чи є всі 13 полів у даних кошика (не лише на картці листингу) — (cart-leads мають приходити з cart-service). Recommendation: звірити модель елемента кошика; відсутні поля віднести до «nice to have» або узгодити з BE.
- Нова невизначеність: ❓ Як бути з розбіжністю Unlimited hold для Coupon Club між cart-service і legacy BE (Slack, Ilya Bielov, ~2026-10-27) — вона зачіпає amount_due/hold_extra. Recommendation: брати значення, яке реально показує кошик/чекаут, і зафіксувати розбіжність.

## section: slack-sweep
_updated: 2026-10-30T09:33:40+00:00_

searched: 2026-10-30T11:33:40+02:00
queries: "ISTL-7923" · "abandoned cart"
results: 9 (9 за ключем, 0 нових за назвою)
threads: 1 (DM Natalia — пересланий лист)
### Згадки (нові → старі)
- 2026-10-30 · DM: Natalia Dirieieva ↔ Ilya · **Natalia Dirieieva**: оновила опис тікета на прохання Nane; переслала її лист — «карточку лида обновили: теперь на ней видно, откуда лид, как он проверен и что сказал продавец. Хочу показывать это и в письмах… в документе тикета 2, в разделе «3. Updated», добавила новые поля в событиях». «Остальное в тикете без изменений.» Документ: Google Doc 1mRqqpS1NPyeyaPfyBtf3dFcD-ozCZ0YG
- 2026-10-29 · DM: Ilya ↔ Pavlo Chikalo · **Ilya Bielov**: шле Павлу лінк на тікет (GTM/маркетинг-теги — його зона)
- 2026-10-29 · #istl-grooming · **Natalia Dirieieva**: грумінг о 13:00 — ISTL-7922 [BE] checkout_declined → Customer.io і ISTL-7923 [FE]; тегнуто Nane, Sergey, Vladimir, Stanislav, Ilya, Anna, Artem, Oleksii, Oleksandr, Danylo

## section: summary
_updated: 2026-10-30T09:33:42+00:00_

→ Тікет про дані подій для Customer.io, не про UI; після правки 29.10 скоуп виріс з 'small' до 13 нових полів на лід + amount_due.

Залежності: hold_extra від ISTL-7911 (Dev test), popup від ISTL-7853 (STG). Канал: dataLayer → GTM, тег поза репо.

## section: description
_updated: 2026-10-30T09:33:42+00:00_

→ Розділ 3 (13 полів картки, 29.10) і критерій 4 додані пізніше; оцінка 3 SP та 'small' можуть не відповідати.

## section: custom-fields
_updated: 2026-10-29T11:52:49+00:00_

→ Власні поля порожні (лише заголовки Requirements); увесь зміст в описі.

## section: comments
_updated: 2026-10-29T11:52:49+00:00_

→ Коментарів немає, тікет створено сьогодні.

## section: dev-panel
_updated: 2026-10-29T11:52:49+00:00_

→ PR і гілок немає, роботу ще не почато.

## section: changelog
_updated: 2026-10-30T09:33:42+00:00_

→ Лише дві правки опису (29.10 — розділ 3, 30.10 — посилання); асайні: три зміни, останній Ilya Bielov.

## section: git
_updated: 2026-10-29T11:52:27+00:00_

→ Тікет у git новий: гілки, комітів і PR немає — ріжемо feature/ISTL-7923-add-lead-list-amount-due від origin/main.

## section: slack
_updated: 2026-10-30T09:33:47+00:00_

→ Nane розширила обсяг поза Jira: нові поля подій (звідки лід, як перевірений, що сказав продавець) — в Google Doc, розділ «3. Updated».

Natalia 2026-10-30 оновила опис тікета на прохання Nane й переслала її лист; решта тікета, за словами Nane, без змін.
Чи всі поля з розділу «3. Updated» доїхали в Jira — звірити з описом; Google Doc агенти не читають.

## section: overall
_updated: 2026-10-30T09:34:26+00:00_

→ Тікет знято з паузи й розширено: 13 полів картки ліда на кожен лід кошика; головний ризик — що GTM-тег Customer.io пропускає вкладений масив.

1. GTM-тег поза репо (власник — Pavlo): чи пересилає він нові поля й масив cart_leads — від цього залежить форма події.
2. Чи всі 13 полів є в даних кошика (cart-service) — звірити на Plan; відсутні — scope-питання до Nane.
3. Будувати від origin/main; ISTL-7911 (той самий кошик) уже в Dev test — можливий конфлікт при мержі.
Далі: worktree + /dev-plan.
