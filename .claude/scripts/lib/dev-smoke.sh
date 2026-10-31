# lib/dev-smoke.sh — sourced by ship/merge-to-dev.sh: `--smoke` · `--smoke-record` · `--smoke-close` (os-rebuild step 6).
#
# WHY: the merged tree is verified before the push, but QA opens the DEPLOYED dev build. After a merge the smoke
# waits for dev to serve a build made after the merge commit, checks what a script can (the build's main bundle,
# the assets the merge added, the hosts FE-IMPACT names) and opens a `## dev-smoke` section whose ★ rows ONE verify
# agent (mode dev-smoke, agents/verify.md) drives on dev; `--smoke-close` counts it, and a FAILED row becomes a
# fix-list round `from dev-smoke` before the ticket goes to QA. Dev is shared and unstable: environment trouble
# (no WARP, dev down, no deploy within 15 min of the merge) is 🟤 SKIPPED, never FAILED. It never merges anything.
#
# "Deployed": dev's index names a `main-*.js`; the build carries no commit id, so the bundle counts as the
#   branch's when its name differs from the one recorded at our push (.worktrees/.merge/<KEY>.devmain — the same
#   merge sha) or, without that record (an older merge), its Last-Modified is not older than the merge commit.
# Where: the section goes to work/<KEY>/verify.md; a closed ticket (no work dir) reads its newest history round's
#   scenarios.md and writes .worktrees/.merge/<KEY>.smoke.md — the tracked archive is never edited.
# Needs from the caller: REPO DEV ARG ROOT MERGE_ROOT SDIR; env: ISTL_DEV_WEB (else `domain:` of the FE's
#   environment.dev.ts) · SMOKE_DEPLOY_LIMIT (900 s after the merge) · SMOKE_WAIT (≤ 540 s per call) ·
#   SMOKE_NO_FETCH=1 (selftest) · SMOKE_WORK (selftest: the work dir).
# Last line: READY: … · WAITING: … (call --smoke again) · RECORDED: … · RESULT: PASS|FAILED|PARTIAL|SKIPPED (…) · REFUSED: · ERROR:

smoke_ts() { NODE_NO_WARNINGS=1 node "$SDIR/../lib/dev-smoke.ts" "$@"; }

# the work dir that holds scenarios.md, and the file the section goes to
smoke_paths() {
  local k="$1" h
  SM_WORK="${SMOKE_WORK:-$ROOT/.claude/work/$k}"
  if [ -f "$SM_WORK/scenarios.md" ]; then SM_OUT="$SM_WORK/verify.md"; SM_LIVE=1; return 0; fi
  h="$(ls -d "$ROOT/.claude/history/$k"/r[0-9]* 2>/dev/null | sort -V | tail -n 1)"
  [ -n "$h" ] && [ -f "$h/scenarios.md" ] || return 1
  SM_WORK="$h"; SM_OUT="$MERGE_ROOT/$k.smoke.md"; SM_LIVE=0
}

smoke_web() {
  [ -n "${ISTL_DEV_WEB:-}" ] && { printf '%s\n' "${ISTL_DEV_WEB%/}"; return 0; }
  grep -oE "domain:[[:space:]]*'[^']+'" "$REPO/src/environments/environment.dev.ts" 2>/dev/null | head -n 1 \
    | sed -E "s/^domain:[[:space:]]*'//; s/'$//; s#/+\$##"
}

# smoke_skip <why> — a section that says so (when a work dir is known), then the verdict
smoke_skip() {
  if [ -n "${SM_OUT:-}" ]; then
    mkdir -p "$(dirname "$SM_OUT")"
    printf '%s## dev-smoke · %s · %s\n### Verdict: SKIPPED (%s)\n' "$( [ -s "$SM_OUT" ] && echo $'\n')" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "${SM_WEB:-dev ?}" "$1" >>"$SM_OUT"
  fi
  echo "🟤 SKIPPED — $1"; echo "RESULT: SKIPPED ($1)"; exit 0
}

# smoke_index <web> → `<http code> <main-*.js|->` (a Cloudflare Access redirect → `access -`)
smoke_index() {
  local out code loc body
  out="$(curl -s -m 10 -w $'\n%{http_code} %{redirect_url}' "$1/" 2>/dev/null)" || out=$'\n000 '
  code="$(tail -n 1 <<<"$out" | cut -d' ' -f1)"; loc="$(tail -n 1 <<<"$out" | cut -d' ' -f2-)"; body="$(sed '$d' <<<"$out")"
  case "$code" in 3??) [[ "$loc" == *cloudflareaccess* ]] && { echo "access -"; return; } ;; esac
  echo "$code $(grep -oE 'main-[A-Za-z0-9_-]+\.js' <<<"$body" | head -n 1 | grep . || echo -)"
}

