#!/usr/bin/env bash
# jira-upload.sh [--dry-run] <ISSUE-KEY> <file> [<file2> ...]
# Attaches local file(s) to a Jira ticket (e.g. an FE-impact doc or PR summary)
# so BE/QA/PM see the info in the ticket. Basic auth + X-Atlassian-Token: no-check.
# The only sanctioned Jira WRITE — outward-facing, so it runs behind a human gate.
#
# REPLACE, never pile up: the FE-impact doc is a living document, and every refresh used to add one more
# `<KEY>-FE-IMPACT.md` attachment — BE/QA then read whichever copy Jira listed first. So each upload
# deletes the PREVIOUS copies of the same filename, with three guards:
#   · order — the new file is uploaded first (no retry); old copies are deleted only after it landed;
#   · owner — only copies whose author is the API user (GET /myself) are deleted; a same-name file
#     someone else attached is kept and named in the output;
#   · scope — same exact filename on the same issue; anything else is untouched.
# The rule applies to every file passed (a re-upload of the same name is always a refresh).
# --dry-run: the read-only half — prints what would be uploaded and which copies would be deleted.
#
# Exit: 0 ok · 2 usage · 3 creds · 4 file not found · 5 upload failed (nothing deleted) ·
#       6 pre-read (attachments / myself) failed, nothing uploaded · 7 uploaded, but an old copy
#       could not be deleted — the new file IS on Jira; never re-run just to retry the delete blindly.
set -euo pipefail

DRY=0
[[ "${1:-}" == --dry-run ]] && { DRY=1; shift; }
if [[ -z "${1:-}" || $# -lt 2 ]]; then
  echo "usage: jira-upload.sh [--dry-run] <ISSUE-KEY> <file> [<file2> ...]" >&2
  exit 2
fi

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
KEY="$(jira_key "$1")" || exit 2
shift

# All files are checked before the first POST — a typo in file 2 must not leave file 1 half-shipped.
for f in "$@"; do
  [[ -f "$f" ]] || { echo "ERROR: file not found: $f" >&2; exit 4; }
done

jira_load_creds

# Pre-read: who am I, and what is attached now. Either failing → stop before anything is written.
ME="$(jira_get_json "/rest/api/3/myself" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("accountId",""))' 2>/dev/null || true)"
ATT="$(jira_get_json "/rest/api/3/issue/$KEY?fields=attachment" 2>/dev/null || true)"
if [[ -z "$ME" ]] || ! printf '%s' "$ATT" | python3 -c 'import json,sys; json.load(sys.stdin)["fields"]' >/dev/null 2>&1; then
  echo "ERROR: could not read the current user or $KEY's attachments — nothing uploaded (check token/access/key)" >&2
  exit 6
fi

# old_copies <filename> → "<id>\t<mine|other>\t<author>\t<created>" per existing same-name attachment
old_copies() {
  printf '%s' "$ATT" | ME="$ME" NAME="$1" python3 -c '
import json, os, sys
for a in (json.load(sys.stdin).get("fields") or {}).get("attachment") or []:
    if a.get("filename") != os.environ["NAME"]:
        continue
    au = a.get("author") or {}
    who = "mine" if au.get("accountId") == os.environ["ME"] else "other"
    print("\t".join([str(a.get("id", "")), who, au.get("displayName") or "?", (a.get("created") or "")[:16]]))
'
}

DEL_FAIL=0
for f in "$@"; do
  name="$(basename "$f")"
  mapfile -t olds < <(old_copies "$name")
  mine=(); for o in "${olds[@]}"; do [[ "$o" == *$'\t'mine$'\t'* ]] && mine+=("$o"); done
  for o in "${olds[@]}"; do
    IFS=$'\t' read -r id who au cr <<<"$o"
    [[ "$who" == other ]] && echo "  ▲ kept: $name (id=$id, $cr) — attached by $au, not by this API user"
  done

  if (( DRY )); then
    echo "DRY-RUN: would attach $name to $KEY, then delete ${#mine[@]} older own cop(ies):"
    for o in "${mine[@]}"; do IFS=$'\t' read -r id _ au cr <<<"$o"; echo "  ✗ $name (id=$id, $cr, $au)"; done
    continue
  fi

  echo "Attaching $name to $KEY…"
  rc=0
  resp="$(JIRA_RETRY=0 JIRA_MAX_TIME=300 jira_curl_body -X POST \
    -H "X-Atlassian-Token: no-check" \
    -F "file=@${f}" \
    "$JIRA_BASE/rest/api/3/issue/$KEY/attachments")" || rc=$?
  # `ID <n>` lines carry the new attachment ids; every other line is the log.
  out="$(printf '%s' "$resp" | RC="$rc" python3 -c '
import sys, os, json
rc = os.environ["RC"]
try:
    d = json.load(sys.stdin)
except Exception:
    sys.stderr.write(f"ERROR: Jira response did not parse (curl exit {rc}; check token/access/key)\n"); sys.exit(5)
if isinstance(d, list) and d and rc == "0":
    for a in d:
        print("  → uploaded: %s (id=%s, %s B)" % (a.get("filename","?"), a.get("id","?"), a.get("size","?")))
        print("ID %s" % a.get("id", ""))
else:
    sys.stderr.write("ERROR: %s\n" % json.dumps(d)[:600]); sys.exit(5)
')" || rc=5
  [[ -n "$out" ]] && { grep -v "^ID " <<<"$out" || true; }
  new_ids="$(sed -n 's/^ID //p' <<<"$out")"
  [[ "$rc" == 0 && -n "$new_ids" ]] || { echo "ERROR: upload of $name failed — no old copy was deleted" >&2; exit 5; }

  # Upload landed → now (and only now) drop this user's older copies of the same name.
  for o in "${mine[@]}"; do
    IFS=$'\t' read -r id _ au cr <<<"$o"
    grep -qxF "$id" <<<"$new_ids" && continue
    code="$(JIRA_RETRY=0 jira_curl -X DELETE -o /dev/null -w '%{http_code}' \
      "$JIRA_BASE/rest/api/3/attachment/$id" 2>/dev/null || true)"
    case "$code" in
      204|200) echo "  ✗ deleted old copy: $name (id=$id, $cr)" ;;
      404)     echo "  ✗ old copy already gone: $name (id=$id)" ;;
      *)       echo "  ▲ WARNING: could not delete old copy $name (id=$id, HTTP ${code:-none}) — remove it in Jira by hand" >&2
               DEL_FAIL=1 ;;
    esac
  done
done
if (( DEL_FAIL )); then
  echo "WARNING: upload(s) done, but at least one old copy is still attached — do NOT re-run to retry; delete it in Jira." >&2
  exit 7
fi
echo "Done."
