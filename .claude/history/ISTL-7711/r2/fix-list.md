## round 1 — from check · 2026-10-20T10:46:56+03:00
- AC5 · 🔴 `package.json` — крок 5: `npx ng update @angular/core@22.2 @angular/cli@22.2 @angular/cdk@22.2 @angular/material@22.2 --allow-dirty` відхилив auto-mode класифікатор; Angular 22.2 + zone.js 0.16 не зроблено
- AC5 · 🔴 `package-lock.json` — `npm audit fix` (без --force) падає: «Cannot read properties of null (reading 'edgesOut')», з --package-lock-only так само; audit після кроку 5: high 21 · critical 5 (ціль high < 11, critical < 3)
- own · 🔴 `work/ISTL-7711/audit/` — Foundation не створив before.json · dist-before.txt · lint-before.txt · green-per-commit.md; коміти кроків не зроблено
- own · 🔴 `src/app/shared/components/leads-filters/leads-filters.component.html:938` — suite: тестова збірка не компілюється (NG8001/NG8002/NG8004: pipe checkCredentials, mat-slider, mat-form-field, app-stl-select невідомі) після Angular 22.2.3 + vitest 5; LeadsFiltersModule ніде не імпортується (мертвий і на origin/main), єдиний споживач — leads-filters.component.spec.ts
- AC2 · 🔴 `plan.md` — повтор зупинився: AC2 без unit-рядків і без змін коду («nothing was built»); крок AC2 — без коду за планом, доказ — grep ★ на Review
closed: implement done 2026-10-20T11:29:42+03:00

## round 2 — from review · 2026-10-20T11:54:30+03:00
- AC9 · 🔴 FAILED «Chunks byte-stable» — initial 1862.3 → 1874.8 KB (+12.5), lazy +79.8 KB проти perf before (643332b76); очікувалось Δ 0 / не більше
  - repro: bash .claude/scripts/perf/perf.sh ISTL-7711 compare → work/ISTL-7711/perf/compare.md
  - expect: кожен чанк, що виріс, атрибутовано пакетом через `npm run build:stats` (stats.json inputs до/після); те, що можна прибрати без відкату кроків (напр. tree-shaking, імпорт firebase), прибрано; решта записана в FE-IMPACT § AC9 з пакетом-джерелом (user: Знайти джерело)
- AC9 · 🔴 FAILED «Messaging chunk holds or shrinks after firebase 12» — chunk-BJzf0fb6.js 918 008 B raw / 236 984 B gzip проти базлайну r1 719 002 B / 187 277 B (+28%)
  - repro: dist з gate 11:29; stats.json не існує
  - expect: stats.json показує модулі firebase/messaging у чанку; ріст атрибутовано (firebase 12 compat/modular), зменшено, якщо імпорти тягнуть зайве (user: Знайти джерело)
  - resolved at gate (user: MODIFIED додано в scenarios.md) `src/app/core/components/main/main.component.ts:600`
  - resolved at gate (user: На фінальному дереві) `work/ISTL-7711/audit/after-step5.json`
closed: implement done 2026-10-20T11:58:15+03:00

## round 3 — from review · 2026-10-20T13:17:08+03:00
- AC9 · 🔴 `.claude/work/ISTL-7711/perf/attribution.md:6-8` — ріст чанка messaging (+194.6 KB) не розкладено; Δ firebase хибна (+14 643 B за наведеними агрегатами, не +12.5 KB; частини дають 69.7, не 67.7; KB/1000 проти KiB у compare.md) — fix: перерахувати; зберегти обидва stats.json (база c0afbdb91 або 643332b76 — одна, названа) у perf/; розкласти ріст main.routes по пакетах і (app) з числами; одні одиниці (KiB); записати обидва розміри чанка в compare.md
  - failing-input `.claude/work/ISTL-7711/perf/attribution.md:7`: node scratchpad/pk.mjs dist/stl/browser-stats.json → firebase у main.routes-CXJhzNfM.js = 69 809 B, до 55 166 → Δ 14 643 B
- AC9 · 🔴 `.claude/work/ISTL-7711/perf/attribution.md:10-21` — таблиця пропускає (app) +44 875 B; ~55 KB з +153 105 B без джерела; «не наш код» не доведено — fix: рядок (app) з Δ і причиною (per-input diff двох stats.json: які модулі застосунку виросли, Angular 22.2 compiler?), заголовок «усі .js-чанки», залишок ≤ 1 KiB
  - failing-input `.claude/work/ISTL-7711/perf/attribution.md:10`: diff scratchpad/before.json vs after.json → ['(app)', 44875] перший серед приростів, у attribution.md рядка (app) немає
closed: implement done 2026-10-20T13:21:01+03:00

