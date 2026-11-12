## round · 2026-11-10T13:26:51Z · tree 3f91d1362
### Критерії
- AC9 — done — unit: `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts` › Scenario: Flag false gives variant A › should open the hold step with the unlimited hold preselected and its price requested
- AC10 — done — unit: `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts` › Scenario: Continue without a click › should go to payment on the preselected unlimited hold with no error
- AC11 — done — unit: `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts` › Scenario: Switching to 1 hour refetches the price › should load the 1-hour price and settle once the answer arrives
- AC12 — done — unit: `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts` › Scenario: Back from payment keeps the choice › should return to the hold step on 1 with no error
- AC15 — done — unit: `src/app/shared/components/lead-checkout/lead-checkout.store.spec.ts` › Scenario: Restricted URL coupon in B › should show the backend text as is and apply no coupon
### Пастки
- рішення, яке приймає і BE (чи дійсний купон для hold) — `src/app/shared/components/lead-checkout/lead-checkout.store.ts:1479` — пошук купона на відкритті тепер несе hold 666, як у групі B; unit «Restricted URL coupon in A on open»: 403 від BE показано як є, купон не застосовано, Unlimited лишається обраним
### Нотатки
- файли: 3 — один patchState у `applyCheckoutVariant` (гілка A і fallback ставить selectedHoldTime 666 і priceFilter.hold_time 666) + два коментарі; шаблон і стилі не чіпав.
- переписані під нову поведінку специ (не ослаблені): «nothing selected» → Unlimited обрано; «Continue without a choice» → іде на оплату; «Error clears on choice…» → «Back from payment keeps the choice» (666 і 1); купон на відкритті → holdTotalTime '666'; ONLY48 в A → дзеркало сценарію B (403); наступна спроба покупки в A → '666'; «should block Continue» видалено (стан недосяжний), натомість у таблиці payload додано «A untouched», «fallback untouched», «1 hour and back»; після Cancel — знову 666.
- екран не дивився: dev API закритий входом Cloudflare Access (WARP не підключено), чекаут без API не відкривається — це перевірить verify на Review.
