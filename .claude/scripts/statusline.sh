#!/usr/bin/env bash
# statusline.sh — Agentic OS cockpit for the Claude Code status line.
#
# Wired via .claude/settings.local.json → statusLine (refreshInterval 1). Claude Code pipes session JSON on
# stdin (schema: https://code.claude.com/docs/en/statusline) and renders whatever we print. Rows:
#   line 1      — 🕐 clock · model · effort · gradient context bar · tokens · plan usage (5h/7d %, time to
#                 reset) · session time · lines±. Context %/limits are threshold-coloured. ($ cost: COST_SEG=1.)
#   backend row — remote dev (the default backend: up · VPN off · down); the shared local BE — v1/v2/rabbit
#                 (+ swagger only while up) + the monorepo tally of its SELECTED services — only while it runs.
#   worktrees   — ONE ROW PER .worktrees/<KEY>: key · title · last-touch age · phase k/6 (amber bold = a 🔒
#                 gate waits on you) · localhost link (green = serving) · branch · PR + state + CI/review/
#                 conflict/base badges · the next action (uncommitted → unpushed → behind → retro → spec-sync → close).
#   attention   — ▲ only what the rows cannot say: hidden merged/synced tickets, BE down while serving,
#                 stale worktrees.
#   MCP row     — every MCP server this session has (config + the transcript's tool-availability
#                 attachments): green = used, dim = idle, 🔴 failed or its last call timed out, 🟠 connecting,
#                 ↻ configured but not loaded in this session (added mid-session), ▶ srv·tool in flight.
#
# Design (the rationale lives here, once):
#   - The 1 Hz render never blocks. Everything slow — gh PR states, git status, docker tally, port/HTTP
#     probes, the MCP config parse — is a THROTTLED background refresh (`_due` + `_bg`: one flock'd
#     refresher per cache, a unique temp file + mv), and the render only reads small cache files.
#   - Fork budget per render: one `stat` over every file it needs, one awk over the caches + every
#     worktree's state.md/ticket.md, and — only while the transcript grows — `tail` + awk over the NEW
#     transcript bytes (an incremental scan memoised by size+mtime; an idle tick costs no scan at all).
#     Everything else is builtins (bash regex for the stdin JSON, printf -v, REPLY-style helpers).
#   - Phase/gate come from the frozen state.md grammar only (`^<token> (done|gate: approved|skipped)`,
#     rules/phase-report.md); `note:` / `run start:` lines are free text and never move a ticket.
#     The CURRENT phase is the LAST token line's phase (not the furthest ever reached), `<token> started`
#     (state-log.sh begin, every phase command's first action) included, so a loop-back
#     (Review → Blocking → /dev-implement) shows Implement again; `analyze done` (/dev-plan's scout pass)
#     shows Plan in flight, unless the board is already on Plan. 🔒 = the last token line is
#     `<gated token> done` whose round is `pending` per lib/state-machine.awk — the very program
#     `state-log.sh approve/status` runs, so the board and a resume agree by construction (rules/state-machine.md § The state machine).
#   - Colour = ROLE, brightness = LOUDNESS: cyan = clickable, grey = name, plum = git ref, green = up now,
#     periwinkle = this session's ticket, AMBER = act now (and nothing else), red = danger, dim = context
#     or finished history. No two adjacent cells share a hue. `--legend` is the user-facing reference.
#   - Widths: a narrow-terminal ladder drops the most redundant cells first, then an exact-fit clamp
#     gives the title what the divider leaves; under LC_ALL=C every padded column is pure ASCII.
#
# Test:  echo '{"model":{"display_name":"Opus"},"workspace":{"project_dir":"/home/ilya/WebstormProjects/ispeedtolead"},"context_window":{"used_percentage":28,"context_window_size":1000000},"cost":{"total_cost_usd":1.23},"effort":{"level":"high"}}' | .claude/scripts/statusline.sh

input=""; [[ "${1:-}" == "--legend" || "${1:-}" == "-l" ]] || IFS= read -r -d '' input || :
export LC_ALL=C   # stable number parsing + byte==char widths for the ASCII columns

MAX_WORKTREES=6   # cap rows; overflow noted as "+N more"
TITLE_MAX=40      # ticket title width; 0 = hide (tightened on narrow terminals)
BRANCH_MAX=44     # branch cell width; 0 = hide (tightened on narrow terminals)
BRANCH_CAP=56     # surplus room grows the branch cell up to this; a longer ref ends in "..."
BE_ROW=1          # 1 = shared local-backend health row; 0 = hide
PR_STATUS=1       # 1 = PR state badge via a throttled `gh` cache; 0 = off
PR_TTL=300        # seconds between background `gh` refreshes
PR_CHECKS=1       # 1 = also CI/review/conflict/base badges; 0 = state only (the PR cache needs gh+python3)
GIT_STATE=1       # 1 = per-worktree git state (uncommitted/unpushed/behind) via a throttled cache; 0 = off
GIT_TTL=45        # seconds between background git refreshes
ATTENTION=0       # 1 = the ▲ attention band; 0 = off (off 2026-10-19: the rows above already say it)
STALE_DAYS=14     # age ≥ this = stale (red, counted on the ▲ band); amber from half of it
BE_SVC=1          # 1 = monorepo per-service container tally via a throttled docker cache; 0 = off
BE_SVC_TTL=30     # seconds between background docker refreshes (plain docker ps, active context)
PROBE_TTL=10      # seconds between background port/HTTP probes (BE ports + every worktree serve)
COST_SEG=0        # 1 = show the session's $ cost on line 1 (subscription → off)
COST_WARN=5       # $ above which the cost turns amber (0 = never); doubled → red
LIMIT_WARN=80     # plan-limit % (5h/7d) at/above which the figure turns red
SESSION_TICKET=1  # 1 = THIS session's ticket in periwinkle, its row kept visible past MAX_WORKTREES; 0 = off
MCP_SEG=1         # 1 = the MCP row; 0 = off
MCP_CONNECTORS=1  # 1 = also list AUTHENTICATED claude.ai connectors (>2 tools, past the auth-stub pair)
MCP_CFG_TTL=600   # seconds between background refreshes of the configured-server list (ordering hint)
MCP_INFLIGHT_MAX=300   # seconds: a ▶ in a transcript untouched for longer is abandoned, not live
PORT_SHORT=0      # 1 = label links `:4204` instead of `localhost:4204` (auto on very narrow terminals)
RULE_MARGIN=6     # columns kept clear at the right so the divider never touches the terminal edge

# ── Palette — colour = ROLE, brightness = LOUDNESS (see the header).
RESET=$'\033[0m'; BOLD=$'\033[1m'; DIM=$'\033[2m'; UL=$'\033[4m'   # UL marks linked text
RED=$'\033[31m'   # the only basic-8 colour left; pick a C_* role for anything new
AMBER=$'\033[38;5;214m'; GREY=$'\033[38;5;245m'
C_LINK=$'\033[38;5;45m'    # cyan — clickable: ticket key, PR number, a /dev-* command
C_LIVE=$'\033[38;5;114m'   # green — up right now: serving link, open PR, used MCP server
C_MINE=$'\033[38;5;105m'   # periwinkle — THIS session's ticket key
C_MINE2=$'\033[38;5;147m'  # pale periwinkle — …and its title
C_REF=$'\033[38;5;176m'    # plum — the worktree's git ref
VAL=$'\033[38;5;252m'      # line-1 values
C_TIME=$'\033[38;5;79m'; C_MODEL=$'\033[38;5;141m'; C_USE=$'\033[38;5;179m'   # line-1 group hues
# Claude Code drops whitespace-only rows, so a separator is a visible dim rule, RULE_MARGIN short of the edge.
COLS=${COLUMNS:-0}; [[ "$COLS" =~ ^[0-9]+$ ]] || COLS=0
(( COLS == 0 )) && COLS=$(tput cols 2>/dev/null || echo 80)
RULE_W=$(( COLS > RULE_MARGIN + 10 ? COLS - RULE_MARGIN : 46 ))
printf -v _rule '%*s' "$RULE_W" ''; RULE="${DIM}${GREY}${_rule// /─}${RESET}"

# ── Narrow-terminal ladder (upper bounds; the exact-fit clamp below lowers TITLE_MAX further). The title
# gives way first, the branch (what you paste into git) last; below 112 the PR badges go and links shorten.
if   (( COLS >= 178 )); then :
elif (( COLS >= 168 )); then TITLE_MAX=30
elif (( COLS >= 158 )); then TITLE_MAX=24
elif (( COLS >= 138 )); then TITLE_MAX=16
elif (( COLS >= 124 )); then TITLE_MAX=0;  BRANCH_MAX=26
elif (( COLS >= 112 )); then TITLE_MAX=0;  BRANCH_MAX=0
else                         TITLE_MAX=0;  BRANCH_MAX=0; PR_CHECKS=0; PORT_SHORT=1
fi

