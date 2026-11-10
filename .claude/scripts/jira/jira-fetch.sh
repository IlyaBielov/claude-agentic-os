#!/usr/bin/env bash
# jira-fetch.sh <ISSUE-KEY> [--probe]
# DETERMINISTIC fetch → the MACHINE ticket cache .claude/work/<KEY>/ticket.md. Pagination, changelog,
# mention scan and the completeness self-check are code, not a model guessing; judgment comes later
# (research.md § analysis).
#
# Fetches: issue (fields=*all,-comment · expand=changelog,renderedFields,names) + ALL comments + the
# full changelog + remote links + the dev panel (PRs/branches) + related tickets one level deep
# (one /search/jql read; AC field ids from this issue's names + /rest/api/3/field, cached 24 h).
# Never crashes on one bad field — degrades and notes it in the completeness block.
#
# Side outputs (all machine, all regenerated every run):
#   attachments/INDEX.md      context map + PRESERVED human caption: lines
#   attachments/manifest.tsv  the ONE parse of attachment metadata (download_attachments below reads it)
#   attachments/<id>_<name>   the binaries (+ <id>_frames/ for a video), downloaded at the end
#   .ticket-state.json        fetch fingerprint — the baseline for the next run's delta
#
# Probe (one line on stdout, exit 0 so a `set -e` caller can branch on the word — except no Jira creds in .claude/.env: exit 3,
# the person creates it first):
#   ABSENT · FRESH <iso> · STALE <old> → <new> · STALE (layer <n>→<m>) · UNKNOWN (probe failed — …)
# Default: probe first — FRESH → `CACHED — unchanged since <iso>`, anything else → a real fetch.
# JIRA_OUTDIR=<dir> redirects every write (regression runs into a scratch dir).
set -euo pipefail

# Parse-layer version stamped into the cache; bump when the PARSE output gains something a resume must
# notice. A stored layer that differs makes the probe STALE.
#   3 = absolute dates only · edited-comment / description / field and removed-attachment / link deltas ·
#       mention scan restricted to known project prefixes · related tickets in one /search/jql read
#   4 = those prefixes include every project key on the site (an unlinked PRDT-360 in a comment survives)
#   5 = <ol> numbering continues across headings (ADF attrs.order) · nested bullets stay bullets ·
#       description headings rendered as ####+ (the criteria list ends at the next one)
# A stale layer makes the probe STALE, so /dev-research's fast path (which needs CACHED) never trusts an old parse.
LAYER=5

usage() { echo "usage: jira-fetch.sh <ISSUE-KEY> [--probe]" >&2; exit 2; }
[[ -n "${1:-}" ]] || usage
MODE="${2:-}"
case "$MODE" in ""|--probe) ;; *) usage ;; esac

SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=_jira-lib.sh
source "$SDIR/_jira-lib.sh"
KEY="$(jira_key "$1")" || exit 2
jira_load_creds

OUTDIR="${JIRA_OUTDIR:-$(jira_work_dir "$KEY")}"
mkdir -p "$OUTDIR"
OUT="$OUTDIR/ticket.md"

# Freshness probe — Jira bumps `updated` on ANY change (a new comment included), so one ~200-byte GET
# answers "is my cache still true?". Deterministic on purpose: no agent compares timestamps itself.
probe() {
  local state="$OUTDIR/.ticket-state.json"
  if [[ ! -f "$state" || ! -f "$OUT" ]]; then
    echo "ABSENT"; return 0
  fi
  { jira_get_json "/rest/api/3/issue/$KEY?fields=updated" 2>/dev/null || true; } | LAYER="$LAYER" python3 -c '
import json, os, sys
try: st = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception: st = {}
try: live = (json.load(sys.stdin).get("fields") or {}).get("updated") or ""
except Exception: live = ""
stored, want = st.get("updated") or "none", os.environ["LAYER"]
layer = str(st["layer"]) if "layer" in st else "none"
if not live: print("UNKNOWN (probe failed — network/auth)")
elif layer != want: print(f"STALE (layer {layer}→{want})")
elif stored == live: print(f"FRESH {live}")
else: print(f"STALE {stored} → {live}")
' "$state" 2>/dev/null || echo "UNKNOWN (probe failed — parser)"
}

