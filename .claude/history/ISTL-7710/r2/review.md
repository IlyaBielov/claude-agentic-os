## round 1 · 2026-10-28T11:09:42Z · tree 573fc902cc9c0de44cdb9d24c60945db6c1d4bd3 · reviewer

Scope: delta on HEAD aaf28d0ad (preload-on-intent.directive.ts + spec); r1 code reviewed in history/ISTL-7710/r1/review.md. One reviewer — trivial diff (+57/−2), full panel over r1's 31 files would re-review shipped code.

### Blocking
- немає.

### Non-blocking
- `src/app/shared/directives/preload-on-intent.directive.spec.ts:155-166` — шпигун не перевіряє елемент (`mock.contexts`), на якому зареєстровано passive touchstart.
- `src/app/shared/directives/preload-on-intent.directive.ts:28` — відписку в DestroyRef жоден спек не фіксує.
- `src/app/shared/directives/preload-on-intent.directive.ts:22-27` — touchstart у зоні Angular → зайвий tick; як і host-слухачі, не регрес.
- CodeRabbit minor `src/app/core/preloading/flag-based-preloading.strategy.ts:157-185` — pump не перевіряє мережу перед load (код r1).

### Pre-existing
- `preload-on-intent.directive.spec.ts:142-152` — гілку `if (!url) return` окремо не зафіксовано.

### Settled
- unit-red UNPROVEN AC3 — ac-runs мав застарілий кешований PASS до RED; spec-author з FE_CHECK_NO_CACHE=1 отримав 3 assertion failures (specs.red.md); PASS-раунд → прийнято.
- CodeRabbit: READY, 0 critical · 0 major · 1 minor.
