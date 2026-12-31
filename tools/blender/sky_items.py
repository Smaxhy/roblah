"""
WHAT YOU BRING HOME FROM THE SHATTERED SKY (BitLeveling): the pack's own weapons and worn things (sources/sky), packed as
the Night Carnival's are (carnival_items.py does the work; here is only how each lies in the hand or on the body). In
books of their own beside the others.

    python tools/blender/sky_items.py pack
    lune run tools/blender/fit_arms.luau in.json 1/1 reededge,hearthslab,pitthorn
    python tools/blender/fit_arms.py fit in.json fitted.pkl; python tools/blender/fit_arms.py sky src/shared/Hunter/WeaponSolids fitted.pkl
    python tools/avatar/garb_wedges.py sky
    python tools/blender/sky_items.py sheet out.png       python tools/blender/sky_items.py paints
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import carnival_items as C  # noqa: E402
import mk_sky  # noqa: E402

C.G = mk_sky.painted()  # (their colors are in the corners)
C.SRC = os.path.join(HERE, "sources", "sky")

PAIR = {"pitthorn"}
C.ARMS = {
    "reededge": dict(family="sword", hold="blade", turn=C.EDGE_LEFT, k=0.86, up=0.46, piece={"accent": "steel", "cloth": "wing"}),
    "hearthslab": dict(family="greatsword", hold="great", turn=C.EDGE_LEFT, k=0.86, up=0.55, piece={"accent": "steel", "cloth": "blade"}, info=dict(oneEdge=True)),
    "pitthorn": dict(family="daggers", hold="blade", turn=C.EDGE_LEFT, k=0.84, up=0.42, piece={"accent": "steel"}, info=dict(oneEdge=True)),
    "reeflance": dict(family="spear", hold="pole", turn=C.EDGE_LEFT, k=0.86, up=0.9, piece={"accent": "wing"}),
    "portguard": dict(family="shield", hold="shieldblade", k=0.6, piece={"accent": "steel"}),
    "mendbloom": dict(family="scepter", hold="rod", turn=np.eye(3), k=0.84, up=0.16, piece={"accent": "wing"}, eye=(0, 1.86, -0.6)),
    "crosswind": dict(family="recurve", hold="bow", turn=C.EDGE_LEFT, k=0.8, piece={"cloth": "wing"}, info=dict(view="bow")),
    "dayaxis": dict(family="staff", hold="pole", turn=np.eye(3), k=0.8, up=0.7, piece={"accent": "steel"}, eye=(0, 3.79, -0.3)),
}
C.WORN = {
    "x_leafsplit": dict(src="rootcloak", limb="torso", k=0.78, at=(0, 0.7, 0.48), slots={"cloth": "main", "accent": "leaf", "ink": "dark", "brass": "gold", "bone": "white"}),
    "x_raindebt": dict(src="raindebt", limb="torso", k=0.72, at=(0, 0.92, 0.04), slots={"accent": "main", "cloth": "ring", "brass": "band", "bone": "white", "glow": "glow"}),
    "x_windrack": dict(src="windrack", limb="torso", k=0.56, at=(0, 0.12, 0.6), slots={"brass": "main", "accent": "red", "bone": "white", "cloth": "dusk", "ink": "dark", "glow": "glow"}),
    "x_highsail": dict(src="cloudhelm", limb="head", k=0.74, at=(0, 0.34, 0.02), slots={"accent": "main", "cloth": "deep", "brass": "gold", "bone": "white"}),
}
FOLDER = {**{i: "weapons" for i in C.ARMS}, **{o["src"]: "wearables" for o in C.WORN.values()}}

single, arm = C.G.single, C.arm


def where(path):
    n = os.path.basename(path)
    return single(os.path.join(C.SRC, FOLDER[n[:-4]], n))


C.G.single = where


def shield(id):
    """a shield of the pack's on the left arm (its face to +X, as the game's own hang there), and a short blade for the right hand"""
    from wk_families import arming

    o = C.ARMS[id]
    p, ink = C.G.single(os.path.join(C.SRC, id + ".glb"))
    k = o["k"]
    # (its handle against the arm, where the game's own shields have theirs: 0.06 left it hanging beside it)
    v = np.stack([-p["v"][:, 2] * k - 0.14, p["v"][:, 1] * k + 0.1, p["v"][:, 0] * k], 1)
    f, s = p["f"], p["s"]
    d = C.Design(id, o["hold"])
    name = {q: o["piece"].get(q, C.PIECE[q]) for q in ink}
    for q, c in ink.items():
        d.col(name[q], tuple(round(x) for x in c), "SmoothPlastic", 0.06 if q == "brass" else 0.0)
    bare = set(C.G.open_faces(v, f))
    for q in ink:
        mine = [i for i in range(len(f)) if s[i] == q]
        d.add(name[q], C.geo(v, f[mine], [n for n, i in enumerate(mine) if i in bare]), "L")
    q = C.Design("own", "shieldblade")
    arming(q, 3, "sword")
    back = {"edge": "blade", "dark": "steel", "cap": "trim", "wood": "grip", "glow": "steel"}
    for (limb, g, pv), m in q.groups.items():
        m.t = [(1.0, 1.0, 1.0)] * len(m.f)
        d.add(back.get(g, g), m, limb, pivot=pv)
    d.points.update(q.points)
    d.point("ShieldFace", (0.3, 0, 0), "L")
    d.info["also"] = [("L", name["cloth"], (-0.14, 0.1, 0), (0.17, 0.88, 0.16), None)]
    return d


def both(id):
    d = shield(id) if C.ARMS[id]["family"] == "shield" else arm(id)
    d.both = id in PAIR
    return d


C.arm = both


def pack():
    import wk_pack

    wk_pack.main({i: (lambda i=i: C.arm(i)) for i in C.ARMS}, more="sky", families={i: o["family"] for i, o in C.ARMS.items()})
    sys.path.insert(0, os.path.join(HERE, "garb"))
    import make

    make.pack({n: C.worn(n) for n in C.WORN}, "Sky")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "pack"
    if what == "sheet":
        C.sheet(sys.argv[2])
    elif what == "paints":
        C.paints()
    else:
        pack()
