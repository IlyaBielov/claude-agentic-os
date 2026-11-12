# lib/board-cache.sh — the board's caches and their throttled background refreshers, shared by the status line and
# the cockpit's board.sh. Source it; functions only (it starts nothing by itself).
#
# WHY (2026-11-10, rationale/cockpit.md): the ticket rows moved from the status line into the cockpit pane, but
# board.sh only READ ${XDG_RUNTIME_DIR}/istl-cache/{pr-status,git-state,probes} — the 1 Hz render of the status line
# filled them. With the rows gone from the status line the cockpit would have frozen. Now whoever DRAWS a cache
# refreshes it: board.sh (called by the mod every 15 s and on turn.complete) starts the PR / git / probe refreshers,
# the status line starts the probes (its BE row, its ticket's port) and PR / git only while it draws the rows itself
# (the fallback when the mod is not alive). One flock per cache: two sessions, or the status line and the cockpit,
# never run two refreshers at once.
#
# The caller sets, before calling anything here:
#   WS (workspace root) · SLCACHE (${XDG_RUNTIME_DIR:-/tmp}/istl-cache, existing) · NOW (epoch) · BC_ENV (the dir of
#   scripts/env — be-lib.sh lives there) · WTKEYS (array of .worktrees/<KEY>) · PORT_OF (assoc KEY → port) · BE_ROW
#   (1 = probe the backends too) · PRCACHE / GITCACHE / PROBECACHE (the cache files) · MT (assoc file → mtime; with
#   BC_MT_COMPLETE=1 it is the whole truth and `_due` never forks) and has sourced lib/ws.sh (port_listening,
#   serve_pid_alive).
#   bc_gh_repo            sets GH_REPO from the gh-repo cache (re-derived once after a reboot from the FE checkout's
#                         origin — runtime discovery, never hardcoded; userinfo never cached)
#   _due <cache> <ttl>    its .stamp is older than ttl (or missing)
#   _bg <cache> <fn …>    stamp now, then run fn in the background under a non-blocking flock
#   _r_pr · _r_git · _r_probe · _r_besvc   the refreshers (formats in the comments above each)
#   bc_refresh [pr] [git] [probe] [besvc]   start whichever of the named refreshers is due (TTLs: PR_TTL 300 · GIT_TTL 45 ·
#                         PROBE_TTL 10 · BE_SVC_TTL 30 s; besvc needs BESVCCACHE); the very first probe runs in the foreground so the first board has it

: "${PR_TTL:=300}" "${GIT_TTL:=45}" "${PROBE_TTL:=10}" "${BE_SVC_TTL:=30}"

