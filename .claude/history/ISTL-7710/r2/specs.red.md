## round 1 · 2026-10-28T12:48:03+02:00
- src/app/shared/directives/preload-on-intent.directive.spec.ts — «Директива передає touchstart у стратегію через passive-слухач» (3 it, new top-level describe; existing blocks untouched). No stubs.
  - touchstart on control → preloadRoute x1 with FOO_ROUTE: RED, called 0 times (no touchstart listener).
  - null link: control touchstart counts 1, then go touchstart adds none: RED, 0 calls at the first assertion.
  - addEventListener spy sees ('touchstart', fn, {passive:true}): RED, no such call.
- Note: a first warm run reported a stale cached PASS (5 tests); FE_CHECK_NO_CACHE=1 gave the true red, and ac 3 was re-recorded FAIL.
