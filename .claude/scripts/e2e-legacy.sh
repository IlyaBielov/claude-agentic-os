#!/usr/bin/env bash
# e2e-legacy.sh — the FROZEN OS-local suite in .claude/e2e/<capability>/ (was e2e.sh until 2026-10-12).
# Since then a ticket's tests are written in the company e2e repo (e2e.sh, rules/e2e-repo.md); this
# suite is not ported (user, 2026-10-12): this script stays only to promote a pre-2026-10-12 pending file
# (/dev-spec-sync) and for a run the user asks for by hand. Every `e2e.sh` below means this file.
#
# The capability-anchored acceptance suite lives in .claude/e2e/<capability>/ and is
# NOT owned by any ticket: the base URL is a parameter, so the same suite runs against
# a ticket worktree's port, against :4200, or against anything else that serves the app.
#
#   e2e.sh run [<capability> | --all | --own] [--key KEY | --url URL] [--visual] [--headed] [--grep RE] [--diff]
#              [--no-quarantine] [--no-cache]
#                                                          # --own: only <KEY>.pending.spec.ts, every capability
#   e2e.sh quarantine                                      # the promoted tests a run skips (red on 2+ trees ≥2 days)
#   e2e.sh baseline <capability> [--key KEY | --url URL]   # re-approve visual snapshots
#   e2e.sh status                                          # capabilities + tests + pending + last full run/verdict
#   e2e.sh list                                            # alias of status
#   e2e.sh coverage [--cap C]                              # spec ↔ suite by NAME (e2e-trace.py)
#   e2e.sh check <KEY>                                     # the ticket's pending tests vs its delta
#   e2e.sh promote <KEY> [--apply]                         # pending → suite (run by /dev-spec-sync)
#   e2e.sh lint [--key KEY]                                # every spec file still parses (--list, no browser)
#   e2e.sh ui [<capability> | --all] [--key KEY] [--port N] # Playwright UI mode in YOUR browser (detached):
#                                                          #   the test tree, run/watch any test, live view, traces
#   e2e.sh ui-stop                                         # close it (releases the run lock it holds)
#   e2e.sh report [--key KEY] [--port N]                   # a run's HTML report (detached; every test + trace) —
#                                                          #   that KEY's last run, else the newest run of any slot
#   e2e.sh doctor [--key KEY | --url URL]                  # deps, browser, creds, backend, serve
#   e2e.sh install                                         # deps + browser
#   e2e.sh prune [--days N]                                # drop run artifacts older than N days (14)
#
# Pending tests (since 2026-10-06): a test authored inside a ticket lives in
# <capability>/<KEY>.pending.spec.ts and runs ONLY under `--key <KEY>` — it certifies unmerged work, so
# on any other tree it would be red without being a regression. `--key` also skips the promoted
# describes of the requirements the ticket MODIFIES/REMOVES (E2E_SUPERSEDED, from its scenarios.md);
# its pending file carries their new version. /dev-spec-sync promotes both sides at once
# (`promote --apply`), so the suite and spec.md change in the same step.
#
# --diff (the Commit & PR gate's run, `--all --key KEY --diff`): exit 0 when every red test was
# already red on another tree (KNOWN, listed with its age), exit 1 on any NEW red — a red the ticket
# introduced, or its own pending test. Only NEW reds are the ticket's to explain.
#
# Which run when (2026-10-09): a verify round runs `--own --key KEY` — the ticket's own pending tests,
# seconds — and the whole suite runs once, at the Commit & PR gate (`--all --key KEY --diff`). The
# promoted tests stay: they are the record of what each ticket changed, and that gate is their run.
#
# Run cache (2026-10-09 — 100 capability runs in 4 days, ~12 per ticket where one per round was meant):
# a `--key` run whose worktree code, spec files and arguments are the same as that slot's last
# finished run prints the saved result instead of running again (`--no-cache` runs anyway).
#
# Not run on a ticket's tree (since 2026-10-09 — they made a third of the suite red on every tree):
#   - BASE: a promoted `<OTHER-KEY>.spec.ts` whose ticket has no `[OTHER-KEY]` commit in the tree. Specs
#     are promoted once a PR merges into dev, but every branch is cut from origin/main, so until the
#     release that test asserts code the tree does not have. Listed by name; runs again once main has it.
#   - QUARANTINE: a capability-file test red on 2+ trees ≥2 days and green nowhere since
#     (`e2e-record.py quarantine`). Skipped visibly by the fixture, except under --diff (which keeps
#     their record honest: a green there lifts the quarantine), --grep, or --no-quarantine.
#
# Layout (everything the browser layer produces lives HERE, since 2026-09-08; per run SLOT since
# 2026-10-08 — slot = the --key, else the origin `localhost-<port>`):
#   .claude/e2e/.artifacts/runs/<slot>/results/  suite traces + screenshots of failed tests (playwright outputDir)
#   .claude/e2e/.artifacts/runs/<slot>/html/     that slot's last HTML report   .artifacts/cli/  playwright-cli snapshots/logs
#   .claude/e2e/.artifacts/runs/<slot>/run.log   that slot's current / last run (`# e2e` header, `# exit` footer), read
#                                                live by dev-hud; .artifacts/run.log is a symlink to the newest one
#   .claude/e2e/.state/localhost-<port>/<role>.json  login storageState, shared by the suite AND the
#   verify agent's playwright-cli sessions (per origin — a :4204 token is dead on :4201).
#   .claude/e2e/cli.config.json  the playwright-cli profile, reached via PLAYWRIGHT_MCP_CONFIG (settings.local.json env).
#
# Exit codes: 0 pass · 1 test failure · 2 usage · 3 environment not ready.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
. "$ROOT/.claude/scripts/lib/ws.sh"
E2E_DIR="$ROOT/.claude/e2e"
PORTS_FILE="$ROOT/.worktrees/.ports"
RUNS_FILE="$E2E_DIR/.last-run.json"
UI_PORT=""                       # set by `ui`: cmd_run then serves UI mode instead of running
UI_PID_FILE="$E2E_DIR/.artifacts/ui.pid"
UI_LOG="$E2E_DIR/.artifacts/ui.log"
RAW_FILE=""                      # set by use_slot: <slot>/last-run.raw.json
LOCK_FILE=""                     # set by use_slot: one run lock per ORIGIN (serve), not per workspace
RECORD_LOCK="$(lock_path e2e-record)"   # the short critical section around .last-run.json
ART_DIR=""                       # set by use_slot: .artifacts/runs/<slot>
E2E_LOCK_WAIT="${E2E_LOCK_WAIT:-900}"

