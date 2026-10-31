#!/usr/bin/env bash
# e2e.sh — the deterministic half of /dev-review's browser verify over the COMPANY e2e repo (iSpeedToLead/e2e-tests).
#
# Since 2026-10-12 a ticket's browser tests are written in the company Playwright repo, by ITS rules
# (its PROJECT_MANIFEST.md Gates, Page Objects, test-id grammar, Subsystem Maps), against the ticket's
# stack: its worktree serve + the backend it talks to (remote dev, or the local one for a --local ticket).
# rules/flow-e2e-repo.md is the why.
#
#   e2e.sh setup <KEY>                                  # the ticket's e2e worktree <repo>/.worktrees/<KEY>,
#                                                       #   on the FE worktree's branch name, cut from origin/main
#   e2e.sh run <own|planned|ticket|affected|<spec>…> --key KEY [--grep RE] [--headed] [--no-cache] [--known-red FILE] [--account EMAIL]…
#                                                       # --account (or E2E_ACCOUNTS=a,b): a shared dev test account the
#                                                       #   run logs in with — held for the whole run (lib/ws.sh
#                                                       #   account_take), so no verify driver drives it meanwhile;
#                                                       #   the suite's own fixtures register fresh users and need none
#                                                       # --known-red: ids (first token per line, `# ` comments) the
#                                                       #   verify agent diagnosed env / seed / stale-awaiting-heal —
#                                                       #   left out via --grep-invert instead of re-run every round
#                                                       # own:      specs the ticket's e2e branch adds/changes +
#                                                       #           specs using a Page Object it changed
#                                                       # planned:  the specs the Spec map (scenarios.md, or plan.md) names under `### e2e to check`
#                                                       #           (the planner proposes them from `e2e.sh affected`,
#                                                       #           the person approves them at the Plan gate)
#                                                       # ticket:   own ∪ planned — the Review round's run (Push runs no e2e)
#                                                       # affected: specs the FE diff CAN break (e2e-affected.py) —
#                                                       #           a by-hand run only; no phase runs it (2026-10-15)
#   e2e.sh affected <KEY>                               # the CANDIDATE list (own ∪ what the FE diff can break) with
#                                                       #   the reason for every spec — what the planner proposes from
#   e2e.sh lint <KEY>                                   # npm run lint (tsc + eslint, id format) + check_test_ids.py --ci
#                                                       #   (+ map freshness / AI-trailer scan over origin/main..HEAD)
#   e2e.sh status [KEY]                                 # e2e worktrees: branch, changes, pushed, PR
#   e2e.sh pr <KEY> --title "ISTL-NNNN: …" [--body-file F]   # open the review PR → main, ONLY once the FE
#                                                       #   branch is merged into origin/dev (user, 2026-10-12)
#   e2e.sh teardown <KEY> [--force|--force-live]        # remove the e2e worktree (refuses unpushed work, a mid-phase ticket)
#   e2e.sh report --key KEY [--port N]                  # that ticket's last HTML report (detached)
#   e2e.sh ui --key KEY [<spec>…] [--port N]            # Playwright UI mode in the browser (detached, :94xx):
#                                                       #   the UI specs against KEY's serve, run by hand, step
#                                                       #   by step with DOM / network / console — a person's view,
#                                                       #   never a phase's run (no cache, no lock, no run.log)
#   e2e.sh code-id <KEY | e2e worktree> [--tree SHA] [<spec>…]  # the e2e code id (e2e_code_id) — what
#                                                       #   e2e-results.py and ac-status.ts hash with
#   e2e.sh doctor [--key KEY]                           # repo · deps · browser · env file · hooks · gateway · BE · serve
#   e2e.sh install                                      # npm ci + chromium in the e2e repo
#   e2e.sh prune [--days N]                             # drop run artifacts older than N days (14)
#   e2e.sh account take|give|status <email> --key KEY [--wait S]   # the test-account lock (os-rebuild 3.2):
#                                                       #   a verify driver takes it before a row on that login and
#                                                       #   gives it after recording the row. take: `TAKEN:` (0) ·
#                                                       #   `WAITING: account …` every 30 s, then after --wait (300)
#                                                       #   `BUSY: …` (75) — another account of the same role, else
#                                                       #   take again. status: `FREE` · `HELD: <holder>`
#
# Never the whole suite: a ticket runs ITS tests and the tests its plan names, nothing else (user,
# 2026-10-12; 2026-10-15: «тільки ті, які ми змінювали або продумали в плані» — the automatic `affected`
# run left the flow: it ran on every round and slowed the machine and Claude Code). There is no `--all`.
# Their CI runs the full suite on stage. Every run takes the machine-wide heavy lock (lib/heavy.sh: one
# cold suite · ng build · e2e run at a time) outermost, then this script's own locks, under nice/ionice.
#
# Isolation between tickets (user, 2026-10-12: "testing one ticket must not disturb another"):
#   - code: one e2e worktree per ticket, its own branch;
#   - app: BASE_URL is that ticket's serve port; API_URL follows the backend that serve talks to
#     (be-lib serve_backend): remote dev by default (one host for /api and /api/v2, VPN on), the stateless
#     local gateway for a ticket served --local;
#   - data: the suite's fixtures register a fresh user / seed their own lead and delete them after
#     (rules/flow-e2e-repo.md § Data) — two tickets never share a record they write;
#   - runs: one lock per serve origin, artifacts per KEY; computed scopes run UI specs only (their API
#     specs write state all of stl-dev shares: global settings, premiums, one SMS number);
#   - shared main checkout: lane-less runs hold a shared lock, setup fast-forwards it under the exclusive
#     one; `install` refuses while any run is active (every worktree links to main's node_modules).
#
# The local stack in place of a deployed env: their config reads BASE_URL / API_URL / ENV_NAME from the
# process env first (dotenv never overrides), so `ENV_NAME=local` loads the user-owned env/.env.local
# (Mongo, Mailosaur, Stripe sandbox — agents never read it); CF_ACCESS_* are blanked, so a copy of
# their dev env file never sends its Cloudflare token from a local run. Their API client uses ONE host for /api and /api/v2; locally those are :3000 and
# :3001, so API_URL points at e2e-gateway.mjs (:3005), which splits them. The Slack reporter is replaced
# (--reporter=list,html) and its webhook pinned to a dead address: a local run never posts to the team.
#
# Layout:
#   <ws>/e2e-tests/                       the main checkout — read, never worked in
#   <ws>/e2e-tests/.worktrees/<KEY>/      the ticket's e2e worktree (their gitignored worktree root);
#                                         node_modules + env/.env.local are symlinks to the main checkout
#   .claude/browser/.artifacts/runs/<KEY>/    run.log (`# e2e` header, `# exit` footer),
#                                         html/, results/, cache
#
# Exit codes: 0 pass · 1 test failure · 2 usage · 3 environment not ready.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
. "$ROOT/.claude/scripts/lib/ws.sh"
. "$ROOT/.claude/scripts/lib/heavy.sh"
. "$ROOT/.claude/scripts/lib/ff-refs.sh"   # git_fetch — every fetch queued per repo
E2E_REPO="${ISTL_E2E_REPO:-$ROOT/e2e-tests}"
E2E_REMOTE_SLUG="iSpeedToLead/e2e-tests"
E2E_REVIEWER="kasianov-kas"   # merges every PR into their main — we only open it (rules/flow-e2e-repo.md § Merge into main)
ART_ROOT="$ROOT/.claude/browser/.artifacts"
AFFECTED="$ROOT/.claude/scripts/e2e/e2e-affected.py"
GW_PORT="${E2E_GATEWAY_PORT:-3005}"
GW_LOG="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/e2e-gateway.log"
E2E_LOCK_WAIT="${E2E_LOCK_WAIT:-900}"
UI_PROJECT="Desktop Chrome"
ID_CHECK="check_test_ids.py"   # their cross-file test-id gate (uniqueness, id-tag agreement), in the tree's scripts dir
MAP_CHECK="check_map_freshness.py"   # their Subsystem Map freshness gate, same dir

c_red=$'\033[31m'; c_grn=$'\033[32m'; c_yel=$'\033[33m'; c_dim=$'\033[2m'; c_bld=$'\033[1m'; c_rst=$'\033[0m'
say()  { printf '%s\n' "$*"; }
warn() { printf '%s%s%s\n' "$c_yel" "$*" "$c_rst" >&2; }
die()  { printf '%s%s%s\n' "$c_red" "$1" "$c_rst" >&2; exit "${2:-3}"; }

