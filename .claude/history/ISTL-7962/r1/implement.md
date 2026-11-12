## round · 2026-11-11T08:47:12Z · tree be04be8433cf3323a699a76f2a9b5782fb1df69a
### Критерії
- C1 — done — unit: `src/app/core/store/user.store.spec.ts` › Game Mode access (included без `game_mode_end` дає доступ; `setUser` без ключа зберігає прапорець, з явним `false` скидає); screen: TC1 — screens/impl/tc1.png — на /leads кнопка «Enter Game Mode» є (`game_mode_included` з `POST /api/auth/token`). Це крок «AC1, AC2, AC8 (C1)» плану.
- AC1 — done — unit: `user.store.spec.ts` › Game Mode access; screen: TC1 — screens/impl/tc1.png
- AC2 — done — unit: `user.store.spec.ts` (той самий прапорець читають шапка й мобільний рядок меню). TC4 не ганяв: на dev нема акаунта з активною програмою AutoMatch.
- AC5 — done — unit: `game-mode.store.spec.ts` › Entering Game Mode is refused by the BE (403 → `setUser` з `game_mode_included: false` і перехід на `/game-mode-subscription`); screen: TC5 — screens/impl/tc5.png — з моком 403 на enter клік по кнопці веде на `/game-mode-subscription`, у цій самій вкладці після «назад» на /leads кнопки «Enter Game Mode» вже нема (було 1, стало 0).
- AC6 — done — unit: `game-mode-subscription.store.spec.ts` › resolveGmsView (included без живої платної частини → `included`); screen: TC6 — screens/impl/tc6.png (1280), screens/impl/tc6-390.png (390) — замість лендингу один абзац «Game Mode is included with your Coupon Club or AutoMatch membership.»; `GET /api/game_mode_subscriptions/user` 404, create / start не йдуть.
- AC7 — done — unit: resolveGmsView без прапорця дає сьогоднішні гілки; `user.store.spec.ts` — платне вікно без прапорця має доступ. TC8 не ганяв: `ilya-wholesaler13@` нема серед збережених логінів.
- AC8 — done — unit: `user.store.spec.ts` › `setUser` без ключа зберігає `true`; screen: TC2 — screens/impl/tc2.png — клік по банеру → `POST /api/v2/user/game-mode/enter` (мок 200 без прапорця) → `/game-mode`.
- C2 — done — unit: `game-mode.store.spec.ts` (500 на enter → прапорець не чіпається, навігації нема); screen: TC10 — screens/impl/tc10.png — з моком (token `game_mode_included: false`, create 200, PATCH картки 200, start 400 `type: game_mode_included`) після вибору картки сторінка показує «Game Mode is included with your Coupon Club or AutoMatch membership.», діалогу помилки нема.
- C3 — done — unit: resolveGmsView — included + `active` / час лишився / `canRetryCharge` → `details`; на екрані не бачив (TC8 blocked, немає логіна платного акаунта).

### Пастки
- Дія із запитом (купівля) — `game-mode-subscription.store.ts:_failCheckout` — на екрані з моком start із затримкою 2,5 с: у діалозі «Confirm choosing» тиснув двічі під час запиту, пішов один `PATCH` і один `POST start/qa-gms` (400); після 400 `loadingType` / `planType` / `checkoutIntent` скинуті, діалогу помилки нема, сторінка показала нотатку. Enter (`game-mode.store.ts`, `exhaustMap` + `entering`) — не мінявся; на 403 `entering` скидається (бачив: кнопка знову доступна не потрібна, бо зникла) і на 500 — unit: `entering` false.
- Елемент зникає / фокус — після 400 лендинг із кнопкою «Start free trial» замінився нотаткою, діалог вибору картки уже закритий: `document.activeElement` = BODY. Інтерактивного елемента для повернення фокуса на сторінці не лишилось (нотатка без кнопок), тож це не прогалина; нових модалок не додавав. Для 403 на enter кнопка в шапці зникає, фокус також на BODY — те саме.
- Стан поза компонентом — нового (listener, таймер, subscription, overlay) не додано.
- Значення, прив'язане до поля — `game_mode_included` скидається 403-м (екран tc5 + unit), ставиться 400-м (екран tc10), відповіді без ключа його зберігають (unit).
- Рішення, яке приймає й BE — прапорець бере з BE; на FE правила нема. В адмінському перегляді 400 не змінює прапорець користувача (`!methods.isAdminView()`).
- `@defer` / breakpoint / overflow / z-index — не додавав.
- Файли з архіву: ISTL-7711 r2 (lint, union-типи) — `GmsView` у форматі prettier, `fix lint` чистий; ISTL-7918 R1 (зайві запити при зміні вигляду) — `view` це computed над наявним станом, окремих запитів не додано.

### Нотатки
- Зміни по плану, C4 не робив. Файлів змінено 10, нових 4 (`included/gms-included.component.{ts,html,scss}`, `game-mode-subscription.store.spec.ts`). `fe-check fix tsc lint` чистий, три spec-файли зелені (129 тестів); у коді після першого звіту нічого не міняв.
- До фейків `game-mode.store.spec.ts` додав `enter` і `clearEntrySource` (без другого обробник помилки enter падав).
- Не ганяв: TC4 (нема акаунта з активною програмою AutoMatch), TC8 (нема логіна платного акаунта). Знімки: `/home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7962/screens/impl/` — tc1, tc2, tc5, tc6, tc6-390, tc10. Сесію playwright закрито, мок-маршрути зняті.
