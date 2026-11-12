# ISTL-7918 — дизайн, раунд 4 (кнопка чату на телефоні)

## leads-phone-chat · /leads · wholesaler · 2026-11-12
target: мокапа на розташування кнопки чату нема; вказівка Ilya (handoff 11.11): на телефоні кнопка чату перекриває інфо-іконку картки ліда над пагінацією — опустити її нижче. Специфікація пагінації pen.dev без змін — `history/ISTL-7918/r2/design.md`
before: пропущено — worktree вже несе код тікета (PR #980 і #1009 у dev); «before» зміненого коду не є «before»; знімків і manifest нема
components: `.intercom-lightweight-app-launcher` (+ `.intercom-namespace .intercom-app > [class*='intercom-with-namespace']`) — `src/styles.scss` ~4087–4145: до 767px `bottom: 75px`; коли смуга виїхала на місце меню (`body.bars-hidden:has(istl-pagination.pagination--sticky)`) — `bottom: 129px` (додано комітами 034f3eee7 / 60cd66875 цього тікета) · reused: `istl-pagination` (`src/app/shared/ui/pagination/`), картка ліда на /leads з інфо-іконкою, `.post-controls` на адмін-сторінках (піднімається тим самим правилом)
not in the mockup: на скільки нижче (над смугою впритул чи поруч зі смугою), чи те саме для `.post-controls`, стан з видимим нижнім меню → питання для плану
conflicts: —
