#!/usr/bin/env bash
# plan-cases-diff.sh <KEY> [--plan <file>] [--cases <file>] — the FORM of the plan and the QA cases and the coverage
# of the criteria, computed: is the pair complete enough to hand to the implementer.
#
# WHY form only (2026-11-10, os-implement-2026-11-10.md step 14): the 2026-11-06 version also compared requests,
# states and contradictions by text. On four tickets (ISTL-0796 / 7939 / 7962 / 7854) it printed 13 / 14 / 16 / 9
# lines of which 0 / 0 / 2 / 2 were real — a regex cannot tell `GET /leads/params` the plan reads from a request a
# case expects, and the person read the noise at the gate. What two documents MEAN is compared by an agent that reads
# the code (plan-critic `premises-cases`, the `mismatch` list); a script checks only what a script can know: a section
# is there, a criterion has a step, a test and a P1 case, a case has all its lines.
#
# Run twice: by /dev-plan before the gate (a line is fixed by the main loop or the author's revise, never shown as a
# question) and by /dev-implement as its first step (the plan may have changed with a gate answer) — not `DIFF: 0`
# there → no code is written.
#
# Reads (never writes): work/<KEY>/plan.md (agents/planner.md's Output format) and work/<KEY>/qa-cases.md
# (agents/qa-cases.md's format). Deterministic, no network, 0 tokens.
#
# stdout — one `▲ plan↔cases: …` line per gap (Ukrainian, ≤ 20 lines, the rest counted), then the verdict:
#   DIFF: <n> розбіжностей        (exit 0)
#   REFUSED: <why>                (exit 2 — a file is missing or has no `## Кроки` / `## TC`)
#
# What it checks:
#   1. coverage — `### AC<n>` of plan § Кроки vs `AC<n>` of each `## TC… · AC<n>` case: a step without a case, a case
#      without a step (a case on a criterion § Чого не робимо names is said so); a criterion with cases but no P1;
#      a criterion of § Кроки that § Тести does not name
#   2. plan form — a step with no `Стани:` line, a contract table left empty without «запитів нема», «не перевірено»
#      left in the plan, no `## Тексти з тікета` table or a step that writes «текст з тікета» instead of its row,
#      a missing `## Розуміння` / `## Тести`
#   3. case form — a case without `Хто` / `Кроки` / `Екран` / `Запит` / `БД`; when the file uses the 2026-11-10 lines
#      (`Джерело:` / `Запис:` anywhere), a case without them; a `Запис:` that creates or changes with no cleanup
#   4. carried questions — a cases' `❓ суперечність` that is not in the plan's § Open questions
set -euo pipefail
SDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=../jira/_jira-lib.sh
source "$SDIR/../jira/_jira-lib.sh"

KEY="$(jira_key "${1:?usage: plan-cases-diff.sh <KEY> [--plan <file>] [--cases <file>]}")" || exit 2
shift
WORK="$(jira_work_dir "$KEY")"
PLAN="$WORK/plan.md"; CASES="$WORK/qa-cases.md"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --plan)  PLAN="${2:?--plan needs a file}"; shift 2 ;;
    --cases) CASES="${2:?--cases needs a file}"; shift 2 ;;
    *) echo "ERROR: unknown argument '$1'" >&2; exit 2 ;;
  esac
done
[[ -f "$PLAN" ]]  || { echo "REFUSED: no $PLAN — run /dev-plan first"; exit 2; }
[[ -f "$CASES" ]] || { echo "REFUSED: no $CASES — the qa-cases agent wrote nothing"; exit 2; }

PLAN="$PLAN" CASES="$CASES" python3 -I - <<'PYEOF'
import os, re, sys

plan = open(os.environ["PLAN"], encoding="utf-8", errors="replace").read()
cases = open(os.environ["CASES"], encoding="utf-8", errors="replace").read()

AC = re.compile(r'\bAC\s?(\d+)\b')
# ── plan ──────────────────────────────────────────────────────────────────────────────────────
def section(md, title):
    m = re.search(r'^## ' + re.escape(title) + r'[^\n]*\n(.*?)(?=^## |\Z)', md, re.S | re.M)
    return m.group(1) if m else None
steps = section(plan, "Кроки")
if steps is None:
    print("REFUSED: plan.md has no `## Кроки` — not agents/planner.md's format"); sys.exit(2)
plan_steps = {}   # AC n → {title, states: {name: value}, has_states}
for m in re.finditer(r'^### ([^\n]+)\n(.*?)(?=^### |\Z)', steps, re.S | re.M):
    title, body = m.group(1).strip(), m.group(2)
    sm = re.search(r'^\s*-\s*Стани[^:\n]*:\s*\S', body, re.M)
    for n in AC.findall(title) or ["_" + title]:
        plan_steps[n] = {"title": title, "has_states": bool(sm)}
plan_acs = {n for n in plan_steps if not n.startswith("_")}

contract = section(plan, "Контракт FE↔BE") or ""
contract_rows = [l for l in contract.split("\n") if l.startswith("|") and not re.match(r'^\|\s*(Запит|---)', l)]
no_requests = bool(re.search(r'запитів нема', contract, re.I))

