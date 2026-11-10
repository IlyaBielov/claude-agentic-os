# ISTL-7918 — дизайн pen.dev проти реалізації

Джерело: `/home/ilya/Documents/pen/pagination/pagination.pen` · `i375jR` «Pagination — Dev Handoff» (специфікація) ·
`K2KGZ` «Pagination» у `o0ET0` «Referral program — Screen view (sticky pagination)» (панель у стрічці).
Картинки: `design/i375jR.png`, `design/K2KGZ.png`. Звірено 2026-10-29 з
`src/app/shared/ui/pagination/istl-pagination.component.{html,scss}` у worktree.

## Значення з дизайну (desktop)

- Bar: h68 · padding 0 24 · білий · 1px top border #E2E4E9 · flex space-between, три групи: range · pager · controls.
- Range: «Showing **1–24** of 48,102 leads» — 13 / regular #525866; діапазон 13 / 600 #1B2132; gap 4.
- Pager: стрілка ↔ список сторінок 12 · між сторінками 4.
- Prev / Next: 36×36 · radius 8 · білий · 1px #E2E5EA border · lucide chevron 18 · без тексту · tooltip.
- Page: min 36×36 · radius 8 · padding 0 10 · 14 / 500 #1B2132; current #FDEEEE · border #F5B8B8 · #D90000 14 / 600.
- Ellipsis: 28×36 · #A0A3BD · не клікабельний.
- Controls: h32 · radius 8 · labels 13 regular #525866 · group gap 20 · label ↔ field 8 · divider 1×20.
- Per page: label «Per page» + select (padding 0 8 0 12 · value 13 / 500 · chevron-down 16 · menu 96 wide, 4px над, rows 32, radius 6, shadow 0 8 24 #0A0D1414, відкривається вгору). 12 · 24 · 48 · 96, default 24.
- Go to page: label «Go to page» + input 64×32 (padding 0 10, placeholder = поточна сторінка, digits only) + Go button 36×32 з lucide arrow-right 16; Go disabled, поки поле порожнє; focused border #1B2132; out of range → border + повідомлення #D90000 («Enter 1–2,005»), без запиту.
- Tablet 768–1279: без Go to page; Per page лишається («24 / page»).
- Mobile < 768: не sticky; range по центру над pager, 13px; arrows 44×44, pages min 40×44, padding 0 6; max 5 слотів (last ≤ 5 → усі · current ≤ 3 → 1 2 3 … last · current ≥ last−2 → 1 … last−2 last−1 last · інакше 1 … current … last); Per page і Go to page сховані.

## Розбіжності з реалізацією

1. Per page — у дизайні є (12/24/48/96, `?per_page`, пам'ятати для користувача); у реалізації нема, тікет (рядок 93) каже «not now». → спірне, питання людині.
2. Go to page — реалізація: без label, input 96×36 з placeholder «Go to page», кнопка chevron-right 20 у стилі стрілки, ніколи не disabled. Дизайн: label + 64×32 + Go 36×32 arrow-right 16, disabled на порожньому, placeholder = поточна сторінка.
3. Range — реалізація 14px #5a5d72 без виділення; дизайн 13px #525866, діапазон 600 #1B2132.
4. Prev / Next — реалізація без border і фону, іконка 20; дизайн білий, 1px #E2E5EA, іконка 18.
5. Відступи pager — реалізація gap 4 всюди; дизайн 12 між стрілкою і сторінками.
6. Page — реалізація padding 0 8, вага за замовчуванням; дизайн padding 0 10, 500.
7. Bar — реалізація grid 1fr auto 1fr, padding 16; дизайн flex space-between, padding 0 24, h68.
8. Tablet — реалізація ховає Go to page через `visibility: hidden` (місце лишається); дизайн прибирає його.
9. Помилка Go to page — реалізація «Enter a page from 1 to N» під полем; дизайн «Enter 1–N» #D90000.
10. Mobile pages — реалізація min 44×44, padding 0 8; дизайн min 40×44, padding 0 6.

## Звірка 2 — 2026-10-29, за вказівкою людини (K2KGZ — десктоп · i375jR / e3sWLT — адаптив · fOowJ — поведінка)

Рішення людини: Previous / Next з текстом на десктопі (K2KGZ); Per page не робимо; ширина панелі — ширина контейнера, як у дизайні («Same width as the feed column»;
«на всю ширину» людина зняла: «Дмитро відповів що треба на ширину контейнера»);
AutoMatch-список теж на istl-pagination.

Розміри з вузлів (точні, з pen):
- Десктоп ≥1280 (K2KGZ): bar padding 0 24, h68, білий, top border #E2E4E9, space-between. Pager gap 16 між Previous/Next і сторінками, між сторінками 4. Previous 120×36, padding 0 14 0 10, gap іконка↔текст 6; Next padding 0 10 0 14; білий, 1px #E2E5EA, radius 8, chevron 18 #1B2132, текст 14/500 #1B2132. Disabled = уся кнопка opacity 0.4 (текст лишається #1B2132). Go to page: label 13/400 #525866, gap 8, поле 64×32 padding 0 10, кнопка 36×32.
- Помилка Go to page (u0cFgC «Out of range»): НАД полем, вирівняна по лівому краю поля, 12/500 #D90000, 6px від поля; поле з червоною рамкою. Зараз — під полем, обрізається низом бару (screens/now-desktop-error-page.png).
- Фокус поля: рамка #1B2132 (без синього кільця на полі). Кільце 2px #1D5FD1 — лише на кнопках, :focus-visible.
- Планшет 768–1279 (eFV0S): bar padding 0 20; Previous / Next — квадратні 36×36 лише зі стрілкою (без тексту); стрілка↔сторінки 16; Go to page нема; праворуч у дизайні «24 / page» — не робимо, колонка лишається порожньою, pager по центру. Зараз на планшеті кнопки з текстом і pager зсунутий праворуч (screens/now-tablet.png).
- Телефон <768 (qPHW4): bar на всю ширину екрана (без 16px відступів стрічки), білий, top border #E2E4E9, padding 16 16 20 16, вертикальний gap 12 range↔pager, range по центру 13px; стрілки 44×44 з рамкою, стрілка↔сторінки 12, між сторінками 4, сторінки min 40×44. Не sticky, останній блок стрічки над нижнім меню. Зараз — блок з відступами 16 з боків (screens/now-phone-bottom.png).
- Поведінка (fOowJ) — збігається з AC5–AC8 і перевірками verify r2: миттєва підсвітка, скелетони, плавний скрол під sticky-фільтри, ?page, скидання на 1, остання сторінка, тост і відкат URL, aria. Помилка Go to page зникає з наступним натисканням — так і є.

- 2026-10-29, людина: на телефоні бар на всю ширину екрана (як qPHW4); десктоп і планшет — на ширину контейнера (Дмитро). Від останньої картки до бару 20px.
