#!/usr/bin/env bash
# tests/dev-smoke-selftest.sh — ~5 s, temp dirs only, NO network, NO merge: the dev smoke after the merge
# (os-rebuild step 6 — merge-to-dev.sh --smoke · --smoke-record · --smoke-close, lib/dev-smoke.sh + lib/dev-smoke.ts)
# against a fixture git repo (a `[KEY]` merge commit on refs/remotes/origin/dev) and a stub curl:
#   1. stars: runtime ★ rows only (e2e / manual — never a unit ★), design-check criteria as `ui`
#   2. skips: not merged · Cloudflare Access · dev down · no deploy 15 min after the merge → `RESULT: SKIPPED (…)`, exit 0
#   3. waiting: no deploy yet inside the window → `WAITING:`; the recorded pre-merge bundle decides over Last-Modified
#   4. open: `## dev-smoke` with the script rows (deploy · assets · FE-IMPACT hosts) and a ⏳ row per ★ / design-check
#   5. record: a verbatim title replaces its row; an unknown title / no verdict word → REFUSED, nothing written
#   6. close: FAILED → fix-list round `from dev-smoke` with the criterion; ⏳ → PARTIAL; all PASS → PASS
#   7. a closed ticket (history only) writes .worktrees/.merge/<KEY>.smoke.md, never the tracked archive
#   8. merge-to-dev.sh refuses --smoke with a merge mode; design-check.sh accepts --url
# Run after touching lib/dev-smoke.*, merge-to-dev.sh's --smoke dispatch or design-check.sh's --url.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 — got «$2», want «$3»"; fi; }
has() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 — «$3» not in: $(tail -n 3 <<<"$2" | tr '\n' ' ')"; fi; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_RUNTIME_DIR="$T/run"; mkdir -p "$XDG_RUNTIME_DIR"
K=ISTL-3; WSX="$T/ws"; mkdir -p "$WSX/.claude/scripts" "$WSX/.claude/work/$K" "$WSX/.worktrees/.merge" "$T/bin"
cp -r "$S/lib" "$S/check" "$S/ship" "$WSX/.claude/scripts/"
W="$WSX/.claude/work/$K"

# ── the fixture repo: main → a feature adding an asset → `--no-ff` merge into dev ─────────────────────────
R="$T/fe"; git init -q "$R"; git -C "$R" config user.email t@t; git -C "$R" config user.name t
mkdir -p "$R/src/environments" "$R/src/assets/icons"
printf "export const environment = {\n  domain: 'https://dev.example.test',\n};\n" >"$R/src/environments/environment.dev.ts"
git -C "$R" add -A; git -C "$R" commit -qm init; git -C "$R" branch -q dev
git -C "$R" checkout -q -b feature/$K; echo '<svg/>' >"$R/src/assets/icons/new.svg"; git -C "$R" add -A; git -C "$R" commit -qm feat
git -C "$R" checkout -q dev
GIT_COMMITTER_DATE="@$(( $(date +%s) - 3600 ))" git -C "$R" merge -q --no-ff -m "Merge branch 'feature/$K' into dev  [$K]" feature/$K
git -C "$R" update-ref refs/remotes/origin/dev dev
MSHA="$(git -C "$R" rev-parse dev)"; MCT="$(git -C "$R" log -1 --format=%ct dev)"

# ── the stub curl: index / headers / status code, driven by files in $T/stub ───────────────────────────────
mkdir -p "$T/stub"
cat >"$T/bin/curl" <<'EOF'
#!/usr/bin/env bash
D="$STUB_DIR"; a="$*"; url="${@: -1}"
code="$(cat "$D/code" 2>/dev/null || echo 200)"; main="$(cat "$D/main" 2>/dev/null || echo main-AAA.js)"
if [[ "$a" == *"%{http_code} %{redirect_url}"* ]]; then
  [ "$code" = 000 ] && exit 7
  [[ "$code" == 3?? ]] && { printf '\n302 https://x.cloudflareaccess.com/login'; exit 0; }
  printf '<html><script src="polyfills-P.js"></script><script src="%s"></script></html>\n%s ' "$main" "$code"; exit 0
fi
if [[ "$a" == *"-sI"* && "$a" == *"%{http_code}"* ]]; then
  if grep -qxF "$url" "$D/down" 2>/dev/null; then printf 000; else printf '%s' "$(cat "$D/asset" 2>/dev/null || echo 200)"; fi; exit 0
fi
if [[ "$a" == *"-sI"* ]]; then printf 'HTTP/2 200\r\nlast-modified: %s\r\n\r\n' "$(cat "$D/lm")"; exit 0; fi
exit 0
EOF
chmod +x "$T/bin/curl"
export STUB_DIR="$T/stub" PATH="$T/bin:$PATH"
lm() { date -u -R -d "@$1" >"$T/stub/lm"; }

cat >"$W/scenarios.md" <<'EOF'
# Scenarios

## Spec map

