# lint-tools.sh — sourced by fe-check.sh (step_lint) and merge-to-dev.sh (run_lint). A file nobody changed keeps
# its lint verdict — unless the lint toolchain moved; then every file is re-judged and src/ is the delta (L-064, L-068).
lint_tools() {   # <repo> [<rev>] → "<name> <version>" of every lint tool the lock installs (no <rev>: the working tree)
  { if [ -n "${2:-}" ]; then git -C "$1" show "$2:package-lock.json"; else cat "$1/package-lock.json"; fi; } 2>/dev/null | node -e '
    let p = {}; try { p = JSON.parse(require("fs").readFileSync(0, "utf8")).packages || {}; } catch {}
    const re = /^node_modules\/(eslint|prettier|@eslint\/[^/]+|typescript-eslint|angular-eslint|@angular-eslint\/[^/]+|@typescript-eslint\/[^/]+|eslint-(plugin|config)-[^/]+)$/;
    for (const [k, v] of Object.entries(p)) if (re.test(k)) console.log(k.slice(13), v.version);' | sort
}
lint_tool_moved() {   # <repo> <from> [<to>] → exit 0 when the lint tools or their config differ (no <to>: the working tree)
  # grep without -q reads the whole list: an early exit would SIGPIPE git and, under the callers' pipefail, read as «no match»
  git -C "$1" diff --name-only "$2" ${3:+"$3"} | grep -E '(^|/)(eslint\.config\.[cm]?[jt]s|\.eslintrc[^/]*|\.prettierrc[^/]*|prettier\.config\.[cm]?js)$' >/dev/null \
    || ! cmp -s <(lint_tools "$1" "$2") <(lint_tools "$1" "${3:-}")
}
