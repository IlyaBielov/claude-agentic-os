#!/usr/bin/env bash
# db-ledger.sh — the ONE writer of work/<KEY>/db-writes.md: every write a QA case made on the shared dev through the
# APP (a test account's own action or API call), and whether it was cleaned up.
#
# WHY (2026-11-10, rationale/os-2026-11.md § 4, step 15; ISTL-0796): «never write the dev DB» was written about direct
# Mongo writes and had grown to cover a test account pressing Save. Six save cases passed on a mocked response and two
# direct-request cases were BLOCKED — the BE (its validator, what really lands in the DB) was never checked. The
# person: «давай робити запис у dev DB… заодно перевіримо бекенд». A write through the app can do nothing a test user
# cannot do in the browser; what was missing is a record of it and a proof it was removed. That is this file: a row
# is opened BEFORE the action and closed only after the cleanup was read back. An open row is a leftover on dev — the
# verify round is PARTIAL and /dev-push and /dev-close show it to the person.
#
# NOT for: direct Mongo writes (a fixture — the main loop's, behind the person's pick, work/<KEY>/db-seed.json),
# money, outbound messages, shared settings, other people's documents (rules/flow-dev-db.md § Writes).
#
# Usage: db-ledger.sh <KEY> add <round> <TC<n>> <account> "<METHOD /path>" "<what: collection · the qa-<KEY>-… name or id>" "<before | —>" "<cleanup: how it is removed or restored>"
#        db-ledger.sh <KEY> close <W<n>> "<what the read-back showed>"
#        db-ledger.sh <KEY> status        the open rows, then the verdict
#        db-ledger.sh <KEY> others        open rows of OTHER tickets (their accounts are busy — two sessions writing
#                                         with one account spoil each other's «до» and read-back)
# Refused on purpose: any account but a non-admin ilya-* one (an admin's writes reach other people's data), and a
# path that names money, a purchase, a card, a message or a shared thing — the list is wide and a false refusal only
# costs a mock; a miss buys a lead for real.
# Last line: WROTE: W<n> · CLOSED: W<n> · LEDGER: <n> open · OTHERS: <n> open · REFUSED: … · ERROR: …   Exit: 0 · 2.
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/ws.sh"
USAGE='usage: db-ledger.sh <KEY> add <round> <TC> <account> "<METHOD /path>" "<what>" "<before>" "<cleanup>" | close <W<n>> "<read-back>" | status | others'
KEY=${1:-}
key_ok "$KEY" || { echo "ERROR: $USAGE"; exit 2; }
shift
D="${DB_LEDGER_DIR:-$(ws_root)/.claude/work/$KEY}"
[ -d "$D" ] || { echo "ERROR: no work dir $D"; exit 2; }
F="$D/db-writes.md"
MODE=${1:-}; shift || true
one() { printf '%s' "$1" | tr '\n' ' ' | sed 's/[[:space:]]\+/ /g; s/^ //; s/ $//'; }

