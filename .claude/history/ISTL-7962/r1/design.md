## gms-landing · /game-mode-subscription · wholesaler · 2026-11-10T08:41:31Z
target: мокапа немає (тікет без вкладень, Figma/pen не дано) · 390: design/shots/before/gms-landing--default--390.png
before: design/shots/before/gms-landing--default--1280.png
components: лендинг — src/app/pages/game-mode-subscription/landing/ (CTA «Try Game Mode now»), details — pages/game-mode-subscription/details/gms-details.component.ts (читає hasGameModeAccess) · сторінка — game-mode-subscription.component.ts
not in the mockup: усе — текст і місце нотатки «входить у Coupon Club / AutoMatch» замість CTA → питання автору (Sergey Maystrenko), чекаємо
conflicts: —

## leads-header · /leads · wholesaler · 2026-11-10T08:41:31Z
target: мокапа немає
before: design/shots/before/leads-header--default--1280.png (тестовий wholesaler без Game Mode — банера й пункту меню Game Mode нема)
components: банер — modules/game-mode/components/enter-game-mode-banner/ (app-enter-game-mode-banner) у core/components/header-new і core/components/sidebar · меню — sidebar.component.ts:91 (route /game-mode), bottom-nav.component.ts:72 · доступ — core/store/user.store.ts:33 hasGameModeAccess (лише game_mode_end), :37 isGameModeUser · core/guards/live-only.guard.ts
also: profile/pages/account/components/account-subscriptions — блок «Game Mode subscription» з посиланням на /game-mode-subscription
not in the mockup: стан included (банер, меню, нотатка) — дістати на перевірці моком checkToken з game_mode_included: true
conflicts: —