c_red=$'\033[31m'; c_grn=$'\033[32m'; c_yel=$'\033[33m'; c_dim=$'\033[2m'; c_bld=$'\033[1m'; c_rst=$'\033[0m'
say()  { printf '%s\n' "$*"; }
warn() { printf '%s%s%s\n' "$c_yel" "$*" "$c_rst" >&2; }
die()  { printf '%s%s%s\n' "$c_red" "$1" "$c_rst" >&2; exit "${2:-3}"; }

# ---------------------------------------------------------------- base URL

resolve_base_url() {   # $1 = explicit url ("" if none), $2 = ticket key ("" if none)
  local url="$1" key="$2" port
  if [[ -n "$url" ]]; then printf '%s' "${url%/}"; return; fi

  if [[ -n "$key" ]]; then
    [[ -f "$PORTS_FILE" ]] || die "no $PORTS_FILE — nothing has been served yet"
    port="$(port_of "$key")"
    [[ -n "$port" ]] || die "no port for $key in .worktrees/.ports — serve it first: /dev-serve $key"
    port_listening "$port" || die "$key is assigned :$port but nothing is listening — /dev-serve $key"
    printf 'http://localhost:%s' "$port"; return
  fi

  # No hint: use the single live worktree serve, or refuse to guess between several.
  local live=() k p
  if [[ -f "$PORTS_FILE" ]]; then
    while IFS='=' read -r k p; do
      [[ -n "${k:-}" && -n "${p:-}" ]] || continue
      port_listening "$p" && live+=("$k=$p")
    done < "$PORTS_FILE"
  fi
  case "${#live[@]}" in
    1) printf 'http://localhost:%s' "${live[0]#*=}" ;;
    0) die "no worktree is being served — start one (/dev-serve <KEY>) or pass --url" ;;
    *) die "several serves are live (${live[*]}) — say which with --key <KEY> or --url" ;;
  esac
}

# ---------------------------------------------------------------- creds
#
# Passwords for the ilya-* dev accounts live in the workspace creds file, which agents may not read.
# It is sourced in a SUBSHELL so only the derived E2E_* names reach this shell and npx playwright;
# values travel through a command substitution and are never printed (`doctor` names variables only).

CREDS_FILE="$ROOT/.claude/.istl-creds"
CRED_SHARED_CANDIDATES=(ISTL_PASSWORD ISTL_DEV_PASSWORD ISTL_PW DEV_PASSWORD E2E_PW_DEFAULT PASSWORD)
KNOWN_ROLES=(wholesaler admin company-owner company-user buyer)
CREDS_STATE="missing"
CREDS_SHARED_NAME=""
CREDS_ROLE_NAMES=()

creds_derive() (        # subshell → shell statements: `export E2E_…=…` + the names found
  set +eu
  # shellcheck disable=SC1090
  source "$CREDS_FILE" >/dev/null 2>&1
  local name role key v
  for name in "${CRED_SHARED_CANDIDATES[@]}"; do
    if [[ -n "${!name:-}" ]]; then
      printf 'export E2E_PW_DEFAULT=%q\nCREDS_SHARED_NAME=%q\n' "${!name}" "$name"
      break
    fi
  done
  for role in "${KNOWN_ROLES[@]}"; do
    key="$(printf '%s' "$role" | tr 'a-z-' 'A-Z_')"
    for v in "ISTL_${key}_PASSWORD" "${key}_PASSWORD" "ISTL_PW_${key}"; do
      if [[ -n "${!v:-}" ]]; then
        printf 'export E2E_PW_%s=%q\nCREDS_ROLE_NAMES+=(%q)\n' "$key" "${!v}" "$v"
        break
      fi
    done
    v="ISTL_${key}_EMAIL"
    [[ -n "${!v:-}" ]] && printf 'export E2E_EMAIL_%s=%q\n' "$key" "${!v}"
  done
  return 0
)

