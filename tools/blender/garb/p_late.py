"""
THE LATE BOOK: pieces added one at a time after the big packs were made (garb/make.py --late, into
GarbPack/Late, LateGarb01, LateFar01: nothing else is touched, so two people can add to it).
The Gravecaller's Monarch (Hunter/CrownSets: gravecaller): what they keep is bone, and it is lit from inside.
"""
from parts import *
from piece import piece
from p_armor import CH, BIG, CU
from p_crown import h_, s_, f_, back
from p_lines import shard
from p_over import hold, plate, crown_ring
from p_star import ball


def bone(P, r, n=6, k=4):
    """a length of bone along a path: thick at its root, a point at its end"""
    Q = curve(P, k)
    m = len(Q)
    return tube(Q, r, n, radii=[1.18 if i == 0 else 1.0 - 0.72 * (i / (m - 1)) ** 1.6 for i in range(m)])


def stub(p, at, h=0.34, r=0.075, slot="bone"):
    """a candle: its wax, what ran down it, its flame"""
    x, y, z = at
    p.add(tube([(x, y, z), (x, y + h * 0.5, z), (x, y + h, z)], r, 7, radii=[1.16, 1.0, 0.9]), slot, flat=0.93)
    p.add(tube([(x + r * 0.9, y + h * 0.92, z), (x + r * 1.05, y + h * 0.4, z)], r * 0.34, 5, radii=[0.7, 1.0]), slot)
    p.add(tube([(x, y + h, z), (x, y + h + 0.10, z), (x + 0.012, y + h + 0.27, z)], r * 0.72, 6, radii=[0.45, 1.0, 0.08]), "glow", flat=0.97)


@h_("grave")
def _(p):
    """finger bones that stand up round a band, and three candles behind them"""
    y, r = 0.56, 0.72
    crown_ring(p, y, r, 0.13, 0, "metal", lean=0.01)
    for a in range(-150, 151, 25):
        k = math.cos(math.radians(a))
        L = 0.50 + 0.20 * max(0, k)
        out = 0.10
        P = [(0, 0, 0), (0, L * 0.42, -out), (0, L * 0.80, -out * 0.9), (0, L * 1.18, out * 0.5)]
        p.add(hold(tube(P, 0.056, 6, radii=[1.1, 0.80, 0.78, 0.22]), a, r + 0.05, y + 0.08), "bone", flat=0.93)
        for q in (1, 2):  # (its joints)
            p.add(hold(ball((0, P[q][1], P[q][2]), 0.062, 0.8, n=6), a, r + 0.05, y + 0.08), "bone", flat=0.93)
    for a in (180, 146, -146):
        m = tube([(0, 0, 0), (0, 0.44, 0), (0, 0.78 if a == 180 else 0.60, 0)], 0.085, 7, radii=[1.12, 1.0, 0.9])
        p.add(hold(m, a, r - 0.02, y + 0.08), "white", flat=0.93)
        top = 0.86 if a == 180 else 0.68
        p.add(hold(tube([(0, top - 0.02, 0), (0, top + 0.09, 0), (0, top + 0.27, 0)], 0.062, 6, radii=[0.45, 1.0, 0.08]), a, r - 0.02, y + 0.08), "glow", flat=0.97)
    p.add(hold(gem((0, 0, 0), 0.10, 0.13, 0.06, 6), 0, r + 0.09, y + 0.05), "glow")