# ── `--legend` — every glyph and colour on this line: `bash .claude/scripts/statusline.sh --legend`.
if [[ "${1:-}" == "--legend" || "${1:-}" == "-l" ]]; then
  # "sample — meaning" per line, not a padded table: under LC_ALL=C a printf width counts emoji bytes.
  _h() { printf '\n%s\n' "${BOLD}${AMBER}$1${RESET}"; }
  _r() { printf '  %s %s%s\n' "$1" "${DIM}${GREY}— ${RESET}" "${GREY}$2${RESET}"; }
  _c() { printf '  %s%s\n' "                          " "${GREY}$1${RESET}"; }   # wrapped description
  printf '%s\n' "${BOLD}Status-line legend${RESET} ${DIM}${GREY}(.claude/scripts/statusline.sh — knobs at the top of the file)${RESET}"
  _h "Colour system — colour = ROLE, brightness = LOUDNESS"
  _r "cyan"         "CLICKABLE: the ticket key (bold) · the PR number · every localhost URL · a /dev-*"
  _c "command you can type."
  _r "grey"         "NAME: the ticket title. Readable, calm, clearly secondary to the key."
  _r "plum"         "REMOTE REF: this worktree's git ref, and nothing else."
  _r "green"        "UP NOW: the serve link while it serves · a PR still open · an MCP server used"
  _c "this session · the live ▶ call."
  _r "periwinkle"   "MINE: THIS session's ticket — its key, its title a shade lighter, a bold link."
  _r "dim grey"     "FINISHED, and therefore quiet: Push · Merge · merged · CI ✓ · a stopped serve link."
  _r "amber"        "ACT NOW, and nothing else: a 🔒 gate · N uncommitted / N unpushed · an"
  _c "off-pattern git ref · a PR aimed at the wrong base · a degraded backend ·"
  _c "the ▲ band · an ageing worktree."
  _r "red"          "DANGER: CI failed · PR closed · conflict · N behind · ≥${STALE_DAYS}d stale · MCP down."
  _r "dim grey"     "CONTEXT: separators · a correct PR base · k/6 · a fresh age · idle MCP · uptime."
  _h "Session row"
  _r "🕐 Fri 28 Aug 13:01" "clock · then session elapsed · lines added/removed this session"
  _r "Opus 5 · high" "model · reasoning effort"
  _r "▓▓▓▓░░ 60% (600k/1M)" "context used; the bar and the % go green → amber → red as it fills"
  _r "73% (2h 21m) · 7d 41% (4d 7h)" "plan usage: 5-hour window first, then 7-day, each with time to reset"
  _h "Backend row — remote dev by default; the SHARED local backend only while it runs"
  _r "BE dev ✓" "remote dev — the backend every serve uses by default; \"VPN off\" = it needs the VPN"
  _r "local  v1 ✓  v2 ✓  rabbit ✓" "the shared local BE (v1 legacy :3000 · v2 monorepo :3001 · rabbit its bus), always shown; v1/v2 link while up"
  _r "✓ green · … amber" "up · starting"
  _r "✗ red · ✗ grey" "down and a running serve uses it — broken now · down, nobody uses it — just information"
  _r "green / amber / dim" "up / degraded / down — the NAME or LINK carries its own state, no dots"
  _r "3/4 svc (auth down)" "the monorepo SERVICES be-serve.sh selected, up; shown ONLY when one is down"
  _r "up 2h" "how long the stack has been up"
  _h "Worktree rows — one per .worktrees/<KEY>, newest-touched first"
  _r "ISTL-7524" "Jira key, clickable (cyan).  PERIWINKLE key + title (+ bold link) = this session's"
  _r "Make Sale leads balance…" "the ticket title, straight after the key"
  _r "8m · 21h · 3d" "last touch (state.md mtime); amber from $(( STALE_DAYS / 2 )) days, red from ${STALE_DAYS}"
  _r "Review 4/6" "the step state.md reported LAST (a loop-back shows Implement again) + its place on the"
  _c "6-step board (/dev-research … /dev-merge; /dev-retro after)."
  _r "     ↳ amber bold" "a 🔒 GATE IS WAITING ON YOU; the one colour on this line that means \"act now\""
  _c "(that step reported done, its gate is not recorded — Push · Merge · Retro too)."
  _r "     ↳ dim grey / dim / grey" "past the PR (commit&PR/impact/merge/retro/synced) / 🟤 skipped (the LAST line is"
  _c "\`certify|verify|report-back|retro skipped (…)\`) / in flight."
  _r "localhost:4202" "the dev server, clickable — GREEN while it is serving, amber while it starts, dim grey when stopped"
  _c "(no dot any more: the link's own colour is the state). Bold = this session's row."
  _r "31 uncommitted" "the NEXT-ACTION cell: what this ticket needs next, one phrase, in this order:"
  _r "     ↳ N uncommitted" "amber: uncommitted files → /dev-push"
  _r "     ↳ N unpushed" "amber: local commits not on the remote → /dev-push --push"
  _r "     ↳ N behind" "red: somebody pushed to YOUR branch → rebase (never merge dev in)"
  _r "     ↳ → /dev-retro" "amber+cyan: the PR merged and the session retro has not run or been skipped yet"
  _r "     ↳ → /dev-spec-sync" "amber+cyan: the PR merged, its delta is not in the living spec yet (never shown before Commit & PR: that merged PR is an earlier round's)"
  _r "     ↳ → /dev-ticket-close" "dim: already synced, only the ~1-2GB checkout is left (housekeeping)"
  _r "     ↳ blank" "nothing to do here; the resting state is deliberately not drawn"
  _r "feature/ISTL-7524-sale-..." "the branch, cut with ... past BRANCH_CAP — dim when it is the canonical feature/<KEY>-… for this ticket"
  _r "     ↳ amber" "NOT this ticket's canonical branch: a fix//hotfix/ prefix, a -2 follow-up, a wrong key"
  _r "     ↳ detached" "red: detached HEAD"
  _r "#797 open ✓ → dev" "PR (clickable) + state open/merged/closed/draft + health + the branch it merges INTO"
  _r "     ↳ ✓ ✗ •" "CI passed / failed / pending (a CodeRabbit status is not CI; none = no badge)"
  _r "     ↳ appr · chng · conflict" "review approved / changes requested / merge conflict"
  _r "     ↳ → dev" "the PR's base: dim, because dev is the flow's target"
  _r "     ↳ → main (amber)" "a non-dev base on an OPEN PR — retarget it, or decide to keep it"
  _r "     ↳ → main (plum)" "…the same on a MERGED PR: settled history, nothing to act on"
  _r "     ↳ nothing at all" "no PR for this ticket yet"
  _h "Bands"
  _r "▲ 2 hidden → /dev-spec-sync" "ONLY what the rows cannot say: tickets the MAX_WORKTREES cap hid, a"
  _c "backend down while something serves, stale worktrees."
  _r "🔌 mongodb · docker 🔴" "MCP servers this session has.  green = used this session · dim = idle"
  _r "     ↳ 🔴 / 🟠" "failed to connect or its last call timed out / still connecting  (healthy: no dot)"
  _r "     ↳ devtools ↻" "configured, but this session started before it — loads after a restart"
  _r "     ↳ ▶ figma·get_design…" "an MCP call running RIGHT NOW"
  _r "     ↳ +6 idle" "idle servers folded away because the row would not fit"
  printf '\n'
  exit 0
fi

# ── Small formatters, REPLY-style (no subshell per call).
human() {  # compact count: 320000→320k · 1000000→1M · 1200000→1.2M
  local n=${1:-0} t
  if   (( n>=1000000 )); then t=$((n/100000))
    if (( t%10==0 )); then printf -v REPLY '%dM' $((t/10)); else printf -v REPLY '%d.%dM' $((t/10)) $((t%10)); fi
  elif (( n>=1000 ));    then printf -v REPLY '%dk' $((n/1000))
  else printf -v REPLY '%d' "$n"; fi; }
hdur() { local s=$(( ${1:-0}/1000 )) m h; m=$((s/60)); h=$((m/60))   # ms → 6d 2h · 2h 5m · 7m
  if   (( h>=24 )); then if (( h%24 )); then printf -v REPLY '%dd %dh' $((h/24)) $((h%24)); else printf -v REPLY '%dd' $((h/24)); fi
  elif (( m>=60 )); then if (( m%60 )); then printf -v REPLY '%dh %dm' "$h" $((m%60)); else printf -v REPLY '%dh' "$h"; fi
  else printf -v REPLY '%dm' "$m"; fi; }
hdms() { local s=$(( ${1:-0}/1000 ))   # ms → 1h 2m 3s
  if (( s>=3600 )); then printf -v REPLY '%dh %dm %ds' $((s/3600)) $(((s%3600)/60)) $((s%60))
  elif (( s>=60 )); then printf -v REPLY '%dm %ds' $((s/60)) $((s%60)); else printf -v REPLY '%ds' "$s"; fi; }
_grad() { local pos=$1 r g b adj   # 0..100 → the bar's truecolor green→amber→red escape
  if (( pos <= 50 )); then r=$(( 220*pos/50 )); g=200; b=$(( 80 - 80*pos/50 ))
  else adj=$(( pos-50 )); r=220; g=$(( 200 - 160*adj/50 )); b=$(( 20*adj/50 )); fi
  REPLY=$'\033'"[38;2;${r};${g};${b}m"; }
# OSC 8 hyperlink; bytes are literal, so lines carrying them print with %s, never %b.
OSC8_OPEN=$'\033]8;;'; OSC8_ST=$'\033\\'
hlink() { REPLY="${OSC8_OPEN}${1}${OSC8_ST}${2}${OSC8_OPEN}${OSC8_ST}"; }

# ── stdin JSON → scalars with bash regex (no jq, no fork). Objects allow one nesting level, so
# context_window's own used_percentage is found past its nested current_usage{…}.
_B='[[:blank:]]*:[[:blank:]]*'
_js()  { local re="\"$1\"${_B}\"([^\"]*)\"";  if [[ ${2-$input} =~ $re ]]; then REPLY=${BASH_REMATCH[1]}; else REPLY=""; fi; }
_jn()  { local re="\"$1\"${_B}(-?[0-9]+)";    if [[ ${2-$input} =~ $re ]]; then REPLY=${BASH_REMATCH[1]}; else REPLY=""; fi; }
_jf()  { local re="\"$1\"${_B}(-?[0-9.]+)";   if [[ ${2-$input} =~ $re ]]; then REPLY=${BASH_REMATCH[1]}; else REPLY=""; fi; }
_jobj(){ local re="\"$1\"${_B}([{]([^{}]|[{][^{}]*[}])*[}])"; if [[ $input =~ $re ]]; then REPLY=${BASH_REMATCH[1]}; else REPLY=""; fi; }
_js display_name; MODEL=${REPLY:-Claude}; MODEL=${MODEL%% (*context)}   # the (tokens/size) cell states the window
_js level;  EFFORT=$REPLY
_jobj context_window; _CW=$REPLY; _jn used_percentage "$_CW"; CWPCT=$REPLY
_jn context_window_size; CTXSIZE=${REPLY:-200000}
_jn total_input_tokens;  INTOK=${REPLY:-0}
_jn total_duration_ms;   DUR_MS=${REPLY:-0}
_jf total_cost_usd;      COST=${REPLY:-0}
_jn total_lines_added;   ADDED=${REPLY:-0}
_jn total_lines_removed; REMOVED=${REPLY:-0}
_jobj five_hour;  _FH=$REPLY; _jn used_percentage "$_FH"; FIVE=$REPLY; _jn resets_at "$_FH"; FIVE_R=$REPLY
_jobj seven_day;  _SD=$REPLY; _jn used_percentage "$_SD"; WEEK=$REPLY; _jn resets_at "$_SD"; WEEK_R=$REPLY
_jobj output_style; _js name "$REPLY"; OSTYLE=$REPLY
_js project_dir; WS=$REPLY; [[ -n "$WS" ]] || { _js current_dir; WS=$REPLY; }; [[ -n "$WS" ]] || { _js cwd; WS=$REPLY; }
_js transcript_path; TRANSCRIPT=$REPLY
# Context %: the harness' own figure first; tokens/window only when it is absent.
if [[ -n "$CWPCT" ]]; then PCT=$CWPCT
elif (( INTOK > 0 && CTXSIZE > 0 )); then PCT=$(( INTOK * 100 / CTXSIZE ))
else PCT=0; fi
(( PCT > 100 )) && PCT=100