fe_tree()  { printf '%s' "$ROOT/.worktrees/$1"; }
e2e_tree() { printf '%s' "$E2E_REPO/.worktrees/$1"; }

need_repo() {
  [[ -f "$E2E_REPO/playwright.config.ts" && -d "$E2E_REPO/pages" ]] \
    || die "no e2e repo at $E2E_REPO — clone it: git clone git@github.com:$E2E_REMOTE_SLUG.git $E2E_REPO" 3
}
need_deps() {
  [[ -d "$E2E_REPO/node_modules/@playwright/test" ]] || die "e2e repo deps missing — bash .claude/scripts/e2e/e2e.sh install" 3
}
# `run` takes no bare KEY (its positionals are the scope and spec files), so its hint names only --key
need_key() { [[ -n "$1" ]] && return 0
  [[ "${CMD:-}" == run ]] && die "run needs --key <KEY> (a bare KEY is read as a spec file here)" 2
  die "this command needs --key <KEY> (or the KEY as its argument)" 2; }

branch_for() {          # $1 = KEY → the FE worktree's branch name (their lane format `feature/ISTL-NNNN-<slug>`)
  local b="" raw heads n
  [[ -d "$(fe_tree "$1")" ]] && b="$(git -C "$(fe_tree "$1")" branch --show-current 2>/dev/null || true)"
  if [[ -z "$b" ]]; then
    # the FE worktree is gone (spec-sync tore it down) — the pushed e2e branch is the remote's truth; a bare
    # `feature/<KEY>` here would cut a SECOND branch from origin/main and PR fixes would land beside the open PR
    raw="$(git -C "$E2E_REPO" ls-remote --heads origin "*$1*" 2>/dev/null)" \
      || die "ERROR: git ls-remote origin failed in $E2E_REPO (offline? auth?) — the e2e branch of $1 cannot be resolved without the FE worktree" 3
    heads="$(sed 's#^[0-9a-f]*[[:space:]]*refs/heads/##' <<<"$raw" | grep -E "(^|/)$1(-|\$)" | sort -u || true)"
    n="$(grep -c . <<<"$heads" || true)"
    if (( n == 1 )); then b="$heads"
    elif (( n > 1 )); then die "NEEDS-DECISION (branch): origin has $n e2e branches of $1 — pass the branch by hand: $(tr '\n' ' ' <<<"$heads")" 2
    fi
  fi
  printf '%s' "${b:-feature/$1}"
}

# ---------------------------------------------------------------- setup / teardown

fetch_origin() {        # git_fetch queues it behind any other fetch of the repo (lib/ff-refs.sh)
  git_fetch "$E2E_REPO" origin --prune --quiet 2>/dev/null
}

refresh_main() {        # fast-forward the main checkout (the planner and lane-less runs read it) to origin/main
  local lk old
  [[ "$(git -C "$E2E_REPO" branch --show-current)" == "main" ]] \
    || { warn "▲ the e2e main checkout is not on main — left as is"; return 0; }
  [[ -z "$(git -C "$E2E_REPO" status --porcelain --untracked-files=no)" ]] \
    || { warn "▲ the e2e main checkout has local changes — not fast-forwarded"; return 0; }
  old="$(git -C "$E2E_REPO" rev-parse HEAD)"
  lk="$(lock_path e2e-main)"
  ( flock -n -x 7 || { warn "▲ a run is reading the e2e main checkout — fast-forward skipped this time"; exit 0; }
    git -C "$E2E_REPO" merge --ff-only --quiet origin/main ) 7<>"$lk" || { warn "▲ could not fast-forward the e2e main checkout"; return 0; }
  # every worktree's node_modules is a symlink to main's: a new lock file upstream means stale deps
  git -C "$E2E_REPO" diff --quiet "$old" HEAD -- package-lock.json \
    || warn "▲ package-lock.json changed upstream — bash .claude/scripts/e2e/e2e.sh install (no run may be active)"
}

# WebStorm's Commit panel lists only the git roots in .idea/vcs.xml: without a mapping the ticket's e2e
# changes never show there next to its FE ones (2026-10-13). Same mapping worktree-setup.sh writes for the
# FE worktree; worktree-teardown.sh's `/.worktrees/<KEY>` line removal drops both. Advisory, idempotent.
ide_register() {        # $1.. = paths relative to the workspace root
  local vcs="$ROOT/.idea/vcs.xml"
  [[ -f "$vcs" ]] || return 0
  python3 -I - "$vcs" "$@" <<'PY' || warn "▲ could not register $* in .idea/vcs.xml — the IDE Commit panel will not show it"
import sys, xml.etree.ElementTree as ET
path, rels = sys.argv[1], sys.argv[2:]
tree = ET.parse(path)
comp = tree.getroot().find(".//component[@name='VcsDirectoryMappings']")
if comp is None:
    comp = ET.SubElement(tree.getroot(), 'component', {'name': 'VcsDirectoryMappings'})
have = {m.get('directory') for m in comp.findall('mapping')}
new = [r for r in rels if '$PROJECT_DIR$/' + r not in have]
for r in new:
    ET.SubElement(comp, 'mapping', {'directory': '$PROJECT_DIR$/' + r, 'vcs': 'Git'})
if new:
    ET.indent(tree.getroot(), space='  ')
    tree.write(path, encoding='UTF-8', xml_declaration=True)
    print('→ registered ' + ', '.join(new) + ' in .idea/vcs.xml (WebStorm Commit panel)')
PY
}

cmd_setup() {           # $1 = KEY → READY: <path> · branch <b>
  local key="$1" wt br common
  need_repo
  wt="$(e2e_tree "$key")"; br="$(branch_for "$key")"
  if [[ -d "$wt" ]]; then
    ide_register "${E2E_REPO#"$ROOT"/}" "${wt#"$ROOT"/}"
    say "READY: $wt · branch $(git -C "$wt" branch --show-current) · reused"; return 0
  fi
  fetch_origin || die "ERROR: git fetch failed in $E2E_REPO" 3
  refresh_main
  mkdir -p "$E2E_REPO/.worktrees"
  git -C "$E2E_REPO" worktree prune   # a worktree dir deleted by hand stays registered and blocks the add
  if git -C "$E2E_REPO" show-ref --verify --quiet "refs/heads/$br"; then
    git -C "$E2E_REPO" worktree add --quiet "$wt" "$br" \
      || die "ERROR: git worktree add failed for $br" 3                         # a local branch from an earlier round
  elif git -C "$E2E_REPO" show-ref --verify --quiet "refs/remotes/origin/$br"; then
    git -C "$E2E_REPO" worktree add --quiet --track -b "$br" "$wt" "origin/$br" \
      || die "ERROR: git worktree add failed for $br" 3                         # a pushed branch: PR fixes after teardown
  else
    git -C "$E2E_REPO" worktree add --quiet --no-track -b "$br" "$wt" origin/main \
      || die "ERROR: git worktree add failed for $br" 3                         # their rule: every lane starts from main
  fi
  # deps and the user's env file come from the main checkout; info/exclude keeps both symlinks out of
  # `git status` in every worktree (their .gitignore's `node_modules/` does not match a symlink)
  ln -sfn "$E2E_REPO/node_modules" "$wt/node_modules"
  [[ -e "$E2E_REPO/env/.env.local" ]] && ln -sfn "$E2E_REPO/env/.env.local" "$wt/env/.env.local"
  common="$(git -C "$wt" rev-parse --path-format=absolute --git-common-dir)"
  mkdir -p "$common/info"
  grep -qxF '/node_modules' "$common/info/exclude" 2>/dev/null || printf '/node_modules\n' >>"$common/info/exclude"
  ide_register "${E2E_REPO#"$ROOT"/}" "${wt#"$ROOT"/}"
  say "READY: $wt · branch $br"
}

