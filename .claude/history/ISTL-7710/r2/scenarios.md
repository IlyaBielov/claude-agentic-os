**Capability: route-preloading** (spec: `.claude/specs/route-preloading/spec.md`)
Already true (living spec — gate context, not re-certified): 10 вимог з r1; «Preload on intent» (spec.md:127-151) доводить pointerenter і focus — `UI-LEADFEED-PERF-08/11/12`, `preload-on-intent.directive.spec.ts`; touchstart у ній відсутній, як і в коді (`preload-on-intent.directive.ts:12`).

## MODIFIED Requirements
### Requirement: Preload on intent
A `routerLink` inside the shell navigation (sidebar, sidebar submenu, header) SHALL, on `pointerenter`, `touchstart` (registered as a passive listener) or `focus`, load the chunk of the first not-yet-loaded lazy route on its target path, once per route; it SHALL load nothing when the link has no target, when no route matches, when the route is already loaded, or when Data Saver / 2g is reported.
_Was: the same, triggered on `pointerenter` or `focus` only — no `touchstart`, so a touch on a menu link preloaded nothing (QA TC-REQ-16.1)._
#### Scenario: Hover loads the chunk before the click, once
- Given a wholesaler on `/leads` and a sidebar item that is a `routerLink` and whose route carries no preload flag («DealSpeed», or «Coupon Club» for a non-member — «Auto Coupon Club» for a member is a `div role=button` with no `routerLink`, a recorded exception, verify gate 2026-10-14) · When the pointer enters the item · Then a same-origin `*.js` request is issued within 2 s, before any click · When the pointer leaves and enters again · Then no further `*.js` request is issued within 2 s · When the item is clicked · Then the URL changes to the item's route and no `*.js` request is issued between the click and the render
#### Scenario: Hover under Data Saver loads nothing
- Given the same user with `navigator.connection.saveData = true` · When the pointer enters that item · Then no same-origin `*.js` request is issued within 2 s
#### Scenario: Keyboard focus triggers the same preload
- Given a wholesaler on `/leads` · When Tab is pressed until that sidebar link is `document.activeElement` · Then a same-origin `*.js` request is issued within 2 s, before any Enter or click
#### Scenario: Дотик до пункту меню тягне чанк до кліку, один раз
- Given wholesaler на `/leads`, фоновий burst завершився (≥ 1 same-origin `*.js` після `load`, далі 2 с тиші), пункт sidebar «DealSpeed» (той самий, що в hover-сценарії) · When на пункті спрацьовує лише `touchstart` (без touchend/click) · Then протягом 2 с іде same-origin `*.js` запит, URL лишається `/leads`, навігації нема · When на тому ж пункті знову `touchstart`, а потім `pointerenter` · Then за 2 с жодного нового `*.js` запиту (один раз на маршрут — `strategy.ts:82`)
#### Scenario: Дотик під Data Saver нічого не вантажить
- Given той самий користувач із `navigator.connection.saveData = true` (init script), картка на `/leads` видима, burst тихий · When на пункті «DealSpeed» спрацьовує `touchstart` · Then за 2 с жодного same-origin `*.js` запиту (гейт `strategy.ts:83`)
#### Scenario: Directive forwards pointerenter and focus to the strategy
- Given a host template `<a routerLink="/foo/1">` under an `ActivatedRoute` whose `routeConfig.children` holds `{ path: 'foo/:id', loadComponent }` and `{ path: 'bar', loadChildren }` · When `pointerenter` is dispatched on the anchor · Then `preloadRoute` is called once with the `foo/:id` route object · When `focus` is dispatched · Then it is called again with the same route
#### Scenario: Директива передає touchstart у стратегію через passive-слухач
- Given той самий host-шаблон `<a routerLink="/foo/1">control</a><a [routerLink]="link">go</a>` і шпигун на `EventTarget.prototype.addEventListener`, встановлений до рендера · When на `control` диспатчиться `new Event('touchstart')` · Then `preloadRoute` викликано один раз із об'єктом маршруту `foo/:id` · When `touchstart` диспатчиться на `go` з `[routerLink]="null"` · Then кількість викликів не зростає · Then серед викликів `addEventListener` є `('touchstart', <fn>, { passive: true })` на елементі лінка
#### Scenario: Directive stays silent without a target
- Given `<a [routerLink]="null">` (a parent menu item) and, as a second case, `<a routerLink="/nowhere">` with no matching route · When `pointerenter` is dispatched · Then `preloadRoute` is not called
#### Scenario: Matcher picks the first unloaded lazy route on the path
- Given routes `[{ path: '' }, { path: 'profile', loadChildren }, { path: 'leads/details/:id', loadChildren }, { path: '**', loadComponent }]` · When `matchRoute` is asked for `/profile/integrations`, `/leads/details/42`, `/leads` and `/https:/x` · Then it returns `profile`, `leads/details/:id`, `null` and `null` respectively — the empty and `**` paths never match
#### Scenario: preloadRoute honours the network gate but not the tier gate
- Given a route recorded in the registry without any flag · When `preloadRoute` is called under `effectiveType: '3g'` · Then its `load` is called at once (no idle wait) · When it is called under `saveData: true` for another recorded route · Then `load` is not called · When it is called for a route the preloader never offered (already loaded) · Then nothing happens

