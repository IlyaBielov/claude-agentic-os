# ISTL-7787 · review

## round 1 · 2026-10-16T12:14:00Z · tree 864ffab92e3a90bff150bceda42349194f2ce9bb · reviewer

Scope: round 2 of the ticket — base `267fd697f` (branch HEAD, round 1 already in dev), diff = `filters-range.component.spec.ts` +64/−0 (two characterization guard blocks). No production code this round (plan Decision 1).

### Blocking (must fix)
- 🟠 `filters-range.component.spec.ts:390` — «in place» is claimed but never checked: the `string[]` `typeKeys` returns is thrown away and every assertion runs after blur. Deleting the in-place write-back `filters-range.component.ts:517-522` (`el.value = text; minText.set(text)`) keeps the test green, because `onBlur` → `finalize` → `writeFields` (`:805-808`) writes `2010` on blur; deleting `clampToBounds` at `:505` keeps it green too (`clampIfDirty`, `:547-551`). So the guard does not protect the mid-typing clamp — the #918 «it just resets the digits» path (R2). For Max (`:408/:412`) there is no in-place rewrite at all (`1850 < bounds.min`, `isPrefix` `:511` holds), so its «in place» title describes behavior the component does not have.
  - **failing input:** delete `filters-range.component.ts:517-522`, type Min `2024` key by key, blur — all four new Min assertions stay green although the field reads `2024`, not `2010`, until blur.
  - **fix:** capture `shown = typeKeys('filters-range-year-built-min', '2024')` and `expect(shown).toEqual(['2', '20', '202', '2010'])` (the pattern of `:293/:298`, `:310/:315`); for Max pin `['1', '18', '185', '1850']` and retitle `:412` «on blur».

### Non-blocking (optional)
- 🟡 `filters-range.component.spec.ts:424-447` — specs.red.md's non-vacuity evidence for scenario 2 is wrong (`parse('')` `:643-645` and `finalize` `:681-683` are not distinguishing for this input). It really depends on `onBlur` passing the non-dirty max (`:547-551`), `finalize` taking `from` for `'min'` (`:682`), the `openEdge` rule in `writeFields` (`:793-799`) and `dropBounds`. Fix: correct specs.red.md; optionally arrange Max via `release('…-max-handle', 7)` to prove the committed boundary is kept.
- 🟡 `filters-range.component.spec.ts:428-430` — Min is not blurred before Max is typed, so `onBlur` takes the `'both'` path (`:553-554`) instead of the user's Tab sequence. Fix: `blur('filters-range-year-built-min')` between the two `typeKeys`.
- 🟡 `:399-400`, `:417-418`, `:441-443` — emission checked on `mock.lastCall` only; optionally `toHaveBeenCalledTimes(1)` and `groupKey: 'range:year'` on every option.
- 🟡 `:432` — an `expect` inside `beforeEach` as a precondition guard; style only.

### Pre-existing (not caused by this diff)
- `filters-range.component.ts:517-522` — no component spec covers the mid-keystroke rewrite of an out-of-range value; the blocking finding closes it for Year built.

### Verified OK
- Values match scenarios.md, traced through the code (Min 2024 → span {7,8}, `2010`, handle 7, `['2010-2025']`, `Year built: 2010+`; Max 1850 → {0,1}, `1900`, handle 1, `['1800-1900']`, `Year built: <1900`; clear Min → {0,4}, `''`, handle 0, Max `1980`, four buckets, `Year built: <1900 - 1980`).
- The assertions catch real regressions in `dropBounds`, `onBlur` nulling the other side, a kept stale `from`, and the `openEdge` rule.
- Typing key by key; the single `type(min, '')` is a clear. Hygiene clean (typed `vi.fn`, capture-then-assert, `data-testid` only, no skip). Delta conformance clean; spec-tamper CLEAN.

## round 2 · 2026-10-16T12:35:00Z · tree a2c8e4e868997db7aeda2809b0c2b15fc61a5801 · reviewer (fix delta)

### Repro re-check
- `filters-range.component.spec.ts:390` — fixed — `shown = typeKeys(…, '2024')` (`:392`) + `expect(shown).toEqual(['2', '20', '202', '2010'])` (`:398`); with `filters-range.component.ts:517-522` deleted the 4th keystroke reads `'2024'` and `:398` fails (mutant killed).

### Blocking (caused by this delta)
- None.

### Noted
- Max block (`:408-421`): `['1','18','185','1850']` holds (`isPrefix` below 1900), the 1900 comes from the blur clamp; the new «… on blur» title matches the component.
- The delta only adds assertions; nothing weakened, deleted or skipped. 41/41 green.
- Process: between the gate and this round the worktree spec was found reverted to HEAD (mtime 15:19:00, cause not identified — no stash, no reflog entry, no other session); restored byte-for-byte from `specs.red/files/…` (tree a2c8e4e86 = the gated tree, fe-check cache hit).
