"""
EVERY WEAPON AS ROBLOX'S OWN SHAPES (BitLeveling): what a weapon is drawn with where a place may not build
meshes (Hunter/WeaponSolids, read by Hunter/SolidKit). The whole weapon is fitted at once, its pieces as
groups, so its parts go where they count most.
    lune run tools/blender/fit_arms.luau in_1.json 1/3      (and 2/3, 3/3)
    python fit_arms.py fit in_1.json fitted_1.pkl            (half an hour for a third; run again, it goes on where it was)
    python fit_arms.py write src/shared/Hunter/WeaponSolids fitted_*.pkl
    python fit_arms.py more src/shared/Hunter/WeaponSolids fitted_*.pkl       (the second pack's, in files of their own)
    python fit_arms.py carnival src/shared/Hunter/WeaponSolids fitted.pkl    (the carnival's six)
    python fit_arms.py measure src/shared/Hunter/WeaponSolids fitted.pkl     (the Measure's eighteen: mz_, mk_, ml_)
    python fit_arms.py late src/shared/Hunter/WeaponSolids fitted.pkl        (Kettlehorn's six and what got away's twelve)
    python fit_arms.py system src/shared/Hunter/WeaponSolids fitted.pkl      (THE SYSTEM's six: bn_)
    lune run tools/blender/tie_arms        after any of these: the rods that keep a chain and the like in one piece
    python fit_arms.py sheet out.png in_1.json fitted_1.pkl id,id,...      mesh | solids | the old blocks
"""
import json
import os
import pickle
import sys

import fit_solids as FS

MOST, LEFT, FILE = 40, 24, 180_000


def fit(src, dst):
    rows = json.load(open(src))
    # (some ten seconds each: what an earlier run finished is kept)
    out = pickle.load(open(dst, "rb")) if os.path.exists(dst) else {}
    for i, (name, m) in enumerate(sorted(rows.items())):
        if name in out:
            continue
        palette = [FS.ink((255, 255, 255)) for _ in range(m["pieces"])]
        try:
            out[name] = FS.fit(m["v"], m["t"], m["group"], palette, m["group"], m["tone"], most=LEFT if name.endswith("@L") else MOST, keep=[bool(k) for k in m["keep"]], hard=0.3)
        except Exception as e:  # noqa: BLE001 - one weapon that can't be fitted keeps its blocks
            print("  %s: %s" % (name, e))
        if i % 10 == 9:
            pickle.dump(out, open(dst, "wb"))
            print("  %d of %d" % (i + 1, len(rows)), flush=True)
    pickle.dump(out, open(dst, "wb"))
    n = [len(FS.flat(L)) for L in out.values()]
    print("%d weapons, %.1f solids each, %d at most" % (len(n), sum(n) / max(1, len(n)), max(n or [0])))


# (each pack's pages and its index: the first pack's, the second's, the Measure's, the carnival's: carnival_items.py)
PAGES = {"write": (1, "init"), "more": (51, "More"), "late": (61, "Late"), "measure": (71, "Measure"), "system": (75, "System"), "carnival": (81, "Carnival"), "sky": (91, "Sky")}


def write(folder, parts, which="write"):
    import pack_kit as pk

    lists = {}
    for p in parts:
        lists.update(pickle.load(open(p, "rb")))
    os.makedirs(folder, exist_ok=True)
    white = [FS.ink((255, 255, 255))]
    files, rows, size, index = [], [], 0, {}
    first, idx = PAGES[which]
    for name in sorted(lists):
        if not lists[name]:
            continue
        raw = FS.encode(lists[name], white)
        z = pk.deflate(raw)
        row = "\t[%s] = { %d, %d, %s }," % (json.dumps(name), len(z), len(raw), pk.lua_str(pk.text85(z)))
        if size + len(row) > FILE:
            files.append(rows)
            rows, size = [], 0
        rows.append(row)
        size += len(row) + 1
        index[name] = first + len(files)
    files.append(rows)
    head = "-- MADE BY tools/blender/fit_arms.py, never by hand: weapons as Roblox's own shapes (Hunter/ArmSolids).\nreturn {\n"
    total = 0
    for i, r in enumerate(files):
        s = head + "\n".join(r) + "\n}\n"
        open(os.path.join(folder, "Arms%02d.luau" % (first + i)), "w").write(s)
        total += len(s)
    s = head + "\n".join("\t[%s] = %d," % (json.dumps(k), v) for k, v in sorted(index.items())) + "\n}\n"
    open(os.path.join(folder, idx + ".luau"), "w").write(s)
    print("%d weapons in %d files, %d KB" % (len(index), len(files), (total + len(s)) // 1024))


def sheet(out, src, fitted, ids, px=300):
    """a picture: every weapon as its mesh, as solids, and as the plain blocks of before"""
    import numpy as np
    from PIL import Image, ImageDraw
    import mk_paint as MP
    import mk_core as K

    rows, L = json.load(open(src)), pickle.load(open(fitted, "rb"))
    ids = [i for i in ids if i in rows] or sorted(rows)[:12]
    cols = 4
    sheet_ = Image.new("RGB", (cols * px, ((len(ids) + cols - 1) // cols) * (px + 14)), (30, 32, 38))
    pen = ImageDraw.Draw(sheet_)
    # (seen from the side its flat shows, the tip up, a little turned)
    a, e = np.radians(62), np.radians(-8)
    R = np.array([[1, 0, 0], [0, np.cos(e), -np.sin(e)], [0, np.sin(e), np.cos(e)]]) @ np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    for k, name in enumerate(ids):
        m = rows[name]
        v, t = np.array(m["v"], float), m["t"]
        mid, far = (v.max(0) + v.min(0)) / 2, float(np.ptp(v, axis=0).max()) * 1.08
        kind = lambda i: "Neon" if m["inks"][i][1] == "Neon" else "SmoothPlastic"  # noqa: E731
        g = np.array(m["group"])
        mesh = [(v, [t[j] for j in np.nonzero(g == i)[0]], [m["tone"][j] for j in np.nonzero(g == i)[0]], m["inks"][i][0], kind(i)) for i in sorted(set(m["group"]))]
        solid = []
        flat = FS.flat(L.get(name, []))
        for q, d in zip(flat, FS.draw(L.get(name, []))):
            solid.append((d[0], d[1], [q["tone"]] * len(d[1]), m["inks"][q["group"]][0], kind(q["group"])))
        old = []
        for at, z, c, mat in m["boxes"]:
            b = K.block("x", at, z, 0.0)
            old.append((np.array(b.v), b.f, None, c, "Neon" if mat == "Neon" else "SmoothPlastic"))
        x, y = k % cols * px, k // cols * (px + 14)
        for j, sh in enumerate((mesh, solid, old)):
            w = px // 3
            if sh:
                sheet_.paste(MP.paint(sh, w, px, far * w / px, mid, R, bg=(44, 47, 55)), (x + j * w, y + 14))
        pen.text((x + 3, y + 1), "%s  %d" % (name, len(flat)), fill=(230, 230, 235))
    sheet_.save(out)
    print(out, sheet_.size)


if __name__ == "__main__":
    if sys.argv[1] == "fit":
        fit(sys.argv[2], sys.argv[3])
    elif sys.argv[1] == "sheet":
        sheet(sys.argv[2], sys.argv[3], sys.argv[4], (sys.argv[5].split(",") if len(sys.argv) > 5 else []))
    else:
        write(sys.argv[2], sys.argv[3:], sys.argv[1])
