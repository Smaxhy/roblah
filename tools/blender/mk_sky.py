"""
THE SHATTERED SKY (BitLeveling): its creatures and beasts, as they came (sources/sky/*/*.glb, read by glb_pack.py:
nothing is modelled here), in packs of their own beside the other monsters' (the way of mk_carnival.py):

    src/shared/Hunter/SkyPack      their meshes, joints and plain blocks (Hunter/MonsterKit reads it)
    src/shared/Hunter/SkySolids    their stand-in shapes, where no mesh may be built (Hunter/MonsterSolids)

    <venv>/bin/python tools/blender/mk_sky.py pack
    <venv>/bin/python tools/blender/mk_sky.py fit out.pkl [ids]     the stand-ins: the fitting (some minutes)
    <venv>/bin/python tools/blender/mk_sky.py write out.pkl         the stand-ins: written down
    <venv>/bin/python tools/blender/mk_sky.py sheet out.png [ids]   mesh, stand-ins, from afar
    <venv>/bin/python tools/blender/mk_sky.py view out.png [ids] [views=0:4,-35:8] [px=300] [cols=1]
What is built out of the kit (islands, stones, trees): mk_sky_kit.py. Weapons and worn things: sky_items.py.
"""
import hashlib
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
SRC = os.path.join(HERE, "sources", "sky")

# id: file, size (what the game makes the kind bigger by), gait, how high it hangs over the floor, soft (round shapes
# stand in for it, not blocks), how many shapes stand in for it, scale (what is made of the file's own size)
KINDS = {
    "burrowbud": ("monsters/burrowbud", 0.9, "quad", 0, True, "kind", 1),
    "millseed": ("monsters/millseed", 1.0, "biped", 0, False, "kind", 1),
    "kilnclaw": ("monsters/kilnclaw", 1.4, "spider", 0, False, "kind", 1),
    "coalskip": ("monsters/coalskip", 1.4, "spider", 0, False, "kind", 1),
    "prismray": ("monsters/prismray", 1.5, "flyer", 2.4, False, "kind", 0.8),
    "coilfin": ("monsters/coilfin", 1.45, "float", 1.6, True, "kind", 0.9),
    "nightpome": ("monsters/nightpome", 1.8, "biped", 0, True, "kind", 1),
    "sicklestem": ("monsters/sicklestem", 1.7, "biped", 0, False, "kind", 0.9),
    "breakwater": ("guardians/breakwater", 3.2, "quad", 0, False, "mid", 1),
    "sleetback": ("monsters/sleetback", 1.9, "quad", 0, False, "kind", 0.9),
    "chimeveil": ("monsters/chimeveil", 1.9, "float", 1.8, True, "kind", 0.9),
    "oathcoil": ("monsters/oathcoil", 2.1, "serpent", 0, True, "kind", 0.9),
    "sunvice": ("monsters/sunvice", 2.2, "float", 1.4, False, "kind", 0.85),
    "snowquill": ("guardians/snowquill", 3.6, "float", 1.0, False, "mid", 0.9),
    "loadbearer": ("boss/loadbearer", 8.0, "biped", 0, False, "boss", 0.7),
    # (a beast's design is as big as it is ridden: Hunter/Rides.SEAT)
    "mount_longwake": ("mounts/longwake", 1.0, "quad", 0, True, "kind", 0.7),
    "mount_rushplume": ("mounts/rushplume", 1.0, "biped", 0, True, "kind", 0.62),
    "mount_driftsaber": ("mounts/driftsaber", 1.0, "quad", 0, True, "kind", 0.7),
}
# (a beast that is ridden walks by client/BeastGait: its joints have the names that knows)
WALKS = {"Torso": "Body", "ArmR": "LegR1", "ForearmR": "ShinR1", "HandR": "PawR1", "LegR": "LegR2", "ShinR": "ShinR2", "FootR": "PawR2",
         "ArmL": "LegL1", "ForearmL": "ShinL1", "HandL": "PawL1", "LegL": "LegL2", "ShinL": "ShinL2", "FootL": "PawL2"}
# (a bird on two legs has the hind ones, with one joint more: client/BeastGait `two`)
BIRD = {"Torso": "Body", "LegR": "LegR2", "ShinR": "ShinR2", "AnkleR": "HockR2", "FootR": "PawR2", "LegL": "LegL2", "ShinL": "ShinL2", "AnkleL": "HockL2", "FootL": "PawL2"}
NEAR = {"kind": 60, "mid": 68, "boss": 72}
FIRST = {"kind": 30, "mid": 40, "boss": 44}


