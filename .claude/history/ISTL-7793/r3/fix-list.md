## round 1 — from check · 2026-10-21T16:38:27+03:00
- AC1 · 🔴 `src/app/pages/auto-match-subscription/components/auto-match-subscription-zips/auto-match-subscription-zips.component.spec.ts` — fe-check ac 1 червоний через AC5-сценарії в тому ж файлі (рядки AC1 · own linkedSignal); spec map: ці рядки перенесено під AC5 · own, AC1-код готовий, admin-spec зелений
closed: superseded 2026-10-21T16:39:38+03:00 — the item itself pulled the zips spec into AC1 (ac-specs sibling rule); spec map fixed instead

## round 2 — from check · 2026-10-21T16:44:19+03:00
- own · 🔴 src/app/pages/subscription2/subscription2-admin/subscription2-admin.component.spec.ts:219 — lint: 'service' is assigned a value but never used (@typescript-eslint/no-unused-vars) — fix: drop `service` from the destructure of `await setup(buildProgram())`, no assertion changes
closed: implement done 2026-10-21T16:48:10+03:00

## round 3 — from review · 2026-10-21T17:10:30+03:00
- AC5 · 🔴 src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts:121 — Continue у режимі штатів пускає далі програму зі states: [''] і counties: [c1] (лише counties = нема geo, AC5) — fix: у гілці штатів вимагати usableGeoValues(sub?.states).length > 0, інакше selectCounty
  - failing-input `src/app/pages/auto-match-subscription/steps/auto-match-subscription-target-area/auto-match-subscription-target-area.component.ts:121`: subscription() = { active: true, active_zips: false, states: [''], counties: [c1], zips: [], top_cities: null }; користувач тисне Continue на кроці Target Area -> setCurrentStepError(null) і goToNextStep() викликано, помилки кроку немає
  - red-spec: крок Target Area у режимі штатів з states: [''], counties: [c1] на Continue показує selectCounty і не йде далі; контроль — states: ['AZ'], counties: [c1] йде далі
- own · 🔴 src/app/pages/auto-match-subscription/components/auto-match-subscription-checkbox/auto-match-subscription-checkbox.component.ts:22 — контрольований чекбокс одразу повертає DOM до старого стану; на кроці Sources (стан оновлюється лише після відповіді PATCH) клік не видно, поки триває запит — fix: повертати DOM лише коли checked() не змінився після CD (afterNextRender) або оптимістичний локальний стан у SourcesComponent
  - failing-input `src/app/pages/auto-match-subscription/components/auto-match-subscription-checkbox/auto-match-subscription-checkbox.component.ts:22`: Крок Sources, PATCH /api/subscriptions/:id відповідає із затримкою 2 с; користувач клікає непозначене джерело -> чекбокс одразу лишається непозначеним і позначається лише через 2 с
  - red-spec: клік по джерелу на кроці Sources позначає чекбокс одразу, поки PATCH ще в дорозі; відмова BE повертає його назад
- AC5 · 🔴 red: `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.spec.ts` — red-proof UNPROVEN: 4 нові сценарії лічильника GEO (Порожні та пробільні штати…, Пробільний ZIP…, Лише counties…, Top cities…) не показали власного червоного прогону — спек-автор перевіряє, що вони червоні без кроку 5 (geoLabel), і за потреби переписує
closed: implement done 2026-10-21T17:50:53+03:00

## round 4 — from review · 2026-10-21T17:55:31+03:00
- own · 🔴 src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:36 — toggleSource рахує наступний список від store.selectedSources(), а користувач бачить shownSources(): друге перемикання під час PATCH робить протилежне видимому, клік по іншому джерелу губить перший — fix: `const current = this.shownSources();`
  - failing-input `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:36`: крок Sources, PATCH /api/subscriptions/:id відповідає за 2 с; Space на непозначеному «Triple Verified Call Leads» (позначився, PATCH1 у дорозі), одразу Space ще раз -> чекбокс лишається позначеним, update вдруге викликано з sources, що містять Triple
  - red-spec: друге перемикання того самого джерела, поки PATCH у дорозі, знімає позначку і надсилає список без цього джерела; перемикання іншого джерела надсилає обидва
- own · 🔴 src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:30 — optimisticSources ніколи не скидається, а shownSources вмикає його за спільним store.isLoading(): після відмови BE наступний запит кроку (lead-параметр, Next) знову показує відхилене джерело позначеним — fix: скидати оптимістичний стан, коли запит завершився (effect на !store.isLoading() → untracked set(null))
  - failing-input `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:30`: клік по непозначеному «Triple Verified Call Leads» -> BE 400 -> чекбокс знявся; потім клік по lead-параметру в app-auto-match-subscription-params -> поки йде його PATCH, Triple знову показано позначеним
  - red-spec: після відмови BE для джерела наступний запит іншого контролу кроку (isLoading true) не повертає позначку на відхилене джерело
closed: implement done 2026-10-21T18:03:20+03:00

## round 5 — from review · 2026-10-21T18:07:24+03:00
- own · 🔴 src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:45 — effect() пише в інший сигнал (optimisticSources.set(null)), а rules/async-signals.md:13 це забороняє — fix: замінити поле optimisticSources на linkedSignal({ source: this.store.isLoading, computation: (loading, previous) => (loading ? (previous?.value ?? null) : null) }), прибрати constructor/effect/untracked; поведінка та 6 тестів sources spec без змін
  - failing-input `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:45`: grep -n "effect(" у файлі -> рядок 45, effect, тіло якого викликає optimisticSources.set(null)
closed: implement done 2026-10-21T18:16:07+03:00

## round 6 — from review · 2026-10-21T18:23:16+03:00
- own · 🔴 src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:34 — у гостя оптимістичний набір лишається назавжди і перекриває store (гостьова гілка updateSubscription не чіпає isLoading, крок живе весь візард через [class.hidden]); пізніші зміни sources не видно, наступний клік їх мовчки відкочує — fix: shownSources = computed(() => { const optimistic = this.optimisticSources(); return this.store.isLoading() && optimistic ? optimistic : this.store.selectedSources(); }) — linkedSignal читається завжди, показується лише поки йде запит
  - failing-input `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.ts:34`: гостьовий маршрут (route.data.isGuest), крок Lead parameters; зняти позначку з «Triple Verified Call Leads», потім у Summary «Include all» (store отримує всі джерела, isLoading false) -> Triple на кроці Sources досі не позначений; клік по «SMS» надсилає sources без Triple і перезаписує draft
  - red-spec: гість знімає позначку з джерела, потім інший контрол записує в store усі джерела -> чекбокс знову позначений, а наступне перемикання іншого джерела надсилає список із цим джерелом
closed: implement done 2026-10-21T18:31:46+03:00