# Render caches are machine state, not ticket artifacts: outside the tree.
SLCACHE="${XDG_RUNTIME_DIR:-/tmp}/istl-cache"
[[ -d "$SLCACHE" ]] || mkdir -p "$SLCACHE" 2>/dev/null
printf -v NOW '%(%s)T' -1; printf -v CLOCK '%(%a %-d %b %H:%M)T' -1

_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
. "$_here/lib/ws.sh"   # port_listening · serve_pid_alive (background probes only)

# ── Link targets. gh-repo is cached by worktree-setup.sh; after a reboot (tmpfs) it is re-derived once
# from the FE checkout's origin (runtime discovery, never hardcoded). JIRA_BASE is cached from the creds file.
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
JBCACHE="$SLCACHE/jira-base"; _jcred="$WS/.claude/.jira-creds"; JIRA_BASE=""
if [[ -f "$_jcred" ]]; then
  if [[ ! -f "$JBCACHE" || "$_jcred" -nt "$JBCACHE" ]]; then
    sed -nE 's/^[[:space:]]*JIRA_BASE=([^[:space:]#]+).*/\1/p' "$_jcred" 2>/dev/null | head -1 > "$JBCACHE.tmp.$$" \
      && mv "$JBCACHE.tmp.$$" "$JBCACHE" 2>/dev/null
  fi
  [[ -s "$JBCACHE" ]] && IFS= read -r JIRA_BASE < "$JBCACHE"
fi
JIRA_BASE="${JIRA_BASE:-https://ispeedtolead.atlassian.net}"; JIRA_BASE="${JIRA_BASE%/}"

# ── Worktree keys (glob, no fork) + ports (.worktrees/.ports, first match wins, digits only).
WTKEYS=(); declare -A PORT_OF=()
if [[ -n "$WS" && -d "$WS/.worktrees" ]]; then
  for _d in "$WS"/.worktrees/*/; do
    [[ -d "$_d" ]] || continue; _k=${_d%/}; _k=${_k##*/}; [[ "$_k" == .* ]] && continue; WTKEYS+=("$_k")
  done
  if [[ -f "$WS/.worktrees/.ports" ]]; then
    while IFS= read -r _l; do
      _k=${_l%%=*}; [[ "$_l" == *=* && -z "${PORT_OF[$_k]+x}" ]] || continue
      _p=${_l#*=}; PORT_OF[$_k]=${_p%%[^0-9]*}
    done < "$WS/.worktrees/.ports"
  fi
fi

PRCACHE="$SLCACHE/pr-status"; MCPCACHE="$SLCACHE/mcp-servers"; GITCACHE="$SLCACHE/git-state"
BESVCCACHE="$SLCACHE/be-svc"; PROBECACHE="$SLCACHE/probes"

# ── ONE stat for every mtime/size this render needs: cache stamps, the transcript, each state.md.
declare -A MT=() SZ=()
_statf=("$PRCACHE.stamp" "$MCPCACHE.stamp" "$GITCACHE.stamp" "$BESVCCACHE.stamp" "$PROBECACHE.stamp")
[[ -n "$TRANSCRIPT" ]] && _statf+=("$TRANSCRIPT")
for _k in "${WTKEYS[@]}"; do _statf+=("$WS/.claude/work/$_k/state.md"); done
while read -r _m _s _n; do MT[$_n]=$_m; SZ[$_n]=$_s; done < <(stat -c '%Y %s %n' -- "${_statf[@]}" 2>/dev/null)

# _due <cache> <ttl> — its .stamp is older than ttl (or missing). _bg <cache> <fn> — stamp now, then run fn
# in the background under a non-blocking flock, so parallel sessions never run two refreshers at once.
_due() { (( NOW - ${MT[$1.stamp]:-0} >= $2 )); }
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
# Configured MCP servers (~/.claude.json: user scope + this workspace's local scope) — an ordering hint only;
# a failed parse keeps the previous cache.
_r_mcp() { local tmp="$MCPCACHE.tmp.$BASHPID"
  if python3 - "$WS" > "$tmp" 2>/dev/null <<'PY'
import json, os, sys
ws = sys.argv[1]; names = []
def add(d):
    if isinstance(d, dict):
        for k in d:
            if k not in names: names.append(k)
try: cfg = json.load(open(os.path.expanduser("~/.claude.json")))
except Exception: sys.exit(1)
add(cfg.get("mcpServers", {}))
add(((cfg.get("projects") or {}).get(ws) or {}).get("mcpServers", {}))
if not names: sys.exit(1)
print(" ".join(names))
PY
  then mv "$tmp" "$MCPCACHE"; else rm -f "$tmp"; fi; }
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
      ( . "$_here/be-lib.sh" >/dev/null 2>&1 && echo "RM $(remote_state)" )   # remote dev: up · vpn · down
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

if (( PR_STATUS )) && [[ -n "$GH_REPO" ]] && _due "$PRCACHE" "$PR_TTL" && command -v gh >/dev/null 2>&1; then _bg "$PRCACHE" _r_pr; fi
if (( MCP_SEG )) && [[ -n "$WS" && -d "$WS/.claude/work" ]] && _due "$MCPCACHE" "$MCP_CFG_TTL"; then _bg "$MCPCACHE" _r_mcp; fi
if (( GIT_STATE )) && [[ -n "$WS" && -d "$WS/.worktrees" ]] && _due "$GITCACHE" "$GIT_TTL" && command -v git >/dev/null 2>&1; then _bg "$GITCACHE" _r_git; fi
if (( BE_SVC )) && [[ -n "$WS" && -d "$WS/.claude/work" ]] && _due "$BESVCCACHE" "$BE_SVC_TTL" && command -v docker >/dev/null 2>&1; then _bg "$BESVCCACHE" _r_besvc; fi
if [[ -n "$WS" && -d "$WS/.claude/work" ]] && (( BE_ROW || ${#PORT_OF[@]} > 0 )); then
  if [[ ! -f "$PROBECACHE" ]]; then : > "$PROBECACHE.stamp" 2>/dev/null; _r_probe 2>/dev/null   # first render: fill it now
  elif _due "$PROBECACHE" "$PROBE_TTL"; then _bg "$PROBECACHE" _r_probe; fi
fi
_bs="" _ms="" _bd="" _md="" _rd="" _mph="-" _sw="" _rm=""; declare -A SVC_OF=() WARM_OF=() BK_OF=()
if [[ -f "$PROBECACHE" ]]; then
  while read -r _t _a _b _c; do
    case "$_t" in BE) _bs=$_a _bd=$_b;; MO) _ms=$_a _md=$_b _mph=${_c:--};; RB) _rd=$_a;; SW) _sw=$_a;; RM) _rm=$_a;;
      SV) SVC_OF[$_a]=$_b; BK_OF[$_a]=${_c:-local};; WR) WARM_OF[$_a]=$_b;; esac
  done < "$PROBECACHE"
fi

# ── Transcript scan — MCP state + THIS session's ticket, incremental. The memo (one per transcript) holds
# the scan state plus the byte offset/line count reached; a tick whose size+mtime match costs nothing,
# a growing transcript costs only its new complete lines. Ticket ladder, most explicit first:
# (1) the last invoked `/dev-<cmd> <KEY>` · (2) the last Edit/Write into `.worktrees/<KEY>/` · (3) the last
# Edit/Write into `work/<KEY>/`. The same rule session-handoff-end.sh follows: WORK on a
# ticket claims it, LOOKING never does — a session that only reads another ticket's files (an audit, a
# cross-check, a `git -C .worktrees/<KEY> log`) is not that ticket's session (2026-10-06).
_mused=" "; _mlive=""; _mfail=" "; _mpend=" "; _mdown=" "; _minflight=""; STKEY=""
if (( MCP_SEG || SESSION_TICKET )) && [[ -n "$TRANSCRIPT" && -f "$TRANSCRIPT" ]]; then
  IFS= read -r -d '' MCP_AWK <<'AWK' || :