## Spec map
Route per scenario; `unit` rows go RED at Implement's Red stage. Решта сценаріїв вимоги (hover, focus, matcher, preloadRoute, silent) — без змін, їхні тести живі (`r1/verify.md:181-183`, `preload-on-intent.directive.spec.ts:82-122`, `match-route.spec.ts`, `flag-based-preloading.strategy.spec.ts`) — reuse, без рядків.

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Preload on intent · Hover loads the chunk before the click, once | AC3 | ★ verify·e2e | `UI-LEADFEED-PERF-11` (існуючий, e2e-гілка тікета: `tests/ISTL/UI/LeadFeed page/route-preloading.spec.ts`) · `pages/main-menu/main.menu.ts` | hover → `*.js` ≤ 2 с; re-hover → 0 за 2 с; click → URL змінився, 0 `*.js` — тест уже є, перевіряє, що новий слухач не зламав hover | `src/app/shared/directives/preload-on-intent.*`, `src/app/core/preloading/**`, `src/app/core/components/sidebar/**` |
| Preload on intent · Дотик до пункту меню тягне чанк до кліку, один раз | AC3* — touchstart з опису кроку 2 (ticket.md:71), QA TC-REQ-16.1 | verify·e2e | `new UI-LEADFEED-PERF-14` · `pages/main-menu/main.menu.ts` (`buildOptionLocator('DealSpeed')` + `dispatchEvent('touchstart')`, той самий network-recorder, що в PERF-11) | `touchstart` → same-origin `*.js` ≤ 2 с, URL `/leads` без навігації; другий `touchstart` + `pointerenter` → 0 `*.js` за 2 с | `src/app/shared/directives/preload-on-intent.*`, `src/app/core/preloading/**`, `src/app/core/components/sidebar/**` |
| Preload on intent · Дотик під Data Saver нічого не вантажить | AC3* — парний негатив до touchstart (гейт `strategy.ts:83`) | verify·e2e | `UI-LEADFEED-PERF-08` (extend: крок `touchstart` після hover-кроку, та сама сесія `saveData=true`) | 0 same-origin `*.js` за 2 с після `touchstart` | `src/app/shared/directives/preload-on-intent.*`, `src/app/core/preloading/**` |
| Preload on intent · Директива передає touchstart у стратегію через passive-слухач | AC3* — touchstart з опису кроку 2 (ticket.md:71) | unit | `src/app/shared/directives/preload-on-intent.directive.spec.ts` (directive) | `preloadRoute` ×1 з `FOO_ROUTE` на `touchstart`; `null`-лінк не додає виклику; шпигун `addEventListener` бачить `('touchstart', fn, { passive: true })` | `src/app/shared/directives/preload-on-intent.*` |
| Preload on intent · Directive forwards pointerenter and focus to the strategy | AC3 · own — новий слухач не ламає pointerenter/focus | unit | `src/app/shared/directives/preload-on-intent.directive.spec.ts:66-79` (existing, green) — a test main already has | `preloadRoute` ×1 на `pointerenter`, ×2 після `focus`, обидва з `FOO_ROUTE` | `src/app/shared/directives/preload-on-intent.*` |

### e2e to check: none
FE-DOM, селектори й тексти не змінюються (один слухач у директиві); жоден спек у `e2e-tests` main не торкається preload. Власні тести тікета (`UI-LEADFEED-PERF-07…13` на e2e-гілці) ідуть як `own` у Review — PERF-11/12/08 серед них і є регресійний прогін hover/focus.

4 сценарії цього раунду: 1 routed `unit` (Red stage пише один RED-спек у наявному файлі), 3 `verify·e2e` (1 новий тест, 1 розширений, 1 існуючий ★).
