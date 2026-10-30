# ISTL-7858 · План ручної перевірки

Тікет: [AutoMatch] Показати кастомну ціну ліда від адміна в сетапі та заблокувати поле Lead price
Сервер: http://localhost:4206 · джерело: verify.md, раунд 1 (2026-10-28 14:35) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 Priority next to the locked price · Браузер, Low поруч із заблокованими $100
- Роль: не названа у verify
- Сторінки: http://localhost:4206/mat-tooltip
- Що перевірено: крок 03 — поле ціни заблоковане зі значенням 100(disabled), `[role=status]` з aria-label «Priority level: low» видимий, текст «Priority / Low»; `i, app-icon, [aria-describedby]` усередині app-auto-match-subscription-priority = 0; після hover кожного з 7 нащадків + самого status `getByRole('tooltip')` = 0 і `[role=tooltip]/mat-tooltip` = 0.

## Без сторінки (код, скрипти, збірка)

- 🟢 Priority next to the locked price · Браузер, звичайний користувач без іконки «?» біля Priority — програма 6adb21dabaed561f842bc4be без custom price (use_custom_price=false, ціна 55 редагована), крок 03: заголовок «Lead price (min. $55)», `[role=status]` «Priority level: low» видимий; `i, app-icon, [aria-describedby…
