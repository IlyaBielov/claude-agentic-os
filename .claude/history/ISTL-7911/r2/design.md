# ISTL-7911 — дизайн (pen.dev checkout.pen), токени з HTML-експорту

Джерело: 3 скріншоти + 4 HTML-експорти фреймів від Іллі, 2026-10-27 (A desktop 1440, A mobile 390,
B desktop 1440, B mobile 390).
Звірено 2026-10-27 з `/home/ilya/Documents/pen/checkout/checkout.pen` через pencil MCP (вузли S0Uc0W · kken8 · xoeBE · S5Cdq): тексти, кольори, відступи й розміри збігаються 1:1. Решта файлу (Step 2 A/B/C, E1–E4, Confirmation) — скоуп ISTL-7853. Тут — усе, що в них значуще; SVG-шляхи (лого, lucide-іконки) опущено:
іконки — lucide `check` `x` `arrow-left` `wallet` `credit-card` `ticket-percent` `chevron-right`, у коді
брати з нашого спрайта. Числа в макеті ($300, +$58, $358, $176, $234, $325, $91, $10) — приклади.

## Розбіжності макета з AC (AC має пріоритет)
- A: на макеті Unlimited уже ВИБРАНИЙ (summary «Unlimited hold +$58», Total $358) — AC 9: нічого не преселектовано; макет = стан після вибору.
- B desktop: «← Go back» — AC 17: «Cancel order».
- B: блок «Your balance covers this order» (Account balance / Card ending in 7614 backup, «YOU'LL PAY WITH», «Balance after this order») — AC 18: окремий дизайн, лишається поточний платіжний компонент.
- Mobile A: у картці немає кнопок — CTA «Continue to payment» у липкому низу, «Cancel» — у топбарі.
- Mobile (A і B): блок «Add Coupon Club» під summary — існуючий апсел, не новий.
- Юридичний рядок: A «By continuing, you agree to our Privacy Policy and Refund Policy.» (#525866) · B «…Privacy Policy and Terms of Use.» (#6e7191).

## Загальні токени
- Шрифт Poppins; бейдж «Recommended» — Inter.
- Кольори: фон сторінки `#eaecf1` · картки `#fff` · primary `#cc0000` · текст `#0a0d14` · secondary `#525866` · muted `#868c98` · бордер `#e2e4e9` · текст карток холду `#2a2b36` · зелений check `#1f9d55` · сірий x `#a3a8b3` · selected bg `#fff5f5` · зелений Coupon Club `#02994d`.
- H1 «Checkout»: 32/40 500, ls −0.32px, `#242a38` (mobile 24/30).
- Основна картка: radius 8, padding 24px 32px, gap 24 (mobile 20px 16px, gap 20).
- Кнопки: h 50, radius 8, padding 9px 24px, 14/22 600. Secondary — border 1px `#e2e4e9`, текст `#0a0d14`; primary — bg `#cc0000`, білий. Desktop — `space-between`, gap 24.
- Desktop layout: фрейм 1440, топбар h 72 (padding 10px 40px, border-bottom 1px `#e2e4e9`); контент від left 232; H1 top 104; колонки top 168: main 700 + summary 260, gap 16.
- Mobile layout: 390; топбар h 60, padding 8px 16px; ліворуч «✕ Cancel» (bg `#f6f8fa`, radius 8, h 40, padding 0 14 0 10, іконка 18, 14/20 600), праворуч баланс; контент padding 20px 16px 32px, gap 16; summary — під карткою на всю ширину.

## Variant A — степер і картки холду
- Степер: рядок border-bottom 1px `#e2e4e9`, gap 12. Активний крок: border-bottom 2px `#cc0000`, padding 10px 0, gap 8; кружок 24×24 radius 12 bg `#cc0000`, цифра 12 600 біла; «Lead hold» 16/28 600 `#0a0d14`. Конектор 40×2 (mobile 20×2) `#e2e4e9` radius 1. Наступний: кружок bg `#f1f2f5` border 1px `#e2e4e9`, цифра `#868c98`; «Payment» 16/28 500 `#868c98`. Праворуч «Step 1 of 2» 13px 400 `#868c98` (на mobile нема).
- Заголовок «How long should this lead be yours only?» 20/28 500 `#0a0d14`; підзаголовок «While your hold is active, no other buyer can purchase this lead.» 16/24 400 ls −0.176 `#525866`; gap 4.
- Ряд опцій: desktop row gap 16, кожна flex 1; mobile column gap 16; padding-top 10 (місце під бейдж).
- Картка: bg `#fff`, radius 8, border 1px `#e2e4e9`, padding 20, gap 16. Selected: bg `#fff5f5`, border 1.5px `#cc0000`.
- Хедер картки gap 12: радіо 24×24 border 1.5px `#dfe2e8` (selected — border `#cc0000` + точка 12×12 `#cc0000` по центру) · назва 18/22 500 `#2a2b36` · ціна 18/22 600 `#2a2b36` праворуч.
- Пункти: колонка gap 8; рядок gap 8, іконка 16; текст 14/20 400 `#2a2b36`; негативні пункти (✕) — текст `#868c98`.
  - 1-hour hold · «Free»: ✓ «No one else can buy it for 1 hour» · ✕ «Then other buyers can buy it» · ✕ «Goes back to the marketplace».
  - Unlimited hold · «+$X»: ✓ «Yours only — with no time limit» · ✓ «Removed from the marketplace» · ✓ «Work the lead at your own pace».
- Бейдж «Recommended»: bg `#0d121d`, radius 4, h 20, padding 0 8, Inter 12/12 600 `#fcfcfc`; absolute top −10px, ближче до правого краю картки Unlimited.
- Кнопки desktop: «Cancel order» · «Continue to payment».
- Mobile липкий низ: bg `#fff`, border-top 1px `#e2e4e9`, shadow 0 −4px 16px `#0a0d1414`, padding 12px 16px 24px, gap 10; рядок «Total» 14/20 `#525866` + сума 18/25 600 `#0a0d14`; кнопка на всю ширину h 50.

## Variant B — чекбокс «Add unlimited hold»
- Блок: bg `#f7f8fa`, radius 8, border 1px `#e2e4e9`, padding 16, row gap 12.
- Чекбокс 20×20 radius 4 bg `#cc0000`, біла галочка 14 (unchecked — як Coupon Club: bg `#fff`, border 1.5px `#cdd0d5`).
- Текст: «Add unlimited hold» 16/19 500 `#2a2b36`; бейдж «Recommended» — desktop в одному рядку після назви (gap 8), mobile — НАД назвою; ціна «+$X» 16/19 600 праворуч (mobile — у рядку з назвою).
- Опис 14/20 400 `#525866`: desktop «No one else can ever buy this lead. Without it, you get a free 1-hour hold — after that, other buyers can buy it too.»; mobile «…free 1-hour hold — then other buyers can buy it.» (AC 14 = desktop-текст).
- Кнопки desktop: secondary (на макеті «Go back» з arrow-left 18 → за AC «Cancel order») · primary з іконкою wallet 18 «Pay $N …». Mobile — липкий низ з Total і «Pay $N …».

## Order summary (обидва варіанти)
- Колонка 260, bg `#fff`, radius 8, padding 24px 16px. «Order summary» 20/28 500.
- Роздільники: лінія 2px `#e2e4e9`, round cap, padding 16px 0.
- Лід: «Exclusive Lead» 11/14 500 `#525866`; місто 14/20 500 ls −0.084 `#0a0d14`; ціна 14/20 600 праворуч. Рядок «Unlimited hold» 14/20 400 + «+$X» 14/20 600 — gap 12 між рядками.
- Купон: «Have a coupon?» 14 500; поле + «Apply» (border 1px `#cc0000`, текст `#cc0000` 14 600). A: поле h 50 radius 8 border `#e0e1eb`, placeholder `#a0a3bd`, label `#344054`; B: h 40 radius 6 border `#e2e4e9`, placeholder `#868c98`.
- «Total» 18/24 500 ls −0.27.

## Coupon Club (mobile, обидва варіанти)
bg `#fff`, radius 8, padding 14, gap 10 · чекбокс 20 radius 5 border 1.5px `#cdd0d5` · «Add Coupon Club» 14/20 600 · «7 days free, then $199/mo» 12/17 600 `#02994d` · «Cancel anytime.» 12/17 `#525866` · плашка bg `#02994d0f` radius 6 padding 8px 10px: іконка 20 bg `#02994d` radius 5 ticket-percent, «You save on this lead» 13/18 600 `#02994d`, сума 16/19 700 · «See what's included ›» 12/17 600.
