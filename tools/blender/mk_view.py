"""
MONSTER KIT, LOOKING: a model on its own (no game), quick: front, three-quarter, side, a pose, and
its black outline.   python mk_view.py goblin,wolf out.png [px=300] [views=0:4,-35:8,-90:4] [pose=1] [rank=6] [phase=0]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import mk_core as K
import mk_paint as Q

FLIP = np.array([-1, 1, -1.0])


def posed(m, pose):
    """joint -> 4x4, the pose's turns (degrees x, y, z, and maybe a slide) carried down the tree"""
    M = {None: np.eye(4)}
    for n in m.order:
        j = m.joints[n]
        p = pose.get(n, (0, 0, 0))
        R = np.eye(4)
        R[:3, :3] = K.rotm("x", p[0]) @ K.rotm("y", p[1]) @ K.rotm("z", p[2])
        a, b = np.eye(4), np.eye(4)
        a[:3, 3], b[:3, 3] = j["at"], -j["at"]
        if len(p) > 3:
            R[:3, 3] = p[3:6]
        M[n] = M[j["parent"]] @ a @ R @ b
    return M


def shapes(m, pose=None, rank=9, phase=0, black=False):
    M = posed(m, pose or {})
    res = []
    for j, g, r, p, _ in m.pieces:
        if r > rank or p not in ((0, phase) if phase else (0, 10, 11)):
            continue
        T = M[j]
        v = (np.array(g.v) @ T[:3, :3].T + T[:3, 3]) * FLIP
        for kind in ("SmoothPlastic", "Neon", "Metal"):
            idx = [i for i, s in enumerate(g.s) if ("Neon" if s in m.glow else "Metal" if s in m.solid else "SmoothPlastic") == kind]
            if idx:
                f = [g.f[i] for i in idx]
                t = [(0.03,) * 3 if black else K.shade(m.slots.get(g.s[i], (255, 0, 255)), g.t[i]) for i in idx]
                res.append((v, f, t, (255, 255, 255), kind if not black else "SmoothPlastic"))
    return res


STRIKE = {"ArmR": (118, 0, 0), "ArmL": (30, 0, 0), "Torso": (-9, 10, 0), "LegR": (-12, 0, 0), "LegL": (16, 0, 0), "Head": (6, -8, 0), "Jaw": (22, 0, 0), "ArmR2": (100, 0, 0), "Body": (-4, 0, 0),
          "LegR1": (24, 0, 0), "LegL1": (-20, 0, 0), "LegR2": (-22, 0, 0), "LegL2": (24, 0, 0), "WingR": (0, 0, 24), "WingL": (0, 0, -24), "Tail": (0, 14, 0), "Tail2": (0, 14, 0)}


def tile(m, px, view, pose=None, rank=9, phase=0, black=False, ph=None):
    return Q.auto(shapes(m, pose, rank, phase, black), px, ph or px, *view)


def sheet(ms, out, px=300, views=((0, 4), (-35, 8), (-90, 4)), pose=True, black=True, rank=9, phase=0, cols=None):
    f = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    font = ImageFont.truetype(f, 12) if os.path.exists(f) else None
    rows = []
    for m in ms:
        ims = [tile(m, px, v, rank=rank, phase=phase) for v in views]
        if pose:
            ims.append(tile(m, px, (-35, 8), getattr(m, "strike", None) or STRIKE, rank, phase))
        if black:
            ims.append(tile(m, px, (-35, 8), None, rank, phase, True))
        row = Image.new("RGB", (px * len(ims), px))
        for i, im in enumerate(ims):
            row.paste(im, (i * px, 0))
        ImageDraw.Draw(row).text((5, 4), "%s  %d tris, %d joints" % (m.id, m.tris(), len(m.order)), fill=(20, 20, 40), font=font)
        rows.append(row)
    c = cols or 1
    w = rows[0].width
    big = Image.new("RGB", (w * c, px * -(-len(rows) // c)), (214, 217, 230))
    for i, r in enumerate(rows):
        big.paste(r, (i % c * w, i // c * px))
    big.save(out)
    print("wrote", out, big.size)


if __name__ == "__main__":
    a = dict(x.split("=", 1) for x in sys.argv[3:] if "=" in x)
    import mk_kinds as MK

    K.CULL = a.get("cull", "0") == "1"
    ids = MK.expand(sys.argv[1])
    ms = [MK.make(i).finish() for i in ids]
    vs = [tuple(float(q) for q in v.split(":")) for v in a.get("views", "0:4,-35:8,-90:4").split(",")]
    sheet(ms, sys.argv[2], int(a.get("px", 300)), vs, a.get("pose", "1") == "1", a.get("black", "1") == "1", int(a.get("rank", 9)), int(a.get("phase", 0)), int(a.get("cols", 1)))
