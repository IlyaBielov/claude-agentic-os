## Plan: ISTL-7789 · [СС] The feedback block should be placed at the bottom of the page — RE-PLAN (scroll-direction aware)

Binding decision (user, implement gate 2026-10-08, `research.md` user-context last entry): on desktop (≥992px) the `feedback-call-popup` on `/coupon-club` follows the scroll DIRECTION — scrolling DOWN it sticks to the TOP exactly as on `origin/main` (under the fixed header, `top: header + 24px`); scrolling UP it sticks to the BOTTOM of the viewport. Tablet/mobile fixed bar unchanged. The always-bottom build (round 1) is superseded.

### Scope
- Files to modify (worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7789`):
  - `src/app/pages/coupon-club/components/feedback-call-popup/feedback-call-popup.component.ts` — NEW TS seam: a passive, rAF-throttled window-scroll listener outside the zone → `direction` signal → `isStuckToBottom` computed + a `carryOffset` signal published as `--fcp-carry` on the host (re-anchors the card at every direction flip, Decision 1). Teardown via `DestroyRef`.
  - `.../feedback-call-popup.component.html` — `#card` template ref on the `aside` + `[class.feedback-call-popup--bottom]="isStuckToBottom()"`.
  - `.../feedback-call-popup.component.scss` — partial REVERT of the bottom-pin diff + the new modifier + a spacer pseudo-element. Keep: `padding-bottom: var(--padding-xl)` on `:host` and `padding-bottom: 0` in the ≤991 block. Revert: `display: flex; flex-direction: column; justify-content: flex-end` → `display: block`; card `bottom: var(--padding-xl)` → `top: calc(var(--header-height, 80px) + var(--padding-xl))` (origin/main value). Add: `:host::before` spacer, `&--bottom` modifier, ≤991 spacer reset.
  - `.../feedback-call-popup.component.spec.ts` — 4 new unit scenarios (spec-author, step 4).
  - `.claude/e2e/coupon-club-landing/ISTL-7789.pending.spec.ts` — reworked at step 6: the whole `Persistent on-screen positioning` describe (4 existing + 2 new e2e scenarios). Current bottom-pin assertions in «Desktop pinning» and «The invisible rail» are wrong for this build; the strengthened «Mobile bottom bar» and the carried «Design-position overlap» stay.
- Files to read for context (no change):
  - `src/app/core/services/hide-on-scroll.service.ts` — the app's only scroll-direction tracker (`body.bars-hidden`), provided by `MainComponent` (`main.component.ts:107`), rAF-throttled passive listener outside the zone (:58-76), 10px threshold (:12, :124-125), disabled on ≥1200px and reset on desktop scroll (:137-141, :108-111), no signal. Reused as the PATTERN (and its spec recipe `hide-on-scroll.service.spec.ts:28-66`), not as a dependency — Decision 2.
  - `src/app/pages/coupon-club/coupon-club.component.ts:70-115` — rail top `--cc-side-rail-top` via ResizeObserver → signal outside the zone → host style binding (`coupon-club.component.html:1`); `main.ts:16` `provideZoneChangeDetection()` default `ignoreChangesOutsideZone: false`.
  - `src/app/pages/coupon-club/coupon-club.component.scss:1-12` — `.coupon-club` `position: relative; overflow: clip`.
  - `src/app/core/components/header-new/header-new.component.scss:13-22` — header fixed, z 999; `src/assets/css/_variables.scss:127` `--header-height: 80px` → T = 104px.
  - `src/assets/scss/_tokens.scss:10` `--padding-xl: 24px` desktop.
  - `src/app/pages/subscription2/coupon-club-dialog/coupon-club-dialog.component.html:1` — the shell also mounts inside a MatDialog; window scroll never fires there (Out of scope).
  - `.claude/e2e/coupon-club-landing/coupon-club-landing.spec.ts:78-141, 148-186, 188-226, 228-274, 331-360`.
- Acceptance criteria → change (no Jira AC):
  - AC1 (user — implement gate 2026-10-08) «desktop: scroll down → sticks to the top as on main; scroll up → sticks to the viewport bottom» → TS direction state + SCSS modifier `feedback-call-popup--bottom { top: auto; bottom: var(--padding-xl) }`; default = origin/main top-sticky.
  - AC2 (user) «tablet/mobile bar unchanged» → ≤991 keeps fixed host / static card and neutralises the spacer (`:host::before { display: none }`).
  - AC3 (living spec, inherited) «never above the header · never intercepts clicks outside the card · right edge tracks the 1020px benefits container» → rail untouched.
  - AC4 (user — plan gate 2026-10-08, rest anchor KEPT) «at first paint the card rests 20px above the hero benefits block and never covers a plan CTA» → initial direction `down` → first paint identical to origin/main.
- Out of scope: `micro-survey-widget`; `HideOnScrollService` and the mobile bars; the landing's rail measurement; the card's look/copy/dismissal; the legacy landing; the subscription2 `coupon-club-dialog` host (keeps today's top-sticky); retirement of the superseded «Design-position overlap» scenario (`/dev-spec-sync`); a near-top "return to rest anchor" rule (Open question 1).

### Steps
1. SCSS `:host` — `display: flex/column/flex-end` → `display: block`; keep `padding-bottom: var(--padding-xl)`. Add `:host::before { content: ''; display: block; height: var(--fcp-carry, 0px); }` — the spacer that moves the card's natural position without shrinking the sticky constraint box (Risk 1: neither `margin-top` on the card nor `padding-top` on the host is safe). Rewrite the rail comment. No ticket keys.
2. SCSS `.feedback-call-popup` — restore `top: calc(var(--header-height, 80px) + var(--padding-xl))`; add `&--bottom { top: auto; bottom: var(--padding-xl); }`. Keep `position: sticky; pointer-events: auto`. In the ≤991 block add `:host::before { display: none; }`. No transition on the flip.
3. TS — `inject(NgZone)`, `inject(DestroyRef)`, `viewChild<ElementRef<HTMLElement>>('card')`; `direction = signal<'down' | 'up'>('down')`; `isStuckToBottom = computed(() => direction() === 'up')`; `carryOffset = signal(0)`; `carryOffsetStyle = computed(() => \`${carryOffset()}px\`)`; host `'[style.--fcp-carry]': 'carryOffsetStyle()'`. Constructor: `const view = this.document.defaultView; if (!view) return;`; `zone.runOutsideAngular(() => view.addEventListener('scroll', onScroll, { passive: true }))`; `onScroll` coalesces into one `requestAnimationFrame`; `update()`: `y = view.scrollY`; first call stores `lastY`; `|y − lastY| < 10 → return` (lastY not updated); `next = y > lastY ? 'down' : 'up'; lastY = y`; on change: if the card exists `carryOffset.set(max(0, round(card.top − host.top)))`; `direction.set(next)`. `destroyRef.onDestroy`: remove listener, cancel pending frame. No width gate in TS (CSS neutralises ≤991).
4. HTML — `<aside #card class="feedback-call-popup" [class.feedback-call-popup--bottom]="isStuckToBottom()" …>`.
5. Unit spec (step 4, spec-author) — 4 scenarios; recipe `hide-on-scroll.service.spec.ts:59-68` (rAF as microtask, `Object.defineProperty(window, 'scrollY')`, `window.dispatchEvent(new Event('scroll'))`, restore in `afterEach`), then `detectChanges` / `whenStable`; rects via `vi.spyOn(el, 'getBoundingClientRect')`.
6. `/dev-e2e` (step 6) — rewrite `ISTL-7789.pending.spec.ts`: 6 tests under `Requirement: Persistent on-screen positioning`. `scrollBy(0, ±100)` steps + `waitForFunction` on `scrollY` + two rAF waits per step. Geometry 1440×900 (T = 104, Vb = 876): down sweep → origin/main numbers; up-steps from the end: bottom = min(prev.bottom + 100, Vb) until 876; then down-steps: top = max(prev.top − 100, T) until 104.

### Decisions
- Flip semantics: CARRY, not JUMP — chose «at the flip the card stays where it is (its in-flow position is re-anchored via the spacer) and the new edge engages only when the scroll brings it there» over «class flip → the card teleports top↔bottom on every reversal»: pure CSS sticky can't serve both edges from one natural position; the jump flashes a ~250px card across ~500px on a small trackpad reversal and can't be eased (sticky offsets aren't animatable); carry needs no transition and is deterministic under instant `scrollTo`. · B would change: ~6 fewer TS lines, a visible teleport at each reversal, «A direction change never jumps the card» becomes REMOVED, threshold ≫ 10px needed for jitter.
- Direction source: component-local listener — over exposing a `direction` signal from `HideOnScrollService` (gated to <1200px, resets on desktop scroll, forced-visible semantics wrong here, 280-line spec would change). · B would change: one shared listener, a core-service diff + spec rework, a `MainComponent`-provided dependency the dialog host must provide.
- Sheet-end inset KEPT at 24px (`padding-bottom` on the rail) — over origin/main's flush parking: same inset as the bottom pin, no 24px hop at the page end. · B would change: −2 SCSS lines, a 24px hop in up mode.

### Risks
- Sticky constrains the MARGIN box to the containing block's CONTENT box → `margin-top`/`padding-top` carry would forbid the upward shift; the `::before` spacer is the only safe form. The e2e «Scrolling up…» fails loudly otherwise; the implementer must not "simplify" it into a margin.
- Signal writes outside the zone (rAF) rely on the hybrid scheduler (`main.ts:16`), precedent `coupon-club.component.ts:108`; at a flip the carry may be off by one frame's scroll delta (≤ ~20px) — manual row checks flicker.
- Page-end corner: collapsing an FAQ row with the card parked can leave the carried position below the rail until the next flip / scroll clamp. Accepted, not asserted.
- Returning to scrollY≈0 in up mode leaves the card pinned at the viewport bottom → at 1440×900 it covers the third plan CTA until the user scrolls down (first paint unaffected) — Open question 1.
- Promoted «Desktop pinning» and «Invisible rail» stay green on this branch (all-down sweeps); the CURRENT pending file (bottom-pin contract) is red on this build until step 6 rewrites it.
- Short desktop viewports (< ~360px tall): the card goes under the header in up mode — unasserted corner.
- No data dependency → no `stl-dev` read. No Figma node.

### Measurement
measure: not needed — one lazy component on `/coupon-club`, one passive listener; no first-load path touched.

Сценарії і spec map → work/ISTL-7789/scenarios.md

### Open questions (block implementation until answered)
- [x] (resolved at the plan gate 2026-10-08: uniform rule, no near-top reset) Near the page TOP after scrolling up: the plan applies the rule uniformly, so arriving back at scrollY≈0 in up mode leaves the card pinned at the viewport bottom — at 1440×900 that covers the third hero plan card's CTA until the user scrolls down or dismisses. Alternative: a near-top reset (y ≤ 60 → top mode, carry 0 → the card returns to its rest anchor, a ~66px hop). Recommended: uniform rule, no reset.

## Brief
- **Orientation:** `work/ISTL-7789/research.md` — `digest` · `user-context` (the LAST entry is binding: direction-aware sticky; earlier "sticky-bottom always" is superseded).
- **Binding rules:** `scss-bem.md` · `naming-structure.md` · `figma.md` · `component-patterns.md` · `angular-conventions.md` · `async-signals.md` · `typescript.md` · `accessibility.md` · `forms-data.md` (ts glob only) · `domain-knowledge.md` (`**/*coupon*/**`) · `verify-design.md` · `tdd-bdd.md`.

### Index
Worktree `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7789`:
- `src/app/pages/coupon-club/components/feedback-call-popup/feedback-call-popup.component.scss` — rail `:host` (:10-28, current diff: flex column :13-15, `padding-bottom` :16), card sticky (:50-56), ≤991 block (:142-155, `padding-bottom: 0` :153), `bars-hidden` (:165-173)
- `src/app/pages/coupon-club/components/feedback-call-popup/feedback-call-popup.component.ts:9` `FeedbackCallPopupComponent`; `dismiss()` :34 (localStorage `stl-cc-feedback-call-dismissed`)
- `src/app/pages/coupon-club/coupon-club.component.html:1` root + `--cc-side-rail-top` · `:29` `<app-feedback-call-popup />`
- `src/app/pages/coupon-club/coupon-club.component.ts:70-115` rail-top measurement (outside-zone signal precedent :108)
- `src/app/pages/coupon-club/coupon-club.component.scss:1-12` `overflow: clip`
- `src/app/core/services/hide-on-scroll.service.ts:12,58-76,108-111,124-125,137-141` · spec recipe `hide-on-scroll.service.spec.ts:28-68`
- `src/app/core/components/main/main.component.ts:107` provides HideOnScrollService
- `src/app/core/components/header-new/header-new.component.scss:13-22` · `src/assets/css/_variables.scss:127` · `src/assets/scss/_tokens.scss:10`
- `src/main.ts:16` `provideZoneChangeDetection()`
- `src/app/pages/subscription2/coupon-club-dialog/coupon-club-dialog.component.html:1` dialog mount
- claude-db: `FeedbackCallPopupComponent` ← `CouponClubComponent` (imports + template) only
- e2e: `.claude/e2e/coupon-club-landing/coupon-club-landing.spec.ts:78-141` desktop pinning · `:148-186` overlap · `:188-226` mobile bar · `:228-274` invisible rail · `:331-360` resting CTA · pending `ISTL-7789.pending.spec.ts`

### Amendment — verify gate 2026-10-08 (user: «Швидко з'їжджає»)
Decision 1 (CARRY) is replaced: on a direction flip the card goes to the newly active edge at once and GLIDES there.
- TS `update()` on a flip: read the card rect (old top), compute the TARGET carry instead of the current offset — up: `innerHeight − inset − cardHeight − hostTop`; down: `headerHeight + inset − hostTop` (resolve `--header-height` / `--padding-xl` from computed style, fallback 80 / 24) — clamp to `[0, railContentHeight − cardHeight]` (rail content = host clientHeight − its padding-bottom), set carry + direction; after the DOM update (next rAF / `afterNextRender`) read the new top and run a FLIP: `card.animate([{ transform: translateY(old − new) }, { transform: 'none' }], { duration: 250, easing: 'ease-out' })` — skipped when `matchMedia('(prefers-reduced-motion: reduce)')` matches or `animate` is unavailable (jsdom). Cancel a running glide on destroy and when a new flip starts.
- SCSS unchanged in shape (spacer stays the mechanism); no CSS transition.
- Contract changes in `scenarios.md`: requirement text; «Scrolling up pins…» (pins after the first settled step); «A direction change never jumps the card» → «A direction change glides the card to the new edge»; unit «The flip re-anchors the card where it stands» → «The flip re-anchors the card at the new edge».
