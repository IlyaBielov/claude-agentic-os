#!/usr/bin/env bash
# jira-attachments.sh <ISSUE-KEY>
# Downloads a ticket's attachments (PNG/JPG/PDF...) to .claude/work/<KEY>/attachments/
# so Claude can view them with the Read tool. MCP gives only metadata; this pulls
# the actual binaries via Basic-auth curl (works headless).
#
# Metadata comes ONLY from attachments/manifest.tsv, written by jira-fetch.sh — one parser of
# the attachment list, not two that drift apart.
set -euo pipefail

if [[ -z "${1:-}" || $# -gt 1 ]]; then
  echo "usage: jira-attachments.sh <ISSUE-KEY>" >&2
  exit 2
fi

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
KEY="$(jira_key "$1")" || exit 2

OUT="$(jira_work_dir "$KEY")/attachments"
MANIFEST="$OUT/manifest.tsv"
if [[ ! -f "$MANIFEST" ]]; then
  echo "ERROR: no manifest.tsv — run jira-fetch.sh first ($MANIFEST)" >&2
  exit 3
fi

echo "(metadata: $(basename "$MANIFEST"))"
mapfile -t ROWS < <(grep -v '^[[:space:]]*\(#\|$\)' "$MANIFEST" || true)

if [[ ${#ROWS[@]} -eq 0 ]]; then
  echo "Ticket $KEY: no attachments."
  exit 0
fi

echo "Ticket $KEY: found ${#ROWS[@]} attachment(s)."
jira_load_creds

# Downloads run in PARALLEL (up to $MAXP curls) — QA video sets are tens of MB. Each job is a
# subshell, so per-file state can't leak; the one cross-job flag (ffmpeg missing) is a marker file.
# Jira attachments are immutable (an edit uploads a NEW id), so an existing non-empty file is
# safely skipped — re-runs after a delta only pull what's new.
MAXP=4
FFMPEG_MARK="$OUT/.need-ffmpeg"
rm -f "$FFMPEG_MARK"
TAB=$'\t'
for row in "${ROWS[@]}"; do
  # Split on single tabs by hand: `IFS=$'\t' read` collapses an empty column and shifts the rest.
  id="${row%%"$TAB"*}";    row="${row#*"$TAB"}"
  fname="${row%%"$TAB"*}"; row="${row#*"$TAB"}"
  mime="${row%%"$TAB"*}";  row="${row#*"$TAB"}"
  size="${row%%"$TAB"*}";  content="${row#*"$TAB"}"
  fname="${fname//\//_}"; fname="${fname:-file}"   # a '/' in a Jira filename must not leave the dir
  [[ "$id" =~ ^[0-9]+$ && "$content" == https://* ]] || { echo "  ✗ malformed manifest row skipped: ${id:0:20}" >&2; continue; }
  printf '  - %s  (%s, %s B)\n' "$fname" "$mime" "$size"
  (
    dest="$OUT/${id}_${fname}"        # id-prefix so same-named files don't clobber
    if [[ -s "$dest" ]]; then
      echo "      = already downloaded"
    # --fail-with-body: an HTTP error must not land in the .png — it is removed below.
    elif JIRA_MAX_TIME=300 jira_curl -L -o "$dest" "$content"; then
      echo "      → $dest"
    else
      rm -f "$dest"
      echo "      ✗ download failed (expired/forbidden content URL) — skipped: $fname" >&2
      exit 0
    fi
    # QA attaches screen recordings; a caption cannot be written from an opaque blob,
    # so pull a few frames the model CAN Read. Dormant (one hint, no failure) without ffmpeg.
    if [[ "$mime" == video/* ]]; then
      fdir="$OUT/${id}_frames"
      if [[ -d "$fdir" ]]; then
        echo "      (frames already extracted: $fdir)"
      elif command -v ffmpeg >/dev/null 2>&1; then
        mkdir -p "$fdir"
        if ffmpeg -y -loglevel error -i "$dest" -vf fps=1/3 -frames:v 4 \
                  "$fdir/frame_%02d.png" >/dev/null 2>&1 \
           && [[ -n "$(ls -A "$fdir" 2>/dev/null)" ]]; then
          echo "      → $(find "$fdir" -name 'frame_*.png' | wc -l) frame(s) in $fdir"
        else
          rm -rf "$fdir"
          echo "      ▲ ffmpeg could not decode this video — no frames" >&2
        fi
      else
        touch "$FFMPEG_MARK"
      fi
    fi
  ) &
  while (( $(jobs -rp | wc -l) >= MAXP )); do wait -n || true; done
done
wait || true
if [[ -f "$FFMPEG_MARK" ]]; then NEED_FFMPEG=1; rm -f "$FFMPEG_MARK"; fi

echo "Done. Path: $OUT"
if [[ -n "${NEED_FFMPEG:-}" ]]; then
  echo "▲ video attachment(s) downloaded but ffmpeg is not installed — no frames to Read." >&2
  echo "  install once: sudo apt install ffmpeg   (then re-run this script)" >&2
fi
[[ -f "$OUT/INDEX.md" ]] && echo "Context map: $OUT/INDEX.md (fill caption: lines after viewing)"
exit 0
