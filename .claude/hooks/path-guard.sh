#!/usr/bin/env bash
# path-guard.sh — PreToolUse(Write|Edit|NotebookEdit|Bash): the files only one writer may touch.
#
#   work/<KEY>/state.md   — written ONLY by scripts/state-log.sh. A direct append (`echo … >>`, an
#                           Edit, `python3 -c "open(…,'a')"`) is how an agent approves its own gate,
#                           and until 2026-10-09 nothing mechanical stopped it (CLAUDE.md promised a
#                           hook; only the auto-mode classifier stood there, and it is not a rule).
#   specs/<cap>/spec.md   — the living spec, written ONLY while /dev-close is the running phase
#                           (after its diff gate). Any other phase or an ad-hoc session is read-only.
#   rm -rf work/<KEY>     — a SHIPPED ticket's work dir goes only after `history.sh archive <KEY>` put the
#                           round into .claude/history/<KEY>/ (QA tests dev after the teardown; a return
#                           is analysed from that snapshot). "Archived" = a round.md whose `ships:` equals
#                           the `ship done:` count in state.md. A ticket that never shipped is free.
#   the enforcement layer — .claude/hooks/*, .claude/settings.local.json, scripts/hooks-contract-test.sh
#                           change only when a TYPED prompt of this session asks for it (names the file,
#                           says hook / хук / settings.local / permission / дозвол / doctor, or ran
#                           /doctor or /dev-retro). The OS is developed through Claude, so this is a
#                           consent check for the session, not a lock. A bare «settings» / «налаштування»
#                           no longer counts (2026-10-16): a ticket about a settings page unlocked the hooks.
#
# A path is judged as the filesystem will resolve it (2026-10-16 audit): a Write/Edit path is normalised
# (`…/K/./state.md`, `…/x/../state.md`, a symlink); in a Bash call `NAME=value` assignments the same
# command makes are substituted (`F=…/state.md; echo x >> $F`) and a relative word is resolved against
# the directory the segment runs in (`cd …/work/K && echo x >> state.md`).
# A Bash call is judged per command segment (split on ; & | and newlines): the segment must NAME the
# guarded file AND carry a write (a redirection, tee, sed -i, cp/mv/ln, rm, truncate, an interpreter,
# git checkout/restore). Reads (`cat`, `grep`, `sed -n`, `diff`, a `state-log.sh … line "…"` whose
# note mentions the path) pass. "Running phase" = the last phase launch in this session's transcript
# (a Skill tool_use outside a sidechain, or a typed `<command-name>/dev-…`) is dev-close.
#
# Fail-OPEN when the call names no guarded file or the input cannot be parsed (never brick a session).
# Fail-CLOSED (exit 2) when it names one and python3 is missing or the judge crashes: a wrong block
# costs one command, a wrong pass costs the gate model. Judges TEXT (+ two stats for the rm rule), never
# runs anything. Fixtures (both directions): scripts/hooks-contract-test.sh — run it after any edit.
set -uo pipefail

INPUT=$(cat)
# Cheap pre-filter: nothing guarded is named → not our business, no python fork.
printf '%s' "$INPUT" | grep -Eq '(state|spec)\.md|ac-runs\.md|check\.md|e2e-runs\.tsv|\.claude/work/|\.claude/hooks/|settings\.local\.json|hooks-contract-test|spec[-_]sync\.(sh|py)' || exit 0
if ! command -v python3 >/dev/null 2>&1; then
  printf 'path-guard: python3 is missing — refusing a call that names a guarded file (fail closed). Ask the user.\n' >&2
  exit 2
fi
export PG_ROOT="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)}"

printf '%s' "$INPUT" | python3 -c '
import sys, json, re, os, glob

try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)                                   # cannot tell what this is → fail open
tool = str(d.get("tool_name") or "")
ti = d.get("tool_input") or {}
if not isinstance(ti, dict):
    sys.exit(0)