bc_gh_repo() {
  GHCACHE="$SLCACHE/gh-repo"
  if [[ ! -s "$GHCACHE" && -n "$WS" ]]; then
    _fe=$(find "$WS" -maxdepth 3 -name angular.json -not -path '*/.worktrees/*' -not -path '*/node_modules/*' 2>/dev/null | head -1)
    [[ -n "$_fe" ]] && git -C "${_fe%/angular.json}" remote get-url origin 2>/dev/null \
      | sed -E 's#^git@([^:]+):#https://\1/#; s#//[^@/]*@#//#; s#\.git$##; s#/+$##' > "$GHCACHE.tmp.$$" \
      && [[ -s "$GHCACHE.tmp.$$" ]] && mv "$GHCACHE.tmp.$$" "$GHCACHE" 2>/dev/null   # userinfo (a token) never cached
    rm -f "$GHCACHE.tmp.$$" 2>/dev/null
  fi
  GH_REPO=""; [[ -s "$GHCACHE" ]] && IFS= read -r GH_REPO < "$GHCACHE"
  [[ "$GH_REPO" =~ ^(https?://)[^@/]*@(.*)$ ]] && GH_REPO="${BASH_REMATCH[1]}${BASH_REMATCH[2]}"   # a cache another writer filled
  while [[ "$GH_REPO" == */ ]]; do GH_REPO=${GH_REPO%/}; done; GH_REPO=${GH_REPO%.git}
}

# _due <cache> <ttl> — its .stamp is older than ttl (or missing). _bg <cache> <fn> — stamp now, then run fn
# in the background under a non-blocking flock, so parallel sessions never run two refreshers at once.
# A cache that is still missing is due again after 30 s: a refresher killed with its render (the session's
# first one) left a fresh stamp and no file, and the PR badges stayed blank for a whole PR_TTL.
_due() { local ttl=$2 m; [[ ! -f $1 ]] && (( ttl > 30 )) && ttl=30
  m=${MT[$1.stamp]-}
  # the caller's one `stat` already holds every stamp (BC_MT_COMPLETE=1: a missing entry = no stamp, no fork);
  # a caller without it (board.sh) stats the one stamp
  [[ -n "$m" || "${BC_MT_COMPLETE:-0}" == 1 ]] || m=$(stat -c %Y "$1.stamp" 2>/dev/null)
  (( NOW - ${m:-0} >= ttl )); }
_bg() { local c=$1; shift; : > "$c.stamp" 2>/dev/null
  ( exec 9>"$c.lock" && flock -n 9 || exit 0; "$@" ) >/dev/null 2>&1 & }

# PR states: "NUM STATE CI REVIEW MERGE BASE HEAD" via gh + python3 (always the full form; PR_CHECKS only
# gates what is DRAWN, so narrow and wide sessions share one cache). No python3 → no PR cache.
_r_pr() { local slug tmp="$PRCACHE.tmp.$BASHPID"; slug=$(printf '%s' "$GH_REPO" | sed -E 's#^https?://[^/]+/##')
  command -v python3 >/dev/null 2>&1 || return 0
  # The program comes in as a process-substitution FILE so stdin stays the gh JSON pipe. A gh failure
  # (offline, auth, timeout) or an unparseable answer keeps the OLD cache: python exits 1 on bad JSON and
  # only a non-empty result replaces it — a blank cache would wipe every PR badge for PR_TTL.
  # Housekeeping rides this 5-minute refresher: transcript-scan memos untouched for 7 days are pruned.
  find "$SLCACHE" -maxdepth 1 -name 'tscan.*' -mtime +7 -delete 2>/dev/null
  # and the half-written files of refreshers killed with their render
  find "$SLCACHE" -maxdepth 1 -name '*.tmp.*' -mmin +5 -delete 2>/dev/null
  timeout 20 gh pr list --repo "$slug" --state all -L 100 \
      --json number,state,isDraft,reviewDecision,mergeable,statusCheckRollup,baseRefName,headRefName 2>/dev/null \
    | python3 <(cat <<'PY'
import json, sys
try: prs = json.load(sys.stdin)
except Exception: sys.exit(1)
def ci(rollup):
    if not rollup: return 'none'
    fail = pend = ok = 0
    for c in rollup:
        # a review bot's status is not CI: a conflicting PR runs no CI, yet CodeRabbit still posts SUCCESS
        if 'coderabbit' in (c.get('name') or c.get('context') or '').lower(): continue
        t = c.get('__typename')
        if t == 'CheckRun':
            if c.get('status') != 'COMPLETED': pend += 1
            elif (c.get('conclusion') or '') in ('SUCCESS','NEUTRAL','SKIPPED'): ok += 1
            else: fail += 1
        elif t == 'StatusContext':
            s = c.get('state') or ''
            if s == 'SUCCESS': ok += 1
            elif s in ('PENDING','EXPECTED'): pend += 1
            else: fail += 1
    if fail: return 'fail'
    if pend: return 'pending'
    if ok: return 'pass'
    return 'none'
REV = {'APPROVED':'approved','CHANGES_REQUESTED':'changes','REVIEW_REQUIRED':'required'}
MG  = {'CONFLICTING':'conflict','MERGEABLE':'mergeable','UNKNOWN':'unknown'}
for p in prs:
    state = 'DRAFT' if p.get('isDraft') else (p.get('state') or '')
    print(p.get('number'), state, ci(p.get('statusCheckRollup')),
          REV.get(p.get('reviewDecision') or '', 'none'),
          MG.get(p.get('mergeable') or '', 'unknown'),
          p.get('baseRefName') or '?',
          p.get('headRefName') or '?')
PY
) > "$tmp" && [[ -s "$tmp" ]] && mv "$tmp" "$PRCACHE"
  rm -f "$tmp"; }
# Git state per worktree: "KEY DIRTY AHEAD BEHIND BRANCH". --no-optional-locks: never take index.lock
# under a worktree someone is committing in. "behind" counts only the branch's OWN upstream (an upstream
# left on origin/main would just count main's progress); "ahead" excludes what origin/main already has.
_r_git() { local tmp="$GITCACHE.tmp.$BASHPID" d k dirty br up ahead behind
  : > "$tmp"
  for d in "$WS"/.worktrees/*/; do
    [[ -d "$d" ]] || continue; k=${d%/}; k=${k##*/}; [[ "$k" == .* ]] && continue
    git -C "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1 || continue
    dirty=$(git --no-optional-locks -C "$d" status --porcelain 2>/dev/null | grep -c .)
    br=$(git -C "$d" rev-parse --abbrev-ref HEAD 2>/dev/null)
    up=$(git -C "$d" rev-parse --abbrev-ref '@{u}' 2>/dev/null)
    if [[ -n "$up" && -n "$br" && "$up" == */"$br" ]]; then
      ahead=$(git -C "$d" rev-list --count HEAD '^@{u}' ^origin/main 2>/dev/null \
              || git -C "$d" rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0)
      behind=$(git -C "$d" rev-list --count 'HEAD..@{u}' 2>/dev/null || echo 0)
    else
      ahead=$(git -C "$d" rev-list --count 'origin/main..HEAD' 2>/dev/null || echo 0); behind=0
    fi
    printf '%s %s %s %s %s\n' "$k" "${dirty:-0}" "${ahead:-0}" "${behind:-0}" "${br:-?}" >> "$tmp"   # branch last: no spaces
  done
  mv "$tmp" "$GITCACHE"; }
# Port/HTTP probes → "BE <state> <dot>" · "MO <state> <dot> <boot phase>" · "RB <dot>" · "SW up|down" ·
# "SV <KEY> <dot>". App ports are HTTP-aware: any HTTP answer = up, bound but silent = boot, else down;
# a fresh (≤180 s) boot log turns down into 🟠 coming up. Serve: listening 🟢 · our serve pid alive 🟠 · 🟤.
_fresh() { local mt; mt=$(stat -c %Y "$1" 2>/dev/null) || return 1; (( NOW - mt <= 180 )); }
_appstate() {  # <port> <path> → up|boot|down
  local code
  if command -v curl >/dev/null 2>&1; then
    code=$(curl -s -o /dev/null -m 1 -w '%{http_code}' "http://127.0.0.1:$1$2" 2>/dev/null)
    if [[ -n "$code" && "$code" != "000" ]]; then echo up; elif port_listening "$1"; then echo boot; else echo down; fi
  elif port_listening "$1"; then echo up; else echo down; fi; }
_svcdot() { case "$1" in up) echo 🟢;; boot) echo 🟠;; *) (( ${2:-0} )) && echo 🟠 || echo 🟤;; esac; }
_mono_phase() {  # boot phase from a fresh mono.log: pull ~N% → starting → warming → booting
  local log="$WS/.worktrees/.be/mono.log" t d n
  _fresh "$log" || { echo -; return; }
  t=$(tail -n 80 "$log" 2>/dev/null)
  if grep -qE 'Downloading|Extracting|Pull complete|Pulling fs layer' <<<"$t"; then
    d=$(grep -cE 'Pull complete|Already exists' "$log"); n=$(grep -cE 'Pulling fs layer|Already exists' "$log")
    if (( n > 0 )); then echo "pull ~$(( d*100/n ))%"; else echo pull; fi
  elif grep -qE 'Creating|Created|Starting' <<<"$t"; then echo starting
  elif grep -qE ' Started| Running| Healthy' <<<"$t"; then echo warming
  else echo booting; fi; }
