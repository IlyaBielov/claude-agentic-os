"""design-shots.py — screenshots of a ticket's screens, the same way every time (the /dev-design scripts' camera).

WHY a script (2026-11-06, the /dev-design prototype on ISTL-7958): «before» and «after» are only comparable when they
are taken under the SAME conditions — width, state, login, frozen animations, hidden dynamic text. An agent taking
them by hand drifts; this does it identically, in ~2–3 s per screen × width, and spends no tokens.

Usage (run through design-shots.sh, which calls `python3 -I` on this file):
  design-shots.sh <KEY> before [--only <id,id>]   shots of origin/main's look  → work/<KEY>/design/shots/before/
  design-shots.sh <KEY> after  [--only <id,id>] [--force]   the same manifest on the current tree → …/after/
                                                    (skipped when the tree did not change since the last `after`)
  design-shots.sh <KEY> marks                       boxes of the plan's elements (design/marks.json) on the «before»
                                                    page → design/shots/before/marks.json (for design-img.py annotate)

The manifest is work/<KEY>/design/shots.json (written by /dev-design, never edited after the first shots):
  {"settle": 1200,
   "screens": [{"id": "home", "route": "/homepage", "role": "guest",
                "selector": null,                  # an element shot when set — less noise than the whole page
                "widths": [1280, 390],
                "states": {"default": null,
                           "empty": {"route": "**/api/leads/all", "status": 200, "body": "{\"items\":[]}"}},
                "mask": [".counter"],              # dynamic text/images: hidden (visibility), layout kept
                "target": {"1280": "design/figma-12-34.png"}}]}
marks.json (written by /dev-plan from plan.md § Дизайн): [{"screen":"home","selector":"button.search","n":1,"text":"…"}]

Conditions every shot gets: the role's saved login (.claude/browser/.state/, ported from another port when this one has
none — the JWT is not origin-bound), mocks for the state, `settle` ms + fonts ready, then a style that freezes CSS
animations / transitions / the caret and hides the mask selectors. Own browser session `-s=<KEY>-design`, so it never
touches the verify agent's `-s=<KEY>` session running beside it at Review.

Output: <phase>/<id>--<state>--<width>.png and <phase>.json (one row per shot: status ok | login-lost | error).
Last stdout line is the verdict: READY: … · SKIP: … · ERROR: … (exit 0 / 0 / 2).
"""
import json, os, re, shutil, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
MOCKED = {}                                          # session → a mock is active
FREEZE = ("*,*::before,*::after{animation:none!important;transition:none!important;"
          "caret-color:transparent!important;scroll-behavior:auto!important}")


def die(msg):
    print(f"ERROR: {msg}")
    sys.exit(2)


def cli(session, *args, check=True):
    r = subprocess.run(["playwright-cli", f"-s={session}", *args], cwd=ROOT, capture_output=True, text=True, timeout=120)
    if check and r.returncode != 0:
        raise RuntimeError(f"playwright-cli {' '.join(args)[:80]}: {(r.stderr or r.stdout).strip()[:200]}")
    return r.stdout


def port_of(key):
    p = ROOT / ".worktrees" / ".ports"
    for line in p.read_text().splitlines() if p.exists() else []:
        k, _, v = line.partition("=")
        if k.strip() == key:
            return v.strip()
    die(f"no port for {key} in .worktrees/.ports — run worktree-serve.sh {key}")


def serve_up(port):
    r = subprocess.run(["curl", "-s", "-o", "/dev/null", "-w", "%{http_code}", "--max-time", "3", f"http://localhost:{port}/"],
                       capture_output=True, text=True)
    return r.stdout.strip() not in ("", "000")


def tree_id(wt):
    r = subprocess.run(["bash", "-c", f". '{ROOT}/.claude/scripts/lib/ws.sh' && tree_id '{wt}'"], capture_output=True, text=True)
    return r.stdout.strip()


def login_state(port, role):
    states = ROOT / ".claude" / "browser" / ".state"
    dst = states / f"localhost-{port}" / f"{role}.json"
    if dst.exists():
        return dst
    cands = sorted(states.glob(f"localhost-*/{role}.json"), key=lambda p: p.stat().st_mtime, reverse=True)
    if not cands:
        return None
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(cands[0], dst)
    print(f"→ ported '{role}' login {cands[0].parent.name} → localhost-{port}")
    return dst