load_creds() {          # exports E2E_PW_DEFAULT / E2E_PW_<ROLE> / E2E_EMAIL_<ROLE>, nothing else
  [[ -f "$CREDS_FILE" ]] || { CREDS_STATE="missing"; return 0; }
  local derived
  derived="$(creds_derive)"
  eval "$derived"

  if [[ -n "${E2E_PW_DEFAULT:-}" || ${#CREDS_ROLE_NAMES[@]} -gt 0 ]]; then
    CREDS_STATE="ok"
  else
    CREDS_STATE="unrecognised"
  fi
}

# ---------------------------------------------------------------- capabilities

TRACE="$ROOT/.claude/scripts/e2e-trace.py"

in_tree() {             # $1 = worktree, $2 = ticket key → 0 when a commit of that ticket is in the tree's HEAD
  [[ -n "$(git -C "$1" log -1 --format=%h -F --grep="[$2]" HEAD 2>/dev/null)" ]]
}

spec_files() {          # $1 = capability | --all | --own, $2 = ticket key ("" = none): promoted files + that key's pending
  # A promoted file named after ANOTHER ticket runs on this ticket's tree only when that ticket's
  # commits are in it (BASE in the header); the files left out are named on stderr.
  local dirs=() d f k wt=""
  [[ -n "$2" && -d "$ROOT/.worktrees/$2" ]] && wt="$ROOT/.worktrees/$2"
  if [[ "$1" == "--own" ]]; then
    [[ -n "$2" ]] || die "--own needs --key KEY (it runs that ticket's pending tests)" 2
    find "$E2E_DIR" -mindepth 2 -maxdepth 2 -name "$2.pending.spec.ts" -not -path '*/node_modules/*' | sort
    return 0
  fi
  if [[ "$1" == "--all" ]]; then
    for d in "$E2E_DIR"/*/; do dirs+=("${d%/}"); done
  else
    [[ -d "$E2E_DIR/$1" ]] || die "no such capability: $1 (see: e2e.sh status)" 2
    dirs=("$E2E_DIR/$1")
  fi
  for d in "${dirs[@]}"; do
    while IFS= read -r f; do
      k="$(basename "$f" .spec.ts)"
      if [[ -n "$wt" && "$k" =~ ^([A-Z][A-Z0-9]*-[0-9]+)(-[0-9]+)?$ && "${BASH_REMATCH[1]}" != "$2" ]] \
         && ! in_tree "$wt" "${BASH_REMATCH[1]}"; then
        printf '%s  not in this tree: %s — %s is in dev, not in %s'"'"'s base yet%s\n' \
          "$c_dim" "${f#"$E2E_DIR"/}" "${BASH_REMATCH[1]}" "$2" "$c_rst" >&2
        continue
      fi
      printf '%s\n' "$f"
    done < <(find "$d" -maxdepth 1 -name '*.spec.ts' ! -name '*.pending.spec.ts')
    [[ -n "$2" && -f "$d/$2.pending.spec.ts" ]] && printf '%s\n' "$d/$2.pending.spec.ts"
  done | sort
  return 0
}

superseded_json() {     # $1 = ticket key → JSON list of the requirement names its delta MODIFIES/REMOVES
  [[ -n "$1" ]] || { printf '[]'; return; }
  python3 "$TRACE" delta "$1" --sections MODIFIED,REMOVED 2>/dev/null \
    | python3 -c 'import json,sys; print(json.dumps([l.strip() for l in sys.stdin if l.strip()]))'
}

roles_used() {          # roles referenced by the given spec files -> E2E_ROLES
  grep -ho "asRole([\"'][a-z-]*[\"'])" "$@" 2>/dev/null \
    | sed "s/.*([\"']\([a-z-]*\)[\"']).*/\1/" | sort -u | paste -sd, - || true
}

# ---------------------------------------------------------------- checks

run_fingerprint() {     # $1 = worktree, rest = spec files → one sha over the code, the suite and $RUN_ARGS
  local wt="$1" idx tree d; shift
  idx="$(mktemp)"
  # a copy of the real index keeps the stat cache: only files changed since it are hashed again
  cp "$(git -C "$wt" rev-parse --path-format=absolute --git-path index)" "$idx" 2>/dev/null || { rm -f "$idx"; return 1; }
  tree="$(GIT_INDEX_FILE="$idx" git -C "$wt" add -A 2>/dev/null && GIT_INDEX_FILE="$idx" git -C "$wt" write-tree 2>/dev/null)" \
    || { rm -f "$idx"; return 1; }
  rm -f "$idx"
  {
    printf '%s\n%s\n' "$tree" "$RUN_ARGS"
    for d in $(printf '%s\n' "$@" | xargs -n1 dirname | sort -u); do cat "$d"/*.ts; done
    cat "$E2E_DIR"/fixtures/*.ts "$E2E_DIR/playwright.config.ts"
  } | sha1sum | cut -d' ' -f1
}

check_deps() { [[ -d "$E2E_DIR/node_modules/@playwright/test" ]]; }

check_backend() {       # v1, v2 and search-service must be READY (be-lib's readiness routes), and the
  [[ "${E2E_IGNORE_BE:-0}" == "1" ]] && return 0      # monorepo's rabbit bus must accept TCP (no HTTP there)
  ( . "$ROOT/.claude/scripts/be-lib.sh" >/dev/null 2>&1 || exit 1
    backend_healthy "$BE_PORT" "$BE_HEALTH_PATH" && backend_healthy "$MONO_PORT" "$MONO_HEALTH_PATH" \
      && backend_healthy "$SEARCH_PORT" "$SEARCH_HEALTH_PATH" \
      && port_listening "$RABBIT_PORT" )
}

# ---------------------------------------------------------------- run slot + lock
#
# Until 2026-10-08 one workspace-wide lock serialized EVERY run: a 15-min `--all --diff` at one
# ticket's Commit & PR held up every other session's verify (ISTL-7707 waited behind ISTL-7691). What
# two runs actually share, and how each is now kept apart:
#   - output paths (traces, zips, the HTML report, the raw JSON) → one directory per SLOT
#     (.artifacts/runs/<KEY | localhost-<port>>/), handed to playwright.config.ts as E2E_ARTIFACTS;
#   - login state → .state/ was already keyed by origin (ISTL-7542). Sessions of the same ilya-*
#     account on two origins do not evict each other: login JWTs are stateless and only
#     force_auth_date (password set/change flows) revokes them — ispeedtolead-be controllers/auth.js
#     login + middlewear/passport.js, checked 2026-10-08;
#   - .last-run.json → folded under its own short lock (RECORD_LOCK), never the whole run.
# What still serializes: two runs against the SAME serve (one origin, one browser-state cache, the UI
# mode on it) — the lock is per origin.
use_slot() {            # $1 = base URL, $2 = key ("" = none) → ART_DIR / RAW_FILE / LOCK_FILE / E2E_ARTIFACTS
  local origin
  origin="$(printf '%s' "$1" | sed -E 's#^[a-z]+://##; s#/.*$##; s#[^A-Za-z0-9]+#-#g')"
  ART_DIR="$E2E_DIR/.artifacts/runs/${2:-$origin}"
  RAW_FILE="$ART_DIR/last-run.raw.json"
  LOCK_FILE="$(lock_path "e2e-run-$origin")"
  mkdir -p "$ART_DIR"
  export E2E_ARTIFACTS="$ART_DIR"
}

acquire_run_lock() {    # $1 = what this run is, for the holder line another run prints while it waits
  command -v flock >/dev/null 2>&1 || {
    warn "flock unavailable — running WITHOUT the e2e run lock; a concurrent run on this serve may corrupt this one"
    return 0
  }
  exec 9>"$LOCK_FILE"
  if ! flock -n 9; then
    # One line, at once, naming the holder: a caller that sees it knows it is queued, not hung.
    say "WAITING: $(cat "$LOCK_FILE.holder" 2>/dev/null || echo 'another run') holds the e2e lock for this serve - waiting up to ${E2E_LOCK_WAIT}s"
    flock -w "$E2E_LOCK_WAIT" 9 || die \
      "timed out after ${E2E_LOCK_WAIT}s waiting for the e2e run lock ($LOCK_FILE) - another run on this serve is still going (E2E_LOCK_WAIT= raises the wait)" 3
  fi
  printf '%s · pid %s · since %s\n' "$1" "$$" "$(date +%H:%M:%S)" >"$LOCK_FILE.holder"
}

# ---------------------------------------------------------------- run record

record_run() {          # $1 scope · $2 exit · $3 url · $4 grep · $5 key · $6 diff(0|1) → prints the diff, returns its verdict
  command -v python3 >/dev/null || return "$2"
  # runs on other serves fold into the same file: serialize only this read-modify-write (fd 8)
  ( command -v flock >/dev/null 2>&1 && { exec 8>"$RECORD_LOCK"; flock -w 120 8 || true; }
    python3 "$ROOT/.claude/scripts/e2e-record.py" fold "$RUNS_FILE" "$RAW_FILE" "$1" "$2" "$3" "$4" "$5" "$6" )
}

# ---------------------------------------------------------------- commands

cmd_install() {
  say "${c_bld}installing e2e deps${c_rst} ($E2E_DIR)"
  (cd "$E2E_DIR" && npm install --no-fund --no-audit)
  (cd "$E2E_DIR" && npx playwright install chromium chromium-headless-shell)
  say "${c_grn}ready${c_rst}"
}

cmd_status() { python3 "$ROOT/.claude/scripts/e2e-record.py" status "$RUNS_FILE"; }

cmd_lint() {            # $1 = key ("" = promoted files only). Parses every spec file, opens no browser.
  check_deps || die "e2e deps are not installed — run: bash .claude/scripts/e2e.sh install"
  local out code=0
  out="$(cd "$E2E_DIR" && E2E_BASE_URL=http://lint.invalid E2E_KEY="$1" E2E_ROLES= \
    npx playwright test --list --reporter=list 2>&1)" || code=$?
  if [[ $code -ne 0 ]]; then printf '%s\n' "$out" | tail -30; die "lint: the suite no longer parses" 1; fi
  say "${c_grn}lint ok${c_rst}  $(printf '%s\n' "$out" | grep -E '^Total: ' || true)"
}

cmd_doctor() {
  local url="$1" key="$2" ok=0 base found
  say "${c_bld}/dev-e2e doctor${c_rst}"

  if check_deps; then say "  ${c_grn}✓${c_rst} deps        @playwright/test installed"
  else say "  ${c_red}✗${c_rst} deps        run: bash .claude/scripts/e2e.sh install"; ok=1; fi

  local pwv
  if pwv="$(cd "$E2E_DIR" && npx playwright --version 2>/dev/null)"; then
    say "  ${c_grn}✓${c_rst} browser     $pwv"
  else say "  ${c_red}✗${c_rst} browser     run: bash .claude/scripts/e2e.sh install"; ok=1; fi

  load_creds
  case "$CREDS_STATE" in
    ok)
      found="$CREDS_SHARED_NAME"
      [[ ${#CREDS_ROLE_NAMES[@]} -gt 0 ]] && found="${found:+$found }${CREDS_ROLE_NAMES[*]}"
      say "  ${c_grn}✓${c_rst} creds       usable — provides:${found:+ $found}" ;;
    missing)
      say "  ${c_red}✗${c_rst} creds       workspace creds file not found (.claude/.istl-creds)"; ok=1 ;;
    unrecognised)
      say "  ${c_red}✗${c_rst} creds       creds file has none of the variable names this script looks for."
      say "              add ONE shared:  ${CRED_SHARED_CANDIDATES[*]}"
      say "              or per role:     ISTL_WHOLESALER_PASSWORD · ISTL_ADMIN_PASSWORD · …"; ok=1 ;;
  esac

  if check_backend; then say "  ${c_grn}✓${c_rst} backend     local BE answering"
  else say "  ${c_red}✗${c_rst} backend     local BE down/degraded — /dev-be-serve (a run now would fail for the wrong reason)"; ok=1; fi

  base="$(resolve_base_url "$url" "$key" 2>/dev/null || true)"
  if [[ -n "$base" ]]; then say "  ${c_grn}✓${c_rst} serve       $base"
  else say "  ${c_red}✗${c_rst} serve       nothing served — /dev-serve <KEY>, or pass --url"; ok=1; fi

  say ""
  if [[ $ok -eq 0 ]]; then say "${c_grn}ready to run${c_rst}"; else say "${c_yel}fix the ✗ lines above first${c_rst}"; fi
  return $ok
}

cmd_run() {
  local scope="$1" url="$2" key="$3" visual="$4" headed="$5" grep_re="$6" update="$7" diff="${8:-0}" noq="${9:-0}"
  local files base roles code=0 superseded quarantine="[]" nq=0 fp=""

  check_deps || die "e2e deps are not installed — run: bash .claude/scripts/e2e.sh install"

  # capture first: a die inside `< <(…)` only kills the subshell, and the empty list then
  # triggers a second, misleading "no spec files" error
  local listed
  listed="$(spec_files "$scope" "$key")" || exit $?
  files=()
  [[ -n "$listed" ]] && mapfile -t files <<<"$listed"
  if [[ ${#files[@]} -eq 0 && "$scope" == "--own" ]]; then
    say "${c_dim}no own tests yet: $key has no <capability>/$key.pending.spec.ts${c_rst}"; return 0
  fi
  [[ ${#files[@]} -gt 0 ]] || die "no spec files for '$scope' — author some with /dev-e2e author" 2

  base="$(resolve_base_url "$url" "$key")"
  use_slot "$base" "$key"

  superseded="$(superseded_json "$key")"
  if [[ "$diff" != "1" && -z "$grep_re" && "$noq" != "1" && "$update" != "1" && -z "$UI_PORT" ]]; then
    quarantine="$(python3 "$ROOT/.claude/scripts/e2e-record.py" quarantine "$RUNS_FILE" --json 2>/dev/null || printf '[]')"
    nq="$(printf '%s' "$quarantine" | grep -o '"file"' | wc -l)"
  fi

  # the run cache (header): same code + same tests + same arguments → the saved result, no browser
  if [[ -n "$key" && -d "$ROOT/.worktrees/$key" && "$NO_CACHE" != "1" && -z "$UI_PORT" && "$update" != "1" ]]; then
    # + what is skipped, and the serve's log time: a rebuild or a restart (a stale bundle fixed) is a new run
    RUN_ARGS="$scope|$base|$grep_re|$diff|$noq|$visual|$superseded|$quarantine|$(stat -c %Y "$ROOT/.worktrees/.serves/$key.log" 2>/dev/null || printf 0)"
    fp="$(run_fingerprint "$ROOT/.worktrees/$key" "${files[@]}")" || fp=""
    local cached_fp cached_code cached_at
    if [[ -n "$fp" && -f "$ART_DIR/cache" ]] && read -r cached_fp cached_code cached_at <"$ART_DIR/cache" \
       && [[ "$cached_fp" == "$fp" && -f "$ART_DIR/cache.log" ]]; then
      say "${c_bld}e2e${c_rst} ${scope}  ${c_dim}→${c_rst} ${base}  ${c_yel}CACHED${c_rst} — same code, tests and arguments as the run $(( ($(date +%s) - cached_at) / 60 )) min ago; not run again (--no-cache forces it)"
      cat "$ART_DIR/cache.log"
      return "$cached_code"
    fi
  fi

  if ! check_backend; then
    warn "⚠ local backend is down or degraded — every API-backed assertion would fail for the WRONG reason."
    die "refusing to run against a dead backend: /dev-be-serve first (E2E_IGNORE_BE=1 overrides)" 3
  fi

  load_creds
  [[ "$CREDS_STATE" == "ok" ]] || die "credentials not usable — run: bash .claude/scripts/e2e.sh doctor" 3

  roles="$(roles_used "${files[@]}")"
  export E2E_BASE_URL="$base"
  export E2E_ROLES="$roles"
  export E2E_KEY="$key"
  export E2E_SUPERSEDED="$superseded"
  export E2E_QUARANTINE="$quarantine"

  say "${c_bld}e2e${c_rst} ${scope}  ${c_dim}→${c_rst} ${base}  ${c_dim}roles:${c_rst} ${E2E_ROLES:-none (guest)}"
  local npend; npend=$(printf '%s\n' "${files[@]}" | grep -c '\.pending\.spec\.ts$' || true)
  [[ "$npend" -gt 0 ]] && say "${c_dim}  + $npend pending file(s) of $key (unmerged work — they run only under --key $key)${c_rst}"
  [[ "$superseded" != "[]" ]] && say "${c_dim}  superseded by $key's delta (skipped in promoted files): $superseded${c_rst}"
  [[ "$nq" -gt 0 ]] && say "${c_dim}  quarantined: $nq test(s) red on 2+ trees ≥2 days — skipped, not this ticket's (e2e.sh quarantine · --no-quarantine runs them)${c_rst}"

  acquire_run_lock "${key:-${base#*://}} ${scope}$([[ "$diff" == "1" ]] && printf ' --diff')"

  if [[ -n "$UI_PORT" ]]; then serve_ui "${files[@]}"; return $?; fi

  local args=(test)
  [[ "$visual" == "1" ]] || args+=(--grep-invert "@visual")
  [[ "$update" == "1" ]] && args+=(--update-snapshots)
  [[ "$headed" == "1" ]] && args+=(--headed)
  [[ -n "$grep_re" ]] && args+=(--grep "$grep_re")
  args+=("${files[@]}")

  rm -f "$RAW_FILE"   # a run that crashes before reporting must not fold in the previous run's verdict
  # run.log: this run's output with a header and an exit footer, so a reader outside the call (the
  # dev-hud pane) can show its progress live. Written under the slot's run lock: it is always the holder's.
  local run_log="$ART_DIR/run.log"
  printf '# e2e %s key=%s started=%s\n' "$scope" "$key" "$(date +%s)" >"$run_log"
  ln -sfn "runs/${ART_DIR##*/}/run.log" "$E2E_DIR/.artifacts/run.log"   # newest run, for a reader with no key
  (cd "$E2E_DIR" && PLAYWRIGHT_HTML_OPEN=never npx playwright "${args[@]}") 2>&1 | tee -a "$run_log" || code=$?
  printf '# exit %s\n' "$code" >>"$run_log"
  local result="$ART_DIR/result.txt" ret
  if [[ "$diff" == "1" ]]; then
    ret=0
    record_run "$scope" "$code" "$base" "$grep_re" "$key" 1 >"$result" || ret=$?
    case $ret in
      0) if [[ $code -eq 0 ]]; then say "${c_grn}PASS${c_rst}  $scope" >>"$result"
         else say "${c_grn}PASS (diff)${c_rst}  $scope — no NEW red; the KNOWN reds above were red on another tree too — not this ticket's" >>"$result"; fi ;;
      1) say "${c_red}FAIL (diff)${c_rst}  $scope — NEW red above; diagnose before shipping: /dev-e2e heal <capability>" >>"$result";;
      *) say "${c_red}ERROR${c_rst}  $scope — no test result at all (environment / setup)" >>"$result";;
    esac
  else
    ret=$code
    record_run "$scope" "$code" "$base" "$grep_re" "$key" 0 >/dev/null 2>&1 || true
    if [[ $code -eq 0 ]]; then
      say "${c_grn}PASS${c_rst}  $scope" >"$result"
    else
      { say "${c_red}FAIL${c_rst}  $scope  ${c_dim}(report: $ART_DIR/html/index.html)${c_rst}"
        say "${c_dim}a red test is two different facts — a real regression, or a stale selector.${c_rst}"
        say "${c_dim}diagnose before you touch it: /dev-e2e heal ${scope/#--all/<capability>}${c_rst}"; } >"$result"
    fi
  fi
  cat "$result"
  # cache only a run that produced test results (0 pass · 1 fail) and no global error (globalSetup, login):
  # an environment failure must run again once the environment is fixed
  if [[ -n "$fp" && ( $ret -eq 0 || $ret -eq 1 ) ]] && python3 "$ROOT/.claude/scripts/e2e-record.py" has-results "$RAW_FILE"; then
    # Playwright's closing summary (counts + the failed / flaky test names), then the verdict
    { awk '/^  [0-9]+ (failed|flaky|passed|skipped|did not run|interrupted)/{on=1} /^To open last HTML report/{on=0} on' "$run_log"
      cat "$result"; } >"$ART_DIR/cache.log"
    printf '%s %s %s\n' "$fp" "$ret" "$(date +%s)" >"$ART_DIR/cache"
  else
    rm -f "$ART_DIR/cache"
  fi
  return $ret
}

