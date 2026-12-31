"""
WHAT THE NIGHT CARNIVAL LEAVES BEHIND (BitLeveling): its six weapons and four worn things, which came finished
(sources/carnival/items/*.glb, read by glb_pack.py). Every face stays where it is, in the colour it came in; here
is only how each lies in the hand or on the body, and which of it hangs or is drawn. In packs of their own, beside
the others: nothing here touches theirs.

    python tools/blender/carnival_items.py pack           Hunter/WeaponPack/Carnival, CarnivalDesigns, WeaponsCarnival01
                                                          and Hunter/GarbPack/Carnival, CarnivalGarb01, CarnivalFar01
    lune run tools/blender/fit_arms.luau in.json 1/1 paperfang,interval,downbeat,antlerbow,pipeburst,paradehook
    python tools/blender/fit_arms.py fit in.json fitted.pkl
    python tools/blender/fit_arms.py carnival src/shared/Hunter/WeaponSolids fitted.pkl       (the weapons in plain shapes)
    python tools/avatar/garb_wedges.py carnival           Hunter/GarbWedgePack/Carnival, W81   (the worn things in plain shapes)
    python tools/blender/carnival_items.py sheet out.png  a look at them as they are packed
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import glb_pack as G  # noqa: E402
from wk_core import Design, Geo, lathe  # noqa: E402

SRC = os.path.join(HERE, "sources", "carnival", "items")

# (the way it lay -> the way it's held: the tip up +Y, the edge or the shot to -Z)
EDGE_LEFT = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float)  # its -X is the edge
EDGE_RIGHT = np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], float)  # its +X is
BARREL = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)  # its -Z is where it points: the tip

# (up: how far below its middle the fist is: a spear stands on its butt beside you. down: how far over its line)
# what each piece of a weapon is, by its colour's name (Hunter/WeaponKit: Grip is the hand's, Trim what a shiny one gilds)
PIECE = {"ink": "grip", "cloth": "cloth", "accent": "accent", "brass": "trim", "bone": "blade", "glow": "glow"}

ARMS = {
    "paperfang": dict(family="falchion", hold="blade", turn=EDGE_LEFT, k=0.86, piece={"accent": "steel"}, info=dict(oneEdge=True)),
    "interval": dict(family="spear", hold="pole", turn=EDGE_LEFT, k=0.88, up=0.7, piece={"accent": "wing"}, eye=(0, 1.85, -0.42)),
    "downbeat": dict(family="warhammer", hold="maul", turn=EDGE_LEFT, k=0.92, piece={"accent": "steel", "bone": "skin"}, eye=(0, 2.6, -0.8)),
    "antlerbow": dict(family="recurve", hold="bow", turn=EDGE_LEFT, k=0.94, piece={}, info=dict(view="bow")),
    "pipeburst": dict(family="crossbow", hold="blade", turn=BARREL, k=0.8, down=0.55, piece={"cloth": "steel"}, info=dict(flat="z", hand=-0.86)),  # (by its butt: its pipes are thick)
    "paradehook": dict(family="scythe", hold="pole", turn=EDGE_RIGHT, k=0.9, piece={}, info=dict(oneEdge=True, hand=0.5)),  # (its heavy end past the shoulder at a run)
}


def geo(v, f, both=()):
    """faces as a wk_core.Geo that is painted already: its colour, whole"""
    F = [list(map(int, q)) for q in f] + [[int(f[k][0]), int(f[k][2]), int(f[k][1])] for k in both]
    used = sorted({i for q in F for i in q})
    at = {i: n for n, i in enumerate(used)}
    return Geo([v[i] for i in used], [[at[i] for i in q] for q in F], [(1.0, 1.0, 1.0)] * len(F))


def arm(id):
    """one weapon -> its Design"""
    o = ARMS[id]
    p, ink = G.single(os.path.join(SRC, id + ".glb"))
    v, f, s = p["v"] @ o["turn"].T * o["k"] + (0, o.get("up", 0), -o.get("down", 0)), p["f"], p["s"]
    u = o["k"]
    d = Design(id, o["hold"])
    d.info.update(o.get("info", {}))
    name = {k: o["piece"].get(k, PIECE[k]) for k in ink}
    for k, c in ink.items():
        d.col(name[k], tuple(round(x) for x in c), "Neon" if k == "glow" else "SmoothPlastic", 0.06 if k == "brass" else 0.0)
    bare = set(G.open_faces(v, f))
    string = None
    for L in G.lumps(v, f):
        at = v[np.unique(f[L])]
        lo, hi = at.min(0), at.max(0)
        k, pivot = name[s[L[0]]], None
        if o["hold"] == "bow" and hi[1] - lo[1] > 5:
            pivot, string = "String", float((lo[2] + hi[2]) / 2)  # (what is drawn back)
        elif id == "paradehook" and hi[1] / u < 2.6 and lo[1] / u > 1.7 and hi[2] / u < -0.3 and (hi[0] - lo[0]) / u < 0.1:
            pivot = "TagA" if hi[2] / u > -0.7 else "TagB"  # (its two tags and what they hang by)
        for c in {s[i] for i in L}:
            d.add(name[c], geo(v, f[[i for i in L if s[i] == c]], [n for n, i in enumerate([i for i in L if s[i] == c]) if i in bare]), pivot=pivot)
    if string is not None:
        d.pivot("String", (0, 0, string))
        # (the game's own arrow, in the bow's own colours: it had none)
        from wk_families import arrow

        d.col("wood", tuple(round(x) for x in ink["brass"])).col("fletch", tuple(round(x) for x in ink["accent"]))
        q = Design("arrow", "bow")
        arrow(q, 3, string, 1.85)
        for (_, g, pv), m in q.groups.items():
            m.t = [(1.0, 1.0, 1.0)] * len(m.f)
            d.add({"cloth": "fletch"}.get(g, g), m, pivot=pv)
        d.pivots["Arrow"] = q.pivots["Arrow"]
    for n, z, t in (("TagA", -0.51, 3.4), ("TagB", -0.86, 2.9)):
        if any(pv == n for _, _, pv in d.groups):
            d.pivot(n, (0, {"TagA": 2.5, "TagB": 2.38}[n] * u, z * u), sway=(16, 0, 5), period=t, level=(0, -1, 0))
    if "eye" in o:
        x, y, z = np.array(o["eye"]) @ o["turn"].T * o["k"]
        d.point("Gem", (x, y + o.get("up", 0), z))
    if o["hold"] == "bow":
        d.point("EdgeBase", (0, -2.6, string)).point("EdgeTip", (0, 2.6, string)).point("Tip", (0, 0, string - 2.0)).point("Core", (0, 0, 0))
    if id == "pipeburst":
        # (the mouths of its three pipes, one after the other)
        ends = sorted((v[np.unique(f[L])] for L in G.lumps(v, f) if v[np.unique(f[L])][:, 1].max() > 1.6), key=lambda q: q[:, 0].mean())
        mid = np.concatenate(ends)
        d.point("Tip", (0, float(mid[:, 1].max()), float(mid[:, 2].mean())))
    return d


# WORN: where each sits on its limb (a head's middle is 0, its front -Z; a body's back +Z), how big, turned round or not
WORN = {
    "x_borrowed_grin": dict(src="borrowed_grin", limb="head", k=0.70, at=(0, 0.02, -0.66), fit="stiff", slots={"bone": "main", "ink": "dark", "accent": "red", "brass": "gold"}),
    "x_bellcrown": dict(src="bellcrown", limb="head", k=0.74, at=(0, 0.42, 0.03), slots={"cloth": "main", "ink": "dark", "accent": "bell", "brass": "gold", "bone": "white"}),
    "x_night_pin": dict(src="night_pin", limb="torso", k=0.46, at=(-0.50, 0.46, -0.66), slots={"cloth": "main", "accent": "star", "brass": "gold", "glow": "glow"}),
    "x_mothmantle": dict(src="mothmantle", limb="torso", k=0.80, at=(0, 0.42, 0.78), back=True, slots={"cloth": "main", "accent": "wing", "ink": "dark", "brass": "gold"}),
}


def worn(name):
    """one worn thing as tools/blender/garb/make.py packs them: {slot: (places, normals, shades, triangles)}, flat faces"""
    o = WORN[name]
    p, ink = G.single(os.path.join(SRC, o["src"] + ".glb"))
    v, f, s = p["v"] * o["k"], p["f"], p["s"]
    if o.get("back"):
        v = v * (-1, 1, -1)
    v = v + np.array(o["at"], float)
    bare = set(G.open_faces(v, f))
    slots = {}
    for c, slot in o["slots"].items():
        P, N, T = [], [], []
        for i in [i for i in range(len(f)) if s[i] == c]:
            for q in (f[i],) + ((f[i][[0, 2, 1]],) if i in bare else ()):
                a = v[q]
                n = np.cross(a[1] - a[0], a[2] - a[0])
                l = np.linalg.norm(n)
                if l < 1e-9:
                    continue
                T.append([len(P), len(P) + 1, len(P) + 2])
                P += list(a)
                N += [n / l] * 3
        # (corners that are the same in all of it are one)
        key, back = np.unique(np.round(np.hstack([P, N]) * 5000).astype(np.int64), axis=0, return_inverse=True)
        back = back.reshape(-1)
        first = np.zeros(len(key), int)
        first[back[::-1]] = np.arange(len(back))[::-1]
        P, N = np.array(P)[first], np.array(N)[first]
        slots[slot] = (P, N, np.full((len(P), 3), 255, np.uint8), back[np.array(T)])
    return {"limb": o["limb"], "fit": "stiff", "sway": None, "slots": slots}


def paints():
    """each worn thing's colours, to be written in Hunter/CarnivalItems by hand"""
    for name, o in WORN.items():
        _, ink = G.single(os.path.join(SRC, o["src"] + ".glb"))
        print(name, {slot: "#%02x%02x%02x" % tuple(int(round(x)) for x in ink[c]) for c, slot in o["slots"].items()})


