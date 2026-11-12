## round · 2026-11-11T15:42:17+02:00 · tree b405e58ab
### Критерії
- R1 — done — screen: R1 — screens/impl/r1-after.png — рядка нема → Save: POST 201, PATCH {public:true} 500, модалка відмови; повторний Save без змін: PATCH /api/settings/6a…79b1 {value:true, public:true} 200, POST не йде, модалки нема
- AC21 — done — unit: `src/app/core/services/settings.service.spec.ts` › Email validation kill switch › skips the step when the slug is absent
- AC21 — done — screen: TC1 — screens/impl/tc1.png — GET /api/settings без слага → після email одразу «Add phone number» (Step 2 of 6), запиту send-code нема
- AC18 — done — unit: `src/app/core/services/settings.service.spec.ts` › Email validation kill switch › "false" skips the step
- AC19 — done — unit: `src/app/core/services/settings.service.spec.ts` › Email validation kill switch › "true" keeps the step
- AC1 — done — unit: `src/app/core/services/settings.service.spec.ts` › Email validation kill switch › "true" keeps the step
- AC21 · адмінка — done — unit: `src/app/core/services/settings.service.spec.ts` › Email validation kill switch › "TRUE" skips the step (адмінка бере те саме emailValidationActive; збереження з public: true — без spec, план: TC6 у verify)
### Пастки
- ISTL-7895 r2 · POST /settings без value (контрол dirty, value null) — `src/app/pages/admin/settings/settings.component.ts:474` — перемикач завжди дає boolean (setValue з emailValidationActive()), null у create не йде; PATCH public лише після успішного POST (switchMap)
- ISTL-7895 r1 · фікстурний слаг у формі — `settings.component.ts:193` — цикл assignForm не чіпав, рядок після нього пише лише в контрол email_validation_active
- ISTL-7895 r1 · drift prettier — git diff --stat: 4 файли плану, інших змін нема
### Фікси
- R1: після POST черга лишалась «add» (і перераховувалась з settings() до оновлення) → створений рядок одразу додається в settings(), а для email_validation_active POST чи PATCH вирішує збережений рядок; sweep: `settings.component.ts` гілка створення — лише цей слаг
### Нотатки
- екран адмінки (TC6) не дивився: потрібен вхід адміна, облікові дані агенту недоступні — лишається verify
- setValue в assignForm не робить контрол dirty — зайвого збереження нема
- файли: 4
