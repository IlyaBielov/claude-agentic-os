// OS-owned stylelint config — rules/scss-bem.md as checks, for `fe-check.sh <KEY> gate` only.
// The FE repo has no stylelint; this never touches its config. Every rule is a WARNING and the gate
// reports only lines the ticket added (lib/stylelint-diff.py), so a file that already used rem / calc
// keeps them without noise — the rule is «no NEW em/rem/calc()».
const BEM = '^[a-z][a-z0-9]*(?:-[a-z0-9]+)*(?:__[a-z0-9]+(?:-[a-z0-9]+)*)?(?:--[a-z0-9]+(?:-[a-z0-9]+)*)?$'

export default {
  customSyntax: 'postcss-scss',
  defaultSeverity: 'warning',
  rules: {
    // NEVER an ID or a raw tag selector in a component's SCSS (custom elements = Angular hosts, allowed)
    'selector-max-id': 0,
    'selector-max-type': [0, { ignore: ['custom-elements'], ignoreTypes: ['/^mat-/', '/^ng-/'] }],
    // block · block__element · block--modifier · block__element--modifier — never block__el__el
    'selector-class-pattern': [BEM, { resolveNestedSelectors: true, message: s => `«${s}» is not BEM (block__element--modifier, no nested elements)` }],
    // plain px only: no new em / rem / calc()
    'unit-disallowed-list': ['em', 'rem'],
    'function-disallowed-list': ['calc'],
  },
}
