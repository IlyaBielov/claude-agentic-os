#!/usr/bin/env bash
# design-check.sh — the design checklist (work/<KEY>/design.md `### Checklist`, rules/flow-figma.md § Design checklist)
# measured on the ticket's running serve, row by row (os-rebuild step 4.6, EPOCHS=1).
#
# WHY: in the week 24–31.10 a large share of fix-list items were UI pixels — a height, a gap, a colour that a
# person found at Review after a full 30–45 min round. The checklist already says, per element × breakpoint ×
# state × property, what the frame expects; a script reads it in seconds while the implementer of a UI block is
# still in context, and the critic reads its output as evidence. The `★ check` row «design-check PASS» the planner
# hangs under each UI criterion closes on this output in verify.
#
# Usage:
#   design-check.sh <KEY> [--node <id>] [--route </path>] [--bp <w>]… [--measure <measured.json>] [--tree <dir>] [--url <origin>]
#       each row: `елемент · брейкпоінт · стан · очікувано · є · PASS|FAIL|SKIPPED`; last line
#       `RESULT: PASS` · `RESULT: FAIL (n)` · `RESULT: SKIPPED (<why>)` (no checklist, no serve, no playwright-cli).
#       Browser: `playwright-cli -s=<KEY>-design` from the workspace root — logged in like a fix-round repro
#       (open /auth/login headless → state-load the newest .claude/browser/.state/localhost-<port>/*.json → goto the route;
#       the session is closed on exit, session-scoped, never close-all; a «not open» / `### Error` answer is an error),
#       `resize <bp> 900` per breakpoint, hover / focus per state row, `eval` getBoundingClientRect + getComputedStyle.
#       The route: --route, else the node section's `route:` line in design.md, else `/`.
#       --measure: a measured JSON ([{i, found, value}]) instead of the browser — the selftest's fixture.
#       --tree: the tree whose tokens resolve colours (default .worktrees/<KEY>).
#       --url: measure a deployed build instead of the ticket's serve (the dev smoke after the merge, os-rebuild 6):
#       the login from .claude/browser/.state/<host>/*.json; no serve needed; an unreachable origin → SKIPPED.
#   design-check.sh <KEY> --sheet [--shots <dir>] [same options]
#       the contact sheet (4.7): one screenshot per breakpoint × state (default · hover · focus — the checklist's)
#       → work/<KEY>/screens/sheet.png, a labelled grid; rings notify.sh `ask` and leaves screens/sheet.pending.
#       --shots: compose from existing `<bp>-<state>.png` files (no browser). Last line `SHEET: <png>` · `RESULT: SKIPPED (…)`.
#   design-check.sh <KEY> --sheet-answer "<text>"    the person's answer to the sheet question (the main loop) → sheet.answer
#   design-check.sh <KEY> --sheet-wait <s>            wait ≤ s (≤ 540) for that answer — `ANSWER: <text>` · `WAITING: no answer yet`
#       (implement-flow's 15-min timer: two waits, then the round goes on and the sheet stays in the review report)
# Comparison rules: lib/design-check.ts's header (±1px, colours through design-tokens.sh map, text exact).
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$HERE/../lib/ws.sh"
KEY=${1:-}
[[ "$KEY" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ ]] || { sed -n '12,30p' "$0" >&2; echo "ERROR: usage: design-check.sh <KEY> […]"; exit 2; }
shift
WS="$(ws_root)"; WORK="$WS/.claude/work/$KEY"; TREE="$WS/.worktrees/$KEY"; SCR="$WORK/screens"
NODE="" ROUTE="" URL="" BPS=() MEASURE="" SHEET=0 SHOTS="" ANSWER="" WAIT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --node) NODE=${2:-}; shift 2 ;;      --route) ROUTE=${2:-}; shift 2 ;;
    --bp) BPS+=("${2:-}"); shift 2 ;;    --measure) MEASURE=${2:-}; shift 2 ;;
    --tree) TREE=${2:-}; shift 2 ;;      --sheet) SHEET=1; shift ;;
    --shots) SHOTS=${2:-}; shift 2 ;;    --sheet-answer) ANSWER=${2-}; shift 2 ;;
    --sheet-wait) WAIT=${2:-}; shift 2 ;;
    --url) URL=${2:-}; URL=${URL%/}; shift 2 ;;
    *) echo "ERROR: unknown argument: $1"; exit 2 ;;
  esac