ROOT = os.environ.get("PG_ROOT") or ""
tp = str(d.get("transcript_path") or "")
CWD = str(d.get("cwd") or ROOT or os.getcwd())

PHASES = {"dev-research","dev-workspace","dev-plan","dev-specs","dev-implement","dev-e2e",
          "dev-review","dev-push","dev-impact","dev-merge","dev-spec-sync","dev-close","dev-retro"}
# path shapes, absolute or relative, with or without the .claude/ prefix
STATE = re.compile(r"(^|[\s/\"\x27=(])(\.claude/)?work/[A-Za-z0-9_.-]+/state\.md(\b|$)")
SPEC  = re.compile(r"(^|[\s/\"\x27=(])(\.claude/)?specs/[A-Za-z0-9_.-]+/spec\.md(\b|$)")
# the proof ledgers: a criterion is done by the script that ran it, never by a hand-written line
PROOF = re.compile(r"(^|[\s/\"\x27=(])(\.claude/)?work/[A-Za-z0-9_.-]+/(ac-runs\.md|check\.md|e2e-runs\.tsv)(\b|$)")
OSF   = re.compile(r"(^|[\s/\"\x27=(])\.claude/(hooks/[A-Za-z0-9_.-]+\.sh|settings\.local\.json|scripts/hooks-contract-test\.sh)(\b|$)")
WORKDIR = re.compile(r"(^|[\s\"\x27=])(?:[^\s\"\x27]*/)?\.claude/work/([A-Z][A-Z0-9]+-\d+)/?(?=[\s\"\x27;&|)]|$)")
WRITE = re.compile(r"(\bsed\s+(-[a-zA-Z]*i|--in-place)|\bpython3?\b|\bnode\b|\bperl\b|\bruby\b"
                   r"|\bgit\b[^\n]*\b(checkout|restore)\b)")
# a redirection counts only OUTSIDE quotes: `awk "(getline l < F)>0" <test>` reads the test
REDIR = re.compile(r">{1,2}")
QUOTED = re.compile(r"\x22(?:[^\x22\\]|\\.)*\x22|\x27[^\x27]*\x27")
# a writing VERB counts only at command position in its segment (after VAR=, sudo, env, timeout N):
# `grep -n "^rm -rf" <hook>` names rm inside a pattern and writes nothing. A copy writes only its TARGET —
# the last argument — so `cp <hook> <scratch>` is a read of the hook (2026-10-16 replay: 4 false blocks).
VERB = re.compile(r"^\s*(?:[A-Za-z_][A-Za-z0-9_]*=\S*\s+|(?:sudo|env|nice|nohup|command|exec)\s+|timeout\s+\S+\s+)*"
                  r"(tee|cp|mv|ln|install|rsync|truncate|rm|dd|sponge)\b")
COPY = {"cp", "ln", "install", "rsync"}

def writes(seg, res, pat, nq):
    """Does this segment write the file `pat` names? seg = dequoted text, res = with paths resolved,
    nq = the segment with its quoted spans blanked."""
    if WRITE.search(seg) or REDIR.search(nq):
        return True
    m = VERB.match(res)
    if not m:
        return False
    if m.group(1) in COPY:
        args = [w for w in res.split()[1:] if not w.startswith("-")]
        return bool(args) and bool(pat.search(" " + args[-1]))
    return True
CONSENT = re.compile(r"(hook|хук|settings\.local|settings\.json|permission|дозвол|doctor|path-guard|contract|<command-name>/(doctor|dev-retro)</command-name>)", re.I)

STATE_WHY = ("work/<KEY>/state.md is written ONLY by `bash .claude/scripts/state-log.sh <KEY> start | begin <token> | "
             "line \"<text>\" | approve <token>`. A direct write is a self-approved gate. Use the script; if it refuses "
             "the line, the grammar is right — STOP and ask the user, never rephrase the write.")
