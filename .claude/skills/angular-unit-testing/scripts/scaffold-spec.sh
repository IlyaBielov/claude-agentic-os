#!/usr/bin/env bash
# scaffold-spec.sh <source-file.ts> [--force]
# Emit a Vitest-native Angular 22 sibling *.spec.ts next to a source file, with the
# correct boilerplate for its kind: components → testing-library (render/screen/userEvent),
# services/stores → TestBed.inject, pipes → new Pipe(), directives → host component.
# Runner target: @angular/build:unit-test (Vitest). NO Jasmine, NO fakeAsync.
# Idempotent: refuses to overwrite an existing spec unless --force.
set -euo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_lib.sh
. "$SDIR/_lib.sh"

SRC="${1:?usage: scaffold-spec.sh <source-file.ts> [--force]}"
FORCE="${2:-}"
[ -f "$SRC" ] || { echo "ERROR: no such file: $SRC" >&2; exit 1; }
is_source_ts "$SRC" || { echo "ERROR: $SRC is not a testable source .ts" >&2; exit 1; }

SPEC="$(spec_of "$SRC")"
[ -f "$SPEC" ] && [ "$FORCE" != "--force" ] && { echo "SKIP: spec exists ($SPEC). Use --force to overwrite." >&2; exit 0; }

KIND="$(ng_kind "$SRC")"
CLASS="$(class_name "$SRC")"
[ -n "$CLASS" ] || { echo "ERROR: no exported class found in $SRC" >&2; exit 1; }
# Attribute-directive selector (e.g. appHighlight) for the directive host template; empty otherwise.
CLASS_ATTR="$([ "$KIND" = directive ] && directive_attr "$SRC" || true)"
if [ -n "$CLASS_ATTR" ]; then
  DIR_HINT="// Host applies the directive via its attribute selector: [${CLASS_ATTR}]."
else
  DIR_HINT="// ⚠ ${CLASS} has no attribute selector detected — edit the host template below so the directive actually applies, else By.directive() finds 0 elements."
fi
# import path from spec back to source = ./<basename without .ts>
IMP="./$(basename "${SRC%.ts}")"

gen_service() {
cat <<EOF
import { TestBed } from '@angular/core/testing';
import { ${CLASS} } from '${IMP}';

describe('${CLASS}', () => {
  let service: ${CLASS};

  beforeEach(() => {
    TestBed.configureTestingModule({});
    service = TestBed.inject(${CLASS});
  });

  it('should be created', () => {
    expect(service).toBeTruthy();
  });

  // Example: stub a dependency with a Vitest mock (typed as Mocked<T>)
  // import { Mocked } from 'vitest';
  // const depStub: Mocked<Dep> = { doThing: vi.fn() };
  // TestBed.configureTestingModule({ providers: [{ provide: Dep, useValue: depStub }] });
  // afterEach(() => depStub.doThing.mockClear());
});
EOF
}

gen_component() {
cat <<EOF
import { render, screen } from '@testing-library/angular';
import userEvent from '@testing-library/user-event';
import { ${CLASS} } from '${IMP}';

// Black-box: query by role/data-testid, drive with userEvent, assert the DOM — never reach into
// the component instance or call its methods. See references/philosophy.md + components.md.
describe('${CLASS}', () => {
  describe('When it is rendered', () => {
    it('should render its default content', async () => {
      await render(${CLASS});
      // expect(screen.getByRole('heading', { name: /.../i })).toBeInTheDocument();
      expect(screen).toBeTruthy();
    });
  });

  // Signal inputs via inputs:, output() emitters via on:
  // describe('When base price exceeds the tier', () => {
  //   it('should render the discounted cost', async () => {
  //     const emitted = vi.fn();
  //     await render(${CLASS}, { inputs: { rawPrice: 1200 }, on: { changed: emitted } });
  //     const user = userEvent.setup();
  //     await user.click(screen.getByTestId('buy'));   // always await interactions
  //     expect(emitted).toHaveBeenCalledExactlyOnceWith(...);
  //   });
  // });
});
EOF
}

gen_pipe() {
cat <<EOF
import { ${CLASS} } from '${IMP}';

// Pure pipe: plain function — no TestBed needed.
// If this pipe injects dependencies, switch to TestBed.runInInjectionContext(() => new ${CLASS}()).
describe('${CLASS}', () => {
  const pipe = new ${CLASS}();

  it('create an instance', () => {
    expect(pipe).toBeTruthy();
  });

  it('transforms input', () => {
    // expect(pipe.transform('abc')).toBe('Abc');
  });
});
EOF
}

gen_directive() {
cat <<EOF
import { Component } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { DebugElement } from '@angular/core';
import { ${CLASS} } from '${IMP}';

// Attribute/structural directives are tested through a host component.
${DIR_HINT}
@Component({
  imports: [${CLASS}],
  template: \`<div ${CLASS_ATTR:-}>host</div>\`,
})
class TestHost {}

describe('${CLASS}', () => {
  let fixture: ComponentFixture<TestHost>;
  let des: DebugElement[];

  beforeEach(async () => {
    fixture = TestBed.createComponent(TestHost);
    await fixture.whenStable();
    des = fixture.debugElement.queryAll(By.directive(${CLASS}));
  });

  it('applies to host element(s)', () => {
    expect(des.length).toBeGreaterThan(0);
    // expect(des[0].nativeElement.style.backgroundColor).toBe('yellow');
  });
});
EOF
}

case "$KIND" in
  service)   gen_service   > "$SPEC" ;;
  component) gen_component > "$SPEC" ;;
  pipe)      gen_pipe      > "$SPEC" ;;
  directive) gen_directive > "$SPEC" ;;
  *) echo "ERROR: could not classify $SRC (no @Component/@Injectable/@Pipe/@Directive)." >&2; exit 1 ;;
esac

echo "WROTE ($KIND): $SPEC"
echo "▲ Fill in real assertions — a bare toBeTruthy() spec should not be committed."
