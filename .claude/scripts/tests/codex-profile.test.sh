#!/usr/bin/env bash
# tests/codex-profile.test.sh — ~3 s, a temp workspace only, NO model and NO Codex limit: the allowlist of
# codex/lib/codex-profile.sh run through `codex sandbox` — the very `-c` arguments codex-run.sh hands `codex exec`.
# Run it after touching the profile, roles.tsv, or after a Codex CLI update.
#   1. a role sees its dirs: the input dir, the FE worktree (files, `git diff origin/main...HEAD` and
#      `git grep --untracked` through the shared .git), the BE through `git --git-dir=<be>/.git show origin/dev:<f>`
#   2. it does not see: the BE working tree, work/<KEY>/ beside the input dir (research.md), .claude/ beside rules
#      (the secrets file, browser/), any file of the home directory (~/.ssh, ~/.codex); critic-plan does not see .claude/rules, review-logic does
#   3. a write never reaches the disk; there is no network
#   4. a bad key / an unknown role / a missing worktree is an ERROR, not an empty profile
# No codex binary → `SKIP:` and exit 0 (the flow then runs without Codex anyway).
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
command -v codex >/dev/null || { echo "SKIP: codex is not installed"; exit 0; }
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
W="$T/ws"; RULES="$T/ws/.claude/rules"; K=TEST-1; WT="$W/.worktrees/$K"; IN="$W/.claude/work/$K/.round/codex-in"
g() { git -c user.email=t@t -c user.name=t "$@"; }
mkdir -p "$W/fe/src" "$W/be/src" "$W/.claude/rules" "$W/.claude/browser" "$IN" "$W/.worktrees"
g -C "$W/fe" init -q -b main; printf 'export const base = 1\n' > "$W/fe/src/a.ts"
g -C "$W/fe" add -A; g -C "$W/fe" commit -q -m base; g -C "$W/fe" update-ref refs/remotes/origin/main HEAD
g -C "$W/fe" worktree add -q -b feature/TEST-1 "$WT" main
printf 'export const base = 2 // changed-by-ticket\n' > "$WT/src/a.ts"; g -C "$WT" commit -q -am change
printf 'export const fresh = "untracked-marker"\n' > "$WT/src/new.ts"
g -C "$W/be" init -q -b dev; printf 'handler-on-dev\n' > "$W/be/src/h.js"; printf 'BE_TOKEN=tree-secret\n' > "$W/be/local.conf"
g -C "$W/be" add src/h.js; g -C "$W/be" commit -q -m be; g -C "$W/be" update-ref refs/remotes/origin/dev HEAD
printf 'slack-private\n' > "$W/.claude/work/$K/research.md"; printf 'the plan\n' > "$IN/plan.md"
printf 'os-secret\n' > "$W/.claude/secrets.conf"; printf 'login-state\n' > "$W/.claude/browser/state.json"
printf 'a rule\n' > "$RULES/r.md"

export CODEX_WS="$W" ISTL_BE_DIR="$W/be" ISTL_MONO_DIR="$W/none"
# shellcheck source=/dev/null
. "$S/codex/lib/codex-profile.sh"
# sb <role> <shell snippet> → stdout+stderr of the snippet under the role's profile; the exit code is the snippet's
sb() { local role=$1; shift; codex_args "$K" "$role" || return 99
  (cd "$IN" && timeout 30 codex sandbox "${CODEX_ARGS[@]}" -P istl -- bash -c "$1" 2>&1); }
sees()   { local o; if o=$(sb "$2" "$3") && grep -qF -- "$4" <<<"$o"; then ok "$1"; else bad "$1 — got: $(printf '%s' "$o" | head -3 | tr '\n' '|')"; fi; }
blind()  { local o; if o=$(sb "$2" "$3") && [ -n "$o" ]; then bad "$1 — readable: $(printf '%s' "$o" | head -2 | tr '\n' '|')"; else ok "$1"; fi; }

# the sandbox itself must work here, else every «blind» below would pass for the wrong reason
o=$(sb critic-plan 'echo sandbox-alive'); [ "$o" = sandbox-alive ] || { echo "  FAIL the sandbox does not start: $o"; echo "codex-profile: 0 passed · 1 failed"; exit 1; }

echo "1. what a role sees"
sees "the input dir"                         critic-plan  "cat '$IN/plan.md'"                                   "the plan"
sees "a worktree file"                       critic-plan  "cat '$WT/src/a.ts'"                                  "changed-by-ticket"
sees "git diff origin/main...HEAD"           critic-plan  "git -C '$WT' diff origin/main...HEAD -- src/a.ts"   "+export const base = 2"
sees "git grep --untracked"                  critic-plan  "git -C '$WT' grep -n --untracked untracked-marker"   "src/new.ts:1"
sees "the BE through its .git (origin/dev)"  critic-plan  "git --git-dir='$W/be/.git' show origin/dev:src/h.js" "handler-on-dev"
sees "review-logic reads the rules"          review-logic "cat '$RULES/r.md'"                         "a rule"

echo "2. what it does not see"
blind "the BE working tree"            critic-plan  "cat '$W/be/local.conf' 2>/dev/null"
blind "research.md beside the input"   critic-plan  "cat '$W/.claude/work/$K/research.md' 2>/dev/null"
blind "a file of .claude/ itself"      review-logic "cat '$W/.claude/secrets.conf' 2>/dev/null"
blind ".claude/browser"                review-logic "cat '$W/.claude/browser/state.json' 2>/dev/null"
blind "critic-plan has no rules"       critic-plan  "cat '$RULES/r.md' 2>/dev/null"
# the home shows only the mount-point skeleton of what is listed (~/.nvm/versions, ~/.codex/tmp): no file in it
blind "no file of the home directory"  critic-plan  "find '$HOME' -maxdepth 2 -type f 2>/dev/null | head -3"
blind "the real workspace's .claude"   critic-plan  "ls -A '$S/..' 2>/dev/null"

echo "3. no write, no network"
sb critic-plan "echo x > '$WT/src/w.ts'; echo x > '$IN/w.md'; echo x > '$T/w.txt'" >/dev/null
if [ -e "$WT/src/w.ts" ] || [ -e "$IN/w.md" ] || [ -e "$T/w.txt" ]; then bad "a write reached the disk"; else ok "a write never reaches the disk"; fi
blind "no network" critic-plan "timeout 4 bash -c 'exec 3<>/dev/tcp/1.1.1.1/443 && echo connected' 2>/dev/null"

echo "4. refusals"
e() { local o; o=$(codex_dirs "$2" "$3" 2>&1); if [ $? -ne 0 ] && grep -q '^ERROR:' <<<"$o"; then ok "$1"; else bad "$1 — $o"; fi; }
e "a bad key"          'x;rm'  critic-plan
e "an unknown role"    "$K"    skeleton
e "a missing worktree" TEST-2  critic-plan
if codex_args "$K" critic-plan && [[ "${CODEX_ARGS[*]}" != *' -s '* && "${CODEX_ARGS[1]}" == *'":minimal" = "read"'* && "${CODEX_ARGS[5]}" == 'mcp_servers={}' ]]; then ok "the arguments: allowlist, no -s, no MCP"; else bad "the arguments: ${CODEX_ARGS[*]}"; fi

echo "codex-profile: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
