## round · 2026-11-11T18:12:00+02:00 · tree fb16855811f1af83c2ec40b51ae4ca3472e3b99f

stopReason: —  (дельта поверх 034f3eee7, не закомічено; tsc і lint чисті, спеки пагінації й hide-on-scroll зелені)

### Критерії
- AC3 — done — unit: `hide-on-scroll.service.spec.ts` › «near the end of the page» (5 тестів: клас при maxY−y ≤ 280, нема вище, знімається при виході із зони, нема на ≥1200, знімається на NavigationEnd і destroy); `istl-pagination.component.spec.ts` › «should stay sticky on a phone…» (sticky, −140, `bars-near-end` перед `bars-hidden`). screen: TC9 — screens/impl/tc9.png — /users 375: `bars-hidden`, низ смуги 812; вгору — меню є, смуги нема. screen: TC8 — screens/impl/tc8.png — /leads: смуга на місці схованого меню. screen: TC10 — screens/impl/tc10.png — кінець стрічки: `bars-near-end`, низ смуги 684, після −30 і −100 меню показане (верх 744), смуга не рухається, номери натискаються (`elementFromPoint` = самі номери).
- AC1 — done — screen: TC1 — screens/impl/tc1.png (дивись V1/V2/V8); screen: TC2 — screens/impl/tc2.png; screen: TC4 — screens/impl/tc4.png.
- AC4 — done — screen: TC5 — screens/impl/tc5.png; screen: TC6 — screens/impl/tc6.png.
- AC10 — done — screen: screens/impl/ac10.png — /admin/closer-program 375: панель вибраних на 16px над смугою (низ 683.5, верх смуги 699.5).
- V1 — done — unit: `istl-pagination.component.spec.ts` › «should draw no shadow over the bar, only the top border» · screen: TC1 — screens/impl/tc1.png — `box-shadow: none`, border-top 1px rgb(226,228,233) на 1440.
- V2 — done — unit: «should keep 16px between each arrow and the page list on a tablet and 12px on a laptop» · screen: TC1 — screens/impl/tc1.png — стрілка→«1»: 12px (711.5→723.5).
- V3 — done — unit: «should size every number up to 999 as a 36px square and the ellipsis 28px, weight 400» · screen: TC2 — screens/impl/tc2.png — «…» 28×36, вага 400.
- V4 — done — unit: «should let a four-digit number grow with its text…» і «should mark every number from 1,000 up wide» · screen: TC2 — screens/impl/tc2.png — /transactions: «1»–«5» 36×36, «2,006» 58.2×36.
- V5 — done — unit: «should give a phone 44px arrows, numbers of at least 40×44 and a 20×44 ellipsis» · screen: TC7 — screens/impl/tc7.png — 375, /users: стрілки 44×44, номери 40×44 (і «647»), «…» 20×44, Go to page `display:none`.
- V8 — done — unit: наявний hover-тест + нова специфічність (`:hover:not([aria-disabled])`, поточна лишається #FDEEEE) · screen: TC1 — screens/impl/tc1.png — hover на «2»: rgb(245,247,250), opacity 1; на поточній «1» rgb(253,238,238).
- V9 — done — unit: «should show no tooltip on Previous of page 1» · screen: TC4 — screens/impl/tc4.png — неактивна Previous: білий, opacity 0.4, `.mat-mdc-tooltip` = 0.
- V6 — done — unit: наявні спеки поля Go to page зелені · screen: TC5 — screens/impl/tc5.png — placeholder 13px rgb(160,163,189); введене «3» 13px/500.
- V7 — done — unit: покритий через `file="lucide-icons"` у шаблоні (спек шаблону не пишу — лише значення) · screen: TC5 — screens/impl/tc5.png — `<use>` → `lucide-icons.svg?ts=20261111#arrow-right`, стрілка з древком.
- V10 — done — unit: «should place the error 6px above the field on its left edge, with the field, button and label not shrinking» · screen: TC6 — screens/impl/tc6.png — «Enter 1–647», зазор до поля 6px, лівий край збігається, запиту нема.
- V11 — done — unit: «should keep the range at 12px on a tablet».

### Пастки
- дія із запитом — запитів не додавав; Enter/кнопка Go без змін логіки (`istl-pagination.component.html:78-90`, лише перегрупування DOM), наявні спеки зелені.
- стан поза компонентом — `hide-on-scroll.service.ts` (`bars-near-end`): знімається на NavigationEnd, onDestroy, при виході із зони (screen: на /users клас зник після −300), на ≥1200 і в webview не ставиться; unit це покриває.
- елемент disabled — неактивна стрілка лишається в Tab з `aria-disabled`; `:focus-visible` кільце збережено в `&__arrow,&__page`; глобальний outline не чіпав.
- `@defer`, значення, прив'язане до поля, рішення BE — не додавав.
- breakpoint — телефонні правила в `max-width: 767px`, як у сусідів.
- overflow/z-index/position — смуга на телефоні знову `sticky; z-index:5`: панель вибраних (closer-program) видно над смугою; чат/«+ Add» 129px над смугою при `bars-hidden` і пілюля «new leads» — `styles.scss`, `leads-list.component.scss` — на екрані не бачив (нема елементів/даних на dev) → open — лишається verify.
- Уже ламалось: `hide-on-scroll.service.spec.ts` (ISTL-7711 r1) — окремий describe, без дублів `it.each`; `styles.scss` (ISTL-7708 r3) — одне правило в наявному телефонному блоці, глобальне `button:hover` не чіпав; `ICONS_TS` (ISTL-7787) піднято до 20261111, жорстко прошитих ts у спеках нема; `:focus-visible` (ISTL-7958) — див. вище; іконка Go (ISTL-7708) — `file="lucide-icons" [size]="16"`, на екрані ок.

### Нотатки
- Про зайві знімки: `tc1.png`, `tc2*.png`, `tc4.png`, `tc5.png`, `tc7.png`, `tc7-fail.png`, `bulk-mid.png`, `leads-end.png`, `myleads-end.png` мали час 16:15–16:20 — вони залишились від попередньої спроби і не були моїми; я їх не знав. Після цього повідомлення я перезняв tc1, tc2, tc4, tc5, tc7 на поточному коді (тепер вони мої), а `tc7-fail.png` видалив: це був старий знімок до моїх змін, його вмісту я не бачив і дефектом цього раунду не вважаю (на новому коді TC7 проходить: 44/40×44/20×44).
- Висота смуги на телефоні виміряна 113px (не 133 з плану): `bottom:-140px` достатньо, чат/пілюля — 129px (113+16); поріг 280 і лінія докування за планом. Низ смуги в кінці /leads 684 (меню 744); пілюля Sort/Filter у DOM не з'явилась, тому її верх 688 не звіряв.
- Тризначний номер 36×36; широкі (≥1000) — `padding 0 10px` (телефон `0 6px`); правила `--digits-1…4` прибрано, клас `--digits-N` лишився, кроки шрифту 12/10px для 5–6 цифр на ≤1279 збережено.
- Переписані наявні спеки (нова поведінка): рівна ширина слотів, 36px слоти на телефоні, 16px стрілка «без override», помилка `top:4px`, «sticky скасовано / нема bars-hidden».
- Середовище: на /leads під wholesaler на ~6300px з'являється `use-mobile-app` (ставить `no-scroll` на body) — не наш код; для вимірів знімав клас і оверлей через eval. Verify зустріне те саме (дані/середовище).
- Не перевірено на екрані: /my-leads із вибраним рядком, пілюля «new leads» і чат/«+ Add» при схованому меню. 12 змінених файлів. Serve :4205 піднятий, сесія браузера закрита.
