"""
THE SHATTERED SKY'S KIT AND MAP (BitLeveling), from the finished models (sources/sky/kit, whale) and the pack's own
map (sources/sky/world.json, data and nothing else). Nothing is modelled here: every face stays where it is.

    <venv>/bin/python tools/blender/mk_sky_kit.py         writes src/shared/Hunter/SkyKit01... and SkyMap

SkyKit: one line a joint of a piece: where it is, its corners (12 bits each way), its faces, and which of the kit's
colors (ink, body, accent, brass, bone, light) each lot of faces has. Hunter/SkyLook.piece reads one. The same piece
wears other colors in another region: they are not in here (SkyLook.PAINT).
SkyMap: the sixty islands, the roads of stones between them, the outline of each kind of top.
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import mk_sky  # noqa: E402

G = mk_sky.painted()
ROOT = os.path.dirname(os.path.dirname(HERE))
DEST = os.path.join(ROOT, "src", "shared", "Hunter")
SRC = os.path.join(HERE, "sources", "sky")
SIGNS = "".join(chr(c) for c in range(35, 126) if chr(c) not in "\\")[:90]
SLOTS = ["ink", "body", "accent", "brass", "bone", "light"]
NAMES = {"ink": "ink", "cloth": "body", "accent": "accent", "brass": "brass", "bone": "bone", "glow": "light"}
MOST = 170000  # letters a module (Studio takes 200,000)
TOPS = {"sod80": 40, "basin240": 120, "lagoon480": 240, "mesa900": 450}


def text(nums):
    return "".join(SIGNS[n // 90] + SIGNS[n % 90] for n in nums)


def safe(s):
    # ("]]" and ">" together would end the place file's script block: tests/project_check)
    return s.replace("]]" + ">", "]\\093>")


def spikes(v, f, high):
    """the pack's islands wear a ring of plain cones: what stands over the flat face is ours to lay, so they go.
    -> which faces stay (a cone is one loose piece whose tip is over the face)"""
    key, ids = {}, []
    for q in v:
        ids.append(key.setdefault(tuple(np.round(q, 2)), len(key)))
    up = list(range(len(key)))

    def root(a):
        while up[a] != a:
            up[a] = up[up[a]]
            a = up[a]
        return a
    for a, b, c in f:
        a, b, c = root(ids[a]), root(ids[b]), root(ids[c])
        up[a] = b
        up[root(b)] = root(c)
    tip = {}
    for i, q in enumerate(v):
        r = root(ids[i])
        tip[r] = max(tip.get(r, -1e9), q[1])
    return [i for i, t in enumerate(f) if tip[root(ids[t[0]])] <= high + 3]


def piece(path, high=None):
    P, colors = G.parts(path)
    out, many = [], 0
    for name, p in P.items():
        v, f, s = p["v"] - p["at"], p["f"], [NAMES[x] for x in p["s"]]
        if high:
            keep = spikes(p["v"], f, high)
            f, s = [f[i] for i in keep], [s[i] for i in keep]
            used = sorted({i for t in f for i in t})
            new = {o: n for n, o in enumerate(used)}
            v, f = v[used], [[new[i] for i in t] for t in f]
        many += len(f)
        lo, hi = v.min(0), v.max(0)
        q = np.round((v - lo) / np.maximum(hi - lo, 1e-6) * 4095).astype(int)
        lots = []
        for slot in SLOTS:
            k = [i for i, x in enumerate(s) if x == slot]
            if k:
                lots.append("%s = \"%s\"" % (slot, text(np.asarray(f)[k].reshape(-1).tolist())))
        out.append("{ n = \"%s\", up = %s, at = { %s }, lo = { %s }, hi = { %s }, pos = \"%s\", f = { %s } }" % (
            name, '"%s"' % p["parent"] if p["parent"] else "nil", ", ".join("%.3f" % x for x in p["at"]), ", ".join("%.3f" % x for x in lo), ", ".join("%.3f" % x for x in hi), text(q.reshape(-1).tolist()), ", ".join(lots)))
    paint = {NAMES[k]: tuple(int(round(x)) for x in c) for k, c in colors.items()}
    head = "paint = { %s }" % ", ".join("%s = { %d, %d, %d }" % ((k,) + paint[k]) for k in SLOTS if k in paint)
    return "{ %s, %s }" % (head, ", ".join(out)), many


def outline(path, high):
    """the rim of the flat top, corner by corner round it: [(x, z)]"""
    P, _ = G.parts(path)
    pts = []
    for p in P.values():
        v = p["v"]
        for a, b, c in p["f"]:
            n = np.cross(v[b] - v[a], v[c] - v[a])
            if n[1] > 0.99 * np.linalg.norm(n) and abs(v[a][1] - high) < 0.05 and abs(v[b][1] - high) < 0.05:
                pts += [v[a], v[b], v[c]]
    pts = np.unique(np.round(np.array(pts), 2), axis=0)
    a = np.arctan2(pts[:, 2], pts[:, 0])
    return [(float(pts[i][0]), float(pts[i][2])) for i in np.argsort(a)]


def main():
    files = {n[:-4]: os.path.join(SRC, "kit", n) for n in sorted(os.listdir(os.path.join(SRC, "kit")))}
    files["tidehome"] = os.path.join(SRC, "whale", "tidehome.glb")
    books, book, size, tris = [], [], 0, 0
    for n, p in files.items():
        t, k = piece(p, TOPS.get(n))
        tris += k
        t = "K.%s = %s" % (n, safe(t))
        if size + len(t) > MOST:
            books.append(book)
            book, size = [], 0
        book.append(t)
        size += len(t)
    books.append(book)
    for n in os.listdir(DEST):
        if n.startswith("SkyKit") and n[6:8].isdigit():
            os.remove(os.path.join(DEST, n))
    for i, b in enumerate(books):
        with open(os.path.join(DEST, "SkyKit%02d.luau" % (i + 1)), "w") as f:
            f.write("--[[\n\tTHE SHATTERED SKY'S KIT, as text (BitLeveling, shared). Made by tools/blender/mk_sky_kit.py: change it there.\n\tHunter/SkyLook.piece(name) reads one. Two signs are a number (base 90).\n]]\nlocal K = {} :: { [string]: any }\n")
            f.write("\n".join(b) + "\nreturn K\n")
    w = json.load(open(os.path.join(SRC, "world.json")))
    lines = []
    for q in w["islands"]:
        x, y, z = q["centerOfWalkSurface"]
        lines.append("\t{ id = \"%s\", name = \"%s\", region = \"%s\", x = %g, y = %g, z = %g, w = %g, top = \"%s\" }," % (q["id"], q["name"], q["region"], x, y, z, q["width"], q["top"]))
    roads = []
    for r in w["travel"]["jumpRoutes"]:
        a, b = r["launch"], r["landing"]
        roads.append("\t{ from = \"%s\", to = \"%s\", a = { %g, %g, %g }, b = { %g, %g, %g }, n = %d }," % ((r["origin"], r["destination"]) + tuple(a) + tuple(b) + (len(r["pads"]),)))
        # (they stand in a straight line, each as far from the last: checked, so only the ends are kept)
        for k, p in enumerate(r["pads"]):
            t = (k + 1) / (len(r["pads"]) + 1)
            assert all(abs(a[i] + (b[i] - a[i]) * t - p["surface"][i]) < 0.02 for i in range(3)), r["origin"]
            assert p["kit"] == ("turnstone" if k % 4 == 3 else "leapstone")
    tops = ["\t%s = { high = %d, rim = { %s } }," % (n, h, ", ".join("{ %g, %g }" % q for q in outline(files[n], h))) for n, h in TOPS.items()]
    with open(os.path.join(DEST, "SkyMap.luau"), "w") as f:
        f.write("--[[\n\tTHE MAP OF THE SHATTERED SKY (BitLeveling, shared), as the pack has it. Made by tools/blender/mk_sky_kit.py.\n\tislands: the middle of each one's walking face. roads: from the last ground to the first, n stones between,\n\tevery fourth a tall one. tops: the outline of each kind of island's face, round its middle.\n]]\nlocal Map = {}\nMap.islands = {\n" + "\n".join(lines) + "\n}\nMap.roads = {\n" + "\n".join(roads) + "\n}\nMap.tops = {\n" + "\n".join(tops) + "\n}\nreturn Map\n")
    print(len(files), "pieces,", tris, "triangles,", [os.path.getsize(os.path.join(DEST, "SkyKit%02d.luau" % (i + 1))) // 1024 for i in range(len(books))], "KB")


if __name__ == "__main__":
    main()
