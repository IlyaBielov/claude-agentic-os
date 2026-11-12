#!/usr/bin/env bash
# statusline.sh — Agentic OS cockpit for the Claude Code status line.
#
# Wired via .claude/settings.local.json → statusLine (refreshInterval 1). Claude Code pipes session JSON on
# stdin (schema: https://code.claude.com/docs/en/statusline) and renders whatever we print. The status line is
# about the SESSION; the tickets are the cockpit's. Rows:
#   line 1      — 🕐 clock · model · effort · gradient context bar · tokens · session time · lines±.
#                 Context % is threshold-coloured. ($ cost: COST_SEG=1.)
#   limits      — one line per account, one format (2026-11-11): `Claude 5h N% (left) · 7d N% (left)` (orange
#                 label) and `Codex  5h …` (white) + the Codex run in flight; threshold-coloured.
#   backend row — remote dev (the default backend: up · WARP off · down); the shared local BE — v1/v2/rabbit
#                 (+ swagger only while up) + the monorepo tally of its SELECTED services — only while it runs.
#                 Drawn ONLY while the cockpit is not alive (BE_LINE=auto|1|0, 2026-11-11): the mod's header shows the
#                 same row from board.sh's `be`; the probes (BE_ROW) keep running for it either way.
#   tickets     — none while the cockpit is alive: every ticket, this session's included, lives in the cockpit
#                 pane (mods/istl-cockpit, drawn from env/board.sh), so nothing is shown twice (2026-11-11).
#   worktrees   — the FALLBACK board, ONE ROW PER .worktrees/<KEY> as before (key · Jira column · title · age ·
#                 phase k/6 · localhost link · branch · PR + badges · the next action): drawn only while the
#                 cockpit is not alive — no fresh istl-cache/claims/<session>.json (the mod's 15 s heartbeat) for
#                 90 s — so a disabled or crashed mod never leaves the person without a board.
#                 WORKTREE_ROWS=auto (that rule) | 1 (always the rows) | 0 (never).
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
#     rules/flow-state-machine.md § Lines); `note:` / `run start:` lines are free text and never move a ticket.
#     The CURRENT phase is the LAST token line's phase (not the furthest ever reached), `<token> started`
#     (state-log.sh begin, every phase command's first action) included, so a loop-back
#     (Review → Blocking → /dev-implement) shows Implement again; `analyze done` (/dev-plan's scout pass)
#     shows Plan in flight, unless the board is already on Plan. 🔒 = the last token line is
#     `<gated token> done` whose round is `pending` per lib/state-machine.awk — the very program
#     `state-log.sh approve/status` runs, so the board and a resume agree by construction (rules/flow-state-machine.md § The state machine).
#   - Colour = ROLE, brightness = LOUDNESS: cyan = clickable, grey = name, plum = git ref, green = up now,
#     periwinkle = this session's ticket, AMBER = act now (and nothing else), red = danger, dim = context
#     or finished history. No two adjacent cells share a hue. `--legend` is the user-facing reference.
#   - Widths: a narrow-terminal ladder drops the most redundant cells first, then an exact-fit clamp
#     gives the title what the divider leaves; under LC_ALL=C every padded column is pure ASCII.
#
# Test (three states — the header's line has no transcript, so it is «the mod is not alive»: the fallback rows):
#   echo '<json>' | .claude/scripts/env/statusline.sh                     the fallback rows (as before 2026-11-10)
#   echo '<json>' | WORKTREE_ROWS=0 .claude/scripts/env/statusline.sh     no ticket rows at all
#   echo '<json + "transcript_path":"/x/<live session id>.jsonl">' | …    the mod alive → no ticket rows
# <json>:  echo '{"model":{"display_name":"Opus"},"workspace":{"project_dir":"/home/ilya/WebstormProjects/ispeedtolead"},"context_window":{"used_percentage":28,"context_window_size":1000000},"cost":{"total_cost_usd":1.23},"effort":{"level":"high"}}' | .claude/scripts/env/statusline.sh

# --ctx [<session>] — the context size the last render saw (os-rebuild 3.4): every render leaves
#   ${XDG_RUNTIME_DIR:-/tmp}/istl-cache/ctx/<session>  (`tokens|pct|window|epoch`, session = the transcript's name);
#   a phase reads it before its gate (rules/flow-phase-report.md § 1): over ISTL_HANDOFF_TOKENS (200000) the
#   selector puts «Продовжити в новій сесії» first. No session → the newest snapshot (one live session is the
#   norm; parallel sessions: pass the session id). Last line `CTX: <tokens> tokens … — over|under <n>`; exit 0.
if [[ "${1:-}" == "--ctx" ]]; then
  d="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/ctx"; lim=${ISTL_HANDOFF_TOKENS:-200000}
  f=$(ls -t "$d"/${2:-*} 2>/dev/null | head -1)
  [[ -n "$f" && -f "$f" ]] || { echo "CTX: unknown — no status-line snapshot yet (${2:-any session})"; exit 0; }
  IFS='|' read -r t p w e <"$f"
  age=$(( $(date +%s) - ${e:-0} ))
  if (( ${t:-0} > lim )); then v="over ${lim}: «Продовжити в новій сесії» goes first"; else v="under ${lim}"; fi
  echo "CTX: ${t:-0} tokens · ${p:-0}% of ${w:-?} · session ${f##*/} · ${age}s ago — $v"
  exit 0
