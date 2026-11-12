#!/usr/bin/env bash
# tests/db-ledger-selftest.sh — ~1 s, a temp dir only: check/db-ledger.sh, the record of the writes a QA case makes on
# dev through the app. Run it after touching the script.
#   1. status with no file → 0 open
#   2. add → a numbered open row; status counts it; close → closed, status 0
#   3. refusals: a non-test account, a GET, no cleanup, money / outbound / settings paths, closing twice
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; S="$(cd "$HERE/.." && pwd -P)"
pass=0 fail=0
ok()  { pass=$((pass + 1)); echo "  ok   $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL $1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
L() { DB_LEDGER_DIR="$T" bash "$S/check/db-ledger.sh" ISTL-1 "$@" 2>&1; }
last() { tail -1 <<<"$1"; }
is() { if [ "$(last "$3")" = "$2" ]; then ok "$1"; else bad "$1 — got: $(last "$3")"; fi; }
refused() { if grep -q '^REFUSED: ' <<<"$(last "$2")"; then ok "$1"; else bad "$1 — got: $(last "$2")"; fi; }

is "no file → 0 open" "LEDGER: 0 open (no writes)" "$(L status)"

out="$(L add 1 TC4 ilya-wholesaler "POST /api/user_filters" "user_filters · qa-ISTL-1-sms" "—" "DELETE /api/user_filters/:id тим самим акаунтом")"
is "add → W1" "WROTE: W1" "$out"
out="$(L add r1 TC6 ilya-wholesaler "PATCH /api/user_filters/abc" "user_filters · abc · name" "name = old" "PATCH назад name = old")"
is "second add → W2" "WROTE: W2" "$out"
out="$(L status)"
is "status counts the open rows" "LEDGER: 2 open" "$out"
grep -q '^- W1 · open · r1 · TC4 · ilya-wholesaler · POST /api/user_filters · ' <<<"$out" && ok "the open row is printed" || bad "open row: $out"

is "close W1" "CLOSED: W1" "$(L close W1 "count за іменем = 0")"
is "status after close" "LEDGER: 1 open" "$(L status)"
grep -q '^- W1 · closed · .* · закрито: .* — count за іменем = 0$' "$T/db-writes.md" && ok "the closed row keeps its story" || bad "closed row: $(cat "$T/db-writes.md")"
refused "closing twice" "$(L close W1 "ще раз закрити")"
refused "closing an unknown row" "$(L close W9 "нема такого рядка")"
refused "close without a read-back" "$(L close W2 "")"

refused "a real account"      "$(L add 1 TC1 john@x.com "POST /api/user_filters" "x" "—" "DELETE його ж")"
refused "a GET"               "$(L add 1 TC1 ilya-wholesaler "GET /api/user_filters" "x" "—" "нічого не треба")"
refused "no cleanup"          "$(L add 1 TC1 ilya-wholesaler "POST /api/user_filters" "x" "—" "")"
refused "no before value"     "$(L add 1 TC1 ilya-wholesaler "POST /api/user_filters" "x" "" "DELETE його ж")"
refused "a bad case id"       "$(L add 1 AC1 ilya-wholesaler "POST /api/user_filters" "x" "—" "DELETE його ж")"
refused "a purchase"          "$(L add 1 TC1 ilya-buyer "POST /api/leads/123/buy" "orders" "—" "refund через адмінку")"
refused "a Stripe call"       "$(L add 1 TC1 ilya-buyer "POST /api/stripe/intent" "x" "—" "скасувати intent")"
refused "an SMS"              "$(L add 1 TC1 ilya-buyer "POST /api/sms/send" "x" "—" "нема як повернути")"
refused "a shared setting"    "$(L add 1 TC1 ilya-wholesaler "PATCH /api/settings/ai_search_prompt" "settings" "old" "PATCH назад старим")"
refused "an admin account"    "$(L add 1 TC1 ilya-admin "POST /api/user_filters" "x" "—" "DELETE його ж")"
refused "an order from the cart" "$(L add 1 TC1 ilya-buyer "POST /cart/orders-create" "orders" "—" "refund через адмінку")"
refused "a balance top-up"    "$(L add 1 TC1 ilya-buyer "POST /api/balance" "x" "—" "повернути назад")"
refused "a card"              "$(L add 1 TC1 ilya-buyer "POST /api/add_card/tok" "x" "—" "delete_card після")"
refused "send-sms"            "$(L add 1 TC1 ilya-buyer "POST /api/send-sms" "x" "—" "нема як повернути")"
refused "change-email"        "$(L add 1 TC1 ilya-buyer "PATCH /api/change-email/1" "x" "old" "PATCH назад старим")"
refused "a user document"     "$(L add 1 TC1 ilya-buyer "PATCH /api/users/1" "x" "old" "PATCH назад старим")"
refused "starting a program"  "$(L add 1 TC1 ilya-buyer "POST /api/coupon_clubs/start/1" "x" "—" "зупинити програму")"
is "a subscription edit is allowed" "WROTE: W3" "$(L add 1 TC2 ilya-wholesaler "PATCH /api/subscriptions/abc" "subscriptions · abc · sources" "sources = [a,b]" "PATCH назад sources = [a,b]")"
is "closing it" "CLOSED: W3" "$(L close W3 "sources = [a,b] на місці")"
mkdir -p "$T/../other-$$" && O="$T/../other-$$" && printf -- '- W1 · open · r1 · TC1 · ilya-wholesaler · POST /api/user_filters · x · до: — · прибирання: y · t\n' > "$O/db-writes.md"
out="$(L others)"; rm -rf "$O"
grep -q "ilya-wholesaler" <<<"$out" && [ "$(last "$out")" = "OTHERS: 1 open" ] && ok "others lists another ticket's open row" || bad "others: $out"
is "refusals wrote nothing" "LEDGER: 1 open" "$(L status)"
out="$(DB_LEDGER_DIR="$T" bash "$S/check/db-ledger.sh" nokey status 2>&1)"; rc=$?
[ "$rc" = 2 ] && grep -q '^ERROR: ' <<<"$out" && ok "a bad KEY → ERROR (2)" || bad "bad KEY: rc=$rc $out"

echo "db-ledger-selftest: $pass ok · $fail failed"
[ "$fail" -eq 0 ]
