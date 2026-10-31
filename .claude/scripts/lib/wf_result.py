#!/usr/bin/env python3
"""wf_result.py — a workflow's full result saved to work/<KEY>/<kind>.result.json, and the artifacts rendered
from it by a script (os-rebuild 3.3). CLI and the why: scripts/check/wf-result.sh.

  save <work> <kind> <tmp> --sum <djb2> --len <n>   check the transport's copy against the workflow's checksum
                                                    (djb2 over UTF-16 code units, JS `charCodeAt`), then write
                                                    <kind>.result.json; kind `plan` also renders plan.md ·
                                                    scenarios.md · plan-critic.md (skills/dev-plan § 2's cut)
  review-md <work> --tree <sha> --label <panel|reviewer>   append review.md's round from review.result.json
                                                    (+ `### Blast radius` from its blastRadius, MICRO_ROUNDS=1)
  sum <file>                                        print `<djb2> <len>` of a file (the selftest's side)
"""
import json
import re
import sys
from datetime import datetime
from pathlib import Path

OPEN, CLOSE = "<!-- scenarios.md -->", "<!-- /scenarios.md -->"


def djb2(text: str):
    b = text.encode("utf-16-le", "surrogatepass")
    h = 5381
    for i in range(0, len(b), 2):
        h = (h * 33 + (b[i] | (b[i + 1] << 8))) & 0xFFFFFFFF
    return h, len(b) // 2


def render_plan(work: Path, r: dict, key: str):
    plan = r.get("plan") or ""
    if not plan.strip():
        return ["🟠 plan.md — the result carries no plan text: nothing rendered"]
    out = []
    i, j = plan.find(OPEN), plan.find(CLOSE)
    if i != -1 and j > i:
        region = plan[i + len(OPEN):j].strip("\n") + "\n"
        (work / "scenarios.md").write_text(region, encoding="utf-8")
        plan = plan[:i] + f"Сценарії і spec map → work/{key}/scenarios.md" + plan[j + len(CLOSE):]
        out.append(f"🟢 scenarios.md — {region.count(chr(10))} line(s) cut out of the plan")
    else:
        out.append("🟠 scenarios.md — no `<!-- scenarios.md -->` region in the plan: plan.md holds everything")
    (work / "plan.md").write_text(plan.rstrip("\n") + "\n", encoding="utf-8")
    out.append(f"🟢 plan.md — {plan.count(chr(10)) + 1} line(s)")
    md = r.get("markdown") or ""
    if md.strip():
        (work / "plan-critic.md").write_text(md.rstrip("\n") + "\n", encoding="utf-8")
        out.append("🟢 plan-critic.md — the critic's report verbatim")
    return out


def main(a):
    if not a:
        print("ERROR: usage: wf_result.py save|review-md|sum …")
        return 2
    if a[0] == "sum":
        h, n = djb2(Path(a[1]).read_text(encoding="utf-8"))
        print(h, n)
        return 0
    if a[0] == "save":
        work, kind, tmp = Path(a[1]), a[2], Path(a[3])
        opts = dict(zip(a[4::2], a[5::2]))
        if not re.fullmatch(r"[a-z][a-z-]*", kind):
            print(f"ERROR: bad kind {kind}")
            return 2
        if not tmp.exists():
            print(f"ERROR: no transport copy at {tmp}")
            return 2
        text = tmp.read_text(encoding="utf-8")
        if text.endswith("\n"):
            text = text[:-1]   # the Write tool may add one
        h, n = djb2(text)
        want_h, want_n = int(opts.get("--sum", -1)), int(opts.get("--len", -1))
        if (h, n) != (want_h, want_n):
            print(f"ERROR: the copy differs from the workflow's result (len {n} vs {want_n}, sum {h} vs {want_h}) — nothing saved")
            return 3
        try:
            r = json.loads(text)
        except json.JSONDecodeError as e:
            print(f"ERROR: not JSON ({e}) — nothing saved")
            return 3
        dest = work / f"{kind}.result.json"
        dest.write_text(json.dumps(r, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        tmp.unlink()
        lines = render_plan(work, r, work.name) if kind == "plan" else []
        for line in lines:
            print(line)
        print(f"SAVED: {dest} · {n} chars")
        return 0
    if a[0] == "review-md":
        work = Path(a[1])
        opts = dict(zip(a[2::2], a[3::2]))
        src = work / "review.result.json"
        if not src.exists():
            print(f"ERROR: no {src}")
            return 2
        r = json.loads(src.read_text(encoding="utf-8"))
        r = r.get("full", r)
        md = (r.get("markdown") or "").strip()
        if not md:
            print("ERROR: review.result.json has no markdown")
            return 2
        # MICRO_ROUNDS=1 (os-rebuild 5.2): the reviewer's blast radius — its own block, below the findings
        br = [b for b in (r.get("blastRadius") or []) if isinstance(b, dict) and b.get("neighbour")]
        if br and "### Blast radius" not in md:
            md += "\n\n### Blast radius\n" + "\n".join(
                f"- `{b.get('file', '?')}` → `{b['neighbour']}` — {b.get('why', '').strip()}" for b in br)
        p = work / "review.md"
        text = p.read_text(encoding="utf-8") if p.exists() else ""
        n = len(re.findall(r"(?m)^## round ", text)) + 1
        head = f"## round {n} · {datetime.now().astimezone().isoformat(timespec='seconds')} · tree {opts.get('--tree', '-')} · {opts.get('--label', 'panel')}"
        sep = "" if not text else ("\n" if text.endswith("\n") else "\n\n")
        p.write_text(text + sep + head + "\n\n" + md + "\n", encoding="utf-8")
        print(f"WROTE: review.md round {n}")
        return 0
    print(f"ERROR: unknown mode {a[0]}")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
