---
ticket: ISTL-7710
generated: 2026-10-14T13:41:15+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh / jira-verdict.sh. -->

## section: digest
_updated: 2026-10-14T11:45:01+00:00_

ISTL-7710 · Task · Ready for FE · Dmytro Ovcharenko → Ilya Bielov
parse: FULL (first parse)
title: [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group
body: Потрібно підключити тіровану, мережо- і рольово-обізнану стратегію preload маршрутів і додати preload по hover/focus на меню. Групу admin-маршрутів слід зробити опційно, після рішення продукту.
   - Статус: Ready for FE; гілок, комітів і PR немає. Блокер ISTL-7696 — Done (stats.json). Файл `main-routing.module.ts` спільний з ISTL-7711, а header/sidebar торкаються ISTL-7709, ISTL-7697 і ISTL-7693. Стратегія `flag-based-preloading.strategy.ts` уже існує, але не підключена: у `app-routing.module.ts:260` стоїть NoPreloading.
   - Критерії приймання: 1) Звичайний користувач отримує ~0.5–1 MB фонового трафіку у 2 паралельних завантаженнях зі стартом після idle; адмін — більше, з admin-чанками; при Slow 3G/Data Saver — нуль запитів. 2) Перехід /leads → my-leads відбувається без запиту JS-чанка. 3) Hover на пункт без прапорця (subscription2) тягне чанк до кліку, а повторний hover нічого не робить. 4) Tab-фокус теж тригерить preload, AXE — без нових помилок. 5) Якщо робиться admin-група, не-адмін бачить 404 на /admin/users, а lead_hub_manager має доступ до /lead-hub. 6) Lint і тести зелені, є spec стратегії.
   - Рішення: Крок 1 — `data.preload` стає числом (1/2); черга йде 1, потім 2, максимум 2 паралельно; пропуск при saveData/2g; на 3g лише tier 1; admin лише при `isAdmin()`. Крок 2 — директива `appPreloadOnIntent` і `preloadRoute()`. Крок 3 — `adminCanMatchGuard` (опційно).
context: none
🔴 signals: —
❓ uncertainties: 4
   1. Які маршрути в tier 1 і tier 2? Потрібні дані Amplitude, доступу немає (default: кандидати з тікета як tier 1, решта за stats.json як tier 2, зафіксувати на Plan).
   2. Чи робити крок 3 (admin-група, зміна URL, гейт role vs credentials, lead-hub)? Рішення продукту не отримане (default: пропустити, маркувати admin за import-шляхом pages/admin).
   3. Який скоуп PR: кроки 1+2 разом чи окремо? (default: спочатку крок 1, крок 2 окремим PR).
   4. Чи гейтити admin-preload лише за `isAdmin()`, чи й за credential? (default: лише `isAdmin()`).
design: мокапа немає, UI-змін немає
PR: none — not started
completeness: all green
gate: NEEDED (4 відкриті невизначеності)
artifacts: work/ISTL-7710/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-10-14T13:41:15+00:00_

### 2026-10-14T14:47:26+03:00 — research gate decisions
- Скоуп PR: кроки 1 (tiered strategy, мережа + роль) і 2 (appPreloadOnIntent) — в ОДНОМУ PR.
- Admin-preload: гейт лише userStore.isAdmin(); lead_hub_manager без ролі admin вантажить lead-hub при кліку, як зараз.
- Admin-група (крок 3): на обговоренні.

### 2026-10-14T14:51:54+03:00 — admin-група і факти доступу
- Крок 3 (admin-група) НЕ в цьому тікеті: рішення передано тімліду, текст — work/ISTL-7710/admin-group-note.md.
- Маршрути на origin/main живуть у src/app/core/components/main/main.routes.ts (а не main-routing.module.ts, як у тікеті).
- Доступ до admin-сторінок — за credential (credentialGuard, data.credential), без обходу для ролі admin; 67 admin-маршрутів, 38 з guard, 29 без.

### 2026-10-14T15:32:20+03:00 — plan gate decisions
- AC1 bytes: measured on the production build (stats.json check), NOT on the dev serve; e2e asserts order / ≤2 in flight / after render only; net.mjs not extended; >1 MB → drop tier 2 without a new gate.
- Tiers as planned: tier 1 leads, my-leads, profile, saved-leads; tier 2 packages, auto-match; admin tier 1 dashboard, lead-hub, users (data.roles).
- On-intent: directive selector [routerLink], imported into 13 shell components, no template edits.
- e2e ids UI-LEADFEED-PERF-07…12.

### 2026-10-14T16:41:15+03:00 — verify round 1 decisions (user)
- Guest (no logged-in user): strategy preloads NOTHING; after login the next navigation pass preloads as usual.
- Syncfusion theme <link> moves from module scope into OrderKanbanComponent (idempotent by id); <app-order-kanban> in my-leads.component.html wrapped in @defer (when currentViewType() === 'board') — Syncfusion leaves the my-leads chunk (approved out-of-plan change).
- AC1 budget = background gzip transfer ON TOP of the current page (/leads closure excluded), prod build.
- Drain start = idle AND no in-flight HttpClient requests (pending-request counter), capped at 10 s.
- 'At most two' = two ROUTE loads in flight (unit-proven); e2e does not assert per-request counts.
- Hover e2e on a routerLink item (DealSpeed / Coupon Club for non-member); div-based «Auto Coupon Club» is a recorded exception, not covered.

## section: analysis
_updated: 2026-10-14T11:44:17+00:00_

### 3.1 Критичні сигнали
Немає. Коментарів нуль, reopen немає. Опис і AC редагував репортер 2026-09-29 (до початку роботи), тож це не зміна скоупу посеред шляху.

