#!/usr/bin/env bash
# phase-launch-guard.sh — PreToolUse(Skill): a phase command may be launched by the model ONLY from
# the user's answer in the phase's closing selector (exit 2 otherwise → Claude self-corrects).
#
# WHY. Until 2026-09-08 the phase commands (+ /dev-spec-sync, now /dev-close) carried `disable-model-invocation`,
# so "a command is a PERMISSION" was enforced by the harness: only a typed `/dev-…` could start a
# phase. The flag also made the closing selector a dead end — a skill the model cannot invoke cannot be
# picked from a menu. The flag is gone and THIS hook is the permission now: `Skill(dev-<phase>)` is
# allowed iff, in the CURRENT turn (after the user's last typed prompt), the most recent
# AskUserQuestion answer is a label naming `/dev-<phase> <KEY>` — a launch option such as
# «Затвердити → /dev-implement ISTL-7398» or «Далі → /dev-plan ISTL-7398» — and no phase command has
# been launched from that answer yet. When the call's options are in the transcript, the answer must BE
# one of the LAST question's offered labels; free text ("Other") counts only when it is nothing but a
# bare command (`/dev-plan ISTL-7398`), i.e. the same as typing it — «не запускай /dev-push …» is not.
# A human still authorizes every phase; they pick it instead of typing it.
#
# Design: fail-OPEN when the call is not a phase Skill or the input is unparseable (never brick a
# session); fail-CLOSED once it IS a phase Skill and the answer cannot be proven (no transcript,
# unknown transcript shape, stale answer from an earlier turn). A wrong block costs one typed command;
# a wrong pass costs the whole flow's permission model. Only the answer LABELS count — the question
# text carries the phase report, which may name the very command the user declines. An unanswered last
# question is the stop option, even when an earlier dispute in the same call was answered.
# THE one automatic link (2026-10-17, the six-step flow): `/dev-implement` → `/dev-review`. Implement has
# no gate; it writes `implement done (clean): …` and launches Review itself. Allowed iff the pick (or the
# typed command) named `/dev-implement`, it was launched since, and the KEY's state.md shows that line
# as its LAST phase line. A background task finishing (a workflow, an agent) is a `user` entry with
# origin.kind = task-notification: no person spoke, so it is no turn boundary (ISTL-7787: the guard
# read it as one and refused every chain link after a background agent).
# THE auto links (2026-10-20, user: «гейти тільки коли справді незрозуміло»): a gate whose phase found nothing to
# ask is recorded by `state-log.sh auto` and the phase launches the next step itself — review `gate: auto-fix` → /dev-implement · review `gate: approved … · auto` →
# /dev-push (only `--push`; push still asks before anything leaves the machine). The plan link was removed 2026-11-01:
# the plan gate is the understanding check, always the person's (a legacy `plan gate: approved … · auto` line links nothing). Each holds only while that auto
# line is the KEY's LAST phase line and the KEY's last phase launch in this session was the phase that wrote it.
# Fixtures: scripts/health/hooks-contract-test.sh (both directions). No jq (uses python3).
set -uo pipefail

INPUT=$(cat)
# Fail-CLOSED without a judge: a phase launch cannot be proven when python3 is missing. The bash
# pre-check names the same 8 phases as PHASES below, so a non-phase Skill still passes (fail open).
PHASE_RE='"skill"[[:space:]]*:[[:space:]]*"/?dev-(research|plan|implement|review|push|merge|close|retro)"'
if ! command -v python3 >/dev/null 2>&1; then
  if printf '%s' "$INPUT" | grep -Eq "$PHASE_RE"; then
    printf 'phase-launch-guard: python3 is missing — refusing a phase launch (fail closed). Let the user type the command.\n' >&2
    exit 2
  fi
  exit 0
fi
printf '%s' "$INPUT" | PLG_SELF="${BASH_SOURCE[0]}" python3 -c '
import sys, json, os, re