SPEC_WHY  = ("specs/<capability>/spec.md is the living spec, written ONLY by /dev-close after its diff gate. "
             "Outside that phase it is read-only: put the change in work/<KEY>/scenarios.md as an ADDED/MODIFIED/REMOVED "
             "delta and let the sync fold it in — or STOP and ask the user.")
PROOF_WHY = ("work/<KEY>/ac-runs.md and check.md are written ONLY by `fe-check.sh` (ac <n> · suite · gate), and "
             "e2e-runs.tsv ONLY by `e2e.sh run` from Playwright\x27s report: a line written by hand is a verdict nobody ran. "
             "Run the script; if it says FAIL, the code is not done — STOP and ask the user, never write the line.")
RM_WHY    = ("a SHIPPED ticket\x27s work dir is deleted only after `bash .claude/scripts/history.sh archive <KEY>` answered "
             "ARCHIVED (QA tests dev after the teardown; a return is analysed from that snapshot). Run the archive first, "
             "then delete — or STOP and ask the user.")
OS_WHY    = ("the hooks, settings.local.json and hooks-contract-test.sh are the enforcement layer: they change only when "
             "a message the user typed in this session asks for it (name the file, or say hook / settings.local / permission / doctor). "
             "STOP and ask the user; never rewrite a guard to get past it.")

def block(what, why):
    sys.stderr.write("path-guard: refused — %s.\n%s\n" % (what, why))
    sys.exit(2)

def scan_transcript(tp):
    """(last phase launch, consent text) for this session; (None, "") without a transcript.
    Consent text = every TYPED prompt of the session joined (a /doctor or /dev-retro run, or a message
    naming hooks/settings.local, grants it for the whole session — the work spans many turns)."""
    last, prompt = None, ""
    try:
        with open(tp, encoding="utf-8", errors="replace") as f:
            for ln in f:
                try:
                    e = json.loads(ln)
                except Exception:
                    continue
                if not isinstance(e, dict) or e.get("isSidechain"):
                    continue
                # only what the person typed counts: a skill body, a subagent report or a summary is an
                # isMeta / non-human user entry (a /dev-serve body naming hooks must not grant consent)
                org = e.get("origin")
                if e.get("type") == "user" and (e.get("isMeta") or e.get("isCompactSummary")
                                                or (isinstance(org, dict) and org.get("kind") not in (None, "human"))):
                    continue
                m = e.get("message") or {}
                c = m.get("content") if isinstance(m, dict) else None
                if e.get("type") == "assistant" and isinstance(c, list):
                    for b in c:
                        if isinstance(b, dict) and b.get("type") == "tool_use" and b.get("name") == "Skill":
                            s = str((b.get("input") or {}).get("skill") or "").strip().lstrip("/")
                            if s in PHASES:
                                last = s
                elif e.get("type") == "user":
                    if isinstance(c, str):
                        txt, typed = c, True
                    elif isinstance(c, list):
                        typed = not any(isinstance(x, dict) and x.get("type") == "tool_result" for x in c)
                        txt = " ".join(str(x.get("text", "")) for x in c if isinstance(x, dict) and x.get("type") == "text")
                    else:
                        txt, typed = "", False
                    for mm in re.findall(r"<command-name>/?(dev-[a-z-]+)</command-name>", txt):
                        if mm in PHASES:
                            last = mm
                    if typed and txt.strip():
                        prompt += "\n" + txt[:4000]
    except Exception:
        return None, ""
    return last, prompt

_scan = None
def scanned():
    global _scan
    if _scan is None:
        _scan = scan_transcript(tp)
    return _scan

def spec_sync_running():
    return scanned()[0] == "dev-close"

def consent_for(path_text):
    """A prompt the user typed in this session names the file or the subject."""
    prompt = scanned()[1]
    if not prompt:
        return False
    base = os.path.basename(path_text.rstrip("/"))
    return bool(CONSENT.search(prompt) or (base and base in prompt))