## round 4 — from review · 2026-10-20T13:32:27+03:00
- AC9 · 🔴 `.claude/work/ISTL-7711/perf/attribution.md:22` — firebase-стек +19 090 B атрибутовано хибно: idb уже був у чанку (3 927 B), тепер 4 копії (idb@8 + 3× idb@7.1.1 під @firebase/app·installations·messaging) 15 911 B — fix: `overrides` для idb у package.json (одна версія, сумісна з @firebase/*), npm install, перебудувати stats, оновити attribution.md (код firebase ≈ +7 106 B; idb після dedupe), прибрати «обгортка» (user: Прибрати дублі)
  - failing-input `.claude/work/ISTL-7711/perf/attribution.md:22`: node -e на stats-after-643332b76.json → { '@firebase/app': 3763, '@firebase/installations': 3763, '@firebase/messaging': 3938 } вкладених idb
  - red-spec: none (bundle check; пуші — re-drive SW registration + token POST на verify)
  - resolved at gate (user: Then → attribution.md) `.claude/work/ISTL-7711/perf/compare.md:24-30`
closed: implement done 2026-10-20T13:38:59+03:00

## round 5 — from review · 2026-10-20T14:25:30+03:00
- AC10 · 🟠 `package.json` — міграції Angular 22.1 → 22.2 не запускались (версії підняті вручну) — fix: у worktree `npx ng update @angular/core --migrate-only --from=22.1.6 --allow-dirty` (якщо потрібно — також @angular/cdk/@angular/material з тим самим --from), записати, що міграції змінили (або «нічого»), не чіпати версії й lock (user: Запустити зараз)
closed: implement done 2026-10-20T14:27:57+03:00

## round 6 — from merge · 2026-10-26T10:00:47+02:00
- AC10 · 🔴 лінт dev червоний після мержу 5c87ca76d — eslint 10 + prettier 3.9.10 (4e7079eb7) знаходять помилки у 23 файлах цієї гілки, які dev має без змін: prettier (union-типи) і no-useless-assignment — fix: `ng lint --fix` для prettier, кожне зайве присвоєння прибрати вручну (поведінка та сама), лише ці файли; повний `fe-check lint` — 0 помилок (user: Полагодити в 7711)
  - prettier/prettier ×1 `src/app/core/data-layers/game-mode.data-layer.ts`
  - prettier/prettier ×1 `src/app/core/guards/buyer.guard.ts`
  - prettier/prettier ×1 `src/app/core/interfaces/next-purchase-coupon.model.ts`
  - prettier/prettier ×1 `src/app/core/services/api.service.ts`
  - prettier/prettier ×1 `src/app/core/store/helpers/list-filters.ts`
  - prettier/prettier ×1 `src/app/core/store/helpers/optimistic-remove.ts`
  - prettier/prettier ×2 `src/app/modules/game-mode/store/game-mode.store.spec.ts`
  - no-useless-assignment ×1 `src/app/modules/properties/components/deal-marketplace-filter/deal-marketplace-filter.component.ts`
  - no-useless-assignment ×1 `src/app/modules/properties/components/filter-map/filter-map.component.ts`
  - no-useless-assignment ×1 `src/app/modules/properties/pages/email-campaigns/email-campaigns-start/email-campaigns-edit/components/email-campaigns-edit-dialog/email-campaigns-edit-dialog.component.ts`
  - no-useless-assignment ×1 `src/app/modules/properties/pages/prorepties-list/property-create/property-create-general-info/property-create-general-info.component.ts`
  - prettier/prettier ×10 `src/app/pages/admin/dashboard/dashboard-widgets.ts`
  - prettier/prettier ×1 `src/app/pages/admin/supply-and-demand/models/fpm-demand-supply.model.ts`
  - prettier/prettier ×1 `src/app/pages/coupon-club/directives/reveal-on-scroll.directive.spec.ts`
  - prettier/prettier ×2 `src/app/pages/game-mode-subscription/game-mode-subscription.store.ts`
  - no-useless-assignment ×1 `src/app/pages/subscription2/components/subscription-total-leads/subscription-total-leads.component.ts`
  - no-useless-assignment ×1 `src/app/shared/components/lead-components/lead-save-old/lead-save-datalayer.service.ts`
  - no-useless-assignment ×1 `src/app/shared/components/lock-lead/lock-lead-datalayer.service.ts`
  - prettier/prettier ×1 `src/app/shared/components/modals/churn-cancellation-dialog/churn-cancellation-dialog.component.ts`
  - no-useless-assignment ×1 `src/app/shared/pipes/lead-status.pipe.ts`
  - no-useless-assignment ×1 `src/app/shared/pipes/roles/roles.pipe.ts`
  - no-useless-assignment ×1 `src/app/shared/pipes/short-name/short-name.pipe.ts`
  - no-useless-assignment ×1 `src/app/shared/pipes/states/states.pipe.ts`
  - поза раундом: 11 файлів лише з dev (на гілці їх нема) — лагодяться в merge-коміті повторного /dev-merge ISTL-7711: src/app/core/interfaces/issue.model.ts src/app/modules/search-filters/components/filters-chip-group/filters-chip-group.component.spec.ts src/app/modules/search-filters/components/filters-group-actions/filters-group-actions.component.spec.ts src/app/modules/search-filters/utils/search-filters.utils.ts src/app/pages/admin/lead-hub/lead-hub-edit/lead-hub-edit.component.ts src/app/pages/coupon-club/sections/coupon-club-motivated-sellers/coupon-club-motivated-seller-card/coupon-club-motivated-seller-card.component.ts src/app/pages/leads/leads-list/lead-item/lead-item.types.ts src/app/pages/leads/leads-list/leads-list.component.ts src/app/shared/components/lead-checkout/lead-checkout.store.ts src/app/shared/components/shopping-cart/cart-datalayer.service.ts src/app/shared/utils/automatch-status.ts
  - red-spec: none (lint round)
closed: implement done 2026-10-26T10:09:36+02:00