cmd_teardown() {        # $1 = KEY, $2 = force(0|1|live)
  local key="$1" force="$2" wt br ahead dirty live
  wt="$(e2e_tree "$key")"
  [[ -d "$wt" ]] || { say "READY: no e2e worktree for $key"; return 0; }
  # a ticket mid-phase in some session: its e2e worktree is live work, --force does not reach it (L-080)
  live="$(grep -E '^[a-z-]+ (started|done)' "$ROOT/.claude/work/$key/state.md" 2>/dev/null | tail -1)"
  if [[ "$live" == *" started: "* && "$force" != "live" ]]; then
    say "REFUSED: $key is mid-phase (${live%%: *} ${live#*: }) — another session may be writing in $wt; --force-live drops it anyway"; return 3
  fi
  [[ "$force" == "live" ]] && force=1
  br="$(git -C "$wt" branch --show-current)"
  dirty="$(git -C "$wt" status --porcelain --untracked-files=normal | grep -v ' env/\.env\.local$' || true)"
  if [[ -n "$dirty" && "$force" != "1" ]]; then
    say "$dirty" | head -10
    say "REFUSED: $key's e2e worktree has uncommitted changes — commit them at /dev-push, or --force to drop them"; return 3
  fi
  git_fetch "$E2E_REPO" origin --quiet 2>/dev/null || true
  if git -C "$E2E_REPO" show-ref --verify --quiet "refs/remotes/origin/$br"; then
    ahead="$(git -C "$wt" rev-list --count "origin/$br..HEAD")"
  else
    ahead="$(git -C "$wt" rev-list --count "origin/main..HEAD")"
  fi
  if [[ "$ahead" != "0" && "$force" != "1" ]]; then
    say "REFUSED: $key's e2e branch $br has $ahead commit(s) not on origin — push first (/dev-push), or --force"; return 3
  fi
  git -C "$E2E_REPO" worktree remove --force "$wt"
  # a branch with nothing of its own is noise; a pushed one stays (its PR lives on GitHub)
  if [[ "$(git -C "$E2E_REPO" rev-list --count "origin/main..$br" 2>/dev/null || echo 1)" == "0" ]]; then
    git -C "$E2E_REPO" branch -D "$br" >/dev/null 2>&1 || true
  fi
  say "READY: removed $wt"
}

# ---------------------------------------------------------------- which specs

run_tree() {            # $1 = scope, $2 = KEY → the tree a run reads and runs in
  # A ticket with no e2e worktree (no verify·e2e row) still owes the affected run: it reads and runs
  # the main checkout, which it never writes (results and report go to .artifacts/runs/<KEY>/).
  local wt; wt="$(e2e_tree "$2")"
  if [[ -d "$wt" ]]; then printf '%s' "$wt"
  elif [[ "$1" != "own" ]]; then printf '%s' "$E2E_REPO"
  else die "no e2e worktree for $2 — bash .claude/scripts/e2e/e2e.sh setup $2" 3; fi
}

spec_list() {           # $1 = own|planned|ticket|affected, $2 = KEY → spec paths relative to the e2e tree
  local scope="$1" key="$2" wt fe plan rc
  wt="$(run_tree "$scope" "$key")"; fe="$(fe_tree "$key")"; plan="$ROOT/.claude/work/$key/plan.md"
  case "$scope" in
    own)      python3 "$AFFECTED" own "$wt" --paths ;;
    # rc 4 = plan.md has no `### e2e to check` section: nothing planned (said on stderr), not an error
    planned)  python3 "$AFFECTED" planned "$plan" "$wt" --paths || { rc=$?; [[ $rc -eq 4 ]] || return $rc; } ;;
    ticket)   { if [[ -d "$(e2e_tree "$key")" ]]; then python3 "$AFFECTED" own "$wt" --paths; fi
                python3 "$AFFECTED" planned "$plan" "$wt" --paths || { rc=$?; [[ $rc -eq 4 ]] || return $rc; }
              } | sort -u ;;
    affected) [[ -d "$fe" ]] || die "no FE worktree for $key at $fe" 3
              python3 "$AFFECTED" fe "$fe" "$wt" --paths ;;
  esac
}

cmd_affected() {        # $1 = KEY
  local wt fe
  wt="$(e2e_tree "$1")"; fe="$(fe_tree "$1")"
  [[ -d "$fe" ]] || die "no FE worktree for $1" 3
  if [[ -d "$wt" ]]; then python3 "$AFFECTED" ticket "$fe" "$wt"
  else python3 "$AFFECTED" fe "$fe" "$E2E_REPO"; say "${c_dim}(no e2e worktree yet — own tests not counted; read against the main checkout)${c_rst}"; fi
}

# ---------------------------------------------------------------- environment

backend_of() {          # $1 = KEY → remote | local — the backend that ticket's serve talks to; no KEY → remote
  [[ -n "${1:-}" ]] || { echo remote; return 0; }
  ( . "$ROOT/.claude/scripts/env/be-lib.sh" >/dev/null 2>&1 && serve_backend "$1" ) || echo local
}
check_backend() {       # $1 = KEY · remote: the dev API answers (VPN on) · local: v1, v2, search-service READY + rabbit
  [[ "${E2E_IGNORE_BE:-0}" == "1" ]] && return 0
  local b; b="$(backend_of "${1:-}")"
  ( . "$ROOT/.claude/scripts/env/be-lib.sh" >/dev/null 2>&1 || exit 1
    if [[ "$b" == remote ]]; then [[ "$(remote_state)" == up ]]; exit; fi
    backend_healthy "$BE_PORT" "$BE_HEALTH_PATH" && backend_healthy "$MONO_PORT" "$MONO_HEALTH_PATH" \
      && backend_healthy "$SEARCH_PORT" "$SEARCH_HEALTH_PATH" && port_listening "$RABBIT_PORT" )
}
backend_hint() {        # $1 = KEY (may be empty) → what to do about a backend check_backend refused
  if [[ "$(backend_of "${1:-}")" == remote ]]; then echo "remote dev not answering — WARP off? warp-cli connect (be-status.sh)"
  else echo "local backend down/degraded — /dev-be-serve --for $1"; fi
}
api_url() {             # $1 = KEY → API_URL for their client: the remote host, or the local gateway
  if [[ "$(backend_of "$1")" == remote ]]; then ( . "$ROOT/.claude/scripts/env/be-lib.sh" >/dev/null 2>&1 && remote_api )
  else echo "http://127.0.0.1:$GW_PORT"; fi
}

ensure_gateway() {      # the /api ↔ /api/v2 splitter; stateless, shared by every ticket, started once
  port_listening "$GW_PORT" && return 0
  mkdir -p "$(dirname "$GW_LOG")"
  ( . "$ROOT/.claude/scripts/env/be-lib.sh" >/dev/null 2>&1
    E2E_GATEWAY_PORT="$GW_PORT" ISTL_BE_PORT="${BE_PORT:-3000}" ISTL_MONO_PORT="${MONO_PORT:-3001}" \
      exec setsid nohup node "$ROOT/.claude/scripts/e2e/e2e-gateway.mjs" ) >"$GW_LOG" 2>&1 &
  local i
  for i in $(seq 1 20); do port_listening "$GW_PORT" && return 0; sleep 0.2; done
  die "the e2e API gateway did not start on :$GW_PORT (log: $GW_LOG)" 3
}

serve_url() {           # $1 = KEY → http://localhost:<port>, or die
  local port
  port="$(port_of "$1")"
  [[ -n "$port" ]] || die "no port for $1 in .worktrees/.ports — /dev-serve $1" 3
  port_listening "$port" || die "$1 is assigned :$port but nothing is listening — /dev-serve $1" 3
  printf 'http://localhost:%s' "$port"
}

hooks_on() { [[ "$(git -C "$E2E_REPO" config --get core.hooksPath 2>/dev/null || true)" == ".githooks" ]]; }

known_red_ids() {       # $1 = file → the first token of every non-empty, non-comment line (the test id)
  awk 'NF && $1 !~ /^#/ { print $1 }' "$1" | sort -u
}
known_red_regex() {     # $1 = file → one --grep-invert regex over the ids (titles start with the id), metachars escaped
  # escape every non-word char (a `[.` inside a bracket expression opens a POSIX collating symbol — hence not a char list)
  known_red_ids "$1" | sed -E 's/[^A-Za-z0-9_-]/\\&/g' | paste -sd'|' -
}

# ---------------------------------------------------------------- run

tree_id() {             # $1 = worktree → a tree sha of its current files, untracked included (nothing is committed before Push)
  local idx t
  idx="$(mktemp)"
  cp "$(git -C "$1" rev-parse --path-format=absolute --git-path index)" "$idx" 2>/dev/null || { rm -f "$idx"; return 1; }
  t="$(GIT_INDEX_FILE="$idx" git -C "$1" add -A 2>/dev/null && GIT_INDEX_FILE="$idx" git -C "$1" write-tree 2>/dev/null)" || t=""
  rm -f "$idx"; printf '%s' "$t"
}