# UI mode is for a HUMAN to watch: the test tree with every capability/requirement/scenario, a run
# button per test, the live browser view, and the trace of each step. It is not a verdict, so nothing
# is recorded. It runs detached (the shell that started it returns at once) and KEEPS its serve's run
# lock fd: while it is open, an `e2e.sh run` against the SAME serve waits (E2E_LOCK_WAIT) — the UI shares
# that slot's artifacts and that origin's .state/ exactly like a run does; other serves run freely.
# Close it with `e2e.sh ui-stop`.
serve_ui() {            # $@ = spec files; env already exported by cmd_run
  if [[ -f "$UI_PID_FILE" ]] && kill -0 "$(cat "$UI_PID_FILE")" 2>/dev/null; then
    say "UI already open: $(grep -oE 'http://[^ ]+' "$UI_LOG" | tail -1) (e2e.sh ui-stop closes it)"; return 0
  fi
  mkdir -p "$(dirname "$UI_LOG")"
  ( cd "$E2E_DIR" && exec setsid nohup npx playwright test --ui-host=127.0.0.1 --ui-port="$UI_PORT" "$@" ) >"$UI_LOG" 2>&1 &
  echo $! >"$UI_PID_FILE"
  exec 9>&-             # the detached child keeps the lock; this shell lets go of its copy
  local i url=""
  for i in $(seq 1 60); do
    url="$(grep -oE 'http://(127\.0\.0\.1|localhost):[0-9]+[^ ]*' "$UI_LOG" | head -1 || true)"
    [[ -n "$url" ]] && break
    kill -0 "$(cat "$UI_PID_FILE")" 2>/dev/null || break
    sleep 0.5
  done
  [[ -n "$url" ]] || { tail -20 "$UI_LOG"; rm -f "$UI_PID_FILE"; die "UI mode did not start (log: $UI_LOG)" 3; }
  say "${c_grn}READY:${c_rst} $url  ${c_dim}(UI mode · not recorded · holds the e2e run lock until: e2e.sh ui-stop)${c_rst}"
}

