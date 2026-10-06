#!/usr/bin/env bash
# e2e.sh — the deterministic half of /dev-e2e.
#
# The capability-anchored acceptance suite lives in .claude/e2e/<capability>/ and is
# NOT owned by any ticket: the base URL is a parameter, so the same suite runs against
# a ticket worktree's port, against :4200, or against anything else that serves the app.
#
#   e2e.sh run [<capability> | --all] [--key KEY | --url URL] [--visual] [--headed] [--grep RE]
#   e2e.sh baseline <capability> [--key KEY | --url URL]   # re-approve visual snapshots
#   e2e.sh status                                          # capabilities + test counts + last run/verdict
#   e2e.sh list                                            # alias of status
#   e2e.sh doctor [--key KEY | --url URL]                  # deps, browser, creds, backend, serve
#   e2e.sh install                                         # deps + browser
#   e2e.sh prune [--days N]                                # drop run artifacts older than N days (14)
#
# Layout (everything the browser layer produces lives HERE, since 2026-09-08):
#   .claude/e2e/.artifacts/results/  suite traces + screenshots of failed tests (playwright outputDir)
#   .claude/e2e/.artifacts/html/     last HTML report            .artifacts/cli/  playwright-cli snapshots/logs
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
RAW_FILE="$E2E_DIR/.artifacts/last-run.raw.json"
LOCK_FILE="$(lock_path e2e-run)"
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

capabilities() {
  find "$E2E_DIR" -mindepth 2 -maxdepth 2 -name '*.spec.ts' -printf '%h\n' 2>/dev/null \
    | xargs -r -n1 basename | sort -u
}

spec_files() {          # $1 = capability | --all
  if [[ "$1" == "--all" ]]; then
    find "$E2E_DIR" -mindepth 2 -maxdepth 2 -name '*.spec.ts' | sort
  else
    [[ -d "$E2E_DIR/$1" ]] || die "no such capability: $1 (see: e2e.sh status)" 2
    find "$E2E_DIR/$1" -maxdepth 1 -name '*.spec.ts' | sort
  fi
}

roles_used() {          # roles referenced by the given spec files -> E2E_ROLES
  grep -ho "asRole([\"'][a-z-]*[\"'])" "$@" 2>/dev/null \
    | sed "s/.*([\"']\([a-z-]*\)[\"']).*/\1/" | sort -u | paste -sd, - || true
}

