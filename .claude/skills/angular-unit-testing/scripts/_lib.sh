#!/usr/bin/env bash
# _lib.sh — shared helpers for the angular-unit-testing skill scripts.
# Sourced, not executed. Repo-agnostic: everything is discovered at runtime so
# the whole skill folder is portable into any Angular workspace.
set -euo pipefail

# Walk up from $1 (default: $PWD) until an angular.json is found; print that dir.
find_ng_root() {
  local d="${1:-$PWD}"
  d="$(cd "$d" 2>/dev/null && pwd -P)" || return 1
  while [ "$d" != "/" ]; do
    [ -f "$d/angular.json" ] && { printf '%s\n' "$d"; return 0; }
    d="$(dirname "$d")"
  done
  return 1
}

# Classify an Angular source .ts file by its top-level decorator.
# Prints one of: component | service | pipe | directive | unknown
ng_kind() {
  local f="$1"
  grep -qE '^@Component\b|@Component\(' "$f" && { echo component; return; }
  grep -qE '^@Injectable\b|@Injectable\(' "$f" && { echo service; return; }
  grep -qE '^@Pipe\b|@Pipe\(' "$f" && { echo pipe; return; }
  grep -qE '^@Directive\b|@Directive\(' "$f" && { echo directive; return; }
  echo unknown
}

# Extract the first exported class name from a .ts file.
class_name() {
  grep -oE 'export class [A-Za-z0-9_]+' "$1" | head -1 | awk '{print $3}'
}

# Sibling spec path for a source file (foo.ts -> foo.spec.ts).
spec_of() { local f="$1"; echo "${f%.ts}.spec.ts"; }

# Print the workspace's primary project name (defaultProject, else first project
# that defines a test/test-cov target, else first project). Arg1 = ng root dir.
ng_project() {
  node -e '
    const j=require(process.argv[1]+"/angular.json");
    if (j.defaultProject) { console.log(j.defaultProject); process.exit(0); }
    const names=Object.keys(j.projects||{});
    const hasTest=n=>{const t=(j.projects[n].architect||j.projects[n].targets||{});return !!(t["test-cov"]||t.test);};
    console.log(names.find(hasTest) || names[0] || "");
  ' "${1:-$PWD}"
}

# Exit 0 if <project> defines <target> in angular.json. Args: root project target.
ng_has_target() {
  node -e '
    const j=require(process.argv[1]+"/angular.json");
    const p=j.projects[process.argv[2]]||{}; const t=p.architect||p.targets||{};
    process.exit(t[process.argv[3]] ? 0 : 1);
  ' "$1" "$2" "$3"
}

# Print the first attribute-selector token of a @Directive (e.g. [appHighlight] -> appHighlight).
# Empty if the directive has no attribute selector. Arg1 = source .ts file.
directive_attr() {
  # Flatten newlines first so a selector on the line after `selector:` is still matched.
  tr '\n' ' ' < "$1" \
    | grep -oE "selector:[[:space:]]*['\"][^'\"]+['\"]" | head -1 \
    | grep -oE '\[[a-zA-Z][a-zA-Z0-9_-]*' | head -1 | tr -d '['
}

# True if a path looks like a testable Angular source file (not a spec/d.ts/barrel/module).
is_source_ts() {
  case "$1" in
    *.spec.ts|*.d.ts|*/index.ts|*.module.ts) return 1 ;;
    *.ts) return 0 ;;
    *) return 1 ;;
  esac
}