def pack():
    import wk_pack

    wk_pack.main({i: (lambda i=i: arm(i)) for i in ARMS}, more="carnival", families={i: o["family"] for i, o in ARMS.items()})
    sys.path.insert(0, os.path.join(HERE, "garb"))
    import make

    make.pack({n: worn(n) for n in WORN}, "Carnival")


def sheet(out, px=420):
    from PIL import Image, ImageDraw

    import mk_paint as MP

    ids = [*ARMS, *WORN]
    im = Image.new("RGB", (px * 5, px * 2), (30, 32, 38))
    pen = ImageDraw.Draw(im)
    for n, id in enumerate(ids):
        if id in ARMS:
            d = arm(id).finish()
            sh = [(np.array(g.v), g.f, None, d.colours[k[1]], d.mats[k[1]]) for k, g in d.groups.items()]
            a, e = np.radians(-62), np.radians(8)
        else:
            _, ink = G.single(os.path.join(SRC, WORN[id]["src"] + ".glb"))
            back = {q: ink[c] for c, q in WORN[id]["slots"].items()}
            sh = [(P, T.tolist(), None, back[q], "Neon" if q == "glow" else "SmoothPlastic") for q, (P, _, _, T) in worn(id)["slots"].items()]
            a, e = np.radians(-30 if WORN[id].get("back") else 152), np.radians(10)
        v = np.concatenate([q[0] for q in sh])
        R = np.array([[1, 0, 0], [0, np.cos(e), -np.sin(e)], [0, np.sin(e), np.cos(e)]]) @ np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        w = v @ R.T
        far = float((w.max(0) - w.min(0))[:2].max()) * 1.08
        im.paste(MP.paint(sh, px, px, far, (v.max(0) + v.min(0)) / 2, R, bg=(44, 47, 55)), (n % 5 * px, n // 5 * px))
        pen.text((n % 5 * px + 4, n // 5 * px + 3), "%s  %s" % (id, np.round(v.max(0) - v.min(0), 2)), fill=(230, 230, 235))
    im.save(out)
    print(out)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "pack"
    if what == "sheet":
        sheet(sys.argv[2])
    elif what == "paints":
        paints()
    else:
        pack()