case "$MODE" in
  status)
    if [ ! -f "$F" ]; then echo "LEDGER: 0 open (no writes)"; exit 0; fi
    n=$(grep -c '^- W[0-9]* · open · ' "$F" || true)
    grep '^- W[0-9]* · open · ' "$F" || true
    echo "LEDGER: $n open"
    ;;
  others)
    n=0
    for f in "$(dirname "$D")"/*/db-writes.md; do
      [ -f "$f" ] || continue
      [ "$(cd "$(dirname "$f")" && pwd -P)" != "$(cd "$D" && pwd -P)" ] || continue
      k="$(basename "$(dirname "$f")")"
      while IFS= read -r l; do n=$((n + 1)); echo "$k $l"; done < <(grep '^- W[0-9]* · open · ' "$f" || true)
    done
    echo "OTHERS: $n open"
    ;;
  add)
    [ $# -eq 7 ] || { echo "ERROR: $USAGE"; exit 2; }
    R=$(one "$1"); TC=$(one "$2"); ACC=$(one "$3"); REQ=$(one "$4"); WHAT=$(one "$5"); BEFORE=$(one "$6"); CLEAN=$(one "$7")
    [[ "$R" =~ ^r?[0-9]+$ ]] || { echo "REFUSED: round must be a number, got «$R»"; exit 2; }
    [[ "$TC" =~ ^TC[0-9]+$ ]] || { echo "REFUSED: the case id must be TC<n>, got «$TC»"; exit 2; }
    [[ "$ACC" =~ ^ilya- ]] || { echo "REFUSED: only an ilya-* test account writes on dev, got «$ACC»"; exit 2; }
    [[ "$ACC" =~ admin ]] && { echo "REFUSED: an admin account never writes through the ledger (its writes reach other people's data) — mock it, or the person decides"; exit 2; }
    [[ "$REQ" =~ ^(POST|PUT|PATCH|DELETE)\ /[^[:space:]]+ ]] || { echo "REFUSED: the request must be «METHOD /path» (POST|PUT|PATCH|DELETE), got «$REQ»"; exit 2; }
    [ -n "$WHAT" ] || { echo "REFUSED: say what is written (collection · name or id)"; exit 2; }
    [ -n "$BEFORE" ] || { echo "REFUSED: say the value before the write («—» when the document is new)"; exit 2; }
    [ ${#CLEAN} -ge 5 ] || { echo "REFUSED: no cleanup — a write that cannot be removed or restored is a mock, not a write"; exit 2; }
    if grep -qiE 'stripe|pay|charg|checkout|purchas|buy|cart|order|balance|card|refund|sms|mail|send|invite|message|msg|notif|zapier|webhook|/settings|/users|/admin|/start|activat' <<<"$REQ"; then
      echo "REFUSED: «$REQ» looks like money, a purchase, an outbound message, a user or a shared setting — never through the ledger (mock it, or the person decides)"; exit 2
    fi
    exec 9>"$(lock_path "db-ledger-$KEY")"; flock -w 30 9 || { echo "REFUSED: db-writes.md of $KEY is locked"; exit 2; }
    [ -f "$F" ] || printf '# %s · записи на dev через застосунок (db-ledger.sh — the only writer)\n\n' "$KEY" > "$F"
    n=$(( $(grep -c '^- W[0-9]* · ' "$F" || true) + 1 ))
    printf -- '- W%s · open · r%s · %s · %s · %s · %s · до: %s · прибирання: %s · %s\n' \
      "$n" "${R#r}" "$TC" "$ACC" "$REQ" "$WHAT" "$BEFORE" "$CLEAN" "$(date -Iseconds)" >> "$F"
    echo "WROTE: W$n"
    ;;
  close)
    [ $# -eq 2 ] || { echo "ERROR: $USAGE"; exit 2; }
    W=$(one "$1"); NOTE=$(one "$2")
    [[ "$W" =~ ^W[0-9]+$ ]] || { echo "REFUSED: the row id must be W<n>, got «$W»"; exit 2; }
    [ ${#NOTE} -ge 5 ] || { echo "REFUSED: say what the read-back showed (the document is gone / the old value is back)"; exit 2; }
    [ -f "$F" ] || { echo "REFUSED: no $F — nothing to close"; exit 2; }
    exec 9>"$(lock_path "db-ledger-$KEY")"; flock -w 30 9 || { echo "REFUSED: db-writes.md of $KEY is locked"; exit 2; }
    grep -q "^- $W · open · " "$F" || { echo "REFUSED: $W is not an open row"; exit 2; }
    W="$W" NOTE="$NOTE" TS="$(date -Iseconds)" python3 -I - "$F" <<'PY'
import os, sys
p = sys.argv[1]; w = os.environ["W"]
out = []
for l in open(p, encoding="utf-8").read().split("\n"):
    if l.startswith(f"- {w} · open · "):
        l = l.replace(f"- {w} · open · ", f"- {w} · closed · ", 1) + f" · закрито: {os.environ['TS']} — {os.environ['NOTE']}"
    out.append(l)
open(p, "w", encoding="utf-8").write("\n".join(out))
PY
    [ $? -eq 0 ] && grep -q "^- $W · closed · " "$F" || { echo "ERROR: $W was not rewritten — the row is still open"; exit 2; }
    echo "CLOSED: $W"
    ;;
  *) echo "ERROR: $USAGE"; exit 2 ;;
esac