def archived(key):
    """True unless the ticket shipped and no history round is THIS run with that ship count: a round is
    (origin, ships) as history.py writes it, so a returned ticket\x27s fresh run that shipped once is not
    covered by the first run r1 that also says `ships: 1`."""
    st = os.path.join(ROOT, ".claude", "work", key, "state.md")
    try:
        txt = open(st, encoding="utf-8", errors="replace").read()
    except Exception:
        return True                               # no state.md → nothing to archive
    ships = len(re.findall(r"^ship done:", txt, re.M))
    if ships == 0:
        return True                               # never shipped → free
    # the run origin, as history.py reads it: the first `run start:` ISO, else the first ISO at all
    iso = r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:Z|[+-]\d{2}:?\d{2})?"
    om = re.search(r"^run start:.*?(" + iso + ")", txt, re.M) or re.search("(" + iso + ")", txt)
    origin = om.group(1) if om else ""
    for rm in glob.glob(os.path.join(ROOT, ".claude", "history", key, "r*", "round.md")):
        try:
            head = open(rm, encoding="utf-8", errors="replace").read(2000)
        except Exception:
            continue
        m = re.search(r"^ships:\s*(\d+)", head, re.M)
        o = re.search(r"^origin:\s*(\S+)", head, re.M)
        if m and int(m.group(1)) == ships and (o is None or o.group(1) == origin):
            return True
    return False

def substitute(text):
    """`NAME=value` assignments the command makes, substituted where `$NAME` / `${NAME}` is used."""
    vals = {}
    for m in re.finditer(r"(^|[;&|(\s])(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(\x22[^\x22]*\x22|\x27[^\x27]*\x27|[^\s;&|]*)", text):
        v = m.group(3)
        if v[:1] in "\x22\x27":
            v = v[1:-1]
        if "$(" not in v and "`" not in v:
            vals[m.group(2)] = v
    for k in sorted(vals, key=len, reverse=True):
        text = re.sub(r"\$\{" + k + r"\}|\$" + k + r"(?![A-Za-z0-9_])", lambda _m, v=vals[k]: v, text)
    return text

def resolved(seg, cwd):
    """The segment with every relative word that has a slash-free or dotted path shape resolved against
    the directory it runs in, so `state.md` after `cd …/work/K` reads as …/work/K/state.md."""
    out = []
    for w in seg.split():
        if w.startswith(("/", "-", "$", "~")) or "=" in w or not re.search(r"\.(md|sh|json)$|^\.\.?(/|$)", w):
            out.append(w)
        else:
            out.append(os.path.normpath(os.path.join(cwd, w)))
    return " ".join(out)

if tool in ("Write", "Edit", "MultiEdit", "NotebookEdit"):
    raw = str(ti.get("file_path") or ti.get("notebook_path") or "").replace("\\", "/")
    cands = [raw]
    if raw:
        full = raw if os.path.isabs(raw) else os.path.join(CWD, raw)
        cands += [os.path.normpath(full), os.path.realpath(full)]
    for fp in cands:
        if STATE.search(fp):
            block("%s on %s" % (tool, raw), STATE_WHY)
        if PROOF.search(fp):
            block("%s on %s" % (tool, raw), PROOF_WHY)
        if SPEC.search(fp) and not spec_sync_running():
            block("%s on %s outside /dev-close" % (tool, raw), SPEC_WHY)
        if OSF.search(fp) and not consent_for(fp):
            block("%s on %s without the user asking for it" % (tool, raw), OS_WHY)
    sys.exit(0)

