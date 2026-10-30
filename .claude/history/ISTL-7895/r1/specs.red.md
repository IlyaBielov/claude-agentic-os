
## round 1 · 2026-10-27T09:45:28+02:00
Compile-only stubs (implementer replaces): `src/app/core/interfaces/warm-transfer.model.ts` (real types), `warm-transfer.utils.ts`, `warm-transfer.validators.ts` (bodies throw), `warm-transfer-program-fields.component.ts` (selector, empty template, `payload()` throws), `settings.service.ts` (`warmTransferTotalPrice`, `warmTransferCallWindow` computeds throw).
- `src/app/core/services/warm-transfer/warm-transfer.utils.spec.ts` — AC1 (Налаштування читаються як числа або null), AC7 (Нормалізація відсутнього поля), AC11 (toE164 таблиця), AC16 (replaceActivePhone), AC17 (Лейбли outcome), AC19 (Рядки аналізу з unknown). Red: stubs throw «not implemented».
- `src/app/core/services/warm-transfer/warm-transfer.validators.spec.ts` — AC3 (Валідатор форми), AC14 (Валідатор вікна). Red: stubs throw.
- `src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.spec.ts` — AC3, AC9 (Prefill-таблиця), AC12 (Пізня зміна профілю), AC16 (Payload / Неактивні телефони). Red: no `data-testid` elements (empty template), `form` undefined.
Notes: AC12 and the two-active / empty-field AC16 cases start with `enabled: true` so the field value is unambiguous.