# the e2e TEST CODE a test ran on, for the ledger — the ONE implementation of the hash: lib/e2e-results.py and
# lib/ac-status.ts call it through `e2e.sh code-id`, so the id written and the id compared never drift (L-036).
# id = sha1 of the worktree's ls-tree listing minus Documentation/** and *.md (the map's `last_touched`,
# reconciled at commit time, is no change to what a test does) and minus EVERY *.spec.ts, plus the blob line of
# <spec file> itself: a test is bound to its own spec and the shared support code, so a rewrite of another
# test's spec never voids its green run (ISTL-7706). No spec → the shared-code id alone. The listing is the
# working tree, untracked and uncommitted files included (tree_id); --tree hashes a tree tree_id already wrote
# (the code at a run's START), the current one when that tree is gone. A spec is a repo path or one relative to
# Playwright's testDir (the JSON report's `file`): the listing path equal to it or ending in `/<spec>`; a spec
# not in the tree hashes as `missing <spec>`. Ledger lines written before 2026-10-20 carry the whole-repo id
# and match no per-spec id — they simply stop proving; the next run writes the new one.
#   e2e_code_id <wt> [--tree <sha>] [<spec>…] → no spec: `<id>` · specs: one `<id>\t<spec>` line each, in order
e2e_code_id() {
  local wt="$1" t="" listing shared own spec; shift
  if [[ "${1:-}" == "--tree" ]]; then t="${2:-}"; shift 2; fi
  [[ -n "$t" ]] && git -C "$wt" cat-file -e "$t^{tree}" 2>/dev/null || { t="$(tree_id "$wt")" || return 1; }
  [[ -n "$t" ]] || return 1
  listing="$(git -C "$wt" ls-tree -r "$t")" || return 1
  shared="$(grep -vE $'\t(Documentation/|[^\t]*\\.md$|[^\t]*\\.spec\\.ts$)' <<<"$listing" || true)"
  [[ -z "$shared" ]] || shared+=$'\n'
  if [[ $# -eq 0 ]]; then printf '%s' "$shared" | sha1sum | cut -c1-40; return 0; fi
  for spec in "$@"; do
    own="$(awk -F'\t' -v s="$spec" '$2 == s || substr($2, length($2) - length(s)) == "/" s { print; exit }' <<<"$listing")"
    printf '%s\t%s\n' "$(printf '%s%s\n' "$shared" "${own:-missing $spec}" | sha1sum | cut -c1-40)" "$spec"
  done
}

cmd_run() {             # $1 = scope, $2 = KEY, $3 = grep, $4 = headed, $5.. = explicit spec files
  local scope="$1" key="$2" grep_re="$3" headed="$4"; shift 4
  local wt base art lock run_log code=0 files=() fp="" listed origin
  need_key "$key"; need_repo; need_deps
  wt="$(run_tree "$scope" "$key")"

  if [[ "$scope" == "files" ]]; then files=("$@")
  else
    listed="$(spec_list "$scope" "$key")" || exit $?
    [[ -n "$listed" ]] && mapfile -t files <<<"$listed"
  fi
  # A computed scope runs UI specs only. Their API / integration specs write state every developer on
  # stl-dev shares (global `settings`, premiums, one Mailosaur SMS number), so a local run would disturb
  # other tickets and people; their CI runs them on stage. Named here so the gap is never silent.
  if [[ "$scope" != "files" && ${#files[@]} -gt 0 ]]; then
    local ui=() other=() f
    for f in "${files[@]}"; do if [[ "/$f" == */UI/* ]]; then ui+=("$f"); else other+=("$f"); fi; done
    if [[ ${#other[@]} -gt 0 ]]; then
      warn "▲ not run locally — non-UI specs write shared stl-dev state; their stage CI runs them:"
      printf '  · %s\n' "${other[@]}" >&2
    fi
    files=("${ui[@]}")
  fi
  # Publish-window gate (BE ISTL-7658, controllers/leads.js:4330): an admin carrying `lead_hub_manager` —
  # the suite's seeding admin on stl-dev — cannot verify a lead outside 07–19 in the lead's state
  # (`lead_publish_start_hour` / `_end_hour` defaults, utils/stateTimeUtils.js:57-71). When no continental
  # state is open, every spec that seeds a published lead fails its setup with 400 «Publish window is closed
  # in the lead state» (ISTL-7684: 7 checkout tests × ~57 s at /dev-push, the cause rediscovered at verify).
  # Computed scopes skip those files by name; an explicit file run only warns. E2E_IGNORE_PUBLISH_WINDOW=1 runs them.
  if [[ ${#files[@]} -gt 0 && "${E2E_IGNORE_PUBLISH_WINDOW:-0}" != "1" ]]; then
    local open=0 z h
    for z in America/New_York America/Chicago America/Denver America/Los_Angeles; do
      h=$((10#$(TZ=$z date +%H))); (( h >= 7 && h < 19 )) && open=1
    done
    if (( open == 0 )); then
      local keep=() closed=() f
      for f in "${files[@]}"; do
        if grep -q 'seedPublishedLead' "$wt/$f" 2>/dev/null; then closed+=("$f"); else keep+=("$f"); fi
      done
      if [[ ${#closed[@]} -gt 0 ]]; then
        local opens; opens="$(TZ=Europe/Kyiv date -d "$(TZ=America/New_York date -d 'today 07:00' -Iseconds)" +%H:%M)"
        if [[ "$scope" == "files" ]]; then
          warn "▲ no US state's publish window is open (opens 07:00 New York = $opens Kyiv) — these seed a published lead and will fail setup:"
          printf '  · %s\n' "${closed[@]}" >&2
        else
          warn "▲ ENV-SKIP — no US state's publish window is open (opens 07:00 New York = $opens Kyiv); these seed a published lead:"
          printf '  · %s\n' "${closed[@]}" >&2
          files=("${keep[@]}")
        fi
      fi
    fi
  fi
  if [[ ${#files[@]} -eq 0 ]]; then
    say "${c_dim}no $scope tests for $key — nothing to run${c_rst}"; say "PASS  $scope (no ticket tests)"; return 0
  fi
  # a spec file is one proof unit (e2e_code_id hashes the whole file): with --grep, ids of a run file whose last
  # ledger row is on another code id ride along, else editing one test voids its siblings' proof (L-058)
  local led="$ROOT/.claude/work/$key/e2e-runs.tsv" sf rel cid stale
  if [[ -n "$grep_re" && -f "$led" ]]; then
    for sf in "${files[@]}"; do
      rel="${sf#*tests/}"   # the ledger's spec column is relative to their testDir (./tests)
      cid="$(e2e_code_id "$wt" "$rel" | cut -f1)" || continue
      stale="$(awk -F'\t' -v s="$rel" -v c="$cid" '$5 == s { last[$1] = $6 } END { for (i in last) if (last[i] != c) print i }' "$led" | paste -sd'|')"
      [[ -n "$stale" ]] && { grep_re="$grep_re|$stale"; say "  ${c_yel}↻${c_rst} + $stale — ${sf##*/} changed since their last run"; }
    done
  fi

  base="$(serve_url "$key")"
  art="$ART_ROOT/runs/$key"; mkdir -p "$art"
  run_log="$art/run.log"

  # known reds (rules/flow-e2e-repo.md § Which tests run): diagnosed once, skipped until the person removes the line
  local known=() kre=""
  if [[ -n "${KNOWN_RED:-}" ]]; then
    [[ -f "$KNOWN_RED" ]] || die "--known-red: no such file $KNOWN_RED" 2
    kre="$(known_red_regex "$KNOWN_RED")"
    [[ -z "$kre" ]] || mapfile -t known < <(known_red_ids "$KNOWN_RED")
    [[ ${#known[@]} -eq 0 ]] || say "  ${c_yel}known-red skipped (${#known[@]}):${c_rst} ${known[*]}  ${c_dim}($KNOWN_RED — delete a line to run it again)${c_rst}"
  fi

  # the run cache: the same FE code, e2e code, specs and arguments as this slot's last finished run →
  # its saved result, no browser (2026-10-09: ~12 runs per ticket where one per round was meant).
  # The FE tree id alone identifies the served build: the serve log's mtime used to be part of the key,
  # but vite appends every browser console line to it, so one hand-driven verify pass invalidated the
  # cache and /dev-push paid the 10-min `ticket` run again on identical code (2026-10-12).
  if [[ "${NO_CACHE:-0}" != "1" && "$headed" != "1" ]]; then
    fp="$( { tree_id "$(fe_tree "$key")"; tree_id "$wt"; printf '%s\n' "$scope|$grep_re|$base" "known:$kre" "${files[@]}"; } | sha1sum | cut -d' ' -f1)"
    local cfp ccode cat
    if [[ -f "$art/cache" && -f "$art/cache.log" ]] && read -r cfp ccode cat <"$art/cache" && [[ "$cfp" == "$fp" ]]; then
      say "${c_bld}e2e${c_rst} $scope ${c_dim}→${c_rst} $base  ${c_yel}CACHED${c_rst} — same code, tests and arguments as the run $(( ($(date +%s) - cat) / 60 )) min ago (--no-cache forces it)"
      # the verdict line carries CACHED too: a caller that greps for `^PASS|passed` saw the replayed
      # «4 passed (1.1m)» without the header and read it as a fresh run (ISTL-7711 /dev-push, 2026-10-16)
      sed '$d' "$art/cache.log"; printf '%s  %sCACHED — no browser ran%s\n' "$(tail -n 1 "$art/cache.log")" "$c_yel" "$c_rst"
      # the cached run's report stands for this very FE tree (it is in the key): its ledger lines are re-stamped
      [[ -d "$ROOT/.claude/work/$key" ]] && python3 -I "$ROOT/.claude/scripts/lib/e2e-results.py" "$art/results.json" "$(tree_id "$(fe_tree "$key")")" "$ROOT/.claude/work/$key/e2e-runs.tsv" "$wt" "$(tree_id "$wt")"
      return "$ccode"
    fi
  fi

  check_backend "$key" || die "refusing to run: $(backend_hint "$key") (E2E_IGNORE_BE=1 overrides)" 3
  [[ -e "$E2E_REPO/env/.env.local" ]] || die "no env/.env.local in $E2E_REPO — the user creates it (rules/flow-e2e-repo.md § Env); agents never read it" 3
  [[ -e "$wt/env/.env.local" ]] || ln -sfn "$E2E_REPO/env/.env.local" "$wt/env/.env.local"
  local api; api="$(api_url "$key")"
  [[ "$api" == "http://127.0.0.1:$GW_PORT" ]] && ensure_gateway
  # the machine-wide heavy lock, outermost (lib/heavy.sh) — taken after ensure_gateway so the gateway
  # daemon it may start never inherits the lock fd; a no-op under res-guard.sh heavy (ISTL_HEAVY_HELD)
  heavy_enter "e2e $key $scope" "$E2E_LOCK_WAIT" || die "timed out waiting for the heavy lock ($(cat "$(lock_path heavy).holder" 2>/dev/null || echo 'holder unknown'))" 3
  # every run reads the main checkout's node_modules (each e2e worktree links to it), and a run without an
  # e2e worktree reads its files too: a shared lock keeps refresh_main and install (exclusive) from moving
  # them mid-run; parallel readers never wait on each other
  exec 8<>"$(lock_path e2e-main)"; flock -s -w "$E2E_LOCK_WAIT" 8 || die "timed out waiting for the e2e main checkout lock" 3

  origin="$(printf '%s' "$base"| sed -E 's#^[a-z]+://##; s#[^A-Za-z0-9]+#-#g')"
  lock="$(lock_path "e2e-run-$origin")"
  exec 9>"$lock"
  if ! flock -n 9; then
    say "WAITING: $(cat "$lock.holder" 2>/dev/null || echo 'another run') holds the e2e lock for this serve - waiting up to ${E2E_LOCK_WAIT}s"
    flock -w "$E2E_LOCK_WAIT" 9 || die "timed out waiting for the e2e run lock ($lock)" 3
  fi
  printf '%s %s · pid %s · since %s\n' "$key" "$scope" "$$" "$(date +%H:%M:%S)" >"$lock.holder"
  # the shared test accounts this run logs in with (--account / E2E_ACCOUNTS): held for the whole run, pid-bound
  local acct
  for acct in ${ACCOUNTS[@]+"${ACCOUNTS[@]}"}; do
    account_take "$acct" "e2e $key" "$E2E_LOCK_WAIT" "$$" || die "the test account $acct stayed taken for ${E2E_LOCK_WAIT}s ($(account_holder "$acct" || echo '?'))" 3
  done

  # a trace for every red: their config records one only on a retry and runs none, so a local failure
  # had a screenshot and nothing to replay (2026-10-13) — the HTML report opens it in the trace viewer
  # json: the per-test ledger (lib/e2e-results.py → work/<KEY>/e2e-runs.tsv) — the only proof ac-status --ship takes for an e2e ★
  local args=(test --reporter=list,html,json --output "$art/results" --trace retain-on-failure)
  # a run that dies midway must not leave the old cache standing next to no report (a CACHED PASS with no ledger)
  # e2etree: the e2e code at the run's START — e2e-results.py hashes each test's own id from it (e2e_code_id --tree)
  local fetree e2etree; fetree="$(tree_id "$(fe_tree "$key")")"; e2etree="$(tree_id "$wt")"; rm -f "$art/results.json" "$art/cache"
  # explicit files decide their own project (an API spec runs in API, a UI spec in Desktop Chrome);
  # a computed scope is UI work, so it runs in the one desktop project their UI suite targets
  [[ "$scope" != "files" ]] && args+=("--project=$UI_PROJECT")   # = form: --project is variadic and would swallow the spec files
  [[ "$headed" == "1" ]] && args+=(--headed)
  [[ -n "$grep_re" ]] && args+=(--grep "$grep_re")
  [[ -n "$kre" ]] && args+=(--grep-invert "$kre")
  args+=("${files[@]}")

  say "${c_bld}e2e${c_rst} $scope ${c_dim}→${c_rst} $base ${c_dim}· api${c_rst} $api ${c_dim}· ${#files[@]} file(s) in $wt${c_rst}"
  printf '%s\n' "${files[@]}" | sed "s/^/  ${c_dim}·${c_rst} /"
  printf '# e2e %s key=%s started=%s\n' "$scope" "$key" "$(date +%s)" >"$run_log"
  local run_iso; run_iso="$(date -Iseconds)"
  ln -sfn "runs/$key/run.log" "$ART_ROOT/run.log"
  # CF_ACCESS_* are blanked, not unset: dotenv fills only ABSENT keys, so an empty value keeps the
  # env file's service token out of the run — their helper warms up CF hosts whenever one is set.
  ( cd "$wt" && env -u CI BASE_URL="$base" API_URL="$api" ENV_NAME=local \
      CF_ACCESS_CLIENT_ID= CF_ACCESS_CLIENT_SECRET= \
      SLACK_WEBHOOK_URL="http://127.0.0.1:9/local-run-never-posts" \
      PLAYWRIGHT_HTML_OUTPUT_DIR="$art/html" PLAYWRIGHT_HTML_OPEN=never \
      PLAYWRIGHT_JSON_OUTPUT_FILE="$art/results.json" PLAYWRIGHT_JSON_OUTPUT_NAME="$art/results.json" \
      "${HEAVY_NICE[@]}" "$E2E_REPO/node_modules/.bin/playwright" "${args[@]}" 6>&- ) 2>&1 | tee -a "$run_log" || code=$?
  heavy_leave
  printf '# exit %s\n' "$code" >>"$run_log"
  [[ -d "$ROOT/.claude/work/$key" ]] && python3 -I "$ROOT/.claude/scripts/lib/e2e-results.py" "$art/results.json" "$fetree" "$ROOT/.claude/work/$key/e2e-runs.tsv" "$wt" "$e2etree"

  local result
  if [[ $code -eq 0 ]]; then result="${c_grn}PASS${c_rst}  $scope"
  else result="${c_red}FAIL${c_rst}  $scope  ${c_dim}(report: bash .claude/scripts/e2e/e2e.sh report --key $key)${c_rst}
${c_dim}a red test is two facts — the FE regressed, or the test's locator is stale; diagnose REGRESSION vs STALE before touching it (rules/flow-e2e-repo.md)${c_rst}"; fi
  # a cut-short run is PARTIAL with the ids still owed, never a red verdict (L-111)
  if [[ $code -ne 0 ]] && grep -qE '^  [0-9]+ (interrupted|did not run)' "$run_log"; then
    local owed; owed="$(awk -F'\t' -v t="$run_iso" '$4 >= t && $2 == "skipped" {print $1}' "$led" 2>/dev/null | sort -u | paste -sd'|')"
    result="${c_yel}PARTIAL${c_rst}  $scope — not run: ${owed:-?} ${c_dim}(run them: --grep '${owed}')${c_rst}"
  fi
  say "$result"
  if [[ -n "$fp" && ( $code -eq 0 || $code -eq 1 ) ]] && grep -qE '^  [0-9]+ (passed|failed)' "$run_log"; then
    { awk '/^  [0-9]+ (failed|flaky|passed|skipped|did not run|interrupted)/{on=1} /^To open last HTML report/{on=0} on && !/^# exit /' "$run_log"
      say "$result"; } >"$art/cache.log"
    printf '%s %s %s\n' "$fp" "$code" "$(date +%s)" >"$art/cache"
  else rm -f "$art/cache"; fi
  return $code
}

# ---------------------------------------------------------------- lint / status / pr

cmd_lint() {            # $1 = KEY
  local wt code=0 fails=()
  wt="$(e2e_tree "$1")"; [[ -d "$wt" ]] || die "no e2e worktree for $1" 3
  need_deps
  ( cd "$wt" && npm run --silent lint ) 2>&1 | tail -40 || code=$?
  [[ $code -eq 0 ]] || fails+=("tsc + eslint")
  # a held click or a fixed wait waits out the app's own timing — the test then passes around a defect (L-048)
  local held
  held=$(git -C "$wt" diff origin/main -U0 -- '*.ts' | grep -E '^\+' | grep -E 'waitForTimeout\(|delay:[[:space:]]*[1-9][0-9]{2,}' | grep -v 'e2e-hold:' || true)
  [[ -z "$held" ]] || { printf '%s\n' "$held" | head -5; fails+=("timing hold (L-048)"); }
  ( cd "$wt" && python3 "$wt/scripts/$ID_CHECK" --ci ) 2>&1 | tail -20 || fails+=("test ids — their commit hook refuses")
  # uncommitted work (verify's edits, committed only at /dev-push): their pre-commit map check on a throwaway
  # index of the whole working tree, so the hook's refusal shows before verify returns (L-058)
  if [[ -n "$(git -C "$wt" status --porcelain)" ]]; then
    local idx; idx="$(mktemp)"; cp "$(git -C "$wt" rev-parse --path-format=absolute --git-path index)" "$idx"
    ( cd "$wt" && GIT_INDEX_FILE="$idx" git add -A && GIT_INDEX_FILE="$idx" python3 "$wt/scripts/$MAP_CHECK" --staged ) 2>&1 | tail -20 \
      || fails+=("$MAP_CHECK --staged")
    rm -f "$idx"
  fi
  local ahead; ahead="$(git -C "$wt" rev-list --count origin/main..HEAD)"
  [[ "$ahead" == "0" ]] || ci_range_gates "$wt" || fails+=("map freshness / commit messages over origin/main..HEAD")
  # every gate runs: a red eslint must not hide the id gate the e2e repo's commit hook enforces (L-091)
  [[ ${#fails[@]} -eq 0 ]] || { local f j="${fails[0]}"; for f in "${fails[@]:1}"; do j+="; $f"; done; say "${c_red}FAIL${c_rst}  lint — $j"; return 1; }
  if [[ "$ahead" != "0" ]]; then
    say "${c_grn}PASS${c_rst}  lint (tsc + eslint + test ids + map freshness and commit messages over origin/main..HEAD)"
  else say "${c_grn}PASS${c_rst}  lint (tsc + eslint + test ids)"; fi
}

AI_TRAILER_RE='^co-authored-by:.*(claude|gpt|copilot|gemini|openai|anthropic|assistant|cursor|codex)|^claude-session:|^(🤖 )?generated with .*(claude|gpt|copilot|gemini|openai|anthropic|cursor|codex)'

ci_range_gates() {      # $1 = e2e worktree → the range half of their doc-freshness CI, run before GitHub does
  local wt="$1"
  ( cd "$wt" && python3 "$wt/scripts/$MAP_CHECK" --range origin/main HEAD ) 2>&1 | tail -20 \
    || { say "${c_red}FAIL${c_rst}  $MAP_CHECK --range origin/main HEAD — their doc-freshness CI fails the PR on it"; return 1; }
  if git -C "$wt" log --format=%B origin/main..HEAD | grep -qiE "$AI_TRAILER_RE"; then
    say "${c_red}FAIL${c_rst}  AI attribution in a commit message on origin/main..HEAD — their CI rejects it"; return 1
  fi
}

pr_url() {              # $1 = branch → the open PR's url, or nothing
  gh pr list -R "$E2E_REMOTE_SLUG" --head "$1" --state open --json url --jq '.[0].url // empty' 2>/dev/null || true
}

cmd_status() {          # $1 = KEY ("" = every e2e worktree)
  local wt k br n ahead pushed url
  need_repo
  for wt in "$E2E_REPO"/.worktrees/*/; do
    [[ -d "$wt" ]] || continue
    wt="${wt%/}"; k="${wt##*/}"
    [[ -z "$1" || "$1" == "$k" ]] || continue
    br="$(git -C "$wt" branch --show-current)"
    n="$(git -C "$wt" status --porcelain | grep -vc ' env/\.env\.local$' || true)"
    ahead="$(git -C "$wt" rev-list --count origin/main..HEAD 2>/dev/null || echo '?')"
    if git -C "$E2E_REPO" show-ref --verify --quiet "refs/remotes/origin/$br"; then
      pushed="pushed, $(git -C "$wt" rev-list --count "origin/$br..HEAD") unpushed"
    else pushed="not pushed"; fi
    url="$(pr_url "$br")"
    say "$k  $br  ${n} uncommitted · ${ahead} commit(s) · $pushed${url:+ · PR $url}"
  done
}

cmd_pr() {              # $1 = KEY, $2 = title, $3 = body file
  local key="$1" title="$2" body="$3" wt br fe url
  [[ "$title" =~ ^[A-Z]+-[0-9]+:\  ]] || die "the title must be '<KEY>: <imperative subject>' (their GIT_WORKFLOW.md § Commits; it becomes main's squash subject)" 2
  wt="$(e2e_tree "$key")"; fe="$(fe_tree "$key")"
  [[ -d "$wt" ]] || die "no e2e worktree for $key" 3
  br="$(git -C "$wt" branch --show-current)"
  url="$(pr_url "$br")"
  [[ -n "$url" ]] && { say "READY: $url · already open"; return 0; }
  [[ -z "$(git -C "$wt" status --porcelain | grep -v ' env/\.env\.local$' || true)" ]] \
    || { say "REFUSED: uncommitted changes in $wt — commit them first (/dev-push)"; return 3; }
  [[ "$(git -C "$wt" rev-list --count origin/main..HEAD)" != "0" ]] || { say "REFUSED: $br has no commits — nothing to review"; return 3; }
  # the order the user set: the feature is on dev FIRST, then the tests go to review
  if [[ -d "$fe" ]]; then
    git_fetch "$fe" origin dev --quiet 2>/dev/null || true
    git -C "$fe" merge-base --is-ancestor HEAD origin/dev \
      || { say "REFUSED: $key's FE branch is not in origin/dev yet — the review PR opens after /dev-merge"; return 3; }
  else
    warn "no FE worktree for $key — could not confirm the feature is in dev"
  fi
  fetch_origin || { say "ERROR: git fetch failed in $E2E_REPO"; return 3; }
  ci_range_gates "$wt" || { say "REFUSED: fix the gate above in $wt first — the PR would open red"; return 3; }
  if ! git -C "$E2E_REPO" show-ref --verify --quiet "refs/remotes/origin/$br" \
     || [[ "$(git -C "$wt" rev-list --count "origin/$br..HEAD")" != "0" ]]; then
    git -C "$wt" push --quiet -u origin "$br" || { say "ERROR: push of $br failed"; return 3; }
  fi
  local args=(pr create -R "$E2E_REMOTE_SLUG" --base main --head "$br" --title "$title" --reviewer "$E2E_REVIEWER")
  if [[ -n "$body" ]]; then args+=(--body-file "$body"); else args+=(--body ""); fi
  url="$(gh "${args[@]}")" || { say "ERROR: gh pr create failed"; return 3; }
  [[ "$(git -C "$wt" rev-list --count HEAD..origin/main)" != "0" ]] \
    && warn "▲ $br is behind main — their rule is to merge main into the lane; conflicts are resolved by a human"
  say "READY: $url"
}

# ---------------------------------------------------------------- doctor / install / report / prune

login_lands() {   # $1 state file · $2 port → 0 when /leads opens off /auth/* with it (a revoked token passes any exp check)
  ( cd "$E2E_REPO" && STATE="$1" PORT="$2" timeout 60 node -e '
    const { chromium } = require("@playwright/test"); const fs = require("fs");
    (async () => { const s = JSON.parse(fs.readFileSync(process.env.STATE, "utf8")); const o = `http://localhost:${process.env.PORT}`;
      for (const x of s.origins || []) x.origin = o;
      const b = await chromium.launch(); const p = await (await b.newContext({ storageState: s })).newPage();
      await p.goto(o + "/leads", { waitUntil: "load" }).catch(() => {}); await p.waitForTimeout(3000);
      const ok = !new URL(p.url()).pathname.startsWith("/auth"); await b.close(); process.exit(ok ? 0 : 1); })()' ) >/dev/null 2>&1
}

cmd_doctor() {          # $1 = KEY ("" = none)
  local ok=0 v
  say "${c_bld}e2e.sh doctor${c_rst}  ${c_dim}($E2E_REPO)${c_rst}"
  if [[ -f "$E2E_REPO/playwright.config.ts" ]]; then say "  ${c_grn}✓${c_rst} repo        $(git -C "$E2E_REPO" log -1 --format='%h %s' | cut -c1-70)"
  else say "  ${c_red}✗${c_rst} repo        git clone git@github.com:$E2E_REMOTE_SLUG.git $E2E_REPO"; ok=1; fi
  # against the last fetch (doctor stays offline); setup fetches and fast-forwards
  v="$(git -C "$E2E_REPO" rev-list --count HEAD..origin/main 2>/dev/null || echo 0)"
  [[ "$v" == "0" ]] || say "  ${c_yel}▲${c_rst} main        $v commit(s) behind origin/main at the last fetch — the next e2e.sh setup fast-forwards it"
  if [[ -d "$E2E_REPO/node_modules/@playwright/test" ]]; then
    v="$("$E2E_REPO/node_modules/.bin/playwright" --version 2>/dev/null || true)"
    say "  ${c_grn}✓${c_rst} deps        ${v:-installed}"
  else say "  ${c_red}✗${c_rst} deps        bash .claude/scripts/e2e/e2e.sh install"; ok=1; fi
  # the browser build is pinned per Playwright version, so a deps bump leaves it missing until install
  v="$("$E2E_REPO/node_modules/.bin/playwright" install --dry-run chromium-headless-shell 2>/dev/null \
       | awk '/Install location:/ {print $3; exit}')"
  if [[ -n "$v" && -d "$v" ]]; then say "  ${c_grn}✓${c_rst} browser     ${v##*/}"
  else say "  ${c_red}✗${c_rst} browser     bash .claude/scripts/e2e/e2e.sh install"; ok=1; fi
  if [[ -e "$E2E_REPO/env/.env.local" ]]; then say "  ${c_grn}✓${c_rst} env         env/.env.local exists (contents are the user's; not read)"
  else say "  ${c_red}✗${c_rst} env         the user creates $E2E_REPO/env/.env.local — rules/flow-e2e-repo.md § Env"; ok=1; fi
  if hooks_on; then say "  ${c_grn}✓${c_rst} git hooks   core.hooksPath = .githooks (freshness + test-id gates run on commit)"
  else say "  ${c_red}✗${c_rst} git hooks   the user runs once: git -C $E2E_REPO config core.hooksPath .githooks"; ok=1; fi
  if port_listening "$GW_PORT"; then say "  ${c_grn}✓${c_rst} gateway     :$GW_PORT up"
  else say "  ${c_dim}·${c_rst} gateway     :$GW_PORT down — a run starts it"; fi
  if check_backend "$1"; then say "  ${c_grn}✓${c_rst} backend     $(backend_of "$1") answering"
  else say "  ${c_red}✗${c_rst} backend     $(backend_hint "$1")"; ok=1; fi
  if [[ -n "$1" ]]; then
    local port; port="$(port_of "$1")"
    if [[ -n "$port" ]] && port_listening "$port"; then say "  ${c_grn}✓${c_rst} serve       http://localhost:$port"
      # every saved login of this port must open the app before verify leans on it: a dead one is replaced by the
      # newest live state of the same role from another port, else ✗ now — not a mock mid-verify (L-056)
      local st="$ROOT/.claude/browser/.state" f g role src
      for f in "$st/localhost-$port"/*.json; do
        [[ -f "$f" ]] || continue; role="$(basename "$f" .json)"
        if login_lands "$f" "$port"; then say "  ${c_grn}✓${c_rst} login       $role"; continue; fi
        src=""; for g in $(ls -t "$st"/localhost-*/"$role".json 2>/dev/null); do [[ "$g" != "$f" ]] && login_lands "$g" "$port" && { src="$g"; break; }; done
        if [[ -n "$src" ]]; then cp "$f" "$f.dead"; python3 -I -c 'import json,sys; s=json.load(open(sys.argv[1]))
for o in s.get("origins",[]): o["origin"]=sys.argv[3]
json.dump(s,open(sys.argv[2],"w"))' "$src" "$f" "http://localhost:$port"; say "  ${c_yel}↻${c_rst} login       $role — dead here, ported from ${src%/*}"
        else say "  ${c_red}✗${c_rst} login       $role — dead on every port: the person logs in once (playwright-cli state-save)"; ok=1; fi
      done
    else say "  ${c_red}✗${c_rst} serve       $1 not served — /dev-serve $1"; ok=1; fi
    if [[ -d "$(e2e_tree "$1")" ]]; then say "  ${c_grn}✓${c_rst} worktree    $(e2e_tree "$1")"
    else say "  ${c_dim}·${c_rst} worktree    none yet — e2e.sh setup $1"; fi
  fi
  say ""
  if [[ $ok -eq 0 ]]; then say "${c_grn}ready to run${c_rst}"; else say "${c_yel}fix the ✗ lines above first${c_rst}"; fi
  return $ok
}

cmd_install() {
  need_repo
  # npm ci deletes and rebuilds node_modules — the very directory every e2e worktree links to, so it
  # waits for no one: any run still holding its lock (another session, another ticket) refuses it
  local l
  for l in "$(dirname "$(lock_path probe)")"/e2e-run-*.lock "$(lock_path e2e-main)"; do
    [[ -e "$l" ]] || continue
    ( flock -n -x 9 ) 9<>"$l" || die "an e2e run is active ($(cat "$l.holder" 2>/dev/null || basename "$l")) — install swaps node_modules under it; retry when it ends" 3
  done
  # held for the whole install: a run that starts during npm ci waits on its shared lock instead of
  # reading a half-rebuilt node_modules
  exec 7<>"$(lock_path e2e-main)"; flock -n -x 7 || die "an e2e run started meanwhile — retry when it ends" 3
  ( cd "$E2E_REPO" && npm ci --no-audit --no-fund && npx playwright install chromium chromium-headless-shell )
  say "${c_grn}ready${c_rst}"
}

cmd_report() {          # $1 = KEY, $2 = port
  local html="$ART_ROOT/runs/$1/html"
  [[ -f "$html/index.html" ]] || die "no HTML report for $1 yet — run something first" 2
  ( cd "$E2E_REPO" && exec setsid nohup "$E2E_REPO/node_modules/.bin/playwright" show-report "$html" --host 127.0.0.1 --port "$2" ) \
    >"$ART_ROOT/report.log" 2>&1 &
  local i; for i in $(seq 1 20); do port_listening "$2" && break; sleep 0.5; done
  port_listening "$2" || die "report server did not start (log: $ART_ROOT/report.log)" 3
  say "READY: http://127.0.0.1:$2  ${c_dim}($1's last run; stop: fuser -k $2/tcp)${c_rst}"
}

cmd_ui() {              # $1 = KEY, $2 = port, $3.. = spec files (optional filter)
  # Playwright UI mode: the test tree, run by click, each step replayed with DOM / network / console.
  # For a person watching, not for the flow: no run cache, no run.log, and no run lock — it stays open
  # for hours, and holding the lock would stall the ticket's own runs. The Desktop Chrome project only:
  # their API specs write stl-dev state every developer shares (rules/flow-e2e-repo.md § Which tests run).
  # One per ticket, on 9400 + the serve's offset (:4202 → :9402), so tickets never take each other's.
  # `ui.pid` (`<pid> <port>`) is how a second call tells an open one: it reports the URL instead of starting another.
  local key="$1" port="$2"; shift 2
  local wt base art log pid
  need_key "$key"; need_repo; need_deps
  wt="$(run_tree files "$key")"; base="$(serve_url "$key")"
  [[ -n "$port" ]] || port=$(( 9400 + ${base##*:} - 4200 ))
  art="$ART_ROOT/runs/$key"; mkdir -p "$art"; log="$art/ui.log"
  if read -r pid _ <"$art/ui.pid" 2>/dev/null && kill -0 "$pid" 2>/dev/null && port_listening "$port"; then
    say "READY: http://127.0.0.1:$port  ${c_dim}(already open · stop: kill $pid)${c_rst}"; return 0
  fi
  check_backend "$key" || die "refusing to open UI mode: $(backend_hint "$key") (E2E_IGNORE_BE=1 overrides)" 3
  [[ -e "$E2E_REPO/env/.env.local" ]] || die "no env/.env.local in $E2E_REPO — the user creates it (rules/flow-e2e-repo.md § Env); agents never read it" 3
  [[ -e "$wt/env/.env.local" ]] || ln -sfn "$E2E_REPO/env/.env.local" "$wt/env/.env.local"
  port_listening "$port" && die "port $port is taken — an open UI mode? stop it: fuser -k $port/tcp, or --port N" 3
  local api; api="$(api_url "$key")"
  [[ "$api" == "http://127.0.0.1:$GW_PORT" ]] && ensure_gateway
  rm -f "$art/ui.pid"
  # CF_ACCESS_* blanked and the Slack webhook pinned dead, exactly as in cmd_run
  ( cd "$wt" && exec env -u CI BASE_URL="$base" API_URL="$api" ENV_NAME=local \
      CF_ACCESS_CLIENT_ID= CF_ACCESS_CLIENT_SECRET= \
      SLACK_WEBHOOK_URL="http://127.0.0.1:9/local-run-never-posts" \
      PLAYWRIGHT_HTML_OUTPUT_DIR="$art/ui-html" PLAYWRIGHT_HTML_OPEN=never \
      setsid nohup "$E2E_REPO/node_modules/.bin/playwright" test --ui --ui-host 127.0.0.1 --ui-port "$port" \
        --project="$UI_PROJECT" --output "$art/ui-results" "$@" ) >"$log" 2>&1 &
  pid=$!   # no job control here: the subshell is no group leader, so setsid and nohup exec in place — $! is playwright
  local i; for i in $(seq 1 60); do port_listening "$port" && break; sleep 0.5; done
  port_listening "$port" || die "UI mode did not start (log: $log)" 3
  printf '%s %s\n' "$pid" "$port" >"$art/ui.pid"
  say "${c_bld}e2e ui${c_rst} $key ${c_dim}→${c_rst} $base ${c_dim}· api${c_rst} $api ${c_dim}· $wt${c_rst}"
  say "READY: http://127.0.0.1:$port  ${c_dim}(stop: kill $pid)${c_rst}"
}

cmd_prune() {           # $1 = days
  [[ "$1" =~ ^[0-9]+$ ]] || die "--days wants a whole number" 2
  local dir
  for dir in "$ART_ROOT"/runs/*/results "$ART_ROOT"/runs/*/html "$ART_ROOT/cli"; do
    [[ -d "$dir" ]] || continue
    find "$dir" -mindepth 1 -type f -mtime +"$1" -delete 2>/dev/null || true
    find "$dir" -mindepth 1 -type d -empty -delete 2>/dev/null || true
    say "${c_dim}prune${c_rst} ${dir#"$ROOT"/} >$1 d"
  done
}

usage() { awk 'NR==1{next} !/^#/{exit} {sub(/^# ?/,""); print}' "${BASH_SOURCE[0]}"; }

# ---------------------------------------------------------------- args

[[ $# -gt 0 ]] || { usage; exit 2; }
CMD="$1"; shift
KEY=""; GREP=""; HEADED=0; NO_CACHE=0; FORCE=0; TITLE=""; BODY=""; PORT=""; DAYS=14; POS=(); KNOWN_RED=""; TREE=""; WAIT=300
ACCOUNTS=(); [[ -z "${E2E_ACCOUNTS:-}" ]] || IFS=',' read -ra ACCOUNTS <<<"$E2E_ACCOUNTS"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --key)       KEY="$2"; shift 2 ;;
    --grep)      GREP="$2"; shift 2 ;;
    --known-red) KNOWN_RED="$2"; shift 2 ;;
    --title)     TITLE="$2"; shift 2 ;;
    --body-file) BODY="$2"; shift 2 ;;
    --port)      PORT="$2"; shift 2 ;;
    --days)      DAYS="$2"; shift 2 ;;
    --tree)      TREE="$2"; shift 2 ;;
    --account)   ACCOUNTS+=("$2"); shift 2 ;;
    --wait)      WAIT="$2"; shift 2 ;;
    --headed)    HEADED=1; shift ;;
    --no-cache)  NO_CACHE=1; shift ;;
    --force)     FORCE=1; shift ;;
    --force-live) FORCE=live; shift ;;
    -h|--help)   usage; exit 0 ;;
    -*)          die "unknown flag: $1" 2 ;;
    *)           POS+=("$1"); shift ;;
  esac