### 3.2 Конфлікти скоупу
- Опис каже, що кроки 1–3 — це окремі PR (1:1), тоді як вступ каже «Tiers 1 and 2 go into one PR». Це не конфлікт: tier 1 і tier 2 в одному PR (крок 1), крок 2 (on-intent) — окремий PR.
- AC 5 стосується «sub-task 64» (admin group), який опційний і залежить від продуктового рішення. AC тікета при цьому змішує обов'язкову і опційну частини: без кроку 3 AC 5 не перевіряється.
- Перетин файлів: `main-routing.module.ts` спільний з ISTL-7711 (bookmarks-leads), header/sidebar — з ISTL-7709. Робити послідовно.

### 3.3 Декларація невизначеностей
❓ Які маршрути входять у tier 1 і tier 2? — тікет називає лише кандидатів (my-leads, saved-leads, profile, notifications, checkout), а точні списки мають бути з даних Amplitude, доступу до яких немає. Recommendation: взяти кандидатів із тікета як tier 1, решту зі stats.json (ISTL-7696 Done) як tier 2, зафіксувати як рішення на Plan.
❓ Чи робити крок 3 (admin group) зараз? — продуктове рішення не отримане: зміна URL /users → /admin/users, гейт role vs credentials, lead-hub. Recommendation: пропустити крок 3, адмінські маршрути маркувати за import-шляхом pages/admin (як і передбачає тікет).
❓ Скоуп цього PR: кроки 1+2 чи лише 1? — «Changes» описує їх як окремі PR. Recommendation: спочатку крок 1, крок 2 окремо.
❓ Роль/гейт для admin-чанків — `userStore.isAdmin()` проти lead_hub_manager; неявно, що не-адмін із credential не отримує preload. Recommendation: гейт лише isAdmin() для preload.
Мокапів немає, UI-змін немає (поведінка мережі), тож відсутність дизайну — не невизначеність.

### 3.4 Де живе контент
Description містить усе: контекст, зміни, технічні нотатки, відкриті питання. AC — у custom field «Acceptance criteria» (6 пунктів). «Requirements» — порожній шаблон.

### 3.5 Передісторія
Блокер ISTL-7696 (Bundle baseline, Done) дає stats.json і розміри чанків. Пов'язані: ISTL-7711 (dead code, спільний main-routing), ISTL-7701 (isStable як додаткова умова, якщо змержено), ISTL-7697 і ISTL-7693 (Done) та ISTL-7709 (Ready for FE) редагують header/sidebar, ISTL-7713 (міграція admin). Стратегія `flag-based-preloading.strategy.ts` уже існує, але не підключена. Гілок/комітів/PR немає.

## section: slack-sweep
_updated: 2026-10-14T11:44:06+00:00_

searched: 2026-10-14T14:46:00+03:00
queries: "ISTL-7710" · "preloading"
results: 24 (4 за ключем, 20 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-09-29 · #istl-fe · **Dmytro Ovcharenko**: план розподілу Refactor&Optimization — Ilya: 7696 → 7711 → 7698 → 7699 → 7700 → 7706 → 7707 → 7708 → **7710** → 7709; «package.json правлять по черзі, кожен PR мержиться одразу»; «у день schematics (7713) ніхто, крім Андрія, не мержить у dev»

## section: summary
_updated: 2026-10-14T11:44:19+00:00_

→ Мережевий тюнінг без UI: tier-стратегія й hover-preload; admin-група опційна, чекає на рішення продукту.

Списки tier 1/2 мають іти з Amplitude, доступу немає — на Plan взяти кандидатів із тікета + stats.json.

## section: description
_updated: 2026-10-14T11:44:17+00:00_

→ Опис самодостатній (файли й рядки названо), ризик лише в спільному main-routing.module.ts з ISTL-7711 — мержити послідовно.

## section: custom-fields
_updated: 2026-10-14T11:44:17+00:00_

→ AC перевірні вручну в DevTools, але AC 5 залежить від опційного кроку 3 — без нього лишається недосяжним.

## section: git
_updated: 2026-10-14T11:44:12+00:00_

→ слідів у git немає: нова гілка feature/ISTL-7710-route-preloading-tiered-network-role від origin/main, PR і комітів нема

origin/main fcd81301 уже містить ISTL-7696 (budgets, Done у 18.20.0) — блокер тікета знятий.

## section: slack
_updated: 2026-10-14T11:44:12+00:00_

→ окремо не обговорювали; у плані Дмитра від 29.09 7710 — 9-й у твоїй черзі, перед 7709, без залежностей від інших

Правила з того ж повідомлення: package.json по черзі; у день schematics (7713) у dev мержить лише Андрій. Хіти за «preloading» — про ISTL-5088 (preloader купонів), не про цей тікет.

## section: overall
_updated: 2026-10-14T11:44:51+00:00_

→ чистий старт: блокер 7696 знятий, крок 1 (tier + мережа + роль) одним PR, on-intent окремо, admin-групу пропустити до рішення продукту

1. Tier-списки маршрутів — єдине, що треба вирішити на Plan: даних Amplitude немає, беремо кандидатів з тікета + stats.json.
2. Конфлікти: main-routing.module.ts правитиме й 7711 (bookmarks-leads); 7702 Андрія додаватиме провайдери в lazy-маршрути — сусідні рядки, дрібні конфлікти.
3. On-intent робити директивою на [routerLink], а не правками шаблонів sidebar/header — їх уже змінив 7708 (PR #922, не в dev).
4. Заміри до/після обов'язкові: тікет про трафік і час переходів, критерій 1 має числа.