_r_probe() { local tmp="$PROBECACHE.tmp.$BASHPID" bs ms bb=0 mb=0 k
  {
    if (( BE_ROW )); then
      _fresh "$WS/.worktrees/.be/be.log" && bb=1; _fresh "$WS/.worktrees/.be/mono.log" && mb=1
      bs=$(_appstate "${ISTL_BE_PORT:-3000}" /api); ms=$(_appstate "${ISTL_MONO_PORT:-3001}" /api/v2)
      echo "BE $bs $(_svcdot "$bs" "$bb")"
      echo "MO $ms $(_svcdot "$ms" "$mb") $([[ "$ms" == up ]] && echo - || _mono_phase)"
      if port_listening "${ISTL_RABBIT_PORT:-5672}"; then echo "RB 🟢"; else echo "RB $(_svcdot down "$mb")"; fi
      if port_listening "${ISTL_SWAGGER_PORT:-8080}"; then echo "SW up"; else echo "SW down"; fi
      ( . "$BC_ENV/be-lib.sh" >/dev/null 2>&1 && echo "RM $(remote_state)" )   # remote dev: up · vpn · down
    fi
    for k in "${WTKEYS[@]}"; do
      [[ -n "${PORT_OF[$k]:-}" ]] || continue
      _bk=local; [[ -f "$WS/.worktrees/.serves/$k.backend" ]] && _bk=$(<"$WS/.worktrees/.serves/$k.backend")   # none = a pre-2026-10-19 local serve
      if port_listening "${PORT_OF[$k]}"; then echo "SV $k 🟢 $_bk"
      elif serve_pid_alive "$k" >/dev/null; then echo "SV $k 🟠 $_bk"
      else echo "SV $k 🟤 $_bk"; fi
      # the warm unit-test runner (fe-check.sh warm). An `if`, not `&&`: as the block's last command a
      # false `&&` made the whole group fail, so `&& mv` never ran and the probe cache froze.
      if serve_pid_alive "$k" warm >/dev/null; then echo "WR $k 1"; fi
    done
  } > "$tmp" && mv "$tmp" "$PROBECACHE"
  rm -f "$tmp"; }

