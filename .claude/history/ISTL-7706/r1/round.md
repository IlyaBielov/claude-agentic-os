---
key: ISTL-7706
round: r1
title: [Refactor&Optimization] Fewer requests on /leads: providers cache, backend count endpoint, websocket-only transport and listener cleanup
origin: 2026-10-08T10:25:22+03:00
archived: 2026-10-26T10:36:15+02:00
branch: feature/ISTL-7706-fewer-requests-leads-providers-cache
pr: 923
ships: 3
merged: 2026-10-26T08:19:37Z
dev_sha: eb57b791030d
capabilities: —
implement_rounds: 9
verify_runs: 13
verify_fails: 1
review_rounds: 11
gate_notes: 57
files: 5
---

# ISTL-7706 · r1 — [Refactor&Optimization] Fewer requests on /leads: providers cache, backend count endpoint, websocket-only transport and listener cleanup

Знімок `work/ISTL-7706/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Мертвий код — Виправити за тікетом (leads-filters + header-messenger, кроки 8–9)
- plan gate: Other — розмір providers/getAll з prod бере агент сам
- plan gate: Крок 3 — Лишити на потім
- plan gate: user — added ★ scenarios for AC2 (check: providers/all size), AC4 and AC5 (local e2e, new UI-LEADFEED-PERF); AC6 stays hand-proven, no headline; no unit scenario changed, specs.red untouched
- certify gate: Контролі — Лишити як контролі (header-messenger.component.spec.ts: 4 green, step 8 already on main via ISTL-7697; accept as kept-behavior at the implement gate)
- implement gate: Спек WS — Зміна правильна (scaffolding removed, accepted); Спек FM — Зміна правильна (main's 3 chips-label fakes → getAllCached, accepted); header-messenger PROVES-NOTHING accepted as kept-behavior per the certify decision
- verify gate: Page Object — Прийняти (LeadsFeedPage.waitForLeadsListResponse also accepts POST /leads/admin; new FiltersMoreDialog + 3 helpers)
- verify gate: Пропуски — Перевірю сам (the user drives the 4 🟤 rows by hand: balance after purchase, CF-Access websocket-only on dev/test/stage, events over polling, per-event refetch; gate stays 🔒, Прийняти → /dev-review not launched)
- verify gate: Баланс — Домокати /payment (round 3: mock POST /payment + /auth/token in the cart checkout, hold cancelled after; gate stays 🔒, review not launched)
- review gate: Finding — Виправити ×2 (providers cache survives logout; cache not invalidated on create/update/remove) → fix-list.md round 1 from review; scenarios.md spec map +2 unit rows (Logout clears the provider cache · A provider write invalidates the cache)
- review gate: Виправити → /dev-implement — 2 non-blocking correctness findings picked for a fix round; 11 style/spec findings recorded in review.md
- verify gate: Червоні e2e — Відомі червоні (UI-LEADFEED-FLOW-03/04/05: api fixture 400 publish window, env; e2e-known-red.txt written)
- review gate: Виправити → /dev-implement — picked without naming a note; asking which of the 8 round-2 notes to fix before writing fix-list round 2
- review gate: Що фіксити — 4 notes picked (stale in-flight catchError guard · clearCache JSDoc · logout spec callLog order · other write endpoints invalidate) → fix-list.md round 2 from review
- plan gate: Скоуп — Додати AC7 → /dev-plan (крок 3 count у цей тікет; гілку перебазовано на origin/main d53170f17)
- plan gate: Паритет — probe 2026-10-14: /leads/count 648 vs totalDocs 693 (wholesaler) → /leads keeps limit-1, only /my-leads switches
- certify gate: Розбіжності — user: прибрати 2 ручні рядки без тесту (company on running app, admin date-range parity); покриті unit-рядками
- certify gate: Other — user: «Давай все зробимо правильно /leads/count» → /leads switches to count; search-service totalDocs 693 vs 644 returned docs (stale index), Mongo count 648
- review gate: Виправити → /dev-implement — 🔴 orders getCount date shift breaks dashboard KPI; + trim in leads getCount (Trim: Виправити тут); + spec rule fixes (Правила: Додати в раунд)
- ship gate: Other — user: e2e тести заливати не потрібно (no e2e commit/push this ship; tests stay in the e2e worktree)
- retro gate: retro-1 · session (ad hoc, before merge) · уроки L-015 L-016 L-017 applied; 3 more proposed in retro-1.md (verify mock-before-skip, ac-ledger after rebase, claude-db uses fallback)
- retro gate: retro-1 · session · уроки L-018 L-019 L-020 applied (all 6 proposed lessons accepted)
- review gate: Рев'ю ще раз — full round on the unchanged PR #923 tree (user)
- review gate: Виправити
- implement gate: Rebase → /dev-implement — rebase onto origin/main before fix round 4 (force-push at /dev-push)
- review gate: Вхід — Увійду ще раз (user logs in as ilya-admin on :4202 for the 2 ⏳ rows)
- review gate: e2e — Відомий червоний (UI-LEADFEED-PERF-04, CORS on ws.dev)
- review gate: Спеки — Прийняти (unit-red UNPROVEN AC5, AC7 accepted: AC5 failed before the fix on its new assertion, AC7 guard proven by mutation)
- review gate: Сценарії — Оновити зараз (scenarios.md: fallback requirement, new scenario, shiftDates spec-map row, AC4/AC6 test names)
- review gate: Сценарії — applied: fallback requirement «before any successful connect» + drop scenario line, spec-map asserts (shiftDates; connect→connect_error); AC6 row marked (existing, green) → AC6 ✓; AC4 «Websocket-only on start» still has no describe('Scenario: …') block (needs a spec wrapper) — left ✗
- ship gate: Докази — Комітити з причиною — AC5 ★ e2e skipped: polling to ws.dev gets no response (CORS, ACAO * + withCredentials from main 1981a6497); proof: ac 5 ✓ + verify with a mocked polling transport
- report-back gate: BE-6 — Дописати в BE-6 (CORS on ws.dev polling)
- research gate: /leads count — Лишити probeFeedCount (dev ISTL-7681 version; /leads/count not used on FE until BE moves it to OpenSearch; AC7 for /leads out of scope)
- research gate: /orders — DealPredictor sort and orders_list+search → list limit=1, else /orders/count
- research gate: Мертвий код — revert LeadsFiltersComponent changes + spec from the PR; fix FE-Impact
- research gate: Websocket — transports ['websocket','polling'] + tryAllTransports: true; drop the everConnected fallback; fix the comment
- research gate: Ребейз — rebased onto origin/main 705370c30 (clean), backup refs/backup/ISTL-7706-pre-rebase-4; force-push at /dev-push
- plan gate: AC7 — Звузити за рев'ю (Dmytro proposed limit-1 on /leads in the PR #923 review)
- plan gate: Websocket — Латати timeout (narrow connect_error 'timeout' before first connect → ['polling'], plus tryAllTransports); plan + scenarios amended, gate presented again
- plan gate: AC5 доказ — Unit + трейс PERF-04 (★ = 🟤 env BE-6; green PERF-04 on stage/prod before release)
- review gate: Обхід хука — Прийняти відкат (result = origin/main; retro case: a plan revert needs a sanctioned way)
- review gate: Спеки — Прийняти
- review gate: Виправити
- review gate: Виправити
- ship gate: Докази — Довести
- ship gate: Коміт — Так, комітити (4 FE commits as previewed; held until the proof round)
- ship gate: e2e — Не комітити (user: e2e testing no need to commit and push)
- ship gate: Push і PR — Комітити, push роблю я (force-with-lease by the person)
- ship gate: Довести → /dev-review (proof round)
- ship gate: Докази — Комітити з причиною: AC5 ★ UI-LEADFEED-PERF-04 🟤 env BE-6 (CORS on ws.dev polling), unit rows + PERF-04 trace — plan gate 2026-10-20
- report-back gate: BE-пункти — Лишити
- retro gate: retro-2 · session (ad hoc, before merge) · уроки L-034 L-035 L-036 (accepted, applying)
- retro gate: retro-2 · уроки L-034 L-035 L-036 applied (implementer.md bullet for file-revert.sh reverted — not in the approved preview, net growth)
- merge gate: Конфлікт — Обидва боки (filters-more.component.spec.ts: dev 96 it + feature's 2 provider-cache it, --resolve)
- merge gate: fixes folded — ask again
- retro gate: retro-3 · ours · уроки L-064 L-065 L-067 applied, L-066 (hook) proposed — needs the user's words
- close gate: Архів e2e, закрити — 10 uncommitted e2e files saved as e2e/uncommitted.patch (applies on 175461781), then teardown
