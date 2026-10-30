# Capability: Webview analytics
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: Webview sessions identify the user in the dataLayer
Inside the native app webview the FE SHALL push `user_initialize` with `user_id` and `user.email`, and SHALL push `lead_buy_click`, `payment_popup_view`, `leadfeed_page_view` and `lead_view` into `window.dataLayer` exactly as on the web, each carrying `user_id`.

#### Scenario: Вхід за URL-токеном шле identify
- Given сторінка відкрита як `/buy-lead/<id>?token=<jwt>&platform=ios` (так застосунок відкриває веб — Yevhen 30.10) з UA WKWebView, акаунт без `affiliate_bonus_pending` · When `/auth/token` відповів користувачем · Then `window.dataLayer` містить `user_initialize` з `user_id` = `_id` і `user.email` (`auth.service.ts:200-201,141`, `user.data-layer.ts:74-82`), і його індекс у `window.dataLayer` МЕНШИЙ за індекс першої `custom_event`; для афіліата з бонусом подія може стати до 5 с пізніше за першу `custom_event` (`user.data-layer.ts:13,30-35`) — зафіксувати як підозру для гіпотези Pavlo («залогінений» хибне в момент події)

#### Scenario: Події чекауту в webview потрапляють у dataLayer
- Given та сама сесія, `sessionStorage.platform = 'ios'` · When відкрито лід-попап і натиснуто Buy · Then у `window.dataLayer` є `lead_buy_click` і `payment_popup_view` з тими самими полями, що й у веб-сесії (включно з `amount_due`, `charged_to_card`, 20 полями картки), кожна з `user_id !== null` і `event_properties` непорожнім (умови тригера тега — Pavlo 30.10), обидві ПІСЛЯ `user_initialize` за індексом; `gtm.js?id=GTM-MLSZKJV` запитано після першої взаємодії (`index.html:206-213`); факти «порядок `user_initialize` проти подій», «коли вантажиться GTM відносно першого тапу» і «чи йдуть запити до `*.customer.io` і з яким `id`» записуються як результат діагностики

#### Scenario: Події стрічки в webview потрапляють у dataLayer
- Given та сама сесія, `sessionStorage.platform = 'ios'` · When відкрито `/leads` і картку ліда · Then у `window.dataLayer` є `leadfeed_page_view` (`leads-list.component.ts:635`) і `lead_view` (`lead-modal.component.ts:172`) з `user_id`, як у веб-сесії

Also touches: lead-checkout-hold — зміна лише моменту `trackPaymentPopupView` і складу його payload; жодна вимога про холд (`Hold values sent to pricing and payment`, `Checkout hold analytics`, `Cart hold options`, `Cart legacy 48h auto-switch`) не змінюється; крок 9 лише відкладає `cart_page_view` до кінця перемикання, яке спек уже описує. icon-system — `lead-item-presentation.feature.ts` торкається одним імпортом; іконки не змінюються.

_Provenance:_ ISTL-7923 · verify · `playwright-cli -s=ISTL-7923-webview`: UA iPhone WKWebView, `/buy-lead/<id>?token=<jwt ilya-wholesaler>&platform=ios` на serve, той самий сеанс + перевірка людини: activity log Customer.io з тестовим акаунтом у застосунку, той самий сеанс, `/leads` і відкриття картки + перевірка людини в activity log Customer.io