done
DC="node $HERE/../lib/design-check.ts"
skip() { echo "🟤 SKIPPED — $1"; echo "RESULT: SKIPPED ($1)"; exit 0; }

# ── the sheet's answer channel ───────────────────────────────────────────────────────────────────────
if [ -n "$ANSWER" ]; then mkdir -p "$SCR"; printf '%s\n' "$ANSWER" >"$SCR/sheet.answer"; rm -f "$SCR/sheet.pending"; echo "READY: answer recorded"; exit 0; fi
if [ -n "$WAIT" ]; then
  [ "$WAIT" -le 540 ] 2>/dev/null || WAIT=540
  end=$((SECONDS + WAIT))
  while [ "$SECONDS" -lt "$end" ]; do [ -s "$SCR/sheet.answer" ] && { echo "ANSWER: $(head -1 "$SCR/sheet.answer")"; exit 0; }; sleep 5; done
  echo "WAITING: no answer yet"; exit 0
fi

# ── the rows ─────────────────────────────────────────────────────────────────────────────────────────
[ -f "$WORK/design.md" ] || skip "no work/$KEY/design.md"
command -v node >/dev/null || skip "node not on PATH"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
$DC rows "$WORK/design.md" ${NODE:+"$NODE"} >"$TMP/rows.json" || { echo "ERROR: could not parse the checklist"; exit 1; }
if [ ${#BPS[@]} -gt 0 ]; then jq --argjson b "$(printf '%s\n' "${BPS[@]}" | jq -s 'map(tonumber)')" '[.[] | select(.bp as $x | $b | index($x))]' "$TMP/rows.json" >"$TMP/r" && mv "$TMP/r" "$TMP/rows.json"; fi
[ "$(jq length "$TMP/rows.json")" -gt 0 ] || skip "no ### Checklist rows in design.md${NODE:+ for node $NODE} (PLAN_BUDGET writes them, /dev-figma step 6)"
[ -n "$ROUTE" ] || ROUTE="$(jq -r '[.[].route | select(. != "")][0] // "/"' "$TMP/rows.json")"

# ── colours: the tree's tokens (design-tokens.sh map) as name\thex ──────────────────────────────────
if [ -d "$TREE" ]; then
  bash "$HERE/../plan/design-tokens.sh" map "$TREE" 2>/dev/null | sed -nE 's/^\| `(--[^`]+)` \| `(#[0-9a-fA-F]+)` \|.*/\1\t\2/p' >"$TMP/tokens.tsv"
else : >"$TMP/tokens.tsv"; fi

# ── the browser ──────────────────────────────────────────────────────────────────────────────────────
PW() { ( cd "$WS" && timeout 60 playwright-cli -s="$KEY-design" "$@" ) 2>&1; }
# PWOK <cmd>… → PW, but a non-zero rc or an error answer («is not open», `### Error`) fails it — playwright-cli
# answers a command to a session that was never opened with a hint, and that must not read as a page that loaded
PWOK() { local o rc; o="$(PW "$@")"; rc=$?; printf '%s\n' "$o"
  [ "$rc" -eq 0 ] && ! grep -qE "is not open|^### Error|^Error:" <<<"$o"; }
PW_OPEN=0
pw_close() { [ "$PW_OPEN" = 1 ] && ( cd "$WS" && timeout 15 playwright-cli -s="$KEY-design" close >/dev/null 2>&1 ); PW_OPEN=0; }
browser_up() {
  command -v playwright-cli >/dev/null || skip "playwright-cli not on PATH"
  local port stdir
  if [ -n "$URL" ]; then
    [[ "$URL" =~ ^https?://[A-Za-z0-9.-]+(:[0-9]+)?$ ]] || { echo "ERROR: --url takes an origin (https://host)"; exit 2; }
    [ "$(curl -s -o /dev/null -m 8 -w '%{http_code}' "$URL/" 2>/dev/null)" != 000 ] || skip "env: $URL does not answer"
    SERVE="$URL"; stdir="$WS/.claude/browser/.state/$(sed -E 's#^https?://##; s#:#-#' <<<"$URL")"
  else
    port="$(port_of "$KEY")"
    [ -n "$port" ] && port_listening "$port" || skip "no serve for $KEY (worktree-serve.sh $KEY first)"
    SERVE="http://localhost:$port"; stdir="$WS/.claude/browser/.state/localhost-$port"
  fi
  # a session left by an earlier killed run would keep its old page and viewport: close it, open fresh (headless —
  # playwright-cli's default; the same `open` the verify drivers use), and close it on every exit
  ( cd "$WS" && timeout 15 playwright-cli -s="$KEY-design" close >/dev/null 2>&1 )
  trap 'pw_close; rm -rf "$TMP"' EXIT
  local out; out="$(PWOK open "$SERVE/auth/login")" || { echo "$out" | tail -5 >&2; echo "ERROR: playwright-cli could not open the browser session $KEY-design"; exit 1; }
  PW_OPEN=1
  local st; st="$(ls -t "$stdir/"*.json 2>/dev/null | head -1)"
  if [ -n "$st" ]; then PWOK state-load "$st" >/dev/null || { echo "ERROR: playwright-cli state-load $st failed"; exit 1; }; fi
  PWOK goto "$SERVE$ROUTE" >/dev/null || skip "the route $SERVE$ROUTE did not open"
}
# settle <bp> — after `resize`, a breakpoint observer swaps templates a few frames later: measuring at once reads the
# old layout or «немає елемента» (seen live on ISTL-7918 at 767). Wait ≤ 4 s until every selector of the breakpoint's
# rows is in the DOM, then two frames; a selector that never shows stays a real «немає елемента».
settle() { local sels; sels="$(jq -c --argjson b "$1" '[.[] | select(.bp == $b) | .sel] | unique' "$TMP/rows.json")"
  PW eval "async () => { const s = $sels; const t0 = Date.now();
    while (Date.now() - t0 < 4000 && !s.every(x => document.querySelector(x))) await new Promise(r => setTimeout(r, 100));
    await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))); return Date.now() - t0; }" >/dev/null; }
# eval_json <fn> [<target>] → the JSON the function returned (playwright-cli --raw prints it, possibly quoted)
eval_json() { PW --raw eval "$@" | python3 -I -c '
import json,sys
t=sys.stdin.read().strip()
for c in (t, t.splitlines()[-1] if t else ""):
    try:
        v=json.loads(c); v=json.loads(v) if isinstance(v,str) else v; print(json.dumps(v)); sys.exit()
    except Exception: pass
print("[]")'; }

if [ "$SHEET" = 1 ]; then
  mkdir -p "$SCR/design"
  if [ -z "$SHOTS" ]; then
    browser_up; SHOTS="$SCR/design"
    for bp in $(jq -r '[.[].bp] | unique | .[]' "$TMP/rows.json"); do
      PW resize "$bp" 900 >/dev/null; settle "$bp"
      for state in default hover focus; do
        sel="$(jq -r --argjson b "$bp" --arg s "$state" '[.[] | select(.bp == $b and .state == $s)][0].sel // empty' "$TMP/rows.json")"
        [ "$state" = default ] || [ -n "$sel" ] || continue
        PW goto "$SERVE$ROUTE" >/dev/null; settle "$bp"
        case "$state" in hover) PW hover "$sel" >/dev/null ;; focus) PW eval "el => el.focus()" "$sel" >/dev/null ;; esac
        PW screenshot --filename="$SHOTS/$bp-$state.png" >/dev/null
      done
    done
  fi
  python3 -I - "$SHOTS" "$SCR/sheet.png" <<'PY' || { echo "ERROR: could not compose the sheet"; exit 1; }