cmd_ui_stop() {
  [[ -f "$UI_PID_FILE" ]] || { say "no UI open"; return 0; }
  local pid; pid="$(cat "$UI_PID_FILE")"
  kill -- -"$pid" 2>/dev/null || kill "$pid" 2>/dev/null || true
  rm -f "$UI_PID_FILE"
  say "UI closed (pid $pid) — the run lock is free"
}

cmd_report() {          # $1 = port, $2 = key ("" = the newest report of any slot)
  local html=""
  if [[ -n "$2" ]]; then html="$E2E_DIR/.artifacts/runs/$2/html"
  else html="$(ls -1dt "$E2E_DIR"/.artifacts/runs/*/html 2>/dev/null | head -1 || true)"; fi
  [[ -n "$html" && -f "$html/index.html" ]] || die "no HTML report yet${2:+ for $2} — run something first" 2
  ( cd "$E2E_DIR" && exec setsid nohup npx playwright show-report "$html" --host 127.0.0.1 --port "$1" ) \
    >"$E2E_DIR/.artifacts/report.log" 2>&1 &
  local i
  for i in $(seq 1 20); do port_listening "$1" && break; sleep 0.5; done
  port_listening "$1" || die "report server did not start (log: $E2E_DIR/.artifacts/report.log)" 3
  say "${c_grn}READY:${c_rst} http://127.0.0.1:$1  ${c_dim}(last run's report; stop: fuser -k $1/tcp)${c_rst}"
}