# The one definition of "a test" (spec-coverage.sh reads it via `e2e.sh status`): a line-leading
# test( / test.only|skip|fixme(, so `.test(` regex calls never count.
TEST_RE="^[[:space:]]*test(\.(only|skip|fixme))?\("
count_tests() {         # $1 = capability
  grep -hcE "$TEST_RE" "$E2E_DIR/$1"/*.spec.ts 2>/dev/null \
    | awk '{s+=$1} END {print s+0}'
}

# ---------------------------------------------------------------- checks

check_deps() { [[ -d "$E2E_DIR/node_modules/@playwright/test" ]]; }

check_backend() {       # v1, v2 and search-service must be READY (be-lib's readiness routes), and the
  [[ "${E2E_IGNORE_BE:-0}" == "1" ]] && return 0      # monorepo's rabbit bus must accept TCP (no HTTP there)
  ( . "$ROOT/.claude/scripts/be-lib.sh" >/dev/null 2>&1 || exit 1
    backend_healthy "$BE_PORT" "$BE_HEALTH_PATH" && backend_healthy "$MONO_PORT" "$MONO_HEALTH_PATH" \
      && backend_healthy "$SEARCH_PORT" "$SEARCH_HEALTH_PATH" \
      && port_listening "$RABBIT_PORT" )
}

# ---------------------------------------------------------------- run lock
#
# .artifacts/ and .state/ are shared by EVERY worktree, and every role signs in as the same
# ilya-* account. Two runs at once therefore break each other two ways:
#   - they write the same trace/zip/report paths, which surfaces as ENOENT on a trace file;
#   - the second one's fresh login invalidates the token the first is already using, dropping
#     it on the signup screen mid-test — a failure that reads exactly like an FE regression.
# Neither is a fact about the app, so runs are serialized workspace-wide.
acquire_run_lock() {
  command -v flock >/dev/null 2>&1 || {
    warn "flock unavailable — running WITHOUT the workspace e2e lock; a concurrent run may corrupt this one"
    return 0
  }
  exec 9>"$LOCK_FILE"
  if flock -n 9; then return 0; fi
  say "${c_dim}⏳ another e2e run holds the workspace lock (shared .artifacts/ + .state/) - waiting up to ${E2E_LOCK_WAIT}s${c_rst}"
  flock -w "$E2E_LOCK_WAIT" 9 || die \
    "timed out after ${E2E_LOCK_WAIT}s waiting for the e2e run lock ($LOCK_FILE) - another run is still going (E2E_LOCK_WAIT= raises the wait)" 3
}

# ---------------------------------------------------------------- run record

record_run() {          # $1 = scope, $2 = exit code, $3 = base url
  command -v python3 >/dev/null || return 0
  python3 "$ROOT/.claude/scripts/e2e-record.py" "$RUNS_FILE" "$RAW_FILE" "$1" "$2" "$3" 2>/dev/null || true
}

# ---------------------------------------------------------------- commands

cmd_install() {
  say "${c_bld}installing e2e deps${c_rst} ($E2E_DIR)"
  (cd "$E2E_DIR" && npm install --no-fund --no-audit)
  (cd "$E2E_DIR" && npx playwright install chromium chromium-headless-shell)
  say "${c_grn}ready${c_rst}"
}

cmd_status() {
  local caps cap
  caps="$(capabilities)"
  [[ -n "$caps" ]] || { say "${c_dim}no capability is covered yet — author the first one with /dev-e2e author${c_rst}"; return 0; }
  printf '%-30s %5s  %-22s %s\n' "CAPABILITY" "TESTS" "LAST RUN" "RESULT"
  local -a lines=()
  # one python for all capabilities: rows come back in the order asked
  if command -v python3 >/dev/null; then
    mapfile -t lines < <(python3 "$ROOT/.claude/scripts/e2e-record.py" --lines "$RUNS_FILE" $caps)
  fi
  local i=0
  while read -r cap; do
    printf '%-30s %5s  %s\n' "$cap" "$(count_tests "$cap")" "${lines[$i]:-$(printf '%-22s %s' - -)}"
    i=$((i+1))
  done <<<"$caps"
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
  local scope="$1" url="$2" key="$3" visual="$4" headed="$5" grep_re="$6" update="$7"
  local files base roles code=0

  check_deps || die "e2e deps are not installed — run: bash .claude/scripts/e2e.sh install"

  # capture first: a die inside `< <(…)` only kills the subshell, and the empty list then
  # triggers a second, misleading "no spec files" error
  local listed
  listed="$(spec_files "$scope")" || exit $?
  files=()
  [[ -n "$listed" ]] && mapfile -t files <<<"$listed"
  [[ ${#files[@]} -gt 0 ]] || die "no spec files for '$scope' — author some with /dev-e2e author" 2

  base="$(resolve_base_url "$url" "$key")"

  if ! check_backend; then
    warn "⚠ local backend is down or degraded — every API-backed assertion would fail for the WRONG reason."
    die "refusing to run against a dead backend: /dev-be-serve first (E2E_IGNORE_BE=1 overrides)" 3
  fi

  load_creds
  [[ "$CREDS_STATE" == "ok" ]] || die "credentials not usable — run: bash .claude/scripts/e2e.sh doctor" 3

  roles="$(roles_used "${files[@]}")"
  export E2E_BASE_URL="$base"
  export E2E_ROLES="$roles"

  say "${c_bld}e2e${c_rst} ${scope}  ${c_dim}→${c_rst} ${base}  ${c_dim}roles:${c_rst} ${E2E_ROLES:-none (guest)}"

  acquire_run_lock

  local args=(test)
  [[ "$visual" == "1" ]] || args+=(--grep-invert "@visual")
  [[ "$update" == "1" ]] && args+=(--update-snapshots)
  [[ "$headed" == "1" ]] && args+=(--headed)
  [[ -n "$grep_re" ]] && args+=(--grep "$grep_re")
  args+=("${files[@]}")

  rm -f "$RAW_FILE"   # a run that crashes before reporting must not fold in the previous run's verdict
  (cd "$E2E_DIR" && PLAYWRIGHT_HTML_OPEN=never npx playwright "${args[@]}") || code=$?
  record_run "$scope" "$code" "$base"

  if [[ $code -eq 0 ]]; then
    say "${c_grn}PASS${c_rst}  $scope"
  else
    say "${c_red}FAIL${c_rst}  $scope  ${c_dim}(report: $E2E_DIR/.artifacts/html/index.html)${c_rst}"
    say "${c_dim}a red test is two different facts — a real regression, or a stale selector.${c_rst}"
    say "${c_dim}diagnose before you touch it: /dev-e2e heal $scope${c_rst}"
  fi
  return $code
}

cmd_prune() {           # $1 = days
  local days="$1" dir n before after
  [[ "$days" =~ ^[0-9]+$ ]] || die "--days wants a whole number, got '$days'" 2
  for dir in "$E2E_DIR/.artifacts/cli" "$E2E_DIR/.artifacts/results"; do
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
URL=""; KEY=""; VISUAL=0; HEADED=0; GREP=""; SCOPE=""; DAYS=14
while [[ $# -gt 0 ]]; do
  case "$1" in
    --url)     URL="$2"; shift 2 ;;
    --key)     KEY="$2"; shift 2 ;;
    --grep)    GREP="$2"; shift 2 ;;
    --days)    DAYS="$2"; shift 2 ;;
    --visual)  VISUAL=1; shift ;;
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
    cmd_run "$SCOPE" "$URL" "$KEY" "$VISUAL" "$HEADED" "$GREP" 0 ;;
  baseline)
    [[ -n "$SCOPE" && "$SCOPE" != "--all" ]] \
      || die "baseline takes ONE capability (never --all — an eyeball per snapshot is the point)" 2
    cmd_run "$SCOPE" "$URL" "$KEY" 1 "$HEADED" "$GREP" 1 ;;
  list)    cmd_status ;;   # alias — status is the one view (spec-coverage reads its first two columns)
  status)  cmd_status ;;
  doctor)  cmd_doctor "$URL" "$KEY" ;;
  install) cmd_install ;;
  prune)   cmd_prune "$DAYS" ;;
  -h|--help|help) usage ;;
  *)       die "unknown command: $CMD (run · baseline · list · status · doctor · install · prune · --help)" 2 ;;
esac
