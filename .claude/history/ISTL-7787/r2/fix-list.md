# ISTL-7787 · fix list

## round 1 — from review · 2026-10-16T12:16:00Z
- AC3 · 🟠 `filters-range.component.spec.ts:390` — «in place» is claimed but never checked: the `string[]` `typeKeys` returns is thrown away, so deleting the in-place write-back `filters-range.component.ts:517-522` keeps the Min block green; the Max block (`:408/:412`) titles an in-place rewrite the component does not do. Fix: capture `shown = typeKeys('filters-range-year-built-min', '2024')` and `expect(shown).toEqual(['2', '20', '202', '2010'])`; for Max pin `expect(shown).toEqual(['1', '18', '185', '1850'])` and retitle the `:412` `it` «on blur». (user: Виправити → /dev-implement)
  - failing-input `filters-range.component.spec.ts:390`: delete `filters-range.component.ts:517-522`, type Min `2024` key by key, blur — all four new Min assertions stay green although the field reads `2024`, not `2010`, until blur.
closed: implement done 2026-10-16T12:17:35Z
