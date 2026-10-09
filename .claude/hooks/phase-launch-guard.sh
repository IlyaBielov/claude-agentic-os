#!/usr/bin/env bash
# phase-launch-guard.sh — PreToolUse(Skill): a phase command may be launched by the model ONLY from
# the user's answer in the ▸ Next selector (exit 2 otherwise → Claude self-corrects).
#
# WHY. Until 2026-09-08 the 10 phase commands (+ /dev-spec-sync) carried `disable-model-invocation`,
# so "a command is a PERMISSION" was enforced by the harness: only a typed `/dev-…` could start a
# phase. The flag also made the ▸ Next selector a dead end — a skill the model cannot invoke cannot be
# picked from a menu. The flag is gone and THIS hook is the permission now: `Skill(dev-<phase>)` is
# allowed iff, in the CURRENT turn (after the user's last typed prompt), the most recent
# AskUserQuestion answer is a label naming `/dev-<phase> <KEY>` — a launch option such as
# «Scope збігається → /dev-e2e ISTL-7398» or «Далі → /dev-e2e ISTL-7398» — and no phase command has
# been launched from that answer yet. When the call's options are in the transcript, the answer must BE
# one of the LAST question's offered labels; free text ("Other") counts only when it is nothing but a
# bare command (`/dev-e2e ISTL-7398`), i.e. the same as typing it — «не запускай /dev-push …» is not.
# A human still authorizes every phase; they pick it instead of typing it.
#
# Design: fail-OPEN when the call is not a phase Skill or the input is unparseable (never brick a
# session); fail-CLOSED once it IS a phase Skill and the answer cannot be proven (no transcript,
# unknown transcript shape, stale answer from an earlier turn). A wrong block costs one typed command;
# a wrong pass costs the whole flow's permission model. Only the answer LABELS count — the question
# text carries the board, whose `▸ Next` line names the very command the user may have declined.
# Fixtures: scripts/hooks-contract-test.sh (both directions). No jq (uses python3).
set -uo pipefail

INPUT=$(cat)
# Fail-CLOSED without a judge: a phase launch cannot be proven when python3 is missing. The bash
# pre-check names the same 12 phases as PHASES below, so a non-phase Skill still passes (fail open).
PHASE_RE='"skill"[[:space:]]*:[[:space:]]*"/?dev-(research|workspace|plan|specs|implement|e2e|review|push|impact|merge|spec-sync|retro)"'
if ! command -v python3 >/dev/null 2>&1; then
  if printf '%s' "$INPUT" | grep -Eq "$PHASE_RE"; then
    printf 'phase-launch-guard: python3 is missing — refusing a phase launch (fail closed). Let the user type the command.\n' >&2
    exit 2
  fi
  exit 0
fi
printf '%s' "$INPUT" | python3 -c '
import sys, json, os, re

PHASES = {"dev-research","dev-workspace","dev-plan","dev-specs","dev-implement","dev-e2e",
          "dev-review","dev-push","dev-impact","dev-merge","dev-spec-sync","dev-retro"}
KEY_RE = re.compile(r"\b[A-Z][A-Z0-9]+-\d+\b")

def block(reason, skill, args):
    sys.stderr.write(
        "phase-launch-guard: refused to launch /%s %s.\nReason: %s\n"
        "Phase commands are launched by the human only: present the ▸ Next selector "
        "(AskUserQuestion whose last question offers a «… → /%s <KEY>» option) and launch from that answer, or let the "
        "user type the command. Never retry this call as-is.\n" % (skill, args, reason, skill))
    sys.exit(2)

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
    block("no transcript to prove a ▸ Next answer (transcript_path missing)", skill, args)

def text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return " ".join(str(b.get("text") or "") for b in content if isinstance(b, dict))
    return ""

# One pass over the JSONL: remember the index of the last typed prompt (turn boundary), every
# AskUserQuestion answer (labels only) and every phase-Skill launch, in file order.
boundary = -1
answers = []                                      # (idx, labels-text, offered-labels-or-None)
asked = {}                                        # AskUserQuestion tool_use id → its questions
launches = []                                     # (idx, tool_use_id, skill)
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
                continue
            if typ == "user":
                blocks = content if isinstance(content, list) else []
                results = [b for b in blocks if isinstance(b, dict) and b.get("type") == "tool_result"]
                if not results:
                    boundary = idx                # a typed prompt (or a typed /command) → new turn
                    continue
                # Only the LAST question of the call counts: the launch question is always last, and the
                # gate labels before it name commands too (`Blocking → /dev-implement`) — reading them
                # would let Q1 authorize a launch the user declined in Q2 («Зупинитись тут»).
                qs = None
                for b in results:
                    if b.get("tool_use_id") in asked:
                        qs = asked[b.get("tool_use_id")]
                lastq = qs[-1] if qs else None
                offered = None
                if isinstance(lastq, dict) and isinstance(lastq.get("options"), list):
                    offered = [str(o.get("label") or "") for o in lastq["options"] if isinstance(o, dict)]
                tur = e.get("toolUseResult")
                if isinstance(tur, dict) and isinstance(tur.get("answers"), dict) and tur["answers"]:
                    a = tur["answers"].get(str(lastq.get("question"))) if isinstance(lastq, dict) else None
                    if a is None:
                        a = list(tur["answers"].values())[-1]
                    answers.append((idx, str(a), offered))
                    continue
                for b in results:
                    t = text_of(b.get("content"))
                    if t.startswith("Your questions have been answered"):
                        # fallback when the structured result is absent: labels follow every "=" pair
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
except Exception as ex:
    block("could not read the transcript (%s)" % ex, skill, args)

turn_answers = [a for a in answers if a[0] > boundary]
if not turn_answers:
    block("no AskUserQuestion answer in this turn — the user has not picked a ▸ Next option", skill, args)
a_idx, labels, offered = turn_answers[-1]

# Free text is an instruction, not a pick (rules/phase-report.md § Other): it may launch only when it is
# a bare command — exactly what typing the command as a prompt would do. A label of the call always may.
BARE_RE = re.compile(r"^/dev-[a-z0-9-]+(\s+[A-Z][A-Z0-9]+-\d+)?(\s+--[A-Za-z][\w-]*)*$")
is_label = (labels in offered) if offered is not None else ("→" in labels)
if not is_label and not BARE_RE.match(labels.strip()):
    block("the answer (%r) is free text, not one of the offered labels — free text is an instruction: do it "
          "and re-present the selector" % labels[:120], skill, args)

if ("/" + skill) not in labels:
    block("the last label of the latest selector answer (%r) does not name /%s" % (labels[:120], skill), skill, args)

want = KEY_RE.findall(args)
have = KEY_RE.findall(labels)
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
