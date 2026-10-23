## round 1 · 2026-10-21T14:04:06.812Z · tree f5a95daa7f0dc855acf9bdfac4addfc26a9be26b
<!-- opened by ac-ledger.sh: drive 4 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Program card GEO column counts only usable entries · Браузер, картки без придатної geo показують тире поруч із банером — PASS (e2e: UI-AUTOMATCH-LIST-01; by hand: mocked user-list/all через page.route на клоні реальної програми ilya-wholesaler): 7 карток на /auto-match: V0 counties-only, V1 [""], V2 ["","  "], V3 zips ["  "] → geo «—» + issue «No target area selected»; V4 zips [90001,"  "] → «1 Zip», без issue, «Active»; V5 [AZ,""] → «1 State», без банера; V6 контроль → «1 State | 1 County», без банера
- [x] Admin settings save refused by the backend · Браузер, адмін вмикає Active zips на активній програмі без ZIP — PASS (e2e: UI-AUTOMATCH-UPDATE-05; by hand: mocked: /auth/token з credentials subscriptions_list [ilya-admin токен на dev відхилено 401 — вхід під wholesaler з admin-credentials], /all = одна активна програма CA+1 county, PATCH → 400 target_area_required): один PATCH {active_zips:true,...}, інфо-модалка «Target area required for active program», subscription-admin-loader count 0, тогл знову без mat-mdc-slide-toggle-checked, діалог відкритий; після OK і «Close» картка «1 State | 1 County», automatch-issue-title відсутній, «Active», PATCH лише один
- [x] ZIP field and summary show only usable ZIP entries · Браузер, пробільний ZIP не показується в редакторі — PASS (e2e: UI-AUTOMATCH-UPDATE-04; by hand: mocked GET /id → zips ['90001','  '], active_zips true; PATCH перехоплено): у [data-testid=automatch-zips] один чип 90001, порожнього нема; після додавання 85002 — один PATCH /subscriptions/<id> з тілом {"zips":["90001","85002"]} (поруч пішов окремий PATCH {"budget":1000} — інше поле, не zips; див. Console / network)
- [x] ZIP field snaps back to the stored list when the save is refused · Browser: refused ZIP save restores the field — PASS (e2e: UI-AUTOMATCH-UPDATE-02): suite `e2e.sh run ticket` 4/4 зелені; чип 85001 прибрано, PATCH {zips:[]} відхилено 400 з мока, чип повернувся, у stored states лишилось [AL]
### Console / network
- leg 1: консольні помилки — шум dev-середовища (gtag/stripe/CF), не від зміни; жодної, пов'язаної з geo/адмін-формою.
- ilya-admin@ staged token на dev повертає 401 (`/api/auth/token`), тож адмін-рядок зроблено з wholesaler-сесією і підміною credentials (`subscriptions_list`) у відповіді `/auth/token`; PATCH підмінений.
- У рядку «пробільний ZIP»: після додавання 85002 разом із PATCH {"zips":[...]} пішов окремий PATCH {"budget":1000} (інше поле, не zips) — поведінка кроку, не критерій; не вважаю провалом.
- Рядок «ZIP field snaps back…» (UI-AUTOMATCH-UPDATE-02) — e2e-wait, чекає результат suite (leg 2).
- Leg 2: адмін-рядок (UPDATE-05) у тесті логіниться спільним `autotest+admin@ispeedtolead.com` (є в stl-dev, лише вхід, жодних записів); `/subscriptions/all` і PATCH підмінені `page.route`, підміна credentials не знадобилась — правила e2e-репо дозволяють.
### e2e suite
- own: 4 passed / 0 failed (UPDATE-01..03 + FLOW-01 у suite) · нові авторські тести цього раунду: LIST-01, UPDATE-04, UPDATE-05 — усі зелені в `e2e-runs.tsv`; `e2e.sh lint` PASS
- planned: none red
- known-red: none
- authored: +3 tests in e2e-tests (UI-AUTOMATCH-LIST-01, UI-AUTOMATCH-UPDATE-05 → tests/ISTL/UI/Auto-Match/auto-match-list.spec.ts; UI-AUTOMATCH-UPDATE-04 → auto-match-target-area.spec.ts) · Page Objects: pages/auto-match/auto-match-list.page.ts, admin-settings.dialog.ts (нові), auto-match.page.ts (+addZip) · map: Documentation/subsystems/ui-auto-match.md (last_touched оновлено). Реєстр id не змінювався (AUTOMATCH/LIST/UPDATE вже є). 04: 3 цикли (відповідь PATCH мала повертати показаний ZIP-документ); LIST-01: 2 цикли (guard пускає лише з запущеною програмою — user-list підмінено; banner потребує active+budget+stripe_card у клоні).
- changed: none
- red-proof: пропущено — final-eligible: no (триває fix-раунд)
### Verdict: PASS (4/4 criteria tested)

