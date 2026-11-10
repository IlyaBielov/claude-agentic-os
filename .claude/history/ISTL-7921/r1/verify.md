
## round 1 · 2026-11-05 · tree b56f9c90c402fd1f381f1dc91d7c23cf4b60bc57
- TC1 — BLOCKED (середовище: немає доступу до Zendesk, вебхук не відтворити). Частково на засіяних документах: у БД обидва тікети (1773817931, 1773822469) мають status = 'action required – continue follow-up', date_solved = null; GET /api/issues/all повертає той самий status; GET /api/settings/enums → status містить це значення (en dash), «awaiting 10-day follow-up» немає; на екрані назви «Awaiting 10-Day Follow-Up» немає.
  shot: screens/r1/tc1.png
- TC2 — PASS: My Tickets (ilya-wholesaler) — бейдж жовтий rgb(255,255,0)/чорний текст, висота 19 px як і в інших; текст у DOM «action required – continue follow-up», CSS text-transform: uppercase (спільний для всіх статусів) — тобто відображається великими літерами, як і «NEW»; фільтр показує title «Action Required – Continue Follow-Up». Лише GET.
  shot: screens/r1/tc2.png
- TC3 — PASS: адмін: фільтр Status → «Action Required – Continue Follow-Up», GET /api/issues/all?...&status=action%20required%20%E2%80%93%20continue%20follow-up → 2 тікети, той самий жовтий бейдж і текст; «Awaiting…» ніде немає.
  shot: screens/r1/tc3.png
- TC4 — PASS: у UI фільтра solved немає, перевірено прямим GET: solved=true → 0 (обох тікетів немає), solved=false → 12 (обидва серед них), date_solved null у БД; тікета Solved - No answer для порівняння на акаунті нема (за інструкцією).
  shot: screens/r1/tc4.png
- TC5 — PASS: пункт «Action Required – Continue Follow-Up» є у фільтрі Status; після вибору GET /api/issues/all?...&status=action%20required%20%E2%80%93%20continue%20follow-up (en dash %E2%80%93), у списку лишилось 2 тікети.
  shot: screens/r1/tc5.png
- TC6 — BLOCKED (середовище: потрібен Zendesk для зміни статусу/вирішення тікета)
- TC7 — PASS: Rejected (rgb(255,205,210)/rgb(113,14,33)) та Refunded (rgb(255,218,194)) мають колишні кольори/лейбли, new — без змін.
  shot: screens/r1/tc7.png
- Консоль: помилки лише сторонні (404 api root, favicon-test.png з :4200), не від дій кейсів.
### Вердикт: PASS

## round 2 · 2026-11-05 · tree 93955d681e21e4f4410d2765760ea5839cfd3b6b
- TC2 — PASS: /issues (user ilya-wholesaler) — у колонці Status два бейджі «action required – continue follow-up» (en dash, text-transform робить капсом); computed: background rgb(255, 240, 194), color rgb(122, 83, 0), висота 19px як у інших статусів; у фільтрі Status є «Action Required – Continue Follow-Up»; GET /api/issues/all 200, лише читання.
  shot: screens/r2/tc2.png
### Вердикт: PASS

## round 3 · 2026-11-05 · tree d86cf4be7677a4becf474aa33358068056c80cb1
- TC2 — PASS: My Tickets (/issues, user ilya-wholesaler) — бейдж «ACTION REQUIRED – / CONTINUE FOLLOW-UP» у двох рядках (перенос одразу після тире), висота 30px проти 19px у NEW (різниця рівно один рядок), фон rgb(255,240,194)=#FFF0C2, текст rgb(122,83,0)=#7A5300; усі бейджі NEW в один рядок, колір незмінний. GET /api/issues/all — лише читання, 200. Консольні помилки (favicon :4200, Optibase, adora-cdn) не від кейсу.
  shot: screens/r3/tc2.png
### Вердикт: PASS