# Monorepo service tally: "RUNNING TOTAL UNHEALTHY UPTIME DOWNLIST" for the compose project with the most
# containers (plain docker ps = the ACTIVE context; pinning one breaks it).
# Only the services be-serve.sh selected count (.worktrees/.be/mono-services); none running → an empty cache:
# a stopped stack is the resting state now, not «0/37 svc».
_r_besvc() { local out proj sel="" tmp="$BESVCCACHE.tmp.$BASHPID"
  out=$(timeout 5 docker ps -a --format '{{.Names}}|{{.State}}|{{.Status}}|{{.Label "com.docker.compose.project"}}|{{.Label "com.docker.compose.service"}}' 2>/dev/null)
  [[ -n "$out" ]] || return 0
  [[ -f "$WS/.worktrees/.be/mono-services" ]] && sel=" $(<"$WS/.worktrees/.be/mono-services") "
  proj=$(printf '%s\n' "$out" | awk -F'|' '$4!=""{c[$4]++} END{m=0;p="";for(k in c)if(c[k]>m){m=c[k];p=k}; print p}')
  [[ -n "$proj" ]] || return 0
  printf '%s\n' "$out" | awk -F'|' -v P="$proj" -v SEL="$sel" '
    $4==P && (SEL == "" || index(SEL, " " $5 " ")) {
      t++; if($2=="running") r++; if($3 ~ /unhealthy/) u++
      if($2!="running" || $3 ~ /unhealthy/) down = down (down?",":"") $1
      if($1 ~ /api-gateway/) gw=$3
    }
    END {
      up="-"
      if (match(gw, /Up [0-9]+ (second|minute|hour|day|week)/)) { s=gw; sub(/^Up /,"",s); split(s,a," "); up=a[1] substr(a[2],1,1) }
      else if (gw ~ /Up About an hour/) up="1h"
      else if (gw ~ /Up.*(minute|second)/) up="1m"
      if (r > 0) printf "%d %d %d %s %s\n", r+0, t+0, u+0, up, (down?down:"-")
    }' > "$tmp" && mv "$tmp" "$BESVCCACHE"
  rm -f "$tmp"; }

bc_refresh() { local w
  for w in "$@"; do
    case "$w" in
      pr)    [[ -n "${GH_REPO:-}" ]] && _due "$PRCACHE" "$PR_TTL" && command -v gh >/dev/null 2>&1 && _bg "$PRCACHE" _r_pr ;;
      git)   [[ -n "$WS" && -d "$WS/.worktrees" ]] && _due "$GITCACHE" "$GIT_TTL" && command -v git >/dev/null 2>&1 && _bg "$GITCACHE" _r_git ;;
      probe) if [[ -n "$WS" && -d "$WS/.claude/work" ]] && (( ${BE_ROW:-1} || ${#PORT_OF[@]} > 0 )); then
               if [[ ! -f "$PROBECACHE" ]]; then : > "$PROBECACHE.stamp" 2>/dev/null; _r_probe 2>/dev/null   # first: fill it now
               elif _due "$PROBECACHE" "$PROBE_TTL"; then _bg "$PROBECACHE" _r_probe; fi
             fi ;;
      besvc) [[ -n "$WS" && -d "$WS/.claude/work" && -n "${BESVCCACHE:-}" ]] && _due "$BESVCCACHE" "$BE_SVC_TTL" \
               && command -v docker >/dev/null 2>&1 && _bg "$BESVCCACHE" _r_besvc ;;
    esac
  done
  return 0; }
