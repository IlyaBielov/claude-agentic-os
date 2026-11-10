# ISTL-7895 · План ручної перевірки

Тікет: Warm transfer v1: AI-дзвінок продавцю після продажу AutoMatch і з'єднання з покупцем
Сервер: http://localhost:4201 · джерело: verify.md, раунд 4 (2026-11-01 09:55) · вердикт: PARTIAL

## Сторінки для перевірки

### 1. 🟢 Buyer sees a read-only warm transfer block · Блок у коробці картки, як сусідні ряди
- Роль: wholesaler
- Сторінки: http://localhost:4201/user/auto-connect-preferences: · http://localhost:4201/auto-match
- Що перевірено: ilya-wholesaler@ на /auto-match, картка AutoMatch #8. Рядок годин «Calling hours: 9:00 AM – 6:00 PM Eastern Time, Mon–Fri (your AutoConnect hours); the seller's state rules also apply.» — висота 16.89px = «Receiving phone» (16.89px), margin-bottom 6px однаковий, шрифт 13px. 1280: scrollWidth 1275 ≤ clientWidth 1280, блок не виходить за контейнер (overflowR 0). 390: рядок годин переноситься на 3 р…

### 2. 🟤 Receiving phone prefills once from the owner's profile · Адмін-власник бачить префіл уже на dev
- Роль: admin
- Сторінки: http://localhost:4201/auto-match/69f9f8da8f329b3bc8327692
- Що перевірено (перевірено в раунді 3): власна програма #4 (/auto-match/69f9f8da8f329b3bc8327692) — після тогла WT поле порожнє (value "", placeholder +18135550142), що очікувано для невалідного +11234567345; чужа програма (діалог Settings першої картки) — поле порожнє. Блоку «User: … (locked)» у діалозі чужої програми не видно (user-рядок не знайдено) — це лишилось непідтвердженим; префіл валідним номером без мока не показати.

## Без сторінки (код, скрипти, збірка)

- 🟡 Receiving phone prefills once from the owner's profile · Профільний телефон підставляється і редагується — yet tested
- 🟡 Warm transfer needs a valid US phone when enabled · Вимкнення з новим номером зберігає його — yet tested
- 🟡 Buyer sees a read-only warm transfer block · Власні години AutoConnect на картці покупця — yet tested
- 🟡 Buyer sees a read-only warm transfer block · Один запит годин за сторінку; адмін на списку без рядка годин — yet tested
- 🟡 Admin program form controls warm transfer · Годин власника в адмін-діалозі нема, доки BE не віддає їх — yet tested
- 🟡 Admin program form controls warm transfer · Ціна й умови видно до збереження, решта за іконкою — yet tested
- 🟡 Buyer sees a read-only warm transfer block · Попередження про запис дзвінків у панелі умов — yet tested
- 🟢 Admin program form controls warm transfer · Відмова warm transfer не чіпає решту полів — PASS (e2e: UI-AUTOMATCH-UPDATE-20, зелений у цьому прогоні; крок відмови винесено з 18 в окремий тест) (перевірено в раунді 3)
- 🟢 Admin program form controls warm transfer · Мережевий збій warm transfer нічого не записує — PASS (e2e: UI-AUTOMATCH-UPDATE-21, зелений у цьому прогоні; крок збою винесено з 18 в окремий тест) (перевірено в раунді 3)
