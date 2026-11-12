#!/usr/bin/env bash
# tests/rule_scan-selftest.sh — ~1 s, temp git repo only: lib/rule_scan.py (fe-check lint's project-rule scan)
# flags each planted violation on an ADDED line and stays quiet on the rest. Run after touching rule_scan.py.
#   caught: deep-relative (from · import() · an untracked file) · effect-writes (patchState · signal .set ·
#           this.x.update · a multi-line callback) · inline-styles (`styles:` in @Component) · defer-error
#           (@defer + @placeholder without @error, in a .html and in an inline template)
#   quiet:  ../../ inside the same src/app/<dir> · an alias import · old violations on untouched lines ·
#           .set( on a Map · patchState outside an effect · effect( in a comment or a string · a spec file ·
#           `styles:` in a string or an object that is no component · @defer with @error · @defer alone ·
#           @defer in an HTML comment · an old @defer on an untouched line
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
R="$T/repo"
g() { git -C "$R" -c user.email=t@t -c user.name=t "$@"; }

mkdir -p "$R/src/app/shared/utils" "$R/src/app/pages/leads/x" && git init -q -b main "$R"
cat > "$R/src/app/shared/utils/old.ts" <<'EOF'
import { a } from '../../pages/leads/a';
export const keep = 1;
EOF
cat > "$R/src/app/pages/leads/x/store.ts" <<'EOF'
import { effect, signal } from '@angular/core';
export class S {
  count = signal(0);
  constructor() {
    effect(() => patchState(this, { old: 1 }));
  }
}
EOF
cat > "$R/src/app/pages/leads/x/old.html" <<'EOF'
@defer { <a-old /> } @placeholder { <p>…</p> }
EOF
g add -A && g commit -q -m base
BASE="$(g rev-parse HEAD)"

cat >> "$R/src/app/shared/utils/old.ts" <<'EOF'
import { b } from '../../pages/leads/b';
import { c } from '../../shared/c';
import { d } from '@modules/d';
export const lazy = () => import('../../core/e');
EOF
cat > "$R/src/app/shared/utils/new.ts" <<'EOF'
export { f } from '../../pages/leads/f';
EOF
cat > "$R/src/app/pages/leads/x/store.ts" <<'EOF'
import { effect, signal } from '@angular/core';
export class S {
  count = signal(0);
  readonly total = signal<number>(0);
  private cache = new Map<string, number>();
  constructor() {
    effect(() => patchState(this, { old: 1 }));
    effect(() => {
      this.cache.set('k', 1);
      // effect(() => this.count.set(9))
      const s = 'effect(() => count.set(1))';
      if (this.count() > 1) {
        this.count.set(2);
      }
      this.total.update((t) => t + 1);
    });
    effect(() =>
      patchState(this, { a: 1 }),
    );
    patchState(this, { outside: 1 });
  }
}
EOF
cat > "$R/src/app/pages/leads/x/store.spec.ts" <<'EOF'
import { z } from '../../../shared/z';
effect(() => patchState(store, { a: 1 }));
EOF
cat > "$R/src/app/pages/leads/x/card.component.ts" <<'EOF'
import { Component } from '@angular/core';
const hint = 'styles: none';
@Component({
  selector: 'app-card',
  template: `@defer { <b-heavy /> } @placeholder { <p>…</p> }`,
  styles: [`:host { display: block }`],
})
export class CardComponent {
  styles: string[] = ['map'];
}
@Component({ selector: 'app-one', template: '', styles: ['a'] })
export class OneComponent {}
EOF
cat > "$R/src/app/pages/leads/x/plain.ts" <<'EOF'
export const theme = {
  styles: ['a'],
};
EOF
cat >> "$R/src/app/pages/leads/x/old.html" <<'EOF'
@defer (on viewport) {
  <a-heavy [x]="{ a: 1 }" />
} @placeholder (minimum 200ms) {
  <div class="reserve"></div>
}
@defer { <c-ok /> } @placeholder { <p>…</p> } @error { <c-fallback /> }
@defer { <d-alone /> }
<!-- @defer { <e /> } @placeholder { <p></p> } -->
EOF
g add src/app/pages/leads/x/store.spec.ts   # staged, still counts as the worktree's diff