def prepare(session, base, scr, state_def, man):
    """Open the screen in the given state; returns the final path (to detect a lost login)."""
    if MOCKED.pop(session, False):                   # the previous state's mock must not leak into this one
        cli(session, "unroute", check=False)
    if state_def:
        MOCKED[session] = True
        args = ["route", state_def["route"], "--status", str(state_def.get("status", 200))]
        if "body" in state_def:
            body = state_def["body"]
            args += ["--body", body if isinstance(body, str) else json.dumps(body), "--content-type", "application/json"]
        cli(session, *args)
    cli(session, "goto", base + scr["route"])
    time.sleep(int(scr.get("settle", man.get("settle", 300))) / 1000)
    # Masks are NOT hidden: a planner reading the shot must see the real screen. Their boxes go into a sidecar
    # json and design-img.py ignores them in the diff (the 2026-11-06 test: hidden masks left blank spots).
    css = FREEZE
    # Quiet page: no new network resource and every <img> complete for 3 checks in a row (≤ 3 s) — late icons and
    # lazy images were the noise of the first noise test (ISTL-7958 /leads sidebar, 1.19 % «changed» with no change).
    js = ("async () => { const z=ms=>new Promise(r=>setTimeout(r,ms)); let last=-1, ok=0;"
          " for (let i=0;i<20&&ok<3;i++){ const n=performance.getEntriesByType('resource').length;"
          " const done=[...document.images].every(im=>im.complete); ok=(n===last&&done)?ok+1:0; last=n; await z(150);} "
          "const s=document.createElement('style'); s.id='design-shots-freeze'; s.textContent=" + json.dumps(css) +
          "; document.head.appendChild(s); await document.fonts.ready; "
          "await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))); "
          "const o=" + json.dumps(scr.get("selector")) + "; const r0=o&&document.querySelector(o)?document.querySelector(o).getBoundingClientRect():{left:0,top:0};"
          " const m=[]; for (const sel of " + json.dumps(scr.get("mask", [])) + ") for (const e of document.querySelectorAll(sel)) {"
          " const r=e.getBoundingClientRect(); if (r.width&&r.height) m.push([Math.floor(r.left-r0.left)-4,Math.floor(r.top-r0.top)-4,"
          "Math.ceil(r.right-r0.left)+4,Math.ceil(r.bottom-r0.top)+4]); }"
          " return JSON.stringify({p: location.pathname, m}) }")
    for attempt in range(3):                         # the page navigated mid-wait (a redirect) → wait on the new page
        try:
            out = cli(session, "eval", js)
            break
        except RuntimeError as e:
            if "context was destroyed" not in str(e) or attempt == 2:
                raise
            time.sleep(1)
    mm = re.search(r'"(\{.*\})"', out)
    try:
        d = json.loads(json.loads('"' + mm.group(1) + '"')) if mm else {}
    except Exception:
        d = {}
    return d.get("p", ""), d.get("m", [])


def blank_share(png):
    """Share of the most common colour (thumbnail) — a cheap «did the screen load?» check."""
    try:
        from PIL import Image
        im = Image.open(png).convert("RGB").resize((64, 64))
        return max(c for c, _ in im.getcolors(4096) or [(0, 0)]) / (64 * 64)
    except Exception:
        return 0.0


def shoot(scr, session, phase, base, port, man, marks, outdir, work):
    rows, marks_out = [], []
    role = scr.get("role", "guest")
    if role != "guest":
        st = login_state(port, role)
        if not st:
            return [{"id": scr["id"], "status": "error", "note": f"no saved '{role}' login on any port"}], []
        cli(session, "goto", base + "/auth/login")
        cli(session, "state-load", str(st))
    states = scr.get("states") or {"default": None}
    widths = scr.get("widths", [1280])
    if phase == "marks":                             # boxes on the widest width, default state only
        widths, states = [max(widths)], {"default": states.get("default")}
    for w in widths:
        cli(session, "resize", str(w), str(scr.get("height", 900 if w >= 768 else 844)))
        for sname, sdef in states.items():
            name = f"{scr['id']}--{sname}--{w}"
            try:
                final, mask_boxes = prepare(session, base, scr, sdef, man)
                if role != "guest" and final.startswith("/auth"):
                    rows.append({"id": scr["id"], "state": sname, "width": w, "status": "login-lost", "note": final})
                    continue
                if phase == "marks":
                    sel_list = [m for m in marks if m["screen"] == scr["id"]]
                    js = ("() => { const o=" + json.dumps(scr.get("selector")) + "; const r0=o?document.querySelector(o)?.getBoundingClientRect():{left:0,top:0};"
                          " return JSON.stringify(" + json.dumps([m["selector"] for m in sel_list]) +
                          ".map(s=>{const e=document.querySelector(s); if(!e) return null; const r=e.getBoundingClientRect();"
                          " return [Math.round(r.left-r0.left),Math.round(r.top-r0.top),Math.round(r.right-r0.left),Math.round(r.bottom-r0.top)]})) }")
                    out = cli(session, "eval", js)
                    mm = re.search(r'(\[.*\])', out.replace('\\"', '"'))
                    boxes = json.loads(mm.group(1)) if mm else []
                    for m, b in zip(sel_list, boxes):
                        marks_out.append({**m, "width": w, "image": f"{name}.png", "box": b})
                    continue
                f = outdir / f"{name}.png"
                cli(session, *(["screenshot"] + ([scr["selector"]] if scr.get("selector") else []) + [f"--filename={f}"]))
                f.with_suffix(".mask.json").write_text(json.dumps(mask_boxes))
                row = {"id": scr["id"], "state": sname, "width": w, "file": str(f.relative_to(work)), "status": "ok",
                       "path": final}
                if final.rstrip("/") != scr["route"].split("?")[0].rstrip("/"):
                    row["note"] = f"landed on {final}, not {scr['route']}"
                blank = 0.0 if scr.get("selector") else blank_share(f)   # an element (a button) may be one colour
                if blank > 0.85:                     # one colour fills the shot: a spinner page, an unloaded screen
                    row["note"] = (row.get("note", "") + f" · {int(blank * 100)}% одного кольору — схоже на незавантажений екран").strip(" ·")
                rows.append(row)
            except Exception as e:                    # one bad screen never sinks the others
                rows.append({"id": scr["id"], "state": sname, "width": w, "status": "error", "note": str(e)[:200]})
    if MOCKED.pop(session, False):
        cli(session, "unroute", check=False)
    return rows, marks_out


