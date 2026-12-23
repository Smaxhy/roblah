"""
MONSTER KIT, THE SHEETS: monsters as they are in the game, beside a player for size.
    python mk_sheet.py goblin,ogre out.jpg [px=300] [old=a.json,b.json] [cols=old,idle,front,side,attack,hurt,black,phase] [title=...] [cap=16]
Every picture in a row is at one scale (studs), feet on one line.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import mk_core as K
import mk_paint as Q
from mk_view import FLIP, STRIKE, posed

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

A2 = {
    "default": (STRIKE, {"Torso": (13, -8, 4), "Head": (16, 0, -8), "ArmR": (38, 0, 34), "ArmL": (30, 0, -38), "Jaw": (-24, 0, 0), "LegR": (18, 0, 0), "LegL": (-14, 0, 0), "Tail": (-20, 20, 0)}),
    "quad": ({"Body": (10, 0, 0, 0, 0.25, -0.5), "Head": (6, 0, 0), "Jaw": (-34, 0, 0), "LegR1": (46, 0, 0), "LegL1": (34, 0, 0), "LegR2": (-40, 0, 0), "LegL2": (-30, 0, 0), "Tail": (18, 0, 0)},
             {"Body": (4, -8, 9, 0, -0.18, 0.2), "Head": (22, -26, 14), "Jaw": (-22, 0, 0), "LegR1": (16, 0, 14), "LegL1": (24, 0, -4), "LegR2": (12, 0, 10), "LegL2": (6, 0, 0), "Tail": (-34, 10, 0), "Tail2": (-20, 0, 0)}),
    "spider": ({"Body": (20, 0, 0, 0, 0.35, -0.2), "Abdomen": (-14, 0, 0), "LegR1": (48, 0, 14), "LegL1": (48, 0, -14), "LegR2": (12, 0, 6), "LegL2": (12, 0, -6), "MandR": (-16, 0, 20), "MandL": (-16, 0, -20), "ArmR": (70, 0, 0), "ArmL": (70, 0, 0)},
               {"Body": (-6, 12, 10, 0, -0.35, 0.25), "Abdomen": (16, -10, 0), "LegR1": (-10, 0, 24), "LegL1": (14, 0, -30), "LegR2": (6, 0, 26), "LegL2": (0, 0, -30), "LegR3": (0, 0, 22), "LegL3": (0, 0, -26), "LegR4": (0, 0, 16), "LegL4": (0, 0, -16)}),
    "golem": ({"Torso": (8, 0, 0), "ArmR": (162, 0, 10), "ArmL": (162, 0, -10), "Head": (8, 0, 0), "LegR": (14, 0, 0), "LegL": (-12, 0, 0)}, None),
    "stomp": ({"Torso": (6, -14, 0), "ArmR": (150, 0, 8), "ArmL": (44, 0, -16), "Head": (-6, 10, 0), "Jaw": (-26, 0, 0), "LegR": (26, 0, 0), "LegL": (-14, 0, 0)}, None),
    "float": ({"Torso": (-10, -22, 0), "ArmR": (128, 0, 26), "ArmL": (62, 0, -22), "Head": (4, 14, 0)}, None),
}
A2["swim"] = A2["serpent"] = A2["default"]


LIVE = {}  # (id, pose) -> each joint's own turn and place, from the game's animator (mk_dump.luau --shots)


def live(m, c):
    """a pose as client/MonsterAnim gives it: walk, wind, blow, hurt, rage"""
    L = LIVE.get((m.id, c))
    if not L or not L.get("jt"):
        return None
    s = L["rootH"] / m.root[1]
    out = {}
    for j, q in L["jt"].items():
        T = np.eye(4)
        T[:3, :3] = np.array(q[3:12], float).reshape(3, 3)
        T[:3, 3] = np.array(q[:3], float) / s
        out[j] = T
    return out


def poses(m):
    g = m.kind.get("gait", "biped")
    a, h = A2.get(g, A2["default"])
    return (getattr(m, "strike", None) or a), (getattr(m, "hurt", None) or h or A2["default"][1])


def shapes(m, pose=None, rank=9, phase=0, black=False, k=1.0):
    M = pose if pose and isinstance(next(iter(pose.values())), np.ndarray) else posed(m, pose or {})
    res = []
    for j, g, r, p, _ in m.pieces:
        if r > rank or p not in (0, phase or 10):
            continue
        T = M[j]
        v = (np.array(g.v) @ T[:3, :3].T + T[:3, 3]) * FLIP * k
        for kind in ("SmoothPlastic", "Neon", "Metal"):
            idx = [i for i, s in enumerate(g.s) if ("Neon" if s in m.glow else "Metal" if s in m.solid else "SmoothPlastic") == kind]
            if idx:
                t = [(0.0,) * 3 if black else K.shade(m.slots.get(g.s[i], (255, 0, 255)), g.t[i]) for i in idx]
                res.append((v, [g.f[i] for i in idx], t, (255, 255, 255), "Neon" if black else kind))
    return res


def player():
    """a Hunter of the game's size (R6, five studs) as a plain yardstick"""
    m = K.Mon("player", slots=dict(skin=(226, 178, 142), coat=(44, 52, 78), leg=(34, 36, 46), hair=(42, 32, 34), trim=(206, 172, 96), boot=(24, 24, 28), steel=(186, 194, 210), eye=(40, 40, 60)))
    m.glow = set()
    m.joint("Torso", None, (0, 2, 0))
    m.add("Torso", K.block("coat", (0, 3.0, 0), (1.98, 1.98, 0.98), 0.12) + K.block("trim", (0, 2.18, 0), (2.04, 0.22, 1.04), 0.05) + K.block("leg", (0, 3.1, -0.48), (0.5, 1.6, 0.1), 0.03))
    m.add("Torso", K.blob("skin", (0, 4.55, 0), (0.60, 0.60, 0.58), seg=(6, 10), k=3) + K.blob("hair", (0, 4.80, 0.08), (0.68, 0.52, 0.64), seg=(5, 9), k=2.8, flat=-0.2) + K.block("eye", (0.2, 4.55, -0.57), (0.12, 0.2, 0.05), 0.01) + K.block("eye", (-0.2, 4.55, -0.57), (0.12, 0.2, 0.05), 0.01))
    for s in (1, -1):
        m.add("Torso", K.block("coat", (s * 1.5, 3.2, 0), (0.94, 1.6, 0.94), 0.12) + K.block("skin", (s * 1.5, 2.2, 0), (0.90, 0.42, 0.90), 0.12) + K.block("leg", (s * 0.5, 1.2, 0), (0.94, 1.6, 0.94), 0.10) + K.block("boot", (s * 0.5, 0.28, -0.04), (1.0, 0.56, 1.06), 0.10))
    return m.finish()


