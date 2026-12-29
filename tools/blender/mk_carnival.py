"""
THE NIGHT CARNIVAL (BitLeveling): its fifteen creatures, as they came (sources/carnival/creatures/*.glb,
read by glb_pack.py: nothing is modelled here), in packs of their own beside the other monsters', so
making those again never touches these:

    src/shared/Hunter/CarnivalPack      their meshes, joints and plain blocks (Hunter/MonsterKit reads it)
    src/shared/Hunter/CarnivalSolids    their stand-in shapes, where no mesh may be built (Hunter/MonsterSolids)

    <venv>/bin/python tools/blender/mk_carnival.py pack               the first (a minute)
    <venv>/bin/python tools/blender/mk_carnival.py fit out.pkl [ids]  the second: the fitting (some minutes)
    <venv>/bin/python tools/blender/mk_carnival.py write out.pkl      the second: written down
    <venv>/bin/python tools/blender/mk_carnival.py sheet out.png [ids]       mesh, stand-ins, from afar
    <venv>/bin/python tools/blender/mk_carnival.py view out.png [ids] [views=0:4,-35:8]
Its weapons and worn pieces: carnival_items.py.
"""
import hashlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
SRC = os.path.join(HERE, "sources", "carnival", "creatures")

# id: size (what the game makes the kind bigger by), gait, how high it hangs over the floor in studs, is its
# body soft (round shapes stand in for it, not blocks), how many shapes stand in for it
KINDS = {
    "stubbit": (0.9, "hop", 0, False, "kind"),
    "wickskate": (1.0, "biped", 0, False, "kind"),
    "ratchet": (1.4, "quad", 0, False, "kind"),
    "vesperlace": (1.3, "flyer", 1.6, True, "kind"),
    "drub": (1.45, "biped", 0, False, "kind"),
    "selvage": (1.5, "biped", 0, False, "kind"),
    "hushpipe": (1.7, "slither", 0, True, "kind"),
    "giltstride": (1.8, "quad", 0, True, "kind"),
    "sundial": (2.2, "golem", 0, False, "rays"),
    "snips": (1.8, "biped", 0, False, "kind"),
    "pavilion": (2.3, "spider", 0, False, "tent"),
    "brassmaw": (2.4, "quad", 0, True, "kind"),
    "tollbelly": (3.2, "stomp", 0, True, "mid"),
    "votive": (3.2, "biped", 0, False, "mid"),
    "last_guest": (5.0, "biped", 0, False, "boss"),
}
# (at most 80 with what is laid by hand: tests/monster_solids_check)
NEAR = {"kind": 64, "tent": 55, "rays": 48, "mid": 68, "boss": 72}
FIRST = {"kind": 30, "tent": 30, "rays": 28, "mid": 40, "boss": 44}


def row(i):
    """what the packers read of a kind; and what its file holds, so a new one is packed anew"""
    size, gait, hover, soft, big = KINDS[i]
    # (its box is worked out from the body, mk_stand: these only say how high it hangs)
    return dict(id=i, fam="carnival", rank=6, s=size, root=[2, 2, 2], rootY=1.0, hip=float(hover), gait=gait, boss=big in ("mid", "boss") or None,
                file=hashlib.sha1(open(os.path.join(SRC, i + ".glb"), "rb").read() + open(os.path.join(HERE, "glb_pack.py"), "rb").read()).hexdigest())


def make(i):
    import glb_pack
    import mk_kinds as mk

    k = mk.KINDS[i]
    return glb_pack.mon(i, os.path.join(SRC, i + ".glb"), k, k["s"], KINDS[i][3])


# ── stand-ins laid by hand: a striped cone, a gown, a ring, a star. The fitting makes blocks of those ────────
def rod_(q, a, b, w, slot, shape="Cylinder", flat=None):
    """from one point to another, so wide (flat: and so thick, a plank)"""
    import numpy as np

    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    x = d / np.linalg.norm(d)
    y = np.cross((0, 0, 1) if abs(x[2]) < 0.9 else (0, 1, 0), x)
    y /= np.linalg.norm(y)
    return dict(q, shape=shape, c=(a + b) / 2, R=np.stack([x, y, np.cross(x, y)], 1), z=np.array([np.linalg.norm(d), w, flat or w]), slot=slot, tone=1.0, hoop=0, keep=True, twin=None, look="", clear=0.0, laid=True)


def swap(rows, first, gone, new):
    """those out, these in, among the first there are"""
    head, tail = [q for q in rows[:first] if not gone(q)], [q for q in rows[first:] if not gone(q)]
    return head + new + tail, len(head) + len(new)