| Requirement · Scenario | AC | Route | Target | Assert via | Files |
|-------------------------|----|-------|--------|------------|-------|
| Cart · Total shows | AC1 | ★ unit | `src/a.spec.ts` | total | `src/a.ts` |
| Cart · Popup opens | AC1 | ★ verify·manual | `/cart` | opens | `src/a.ts` |
| Pay · Button works | AC2 | ★ verify·e2e | `UI-1` | paid | `src/b.ts` |
| Pay · Side note | AC2 | verify·manual | `/pay` | note | `src/b.ts` |
| Pay · Design | AC2 | check | `design-check.sh ISTL-3` | RESULT: PASS | `src/b.scss` |
EOF
printf '# FE-IMPACT\n- calls https://api.example.test/v2 and https://cdn.example.test/x\n- https://ispeedtolead.atlassian.net/browse/ISTL-3\n' >"$W/$K-FE-IMPACT.md"

# smoke <mode> — the lib as merge-to-dev.sh sources it, in a subshell (it exits)
smoke() {
  ( REPO="$R" DEV=dev ARG="$K" ROOT="$WSX" MERGE_ROOT="$WSX/.worktrees/.merge" SDIR="$WSX/.claude/scripts/ship"
    die() { echo "ERROR: $*"; exit 2; }
    . "$WSX/.claude/scripts/lib/ws.sh"; . "$WSX/.claude/scripts/lib/dev-smoke.sh"
    "smoke_$1" ) 2>&1
}
export SMOKE_NO_FETCH=1 SMOKE_WAIT=0

# 1 ── stars
o="$(NODE_NO_WARNINGS=1 node "$WSX/.claude/scripts/lib/dev-smoke.ts" stars "$W/scenarios.md")"
check "stars: runtime ★ only + ui" "$o" "$(printf 'star\t1\tmanual\tCart · Popup opens\nstar\t2\te2e\tPay · Button works\nui\t2')"

# 2 ── skips
o="$(K=ISTL-9 ; ( REPO="$R" DEV=dev ARG=ISTL-9 ROOT="$WSX" MERGE_ROOT="$WSX/.worktrees/.merge" SDIR="$WSX/.claude/scripts/ship"; mkdir -p "$WSX/.claude/work/ISTL-9"; cp "$W/scenarios.md" "$WSX/.claude/work/ISTL-9/"
  die() { echo "ERROR: $*"; exit 2; }; . "$WSX/.claude/scripts/lib/ws.sh"; . "$WSX/.claude/scripts/lib/dev-smoke.sh"; smoke_open ) 2>&1)"
check "not merged → SKIPPED" "$(tail -n 1 <<<"$o")" "RESULT: SKIPPED (not merged into dev (no merge commit [ISTL-9] on origin/dev))"
rm -rf "$WSX/.claude/work/ISTL-9"
echo 302 >"$T/stub/code"; o="$(smoke open)"
check "Cloudflare Access → SKIPPED env" "$(tail -n 1 <<<"$o")" "RESULT: SKIPPED (env: Cloudflare Access login — WARP off? (warp-cli connect))"
echo 000 >"$T/stub/code"; o="$(smoke open)"
check "dev down → SKIPPED env" "$(tail -n 1 <<<"$o")" "RESULT: SKIPPED (env: https://dev.example.test answers 000)"
echo 200 >"$T/stub/code"
lm $((MCT - 600)); o="$(smoke open)"
has "old bundle, 15 min gone → SKIPPED deploy pending" "$(tail -n 1 <<<"$o")" "RESULT: SKIPPED (deploy pending"
has "a skip leaves a section with its verdict" "$(cat "$W/verify.md")" "### Verdict: SKIPPED (deploy pending"
rm -f "$W/verify.md"

# 3 ── waiting inside the window; the recorded pre-merge bundle decides
o="$(SMOKE_DEPLOY_LIMIT=7200 smoke open)"
has "inside the window → WAITING" "$(tail -n 1 <<<"$o")" "WAITING: deploy pending — dev still serves main-AAA.js"
lm $((MCT + 60)); echo "main-AAA.js $MSHA" >"$WSX/.worktrees/.merge/$K.devmain"
o="$(SMOKE_DEPLOY_LIMIT=7200 smoke open)"
has "same bundle as before our push → WAITING despite Last-Modified" "$(tail -n 1 <<<"$o")" "WAITING:"
echo main-BBB.js >"$T/stub/main"; echo 404 >"$T/stub/asset"; echo "https://cdn.example.test/" >"$T/stub/down"
o="$(smoke open)"
has "another bundle → deployed" "$o" "deployed: main-BBB.js"