cmd_prune() {           # $1 = days
  local days="$1" dir n before after
  [[ "$days" =~ ^[0-9]+$ ]] || die "--days wants a whole number, got '$days'" 2
  for dir in "$E2E_DIR/.artifacts/cli" "$E2E_DIR/.artifacts/results" "$E2E_DIR"/.artifacts/runs/*/results; do
    [[ -d "$dir" ]] || continue
    before=$(du -sh "$dir" 2>/dev/null | cut -f1)
    n=$(find "$dir" -mindepth 1 -mtime +"$days" | wc -l)
    # files first, then the directories they emptied — never the dir itself
    find "$dir" -mindepth 1 -type f -mtime +"$days" -delete 2>/dev/null || true
    find "$dir" -mindepth 1 -type d -empty -delete 2>/dev/null || true
    after=$(du -sh "$dir" 2>/dev/null | cut -f1)
    say "${c_dim}prune${c_rst} ${dir#$ROOT/}  ${c_dim}>$days d:${c_rst} $n entries  ${c_dim}($before → $after)${c_rst}"
  done
}

# the whole leading comment block (after the shebang), however long it grows
usage() { awk 'NR==1{next} !/^#/{exit} {sub(/^# ?/,""); print}' "${BASH_SOURCE[0]}"; }

# ---------------------------------------------------------------- args

[[ $# -gt 0 ]] || { usage; exit 2; }

CMD="$1"; shift
URL=""; KEY=""; VISUAL=0; HEADED=0; GREP=""; SCOPE=""; DAYS=14; DIFF=0; APPLY=0; CAP=""; PORT=""; NOQ=0
NO_CACHE=0; RUN_ARGS=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --url)     URL="$2"; shift 2 ;;
    --key)     KEY="$2"; shift 2 ;;
    --grep)    GREP="$2"; shift 2 ;;
    --days)    DAYS="$2"; shift 2 ;;
    --visual)  VISUAL=1; shift ;;
    --diff)    DIFF=1; shift ;;
    --no-quarantine) NOQ=1; shift ;;
    --no-cache) NO_CACHE=1; shift ;;
    --own)     SCOPE="--own"; shift ;;
    --apply)   APPLY=1; shift ;;
    --cap)     CAP="$2"; shift 2 ;;
    --port)    PORT="$2"; shift 2 ;;
    --headed)  HEADED=1; shift ;;
    --all)     SCOPE="--all"; shift ;;
    -h|--help) usage; exit 0 ;;
    -*)        die "unknown flag: $1" 2 ;;
    *)         SCOPE="$1"; shift ;;
  esac
done

case "$CMD" in
  run)
    [[ -n "$SCOPE" ]] || SCOPE="--all"
    cmd_run "$SCOPE" "$URL" "$KEY" "$VISUAL" "$HEADED" "$GREP" 0 "$DIFF" "$NOQ" ;;
  baseline)
    [[ -n "$SCOPE" && "$SCOPE" != "--all" ]] \
      || die "baseline takes ONE capability (never --all — an eyeball per snapshot is the point)" 2
    cmd_run "$SCOPE" "$URL" "$KEY" 1 "$HEADED" "$GREP" 1 ;;
  list)    cmd_status ;;   # alias — status is the one view
  status)  cmd_status ;;
  quarantine) python3 "$ROOT/.claude/scripts/e2e-record.py" quarantine "$RUNS_FILE" ;;
  coverage) python3 "$TRACE" coverage ${CAP:+--cap "$CAP"} ;;
  check)   [[ -n "$SCOPE" ]] || die "check takes a ticket KEY" 2; python3 "$TRACE" check "$SCOPE" ;;
  promote)
    [[ -n "$SCOPE" ]] || die "promote takes a ticket KEY" 2
    if [[ $APPLY -eq 1 ]]; then
      python3 "$TRACE" promote "$SCOPE" --apply && cmd_lint ""
    else
      python3 "$TRACE" promote "$SCOPE"
    fi ;;
  lint)    cmd_lint "$KEY" ;;
  ui)
    [[ -n "$SCOPE" ]] || SCOPE="--all"
    UI_PORT="${PORT:-9330}"
    cmd_run "$SCOPE" "$URL" "$KEY" "$VISUAL" 0 "$GREP" 0 0 ;;
  ui-stop) cmd_ui_stop ;;
  report)  cmd_report "${PORT:-9331}" "$KEY" ;;
  doctor)  cmd_doctor "$URL" "$KEY" ;;
  install) cmd_install ;;
  prune)   cmd_prune "$DAYS" ;;
  -h|--help|help) usage ;;
  *)       die "unknown command: $CMD (run · baseline · list · status · quarantine · coverage · check · promote · lint · ui · ui-stop · report · doctor · install · prune · --help)" 2 ;;
esac