def lay(i, m, rows, first, gs):
    import math

    import numpy as np

    size = KINDS[i][0]
    G = {m.order[j]: k for k, (j, r, p) in enumerate(gs)}
    at = lambda *p: np.array(p, float) / size  # noqa: E731  (in studs, as the file has it)
    of = lambda J: dict(next(q for q in rows if q["group"] == G[J]))  # noqa: E731

    def cone(q, slot, rings, wide=0.0):
        """round slabs on top of each other: [(height, radius)]; wide: two side by side, so far apart"""
        out = []
        for (y0, r0), (y1, r1) in zip(rings, rings[1:]):
            for x in ((-wide * r0, wide * r0) if wide else (0,)):
                r = (r0 + r1) / 2
                out.append(rod_(q, at(x, y0, 0), at(x, y1, 0), 2 * r / size, slot))
        return out

    def stripes(q, rings, inks, n=12, thick=0.12, turn=0.5, axis=(0, 0)):
        """planks from ring to ring, one colour beside the other"""
        out = []
        for (y0, r0), (y1, r1) in zip(rings, rings[1:]):
            for k in range(n):
                a = (k + turn) / n * 2 * math.pi
                d = np.array([math.sin(a), 0, -math.cos(a)])
                p, e = at(axis[0], y0, axis[1]) + d * r0 / size, at(axis[0], y1, axis[1]) + d * r1 / size
                w = 2 * (0.62 * r0 + 0.38 * r1) * math.tan(math.pi / n)
                z = (e - p) / np.linalg.norm(e - p)
                x = np.array([math.cos(a), 0, math.sin(a)])
                b = rod_(q, p, e, w / size, inks[k % len(inks)], "Block", thick / size)
                b["R"] = np.stack([z, x, np.cross(z, x)], 1)
                out.append(b)
        return out

    if i == "pavilion":
        q = of("Canopy")
        new = cone(q, "cloth", [(5.0, 2.3), (5.4, 1.5), (5.8, 0.9), (6.6, 0.4)]) + stripes(q, [(5.16, 2.88), (5.95, 1.5), (7.08, 0.2)], ["accent", "bone", "cloth", "bone"], 16)
        return swap(rows, first, lambda q: q["group"] == G["Canopy"] and q["slot"] != "brass", new)
    if i == "selvage":
        q = of("Head")
        hat = lambda q: q["group"] == G["Head"] and q["slot"] in ("cloth", "accent", "brass") and q["c"][1] * size > 5.6  # noqa: E731
        new = [rod_(q, at(0, 5.78, 0), at(0, 6.0, 0), 4.3 / size, "cloth"), rod_(q, at(0, 5.98, 0), at(0, 6.14, 0), 3.2 / size, "accent"), rod_(q, at(0, 6.13, 0), at(0, 6.4, 0), 2.5 / size, "brass")]
        new += [rod_(q, at(0, 6.3, 0), at(-0.12, 7.0, 0), 1.95 / size, "accent"), rod_(q, at(-0.1, 6.9, 0), at(-0.45, 7.6, 0), 1.35 / size, "cloth"), rod_(q, at(-0.42, 7.5, 0), at(-1.0, 8.1, 0), 0.85 / size, "accent"), rod_(q, at(-0.95, 8.02, 0), at(-1.95, 8.5, 0), 0.42 / size, "cloth"), rod_(q, at(-2.02, 8.14, 0), at(-2.02, 8.56, 0), 0.6 / size, "brass")]
        return swap(rows, first, hat, new)
    if i == "votive":
        q = of("Torso")
        gown = lambda q: q["group"] == G["Torso"] and q["slot"] in ("cloth", "ink") and q["c"][1] * size < 9.7 or q["group"] == G["Torso"] and q["slot"] == "brass" and q["c"][1] * size < 7  # noqa: E731
        new = cone(q, "cloth", [(0, 3.05), (1.1, 3.05), (2.3, 2.3), (4.4, 1.75), (6.7, 1.05)], 0.2) + cone(q, "ink", [(6.7, 1.0), (7.7, 1.35), (8.8, 1.55), (9.6, 1.0)], 0.2)
        for y, x, w in ((0.96, 0.8, 2.94), (2.33, 0.62, 2.46), (6.6, 0.0, 1.36)):
            new += [rod_(q, at(k, y - 0.14, 0), at(k, y + 0.14, 0), 2 * w / size, "brass") for k in ((-x, x) if x else (0,))]
        return swap(rows, first, gown, new)
    if i == "sundial":
        q = of("Head")
        J = "RimFront" if not any(r["group"] == G["Head"] and r["slot"] == "brass" for r in rows) else "Head"
        disc = lambda q: q["slot"] == "brass" and q["shape"] in ("Cylinder", "Ball") and min(sorted(q["z"])[1:]) * size > 3.4  # noqa: E731
        q = next((dict(r) for r in rows if disc(r)), dict(q, group=G[J]))
        new = []
        for k in range(12):
            a = k / 12 * 2 * math.pi
            d = np.array([math.sin(a), math.cos(a), 0])
            c = at(0, 4.45, -0.35)
            new.append(rod_(q, c + d * 1.2 / size, c + d * 2.4 / size, 0.66 / size, "brass", "Block", 0.3 / size))
            new.append(rod_(q, c + d * 2.45 / size, c + d * 3.25 / size, 0.28 / size, "brass", "Block", 0.24 / size))
        return swap(rows, first, disc, new)
    if i == "drub":
        q = of("Torso")
        new = [rod_(q, at(0, 2.865, z) - d * L / size, at(0, 2.865, z) + d * L / size, w / size, slot, "Block", 0.3 / size) for z, L, w, slot in ((-1.28, 1.38, 0.44, "cloth"), (-1.36, 0.82, 0.34, "accent")) for k in range(4) for d in [np.array([math.sin(k * math.pi / 4), math.cos(k * math.pi / 4), 0])]]
        disc = lambda q: q["group"] == G["Torso"] and q["slot"] == "accent" and q["c"][2] * size < -1.0  # noqa: E731
        return swap(rows, first, disc, new)
    if i == "wickskate":
        ring = lambda q: q["group"] in (G["Head"], G["Torso"]) and q["slot"] == "brass" and q["c"][1] * size > 4.3  # noqa: E731
        q = next(dict(r) for r in rows if ring(r))
        mid, r, n = at(0, 5.1, 0), 0.6 / size, 10
        P = [mid + np.array([math.sin(k / n * 2 * math.pi), math.cos(k / n * 2 * math.pi), 0]) * r for k in range(n + 1)]
        return swap(rows, first, ring, [rod_(q, at(0, 4.1, 0), at(0, 4.62, 0), 0.24 / size, "brass")] + [rod_(q, a, b, 0.17 / size, "brass") for a, b in zip(P, P[1:])])
    return rows, first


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
    mk.FAMS["carnival"] = list(KINDS)
    mk.make = make
    P.MAKE = make
    P.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "CarnivalPack")
    S.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "CarnivalSolids")
    S.NEAR, S.FIRST = NEAR, FIRST
    MR.size_of = lambda i, kinds: KINDS[i][4]
    S.OWN = {i: (lambda m, rows, first, gs, i=i: lay(i, m, rows, first, gs)) for i in ("pavilion", "selvage", "votive", "sundial", "drub", "wickskate")}
    return mk, P, S


