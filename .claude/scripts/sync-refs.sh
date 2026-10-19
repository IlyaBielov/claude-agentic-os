#!/usr/bin/env bash
# sync-refs.sh [--quiet] — fetch main + dev in every workspace repo and fast-forward the LOCAL branches
# to them (lib/ff-refs.sh). Run detached by hooks/session-resume-start.sh, so every session starts on
# fresh base branches; safe by hand and in parallel (each ref moves by compare-and-swap).
#
#   FE        main + dev; the main checkout (on main) moves too when clean — the same rule as
#             worktree-setup.sh's «Свіжість» block
#   BE, mono  main + dev refs only; a checked-out dev is be-sync.sh's (nodemon reloads under a running BE) → 🟠 line
#   e2e-tests main + dev refs only; its main checkout is e2e.sh's (fast-forwarded under its own lock)
#
# Output: one line per moved branch and per 🟠, then the verdict `READY: …`. --quiet prints only the
# verdict. A fetch failure is a 🟠 line (offline / VPN), never an error. Always exits 0.
set -uo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SDIR/be-lib.sh"   # ws.sh (fe_repo) · ROOT · BE_DIR · MONO_DIR — definitions only
. "$SDIR/lib/ff-refs.sh"
QUIET=0; [ "${1:-}" = "--quiet" ] && QUIET=1
E2E_REPO="${ISTL_E2E_REPO:-$ROOT/e2e-tests}"
FE="$(fe_repo 2>/dev/null)" || FE=""

sync_one() {   # <repo> <checkout:0|1>
  local repo="$1"
  git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || return 0
  # two sessions fetching one repo collide on its ref locks: retry once (as freshness.sh does);
  # a repo with no dev on origin (e2e-tests) fails the pair — main alone then
  GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch origin main dev --quiet 2>/dev/null \
    || { sleep 2; GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch origin main dev --quiet 2>/dev/null; } \
    || GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch origin main --quiet 2>/dev/null \
    || { echo "🟠 ${repo##*/}: fetch failed (offline / VPN / access) — local refs left as they were"; return 0; }
  FF_REFS_CHECKOUT="$2" FF_REFS_VERBOSE=1 ff_local_refs "$repo" main dev
}

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
i=0
for spec in "$FE:1" "$BE_DIR:0" "$MONO_DIR:0" "$E2E_REPO:0"; do
  [ -n "${spec%:*}" ] || continue
  sync_one "${spec%:*}" "${spec##*:}" >"$T/$i" 2>&1 &
  i=$((i + 1))
done
wait
OUT="$(cat "$T"/* 2>/dev/null)"
[ "$QUIET" = "1" ] || { [ -n "$OUT" ] && printf '%s\n' "$OUT"; }
echo "READY: base refs synced ($(grep -c '^🟢' <<<"$OUT") moved, $(grep -c '^🟠' <<<"$OUT") 🟠)"