# Attachments — downloaded on EVERY default run (CACHED included: a download that failed last time is
# retried, existing files are skipped — Jira attachments are immutable, an edit uploads a NEW id). Folded in
# from jira-attachments.sh 2026-11-04: it never ran on its own, and read only this script's manifest.tsv.
# A JIRA_OUTDIR run (freshness.sh's scratch fetch) downloads nothing.
download_attachments() {
  [[ -z "${JIRA_OUTDIR:-}" ]] || return 0
  local OUT="$OUTDIR/attachments"
  local MANIFEST="$OUT/manifest.tsv" ROWS NEED_FFMPEG=""
  [[ -f "$MANIFEST" ]] || { echo "▲ attachments: no manifest.tsv — nothing to download" >&2; return 0; }

  echo "(metadata: $(basename "$MANIFEST"))"
  mapfile -t ROWS < <(grep -v '^[[:space:]]*\(#\|$\)' "$MANIFEST" || true)

  if [[ ${#ROWS[@]} -eq 0 ]]; then
    echo "Ticket $KEY: no attachments."
    return 0
  fi

  echo "Ticket $KEY: found ${#ROWS[@]} attachment(s)."

  # Downloads run in PARALLEL (up to $MAXP curls) — QA video sets are tens of MB. Each job is a
  # subshell, so per-file state can't leak; the one cross-job flag (ffmpeg missing) is a marker file.
  # Jira attachments are immutable (an edit uploads a NEW id), so an existing non-empty file is
  # safely skipped — re-runs after a delta only pull what's new.
  local MAXP=4 FFMPEG_MARK="$OUT/.need-ffmpeg" TAB=$'\t' row id fname mime size content
  rm -f "$FFMPEG_MARK"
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
    echo "  install once: sudo apt install ffmpeg   (then re-run /dev-research)" >&2
  fi
  if [[ -f "$OUT/INDEX.md" ]]; then echo "Context map: $OUT/INDEX.md (fill caption: lines after viewing)"; fi
}

case "$MODE" in
  --probe)
    probe; exit 0 ;;
  *)
    R="$(probe)"
    if [[ "$R" == FRESH* ]]; then
      echo "CACHED — unchanged since ${R#FRESH }"
      download_attachments
      exit 0
    fi
    echo "→ $R — refetching" >&2 ;;   # ABSENT / STALE / UNKNOWN: never assume freshness
esac

# A failed/partial fetch (python exits non-zero → set -e aborts before the mv) must NOT clobber the
# cached ticket.md the resume + delta flow builds on: write to private temp files, promote on success.
TMP="$(mktemp "$OUTDIR/.ticket.md.XXXXXX")"
STATE_TMP="$(mktemp "$OUTDIR/.ticket-state.json.XXXXXX")"
trap 'rm -f "$TMP" "$STATE_TMP"' EXIT
chmod "$(printf '%o' $(( 0666 & ~$(umask) )))" "$TMP" "$STATE_TMP"

JIRA_KEY="$KEY" JIRA_OUTDIR="$OUTDIR" JIRA_LAYER="$LAYER" JIRA_STATE_TMP="$STATE_TMP" python3 <<'PY' > "$TMP"
import os, sys, json, re, html, base64, time, hashlib, tempfile, functools, urllib.request, urllib.error, urllib.parse
import concurrent.futures as cf
from datetime import datetime, timezone

BASE       = os.environ["JIRA_BASE"].rstrip("/")
KEY        = os.environ["JIRA_KEY"]
LAYER      = int(os.environ["JIRA_LAYER"])
OUTDIR     = os.environ["JIRA_OUTDIR"]
STATE_PATH = os.path.join(OUTDIR, ".ticket-state.json")
HDR = {"Accept": "application/json",
       "Authorization": "Basic " + base64.b64encode(os.environ["JIRA_AUTH"].encode()).decode()}
_UMASK = os.umask(0); os.umask(_UMASK)

completeness = []          # (label, ok, note) — appended from the main thread only, in a fixed order
def note(label, ok, detail=""): completeness.append((label, ok, detail))

def _retry_after(v):
    try: return max(0.0, float(v))
    except (TypeError, ValueError): return None

def get(path, tries=4):
    # Transient = network error · 429 · 5xx → exponential backoff, honouring Retry-After. Other 4xx fail fast.
    for i in range(tries):
        wait = None
        try:
            req = urllib.request.Request(BASE + path, headers=HDR)
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if (e.code != 429 and e.code < 500) or i == tries - 1:
                raise
            wait = _retry_after(e.headers.get("Retry-After"))
        except Exception:
            if i == tries - 1:
                raise
        time.sleep(min(30.0, wait if wait is not None else 2 ** i))

def write_atomic(path, text):
    d = os.path.dirname(path); os.makedirs(d, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=d, prefix="." + os.path.basename(path) + ".")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh: fh.write(text)
        os.chmod(tmp, 0o666 & ~_UMASK)
        os.replace(tmp, path)
    except BaseException:
        try: os.unlink(tmp)
        except OSError: pass
        raise

def _anchor(m):
    # Keep the href: a pasted link renders as a smart-link CARD whose visible text is a title, so a
    # stripped <a> loses the URL — and with it the figma node-id / Confluence spec /dev-design needs.
    # Anchors wrapping an <img> are kept too: Jira wraps smart-link cards around a favicon.
    href, raw = html.unescape(m.group(1)).strip(), m.group(2)
    inner = html.unescape(re.sub(r'<[^>]+>', '', raw)).strip()
    if not href or "/attachment/" in href:
        return inner                              # attachment link — the context map owns it
    if not inner:
        return href                               # pure-image link — keep the address
    if inner.rstrip("/") == href.rstrip("/"):
        return inner                              # text already IS the url — no duplicate
    if re.search(r'/browse/' + re.escape(inner) + r'/?$', href):
        return inner                              # issue macro: the KEY already is the address
    return f"{inner} ({href})"

def adf_text(node):
    # ADF (Atlassian Document Format) → text, for values with no rendered-HTML counterpart.
    # An empty doc is EMPTY (not "unparseable").
    if isinstance(node, str):
        return node
    if isinstance(node, list):
        return "".join(adf_text(x) for x in node)
    if not isinstance(node, dict):
        return ""
    t = node.get("type")
    if t == "text":
        return node.get("text") or ""
    if t == "hardBreak":
        return "\n"
    attrs = node.get("attrs") or {}
    if t == "mention":
        return "@" + (attrs.get("text") or attrs.get("displayName") or "")
    if t in ("inlineCard", "blockCard", "embedCard"):
        return attrs.get("url") or ""
    inner = adf_text(node.get("content") or [])
    if t in ("tableCell", "tableHeader"):
        return inner.rstrip("\n") + " | "
    if t in ("paragraph", "heading", "blockquote", "tableRow", "codeBlock"):
        return inner + "\n"
    if t == "listItem":
        return "- " + inner.lstrip()
    return inner

def adf_ol_starts(node):
    # The rendered HTML drops <ol start>: a list split by a heading ("6." under the second heading) comes back as
    # a second "1.", so the ticket's AC 6 read as AC 1. ADF keeps it in attrs.order — one entry per orderedList,
    # in document order, the same order the rendered <ol>s appear in.
    out = []
    def walk(n):
        if isinstance(n, list):
            for x in n:
                walk(x)
        elif isinstance(n, dict):
            if n.get("type") == "orderedList":
                out.append(int((n.get("attrs") or {}).get("order") or 1))
            walk(n.get("content") or [])
    walk(node)
    return tuple(out)

def _numbered(m, start=1):
    # Keep <ol> numbers: QA cites "point 2", and a reordered list must read as a different requirement.
    # Only the list's own items are numbered; a nested <ul>/<ol> inside an item stays bullets of that item.
    n = [start - 1]
    depth = [0]
    def tag(t):
        close, name = t.group(1), t.group(2).lower()
        if name in ("ul", "ol"):
            depth[0] += -1 if close else 1
            return t.group(0)
        if close:
            return t.group(0)
        if depth[0] == 0:
            n[0] += 1
            return f"\n{n[0]}. "
        return "\n- "
    return re.sub(r'(?i)<(/?)(ul|ol|li)\b[^>]*>', tag, m.group(1))

def _heading(m):
    # Description headings as markdown, deep enough (####+) never to collide with ticket.md's own ##/### sections,
    # so a reader can tell where "Acceptance criteria" ends ("Open questions" is not a criterion).
    return "\n" + "#" * min(6, max(4, int(m.group(1)) + 2)) + " "

@functools.lru_cache(maxsize=None)
def _h2t(s, ol_starts=()):
    s = re.sub(r'(?i)<br\s*/?>', '\n', s)
    s = re.sub(r'(?is)<a\b[^>]*href=["\']([^"\']*)["\'][^>]*>(.*?)</a>', _anchor, s)
    s = re.sub(r'(?i)</t[dh]>', ' | ', s)         # cell break — AC tables are the common case
    s = re.sub(r'(?i)<h([1-6])\b[^>]*>', _heading, s)
    s = re.sub(r'(?i)</(p|div|h[1-6]|tr)>', '\n', s)
    starts = iter(ol_starts)
    s = re.sub(r'(?is)<ol[^>]*>(.*?)</ol>', lambda m: _numbered(m, next(starts, 1)), s)
    s = re.sub(r'(?i)<li[^>]*>', '\n- ', s)
    s = re.sub(r'<[^>]+>', '', s)
    s = html.unescape(s)
    s = re.sub(r'[ \t]*\|[ \t]*(\n|$)', r'\1', s) # drop the row's trailing separator
    s = re.sub(r'\n[ \t]+', '\n', s)
    s = re.sub(r'\n{3,}', '\n\n', s)
    return s.strip()

def html2text(s, adf=None):
    # renderedFields is usually an HTML string, but some field types render as a dict/list.
    # adf = the same field's ADF, when the caller has it — only its <ol> starts are taken from it.
    return _h2t(s, adf_ol_starts(adf) if adf else ()) if isinstance(s, str) and s else ""

def day(iso):
    # Absolute dates only: a relative "2d ago" baked into a cached file is wrong the next day.
    return (iso or "")[:10]

def fp(s):
    return hashlib.sha1((s or "").encode("utf-8")).hexdigest()[:12]

def fld(obj, *keys, default=""):
    for k in keys:
        obj = (obj or {}).get(k) if isinstance(obj, dict) else None
    return obj or default

def safe_name(a):
    # One name for INDEX.md, the manifest and the file on disk; '/' must not leave the attachments dir.
    return re.sub(r'[/\t\r\n]', '_', a.get("filename") or "file")

# Fields that carry no contract (view counters, rank, rolled-up time, SLA clocks) — hidden from the
# body AND the changelog. Keep it TIGHT: anything a human could plan from must stay visible.
NOISE = re.compile(r'(?i)^(last viewed|rank|Σ|\[chart\]|time to |sla |time tracking$)')

def template_only(text):
    # An unfilled Jira template ("STR:\nER:\nAR:") has shape but no content. A field must actually
    # CONTAIN label lines, or a short legit value ("No") would be mistaken for one.
    LABEL = r'(?m)^\s*[A-Za-z][A-Za-z0-9 /()\'"\-]{0,40}:\s*$'
    if not re.findall(LABEL, text):
        return False
    return len(re.sub(r'[^A-Za-z0-9]', '', re.sub(LABEL, '', text))) < 3

def field_text(val, rendered=None):
    # One field → text path for the issue AND its related tickets; None = a value TYPE we don't know.
    if isinstance(rendered, str) and rendered:
        return html2text(rendered)
    if isinstance(val, str):
        return val
    if isinstance(val, bool):
        return "Yes" if val else "No"
    if isinstance(val, (int, float)):
        return str(val)                       # Story Points, estimates
    if isinstance(val, dict) and val.get("type") == "doc":
        return adf_text(val)
    if isinstance(val, dict):
        return str(val.get("value") or val.get("name") or val.get("displayName") or "")
    if isinstance(val, list):
        parts = [x if isinstance(x, str)
                 else str(x.get("value") or x.get("name") or x.get("displayName") or "") if isinstance(x, dict)
                 else str(x)
                 for x in val if x not in (None, "")]
        return ", ".join(p for p in parts if p)
    return None

def _clip(s, n):
    s = (s or "").strip()
    if len(s) <= n:
        return s
    cut = s[:n]
    sp = cut.rfind("\n")
    if sp < n * 0.5:
        sp = cut.rfind(" ")
    return (cut[:sp] if sp > 0 else cut).rstrip() + " …"

# --- 0. previous fetch fingerprint (the delta baseline) ----------------------
prev = {}
if os.path.exists(STATE_PATH):
    try:
        prev = json.load(open(STATE_PATH, encoding="utf-8"))
    except Exception:
        prev = {}          # unreadable baseline → treat as first fetch, never crash

# --- 1. fan-out: the main GET, comment pages and remote links start together ---
pool = cf.ThreadPoolExecutor(max_workers=8)

def fetch_comments():
    # The dedicated endpoint with expand=renderedBody — the inline body is ADF and renders empty.
    out, total, pages, err = [], None, 0, None
    while pages < COMMENT_MAXP:
        start = len(out)
        try:
            batch = get(f"/rest/api/3/issue/{KEY}/comment?expand=renderedBody&startAt={start}&maxResults=100")
        except Exception as e:
            err = f"failed at startAt={start}: {e}"; break
        new = batch.get("comments") or []
        total = batch.get("total", len(new))
        out.extend(new); pages += 1
        if len(out) >= total or not new:
            break
    return out, total, pages, err

def field_names():
    # Site-global {field id: name}, cached 24 h — finds the AC fields a related ticket of ANOTHER issue type
    # carries that this issue's `names` cannot know. Any failure → {} (the issue's own names still apply).
    cache = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "istl-cache", "jira-fields.json")
    try:
        if time.time() - os.path.getmtime(cache) < 86400:
            d = json.load(open(cache, encoding="utf-8"))
            if isinstance(d, dict) and d:
                return d
    except Exception:
        pass
    try:
        d = {f["id"]: f.get("name") or f["id"] for f in get("/rest/api/3/field") if f.get("id")}
    except Exception:
        return {}
    try:
        write_atomic(cache, json.dumps(d, ensure_ascii=False))
    except Exception:
        pass
    return d

