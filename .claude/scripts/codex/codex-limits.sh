#!/usr/bin/env bash
# codex-limits.sh [--refresh | --check | --show] — the Codex rate limits without a model call.
#
# One `codex app-server` exchange (stdio JSON-RPC: initialize → initialized → account/rateLimits/read, ≤ 5 s) →
#   ${XDG_RUNTIME_DIR:-/tmp}/istl-cache/codex/limits = `p5|reset5|p7d|reset7d|reached|auth|epoch`
#   (p5 / p7d = used % of the 5-hour and the weekly window, reset* = epoch, reached = Codex's own «limit hit» type,
#   auth = ok | no; written temp + mv). One limit covers every model. A failed exchange leaves the cache alone.
#   The same exchange asks account/read → …/codex/account = `email|plan|workspace` (the status line's Codex row).
#   --refresh  ask Codex and rewrite the cache; prints nothing; exit 0 always (the status line calls it in the background)
#   --check    the verdict codex-run.sh reads before a run, from a cache ≤ 120 s old (refreshed first when older):
#                `OK: 5h <p>% · 7d <p>%` · `LIMIT: 5h <p>% ↻<h>h<mm>` (5h > CODEX_LIMIT_5H=90 or 7d > CODEX_LIMIT_7D=95,
#                or Codex says the limit is reached) · `NOAUTH: codex is not logged in` · `UNKNOWN: …` (no answer —
#                the run is still tried: unknown is not «over»). Exit 0 always — read the line. NEVER a question to the
#                person: over the limit the Plan goes on without Codex and Review L reads logic with Claude.
#   --show     one line for a person (default): `codex: 5h 62% ↻3h40 · 7d 10% ↻4d22h · кеш 12 с`
# Env: CODEX_LIMITS_FILE (another cache file), CODEX_LIMITS_NOFETCH=1 (never start app-server — the selftests).
set -uo pipefail
F="${CODEX_LIMITS_FILE:-${XDG_RUNTIME_DIR:-/tmp}/istl-cache/codex/limits}"
mode="${1:---show}"; now=$(date +%s)

refresh() {
  [ "${CODEX_LIMITS_NOFETCH:-0}" = 1 ] && return 0
  command -v codex >/dev/null || return 0
  mkdir -p "${F%/*}" || return 0
  local line
  line=$(python3 -I - <<'PY' 2>/dev/null
import json, select, subprocess, sys, time
p = subprocess.Popen(['codex', 'app-server'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
def send(o): p.stdin.write(json.dumps(o) + '\n'); p.stdin.flush()
out, acc = '', None
try:
    send({'jsonrpc': '2.0', 'id': 1, 'method': 'initialize', 'params': {'clientInfo': {'name': 'istl-limits', 'version': '1'}}})
    send({'jsonrpc': '2.0', 'method': 'initialized'})
    send({'jsonrpc': '2.0', 'id': 2, 'method': 'account/rateLimits/read'})
    send({'jsonrpc': '2.0', 'id': 3, 'method': 'account/read', 'params': {}})
    end = time.time() + 5
    while time.time() < end:
        r, _, _ = select.select([p.stdout], [], [], max(0.05, end - time.time()))
        if not r: break
        ln = p.stdout.readline()
        if not ln: break
        try: m = json.loads(ln)
        except ValueError: continue
        if m.get('id') == 3:   # who Codex is logged in as — email · plan · workspace (no token is in this answer)
            ac = (m.get('result') or {}).get('account') or {}
            acc = '|'.join(str(ac.get(k) or '').replace('|', '/').replace('\n', ' ') for k in ('email', 'planType', 'workspaceName'))
            if out: break
            continue
        if m.get('id') != 2: continue
        if 'error' in m:
            out = '0|0|0|0||no|%d' % time.time()
        else:
            rl = (m.get('result') or {}).get('rateLimits') or {}
            a, b = rl.get('primary') or {}, rl.get('secondary') or {}
            out = '%d|%d|%d|%d|%s|ok|%d' % (round(a.get('usedPercent') or 0), a.get('resetsAt') or 0,
                round(b.get('usedPercent') or 0), b.get('resetsAt') or 0,
                str(rl.get('rateLimitReachedType') or '').replace('|', '/'), time.time())
        if acc is not None: break
        end = min(end, time.time() + 1)   # the account answer is a nicety: wait for it a second at most
finally:
    try: p.kill()
    except Exception: pass
print(out)
if acc: print('ACC|' + acc)
PY
) || return 0
  local accl; accl=$(printf '%s\n' "$line" | sed -n 's/^ACC|//p'); line=$(printf '%s\n' "$line" | sed -n 1p)
  [[ -n "$accl" ]] && printf '%s\n' "$accl" > "${F%/*}/account.tmp.$$" && mv -f "${F%/*}/account.tmp.$$" "${F%/*}/account"
  [[ "$line" =~ ^[0-9]+\|[0-9]+\|[0-9]+\|[0-9]+\|[^|]*\|(ok|no)\|[0-9]+$ ]] || return 0
  printf '%s\n' "$line" > "$F.tmp.$$" && mv -f "$F.tmp.$$" "$F"
}

left() {  # <reset epoch> → 3h40 · 4d22h · 12m
  local s=$(( $1 - now )); (( s < 0 )) && s=0
  if (( s >= 86400 )); then printf '%dd%dh' $(( s / 86400 )) $(( s % 86400 / 3600 ))
  elif (( s >= 3600 )); then printf '%dh%02d' $(( s / 3600 )) $(( s % 3600 / 60 ))
  else printf '%dm' $(( s / 60 )); fi
}

load() { p5=""; [ -s "$F" ] && IFS='|' read -r p5 r5 p7 r7 reached auth at < "$F"; [[ "${p5:-}" =~ ^[0-9]+$ && "${at:-}" =~ ^[0-9]+$ ]]; }

case "$mode" in
  --refresh) refresh; exit 0 ;;
  --check|--show)
    if ! load || (( now - at > 120 )); then refresh; now=$(date +%s); fi
    if ! load; then
      [ "$mode" = --check ] && echo "UNKNOWN: Codex did not answer about its limits" || echo "codex: ліміти невідомі (Codex не відповів)"
      exit 0
    fi
    # a window that has rolled over since the cache was written is empty again
    (( r5 > 0 && r5 <= now )) && p5=0; (( r7 > 0 && r7 <= now )) && p7=0
    if [ "$mode" = --show ]; then
      if [ "$auth" = no ]; then echo "codex: не залогінений (codex login)"
      else echo "codex: 5h ${p5}% ↻$(left "$r5") · 7d ${p7}% ↻$(left "$r7") · кеш $(( now - at )) с"; fi
      exit 0
    fi
    if [ "$auth" = no ]; then echo "NOAUTH: codex is not logged in"
    elif (( p5 > ${CODEX_LIMIT_5H:-90} )); then echo "LIMIT: 5h ${p5}% ↻$(left "$r5")"
    elif (( p7 > ${CODEX_LIMIT_7D:-95} )); then echo "LIMIT: 7d ${p7}% ↻$(left "$r7")"
    elif [ -n "$reached" ] && (( now - at <= 120 )); then echo "LIMIT: ${reached} ↻$(left "$r5")"
    else echo "OK: 5h ${p5}% · 7d ${p7}%"; fi
    exit 0 ;;
  *) echo "usage: codex-limits.sh [--refresh | --check | --show]" >&2; exit 2 ;;
esac