import os, re, sys
from PIL import Image, ImageDraw
src, out = sys.argv[1], sys.argv[2]
shots = {}
for f in os.listdir(src):
    m = re.match(r"^(\d+)-(default|hover|focus)\.png$", f)
    if m: shots[(int(m.group(1)), m.group(2))] = os.path.join(src, f)
if not shots: sys.exit("no <bp>-<state>.png in " + src)
bps = sorted({b for b, _ in shots}, reverse=True); states = [s for s in ("default", "hover", "focus") if any(k[1] == s for k in shots)]
W, H, PAD, LBL = 480, 360, 12, 28
sheet = Image.new("RGB", (PAD + len(states) * (W + PAD), LBL + PAD + len(bps) * (H + LBL + PAD)), "white")
d = ImageDraw.Draw(sheet)
for c, s in enumerate(states): d.text((PAD + c * (W + PAD), 6), s, fill="black")
for r, b in enumerate(bps):
    y = LBL + PAD + r * (H + LBL + PAD)
    for c, s in enumerate(states):
        x = PAD + c * (W + PAD)
        d.text((x, y), f"{b}px · {s}", fill="black")
        p = shots.get((b, s))
        if p:
            im = Image.open(p).convert("RGB"); im.thumbnail((W, H)); sheet.paste(im, (x, y + LBL - 8))
        else:
            d.rectangle([x, y + LBL - 8, x + W, y + LBL - 8 + H], outline="#bbbbbb"); d.text((x + 8, y + LBL), "—", fill="#888888")
