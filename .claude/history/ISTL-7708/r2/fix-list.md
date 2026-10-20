# ISTL-7708 — fix list (раунд 2 тікета)

## round 1 — from check · 2026-10-20T10:48:52+03:00
- AC5 · 🔴 red: `src/app/shared/components/lead-components/lead-details-old/lead-detail/lead-detail.component.spec.ts` — unspecced: Red stage wrote only notice.component.spec.ts (6 red, 1 green); the 5 lead-detail scenarios of the spec map have no spec yet
closed: implement done 2026-10-20T11:03:21+03:00

## round 2 — from review · 2026-10-20T11:16:49+03:00
- AC5 · 🔴 red: `src/app/shared/components/notices/notice/notice.component.spec.ts` — ★ grep `grep -rlE 'app-svg-icons|SvgIconsComponent' src/app | wc -l` prints 1: lines 60 and 75 assert `querySelector('app-svg-icons')` toBeNull — fix: remove those two negative asserts, keep the positive `.notice__type app-icon` / href `#success|#norm|#warn|#error` asserts (optionally `querySelectorAll('.notice__type app-icon').length === 1`)
  - failing-input `src/app/shared/components/notices/notice/notice.component.spec.ts:60`: cd .worktrees/ISTL-7708 && grep -rlE 'app-svg-icons|SvgIconsComponent' src/app | wc -l  ->  1 (src/app/shared/components/notices/notice/notice.component.spec.ts), очікується 0
- AC5 · 🟡 `src/app/shared/components/leads-filters/leads-filters.component.html:748` — a filter field absent from LEAD_DETAIL_ICON renders an empty `<app-icon>` pointing at `#undefined` (before: nothing rendered); same in `comping-service.component.html:3` when `service` is not set — fix: `@if (leadParamIcon(leadParam?.field); as icon) { <app-icon [name]="icon" /> }` and `@if (service?.icon; as icon)`, as lead-detail does (user: Виправити тут)
  - failing-input `src/app/shared/components/leads-filters/leads-filters.component.html:748`: Бекенд віддає leadParam з filter: true і полем, якого немає в LEAD_DETAIL_ICON (наприклад field: 'square_range'). leadParamIcon('square_range') повертає undefined, і в DOM з'являється <use xlink:href=".../icons.svg#undefined">.
- AC11 · 🔴 FAILED «Legacy svg-icons template leaves the bundles · The three chunks the ticket names are each reported» — compare.md has no lines for comping / leads-filters / subscription2 and the −172 KB lazy drop is tied to no chunk — fix: main loop (OS, plan step 14): bundle.mjs maps every lazy chunk to its stats.json inputs for svg-icons / comping / leads-filters / subscription2, before re-taken on the round-1 tree, compare.md reports the three with reasons
  repro: `grep -ci 'comping\|leads-filters\|subscription2' /home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7708/perf/compare.md`
  expect: 3 рядки з причинами
  - touched: `.claude/scripts/perf/perf.sh` `.claude/scripts/perf/bundle.mjs` `.claude/scripts/perf/compare.mjs` — main loop: PERF_WT + PERF_TRACK; before re-taken on 4f071c722 — compare.md «Відстежувані модулі»: svg-icons chunk 191.1 KB → gone; comping 127.5+22.7 → 127.7+22.7; leads-filters 13.6 → 13.6; subscription2 unchanged
  - resolved at gate (user: Відхилення, не фікс) «One sprite file within the size budget · Sprite size is inside the budget» — AC2 → later, both numbers in FE-Impact
closed: implement done 2026-10-20T11:39:35+03:00