function svcnames(str,   out, v) {                       # names out of a [{"name":"x",…},…] array slice
  out = ""
  while (match(str, /"name":"[^"]+"/)) {
    v = substr(str, RSTART + 8, RLENGTH - 9)
    out = out (out == "" ? "" : " ") v
    str = substr(str, RSTART + RLENGTH)
  }
  return out
}
FILENAME == memo {                                       # restore the previous scan's state
  if ($1 == "USED")            for (i = 2; i <= NF; i++) { used[$i] = 1; uorder[++un] = $i }
  else if ($1 == "LIVE")       for (i = 2; i <= NF; i++) { split($i, a, ":"); live[a[1]] = 1; lorder[++ln] = a[1]; ntools[a[1]] = a[2] }
  else if ($1 == "TSEEN")      for (i = 2; i <= NF; i++) tseen[$i] = 1
  else if ($1 == "DOWN")       for (i = 2; i <= NF; i++) down[$i] = 1
  else if ($1 == "FAILED")     { fail_s = $0; sub(/^FAILED ?/, "", fail_s) }
  else if ($1 == "PENDING")    { pend_s = $0; sub(/^PENDING ?/, "", pend_s) }
  else if ($1 == "UNRES")      { use_nm[$2] = $3; use_nr[$2] = $4 }
  else if ($1 == "LASTNONRES") lastnonres = $2
  else if ($1 == "T1") t1 = $2; else if ($1 == "T2") t2 = $2; else if ($1 == "T3") t3 = $2
  next
}
{
  if (stop) next
  e = c + length($0) + 1                                 # only COMPLETE lines inside the stat'ed size
  if (e > chunk) { stop = 1; next }
  c = e; N = base + (++n)
  if (index($0, "\"tool_use_id\":\"toolu_")) {           # tool_results resolve in-flight ids
    s = $0
    while (match(s, /"tool_use_id":"toolu_[^"]+"/)) {
      id = substr(s, RSTART + 15, RLENGTH - 16); res[id] = 1
      s = substr(s, RSTART + RLENGTH)
      if (id in use_nm) {                                # an MCP call: did its server answer? (last call wins)
        seg = s; k = index(seg, "\"tool_use_id\":\""); if (k) seg = substr(seg, 1, k - 1)
        split(use_nm[id], q, "__")
        # a timeout / dropped connection is the server's health; a tool's own error (bad path, no dialog) is not
        down[q[1]] = (seg ~ /"text":"(Timeout|Request timed out|MCP error -32001|Connection closed|Not connected)/) ? 1 : 0
      }
    }
  } else lastnonres = N
  if (index($0, "\"name\":\"mcp__")) {
    s = $0                                               # every mcp server used, in first-use order
    while (match(s, /"name":"mcp__[^"]+"/)) {
      split(substr(s, RSTART + 13, RLENGTH - 14), a, "__")
      # an auth-stub call (authenticate / complete_authentication) is not use: an unauthenticated
      # duplicate connector would otherwise stay green for the rest of the session
      if (a[2] != "authenticate" && a[2] != "complete_authentication" && !(a[1] in used)) { used[a[1]] = 1; uorder[++un] = a[1] }
      s = substr(s, RSTART + RLENGTH)
    }
    s = $0                                               # all mcp tool_use ids on the line (parallel calls)
    while (match(s, /"id":"toolu_[^"]+","name":"mcp__[^"]+"/)) {
      split(substr(s, RSTART, RLENGTH), p, "\",\"name\":\"mcp__")
      id = p[1]; sub(/^"id":"/, "", id)
      nm = p[2]; sub(/"$/, "", nm)
      use_nm[id] = nm; use_nr[id] = N
      s = substr(s, RSTART + RLENGTH)
    }
  }
  if (index($0, "\"addedNames\":[") && match($0, /"addedNames":\[[^]]*\]/)) {
    s = substr($0, RSTART, RLENGTH)
    while (match(s, /"mcp__[^"]+"/)) {
      v = substr(s, RSTART + 6, RLENGTH - 7)
      split(v, a, "__")
      if (!(a[1] in live)) { live[a[1]] = 1; lorder[++ln] = a[1] }
      if (!(v in tseen)) { tseen[v] = 1; ntools[a[1]]++ }  # distinct tools ⇒ authenticated connector or not
      s = substr(s, RSTART + RLENGTH)
    }
  }
  if (index($0, "McpServers\":[")) {                     # last occurrence wins = latest known state
    if (match($0, /"failedMcpServers":\[[^]]*\]/))  fail_s = svcnames(substr($0, RSTART, RLENGTH))
    if (match($0, /"pendingMcpServers":\[[^]]*\]/)) pend_s = svcnames(substr($0, RSTART, RLENGTH))
  }
  # Only the session's own WORK names its ticket — never prose, never a read. Free text anywhere (the
  # SessionStart resume digest lists every open ticket's NEXT command; an assistant reply or a tool result
  # may quote one) would hijack the row, and so would a Read/Grep/Bash that merely looks at a ticket's
  # files. (1) a typed `/dev-<cmd> <KEY>` (a user line's <command-name> + its <command-args>) or a Skill
  # tool_use of dev-<cmd> with the KEY in its args; (2)/(3) the file_path of an Edit/Write/NotebookEdit.
  ph = "(research|plan|implement|review|push|merge|retro|spec-sync|ticket-close|serve|figma|be-serve|exit)"
  istu = index($0, "\"type\":\"tool_use\"")
  if (index($0, "\"type\":\"user\"") && !index($0, "\"tool_use_id\"") && match($0, "<command-name>/dev-" ph "</command-name>")) {
    s = substr($0, RSTART)
    if (match(s, /<command-args>[^<]*/)) { m = substr(s, RSTART, RLENGTH); if (match(m, /[A-Z][A-Z0-9]+-[0-9]+/)) t1 = substr(m, RSTART, RLENGTH) }
  }
  if (istu && index($0, "\"name\":\"Skill\"")) {
    s = $0
    while (match(s, "\"skill\":\"dev-" ph "\",\"args\":\"[^\"]*")) {
      m = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
      if (match(m, /[A-Z][A-Z0-9]+-[0-9]+/)) t1 = substr(m, RSTART, RLENGTH)
    }
  }
  if (istu && (index($0, "\"name\":\"Edit\"") || index($0, "\"name\":\"Write\"") || index($0, "\"name\":\"NotebookEdit\""))) {
    s = $0
    while (match(s, /"name":"(Edit|Write|NotebookEdit)","input":\{"(file_path|notebook_path)":"[^"]*"/)) {
      fp = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
      if (match(fp, /\/\.worktrees\/[A-Z][A-Z0-9]+-[0-9]+\//)) t2 = substr(fp, RSTART + 12, RLENGTH - 13)
      else if (match(fp, /\/\.claude\/work\/[A-Z][A-Z0-9]+-[0-9]+\//)) t3 = substr(fp, RSTART + 14, RLENGTH - 15)
    }
  }
}
END {
  print "SIG4", sz, mt, off + c, base + n
  u = ""; for (i = 1; i <= un; i++) u = u (u == "" ? "" : " ") uorder[i]
  l = ""; for (i = 1; i <= ln; i++) l = l (l == "" ? "" : " ") lorder[i] ":" ntools[lorder[i]]
  ts = ""; for (v in tseen) ts = ts " " v
  dn = ""; for (v in down) if (down[v]) dn = dn " " v
  print "USED " u
  print "LIVE " l                                        # stable attachment order — no per-render jitter
  print "TSEEN" ts
  print "DOWN" dn
  print "FAILED " fail_s
  print "PENDING " pend_s
  print "LASTNONRES " lastnonres + 0
  print "T1 " t1; print "T2 " t2; print "T3 " t3
  best = 0; bestnm = ""
  for (id in use_nm) if (!(id in res)) {
    if (use_nr[id] >= lastnonres) print "UNRES", id, use_nm[id], use_nr[id]   # older ones can never be ▶ again
    if (use_nr[id] > best) { best = use_nr[id]; bestnm = use_nm[id] }
  }
  if (best > 0 && best == lastnonres) { sub(/__/, "·", bestnm); print "INFLIGHT " bestnm }
  print "TICKET " (t1 != "" ? t1 : (t2 != "" ? t2 : t3))
}
AWK
  _tsz=${SZ[$TRANSCRIPT]:-0}; _tmt=${MT[$TRANSCRIPT]:-0}
  _tn=${TRANSCRIPT##*/}; TMEMO="$SLCACHE/tscan.${_tn%.jsonl}"
  _sig="" _msz="" _mmt="" _off=0 _nr=0
  [[ -f "$TMEMO" ]] && read -r _sig _msz _mmt _off _nr < "$TMEMO"
  if [[ "$_sig" != SIG4 || "$_msz" != "$_tsz" || "$_mmt" != "$_tmt" ]]; then
    _prev="$TMEMO"
    if [[ "$_sig" != SIG4 ]] || (( _tsz < _off )); then _prev=/dev/null; _off=0; _nr=0; fi   # first scan / new rules (SIG) / rewritten file
    tail -c +$(( _off + 1 )) "$TRANSCRIPT" 2>/dev/null \
      | awk -v memo="$_prev" -v chunk=$(( _tsz - _off )) -v off="$_off" -v base="$_nr" -v sz="$_tsz" -v mt="$_tmt" \
            "$MCP_AWK" "$_prev" - > "$TMEMO.tmp.$$" 2>/dev/null \
      && mv -f "$TMEMO.tmp.$$" "$TMEMO" 2>/dev/null
    rm -f "$TMEMO.tmp.$$" 2>/dev/null
  fi
  if [[ -f "$TMEMO" ]]; then
    while IFS=' ' read -r _k _v; do
      case "$_k" in
        USED)     _mused=" $_v " ;;
        LIVE)     _mlive="$_v"   ;;
        FAILED)   _mfail=" $_v " ;;
        PENDING)  _mpend=" $_v " ;;
        DOWN)     _mdown=" $_v " ;;
        INFLIGHT) _minflight="$_v" ;;
        TICKET)   STKEY="$_v"    ;;
      esac
    done < "$TMEMO"
  fi
  [[ -n "$_minflight" ]] && (( NOW - _tmt > MCP_INFLIGHT_MAX )) && _minflight=""   # untouched for minutes = abandoned
fi

# ── LINE 1 — when · who · context · plan usage · session totals, one muted hue per group.
BAR_W=10; FILLED=$(( PCT * BAR_W / 100 )); (( FILLED > BAR_W )) && FILLED=$BAR_W; (( FILLED < 0 )) && FILLED=0
BAR=""
for ((i=0;i<BAR_W;i++)); do
  if (( i < FILLED )); then _grad $(( i * 100 / (BAR_W - 1) )); BAR+="${REPLY}▓"
  else BAR+="${GREY}░"; fi
done
BAR+="$RESET"
DOT=" ${DIM}·${RESET} "; GSEP="$DOT"
_G=(); _gadd() { [[ -n "$1" ]] && _G+=("$1"); }

G_WHEN="${C_TIME}🕐 ${RESET}${VAL}${CLOCK}${RESET}"
G_SUM=""
(( DUR_MS > 0 )) && { hdms "$DUR_MS"; G_SUM="${C_TIME}${REPLY}${RESET}"; }
{ [[ "$ADDED" != "0" ]] || [[ "$REMOVED" != "0" ]]; } && G_SUM="${G_SUM:+${G_SUM}${DOT}}${C_LIVE}+${ADDED}${RESET}/${RED}-${REMOVED}${RESET}"
G_WHO="${BOLD}${C_MODEL}${MODEL}${RESET}"
[[ -n "$EFFORT" ]] && G_WHO="${G_WHO}${DOT}${C_MODEL}${EFFORT}${RESET}"
_grad "$PCT"; G_CTX="${BAR} ${REPLY}${PCT}%${RESET}"   # the % takes the bar's colour at its own position
G_CTX_S=$G_CTX                                          # the short forms the narrow-terminal fit falls back to
if (( INTOK > 0 )); then human "$INTOK"; _a=$REPLY; human "$CTXSIZE"; G_CTX="${G_CTX} ${GREY}(${_a}/${REPLY})${RESET}"; fi
_limcol() { if [[ -n "$1" ]] && (( $1 >= LIMIT_WARN )); then REPLY=$RED; else REPLY=$C_USE; fi; }
G_USE="" G_USE_S=""
if [[ -n "$FIVE" ]]; then
  R5=""; [[ -n "$FIVE_R" ]] && (( FIVE_R > NOW && NOW > 0 )) && { hdur $(( (FIVE_R-NOW)*1000 )); R5=" ${DIM}(${REPLY})${RESET}"; }
  _limcol "$FIVE"; G_USE="${REPLY}${FIVE}%${RESET}${R5}"; G_USE_S="${REPLY}${FIVE}%${RESET}"
fi
if [[ -n "$WEEK" ]]; then
  [[ -n "$G_USE" ]] && G_USE="${G_USE}${DOT}"
  _limcol "$WEEK"; G_USE="${G_USE}${DIM}7d${RESET} ${REPLY}${WEEK}%${RESET}"
  G_USE_S="${G_USE_S:+${G_USE_S}${DOT}}${DIM}7d${RESET} ${REPLY}${WEEK}%${RESET}"
  [[ -n "$WEEK_R" ]] && (( WEEK_R > NOW && NOW > 0 )) && { hdur $(( (WEEK_R-NOW)*1000 )); G_USE="${G_USE} ${DIM}(${REPLY})${RESET}"; }
