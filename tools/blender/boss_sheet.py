"""
CONTACT SHEETS OF THE BOSSES' OWN LOOKS AND THE BESTIARY'S FAMILIES, AS PARTS (Blender, Cycles on
the CPU, headless): what players see today, without the mesh kit.

    lune run tools/vfx/boss_sheet.luau bosses                 # -> tools/vfx/shots/bosses.json
    <venv>/bin/python tools/blender/boss_sheet.py grid IN.json OUT.jpg "TITLE" [cols] [ids=a,b,c] [width]
    <venv>/bin/python tools/blender/boss_sheet.py pairs BEFORE.json AFTER.json OUT.jpg "TITLE" ids=a,b,c [cols]
    <venv>/bin/python tools/blender/boss_sheet.py rows BEFORE.json AFTER.json OUT.jpg "TITLE" ids=a,b,c

`grid` lays the models of IN.json (in order, or just `ids`) out on one sheet; `pairs` puts each id's
before (its kind, plain) beside its after (with its look); `rows` puts a family's kinds before in
the top row and after in the row under it. Pictures are JPEG, kept under 1 MB.
Uses tools/blender/preview.py's layout and lighting (place, grid).
"""

import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import preview  # noqa: E402

try:
    from PIL import Image
except ImportError:
    Image = None

RANK = "EDCBAS"


def to_jpg(png, out, max_bytes=1_000_000):
    img = Image.open(png).convert("RGB")
    q = 88
    while True:
        img.save(out, "JPEG", quality=q, optimize=True)
        if os.path.getsize(out) <= max_bytes or q <= 40:
            break
        q -= 8
        if q <= 56 and img.width > 1400:
            img = img.resize((int(img.width * 0.85), int(img.height * 0.85)), Image.LANCZOS)
    print("wrote", out, os.path.getsize(out) // 1024, "KB")


def label(m):
    r = m.get("rank")
    tag = RANK[r - 1] if isinstance(r, int) and 1 <= r <= 6 else "?"
    if m.get("group") == "mid":
        tag = "mid"
    elif m.get("group") == "world":
        tag = "world"
    return f"{tag} · {m.get('name', m['id'])}"


def grid_sheet(models, out, title, cols=6, width=1800, labels=None, samples=20):
    cells = []
    for i, m in enumerate(models):
        text = labels[i] if labels else label(m)
        cells.append((m, 32, None, text, None, 8))
    png = preview.grid("_boss_sheet", cells, cols, 9.0, 1.0, title, width, use_kit=False, samples=samples)
    to_jpg(png, out)


def load(path):
    return json.load(open(path))["models"]


def pick(models, ids):
    by = {m["id"]: m for m in models}
    return [by[i] for i in ids if i in by]


def main():
    a = sys.argv[1:]
    mode = a[0]
    if mode == "grid":
        src, out, title = a[1], a[2], a[3]
        cols = int(a[4]) if len(a) > 4 and a[4].isdigit() else 6
        models = load(src)
        for x in a[4:]:
            if x.startswith("ids="):
                models = pick(models, x[4:].split(","))
            if x.startswith("width="):
                pass
        width = next((int(x[6:]) for x in a if x.startswith("width=")), 1800)
        grid_sheet(models, out, title, cols, width)
    elif mode == "pairs":
        before, after, out, title = load(a[1]), load(a[2]), a[3], a[4]
        ids = next(x[4:].split(",") for x in a if x.startswith("ids="))
        cols = next((int(x) for x in a[5:] if x.isdigit()), 4)
        width = next((int(x[6:]) for x in a if x.startswith("width=")), 1800)
        bb = {m["id"]: m for m in before}
        ab = {m["id"]: m for m in after}
        models, labels = [], []
        for i in ids:
            if i in bb and i in ab:
                models += [bb[i], ab[i]]
                if bb[i].get("group"):
                    # (a boss: its kind as it stands plain, then in its own look)
                    labels += [f"plain · {bb[i].get('kind', i)}", label(ab[i])]
                else:
                    labels += [f"before · {bb[i].get('name', i)}", f"after · {ab[i].get('name', i)}"]
        grid_sheet(models, out, title, cols, width, labels)
    elif mode == "rows":
        # a family: its kinds before on the top row, after under them (to compare across the row)
        before, after, out, title = load(a[1]), load(a[2]), a[3], a[4]
        ids = next(x[4:].split(",") for x in a if x.startswith("ids="))
        width = next((int(x[6:]) for x in a if x.startswith("width=")), 1800)
        bb = {m["id"]: m for m in before}
        ab = {m["id"]: m for m in after}
        ids = [i for i in ids if i in bb and i in ab]
        models = [bb[i] for i in ids] + [ab[i] for i in ids]
        labels = [f"before · {bb[i].get('name', i)}" for i in ids] + [f"after · {ab[i].get('name', i)}" for i in ids]
        grid_sheet(models, out, title, len(ids), width, labels)
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
