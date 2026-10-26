---
key: ISTL-7856
round: r1
title: Make lead feed search suggestions appear instantly and stop the panel from flickering
origin: 2026-10-22T10:15:59+03:00
archived: 2026-10-26T12:11:39+02:00
branch: feature/ISTL-7856-make-lead-feed-search-suggestions
pr: 949
ships: 1
merged: 2026-10-22T12:34:03Z
dev_sha: 8109e2a50d53
capabilities: search-suggestions
implement_rounds: 7
verify_runs: 7
verify_fails: 5
review_rounds: 7
gate_notes: 25
files: 15
---

# ISTL-7856 · r1 — Make lead feed search suggestions appear instantly and stop the panel from flickering

Знімок `work/ISTL-7856/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Порожньо — питання до тімліда Сергія (Sergey Maystrenko); текст показати перед відправкою
- plan gate: Мобільні — QA на stage пізніше (AC5 → later)
- plan gate: Тести — переписати три тести (:1135, :1161, :733), решту istl-search.component.spec.ts не чіпати
- plan gate: Кнопка × — лишити Recent відкритими (× очищає поле, фокус лишається, панель показує Recent)
- plan gate: Сергію — надіслати від мене (DM Sergey Maystrenko), план іде за варіантом A до відповіді
- implement gate: Спек застарів — оновити (rowValues helper)
- implement gate: Повторити → /dev-implement
- implement gate: Спек застарів — оновити (filters-search one-call spec)
- review gate: e2e — Відомий червоний (UI-HOMEPAGE-READ-01)
- review gate: Виправити
- implement gate: Змінити план → /dev-plan
- plan gate: Other — план не міняти, продовжити раунд виправлень з AC2 першим
- implement gate: Повторити → /dev-implement
- ship gate: Other — Я вручну потещу (нічого не комітити, не пушити; тест-позитивний контроль лишити; e2e не пушити)
- ship gate: Спершу виправити — close animation blinks and jumps (user manual test)
- ship gate: Анімація — Виправити → /dev-implement
- implement gate: Other — user: пошук лідів не в реальному часі, лише на blur / Escape / застосування → amendment AC2 · user, round 7 after round 6
- implement gate: Гілка — Підтягнути → /dev-implement ISTL-7856
- implement gate: Other — user: рядок «Набір не закриває панель (позитивний контроль)» недороблений → spec-author пише блок з дослівною назвою
- implement gate: Other — user: × має одразу скидати застосований пошук → amendment + round 8 item (AC2 · user)
- implement gate: Other — user: × + blur leaves search=іва in the URL → repro added to the round 8 × item
- ship gate: e2e — Не пушити
- merge gate: Мерж — Виправити в merge-коміті (dev red on its own: filters-more Location block stub lacks getLeadSourceLabels)
- merge gate: fixes folded — ask again
- retro gate: retro-1 · ours · уроки L-049 L-050 L-051 L-052 L-053 L-054
