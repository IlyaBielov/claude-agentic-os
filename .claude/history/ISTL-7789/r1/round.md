---
key: ISTL-7789
round: r1
title: [СС] The feedback block should be placed at the bottom of the page
origin: 2026-10-08T13:57:42+03:00
archived: 2026-10-08T17:18:54+03:00
branch: feature/ISTL-7789-feedback-block-should-be-placed
pr: 907
ships: 1
merged: 2026-10-08T17:18:49+03:00
dev_sha: 3aa750aae
capabilities: coupon-club-landing
implement_rounds: 6
verify_runs: 5
verify_fails: 0
review_rounds: 4
gate_notes: 11
files: 12
---

# ISTL-7789 · r1 — [СС] The feedback block should be placed at the bottom of the page

Знімок `work/ISTL-7789/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (усе, що відійшло від рекомендації або уточнило її)

- plan gate: Віджет — feedback-call-popup (Research pick micro-survey corrected: unmounted)
- verify gate: Тест — Промоутити копію (Mobile bottom bar waits for the ISTL-7746 bars-hidden transition)
- review gate: Старі баги — Виправити в цьому тікеті (launch Прийняти not acted on: conflicts with the fix pick)
- review gate: Виправити → /dev-implement — 2 pre-existing e2e gaps, fix-list round 1
- implement gate: Other — user: task done wrong (screenshot: popup floating bottom-right over testimonials); direction to be re-decided
- implement gate: Other — re-plan: direction-aware sticky (down→top, up→bottom); plan.md superseded
- verify gate: Доробити → /dev-implement — Перехід: Швидко з'їжджає (glide to the new edge); scenarios.md + plan.md amended
- certify gate: contract change from verify — spec «The flip re-anchors the card at the new edge» rewritten RED (4 red), specs.red/ re-frozen
- review gate: Виправити → /dev-implement — 1 blocking (glide reversal teleport) + Finding: fix width-change reset; Старі баги: Відкинути
- review gate: Finding — Виправити (zone.run) + launch Прийняти → /dev-push: conflicting, push not launched, re-presented
- review gate: Виправити → /dev-implement — round 4: one-frame flash on reversal (zone.run)