BR = {"Block": 0, "Ball": 1, "Cylinder": 2, "Wedge": 3}


def old_shapes(parts):
    """the parts of a model as the game built it (mk_dump's shots)"""
    out = []
    for p in parts:
        if (p.get("transparency") or 0) > 0.85:
            continue
        s = np.array(p["size"], float)
        cf = p["cf"]
        R = np.array(cf[3:12], float).reshape(3, 3)
        c = np.array(cf[:3], float)
        sh = str(p.get("shape") or "Block").split(".")[-1]
        if sh == "Ball":
            g = K.blob("x", (0, 0, 0), s / 2, seg=(8, 12), k=2)
        elif sh == "Cylinder":
            g = K.lathe("x", [(-s[0] / 2, s[1] / 2), (s[0] / 2, s[1] / 2)], n=14).rot("z", -90)
        elif sh == "Wedge" or p.get("class") == "WedgePart":
            x, y, z = s / 2
            g = K.hull("x", [(-x, -y, -z), (x, -y, -z), (-x, -y, z), (x, -y, z), (-x, y, z), (x, y, z)])
        else:
            g = K.block("x", (0, 0, 0), s, 0.0)
        col = p.get("color", (163, 162, 165))
        col = K.hexc(col) if isinstance(col, str) else col
        v = (np.array(g.v) @ R.T + c) * FLIP
        out.append((v, g.f, None, tuple(col), "Neon" if "Neon" in str(p.get("material")) else "SmoothPlastic"))
    return out


def bounds(sh, R):
    P = np.concatenate([np.asarray(s[0], float) for s in sh]) @ R.T
    return P.min(0), P.max(0)