def path(i):
    return os.path.join(SRC, KINDS[i][0] + ".glb")


# where a rider of ours sits on the Longwake, in studs as it is ridden: how high the seat is, how far before and behind
# the middle it goes, half its width. The pack's saddle is as wide as a table: our Hunters' legs are straight, so they
# would go right through it. It keeps its front, its back and its sides, and gets a narrow seat they can sit astride
SEATS = {
    "longwake": dict(k=0.7, y=7.86, z=1.3, w=0.42, step=0.8, slope=0.70, z0=0.0),
    "rushplume": dict(k=0.62, y=8.14, z=1.2, w=0.42, step=0.8, slope=0.70, z0=0.36),
    "driftsaber": dict(k=0.7, y=7.96, z=1.3, w=0.42, step=0.8, slope=0.70, z0=0.60),
}


def seat(out, who):
    s = SEATS[who]
    low, back = s["y"] - 2.26, s["z0"]
    k = s["k"]
    body, own = out["Body"], out.pop("Saddle")

    # (small faces where it is cut down, so that it follows the legs)
    def split(v, f, c, most, times):
        for _ in range(times):
            pts = [tuple(q) for q in v]
            ids, nf, nc = {tuple(np.round(q, 4)): i for i, q in enumerate(pts)}, [], []

            def mid(a, b):
                q = (np.array(pts[a]) + np.array(pts[b])) / 2
                key = tuple(np.round(q, 4))
                if key not in ids:
                    ids[key] = len(pts)
                    pts.append(tuple(q))
                return ids[key]
            for t, col in zip(f, c):
                q = np.array([pts[i] for i in t])
                edge = max(np.linalg.norm(q[0] - q[1]), np.linalg.norm(q[1] - q[2]), np.linalg.norm(q[2] - q[0]))
                lo, hi = q.min(0), q.max(0)
                if edge > most and lo[2] < back + s["z"] and hi[2] > back - s["z"] and hi[1] > low and min(abs(lo[0]), abs(hi[0])) < 2.6:
                    a, b, e = t
                    ab, be, ea = mid(a, b), mid(b, e), mid(e, a)
                    nf += [(a, ab, ea), (ab, b, be), (ea, be, e), (ab, be, ea)]
                    nc += [col] * 4
                else:
                    nf.append(tuple(t))
                    nc.append(col)
            v, f, c = np.array(pts), nf, nc
        return v, f, c

    def cut(w):
        w = w.copy()
        x, z = np.abs(w[:, 0]), np.abs(w[:, 2] - back)
        top = s["y"] - s["step"] - np.maximum(0, x - s["w"]) * s["slope"]
        top = top + np.maximum(0, z - s["z"]) * 4
        w[:, 1] = np.minimum(w[:, 1], top)
        return w
    v, f, c = split(own["v"].astype(float) * k, own["f"], list(own["s"]), 1.2, 2)
    v = cut(v)
    b, body["f"], body["s"] = split(body["v"].astype(float) * k, body["f"], list(body["s"]), 1.3, 1)
    near = (np.abs(b[:, 2] - back) < s["z"] + 0.6) & (np.abs(b[:, 0]) < 3) & (b[:, 1] > low - 0.6)
    b[near] = cut(b[near]) - (0, 0.04, 0)
    # the seat itself, a rounded ridge
    h, z, y = s["w"], s["z"] + 0.12, s["y"]
    ring = [(-h - 0.05, y - 1.1), (-h, y - 0.16), (-h + 0.14, y), (h - 0.14, y), (h, y - 0.16), (h + 0.05, y - 1.1)]
    pad = [(q[0], q[1], back + e) for e in (-z, z) for q in ring]
    pf = [(i, i + 1, i + 7) for i in range(5)] + [(i, i + 7, i + 6) for i in range(5)]
    pf += [(0, i + 1, i) for i in range(1, 5)] + [(6, 6 + i, 7 + i) for i in range(1, 5)]
    mid = (0, y - 1, back)
    P = np.array(pad)
    flat = []
    for t in pf:
        n = np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]])
        flat.append(t if np.dot(n, P[list(t)].mean(0) - mid) > 0 else (t[0], t[2], t[1]))
    ink = next((q for q in c if q == "ink"), c[0])
    n0, n1 = len(b), len(b) + len(v)
    body["v"] = np.concatenate([b, v, P]) / k
    body["f"] = np.array([tuple(t) for t in body["f"]] + [tuple(int(i) + n0 for i in t) for t in f] + [tuple(int(i) + n1 for i in t) for t in flat])
    body["s"] = list(body["s"]) + c + [ink] * len(flat)


