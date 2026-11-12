## round 1 · tree 3f91d136246ed3d5be8c91d8bafe18859bd01430 · reviewer

## Review: ISTL-7911 — у групі A та у fallback Unlimited hold обрано з першого відкриття (незакомічені зміни у worktree)

Блокуючих проблем немає. `git diff origin/main...HEAD` порожній. Уся зміна — це незакомічені правки трьох файлів: `lead-checkout.store.ts`, `lead-checkout.store.spec.ts`, `lead-checkout-hold-choice.component.spec.ts`. Незакомічених нових файлів немає.

### Blocking
- нема

### Notes (not blocking)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/shared/components/lead-checkout/lead-checkout.store.ts:1480-1485` — купон для групи A тепер перевіряється при відкритті з `holdTotalTime=666`, так само як у групі B. Купон із `lead_hold_time` без 666 (наприклад, лише на 48 або на 1 Hour), що прийшов через `?coupon=` або Coupon Club, більше не застосовується мовчки: під полем купона з'явиться текст 403 від BE. Раніше в A такий купон приймався до вибору картки. План свідомо на це пішов, і поведінка збігається з групою B. Перед релізом варто перевірити в БД, чи є активні купони Coupon Club з обмеженням hold (це відкрите питання 1 тікета).
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-hold-choice/lead-checkout-hold-choice.component.spec.ts:103-104` — спек компонента подає `unlimitedCard(true)` напряму на вхід. Він перевіряє лише, що вибраний стан відмальовується, а не що store його ставить. Ланцюжок від store до компонента покривають тільки спеки store. Це не баг.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7911/src/app/shared/components/lead-checkout/lead-checkout.store.ts:855-860` — перевірка «нічого не обрано» у `nextStep` і блок помилки в шаблоні для A/fallback більше не спрацюють. План залишив їх навмисно, щоб diff був мінімальним. Це мертвий, але нешкідливий запобіжник.
- Зміна суперечить AC 9 і AC 10 тікета («No option is preselected on open» і помилка при Continue). Знято рішенням у Slack від 10.11 та гейтом дослідження (`state.md`), тож це не дефект коду. Варто згадати в описі PR, щоб QA не позначив це як регрес за старими AC.
- `implement.md` чесно визнає, що екран вживу не дивилися, бо dev API закритий Cloudflare Access. Візуальна перевірка лишається на verify.

### Verified OK
- **Контракт `POST /leads/price`.** У гілці A і fallback `applyCheckoutVariant` ставить `selectedHoldTime` на 666 і `priceFilter.hold_time` на 666 до виклику `loadInitialPrice()` (`lead-checkout.store.ts:1555-1556`). Тому при відкритті йде один запит, одразу з 666, без першого запиту з 1.
- **Контракт оплати.** `hold_total_time` = 666 без жодного кліку, і на картці, і в payload для Google Pay. 48 ніде не надсилається. У спеках є рядки «A untouched», «fallback untouched» і «1 → 666».
- **Хто потрапляє в нову гілку.** `applyCheckoutVariant` викликається лише для exclusive без `isHoldPeriodHidden` (`:1545-1550`). Гостя, sale/active та `is_hold_period_hide` зміна не зачіпає. Гілка B не змінена.
- **Ціни та підписи.** `findHoldTime(666)` бере запис із `HOLD_TIME`, той самий, що й група B, тож для non-premium запис існує. Після відповіді ціни вибір знову знаходиться за значенням і не губиться.
- **Аналітика.** Клік по вже обраній Unlimited нічого не робить (`hold-choice.component.ts:41-43`): немає ні запиту, ні події `cart_lead_hold_option_click`. На відкритті ця подія теж не летить, бо вибір ставить store. `checkout_lead_hold_step_view` не змінився.
- **Купон при перемиканні.** Якщо купон з обмеженням не підходить під 1-hour, далі працює наявний діалог попередження.
- **Повернення та повторне відкриття.** `previousStep` не скидає вибір і чистить помилку: після Back лишається і Unlimited за замовчуванням, і змінений 1-hour. Після Cancel і повторного відкриття створюється новий store, знову з 666.
- **RxJS.** Нових підписок немає. Наявна підписка на GrowthBook має `takeUntilDestroyed`.
- **Правила проєкту.** Ключа тікета в коментарях немає, `any` та `!` не додано, стан змінюється лише через `patchState`.
- **Gate.** `check.md`, раунд 2 на тому самому дереві `3f91d136`: tsc, lint, suite і build — PASS. Падіння в раунді 1 `implement.md` пояснює таймаутами в чужих спеках.
