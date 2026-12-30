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
}
C.WORN = {
    "x_leafsplit": dict(src="rootcloak", limb="torso", k=0.78, at=(0, 0.7, 0.48), slots={"cloth": "main", "accent": "leaf", "ink": "dark", "brass": "gold", "bone": "white"}),
}
FOLDER = {**{i: "weapons" for i in C.ARMS}, **{o["src"]: "wearables" for o in C.WORN.values()}}

single, arm = C.G.single, C.arm


def where(path):
    n = os.path.basename(path)
    return single(os.path.join(C.SRC, FOLDER[n[:-4]], n))


C.G.single = where


def both(id):
    d = arm(id)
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
