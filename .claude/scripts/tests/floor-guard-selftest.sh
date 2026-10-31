#!/usr/bin/env bash
# tests/floor-guard-selftest.sh — ~2 s, temp git repo only: floor-guard.sh catches every category planted in a
# ticket's diff and stays quiet on what is not a loosening. Run after touching floor-guard.sh / lib/floor_guard.py.
#   caught: eslint-disable · ts-expect-error · coverage-ignore · any · swallowed-error (a line, a block) · todo
#           · not-implemented
#           · tsconfig (strict off) · eslint-config (rule → off) · budgets (raised) · coverage (new exclude)
#           · an untracked file's line
#   quiet:  a moved line · a removed eslint-disable · a lowered budget · a spec's .skip / any · a comment-only
#           `any` · @ts-ignore (eslint's) · the same tree twice (no second round)
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
R="$T/repo"; OUT="$T/floor-guard.md"
g() { git -C "$R" -c user.email=t@t -c user.name=t "$@"; }

mkdir -p "$R/src/app" && git init -q -b main "$R"
cat > "$R/src/app/a.ts" <<'EOF'
export const keep = 1;
// eslint-disable-next-line no-console
console.log('moved');
export function old(): void {
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  const unused = 1;
}
EOF
cat > "$R/tsconfig.json" <<'EOF'
{
  // comments are fine here
  "compilerOptions": { "strict": true, "noImplicitReturns": true, },
  "angularCompilerOptions": { "strictTemplates": true }
}
EOF
cat > "$R/angular.json" <<'EOF'
{ "projects": { "app": { "architect": {
  "build": { "configurations": { "production": { "budgets": [
    { "type": "initial", "maximumWarning": "2500kb", "maximumError": "3mb" },
    { "type": "anyComponentStyle", "maximumWarning": "100kb", "maximumError": "1mb" } ] } } },
  "test": { "options": { "coverageExclude": ["src/main.ts"] } } } } } }
EOF
cat > "$R/eslint.config.js" <<'EOF'
module.exports = [{ rules: {
  '@typescript-eslint/ban-ts-comment': 'error',
  'no-console': 'error',
} }];
EOF
echo "export const spec = 1;" > "$R/src/app/a.spec.ts"
g add -A && g commit -qm base && g update-ref refs/remotes/origin/main HEAD

# ── the ticket's changes ───────────────────────────────────────────────────────────────────────────
cat > "$R/src/app/a.ts" <<'EOF'
export const keep = 1;
export function old(): void {
  const unused = 1;
}
export const x = (y as any).z;
export function f(a: any): void {}
// a comment that says : any is not code
// @ts-expect-error the lib types are wrong
const z: number = 'q';
/* v8 ignore next */
// TODO remove after the release
export const g = () => { throw new Error('Not implemented yet'); };
// @ts-ignore eslint refuses this one itself
// eslint-disable-next-line @typescript-eslint/no-explicit-any
export const h = this.http.get('/x').pipe(catchError(() => of(null)));
export const k = this.http.get('/y').pipe(
  catchError(() => {
    this.cache = null;
    return of([] as Item[]);
  }),
);
export const l = this.http.get('/z').pipe(
  catchError(() => {
    this.cache = null;
    return throwError(() => new Error('x'));
  }),
);
EOF
mkdir -p "$R/src/app/b"
cat > "$R/src/app/b/b.ts" <<'EOF'
// eslint-disable-next-line no-console
console.log('moved');
EOF
cat > "$R/tsconfig.json" <<'EOF'
{
  "compilerOptions": { "strict": false, "noImplicitReturns": true },
  "angularCompilerOptions": { "strictTemplates": true }
}
EOF
cat > "$R/angular.json" <<'EOF'
{ "projects": { "app": { "architect": {
  "build": { "configurations": { "production": { "budgets": [
    { "type": "initial", "maximumWarning": "2600kb", "maximumError": "3mb" },
    { "type": "anyComponentStyle", "maximumWarning": "90kb", "maximumError": "1mb" } ] } } },
  "test": { "options": { "coverageExclude": ["src/main.ts", "src/app/b/**"] } } } } } }