sheet.save(out)
PY
  rm -f "$SCR/sheet.answer"; date -Iseconds >"$SCR/sheet.pending"
  bash "$WS/.claude/scripts/env/notify.sh" ask "$KEY" "Контакт-лист готовий" "Перший UI-блок зелений — глянь sheet.png" >/dev/null 2>&1 || true
  echo "SHEET: $SCR/sheet.png"; exit 0
fi

# ── measure ──────────────────────────────────────────────────────────────────────────────────────────
if [ -z "$MEASURE" ]; then
  browser_up
  echo '[]' >"$TMP/measured.json"
  for bp in $(jq -r '[.[].bp] | unique | .[]' "$TMP/rows.json"); do
    PW resize "$bp" 900 >/dev/null; settle "$bp"
    # default rows: one eval for the breakpoint
    if [ "$(jq --argjson b "$bp" '[.[] | select(.bp == $b and .state == "default")] | length' "$TMP/rows.json")" -gt 0 ]; then
      eval_json "$($DC evalfn "$TMP/rows.json" "$bp" default)" >"$TMP/m.json"
      jq -s 'add' "$TMP/measured.json" "$TMP/m.json" >"$TMP/m2" && mv "$TMP/m2" "$TMP/measured.json"
    fi
    # hover / focus: the state is set on the row's own element, then measured (focus by script: :focus-visible
    # styles may differ from a keyboard focus — a FAIL there is checked by hand in verify)
    while IFS=$'\t' read -r i state sel; do
      [ -n "$i" ] || continue
      case "$state" in hover) PW hover "$sel" >/dev/null ;; focus) PW eval "el => el.focus()" "$sel" >/dev/null ;; esac
      eval_json "$($DC evalfn "$TMP/rows.json" "$bp" "$state" "$i")" >"$TMP/m.json"
      jq -s 'add' "$TMP/measured.json" "$TMP/m.json" >"$TMP/m2" && mv "$TMP/m2" "$TMP/measured.json"
    done < <(jq -r --argjson b "$bp" '.[] | select(.bp == $b and (.state == "hover" or .state == "focus")) | "\(.i)\t\(.state)\t\(.sel)"' "$TMP/rows.json")
  done
  MEASURE="$TMP/measured.json"
fi
$DC compare "$TMP/rows.json" "$MEASURE" "$TMP/tokens.tsv"
exit $?