def project_keys():
    # Site-global project keys, cached 24 h like jira-fields.json — the informal mention scan accepts
    # these prefixes besides this KEY's and the formal links'. Any failure → set() (old behaviour).
    cache = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "istl-cache", "jira-projects.json")
    try:
        if time.time() - os.path.getmtime(cache) < 86400:
            d = json.load(open(cache, encoding="utf-8"))
            if isinstance(d, list) and d:
                return set(d)
    except Exception:
        pass
    try:
        d = sorted({p["key"] for p in get("/rest/api/3/project") if isinstance(p, dict) and p.get("key")})
    except Exception:
        return set()
    try:
        if d: write_atomic(cache, json.dumps(d))
    except Exception:
        pass
    return set(d)

COMMENT_MAXP = 50
f_issue    = pool.submit(get, f"/rest/api/3/issue/{KEY}?fields=*all,-comment&expand=changelog,renderedFields,names")
f_fields   = pool.submit(field_names)
f_projects = pool.submit(project_keys)
f_comments = pool.submit(fetch_comments)
f_remote   = pool.submit(get, f"/rest/api/3/issue/{KEY}/remotelink")

try:
    issue = f_issue.result()
except urllib.error.HTTPError as e:
    pool.shutdown(wait=False, cancel_futures=True)
    sys.stderr.write(f"ERROR: Jira returned HTTP {e.code} for {KEY} (check token/access/key)\n"); sys.exit(4)
