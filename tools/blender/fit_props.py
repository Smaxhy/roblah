"""
THE CITY'S AND THE DUNGEONS' MESHES AS ROBLOX'S OWN SHAPES (BitLeveling): what a lamp, a car, a tree, a
rock or an arch is drawn with where a place may not build meshes (Hunter/PropSolids, read by
Hunter/SolidKit). Each is fitted at the size it is most often laid at, so what is round stays round.
    lune run tools/blender/fit_dump.luau world world.json
    lune run tools/blender/world_layout.luau -- pieces sizes.json
    python fit_props.py fit world.json sizes.json fitted_1.pkl 1/3      (and 2/3, 3/3)
    python fit_props.py write src/shared/Hunter/PropSolids.luau fitted_*.pkl
    python fit_props.py sheet out.png world.json fitted_1.pkl [names]    mesh | solids | the part it lies on
"""
import json
import pickle
import sys

import numpy as np

import fit_solids as FS

MOST = 20
SOFT = {"foliage", "shrub"}


# what no layout happens to hold: how big it is where it does stand
ABOUT = {
    "bell_great": (3.4, 4, 3.4), "car_wreck": (5.4, 4, 11), "lamp_bowl": (1.6, 1, 1.6), "lamp_fallen": (9, 1.4, 1.4), "lamp_stump": (1.2, 3, 1.2),
    "scorch_mark": (8, 0.1, 8), "shopfront": (14, 10, 1), "sign_moon": (3, 3, 0.4), "sign_star": (3, 3, 0.4), "sign_sun": (3, 3, 0.4),
    "stair_tread": (6, 0.6, 1.4), "subway_entrance": (9, 8, 14), "tape_barrier": (8, 3, 0.4),
}


def sized(name, sizes):
    """a mesh's size in studs: as laid; or another variant's (a window row: by its bays); or about that"""
    import re

    if name in sizes:
        return sizes[name]["size"]
    head, _, tail = name.partition("__")
    m = re.match(r"(.*)_(\d+)$", head)
    stem, n = (m.group(1), int(m.group(2))) if m else (head, None)
    for other in sorted(sizes):
        h, _, t = other.partition("__")
        q = re.match(r"(.*)_(\d+)$", h)
        if q and q.group(1) == stem and t == tail:
            x, y, z = sizes[other]["size"]
            return [x * (n / int(q.group(2)) if n and stem.startswith("windows") else 1), y, z]
    return ABOUT.get(head) or ABOUT.get(stem) or (4, 4, 4)


def fit(src, sizes, dst, part=1, of=1):
    rows, sizes = json.load(open(src)), json.load(open(sizes))
    out = {}
    for i, (name, m) in enumerate(sorted(rows.items())):
        if i % of != part - 1:
            continue
        s = np.maximum(0.05, np.array(sized(name, sizes), float))
        v = np.array(m["v"], float)
        v = v / np.maximum(1e-9, np.ptp(v, axis=0)) * s
        tone = m.get("tone")
        if tone is None:
            tone = [sum(m["palette"][k][:3]) / 765 for k in m["paint"]]
        try:
            soft = name.split("__")[0].rstrip("_0123456789") in SOFT
            L = FS.fit(v, m["t"], None, [FS.ink((255, 255, 255))], None, tone, most=MOST, hard=0 if soft else 0.3)
        except Exception as e:  # noqa: BLE001 - one that can't be fitted stays its part
            print("  %s: %s" % (name, e))
            continue
        if soft:
            # (leaves are clumps: a drum the same size round, and a cube, is a ball there)
            for q in L:
                if q["shape"] in ("Cylinder", "Block"):
                    q["shape"], q["z"] = "Ball", np.asarray(q["z"]) * 1.16
        out[name] = (L, s.tolist(), sizes.get(name, {}).get("count", 0))
    pickle.dump(out, open(dst, "wb"))
    n = [len(FS.flat(x[0])) for x in out.values()]
    print("%d meshes, %.1f solids each, %d at most; %d never seen in the layouts" % (len(n), sum(n) / max(1, len(n)), max(n or [0]), sum(1 for x in out.values() if not x[2])))


def write(path, parts):
    import pack_kit as pk

    lists = {}
    for p in parts:
        lists.update(pickle.load(open(p, "rb")))
    white = [FS.ink((255, 255, 255))]
    rows = []
    for name in sorted(lists):
        L, s, _ = lists[name]
        if not L:
            continue
        raw = FS.encode(L, white)
        z = pk.deflate(raw)
        rows.append("\t[%s] = { %d, %d, %s, %g, %g, %g }," % (json.dumps(name), len(z), len(raw), pk.lua_str(pk.text85(z)), *[round(x, 3) for x in s]))
    s = "-- MADE BY tools/blender/fit_props.py, never by hand: the world kit's meshes as Roblox's own shapes, and the size each was\n-- fitted at (Hunter/SolidKit).\nreturn {\n" + "\n".join(rows) + "\n}\n"
    open(path, "w").write(s)
    print("%d props, %d KB" % (len(rows), len(s) // 1024))


def sheet(out, src, fitted, names, px=150):
    from PIL import Image, ImageDraw
    import mk_core as K
    import mk_paint as MP

    rows, F = json.load(open(src)), pickle.load(open(fitted, "rb"))
    names = [n for n in names if n in F] or sorted(F, key=lambda n: -F[n][2])[:40]
    cols = 5
    im = Image.new("RGB", (cols * px * 3, (len(names) + cols - 1) // cols * (px + 14)), (30, 32, 38))
    pen = ImageDraw.Draw(im)
    a, e = np.radians(32), np.radians(-16)
    R = np.array([[1, 0, 0], [0, np.cos(e), -np.sin(e)], [0, np.sin(e), np.cos(e)]]) @ np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    for k, name in enumerate(names):
        L, s, n = F[name]
        m = rows[name]
        v = np.array(m["v"], float)
        v = v / np.maximum(1e-9, np.ptp(v, axis=0)) * s
        far = float(np.linalg.norm(s)) * 1.02
        c = (178, 160, 134)
        mesh = [(v, m["t"], m.get("tone"), c, "SmoothPlastic")]
        solid = [(d[0], d[1], [q["tone"]] * len(d[1]), c, "SmoothPlastic") for q, d in zip(FS.flat(L), FS.draw(L))]
        b = K.block("x", (0, 0, 0), s, 0.0)
        old = [(np.array(b.v), b.f, None, c, "SmoothPlastic")]
        x, y = k % cols * px * 3, k // cols * (px + 14)
        for j, sh in enumerate((mesh, solid, old)):
            im.paste(MP.paint(sh, px, px, far, (0, 0, 0), R, bg=(44, 47, 55)), (x + j * px, y + 14))
        pen.text((x + 3, y + 1), "%s  %d solids, %d parts" % (name, len(FS.flat(L)), n), fill=(230, 230, 235))
    im.save(out)
    print(out, im.size)


if __name__ == "__main__":
    a = sys.argv
    if a[1] == "fit":
        p, of = (int(x) for x in (a[5] if len(a) > 5 else "1/1").split("/"))
        fit(a[2], a[3], a[4], p, of)
    elif a[1] == "sheet":
        sheet(a[2], a[3], a[4], a[5].split(",") if len(a) > 5 else [])
    else:
        write(a[2], a[3:])