@s_("grave")
def _(p):
    """a rib cage open behind the shoulders, and a lantern on a sexton's crook"""
    # its spine, bone after bone
    for i in range(8):
        y = 1.18 - 0.27 * i
        p.add(loft([Row(y + 0.10, 0.10, 0.09, 0.05, cz=0.80), Row(y, 0.17, 0.13, 0.07, cz=0.82), Row(y - 0.10, 0.10, 0.09, 0.05, cz=0.80)]), "bone", flat=0.92)
        p.add(tube([(0, y, 0.90), (0, y - 0.13, 1.14)], 0.055, 5, radii=[1.0, 0.25]), "bone", flat=0.93)
    # the ribs: out, back, and round to the front again over the shoulders
    for i, (y, out, up) in enumerate(((1.12, 1.66, 1.42), (0.80, 1.80, 0.98), (0.46, 1.70, 0.56), (0.12, 1.42, 0.20), (-0.22, 1.10, -0.06))):
        for s in (-1, 1):
            P = [(s * 0.10, y, 0.82), (s * out * 0.55, y + up * 0.30, 1.30), (s * out * 0.98, y + up * 0.72, 0.98), (s * out, y + up * 1.04, 0.30), (s * out * 0.80, y + up * 1.16, -0.26)]
            p.add(bone(P, 0.112 - 0.010 * i), "bone" if i % 2 == 0 else "armor", flat=0.92)
    # the crook, and what hangs from it
    x = -1.02
    p.add(tube(curve([(x * 0.45, -0.90, 0.86), (x * 0.8, 0.60, 1.02), (x * 1.15, 1.95, 1.06), (x * 1.62, 2.46, 0.86), (x * 2.00, 2.30, 0.62)], 4), 0.062, 6), "metal", flat=0.92)
    cx, cy, cz = x * 2.00, 1.72, 0.62
    p.add(tube([(cx, 2.30, cz), (cx, cy + 0.36, cz)], 0.022, 5), "metal")
    p.add(tube([(cx, cy + 0.38, cz), (cx, cy + 0.28, cz), (cx, cy + 0.20, cz)], 0.24, 6, radii=[0.18, 0.75, 1.0]), "metal", flat=0.92)
    p.add(tube([(cx, cy - 0.34, cz), (cx, cy - 0.28, cz)], 0.24, 6), "metal", flat=0.92)
    for k in range(6):
        a = math.radians(60 * k + 30)
        q = (cx + 0.20 * math.cos(a), cz + 0.20 * math.sin(a))
        p.add(tube([(q[0], cy - 0.30, q[1]), (q[0], cy + 0.24, q[1])], 0.020, 4), "metal")
    p.add(tube([(cx, cy - 0.24, cz), (cx, cy - 0.02, cz), (cx, cy + 0.18, cz)], 0.125, 7, radii=[0.55, 1.0, 0.20]), "glow", flat=0.97)
    stub(p, (0.86, 1.40, 1.12), 0.30, 0.070, "white")
    stub(p, (-0.60, 1.18, 1.26), 0.22, 0.062, "white")


@f_("grave")
def _(p):
    """ribs shut over a light"""
    S = CH.at("f")
    p.add(on(CH, gem((0, 0, 0), 0.20, 0.26, 0.10, 8), "f", 0.0, 0.34, 0.07), "glow")
    for i in range(4):
        v = 0.74 - 0.24 * i
        w = 0.78 - 0.10 * i
        for s in (-1, 1):
            P = [S(s * w, v - 0.10, 0.03), S(s * w * 0.72, v + 0.02, 0.15), S(s * w * 0.36, v - 0.02, 0.21), S(s * 0.11, v - 0.12, 0.20)]
            p.add(tube(curve(P, 3), 0.066 - 0.005 * i, 6, radii=[0.55, 0.9, 1.0, 1.0, 1.0, 1.0, 0.95, 0.9, 0.85, 0.8][: len(curve(P, 3))] if len(curve(P, 3)) <= 10 else None), "bone", flat=0.92)
    p.add(tube([S(0, 0.88, 0.10), S(0, 0.70, 0.19), S(0, 0.58, 0.20)], 0.070, 6, radii=[1.25, 1.0, 0.5]), "bone", flat=0.92)
    p.add(tube([S(0, 0.10, 0.20), S(0, -0.12, 0.18), S(0, -0.34, 0.10)], 0.070, 6, radii=[0.6, 1.0, 0.35]), "bone", flat=0.92)


@piece("s_rib_sh", "arm", group="s_rib_sh")
def _(p):
    """three plates like the lids of old boxes, ribs over them, and a candle that burns there"""
    p.add(dome_cap(BIG, 1.18, 0.13, 0.05), "second", flat=0.92)
    S = BIG.at("r")
    for k, (y, h, slot) in enumerate(((1.16, 0.40, "armor"), (0.86, 0.40, "second"), (0.56, 0.42, "armor"))):
        q = [(-1.30, y), (1.30, y), (1.30, y - h * 0.80), (0.62, y - h * 0.94), (0, y - h * 1.10), (-0.62, y - h * 0.94), (-1.30, y - h * 0.80)]
        p.add(sheet(q, S, t=0.07, b=0.026, off=0.035 * (2 - k), cu=CU), slot, flat=0.90)
        p.add(line([(-1.28, y - h * 0.74), (-0.62, y - h * 0.88), (0, y - h * 1.03), (0.62, y - h * 0.88), (1.28, y - h * 0.74)], S, w=0.045, t=0.026, b=0.009, off=0.035 * (2 - k) + 0.07, cu=CU), "trim", flat=0.95)
    for u in (-0.95, -0.32, 0.32, 0.95):
        P = [S(u * 0.72, 1.22, 0.10), S(u, 0.92, 0.22), S(u * 1.04, 0.52, 0.22), S(u * 0.98, 0.16, 0.12)]
        p.add(bone(P, 0.070), "bone", flat=0.92)
    stub(p, (0.10, 1.30, 0.12), 0.34, 0.085, "white")
    stub(p, (0.30, 1.22, -0.20), 0.22, 0.070, "white")