except Exception as e:
    pool.shutdown(wait=False, cancel_futures=True)
    sys.stderr.write(f"ERROR: could not fetch {KEY}: {e}\n"); sys.exit(4)

F         = issue.get("fields", {}) or {}
RENDERED  = issue.get("renderedFields", {}) or {}
NAMES     = issue.get("names", {}) or {}
note("Issue fetched", True, "fields=*all, expand=changelog+renderedFields+names")

summary  = F.get("summary", "") or ""
itype    = fld(F, "issuetype", "name")
status   = fld(F, "status", "name")
prio     = fld(F, "priority", "name")
assignee = fld(F, "assignee", "displayName", default="Unassigned")
reporter = fld(F, "reporter", "displayName")
created  = day(F.get("created"))
updated  = day(F.get("updated"))
labels   = F.get("labels") or []
parent   = F.get("parent") or {}
subtasks = F.get("subtasks") or []
links    = F.get("issuelinks") or []

# --- 2. second wave, once the issue is known: changelog pages · dev panel · related tickets ---
CL       = issue.get("changelog") or {}
histories = CL.get("histories") or []
cl_total = CL.get("total") or len(histories)

def fetch_changelog():
    # The embedded changelog stops at 100 entries; the dedicated endpoint pages the rest.
    out, start = [], 0
    for _ in range(50):
        page = get(f"/rest/api/3/issue/{KEY}/changelog?startAt={start}&maxResults=100")
        vals = page.get("values") or []
        out.extend(vals); start += len(vals)
        if page.get("isLast", True) or not vals or start >= (page.get("total") or 0):
            break
    return out

f_changelog = pool.submit(fetch_changelog) if cl_total > len(histories) else None

def fetch_dev(issue_id):
    # dev-status is undocumented but stable on Cloud. ⚠ applicationType is the CONNECTED APP's instance-type
    # id, not "GitHub" ("GitHub" returns an empty list with NO error) — read the real id off the summary first.
    app_types = []
    try:
        summ = get(f"/rest/dev-status/1.0/issue/summary?issueId={issue_id}")
        app_types = list((((summ.get("summary") or {}).get("pullrequest") or {})
                          .get("byInstanceType") or {}).keys())
    except Exception:
        pass
    prs, branches, ok, why = [], [], False, "no connected dev app reported"
    for at in app_types or ["oAuth-com.github.integration.production"]:
        try:
            det = get(f"/rest/dev-status/1.0/issue/detail"
                      f"?issueId={issue_id}&applicationType={at}&dataType=pullrequest")
        except Exception as e:
            why = f"{at}: {e}"; continue
        ok = True
        for inst in det.get("detail") or []:
            prs.extend(inst.get("pullRequests") or [])
            branches.extend(inst.get("branches") or [])
        if prs or branches:
            break
    seen_b = set()
    branches = [b for b in branches if not (b.get("name") in seen_b or seen_b.add(b.get("name")))]
    branches.sort(key=lambda b: str(b.get("name") or ""))   # API order is unstable → ticket.md would churn
    return prs, branches, ok, why

ISSUE_ID = str(issue.get("id") or "")
f_dev = pool.submit(fetch_dev, ISSUE_ID) if ISSUE_ID else None

# Related tickets, ONE level deep (parent · sub-tasks · links): a blocker's ask or a sibling's AC changes
# how THIS ticket is built. ONE JQL search for all keys (capped; per-key GET only for what it misses);
# the PRINT stays tight — a snippet + the AC-ish fields.
REL_CAP   = int(os.environ.get("JIRA_RELATED_CAP", "12"))
REL_CHARS = int(os.environ.get("JIRA_RELATED_CHARS", "700"))
REL_AC    = re.compile(r'(?i)acceptance|criteria|^ac$|notes for dev')

_rel_seen, rel_keys = set(), []
if parent.get("key"):
    rel_keys.append((parent["key"], "parent", parent)); _rel_seen.add(parent["key"])
for s in subtasks:
    k = s.get("key")
    if k and k not in _rel_seen:
        rel_keys.append((k, "sub-task", s)); _rel_seen.add(k)
for l in links:
    t  = fld(l, "type", "outward") or fld(l, "type", "inward") or "relates to"
    io = l.get("outwardIssue") or l.get("inwardIssue") or {}
    k  = io.get("key")
    if k and k not in _rel_seen:
        rel_keys.append((k, t, io)); _rel_seen.add(k)

def _rel_get(k):
    # Per-ticket fallback for a key the search did not return (moved key, search outage).
    try:
        return get(f"/rest/api/3/issue/{k}?fields=*all&expand=renderedFields,names")
    except Exception:
        return None

REL_SYS = ["summary", "status", "issuetype", "priority", "assignee", "resolution", "description"]

def _rel_search(keys):
    # ONE read for the whole neighbourhood: `key in (…)` with an explicit field list (the AC fields by id).
    # Jira drops an unreadable / deleted key from the result silently → it lands in the fallback below.
    # → {key: issue, "#<id>": issue}, or None when the search itself failed (all keys fall back).
    if not keys:
        return {}
    gnames = f_fields.result()
    ac = sorted({fid for fid, nm in list(NAMES.items()) + list(gnames.items())
                 if fid not in REL_SYS and REL_AC.search(nm or "")})
    q = {"jql": f"key in ({','.join(keys)})", "fields": ",".join(REL_SYS + ac),
         "expand": "renderedFields,names", "maxResults": "100"}
    out, token = {}, None
    try:
        for _ in range(10):
            page = get("/rest/api/3/search/jql?" + urllib.parse.urlencode(dict(q, **({"nextPageToken": token} if token else {}))))
            pn = page.get("names") or {}
            for it in page.get("issues") or []:
                it["names"] = {**gnames, **NAMES, **pn}
                out[it.get("key")] = it; out["#" + str(it.get("id"))] = it
            token = page.get("nextPageToken")
            if page.get("isLast", True) or not token:
                break
    except Exception:
        return None
    return out

_rel_found = _rel_search([k for k, _, _ in rel_keys[:REL_CAP]])
f_rel = {}
for k, _, sh in rel_keys[:REL_CAP]:
    hit = (_rel_found or {}).get(k) or (_rel_found or {}).get("#" + str(sh.get("id") or ""))
    f = cf.Future(); f.set_result(hit)
    f_rel[k] = f if hit is not None else pool.submit(_rel_get, k)

# --- 3. comments ----------------------------------------------------------------
comments, total, pages, c_err = f_comments.result()
if c_err:
    note("Comment pagination", False, c_err)
if total is None: total = len(comments)
if len(comments) >= total:
    note("All comments fetched", True, f"{len(comments)}/{total}")
elif pages >= COMMENT_MAXP:
    note("All comments fetched", False, f"{len(comments)}/{total} — hit {COMMENT_MAXP}-page ceiling")
