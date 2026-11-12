## round 1 · tree a39243b94ca84f650d812b953bf951bb336b301b · reviewer

## Review: ISTL-7854 — іконка Game Mode біля імені користувача для адміна та в модалці «Edit user»

Блокерів немає. На `origin/main...HEAD` комітів нема, тож переглянуто незакомічену зміну: 4 змінені файли, новий pipe і новий spec.

### Blocking
Немає.

### Notes (not blocking)
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7854/src/assets/icons/menu-icons.svg` (символ `closer-academy`) — 3 з 5 path мають `fill-opacity="0.4"`. Під `.premium-label` (#ffca00) і в розмірі 14px іконка буде блідішою за суцільну корону чи квиток поруч. Ламається лише вигляд, тому це не блокер. Критик уже це помітив; треба звірити на екрані (TC1/TC7).
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7854/src/app/pages/admin/users/users-edit/users-edit.component.html:342-344` — у `app-icon` svg має `display: block`, а обгортка — `inline-block`. Тому нижній край іконки стоїть на базовій лінії тексту і може бути трохи вищим за гліф `fa-crown` у сусідньому рядку. Це косметика; перевірити в TC8.
- `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7854/src/app/shared/pipes/is-game-mode-subscriber/is-game-mode-subscriber.pipe.ts:8` — pipe чистий (pure), а всередині викликає `Date.now()`. Якщо підписка закінчиться, поки таблиця відкрита, іконка лишиться до нового об'єкта користувача. Так само працюють `isPremium` / `isCouponClub`, тому це прийнятно.
- Таблиця Companies: BE не віддає власнику `game_mode_end` (`ispeedtolead-be/controllers/companies.js:47`), тож там іконки Game Mode не буде, хоча Premium і Coupon Club є. Те саме з `user_from_company` в Orders. Це Open question 2 плану, BE поза скоупом. Коду це не стосується, але AC4 буквально не виконано в цих місцях, і про це треба сказати Sergey.
- Мерж у dev (після ISTL-7708) — `file="menu-icons"` в обох нових `app-icon` впаде на lint-правилі dev, а в рядку модалки в dev уже стоїть `gamepad-2`. Це враховано в розділі плану «Рішення» та в Open question 1; нагадую, щоб не загубилося при merge-to-dev.
- Spec — `fixture.nativeElement` вручну додається в `document.body`, і є прибирання в `afterEach`. Працює, суть не міняє.

### Verified OK
- **AC1/AC3** — новий блок `@if (user() | isGameModeSubscriber)` у `user-name.component.html:50-57` (після DealSpeed, перед Elite). Pipe повертає `hasGameModeAccess(user)` = `!!game_mode_end && +game_mode_end > Date.now()`. `null`, відсутнє поле чи минула дата дають `false`. Trial з майбутнім `game_mode_end` дає `true`. Від `game_mode_enabled` / `game_mode_exited_at` не залежить, як і вимагає тікет.
- **AC2** — `tooltip="Game Mode subscriber"` дослівно відповідає тікету.
- **AC5** — блок стоїть усередині наявного `@if (currentUser()?.role === 'admin')` (:14). Spec покриває `buyer` і `currentUser = null`.
- **AC4** — хости не змінювались. Іконка з'являється всюди, де в `user` приходить `game_mode_end` (Users, Orders `user`, Transactions — за контрактом плану).
- **AC6** — та сама обгортка `.user-label` (`inline-block`, `margin: 0 2px`), розмір 14px, як у DealSpeed. SCSS не змінювався.
- **AC7** — `fa-gamepad` прибрано, замість нього `app-icon closer-academy`. `IconComponent` додано в `imports` standalone-компонента `UsersEditComponent`, тому помилки NG8113 не буде. `.inline-block` — наявна утиліта (`src/styles.scss:1923`), а не Tailwind.
- `UserNameModule` — `IsGameModeSubscriberPipe` (standalone, без `standalone: true`, без нового NgModule) та `IconComponent` додано в `imports`. `exports` не змінювався.
- Іконка використовує `fill="currentColor"`, тож колір `.premium-label` застосовується. Символ `closer-academy` є в `menu-icons.svg`, і його вже вживають в інших місцях Game Mode.
- Немає нових запитів, підписок RxJS, `innerHTML` чи небезпечних URL. Є `data-testid="user-name-game-mode"` у kebab-форматі.
- Гейт `check.md`, round 1: tsc, lint, тести й build пройшли (PASS).
## round 2 · tree 21dd660fe3b1c2c8c287b7a21a6ee26d27fd672d · fix delta

