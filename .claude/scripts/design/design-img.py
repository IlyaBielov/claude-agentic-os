"""design-img.py — the /dev-design image work: where pixels changed, and labelled copies for the person.

WHY (2026-11-06 prototype): the agent should look only where something changed — a pixel diff finds the zones in
~0.2 s and costs no tokens; the agent then judges intent (planned vs regression vs design mismatch). Labels go on a
COPY: the raw shots stay clean, or the boxes and text would themselves show up as «changes».

Usage:
  design-img.py diff <KEY>          every before/after pair of work/<KEY>/design/shots → shots/diff/<name>.png
                                    (after + red zone boxes) and shots/diff.json; prints one line per changed pair
  design-img.py annotate <in.png> <out.png> <spec.json>
        spec: [{"box":[x1,y1,x2,y2], "n":1, "text":"…", "kind":"plan|ok|bad|note"}] — boxes on the image, a legend
        column on the right so the text never covers the UI
  design-img.py plan-marks <KEY>    plan.md § Дизайн table → design/marks.json (screen · selector · n · text) —
                                    the input of `design-shots.sh <KEY> marks`
  design-img.py plan <KEY>          design/shots/before/marks.json → shots/annot/<image>--plan.png (blue boxes,
                                    the plan's criterion numbers) — what the plan gate shows next to the plan
Last stdout line: READY: … / ERROR: ….
"""
import json, sys
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
CELL, THRESH, MIN_CELLS, NOISE_PCT, GAP = 16, 24, 2, 0.02, 2
COL = {"plan": (44, 99, 235), "ok": (34, 160, 90), "bad": (220, 38, 38), "note": (120, 120, 120)}
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def zones_of(before, after):
    before, after = Path(before), Path(after)
    A = Image.open(after).convert("RGB")
    B = Image.open(before).convert("RGB")
    if B.size != A.size:                       # the page grew/shrank: compare the common area, report the size change
        w, h = min(A.width, B.width), min(A.height, B.height)
        A, B = A.crop((0, 0, w, h)), B.crop((0, 0, w, h))
    m = ImageChops.difference(B, A).convert("L").point(lambda p: 255 if p > THRESH else 0)
    md = ImageDraw.Draw(m)                     # the masks of both shots (dates, counters, rotating hints) never count
    for side in (before, after):
        sc = Path(side).with_suffix(".mask.json")
        for box in (json.loads(sc.read_text()) if sc.exists() else []):
            md.rectangle(box, fill=0)
    W, H = m.size
    small = m.resize(((W + CELL - 1) // CELL, (H + CELL - 1) // CELL), Image.Resampling.BOX)
    hot = {(x, y) for y in range(small.height) for x in range(small.width) if small.getpixel((x, y)) > 0}
    changed = sum(1 for p in m.getdata() if p)
    zones, seen = [], set()
    for c in hot:
        if c in seen:
            continue
        stack, cl = [c], []
        seen.add(c)
        while stack:
            cx, cy = stack.pop()
            cl.append((cx, cy))
            for n in ((cx + dx, cy + dy) for dx in range(-GAP, GAP + 1) for dy in range(-GAP, GAP + 1)):   # cells ≤ 2 apart = one zone
                if n in hot and n not in seen:
                    seen.add(n)
                    stack.append(n)
        if len(cl) >= MIN_CELLS:
            xs, ys = [p[0] for p in cl], [p[1] for p in cl]
            zones.append([min(xs) * CELL, min(ys) * CELL, min(W, (max(xs) + 1) * CELL), min(H, (max(ys) + 1) * CELL)])
    return round(changed / (W * H) * 100, 2), sorted(zones, key=lambda z: (z[1], z[0])), Image.open(after).convert("RGB")


def annotate(img, out, spec):
    im = img if isinstance(img, Image.Image) else Image.open(img).convert("RGB")
    F, FS = ImageFont.truetype(FONT, 15), ImageFont.truetype(FONT, 13)
    pad = 280
    cv = Image.new("RGB", (im.width + pad, max(im.height, 60 + 70 * len(spec))), (250, 250, 248))
    cv.paste(im, (0, 0))
    d = ImageDraw.Draw(cv)
    ly, r = 16, 12
    for s in spec:
        c = COL.get(s.get("kind", "note"), COL["note"])
        if s.get("box"):
            x1, y1, x2, y2 = s["box"]
            d.rectangle([x1, y1, x2, y2], outline=c, width=3)
            bx, by = max(r, x1), max(r, y1)
            d.ellipse([bx - r, by - r, bx + r, by + r], fill=c)
            d.text((bx, by), str(s["n"]), fill="white", font=FS, anchor="mm")
        d.ellipse([im.width + 14, ly, im.width + 14 + 2 * r, ly + 2 * r], fill=c)
        d.text((im.width + 14 + r, ly + r), str(s["n"]), fill="white", font=FS, anchor="mm")
        line, lines = "", []
        for w in str(s.get("text", "")).split():
            t = (line + " " + w).strip()
            if d.textlength(t, font=F) > pad - 56 and line:
                lines.append(line)
                line = w
            else:
                line = t
        lines.append(line)
        for i, t in enumerate(lines):
            d.text((im.width + 46, ly + 3 + i * 19), t, fill=c, font=F)
        ly += max(2 * r, 19 * len(lines)) + 16
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    cv.save(out)


def cmd_diff(key):
    shots = ROOT / ".claude" / "work" / key / "design" / "shots"
    bdir, adir, ddir = shots / "before", shots / "after", shots / "diff"
    if not adir.exists():
        print(f"ERROR: no «after» shots in {adir} — design-shots.sh {key} after")
        sys.exit(2)
    ddir.mkdir(exist_ok=True)
    res = []
    for a in sorted(adir.glob("*.png")):
        b = bdir / a.name
        if not b.exists():
            res.append({"name": a.stem, "status": "no-before"})
            continue
        pct, zones, A = zones_of(b, a)
        row = {"name": a.stem, "changedPct": pct, "zones": zones, "after": str(a.relative_to(shots.parent.parent)),
               "before": str(b.relative_to(shots.parent.parent))}
        if pct >= NOISE_PCT and zones:
            annotate(A, ddir / f"{a.stem}.png", [{"box": z, "n": i + 1, "kind": "bad", "text": f"зона {i + 1}"} for i, z in enumerate(zones)])
            row["overlay"] = str((ddir / f"{a.stem}.png").relative_to(shots.parent.parent))
            row["status"] = "changed"
            print(f"🔵 {a.stem}: {pct}% · {len(zones)} зон(и)")
        else:
            row["status"] = "same"
        res.append(row)
    (shots / "diff.json").write_text(json.dumps(res, ensure_ascii=False, indent=1))
    ch = sum(r["status"] == "changed" for r in res)
    print(f"READY: {ch} of {len(res)} pairs changed → {shots / 'diff.json'}")


def cmd_plan(key):
    shots = ROOT / ".claude" / "work" / key / "design" / "shots"
    mp = shots / "before" / "marks.json"
    if not mp.exists():
        print(f"ERROR: no {mp} — design-shots.sh {key} marks")
        sys.exit(2)
    marks = json.loads(mp.read_text())
    by_img = {}
    for m in marks:
        by_img.setdefault(m["image"], []).append({"box": m.get("box"), "n": m["n"], "kind": "plan",
                                                  "text": m["text"] + ("" if m.get("box") else " (елемент не знайдено)")})
    outs = []
    for img, spec in by_img.items():
        src = shots / "before" / img
        if not src.exists():
            continue
        out = shots / "annot" / f"{Path(img).stem}--plan.png"
        annotate(src, out, spec)
        outs.append(str(out))
    for o in outs:
        print(f"file://{o}")
    print(f"READY: {len(outs)} plan image(s)")


def cmd_plan_marks(key):
    import re
    work = ROOT / ".claude" / "work" / key
    plan = (work / "plan.md").read_text() if (work / "plan.md").exists() else ""
    m = re.search(r"^## Дизайн\s*$(.*?)(?=^## |\Z)", plan, re.M | re.S)
    if not m:
        print("SKIP: plan.md has no «## Дизайн» section")
        return
    marks = []
    for line in m.group(1).splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 4 or cells[0] in ("AC", "") or set(cells[0]) <= set("-: "):
            continue
        sel = re.search(r"`([^`]+)`", cells[2])
        if not sel:
            continue
        acn = re.search(r"\d+", cells[0])           # the badge carries the criterion number the person knows
        marks.append({"screen": cells[1], "selector": sel.group(1), "n": acn.group(0) if acn else len(marks) + 1,
                      "text": f"{cells[0]} — {cells[3]}"[:120]})
    if not marks:
        print("SKIP: «## Дизайн» names no element")
        return
    (work / "design" / "marks.json").write_text(json.dumps(marks, ensure_ascii=False, indent=1))
    print(f"READY: {len(marks)} mark(s) → {work / 'design' / 'marks.json'}")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["diff"] and len(a) == 2:
        cmd_diff(a[1])
    elif a[:1] == ["plan-marks"] and len(a) == 2:
        cmd_plan_marks(a[1])
    elif a[:1] == ["plan"] and len(a) == 2:
        cmd_plan(a[1])
    elif a[:1] == ["annotate"] and len(a) == 4:
        annotate(a[1], a[2], json.load(open(a[3])))
        print(f"READY: {a[2]}")
    else:
        print("ERROR: usage: design-img.py diff <KEY> | plan-marks <KEY> | plan <KEY> | annotate <in> <out> <spec.json>")
        sys.exit(2)