else:
    note("All comments fetched", False, f"{len(comments)}/{total}")

def comment_text(c):
    return html2text(c.get("renderedBody")) or adf_text(c.get("body")).strip()

def comment_label(c):
    return f"comment by {fld(c, 'author', 'displayName')} ({day(c.get('created'))})"

# --- 3a. remote links -------------------------------------------------------------
remote = []
try:
    remote = f_remote.result()
    note("Remote links fetched", True, f"{len(remote)} found")
except Exception as e:
    note("Remote links fetched", False, str(e))

# --- 3b. development panel (PRs / branches) — remotelink returns Confluence, not GitHub ---
prs, branches = [], []
if f_dev:
    prs, branches, ok, why = f_dev.result()
    note("Development panel fetched", ok,
         f"{len(prs)} PR(s), {len(branches)} branch(es)" if ok else why)
else:
    note("Development panel fetched", False, "issue id missing from the response")

# --- 3c. related tickets ------------------------------------------------------------
def _shallow(k, rel, sh):
    return {"key": k, "rel": rel, "deep": False,
            "summary":  fld(sh, "fields", "summary"),
            "status":   fld(sh, "fields", "status", "name"),
            "type":     fld(sh, "fields", "issuetype", "name"),
            "priority": "", "assignee": "", "resolution": "", "desc": "", "ac": []}

related, rel_thin = [], []
rel_dropped = max(0, len(rel_keys) - REL_CAP)
for k, rel, sh in rel_keys[:REL_CAP]:
    row = _shallow(k, rel, sh)
    ri = f_rel[k].result()
    if ri is None:
        rel_thin.append(k); related.append(row); continue
    rf  = ri.get("fields", {}) or {}
    rr  = ri.get("renderedFields", {}) or {}
    rnm = ri.get("names", {}) or {}
    row.update(deep=True,
               summary=rf.get("summary") or row["summary"],
               status=fld(rf, "status", "name") or row["status"],
               type=fld(rf, "issuetype", "name") or row["type"],
               priority=fld(rf, "priority", "name"),
               assignee=fld(rf, "assignee", "displayName", default="Unassigned"),
               resolution=fld(rf, "resolution", "name"))
    row["desc"] = _clip(html2text(rr.get("description")) or adf_text(rf.get("description")), REL_CHARS)
    for fid, val in rf.items():
        nm = rnm.get(fid, fid)
        if fid in ("description", "summary") or not REL_AC.search(nm) or val in (None, "", [], {}):
            continue
        txt = (field_text(val, rr.get(fid)) or "").strip()
        if txt and not template_only(txt):
            row["ac"].append((nm, _clip(txt, REL_CHARS)))
    related.append(row)

if rel_keys:
    note("Related tickets fetched", not rel_thin and not rel_dropped,
         f"{sum(1 for r in related if r['deep'])}/{len(rel_keys)} deep"
         + (f", {len(rel_thin)} unreadable ({', '.join(rel_thin[:4])})" if rel_thin else "")
         + (f", {rel_dropped} over the {REL_CAP} cap (key+status only)" if rel_dropped else ""))
related += [_shallow(k, rel, sh) for k, rel, sh in rel_keys[REL_CAP:]]

# --- 4. custom fields (AC / Notes for DEV / Impact ...) ----------------------
SYS = {"summary","issuetype","status","priority","assignee","reporter","created",
       "updated","labels","parent","subtasks","issuelinks","comment","attachment",
       "description","project","watches","worklog","votes","progress","aggregateprogress",
       "timespent","timeestimate","workratio","statuscategorychangedate","creator"}
# Parsed elsewhere in this file — the raw field is noise ("Development" = a stringified Java map; §3b owns it).
REDUNDANT = {"Development"}
custom, hidden_noise, hidden_tmpl, unparsed = [], [], [], []
for fid, val in F.items():
    name = NAMES.get(fid, fid)
    if fid in SYS or val in (None, "", [], {}) or name in REDUNDANT:
        continue
    if NOISE.match(name):
        hidden_noise.append(name); continue
    text = field_text(val, RENDERED.get(fid))
    if text is None:
        unparsed.append(f"{name} ({type(val).__name__})")   # visible loss, not a silent one
        continue
    text = text.strip()
    if not text:
        continue               # recognised and genuinely empty (e.g. an empty ADF doc)
    if template_only(text):
        hidden_tmpl.append(name); continue
    custom.append((name, text))
note("Custom fields scanned", True,
     f"{len(custom)} kept"
     + (f", {len(hidden_noise)} noise hidden" if hidden_noise else "")
     + (f", {len(hidden_tmpl)} empty template(s) hidden" if hidden_tmpl else ""))
if unparsed:
    note("Custom fields fully parsed", False,
         "unrecognised value type → dropped: " + ", ".join(sorted(unparsed)[:8]))

# --- 5. changelog ------------------------------------------------------------
# Keep meaningful edits (description / AC / custom) + reopens; status toggles and assignee moves are counted.
if f_changelog:
    try:
        full = f_changelog.result()
        if len(full) > len(histories):
            histories = full
        note("Full changelog paged", len(histories) >= cl_total, f"{len(histories)}/{cl_total} events")
    except Exception as e:
        note("Full changelog paged", False, f"{len(histories)}/{cl_total} events — {e}")
pool.shutdown(wait=True)

DONE = {"done", "closed", "resolved"}
edits, reopens, status_transitions, assignee_moves = [], [], 0, []
for h in histories:
    when = h.get("created", "")
    who  = fld(h, "author", "displayName")
    for it in h.get("items", []) or []:
        f_name = (it.get("field") or "")
        fl = f_name.lower()
        if fl == "status":
            status_transitions += 1
            if (it.get("fromString") or "").lower() in DONE:
                reopens.append((it.get("fromString") or "", it.get("toString") or "", who, when))
            continue
        if NOISE.match(f_name):
            continue
        if fl == "assignee":       # automation ping-pong → one line: count + latest move
            assignee_moves.append((it.get("fromString") or "—", it.get("toString") or "—", who, when))
            continue
        if (fl == "description" or "accept" in fl or "criteria" in fl or "note" in fl
                or fl.startswith("customfield")):
            edits.append((f_name, it.get("fromString") or "", it.get("toString") or "", who, when))
note("Changelog scanned", True,
     f"{len(histories)} events, {len(edits)} content edit(s), {len(assignee_moves)} assignee move(s), "
     f"{len(reopens)} reopen(s), {status_transitions} status toggles")

# --- 6. attachments (list only; download = download_attachments, after the parse) --------------
attachments = F.get("attachment") or []
note("Attachments listed", True, f"{len(attachments)} (downloaded after the parse)")

