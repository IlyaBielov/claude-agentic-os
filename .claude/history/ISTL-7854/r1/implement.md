## round · 2026-11-12T09:03:28Z · tree 21dd660fe
### Критерії
- AC1 — done — screen: TC1 — screens/impl/tc1.png — у рядку Users іконка Game Mode червона (rgb 204,0,0 = --color-accent), центр гліфа 566 px — як у корони й Coupon Club (було 563.5, на 3 px вище); тултіп і умови показу без змін
- AC2 — done — unit: `src/app/shared/components/user-name/user-name.component.spec.ts` › тултіп «Game Mode subscriber» (не мінявся)
- AC3 — done — unit: `src/app/shared/components/user-name/user-name.component.spec.ts` › без іконки для порожнього чи минулого game_mode_end (не мінявся)
- AC4 — done — unit: `src/app/shared/components/user-name/user-name.component.spec.ts` › 6 тестів спільного компонента (той самий user-name у Orders / Transactions)
- AC5 — done — unit: `src/app/shared/components/user-name/user-name.component.spec.ts` › не-адмін іконки не бачить (умова admin не мінялась)
- AC6 — done — screen: TC1 — screens/impl/tc1.png — Premium, Coupon Club і Game Mode в одному рядку, на одній лінії
- AC7 — done — unit: `src/app/shared/components/user-name/user-name.component.spec.ts` › модалку Edit user цей раунд не чіпав (людина: «у модалці не чіпати»), її рендер без змін
### Пастки
- спільний компонент у кількох таблицях — `user-name.component.scss` — новий клас game-mode-label лише на іконці Game Mode, premium-label / інші значки не змінені (виміряно: корона й CC 560–572 px як і раніше)
### Нотатки
- Правка за словами людини (12.11): іконка підскочила вгору і має бути червоною. Причина стрибка: app-icon — inline-хост із block-svg, низ гліфа сідав на базову лінію; тепер inline-block з vertical-align -3px.
- Іконка двотонна (у спрайті 3 з 5 контурів мають fill-opacity 0.4), тож червоний частково блідий — так само, як у сайдбарі; спрайт не міняв.
- Гілку повторно перенесено на origin/main (+2 коміти, файлів тікета не чіпають) — продовження рішення людини 12.11.
- файли: 2 (user-name.component.html, user-name.component.scss)
