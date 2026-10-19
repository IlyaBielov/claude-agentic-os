## round 1 · 2026-10-15 · tree d559053de · single reviewer (deletion diff: 153 files, +29/−6633, 7 modified)

### Blocking
- 🔴 `work/ISTL-7711/scenarios.md:55–61` — the MODIFIED requirement «Elements pinned to the bars ride with them» carried only the new scenario; `/dev-spec-sync` replaces a requirement block by name, so the 4 living scenarios (`specs/search-filters/spec.md:1683–1695`, ISTL-7767 provenance: «Compact bar rides with the header without a gap», «Floating pill rides with the bottom nav», «Keyboard focus on a riding control brings the bars back», «Pointer focus on a bar control does not reveal») would have been dropped silently — an undeclared spec regression. **RESOLVED at the review gate (main loop):** the 4 scenarios copied verbatim into the MODIFIED block; `scenarios-lint` CLEAN (7 requirements / 20 scenarios), `ac-status` CLEAN. No code change, no implement round.

### Non-blocking (recorded, not looped)
- 🟡 `src/app/core/services/hide-on-scroll.service.spec.ts:455–466` — the paired control `it` («inside the feedback call popup … still show the bars») duplicates the `it.each` row at :382–384. Redundant, harmless.
- 🟡 `src/app/pages/auth/signup/signup.component.ts:74–75` — `dialogService` and `sessionStorageService` are injected but unused (dead before this round; their only use was the commented handler). Out of the agreed scope.
- 🟡 `src/app/core/components/main/main.component.ts:701` — commented `CallRIntegrationComponent` now names a deleted class; deferred to the firebase round by plan Decision 3.

### Pre-existing
- 🟣 none in the touched code.

### Verified OK
- Every deleted basename (68), selector / pipe (53) and exported symbol (75) grepped across src/, angular.json, tsconfig*, the living specs and the e2e-tests repo — remaining hits are live twins or unrelated CSS classes.
- Duplicate pairs: live twins kept and resolve (`signup/components/signup-step-line` ← signup.component.ts:39; `signup/signup-phone` ← signup-flow-test-a/b/c; `shared/components/lead-checkout-upsell-lead-item` with 12 sub-components ← upsells-offer.ts:30, auth-signup-sidebar.ts:16).
- `buyers-routing.module.ts` `children: []` ≡ the previous comment-only array. `FOCUS_REVEAL` has one consumer (hide-on-scroll.service.ts:192). signup.component.ts: `exitIntentShown` / `EXIT_INTENT_SESSION_KEY` / `HostListener` have 0 remaining refs.
- Out of scope untouched: package.json, package-lock.json, angular.json, index.html, main.component.ts, main.routes.ts, tsconfig.json. No untracked files; dist/ ignored.
- Tree d559053de = the tree verify and ac-runs judged: suite 148 files / 1648 green, lint PASS, build:prod rc=0.

**Spec-tamper:** clean — final `hide-on-scroll.service.spec.ts` byte-identical to `specs.red/`; the deleted `micro-survey-widget.component.spec.ts` was accepted at the implement gate (plan step 5; `spec-tamper.sh accept` cannot record a deleted file — it will keep printing DELETED).
**Delta-conformance:** MODIFIED (search-filters:1680) and REMOVED (coupon-club-landing:307) both name existing requirements; conformance complete after the fix above.
**Coverage:** deleted-name greps · twin imports · 7 modified hunks read in full · signup leftovers · FOCUS_REVEAL consumers · out-of-scope diff · git status + ignores · tree hash vs ac-runs/verify · spec diff vs specs.red/ · living spec vs delta incl. spec-sync merge semantics.

## round 2 · 2026-10-15 · fix delta d559053de → c11290643 (2 files, −17) · single reviewer
### Blocking
- none caused by the delta.
### Noted
- signup.component.ts: no remaining reference to `dialogService` / `sessionStorageService` (ts, html); no spec, no subclass; `signup-flow-tests/a|b|c` use neither; both services are `providedIn: 'root'` with field-only setup — removing the injections drops no side effect.
- hide-on-scroll.service.spec.ts: only the duplicate paired-control `it` removed; the `it.each` row `'the feedback call popup'` (:382) and the RED scenario `it('should keep the bars hidden')` (:442–455) are intact.
- spec-tamper.md still lists the deleted `micro-survey-widget.component.spec.ts` (round 1, accepted; `accept` cannot re-freeze a deleted file).
**Spec-tamper (delta):** clean — the working spec is byte-identical to the re-frozen `specs.red/`.
**Coverage:** delta read in full · member/import refs in ts + html · subclass / harness search · service constructors · spec vs specs.red · `fe-check fix tsc suite` PASS on c11290643 (cached).
