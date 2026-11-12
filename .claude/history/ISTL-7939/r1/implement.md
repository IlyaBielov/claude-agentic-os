## round · 2026-11-11T16:13:24Z · tree 610b8b33f
### Критерії
- D1 — done — screen: TC5 — screens/after-a.png — 1920, моки стану: текст рядка «1 of 2 …» x479 = підказка x479, 8px нижче підказки; TC6 — screens/after-b.png — обидва рядки з тим самим відступом, між ними 4px; TC7 — screens/after-c.png — один рядок паузи вирівняний так само
### Пастки
- `&__line` (margin 0 0 6px) стояв після `&__limit-state` і перебивав його margin-top — `warm-transfer-program-fields.component.scss` — `&__limit-state` перенесено після `&__line`, margin 8px 0 0, padding 0 16px (відступ mat-hint); `&__line` у блоці умов (terms) не змінено
### Фікси
- D1: рядки стану x463 впритул до підказки → x479 (як підказка), +8px від підказки, +4px між рядками; sweep: інших `__limit-state` нема
### Нотатки
- файли: 1 (scss); стор, шаблон і тексти не чіпав
