
## round 1 · 2026-10-20T07:48:36Z
- src/app/shared/components/notices/notice/notice.component.spec.ts (new, own rows of AC5)
  - Book-a-call notice shows the success icon — red: NG0304 'app-svg-icons' is not a known element (template not migrated to app-icon)
  - Norm, warn and error notices show their own icon (x3) — red: same, no app-icon rendered
  - Close icon renders when close_icon is set (set + absent) — red: same NG0304 (norm template still uses app-svg-icons)
  - Facebook notice keeps its inline svg — guard, green (behavior already on main)
- hover scenario is verify-routed, not specced. `fe-check ac 5` not run: blocked by the missing lead-detail.component.spec.ts (another spec's job).

## round 2 · 2026-10-20T07:53:31Z
- src/app/shared/components/lead-components/lead-details-old/lead-detail/lead-detail.component.spec.ts (new, AC5)
  - stub: lead-detail.icons.ts — LEAD_DETAIL_ICON = {} (compile-only; implementer fills the map)
  - Basic field renders the grey symbol — red: no app-icon svg rendered (template still app-svg-icons)
  - Premium field (isPremium, isHiddenPremium) — red: same, no app-icon
  - Field without a premium drawing keeps the basic one — red: same
  - Unknown field renders no icon — guard, green (no app-icon on main either; text still rendered)
  - Every Game Mode detail field has a map entry (2 its) — red: map empty, 15 fields missing / 5 premiumIcon missing
- fe-check ac 5: FAIL on assertions.

## round 3 · 2026-10-20T08:40:00Z (fix round)
- src/app/shared/components/notices/notice/notice.component.spec.ts — removed the two `app-svg-icons` toBeNull asserts (the grep AC5 ★ counted the spec itself); positive `.notice__type app-icon` / href asserts kept. Stays green on the current code.
- src/app/pages/comping/comping-service/comping-service.component.spec.ts (new) — "Service without an icon renders no icon element": red on assertion (empty `<app-icon>` rendered when service unset); guard: the `service has an icon` it (green by design).
- src/app/shared/components/leads-filters/leads-filters.component.spec.ts — added "Filter field without an icon renders no icon element" (renders the real template, lead param `square_range`): red on assertion (`app-icon` present, `#undefined`). Green on origin/main only because main has no icon there at all.
- Neither file is in the AC5 spec map, so `fe-check ac 5` does not run them (ran green on the 2 mapped files); they were run red via `fe-check test`.
