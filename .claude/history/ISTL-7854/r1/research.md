---
ticket: ISTL-7854
generated: 2026-11-12T08:58:42+00:00
source: research-write.sh
schema: 2
---
<!-- One file per ticket's Research. Write ONLY through research-write.sh. -->

## section: digest
_updated: 2026-11-10T08:35:48+00:00_

ISTL-7854 · Task · Ready for FE · Sergey Maystrenko → Ilya Bielov
parse: FULL (first parse)
title: Показати іконку підписки Game Mode біля імені користувача для адмінів
body: Додати іконку Game Mode до спільного компонента імені користувача (лише для адмінів) і замінити порожній fa-gamepad у модалці «Edit user» тією ж app-icon.
   - Статус: Ready for FE, гілки/PR/коментарів немає · передісторія: ISTL-7641 (2cfd5656f) додав рядок Game Mode з fa-gamepad, якого немає в підмножині FontAwesome з ISTL-7127 (4bbd4e9799) · ISTL-7708 (прибирає FontAwesome) блокується цим тікетом за лінком, але вже Ready for Deploy on STG.
   - Критерії приймання: 1) У списку Users користувач із game_mode_end у майбутньому має іконку Game Mode поруч з іншими · 2) Тултіп при наведенні: «Game Mode subscriber» · 3) Порожній або минулий game_mode_end — іконки немає · 4) Іконка є в усіх адмін-таблицях зі спільним компонентом (Users, Orders, Transactions) · 5) Не-адміни іконку не бачать · 6) Кілька підписок (Premium + Coupon Club + Game Mode) показуються в одному рядку без поломки верстки · 7) У модалці «Edit user» рядок Game Mode показує ту саму іконку, що й Premium/Coupon Club/DealSpeed.
   - Рішення: Trial-користувачі мають ту саму іконку, окремого значка немає · FE only, BE не чіпаємо, фільтр Game Mode не додаємо · pipe `isGameModeSubscriber` у стилі isCouponClub/isDealspeedSubscriber, може використати `hasGameModeAccess()` · fa-gamepad не повертати в підмножину FontAwesome.
context: none
🔴 signals: —
❓ uncertainties: 3
   1. Яка саме іконка — дизайнер ще не підтвердив, мокапа немає (default: closer-academy як у сайдбарі, позначити тимчасовою).
   2. Чи актуальний конфлікт з ISTL-7708, який уже на STG і міг змінити шаблони та спрайт (default: звірити свіжий main перед планом).
   3. Порівняння game_mode_end із поточним часом — часовий пояс не описаний (default: логіка hasGameModeAccess()).
design: мокапа немає, 1 скріншот з опису (див. підписи звіту)
PR: none — not started
completeness: all green
gate: NEEDED (3 відкриті невизначеності)
artifacts: work/ISTL-7854/{ticket.md, research.md, attachments/INDEX.md}

## section: user-context
_updated: 2026-11-12T08:58:42+00:00_

- 2026-11-12T08:48:33Z · /dev-research: Скріни до і після змін

- 2026-11-12T08:56:45Z · Ilya: «Іконка у вверх підскочила» — .claude/work/ISTL-7854/screens/ctx-1.png: рядок Users, іконка Game Mode (третя) стоїть вище за корону й Coupon Club

- 2026-11-12T08:58:03Z · Ilya: «І зроби її червоною» — іконка Game Mode біля імені має бути червоною

- 2026-11-12T08:58:42Z · /dev-implement: іконка Game Mode біля імені — вирівняти по лінії з короною й Coupon Club (зараз на 4 px вище, ctx-1.png) і зробити червоною, як ім'я (var(--color-accent)); модалку Edit user не чіпати

## section: analysis
_updated: 2026-11-12T08:48:51+00:00_

### 3.1 Критичні сигнали
Немає: коментарів нема, Slack-згадок нема, слів-сигналів у тілі тікета нема.
### 3.2 Конфлікти скоупу
Скоуп внутрішньо узгоджений (FE only, BE та окремий trial-значок — поза скоупом). Є ризик перетину з ISTL-7708: у тікеті він «FE In progress», а в Jira вже «Ready for Deploy on STG» і лінк «блокує». 7708 прибирає FontAwesome та переносить іконки в єдиний спрайт, тож розмітка `user-name.component.html` і `users-edit.component.html` могла вже змінитися. Тікет сам позначає це як «(assumed, branch does not touch these files yet)». Перед планом треба звірити актуальний main.
### 3.3 Декларація невизначеностей
❓ Яку саме іконку брати — «The designer confirms the final icon», мокапа і Figma-лінка немає, а єдине вкладення — скриншот з опису. Recommendation: взяти `closer-academy` (як у сайдбарі) і позначити як тимчасову до підтвердження дизайнера.
❓ Чи актуальний опис конфлікту з ISTL-7708, якщо той уже на STG і міг прибрати FontAwesome та змінити назви спрайтів. Recommendation: у плані перечитати розмітку обох шаблонів у свіжому main і перевірити, що `file`/`name` для app-icon існують у новому спрайті.
❓ Нюанс критерію 3 — «game_mode_end is empty or in the past»: порівняння з поточним часом і часовий пояс не описані. Recommendation: повторити логіку `hasGameModeAccess()` з `core/interfaces/user.model.ts` без власної.
### 3.4 Де живе контент
Увесь зміст — в `## Description` (Context, Scope, Technical notes, 7 критеріїв приймання). Кастомні поля порожні шаблони. Скриншот Description #1 — на розгляд jira-captions.
### 3.5 Передісторія
ISTL-7641 (2cfd5656f, 21.09) додав рядок Game Mode з `fas fa-gamepad`, якого немає в підмножині FontAwesome. ISTL-7127 (4bbd4e9799, 29.06) зібрав самохостинговану підмножину. ISTL-7708 прибирає FontAwesome.