if tool == "Bash":
    cmd = str(ti.get("command") or "").replace("\\\n", " ")
    # redirections that write nothing (`2>&1`, `>/dev/null`) go BEFORE the split, or `2>&1` splits into a
    # `2>` that reads as a write
    base = re.sub(r"[0-9]?>{1,2}\s*/dev/null|&>\s*/dev/null|[0-9]?>&[0-9-]", " ", substitute(cmd))
    deq = base.replace("\"", "").replace("\x27", "")
    # each segment paired with the directory it runs in: a `cd <dir>` moves it for the segments after it
    segs, cwd = [], CWD
    for qseg in re.split(r"[;&|]+|\n", base):
        seg = qseg.replace("\"", "").replace("\x27", "")
        nq = QUOTED.sub(" ", qseg)
        m = re.match(r"\s*cd\s+(\S+)\s*$", seg)
        if m:
            t = m.group(1)
            cwd = os.path.normpath(t if os.path.isabs(t) else os.path.join(cwd, os.path.expanduser(t)))
        segs.append((seg, resolved(seg, cwd), nq))
    whole = " ".join(r for _, r, _ in segs)
    for pat, name, why, gate in ((STATE, "state.md", STATE_WHY, None), (PROOF, "a proof ledger", PROOF_WHY, None), (SPEC, "spec.md", SPEC_WHY, "sync"), (OSF, "the enforcement layer", OS_WHY, "consent")):
        if not pat.search(whole):
            continue
        for seg, res, nq in segs:
            if pat.search(res) and writes(seg, res, pat, nq):
                if gate == "sync" and spec_sync_running():
                    continue
                if gate == "consent" and consent_for(pat.search(res).group(0)):
                    continue
                block("a Bash write to %s (%s)" % (name, seg.strip()[:90]), why)
    # `spec-sync.sh <KEY> apply` writes every planned spec.md itself, so the command never names one —
    # the same rule by its verb: apply only while /dev-close runs (plan is a read, it passes). Any
    # launcher (`sh`, `bash -x`, `timeout 60 …`, `python3 -I -u`), a real KEY or a `$VAR` for it — but not
    # the `<KEY>` placeholder, so prose that documents the call (a skill edit) is not a run
    # Judged on the command minus its text: a data heredoc body (`cat > f <<EOF … EOF`) and every quoted
    # string that holds a space (a commit message) are dropped, so a note that names a real KEY is no run.
    run_txt, skip = [], None
    for ln in cmd.split("\n"):
        if skip is not None:
            if ln.strip() == skip:
                skip = None
            continue
        hm = re.search(r"\b(cat|tee)\b[^\n]*<<-?\s*[\x27\x22]?([A-Za-z_]\w*)[\x27\x22]?", ln)
        if hm:
            skip = hm.group(2)
        run_txt.append(ln)
    run_txt = re.sub(r"\x22[^\x22]*\s[^\x22]*\x22|\x27[^\x27]*\s[^\x27]*\x27", " ", "\n".join(run_txt)).replace("\x22", "").replace("\x27", "")
    for seg in re.split(r"[;&|]+|\n", run_txt):
        if re.search(r"spec[-_]sync\.(sh|py)\s+(-\S+\s+)*([A-Z][A-Z0-9]+-\d+|\$\{?[A-Za-z_0-9][A-Za-z0-9_]*\}?)\s+apply\b", seg) and not spec_sync_running():
            block("spec-sync apply outside /dev-close (%s)" % seg.strip()[:90], SPEC_WHY)
    # rm -r of a shipped ticket\x27s work dir before its round was archived
    for seg, res, _ in segs:
        if not re.search(r"(^|\s)rm\s", seg) or not re.search(r"\s(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)(\s|$)", seg):
            continue
        for m in WORKDIR.finditer(seg + " " + res):
            key = m.group(2)
            if not archived(key):
                block("rm -r of .claude/work/%s before `history.sh archive %s`" % (key, key), RM_WHY)
sys.exit(0)
'
rc=$?
case $rc in 0|2) exit $rc ;; esac
printf 'path-guard: the judge crashed (rc=%s) on a call naming a guarded file — refusing (fail closed). Ask the user.\n' "$rc" >&2
exit 2