# --- 6b. attachment context map -----------------------------------------------
# Rendered HTML embeds attachments as .../attachment/content/<id> in document order, so WHERE each file
# is referenced and the text right before it are recoverable deterministically — a raw
# image-<date>.png name is meaningless during planning.
att_by_id = {str(a.get("id", "")): a for a in attachments}
ctx = {}       # id -> [(section, seq_in_section, snippet-before)]
order = []     # ids in first-appearance order (= reading order of the ticket)

# Every rendered text of the ticket, in reading order — shared by the context map and the design scan.
sections = [("Description", RENDERED.get("description") or "")]
sections += [(NAMES.get(fid, fid), v) for fid, v in RENDERED.items()
             if fid != "description" and isinstance(v, str) and v]
sections += [(comment_label(c), c.get("renderedBody") or "") for c in comments]

def _text_before(html_s, cut, want=120):
    # Only the tail before a reference matters: convert a growing window, not the whole prefix per ref.
    span = 2048
    while True:
        w = max(0, cut - span)
        s = w
        if w:
            j = html_s.find('>', w, cut)      # never start inside a tag
            s = j + 1 if j != -1 else w
        before = re.sub(r'\s+', ' ', html2text(html_s[s:cut])).strip()
        if w == 0 or len(before) >= want:
            return before
        span *= 4

def scan_section(section, html_s):
    if not isinstance(html_s, str) or "attachment" not in html_s:
        return
    seq, last_pos = 0, {}
    for m in re.finditer(r'attachment/(?:content/)?(\d+)', html_s):
        aid = m.group(1)
        if aid not in att_by_id:
            continue
        # an <a> wrapping an <img> yields two refs to the same file — collapse
        if aid in last_pos and m.start() - last_pos[aid] < 400:
            last_pos[aid] = m.start(); continue
        last_pos[aid] = m.start()
        seq += 1
        cut = html_s.rfind('<', 0, m.start())          # don't cut mid-tag
        before = _text_before(html_s, cut if cut != -1 else m.start())
        snippet = before[-110:].lstrip()
        if len(before) > 110:
            snippet = "…" + snippet
        ctx.setdefault(aid, []).append((section, seq, snippet))
        if aid not in order:
            order.append(aid)

for sec, html_s in sections:
    scan_section(sec, html_s)
note("Attachment context map", True, f"{len(ctx)}/{len(attachments)} referenced in ticket text")

atts_ordered = sorted(attachments,
                      key=lambda a: order.index(str(a.get("id"))) if str(a.get("id")) in order else 10_000)

# --- 6c. attachments/INDEX.md (machine columns; captions = judgment, preserved) ---
# Our own FE-impact doc (/dev-push uploads `<KEY>-FE-IMPACT.md`) is OUR output, not the ticket's context: listed,
# it showed as a pending caption and spawned jira-captions to «caption» a Markdown file (2026-11-04, ISTL-7918).
# It stays in manifest.tsv; with nothing else attached there is no INDEX.md at all.
OWN_DOC = re.compile(r'-FE-IMPACT\.md$', re.I)
idx_atts = [a for a in atts_ordered if not OWN_DOC.search(a.get("filename") or "")]
idx_path = os.path.join(OUTDIR, "attachments", "INDEX.md")
if not idx_atts and os.path.isfile(idx_path):
    os.remove(idx_path)
if idx_atts:
    captions = {}
    try:
        cur = None
        for line in open(idx_path, encoding="utf-8"):
            m = re.match(r'## \d+\. `(\d+)_', line)
            if m: cur = m.group(1)
            m = re.match(r'- caption: (.+)', line.strip())
            if m and cur and m.group(1).strip() != "_(not yet viewed)_":
                captions[cur] = m.group(1).strip()
    except FileNotFoundError:
        pass
    L = [f"# Attachments index — {KEY}", "",
         "> `referenced:` lines are MACHINE (regenerated by jira-fetch.sh; numbering = reading order of the ticket).",
         "> `caption:` is JUDGMENT — filled in by Claude after viewing the file; PRESERVED on refetch."]
    for n, a in enumerate(idx_atts, 1):
        aid = str(a.get("id", ""))
        L += ["", f"## {n}. `{aid}_{safe_name(a)}`"]
        for s, q, snip in ctx.get(aid) or []:
            L.append(f"- referenced: {s} #{q} — right after: «{snip}»")
        if aid not in ctx:
            L.append("- referenced: not embedded in any text (attached to the ticket directly)")
        fdir = os.path.join(OUTDIR, "attachments", f"{aid}_frames")
        if os.path.isdir(fdir):
            n_fr = len([x for x in os.listdir(fdir) if x.endswith(".png")])
            L.append(f"- frames: `attachments/{aid}_frames/` ({n_fr}) — Read these; the video itself is opaque")
        L.append(f"- caption: {captions.get(aid, '_(not yet viewed)_')}")
    write_atomic(idx_path, "\n".join(L) + "\n")
    note("attachments/INDEX.md written", True,
         f"{len(idx_atts)} entries, {len(captions)} caption(s) preserved")

# --- 6d. attachments/manifest.tsv — the ONE parse of attachment metadata (download_attachments reads it) ---
rows = ["# id\tfilename\tmime\tsize\tcontent-url  ·  generated "
        + datetime.now(timezone.utc).isoformat(timespec="seconds") + " by jira-fetch.sh"]
for a in atts_ordered:
    rows.append("\t".join([str(a.get("id", "")), safe_name(a),
                           re.sub(r'\s', ' ', a.get("mimeType", "") or ""),
                           str(a.get("size", "")), a.get("content", "") or ""]))
write_atomic(os.path.join(OUTDIR, "attachments", "manifest.tsv"), "\n".join(rows) + "\n")
note("attachments/manifest.tsv written", True, f"{len(atts_ordered)} row(s)")

# --- 7. description text -----------------------------------------------------
desc = html2text(RENDERED.get("description"), F.get("description")) or adf_text(F.get("description")).strip()

# --- 8. informal mention scan ------------------------------------------------
# Only known project prefixes (this KEY's + the formal links' + the site's project keys): a bare
# `[A-Z]+-\d+` also matches Google Ads ids (AW-848586815), UTF-8, SHA-256 … — and the ≤6-digit cap
# keeps a 9-digit id out even if its prefix ever became a project key.
formal = {parent.get("key")} | {s.get("key") for s in subtasks} | {fld(l, "outwardIssue", "key") or fld(l, "inwardIssue", "key") for l in links}
formal = {k for k in formal if k}
try: site_keys = f_projects.result()
except Exception: site_keys = set()
prefixes = {KEY.rsplit("-", 1)[0]} | {k.rsplit("-", 1)[0] for k in formal} | site_keys
MENTION = re.compile(r'\b(?:' + "|".join(map(re.escape, sorted(prefixes))) + r')-\d{1,6}\b')
mentions = set()
for txt in [desc] + [comment_text(c) for c in comments]:
    for m in MENTION.findall(txt or ""):
        if m != KEY and m not in formal:
            mentions.add(m)