PHASES = {"dev-research","dev-plan","dev-implement","dev-review","dev-push","dev-merge","dev-close","dev-retro"}
KEY_RE = re.compile(r"\b[A-Z][A-Z0-9]+-\d+\b")

def block(reason, skill, args):
    sys.stderr.write(
        "phase-launch-guard: refused to launch /%s %s.\nReason: %s\n"
        "Phase commands are launched by the human only: present the phase selector "
        "(AskUserQuestion whose last question offers a «… → /%s <KEY>» option) and launch from that answer, or let the "
        "user type the command. Never retry this call as-is.\n" % (skill, args, reason, skill))
    sys.exit(2)

TOKENS = {"research","analyze","workspace","plan","certify","implement","review","check","verify","ship",
          "report-back","merge","retro"}
WORK = os.environ.get("PLG_WORK_DIR") or os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(os.environ.get("PLG_SELF", ".")))), "work")

CHAIN = ["dev-implement", "dev-review"]
CHAIN_TOK = {"dev-implement": "implement"}

def clean_before(skill, args):
    # the last phase line of the KEY (any token line: started, done, gate) is the clean done of the chain
    # phase before `skill` — a started / done / gate line of any later phase ends the chain
    keys = KEY_RE.findall(args)
    if not keys or skill not in CHAIN[1:]:
        return False
    tok = CHAIN_TOK[CHAIN[CHAIN.index(skill) - 1]]
    last = ""
    try:
        with open(os.path.join(WORK, keys[0], "state.md"), encoding="utf-8") as fh:
            for l in fh:
                l = l.strip().lower()
                if l and l.split(" ", 1)[0] in TOKENS:
                    last = l
    except Exception:
        return False
    return last.startswith(tok + " done (clean):")

# skill → [(the phase that writes the auto line, its prefix, a mark it must carry)] — state-log.sh `auto`
AUTO = {
    "dev-implement": [("dev-review", "review gate: auto-fix", "")],   # no plan link: the plan gate is always shown (2026-11-01)
    "dev-push": [("dev-review", "review gate: approved", "· auto")],
}

def auto_prev(skill, args):
    # the phase whose auto line is the last phase line of the KEY, or None
    keys = KEY_RE.findall(args)
    if not keys or skill not in AUTO:
        return None
    last = ""
    try:
        with open(os.path.join(WORK, keys[0], "state.md"), encoding="utf-8") as fh:
            for l in fh:
                l = l.strip().lower()
                if l and l.split(" ", 1)[0] in TOKENS:
                    last = l
    except Exception:
        return None
    for prev, pre, mark in AUTO[skill]:
        if last.startswith(pre) and mark in last:
            return prev
    return None

try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)                                   # cannot tell what this is → fail open
if d.get("tool_name") != "Skill":
    sys.exit(0)
ti = d.get("tool_input") or {}
skill = str(ti.get("skill") or "").strip().lstrip("/")
if skill not in PHASES:
    sys.exit(0)                                   # not a phase command → none of our business
args = str(ti.get("args") or "").strip()
cur_id = d.get("tool_use_id")

tp = d.get("transcript_path") or ""
if not tp or not os.path.isfile(tp):
    block("no transcript to prove a selector answer (transcript_path missing)", skill, args)

def text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return " ".join(str(b.get("text") or "") for b in content if isinstance(b, dict))
    return ""