def row(m, scale_k, px, cols, old=None, cap=None):
    """pictures of one monster, all at one scale"""
    att, hurt = poses(m)
    pl = shapes(player())
    lo0 = min(float(s[0][:, 1].min()) for s in shapes(m, k=scale_k))
    want = []
    for c in [c for c in cols if c != "phase" or m.kind.get("boss")]:
        ph = 2 if c == "phase" else 0
        v = {"front": (0, 3), "side": (-90, 3), "back": (150, 8)}.get(c, (-35, 8))
        if c == "old":
            if not old:
                continue
            sh = old_shapes(old)
            y = min(float(s[0][:, 1].min()) for s in sh)
            sh = [(np.asarray(s[0]) - np.array([0, y, 0]),) + tuple(s[1:]) for s in sh]
        else:
            sh = shapes(m, live(m, "rage" if c == "phase" else c) or (att if c in ("attack", "blow") else hurt if c == "hurt" else None), phase=ph, black=c == "black", k=scale_k)
            sh = [(np.asarray(s[0]) - np.array([0, lo0, 0]),) + tuple(s[1:]) for s in sh]
        R = Q.view(*v)
        if c == "idle":
            lo, hi = bounds(sh, R)
            pr = R.T
            # (the player to the picture's left, level with it)
            dx = lo[0] - 1.9
            sh = sh + [(np.asarray(s[0]) @ Q.view(12, 0).T + pr @ np.array([dx, 0, 0]) * np.array([1, 0, 1]),) + tuple(s[1:]) for s in pl]
        lo, hi = bounds(sh, R)
        want.append((c, sh, R, lo, hi))
    H = max(hi[1] - lo[1] for _, _, _, lo, hi in want) * 1.06 + 0.2
    ims = []
    ph_ = px
    k = ph_ / H
    top = max(hi[1] for *_, hi in want) + H * 0.03
    for c, sh, R, lo, hi in want:
        w = max(40, int((hi[0] - lo[0]) * 1.06 * k) + 8)
        ce = np.array([(lo[0] + hi[0]) / 2, top - H / 2, (lo[2] + hi[2]) / 2])
        ims.append((c, Q.paint(sh, w, ph_, w / k, R.T @ ce, R)))
    return ims


def main(ids, out, px=300, cols=("old", "idle", "front", "side", "attack", "hurt", "black"), olds=(), title=None, width=None, fill=None):
    import mk_kinds as MK

    O = {}
    for f in olds:
        d = json.load(open(os.path.join(HERE, "out", f)))
        for s in (d if isinstance(d, list) else d.values()):
            O.setdefault(s["id"], s)
    fb, fs = ImageFont.truetype(FONT, 15), ImageFont.truetype(FONT, 11)
    rows = []
    for i in ids:
        m = MK.make(i).finish()
        k = m.kind["s"] * (m.kind.get("boss") or {}).get("scale", 1.0)
        o = O.get(i) or next((O[x] for x in O if x.startswith(i + "_")), None)
        parts = o and (o.get("parts") or (o.get("frames") or [{}])[0].get("parts"))
        ims = row(m, k, px, cols, parts)
        w = sum(im.width for _, im in ims) + 10 * (len(ims) + 1)
        if fill:
            q = min(int(px * 1.5), int(px * (fill - 10 * (len(ims) + 1)) / (w - 10 * (len(ims) + 1))))
            ims = row(m, k, q, cols, parts)
            w = sum(im.width for _, im in ims) + 10 * (len(ims) + 1)
        r = Image.new("RGB", (w, ims[0][1].height + 42), tuple(int(x * 255) for x in Q.Q.BG))
        d = ImageDraw.Draw(r)
        nm = (m.kind.get("boss") or {}).get("name") or m.kind.get("name") or i
        lo, hi = m.bounds()
        d.text((10, 4), "%s   %.1f studs tall, %d triangles, %d joints" % (nm, (hi[1] - lo[1]) * k, m.tris(), len(m.order)), fill=(24, 24, 44), font=fb)
        x = 10
        for c, im in ims:
            r.paste(im, (x, 40))
            d.text((x + 4, 24), {"old": "BEFORE", "black": "outline", "phase": "hurt badly (phase 2)", "wind": "winds up", "blow": "strikes"}.get(c, c), fill=(150, 40, 40) if c == "old" else (90, 90, 120), font=fs)
            x += im.width + 10
        rows.append(r)
    W = max(r.width for r in rows)
    big = Image.new("RGB", (W, sum(r.height for r in rows) + (30 if title else 0)), tuple(int(x * 255) for x in Q.Q.BG))
    y = 0
    if title:
        ImageDraw.Draw(big).text((10, 6), title, fill=(24, 24, 44), font=ImageFont.truetype(FONT, 18))
        y = 30
    for r in rows:
        big.paste(r, (0, y))
        y += r.height
    if width and big.width > width:
        big = big.resize((width, int(big.height * width / big.width)), Image.LANCZOS)
    big.save(out, quality=90)
    print("wrote", out, big.size)


if __name__ == "__main__":
    a = dict(x.split("=", 1) for x in sys.argv[3:] if "=" in x)
    import mk_kinds as MK

    if "live" in a:
        for x in json.load(open(os.path.join(HERE, "out", a["live"]))):
            LIVE[(MK.design_of(x["id"]), x["pose"])] = x
    main(MK.expand(sys.argv[1]), sys.argv[2], int(a.get("px", 300)), a.get("cols", "old,idle,front,side,attack,hurt,black").split(","), [f for f in a.get("old", "").split(",") if f], a.get("title"), int(a["width"]) if "width" in a else None, int(a["fill"]) if "fill" in a else None)