fi
input=""; [[ "${1:-}" == "--legend" || "${1:-}" == "-l" ]] || IFS= read -r -d '' input || :
export LC_ALL=C   # stable number parsing + byte==char widths for the ASCII columns

WORKTREE_ROWS="${WORKTREE_ROWS:-auto}"   # auto = the rows only while the cockpit mod is not alive · 1 = always · 0 = never
MOD_STALE=90      # seconds without the mod's heartbeat (istl-cache/claims/<session>.json) = the mod is not alive
CODEX_SEG=1       # 1 = the `Codex` cell on line 1 (Codex limits + the run in flight); 0 = off
CODEX_TTL=120     # seconds between background `codex-limits.sh --refresh` (900 when Codex was not run for a day)
# The knobs below shape the FALLBACK rows only (the board the status line draws while the cockpit is not alive).
MAX_WORKTREES=6   # cap rows; overflow noted as "+N more"
TITLE_MAX=40      # ticket title width; 0 = hide (tightened on narrow terminals)
BRANCH_MAX=44     # branch cell width; 0 = hide (tightened on narrow terminals)
BRANCH_CAP=56     # surplus room grows the branch cell up to this; a longer ref ends in "..."
BE_ROW=1          # 1 = probe the backends (the cockpit's header reads the same cache); 0 = no BE probes, no row
BE_LINE="${BE_LINE:-auto}"   # the BE row here: auto = only while the cockpit mod is not alive (its header shows BE) · 1 · 0
PR_STATUS=1       # 1 = PR state badge via a throttled `gh` cache; 0 = off
PR_TTL=300        # seconds between background `gh` refreshes
PR_CHECKS=1       # 1 = also CI/review/conflict/base badges; 0 = state only (the PR cache needs gh+python3)
GIT_STATE=1       # 1 = per-worktree git state (uncommitted/unpushed/behind) via a throttled cache; 0 = off
GIT_TTL=45        # seconds between background git refreshes
STALE_DAYS=14     # age ≥ this = stale (red); amber from half of it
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
JIRA_STATUS=1     # 1 = the ticket's Jira board column (cache filled once per session by jira/jira-status.sh); 0 = off
JIRA_STATUS_MAX=24  # a longer status name ends in "…"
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
C_JIRA=$'\033[38;5;75m'    # blue — a Jira status in the "in progress" category
VAL=$'\033[38;5;252m'      # line-1 values
C_NAME=$'\033[97m'         # white — Codex, the account its limits belong to
C_CLAUDE=$'\033[38;5;209m' # orange — Claude, the account its limits belong to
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