# One pass over the JSONL: remember the index of the last typed prompt (turn boundary), every
# AskUserQuestion answer (labels only) and every phase-Skill launch, in file order.
boundary = -1
typed = (-1, "")                                  # (idx, text) of the last typed /dev-<cmd> prompt
human = -1                                        # idx of the last prompt a person typed (not a skill body)
answers = []                                      # (idx, labels-text, offered-labels-or-None)
qkeys = {}                                        # answer idx → the KEYs its launch question names (`KEY · …`)
asked = {}                                        # AskUserQuestion tool_use id → its questions
launches = []                                     # (idx, tool_use_id, skill)
events = []                                       # (idx, tool_use_id, skill, args) — every phase launch, picked or typed
idx = 0
try:
    with open(tp, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                e = json.loads(line)
            except Exception:
                continue
            if not isinstance(e, dict):
                continue
            idx += 1
            msg = e.get("message") or {}
            content = msg.get("content")
            typ = e.get("type")
            if e.get("isSidechain"):
                # subagent turns carry no user answers, but a phase launched FROM a subagent still
                # spends the pick (one pick, one launch) — count those launches, ignore the rest
                if typ == "assistant" and isinstance(content, list):
                    for b in content:
                        if isinstance(b, dict) and b.get("type") == "tool_use" and b.get("name") == "Skill":
                            s = str((b.get("input") or {}).get("skill") or "").strip().lstrip("/")
                            if s in PHASES:
                                launches.append((idx, b.get("id"), s))
                                events.append((idx, b.get("id"), s, str((b.get("input") or {}).get("args") or "")))
                continue
            if typ == "user":
                orig = e.get("origin") if isinstance(e.get("origin"), dict) else {}
                if orig.get("kind") == "task-notification" or text_of(content).lstrip().startswith("<task-notification>"):
                    continue                      # a background task finished: no person spoke, no new turn
                blocks = content if isinstance(content, list) else []
                results = [b for b in blocks if isinstance(b, dict) and b.get("type") == "tool_result"]
                if not results:
                    boundary = idx                # a typed prompt (or a typed /command) → new turn
                    if not e.get("isMeta"):
                        human = idx
                    t = text_of(content)
                    if re.search(r"(^|<command-name>)\s*/dev-[a-z-]+", t.strip()):
                        typed = (idx, t)
                        m = re.search(r"(?:^|<command-name>)\s*/(dev-[a-z0-9-]+)", t.strip())
                        if m and m.group(1) in PHASES:
                            events.append((idx, None, m.group(1), t))
                    continue
                # Only the LAST question of the call counts: the launch question is always last, and the
                # gate labels before it name commands too (`Blocking → /dev-implement`) — reading them
                # would let Q1 authorize a launch the user declined in Q2 («Зупинитись тут»).
                qs = None
                for b in results:
                    if b.get("tool_use_id") in asked:
                        qs = asked[b.get("tool_use_id")]
                tur = e.get("toolUseResult")
                if not qs and isinstance(tur, dict) and isinstance(tur.get("questions"), list) and tur["questions"]:
                    qs = tur["questions"]         # the call is not in the transcript: the result echoes it
                lastq = qs[-1] if qs else None
                if isinstance(lastq, dict):
                    # the head only — `KEY · what happened` (rules/flow-phase-report.md § 1); a KEY in a URL or an e2e test
                    # id further down names nothing
                    qh = re.match(r"\s*([A-Z][A-Z0-9]+-\d+)\s*·", str(lastq.get("question") or ""))
                    qkeys[idx] = [qh.group(1)] if qh else []
                offered = None
                if isinstance(lastq, dict) and isinstance(lastq.get("options"), list):
                    offered = [str(o.get("label") or "") for o in lastq["options"] if isinstance(o, dict)]
                if isinstance(tur, dict) and isinstance(tur.get("answers"), dict) and tur["answers"]:
                    # The last question known and unanswered = the stop option: never fall back to an
                    # earlier answer (a dispute label may name a phase command too). Only when the call itself
                    # is not in the transcript is the last answer the best guess.
                    if isinstance(lastq, dict):
                        a = tur["answers"].get(str(lastq.get("question")))
                    else:
                        a = list(tur["answers"].values())[-1]
                    answers.append((idx, "" if a is None else str(a), offered))
                    continue
                for b in results:
                    t = text_of(b.get("content"))
                    if t.startswith("Your questions have been answered"):
                        # fallback when the structured result is absent: labels follow every "=" pair
                        if isinstance(lastq, dict) and ("\"%s\"=\"" % str(lastq.get("question"))) not in t:
                            answers.append((idx, "", offered))   # last question unanswered
                            continue
                        labels = re.findall(r"\"=\"(.*?)\"(?:\.|,|$)", t)
                        answers.append((idx, labels[-1] if labels else "", offered))
            elif typ == "assistant" and isinstance(content, list):
                for b in content:
                    if isinstance(b, dict) and b.get("type") == "tool_use" and b.get("name") == "AskUserQuestion":
                        q = (b.get("input") or {}).get("questions")
                        if isinstance(q, list) and q:
                            asked[b.get("id")] = q
                    if isinstance(b, dict) and b.get("type") == "tool_use" and b.get("name") == "Skill":
                        s = str((b.get("input") or {}).get("skill") or "").strip().lstrip("/")
                        if s in PHASES:
                            launches.append((idx, b.get("id"), s))
                            events.append((idx, b.get("id"), s, str((b.get("input") or {}).get("args") or "")))
except Exception as ex:
    block("could not read the transcript (%s)" % ex, skill, args)

turn_answers = [a for a in answers if a[0] > boundary]

# The implement → review link holds across turns: the workflow runs in the background and the person may
# type while it runs. Allowed when the last phase line of the KEY is `implement done (clean)` and the last
# phase launch of the KEY in this session (picked or typed) was /dev-implement, with no /dev-review since.
if skill == "dev-review" and clean_before(skill, args):
    k = KEY_RE.findall(args)[0]
    evs = [ev for ev in events if (not cur_id or ev[1] != cur_id) and (k in KEY_RE.findall(ev[3]) or (ev[1] is None and not KEY_RE.findall(ev[3])))]
    if evs and evs[-1][2] == "dev-review" and not cur_id and evs[-1][0] == idx:
        evs = evs[:-1]                            # the harness already wrote THIS call as the last entry
    if evs and evs[-1][2] == "dev-implement":
        sys.exit(0)

# The auto links (header): the last phase line of the KEY is the auto line, its writer was the last phase launch of the KEY
# (a phase typed with no KEY takes it from the branch: it counts for any KEY, as the clean chain lets it).
prev = auto_prev(skill, args)
if prev:
    k = KEY_RE.findall(args)[0]
    evs = [ev for ev in events if (not cur_id or ev[1] != cur_id) and (k in KEY_RE.findall(ev[3]) or (ev[1] is None and not KEY_RE.findall(ev[3])))]
    if evs and evs[-1][2] == skill and not cur_id and evs[-1][0] == idx:
        evs = evs[:-1]                            # the harness already wrote THIS call as the last entry
    a_flags = set(re.findall(r"(?<!\S)--[A-Za-z][\w-]*", args))
    a_flags_ok = not a_flags or (skill == "dev-push" and a_flags == {"--push"})
    if evs and evs[-1][2] == prev and a_flags_ok:
        sys.exit(0)

# The clean chain (header): the pick named P0, the launches since are the chain P0 … the phase before
# this call (a picked P0 was launched by the model; a typed one by the harness, so it is not in `launches`).
if clean_before(skill, args):
    if turn_answers:
        c_idx, c_lab, c_off = turn_answers[-1]
        c_ok = (c_lab in c_off) if c_off is not None else ("→" in c_lab)
        c_names = [n for n in re.findall(r"/(dev-[a-z0-9-]+)", c_lab) if n in CHAIN]
    else:
        c_idx, c_lab = typed
        c_ok = c_idx >= 0 and c_idx == human and not [a for a in answers if a[0] > c_idx]
        m = re.search(r"(?:^|<command-name>)\s*/(dev-[a-z0-9-]+)", c_lab.strip())
        c_names = [m.group(1)] if m and m.group(1) in CHAIN else []
    i1 = CHAIN.index(skill)
    i0 = CHAIN.index(c_names[0]) if c_names else i1
    want_seq = CHAIN[i0:i1] if turn_answers else CHAIN[i0 + 1:i1]
    prior = [l[2] for l in launches if l[0] > c_idx and l[1] != cur_id]
    if prior and prior[-1] == skill and not cur_id and launches[-1][0] == idx:
        prior = prior[:-1]                        # the harness already wrote THIS call as the last entry
    want_c = KEY_RE.findall(args)
    have_c = KEY_RE.findall(c_lab) or qkeys.get(c_idx, [])   # a label names no KEY: its question does
    c_flags = set(re.findall(r"(?<!\S)--[A-Za-z][\w-]*", args))
    flags_ok = not c_flags or (skill == "dev-push" and c_flags == {"--push"})
    if c_ok and i0 < i1 and prior == want_seq and flags_ok and not (want_c and have_c and want_c[0] not in have_c):
        sys.exit(0)

if not turn_answers:
    block("no AskUserQuestion answer in this turn — the user has not picked a launch option", skill, args)
a_idx, labels, offered = turn_answers[-1]

# Free text is an instruction, not a pick (rules/flow-phase-report.md § Other): it may launch only when it is
# a bare command — exactly what typing the command as a prompt would do. A label of the call always may.
# The command may carry the step input (rules/flow-phase-report.md § 6): a KEY in any case or a Jira link, then the
# context of the person — it still STARTS with the command, so «Не запускай /dev-push …» stays an instruction.
BARE_RE = re.compile(r"^/dev-[a-z0-9-]+(\s+(\S*[A-Za-z][A-Za-z0-9]+-\d+\S*|--[A-Za-z][\w-]*))?(\s+.*)?$", re.S)
is_label = (labels in offered) if offered is not None else ("→" in labels)
if not is_label and not BARE_RE.match(labels.strip()):
    block("the answer (%r) is free text, not one of the offered labels — free text is an instruction: do it "
          "and re-present the selector" % labels[:120], skill, args)

if ("/" + skill) not in labels:
    block("the last label of the latest selector answer (%r) does not name /%s" % (labels[:120], skill), skill, args)

want = KEY_RE.findall(args)
have = KEY_RE.findall(labels) or [k.upper() for k in re.findall(r"\b[A-Za-z][A-Za-z0-9]+-\d+\b", labels) if not is_label] or qkeys.get(a_idx, [])     # «Далі → /dev-merge»: the question\x27s `KEY · …` says whose
if want and have and want[0] not in have:
    block("the answer names %s, this call passes %s" % (have[0], want[0]), skill, args)

# Flags widen what a phase does (`/dev-push --push` leaves the machine), so the call may carry only
# the flags the picked label names — a bare «Далі → /dev-push KEY» never licenses an added `--push`.
FLAG_RE = re.compile(r"(?<!\S)--[A-Za-z][\w-]*")
extra = sorted(set(FLAG_RE.findall(args)) - set(FLAG_RE.findall(labels)))
if extra:
    block("the call adds %s, which the picked label (%r) does not name" % (" ".join(extra), labels[:120]), skill, args)

later = [l for l in launches if l[0] > a_idx]
if cur_id:
    later = [l for l in later if l[1] != cur_id]
elif later and later[-1][0] == idx and later[-1][2] == skill and len(later) == 1:
    later = []                                    # the harness already wrote THIS call as the last entry
if later:
    block("a phase command (/%s) was already launched from that answer — one pick, one launch" % later[0][2], skill, args)

sys.exit(0)
'
rc=$?
case $rc in 0|2) exit $rc ;; esac
# Any other exit (an uncaught exception, a kill) is a judge that could not decide. Claude Code treats
# every non-2 exit as "not blocking", so without this the crash would launch the phase: fail CLOSED
# when the call IS a phase Skill, pass otherwise.
if printf '%s' "$INPUT" | grep -Eq "$PHASE_RE"; then
  printf 'phase-launch-guard: the judge crashed (rc=%s) — refusing the phase launch (fail closed). Let the user type the command.\n' "$rc" >&2
  exit 2
fi
exit 0