## round 2 · 2026-10-21T14:52:24.327Z · tree 5a05c1ec8f923c046c71f4ff35846f6aeeb5c028
<!-- opened by ac-ledger.sh: drive 4 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Program card GEO column counts only usable entries · Браузер, картки без придатної geo показують тире поруч із банером — PASS (e2e: UI-AUTOMATCH-LIST-01): suite `e2e.sh run ticket` 7/7 зелені на tree 5a05c1ec
- [x] Admin settings save refused by the backend · Браузер, адмін вмикає Active zips на активній програмі без ZIP — PASS (e2e: UI-AUTOMATCH-UPDATE-05): suite `e2e.sh run ticket` 7/7 зелені на tree 5a05c1ec
- [x] ZIP field and summary show only usable ZIP entries · Браузер, пробільний ZIP не показується в редакторі — PASS (e2e: UI-AUTOMATCH-UPDATE-04): suite `e2e.sh run ticket` 7/7 зелені на tree 5a05c1ec
- [x] ZIP field snaps back to the stored list when the save is refused · Browser: refused ZIP save restores the field — PASS (e2e: UI-AUTOMATCH-UPDATE-02): suite `e2e.sh run ticket` 7/7 зелені на tree 5a05c1ec
### Console / network
- leg 1: усі 4 рядки — e2e-wait (UI-AUTOMATCH-LIST-01, UPDATE-05, UPDATE-04, UPDATE-02); вручну не проганялись, лишаються ⏳ до результату suite (leg 2). Браузер не відкривався, спостережень по Target Area Continue / Sources checkbox немає.
### e2e suite
- own: 7 passed / 0 failed (LIST-01, UPDATE-01..05, FLOW-01) · red: none
- planned: none red
- known-red: none
- authored: нічого — кожен DRIVE-рядок уже має тест (author: no)
- changed: none
- red-proof: пропущено — final-eligible: no (code review має 2 🔴 щодо optimistic state на Sources)
### Verdict: PASS (4/4 criteria tested)

## round 3 · 2026-10-21T15:04:32.294Z · tree bf339ebe32277a0cc5c9bde50c228759a2629ab6
<!-- opened by ac-ledger.sh: drive 4 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Program card GEO column counts only usable entries · Браузер, картки без придатної geo показують тире поруч із банером — PASS (e2e: UI-AUTOMATCH-LIST-01): suite `e2e.sh run ticket` 7/7 зелені на tree bf339ebe
- [x] Admin settings save refused by the backend · Браузер, адмін вмикає Active zips на активній програмі без ZIP — PASS (e2e: UI-AUTOMATCH-UPDATE-05): suite `e2e.sh run ticket` 7/7 зелені на tree bf339ebe
- [x] ZIP field and summary show only usable ZIP entries · Браузер, пробільний ZIP не показується в редакторі — PASS (e2e: UI-AUTOMATCH-UPDATE-04): suite `e2e.sh run ticket` 7/7 зелені на tree bf339ebe
- [x] ZIP field snaps back to the stored list when the save is refused · Browser: refused ZIP save restores the field — PASS (e2e: UI-AUTOMATCH-UPDATE-02): suite `e2e.sh run ticket` 7/7 зелені на tree bf339ebe
### Console / network
- вручну не проганялось: усі 4 рядки закриті suite.
### e2e suite
- own: 7 passed / 0 failed (LIST-01, UPDATE-01..05, FLOW-01) · red: none
- planned: none red
- known-red: none
- authored: нічого — author: no
- changed: none
- red-proof: пропущено — final-eligible: no (code review має 1 🔴)
### Verdict: PASS (4/4 criteria tested)