fi
G_TAIL=""
if (( COST_SEG )); then   # opt-in; amber past COST_WARN, red past 2×
  COSTCOL=$AMBER
  case "$(awk -v c="$COST" -v w="$COST_WARN" 'BEGIN{ if(w<=0) print ""; else if(c>=2*w) print "r"; else if(c>=w) print "a"; else print "" }' 2>/dev/null)" in
    r) COSTCOL=$RED;; a) COSTCOL=$AMBER;;
  esac
  printf -v _cost '$%.2f' "$COST" 2>/dev/null || _cost='$0.00'
  G_TAIL="${COSTCOL}${_cost}${RESET}"
fi
[[ -n "$OSTYLE" && "$OSTYLE" != "default" ]] && G_TAIL="${G_TAIL:+$G_TAIL$DOT}${GREY}${OSTYLE}${RESET}"
# Narrow terminal: shed the least useful piece until line 1 fits the divider — the output style, the
# session totals, the reset times, the token counts, the effort. Width = the text without its escapes
# (counted in UTF-8 characters, +1 for the two-cell 🕐).
shopt -s extglob
_vw() { local LC_ALL=C.UTF-8 t=${1//$'\033'\[*([0-9;])m/}; REPLY=$(( ${#t} + 1 )); }
for _fit in 0 1 2 3 4 5; do
  case $_fit in 1) G_TAIL="";; 2) G_SUM="";; 3) G_USE=$G_USE_S;; 4) G_CTX=$G_CTX_S;; 5) G_WHO="${BOLD}${C_MODEL}${MODEL}${RESET}";; esac
  _G=(); _gadd "$G_WHEN"; _gadd "$G_WHO"; _gadd "$G_CTX"; _gadd "$G_USE"; _gadd "$G_SUM"; _gadd "$G_TAIL"
  LINE1=""; for _g in "${_G[@]}"; do LINE1="${LINE1:+$LINE1$GSEP}$_g"; done
  _vw "$LINE1"; (( REPLY <= RULE_W )) && break
done
printf '%s\n' "$LINE1"

