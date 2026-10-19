# ISTL-7787 · specs (round 2) — 0 red / 2 green on arrival (plan Decision 2)

Run: `fe-check.sh ISTL-7787 test src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts` → `RESULT: PASS in 53 s`, 41/41.

Both new blocks are characterization regression guards for behavior that ships in #918 (approved at the plan gate 2026-10-16: «green on arrival — behavior at HEAD, regression guard»). Every other `unit` row reuses a spec already green at HEAD.

## Scenario: Мін на стелі і макс на підлозі — green on arrival
- Min `2024` typed key by key + blur → Min field `2010`, Min handle `aria-valuenow` 7, `lastValues()` `['2010-2025']`, chip `Year built: 2010+`.
- Max `1850` typed key by key + blur → Max field `1900`, Max handle 1, `['1800-1900']`, chip `Year built: <1900`.
- Non-vacuity: depends on the clamp write-back (`filters-range.component.ts:503-525`), `dropBounds` parking only min ≤ floor / max ≥ ceiling (`:288-303`) and `finalize` → `snapBucketRange` (`:667-690`); a park/clear instead of a clamp leaves the field `''`, the handle on 0/8 and a `null` emission.

## Scenario: Очищення одного поля паркує лише його сторону — green on arrival
- Min `1950` + Max `1980` typed key by key (intermediate `['1950-1970','1970-1980']`), then Min cleared + blur → Min `''`, Min handle 0, Max still `1980`, `['1800-1900','1900-1950','1950-1970','1970-1980']`, chip `Year built: <1900 - 1980`.
- Non-vacuity: depends on `parse('')` → null (`:643-645`), `onBlur` keeping the undirty side (`:547-551`), `finalize` keeping `current.to` (`:681-683`).

Owed to step 7 (verify): e2e `UI-LEADFEED-FILTER-04..06` (+ the analytics step in 04), the mocked post-migration `2010+` row, the screenshot vs mockup 34081, and the manual DEV check after the merge.

## round 2 — fix round 1 from review · 2026-10-16
- «Мін на стелі і макс на підлозі»: Min now pins the per-keystroke field values `['2','20','202','2010']` — the in-place write-back `filters-range.component.ts:517-522` is what turns the 4th keystroke into `2010`; Max pins `['1','18','185','1850']` (`isPrefix` holds below 1900, no rewrite while typing) and its `it` is retitled «… clamp the Max field to 1900 on blur». 41/41 green, `RESULT: PASS in 44 s`.
- Correction (review 🟡): the clear-one-field block depends on `onBlur` passing the non-dirty max (`:547-551`), `finalize` taking `from` for `'min'` (`:682`), the `openEdge` rule in `writeFields` (`:793-799`) and `dropBounds` — not on `parse('')` (`:643-645`) or `:681-683`, which this input cannot tell apart.
