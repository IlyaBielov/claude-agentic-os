#!/usr/bin/env bash
# tests/dev-access-selftest.sh — < 1 s, no network, WARP is never touched: env/dev-access.sh over the answers of the
# probe and of `warp-cli status` replaced by DEV_ACCESS_STATE / DEV_ACCESS_WARP. Run it after touching
# env/dev-access.sh or be-lib.sh's remote_access / remote_hint.
#   1. dev open → READY
#   2. the Access login + WARP disconnected / a fresh daemon / no warp-cli → warp-off with `warp-cli connect`;
#      no TTY (warp-cli only prints the ToS line) → the tunnel interface decides
#   3. the Access login + WARP connected → access-login with `warp-cli debug access-reauth`
#   4. no answer → dev-down; the verdict is always the last line and the exit code 0
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
A() { DEV_ACCESS_HOST=https://api.example DEV_ACCESS_STATE="$1" DEV_ACCESS_WARP="${2-}" DEV_ACCESS_IFACE="${IFACE:-down}" bash "$S/env/dev-access.sh" 2>&1; }
is() { local out rc; out="$(A "$2" "${3-}")"; rc=$?
  if [ "$rc" = 0 ] && [ "$(wc -l <<<"$out")" = 1 ] && grep -qF -- "$4" <<<"$out" && { [ -z "${5-}" ] || grep -qF -- "$5" <<<"$out"; }; then ok "$1"
  else bad "$1 — rc=$rc: $out"; fi; }

is "dev open"                                   up  ""                                   "READY: dev API відкритий (https://api.example)"
is "Access login, WARP disconnected"            vpn "Status update: Disconnected. Reason: Manual Disconnection" "NEEDS-DECISION (warp-off):" '`warp-cli connect`'
is "Access login, a fresh daemon (ToS)"         vpn "Please accept the WARP Terms of Service by running this command in a TTY or by passing the --accept-tos flag." "NEEDS-DECISION (warp-off):" '`warp-cli --accept-tos connect`'
is "Access login, WARP still connecting"        vpn "Status update: Connecting"          "NEEDS-DECISION (warp-off):"
is "Access login, no warp-cli answer"           vpn ""                                   "NEEDS-DECISION (warp-off):"
is "Access login, WARP connected → the session" vpn "Status update: Connected"           "NEEDS-DECISION (access-login):" '`warp-cli debug access-reauth`'
is "…and it names the browser login"            vpn "Status update: Connected"           "вхід Google у браузері"
# an agent's shell has no TTY: warp-cli only asks to accept the ToS even while connected → the tunnel interface decides
IFACE=up is "no TTY (ToS text), the tunnel is up → the session" vpn "Please accept the WARP Terms of Service by running this command in a TTY or by passing the --accept-tos flag." "NEEDS-DECISION (access-login):" '`warp-cli debug access-reauth`'
IFACE=up is "the tunnel is up but warp-cli says Disconnected → its word wins" vpn "Status update: Disconnected" "NEEDS-DECISION (warp-off):"
is "no answer at all"                           down ""                                  "NEEDS-DECISION (dev-down):" "не WARP"
# the status line's word for the same state goes through the same function
out="$(DEV_ACCESS_STATE=vpn DEV_ACCESS_IFACE=down DEV_ACCESS_WARP="Status update: Connected" bash -c ". '$S/env/be-lib.sh' && remote_access")"
[ "$out" = access-login ] && ok "remote_access is the one judge (be-lib.sh)" || bad "remote_access: $out"

echo "dev-access: $pass passed · $fail failed"
[ "$fail" -eq 0 ]