## Review: ISTL-7854 — раунд правок (іконка Game Mode біля імені: лінія й колір)

Що зробили: іконка Game Mode біля імені тепер червона і стоїть на одній лінії з короною та Coupon Club. Модалку Edit user не чіпали. Блокерів немає.

### Скріни
- **Як було (від людини):** `/home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7854/screens/ctx-1.png` — іконка вища за корону й Coupon Club і золота.
- **Як стало (скрін implement):** `/home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7854/screens/impl/tc1.png` — рядок у таблиці Users: «test test», корона, Coupon Club і червона іконка Game Mode на одній лінії.
- **Збільшений фрагмент того самого скріна:** `/tmp/claude-1000/-home-ilya-WebstormProjects-ispeedtolead/01eefd7b-7eca-42a7-89bf-131157d21d0c/scratchpad/zoom.png`
- **Модалка Edit user (з раунду 1, у цьому раунді не змінювалась):** `/home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7854/screens/r1/tc8.png`

Нового скріна модалки після цього раунду немає. Її файлів у дельті нема, тому знімок з раунду 1 досі актуальний.

### Fix-round check
В останньому `## round` у fix-list.md пунктів немає, там лише заголовок `## plan`. Тому перевіряв за обов'язковими словами людини від 12.11:
- **Людина: іконка підскочила вгору** — fixed. Виміряв по пікселях скріна implement:

  | Іконка | Рядки, px | Центр, px |
  |---|---|---|
  | корона | 33–44 | 38.5 |
  | Coupon Club | 34–42 | 38 |
  | Game Mode | 33–44 | 38.5 |

  Причина була така: `app-icon` — inline-елемент, а svg всередині — блоковий, тож низ гліфа сідав на базову лінію тексту. Тепер іконка `inline-block` з `vertical-align: -3px`.
- **Людина: червона, як ім'я** — fixed. Колір береться з `.game-mode-label { color: var(--color-accent) }`, а символ `closer-academy` у `menu-icons.svg` малюється через `fill="currentColor"`. На скріні іконка червона.
- **Людина: у модалці Edit user не чіпати** — fixed. Файлів `users-edit.component.*` у дельті немає. У модалці лишився `span.inline-block.premium-label` (золотий). Новий клас `.game-mode-label` оголошено в стилях компонента user-name, і за межі компонента він не виходить.

### Blocking
Немає.

### Notes (not blocking)
- `src/app/shared/components/user-name/user-name.component.scss:34` — у спрайті 3 з 5 контурів іконки мають `fill-opacity="0.4"`. Тому частина гліфа блідо-червона, а не такого насиченого червоного, як ім'я (це видно на збільшеному фрагменті). Так само іконка виглядає в сайдбарі. Implement це зазначив і спрайт не чіпав. Чи це «червона, як ім'я» — вирішувати людині.
- `src/app/shared/components/user-name/user-name.component.html:53` — іконка Game Mode більше не має класу `premium-label`. У `styles.scss:1906` цей клас задає лише колір, тому разом із ним нічого не загубилось: відступи дає `.user-label`, і він лишився.
- Дельта `a39243b..21dd660` також містить rebase на свіжий origin/main (59 комітів main, близько 377 файлів). Перевірив `git diff origin/main...HEAD --stat`: коміт тікета зачіпає ті самі 6 файлів, що й у раунді 1. Правки цього раунду поки не закомічені, у робочій копії змінено 2 файли user-name. Main між раундами змінив і `icon.component.ts` (`ICONS_TS 20261105 → 20261109`, це лише скидання кешу спрайта) — на іконку тікета не впливає.
- Скрін «після» зробив implement. Сам я браузер не запускав, тому лінію й колір перевіряв за його скріном і за кодом.

### Verified OK
- Правило `.game-mode-label app-icon` у стилях компонента спрацьовує: хост `app-icon` отримує атрибут області стилів user-name.
- Іконки корони, Coupon Club, DealSpeed та Elite не змінені.
- Спек не перевіряє клас `premium-label` на іконці Game Mode, тож заміна класу тести не ламає.
- Умови показу (тільки для адміна, `isGameModeSubscriber`), тултіп «Game Mode subscriber» і `data-testid` не змінені.
- `user-name` спільний для Users, Transactions і Premium details orders, і `vertical-align` діє в тому самому inline-рядку імені на всіх цих сторінках.