## round 2 · 2026-10-27T12:55:40+02:00
Compile-only stub (implementer replaces): `automatch-program-card.component.ts` gets two inputs `warmTransferTotalPrice`, `warmTransferCallWindow` (null defaults, no rendering) so the spec compiles.
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.spec.ts` — AC7 (Картка показує блок лише при enabled). Red (6): no `warm-transfer-buyer-block` element (assertion: expected null not to be null). Guard, green by design (2): disabled / absent field renders no block.
- AC17 (Лейбли outcome): already covered by round 1 in `warm-transfer.utils.spec.ts`; nothing new written. `fe-check ac 7` / `ac 17` ran only that file (green) — the card spec is an `own` row the ac runner does not pick up; red proven by the `test` run.

## round 3 · 2026-10-27T15:00:00+02:00
Fix round (A1): no stubs added.
- `src/app/pages/auto-match-list/components/automatch-program-card/automatch-program-card.component.spec.ts` — AC7 (Картка показує блок лише при enabled). Strengthened: price 250 from the input (no hard-coded `$300`), each payment line asserts the other variant is absent. Red (7) on assertions (block null / textContent undefined); guard green (2): disabled / absent field. prove-new: red only because the card's new inputs and `normalizeProgramWarmTransfer` do not exist on origin/main (expected).

## round 4 · 2026-10-27T13:31:05+02:00
- src/app/core/services/warm-transfer/warm-transfer.utils.spec.ts · AC17 «Лейбли outcome»: review fix — outcome labels asserted by exact toBe/toEqual strings (incl. «Seller asked to call back»), no regex. Green on current code (strengthening; mutation of a label turns it red). prove-new: red only on compile on origin/main (ticket files absent).

## round 5 · 2026-10-27T13:42:08+02:00
- automatch-program-card.component.spec.ts (AC7, rewritten): tests isolated — render's container kept, queries via within(host), no screen; 9/9 green on current code, assertions unchanged (guard). No new scenarios, no stubs.

## round 6 · 2026-10-27T14:45:30+02:00
Fix round (regression tests): no stubs. Blocks are named after each criterion's unit-routed scenario because the e2e-routed titles («Збереження ціни, провайдерів і вікна», «Блок є навіть без з'єднання») have no unit row and `fe-check ac` would read the red as «elsewhere».
- `warm-transfer-settings.component.spec.ts` — AC1 (block «Налаштування читаються як числа або null»). Red (3): trigger shows the raw id, `getById` called 0 times, open option shows the id. Guard: «should fall back to showing the id» (lookup fails) — green by design.
- `warm-transfer-result.component.spec.ts` — AC19 (block «Рядки аналізу з unknown»). Red (1): same-id/status re-emit → `getSequence` called 3 times, not 1. Guard: «should keep the analysis rows on screen» and «should request the call analysis again (positive control)» — green by design.

## round 7 · 2026-10-27T16:00:00+02:00
Fix round (regression test): no stubs.
- `automatch-program-card.component.spec.ts` — AC7 (block «Картка показує блок лише при enabled», nested `When the terms panel is opened from the info button`). Red (1): after clicking ⓘ the panel `__line` computed font-weight is '600', expected '400' (the block root's Inter 600 is inherited by the in-flow panel). No guards.

## round 8 · 2026-10-29T00:00:00+02:00
Compile-only stub (implementer replaces): `warm-transfer.utils.ts` — `attemptRows` (throws «not implemented») + local types `IAttemptRowSource` / `IAttemptRow` (the planned shape, `events?: {at,label}[]`, `transcription`; implementer moves them onto `IWarmTransferAttempt`).
- `warm-transfer.utils.spec.ts` — AC21 «Таблиця спроб: нуль, три, триває, без транскрипту» (new describe, 8 tests: 0 / 3 oldest first, duration `2m 05s`, `In progress`, `Unknown`/`—`, transcription null, events `—` / `<HH:MM> label`). Red (8): stub throws «not implemented». Duration format `Xm YYs` kept from the existing component helper.
- `autoconnect-transcript-dialog.component.spec.ts` (new) — AC21 «Діалог транскрипту приймає обидві форми входу» + «Таблиця спроб…» (null transcription). Red (2): `getTranscript` called with `undefined` when data is `{ transcription }`. Guard (1, green): `{ attemptId }` loads and shows the transcript.

## round 9 · 2026-10-29T14:44:18+02:00
Compile-only stub (implementer replaces): `warm-transfer.utils.ts` — `buyerHoursLabel(hours: ICallingHours | null | undefined): string` (throws «not implemented»).
- `warm-transfer.utils.spec.ts` — AC21 «Години покупця на момент дзвінка» (5 tests: 9–18 NY weekdays, UTC 0–24 any days → «Any time», Chicago 0–24 spelled out, null/undefined → «Unknown»). Red (5): stub throws.
- `autoconnect-transcript-dialog.component.spec.ts` — AC21 «Діалог транскрипту…» (inside the existing block). Red (2): markup in the transcript renders a real <img>/<script> (XSS via formatTranscript | safe). Guard (1): «should show the error state and stop loading» — green by design (review: no unhappy path test).
- `warm-transfer-resolve-dialog.component.spec.ts` (new, block «Помилки resolve») — Red (3): 500 and status 0 close the dialog silently (close called); Cancel stays enabled while submitting. Guard (1): 409 closes as resolved.
- `warm-transfer-admin-details.component.spec.ts` (new, block «Resolve як Connected») — Red (1): refetch of A overwrites the opened order B. Guards (2): refetch replaces the still-opened order; dismissed dialog → no refetch.
- `warm-transfer.service.spec.ts` (new, block «needs_review показує стан») — Red (1): the ?wt_mocks pool never yields needs_review / skipped / null. The second test (admin call table matches outcome) is vacuous until the pool grows.
Not in the spec map for AC21, so `fe-check ac 21` does not run the last three files; proven red with `fe-check test`.
Not written (regressionLeft): AC18 / AC21 raw-selector scss (`dt, dd`, `b`, `th`, `td`) — a stylesheet selector is not observable from jsdom behavior; the Warm transfer tab keeping «Needs review» after Resolve — needs OrderEditComponent (currentOrder) and its fix is either linkedSignal or an emitted output.

## round 10 · 2026-10-29T16:00:00+02:00
Fix round (regression tests): no stubs (`analysisRows(call, audience)` is called through a cast, so it compiles before the fix).
- `warm-transfer.utils.spec.ts` — AC19 «Magic question лише адміну» (new describe, 4 tests). Red (3): buyer rows are 10, not 8 (labels present, not equal to admin's first 8, missing call 10 not 8). Guard: «admin … 10 rows, Magic values as rows nine and ten» — green by design. `rowsOf` now takes `audience = 'admin'` (existing assertions unchanged, still green).
- `warm-transfer-result.component.spec.ts` — AC19 same block (3 tests). Red (2): buyer sees 10 `li` instead of 8, also with `call: null`. Guard: admin 10 rows with both values. Existing «Рядки аналізу з Unknown» tests now render with `admin = true` (their 10-row assertions are the admin ones; still green now). The file is also AC18's, so `fe-check ac 18` reads it red until the fix.
- AC21 items (admin-details currentOrder / switchMap, XSS, resolve 500, Cancel while submitting, transcript unhappy path): already written in round 9 and the code in the worktree already carries the fixes — no new tests. Not written: OrderEditComponent `currentOrder` follows `openedOrder` (needs the full OrderEditComponent; code now has an effect — no sound unit spec added).

## round 11 · 2026-10-29T17:00:00+02:00
Fix round (regression tests): no tests added, no files changed, nothing frozen.
- AC21 XSS item (`formatTranscript | safe`, failing-input `Seller: <img src=x onerror=alert(document.cookie)>`): already written in round 9 — `autoconnect-transcript-dialog.component.spec.ts`, block «Діалог транскрипту приймає обидві форми входу» › «When the transcript text carries markup» (img payload + script/b breakout on a timecoded line). Not written twice. The worktree's `format-transcript.pipe.ts` already escapes `& < > " '` before adding `<b>`/`<br>`, so these specs are green on the code as it stands; nothing to prove red here (the item is already fixed in the tree).