note("Informal mention scan", True, f"{len(mentions)} candidate(s)"
     + ("" if site_keys else " · site project keys unavailable — only this KEY's + linked prefixes"))

# --- 8b. design links (Figma) ------------------------------------------------
# /dev-design branches on "is there a figma link WITH a node-id" — a FACT here, not a regex over prose.
# hrefs come from the raw HTML too, so a smart-link card (no visible URL) is still found.
URL_RE = re.compile(r'https?://[^\s"\'<>)\]]+')
def urls_in(html_s):
    if not isinstance(html_s, str) or not html_s:
        return []
    out = [html.unescape(m.group(1)) for m in re.finditer(r'href=["\']([^"\']+)["\']', html_s)]
    return out + [html.unescape(u) for u in URL_RE.findall(html2text(html_s))]

design = {}                                   # url -> (node-id, first section seen in)
for sec, html_s in sections:
    for u in urls_in(html_s):
        if "figma.com" not in u:
            continue
        u = u.rstrip(".,);")
        if u not in design:
            nm = re.search(r'[?&]node[-_]id=([^&\s]+)', u)
            design[u] = (nm.group(1) if nm else "", sec)
node_scoped = sum(1 for n, _ in design.values() if n)
note("Design links scanned", True,
     f"{len(design)} figma link(s), {node_scoped} node-scoped")

# --- 9. deterministic delta vs the previous fetch ----------------------------
state = {
    "layer": LAYER,
    "status": status,
    "updated": F.get("updated") or "",
    "description": fp(desc),
    "comments": {str(c.get("id")): fld(c, "author", "displayName") for c in comments},
    "comment_fp": {str(c.get("id")): fp(c.get("updated") or "") for c in comments},
    "attachments": {str(a.get("id")): a.get("filename", "") for a in attachments},
    "custom": {name: fp(text) for name, text in custom},     # already noise-filtered
    "reopens": len(reopens),
    "prs": {str(p.get("id") or p.get("name", "")): (p.get("status") or "") for p in prs},
    # A blocker moving to Done is news here even when this issue's `updated` never moved — it surfaces
    # on the next real fetch, not on a --probe (the probe keys off the MAIN issue).
    "related": {r["key"]: (r["status"] or "") for r in related},
}

delta = []
if prev:
    by_id = {str(c.get("id")): c for c in comments}
    p_com = prev.get("comments") or {}
    for cid in state["comments"]:
        if cid not in p_com:
            c = by_id.get(cid) or {}
            delta.append(f"🆕 **new comment** by {fld(c,'author','displayName')} *({day(c.get('created'))})*")
    p_cfp = prev.get("comment_fp")             # absent = the baseline predates edit tracking
    if isinstance(p_cfp, dict):
        for cid, hh in state["comment_fp"].items():
            if cid in p_cfp and p_cfp[cid] != hh:
                c = by_id.get(cid) or {}
                delta.append(f"✏️ comment edited by {fld(c,'author','displayName')} *({day(c.get('updated'))})*")
    gone = [cid for cid in p_com if cid not in state["comments"]]
    if gone:
        delta.append(f"➖ {len(gone)} comment(s) deleted since last fetch")
    if state["reopens"] > (prev.get("reopens") or 0):
        delta.append(f"🔁 **REOPENED** since last fetch (+{state['reopens'] - (prev.get('reopens') or 0)})")
    if prev.get("status") and prev["status"] != status:
        delta.append(f"🔀 status: {prev['status']} → **{status}**")
    if prev.get("description") and prev["description"] != state["description"]:
        delta.append("✏️ **description edited**")
    p_cf = prev.get("custom") or {}
    for name, hh in state["custom"].items():
        if name not in p_cf:
            delta.append(f"➕ new field: **{name}**")
        elif p_cf[name] != hh:
            delta.append(f"✏️ **field edited: {name}**")
    for name in p_cf:
        if name not in state["custom"]:
            delta.append(f"➖ field cleared: **{name}**")
    p_att = prev.get("attachments") or {}
    for aid, fn in state["attachments"].items():
        if aid not in p_att:
            delta.append(f"📎 new attachment: `{aid}_{fn}`")
    for aid, fn in p_att.items():
        if aid not in state["attachments"]:
            delta.append(f"➖ attachment removed: `{aid}_{fn}`")
    p_pr = prev.get("prs") or {}
    for pid, st in state["prs"].items():
        if pid not in p_pr:
            delta.append(f"🔗 new PR {pid} ({st})")
        elif p_pr[pid] != st:
            delta.append(f"🔗 PR {pid}: {p_pr[pid]} → **{st}**")
    p_rel = prev.get("related") or {}
    rel_by_key = {r["key"]: r for r in related}
    for rk, st in state["related"].items():
        if rk not in p_rel:
            r = rel_by_key.get(rk) or {}
            delta.append(f"🔗 new related: **{r.get('rel','link')}** `{rk}` — {r.get('summary','')} *({st})*")
        elif p_rel[rk] != st:
            r = rel_by_key.get(rk) or {}
            delta.append(f"🔗 `{rk}` ({r.get('rel','related')}): {p_rel[rk]} → **{st}**")
    for rk in p_rel:
        if rk not in state["related"]:
            delta.append(f"➖ related link removed: `{rk}`")
    note("Delta vs previous fetch", True, f"{len(delta)} change(s) vs the previous fetch")
else:
    note("Delta vs previous fetch", True, "first fetch — no baseline yet")

# ============================ EMIT MACHINE ticket.md =========================
# `## ` headings are the slice boundaries jira-slice.sh reads — rename one only together with it.
now = datetime.now(timezone.utc).isoformat(timespec="seconds")
P = print
P(f"""---
ticket: {KEY}
type: {itype}
generated: {now}
source: jira-fetch.sh
schema: 1
layer: {LAYER}
section: machine
---

# {KEY} — {summary}

🔗 {BASE}/browse/{KEY}

**Type:** {itype}  |  **Status:** {status}  |  **Priority:** {prio}
**Assignee:** {assignee}  |  **Reporter:** {reporter}
**Created:** {created}  |  **Updated:** {updated}  |  **Labels:** {", ".join(labels) or "—"}""")

if parent.get("key"):
    P(f"**Parent:** `{parent['key']}` — {fld(parent,'fields','summary')}")

# Delta first — on a re-run it is the only part that is news.
if prev:
    P("\n## 🆕 Delta\n")
    for d in delta or ["_Nothing material changed (volatile fields ignored)._"]:
        P(f"- {d}" if delta else d)