### 🆕 Context judgment 2026-11-12T08:48:33Z
Нотатка: «Скріни до і після змін». Висновок: це вказівка для кроків verify/review (знімки UI до змін і після них), а не для читання тікета. Зміст тікета вона не міняє, нових невизначеностей немає. Єдиний скрін «до» у тікеті (`34226_image-20261021-081255.png`) не показує рядка Game Mode у модалці «Edit user», тож еталоном «до» не є. Для критеріїв 1, 4 і 7 «до» треба знімати з main (Users, Orders, Transactions, модалка), «після» — з гілки. Скріни: `work/ISTL-7854/screens/r1`. Цей шар read-only і скрінів не знімає, це робить основний цикл.

## section: slack-sweep
_updated: 2026-11-12T08:48:54+00:00_

searched: 2026-11-12
queries: "ISTL-7854" · "game mode subscription icon"
results: 5 (1 за ключем, 0 за назвою)
threads: 0
### Згадки (нові → старі)
- 2026-10-26 · DM: Ilya Bielov з Yevhenii Lohinov · **Ilya Bielov**: задача чекає релізу рефакторингу (ISTL-7708): «Але треба ждать релізу рефакторингу»
### Деплої (#alerts-product-dev)
- 2026-11-03 · #istl-deploy · залежність ISTL-7708: пошук за ключем дав 8 постів деплоїв (останній 2026-11-03 14:21 IST, поряд dev-v1891/v1892 frontend і prod v18.26.1); текст постів недоступний, версію з ISTL-7708 не підтверджено

## section: summary
_updated: 2026-11-10T08:35:48+00:00_

→ Невеликий FE-таск: pipe `isGameModeSubscriber` + app-icon у user-name і users-edit; головний ризик — ISTL-7708 уже на STG і міг змінити ці шаблони.

Іконка не затверджена дизайнером, мокапа немає; коментарів немає.

## section: description
_updated: 2026-11-10T08:35:48+00:00_

→ Опис повний і конкретний (скоуп, out of scope, 7 AC, файли), але статус ISTL-7708 («In progress») застарів — зараз «Ready for Deploy on STG».

## section: attachments
_updated: 2026-11-10T08:35:39+00:00_

→ Єдиний шот обрізаний і не показує рядка Game Mode з порожнім місцем замість іконки; проблему з нього не відтворити.

▲ Шот №1 обрізаний справа (дата «03.11.2…») і не містить рядка Game Mode, про який йдеться в описі; потрібен повний скрін або еталон іконки.

## section: related
_updated: 2026-11-10T08:35:34+00:00_

→ Один зв'язаний тікет, ISTL-7708, ризик лише зіткнення розмітки й спрайта; блокерів і перекриття AC немає.

ISTL-7127 і ISTL-7641 лише згадані в описі як провенанс (чому fa-gamepad порожній), не формальні лінки; їх не читали.

## section: related:ISTL-7708
_updated: 2026-11-10T08:35:34+00:00_

→ ISTL-7708 (Ready for Deploy on STG) мігрує всі іконки в один спрайт; нова іконка Game Mode має бути app-icon, інакше буде конфлікт у тій самій розмітці.

Збіг файлів: user-name.component.html та users-edit.component.html. 7708 прибирає FontAwesome, тож fa-gamepad у users-edit не повертати в subset.
7708 майже в STG: перед роботою перевірити, чи name іконки (closer-academy або інша) є в новому єдиному icons.svg, а file= більше не використовується (AC1 7708).

## section: overall
_updated: 2026-11-12T08:50:08+00:00_

→ Код готовий і закомічений, рев'ю пройшло; нове — main пішов уперед без конфліктів, людина просить скріни до і після.

- Повернення до вже зробленого тікета: eeabcbc01 закомічений, не запушений; рев'ю пройшло 10.11. Тікет у Jira не змінився.
- Відкриті питання тікета (іконка, порядок з ISTL-7708, час game_mode_end) вирішені на гейті дослідження 10.11 — closer-academy, робимо зараз, логіка hasGameModeAccess().
- origin/main пішов на 57 комітів, файлів тікета не чіпав, ISTL-7708 у main досі нема; rebase пройде без конфліктів — потрібна згода людини.
- Конфлікт з dev той самий (users-edit.component.html, спрайт ISTL-7708) — вирішується в мерж-коміті dev.
- Slack: нового нема, лише DM 26.10 з Yevhenii Lohinov про реліз ISTL-7708.
- Людина 12.11 попросила скріни до і після змін — «до» знімаю на сервері тікета з тимчасово відкоченими змінами.