# ── `--legend` — every glyph and colour on this line: `bash .claude/scripts/env/statusline.sh --legend`.
if [[ "${1:-}" == "--legend" || "${1:-}" == "-l" ]]; then
  # "sample — meaning" per line, not a padded table: under LC_ALL=C a printf width counts emoji bytes.
  _h() { printf '\n%s\n' "${BOLD}${AMBER}$1${RESET}"; }
  _r() { printf '  %s %s%s\n' "$1" "${DIM}${GREY}— ${RESET}" "${GREY}$2${RESET}"; }
  _c() { printf '  %s%s\n' "                          " "${GREY}$1${RESET}"; }   # wrapped description
  printf '%s\n' "${BOLD}Status-line legend${RESET} ${DIM}${GREY}(.claude/scripts/env/statusline.sh — knobs at the top of the file)${RESET}"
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
  _c "an ageing worktree."
  _r "red"          "DANGER: CI failed · PR closed · conflict · N behind · ≥${STALE_DAYS}d stale · MCP down."
  _r "dim grey"     "CONTEXT: separators · a correct PR base · k/6 · a fresh age · idle MCP · uptime."
  _h "Session row"
  _r "🕐 Fri 28 Aug 13:01" "clock · then session elapsed · lines added/removed this session"
  _r "Opus 5 · high" "model · reasoning effort"
  _r "▓▓▓▓░░ 60% (600k/1M)" "context used; the bar and the % go green → amber → red as it fills"
  _r "Claude 5h 73% (2h 21m) · 7d 41% (4d 7h) · you@x · Team 5x" "plan usage: 5-hour, then 7-day, each with time to reset; the account and plan (~/.claude.json)"
  _r "Codex 5h 62% (3h 40m) · 7d 10% (5d 2h)" "Codex limits (one limit for every model), refreshed in the background (codex-limits.sh)"
  _r "     ↳ ▶ critic-plan sol·high 1m12" "a Codex run in flight: role · model·effort · how long (codex-run.sh's marker)"
  _r "     ↳ critic-plan sol·high 4m05 ✓" "dim, 10 minutes: the last run, how long it took, ✓ answered / ✗ failed"
  _r "     ↳ Codex ЛІМІТ (48m) · Codex ✗ вхід · Codex ?" "amber: over the threshold, runs are skipped · red: not logged in · the cache missed its refresh by 5 min"
  _h "Backend row — only while the cockpit is not alive (its header shows it); remote dev; the SHARED local BE while it runs"
  _r "BE dev ✓" "remote dev — the backend every serve uses by default; \"WARP off\" = Cloudflare WARP is off (dev sits behind it)"
  _r "local  v1 ✓  v2 ✓  rabbit ✓" "the shared local BE (v1 legacy :3000 · v2 monorepo :3001 · rabbit its bus), always shown; v1/v2 link while up"
  _r "✓ green · … amber" "up · starting"
  _r "✗ red · ✗ grey" "down and a running serve uses it — broken now · down, nobody uses it — just information"
  _r "green / amber / dim" "up / degraded / down — the NAME or LINK carries its own state, no dots"
  _r "3/4 svc (auth down)" "the monorepo SERVICES be-serve.sh selected, up; shown ONLY when one is down"
  _r "up 2h" "how long the stack has been up"
  _h "Fallback rows — one per .worktrees/<KEY>, ONLY while the cockpit mod is not alive (WORKTREE_ROWS=auto|1|0)"
  _r "ISTL-7524" "Jira key, clickable (cyan).  PERIWINKLE key + title (+ bold link) = this session's"
  _r "Make Sale leads balance…" "the ticket title, straight after the key"
  _r "8m · 21h · 3d" "last touch (state.md mtime); amber from $(( STALE_DAYS / 2 )) days, red from ${STALE_DAYS}"
  _r "Test on dev" "right after the key: its column on the Jira board, read once at session start (jira-status.sh);"
  _c "blue = in progress, grey = not started, dim = done; no cell when Jira did not answer."
  _r "Review 4/6" "the step state.md reported LAST (a loop-back shows Implement again) + its place on the"
  _c "6-step board (/dev-research … /dev-merge; /dev-close after)."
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
  _r "     ↳ → /dev-close" "amber+cyan: the PR merged; retro, living spec and teardown are left (never shown before Commit & PR: that merged PR is an earlier round's)"
  _r "     ↳ → /dev-close" "dim: already synced, only the ~1-2GB checkout is left (the cache was kept)"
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
# the context snapshot `--ctx` reads (header): one builtin write per render, no fork
if [[ -n "$TRANSCRIPT" ]]; then
  _CTXD="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/ctx"; [[ -d "$_CTXD" ]] || mkdir -p "$_CTXD" 2>/dev/null
  _S=${TRANSCRIPT##*/}; printf '%s|%s|%s|%(%s)T\n' "$(( CTXSIZE * PCT / 100 ))" "$PCT" "$CTXSIZE" -1 >"$_CTXD/${_S%.jsonl}" 2>/dev/null || :
fi

# Render caches are machine state, not ticket artifacts: outside the tree.
SLCACHE="${XDG_RUNTIME_DIR:-/tmp}/istl-cache"
[[ -d "$SLCACHE" ]] || mkdir -p "$SLCACHE" 2>/dev/null
printf -v NOW '%(%s)T' -1; printf -v CLOCK '%(%a %-d %b %H:%M)T' -1

_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
. "$_here/../lib/ws.sh"   # port_listening · serve_pid_alive (background probes only)

# ── Link targets. gh-repo is cached by worktree-setup.sh; after a reboot (tmpfs) it is re-derived once
# from the FE checkout's origin (runtime discovery, never hardcoded). JIRA_BASE is cached from the creds file.
# The board's caches and their refreshers (`_due` · `_bg` · `_r_pr` · `_r_git` · `_r_probe` · `bc_gh_repo`) live in
# lib/board-cache.sh, shared with the cockpit's board.sh: whoever draws a cache refreshes it, one flock per cache.
BC_ENV=$_here; BC_MT_COMPLETE=1
. "$_here/../lib/board-cache.sh"
bc_gh_repo
JBCACHE="$SLCACHE/jira-base"; _jcred="$WS/.claude/.env"; JIRA_BASE=""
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
CXCACHE="$SLCACHE/codex/limits"; CXLAST="$SLCACHE/codex/last"; _statf+=("$CXCACHE.stamp" "$CXLAST")
ACCCACHE="$SLCACHE/claude-account"; CXACC="$SLCACHE/codex/account"; _statf+=("$ACCCACHE.stamp")
SESSION=""; CLAIMF=""
if [[ -n "$TRANSCRIPT" ]]; then _statf+=("$TRANSCRIPT"); SESSION=${TRANSCRIPT##*/}; SESSION=${SESSION%.jsonl}
  CLAIMF="$SLCACHE/claims/$SESSION.json"; _statf+=("$CLAIMF"); fi
for _k in "${WTKEYS[@]}"; do _statf+=("$WS/.claude/work/$_k/state.md"); done
while read -r _m _s _n; do MT[$_n]=$_m; SZ[$_n]=$_s; done < <(stat -c '%Y %s %n' -- "${_statf[@]}" 2>/dev/null)

# Configured MCP servers (~/.claude.json: user scope + this workspace's local scope) — an ordering hint only;
# a failed parse keeps the previous cache.
# Who Claude Code is logged in as (2026-11-11): ~/.claude.json oauthAccount → `email|org|plan|tier` — the profile
# Claude Code itself caches (never the credentials file). plan: claude_team → Team · claude_max → Max · …;
# tier: the rate-limit multiplier (default_claude_max_5x → 5x), '' when none.
_r_acct() { local tmp="$ACCCACHE.tmp.$BASHPID"
  python3 -I - "$HOME/.claude.json" > "$tmp" 2>/dev/null <<'EOF' && [[ -s "$tmp" ]] && mv "$tmp" "$ACCCACHE"
import json, re, sys
a = (json.load(open(sys.argv[1])).get("oauthAccount") or {})
plan = re.sub(r"^claude_", "", a.get("organizationType") or "").capitalize()
m = re.search(r"(\d+x)$", a.get("userRateLimitTier") or "")
f = [a.get("emailAddress") or "", a.get("organizationName") or "", plan, m.group(1) if m else ""]
if f[0]: print("|".join(x.replace("|", "/") for x in f))
EOF
  rm -f "$tmp"; }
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
# _r_besvc (the monorepo services tally) lives in lib/board-cache.sh (2026-11-11: the BE row moved into the cockpit).

# ── The ticket rows are the cockpit's now. ROWS_ON = this render draws the fallback board itself: always
# (WORKTREE_ROWS=1), never (0), or — auto — only while the mod's heartbeat is older than MOD_STALE (or there is none).
case "$WORKTREE_ROWS" in
  1) ROWS_ON=1 ;; 0) ROWS_ON=0 ;;
  *) ROWS_ON=1; [[ -n "$CLAIMF" ]] && (( NOW - ${MT[$CLAIMF]:-0} <= MOD_STALE )) && ROWS_ON=0 ;;