def main():
    a = sys.argv[1:]
    if len(a) < 2 or a[1] not in ("before", "after", "marks"):
        die("usage: design-shots.sh <KEY> before|after|marks [--only id,id] [--force]")
    key, phase = a[0], a[1]
    only = set(a[a.index("--only") + 1].split(",")) if "--only" in a else None
    force = "--force" in a
    work = ROOT / ".claude" / "work" / key
    man_p = work / "design" / "shots.json"
    if not man_p.exists():
        die(f"no manifest {man_p} — /dev-design {key} writes it")
    man = json.loads(man_p.read_text())
    wt = ROOT / ".worktrees" / key
    port = port_of(key)
    if not serve_up(port):
        die(f"serve :{port} is down — run worktree-serve.sh {key}")
    base = f"http://localhost:{port}"
    shots = work / "design" / "shots"
    session = f"{key}-design"

    if phase == "after" and not force:
        prev = shots / "after.json"
        if prev.exists() and json.loads(prev.read_text()).get("tree") == tree_id(wt) and not only:
            print(f"SKIP: the tree did not change since the last «after» — {prev}")
            return

    t0 = time.time()
    marks = json.loads((work / "design" / "marks.json").read_text()) if phase == "marks" and (work / "design" / "marks.json").exists() else []
    if phase == "marks" and not marks:
        die("no design/marks.json — /dev-plan writes it from plan.md § Дизайн")
    outdir = shots / ("before" if phase == "marks" else phase)
    outdir.mkdir(parents=True, exist_ok=True)
    picked = [s for s in man["screens"] if (not only or s["id"] in only)
              and (phase != "marks" or any(m["screen"] == s["id"] for m in marks))]
    # one unit = one screen at one width, so a screen with many widths does not hold one worker for the whole run
    todo = picked if phase == "marks" else [{**s, "widths": [w]} for s in picked for w in s.get("widths", [1280])]
    # Units run in parallel, one browser session per worker (≤ 3): a shot is ~2–3 s of waiting on the page, not CPU.
    n = max(1, min(int(os.environ.get("DESIGN_SHOTS_JOBS", "3")), len(todo)))
    sessions = [f"{session}-{i}" for i in range(n)]
    for s in sessions:
        cli(s, "open", "about:blank", check=False)
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(n) as ex:
        results = list(ex.map(lambda ij: shoot(ij[1], sessions[ij[0] % n], phase, base, port, man, marks, outdir, work),
                              enumerate(todo)))
    rows = [r for rs, _ in results for r in rs]
    marks_out = [m for _, ms in results for m in ms]
    for s in sessions:
        cli(s, "close", check=False)

    if phase == "marks":
        (outdir / "marks.json").write_text(json.dumps(marks_out, ensure_ascii=False, indent=1))
        missing = [m["selector"] for m in marks_out if not m["box"]]
        print(f"marks: {len(marks_out)} · not found on the page: {len(missing)} {missing[:5]}")
        print(f"READY: {outdir / 'marks.json'} ({time.time() - t0:.1f} s)")
        return
    (shots / f"{phase}.json").write_text(json.dumps({"tree": tree_id(wt), "at": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
                                                     "shots": rows}, ensure_ascii=False, indent=1))
    ok = sum(r["status"] == "ok" for r in rows)
    for r in rows:
        if r["status"] != "ok" or r.get("note"):
            print(f"🟠 {r['id']} {r.get('state', '')} {r.get('width', '')}: {r['status']} — {r.get('note', '')}")
    print(f"READY: {phase} — {ok}/{len(rows)} shots in {time.time() - t0:.1f} s → {outdir}")


if __name__ == "__main__":
    main()
