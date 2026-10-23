# spec-author — rationale

## L-033
ISTL-7708 (2026-10-14): the RED spec for «`file` input removed» bound `[file]` in a host template. It
compiled on origin/main (the input still existed) and stopped compiling AOT the moment the implementer
removed the input — every spec in the suite failed, the implementer stopped, a «Спек» gate rewrote it via
`componentRef.setInput('file', …)` → NG0303. Moved out of Do 3 in exchange (no net growth):
- ISTL-7787: `type()` set `1960` in one event, so the per-keystroke clamp that turned the first `1` into
  `1900` (then `19009` → `2010`) stayed green — why typing specs assert the text after the last key.
- a separate tsc cost 28 s per run — why the runner's own type-check is relied on.
- the `until`/`sleep`/`pgrep` wait loop is how phases hung.