## round 4 · 2026-10-21T15:17:16.536Z · tree ab0c2aa208f3b318db9e3aaebd2277e96c71cfab
<!-- opened by ac-ledger.sh: drive 4 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Program card GEO column counts only usable entries · Браузер, картки без придатної geo показують тире поруч із банером — PASS (e2e: UI-AUTOMATCH-LIST-01): suite 6/7 зелені на tree ab0c2aa2
- [x] Admin settings save refused by the backend · Браузер, адмін вмикає Active zips на активній програмі без ZIP — PASS (e2e: UI-AUTOMATCH-UPDATE-05): suite 6/7 зелені на tree ab0c2aa2
- [x] ZIP field and summary show only usable ZIP entries · Браузер, пробільний ZIP не показується в редакторі — PASS (e2e: UI-AUTOMATCH-UPDATE-04): у suite червоний (toHaveCount), повторний одиночний запуск spec зелений 1/1 на тому ж tree; diff bf339ebe..ab0c2aa2 торкається лише auto-match-subscription-sources.component.ts, ZIP-код не змінювався → flake, не регресія
- [x] ZIP field snaps back to the stored list when the save is refused · Browser: refused ZIP save restores the field — PASS (e2e: UI-AUTOMATCH-UPDATE-02): suite 6/7 зелені на tree ab0c2aa2
### Console / network
- UPDATE-04: ручного проходу не робив (лише повторний запуск + аналіз diff); скриншот збою за вказаним шляхом уже відсутній. Вердикт flake — за повторним зеленим запуском і діфом.
### e2e suite
- own: 7 passed (після повторного запуску UPDATE-04) · первинний suite: 6 passed / 1 failed (UPDATE-04) · red: none в останньому стані
- planned: none red
- known-red: none
- authored: нічого — author: no
- changed: none
- red-proof: пропущено — final-eligible: no (review має 🔴)
### Verdict: PASS (4/4 criteria tested)

## round 5 · 2026-10-21T15:32:52.293Z · tree c82a57877a90dc0ac5631a9989b022ca1847d434
<!-- opened by ac-ledger.sh: drive 4 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- [x] Program card GEO column counts only usable entries · Браузер, картки без придатної geo показують тире поруч із банером — PASS (e2e: UI-AUTOMATCH-LIST-01): suite `e2e.sh run ticket` 7/7 зелені на tree c82a5787
- [x] Admin settings save refused by the backend · Браузер, адмін вмикає Active zips на активній програмі без ZIP — PASS (e2e: UI-AUTOMATCH-UPDATE-05): suite `e2e.sh run ticket` 7/7 зелені на tree c82a5787
- [x] ZIP field and summary show only usable ZIP entries · Браузер, пробільний ZIP не показується в редакторі — PASS (e2e: UI-AUTOMATCH-UPDATE-04): suite `e2e.sh run ticket` 7/7 зелені на tree c82a5787
- [x] ZIP field snaps back to the stored list when the save is refused · Browser: refused ZIP save restores the field — PASS (e2e: UI-AUTOMATCH-UPDATE-02): suite `e2e.sh run ticket` 7/7 зелені на tree c82a5787
### Console / network
- вручну не проганялось: усі 4 рядки закриті suite.
### e2e suite
- own: 7 passed / 0 failed · red: none
- planned: none red
- known-red: none
- authored: нічого — author: no
- changed: none
- red-proof: UI-AUTOMATCH-LIST-01 ✓ (geoLabel у automatch-program-card.component.ts рахував сирі states/zips замість usableGeoValues → тест червоний: «GEO of V1 empty-state», Expected "—", Received "1 State"; код відновлено з копії, tree_id до і після = c82a57877a90dc0ac5631a9989b022ca1847d434, повторний запуск зелений)
### Verdict: PASS (4/4 criteria tested)