EOF
cat > "$R/eslint.config.js" <<'EOF'
module.exports = [{ rules: {
  '@typescript-eslint/ban-ts-comment': 'off',
  'no-console': 'error',
} }];
EOF
printf 'export const spec = 1;\nit.skip("x", () => { const q: any = 1; });\n' > "$R/src/app/a.spec.ts"
echo "export const u = (1 as any);" > "$R/src/app/untracked.ts"
g add src/app/b   # staged, the rest unstaged, untracked.ts untracked — the tree as it is on disk

out="$(FLOOR_GUARD_WT="$R" FLOOR_GUARD_OUT="$OUT" bash "$S/check/floor-guard.sh" TEST-1)"
has()  { if grep -qF -- "$2" <<<"$out"; then ok "$1"; else bad "$1 — no «$2» in:"$'\n'"$out"; fi; }
hasnt(){ if grep -qF -- "$2" <<<"$out"; then bad "$1 — «$2» should not be there"; else ok "$1"; fi; }

has   "any: as any"                       '- any `src/app/a.ts:5`'
has   "any: a parameter"                  '- any `src/app/a.ts:6`'
hasnt "any: a comment-only line"          '`src/app/a.ts:7`'
has   "ts-expect-error"                   '- ts-expect-error `src/app/a.ts:8`'
has   "coverage-ignore"                   '- coverage-ignore `src/app/a.ts:10`'
has   "todo"                              '- todo `src/app/a.ts:11`'
has   "not-implemented"                   '- not-implemented `src/app/a.ts:12`'
hasnt "@ts-ignore is eslint's"            '`src/app/a.ts:13`'
has   "eslint-disable"                    '- eslint-disable `src/app/a.ts:14`'
has   "swallowed-error"                   '- swallowed-error `src/app/a.ts:15`'
has   "swallowed-error, a block"          '- swallowed-error `src/app/a.ts:17`'
hasnt "a block that rethrows is not"      '`src/app/a.ts:23`'
hasnt "a moved eslint-disable"            'src/app/b/b.ts'
hasnt "a removed eslint-disable is silent" 'no-unused-vars'
has   "tsconfig: strict true → false"     'compilerOptions.strict: true → false'
hasnt "tsconfig: an unchanged strict key" 'noImplicitReturns'
has   "eslint-config: a rule → off"       '@typescript-eslint/ban-ts-comment → off'
has   "budgets: raised"                   'maximumWarning: 2500kb → 2600kb'
hasnt "budgets: lowered is silent"        '100kb'
has   "coverage: a new exclude"           'coverageExclude + src/app/b/**'
has   "an untracked file"                 '- any `src/app/untracked.ts:1`'
hasnt "a spec is spec-tamper's"           'a.spec.ts'
has   "verdict"                           'NEEDS-DECISION (floor: 14)'
rounds1="$(grep -c '^## round' "$OUT")"
out="$(FLOOR_GUARD_WT="$R" FLOOR_GUARD_OUT="$OUT" bash "$S/check/floor-guard.sh" TEST-1)"
if [ "$(grep -c '^## round' "$OUT")" = "$rounds1" ]; then ok "the same tree twice → no second round"; else bad "a second round on the same tree"; fi
has   "the repeat still prints the verdict" 'NEEDS-DECISION (floor: 14)'

# a clean ticket: a clone of the base (its origin/main is the base commit), nothing changed
git clone -q "$R" "$T/clean"
out="$(FLOOR_GUARD_WT="$T/clean" FLOOR_GUARD_OUT="$OUT" bash "$S/check/floor-guard.sh" TEST-1)"
has   "a clean tree"                      'READY: floor clean'
has   "a clean round is written"          '## round 2 '

echo
echo "floor-guard selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
