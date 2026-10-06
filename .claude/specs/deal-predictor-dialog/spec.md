# Capability: Deal Predictor dialog
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Кнопка закриття діалогу SHALL мати тап-таргет не менший за 44×44 px

Хрестик діалогу Deal Predictor — єдиний спосіб його закрити на мобільному. Його інтерактивна
площа SHALL бути не меншою за 44×44 CSS px (Apple HIG, WCAG 2.5.5), щоб тап пальцем, який не
влучив точно в центр іконки, все одно закривав діалог. Кнопка SHALL бути зміщена на 21 px від
верхнього і правого краю діалогу, щоб збільшення площі не зрушило іконку візуально.

#### Scenario: оголошений розмір тап-таргета
- Given компонент діалогу Deal Predictor зрендерено
- When прочитати оголошені стилі кнопки закриття
- Then `width` і `height` SHALL бути >= 44px
- And `top` і `right` SHALL бути 21px

#### Scenario: тап повз центр іконки все одно закриває
- Given діалог Deal Predictor відкрито на iPhone-вьюпорті
- When користувач тапає на 16 px правіше і на 16 px нижче центру хрестика
- Then тап SHALL влучити в кнопку закриття, а не у фонове зображення
- And діалог SHALL закритися

#### Scenario: центр іконки хрестика на вузькому екрані
- Given діалог Deal Predictor відкрито на вьюпорті <= 450 px
- When виміряти центр іконки хрестика відносно рамки діалогу
- Then він SHALL бути 30 px від верхнього краю і 30 px від правого краю діалогу
- (на ширших екранах діє базове правило і центр SHALL бути 43 px — обидва значення
  зберігаються незмінними до і після збільшення кнопки)

_Provenance:_ ISTL-6622 · `deal-predictor-dialog.component.spec.ts` · unit (тап повз центр і центр іконки — verify, WebKit iPhone 13 Pro)

### Requirement: Кнопка закриття діалогу SHALL мати доступну назву

Кнопка складається лише з іконки, тож без явної назви скрінрідер оголошує її беззмістовно
(WCAG 4.1.2).

#### Scenario: кнопку видно як «Close»
- Given діалог Deal Predictor відкрито
- When знайти кнопку за роллю `button` з назвою `Close`
- Then вона SHALL бути знайдена

_Provenance:_ ISTL-6622 · `deal-predictor-dialog.component.spec.ts` · unit

### Requirement: Кнопку закриття SHALL бути видно і керовано з клавіатури

Хрестик — єдиний спосіб закрити діалог, тож він SHALL діставатись з клавіатури, показувати
видиму focus-обводку і спрацьовувати на Enter та Space. `body * { outline: none }` у
`styles.scss` глушить рамку браузера, тому компонент SHALL повертати її через `:focus-visible`.

#### Scenario: Tab, видима обводка, Enter і Space
- Given діалог Deal Predictor відкрито
- When користувач тисне Tab
- Then кнопка закриття SHALL отримати фокус і показати видиму обводку
- And Enter SHALL закрити діалог
- And Space SHALL закрити діалог

_Provenance:_ ISTL-6622 · verify · діалог Deal Predictor, WebKit + Chromium на iPhone 13 Pro (скриншот обводки)

### Requirement: Діалог Deal Predictor SHALL не відкриватись автоматично

Автопоказ діалогу вимкнено в ISTL-6740, щоб прибрати дубль попапів після сайн-апу (рішення того
тікета, не цього — тут воно зафіксоване лише як чинна розгорнута правда). Діалог SHALL не
з'являтися сам по собі при вході в застосунок.

#### Scenario: вхід у застосунок не відкриває діалог
- Given користувач, старший за 2 дні, з незаповненим `dp_popup_open`
- When він заходить у застосунок і відкривається LeadFeed
- Then діалог Deal Predictor SHALL не з'явитися

_Provenance:_ ISTL-6740 (зафіксовано при ISTL-6622) · verify · `main.component.ts` тригер вимкнено