not_doing = section(plan, "Розуміння") or ""
nd = re.search(r'^\s*-\s*Чого не робимо:\s*(.*?)(?=^\s*-\s|\Z)', not_doing, re.S | re.M)
not_doing_acs = set(AC.findall(nd.group(1))) if nd else set()
open_q = section(plan, "Open questions") or ""

# ── cases ─────────────────────────────────────────────────────────────────────────────────────
case_heads = list(re.finditer(r'^## (TC\d+)\s*·\s*P(\d)\s*·\s*([^\n]*?)\s*[—–-]\s*([^\n]*)$', cases, re.M))
if not case_heads:
    print("REFUSED: qa-cases.md has no `## TC<n> · P<k> · AC<m> — …` case — not agents/qa-cases.md's format"); sys.exit(2)
case_acs = {}      # AC n → [TC ids]
case_p1 = set()    # AC n with at least one P1 case
case_bodies = []   # (TC id, body)
for i, h in enumerate(case_heads):
    tc = h.group(1)
    end = case_heads[i + 1].start() if i + 1 < len(case_heads) else len(cases)
    body = cases[h.start():end]
    case_bodies.append((tc, body))
    for n in AC.findall(h.group(3)):
        case_acs.setdefault(n, []).append(tc)
        if h.group(2) == "1": case_p1.add(n)
q_contra = [re.sub(r'^.*?❓\s*', '', l).strip() for l in re.findall(r'^.*❓\s*суперечн[^\n]*$', cases, re.M | re.I)]

# ── compare ───────────────────────────────────────────────────────────────────────────────────
out = []
def line(s): out.append("▲ plan↔cases: " + s)

# 1. coverage
for n in sorted(plan_acs - set(case_acs), key=int):
    line(f"AC{n} «{plan_steps[n]['title'].split('—', 1)[-1].strip()[:60]}» є у плані, QA-кейсу на нього нема")
for n in sorted(set(case_acs) - plan_acs, key=int):
    tcs = ", ".join(case_acs[n][:3])
    if n in not_doing_acs:
        line(f"AC{n} план свідомо не робить, а кейси {tcs} його перевіряють — кейс або крок зайвий")
    else:
        line(f"AC{n} є в кейсах ({tcs}), у плані кроку на нього нема")
for n in sorted(plan_acs & set(case_acs), key=int):
    if n not in case_p1:
        line(f"AC{n}: є кейси ({', '.join(case_acs[n][:3])}), але жодного P1")
tests = section(plan, "Тести")
if tests is None:
    line("у плані нема секції «Тести» — не сказано, чим доводиться кожен критерій")
else:
    test_acs = set(AC.findall(tests))
    for n in sorted(plan_acs - test_acs, key=int):
        line(f"AC{n}: секція «Тести» його не називає — нема ★ (unit чи QA)")

# 2. plan form
if section(plan, "Розуміння") is None:
    line("у плані нема секції «Розуміння»")
for n, s in plan_steps.items():
    if not n.startswith("_") and not s["has_states"]:
        line(f"AC{n}: крок без рядка «Стани» — таблиця станів не заповнена")
if not contract_rows and not no_requests:
    line("контракт FE↔BE порожній і не каже «запитів нема»")
if re.search(r'не перевірено', plan):
    line("у плані лишилось «не перевірено» — недоведене має бути питанням, не рядком")
if section(plan, "Тексти з тікета") is None:
    line("у плані нема таблиці «Тексти з тікета» — тексти й посилання тікета мають бути дослівно («текстів нема» — теж відповідь)")
elif re.search(r'(текст\w*|підказк\w*|повідомленн\w*|напис\w*) з тікета', steps):
    line("крок пише «… з тікета» замість рядка таблиці «Тексти з тікета» — implementer копіює звідти дослівно")

# 3. case form
new_format = bool(re.search(r'^\s*-\s*(Джерело|Запис):', cases, re.M))
need = ["Хто", "Кроки", "Екран", "Запит", "БД"] + (["Джерело", "Запис"] if new_format else [])
for tc, body in case_bodies:
    miss = [k for k in need if not re.search(r'^\s*-\s*' + k + r':\s*\S', body, re.M)]
    if miss:
        line(f"{tc}: у кейсі нема рядка {', '.join('«' + k + '»' for k in miss)}")
    w = re.search(r'^\s*-\s*Запис:\s*(.*)$', body, re.M)
    if w and re.match(r'(створює|змінює)', w.group(1).strip(), re.I) and not re.search(r'(прибирання|повернення):\s*\S', w.group(1)):
        line(f"{tc}: «Запис» створює або змінює, а як прибрати — не сказано (тоді це мок)")

# 4. carried questions
for q in q_contra:
    key = re.sub(r'\W+', ' ', q[:30]).strip().lower()
    if key and key not in re.sub(r'\W+', ' ', open_q).lower():
        line(f"суперечність кейсів («{q[:60]}») не винесена в § Open questions плану")

shown = out[:20]
for l in shown: print(l)
if len(out) > 20: print(f"▲ plan↔cases: … ще {len(out) - 20}")
print(f"DIFF: {len(out)} розбіжностей")
PYEOF