esac
# The BE row is the cockpit header's too (2026-11-11): drawn here only by the same rule as the ticket rows.
case "$BE_LINE" in 1) BE_ON=$BE_ROW ;; 0) BE_ON=0 ;; *) BE_ON=$(( BE_ROW && ROWS_ON )) ;; esac
# Whoever draws a cache refreshes it: PR and git states only while the rows are drawn here (board.sh refreshes
# them for the cockpit); the probes always (the BE row).
if (( ROWS_ON && PR_STATUS )) && [[ -n "$GH_REPO" ]] && _due "$PRCACHE" "$PR_TTL" && command -v gh >/dev/null 2>&1; then _bg "$PRCACHE" _r_pr; fi
if (( MCP_SEG )) && [[ -n "$WS" && -d "$WS/.claude/work" ]] && _due "$MCPCACHE" "$MCP_CFG_TTL"; then _bg "$MCPCACHE" _r_mcp; fi
if [[ -f "$HOME/.claude.json" ]] && _due "$ACCCACHE" 600; then _bg "$ACCCACHE" _r_acct; fi
if (( ROWS_ON && GIT_STATE )) && [[ -n "$WS" && -d "$WS/.worktrees" ]] && _due "$GITCACHE" "$GIT_TTL" && command -v git >/dev/null 2>&1; then _bg "$GITCACHE" _r_git; fi
if (( BE_SVC && BE_ON )) && [[ -n "$WS" && -d "$WS/.claude/work" ]] && _due "$BESVCCACHE" "$BE_SVC_TTL" && command -v docker >/dev/null 2>&1; then _bg "$BESVCCACHE" _r_besvc; fi
if [[ -n "$WS" && -d "$WS/.claude/work" ]] && (( BE_ROW || ${#PORT_OF[@]} > 0 )); then
  if [[ ! -f "$PROBECACHE" ]]; then : > "$PROBECACHE.stamp" 2>/dev/null; _r_probe 2>/dev/null   # first render: fill it now
  elif _due "$PROBECACHE" "$PROBE_TTL"; then _bg "$PROBECACHE" _r_probe; fi
fi
# Codex limits: the render only reads the cache; the refresh is the script's, in the background (no model call).
if (( CODEX_SEG )) && [[ -n "$WS" && -f "$_here/../codex/codex-limits.sh" ]] && command -v codex >/dev/null 2>&1; then
  _cxttl=$CODEX_TTL; (( NOW - ${MT[$CXLAST]:-0} > 86400 )) && _cxttl=900
  if _due "$CXCACHE" "$_cxttl"; then [[ -d "$SLCACHE/codex" ]] || mkdir -p "$SLCACHE/codex" 2>/dev/null
    _bg "$CXCACHE" bash "$_here/../codex/codex-limits.sh" --refresh; fi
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
  ph = "(research|plan|implement|review|push|merge|close|retro|spec-sync|sweep|ticket-close|serve|figma|be-serve|exit)"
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
# notify.sh mute: 0 = until unmute, else the epoch it ends
if [[ -f "$SLCACHE/notify.mute" ]] && read -r _mu < "$SLCACHE/notify.mute" && [[ $_mu == 0 || ( $_mu =~ ^[0-9]+$ && $_mu -gt $NOW ) ]]; then
  G_WHEN="${G_WHEN} 🔕"
fi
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
  _limcol "$FIVE"; G_USE="${DIM}5h${RESET} ${REPLY}${FIVE}%${RESET}${R5}"; G_USE_S="${DIM}5h${RESET} ${REPLY}${FIVE}%${RESET}"
fi
if [[ -n "$WEEK" ]]; then
  [[ -n "$G_USE" ]] && G_USE="${G_USE}${DOT}"
  _limcol "$WEEK"; G_USE="${G_USE}${DIM}7d${RESET} ${REPLY}${WEEK}%${RESET}"
  G_USE_S="${G_USE_S:+${G_USE_S}${DOT}}${DIM}7d${RESET} ${REPLY}${WEEK}%${RESET}"
  [[ -n "$WEEK_R" ]] && (( WEEK_R > NOW && NOW > 0 )) && { hdur $(( (WEEK_R-NOW)*1000 )); G_USE="${G_USE} ${DIM}(${REPLY})${RESET}"; }
fi
# one format for both accounts (2026-11-11): «<who> 5h N% (left) · 7d N% (left)»; the narrow fit (step 4) drops
# each on its own line under line 1
[[ -n "$G_USE" ]] && { G_USE="${C_CLAUDE}Claude${RESET} ${G_USE}"; G_USE_S="${C_CLAUDE}Claude${RESET} ${G_USE_S}"; }
# `Codex` — the label (was `cx` until 2026-11-11): limits (5h · 7d), over the threshold, not logged in; the run in flight (codex-run.sh's marker
# run-<KEY>-<role> = model|effort|epoch) or, dim for 10 minutes, the last one. Builtins only: one read per file.
G_CX="" G_CX_M="" G_CX_S="" CX_OK=0 CX_P5="" CX_R5=0 CX_P7="" CX_R7=0 CX_RUN=""
if (( CODEX_SEG )) && [[ -s "$CXCACHE" ]]; then
  IFS='|' read -r _c5 _cr5 _c7 _cr7 _creach _cauth _cat < "$CXCACHE" 2>/dev/null
  if [[ "$_c5" =~ ^[0-9]+$ && "$_cat" =~ ^[0-9]+$ ]]; then
    (( _cr5 > 0 && _cr5 <= NOW )) && _c5=0; (( _cr7 > 0 && _cr7 <= NOW )) && _c7=0   # a window that rolled over
    _cxleft() { local s=$(( $1 - NOW )); (( s < 0 )) && s=0; hdur $(( s * 1000 )); }   # the same «2h 21m» as Claude's
    _cxl="${C_NAME}Codex${RESET}  "   # two spaces: its 5h stands under Claude's (special states only; the table pads itself)
    if [[ "$_cauth" == no ]]; then G_CX_S="${_cxl}${RED}✗ вхід${RESET}"; G_CX_M=$G_CX_S
    elif (( NOW - _cat > ${_cxttl:-$CODEX_TTL} + 300 )); then G_CX_S="${_cxl}${DIM}${GREY}?${RESET}"; G_CX_M=$G_CX_S   # stale = its own refresh period (120 s · 900 s when Codex sat idle a day) + 5 min; a fixed 600 showed ? 5 min of every idle 15
    elif (( _c5 > 90 || _c7 > 95 )) || [[ -n "$_creach" ]]; then
      _cxleft "$(( _c5 > 90 || _c7 <= 95 ? _cr5 : _cr7 ))"; G_CX_S="${_cxl}${AMBER}ЛІМІТ${RESET} ${DIM}(${REPLY})${RESET}"; G_CX_M=$G_CX_S
    else
      _limcol "$_c5"; _cc5=$REPLY; _cxleft "$_cr5"
      # the short form drops the resets, like Claude's: «Codex 5h 18% · 7d 15%»
      G_CX_M="${_cxl}${DIM}5h${RESET} ${_cc5}${_c5}%${RESET} ${DIM}(${REPLY})${RESET}"
      _limcol "$_c7"; _cc7=$REPLY
      G_CX_S="${_cxl}${DIM}5h${RESET} ${_cc5}${_c5}%${RESET}${DOT}${DIM}7d${RESET} ${_cc7}${_c7}%${RESET}"
      G_CX_M="${G_CX_M}${DOT}${DIM}7d${RESET} ${_cc7}${_c7}%${RESET}"
      (( _cr7 > NOW )) && { _cxleft "$_cr7"; G_CX_M="${G_CX_M} ${DIM}(${REPLY})${RESET}"; }
      CX_OK=1 CX_P5=$_c5 CX_R5=$_cr5 CX_P7=$_c7 CX_R7=$_cr7
    fi
    G_CX=$G_CX_M
    _cxrun=""
    for _f in "$SLCACHE"/codex/run-*; do
      [[ -f "$_f" ]] || continue
      IFS='|' read -r _m _e _t0 < "$_f" 2>/dev/null; [[ "$_t0" =~ ^[0-9]+$ ]] || continue
      (( NOW - _t0 > 900 )) && continue                          # a marker a killed run left behind
      _r=${_f##*/run-}; _r=${_r#*-*-}; _d=$(( NOW - _t0 ))
      printf -v _cxrun '%s▶%s %s%s %s·%s %dm%02d%s' "${BOLD}${C_LIVE}" "$RESET" "$C_LIVE" "$_r" "${_m##*-}" "$_e" $(( _d / 60 )) $(( _d % 60 )) "$RESET"
    done
    if [[ -z "$_cxrun" && -s "$CXLAST" ]] && (( NOW - ${MT[$CXLAST]:-0} <= 600 )); then
      IFS='|' read -r _ _r _m _e _d _rc _ < "$CXLAST" 2>/dev/null
      [[ "$_d" =~ ^[0-9]+$ ]] && printf -v _cxrun '%s%s %s·%s %dm%02d %s%s' "${DIM}${GREY}" "$_r" "${_m##*-}" "$_e" $(( _d / 60 )) $(( _d % 60 )) "$([[ "$_rc" == 0 ]] && echo ✓ || echo ✗)" "$RESET"
    fi
    [[ -n "$_cxrun" ]] && G_CX="${G_CX_M}  ${_cxrun}"; CX_RUN=$_cxrun
  fi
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
# (split on ESC and drop each piece up to its `m` — an extglob substitution over this string cost ~100 ms a call
# once the `Codex` cell made it longer, and the fit loop calls it up to nine times)
_vw() { local LC_ALL=C.UTF-8 IFS=$'\033' p t="" i=0; local -a a; read -ra a <<< "$1"
  for p in "${a[@]}"; do if (( i++ )); then t+=${p#*m}; else t+=$p; fi; done; REPLY=$(( ${#t} + 1 )); }
# Line 1 is the session; the limits stand on their own lines below it (2026-11-11), one per account, in one
# format — «Claude 5h N% (left) · 7d N% (left)» / «Codex  5h …» — each shedding its resets (and Codex its run)
# only when its own line does not fit.
for _fit in 0 1 2 3 4; do
  case $_fit in 1) G_TAIL="";; 2) G_SUM="";; 3) G_CTX=$G_CTX_S;; 4) G_WHO="${BOLD}${C_MODEL}${MODEL}${RESET}";; esac
  _G=(); _gadd "$G_WHEN"; _gadd "$G_WHO"; _gadd "$G_CTX"; _gadd "$G_SUM"; _gadd "$G_TAIL"
  LINE1=""; for _g in "${_G[@]}"; do LINE1="${LINE1:+$LINE1$GSEP}$_g"; done
  _vw "$LINE1"; (( REPLY <= RULE_W )) && break
done
printf '%s\n' "$LINE1"
_limline() { local f; for f in "$@"; do [[ -n "$f" ]] || continue; _vw "$f"; (( REPLY <= RULE_W )) && { printf '%s\n' "$f"; return; }; done
  [[ -n "${!#}" ]] && printf '%s\n' "${!#}"; }   # nothing fits: the shortest form anyway
# a rule between the session line and the limits, like between every other block
[[ -n "$G_USE$G_CX" ]] && printf '%s\n' "$RULE"
# The two limit rows as one table (2026-11-11): every column padded to the wider of the two, so 5h · 7d · the
# resets · email · plan stand under each other (the org name is cached, not drawn: it only widened the rows). Columns go when the rows do not fit: the account first,
# then the resets. A Codex row in a special state (ЛІМІТ · ✗ вхід · ?) is drawn as its own text, unaligned.
_rst() { REPLY=""; [[ -n "$1" ]] && (( $1 > NOW && NOW > 0 )) && { hdur $(( ($1 - NOW) * 1000 )); REPLY="(${REPLY})"; }; return 0; }
_pad() { printf -v REPLY '%-*s' "$2" "$1"; }      # ASCII cells only (emails, orgs, digits, h/m/d)
_rpad() { printf -v REPLY '%*s' "$2" "$1"; }
declare -a TL=() TC=() T5=() TR5=() T7=() TR7=() TE=() TO=() TP=() TT=()
_trow() { TL+=("$1"); TC+=("$2"); T5+=("$3"); _rst "$4"; TR5+=("$REPLY"); T7+=("$5"); _rst "$6"; TR7+=("$REPLY")
  TE+=("$7"); TO+=("$8"); TP+=("$9"); TT+=("${10}"); }
_e="" _o="" _p="" _t=""; [[ -s "$ACCCACHE" ]] && IFS='|' read -r _e _o _p _t < "$ACCCACHE"
[[ -n "$FIVE$WEEK" ]] && _trow Claude "$C_CLAUDE" "$FIVE" "$FIVE_R" "$WEEK" "$WEEK_R" "$_e" "$_o" "$_p" "$_t"
_e="" _o="" _p=""; [[ -s "$CXACC" ]] && IFS='|' read -r _e _p _o < "$CXACC"
(( CX_OK )) && _trow Codex "$C_NAME" "$CX_P5" "$CX_R5" "$CX_P7" "$CX_R7" "$_e" "$_o" "${_p^}" ""
_w() { local -n _a=$1; local v m=0; for v in "${_a[@]}"; do (( ${#v} > m )) && m=${#v}; done; REPLY=$m; }
_w TL; WL=$REPLY; _w T5; W5=$(( REPLY + 1 )); _w TR5; WR5=$REPLY; _w T7; W7=$(( REPLY + 1 )); _w TR7; WR7=$REPLY
_w TE; WE=$REPLY; _w TO; WO=$REPLY
_tline() {  # <row> <level 0 full · 1 no account · 2 no resets> → REPLY
  local i=$1 lv=$2 r c
  _pad "${TL[i]}" "$WL"; r="${TC[i]}${REPLY}${RESET} ${DIM}5h${RESET} "
  _limcol "${T5[i]}"; c=$REPLY; _rpad "${T5[i]}%" "$W5"; r+="${c}${REPLY}${RESET}"
  (( lv < 2 && WR5 > 0 )) && { _pad "${TR5[i]}" "$WR5"; r+=" ${DIM}${REPLY}${RESET}"; }
  r+="${DOT}${DIM}7d${RESET} "; _limcol "${T7[i]}"; c=$REPLY; _rpad "${T7[i]}%" "$W7"; r+="${c}${REPLY}${RESET}"
  (( lv < 2 && WR7 > 0 )) && { _pad "${TR7[i]}" "$WR7"; r+=" ${DIM}${REPLY}${RESET}"; }
  if (( lv == 0 )) && [[ -n "${TE[i]}" ]]; then
    _pad "${TE[i]}" "$WE"; r+="${DOT}${GREY}${REPLY}${RESET}"
    [[ -n "${TP[i]}" ]] && r+="${DOT}${VAL}${TP[i]}${RESET}${TT[i]:+ ${DIM}${TT[i]}${RESET}}"
  fi
  [[ "${TL[i]}" == Codex && -n "$CX_RUN" ]] && (( lv == 0 )) && r+="  ${CX_RUN}"
  REPLY=$r; }
_lv=2
for _l in 0 1 2; do _ok=1
  for _i in "${!TL[@]}"; do _tline "$_i" "$_l"; _vw "$REPLY"; (( REPLY - 1 <= RULE_W )) || { _ok=0; break; }; done
  (( _ok )) && { _lv=$_l; break; }
done
for _i in "${!TL[@]}"; do _tline "$_i" "$_lv"; printf '%s\n' "$REPLY"; done
(( CX_OK )) || { [[ -n "$G_CX" ]] && _limline "$G_CX" "$G_CX_M" "$G_CX_S"; }

# Branch cell → REPLY (+ its visible width → BRW): the branch, cut to BRANCH_MAX with an ASCII "..." (a
# padded column); dim plum when canonical feature/<KEY>-…, amber otherwise.
_branchcell() { local br=$1 key=$2 t=$1; REPLY=""; BRW=0
  (( BRANCH_MAX > 0 )) || return 0
  [[ -z "$br" || "$br" == "?" ]] && return 0
  [[ "$br" == "HEAD" ]] && { REPLY="${RED}detached${RESET}"; BRW=8; return 0; }
  (( ${#t} > BRANCH_MAX )) && t="${t:0:BRANCH_MAX-3}..."
  BRW=${#t}
  if [[ "$br" == feature/"$key"-* ]]; then REPLY="${DIM}${C_REF}${t}${RESET}"; else REPLY="${AMBER}${t}${RESET}"; fi; }
# Next-action cell → REPLY, ONE phrase in doing order: commit → push → rebase → close; blank at rest.
_gitword() { local d=$1 a=$2 b=$3 has=$4 key=$5; REPLY=""
  if [[ "$has" == 1 ]]; then
    (( d>0 )) && { REPLY="${AMBER}${d} uncommitted${RESET}"; return 0; }
    (( a>0 )) && { REPLY="${AMBER}${a} unpushed${RESET}"; return 0; }
    (( b>0 )) && { REPLY="${RED}${b} behind${RESET}"; return 0; }
  fi
  if [[ "${WF_SYNCED[$key]:-0}" == 1 ]]; then REPLY="${DIM}${GREY}→ /dev-close${RESET}"; return 0; fi
  [[ "${WF_ST[$key]:-}" == MERGED ]] && REPLY="${AMBER}→ ${RESET}${C_LINK}/dev-close${RESET}"   # retro · spec · teardown
  return 0; }

# ── Worktree block ──────────────────────────────────────────────────────────────────────────────────────
[[ -z "$WS" || ! -d "$WS/.claude/work" ]] && exit 0   # not the Agentic OS workspace → session line only
printf '%s\n' "$RULE"

# ── Backend row (from the probe cache): legacy BE · the compose stack behind v2 (v2 + rabbit + swagger
# while up + service tally) · the fix when something is down. Each name/link's colour is its state.
# Only while the cockpit is not alive (BE_LINE=auto): the mod's header draws the same row from board.sh's `be`.
if (( BE_ON )); then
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
  if [[ "$_rm" == vpn ]]; then (( _remk )) && _g0="${_g0} ${RED}WARP off${RESET}" || _g0="${_g0} ${GREY}WARP off${RESET}"; fi
  _part v1 "$_bd" "$_lock" "${_bl_link}"; _g1="${GREY}local${RESET}  ${REPLY}"
  _part v2 "$_md" "$_lock" "${_ml_link}"; _g1="${_g1}  ${REPLY}${_mp}"
  _part rabbit "$_rd" "$_lock"; _g1="${_g1}  ${REPLY}"
  [[ -n "$_swseg" ]] && _g1="${_g1}${DOT}${_swseg}"
  [[ -n "$_svcseg" ]] && _g1="${_g1}${DOT}${_svcseg}"
  printf '%s\n' "${_g0}${GSEP}${_g1}"
  printf '%s\n' "$RULE"
fi

# ── No ticket row while the cockpit is alive: the pane has every ticket, this session's included (2026-11-11).
if (( ROWS_ON )); then
# ── The fallback board (the cockpit is not alive, or WORKTREE_ROWS=1): one row per worktree, as before.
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

# ── Jira board column per ticket: scripts/jira/jira-status.sh fills the cache once per session (SessionStart);
# the status line only reads it, never asks Jira. No line for a key → no cell.
declare -A J_ST=() J_CAT=(); MAXJ=0
if (( JIRA_STATUS )) && [[ -f "$SLCACHE/jira-status" ]]; then
  while IFS=$'\t' read -r _k _s _c; do [[ -n "$_k" && -n "$_s" ]] && { J_ST[$_k]=$_s; J_CAT[$_k]=$_c; }; done < "$SLCACHE/jira-status"
  for _k in "${KEYS[@]}"; do _s=${J_ST[$_k]:-}; (( ${#_s} > JIRA_STATUS_MAX )) && { _s="${_s:0:JIRA_STATUS_MAX-1}…"; J_ST[$_k]=$_s; }
    (( ${#_s} > MAXJ )) && MAXJ=${#_s}; done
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
# widest "#123 open ✓ conflict → main")+sep · next action(19 = "→ /dev-close" + room)
_fit_fixed=$(( _fit_k + 2 + 3 + 3 + (MAXJ > 0 ? MAXJ + 2 : 0) + 16 + 3 + $(( PORT_SHORT ? 5 : 14 )) + 3 + _fit_ref + 27 + 3 + 19 ))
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
SM_AWK=""; IFS= read -r -d '' SM_AWK < "$_here/../lib/state-machine.awk" || :   # builtin read: no fork
BOARD_AWK=""; IFS= read -r -d '' BOARD_AWK < "$_here/../lib/board-rows.awk" || :   # the row program, shared with board.sh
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
done < <(awk -v keys="${ALLKEYS[*]}" -v gs="$GIT_STATE" "$SM_AWK$BOARD_AWK" "${_wfiles[@]}" /dev/null 2>/dev/null)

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
R_HEAD=(); R_PRW=(); R_PR=(); R_NEXT=()
for ROW in "${ROWS[@]}"; do
  IFS=$'\037' read -r K PLABEL GST PORT SVC PRNUM TITLE AGE DIRTY AHEAD BEHIND HASGIT PN BRANCH <<< "$ROW"
  printf -v KPAD '%*s' "$(( MAXK - ${#K} ))" ''
  PGX=""; _lw=${#PLABEL}; if (( PN > 0 )); then PGX=" ${DIM}${GREY}${PN}/6${RESET}"; _lw=$((_lw + 3 + ${#PN})); fi
  printf -v PPAD '%*s' "$(( MAXP - _lw ))" ''
  printf -v AGEPAD '%*s' "$(( MAXAGE - ${#AGE} ))" ''
  AGEC=$GREY
  if [[ "$AGE" == *d ]]; then
    n=${AGE%d}
    if (( n >= STALE_DAYS )); then AGEC=$RED; elif (( n >= STALE_DAYS / 2 )); then AGEC=$AMBER; fi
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
  if (( MAXJ > 0 )); then   # the Jira board column, right after the key: grey not started · blue in progress · dim done
    _js=${J_ST[$K]:-}; printf -v _jp '%*s' "$(( MAXJ - ${#_js} ))" ''
    case "${J_CAT[$K]:-}" in done) _jc="${DIM}${GREY}";; indeterminate) _jc="$C_JIRA";; *) _jc="$GREY";; esac
    LINE="${LINE}  ${_jc}${_js}${RESET}${_jp}"
  fi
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

printf '%s\n' "$RULE"
fi   # ROWS_ON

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