out="$(python3 -I "$HERE/../lib/rule_scan.py" "$R" "$BASE" src/app/shared/utils/old.ts src/app/shared/utils/new.ts \
  src/app/pages/leads/x/store.ts src/app/pages/leads/x/store.spec.ts src/app/pages/leads/x/card.component.ts \
  src/app/pages/leads/x/plain.ts src/app/pages/leads/x/old.html)"; rc=$?
has()  { grep -qxF "$1" <<<"$out" && ok "$2" || bad "$2 — missing «$1»"; }
hasnt() { grep -qF "$1" <<<"$out" && bad "$2 — unexpected «$1»" || ok "$2"; }

has "src/app/shared/utils/old.ts:3 — rules/code-naming-structure.md (deep-relative)" "deep-relative: from"
has "src/app/shared/utils/old.ts:6 — rules/code-naming-structure.md (deep-relative)" "deep-relative: import()"
has "src/app/shared/utils/new.ts:1 — rules/code-naming-structure.md (deep-relative)" "deep-relative: untracked file"
hasnt "old.ts:1 " "quiet: old violation on an untouched line"
hasnt "old.ts:4 " "quiet: ../../ within the same src/app/<dir>"
hasnt "old.ts:5 " "quiet: alias import"
has "src/app/pages/leads/x/store.ts:13 — rules/code-async-signals.md (effect-writes)" "effect-writes: signal .set"
has "src/app/pages/leads/x/store.ts:15 — rules/code-async-signals.md (effect-writes)" "effect-writes: this.x.update"
has "src/app/pages/leads/x/store.ts:18 — rules/code-async-signals.md (effect-writes)" "effect-writes: patchState, multi-line callback"
hasnt "store.ts:7 " "quiet: an old effect write on an untouched line"
hasnt "store.ts:9 " "quiet: Map .set"
hasnt "store.ts:10 " "quiet: effect( in a comment"
hasnt "store.ts:11 " "quiet: effect( in a string"
hasnt "store.ts:20 " "quiet: patchState outside an effect"
hasnt "store.spec.ts" "quiet: a spec file"
has "src/app/pages/leads/x/card.component.ts:6 — rules/code-component-patterns.md (inline-styles)" "inline-styles: styles: in @Component"
hasnt "card.component.ts:2 " "quiet: styles: inside a string"
hasnt "card.component.ts:9 " "quiet: a class field named styles"
has "src/app/pages/leads/x/card.component.ts:11 — rules/code-component-patterns.md (inline-styles)" "inline-styles: one-line decorator"
hasnt "plain.ts" "quiet: styles: in a file with no component"
has "src/app/pages/leads/x/card.component.ts:5 — rules/code-component-patterns.md (defer-error)" "defer-error: inline template"
has "src/app/pages/leads/x/old.html:2 — rules/code-component-patterns.md (defer-error)" "defer-error: .html, multi-line with params"
hasnt "old.html:1 " "quiet: an old @defer on an untouched line"
hasnt "old.html:7 " "quiet: @defer with @error"
hasnt "old.html:8 " "quiet: @defer with no @placeholder"
hasnt "old.html:9 " "quiet: @defer in an HTML comment"
[ $rc -eq 1 ] && ok "exit 1 on hits" || bad "exit $rc on hits"

g add -A && g commit -q -m next
python3 -I "$HERE/../lib/rule_scan.py" "$R" "$(g rev-parse HEAD)" src/app/shared/utils/old.ts src/app/pages/leads/x/store.ts >/dev/null \
  && ok "exit 0 when nothing is added" || bad "hits with nothing added"

echo "rule_scan selftest: $pass passed, $fail failed"
[ $fail -eq 0 ]