## round 12 · 2026-10-29T15:43:03+02:00
Fix round (regression tests): no tests added, no files changed, nothing frozen. AC21 XSS item confirmed: `formatTranscript` escapes & < > " ' before adding <b>/<br>; the existing round-9 specs (img/script payloads) already cover it and are green on the current tree. Not written twice.

## round 13 · 2026-10-29T18:00:00+02:00
Fix round (regression tests), AC21 `followRefetchedOrder` copies the thin PATCH response into `currentOrder`. No stubs.
- `order-edit.component.spec.ts` (new; OrderEditComponent with an empty template, services faked, the tag change driven through `currentTagsOutput` → `formSubmit`) — block «Деталі warm-transfer: збереження замовлення не стирає Rent, Callr і CSAT». Red (2): `currentOrder().rent` is undefined after the thin PATCH response / after a same-id `openedOrder` write without rent and callr_actions (assertion). No guards.
- The AC21 plan row «Деталі warm-transfer замовлення» is verify·e2e, so `fe-check ac 21` did not own a red test under it (recorded PASS). Added one unit spec-map row to scenarios.md (`AC21 · own`, title «Деталі warm-transfer: збереження замовлення не стирає Rent, Callr і CSAT», the new spec file) so the red is AC21's; nothing else in scenarios.md changed.

## round 14 · 2026-10-29T15:43:59Z
Fix round, regression tests (no stubs).
- order-edit.component.spec.ts, in Scenario «Деталі warm-transfer: збереження замовлення не стирає Rent, Callr і CSAT» (the only unit-owned AC21 scenario near the details panel): renders WarmTransferAdminDetailsComponent; (1) after Resolve the full refetched order is emitted via the `resolved` output — red: no such output, 0 calls; (2) refetch failure → snackbar with panelClass stl-snackbar-error, end/top, openedOrder unchanged — red: no options passed. The order-edit side (currentOrder.set on resolved) cannot be driven before the fix (template is overridden, output does not exist): left to regressionLeft.
- warm-transfer-program-fields.component.spec.ts, in Scenario «Валідатор форми»: BE phone error survives blur that writes E.164 — red: hasError('server') false after blur.