# smoke_lastmod <url> → epoch of Last-Modified, 0 when absent
smoke_lastmod() {
  local lm; lm="$(curl -sI -m 10 "$1" 2>/dev/null | tr -d '\r' | sed -nE 's/^[Ll]ast-[Mm]odified:[[:space:]]*//p' | head -n 1)"
  [ -n "$lm" ] && date -d "$lm" +%s 2>/dev/null || echo 0
}

smoke_code() { curl -sI -o /dev/null -m "${2:-10}" -w '%{http_code}' "$1" 2>/dev/null || echo 000; }

smoke_open() {
  local k="$ARG" mline msha mct web idx code main base deployed=0 lm left waited
  [[ "$k" =~ ^[A-Z][A-Z0-9]*-[0-9]+$ ]] || die "--smoke takes a ticket KEY, not a branch"
  smoke_paths "$k" || { echo "🟤 SKIPPED — no scenarios.md in work/$k or history/$k"; echo "RESULT: SKIPPED (no scenarios.md)"; exit 0; }
  command -v node >/dev/null && command -v curl >/dev/null || smoke_skip "env: node / curl not on PATH"
  SM_WEB="$(smoke_web)"; [ -n "$SM_WEB" ] || smoke_skip "env: no dev web host (ISTL_DEV_WEB / environment.dev.ts domain)"
  if [ "${SMOKE_NO_FETCH:-0}" != 1 ]; then git_fetch "$REPO" origin "$DEV" --quiet 2>/dev/null || smoke_skip "env: cannot fetch origin/$DEV"; fi
  mline="$(git -C "$REPO" log "origin/$DEV" --merges -F --grep="[$k]" -1 --format='%H %ct' 2>/dev/null)"
  [ -n "$mline" ] || smoke_skip "not merged into $DEV (no merge commit [$k] on origin/$DEV)"
  msha="${mline%% *}"; mct="${mline#* }"
  base="$(cat "$MERGE_ROOT/$k.devmain" 2>/dev/null)"
  echo "dev-smoke: $k · merge ${msha:0:12} ($(date -u -d "@$mct" +%Y-%m-%dT%H:%M:%SZ)) · $SM_WEB"

  # ── wait for the deploy: ≤ SMOKE_WAIT this call, ≤ SMOKE_DEPLOY_LIMIT after the merge in all ──────────────
  waited=$((SECONDS + ${SMOKE_WAIT:-540})); [ "${SMOKE_WAIT:-540}" -le 540 ] 2>/dev/null || waited=$((SECONDS + 540))
  while :; do
    idx="$(smoke_index "$SM_WEB")"; code="${idx%% *}"; main="${idx#* }"
    [ "$code" = access ] && smoke_skip "env: Cloudflare Access login — WARP off? (warp-cli connect)"
    [[ "$code" == 2?? ]] || smoke_skip "env: $SM_WEB answers $code"
    [ "$main" != - ] || smoke_skip "env: no main-*.js in $SM_WEB/ index"
    if [ -n "$base" ] && [ "${base#* }" = "$msha" ]; then
      [ "${base%% *}" != "$main" ] && deployed=1
    else
      lm="$(smoke_lastmod "$SM_WEB/$main")"; [ "$lm" -ge "$mct" ] 2>/dev/null && deployed=1
    fi
    [ "$deployed" = 1 ] && break
    left=$((mct + ${SMOKE_DEPLOY_LIMIT:-900} - $(date +%s)))
    [ "$left" -gt 0 ] || smoke_skip "deploy pending — $main on dev is older than the merge after ${SMOKE_DEPLOY_LIMIT:-900} s"
    [ "$SECONDS" -lt "$waited" ] || { echo "WAITING: deploy pending — dev still serves $main; ${left} s left: merge-to-dev.sh $k --smoke"; exit 0; }
    sleep 15
  done
  echo "   deployed: $main"

  # ── what a script proves: the bundle, the merge's new assets, the FE-IMPACT hosts ─────────────────────────
  local rows=() a url c hosts h fim bad=()
  rows+=("- [x] [extra] deploy — PASS: $SM_WEB/$main, newer than merge ${msha:0:12}")
  local assets=() ; mapfile -t assets < <(git -C "$REPO" diff --diff-filter=A --name-only "$msha^1" "$msha" -- src/assets public 2>/dev/null | head -n 20)
  if [ "${#assets[@]}" -eq 0 ]; then rows+=("- [x] [extra] assets — PASS: the merge adds no asset")
  else
    for a in "${assets[@]}"; do
      case "$a" in src/assets/*) url="$SM_WEB/assets/${a#src/assets/}" ;; public/*) url="$SM_WEB/${a#public/}" ;; *) continue ;; esac
      c="$(smoke_code "$url")"; [[ "$c" == 2?? ]] || bad+=("$url → $c")
    done
    if [ "${#bad[@]}" -eq 0 ]; then rows+=("- [x] [extra] assets — PASS: curl -sI 2xx on ${#assets[@]} new asset(s)")
    else rows+=("- [x] [extra] assets — FAILED: ${#bad[@]} of ${#assets[@]} new asset(s) not served: ${bad[*]}"); fi
  fi
  fim="$(ls "$SM_WORK/$k-FE-IMPACT.md" "$SM_WORK"/*FE-IMPACT*.md 2>/dev/null | head -n 1)"
  if [ -n "$fim" ]; then
    mapfile -t hosts < <(grep -oE 'https?://[A-Za-z0-9.-]+\.[A-Za-z]{2,}' "$fim" | sed -E 's#^http://#https://#' \
      | grep -vE 'atlassian\.net|github\.com|figma\.com|slack\.com|claude\.ai|localhost' | sort -u | head -n 10)
    bad=()
    for h in "${hosts[@]}"; do c="$(smoke_code "$h/" 6)"; [ "$c" != 000 ] || bad+=("$h"); done
    if [ "${#hosts[@]}" -eq 0 ]; then rows+=("- [x] [extra] hosts (FE-IMPACT) — PASS: FE-IMPACT names no host")
    elif [ "${#bad[@]}" -eq 0 ]; then rows+=("- [x] [extra] hosts (FE-IMPACT) — PASS: ${#hosts[@]} host(s) answer: ${hosts[*]}")
    else rows+=("- [x] [extra] hosts (FE-IMPACT) — FAILED: no answer from ${bad[*]}"); fi
  fi

  # ── the agent's rows: the runtime ★ of each criterion, design-check on the UI criteria ────────────────────
  local t ac route name nstar=0 ui=()
  while IFS=$'\t' read -r t ac route name; do
    case "$t" in
      star) rows+=("- [ ] ★ AC$ac · $name — ⏳" "  route: $route"); nstar=$((nstar + 1)) ;;
      ui) ui+=("$ac"); rows+=("- [ ] design-check AC$ac — ⏳") ;;
    esac
  done < <(smoke_ts stars "$SM_WORK/scenarios.md")
  mkdir -p "$(dirname "$SM_OUT")"
  { exec 7>"$(lock_path "verify-ledger-$k")"; flock -w 60 7; } || die "verify.md of $k is locked by another writer"
  { [ -s "$SM_OUT" ] && echo; echo "## dev-smoke · $(date -u +%Y-%m-%dT%H:%M:%SZ) · $SM_WEB · $main · merge ${msha:0:12}"; printf '%s\n' "${rows[@]}"; } >>"$SM_OUT"
  exec 7>&-
  echo "   section: $SM_OUT"
  if [ "$nstar" -eq 0 ] && [ "${#ui[@]}" -eq 0 ]; then
    echo "   no runtime ★ row and no design-check criterion — closed on the script's rows"
    smoke_close; return
  fi
  echo "SMOKE: url $SM_WEB · session $k-smoke · ★ $nstar · design-check: ${ui[*]:-—} · limit 600 s · file $SM_OUT"
  echo "READY: dev-smoke open — spawn ONE verify agent (mode dev-smoke) with the SMOKE line, then merge-to-dev.sh $k --smoke-close"
}

smoke_record() {
  smoke_paths "$ARG" || die "no scenarios.md for $ARG"
  [ -f "$SM_OUT" ] || die "no dev-smoke section — run --smoke first"
  { exec 7>"$(lock_path "verify-ledger-$ARG")"; flock -w 60 7; } || die "verify.md of $ARG is locked"
  smoke_ts record "$SM_OUT"; local rc=$?; exec 7>&-; exit "$rc"
}

smoke_close() {
  smoke_paths "$ARG" || die "no scenarios.md for $ARG"
  [ -f "$SM_OUT" ] || die "no dev-smoke section — run --smoke first"
  local out verdict n=0 tag ac title note
  { exec 7>"$(lock_path "verify-ledger-$ARG")"; flock -w 60 7; } || die "verify.md of $ARG is locked"
  out="$(smoke_ts close "$SM_OUT")" || { echo "$out"; exit 2; }
  exec 7>&-
  verdict="$(tail -n 1 <<<"$out")"
  if [ "$verdict" = "RESULT: FAILED" ]; then
    if [ "$SM_LIVE" = 1 ]; then
      bash "$SDIR/../check/fix-list.sh" "$ARG" round --from dev-smoke >/dev/null || die "could not open the fix-list round"
      while IFS=$'\t' read -r tag ac title note; do
        [ "$tag" = FAILED ] || continue
        bash "$SDIR/../check/fix-list.sh" "$ARG" add "- $ac · 🔴 FAILED «$title» — $note" >/dev/null && n=$((n + 1))
      done <<<"$out"
      echo "   🔴 fix-list.md: round from dev-smoke · $n item(s) — say so in the selector before the ticket goes to QA"
    else
      echo "   🔴 FAILED on dev — no live work/$ARG for a fix-list round; say so in the selector:"; grep '^FAILED' <<<"$out" | sed 's/^/     /'
    fi
  fi
  echo "   section: $SM_OUT"
  echo "$verdict"
}