def painted():
    """these files keep a material's color in the corners (COLOR_0), one for each material: put back where it is looked for"""
    import glb_pack

    if getattr(glb_pack, "painted", False):
        return glb_pack
    was = glb_pack.load

    def load(p):
        doc, data = was(p)
        for m in doc["meshes"]:
            for q in m["primitives"]:
                if "COLOR_0" in q["attributes"]:
                    c = glb_pack.numbers(doc, data, q["attributes"]["COLOR_0"]).astype(float)
                    doc["materials"][q["material"]].setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = [float(x) for x in c.mean(0)[:3]] + [1]
        return doc, data

    parts = glb_pack.parts

    def named(p):
        out, names = parts(p)
        who = os.path.basename(p)[:-4]
        if who in SEATS:
            names_ = BIRD if who == "rushplume" else WALKS
            out = {names_.get(n, n): dict(q, parent=names_.get(q["parent"], q["parent"])) for n, q in out.items()}
            seat(out, who)
        return out, names

    glb_pack.load, glb_pack.parts, glb_pack.painted = load, named, True
    return glb_pack


def row(i):
    f, size, gait, hover, soft, big, scale = KINDS[i]
    return dict(id=i, fam="sky", rank=6, s=size, root=[2, 2, 2], rootY=1.0, hip=float(hover), gait=gait, boss=big in ("mid", "boss") or None, scale=scale,
                file=hashlib.sha1(open(path(i), "rb").read() + open(os.path.join(HERE, "glb_pack.py"), "rb").read()).hexdigest())


def make(i):
    import mk_kinds as mk

    k = mk.KINDS[i]
    m = painted().mon(i, path(i), k, k["s"] / KINDS[i][6], KINDS[i][4])
    m.size = k["s"]
    return m


def kit():
    """the packers, for these alone"""
    import mk_kinds as mk
    import mk_pack as P
    import mk_rough as MR
    import mk_solids as S

    mk.KINDS.clear()
    mk.DESIGNS.clear()
    mk.BOSSES.clear()
    for i in KINDS:
        mk.KINDS[i] = row(i)
        mk.DESIGNS[i] = make
    mk.FAMS.clear()
    mk.FAMS["sky"] = list(KINDS)
    mk.make = make
    P.MAKE = make
    P.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "SkyPack")
    S.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "SkySolids")
    S.NEAR, S.FIRST = NEAR, FIRST
    S.OWN = {}
    MR.size_of = lambda i, kinds: KINDS[i][5]
    return mk, P, S


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "pack"
    a = [x for x in sys.argv[2:] if "=" not in x]
    opt = dict(x.split("=", 1) for x in sys.argv[2:] if "=" in x)
    ids = a[1].split(",") if len(a) > 1 else list(KINDS)
    mk, P, S = kit()
    if what == "pack":
        stats = os.path.join(P.pk.OUT, "mk_pack.json")
        had = open(stats).read() if os.path.exists(stats) else None
        P.main(list(KINDS), make)
        # (that list is the other monsters')
        if had is not None:
            open(stats, "w").write(had)
    elif what == "fit":
        S.fit(a[0], ",".join(ids))
    elif what == "write":
        S.write(a[0])
    elif what == "sheet":
        import pickle

        S.sheet(a[0], ids, int(opt.get("px", 230)), None, (-35, 9), pickle.load(open(opt["have"], "rb")) if "have" in opt else None)
    elif what == "view":
        import mk_view as V

        views = [tuple(float(q) for q in v.split(":")) for v in opt.get("views", "0:4,-35:8,-90:4").split(",")]
        V.sheet([S.model(i) for i in ids], a[0], int(opt.get("px", 300)), views, False, False, cols=int(opt.get("cols", 1)))
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    # (its designs are looked up by their module's name: this one's, not __main__'s)
    import mk_sky

    mk_sky.main()
