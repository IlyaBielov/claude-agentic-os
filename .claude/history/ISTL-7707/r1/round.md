---
key: ISTL-7707
round: r1
title: [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif
origin: 2026-10-08T10:33:13+03:00
archived: 2026-10-26T12:01:41+02:00
branch: feature/ISTL-7707-images-assets-delete-unused-40
pr: 925
ships: 1
merged: 2026-10-26T09:27:59Z
dev_sha: 77bf5f370426
capabilities: static-assets
implement_rounds: 20
verify_runs: 23
verify_fails: 10
review_rounds: 17
gate_notes: 42
files: 15
---

# ISTL-7707 · r1 — [Refactor&Optimization] Images and assets: delete unused (~40 MB), WebP for heavy images, NgOptimizedImage everywhere, ckeditor map, sphere.gif

Знімок `work/ISTL-7707/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- implement gate: Розміри — WebP size ranges read as ceilings (≤200 KB paywall, ≤120 KB dialog), q95 kept; scenarios.md amended
- verify gate: Pro-plan — dead rule removed; Сценарії — amended; CKEditor — one editor enough
- implement gate: Формат — prettier/eslint --fix on pro-plan.component.scss + deal-predictor spec now (format-only, import order + wrapping), spec-tamper accepted
- review gate: Старі баги — Виправити в цьому тікеті (premium-start-type-trial + premium1.png); launch Прийняти not executed — conflicts with the fix pick, gate re-presented
- review gate: Виправити → /dev-implement — fix-list round 2 (premium-start-type-trial + premium1.png)
- ship gate: e2e — ship, 11 new reds not ours (dev-only ISTL-7691 tests + stale search-filters/coupon-club awaiting heal); PR — per step; commit only, no push
- plan gate: Скоуп — Мігрувати все (admin, *-old, unrendered templates); plan + scenarios amended, gate re-presented
- implement gate: Спек — Переписати спек (upsell-item: assert src, not ngsrc); Верстка — Лишити (fill wrappers, offers 100x100, first-publish 100/70); Priority — Лишити (guarantee-bonner, closer-program-banner)
- implement gate: upsell-item spec rewritten by its spec-author (ngsrc → ng-img + src), green, re-frozen via spec-tamper accept
- verify gate: e2e-тести — Other: «Поки тести в e2e-test не пиши ніяких» (sweep rows stay PASS by hand, no tests authored); Lighthouse — Запустити Lighthouse; Priority — Виправити (closer-program-banner priority only where visible); launch — Перевірити ще раз
- verify gate: Пропущене — Показати через FE-мок (contract-ratio logo, lead-hub proof-images, DealSpeed pages → next verify round with page.route mocks, no stl-dev write)
- verify gate: Фікс — priority на 1 слайді (property-single-slider [priority]="i === 0"); scenarios.md priority clause amended to LCP images
- verify gate: Other — «Роби фікси і знову перевір»
- review gate: Виправити → /dev-implement — fix-list round 7 (property-view-main-info image block height)
- verify gate: Other — «Давай зроби виправлення. І конкретно перевір тест який падає, не потрібно ганяти завжди всі тести»
- review gate: Виправити → /dev-implement — fix-list round 10 (image-box full height); review cap reached: after the fix only the verify row, no new review
- verify gate: user — Touched routes + Sweep is wired rerouted verify·manual → verify·e2e (test deferred, user verify gate 2026-10-12); no verdict changed
- review gate: Ще один раунд — round 6, full diff, panel (user pick)
- review gate: Виправити → /dev-implement — round 6: 4 blocking (2× @Input priority, 2× DealSpeed anchor 80px vs img 160px) + skeleton height picked in dispute; fix-list round 11
- implement gate: Чужий файл — Лишити чужій сесії (fe-check-probe.spec.ts belongs to the warm-runner spike session, not committed)
- verify gate: Скелетон — Виправити ще раз (user picked over Лишити); fix-list round 12
- implement gate: Manager-info — Прибрати (revert the .skeleton.manager-info min-height 243px hunk; desktop photo skeleton stays at the block height); launch pick not applied, gate re-presented
- review gate: Ще один раунд — round 8, full diff, panel (user pick)
- review gate: Виправити → /dev-implement — round 8: 0 blocking; user picked 3 non-blocking fixes (assets-unused.sh stat + dynamic-path detector, bank-cards logo slot); fix-list round 13
- ship gate: Ребейз — Стоп (user; nothing committed, origin/main 63 ahead incl. ISTL-7700 release 18.20.0; 4-commit grouping approved but held until the rebase decision)
- ship gate: Ребейз — так (user): stash → rebase onto origin/main → pop, backup refs/backup/ISTL-7707-pre-rebase
- ship gate: Повернути → /dev-implement — fix round 14: all PNG/JPG in src/assets/img → WebP except icons/** + logo.png (user picked «Лишити 12 у PNG»), guarantee-bg*.svg → WebP; scenarios.md + requirement «Raster images are served as WebP»
- implement gate: Спек — Зміна правильна (ttinv.png → ttinv.webp path in homepage-default-banner spec, accepted)
- review gate: Виправити → /dev-implement — round 10: 0 blocking; user picked the pre-existing cards2/ dead assets (delete); fix-list round 15
- review gate: Виправити → /dev-implement — round 11: 0 blocking; user picked the noted assets-unused.sh comment fix; fix-list round 16
- review gate: Тести — Написати всі 4 (user lifts the 2026-10-12 deferral: AC2 smoke + image capture, AC10 touched routes + sweep → verify·e2e, authored at the next /dev-e2e in UI-ASSETS-PAGE)
- review gate: Виправити → /dev-implement — round 12: 0 blocking; user picked the noted grep -F substring match in assets-unused.sh; fix-list round 17
- implement gate: Файли — Видалити обидва (check-icon.svg 584 B, svg/close.svg 364 B; 0 refs in FE/BE/monorepo/e2e-tests; assets-deleted.txt +2)
- verify gate: Домен — Лишити ASSETS (new e2e DOMAIN ASSETS, registry + manifest + ui-assets.md map)
- implement gate: Скоуп — Лишити (auto-match-landing: priority on welcome + phone frame, at-demo-details height 230→180)
- implement gate: Мобайл — Лишити (at-landing-welcome.svg 224 KB fetched eagerly at 390 while display:none; accepted trade-off)
- ship gate: Ребейз — Ребейз на origin/main (user; main +11, ISTL-7745 Datadog; overlap package.json + app.module.ts)
- ship gate: Рев'ю — Спершу рев'ю (user; bundle STALE after rebase 2 — only ISTL-7745 files from main); Коміт — Так, комітити and Push + PR picked in the same call but held: nothing committed until the re-review; 2+1 commit grouping approved
- report-back gate: Цифри — Лишити з застереженням
- review gate: Блокер — Відкинути (section-131.component.html:66, сторінка /event-balance-packages недосяжна; user); Виправити в тому ж виклику — нічого виправляти, гейт знову з PASS
- ship gate: Далі — Поки що зупинитися (31 conflicts with dev, 24 dev-deleted; waiting for the PR review) · NEXT: /dev-merge ISTL-7707
- merge gate: Далі — Закрити → /dev-close
