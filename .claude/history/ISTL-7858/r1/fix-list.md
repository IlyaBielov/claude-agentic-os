## round 1 — from check · 2026-10-23T11:49:15+03:00
- AC1 · 🔴 red: `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.spec.ts:140` — unspecced: «Підпис і підказка для кастомної ціни» шукає /min\. \$/ на всьому кроці й ловить заголовок «Monthly budget (min. $…)», який план лишає без змін — звузити запит до `automatch-lead-price-title`
- AC1 · 🔴 `auto-match-subscription-price-budget.component.spec.ts` — «Після збереження бюджету…», «Крок передає кастомну ціну в пріоритет», «Змінена адміном…» отримують «Priority level: none» замість «low»: чекають на код AC2 (`auto-match-subscription-priority.component.ts`, locked нижче мінімуму → Low)
closed: implement done 2026-10-23T11:56:39+03:00

## round 2 — from review · 2026-10-23T12:14:17+03:00
- AC1 · 🔴 FAILED «Locked lead price for a custom-price program · Браузер, заблоковане поле для програми з кастомною ціною» — у полі немає видимого замка: `<i class="fas fa-lock">` (`auto-match-subscription-input.component.html:21`) порожній, бо self-hosted subset `src/assets/fontawesome/webfonts/fa-solid-900.woff2` не має гліфа \f023; очікується сірий замок праворуч у полі (мокап 34242) — fix: замінити на `<app-icon file="lucide-icons" name="lock" …>` (як `fortune-wheel-lock.component.html:2`), зберегти клас `ams-input__lock` / aria-hidden і колір через токен `var(--text-soft-400)` замість hex #868c98
  - repro: `playwright-cli -s=ISTL-7858 goto <url>/auto-match/<id>?step=budget&edit=true` на програмі з `use_custom_price: true, custom_price: 100` → скрін поля Lead price: у DOM `.ams-input__lock` є, на екрані праворуч у полі порожньо
  - expect: сірий замок праворуч у полі, як на мокапі
  - touched: `src/app/pages/auto-match-subscription/components/auto-match-subscription-input/auto-match-subscription-input.component.html` · `src/app/pages/auto-match-subscription/components/auto-match-subscription-input/auto-match-subscription-input.component.ts` · `src/app/pages/auto-match-subscription/components/auto-match-subscription-input/auto-match-subscription-input.component.scss`
  - red-spec: заблоковане поле рендерить замок як SVG-іконку спрайта (`app-icon` з `name="lock"`), а не шрифтовий гліф `fa-lock`
- AC1 · 🔴 FAILED «Locked lead price for a custom-price program · Вигляд за мокапом» — та сама причина: замка не видно; решта збігається з мокапом — fix: той самий, що вище
  - repro: як у пункті вище; expect: видимий замок
  - touched: `src/app/pages/auto-match-subscription/components/auto-match-subscription-input/auto-match-subscription-input.component.html` · `src/app/pages/auto-match-subscription/components/auto-match-subscription-input/auto-match-subscription-input.component.ts` · `src/app/pages/auto-match-subscription/components/auto-match-subscription-input/auto-match-subscription-input.component.scss`
closed: implement done 2026-10-23T12:21:37+03:00