## round 15 · 2026-10-29T17:29:33Z
- src/app/pages/my-leads/order-data/order-edit/order-edit.component.spec.ts — AC21 fix round, scenario «Деталі warm-transfer: збереження замовлення не стирає Rent, Callr і CSAT» (new it: resolved with a new order, refund_block_reasons follow).
  Renders OrderEditComponent with its real template (imports OrderEditModule, heavy services faked, Warm transfer tab clicked) and emits the real WarmTransferResultComponent's `resolved` with a sold-out order with refund_block_reasons [].
  RED: currentOrder is updated but refundBlockMessages() stays ['no_refund_ticket'] (AssertionError: expected [ Array(1) ] to deeply equal []). No stubs, no guards.

## round 16 · 2026-10-29T18:00:00Z
- src/app/pages/my-leads/order-data/order-edit/order-edit.component.spec.ts — AC21 fix round, scenario «Деталі warm-transfer: збереження замовлення не стирає Rent, Callr і CSAT» (new it: after resolved with a new status, form status control holds it).
  RED: AssertionError: expected 'completed' to be 'refund' (onWarmTransferResolved does not call assignForm). No stubs, no guards.

## round 17 · 2026-10-30T12:00:00Z
- src/app/core/services/warm-transfer/warm-transfer.utils.spec.ts — AC19 fix, «Рядки аналізу з Unknown»: it.each :370 rewritten per red-spec (voicemail→Voicemail, unknown→Unknown, no_answer→no_answer as is, null→Unknown).
  RED: AssertionError ... to include 'Seller reached: Voicemail' / 'Unknown' / 'no_answer' (3 red). No stubs. Note: ac-specs.ts keeps only the longest spec path per map row, so `ac 19` does not run this file.
- src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.spec.ts — same scenario, new it.each (voicemail / unknown / no_answer) through the DOM so `ac 19` runs it.
  RED: expected false to be true (3 red; the label shows raw value / «No»). No stubs, no guards.

## round 18 · 2026-10-30T13:00:00Z
- warm-transfer.service.spec.ts (rewritten, AC23 «Застарілий перемикач моків у браузері нічого не змінює»): mock-mode tests removed; with localStorage `istl.warm-transfer-mocks='1'` (literal): orderWarmTransfer → null, getAdminDetails → one real GET, response as is, settingsView → {totalPrice: 250}. RED on assertions (3): returns mock order, no request, totalPrice 300.
- warm-transfer.utils.spec.ts (AC17): it.each skipReasonLabel + 3 new reasons. RED (3): label returned raw.
- warm-transfer-program-fields.component.spec.ts, automatch-program-card.component.spec.ts: local CALLING_HOURS replaces the fixtures import (green by design, guard; lets the implementer delete warm-transfer.fixtures.ts).
No stubs. prove-new: service/utils specs «red only because it does not compile» on origin/main (the service files are new in this ticket) — expected.

## round 19 · 2026-10-30T14:30:00Z
Specs for AC23 and AC17 were already written by round 18 (service.spec, utils.spec it.each, local CALLING_HOURS in the two component specs) — not written twice; re-frozen with `accept` (4 files). No new tests, no stubs. Red proof was not re-run: the worktree already carries the implementer's service.ts fix, so origin/code state no longer shows red (round 18 recorded the red: 3 + 3 assertions).

## round 20 · 2026-10-30T15:00:00Z
AC22 fix item (e2e-tests/.worktrees/ISTL-7895/tests/ISTL/UI/Auto-Match/warm-transfer-filters.spec.ts:47, 19 → 22 chips): no unit spec written. The bug is a stale expectation inside the e2e test itself; the app already renders 22 chips, so a correct test is green on current code and the fix is an edit of an existing assertion (banned for spec-author) in the e2e repo (e2e-author's). No FE files changed, nothing frozen.