# Branch cell → REPLY (+ its visible width → BRW): the branch, cut to BRANCH_MAX with an ASCII "..." (a
# padded column); dim plum when canonical feature/<KEY>-…, amber otherwise.
_branchcell() { local br=$1 key=$2 t=$1; REPLY=""; BRW=0
  (( BRANCH_MAX > 0 )) || return 0
  [[ -z "$br" || "$br" == "?" ]] && return 0
  [[ "$br" == "HEAD" ]] && { REPLY="${RED}detached${RESET}"; BRW=8; return 0; }
  (( ${#t} > BRANCH_MAX )) && t="${t:0:BRANCH_MAX-3}..."
  BRW=${#t}
  if [[ "$br" == feature/"$key"-* ]]; then REPLY="${DIM}${C_REF}${t}${RESET}"; else REPLY="${AMBER}${t}${RESET}"; fi; }
# Next-action cell → REPLY, ONE phrase in doing order: commit → push → rebase → retro → spec-sync → close; blank at rest.
_gitword() { local d=$1 a=$2 b=$3 has=$4 key=$5; REPLY=""
  if [[ "$has" == 1 ]]; then
    (( d>0 )) && { REPLY="${AMBER}${d} uncommitted${RESET}"; return 0; }
    (( a>0 )) && { REPLY="${AMBER}${a} unpushed${RESET}"; return 0; }
    (( b>0 )) && { REPLY="${RED}${b} behind${RESET}"; return 0; }
  fi
  if [[ "${WF_SYNCED[$key]:-0}" == 1 ]]; then REPLY="${DIM}${GREY}→ /dev-ticket-close${RESET}"; return 0; fi
  if [[ "${WF_ST[$key]:-}" == MERGED ]]; then
    if (( ${W_BEST[$key]:-0} < 7 )); then REPLY="${AMBER}→ ${RESET}${C_LINK}/dev-retro${RESET}"   # the retro (rank 7) not run/skipped
    else REPLY="${AMBER}→ ${RESET}${C_LINK}/dev-spec-sync${RESET}"; fi
  fi
  return 0; }

# ── Worktree block ──────────────────────────────────────────────────────────────────────────────────────
[[ -z "$WS" || ! -d "$WS/.claude/work" ]] && exit 0   # not the Agentic OS workspace → session line only
printf '%s\n' "$RULE"

# ── Backend row (from the probe cache): legacy BE · the compose stack behind v2 (v2 + rabbit + swagger
# while up + service tally) · the fix when something is down. Each name/link's colour is its state.
if (( BE_ROW )); then
  _bep="${ISTL_BE_PORT:-3000}"; _mop="${ISTL_MONO_PORT:-3001}"; _swp="${ISTL_SWAGGER_PORT:-8080}"
  hlink "http://localhost:${_bep}/api"    "${UL}${C_LIVE}v1${RESET}"; _bl_link=$REPLY   # v1 / v2 link only while up
  hlink "http://localhost:${_mop}/api/v2" "${UL}${C_LIVE}v2${RESET}"; _ml_link=$REPLY
  _swseg=""; [[ "$_sw" == up ]] && { hlink "http://localhost:${_swp}/swagger" "${UL}${C_LIVE}swagger${RESET}"; _swseg=$REPLY; }
  _mp=""; [[ "$_ms" != up && -n "$_mph" && "$_mph" != - ]] && _mp="  ${AMBER}${_mph}${RESET}"   # boot phase beside v2
  _upn=0; for _d in "$_bd" "$_md" "$_rd"; do [[ "$_d" == "🟢" ]] && _upn=$((_upn+1)); done
  # Service tally only when it knows something the v2 colour cannot: N/M svc + who is down + stack uptime.
  _svcseg=""
  if (( BE_SVC )) && [[ -f "$BESVCCACHE" ]]; then
    read -r _r _t _u _upt _downl < "$BESVCCACHE" 2>/dev/null
    if [[ -n "$_t" ]] && (( _t > 0 )); then
      { (( _r < _t )) || (( ${_u:-0} > 0 )); } && _svcseg="${AMBER}${_r}/${_t} svc${RESET}"
      if [[ -n "$_downl" && "$_downl" != "-" ]]; then
        IFS=',' read -ra _dn <<< "$_downl"
        _dtxt="${_dn[0]//-service/}"; [[ -n "${_dn[1]:-}" ]] && _dtxt="${_dtxt}, ${_dn[1]//-service/}"
        (( ${#_dn[@]} > 2 )) && _dtxt="${_dtxt} +$(( ${#_dn[@]} - 2 ))"
        (( PORT_SHORT )) || _svcseg="${_svcseg} ${DIM}${RED}(${_dtxt} down)${RESET}"
      fi
      (( PORT_SHORT )) || { [[ -n "$_upt" && "$_upt" != "-" ]] && _svcseg="${_svcseg:+$_svcseg$DOT}${GREY}up ${_upt}${RESET}"; }
    fi
  fi
  # Every part carries its own state, in words AND colour (never colour alone):
  #   name ✓ green — up · name … amber — starting · name ✗ red — down AND a running serve uses it ·
  #   name ✗ grey — down, nobody uses it right now. Labels (BE, local) are grey; no ticket keys, no command
  #   hints — the worktree rows say which serve is which. Both groups always show, so the row never changes shape.
  _remk=0; _lock=0
  for _k in "${!BK_OF[@]}"; do
    [[ -n "${SVC_OF[$_k]:-}" && "${SVC_OF[$_k]}" != "🟤" ]] || continue
    if [[ "${BK_OF[$_k]}" == local ]]; then _lock=1; else _remk=1; fi
  done
  _part() {   # <name> <🟢|🟠|other> <used 0|1> [linked text when up] → REPLY
    case "$2" in
      🟢) REPLY="${4:-${C_LIVE}$1${RESET}} ${C_LIVE}✓${RESET}" ;;
      🟠) REPLY="${AMBER}$1 …${RESET}" ;;
      *)  if (( $3 )); then REPLY="${RED}$1 ✗${RESET}"; else REPLY="${GREY}$1 ✗${RESET}"; fi ;;
    esac
  }
  case "$_rm" in up) _st=🟢;; *) _st=down;; esac
  _part dev "$_st" "$_remk"; _g0="${GREY}BE${RESET} ${REPLY}"
  [[ -n "$_rm" ]] || _g0="${GREY}BE dev ?${RESET}"   # the probe has not answered yet: unknown, not down
  if [[ "$_rm" == vpn ]]; then (( _remk )) && _g0="${_g0} ${RED}VPN off${RESET}" || _g0="${_g0} ${GREY}VPN off${RESET}"; fi
  _part v1 "$_bd" "$_lock" "${_bl_link}"; _g1="${GREY}local${RESET}  ${REPLY}"
  _part v2 "$_md" "$_lock" "${_ml_link}"; _g1="${_g1}  ${REPLY}${_mp}"
  _part rabbit "$_rd" "$_lock"; _g1="${_g1}  ${REPLY}"
  [[ -n "$_swseg" ]] && _g1="${_g1}${DOT}${_swseg}"
  [[ -n "$_svcseg" ]] && _g1="${_g1}${DOT}${_svcseg}"
  printf '%s\n' "${_g0}${GSEP}${_g1}"
  printf '%s\n' "$RULE"
fi

# Keys newest-touched first (state.md mtime desc; ties by key desc), sorted in bash — no sort fork.
KEYS=()
for _k in "${WTKEYS[@]}"; do
  _ts=${MT[$WS/.claude/work/$_k/state.md]:-0}; _i=${#KEYS[@]}
  while (( _i > 0 )); do
    _pk=${KEYS[_i-1]}; _pt=${MT[$WS/.claude/work/$_pk/state.md]:-0}
    if (( _pt > _ts )) || { (( _pt == _ts )) && [[ "$_pk" > "$_k" ]]; }; then break; fi
    KEYS[_i]=$_pk; _i=$((_i-1))
  done
  KEYS[_i]=$_k
done
if (( ${#KEYS[@]} == 0 )); then   # no worktrees — fall back to the newest cached ticket, else a hint
  st=$(ls -1t "$WS"/.claude/work/*/state.md 2>/dev/null | head -1)
  if [[ -n "$st" ]]; then
    _k=${st%/state.md}; _k=${_k##*/}; KEYS=("$_k")
    read -r MT[$st] < <(stat -c %Y "$st" 2>/dev/null)
  else printf '%b\n' "${GREY}no active worktree ${DIM}·${RESET} ${C_LINK}/dev-research <KEY>${RESET}"; exit 0; fi
fi
TOTAL=${#KEYS[@]}; ALLKEYS=("${KEYS[@]}")                # uncapped, for the attention band
KEYS=("${KEYS[@]:0:MAX_WORKTREES}")
# Session ticket: honoured only if its worktree exists; it takes the last visible slot if the cap hid it.
if (( SESSION_TICKET )) && [[ -n "$STKEY" ]]; then
  _stok=0; for _k in "${ALLKEYS[@]}"; do [[ "$_k" == "$STKEY" ]] && _stok=1; done
  if (( _stok )); then
    _stvis=0; for _k in "${KEYS[@]}"; do [[ "$_k" == "$STKEY" ]] && _stvis=1; done
    (( _stvis )) || KEYS[$(( ${#KEYS[@]} - 1 ))]="$STKEY"
  else STKEY=""
  fi
else STKEY=""
fi

# ── Exact-fit clamp: the title gets what the divider leaves after every other cell's real or worst-case
# width (the PR cell is charged its widest badge string), so a row can under-fill but never overflow.
_fit_k=0; for _k in "${ALLKEYS[@]}"; do (( ${#_k} > _fit_k )) && _fit_k=${#_k}; done
_fit_ref=0; _fit_reflong=0
if (( BRANCH_MAX > 0 )) && [[ -f "$GITCACHE" ]]; then
  while read -r _ _ _ _ _r; do
    [[ -n "$_r" && "$_r" != "?" ]] || continue
    _rl=${#_r}; (( _rl > _fit_reflong )) && _fit_reflong=$_rl
    (( _rl > BRANCH_MAX )) && _rl=$BRANCH_MAX
    (( _rl > _fit_ref )) && _fit_ref=$_rl
  done < "$GITCACHE"
  (( _fit_ref > 0 )) && _fit_ref=$(( _fit_ref + 3 ))       # + its " · " separator
fi
# key+gap · age(3)+sep · phase+" k/6"(13 = "implement 3/6")+sep · serve+sep · ref · PR cell(27 = the
# widest "#123 open ✓ conflict → main")+sep · next action(19 = "→ /dev-ticket-close")
_fit_fixed=$(( _fit_k + 2 + 3 + 3 + 16 + 3 + $(( PORT_SHORT ? 5 : 14 )) + 3 + _fit_ref + 27 + 3 + 19 ))
_fit_room=$(( RULE_W - 2 - _fit_fixed )); (( _fit_room < 0 )) && _fit_room=0
(( TITLE_MAX > _fit_room )) && TITLE_MAX=$_fit_room
# Surplus room on a wide terminal goes to the branch, up to the longest real ref.
if (( BRANCH_MAX > 0 && _fit_room > TITLE_MAX && _fit_reflong > BRANCH_MAX )); then
  _surplus=$(( _fit_room - TITLE_MAX )); _need=$(( _fit_reflong - BRANCH_MAX ))
  (( _need > _surplus )) && _need=$_surplus
  BRANCH_MAX=$(( BRANCH_MAX + _need ))
fi

# ── ONE awk over the PR + git caches and every worktree's state.md (+ the rendered rows' ticket.md):
# per KEY the CURRENT phase (last token line), the gate state, the PR (state.md, else by git ref through the PR cache) with its
# badges, spec-sync, git counts and the cleaned title. Rank and 🔒 read only the frozen grammar.
declare -A WF_PR=() WF_ST=() WF_SYNCED=() W_BEST=() W_G=() W_TITLE=() W_D=() W_A=() W_B=() W_H=() W_BR=() \
           W_CI=() W_RV=() W_MG=() W_BS=()
_wfiles=()
SM_AWK=""; IFS= read -r -d '' SM_AWK < "$_here/lib/state-machine.awk" || :   # builtin read: no fork
[[ -f "$PRCACHE" ]] && _wfiles+=("$PRCACHE")
[[ -f "$GITCACHE" ]] && _wfiles+=("$GITCACHE")
for _k in "${ALLKEYS[@]}"; do [[ -f "$WS/.claude/work/$_k/state.md" ]] && _wfiles+=("$WS/.claude/work/$_k/state.md"); done
if (( TITLE_MAX > 0 )); then
  for _k in "${KEYS[@]}"; do [[ -f "$WS/.claude/work/$_k/ticket.md" ]] && _wfiles+=("$WS/.claude/work/$_k/ticket.md"); done
fi
while IFS=$'\037' read -r _k _pn _ps _sy _be _gd _ti _dd _aa _bb _hg _br _ci _rv _mg _bs2; do
  [[ -n "$_k" ]] || continue
  WF_PR[$_k]=$_pn; WF_ST[$_k]=$_ps; WF_SYNCED[$_k]=$_sy; W_BEST[$_k]=$_be; W_G[$_k]=$_gd; W_TITLE[$_k]=$_ti
  W_D[$_k]=$_dd; W_A[$_k]=$_aa; W_B[$_k]=$_bb; W_H[$_k]=$_hg; W_BR[$_k]=$_br
  W_CI[$_k]=$_ci; W_RV[$_k]=$_rv; W_MG[$_k]=$_mg; W_BS[$_k]=$_bs2
done < <(awk -v keys="${ALLKEYS[*]}" -v gs="$GIT_STATE" "$SM_AWK"'
  BEGIN {
    # k/6 = the step of the six-step flow (2026-10-17); legacy tokens fold into the step that now does their work
    n = split("research:1 workspace:1 plan:2 certify:3 implement:3 check:3 review:4 verify:4 ship:5 report-back:5 merge:6 retro:7", o, " ")
    for (i = 1; i <= n; i++) { split(o[i], kv, ":"); rank[kv[1]] = kv[2] + 0 }   # analyze has no rank
    ng = split("plan review ship report-back merge retro", G, " ")
    for (i = 1; i <= ng; i++) gated[G[i]] = 1              # the research gate is conditional → never 🔒 here
    sm_init()
  }
  FILENAME ~ /\/pr-status$/ {                             # NUM STATE CI REVIEW MERGE BASE HEAD
    if (!($1 in st)) { st[$1] = $2; ci[$1] = $3; rv[$1] = $4; mg[$1] = $5; bs[$1] = $6 }
    if (NF >= 7 && $7 != "?" && !($7 in refnum)) refnum[$7] = $1   # newest PR per head ref
    next }
  FILENAME ~ /\/git-state$/ {                             # KEY DIRTY AHEAD BEHIND REF
    if (!($1 in gl)) { gl[$1] = 1; gd[$1] = $2; ga[$1] = $3; gb[$1] = $4; keyref[$1] = $5 }
    next }
  FILENAME != lastf { lastf = FILENAME; m = split(FILENAME, pp, "/"); k = pp[m-1] }
  FILENAME ~ /\/ticket\.md$/ {                            # "# KEY — title": drop key + [TAGS], ASCII only
    if (!(k in title) && $0 ~ /^# [A-Z]+-[0-9]+/) {
      t = $0; sub(/^# [A-Z]+-[0-9]+/, "", t); gsub(/\[[^]]*\]/, "", t); gsub(/[^ -~]/, "", t)
      gsub(/\( *\)/, "", t)                                # brackets emptied by the ASCII filter (Cyrillic)
      gsub(/  +/, " ", t); sub(/^ /, "", t); sub(/ $/, "", t); title[k] = t }
    next }
  {                                                       # …/work/<KEY>/state.md
    if ($0 ~ /^[ \t]*$/ || $0 ~ /^#/) next
    l = tolower($0)
    if (l ~ /^note:/) next                                # free text: never a phase, gate or PR signal
    if (match($0, /PR #[0-9]+/)) pr[k] = substr($0, RSTART + 4, RLENGTH - 4)
    if (l ~ /^spec-sync done/) { cur[k] = 8; kind[k] = "done"; ctok[k] = ""; synced[k] = 1; next }
    kd = sm_feed(k, $0); tok = SM_TOK                     # rounds + gates: lib/state-machine.awk (= state-log.sh)
    if (match(l, /^[a-z-]+ started:/)) {                 # state-log.sh begin: the step in flight
      tok = substr(l, 1, index(l, " ") - 1)
      if (tok in rank) { cur[k] = rank[tok]; kind[k] = "active"; ctok[k] = tok }
      next }
    if (tok == "analyze" && kd == "done" && ctok[k] != "plan") {   # the /dev-plan scout pass: Plan is under way
      cur[k] = rank["plan"]; kind[k] = "active"; ctok[k] = "plan"; next }
    if (kd == "fix") { cur[k] = rank["implement"]; kind[k] = "active"; ctok[k] = "implement"; next }   # auto fix round: implement next
    if (kd == "" || !(tok in rank)) next                  # run start · analyze · prose
    cur[k] = rank[tok]; kind[k] = kd; ctok[k] = tok       # the LAST token line is the current phase
  }
  END {
    nk = split(keys, K, " ")
    for (i = 1; i <= nk; i++) {
      k = K[i]; b = cur[k] + 0; t = ctok[k]
      if (kind[k] == "done" && (t in gated) && sm_status(k, t) == "pending") g = "gate"   # 🔒: reported, not approved
      else if (kind[k] == "skipped" && b < 5) g = "skipped"   # 🟤 (dim): certify / verify skipped; a skipped
                                                          # report-back / retro leaves its step done, not dimmed
      else if (kind[k] == "active") g = "active"          # started, not yet reported
      else if (b >= 5) g = "done"                         # push / merge / retro / synced
      else if (kind[k] == "gate") g = "approved"
      else g = "active"
      p = (k in pr) ? pr[k] : (((k in keyref) && (keyref[k] in refnum)) ? refnum[keyref[k]] : "")
      ps = (p != "" && (p in st)) ? st[p] : ""
      # A merged PR while this round has not reached Commit & PR is from an EARLIER round (one branch per
      # ticket: a follow-up re-opens the same branch, its merged PR stays the newest by ref). PREV draws
      # as merged but asks for nothing — /dev-spec-sync would tear down the work in flight.
      if (ps == "MERGED" && b >= 1 && b < 5) ps = "PREV"
      h = (gs && (k in gl)) ? 1 : 0
      printf "%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\n",
        k, p, ps, (k in synced) ? 1 : 0, b, g, title[k],
        h ? gd[k] : 0, h ? ga[k] : 0, h ? gb[k] : 0, h, h ? keyref[k] : "",
        ci[p], rv[p], mg[p], bs[p]
    }
  }' "${_wfiles[@]}" /dev/null 2>/dev/null)

# Pass 1: plain fields per row + the widths to align on (titles cut on a whole word + "...").
ROWS=(); MAXK=0; MAXP=0; MAXT=0; MAXAGE=0; ANYPORT=0
for K in "${KEYS[@]}"; do
  BEST=${W_BEST[$K]:-0}
  case "$BEST" in 8) PLABEL="synced";; 7) PLABEL="retro";; 6) PLABEL="merge";; 5) PLABEL="push";; 4) PLABEL="review";; 3) PLABEL="implement";; 2) PLABEL="plan";; 1) PLABEL="research";; *) PLABEL="active";; esac
  PN=0; (( BEST >= 1 && BEST <= 6 )) && PN=$BEST              # retro / synced → no k/6
  PORT=${PORT_OF[$K]:-}; SVC=""; [[ -n "$PORT" ]] && SVC=${SVC_OF[$K]:-🟤}
  TITLE=""
  if (( TITLE_MAX > 0 )); then
    TITLE=${W_TITLE[$K]:-}
    if (( ${#TITLE} > TITLE_MAX )); then
      _tm=$(( TITLE_MAX > 6 ? TITLE_MAX - 3 : TITLE_MAX ))     # room for the "..." marker
      cut="${TITLE:0:_tm}"; word="${cut% *}"
      (( ${#word} >= _tm * 3 / 5 )) && cut="$word"             # whole word unless it loses >40%
      TITLE="${cut%[[:space:][:punct:]]}"
      _again=1
      while (( _again )); do _again=0                          # never end on a dangling stop-word
        for _sw in in on of the a an to for and or with by at; do
          [[ "$TITLE" == *" $_sw" ]] && { TITLE="${TITLE% $_sw}"; _again=1; }
        done
      done
      (( TITLE_MAX > 6 )) && TITLE="${TITLE}..."
    fi
  fi
  AGE=""; mt=${MT[$WS/.claude/work/$K/state.md]:-0}
  if (( NOW > 0 && mt > 0 )); then
    d=$(( NOW - mt )); (( d < 0 )) && d=0
    if   (( d < 3600 ));  then AGE="$(( d/60 ))m"
    elif (( d < 86400 )); then AGE="$(( d/3600 ))h"
    else                       AGE="$(( d/86400 ))d"; fi
  fi
  # \037 separator, not tab: read collapses whitespace IFS, which would shift empty fields left.
  ROW="$K"$'\037'"$PLABEL"$'\037'"${W_G[$K]:-active}"$'\037'"$PORT"$'\037'"$SVC"$'\037'"${WF_PR[$K]:-}"$'\037'"$TITLE"$'\037'"$AGE"$'\037'"${W_D[$K]:-0}"$'\037'"${W_A[$K]:-0}"$'\037'"${W_B[$K]:-0}"$'\037'"${W_H[$K]:-0}"$'\037'"$PN"$'\037'"${W_BR[$K]:-}"
  ROWS+=("$ROW")
  (( ${#K} > MAXK )) && MAXK=${#K}
  _lw=${#PLABEL}; (( PN > 0 )) && _lw=$((_lw + 3 + ${#PN}))  # " k/6"
  (( _lw > MAXP )) && MAXP=$_lw
  (( ${#TITLE} > MAXT )) && MAXT=${#TITLE}
  (( ${#AGE} > MAXAGE )) && MAXAGE=${#AGE}
  [[ -n "$PORT" ]] && ANYPORT=1
done
# Title budget the longest real title left unused → the branch, up to the longest real ref.
if (( BRANCH_MAX > 0 && TITLE_MAX > MAXT && _fit_reflong > BRANCH_MAX )); then
  _need=$(( _fit_reflong - BRANCH_MAX )); _sur=$(( TITLE_MAX - MAXT ))
  (( _need > _sur )) && _need=$_sur
  BRANCH_MAX=$(( BRANCH_MAX + _need ))
fi
(( BRANCH_MAX > BRANCH_CAP )) && BRANCH_MAX=$BRANCH_CAP

# Branch + PR column widths, so the PR and next-action cells line up instead of stepping down the rows.
MAXBR=0; MAXPRW=0
for ROW in "${ROWS[@]}"; do
  IFS=$'\037' read -r K _ _ _ _ _ _ _ _ _ _ _ _ BRANCH <<< "$ROW"
  _branchcell "$BRANCH" "$K"; (( BRW > MAXBR )) && MAXBR=$BRW
done

# Pass 2: render. Only ASCII columns are padded; emoji never are. Each row is held until MAXPRW is known.
ATT_STALE=0; R_HEAD=(); R_PRW=(); R_PR=(); R_NEXT=()
for ROW in "${ROWS[@]}"; do
  IFS=$'\037' read -r K PLABEL GST PORT SVC PRNUM TITLE AGE DIRTY AHEAD BEHIND HASGIT PN BRANCH <<< "$ROW"
  printf -v KPAD '%*s' "$(( MAXK - ${#K} ))" ''
  PGX=""; _lw=${#PLABEL}; if (( PN > 0 )); then PGX=" ${DIM}${GREY}${PN}/6${RESET}"; _lw=$((_lw + 3 + ${#PN})); fi
  printf -v PPAD '%*s' "$(( MAXP - _lw ))" ''
  printf -v AGEPAD '%*s' "$(( MAXAGE - ${#AGE} ))" ''
  AGEC=$GREY
  if [[ "$AGE" == *d ]]; then
    n=${AGE%d}
    if (( n >= STALE_DAYS )); then AGEC=$RED; ATT_STALE=$((ATT_STALE+1)); elif (( n >= STALE_DAYS / 2 )); then AGEC=$AMBER; fi
  fi
  _kc="$C_LINK"; _tc="$GREY"; _lb=""                   # this session's row: periwinkle key/title + bold link
  [[ -n "$STKEY" && "$K" == "$STKEY" ]] && { _kc="$C_MINE"; _tc="$C_MINE2"; _lb="$BOLD"; }
  hlink "${JIRA_BASE}/browse/${K}" "${UL}${_kc}${BOLD}${K}${RESET}"; KEYTEXT=$REPLY
  # Phase state is the label's colour: dim = finished or skipped · amber bold = 🔒 waits on you · grey = in flight.
  case "$GST" in
    done) (( PN == 0 )) && _pc="${DIM}${GREY}" || _pc="$GREY";;
    gate) _pc="${AMBER}${BOLD}";;
    skipped) _pc="${DIM}${GREY}";;
    *)    _pc="$GREY";;
  esac
  LINE="${KEYTEXT}${KPAD}"
  if (( MAXT > 0 )); then
    printf -v TPAD '%*s' "$(( MAXT - ${#TITLE} ))" ''
    LINE="${LINE}  ${_tc}${TITLE}${RESET}${TPAD}"
  fi
  (( MAXAGE > 0 )) && LINE="${LINE}  ${AGEC}${AGE}${RESET}${AGEPAD} ${DIM}·${RESET}"
  LINE="${LINE} ${_pc}${PLABEL^}${RESET}${PGX}${PPAD}"
  # Serve link: green while serving, dim when not; a placeholder keeps columns when another row has a port.
  if (( ANYPORT )); then
    if [[ -n "$PORT" ]]; then
      _ptxt="localhost:${PORT}"; (( PORT_SHORT )) && _ptxt=":${PORT}"
      if [[ "$SVC" == "🟢" ]]; then _sl="${_lb}${UL}${C_LIVE}${_ptxt}${RESET}"
      elif [[ "$SVC" == "🟠" ]]; then _sl="${_lb}${UL}${AMBER}${_ptxt}${RESET}"   # our serve is up, the port not yet: compiling
      else                          _sl="${_lb}${DIM}${UL}${GREY}${_ptxt}${RESET}"
      fi
      # the separator turns into a wave while the ticket's warm unit-test runner (~5 GB) is alive — 1 cell, columns stay aligned
      _sep="${DIM}·${RESET}"; [[ -n "${WARM_OF[$K]:-}" ]] && _sep="${C_LIVE}∿${RESET}"
      hlink "http://localhost:${PORT}" "$_sl"; LINE="${LINE} ${_sep} ${REPLY}"
    else
      printf -v SVPAD "%-$(( PORT_SHORT ? 5 : 14 ))s" '-'; LINE="${LINE} ${DIM}·${RESET} ${DIM}${SVPAD}${RESET}"
    fi
  fi
  _branchcell "$BRANCH" "$K"
  if (( MAXBR > 0 )); then
    printf -v BRPAD '%*s' "$(( MAXBR - BRW ))" ''
    if [[ -n "$REPLY" ]]; then LINE="${LINE} ${DIM}·${RESET} ${REPLY}${BRPAD}"; else LINE="${LINE}   ${BRPAD}"; fi
  fi
  # PR: `#num` linking to GitHub, state badge, health badges for a live PR, and its base (amber only
  # while a non-dev base can still be retargeted; plum once settled).
  PRTEXT="" PRBADGE="" PRW=0   # PRW = visible width (✓ ✗ • → are one cell, several bytes)
  if [[ -n "$PRNUM" ]]; then
    if [[ -n "$GH_REPO" ]]; then hlink "${GH_REPO}/pull/${PRNUM}" "${UL}${C_LINK}#${PRNUM}${RESET}"; PRTEXT=$REPLY
    else PRTEXT="${C_LINK}#${PRNUM}${RESET}"; fi
    _st=${WF_ST[$K]:-}; _ci=${W_CI[$K]:-}; _rev=${W_RV[$K]:-}; _mg=${W_MG[$K]:-}; _base=${W_BS[$K]:-}
    case "$_st" in
      MERGED|PREV) PRBADGE=" ${DIM}${GREY}merged${RESET}"; PRW=7;;
      OPEN)   PRBADGE=" ${C_LIVE}open${RESET}"; PRW=5;;
      CLOSED) PRBADGE=" ${RED}closed${RESET}"; PRW=7;;
      DRAFT)  PRBADGE=" ${GREY}draft${RESET}"; PRW=6;;
    esac
    PRW=$(( PRW + 1 + ${#PRNUM} ))
    if (( PR_CHECKS )) && [[ "$_st" == OPEN || "$_st" == DRAFT ]]; then
      case "$_ci"  in pass) PRBADGE="${PRBADGE} ${DIM}${GREY}✓${RESET}"; PRW=$((PRW+2));; fail) PRBADGE="${PRBADGE} ${RED}✗${RESET}"; PRW=$((PRW+2));; pending) PRBADGE="${PRBADGE} ${AMBER}•${RESET}"; PRW=$((PRW+2));; esac
      [[ "$_mg" == conflict ]] && { PRBADGE="${PRBADGE} ${RED}conflict${RESET}"; PRW=$((PRW+9)); }
      case "$_rev" in approved) PRBADGE="${PRBADGE} ${DIM}${GREY}appr${RESET}"; PRW=$((PRW+5));; changes) PRBADGE="${PRBADGE} ${AMBER}chng${RESET}"; PRW=$((PRW+5));; esac
    fi
    if (( PR_CHECKS )) && [[ -n "$_base" && "$_base" != "?" ]]; then
      PRW=$(( PRW + 3 + ${#_base} ))
      if   [[ "$_base" == dev ]];                        then PRBADGE="${PRBADGE} ${DIM}${GREY}→ dev${RESET}"
      elif [[ "$_st" == OPEN || "$_st" == DRAFT ]];       then PRBADGE="${PRBADGE} ${AMBER}→ ${_base}${RESET}"
      else                                                    PRBADGE="${PRBADGE} ${DIM}${C_REF}→ ${_base}${RESET}"
      fi
    fi
  fi
  _gitword "$DIRTY" "$AHEAD" "$BEHIND" "$HASGIT" "$K"
  R_HEAD+=("$LINE"); R_PRW+=("$PRW"); R_PR+=("${PRTEXT:+${PRTEXT}${PRBADGE}}"); R_NEXT+=("$REPLY")
  (( PRW > MAXPRW )) && MAXPRW=$PRW
done
for _i in "${!R_HEAD[@]}"; do
  LINE=${R_HEAD[$_i]}
  # no PR yet → the next action takes the PR column (right after the branch), not a gap
  [[ -n "${R_PR[$_i]}" ]] && LINE="${LINE} ${DIM}·${RESET} ${R_PR[$_i]}"
  if [[ -n "${R_NEXT[$_i]}" ]]; then
    [[ -n "${R_PR[$_i]}" ]] && { printf -v _p '%*s' "$(( MAXPRW - R_PRW[_i] ))" ''; LINE+=$_p; }
    LINE="${LINE} ${DIM}·${RESET} ${R_NEXT[$_i]}"
  fi
  printf '%s\n' "$LINE"
done
(( TOTAL > MAX_WORKTREES )) && printf '%b\n' "${GREY}… +$(( TOTAL - MAX_WORKTREES )) more worktree(s)${RESET}"

# ── Attention band — only what no row can say: hidden (capped) tickets due a spec-sync or teardown,
# a backend down while something serves, stale worktrees.
if (( ATTENTION )); then
  _att=(); _rendered=" ${KEYS[*]} "; ATT_SYNC=(); ATT_CLOSE=()
  for _ck in "${ALLKEYS[@]}"; do
    [[ "$_rendered" == *" $_ck "* ]] && continue
    [[ -d "$WS/.worktrees/$_ck" ]] || continue
    _ts=${MT[$WS/.claude/work/$_ck/state.md]:-0}
    (( _ts > 0 && (NOW - _ts) / 86400 >= STALE_DAYS )) && ATT_STALE=$((ATT_STALE+1))
    if   [[ "${WF_SYNCED[$_ck]:-0}" == 1 ]]; then ATT_CLOSE+=("$_ck")
    elif [[ "${WF_ST[$_ck]:-}" == MERGED ]]; then ATT_SYNC+=("$_ck")
    fi
  done
  if (( ${#ATT_SYNC[@]} > 0 )); then
    printf -v _keys '%s, ' "${ATT_SYNC[@]}"; _keys=${_keys%, }
    _att+=("${AMBER}${#ATT_SYNC[@]} hidden → /dev-spec-sync${RESET} ${DIM}(${_keys})${RESET}")
  fi
  if (( ${#ATT_CLOSE[@]} > 0 )); then   # no size estimate: du over gigabytes would stall the tick
    printf -v _keys '%s, ' "${ATT_CLOSE[@]}"; _keys=${_keys%, }
    _att+=("${GREY}${#ATT_CLOSE[@]} hidden → /dev-ticket-close${RESET} ${DIM}(${_keys})${RESET}")
  fi
  _locup=0 _remup=0
  for _k in "${!SVC_OF[@]}"; do
    [[ "${SVC_OF[$_k]}" == "🟢" ]] || continue
    if [[ "${BK_OF[$_k]:-local}" == local ]]; then _locup=1; else _remup=1; fi
  done
  (( _remup )) && [[ -n "$_rm" && "$_rm" != up ]] && _att+=("${RED}remote dev ${_rm/vpn/VPN off} while serving${RESET}")
  if (( _locup )) && [[ -n "${_bs:-}" ]] && { [[ "$_bs" != up ]] || [[ "$_ms" != up ]]; }; then
    _down=""; [[ "$_bs" != up ]] && _down="v1"; [[ "$_ms" != up ]] && _down="${_down:+$_down+}v2"
    _att+=("${RED}local BE ${_down} down while serving${RESET}")
  fi
  (( ATT_STALE > 0 )) && _att+=("${GREY}${ATT_STALE} stale worktree(s) ≥${STALE_DAYS}d${RESET}")
  if (( ${#_att[@]} > 0 )); then
    printf '%s\n' "$RULE"
    _line="${AMBER}▲${RESET} "; for _i in "${!_att[@]}"; do (( _i > 0 )) && _line+=" ${DIM}·${RESET} "; _line+="${_att[$_i]}"; done
    printf '%s\n' "$_line"
  fi
fi

printf '%s\n' "$RULE"

# ── MCP row — display order: configured servers, then other live local ones, then authenticated
# connectors, then anything used/broken no source knew. Activity = text colour (green used, dim idle);
# health = a dot only when wrong (🔴 failed, 🟠 connecting). Idle entries fold into "+N idle" to fit.
if (( MCP_SEG )); then
  MCPSEG=""
  _cfg=""; [[ -f "$MCPCACHE" ]] && read -r _cfg < "$MCPCACHE" 2>/dev/null
  _mseen=" "; _mnames=()
  _mcp_add() { [[ "$_mseen" == *" $1 "* ]] && return 0; _mseen+="$1 "; _mnames+=("$1"); }
  for _s in $_cfg;  do _mcp_add "$_s"; done
  for _e in $_mlive; do _s=${_e%%:*}; [[ $_s == claude_ai_* ]] || _mcp_add "$_s"; done
  if (( MCP_CONNECTORS )); then
    for _e in $_mlive; do
      _s=${_e%%:*}; [[ $_s == claude_ai_* ]] || continue
      (( ${_e##*:} > 2 )) && _mcp_add "$_s"          # >2 tools ⇒ authenticated, not an auth-stub pair
    done
  fi
  for _s in $_mused $_mfail $_mpend; do _mcp_add "$_s"; done   # never hide a server that ran or broke
  _mlnames=" "; for _e in $_mlive; do _mlnames+="${_e%%:*} "; done
  if (( ${#_mnames[@]} > 0 )); then
    _ment=(); _mlen=(); _mpin=()
    for _s in "${_mnames[@]}"; do
      _lbl=${_s#claude_ai_}; [[ $_lbl == chrome-devtools ]] && _lbl=devtools; _n=${#_lbl}; _p=1   # short label, the row is tight
      if   [[ "$_mfail" == *" $_s "* || "$_mdown" == *" $_s "* ]]; then _c="${GREY}${_lbl}${RESET} 🔴"; _n=$(( _n + 3 ))
      elif [[ "$_mpend" == *" $_s "* ]]; then _c="${GREY}${_lbl}${RESET} 🟠"; _n=$(( _n + 3 ))
      elif [[ "$_mused" == *" $_s "* ]]; then _c="${C_LIVE}${_lbl}${RESET}"
      elif [[ -n "$_mlive" && "$_mlnames" != *" $_s "* ]]; then _c="${DIM}${GREY}${_lbl} ↻${RESET}"; _n=$(( _n + 2 )); _p=0   # configured, not loaded here
      else                                    _c="${DIM}${GREY}${_lbl}${RESET}"; _p=0
      fi
      _ment+=("$_c"); _mlen+=("$_n"); _mpin+=("$_p")
    done
    _mfly=""   # the in-flight label's width is reserved in the fit loop below
    if [[ -n "$_minflight" ]]; then
      _fsrv=${_minflight%%·*}; _fsrv=${_fsrv#claude_ai_}; [[ $_fsrv == chrome-devtools ]] && _fsrv=devtools
      _ftool=${_minflight#*·}
      (( ${#_ftool} > 20 )) && _ftool="${_ftool:0:19}…"
      _mfly="${_fsrv}·${_ftool}"
    fi
    _mfixed=3; [[ -n "$_mfly" ]] && _mfixed=$(( _mfixed + 5 + ${#_mfly} ))   # "🔌 " and " · ▶ <label>"
    _mbudget=$(( RULE_W - 2 )); _mdrop=0
    while :; do
      _mw=$_mfixed; _mn=0
      for _i in "${!_ment[@]}"; do
        [[ ${_ment[$_i]} == SKIP ]] && continue
        _mw=$(( _mw + _mlen[_i] )); _mn=$(( _mn + 1 ))
      done
      (( _mn > 1 )) && _mw=$(( _mw + (_mn - 1) * 3 ))        # " · " between entries
      (( _mdrop > 0 )) && _mw=$(( _mw + 9 + ${#_mdrop} ))    # " · " + "+N idle"
      (( _mw <= _mbudget )) && break
      _mcand=-1
      for _i in "${!_ment[@]}"; do [[ ${_ment[$_i]} == SKIP ]] || { (( _mpin[_i] == 0 )) && _mcand=$_i; }; done
      (( _mcand < 0 )) && break
      _ment[$_mcand]=SKIP; _mdrop=$(( _mdrop + 1 ))
    done
    _parts=""
    for _i in "${!_ment[@]}"; do
      [[ ${_ment[$_i]} == SKIP ]] && continue
      _parts="${_parts:+${_parts}${GREY} · ${RESET}}${_ment[$_i]}"
    done
    (( _mdrop > 0 )) && _parts="${_parts:+${_parts}${GREY} · ${RESET}}${DIM}${GREY}+${_mdrop} idle${RESET}"
    MCPSEG="${GREY}🔌${RESET} ${_parts}"
    [[ -n "$_mfly" ]] && MCPSEG="${MCPSEG} ${GREY}·${RESET} ${BOLD}${C_LIVE}▶${RESET} ${C_LIVE}${_mfly}${RESET}"
  fi
  if [[ -n "$MCPSEG" ]]; then
    printf '%s\n' "$MCPSEG"
    printf '%s\n' "$RULE"
  fi
fi

exit 0   # never leak a non-zero status — that blanks the status line
