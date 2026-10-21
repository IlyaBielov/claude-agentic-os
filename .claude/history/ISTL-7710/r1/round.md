---
key: ISTL-7710
round: r1
title: [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group
origin: 2026-10-14T14:43:42+03:00
archived: 2026-10-21T18:37:42+03:00
branch: feature/ISTL-7710-route-preloading-tiered-network-role
pr: 924
ships: 2
merged: 2026-10-20T09:03:01Z
dev_sha: 929af0cc9e4f
capabilities: route-preloading
implement_rounds: 6
verify_runs: 7
verify_fails: 4
review_rounds: 4
gate_notes: 37
files: 16
---

# ISTL-7710 · r1 — [Refactor&Optimization] Route preloading (tiered, network- and role-aware, on-intent) and admin route group

Знімок `work/ISTL-7710/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: Admin-група — Обговорити
- research gate: Скоуп PR — Обидва в одному PR
- research gate: Admin-preload — Лише isAdmin()
- research gate: Other — admin-група: написати текст для тімліда, хай вирішать, чи міняти
- plan gate: Замір AC1 — Розмір з prod-збірки
- implement gate: Спек — Оновити очікування (main.routes.spec lead-hub data + preload/roles)
- implement gate: Ліміт 2 — Виправити зараз (один лічильник на стратегію)
- implement gate: Ліміт 2 — Виправити спек (завершити b перед later.load; глобальний лічильник)
- implement gate: Флейк — Виправити тут (ai-search-action.spec відновлює дескриптор innerWidth)
- verify gate: Other — виправляти все рекомендоване + @defer Kanban (гість, syncfusion link, бюджет поверх сторінки, HTTP-quiet старт, ліміт на маршрути, hover на routerLink)
- verify gate: Other — не ганяти падаючі e2e з пейментами (FLOW-04, FLOW-05 → known-red)
- verify gate: Kanban — Динамічний import (ngComponentOutlet + import(), Syncfusion out of my-leads chunk)
- verify gate: Slow 3G — Справжній Slow 3G (next verify round re-drives the row with the real DevTools preset, no effectiveType mock)
- verify gate: Бюджет — Так, стеля 1 МБ (AC1 budget = at most 1 MB gzip; 0.46 MB accepted)
- verify gate: Slow 3G — Так, цього досить (effectiveType 2g under the real preset + unit spec)
- verify gate: Тест дошки — Так, ручна (no order fixture without payment/shared-data write)
- verify gate: Вердикт хибний — rows re-judged per the answers, gate re-presented as PASS
- verify gate: Red-proof — Без red-proof (PERF-07)
- review gate: Вихід — Виправити (re-check user/role in pump)
- review gate: Повтор — Виправити (drop route from started on load error)
- review gate: Старі баги — Відкинути (Syncfusion CDN without SRI, pre-existing)
- review gate: Виправити → /dev-implement
- ship gate: Main — Підтягнути main (ff + carry uncommitted changes, npm ci, re-run suite and e2e)
- ship gate: Рев'ю — Комітити як є (diff identical on the new base)
- ship gate: Коміт — Так, комітити; note: e2e tests no need to push → e2e commit stays local
- review gate: CodeRabbit PR #924 — user: виправити 2 (preloadRoute gates, intent nested match), запушити
- review gate: Виправити → /dev-implement (CodeRabbit round 4)
- implement gate: Гілка — user: злити origin/main у гілку (merge, без force-push)
- review gate: PERF-07 — user: «Я не розумію про що ти» (Обговорити); launch Виправити held until the dispute is answered
- review gate: PERF-07 — Поправити тест
- review gate: Виправити
- implement gate: Так → /dev-review (PERF-07 test edit → verify agent)
- ship gate: e2e — Не пушити (user: e2e-tests не пушимо нічого)
- merge gate: Розв'язати разом — app.module.ts=dev + pendingHttpInterceptor (--resolve), sidebar-referral.component.ts --rm (dev deleted it)
- merge gate: Стоп — waiting for Dmytro's PR #924 approval; verified resolutions: app.module.ts = dev + pendingHttpInterceptor, sidebar-referral.component.ts --rm
- retro gate: retro-1 · уроки L-037 L-039 applied, L-038 applied in merge-to-dev.sh (sandbox test pending — user runs it); scenarios.md:54-56 re-worded to HTTP-quiet start
- spec-sync gate: e2e — Видалити коміти (user: 39a815c, dfaffaa dropped, e2e worktree torn down with --force)