P("\n## Description\n")
P(desc or "_(empty)_")

if design:
    P("\n## Design links (Figma)\n")
    for u, (nid, sec) in design.items():
        if nid:
            P(f"- 🎯 **node-scoped** (`node-id={nid}`) — {u}  ·  *{sec}*")
        else:
            P(f"- ▲ file-only (no `node-id`) — {u}  ·  *{sec}*")
    if not node_scoped:
        P("\n> ▲ No node-scoped link — ask the user for one; do NOT fetch a whole file.")

if custom:
    P("\n## Custom fields (AC / Notes for DEV / Impact / etc.)\n")
    for name, text in custom:
        P(f"### {name}\n{text}\n")

if related:
    P("\n## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)\n")
    # Scan line first: the whole neighbourhood in one glance. The relation word speaks the working
    # language; anything Jira invents that isn't in the map falls through untranslated.
    REL_UA = {"parent": "батьківський", "sub-task": "сабтаск",
              "blocks": "блокує", "is blocked by": "заблокований",
              "relates to": "пов'язаний", "duplicates": "дублює",
              "is duplicated by": "дублюється", "causes": "спричиняє",
              "is caused by": "спричинений", "clones": "клонує",
              "is cloned by": "клонований", "parent of": "батьківський для",
              "child of": "дочірній до", "split to": "розділений на",
              "split from": "виділений з"}
    def rel_ua(x):
        return REL_UA.get((x or "").strip().lower(), x or "пов'язаний")
    for r in related:
        done = "✓" if (r["resolution"] or (r["status"] or "").lower() in
                       ("done", "closed", "resolved", "released")) else "·"
        P(f"- {done} **{rel_ua(r['rel'])}** `{r['key']}` — {r['summary']} *({r['status'] or '?'})*")
    for r in related:
        if not (r["desc"] or r["ac"]):
            continue                     # nothing beyond the scan line — don't pad the file
        P(f"\n### `{r['key']}` — {r['summary']}\n")
        meta = [f"**{rel_ua(r['rel'])}**", r["type"], r["status"] or "?"]
        if r["priority"]:   meta.append(f"пріоритет {r['priority']}")
        if r["assignee"]:   meta.append(r["assignee"])
        if r["resolution"]: meta.append(f"резолюція: {r['resolution']}")
        P("  |  ".join(x for x in meta if x))
        if r["desc"]:
            P(f"\n{r['desc']}")
        for nm, txt in r["ac"]:
            P(f"\n**{nm}:**\n{txt}")
    if rel_thin:
        P(f"\n> ▲ не читається (немає прав / видалено): {', '.join(f'`{k}`' for k in rel_thin)}")
    if rel_dropped:
        P(f"\n> ▲ ще {rel_dropped} зв'язаних тікет(ів) поза лімітом {REL_CAP} — лише рядок "
          f"переліку. Підняти: `JIRA_RELATED_CAP=<n>`.")

if remote:
    P("\n## Remote links (Confluence / external specs)\n")
    for r in remote:
        o = r.get("object") or {}
        P(f"- [{o.get('title','link')}]({o.get('url','')})")

if prs or branches:
    P("\n## Development (PRs / branches — Jira dev panel)\n")
    for p in prs:
        src, dst = fld(p, "source", "branch"), fld(p, "destination", "branch")
        P(f"- **{p.get('id','?')}** `{p.get('status','?')}` — {p.get('name','')}")
        tail = f"  - {p.get('url','')}"
        if src or dst: tail += f"  ·  `{src}` → `{dst}`"
        if p.get("lastUpdate"): tail += f"  ·  updated {day(p.get('lastUpdate'))}"
        P(tail)
    for b in branches:
        P(f"- branch `{b.get('name','')}` — {fld(b,'repository','name')}")

if attachments:
    P("\n## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)\n")
    for a in atts_ordered:
        aid = str(a.get("id", ""))
        refs = ctx.get(aid)
        where = "; ".join(f"{s} #{q}" for s, q, _ in refs) if refs else "not embedded (attached directly)"
        P(f"- `{aid}` {safe_name(a)} — {a.get('mimeType','')} — {a.get('size','?')} B — {where}")

if edits or reopens or status_transitions or assignee_moves:
    P("\n## Change history (relevant edits — raw facts, judge freshness in analysis)\n")
    for frm, to, who, when in reopens:
        P(f"- 🔁 **REOPENED** {frm} → {to} by {who} *({day(when)})*")
    for f_name, frm, to, who, when in edits:
        P(f"- **{f_name}** edited by {who} *({day(when)})*")
        if frm: P(f"  - before: {frm[:300]}")
        if to:  P(f"  - after:  {to[:300]}")
    if assignee_moves:
        lf, lt, lw, lwhen = max(assignee_moves, key=lambda x: x[3] or "")   # ISO sorts
        P(f"- 👤 assignee changed {len(assignee_moves)}× — latest {lf} → **{lt}** by {lw} *({day(lwhen)})*")
    if status_transitions:
        # no leading blank line when nothing was printed above — a bare heading followed by a gap
        P(("\n" if (edits or reopens or assignee_moves) else "")
          + f"_Status: {status_transitions} workflow transition(s), {len(reopens)} reopen(s). Toggles omitted as noise._")

if mentions:
    P("\n## Informal ticket mentions (not formal links)\n")
    for m in sorted(mentions): P(f"- `{m}`")

P("\n## Comments (chronological, full — raw)\n")
if not comments:
    P("_(none)_")
for c in comments:
    P(f"- **{fld(c, 'author', 'displayName')}** *({day(c.get('created'))})*: {comment_text(c)}")

P("\n## Fetch completeness (self-check — deterministic)\n")
for label, ok, detail in completeness:
    mark = "x" if ok else " "
    P(f"- [{mark}] {label}" + (f" — {detail}" if detail else ""))
if any(not ok for _, ok, _ in completeness):
    P("\n> 🔴 Incomplete fetch — see unchecked items above.")

# --- 10. new delta baseline (staged; bash promotes it only after ticket.md lands) ---
try:
    with open(os.environ["JIRA_STATE_TMP"], "w", encoding="utf-8") as fh:
        json.dump(state, fh, ensure_ascii=False, indent=1, sort_keys=True)
except Exception as e:
    sys.stderr.write(f"WARN: could not stage {STATE_PATH}: {e}\n")
PY

mv "$TMP" "$OUT"
# The baseline advances ONLY once the markdown it describes is in place — otherwise the next run
# would compute its delta against a fetch the user never saw.
[[ -s "$STATE_TMP" ]] && mv "$STATE_TMP" "$OUTDIR/.ticket-state.json"
echo "→ wrote $OUT" >&2
download_attachments