done
first="${POS[0]:-}"
# a bare KEY argument is accepted where a command takes one KEY
[[ -z "$KEY" && "$first" =~ ^[A-Z][A-Z0-9]*-[0-9]+$ && "$CMD" != "run" ]] && KEY="$first"

case "$CMD" in
  setup)    need_key "$KEY"; cmd_setup "$KEY" ;;
  run)
    [[ ${#POS[@]} -gt 0 ]] || die "run needs a scope: own · planned · ticket · affected · <spec file>…" 2
    case "$first" in
      own|planned|ticket|affected) cmd_run "$first" "$KEY" "$GREP" "$HEADED" ;;
      *)                   cmd_run files "$KEY" "$GREP" "$HEADED" "${POS[@]}" ;;
    esac ;;
  affected) need_key "$KEY"; cmd_affected "$KEY" ;;
  lint)     need_key "$KEY"; cmd_lint "$KEY" ;;
  status)   cmd_status "$KEY" ;;
  pr)       need_key "$KEY"; [[ -n "$TITLE" ]] || die "pr needs --title '<KEY>: <subject>'" 2; cmd_pr "$KEY" "$TITLE" "$BODY" ;;
  teardown) need_key "$KEY"; cmd_teardown "$KEY" "$FORCE" ;;
  report)   need_key "$KEY"; cmd_report "$KEY" "${PORT:-9331}" ;;
  ui)       # the bare KEY was lifted into KEY above — drop it from the spec filter (it would match no file)
            [[ -n "$KEY" && "$first" == "$KEY" ]] && POS=("${POS[@]:1}")
            cmd_ui "$KEY" "$PORT" "${POS[@]}" ;;
  code-id)  [[ -n "$first" ]] || die "code-id needs <KEY | e2e worktree>" 2
            if [[ -d "$first" ]]; then wt="$first"; else need_key "$KEY"; wt="$(e2e_tree "$KEY")"; fi
            [[ -d "$wt" ]] || die "no e2e worktree at $wt" 3
            if [[ -n "$TREE" ]]; then e2e_code_id "$wt" --tree "$TREE" "${POS[@]:1}"; else e2e_code_id "$wt" "${POS[@]:1}"; fi ;;
  doctor)   cmd_doctor "$KEY" ;;
  install)  cmd_install ;;
  prune)    cmd_prune "$DAYS" ;;
  account)  # take|give|status <email> --key KEY — the owner is the KEY (+ the driver's session tag when given as KEY-tag)
            act="${POS[0]:-}"; email="${POS[1]:-}"
            [[ "$email" == *@* ]] || die "account take|give|status <email> --key KEY" 2
            case "$act" in
              take)   need_key "$KEY"; set +e; account_take "$email" "$KEY" "$WAIT"; rc=$?; set -e
                      [[ $rc -ne 0 ]] || say "TAKEN: account $email — $KEY (give it after the row's record)"; exit "$rc" ;;
              give)   need_key "$KEY"; if account_give "$email" "$KEY"; then say "GIVEN: account $email"; else say "NOT-HELD: account $email is not $KEY's — nothing released"; fi ;;
              status) if h="$(account_holder "$email")"; then say "HELD: $h"; else say "FREE"; fi ;;
              *)      die "account take|give|status <email> --key KEY" 2 ;;
            esac ;;
  help)     usage ;;
  *)        die "unknown command: $CMD (setup · run · affected · lint · status · pr · teardown · report · ui · code-id · doctor · install · prune · account)" 2 ;;
esac
