#!/usr/bin/env bash
# tests/perf-compare-selftest.sh — < 1 s, temp dir only: perf/compare.mjs judges synthetic before/after runs the way
# perf/verdict.mjs says. Run after touching compare.mjs or verdict.mjs.
#   bundle (exact): smaller KEEP · equal NEUTRAL · bigger WORSE · a file count gets no verdict
#   lab (band):     0 → 8 ms inside the runs' 0–50 range NEUTRAL · −25 % KEEP · +10 % NEUTRAL (the edge) · +20 % WORSE · +22 % with a 33 % run spread NEUTRAL ±33%
#   net:            one more console error WORSE · a row that landed on another page has no verdict
#   the tally line under the title counts exactly those
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; P="$(cd "$HERE/../perf" && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/before" "$T/after"

for l in before after; do echo "{\"key\":\"TEST-1\",\"head\":\"abc\",\"at\":\"$l\"}" > "$T/$l/meta.json"; done
echo '{"initialRawKB":1000,"initialGzipKB":300,"lazyRawKB":5000,"lazyFiles":10,"cssRawKB":50}' > "$T/before/bundle.json"
echo '{"initialRawKB":990,"initialGzipKB":300,"lazyRawKB":5002,"lazyFiles":12,"cssRawKB":50}'  > "$T/after/bundle.json"
run() { printf '{"fcpMs":%s,"lcpMs":%s,"tbtMs":%s,"thirdPartyJsKB":100,"thirdPartyKB":120}' "$1" "$2" "$3"; }
med() { printf '{"fcpMs":%s,"lcpMs":%s,"tbtMs":%s,"thirdPartyJsKB":100,"thirdPartyKB":120}' "$1" "$2" "$3"; }
cat > "$T/before/vitals.json" <<EOF
[{"role":"guest","path":"/a","finalPath":"/a","median":$(med 3000 4000 4000),"runs":[$(run 3000 4000 4000),$(run 3000 4000 4000),$(run 3000 4000 4000)]},
 {"role":"guest","path":"/b","finalPath":"/b","median":$(med 1000 3600 1000),"runs":[$(run 1000 3000 1000),$(run 1000 3600 1000),$(run 1000 4200 1000)]},
 {"role":"admin","path":"/c","finalPath":"/c","median":$(med 1000 1000 1000),"runs":[$(run 1000 1000 1000)]},
 {"role":"guest","path":"/d","finalPath":"/d","median":$(med 1000 1000 0),"runs":[$(run 1000 1000 0),$(run 1000 1000 0),$(run 1000 1000 40)]}]
EOF
cat > "$T/after/vitals.json" <<EOF
[{"role":"guest","path":"/a","finalPath":"/a","median":$(med 3600 3000 4400),"runs":[$(run 3600 3000 4400),$(run 3600 3000 4400),$(run 3600 3000 4400)]},
 {"role":"guest","path":"/b","finalPath":"/b","median":$(med 1000 4400 1000),"runs":[$(run 1000 4400 1000),$(run 1000 4400 1000),$(run 1000 4400 1000)]},
 {"role":"admin","path":"/c","finalPath":"/auth/login","loginLost":true,"median":$(med 500 500 500),"runs":[$(run 500 500 500)]},
 {"role":"guest","path":"/d","finalPath":"/d","median":$(med 1000 1000 8),"runs":[$(run 1000 1000 0),$(run 1000 1000 8),$(run 1000 1000 50)]}]
EOF
echo '[{"role":"guest","path":"/a","finalPath":"/a","total":{"req":10,"kb":200},"hosts":{"x.com":{"req":10,"kb":200}},"errors":["e1"]}]' > "$T/before/net.json"
echo '[{"role":"guest","path":"/a","finalPath":"/a","total":{"req":10,"kb":205},"hosts":{"x.com":{"req":10,"kb":205}},"errors":["e1","e2"]}]' > "$T/after/net.json"

out="$(node "$P/compare.mjs" "$T")"
has()  { if grep -qF -- "$2" <<<"$out"; then ok "$1"; else bad "$1 — no «$2» in:"$'\n'"$out"; fi; }
hasnt(){ if grep -qF -- "$2" <<<"$out"; then bad "$1 — «$2» should not be there"; else ok "$1"; fi; }

has   "bundle smaller → KEEP"            '| initial KB | 1000 | 990 | -10 (-1%) | KEEP |'
has   "bundle equal → NEUTRAL"           '| initial gzip KB | 300 | 300 | 0 (0%) | NEUTRAL |'
has   "bundle bigger by 2 KB → WORSE"    '| lazy KB | 5000 | 5002 | +2 (0%) | WORSE |'
has   "a file count has no verdict"      '| lazy файлів | 10 | 12 | +2 (+20%) | — |'
has   "lab −25 % → KEEP"                 '4000 → 3000 (-1000 (-25%)) KEEP'
has   "lab +10 % → NEUTRAL (the edge)"   '4000 → 4400 (+400 (+10%)) NEUTRAL'
has   "lab +20 % → WORSE"                '3000 → 3600 (+600 (+20%)) WORSE'
has   "0 → 8 ms inside the runs' range → NEUTRAL" '0 → 8 (+8) NEUTRAL'
has   "a 33 % run spread widens the band" '3600 → 4400 (+800 (+22%)) NEUTRAL ±33%'
has   "one more console error → WORSE"   '1 → 2 WORSE'
has   "3p KB +2.5 % → NEUTRAL"           '200 → 205 (+5 (+3%)) NEUTRAL'
has   "another page → invalid, no verdict" '🔴 різні сторінки'
has   "sources on the sections"          '## Бандл · bundle · prod build'
has   "lab source + run count"           '## Mobile (медіана) · lab · dev serve, 3 → 3 прогонів'
# judged: bundle 4 · vitals 3 routes × 5 · net 3 (req, KB, errors) = 22 → KEEP 2 (initial, /a LCP) · WORSE 3 (lazy, /a FCP, errors)
has   "the tally under the title"        '**Вердикт:** KEEP 2 · NEUTRAL 17 · WORSE 3'
has   "the WORSE list names them"        '- WORSE: lazy KB +2 (0%) · guest /a fcpMs +600 (+20%) · guest /a console errors 1 → 2'
hasnt "the invalid row is not counted"   'admin /c fcpMs'

echo
echo "perf-compare selftest: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