def poses(src, out, px, views, cols, S):
    """a sheet of what tools/blender/carnival_poses.luau wrote: each creature in each pose, on its floor"""
    import json

    import numpy as np
    from PIL import Image, ImageDraw

    import mk_paint as Q
    import mk_view as V

    shots = json.load(open(src))
    kinds = []
    for q in shots:
        if q["kind"] not in kinds:
            kinds.append(q["kind"])
    tiles = []
    for kind in kinds:
        m = S.model(kind)
        tall = max(float((np.array(g.v)[:, 1]).max()) for _, g, _, _, _ in m.pieces) * KINDS[kind][0]
        for q in (q for q in shots if q["kind"] == kind):
            M = {}
            for n, c in q["joints"].items():
                T = np.eye(4)
                T[:3, 3], T[:3, :3] = c[:3], np.array(c[3:]).reshape(3, 3)
                b = np.eye(4)
                b[:3, :3] *= q["size"]
                b[:3, 3] = -np.array(m.joints[n]["at"]) * q["size"]
                M[n] = T @ b
            was, V.posed = V.posed, lambda _m, _p, M=M: M
            res = V.shapes(m)
            V.posed = was
            # (the floor under it, as wide as it is tall: what goes through it is seen)
            g = 0.62 * tall
            res.append((np.array([[-g, 0, -g], [g, 0, -g], [g, 0, g], [-g, 0, g], [-g, -0.02, -g], [g, -0.02, -g], [g, -0.02, g], [-g, -0.02, g]]), [[0, 1, 2, 3], [3, 2, 1, 0]], [(168, 160, 150)] * 2, (255, 255, 255), "SmoothPlastic"))
            for yaw, tip in views:
                im = Q.auto(res, px, px, yaw, tip)
                im = Image.fromarray(im) if isinstance(im, np.ndarray) else im
                ImageDraw.Draw(im).text((4, 3), "%s %s" % (kind if q["pose"] == "idle" else "", q["pose"]), fill=(20, 20, 30))
                tiles.append((kind, im))
    if cols:
        rows = [tiles[k:k + cols] for k in range(0, len(tiles), cols)]
    else:
        rows = [[x for x in tiles if x[0] == k] for k in kinds]
    W = max(len(r) for r in rows)
    sheet = Image.new("RGB", (W * px, len(rows) * px), (214, 219, 232))
    for y, r in enumerate(rows):
        for x, (_, im) in enumerate(r):
            sheet.paste(im, (x * px, y * px))
    sheet.save(out)
    print(out, sheet.size)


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
    elif what == "poses":
        poses(a[0], a[1], int(opt.get("px", 220)), [tuple(float(q) for q in v.split(":")) for v in opt.get("views", "-32:8").split(",")], int(opt.get("cols", 0)), S)
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    # (its designs are looked up by their module's name: this one's, not __main__'s)
    import mk_carnival

    mk_carnival.main()
