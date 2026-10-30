---
key: ISTL-7911
round: r2
title: [FE] Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B)
origin: 2026-10-27T12:18:58+02:00
archived: 2026-10-30T11:34:35+02:00
branch: feature/ISTL-7911-checkout-cart-remove-48-hour
pr: 971
ships: 2
merged: 2026-10-30T09:16:01Z
dev_sha: e7fd9f7a1888
capabilities: lead-checkout-hold, search-filters
implement_rounds: 7
verify_runs: 6
verify_fails: 4
review_rounds: 6
gate_notes: 50
files: 23
---

# ISTL-7911 · r2 — [FE] Checkout & cart: remove 48-hour hold, A/B test "1-hour or Unlimited hold" (A) vs "Payment first, Unlimited hold opt-out" (B)

Знімок `work/ISTL-7911/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Прапор — false = A, true = B (checkout_exclusive_variant boolean); блок «A/B test data» + AC 1 оновлено в Jira 2026-10-27
- research gate: 1h холд — не-premium бачить існуючий текст HOLD_TIME.title «No hold» (+ description), premium — «1-hour hold» Free (titlePremium); AC 21 тікета ще каже «1-hour hold для всіх»
- plan gate: Кошик 48 — Знімати авто-купон (FE знімає прив'язаний до 48 купон, ставить 666, купон повторно застосовується, якщо дійсний)
- plan gate: Адмінка — Ні, не чіпати (coupon-edit 48 Hours лишається)
- plan gate: CClub 48 — Other: «якщо лід відкривається з 48 годин то так і залишаємо; якщо у юзера немає 48 — все як в задачі» → CClub-прибита 48-лінія лишається на 48, checkout не блокує; plan.md/scenarios.md оновлено
- research gate: Other — «відступи не правильно і розміри; не хватає блоку Node ID: hufxU»
- plan gate: Summary — Ні, це ISTL-7853 (summary/coupon/Total/legal line restyle stays out of 7911; only the Unlimited hold row, D7)
- plan gate: Затвердити → /dev-implement (amendments D1–D8 approved)
- implement gate: Повторити → /dev-implement
- implement gate: Other — «не поробив відступи як просив по дизайну» (screenshot: A desktop): D1/D2/D3/D8 never built (AC7/8 critics checked original steps, not Amendments) → 4 items added to fix-list round 1, run after the current workflow
- implement gate: Other — «Опиши все що пов'язане з купон клабом що ламає вимоги тікету» (Included label on Unlimited card for CClub member)
- CClub gate: Other — person asks how Coupon Club works (tiers, coupons, only my account?) before deciding Included / A/B exclusion / mobile upsell
- CClub gate: Included / A/B exclusion / mobile upsell → «підготувати питання СТО» — message in work/ISTL-7911/cto-questions.md
- review gate: Рев'ю ще раз
- review gate: Підпис — Виправити в цьому тікеті: cart hold-selector label (leads-cart-item-options.component.ts priceLabel()) shows the coupon price like the total (CClub Unlimited $155, not +$89) — goes into the next fix round
- review gate: Рев'ю ще раз → /dev-review
- review gate: Перевірка — Залишити: cart.store.ts:486 catchError(() => EMPTY) is meant (fail() reports once)
- review gate: Виправити
- implement gate: Спек застарів — оновити (cart.store.spec.ts:404)
- implement gate: Повторити → /dev-implement
- implement gate: Other — person (2026-10-28): variant A hold step preselects Unlimited by default (screenshot: Unlimited hold checked, +$43) — departs from ticket AC9 «No option is preselected» (ticket.md:124), AC10 error path becomes unreachable on open; amendment via planner
- implement gate: Тікет — Other: «Ні, тоді не треба нічого вибирати по замовчуванням, це моя помилка» — amendment A9 withdrawn: plan.md, scenarios.md restored, fix-list round 4 removed; AC9 «nothing preselected» stands
- implement gate: Далі — Виправити → /dev-implement voided by the withdrawal (round 4 gone); next: /dev-review of round 3
- implement gate: Далі — Рев'ю → /dev-review
- review gate: Other — person (screenshot, ≤991px): proportional spacing on the hold step — title sits flush under the stepper line (hold-choice :host padding-top 0 at ≤991, scss:9) while subtitle→cards is 20px; fix item for this review's round: padding-top 20px at ≤991 (= gap 20, design.md D1 «≤991 — 20px»)
- review gate: Підпис — Без сум з купоном: a coupon line shows tier names only, no «+$X»/«Free»; no-coupon line keeps the snapshot label
- review gate: Виправити
- ship gate: Докази — Комітити з причиною — person: «просто роби коміт», no reason line in the commit; 14 ★ e2e unproven (publish window 13:00 Kyiv), all PASS by hand
- ship gate: Конфлікти — Поки що не пушити (lead-checkout-header .html/.ts conflict with dev)
- ship gate: Коміт — Так, комітити · e2e — Не пушити · Push і PR — Тільки коміт, без push
- ship gate: e2e — Лишити e2e незакоміченим (duplicate test ids; return before /dev-merge) · NEXT: unique e2e test ids + e2e commit; resolve lead-checkout-header conflict with dev; push + PR → dev; run ticket e2e after 13:00 Kyiv
- ship gate: Рев'ю — Комітити як є (7 files moved by the ISTL-7853 merge; check PASS on df9faf49b)
- report-back gate: BE — Other: «Не треба писати про бекенд. Відразу передамо на тест» — BE items removed (None.)
- merge gate: fixes folded — ask again (leads-cart-summary.component.spec.ts BreakdownStubComponent + chargedToday input, drift with dev ISTL-7834); merged tree green 3191/3191
- retro gate: retro-1 · уроки L-088 L-089 L-090 L-091 L-092 L-093 applied (L-093 without the pane.test fixture — the test kit cannot reach the module's globalThis; effect after /reload-plugins unproven, manual check) · system-doctor 0 🔴 0 🟠 1 🟤 (MEMORY.md 8106/8000)
- retro gate: retro-2 · mixed · уроки L-102 L-103 L-104
- plan gate: Buy-out — AC28: як до тікета (48 / 48_hours_hold у всіх 4 місцях); нотатка: підготувати розширене питання — Ілля перегляне, можливо збере дзвінок
- plan gate: Thank-you — Лагодити тут (пункт 6)
- plan gate: Купони — Мапа на FE (пункт 7)
- plan gate: ?coupon= — Написати зараз (пункт 8, Danylo)
- implement gate: Реалізація — Спек застарів — оновити
- implement gate: Повторити
- review gate: e2e — Відомі червоні (FLOW-09 seed, COUPON_CLUB-FLOW-01 env, FLOW-04 env)
- review gate: Виправити
- ship gate: Докази — Комітити з причиною: FLOW-13/19/25 green on tree 729a1ade at 2026-10-28T21:44; the 21:57 reds were the 600 s whole-file timeout; re-run blocked until 13:00 Kyiv (publish window)
- ship gate: e2e — Не пушити
- merge gate: Розв'язати разом — search-filters.utils.spec.ts: dev file + our 2 coupon describe blocks (union)
- close gate: Other — «Закрий все ПР тестів не відкривай»
- retro gate: retro-3 · ours · уроки L-109 L-110 L-111
- close gate: e2e — Лишити e2e-worktree (unpushed 73402e9 kept locally)