# 4 ── open
check "open → READY" "$(tail -n 1 <<<"$o")" "READY: dev-smoke open — spawn ONE verify agent (mode dev-smoke) with the SMOKE line, then merge-to-dev.sh $K --smoke-close"
has "SMOKE line" "$o" "SMOKE: url https://dev.example.test · session $K-smoke · ★ 2 · design-check: 2 · limit 600 s"
V="$(cat "$W/verify.md")"
has "section head" "$V" "## dev-smoke · "
has "deploy row" "$V" "- [x] [extra] deploy — PASS: https://dev.example.test/main-BBB.js"
has "new asset 404 → FAILED" "$V" "- [x] [extra] assets — FAILED: 1 of 1 new asset(s) not served: https://dev.example.test/assets/icons/new.svg → 404"
has "a silent host → FAILED, Jira link ignored" "$V" "- [x] [extra] hosts (FE-IMPACT) — FAILED: no answer from https://cdn.example.test"
has "★ row" "$V" "- [ ] ★ AC2 · Pay · Button works — ⏳"
has "design-check row" "$V" "- [ ] design-check AC2 — ⏳"
check "no unit ★ row" "$(grep -c 'Total shows' <<<"$V")" "0"

# 5 ── record
o="$(printf -- '- [x] ★ AC9 · nope — PASS: x\n' | smoke record)"
has "unknown title → REFUSED" "$o" "REFUSED: not an open row"
o="$(printf -- '- [x] ★ AC2 · Pay · Button works — looks fine\n' | smoke record)"
has "no verdict word → REFUSED" "$o" "REFUSED: no verdict word"
check "refused writes nothing" "$(cat "$W/verify.md")" "$V"
o="$(printf -- '- [x] ★ AC2 · Pay · Button works — PASS: paid on dev\n  shot: screens/smoke/row1.png — кнопка\n- [x] ★ AC1 · Cart · Popup opens — FAILED: popup empty\n  repro: open /cart\n' | smoke record)"
check "record → RECORDED" "$(tail -n 1 <<<"$o")" "RECORDED: 2 dev-smoke row(s)"
has "row replaced with its sub-line" "$(cat "$W/verify.md")" "  shot: screens/smoke/row1.png — кнопка"

# 6 ── close
o="$(smoke close)"
check "FAILED + ⏳ → FAILED" "$(tail -n 1 <<<"$o")" "RESULT: FAILED"
has "verdict line" "$(cat "$W/verify.md")" "### Verdict: FAILED · "
F="$(cat "$W/fix-list.md")"
has "fix-list round from dev-smoke" "$F" "## round 1 — from dev-smoke · "
has "item with its criterion" "$F" "- AC1 · 🔴 FAILED «★ AC1 · Cart · Popup opens» — popup empty"
has "an [extra] FAILED row is own" "$F" "- own · 🔴 FAILED «[extra] assets»"
# a fresh section, everything green → PASS; one ⏳ → PARTIAL
rm -f "$T/stub/down"; echo 200 >"$T/stub/asset"; o="$(smoke open)"
printf -- '- [x] ★ AC2 · Pay · Button works — PASS: ok\n- [x] ★ AC1 · Cart · Popup opens — PASS: ok\n' | smoke record >/dev/null
check "one ⏳ left → PARTIAL" "$(smoke close | tail -n 1)" "RESULT: PARTIAL"
printf -- '- [x] design-check AC2 — SKIPPED (no work/ISTL-3/design.md)\n' | smoke record >/dev/null
check "all judged → PASS" "$(smoke close | tail -n 1)" "RESULT: PASS"
check "the earlier FAILED section untouched" "$(grep -c '^### Verdict: FAILED' "$W/verify.md")" "1"

# 7 ── a closed ticket: history only
mkdir -p "$WSX/.claude/history/$K/r1" "$WSX/.claude/history/$K/r2"; mv "$W/scenarios.md" "$WSX/.claude/history/$K/r2/"; rm -rf "$W"
o="$(smoke open)"
has "closed ticket → READY" "$(tail -n 1 <<<"$o")" "READY: dev-smoke open — "
[ -f "$WSX/.worktrees/.merge/$K.smoke.md" ] && ok "closed ticket → .worktrees/.merge/$K.smoke.md" || bad "no smoke.md for a closed ticket"
check "the archive untouched" "$(ls "$WSX/.claude/history/$K/r2")" "scenarios.md"
o="$(printf -- '- [x] ★ AC1 · Cart · Popup opens — FAILED: x\n' | smoke record >/dev/null; smoke close)"
has "closed ticket FAILED → no fix-list, said so" "$o" "no live work/$K for a fix-list round"
[ ! -e "$W" ] && ok "no work dir created" || bad "a work dir was created for a closed ticket"

# 8 ── the entry points
o="$(bash "$S/ship/merge-to-dev.sh" $K --smoke --push 2>&1)"; rc=$?
check "--smoke with --push → exit 2" "$rc" "2"
has "--smoke with --push → said why" "$o" "--smoke* reads dev after a merge"
mkdir -p "$W"; printf '## 1:2 · X · desktop\nroute: /x\n' >"$W/design.md"
o="$(bash "$WSX/.claude/scripts/check/design-check.sh" $K --url https://dev.example.test --measure /dev/null 2>&1 | tail -n 1)"
has "design-check --url parses" "$o" "RESULT: SKIPPED (no ### Checklist rows"

echo "dev-smoke-selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
