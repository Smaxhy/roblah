"""
WEAPON KIT, THE FAMILIES (BitLeveling): the ninety weapon families, each in five tiers that plainly
get better: 1 plain, 2 worn, 3 crafted, 4 ornate, 5 awakened (grades E, D, C, B and A, S).

Everything takes the weapon's own four colours ("blade", "grip", "trim", "glow": Hunter/Weapons c),
and is put together from shared parts (hilts, grips, pommels, shafts, blades, heads), so a guard two
families share is packed once. weapons_kit.py packs only the tiers the game has a weapon for.
"""

import math
import random

from wk_core import *  # noqa: F401,F403
from wk_grips import OWN

FAMILY = {}
BOTH = {"daggers", "axes"}  # (families whose maker is shared with a single one: a pair)


def family(*names):
    def put(fn):
        for n in names:
            FAMILY[n] = fn
        return fn

    return put


def base(id, t, hold, both=False):
    d = Design("%s_%d" % (id, t), hold, both)
    d.col("blade", "blade", "SmoothPlastic", 0.03 + 0.03 * t).col("edge", "blade+", "SmoothPlastic", 0.05).col("dark", "blade-", "SmoothPlastic", 0.03)
    d.col("trim", "trim", "SmoothPlastic", 0.06 + 0.03 * t).col("cap", "trim", "SmoothPlastic", 0.06 + 0.03 * t).col("grip", "grip").col("wood", "grip").col("glow", "glow", "Neon").col("cloth", "glow")
    d.info["worn"] = 30
    d.t = t
    return d


def wearing(t):
    """the worn edges a tier's steel has"""
    return None if t == 1 else {"to": "edge", "w": 0.014 + 0.001 * t, "angle": 24, "least": 0.12, "most": 60}


def sym(pts):
    """a half outline (y, z >= 0) from the foot to the tip, closed down the other side"""
    return [(y, -z) for y, z in pts] + [(y, z) for y, z in reversed(pts) if z > 1e-6]


# ── shared parts ──────────────────────────────────────────────────────────────
def put_grip(d, t, y0, y1, r=0.09, wood=False):
    """the handle between y0 and y1: bare wood, coarse leather, fine leather with rings"""
    L = y1 - y0
    m = (y0 + y1) / 2
    if t == 5 and d.id in OWN:  # (a grip of its own)
        OWN[d.id](d, y0, y1, r)
        return
    if t == 1 or wood:
        d.add("grip", lathe([(y0, r * 0.95), (y0 + L * 0.3, r * 1.06), (y0 + L * 0.7, r * 0.96), (y1, r * 1.05)], 8), tone=0.92)
        for u in (0.3, 0.7):
            d.add("grip", lathe([(y0 + L * u - 0.03, r * 1.16), (y0 + L * u + 0.03, r * 1.16)], 8), tone=0.6)
        return
    n = {2: 5, 3: 6, 4: 7, 5: 7}[t]
    d.add("grip", grip(L, r, max(3, int(n * L / 1.04 + 0.5)), 8, y0=y0, cross=t != 4, depth=0.16 if t == 2 else 0.12))
    if t >= 4:
        for y in (y0 + 0.03, y1 - 0.03):
            d.add("cap", lathe([(y - 0.03, r * 1.22), (y, r * 1.36), (y + 0.03, r * 1.22)], 8))
    if t == 5:
        d.add("glow", stone(m, 0, 0.075, 0.055, r * 0.98))


def stone(y, z, hy, hz, x, h=0.028):
    pts = [(y - hy, z), (y, z - hz), (y + hy, z), (y, z + hz)]
    return on_face(relief(pts, [(y, z, h)], [(0, ("o", i)) for i in range(4)], rim=0.0, two=False), x)


def pommel(d, t, y, r=0.1):
    if t == 1:
        d.add("wood", lathe([(y - 0.12, r * 0.7), (y - 0.09, r * 1.25), (y - 0.01, r * 1.2), (y + 0.01, r)], 8), tone=0.75)
    elif t == 2:
        d.add("cap", lathe([(y - 0.17, r * 0.6), (y - 0.13, r * 1.3), (y - 0.05, r * 1.3), (y, r * 0.95)], 8))
    elif t == 3:
        d.add("cap", lathe([(y - 0.22, r * 0.35), (y - 0.13, r * 1.5), (y - 0.08, r * 1.5), (y, r * 1.0)], 6), wear=0.012)
    elif t == 4:
        d.add("cap", lathe([(y - 0.28, r * 0.2), (y - 0.18, r * 1.35), (y - 0.13, r * 1.7), (y - 0.08, r * 1.35), (y, r * 1.1)], 4, turn=0.0), wear=0.013)
        d.add("glow", stone(y - 0.14, 0, 0.06, 0.05, r * 0.9, 0.04))
    else:
        o = [(y + 0.02, 0.09), (y - 0.02, 0.15), (y + 0.1, 0.26), (y - 0.1, 0.2), (y - 0.27, 0.06), (y - 0.36, 0.0)]
        d.add("cap", relief(sym(o), [(y - 0.12, 0, 0.13), (y + 0.02, 0, 0.1), (y - 0.04, 0.17, 0.05), (y - 0.04, -0.17, 0.05)], [(0, 1), (0, 2), (0, 3), (0, ("o", 5))], rim=0.035), wear=0.013)
        d.add("glow", stone(y - 0.13, 0, 0.07, 0.05, 0.112, 0.03))


def guard(d, t, y, span, thick=0.11, style="bar"):
    """a crossguard at y, `span` wide"""
    h = span / 2
    if style == "disc":
        n = {1: 8, 2: 8, 3: 6, 4: 8, 5: 8}[t]
        r = h * 0.62
        d.add("trim", lathe([(y - 0.045, r * 0.94), (y - 0.03, r), (y + 0.03, r), (y + 0.045, r * 0.94)], n, sz=1.25), wear=None if t < 3 else 0.012)
        d.add("cap", box(0.15, 0.12, 0.26, 0.03).move(y=y + 0.09))
        if t >= 3:
            pts = [[p[0], p[1], p[2]] for p in ring_pts(r * 0.72, r * 0.9, y + 0.05, n, 0.5)]
            pt2 = [[p[0], y - 0.05, p[2]] for p in pts]
            d.add("glow" if t == 5 else "dark", tube(pts, 0.012, 3, closed=True) + tube(pt2, 0.012, 3, closed=True))
        if t == 5:
            for a in (0, 90, 180, 270):
                d.add("trim", horn([(r * 0.9, y, 0), (r * 1.3, y + 0.03, 0), (r * 1.55, y + 0.14, 0)], [0.12, 0.08, 0.004], [0.14, 0.09, 0.004]).rot("y", a))
        return
    if t == 1:
        d.add("trim", box(thick * 1.6, 0.11, span * 0.86, 0.02).move(y=y), tone=0.85)
    elif t == 2:
        o = [(y - 0.05, 0.0), (y - 0.05, h * 0.7), (y - 0.08, h), (y + 0.09, h), (y + 0.06, h * 0.7), (y + 0.07, 0.0)]
        d.add("trim", plate(sym(o), 0.022, thick, thick * 0.6), wear=0.013)
    elif t == 3:
        o = [(y - 0.06, 0.0), (y - 0.05, h * 0.55), (y + 0.03, h), (y + 0.2, h * 1.06), (y + 0.11, h * 0.82), (y + 0.06, h * 0.4), (y + 0.1, 0.0)]
        d.add("trim", plate(sym(o), 0.024, thick, thick * 0.55), wear=0.014)
        d.add("dark", box(thick * 2.3, 0.15, 0.2, 0.03).move(y=y + 0.01))
        d.add("glow", stone(y + 0.01, 0, 0.055, 0.055, thick * 1.14, 0.03))
    elif t == 4:
        o = [(y - 0.13, 0.0), (y - 0.08, 0.14), (y - 0.06, h * 0.5), (y - 0.13, h * 0.84), (y - 0.02, h), (y + 0.14, h * 1.16), (y + 0.27, h * 1.02), (y + 0.15, h * 0.82), (y + 0.1, h * 0.55), (y + 0.2, h * 0.4), (y + 0.1, h * 0.26), (y + 0.24, 0.0)]
        d.add("trim", plate(sym(o), 0.024, thick * 1.05, thick * 0.5), wear=0.014)
        d.add("cap", relief([(y - 0.14, 0), (y + 0.02, -0.13), (y + 0.24, 0), (y + 0.02, 0.13)], [(y - 0.08, 0, 0.16), (y + 0.02, -0.08, 0.16), (y + 0.17, 0, 0.16), (y + 0.02, 0.08, 0.16)], [(i, (i + 1) % 4) for i in range(4)], rim=0.1), wear=0.012)
        d.add("glow", stone(y + 0.035, 0, 0.09, 0.055, 0.156, 0.04))
    else:
        o = [(y - 0.14, 0.0), (y - 0.1, 0.16), (y - 0.02, h * 0.45), (y - 0.16, h * 0.7), (y - 0.05, h * 0.8), (y - 0.02, h * 1.02), (y + 0.18, h * 1.3), (y + 0.4, h * 1.34), (y + 0.2, h * 1.02), (y + 0.16, h * 0.72), (y + 0.32, h * 0.56), (y + 0.14, h * 0.4), (y + 0.2, 0.17), (y + 0.42, 0.0)]
        hole = [(y - 0.03, 0), (y + 0.08, -0.07), (y + 0.21, 0), (y + 0.08, 0.07)]
        d.add("trim", plate(sym(o), 0.026, thick * 1.05, thick * 0.45, [hole]), wear=0.015)
        f = [(y - 0.12, 0), (y + 0.08, -0.17), (y + 0.34, 0), (y + 0.08, 0.17)]
        m = [(y - 0.075, 0), (y + 0.08, -0.115), (y + 0.27, 0), (y + 0.08, 0.115)]
        d.add("cap", relief(f, [(p[0], p[1], 0.17) for p in m], [(i, (i + 1) % 4) for i in range(4)] + [(i, ("o", i)) for i in range(4)], [hole], rim=0.1, hole_rim=0.12), wear=0.013)
        d.add("glow", gem(0.13, 0.22, 0.1, 4).move(y=y + 0.09))


def hilt(d, t, span=0.8, style="bar", G=0.52, r=0.09, wood=False):
    put_grip(d, t, -G, G, r, wood)
    pommel(d, t, -G, r * 1.08)
    if style:
        guard(d, t, G + 0.06, span, style=style)
        return G + 0.1
    return G - 0.03


def blade(d, t, y, L, w, style="sword", thick=0.06):
    """a two-edged blade from y, L long, w wide at the guard: better cut with every tier"""
    e = lambda *p: [(y + a * L, b * w / 2) for a, b in p]
    if style == "sword":
        half = {
            1: e((0, 0.9), (0.84, 0.86), (1.0, 0.0)),
            2: e((0, 1.0), (0.1, 0.92), (0.8, 0.78), (0.9, 0.62), (1.0, 0.0)),
            3: e((0, 0.72), (0.06, 0.7), (0.1, 1.06), (0.3, 0.86), (0.66, 0.9), (0.84, 0.74), (1.0, 0.0)),
            4: e((0, 0.7), (0.05, 0.74), (0.1, 1.42), (0.13, 0.98), (0.35, 0.82), (0.68, 0.98), (0.86, 0.76), (1.0, 0.0)),
            5: e((0, 0.7), (0.06, 0.8), (0.04, 1.5), (0.12, 1.2), (0.17, 1.72), (0.2, 1.02), (0.42, 0.84), (0.55, 1.2), (0.58, 0.96), (0.8, 1.02), (0.9, 0.72), (1.0, 0.0)),
        }[t]
    elif style == "leaf":
        half = {
            1: e((0, 0.7), (0.5, 1.0), (1.0, 0.0)),
            2: e((0, 0.5), (0.12, 0.5), (0.5, 1.0), (0.8, 0.6), (1.0, 0.0)),
            3: e((0, 0.5), (0.1, 0.42), (0.22, 0.82), (0.55, 1.0), (0.8, 0.66), (1.0, 0.0)),
            4: e((0, 0.5), (0.1, 0.46), (0.16, 1.25), (0.24, 0.8), (0.55, 1.04), (0.8, 0.66), (1.0, 0.0)),
            5: e((0, 0.5), (0.08, 0.5), (0.02, 1.3), (0.16, 1.0), (0.2, 1.55), (0.26, 0.86), (0.52, 1.06), (0.64, 1.02), (0.7, 0.7), (1.0, 0.0)),
        }[t]
    out = sym(half)
    k = {1: 0.62, 2: 0.8, 3: 1, 4: 1, 5: 1}[t]
    x = thick * k
    tip = y + L * 0.86
    if t <= 2:
        # one ridge down the middle
        d.add("blade", relief(out, [(y + 0.01, 0, x), (tip, 0, x)], [(0, 1), (1, ("o", len(half) - 1))], rim=0.008), wear=wearing(t))
        return
    # a flat with bevels either side, and a fuller let into it
    fw = w * {3: 0.13, 4: 0.14, 5: 0.17}[t]
    f0, f1 = y + L * {3: 0.12, 4: 0.17, 5: 0.24}[t], y + L * {3: 0.62, 4: 0.7, 5: 0.78}[t]
    inner = [(y + 0.01, -fw, x), (y + 0.01, fw, x), (f1 + 0.06 * L, 0, x), (y + L * 0.5, -fw * 1.05, x), (y + L * 0.5, fw * 1.05, x)]
    d.add("blade", relief(out, inner, [(0, 3), (3, 2), (1, 4), (4, 2), (2, ("o", len(half) - 1))], rim=0.007), wear=wearing(t))
    fo = [(f0, 0), (f0 + 0.06, -fw * 0.62), (f1 - 0.1 * L, -fw * 0.5), (f1, 0), (f1 - 0.1 * L, fw * 0.5), (f0 + 0.06, fw * 0.62)]
    if t == 3:
        d.add("dark", on_face(relief(fo, [], [], rim=0.008, two=False), x))
    else:
        d.add("dark", on_face(relief([(a - (0.05 if i == 0 else -0.05 if i == 3 else 0), b * 1.5) for i, (a, b) in enumerate(fo)], [], [], rim=0.004, two=False), x))
        d.add("glow", on_face(relief(fo, [(f0 + (f1 - f0) * u, 0, 0.012) for u in (0.2, 0.45, 0.7)], [], rim=0.006, two=False), x))
    if t == 5:
        ls = []
        for u, s in ((0.3, 1), (0.42, -1), (0.52, 1), (0.63, -1)):
            yy = y + L * u
            ls.append([(x + 0.003, yy, 0), (x * 0.7, yy + 0.06, s * fw * 1.5), (x * 0.45, yy + 0.02, s * w * 0.4)])
        d.add("glow", ribs(ls, 0.018, 0.008))


def sabre(d, t, y, L, w, curve, thick=0.052):
    """a one-edged blade swept back (+Z): a plain curve to a horned, burning one"""
    n = 7
    rings, base_ = [], []
    at = lambda u: curve * u * u
    prof = lambda u: (0.95 if t == 1 else 1.0 - 0.16 * u) if u < 0.88 else 1.0 - 0.16 * u
    for i in range(n + 1):
        u = i / n
        c = at(u)
        h = w / 2 * prof(u)
        zb, zf = c + h, c - h
        if i == n - 1:
            zf = c - h * 0.7
        if i == n:
            zf = zb - 0.012
        yy = y + L * u
        m = zb - (zb - zf) * 0.42
        k = 1 if i < n else 0.15
        rings.append([[0.004, yy, zf], [thick * k, yy, m], [thick * 0.62 * k, yy, zb], [-thick * 0.62 * k, yy, zb], [-thick * k, yy, m], [-0.004, yy, zf]])
        base_.append((yy, zf, m, zb))
    d.add("blade", loft(rings), wear=None if t == 1 else {"to": "edge", "w": 0.013, "angle": 12, "least": 0.12})
    if t >= 3:
        # a groove above the ridge: dark, then alight
        V = []
        for i in range(1, n - 1):
            yy, zf, m, zb = base_[i]
            V.append(((yy, m + (zb - m) * 0.2), (yy, m + (zb - m) * 0.62)))
        o = [a for a, b in V] + [b for a, b in reversed(V)]
        d.add("glow" if t >= 4 else "dark", on_face(relief(o, [], [], rim=0.004, two=False), thick * 0.86))
    if t >= 4:
        for k in range(2 if t == 4 else 4):
            yy, zf, m, zb = base_[1 + k]
            d.add("trim" if t == 4 else "blade", horn([(0, yy - 0.05, zb - 0.02), (0, yy + 0.05, zb + 0.07), (0, yy - 0.09, zb + 0.16)], [0.16, 0.1, 0.004], [0.07, 0.05, 0.004]))
    if t == 5:
        o = [(b[0], b[1] + 0.05) for b in base_[1:]] + [(b[0] + 0.03, b[1] - 0.012) for b in reversed(base_[1:])]
        d.add("glow", relief(o, [], [], rim=0.012))


def shaft(d, t, y0, y1, r=0.085, grip_at=(-0.55, 0.65)):
    """a pole: bare wood to a wrapped, collared one, with a butt that matches"""
    d.add("wood", lathe([(y0, r * 0.95), (y1, r)], 8), tone=0.85 if t == 1 else 1.0)
    if t == 1:
        d.add("wood", lathe([(y0 - 0.02, r * 1.25), (y0 + 0.1, r * 1.25)], 8), tone=0.6)
        return
    a, b = grip_at
    if t == 5 and d.id in OWN:
        OWN[d.id](d, a, b, r * 1.14)
    else:
        d.add("grip", grip(b - a, r * 1.14, 5 if t == 2 else 7, 8, y0=a, cross=t != 4), tone=None)
    if t >= 3:
        for y in (a, b):
            d.add("cap", lathe([(y - 0.05, r * 1.25), (y - 0.02, r * 1.6), (y + 0.02, r * 1.6), (y + 0.05, r * 1.25)], 8))
    if t == 2:
        d.add("cap", lathe([(y0 - 0.12, r * 0.4), (y0 - 0.02, r * 1.3), (y0 + 0.12, r * 1.3), (y0 + 0.16, r)], 8))
    elif t == 3:
        d.add("cap", lathe([(y0 - 0.26, 0.004), (y0 - 0.05, r * 1.5), (y0 + 0.08, r * 1.5), (y0 + 0.14, r)], 6), wear=0.012)
    elif t == 4:
        d.add("cap", lathe([(y0 - 0.34, 0.004), (y0 - 0.14, r * 1.25), (y0 - 0.06, r * 2.0), (y0 + 0.02, r * 1.4), (y0 + 0.16, r * 1.5), (y0 + 0.2, r)], 6), wear=0.012)
    else:
        o = [(y0 - 0.46, 0.0), (y0 - 0.2, 0.08), (y0 - 0.12, 0.2), (y0 + 0.02, 0.1), (y0 + 0.14, 0.22), (y0 + 0.12, 0.09), (y0 + 0.24, 0.0)]
        o = [(a_, b_) for a_, b_ in o]
        d.add("cap", relief(sym(o[::-1])[::-1], [(y0 - 0.08, 0, 0.15), (y0 + 0.14, 0, 0.1)], [(0, 1)], rim=0.03), wear=0.013)
        d.add("glow", stone(y0 - 0.1, 0, 0.09, 0.05, 0.12, 0.045))
        for y in (y0 + (a - y0) * 0.5,):
            d.add("cap", lathe([(y - 0.07, r * 1.1), (y, r * 1.5), (y + 0.07, r * 1.1)], 6))


def collar(d, t, y, r=0.1):
    """where a head meets its shaft"""
    if t <= 2:
        d.add("trim", lathe([(y - 0.12, r), (y - 0.1, r * 1.25), (y + 0.08, r * 1.25), (y + 0.12, r)], 8), wear=None if t == 1 else 0.012)
    else:
        d.add("trim", lathe([(y - 0.22, r), (y - 0.16, r * 1.5), (y - 0.1, r * 1.15), (y + 0.02, r * 1.3), (y + 0.08, r * 1.7), (y + 0.14, r * 1.1)], 6 if t == 3 else 8), wear=0.013)
    if t >= 4:
        d.add("glow", stone(y - 0.03, 0, 0.06, 0.05, r * 1.22, 0.03))


def tassel(d, y, z, L=0.42, n=5, name="Tassel"):
    d.pivot(name, (0, y, z), sway=(8, 0, 6), period=3.0)
    g = lathe([(-0.05, 0.03), (0, 0.045), (0.05, 0.03)], 6).move(0, y, z)
    for i in range(n):
        a = 2 * math.pi * i / n
        g += tube([(0.02 * math.cos(a), y, z + 0.02 * math.sin(a)), (0.05 * math.cos(a), y - L * 0.5, z + 0.05 * math.sin(a)), (0.045 * math.cos(a), y - L, z + 0.045 * math.sin(a))], [0.014, 0.022, 0.016], 4)
    d.add("cloth", g.paint(lambda c, nn, tt: 0.8), pivot=name)


def points(d, base_y, tip_y, z=0.0, tip_z=0.0):
    d.point("EdgeBase", (0, base_y, z)).point("EdgeTip", (0, tip_y, tip_z)).point("Tip", (0, tip_y, tip_z))


# ── blades ────────────────────────────────────────────────────────────────────
@family("sword")
def sword(t):
    d = base("sword", t, "blade")
    y = hilt(d, t, 0.62 + 0.09 * t)
    L, w = 2.1 + 0.22 * t, 0.29 + 0.03 * t
    blade(d, t, y, L, w)
    points(d, y + 0.2, y + L)
    return d


@family("twinswords")
def twinswords(t):
    d = base("twinswords", t, "blade", True)
    y = hilt(d, t, 0.5 + 0.07 * t, r=0.08)
    L, w = 1.7 + 0.18 * t, 0.24 + 0.02 * t
    if t in (3, 5):
        sabre(d, t, y, L, w * 1.1, 0.34)
        points(d, y + 0.2, y + L, 0, 0.34)
    else:
        blade(d, t, y, L, w)
        points(d, y + 0.2, y + L)
    if t >= 4:
        tassel(d, -0.66, 0, 0.36, 4)
    return d


@family("greatsword")
def greatsword(t):
    d = base("greatsword", t, "great")
    G = 0.8
    put_grip(d, t, -G, G, 0.105)
    pommel(d, t, -G, 0.125)
    guard(d, t, G + 0.07, 1.0 + 0.1 * t, 0.13)
    y = G + 0.12
    L, w = 2.9 + 0.16 * t, 0.5 + 0.055 * t
    blade(d, t, y, L, w, thick=0.085)
    points(d, y + 0.3, y + L)
    d.point("OffGrip", (0, -0.55, 0))
    return d


@family("katana")
def katana(t):
    d = base("katana", t, "blade")
    y = hilt(d, t, 0.66, "disc", G=0.56, r=0.082)
    L = 2.35 + 0.12 * t
    sabre(d, t, y, L, 0.2 + 0.015 * t, 0.42)
    if t >= 3:
        tassel(d, -0.62, -0.1, 0.4, 5)
    points(d, y + 0.2, y + L, -0.1, 0.42)
    return d


@family("odachi")
def odachi(t):
    d = base("odachi", t, "great")
    G = 0.95
    put_grip(d, t, -G, G, 0.1)
    pommel(d, t, -G, 0.11)
    guard(d, t, G + 0.06, 0.8, style="disc")
    y = G + 0.1
    L = 3.2 + 0.14 * t
    sabre(d, t, y, L, 0.26 + 0.02 * t, 0.62, 0.065)
    if t >= 3:
        tassel(d, -G - 0.06, -0.12, 0.5, 5)
    points(d, y + 0.3, y + L, -0.1, 0.62)
    d.info["hand"] = 0.4
    return d


@family("cleaver")
def cleaver(t):
    d = base("cleaver", t, "blade")
    y = hilt(d, t, 0.5, None if t < 3 else "bar", r=0.1)
    L, w = 1.35 + 0.3 * t, 0.66 + 0.07 * t
    b, f = 0.12, -w
    o = {
        1: [(y, b), (y, f * 0.9), (y + L, f), (y + L, b)],
        2: [(y, b), (y + 0.06, f * 0.85), (y + L * 0.96, f), (y + L, f * 0.5), (y + L * 0.97, b)],
        3: [(y, b), (y + 0.05, f * 0.7), (y + 0.2, f * 0.96), (y + L * 0.9, f), (y + L, f * 0.72), (y + L * 0.93, f * 0.1), (y + L * 0.9, b)],
        4: [(y, b), (y + 0.05, f * 0.6), (y + 0.02, f * 0.95), (y + 0.24, f * 0.9), (y + L * 0.86, f), (y + L * 1.04, f * 0.86), (y + L * 0.95, f * 0.3), (y + L * 1.0, b * 1.4), (y + L * 0.7, b)],
        5: [(y, b), (y + 0.04, f * 0.55), (y - 0.05, f * 0.95), (y + 0.2, f * 0.86), (y + 0.4, f * 1.02), (y + L * 0.5, f * 0.94), (y + L * 0.85, f * 1.08), (y + L * 1.12, f), (y + L * 0.98, f * 0.45), (y + L * 1.08, b * 2.4), (y + L * 0.86, b * 1.1), (y + L * 0.74, b * 2.2), (y + L * 0.62, b), (y + L * 0.44, b * 2), (y + L * 0.34, b)],
    }[t]
    hole = [(y + L * 0.82 + 0.08 * math.cos(a), -0.14 + 0.08 * math.sin(a)) for a in [2 * math.pi * i / 8 for i in range(8)]]
    d.add("blade", plate(o, 0.05 + 0.012 * t, 0.075, 0.014 if t > 1 else 0.03, [hole]), wear=wearing(t))
    if t >= 3:
        d.add("trim", plate([(y + 0.02, b + 0.05), (y + 0.02, b - 0.09), (y + L * 0.62, b - 0.09), (y + L * 0.68, b + 0.05)], 0.02, 0.1, 0.07), wear=0.014)
    if t >= 4:
        g = [(y + 0.28, f * 0.62), (y + L * 0.7, f * 0.66), (y + L * 0.8, f * 0.5), (y + L * 0.68, f * 0.42), (y + 0.3, f * 0.42)]
        d.add("dark", on_face(relief(inset(g, -0.03), [], [], rim=0.004, two=False), 0.075)).add("glow", on_face(relief(g, [(y + L * u, f * 0.53, 0.014) for u in (0.3, 0.5, 0.65)], [], rim=0.008, two=False), 0.075))
    points(d, y + 0.2, y + L, f, f)
    d.info["oneEdge"] = True
    return d


@family("falchion")
def falchion(t):
    d = base("falchion", t, "blade")
    y = hilt(d, t, 0.6 + 0.06 * t)
    L, w = 2.0 + 0.2 * t, 0.34 + 0.03 * t
    b = w * 0.42
    o = {
        1: [(y, b), (y, -b), (y + L * 0.7, -w * 0.8), (y + L, b * 0.2), (y + L * 0.94, b)],
        2: [(y, b), (y, -b), (y + L * 0.4, -b * 1.1), (y + L * 0.76, -w * 0.95), (y + L * 0.92, -w * 0.6), (y + L, b * 0.7), (y + L * 0.8, b * 0.75)],
        3: [(y, b), (y, -b), (y + L * 0.36, -b), (y + L * 0.74, -w), (y + L * 0.92, -w * 0.66), (y + L, b * 1.3), (y + L * 0.86, b * 0.6), (y + L * 0.7, b * 1.15), (y + L * 0.5, b)],
        4: [(y, b), (y, -b), (y + 0.12, -b * 1.7), (y + 0.2, -b * 1.05), (y + L * 0.4, -b), (y + L * 0.74, -w * 1.1), (y + L * 0.92, -w * 0.75), (y + L * 1.02, b * 1.7), (y + L * 0.86, b * 0.7), (y + L * 0.74, b * 1.7), (y + L * 0.68, b * 0.9), (y + L * 0.3, b)],
        5: [(y, b), (y, -b), (y + 0.06, -b * 2.1), (y + 0.22, -b * 1.1), (y + L * 0.36, -b), (y + L * 0.44, -w * 0.92), (y + L * 0.5, -w * 0.8), (y + L * 0.74, -w * 1.2), (y + L * 0.94, -w * 0.85), (y + L * 1.06, b * 2.4), (y + L * 0.86, b * 0.8), (y + L * 0.76, b * 2.2), (y + L * 0.68, b), (y + L * 0.54, b * 1.9), (y + L * 0.48, b), (y + L * 0.2, b)],
    }[t]
    n = len(o)
    d.add("blade", relief(o, [(y + 0.02, b * 0.3, 0.062), (y + L * 0.45, b * 0.2, 0.062), (y + L * 0.78, -w * 0.12, 0.055)], [(0, 1), (1, 2)], rim=0.01), wear=wearing(t))
    if t >= 3:
        g = [(y + 0.2, b * 0.5), (y + 0.24, b * 0.05), (y + L * 0.6, -b * 0.15), (y + L * 0.7, b * 0.2), (y + L * 0.6, b * 0.45)]
        d.add("dark" if t == 3 else "glow", on_face(relief(g, [], [], rim=0.006, two=False), 0.056))
    points(d, y + 0.2, y + L, -b, 0)
    d.info["oneEdge"] = True
    return d


@family("rapier")
def rapier(t):
    d = base("rapier", t, "blade")
    G = 0.52
    put_grip(d, t, -G, G, 0.075)
    pommel(d, t, -G, 0.09)
    y = G + 0.05
    L = 2.3 + 0.14 * t
    w = 0.07 + 0.012 * t
    st = [(0, w * 1.3), (0.06, w), (0.8, w * 0.6), (1.0, 0.004)] if t < 4 else [(0, w), (0.05, w * 1.6), (0.12, w * 1.1), (0.2, w * 1.7), (0.26, w), (0.8, w * 0.55), (1, 0.004)]
    d.add("blade" if t < 5 else "glow", loft([[[0, y + L * u, -h], [h * 0.62, y + L * u, 0], [0, y + L * u, h], [-h * 0.62, y + L * u, 0]] for u, h in st]), wear={"to": "edge", "w": 0.01, "angle": 20, "least": 0.2})
    # the hand's guard: a dish, then a swept basket, then thorns
    r = 0.2 + 0.025 * t
    d.add("trim", lathe([(y - 0.1, r), (y - 0.06, r * 1.02), (y + 0.03, r * 0.7), (y + 0.1, 0.07)], 10 if t < 4 else 8), wear=None if t < 3 else 0.011)
    for s in ((1,) if t < 3 else (1, -1)):
        bow = [(0, y - 0.05, s * r * 0.95), (0, y - 0.35, s * (r + 0.1)), (0, -0.2, s * (r + 0.09)), (0, -G + 0.02, s * 0.12)]
        if t >= 2:
            d.add("trim", tube(smooth(bow, 2), 0.022 + 0.002 * t, 4))
    if t >= 2:
        for a in (90, 270):
            q = horn([(r * 0.8, y, 0), (r * 1.7, y + 0.03, 0), (r * (2.1 + 0.12 * t), y + (0.1 if t < 4 else 0.24), 0)], [0.07, 0.06, 0.02], [0.07, 0.06, 0.02])
            d.add("trim", q.rot("y", a))
    if t >= 4:
        for a in range(0, 360, 60):
            d.add("trim", horn([(r * 0.95, y - 0.06, 0), (r * 1.32, y - 0.02, 0), (r * 1.2, y + 0.24, 0)], [0.1, 0.09, 0.004], [0.06, 0.06, 0.004]).rot("y", a + 30))
        d.add("glow", stone(y + 0.13, 0, 0.09, 0.045, 0.05, 0.035))
    points(d, y + 0.2, y + L)
    return d


@family("dagger", "daggers")
def daggers(t):
    d = base("daggers", t, "blade")
    y = hilt(d, t, 0.42 + 0.05 * t, r=0.08)
    L, w = 1.15 + 0.12 * t, 0.2 + 0.02 * t
    blade(d, t, y, L, w * 1.1, "leaf", 0.05)
    points(d, y + 0.1, y + L)
    return d


@family("tanto")
def tanto(t):
    d = base("tanto", t, "blade")
    y = hilt(d, t, 0.46, "disc", r=0.076)
    L = 1.2 + 0.08 * t
    sabre(d, t, y, L, 0.19 + 0.012 * t, 0.1, 0.048)
    if t >= 4:
        tassel(d, -0.6, -0.08, 0.3, 4)
    points(d, y + 0.1, y + L, -0.08, 0.1)
    return d


@family("karambit")
def karambit(t):
    d = base("karambit", t, "blade", True)
    G = 0.52
    put_grip(d, t, -G, G, 0.078)
    d.add("trim", hoop(0.15, 0.07, 0.07, 10, axis="x").move(y=-G - 0.17), wear=None if t < 3 else 0.01)
    if t >= 4:
        d.add("trim", horn([(0, -G - 0.3, 0), (0, -G - 0.42, 0.06), (0, -G - 0.42, 0.2)], [0.1, 0.08, 0.004], [0.08, 0.06, 0.004]))
    y = G
    k = 1 + 0.07 * t
    # a talon: out, over and down to its point
    P = smooth([(0, y, 0.02), (0, y + 0.34 * k, 0.1), (0, y + 0.66 * k, 0.04), (0, y + 0.82 * k, -0.2), (0, y + 0.74 * k, -0.46 * k)], 2)
    ws = [0.22, 0.25, 0.26, 0.26, 0.24, 0.21, 0.16, 0.1, 0.004]
    d.add("blade", horn(P, [w * (0.85 + 0.05 * t) for w in ws], [0.09] * 8 + [0.004]), wear=wearing(t))
    if t >= 2:
        d.add("trim", box(0.15, 0.1, 0.26, 0.03).move(y=y + 0.02), wear=None if t < 3 else 0.011)
    if t >= 3:
        in_ = [(p[0], p[1] - 0.015, p[2] - 0.02) for p in P[1:-1]]
        d.add("glow" if t >= 4 else "dark", ribs([[(0.047, p[1], p[2]) for p in in_]], 0.05, 0.006))
    if t == 5:
        for i in (2, 4):
            d.add("blade", horn([(0, P[i][1], P[i][2] + 0.08), (0, P[i][1] + 0.16, P[i][2] + 0.12), (0, P[i][1] + 0.24, P[i][2] + 0.3)], [0.14, 0.1, 0.004], [0.07, 0.05, 0.004]), wear={"to": "edge", "w": 0.011})
    points(d, y + 0.2, P[-1][1], -0.05, P[-1][2])
    d.info["oneEdge"] = True
    return d


@family("sai")
def sai(t):
    d = base("sai", t, "blade", True)
    y = hilt(d, t, 0.4, None, r=0.074)
    L = 1.2 + 0.14 * t
    r = 0.05 + 0.004 * t
    d.add("blade", lathe([(y - 0.08, r * 1.5), (y, r * 1.5), (y + 0.1, r), (y + L * 0.86, r * 0.6), (y + L, 0.004)], 6 if t < 4 else 4, turn=0.0), wear=wearing(t))
    for s in (1, -1):
        pr = [(0, y, s * 0.04), (0, y + 0.02, s * 0.24), (0, y + 0.14, s * 0.34), (0, y + 0.5 + 0.05 * t, s * (0.33 if t < 3 else 0.28)), (0, y + 0.62 + 0.09 * t, s * (0.34 if t < 4 else 0.42))]
        d.add("trim", horn(smooth(pr, 2), [0.1, 0.1, 0.1, 0.1, 0.09, 0.08, 0.07, 0.05, 0.004], [0.09, 0.09, 0.09, 0.09, 0.08, 0.07, 0.06, 0.05, 0.004]), wear=None if t < 3 else 0.011)
        if t == 5:
            d.add("trim", horn([(0, y + 0.02, s * 0.26), (0, y - 0.12, s * 0.36), (0, y - 0.18, s * 0.52)], [0.1, 0.07, 0.004], [0.08, 0.06, 0.004]))
    if t >= 3:
        d.add("glow", stone(y + 0.01, 0, 0.07, 0.06, r * 1.4, 0.035))
    if t >= 4:
        d.add("glow", ribs([[(r * 0.75, y + 0.2, 0), (r * 0.62, y + L * 0.7, 0)]], 0.025, 0.01))
    points(d, y + 0.1, y + L)
    return d


@family("kunai")
def kunai(t):
    d = base("kunai", t, "blade")
    G = 0.5
    put_grip(d, min(t, 3) if t > 1 else 2, -G, G, 0.06)
    d.add("trim", hoop(0.12, 0.05, 0.05, 8 if t < 4 else 6, axis="x").move(y=-G - 0.12))
    y = G
    L = 0.75 + 0.08 * t
    blade(d, t, y, L, 0.3 + 0.03 * t, "leaf", 0.05)
    if t >= 3:
        d.pivot("Tassel", (0, -G - 0.24, 0), sway=(10, 0, 6), period=2.6)
        d.add("cloth", box(0.02, 0.44, 0.12).move(y=-G - 0.46), pivot="Tassel")
    points(d, y + 0.1, y + L)
    return d


@family("spellblade")
def spellblade(t):
    d = base("spellblade", t, "blade")
    y = hilt(d, t, 0.6 + 0.08 * t)
    L, w = 2.0 + 0.2 * t, 0.26 + 0.03 * t
    if t <= 2:
        blade(d, t, y, L, w)
        d.add("glow", ribs([[(0.045, y + L * 0.12, 0), (0.05, y + L * 0.3, 0)], [(0.05, y + L * 0.36, -0.03), (0.05, y + L * 0.42, 0.03)], [(0.05, y + L * 0.48, 0.03), (0.05, y + L * 0.54, -0.03)]], 0.03, 0.008))
    else:
        # steel arms holding a blade of light
        out = sym([(y + L * a, w / 2 * b) for a, b in ((0.05, 0.6), (0.3, 0.8), (0.75, 0.86), (0.9, 0.55), (1.0, 0.0))])
        d.add("glow", relief(out, [(y + L * 0.1, 0, 0.055), (y + L * 0.86, 0, 0.055)], [(0, 1), (1, ("o", 4))], rim=0.01).paint(lambda c, n, tt: 1.0 if n[2] > 0 else 0.72), wear={"w": 0.014, "angle": 14})
        for s in (1, -1):
            top = 0.42 if t == 3 else 0.55 if t == 4 else 0.66
            o = [(y, s * 0.02), (y, s * w * 0.6), (y + L * 0.14, s * w * (0.62 if t == 3 else 0.86)), (y + L * top, s * w * 0.62), (y + L * (top + 0.1), s * w * 0.42), (y + L * (top - 0.08), s * w * 0.36), (y + L * 0.16, s * w * 0.3), (y + L * 0.12, s * 0.02)]
            d.add("blade", plate(o, 0.018, 0.075, 0.03), wear=wearing(t))
        if t == 5:
            d.pivot("Shards", (0, y + L * 0.5, 0), spin=(0, 40, 0), bob=0.05, period=3.0)
            for a, yy in ((0, 0.75), (120, 0.55), (240, 0.9)):
                d.add("glow", gem(0.06, 0.2, 0.06).move(0.26, y + L * yy, 0).rot("y", a), pivot="Shards")
    points(d, y + 0.2, y + L)
    d.point("Core", (0, y + L * 0.5, 0))
    return d


@family("hookswords")
def hookswords(t):
    d = base("hookswords", t, "blade", True)
    y = hilt(d, t, 0.4, None, r=0.08)
    L = 1.7 + 0.14 * t
    w = 0.17 + 0.01 * t
    P = [(0, y, 0), (0, y + L * 0.5, 0), (0, y + L * 0.78, 0.02), (0, y + L * 0.95, -0.08), (0, y + L * 1.0, -0.28), (0, y + L * 0.9, -0.46), (0, y + L * 0.72, -0.5)]
    P = [P[0], P[1]] + smooth(P[2:], 2)
    d.add("blade", horn(P, [w] * (len(P) - 3) + [w * 0.8, w * 0.5, 0.004], [0.09] * (len(P) - 1) + [0.004]), wear=wearing(t))
    # the crescent over the knuckles
    c = [(0, y + 0.18, -0.12), (0, 0.4, -0.42), (0, 0.0, -0.5), (0, -0.4, -0.42), (0, -0.62, -0.1)]
    d.add("trim" if t < 3 else "blade", horn(smooth(c, 2), [0.004, 0.1, 0.15, 0.17, 0.18, 0.17, 0.15, 0.1, 0.004], [0.004] + [0.07] * 7 + [0.004]), wear=wearing(t))
    d.add("trim", box(0.12, 0.07, 0.4, 0.02).move(y=y + 0.02, z=-0.2) + box(0.12, 0.07, 0.36, 0.02).move(y=-0.5, z=-0.2), wear=None if t < 3 else 0.011)
    if t >= 4:
        d.add("glow", ribs([[(0.045, y + 0.2, 0), (0.045, y + L * 0.74, 0)]], 0.035, 0.008))
        tassel(d, -0.66, 0, 0.34, 4)
    if t == 5:
        for u in (0.3, 0.55):
            d.add("blade", horn([(0, y + L * u, 0.05), (0, y + L * (u + 0.05), 0.16), (0, y + L * (u + 0.15), 0.26)], [0.16, 0.1, 0.004], [0.07, 0.05, 0.004]), wear={"to": "edge", "w": 0.011})
    points(d, y + 0.2, y + L, 0, -0.3)
    d.info["oneEdge"] = True
    return d


def crescent_blade(cy, cz, r, w, a0, a1, n=9, hook=0.0):
    """an outline: the arc of radius r about (cy, cz) from a0 to a1 (degrees: 0 = +Z, 90 = +Y), its
    inner side w in at the thickest, coming to a point at a1"""
    o, i_ = [], []
    for k in range(n + 1):
        u = k / n
        a = math.radians(a0 + (a1 - a0) * u)
        ww = w * min(1, (1 - u) * 1.9) ** 0.7 * (0.7 + 0.3 * min(1, u * 4))
        o.append((cy + r * math.sin(a), cz + r * math.cos(a)))
        if k < n:
            i_.append((cy + (r - ww) * math.sin(a), cz + (r - ww) * math.cos(a)))
    return o + i_[::-1]


@family("sickles")
def sickles(t):
    d = base("sickles", t, "blade", True)
    G = 0.52
    put_grip(d, t, -G, G, 0.08)
    pommel(d, t, -G, 0.09)
    y = G + 0.12
    d.add("trim", lathe([(G - 0.03, 0.1), (G + 0.05, 0.12), (G + 0.16, 0.1), (G + 0.24, 0.06)], 8), wear=None if t < 3 else 0.011)
    r = 0.42 + 0.035 * t
    cy, cz = y + 0.02 + 0.64 * r, -0.77 * r + 0.07
    o = crescent_blade(cy, cz, r, 0.17 + 0.02 * t, -40, 205)
    o = [(a, b) for a, b in o]
    d.add("blade", plate(o, 0.045, 0.05, 0.008), wear=wearing(t))
    if t >= 4:
        o2 = crescent_blade(cy, cz, r * 0.93, 0.05, 0, 185)
        d.add("glow", on_face(relief(o2, [], [], rim=0.006, two=False), 0.05))
    if t == 5:
        for a in (30, 80, 130):
            p = (cy + r * math.sin(math.radians(a)), cz + r * math.cos(math.radians(a)))
            q = (math.sin(math.radians(a + 25)), math.cos(math.radians(a + 25)))
            d.add("blade", horn([(0, p[0] - q[0] * 0.05, p[1] - q[1] * 0.05), (0, p[0] + q[0] * 0.1, p[1] + q[1] * 0.1), (0, p[0] + q[0] * 0.2 + 0.05, p[1] + q[1] * 0.2)], [0.14, 0.08, 0.004], [0.06, 0.04, 0.004]))
    points(d, y + 0.1, cy + r, cz - r, cz)
    d.info["oneEdge"] = True
    return d


@family("chainblade")
def chainblade(t):
    d = base("chainblade", t, "blade")
    y = hilt(d, t, 0.6 + 0.05 * t)
    L = 2.2 + 0.18 * t
    n = 5 if t < 4 else 6
    w = 0.26 + 0.02 * t
    seg = L / n
    # a sword in lengths, on a core: each length a barbed arrow over the next
    d.add("glow" if t >= 3 else "dark", lathe([(y, 0.03), (y + L * 0.9, 0.02)], 5))
    for i in range(n):
        yy = y + seg * i
        k = 1 - 0.09 * i
        if i < n - 1:
            h = [(yy + 0.02, w * 0.3 * k), (yy - (0.0 if t < 3 else 0.05), w * 0.56 * k), (yy + seg * 0.4, w * 0.5 * k), (yy + seg * 0.86, w * 0.2 * k), (yy + seg * 0.94, 0.0)]
        else:
            h = [(yy + 0.02, w * 0.3 * k), (yy - 0.03, w * 0.56 * k), (yy + seg * 0.5, w * 0.44 * k), (yy + seg * 1.05, 0.0)]
        d.add("blade", relief(sym(h), [(yy + 0.05, 0, 0.06), (yy + seg * 0.7, 0, 0.05)], [(0, 1), (1, ("o", len(h) - 1))], rim=0.01), wear=wearing(t))
    points(d, y + 0.2, y + L)
    return d


# ── poles ─────────────────────────────────────────────────────────────────────
def pole(d, t, below, above, r=0.085):
    shaft(d, t, -below, above, r)
    return above


@family("spear")
def spear(t):
    d = base("spear", t, "pole")
    top = pole(d, t, 1.75, 3.0 + 0.12 * t)
    collar(d, t, top)
    L, w = 0.72 + 0.12 * t, 0.3 + 0.04 * t
    blade(d, t, top + 0.08, L, w, "leaf", 0.06)
    if t >= 4:
        for s in (1, -1):
            d.add("trim", horn([(0, top - 0.02, s * 0.06), (0, top + 0.08, s * 0.26), (0, top + 0.36, s * 0.34)], [0.12, 0.1, 0.004], [0.08, 0.07, 0.004]), wear=0.012)
    if t in (2, 3, 5):
        tassel(d, top - 0.2, -0.12, 0.42, 6)
    points(d, top + 0.1, top + 0.08 + L)
    d.point("OffGrip", (0, 1.5, 0))
    return d


@family("trident")
def trident(t):
    d = base("trident", t, "pole")
    top = pole(d, t, 1.75, 2.75 + 0.1 * t)
    collar(d, t, top)
    h = 0.9 + 0.09 * t
    w = 0.4 + 0.035 * t
    mid = [(top + 0.04, 0.07), (top + h * 0.72, 0.055), (top + h * 0.78, 0.13), (top + h * 1.08, 0.0)]
    d.add("blade", relief(sym(mid), [(top + 0.05, 0, 0.06), (top + h * 0.85, 0, 0.055)], [(0, 1), (1, ("o", 3))], rim=0.02), wear=wearing(t))
    for s in (1, -1):
        o = [(top + 0.02, 0.0), (top + 0.04, s * w * 0.7), (top + 0.16, s * w * 1.06), (top + h * 0.6, s * w * 1.02), (top + h * 0.62, s * w * (1.32 if t >= 3 else 1.18)), (top + h * 0.95, s * w * (1.0 if t < 4 else 1.12)), (top + h * 0.6, s * w * 0.72), (top + h * 0.62, s * w * 0.86), (top + 0.24, s * w * 0.8), (top + 0.17, s * w * 0.5), (top + 0.2, 0.0)]
        d.add("blade", plate(o, 0.022, 0.06, 0.025), wear=wearing(t))
        if t == 5:
            d.add("trim", horn([(0, top + 0.06, s * w * 0.9), (0, top - 0.04, s * w * 1.2), (0, top - 0.24, s * w * 1.3)], [0.13, 0.1, 0.004], [0.08, 0.06, 0.004]), wear=0.012)
        if t >= 4:
            d.add("glow", ribs([[(0.062, top + 0.2, s * w * 0.92), (0.05, top + h * 0.66, s * w * 0.94)]], 0.03, 0.008))
    if t >= 3:
        d.add("glow", stone(top + 0.12, 0, 0.09, 0.07, 0.06, 0.05))
    points(d, top + 0.2, top + h * 1.08)
    d.point("OffGrip", (0, 1.5, 0))
    return d


@family("glaive")
def glaive(t):
    d = base("glaive", t, "pole")
    top = pole(d, t, 1.75, 2.35 + 0.08 * t)
    collar(d, t, top)
    L = 1.35 + 0.12 * t
    w = 0.34 + 0.03 * t
    b = 0.1
    y = top + 0.06
    o = {
        1: [(y, b), (y, -b), (y + L * 0.5, -w * 0.7), (y + L, b * 0.4), (y + L * 0.6, b)],
        2: [(y, b), (y, -b), (y + L * 0.2, -w * 0.5), (y + L * 0.66, -w * 0.84), (y + L, b * 1.4), (y + L * 0.7, b * 0.5), (y + L * 0.4, b)],
        3: [(y, b), (y, -b), (y + 0.1, -w * 0.7), (y + 0.24, -w * 0.5), (y + L * 0.66, -w * 0.92), (y + L, b * 1.7), (y + L * 0.72, b * 0.3), (y + L * 0.4, b * 0.9)],
        4: [(y, b), (y, -b), (y + 0.06, -w * 0.9), (y + 0.24, -w * 0.52), (y + L * 0.66, -w), (y + L * 1.04, b * 2), (y + L * 0.74, b * 0.2), (y + L * 0.44, b * 0.9), (y + L * 0.36, b * 3.4), (y + L * 0.24, b * 1.2)],
        5: [(y, b), (y, -b), (y - 0.04, -w * 1.1), (y + 0.22, -w * 0.55), (y + L * 0.4, -w * 0.74), (y + L * 0.44, -w * 1.06), (y + L * 0.52, -w * 0.84), (y + L * 0.72, -w * 1.1), (y + L * 1.1, b * 3), (y + L * 0.78, b * 0.2), (y + L * 0.62, b * 1.6), (y + L * 0.56, b * 0.8), (y + L * 0.44, b * 0.9), (y + L * 0.4, b * 4.4), (y + L * 0.22, b * 1.3)],
    }[t]
    d.add("blade", relief(o, [(y + 0.03, 0, 0.065), (y + L * 0.5, -w * 0.12, 0.06), (y + L * 0.76, -w * 0.2, 0.05)], [(0, 1), (1, 2)], rim=0.01), wear=wearing(t))
    if t >= 4:
        g = [(y + 0.14, 0.02), (y + 0.2, -0.05), (y + L * 0.6, -w * 0.28), (y + L * 0.7, -w * 0.2), (y + L * 0.5, -w * 0.02)]
        d.add("glow", on_face(relief(g, [], [], rim=0.006, two=False), 0.058))
    if t in (2, 3, 5):
        tassel(d, top - 0.2, 0.14, 0.4, 5)
    points(d, y + 0.1, y + L, -w * 0.4, 0.05)
    d.info["oneEdge"] = True
    d.point("OffGrip", (0, 1.4, 0))
    return d


@family("bardiche")
def bardiche(t):
    d = base("bardiche", t, "pole")
    top = pole(d, t, 1.75, 2.9 + 0.08 * t)
    w = 0.42 + 0.03 * t
    L = 1.5 + 0.1 * t
    y0 = top - 0.95
    o = [(y0, -0.06), (y0 + 0.02, -w * 0.8), (y0 + L * 0.3, -w * 1.04), (y0 + L * 0.66, -w * 1.02), (y0 + L * 0.9, -w * 0.62), (y0 + L * 1.04, 0.02), (y0 + L * 0.78, -0.02), (y0 + L * 0.62, -0.14), (y0 + L * 0.42, -0.1), (y0 + 0.24, -0.16)]
    if t >= 3:
        o[1] = (y0 - 0.12, -w * 0.9)
        o[5] = (y0 + L * 1.12, 0.1)
    if t == 5:
        o[2:4] = [(y0 + L * 0.2, -w * 0.95), (y0 + L * 0.36, -w * 1.22), (y0 + L * 0.42, -w * 1.0), (y0 + L * 0.7, -w * 1.1)]
    d.add("blade", plate(o, 0.09, 0.06, 0.008), wear=wearing(t))
    for y in (y0 + 0.12, top - 0.1):
        d.add("trim", box(0.24, 0.16, 0.28, 0.04).move(y=y, z=-0.03), wear=None if t < 3 else 0.013)
    if t >= 2:
        d.add("trim", lathe([(top - 0.02, 0.1), (top + 0.05, 0.12), (top + (0.2 if t < 4 else 0.42), 0.004)], 6), wear=None if t < 3 else 0.012)
    if t >= 4:
        d.add("glow", ribs([[(0.062, y0 + 0.18, -w * 0.62), (0.062, y0 + L * 0.5, -w * 0.72), (0.06, y0 + L * 0.82, -w * 0.4)]], 0.05, 0.008))
        d.add("trim", horn([(0, y0 + 0.3, 0.06), (0, y0 + 0.36, 0.22), (0, y0 + 0.16, 0.4)], [0.2, 0.14, 0.004], [0.1, 0.08, 0.004]), wear=0.012)
    points(d, y0, y0 + L, -w, -0.1)
    d.info["oneEdge"] = True
    d.point("OffGrip", (0, 1.4, 0))
    return d


@family("halberd")
def halberd(t):
    d = base("halberd", t, "pole")
    top = pole(d, t, 1.75, 2.75 + 0.08 * t)
    y = top - 0.35
    k = 0.9 + 0.07 * t
    # the axe, the hook, the spike
    a = {
        1: [(y - 0.2, -0.05), (y - 0.4, -0.56), (y + 0.4, -0.56), (y + 0.2, -0.05)],
        2: [(y - 0.16, -0.05), (y - 0.42, -0.6), (y, -0.7), (y + 0.42, -0.6), (y + 0.16, -0.05)],
        3: [(y - 0.14, -0.05), (y - 0.2, -0.3), (y - 0.5, -0.56), (y - 0.24, -0.7), (y + 0.24, -0.7), (y + 0.5, -0.56), (y + 0.2, -0.3), (y + 0.14, -0.05)],
        4: [(y - 0.14, -0.05), (y - 0.18, -0.26), (y - 0.62, -0.5), (y - 0.3, -0.74), (y, -0.68), (y + 0.3, -0.74), (y + 0.62, -0.5), (y + 0.18, -0.26), (y + 0.14, -0.05)],
        5: [(y - 0.14, -0.05), (y - 0.16, -0.24), (y - 0.44, -0.28), (y - 0.74, -0.56), (y - 0.34, -0.8), (y - 0.08, -0.68), (y, -0.86), (y + 0.08, -0.68), (y + 0.34, -0.8), (y + 0.74, -0.56), (y + 0.44, -0.28), (y + 0.16, -0.24), (y + 0.14, -0.05)],
    }[t]
    a = [(y + (p - y) * k, q * k) for p, q in a]
    d.add("blade", plate(a, 0.1, 0.065, 0.008), wear=wearing(t))
    d.add("blade", horn([(0, y, 0.04), (0, y + 0.06, 0.28 * k), (0, y - 0.14 * (t > 1), 0.6 * k)], [0.34, 0.2, 0.004], [0.13, 0.1, 0.004]), wear=wearing(t))
    d.add("blade", lathe([(top - 0.02, 0.09), (top + 0.12, 0.085), (top + 0.2, 0.06), (top + 0.34, 0.09 if t > 2 else 0.06), (top + 0.62 + 0.07 * t, 0.004)], 4, turn=0.0), wear=wearing(t))
    d.add("trim", box(0.24, 0.44, 0.26, 0.04).move(y=y), wear=None if t < 3 else 0.013)
    if t >= 3:
        d.add("glow", stone(y, 0, 0.12, 0.08, 0.12, 0.04))
    if t >= 4:
        d.add("glow", ribs([[(0.067, y - 0.3 * k, -0.5 * k), (0.067, y, -0.56 * k), (0.067, y + 0.3 * k, -0.5 * k)]], 0.05, 0.008))
    points(d, y - 0.4, top + 0.7, -0.6, 0)
    d.info["oneEdge"] = True
    d.point("OffGrip", (0, 1.4, 0))
    return d


@family("scythe")
def scythe(t):
    d = base("scythe", t, "pole")
    top = pole(d, t, 1.85, 2.7 + 0.08 * t)
    y = top - 0.05
    L = 1.5 + 0.12 * t
    w = 0.3 + 0.03 * t
    o = [(y + 0.1, 0.12), (y + 0.24, -L * 0.2), (y + 0.2, -L * 0.5), (y + 0.02, -L * 0.78), (y - 0.32 - 0.03 * t, -L), (y - 0.1, -L * 0.7), (y - 0.04 - w * 0.2, -L * 0.42), (y - w * 0.55, -L * 0.12), (y - w * 0.5, 0.0), (y - 0.1, 0.12)]
    if t >= 3:
        o[0:1] = [(y + 0.12, 0.3), (y + 0.2, 0.02)]
    if t >= 4:
        o[3:4] = [(y + 0.42, -L * 0.42), (y + 0.2, -L * 0.56), (y + 0.06, -L * 0.76)]
    if t == 5:
        o[2:3] = [(y + 0.5, -L * 0.1), (y + 0.27, -L * 0.24)]
    d.add("blade", plate(o, 0.06, 0.055, 0.007), wear=wearing(t))
    d.add("trim", box(0.22, 0.36, 0.28, 0.05).move(y=y - 0.02), wear=None if t < 3 else 0.013)
    if t == 1:
        d.add("wood", box(0.1, 0.1, 0.4, 0.02).move(y=0.7, z=-0.2))
    if t >= 3:
        d.add("glow", stone(y - 0.02, 0, 0.12, 0.09, 0.11, 0.045))
    if t >= 4:
        d.add("glow", ribs([[(0.057, y + 0.08, -L * 0.18), (0.057, y + 0.06, -L * 0.45), (0.05, y - 0.06, -L * 0.72)]], 0.05, 0.008))
    if t == 5:
        for s in (0.12, -0.16):
            d.add("trim", horn([(0, y - 0.4 + s, 0.08), (0, y - 0.3 + s, 0.26), (0, y - 0.06 + s, 0.4)], [0.16, 0.11, 0.004], [0.1, 0.07, 0.004]), wear=0.012)
        d.pivot("Tassel", (0, top - 0.5, 0.1), sway=(8, 0, 5), period=3.4)
        d.add("cloth", plate([(top - 0.5, 0.06), (top - 0.5, 0.2), (top - 1.15, 0.3), (top - 1.0, 0.18), (top - 1.3, 0.1)], 0.008, 0.012, 0.008), pivot="Tassel")
    points(d, y, y - 0.32, 0, -L)
    d.info["oneEdge"] = True
    d.point("OffGrip", (0, 1.2, 0))
    return d


@family("lance")
def lance(t):
    d = base("lance", t, "lance")
    G = 0.52
    put_grip(d, max(2, t), -G, G, 0.1)
    d.add("wood", lathe([(-G - 0.75, 0.09), (-G - 0.6, 0.15), (-G - 0.05, 0.13), (-G, 0.09)], 8))
    if t >= 3:
        d.add("trim", lathe([(-G - 0.98, 0.004), (-G - 0.78, 0.14), (-G - 0.7, 0.1)], 6), wear=0.013)
    y = G
    r = 0.4 + 0.035 * t
    n = {1: 8, 2: 10, 3: 10, 4: 8, 5: 8}[t]
    # the great cup over the hand
    d.add("trim", lathe([(y - 0.18, r * 0.98), (y - 0.13, r), (y + 0.02, r * 0.72), (y + 0.16, 0.26)], n), wear=None if t < 3 else 0.015)
    L = 3.3 + 0.18 * t
    if t < 4:
        d.add("blade" if t > 1 else "wood", lathe([(y + 0.1, 0.26), (y + 0.16, 0.28), (y + L * 0.5, 0.17), (y + L * 0.9, 0.07), (y + L, 0.004)], 8 if t < 3 else 6), wear=wearing(t))
        if t >= 2:
            for u, rr in ((0.28, 0.24), (0.6, 0.15)):
                d.add("trim", lathe([(y + L * u - 0.05, rr), (y + L * u, rr * 1.2), (y + L * u + 0.05, rr)], 8))
        if t == 1:
            d.add("trim", lathe([(y + L * 0.86, 0.09), (y + L * 1.0, 0.004)], 8))
    else:
        # fluted: a screw of steel, a line of light in it
        rings = []
        for i in range(13):
            u = i / 12
            rr = 0.29 * (1 - u) ** 0.85 + 0.003
            rings.append([[(rr if k % 2 == 0 else rr * 0.6) * math.cos(math.pi * k / 4 + u * 3.2), y + 0.12 + (L - 0.12) * u, (rr if k % 2 == 0 else rr * 0.6) * math.sin(math.pi * k / 4 + u * 3.2)] for k in range(8)])
        d.add("blade", loft(rings), wear={"to": "edge", "w": 0.014, "angle": 60, "most": 60, "least": 0.1})
        for j in range(2 if t == 4 else 4):
            pts = []
            for i in range(11):
                u = i / 12
                rr = (0.29 * (1 - u) ** 0.85 + 0.003) * 0.64
                a = math.pi / 4 * (1 + 2 * j * (2 if t == 4 else 1)) + u * 3.2
                pts.append((rr * math.cos(a), y + 0.12 + (L - 0.12) * u, rr * math.sin(a)))
            d.add("glow", tube(pts, 0.022, 3))
        for a in range(0, 360, 90):
            d.add("trim", horn([(r * 0.8, y - 0.1, 0), (r * 1.25, y + 0.02, 0), (r * 1.2, y + 0.42, 0)], [0.2, 0.16, 0.004], [0.1, 0.08, 0.004]).rot("y", a + 45), wear=0.013)
    if t in (2, 3, 5):
        d.pivot("Tassel", (0, y + L * 0.66, 0.1), sway=(10, 0, 5), period=2.4)
        o = [(y + L * 0.7, 0.1), (y + L * 0.66, 0.62), (y + L * 0.61, 0.46), (y + L * 0.56, 0.62), (y + L * 0.54, 0.14)]
        d.add("cloth", plate(o, 0.01, 0.014, 0.01), pivot="Tassel")
    points(d, y + 0.3, y + L)
    return d


@family("javelin")
def javelin(t):
    d = base("javelin", t, "blade")
    r = 0.06
    y0, y1 = -1.4, 2.5  # (held behind its middle: more of it ahead of the fist than behind)
    d.add("wood", lathe([(y0, r * 0.5), (y0 + 0.4, r), (y1, r)], 6))
    d.add("grip", grip(1.0, r * 1.25, 5, 8, y0=-0.5, cross=t != 4))
    L = 0.6 + 0.07 * t
    d.add("trim", lathe([(y1 - 0.1, r * 1.1), (y1, r * 1.5), (y1 + 0.08, r * 1.1)], 6))
    blade(d, t, y1 + 0.04, L, 0.2 + 0.03 * t, "leaf", 0.05)
    if t >= 2:
        for a in (0, 120, 240):
            d.add("cloth" if t < 4 else "glow", plate([(y0 + 0.02, 0.03), (y0 - 0.1, 0.14), (y0 + 0.34, 0.16), (y0 + 0.5, 0.03)], 0.008, 0.012, 0.008).rot("y", a))
    if t >= 4:
        d.add("trim", lathe([(0.56, r * 1.2), (0.62, r * 1.8), (0.68, r * 1.2)], 6) + lathe([(-0.68, r * 1.2), (-0.62, r * 1.8), (-0.56, r * 1.2)], 6))
    points(d, y1, y1 + L)
    return d


# ── axes and hammers ──────────────────────────────────────────────────────────
def axe_head(d, t, y, k=1.0, double=False, back="spike"):
    """an axe's bit toward -Z at y (its middle), k its size"""
    a = {
        1: [(-0.13, -0.06), (-0.3, -0.46), (-0.12, -0.52), (0.14, -0.5), (0.3, -0.42), (0.12, -0.06)],
        2: [(-0.13, -0.06), (-0.2, -0.28), (-0.44, -0.5), (-0.2, -0.6), (0.14, -0.58), (0.34, -0.44), (0.14, -0.24), (0.12, -0.06)],
        3: [(-0.13, -0.06), (-0.16, -0.26), (-0.5, -0.42), (-0.4, -0.58), (-0.1, -0.68), (0.2, -0.64), (0.46, -0.44), (0.18, -0.26), (0.12, -0.06)],
        4: [(-0.13, -0.06), (-0.15, -0.24), (-0.34, -0.3), (-0.62, -0.38), (-0.44, -0.62), (-0.12, -0.74), (0.2, -0.7), (0.56, -0.42), (0.24, -0.3), (0.15, -0.22), (0.12, -0.06)],
        5: [(-0.13, -0.06), (-0.14, -0.22), (-0.32, -0.24), (-0.4, -0.36), (-0.78, -0.4), (-0.52, -0.66), (-0.2, -0.72), (-0.12, -0.88), (0.02, -0.76), (0.28, -0.78), (0.74, -0.4), (0.36, -0.34), (0.28, -0.24), (0.14, -0.2), (0.12, -0.06)],
    }[t]
    o = [(y + p * k, q * k) for p, q in a]
    th = 0.062 + 0.01 * k
    g = plate(o, 0.1 * k, th, 0.007)
    for s in ((1, -1) if double else (1,)):
        d.add("blade", g if s > 0 else g.scale(1, 1, -1), wear=wearing(t))
        if t >= 4:
            ln = [(th + 0.002, y - 0.34 * k, -0.45 * k * s), (th + 0.002, y - 0.1 * k, -0.57 * k * s), (th + 0.002, y + 0.12 * k, -0.56 * k * s), (th + 0.002, y + 0.34 * k, -0.42 * k * s)]
            d.add("glow", ribs([ln], 0.045 * k, 0.009))
    if not double and back:
        if t == 1:
            d.add("blade", box(0.17, 0.2 * k, 0.2 * k, 0.03).move(y=y, z=0.14 * k))
        else:
            d.add("blade", horn([(0, y, 0.05), (0, y + 0.03, 0.24 * k), (0, y - 0.06 * (t - 1), (0.38 + 0.05 * t) * k)], [0.24 * k, 0.16 * k, 0.004], [0.13, 0.09, 0.004]), wear=wearing(t))
    d.add("trim", box(0.2 + 0.02 * k, 0.3 * k, 0.24, 0.04).move(y=y), wear=None if t < 3 else 0.013)
    if t >= 3:
        d.add("glow", stone(y, 0, 0.1 * k, 0.07, 0.105 + 0.01 * k, 0.04))
    if t >= 2:
        d.add("trim", lathe([(y + 0.13 * k, 0.09), (y + 0.2 * k, 0.11), (y + (0.26 if t < 4 else 0.46 if t == 4 else 0.62) * k, 0.004)], 6), wear=None if t < 3 else 0.012)


def haft(d, t, y0, y1, r=0.085, G=0.52):
    """a one-handed handle: the grip, then bare haft to the head"""
    put_grip(d, t, -G, G, r)
    pommel(d, t, -G, r * 1.1)
    d.add("wood", lathe([(G - 0.02, r * 0.92), (y1, r * 0.85)], 8), tone=0.85 if t == 1 else 1.0)
    if t >= 4:
        for u in (0.4,):
            y = G + (y1 - G) * u
            d.add("cap", lathe([(y - 0.05, r), (y, r * 1.4), (y + 0.05, r)], 8))


@family("axe", "axes")
def axe(t):
    d = base("axe", t, "blade")
    top = 1.35 + 0.1 * t
    haft(d, t, 0, top)
    axe_head(d, t, top - 0.12, 0.95 + 0.05 * t, double=t in (2, 5))
    points(d, top - 0.5, top + 0.4, -0.6, -0.6)
    d.info["oneEdge"] = t not in (2, 5)
    return d


@family("throwingaxes")
def throwingaxes(t):
    d = base("throwingaxes", t, "blade")
    top = 1.0 + 0.04 * t
    haft(d, t, 0, top, 0.07)
    axe_head(d, t, top - 0.1, 0.62 + 0.04 * t)
    points(d, top - 0.3, top + 0.3, -0.4, -0.4)
    d.info["oneEdge"] = True
    return d


@family("greataxe")
def greataxe(t):
    d = base("greataxe", t, "maul")
    y0, y1 = -1.15, 2.1 + 0.1 * t
    shaft(d, t, y0, y1, 0.1, (-0.95, 0.5))
    axe_head(d, t, y1 - 0.25, 1.35 + 0.08 * t, double=True)
    points(d, y1 - 0.8, y1 + 0.5, -1.0, -1.0)
    d.point("OffGrip", (0, -0.6, 0))
    return d


def pick_beak(y, z0, L, w, drop):
    """a warhammer's beak: a long hooked talon of steel"""
    return horn([(0, y, z0), (0, y + w * 0.28, z0 + L * 0.35), (0, y + w * 0.05, z0 + L * 0.72), (0, y - drop, z0 + L)], [w, w * 0.82, w * 0.46, 0.004], [w * 0.8, w * 0.6, w * 0.36, 0.004])


@family("warpick")
def warpick(t):
    d = base("warpick", t, "blade")
    top = 1.45 + 0.1 * t
    haft(d, t, 0, top)
    y = top - 0.08
    d.add("blade", pick_beak(y, 0.06, 0.55 + 0.06 * t, 0.24, 0.12 + 0.03 * t).scale(1, 1, -1), wear=wearing(t))
    if t < 3:
        d.add("blade", box(0.2, 0.22, 0.24, 0.05).move(y=y, z=0.2), wear=wearing(t))
    else:
        h = loft([[[-0.09, -0.1, 0], [-0.09, 0.1, 0], [0.09, 0.1, 0], [0.09, -0.1, 0]], [[-0.09, -0.1, 0.16], [-0.09, 0.1, 0.16], [0.09, 0.1, 0.16], [0.09, -0.1, 0.16]], [[-0.14, -0.15, 0.22], [-0.14, 0.15, 0.22], [0.14, 0.15, 0.22], [0.14, -0.15, 0.22]], [[-0.12, -0.13, 0.36], [-0.12, 0.13, 0.36], [0.12, 0.13, 0.36], [0.12, -0.13, 0.36]]])
        d.add("blade", h.move(y=y), wear=wearing(t))
    d.add("trim", box(0.22, 0.3, 0.26, 0.05).move(y=y), wear=None if t < 3 else 0.013)
    d.add("trim", lathe([(y + 0.14, 0.08), (y + 0.2, 0.1), (y + 0.3 + 0.06 * t, 0.004)], 6))
    if t >= 3:
        d.add("glow", stone(y, 0, 0.1, 0.075, 0.115, 0.04))
    if t >= 4:
        d.add("glow", ribs([[(0.07, y + 0.03, -0.18), (0.05, y + 0.06, -0.36), (0.02, y - 0.0, -0.55)]], 0.04, 0.012))
    if t == 5:
        for s in (0.22, 0.4):
            d.add("trim", horn([(0, y + 0.04, -s), (0, y + 0.16, -s - 0.06), (0, y + 0.3, -s - 0.02)], [0.13, 0.08, 0.004], [0.08, 0.05, 0.004]))
    points(d, y - 0.1, y, -0.3, -0.7)
    d.info["oneEdge"] = True
    return d


def maul_head(d, t, y, hx, hy, hz, beak=False):
    """a great square head, square to the haft (along Z)"""
    def pr(secs, c=0.25):
        out = []
        for z, k in secs:
            x, h, q = hx * k, hy * k, c * min(hx, hy) * k
            out.append([[-x + q, h, z], [x - q, h, z], [x, h - q, z], [x, -h + q, z], [x - q, -h, z], [-x + q, -h, z], [-x, -h + q, z], [-x, h - q, z]])
        return loft(out).move(y=y)

    zb = hz if not beak else hz * 0.5
    if t == 1:
        d.add("wood" if not beak else "blade", pr([(-hz, 0.94), (-hz + 0.04, 1), (zb - 0.04, 1), (zb, 0.94)]), tone=0.85)
        for s in ((-1, 1) if not beak else (-1,)):
            d.add("trim", pr([(s * hz * 0.72 - 0.06, 1.05), (s * hz * 0.72 + 0.06, 1.05)]))
    else:
        d.add("blade", pr([(-hz * 0.62, 0.86), (hz * 0.62 if not beak else zb, 0.86)]), wear=wearing(t))
        for s in ((-1, 1) if not beak else (-1,)):
            f = {2: [(0.5, 0.9), (0.6, 1.05), (0.92, 1.05), (1.0, 0.94)], 3: [(0.48, 0.9), (0.6, 1.12), (0.9, 1.1), (1.02, 0.9)], 4: [(0.44, 0.9), (0.54, 1.18), (0.66, 1.18), (0.7, 1.05), (0.92, 1.12), (1.06, 0.86)], 5: [(0.4, 0.9), (0.52, 1.24), (0.64, 1.24), (0.7, 1.04), (0.8, 1.04), (0.9, 1.2), (1.12, 0.74)]}[t]
            d.add("blade", pr(sorted([(s * a * hz, b) for a, b in f])), wear=wearing(t))
        if t >= 3:
            for s in ((-1, 1) if not beak else (-1,)):
                d.add("trim", pr(sorted([(s * 0.36 * hz, 0.98), (s * 0.46 * hz, 0.98)])))
    if t >= 4:
        for s in (1, -1):
            br = [(y - hy * 0.95, s * hz * 0.12), (y - hy * 0.95, s * hz * 0.3), (y + hy * 0.95, s * hz * 0.3), (y + hy * 0.95, s * hz * 0.12)]
            d.add("trim", on_face(plate(br, 0.014, 0.05, 0.03, two=False), hx * 0.86), wear=None)
        for s in ((1, -1) if not beak else (1,)):
            d.add("glow", on_face(box(0.04, 0.045, hz * 0.34, 0.01).move(y=y, z=-s * hz * 0.72), hx * (1.1 if t == 4 else 1.14)))
    if t >= 3:
        o = [(y + 0.55 * hy * math.cos(math.radians(a)), 0.55 * hy * math.sin(math.radians(a))) for a in range(0, 360, 45)]
        i_ = [(y + 0.4 * hy * math.cos(math.radians(a)), 0.4 * hy * math.sin(math.radians(a))) for a in range(0, 360, 45)]
        d.add("trim", on_face(plate(o, 0.016, 0.07, 0.04, [i_], two=False), hx * 0.86), wear=0.012)
        d.add("glow", on_face(relief(i_, [(y, 0, 0.08)], [], rim=0.03, two=False), hx * 0.86))
    if beak:
        d.add("blade", pick_beak(y, zb * 0.7, 0.62 + 0.1 * t, hy * (1.5 if t > 1 else 1.3), 0.12 + 0.05 * t), wear=wearing(t))
        if t >= 4:
            L = 0.62 + 0.1 * t
            d.add("glow", ribs([[(hy * 0.5, y + 0.02, zb * 0.7 + 0.1), (hy * 0.42, y + hy * 0.36, zb * 0.7 + L * 0.35), (hy * 0.24, y + 0.03, zb * 0.7 + L * 0.7)]], 0.045, 0.012))
    # the top: a cap, a spike
    d.add("trim", lathe([(y - hy * 1.02, 0.11), (y - hy * 0.98, 0.15), (y + hy * 0.98, 0.15), (y + hy * 1.05, 0.11)] if t < 3 else [(y - hy * 1.25, 0.11), (y - hy * 1.02, 0.17), (y + hy * 0.96, 0.16), (y + hy * 1.1, 0.18), (y + hy * (1.25 if t < 5 else 1.9), 0.02 if t < 5 else 0.004)], 8), wear=None if t < 3 else 0.012)


@family("hammer")
def hammer(t):
    d = base("hammer", t, "maul")
    y0, y1 = -1.1, 1.65 + 0.08 * t
    shaft(d, t, y0, y1, 0.1, (-0.95, 0.5))
    maul_head(d, t, y1 - 0.02, 0.26 + 0.025 * t, 0.29 + 0.03 * t, 0.52 + 0.06 * t)
    points(d, y1 - 0.4, y1, -0.4, -0.6)
    d.point("StrikeFace", (0, y1, -0.6)).point("OffGrip", (0, -0.6, 0))
    return d


@family("warhammer")
def warhammer(t):
    d = base("warhammer", t, "maul")
    y0, y1 = -1.15, 2.05 + 0.09 * t
    shaft(d, t, y0, y1, 0.095, (-0.95, 0.5))
    maul_head(d, t, y1 - 0.1, 0.2 + 0.016 * t, 0.21 + 0.018 * t, 0.46 + 0.045 * t, beak=True)
    if t >= 3:
        d.add("trim", lathe([(y1 + 0.12, 0.1), (y1 + 0.2, 0.12), (y1 + 0.5 + 0.09 * t, 0.004)], 4, turn=0.0), wear=0.013)
    points(d, y1 - 0.3, y1 - 0.1, -0.3, -0.6)
    d.point("StrikeFace", (0, y1 - 0.1, -0.6)).point("OffGrip", (0, -0.6, 0))
    return d


@family("mace")
def mace(t):
    d = base("mace", t, "rod")
    top = 1.3 + 0.09 * t
    haft(d, t, 0, top)
    y = top + 0.12
    r = 0.24 + 0.022 * t
    if t == 1:
        d.add("blade", ico(r, 1).move(y=y))
        d.add("trim", lathe([(y - r * 1.1, 0.1), (y - r * 0.8, 0.15)], 8))
    elif t == 2:
        d.add("blade", ico(r * 0.95, 1).move(y=y), wear={"to": "edge", "w": 0.012, "angle": 20, "least": 0.1, "most": 40})
        sp = lathe([(r * 0.8, 0.07), (r * 1.55, 0.004)], 5)
        for a, b in ((90, 0), (90, 90), (90, 180), (90, 270), (90, 45), (90, 135), (90, 225), (90, 315)):
            d.add("trim", sp.rot("x", 90 if b % 90 == 0 else 52).rot("y", b).move(y=y))
        d.add("trim", sp.move(y=y))
    else:
        # flanges round a core
        n = {3: 6, 4: 6, 5: 8}[t]
        d.add("dark" if t == 3 else "glow", lathe([(y - r * 1.2, 0.08), (y - r * 0.6, r * 0.5), (y + r * 0.7, r * 0.5), (y + r * 1.2, 0.06)], n))
        k = r * (1.25 if t == 3 else 1.35 if t == 4 else 1.4)
        o = {3: [(y - r * 1.25, 0.05), (y - r * 0.6, k), (y + r * 0.5, k * 1.05), (y + r * 1.3, 0.05)],
             4: [(y - r * 1.4, 0.05), (y - r * 0.8, k * 0.6), (y - r * 0.5, k), (y + r * 0.1, k * 0.86), (y + r * 0.6, k * 1.15), (y + r * 0.9, k * 0.5), (y + r * 1.5, 0.05)],
             5: [(y - r * 1.5, 0.05), (y - r * 1.0, k * 0.55), (y - r * 1.1, k * 1.0), (y - r * 0.4, k * 0.82), (y + r * 0.1, k * 1.2), (y + r * 0.4, k * 0.8), (y + r * 1.2, k * 1.02), (y + r * 1.0, k * 0.45), (y + r * 1.8, 0.05)]}[t]
        f = plate(o, 0.03, 0.035, 0.01)
        for a in range(n):
            d.add("blade", f.rot("y", 360 * a / n + 90), wear={"to": "edge", "w": 0.013, "angle": 24, "least": 0.12, "most": 10})
        d.add("trim", lathe([(y + r * 1.0, 0.07), (y + r * 1.15, 0.12), (y + r * (1.7 if t < 5 else 2.3), 0.004)], 6) + lathe([(y - r * 1.7, 0.09), (y - r * 1.4, 0.15), (y - r * 1.15, 0.1)], 8), wear=0.012)
    points(d, y - r, y + r, -r, -r)
    d.point("StrikeFace", (0, y, -r))
    return d


@family("warclub")
def warclub(t):
    d = base("warclub", t, "rod")
    G = 0.52
    put_grip(d, t, -G, G, 0.095)
    pommel(d, t, -G, 0.11)
    L = 1.9 + 0.12 * t
    r = 0.24 + 0.025 * t
    y = G
    n = 8 if t < 3 else 6
    d.add("wood", lathe([(y - 0.04, 0.09), (y + L * 0.3, r * 0.6), (y + L * 0.62, r * 0.95), (y + L * 0.9, r), (y + L, r * 0.7)], n), wear=None if t < 3 else {"to": "edge", "w": 0.013, "angle": 24, "most": 20}, tone=0.9)
    if t >= 2:
        for u in (0.5, 0.86):
            rr = r * (0.84 if u < 0.6 else 1.02)
            d.add("trim", lathe([(y + L * u - 0.06, rr * 1.06), (y + L * u + 0.06, rr * 1.1)], n), wear=None if t < 3 else 0.012)
    sp = lathe([(0, 0.075), (0.05, 0.08), (0.18 + 0.05 * t, 0.004)], 4 if t < 4 else 5)
    if t >= 2:
        for i in range(3 if t < 4 else 4):
            for a in range(n if t > 2 else 4):
                if (a + i) % 2 == 0 or t == 2:
                    u = 0.58 + 0.11 * i
                    rr = r * (0.86 + 0.14 * min(1, (u - 0.55) * 4)) * 0.88
                    ang = 360 * (a + 0.5) / n if t > 2 else 90 * a + 45 * i
                    d.add("blade", sp.rot("z", -90).move(x=rr).rot("y", ang).move(y=y + L * u))
    if t >= 4:
        for a in (90, 270):
            d.add("glow", ribs([[(r * 0.6, y + L * 0.32, 0.0), (r * 0.72, y + L * 0.44, 0.05), (r * 0.66, y + L * 0.47, -0.06), (r * 0.84, y + L * 0.6, 0.0)]], 0.045, 0.012, two=False).rot("y", a + 90))
    if t == 5:
        for a in range(0, 360, 90):
            d.add("trim", horn([(r * 0.7, y + L * 0.92, 0), (r * 1.3, y + L * 0.98, 0), (r * 1.2, y + L * 1.2, 0)], [0.2, 0.14, 0.004], [0.12, 0.09, 0.004]).rot("y", a), wear=0.012)
        d.add("glow", gem(0.2, 0.34, 0.2, 6).move(y=y + L * 1.05))
    points(d, y + L * 0.5, y + L, -r, -r)
    d.point("StrikeFace", (0, y + L * 0.8, -r))
    return d


@family("flail")
def flail(t):
    d = base("flail", t, "rod")
    G = 0.52
    put_grip(d, t, -G, G, 0.085)
    pommel(d, t, -G, 0.1)
    y = G + 0.42
    d.add("wood", lathe([(G - 0.03, 0.08), (y, 0.075)], 8), tone=0.85 if t == 1 else 1.0)
    d.add("trim", lathe([(y - 0.06, 0.09), (y, 0.12), (y + 0.09, 0.12), (y + 0.14, 0.05)], 8), wear=None if t < 3 else 0.012)
    # (the ball hangs from the end: a pivot that sways; it hangs along the edge, which is down in the hand)
    heads = 1 if t < 4 else 2 if t == 4 else 3
    r = 0.22 + 0.018 * t if heads == 1 else 0.19
    for h in range(heads):
        nm = "Ball%d" % h if h else "Ball"
        d.pivot(nm, (0, y + 0.08, 0), sway=(9 + 3 * h, 0, 7), period=2.2 + 0.4 * h, level=(0, 0.3, -0.95))
        dx = 0 if heads == 1 else (h - (heads - 1) / 2) * 0.34
        L = 0.62 + 0.13 * h
        e = (dx, y + 0.3, -L)
        d.add("trim", chain([(0, y + 0.08, -0.03), (dx * 0.6, y + 0.24, -L * 0.55), e], 0.15, 0.022, 3, 6), pivot=nm)
        c = (dx, y + 0.36, -L - r * 0.9)
        d.add("blade", ico(r, 1).move(*c), pivot=nm, wear=None if t == 1 else {"to": "edge", "w": 0.012, "angle": 20, "least": 0.1, "most": 26})
        if t >= 2:
            sp = lathe([(r * 0.82, 0.055 + 0.005 * t), (r * (1.4 + 0.07 * t), 0.004)], 4)
            for v in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, 1, 0), (0.6, -0.6, 0.6), (-0.6, -0.6, 0.6), (0.6, -0.6, -0.6), (-0.6, -0.6, -0.6)):
                v = np.array(v, float) / np.linalg.norm(v)
                g = horn([tuple(np.array(c) + v * r * 0.8), tuple(np.array(c) + v * r * 1.1 + np.array([1e-3, 0, 0])), tuple(np.array(c) + v * r * (1.4 + 0.07 * t))], [0.11, 0.08, 0.004], [0.11, 0.08, 0.004])
                d.add("trim" if t < 4 else "glow", g, pivot=nm)
    points(d, y, y + 0.3, 0, -0.9)
    d.point("StrikeFace", (0, y + 0.36, -0.9))
    return d


# ── shields ───────────────────────────────────────────────────────────────────
def arming(d, t, kind="sword"):
    """what the right hand holds beside a shield"""
    if kind == "baton":
        put_grip(d, t, -0.52, 0.52, 0.085)
        pommel(d, t, -0.52, 0.1)
        d.add("blade", lathe([(0.5, 0.08), (0.6, 0.1), (1.5, 0.09), (1.62, 0.11), (1.72, 0.06)], 8), wear=wearing(t))
        points(d, 0.7, 1.7)
    elif kind == "sword":
        y = hilt(d, t, 0.5 + 0.05 * t, r=0.082)
        L = 1.75 + 0.12 * t
        blade(d, t, y, L, 0.25 + 0.02 * t)
        points(d, y + 0.2, y + L)
    elif kind == "axe":
        haft(d, t, 0, 1.5 + 0.05 * t)
        axe_head(d, t, 1.4 + 0.05 * t, 0.85 + 0.04 * t)
        points(d, 1.1, 1.8, -0.6, -0.6)
    elif kind == "spear":
        r = 0.075
        shaft(d, t, -1.6, 2.4 + 0.1 * t, r)
        top = 2.4 + 0.1 * t
        collar(d, t, top, 0.09)
        L = 0.66 + 0.08 * t
        blade(d, t, top + 0.08, L, 0.26 + 0.03 * t, "leaf")
        points(d, top + 0.1, top + 0.08 + L)


def shield_back(d, t, w):
    """the bar the arm holds, behind a shield"""
    for z in (-0.3, 0.3):
        d.add("cap", box(0.2, 0.18, 0.12, 0.03).move(x=-0.1, z=z), "L")
    d.add("grip", lathe([(-0.34, 0.06), (0.34, 0.06)], 8).rot("x", 90).move(x=-0.17), "L")


def face_plate(d, t, o, b=0.05, x=0.09, rim=0.05, group="blade", wood=False):
    d.add("wood" if wood else group, plate(o, b, x, rim, two=False, cap=True), "L", wear=wearing(t))


def rim_of(o, w, x0, x1):
    """a raised rim just inside an outline"""
    return plate(o, w * 0.25, x1, x1 * 0.8, [inset(o, w)], two=False, hole_bevel=w * 0.25).move(x=x0)


def bow(d, k):
    for (lb, g_, pv), g in d.groups.items():
        if lb == "L":
            for p in g.v:
                p[0] -= k * p[2] ** 2


def crest(d, t, y, k, x):
    """what is on a shield's face: a boss, a star, a winged stone"""
    if t <= 2:
        d.add("trim", lathe([(0, 0.24 * k), (0.06, 0.22 * k), (0.15, 0.1 * k)] if t == 2 else [(0, 0.2 * k), (0.12, 0.12 * k)], 8).rot("z", -90).move(x=x, y=y), "L", wear=None if t == 1 else 0.012)
    elif t == 3:
        d.add("trim", star(4, 0.09 * k, 0.28 * k, 0.09, up=0.42 * k).move(x=x, y=y), "L", wear=0.012)
        d.add("glow", gem(0.12, 0.2 * k, 0.16 * k, 4).move(x=x + 0.06, y=y), "L")
    else:
        wg = [(y - 0.3 * k, 0.03), (y - 0.1 * k, 0.16 * k), (y + 0.02 * k, 0.44 * k), (y + 0.34 * k, 0.6 * k), (y + 0.2 * k, 0.36 * k), (y + 0.44 * k, 0.34 * k), (y + 0.26 * k, 0.18 * k), (y + 0.42 * k, 0.1 * k), (y + 0.2 * k, 0.03)]
        g = plate(wg, 0.02, 0.07, 0.03, two=False)
        d.add("trim", (g + g.scale(1, 1, -1)).move(x=x), "L", wear=0.012)
        d.add("glow", gem(0.14, 0.5 * k, 0.2 * k, 4, low=0.55).move(x=x + 0.07, y=y + 0.02), "L", wear={"w": 0.012, "tone": 1.0, "angle": 12})
        if t == 5:
            for s in (1, -1):
                d.add("glow", ribs([[(x + 0.004, y - 0.5 * k, s * 0.12 * k), (x + 0.004, y - 0.3 * k, s * 0.3 * k), (x + 0.004, y - 0.1 * k, s * 0.5 * k)], [(x + 0.004, y - 0.72 * k, s * 0.06 * k), (x + 0.004, y - 0.56 * k, s * 0.3 * k), (x + 0.004, y - 0.3 * k, s * 0.52 * k)]], 0.035, 0.012, two=False), "L")


def heater(k, t):
    """a shield's outline (y up, z across), more broken up tier by tier"""
    h = {1: [(0.9, 0.72), (-0.1, 0.72), (-0.6, 0.5), (-1.0, 0.0)],
         2: [(0.92, 0.0), (0.98, 0.7), (0.1, 0.76), (-0.55, 0.54), (-1.05, 0.0)],
         3: [(1.02, 0.0), (0.92, 0.4), (1.06, 0.82), (0.5, 0.78), (0.0, 0.76), (-0.56, 0.54), (-1.12, 0.0)],
         4: [(1.2, 0.0), (0.96, 0.24), (0.94, 0.5), (1.16, 0.92), (0.7, 0.8), (0.4, 0.86), (0.0, 0.78), (-0.3, 0.8), (-0.62, 0.52), (-1.22, 0.0)],
         5: [(1.4, 0.0), (1.02, 0.2), (1.0, 0.46), (1.4, 0.98), (0.86, 0.86), (0.6, 0.8), (0.5, 1.0), (0.2, 0.82), (-0.1, 0.8), (-0.24, 0.96), (-0.5, 0.68), (-0.8, 0.44), (-1.4, 0.0)]}[t]
    r = [(y * k, z * k) for y, z in h]
    left = [(y, -z) for y, z in reversed(r) if z > 1e-6]
    return r + left


@family("shield")
def shield(t):
    d = base("shield", t, "shieldblade")
    arming(d, t, "sword")
    o = heater(1.18, t)
    face_plate(d, t, o, wood=t == 1)
    if t == 1:
        for z in (-0.42, 0, 0.42):
            d.add("wood", ribs([[(0.092, -0.7, z), (0.092, 0.95, z)]], 0.03, 0.004, two=False), "L", tone=0.4)
        d.add("trim", box(0.05, 0.12, 1.66, 0.02).move(x=0.1, y=0.55), "L")
    else:
        d.add("trim", rim_of(o, 0.13 + 0.01 * t, 0.06, 0.09), "L", wear=0.014)
    crest(d, t, 0.12, 1.0, 0.09)
    shield_back(d, t, 1)
    bow(d, 0.12)
    d.point("ShieldFace", (0.3, 0, 0), "L")
    return d


@family("towershield")
def towershield(t):
    d = base("towershield", t, "shieldhammer")
    arming(d, t, "baton")
    k = 1.0
    h = {1: [(1.5, 0.0), (1.5, 0.9), (-1.5, 0.9), (-1.5, 0.0)], 2: [(1.6, 0.0), (1.5, 0.92), (-1.4, 0.92), (-1.6, 0.0)], 3: [(1.75, 0.0), (1.5, 0.6), (1.62, 0.98), (0.3, 0.9), (-1.3, 0.92), (-1.7, 0.0)],
         4: [(1.95, 0.0), (1.6, 0.34), (1.5, 0.6), (1.84, 1.06), (1.1, 0.92), (0.2, 0.9), (-0.9, 0.96), (-1.3, 0.76), (-1.85, 0.0)],
         5: [(2.15, 0.0), (1.7, 0.3), (1.6, 0.56), (2.1, 1.12), (1.3, 0.96), (0.9, 0.9), (0.7, 1.12), (0.3, 0.92), (-0.4, 0.9), (-0.7, 1.1), (-1.0, 0.86), (-1.45, 0.62), (-2.0, 0.0)]}[t]
    o = h + [(y, -z) for y, z in reversed(h) if z > 1e-6]
    face_plate(d, t, o, 0.06, 0.11, 0.07)
    if t == 1:
        for y in (-0.9, 0.0, 0.9):
            d.add("trim", box(0.05, 0.14, 1.8, 0.02).move(x=0.12, y=y), "L")
    else:
        d.add("trim", rim_of(o, 0.16 + 0.012 * t, 0.07, 0.11), "L", wear=0.016)
        d.add("trim", box(0.07, 2.2 + 0.1 * t, 0.12, 0.02).move(x=0.12), "L", wear=None if t < 3 else 0.012)
        d.add("trim", box(0.07, 0.12, 1.5, 0.02).move(x=0.12, y=0.5), "L", wear=None if t < 3 else 0.012)
    crest(d, t, 0.5, 1.15, 0.14)
    shield_back(d, t, 1)
    bow(d, 0.16)
    d.point("ShieldFace", (0.3, 0, 0), "L")
    return d


@family("buckler")
def buckler(t):
    d = base("buckler", t, "shieldblade")
    arming(d, t, "sword")
    n = {1: 10, 2: 10, 3: 8, 4: 8, 5: 8}[t]
    r = 0.66 + 0.04 * t
    o = []
    for i in range(n * (1 if t < 3 else 2)):
        m = n * (1 if t < 3 else 2)
        a = 2 * math.pi * i / m
        rr = r if t < 3 or i % 2 == 0 else r * {3: 0.93, 4: 0.86, 5: 0.76}[t]
        if t == 5 and i % 4 == 0:
            rr = r * 1.24
        o.append((rr * math.cos(a), rr * math.sin(a)))
    face_plate(d, t, o, 0.05, 0.08, 0.04)
    d.add("trim", rim_of(o, 0.1, 0.05, 0.08), "L", wear=None if t == 1 else 0.013)
    crest(d, t, 0, 0.72, 0.08)
    if t in (2, 3):
        for i in range(6):
            a = math.pi * 2 * i / 6 + 0.5
            d.add("trim", ico(0.05, 0).move(0.1, r * 0.66 * math.cos(a), r * 0.66 * math.sin(a)), "L")
    shield_back(d, t, 1)
    bow(d, 0.1)
    d.point("ShieldFace", (0.3, 0, 0), "L")
    return d


@family("roundshield")
def roundshield(t):
    d = base("roundshield", t, "shieldblade")
    arming(d, t, "axe")
    r = 1.02 + 0.045 * t
    n = 14 if t < 4 else 16
    o = []
    for i in range(n):
        a = 2 * math.pi * i / n
        rr = r * (1 if t < 4 or i % 4 else 1.16 if t == 4 else 1.3)
        o.append((rr * math.cos(a), rr * math.sin(a)))
    face_plate(d, t, o, 0.05, 0.09, 0.05, wood=t <= 3)
    if t <= 3:
        for z in (-0.6, -0.3, 0, 0.3, 0.6):
            h = math.sqrt(max(0.01, (r * 0.92) ** 2 - z * z))
            d.add("wood", ribs([[(0.092, -h, z), (0.092, h, z)]], 0.025, 0.004, two=False), "L", tone=0.4)
    d.add("trim", rim_of(o, 0.12 + 0.01 * t, 0.05, 0.1), "L", wear=None if t == 1 else 0.014)
    if t >= 2:
        for a in ((0, 90) if t < 4 else (45, 135)):
            d.add("trim", box(0.05, r * 1.8, 0.13, 0.02).rot("x", a).move(x=0.1), "L", wear=None if t < 3 else 0.012)
    crest(d, t, 0, 1.0, 0.11)
    if t >= 3:
        for i in range(8):
            a = math.pi * 2 * (i + 0.5) / 8
            d.add("trim", ico(0.055, 0).move(0.17, r * 0.93 * math.cos(a), r * 0.93 * math.sin(a)), "L")
    shield_back(d, t, 1)
    bow(d, 0.09)
    d.point("ShieldFace", (0.3, 0, 0), "L")
    d.info["oneEdge"] = True
    return d


@family("shieldspear")
def shieldspear(t):
    d = base("shieldspear", t, "shieldpole")
    arming(d, t, "spear")
    r = 1.05 + 0.03 * t
    n = 14
    o = []
    for i in range(n):
        a = 2 * math.pi * i / n
        y, z = r * math.cos(a), r * math.sin(a)
        if t >= 3 and abs(z) > r * 0.9:
            z *= 0.76 if t < 5 else 0.66
        if t >= 4 and i == 0:
            y *= 1.2
        if t >= 4 and i == n // 2:
            y *= 1.24
        o.append((y, z))
    face_plate(d, t, o, 0.06, 0.1, 0.05, "blade" if t > 1 else "wood")
    d.add("trim", rim_of(o, 0.13, 0.06, 0.1), "L", wear=None if t == 1 else 0.014)
    if t >= 2:
        ch = [(-0.55, 0.0), (0.05, 0.52), (0.28, 0.52), (-0.28, 0.0), (0.28, -0.52), (0.05, -0.52)]
        d.add("trim", plate(ch, 0.02, 0.04, 0.02, two=False).move(x=0.1), "L", wear=None if t < 3 else 0.012)
    crest(d, max(t, 1), 0.3, 0.8, 0.11)
    shield_back(d, t, 1)
    bow(d, 0.14)
    d.point("ShieldFace", (0.3, 0, 0), "L")
    return d


@family("spikeshield")
def spikeshield(t):
    """a plate strapped along each... the left forearm, its spike past the fist; a spiked fist on the right"""
    d = base("spikeshield", t, "shieldfist")
    k = 0.95 + 0.05 * t
    h = {1: [(0.7, 0.0), (0.66, 0.42), (-0.5, 0.42), (-0.9, 0.0)], 2: [(0.8, 0.0), (0.7, 0.46), (0.0, 0.5), (-0.6, 0.38), (-1.0, 0.0)], 3: [(0.95, 0.0), (0.7, 0.3), (0.86, 0.56), (0.0, 0.52), (-0.55, 0.42), (-1.05, 0.0)],
         4: [(1.1, 0.0), (0.76, 0.26), (1.0, 0.62), (0.4, 0.5), (0.2, 0.7), (-0.1, 0.5), (-0.6, 0.42), (-1.1, 0.0)], 5: [(1.3, 0.0), (0.8, 0.24), (1.2, 0.7), (0.5, 0.5), (0.4, 0.84), (0.0, 0.52), (-0.1, 0.8), (-0.4, 0.5), (-0.7, 0.36), (-1.2, 0.0)]}[t]
    o = [(y * k, z * k) for y, z in h] + [(y * k, -z * k) for y, z in reversed(h) if z > 1e-6]
    face_plate(d, t, o, 0.05, 0.1, 0.05)
    if t >= 2:
        d.add("trim", rim_of(o, 0.1, 0.06, 0.09), "L", wear=0.013)
    sp = lathe([(0.0, 0.13), (0.06, 0.13), (0.36 + 0.08 * t, 0.004)], 4 if t < 4 else 5).rot("z", -90).move(x=0.08)
    d.add("trim", sp, "L", wear=None if t < 3 else 0.012)
    if t >= 3:
        for y in (0.5, -0.5):
            d.add("trim", sp.scale(0.7).move(x=0.03, y=y * k), "L")
    # the blade past the knuckles
    L = 0.5 + 0.12 * t
    b = relief(sym([(-0.6, 0.12), (-0.95 - L * 0.3, 0.14 if t < 4 else 0.19), (-0.95 - L, 0.0)][::-1])[::-1], [(-0.7, 0, 0.06), (-0.95 - L * 0.4, 0, 0.055)], [(0, 1)], rim=0.01)
    d.add("blade", b.move(x=0.02), "L", wear=wearing(t))
    if t >= 4:
        d.add("glow", stone(0.0, 0, 0.0001 + 0.26, 0.1, 0.1, 0.05), "L")
        d.add("glow", ribs([[(0.075, -0.75, 0), (0.07, -0.95 - L * 0.6, 0)]], 0.04, 0.01), "L")
    shield_back(d, t, 1)
    # the right hand: a spiked knuckle guard
    fist_shell(d, t, "R", 0.0)
    for z in (-0.3, 0.0, 0.3):
        d.add("trim", lathe([(0, 0.09), (0.2 + 0.05 * t, 0.004)], 4).rot("x", 180).move(0.1, -0.24, z), "R")
    d.point("ShieldFace", (0.5, 0, 0), "L").point("KnuckleR", (0.1, -0.4, 0), "R")
    points(d, -0.25, -0.25, -0.45, 0.45)
    return d


# ── fists ─────────────────────────────────────────────────────────────────────
def shell(y0, y1, w0, w1, ch=0.16):
    r = lambda y, w: [[-w + ch, y, -w], [-w, y, -w + ch], [-w, y, w - ch], [-w + ch, y, w], [w - ch, y, w], [w, y, w - ch], [w, y, -w + ch], [w - ch, y, -w]]
    return loft([r(y0, w0), r(y1, w1)])


def fist_shell(d, t, limb, big=0.0):
    """a gauntlet round an arm's end (0; the arm goes up +Y): sleeve, back plate, closed knuckles"""
    w = 0.565 + 0.012 * t + big
    d.add("grip", shell(-0.12, 0.6, w - 0.02, w - 0.02), limb)
    d.add("blade", shell(0.18, 0.66, w, w + 0.02 * t), limb, wear=wearing(t))
    d.add("trim", shell(0.62, 0.74, w + 0.02 * t + 0.02, w + 0.02 * t + 0.03), limb, wear=None if t < 3 else 0.013)
    d.add("blade", shell(-0.08, 0.14, w + 0.02, w + 0.01), limb, wear=wearing(t))
    n = 4
    for i in range(n):
        z = (i - 1.5) * (w * 2 - 0.12) / n
        q = (w * 2 - 0.2) / n / 2
        g = loft([[[0.02, 0.0, z - q], [0.02, 0.0, z + q], [w + 0.03, 0.0, z + q], [w + 0.03, 0.0, z - q]], [[0.0, -0.2, z - q], [0.0, -0.2, z + q], [w + 0.05, -0.16, z + q], [w + 0.05, -0.16, z - q]], [[0.04, -0.32, z - q * 0.8], [0.04, -0.32, z + q * 0.8], [w * 0.7, -0.32, z + q * 0.8], [w * 0.7, -0.32, z - q * 0.8]]])
        d.add("blade", outward(g), limb, wear=None if t < 2 else {"to": "edge", "w": 0.012, "least": 0.1})
        d.add("grip", box(w * 0.86, 0.24, q * 1.9, 0.04).move(-w * 0.42, -0.14, z), limb)


def both_hands(d):
    """the right hand's pieces, mirrored, on the left"""
    for (lb, g_, pv), g in list(d.groups.items()):
        if lb == "R":
            if pv and pv + "L" not in d.pivots:
                q = dict(d.pivots[pv])
                q["limb"], q["at"] = "L", (-q["at"][0], q["at"][1], q["at"][2])
                d.pivots[pv + "L"] = q
            d.groups[("L", g_, pv + "L" if pv else pv)] = g.scale(-1, 1, 1)
    for k, (lb, p) in list(d.points.items()):
        if k == "KnuckleR":
            d.point("KnuckleL", (-p[0], p[1], p[2]), "L")


@family("gauntlets")
def gauntlets(t):
    d = base("gauntlets", t, "worn")
    fist_shell(d, t, "R", 0.0 if t < 4 else 0.03)
    w = 0.565 + 0.012 * t + (0.03 if t >= 4 else 0)
    if t in (2, 3):
        for i in range(4):
            d.add("trim", ico(0.07 + 0.01 * t, 0).move(w + 0.05, -0.08, (i - 1.5) * (w * 2 - 0.12) / 4))
    if t >= 3:
        o = [(0.62, 0.0), (0.5, 0.26), (0.2, 0.3), (0.02, 0.0)]
        d.add("trim", on_face(plate(o + [(y, -z) for y, z in reversed(o) if z > 0], 0.025, 0.07, 0.04, two=False), w + 0.02, two=False), wear=0.012)
        d.add("glow", on_face(relief([(0.52, 0), (0.33, -0.14), (0.12, 0), (0.33, 0.14)], [(0.33, 0, 0.05)], [], rim=0.0, two=False), w + 0.09, two=False))
    if t >= 4:
        for i in range(4):
            z = (i - 1.5) * (w * 2 - 0.12) / 4
            d.add("glow", box(0.03, 0.05, 0.13, 0.008).move(w + 0.045, -0.09, z))
            d.add("trim", horn([(w * 0.7, 0.02, z), (w + 0.12, -0.02, z), (w + 0.2 + 0.04 * t, -0.16 - 0.03 * t, z)], [0.15, 0.11, 0.004], [0.14, 0.1, 0.004]))
    if t == 5:
        for a in (45, 135, 225, 315):
            d.add("trim", horn([(w * 1.2, 0.62, 0), (w * 1.36, 0.8, 0), (w * 1.24, 1.1, 0)], [0.2, 0.17, 0.004], [0.16, 0.13, 0.004]).rot("y", a), wear=0.012)
    d.point("KnuckleR", (w * 0.6, -0.34, 0)).point("Tip", (w * 0.6, -0.34, 0)).point("EdgeTip", (w * 0.6, -0.3, 0.4)).point("EdgeBase", (w * 0.6, -0.3, -0.4))
    both_hands(d)
    return d


@family("runegauntlet")
def runegauntlet(t):
    d = base("runegauntlet", t, "worn")
    fist_shell(d, t, "R", 0.0 if t < 4 else 0.03)
    w = 0.565 + 0.012 * t + (0.03 if t >= 4 else 0)
    # runes down the sleeve, brighter and more of them each tier; a stone set in the back of the hand
    for s in range(1 if t < 3 else 4):
        for i in range(3):
            y = 0.54 - i * 0.13
            mk = [[(0, y + 0.04, -0.05), (0, y - 0.03, 0.0), (0, y + 0.04, 0.05)], [(0, y - 0.03, 0.0), (0, y - 0.05, 0.0)]] if i % 2 == 0 else [[(0, y + 0.04, 0.0), (0, y - 0.04, 0.05), (0, y - 0.04, -0.05), (0, y + 0.04, 0.0)]]
            d.add("glow", ribs(mk, 0.022, 0.012, two=False).move(x=w + 0.012 * t).rot("y", 90 * s))
    d.add("trim", lathe([(0, 0.2), (0.05, 0.19), (0.07, 0.12)], 8 if t < 4 else 6).rot("z", -90).move(w + 0.02, 0.04, 0), wear=None if t < 3 else 0.012)
    d.add("glow", gem(0.17 + 0.02 * t, 0.2, 0.17 + 0.02 * t, 6).rot("z", 90).move(w + 0.1, 0.04, 0))
    if t >= 4:
        d.pivot("RingPivot", (0, 0.3, 0), spin=(0, 40, 0), bob=0.03, period=3.0)
        d.add("trim", hoop(w * 1.55, 0.09, 0.03, 20, 0, 150, taper=True).move(y=0.3) + hoop(w * 1.55, 0.09, 0.03, 20, 180, 330, taper=True).move(y=0.3), pivot="RingPivot")
        d.add("glow", round__(gem(0.07, 0.2, 0.07).move(w * 1.55, 0.3, 0), 2, 165), pivot="RingPivot")
    d.point("KnuckleR", (w * 0.6, -0.34, 0)).point("Core", (w + 0.15, 0.04, 0)).point("Tip", (w * 0.6, -0.34, 0))
    both_hands(d)
    return d


def round__(g, n, start=0.0):
    out = Geo()
    for k in range(n):
        out = out + g.rot("y", start + 360 * k / n)
    return out


@family("claws")
def claws(t):
    d = base("claws", t, "worn")
    w = 0.565 + 0.012 * t
    d.add("grip", shell(-0.1, 0.6, w - 0.02, w - 0.02))
    d.add("blade" if t > 1 else "trim", shell(0.1, 0.36, w + 0.01, w + 0.015), wear=wearing(t))
    d.add("trim", shell(-0.06, 0.06, w + 0.02, w + 0.02) + shell(0.44, 0.54, w + 0.01, w + 0.01), wear=None if t < 3 else 0.013)
    n = 3 if t < 5 else 4
    L = 0.75 + 0.1 * t
    for i in range(n):
        z = (i - (n - 1) / 2) * (0.32 if n == 3 else 0.27)
        d.add("trim", box(0.2, 0.36, 0.16, 0.03).move(w + 0.04, 0.0, z))
        p = [(w + 0.06, 0.02, z), (w + 0.14, -L * 0.4, z), (w + 0.1, -L * 0.75, z), (w - 0.08 * t * 0.6, -L, z)]
        d.add("blade", horn(p, [0.14, 0.15, 0.1, 0.004], [0.1, 0.09, 0.06, 0.004]), wear=wearing(t))
        if t >= 4:
            d.add("glow", tube([(q[0] + 0.05, q[1], q[2]) for q in p[:3]], 0.018, 3))
    if t >= 3:
        d.add("glow", stone(0.23, 0, 0.12, 0.12, w + 0.02, 0.06))
    if t == 5:
        for a in (45, 135, 225, 315):
            d.add("trim", horn([(w * 1.15, 0.45, 0), (w * 1.3, 0.62, 0), (w * 1.2, 0.95, 0)], [0.18, 0.14, 0.004], [0.14, 0.1, 0.004]).rot("y", a), wear=0.012)
    d.point("KnuckleR", (w + 0.1, -L * 0.6, 0)).point("Tip", (w, -L, 0)).point("EdgeTip", (w, -L, 0.3)).point("EdgeBase", (w, -L, -0.3))
    both_hands(d)
    return d


@family("katar")
def katar(t):
    d = base("katar", t, "worn")
    w = 0.56
    # two bars up the arm's sides, a bridge under the fist, the blade straight down past it
    for z in (-1, 1):
        d.add("trim", plate([(0.62, -0.1), (0.62, 0.1), (-0.12, 0.13), (-0.12, -0.13)], 0.02, 0.05, 0.03).rot("y", 90).move(z=z * (w + 0.04)), wear=None if t < 3 else 0.012)
    d.add("trim", box(0.2, 0.12, w * 2 + 0.2, 0.03).move(y=-0.1), wear=None if t < 3 else 0.012)
    d.add("grip", shell(0.3, 0.46, w, w) + shell(0.0, 0.12, w, w))
    L = 0.95 + 0.12 * t
    hw = 0.3 + 0.03 * t
    D = Design("_", "x")
    D.t = t
    for g in d.colours:
        D.colours[g], D.mats[g], D.refl[g] = d.colours[g], d.mats[g], d.refl[g]
    blade(D, t, 0.0, L, hw * 2, "sword", 0.07)
    for (lb, g_, pv), g in D.groups.items():
        d.add(g_, g.rot("x", 180).move(y=-0.14))
    if t >= 4:
        for s in (1, -1):
            d.add("trim", horn([(0, -0.1, s * 0.5), (0, -0.2, s * 0.72), (0, -0.55 - 0.03 * t, s * 0.7)], [0.2, 0.15, 0.004], [0.1, 0.08, 0.004]), wear=0.012)
        d.add("glow", stone(-0.1, 0, 0.1, 0.12, 0.1, 0.06))
    d.point("KnuckleR", (0, -0.5, 0)).point("Tip", (0, -0.14 - L, 0)).point("EdgeTip", (0, -0.14 - L, 0)).point("EdgeBase", (0, -0.3, 0))
    both_hands(d)
    return d


@family("tonfa")
def tonfa(t):
    """a long bar down the outside of the forearm and past the fist, held by a handle across it"""
    d = base("tonfa", t, "tonfa")
    y0, y1 = -1.0, 1.7 + 0.09 * t
    n = 8
    bar = lathe([(y0, 0.075), (y0 + 0.05, 0.1), (y1 - 0.06, 0.1), (y1, 0.075)], n)
    d.add("wood" if t < 3 else "trim", bar, wear=None if t < 3 else 0.012)
    # (the handle, through the fist: toward -X, the arm's middle)
    d.add("grip", lathe([(0.0, 0.08), (0.95, 0.08)], 8).rot("z", 90), tone=0.9)
    d.add("cap", lathe([(0.93, 0.08), (0.97, 0.12), (1.06, 0.12), (1.1, 0.06)], 8).rot("z", 90))
    w = 0.2 + 0.025 * t
    o = {1: [(-0.7, -0.07), (-0.6, -w), (y1 - 0.2, -w), (y1, -0.07)], 2: [(-0.8, -0.07), (-0.55, -w), (y1 - 0.3, -w * 1.1), (y1 + 0.1, -0.05)], 3: [(-0.85, -0.07), (-0.7, -w * 1.2), (-0.4, -w), (y1 - 0.4, -w * 1.1), (y1 + 0.22, -0.02)],
         4: [(-0.85, -0.07), (-0.95, -w * 1.4), (-0.5, -w), (0.3, -w), (y1 - 0.3, -w * 1.25), (y1 + 0.34, 0.0)], 5: [(-0.85, -0.07), (-1.1, -w * 1.7), (-0.55, -w), (-0.1, -w), (0.05, -w * 1.7), (0.2, -w), (y1 - 0.3, -w * 1.3), (y1 + 0.46, 0.02)]}[t]
    o = o + [(y1 - 0.05, 0.03), (-0.6, 0.03)]
    d.add("blade", plate(o, 0.05, 0.048, 0.008), wear=wearing(t))
    if t >= 3:
        for y in (-0.72, y1 - 0.2):
            d.add("cap", lathe([(y - 0.05, 0.115), (y + 0.05, 0.115)], 8))
    if t >= 4:
        d.add("glow", ribs([[(0.05, -0.5, -w * 0.62), (0.05, y1 - 0.3, -w * 0.7)]], 0.045, 0.009))
        d.add("glow", stone(0.0, 0, 0.12, 0.07, 0.1, 0.04))
    points(d, -0.4, y1 + 0.1 * t, -w, 0)
    d.point("KnuckleR", (0, y1, 0))
    both_hands(d)
    d.info["oneEdge"] = True
    d.info["carry"], d.info["flat"] = "hips", "z"
    return d


# ── lashes and thrown things ──────────────────────────────────────────────────
@family("whip")
def whip(t):
    """a braided handle, the thong falling from it into a hanging coil"""
    d = base("whip", t, "blade")
    put_grip(d, t, -0.52, 0.52, 0.085)
    pommel(d, t, -0.52, 0.1)
    d.add("trim", lathe([(0.48, 0.09), (0.54, 0.13), (0.62, 0.12), (0.72, 0.05)], 8), wear=None if t < 3 else 0.012)
    d.pivot("Coil", (0, 0.7, 0), sway=(7, 0, 5), period=2.8, level=(0, 0, -1))
    # (the coil hangs down: the edge side, -Z)
    r = 0.4 + 0.02 * t
    turns = 2.5 if t < 4 else 3.5
    cz, cy = -0.34 - r, 0.86
    pts = [(0, 0.68, 0), (0, 0.84, -0.04), (0, 0.93, -0.18)]
    N = int(turns * 12)
    for i in range(N + 1):
        a = math.radians(90 + 360 * i / 12)
        u = i / N
        rr = r * (1 - 0.1 * math.sin(u * 9))
        pts.append((0.055 * (i / 12 - turns / 2) + 0.02 * math.sin(i * 1.7), cy + rr * math.cos(a) * 0.86, cz + rr * math.sin(a)))
    pts += [(0.05, cy + 0.12, cz - r * 1.12), (0.03, cy + 0.3, cz - r * 1.35), (0.0, cy + 0.34, cz - r * 1.8)]
    n = len(pts)
    if t in (1, 2, 4):
        d.add("grip" if t < 3 else "blade", tube(pts, [0.05 - 0.028 * i / n for i in range(n)], 5), pivot="Coil")
    else:
        # a lash of steel links
        d.add("blade", tube(pts, [0.052 - 0.02 * i / n if i % 2 == 0 else 0.03 for i in range(n)], 4), pivot="Coil")
    if t >= 4:
        for i in range(6, n - 3, 3):
            p, q = np.array(pts[i]), np.array([0, cy, cz])
            v = p - q
            v /= np.linalg.norm(v)
            d.add("trim" if t == 4 else "glow", horn([tuple(p), tuple(p + v * 0.05 + np.array([1e-3, 0.01, 0])), tuple(p + v * 0.14)], [0.07, 0.05, 0.004], [0.06, 0.04, 0.004]), pivot="Coil")
    e = pts[-1]
    d.add("trim" if t < 5 else "glow", gem(0.1, 0.24 + 0.02 * t, 0.06, 4).rot("x", -70).move(e[0], e[1] - 0.03, e[2] - 0.08), pivot="Coil")
    points(d, 0.6, 0.9, 0, e[2])
    return d


@family("kusarigama")
def kusarigama(t):
    """a sickle in the right hand; its chain, gathered in loops, and the weight in the left"""
    d = base("kusarigama", t, "chain")
    s = sickles(t)
    for (lb, g_, pv), g in s.groups.items():
        d.add(g_, g)
    d.point("EdgeBase", s.points["EdgeBase"][1]).point("EdgeTip", s.points["EdgeTip"][1]).point("Tip", s.points["Tip"][1])
    d.pivot("Weight", (0, 0, 0), limb="L", sway=(8, 0, 6), period=2.4, level=(0, -1, 0))
    for k in range(2 if t < 4 else 3):
        r = 0.34 + 0.06 * k
        pts = [((k - 1) * 0.09, -0.1 - r + r * math.cos(a), r * 0.75 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(13)]]
        d.add("trim", chain(pts, 0.17, 0.022, 3, 6), "L", pivot="Weight")
    d.add("trim", chain([(0.05, -0.1, 0.1), (0.06, -0.9, 0.14)], 0.17, 0.022, 3, 6), "L", pivot="Weight")
    y = -1.02
    if t < 3:
        d.add("blade", lathe([(y - 0.2, 0.09), (y - 0.14, 0.13), (y + 0.02, 0.1), (y + 0.1, 0.04)], 6).move(0.06, 0, 0.14), "L", pivot="Weight", wear=wearing(t))
    else:
        d.add("blade", gem(0.26, 0.5, 0.26, 4 if t == 3 else 6, low=0.4).move(0.06, y - 0.08, 0.14), "L", pivot="Weight", wear=wearing(t))
        d.add("glow", ico(0.07, 0).move(0.06, y + 0.18, 0.14), "L", pivot="Weight")
    if t == 5:
        for a in range(0, 360, 90):
            d.add("trim", horn([(0.1, y - 0.1, 0), (0.24, y - 0.06, 0), (0.3, y - 0.26, 0)], [0.12, 0.09, 0.004], [0.09, 0.07, 0.004]).rot("y", a).move(0.06, 0, 0.14), "L", pivot="Weight")
    d.info["oneEdge"] = True
    return d


@family("shuriken")
def shuriken(t):
    """a fan of stars between the fingers: one big, two behind it"""
    d = base("shuriken", t, "disc")
    k = 0.38 + 0.05 * t

    def one(k):
        n = 4 if t in (1, 2, 5) else 3 if t == 4 else 6
        o = []
        for i in range(n):
            a = 2 * math.pi * i / n
            st = {1: [(0, 1.0), (0.5, 0.36)], 2: [(0, 1.0), (0.28, 0.5), (0.5, 0.34)], 3: [(0, 1.0), (0.5, 0.52)], 4: [(-0.1, 1.05), (0.12, 0.62), (0.42, 0.42), (0.62, 0.44)], 5: [(-0.12, 1.1), (0.08, 0.66), (0.24, 0.72), (0.4, 0.4), (0.62, 0.36)]}[t]
            for f, r in st:
                b = a + f * 2 * math.pi / n
                o.append((r * k * math.cos(b), r * k * math.sin(b)))
        h = [(0.13 * k * math.cos(b), 0.13 * k * math.sin(b)) for b in [2 * math.pi * i / 6 for i in range(6)]]
        g = plate(o, 0.07 * k, 0.035, 0.006, [h], hole_bevel=0.05 * k)
        return g

    y = 0.52 + k * 0.7
    d.add("blade", one(k).move(y=y), wear=wearing(t))
    for s in (1, -1):
        d.add("blade", one(k * 0.86).rot("x", 32 * s).move(x=0.09 * s, y=y - 0.12, z=-s * k * 0.62), wear=wearing(t))
    if t >= 3:
        d.add("trim", lathe([(-0.045, 0.24 * k), (0.045, 0.24 * k)], 6).rot("z", 90).move(y=y))
    if t >= 4:
        rg = [(y + 0.36 * k * math.cos(b), 0.36 * k * math.sin(b)) for b in [2 * math.pi * i / 9 for i in range(9)]]
        d.add("glow", ribs([[(0.036, *p) for p in rg + rg[:1]]], 0.035, 0.008))
    # (a short ring grip in the fist holds them)
    d.add("grip", box(0.12, 0.5, 0.3, 0.05).move(y=0.4), tone=0.8)
    points(d, y - k, y + k)
    return d


@family("chakram")
def chakram(t):
    d = base("chakram", t, "disc", True)
    r = 0.5 + 0.035 * t
    n = 16
    y = 0.42 + r
    o, h = [], []
    m = n * 2 if t >= 3 else n
    for i in range(m):
        a = 2 * math.pi * i / m
        rr = r
        if t >= 3:
            rr = r * ({3: (1.0, 0.93), 4: (1.12, 0.92), 5: (1.22, 0.9)}[t][i % 2] if (t < 5 or i % 4 < 2) else 0.95)
        o.append((y + rr * math.cos(a), rr * math.sin(a)))
    for i in range(n):
        a = 2 * math.pi * i / n
        h.append((y + r * 0.7 * math.cos(a), r * 0.7 * math.sin(a)))
    d.add("blade", plate(o, 0.06, 0.04, 0.006, [h], hole_bevel=0.03), wear=wearing(t))
    if t >= 4:
        q = [(y + r * 0.81 * math.cos(b), r * 0.81 * math.sin(b)) for b in [2 * math.pi * i / 20 for i in range(21)]]
        d.add("glow", ribs([[(0.041, *p) for p in q]], 0.035, 0.008))
    if t >= 3:
        for a in (90, 210, 330):
            b = math.radians(a)
            d.add("trim", box(0.07, r * 0.72, 0.08, 0.02).move(y=-r * 0.36).rot("x", a + 90).move(y=y))
        d.add("glow", gem(0.14, 0.24, 0.14, 4).move(y=y))
    # the grip: a wrapped length of the ring, in the fist
    d.add("grip", box(0.13, 0.17, 0.62, 0.05).move(y=0.42 + r * 0.02 + 0.07))
    d.add("grip", box(0.1, 0.5, 0.16, 0.04).move(y=0.24), tone=0.8)
    points(d, y, y + r)
    return d


@family("boomerang")
def boomerang(t):
    d = base("boomerang", t, "blade")
    L = 1.15 + 0.06 * t
    w = 0.2 + 0.015 * t
    # one arm through the fist, the other bent down off it
    o = [(-0.6, -w * 0.4), (-0.52, -w * 0.62), (L * 0.62, -w * 0.62), (L * 0.72, -w * 1.6), (L * 0.5, -L * 1.0), (L * 0.58, -L * 1.16), (L * 0.78, -L * 1.12), (L * 1.04, -w * 1.2), (L * 1.0, w * 0.3), (L * 0.86, w * 0.55), (-0.52, w * 0.5), (-0.62, w * 0.2)]
    if t >= 4:
        o[8:9] = [(L * 1.08, w * 0.2), (L * 1.26, w * 1.0), (L * 0.98, w * 0.5)]
    if t == 5:
        o[5:6] = [(L * 0.44, -L * 1.3), (L * 0.6, -L * 1.2)]
        o.insert(4, (L * 0.52, -L * 0.6))
        o.insert(4, (L * 0.66, -L * 0.5))
    d.add("wood" if t < 3 else "blade", plate(o, 0.06, 0.055, 0.014), wear=None if t == 1 else wearing(t))
    d.add("grip", lathe([(-0.45, 0.1), (0.5, 0.1)], 8, sz=1.3), tone=0.8)
    for a, b in (((L * 0.66, -L * 0.95), (L * 0.82, -L * 0.9)),):
        d.add("trim", ribs([[(0.056, *a), (0.056, *b)], [(0.056, a[0] - 0.01, a[1] + 0.12), (0.056, b[0] + 0.02, b[1] + 0.12)]], 0.05, 0.01))
    if t >= 2:
        d.add("trim", plate([(L * 0.72, w * 0.36), (L * 0.68, -w * 0.4), (L * 0.84, -w * 1.1), (L * 0.98, -w * 0.9), (L * 0.95, w * 0.2)], 0.02, 0.075, 0.05), wear=None if t < 3 else 0.012)
    if t >= 3:
        d.add("glow", stone(L * 0.84, -w * 0.3, 0.09, 0.07, 0.074, 0.035))
    if t >= 4:
        d.add("glow", ribs([[(0.056, L * 0.86, -w * 1.7), (0.056, L * 0.72, -L * 0.8)]], 0.045, 0.01))
    points(d, 0.5, L, -0.1, -L)
    d.info["oneEdge"] = True
    return d


@family("bolas")
def bolas(t):
    """three weights on cords, hanging from the fist"""
    d = base("bolas", t, "hang")
    put_grip(d, t, -0.3, 0.3, 0.09)
    d.info["rotgrip"] = True
    r = 0.15 + 0.012 * t
    for i, (a, L) in enumerate(((20, 1.0), (140, 1.3), (260, 1.55))):
        nm = "Ball%d" % i if i else "Ball"
        d.pivot(nm, (0, 0.28, 0), sway=(7 + 2 * i, 0, 9 - 2 * i), period=2.2 + 0.3 * i, level=(0, 1, 0))
        x, z = 0.16 * math.cos(math.radians(a)), 0.16 * math.sin(math.radians(a))
        if t < 3:
            d.add("grip", tube([(0, 0.26, 0), (x * 0.5, L * 0.6, z * 0.5), (x, L, z)], 0.022, 4), pivot=nm)
        else:
            d.add("trim", chain([(0, 0.26, 0), (x * 0.5, L * 0.6, z * 0.5), (x, L, z)], 0.15, 0.02, 3, 6), pivot=nm)
        c = (x, L + r * 0.8, z)
        d.add("blade", (ico(r, 1) if t != 4 else gem(r * 2.2, r * 2.6, r * 2.2, 6)).move(*c), pivot=nm, wear=wearing(t))
        if t >= 2:
            d.add("trim", lathe([(-0.035, r * 1.06), (0.035, r * 1.06)], 8).move(*c), pivot=nm)
        if t >= 4:
            for b in range(4 if t == 5 else 0):
                v = np.array([math.cos(b * math.pi / 2 + 0.7), 0.3, math.sin(b * math.pi / 2 + 0.7)])
                d.add("glow", horn([tuple(np.array(c) + v * r * 0.8), tuple(np.array(c) + v * r * 1.2 + np.array([0, 1e-3, 0])), tuple(np.array(c) + v * r * 1.8)], [0.09, 0.06, 0.004], [0.08, 0.05, 0.004]), pivot=nm)
            d.add("glow", ico(r * 0.4, 0).move(c[0], c[1] - r * 1.15, c[2]), pivot=nm)
    points(d, 0.4, 1.7)
    return d


@family("sling")
def sling(t):
    """a cord doubled through the fist, a cradle and its stone hanging at the end"""
    d = base("sling", t, "hang")
    put_grip(d, max(t, 2), -0.26, 0.26, 0.085)
    d.pivot("Cradle", (0, 0.24, 0), sway=(11, 0, 6), period=2.4, level=(0, 1, 0))
    L = 1.15 + 0.05 * t
    for s in (1, -1):
        c = [(0, 0.22, 0), (0, L * 0.6, s * 0.1), (0, L, s * 0.2)]
        d.add("grip" if t < 4 else "trim", tube(c, 0.022, 4) if t < 4 else chain(c, 0.15, 0.02, 3, 6), pivot="Cradle")
    cup = [(L - 0.04, 0.22), (L + 0.12, 0.17), (L + 0.2, 0.0)]
    w = 0.13 + 0.01 * t
    V = [[x * w * (1 - 0.35 * abs(u) / 2), L + 0.18 * (1 - (u / 2) ** 2), 0.115 * u] for u in (-2, -1, 0, 1, 2) for x in (-1, 1)]
    F = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(4)]
    d.add("grip", Geo(V, F + [q[::-1] for q in F]), pivot="Cradle", tone=0.9)
    if t >= 3:
        for s in (1, -1):
            d.add("trim", ico(0.05, 0).move(0, L - 0.02, 0.21 * s), pivot="Cradle")
    r = 0.13 + 0.012 * t
    d.add("blade" if t < 3 else "glow", ico(r, 1 if t < 5 else 0).move(0, L + 0.03, 0) if t < 4 else gem(r * 1.9, r * 2.5, r * 1.9, 6).rot("x", 90).move(0, L + 0.02, 0), pivot="Cradle", wear=None if t < 2 else {"to": "edge", "w": 0.01, "angle": 20, "least": 0.06, "most": 20} if t < 3 else {"w": 0.01, "tone": 1.0, "angle": 20, "least": 0.06, "most": 20})
    if t == 5:
        d.add("trim", hoop(0.24, 0.05, 0.03, 14, axis="x").move(y=L + 0.02), pivot="Cradle")
    points(d, 0.4, L + 0.2)
    return d


@family("blowgun")
def blowgun(t):
    d = base("blowgun", t, "blade")
    y0, y1 = -0.75, 1.75 + 0.1 * t
    r = 0.075
    d.add("wood", lathe([(y0, r * 1.05), (y1, r * 0.9)], 8 if t < 4 else 6), wear=None if t < 4 else {"to": "edge", "w": 0.011, "angle": 30, "most": 12})
    d.add("trim", lathe([(y0 - 0.12, r * 1.5), (y0 - 0.02, r * 1.15), (y0 + 0.1, r * 1.2)], 8))
    d.add("dark", lathe([(y1 + 0.001, r * 0.62), (y1 + 0.012, r * 0.62)], 8))
    d.add("trim", lathe([(y1 - 0.12, r * 1.05), (y1 - 0.06, r * 1.35), (y1, r * (1.3 if t < 4 else 1.7))], 8), wear=None if t < 3 else 0.011)
    put_grip(d, max(t, 2), -0.5, 0.5, r * 1.2)
    for i in range(0 if t == 1 else 2):
        y = 0.85 + 0.5 * i
        d.add("cap", lathe([(y - 0.05, r * 1.1), (y, r * 1.3), (y + 0.05, r * 1.1)], 8))
    if t >= 2:
        d.pivot("Tassel", (0, 1.1, -0.1), sway=(10, 0, 6), period=2.4)
        for z, L in ((0, 0.42), (0.07, 0.34)):
            f = [(1.1 + z, -0.08), (1.02 + z, -0.08 - L * 0.5), (1.1 + z, -0.08 - L), (1.17 + z, -0.08 - L * 0.5)]
            d.add("cloth", plate(f, 0.02, 0.012, 0.006), pivot="Tassel")
    if t >= 4:
        P = [(r * 1.02 * math.cos(u * 14), 0.6 + u * (y1 - 0.75), r * 1.02 * math.sin(u * 14)) for u in [i / 16 for i in range(17)]]
        d.add("glow", tube(P, 0.016, 3))
    if t == 5:
        for a in (45, 135, 225, 315):
            d.add("trim", horn([(r, y1 - 0.14, 0), (r * 2.4, y1 - 0.02, 0), (r * 2.1, y1 + 0.24, 0)], [0.1, 0.07, 0.004], [0.08, 0.05, 0.004]).rot("y", a))
    points(d, 0.6, y1)
    return d


# ── bows ──────────────────────────────────────────────────────────────────────
def arrow(d, t, z, L=1.9):
    """an arrow, lying along the bow until it's drawn"""
    d.pivot("Arrow", (0, 0, z), rest=(-90, 0, 0))
    g = lambda q: Geo([[p[0], p[2], p[1]] for p in q.v], [f[::-1] for f in q.f], q.t).move(z=z)
    d.add("wood", g(lathe([(-L, 0.018), (0, 0.018)], 5)), pivot="Arrow")
    hd = [(-L - 0.2, 0.0), (-L + 0.02, 0.06), (-L - 0.02, 0.0), (-L + 0.02, -0.06)]
    d.add("blade" if t < 4 else "glow", g(relief(hd, [(-L - 0.04, 0, 0.025)], [], rim=0.004)), pivot="Arrow")
    f = plate([(-0.02, 0.015), (-0.04, 0.08), (-0.34, 0.08), (-0.42, 0.015)], 0.006, 0.008, 0.004)
    d.add("cloth", g(f + f.rot("y", 120) + f.rot("y", 240)), pivot="Arrow")


def bow_limbs(d, t, L, pts, w0, w1, th, group="wood"):
    """both limbs along (y, z) points, tapering"""
    n = len(pts)
    ws = [w0 + (w1 - w0) * i / (n - 1) for i in range(n)]
    g = horn([(0, y, z) for y, z in pts], ws, [th] * n, flat=0.5)
    d.add(group, g + g.scale(1, -1, 1), wear=None if t == 1 else {"to": "edge", "w": 0.013, "angle": 30, "least": 0.12, "most": 60})


def bow_string(d, y, z):
    d.pivot("String", (0, 0, z))
    d.add("glow", lathe([(-y, 0.012), (y, 0.012)], 4).move(z=z), pivot="String")


@family("bow", "longbow", "recurve")
def bow_(t, kind="bow"):
    d = base(kind, t, "bow")
    long = kind == "longbow"
    H = {"bow": 1.75, "longbow": 2.35, "recurve": 1.7}[kind] + 0.09 * t
    # (-Z is ahead: the belly of the bow bulges ahead, the tips come back to the string at zs)
    zs = {"bow": 0.62, "longbow": 0.6, "recurve": 0.62}[kind]
    if kind == "recurve":
        pts = [(0.28, 0.0), (0.6, -0.06), (0.95, 0.06), (1.25, 0.34), (H - 0.18, zs - 0.02), (H, zs - 0.12), (H + 0.1, zs - 0.3)]
        tipz, tipy = zs - 0.04, H - 0.14
    else:
        pts = [(0.26, 0.0), (H * 0.35, 0.02), (H * 0.6, 0.16), (H * 0.82, 0.38), (H, zs)]
        tipz, tipy = zs, H - 0.04
        if t >= 3:
            pts += [(H + 0.14, zs + 0.02 - 0.04 * t), (H + 0.2 + 0.03 * t, zs - 0.06 * t)]
    pts = [pts[0]] + smooth(pts[1:], 2 if t < 3 else 2)
    w = 0.17 + 0.012 * t
    bow_limbs(d, t, H, pts, w, 0.09, 0.12, "wood" if t < 4 else "blade")
    # the riser and its grip
    if t == 1:
        d.add("grip", lathe([(-0.3, 0.085), (0.3, 0.085)], 8, sz=1.2), tone=0.8)
    else:
        d.add("grip", grip(0.62, 0.085, 5, 8, sz=1.15))
        for s in (1, -1):
            o = {2: [(0.26, -0.13), (0.26, 0.12), (0.42, 0.1), (0.46, -0.1)], 3: [(0.24, -0.16), (0.26, 0.13), (0.5, 0.11), (0.62, 0.0), (0.5, -0.12), (0.38, -0.24)],
                 4: [(0.22, -0.18), (0.26, 0.15), (0.56, 0.12), (0.9, 0.0), (0.7, -0.1), (0.62, -0.3), (0.46, -0.16), (0.3, -0.36)], 5: [(0.22, -0.2), (0.26, 0.17), (0.6, 0.12), (1.1, 0.02), (0.84, -0.12), (0.86, -0.42), (0.58, -0.2), (0.42, -0.24), (0.28, -0.52)]}[t]
            g = plate(o, 0.024, 0.105, 0.06)
            d.add("trim", g if s > 0 else g.scale(1, -1, 1), wear=None if t < 3 else 0.013)
    if t >= 3:
        for s in (1, -1):
            d.add("glow", stone(0.42 * s, 0, 0.09, 0.055, 0.105, 0.035))
    if t >= 4:
        ln = [(0.066, y, z) for y, z in pts[1:-2]]
        g = ribs([ln], 0.035, 0.012)
        d.add("glow", g + g.scale(1, -1, 1))
        for s in (1, -1):
            y, z = pts[-4]
            for k in range(1 if t == 4 else 2):
                y, z = pts[-4 - 2 * k]
                h = horn([(0, y, z - 0.02), (0, y + 0.08, z - 0.16), (0, y - 0.04, z - 0.34)], [0.18, 0.11, 0.004], [0.09, 0.07, 0.004])
                d.add("blade", h if s > 0 else h.scale(1, -1, 1), wear=wearing(t))
    if t == 5:
        y, z = pts[-1]
        h = gem(0.1, 0.4, 0.12, 4, low=0.35).rot("x", -60).move(y=y + 0.02, z=z - 0.04)
        d.add("glow", h + h.scale(1, -1, 1))
    for s in (1, -1):
        d.add("trim", lathe([(-0.05, 0.06), (0.05, 0.06)], 6).move(y=tipy * s, z=tipz))
    bow_string(d, tipy, zs)
    arrow(d, t, zs)
    d.point("EdgeBase", (0, -H, zs)).point("EdgeTip", (0, H, zs)).point("Tip", (0, 0, zs - 2.1)).point("Core", (0, 0, 0))
    d.info["view"] = "bow"
    return d


FAMILY["longbow"] = lambda t: bow_(t, "longbow")
FAMILY["recurve"] = lambda t: bow_(t, "recurve")


@family("compound")
def compound(t):
    d = base("compound", t, "bow")
    H = 1.5 + 0.06 * t
    zs = 0.66
    # a machined riser with windows, short stiff limbs, a wheel at each end, three strings
    o = [(0.0, 0.1), (0.3, 0.14), (0.62, 0.02), (0.92, -0.14), (0.96, -0.32), (0.6, -0.24), (0.34, -0.1), (0.0, -0.1)]
    if t >= 4:
        o[4:5] = [(1.02, -0.3), (0.98, -0.5), (0.72, -0.34)]
    if t == 5:
        o[-2:-1] = [(0.44, -0.18), (0.36, -0.48), (0.28, -0.12)]
    full = o + [(-y, z) for y, z in reversed(o) if y > 0]
    win = [(0.42, 0.04), (0.6, -0.05), (0.78, -0.16), (0.62, -0.15), (0.44, -0.05)]
    d.add("blade", plate(full, 0.025, 0.085, 0.05, [win, [(-y, z) for y, z in win]]), wear=wearing(max(t, 2)))
    d.add("grip", grip(0.5, 0.09, 4, 8, sz=1.2))
    for s in (1, -1):
        lm = horn([(0, 0.84, -0.22), (0, 1.12, -0.12), (0, H, 0.24)], [0.13, 0.12, 0.09], [0.17, 0.17, 0.15], flat=0.5)
        d.add("wood", lm if s > 0 else lm.scale(1, -1, 1))
        wh = hoop(0.17 + 0.008 * t, 0.07, 0.05, 12, axis="x") + (star(3, 0.04, 0.16, 0.03, turn=20) if t < 4 else star(5, 0.05, 0.16, 0.035))
        d.add("trim", wh.move(y=H * s, z=0.32), wear=None if t < 3 else 0.011)
        if t >= 3:
            d.add("glow", ico(0.05, 0).move(0.03, H * s, 0.32) + ico(0.05, 0).move(-0.03, H * s, 0.32))
    d.add("dark", lathe([(-H, 0.01), (H, 0.01)], 4).move(x=0.05, z=0.2) + lathe([(-H, 0.01), (H, 0.01)], 4).move(x=-0.05, z=0.2))
    if t >= 2:
        d.add("trim", box(0.03, 0.28, 0.05, 0.01).move(x=0.12, y=0.42, z=0.0))  # the sight
        d.add("glow", ico(0.03, 0).move(0.16, 0.5, 0.0))
    if t >= 3:
        # a stabiliser out in front
        d.add("trim", lathe([(0, 0.03), (0.6, 0.025), (0.64, 0.06), (0.76, 0.05)], 6).rot("x", -90).move(y=-0.32, z=-0.1))
    if t >= 4:
        g = ribs([[(0.087, 0.36, 0.0), (0.087, 0.84, -0.22)]], 0.03, 0.01) + ribs([[(0.087, 0.36, 0.07), (0.087, 0.66, -0.03)]], 0.02, 0.01)
        d.add("glow", g + g.scale(1, -1, 1))
    bow_string(d, H - 0.04, zs - 0.2)
    arrow(d, t, zs - 0.2, 1.7)
    d.point("EdgeBase", (0, -H, 0.3)).point("EdgeTip", (0, H, 0.3)).point("Tip", (0, 0, -1.6)).point("Core", (0, 0, 0))
    d.info["view"] = "bow"
    return d


def crossbow_(d, t, k, limb="R", stock=True):
    """a crossbow shooting along +Y, its bow across X"""
    y1 = 1.15 * k
    y0 = -0.95 * k if stock else -0.55
    # (a stock let into the fist, a tiller with its groove, the prod at the front)
    o = [(y0, 0.12 * k), (y0, -0.2 * k), (y0 + 0.24 * k, -0.18 * k), (-0.5, -0.08), (0.5, -0.09), (y1 - 0.2, -0.1), (y1, -0.03), (y1, 0.09), (0.5, 0.1), (-0.5, 0.08)] if stock else [(-0.55, 0.08), (-0.55, -0.08), (0.5, -0.09), (y1 - 0.1, -0.1), (y1, -0.02), (y1, 0.09)]
    d.add("wood", plate(o, 0.03, 0.085, 0.05), limb, wear=None if t < 3 else {"to": "edge", "w": 0.012, "angle": 24, "most": 20})
    d.add("grip", lathe([(-0.5, 0.1), (0.5, 0.1)], 8, sz=1.1), limb, tone=0.8)
    d.add("trim", box(0.07, y1 * 0.75, 0.04, 0.01).move(y=y1 * 0.55, z=0.11), limb)
    pr = 0.85 * k + 0.03 * t
    pts = [(0.0, y1 - 0.02, 0.05), (pr * 0.4, y1 + 0.02, 0.05), (pr * 0.78, y1 - 0.12, 0.05), (pr, y1 - 0.34 * k, 0.05)]
    if t >= 3:
        pts += [(pr * 1.06, y1 - 0.3 * k + 0.12, 0.05)]
    g = horn(smooth(pts, 2), [0.17 - 0.012 * i for i in range(len(smooth(pts, 2)))], [0.13] * len(smooth(pts, 2)), flat=0.4)
    d.add("blade", g + g.scale(-1, 1, 1), limb, wear=wearing(max(2, t)))
    zz = pr
    ys = y1 - 0.34 * k
    d.add("glow" if t >= 4 else "dark", tube([(-pr, ys, 0.09), (0, ys - 0.24 * k, 0.12), (pr, ys, 0.09)], 0.013, 4), limb)
    d.add("trim", box(0.24, 0.2, 0.26, 0.04).move(y=y1 - 0.06, z=0.03), limb, wear=None if t < 3 else 0.012)
    # the bolt, the lock, the trigger, a stirrup
    d.add("trim", lathe([(ys - 0.24 * k, 0.018), (y1 + 0.1, 0.018), (y1 + 0.12, 0.05), (y1 + 0.3, 0.003)], 5).move(z=0.15), limb)
    d.add("cap", box(0.13, 0.16, 0.12, 0.03).move(y=ys - 0.3 * k, z=0.12) + box(0.03, 0.05, 0.2, 0.01).rot("x", 20).move(y=0.56, z=-0.17), limb)
    if t >= 2:
        d.add("cap", hoop(0.11 * k, 0.03, 0.03, 8, axis="z").move(y=y1 + 0.13, z=0.0), limb)
    if t >= 3:
        d.add("glow", stone(y1 - 0.06, 0.03, 0.08, 0.07, 0.12, 0.035), limb)
    if t >= 4:
        for s in (1, -1):
            d.add("trim", horn([(s * 0.1, y1 - 0.02, 0.03), (s * 0.34, y1 + 0.16, 0.03), (s * 0.3, y1 + 0.42 + 0.03 * t, 0.03)], [0.17, 0.13, 0.004], [0.1, 0.08, 0.004]), limb, wear=0.012)
            d.add("glow", tube([(s * pr * 0.2, y1 + 0.03, 0.12), (s * pr * 0.75, y1 - 0.1, 0.12)], 0.018, 3), limb)
    if t == 5:
        d.add("trim", horn([(0, -0.4, 0.08), (0, -0.62, 0.3), (0, -0.98, 0.42)], [0.2, 0.16, 0.004], [0.1, 0.08, 0.004]), limb, wear=0.012)
    d.info["flat"] = "z"  # (its wide way is its bow, across X: carried flat)
    d.point("EdgeBase", (-pr, ys, 0.09), limb).point("EdgeTip", (pr, ys, 0.09), limb).point("Tip", (0, y1 + 0.3, 0.12), limb)


@family("crossbow")
def crossbow(t):
    d = base("crossbow", t, "blade")
    crossbow_(d, t, 1.0)
    return d


@family("arbalest")
def arbalest(t):
    d = base("arbalest", t, "blade")
    crossbow_(d, t, 1.5)
    d.add("grip", lathe([(0.72, 0.11), (1.3, 0.11)], 8, sz=1.15), tone=0.8)
    d.add("trim", hoop(0.16, 0.06, 0.05, 8, axis="x").move(y=-0.75, z=0.2) + box(0.05, 0.36, 0.06, 0.01).move(x=0.14, y=-0.85, z=0.2))
    d.point("OffGrip", (0, 1.0, 0))
    return d


@family("handbows")
def handbows(t):
    d = base("handbows", t, "blade", True)
    crossbow_(d, t, 0.8, stock=False)
    return d


# ── staffs ────────────────────────────────────────────────────────────────────
def crystal_in(d, y, w, h, t, pivot="Star", name_pt="Star"):
    """a stone floating in a head, turning"""
    d.pivot(pivot, (0, y, 0), spin=(0, 34, 0), bob=0.03, period=3.2)
    d.add("glow", gem(w, h, w, 6 if t > 2 else 4, low=0.45).move(y=y).paint(lambda c, n, tt: 1.0 if n[0] > 0 else 0.76), pivot=pivot, wear={"w": 0.012, "tone": 1.0, "angle": 12, "least": 0.08})
    d.point(name_pt, (0, y, 0)).point("Core", (0, y, 0))


def prongs(d, group, n, pts, w, th, start=0.0, wear=None):
    h = horn([(x, y, 0) for x, y in pts], [w * k for k in ([1.0, 1.1, 0.8, 0.02] if len(pts) == 4 else [1.0, 1.15, 1.0, 0.65, 0.02])], [th * k for k in ([1.0, 1.0, 0.7, 0.02] if len(pts) == 4 else [1.0, 1.0, 0.9, 0.6, 0.02])])
    d.add(group, round__(h, n, start), wear=wear)


@family("staff")
def staff(t):
    d = base("staff", t, "pole")
    top = 2.35 + 0.05 * t
    shaft(d, t, -1.85, top, 0.085)
    y = top + 0.42
    if t == 1:
        # a crook of wood round a rough stone
        d.add("wood", tube([(0, top - 0.05, 0), (0, top + 0.12, 0.16), (0, top + 0.42, 0.26), (0, top + 0.72, 0.12), (0, top + 0.76, -0.14)], [0.085, 0.085, 0.08, 0.065, 0.03], 6))
        d.add("glow", gem(0.2, 0.32, 0.2, 5).move(y=top + 0.42))
        d.point("Star", (0, top + 0.42, 0))
    else:
        collar(d, t, top + 0.02, 0.095)
        r = 0.26 + 0.03 * t
        n = {2: 3, 3: 4, 4: 4, 5: 4}[t]
        prongs(d, "blade" if t in (2, 3) else "trim", n, [(0.05, top), (r, top + 0.14), (r * 1.08, y + 0.06), (r * 0.72, y + 0.34 + 0.04 * t)] if t < 5 else [(0.05, top), (r * 1.1, top + 0.06), (r * 1.5, y - 0.02), (r * 1.2, y + 0.4), (r * 0.66, y + 0.78)], 0.15, 0.11, 90, None if t < 3 else 0.013)
        if t >= 4:
            prongs(d, "blade", n, [(0.07, top + 0.02), (r * 0.9, top - 0.12), (r * 1.6, top + 0.02), (r * 1.7, top + 0.32)], 0.12, 0.09, 45, {"to": "edge", "w": 0.012, "angle": 28})
        crystal_in(d, y + 0.02, 0.24 + 0.02 * t, 0.46 + 0.05 * t, t)
        if t == 5:
            d.pivot("RingPivot", (0, y, 0), sway=(14, 0, 10), period=5.0)
            d.add("trim", hoop(0.66, 0.07, 0.035, 22, 10, 160, axis="x", taper=True).move(y=y) + hoop(0.66, 0.07, 0.035, 22, 190, 340, axis="x", taper=True).move(y=y), pivot="RingPivot", wear=None)
            for a in (85, 265):
                d.add("glow", gem(0.08, 0.24, 0.08).move(y=0.66).rot("x", a + 90).move(y=y), pivot="RingPivot")
            d.point("RingPivot", (0, y, 0))
    d.point("Tip", (0, y + 0.4, 0)).point("Gem", (0.1, top, 0)).point("OffGrip", (0, 0.85, 0))
    return d


@family("rod")
def rod(t):
    """a healer's rod: a shorter pole, a ring at its head with a drop of light hung in it"""
    d = base("rod", t, "pole")
    top = 1.95 + 0.06 * t
    shaft(d, t, -1.8, top, 0.08)
    collar(d, t, top + 0.02, 0.09)
    r = 0.36 + 0.03 * t
    y = top + 0.1 + r
    if t <= 3:
        d.add("trim", hoop(r, 0.09, 0.08, 14 if t < 3 else 18, axis="x").move(y=y), wear=None if t < 3 else 0.012)
    else:
        for a0, a1 in ((-60, 60), (120, 240)):
            d.add("trim", hoop(r, 0.11, 0.1, 10, a0 + 0, a1 + 0, axis="x").move(y=y), wear=0.012)
        for a in (90, 270) if t == 4 else (45, 90, 135, 225, 270, 315):
            b = math.radians(a)
            p = np.array([0, y + r * math.sin(b), r * math.cos(b)])
            v = np.array([0, math.sin(b), math.cos(b)])
            d.add("trim", horn([tuple(p - v * 0.04), tuple(p + v * 0.1), tuple(p + v * (0.24 + 0.03 * t))], [0.18, 0.12, 0.004], [0.12, 0.09, 0.004]), wear=0.012)
    if t >= 2:
        for s in (1, -1):
            d.add("blade", plate([(top + 0.02, s * 0.06), (top + 0.1, s * 0.3), (top + 0.36, s * (0.46 + 0.04 * t)), (top + 0.24, s * 0.24), (top + 0.2, s * 0.08)], 0.02, 0.05, 0.02), wear=wearing(t))
    crystal_in(d, y, 0.2 + 0.02 * t, 0.36 + 0.04 * t, t)
    d.point("Tip", (0, y + r, 0)).point("OffGrip", (0, 0.85, 0))
    return d


@family("crescent")
def crescent(t):
    d = base("crescent", t, "pole")
    top = 2.4 + 0.05 * t
    shaft(d, t, -1.85, top, 0.085)
    collar(d, t, top + 0.02, 0.095)
    r = 0.5 + 0.04 * t
    cy = top + 0.1 + r
    o = crescent_blade(cy, 0.0, r, 0.2 + 0.02 * t, -100, 95, 9)
    # (a moon lying open to one side, its horns either side of the light)
    a = [(cy + r * math.sin(math.radians(q)), r * math.cos(math.radians(q))) for q in range(-150, 91, 20)]
    b = [(cy + 0.06 + (r * 0.78) * math.sin(math.radians(q)), 0.06 * r - 0.0 + (r * 0.74) * math.cos(math.radians(q)) - 0.09) for q in range(80, -150, -20)]
    d.add("blade", plate(a + b, 0.035, 0.07, 0.02), wear=wearing(t))
    if t >= 4:
        m = [(0.072, cy + r * 0.9 * math.sin(math.radians(q)), r * 0.9 * math.cos(math.radians(q)) - 0.02) for q in range(-130, 71, 20)]
        d.add("glow", ribs([m], 0.04, 0.01))
    if t >= 3:
        for q in ((-20,) if t == 3 else (-50, -10, 30)):
            w = math.radians(q)
            p, v = np.array([0, cy + r * math.sin(w), r * math.cos(w)]), np.array([0, math.sin(w), math.cos(w)])
            d.add("trim", horn([tuple(p - v * 0.04), tuple(p + v * 0.1), tuple(p + v * (0.2 + 0.03 * t))], [0.2, 0.13, 0.004], [0.11, 0.08, 0.004]), wear=0.012)
    crystal_in(d, cy + 0.02, 0.18 + 0.02 * t, 0.3 + 0.04 * t, t)
    if t >= 2:
        d.pivot("Tassel", (0, cy + r * 0.62, -r * 0.62), sway=(9, 0, 5), period=2.8)
        d.add("trim", chain([(0, cy + r * 0.62, -r * 0.6), (0, cy + r * 0.62 - 0.3, -r * 0.6)], 0.1, 0.014, 3, 6), pivot="Tassel")
        d.add("glow", gem(0.09, 0.18, 0.09, 4).move(y=cy + r * 0.62 - 0.38, z=-r * 0.6), pivot="Tassel")
    d.point("Tip", (0, cy + r, 0)).point("OffGrip", (0, 0.85, 0))
    return d


@family("lotus")
def lotus(t):
    """a flower at a staff's head, its leaves under it: a bud, then open, then alight"""
    d = base("lotus", t, "pole")
    d.soft |= {"blade", "leaf"}
    d.col("leaf", (86, 158, 112))
    top = 2.35 + 0.05 * t
    shaft(d, t, -1.85, top, 0.08)
    d.add("trim", lathe([(top - 0.12, 0.085), (top - 0.05, 0.13), (top + 0.03, 0.1)], 8), wear=None if t < 3 else 0.012)
    from weapons_kit import petal

    n = {1: 5, 2: 6, 3: 6, 4: 8, 5: 8}[t]
    k = 0.9 + 0.09 * t
    P = lambda open_, h, w: petal([(0.04, top), (0.17 * k * open_, top + h * 0.2), (0.27 * k * open_, top + h * 0.5), (0.26 * k * open_, top + h * 0.78), (0.2 * k * open_, top + h)], [0.08, w * 0.8, w, w * 0.66, 0.005], cup=0.35, thick=0.016, lip=0.014 if t >= 3 else None)
    inner, li = P(0.8, 0.72 * k, 0.26 * k)
    outer, lo = P(1.5 if t > 1 else 1.05, 0.56 * k, 0.3 * k)
    d.add("blade", round__(inner, n)).add("blade", round__(outer, n, 180 / n))
    if t >= 3:
        d.add("trim", round__(li, n)).add("trim", round__(lo, n, 180 / n))
    if t >= 4:
        wide, lw = P(2.3, 0.34 * k, 0.32 * k)
        d.add("blade", round__(wide, n)).add("trim", round__(lw, n))
    # the leaves: broad pads on stems, below the flower
    lf, ll = petal([(0.06, top - 0.16), (0.2, top - 0.22), (0.4 + 0.03 * t, top - 0.2), (0.56 + 0.04 * t, top - 0.1), (0.66 + 0.05 * t, top + 0.06)], [0.05, 0.3, 0.4, 0.27, 0.005], cup=0.2, thick=0.014)
    m = {1: 2, 2: 3, 3: 3, 4: 4, 5: 4}[t]
    d.add("leaf", round__(lf, m, 30))
    if t >= 2:
        lf2 = lf.scale(0.7, 0.7, 0.7).move(y=(top - 0.16) * 0.3 - 0.55)
        d.add("leaf", round__(lf2, 2, 100))
        d.add("leaf", tube([(0.09 * math.cos(u * 9), top - 0.2 - 0.85 * u, 0.09 * math.sin(u * 9)) for u in [i / 8 for i in range(9)]], 0.018, 4))
    y = top + 0.4 * k
    crystal_in(d, y, 0.15 + 0.02 * t, 0.3 + 0.05 * t, t)
    if t == 5:
        d.pivot("RingPivot", (0, y, 0), spin=(0, 24, 0), bob=0.05, period=4.0)
        d.add("glow", round__(gem(0.07, 0.2, 0.07).move(0.72, y + 0.12, 0), 3), pivot="RingPivot")
    d.point("Tip", (0, top + 0.8 * k, 0)).point("OffGrip", (0, 0.85, 0))
    return d


@family("parasol")
def parasol(t):
    """a parasol, closed: its cloth folded in pleats round the shaft, a hooked handle"""
    d = base("parasol", t, "blade")
    d.soft |= {"cloth2"}
    d.col("cloth2", "blade")
    put_grip(d, t, -0.52, 0.52, 0.075)
    d.add("wood", lathe([(0.48, 0.045), (2.9, 0.035)], 6))
    if t < 4:
        d.add("wood" if t == 1 else "trim", tube([(0, -0.5, 0), (0, -0.7, 0), (0, -0.86, -0.08), (0, -0.9, -0.22), (0, -0.8, -0.32)], [0.07, 0.065, 0.06, 0.055, 0.045], 6))
    else:
        pommel(d, t, -0.52, 0.085)
    y0, y1 = 0.66, 2.5 + 0.06 * t
    n = 8 if t < 3 else 10
    # pleats: a star in section, fuller at the foot, drawn in by a tie, closed at the top
    rings = []
    for u, r in ((0, 0.2), (0.04, 0.25), (0.3, 0.21), (0.4, 0.14), (0.5, 0.17), (0.8, 0.1), (1.0, 0.045)):
        rings.append([[r * (1 if k % 2 == 0 else 0.52) * math.cos(math.pi * k / n + u * 0.7), y0 + (y1 - y0) * u - (0.06 if k % 2 == 0 and u < 0.02 else 0), r * (1 if k % 2 == 0 else 0.52) * math.sin(math.pi * k / n + u * 0.7)] for k in range(2 * n)])
    d.add("cloth2", loft(rings).paint(lambda c, nn, tt: 1.0))
    yt = y0 + (y1 - y0) * 0.4
    d.add("trim", lathe([(yt - 0.05, 0.13), (yt, 0.16), (yt + 0.05, 0.14)], n), wear=None if t < 3 else 0.011)
    if t >= 2:
        # the hem's border, the ribs' tips showing below it
        d.add("glow" if t >= 4 else "trim", tube([(0.255 * math.cos(math.pi * 2 * k / n + 0.03), y0 - 0.02, 0.255 * math.sin(math.pi * 2 * k / n + 0.03)) for k in range(n)], 0.018, 3, closed=True))
        for k in range(0, n, 2):
            a = 360 * k / n
            d.add("trim", lathe([(y0 - 0.14, 0.004), (y0 - 0.06, 0.022), (y0 + 0.02, 0.018)], 4).move(x=0.24).rot("y", a))
    d.add("trim", lathe([(y1 - 0.06, 0.06), (y1, 0.08), (y1 + 0.06, 0.05), (y1 + 0.34 + 0.06 * t, 0.004)], 6), wear=None if t < 3 else 0.011)
    if t >= 3:
        d.add("glow", stone(yt, 0, 0.06, 0.05, 0.15, 0.03))
        tassel(d, -0.62, -0.1, 0.4, 5)
    if t == 5:
        for a in range(0, 360, 90):
            d.add("trim", horn([(0.05, y1 - 0.02, 0), (0.22, y1 + 0.02, 0), (0.2, y1 + 0.26, 0)], [0.12, 0.09, 0.004], [0.08, 0.06, 0.004]).rot("y", a), wear=0.011)
        P = [(0.2 * (1 - u * 0.7) * math.cos(u * 8), y0 + 0.2 + u * (y1 - y0 - 0.3), 0.2 * (1 - u * 0.7) * math.sin(u * 8)) for u in [i / 14 for i in range(15)]]
        d.add("glow", tube(P, 0.018, 3))
    points(d, y0, y1 + 0.4)
    return d


# ── wands and scepters ────────────────────────────────────────────────────────
@family("wand")
def wand(t):
    d = base("wand", t, "wand")
    put_grip(d, t, -0.45, 0.45, 0.07)
    pommel(d, t, -0.45, 0.08)
    L = 0.62 + 0.04 * t
    y = 0.44
    d.add("wood", lathe([(y, 0.065), (y + 0.06, 0.08), (y + 0.12, 0.055), (y + L, 0.03)], 6))
    top = y + L
    if t == 1:
        d.add("wood", horn([(0, top - 0.24, 0), (0, top - 0.12, 0.12), (0, top + 0.05, 0.14)], [0.06, 0.05, 0.004], [0.06, 0.05, 0.004]))
        d.add("glow", gem(0.09, 0.16, 0.09, 4).move(y=top + 0.04))
    else:
        d.add("trim", lathe([(top - 0.08, 0.04), (top - 0.03, 0.075), (top + 0.02, 0.05)], 6), wear=None if t < 3 else 0.01)
        k = 0.1 + 0.015 * t
        prongs(d, "trim", {2: 2, 3: 3, 4: 4, 5: 4}[t], [(0.03, top - 0.01), (k, top + 0.06), (k * 1.1, top + 0.2), (k * 0.5, top + 0.34 + 0.02 * t)], 0.065, 0.055, 90)
        crystal_in(d, top + 0.16, 0.11 + 0.012 * t, 0.24 + 0.03 * t, t)
    if t >= 4:
        d.add("glow", tube([(0.06 * math.cos(u * 9), y + 0.14 + u * (L - 0.24), 0.06 * math.sin(u * 9)) for u in [i / 12 for i in range(13)]], 0.012, 3))
        d.add("trim", round__(horn([(0.05, y + 0.02, 0), (0.17, y + 0.04, 0), (0.2, y + 0.2, 0)], [0.09, 0.07, 0.004], [0.06, 0.05, 0.004]), 2, 90), wear=0.01)
    if t == 5:
        d.pivot("RingPivot", (0, top + 0.16, 0), sway=(16, 0, 12), spin=None, period=4.0)
        d.add("trim", hoop(0.3, 0.05, 0.025, 18, 0, 150, taper=True).move(y=top + 0.16) + hoop(0.3, 0.05, 0.025, 18, 180, 330, taper=True).move(y=top + 0.16), pivot="RingPivot")
    points(d, y, top + 0.4)
    return d


@family("scepter")
def scepter(t):
    d = base("scepter", t, "rod")
    haft(d, t, 0, 0.95 + 0.04 * t, 0.082)
    y = 0.95 + 0.04 * t
    collar(d, t, y, 0.09)
    r = 0.2 + 0.018 * t
    c = y + 0.14 + r
    if t <= 2:
        d.add("trim", ico(r, 1).move(y=c), wear=None if t == 1 else {"to": None, "w": 0.01, "angle": 20, "least": 0.08, "most": 20})
        d.add("glow", gem(0.13, 0.22, 0.13, 4).move(y=c + r + 0.04))
    else:
        # a crown of arches over a stone
        n = {3: 4, 4: 6, 5: 6}[t]
        prongs(d, "trim", n, [(0.06, y + 0.06), (r * 1.25, y + 0.16), (r * 1.4, c + 0.05), (r * 0.9, c + r * 0.95), (r * 0.25, c + r * 1.5)], 0.11, 0.08, 0, 0.011)
        crystal_in(d, c, r * 1.15, r * 2.1, t, "Core")
        d.add("trim", star(4, 0.03, 0.08, 0.035, up=0.17).move(y=c + r * 1.5 + 0.1), wear=0.01)
    if t >= 2:
        w = 0.26 + 0.07 * t
        for s in (1, -1):
            o = [(y + 0.02, s * 0.07), (y + 0.06, s * w * 0.6), (y + 0.26, s * w), (y + 0.42 + 0.03 * t, s * w * (1.1 if t > 3 else 0.9)), (y + 0.24, s * w * 0.62), (y + 0.3, s * w * 0.44), (y + 0.14, s * 0.09)]
            d.add("blade", plate(o, 0.02, 0.05, 0.02), wear=wearing(t))
    if t == 5:
        d.pivot("Halo", (0, c + r * 1.5 + 0.16, 0), spin=(0, 30, 0), bob=0.03, period=4.0)
        d.add("trim", hoop(0.34, 0.05, 0.035, 20).move(y=c + r * 1.5 + 0.12), pivot="Halo")
        d.point("Halo", (0, c + r * 1.5 + 0.12, 0))
    points(d, y, c + r * 1.8)
    d.point("StrikeFace", (0, c, -r))
    return d


@family("dewwand")
def dewwand(t):
    """a green stem, leaves, a bell of petals with a drop of dew in it"""
    d = base("dewwand", t, "wand")
    d.soft |= {"blade", "leaf"}
    d.col("leaf", (92, 166, 116))
    from weapons_kit import petal

    put_grip(d, t, -0.45, 0.45, 0.066)
    pommel(d, t if t > 1 else 1, -0.45, 0.075)
    y = 0.44
    L = 0.78 + 0.03 * t
    stem = [(0, y, 0), (0, y + L * 0.4, 0.05), (0, y + L * 0.8, 0.02), (0, y + L, -0.05)]
    d.add("leaf", tube(smooth(stem, 2), [0.05, 0.05, 0.045, 0.045, 0.04, 0.035, 0.03], 5))
    top = y + L
    n = {1: 3, 2: 4, 3: 5, 4: 6, 5: 6}[t]
    k = 0.8 + 0.09 * t
    p, l = petal([(0.02, top), (0.12 * k, top + 0.08 * k), (0.2 * k, top + 0.2 * k), (0.21 * k, top + 0.34 * k), (0.3 * k, top + 0.44 * k)], [0.05, 0.17 * k, 0.21 * k, 0.17 * k, 0.005], cup=0.35, thick=0.012, lip=0.011 if t >= 3 else None)
    d.add("blade", round__(p, n).move(z=-0.05))
    if t >= 3:
        d.add("trim", round__(l, n).move(z=-0.05))
    lf, _ = petal([(0.03, y + L * 0.35), (0.14, y + L * 0.42), (0.26 * k, y + L * 0.6), (0.36 * k, y + L * 0.86)], [0.03, 0.12, 0.12, 0.004], cup=0.2, thick=0.012)
    d.add("leaf", round__(lf, min(3, t + 1), 60))
    d.pivot("Core", (0, top + 0.24 * k, -0.05), bob=0.03, spin=(0, 20, 0), period=2.8)
    r = 0.08 + 0.012 * t
    d.add("glow", lathe([(-r, r * 0.4), (-r * 0.5, r), (r * 0.3, r * 0.86), (r * 1.6, 0.004)], 6).move(y=top + 0.24 * k, z=-0.05), pivot="Core", wear={"w": 0.01, "tone": 1.0, "angle": 12, "least": 0.05})
    if t >= 4:
        d.pivot("RingPivot", (0, top + 0.24 * k, -0.05), spin=(0, 40, 0), bob=0.02, period=3.0)
        d.add("glow", round__(gem(0.05, 0.12, 0.05).move(0.36 * k, top + 0.24 * k, 0), 3).move(z=-0.05), pivot="RingPivot")
        if t == 5:
            d.add("trim", hoop(0.36 * k, 0.045, 0.02, 20, 0, 280, taper=True).move(y=top + 0.24 * k, z=-0.05), pivot="RingPivot")
    points(d, y, top + 0.45 * k)
    d.point("Core", (0, top + 0.24 * k, -0.05))
    return d


@family("quill")
def quill(t):
    """a great feather for a pen: its vane barbed, its nib alight"""
    d = base("quill", t, "wand")
    d.soft.add("blade")
    put_grip(d, max(t, 2), -0.45, 0.4, 0.062)
    # (the nib forward, the feather swept back over the hand)
    d.add("trim", lathe([(0.36, 0.06), (0.42, 0.085), (0.5, 0.06)], 6), wear=None if t < 3 else 0.01)
    nib = [(0.46, 0.0), (0.5, 0.06), (0.7, 0.07), (0.92 + 0.02 * t, 0.0)]
    d.add("trim" if t < 4 else "glow", relief(sym(nib[1:]), [(0.56, 0, 0.045), (0.76, 0, 0.03)], [(0, 1)], rim=0.01), wear={"w": 0.01, "angle": 14} if t >= 4 else None)
    L = 1.35 + 0.12 * t
    w = 0.2 + 0.03 * t
    q = lambda u: (-0.42 - L * u * 0.92, 0.05 + 0.6 * u * u)  # the shaft of the feather: back and up
    top_, low = [], []
    m = 9
    for i in range(m + 1):
        u = i / m
        c = q(u)
        g = math.sin(math.pi * min(1, u * 0.86 + 0.14)) ** 0.7
        notch = 0.72 if (i % 3 == 2 and t >= 2) else 1.0
        top_.append((c[0] - 0.05, c[1] + w * g * notch * 0.8))
        low.append((c[0] + 0.05, c[1] - w * g * notch))
    o = top_[:-1] + [q(1.04)] + low[:-1][::-1]
    d.add("blade", relief(o, [(*q(u), 0.03) for u in (0.12, 0.4, 0.7, 0.92)], [(0, 1), (1, 2), (2, 3)], rim=0.006), wear=wearing(t))
    sh = [(0, *q(u)) for u in (0, 0.25, 0.5, 0.75, 0.96)]
    d.add("trim" if t < 4 else "glow", tube([(0, -0.4, 0)] + sh, [0.05, 0.04, 0.034, 0.03, 0.022, 0.012], 5))
    if t >= 3:
        ln = []
        for u in (0.3, 0.5, 0.7):
            c = q(u)
            ln += [[(0.026, *c), (0.012, c[0] - 0.16, c[1] + w * 0.6)], [(0.026, *c), (0.012, c[0] - 0.12, c[1] - w * 0.75)]]
        d.add("dark" if t < 5 else "glow", ribs(ln, 0.018, 0.008))
    points(d, 0.4, 0.95)
    return d


def fan_(d, t, k, feather):
    """a fan spread from its rivet: folded paper on ribs, or feathers"""
    n = {1: 5, 2: 6, 3: 7, 4: 7, 5: 9}[t]
    spread = 64 + 6 * t
    y0 = 0.5
    R = k
    pts = []
    for i in range(n):
        a = -spread + 2 * spread * i / (n - 1)
        rib = lathe([(0.0, 0.035), (R * 0.62, 0.02)], 4).scale(0.7, 1, 1)
        x = 0.012 * (i - n / 2)
        if feather:
            from_ = R * 0.22
            fw = R * 0.32
            o = [(from_, 0.0), (R * 0.45, fw * 0.36), (R * 0.8, fw * 0.5), (R * 0.96, fw * 0.3), (R * 1.06, 0.0), (R * 0.96, -fw * 0.3), (R * 0.8, -fw * 0.5), (R * 0.45, -fw * 0.36)]
            d.add("blade", relief(o, [(R * 0.4, 0, 0.022), (R * 0.9, 0, 0.018)], [(0, 1)], rim=0.005).rot("x", a).move(x=x, y=y0), wear=None if t < 2 else {"to": "edge", "w": 0.01, "angle": 8, "least": 0.2, "most": 8})
            if t >= 2:
                e = [(R * 0.84, 0.0), (R * 0.91, fw * 0.2), (R * 0.99, 0.0), (R * 0.91, -fw * 0.2)]
                d.add("glow" if t >= 3 else "trim", on_face(relief(e, [], [], rim=0.006, two=False), 0.017).rot("x", a).move(x=x, y=y0))
            d.add("trim", rib.scale(0.9, 1.35, 0.9).rot("x", a).move(x=x, y=y0))
        else:
            d.add("trim" if t > 1 else "wood", rib.scale(1, 1.62, 1.2).rot("x", a).move(y=y0))
            pts.append(a)
    if not feather:
        # the leaf: a zigzag of paper between the ribs, its border, and blades at the rib ends
        V, F = [], []
        m = (n - 1) * 2
        for i in range(m + 1):
            a = math.radians(-spread + 2 * spread * i / m)
            x = 0.028 if i % 2 == 0 else -0.028
            for r in (R * 0.42, R * 0.98):
                V.append([x, y0 + r * math.cos(a), r * math.sin(a)])
        for i in range(m):
            q = [2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2]
            F += [q, q[::-1]]
        d.add("blade", Geo(V, F, [0.95 if (i // 2) % 2 else 0.72 for i in range(len(F))]))
        rim_ = [(0.0, y0 + R * 0.98 * math.cos(math.radians(-spread + 2 * spread * i / 14)), R * 0.98 * math.sin(math.radians(-spread + 2 * spread * i / 14))) for i in range(15)]
        d.add("trim", tube(rim_, 0.028, 4))
        if t >= 3:
            for a in pts:
                tip = [(R * 0.94, 0.07), (R * 1.0, 0.09), (R * (1.16 + 0.03 * t), 0.0), (R * 1.0, -0.09), (R * 0.94, -0.07)]
                d.add("blade" if t < 5 else "glow", relief(tip, [(R * 1.02, 0, 0.035)], [], rim=0.006).rot("x", a).move(y=y0), wear=None)
        if t >= 2:
            arc = [(0.035, y0 + R * 0.7 * math.cos(math.radians(q)), R * 0.7 * math.sin(math.radians(q))) for q in range(-spread + 8, spread - 6, 12)]
            d.add("glow", ribs([arc], 0.05, 0.012))
    d.add("trim", lathe([(-0.07, 0.07), (-0.05, 0.1), (0.05, 0.1), (0.07, 0.07)], 8).rot("z", 90).move(y=y0), wear=None if t < 3 else 0.01)
    if t >= 3:
        d.add("glow", stone(y0, 0, 0.06, 0.06, 0.07, 0.03))


@family("warfan")
def warfan(t):
    d = base("warfan", t, "blade")
    put_grip(d, t, -0.52, 0.46, 0.075)
    pommel(d, t, -0.52, 0.09)
    fan_(d, t, 1.0 + 0.07 * t, False)
    if t >= 3:
        tassel(d, -0.62, -0.08, 0.4, 5)
    points(d, 0.7, 1.6 + 0.07 * t)
    return d


@family("featherfan")
def featherfan(t):
    d = base("featherfan", t, "blade")
    d.soft.add("blade")
    put_grip(d, t, -0.52, 0.46, 0.07)
    pommel(d, t, -0.52, 0.085)
    fan_(d, t, 1.0 + 0.07 * t, True)
    if t >= 3:
        tassel(d, -0.62, -0.08, 0.36, 4)
    points(d, 0.7, 1.6 + 0.07 * t)
    return d


# ── things that float over the palm ───────────────────────────────────────────
def floats(id, t, carry="lowBack"):
    d = base(id, t, "palm")
    d.info["view"] = "front"
    return d


def ring_set(d, t, r, tilt=18, n=1, name="RingPivot", spin=26):
    d.pivot(name, (0, 0, 0), spin=(0, spin, 0), bob=0.03, period=4.0)
    g = hoop(r, 0.07 + 0.005 * t, 0.035, 22)
    d.add("trim", g.rot("x", tilt), pivot=name, wear=None if t < 3 else {"w": 0.01, "angle": 24, "least": 0.05, "most": 90})
    if t >= 4:
        for a in (30, 150, 270):
            d.add("trim", star(4, 0.035, 0.07, 0.035, up=0.14).move(x=r + 0.02).rot("y", a).rot("x", tilt), pivot=name)
    d.point("RingPivot", (0, 0, 0))


@family("orb")
def orb(t):
    d = floats("orb", t)
    r = 0.3 + 0.025 * t
    d.pivot("Core", (0, 0, 0), spin=(0, 16, 0), bob=0.05, period=3.6)
    if t <= 2:
        d.add("glow", ico(r, 1).paint(lambda c, n, tt: 1.0 if n[1] > 0.2 else 0.72), pivot="Core")
    else:
        rng = random.Random(t)
        d.add("dark", ico(r, 2).paint(lambda c, n, tt: rng.choice([0.7, 0.85, 1.0])), pivot="Core")
        lv = ico(1.0, 1)
        cs = [np.mean([lv.v[i] for i in q], 0) for q in lv.f]
        cs = [c / np.linalg.norm(c) for c in cs]
        ed = {}
        for fi, q in enumerate(lv.f):
            for i in range(3):
                ed.setdefault((min(q[i], q[(i + 1) % 3]), max(q[i], q[(i + 1) % 3])), []).append(fi)
        g = Geo()
        for fs in ed.values():
            if rng.random() < 0.34 + 0.06 * t:
                g = g + tube([cs[fs[0]] * (r + 0.002), cs[fs[1]] * (r + 0.002)], 0.012 + 0.002 * t, 3)
        d.add("glow", g, pivot="Core")
    # what holds it: a claw, a ring, two rings
    if t == 1:
        prongs(d, "trim", 3, [(0.03, -r - 0.16), (r * 0.8, -r - 0.06), (r * 1.12, -r * 0.3), (r * 1.02, r * 0.2)], 0.09, 0.07)
    else:
        ring_set(d, t, r * 1.55, 18)
        if t >= 4:
            ring_set(d, t, r * 1.3, 64, name="RingPivot2", spin=-20)
    if t == 5:
        d.pivot("Shards", (0, 0, 0), spin=(0, -14, 0), bob=0.07, period=5.0)
        for i, a in enumerate((10, 75, 140, 210, 275, 330)):
            d.add("glow", gem(0.08, 0.22, 0.08).move(r * 2.0, (-0.24, 0.3, 0.0, 0.34, -0.3, 0.1)[i], 0).rot("y", a), pivot="Shards")
    d.point("Core", (0, 0, 0)).point("Tip", (0, r, 0))
    return d


@family("twinorbs")
def twinorbs(t):
    d = base("twinorbs", t, "palmpair", True)
    d.info["view"] = "front"
    r = 0.2 + 0.018 * t
    d.pivot("Core", (0, 0, 0), spin=(0, 18, 0), bob=0.04, period=3.0)
    d.add("glow", ico(r, 1).paint(lambda c, n, tt: 1.0 if n[1] > 0.1 else 0.7), pivot="Core")
    if t == 1:
        prongs(d, "trim", 3, [(0.03, -r - 0.12), (r * 0.8, -r - 0.04), (r * 1.15, -r * 0.3), (r * 1.02, r * 0.2)], 0.08, 0.06)
    else:
        ring_set(d, t, r * 1.6, 22)
    if t >= 4:
        for a in range(0, 360, 90):
            d.add("trim", horn([(r * 1.6, 0.0, 0), (r * 2.1, 0.06, 0), (r * 2.2, 0.26, 0)], [0.1, 0.08, 0.004], [0.07, 0.05, 0.004]).rot("y", a + 45), pivot="RingPivot")
    if t == 5:
        d.add("dark", round__(petal_plate(r), 4), pivot="Core")
    d.point("Core", (0, 0, 0)).point("Tip", (0, r, 0))
    return d


def petal_plate(r):
    return horn([(r * 0.5, -r * 1.1, 0), (r * 1.12, -r * 0.5, 0), (r * 1.18, r * 0.3, 0), (r * 0.5, r * 1.2, 0)], [0.06, r * 0.9, r * 0.8, 0.004], [0.03, 0.05, 0.05, 0.004]).rot("y", 45)


@family("crystal")
def crystal(t):
    d = floats("crystal", t)
    k = 0.85 + 0.07 * t
    d.pivot("Core", (0, 0, 0), spin=(0, 14, 0), bob=0.05, period=4.0)
    main = gem(0.4 * k, 1.05 * k, 0.4 * k, 6, low=0.36, waist=0.3 * k)
    lt = lambda c, n, tt: 1.0 if n[0] > 0.2 else 0.66 if n[0] < -0.4 else 0.84
    d.add("glow", main.paint(lt), pivot="Core", wear={"w": 0.013, "tone": 1.0, "angle": 20, "least": 0.12})
    for i in range({1: 2, 2: 3, 3: 4, 4: 5, 5: 6}[t]):
        a = 360 * i / {1: 2, 2: 3, 3: 4, 4: 5, 5: 6}[t]
        s = gem(0.18 * k, 0.5 * k, 0.18 * k, 5, low=0.3, waist=0.12).move(y=0.05).rot("z", -26 - 6 * (i % 2)).move(0.17 * k, -0.3 * k, 0).rot("y", a)
        d.add("glow", s.paint(lambda c, n, tt: 0.86 if n[1] > 0 else 0.6), pivot="Core")
    # a base of rock, then a gold cradle
    if t <= 2:
        d.add("blade", ico(0.24 * k, 1).scale(1.1, 0.6, 1.1).move(y=-0.5 * k), pivot="Core", wear=wearing(t))
    else:
        d.add("trim", lathe([(-0.74 * k, 0.05), (-0.66 * k, 0.16 * k), (-0.56 * k, 0.24 * k), (-0.44 * k, 0.28 * k), (-0.42 * k, 0.2 * k)], 6), wear=0.012)
        prongs(d, "trim", 3 if t == 3 else 6, [(0.2 * k, -0.52 * k), (0.42 * k, -0.4 * k), (0.48 * k, -0.08 * k), (0.36 * k, 0.24 * k + 0.03 * t)], 0.12, 0.08, 0, 0.012)
        d.add("glow", gem(0.12, 0.22, 0.12).move(y=-0.82 * k))
    if t >= 4:
        ring_set(d, t, 0.62 * k, 14)
    d.point("Core", (0, 0, 0)).point("Tip", (0, 0.6 * k, 0))
    return d


@family("prism")
def prism(t):
    d = floats("prism", t)
    k = 0.8 + 0.07 * t
    d.pivot("Core", (0, 0, 0), spin=(0, 30, 0), bob=0.05, period=3.4)
    tri = [[0.42 * k * math.cos(a), -0.36 * k, 0.42 * k * math.sin(a)] for a in (math.pi / 2, math.pi * 7 / 6, math.pi * 11 / 6)]
    d.add("glow", outward(Geo(tri + [[0, 0.44 * k, 0]], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [2, 0, 3]])).paint(lambda c, n, tt: 1.0 if n[0] > 0.2 else 0.62 if n[0] < -0.2 else 0.8), pivot="Core")
    # its frame: bars along the edges, knobs, then a second frame turned round it
    e = tri + [[0, 0.44 * k, 0]]
    for a, b in ((0, 1), (1, 2), (2, 0), (0, 3), (1, 3), (2, 3)):
        d.add("trim", tube([tuple(np.array(e[a]) * 1.04), tuple(np.array(e[b]) * 1.04)], 0.026 + 0.003 * t, 4), pivot="Core", wear=None)
    if t >= 2:
        for v in e:
            d.add("trim", ico(0.06 + 0.005 * t, 0).move(*(np.array(v) * 1.06)), pivot="Core")
    if t >= 3:
        d.pivot("RingPivot", (0, 0, 0), spin=(0, -22, 0), bob=0.05, period=3.4)
        for v in e:
            v = -np.array(v) * 1.5
            u = v / np.linalg.norm(v)
            d.add("blade", horn([tuple(v * 0.82), tuple(v * 0.95 + np.array([1e-3, 0, 1e-3])), tuple(v * (1.12 + 0.05 * t))], [0.16, 0.13, 0.004], [0.16, 0.12, 0.004]), pivot="RingPivot", wear={"to": "edge", "w": 0.011})
        d.point("RingPivot", (0, 0, 0))
    if t >= 4:
        ring_set(d, t, 0.74 * k, 20, name="RingPivot2", spin=34)
    if t == 5:
        d.add("glow", round__(gem(0.07, 0.24, 0.07).move(0.74 * k, 0, 0), 3).rot("x", 20), pivot="RingPivot2")
    d.point("Core", (0, 0, 0)).point("Tip", (0, 0.5 * k, 0))
    return d


@family("hourglass")
def hourglass(t):
    d = floats("hourglass", t)
    k = 0.8 + 0.07 * t
    d.pivot("Core", (0, 0, 0), sway=(0, 14, 6), bob=0.04, period=5.0)
    H = 0.56 * k
    d.add("glow", lathe([(-H * 0.86, 0.27 * k), (-H * 0.5, 0.29 * k), (-H * 0.2, 0.12 * k), (0, 0.035), (H * 0.2, 0.12 * k), (H * 0.34, 0.2 * k)], 8).paint(lambda c, n, tt: 1.0 if c[1] > 0 else 0.8), pivot="Core")
    d.add("blade", lathe([(H * 0.34, 0.215 * k), (H * 0.5, 0.29 * k), (H * 0.86, 0.27 * k)], 8), pivot="Core", tone=0.95)
    n = {1: 4, 2: 6, 3: 6, 4: 8, 5: 8}[t]
    for s in (1, -1):
        c = lathe([(H * 0.84, 0.36 * k), (H * 0.9, 0.42 * k), (H * 1.04, 0.42 * k), (H * 1.1, 0.34 * k)], n)
        d.add("wood" if t == 1 else "trim", c if s > 0 else c.scale(1, -1, 1), pivot="Core", wear=None if t < 3 else 0.012)
    m = {1: 3, 2: 3, 3: 4, 4: 4, 5: 4}[t]
    if t < 4:
        d.add("wood" if t == 1 else "trim", round__(lathe([(-H, 0.032), (-0.03, 0.045), (0.03, 0.045), (H, 0.032)], 5).move(x=0.36 * k), m, 45), pivot="Core")
    else:
        p = horn([(0.36 * k, -H, 0), (0.46 * k, -H * 0.5, 0), (0.3 * k, 0, 0), (0.46 * k, H * 0.5, 0), (0.36 * k, H, 0)], [0.1, 0.12, 0.09, 0.12, 0.1], [0.07, 0.08, 0.07, 0.08, 0.07])
        d.add("trim", round__(p, m, 45), pivot="Core", wear={"w": 0.011, "most": 40, "least": 0.15})
        for s in (1, -1):
            d.add("glow", gem(0.13, 0.26, 0.13).move(y=s * (H * 1.1 + 0.13)), pivot="Core")
    if t == 5:
        ring_set(d, t, 0.7 * k, 12)
    d.point("Core", (0, 0, 0)).point("Tip", (0, H, 0))
    return d


@family("runestones")
def runestones(t):
    d = floats("runestones", t)
    n = {1: 3, 2: 4, 3: 5, 4: 5, 5: 7}[t]
    d.pivot("RingPivot", (0, 0, 0), spin=(0, 22, 0), bob=0.05, period=4.0)
    rng = random.Random(3)
    k = 0.9 + 0.06 * t
    R = (0.3 + 0.05 * n) * k
    for i in range(n):
        a = 360 * i / n
        h = (0.5 + 0.05 * t) * rng.uniform(0.85, 1.1) * (1 if t < 5 or i else 1)
        w = 0.24 * k
        o = [(-h / 2, w * 0.35), (-h * 0.4, w * 0.5), (h * 0.3, w * 0.46), (h / 2, w * (0.16 if t >= 3 else 0.34)), (h / 2, -w * (0.16 if t >= 3 else 0.34)), (h * 0.3, -w * 0.46), (-h * 0.4, -w * 0.5), (-h / 2, -w * 0.35)]
        dy = rng.uniform(-0.12, 0.12)
        g = plate(o, 0.03, 0.07, 0.04)
        rune = [[[(0.072, h * 0.24, 0), (0.072, -h * 0.26, 0)], [(0.072, h * 0.2, 0), (0.072, h * 0.02, w * 0.26)]], [[(0.072, h * 0.22, -w * 0.2), (0.072, 0, w * 0.2), (0.072, -h * 0.22, -w * 0.2)]], [[(0.072, h * 0.22, 0), (0.072, 0, w * 0.24), (0.072, -h * 0.2, 0), (0.072, 0, -w * 0.24), (0.072, h * 0.22, 0)]]][i % 3]
        put = lambda q: q.rot("z", rng.uniform(-3, 3)).move(R, dy, 0).rot("y", a)
        d.add("blade", put(g), pivot="RingPivot", wear=wearing(max(t, 2)))
        d.add("glow", put(ribs(rune, 0.034 + 0.003 * t, 0.012)), pivot="RingPivot")
        if t >= 4:
            d.add("trim", put(plate([(-h / 2 - 0.02, w * 0.4), (-h * 0.3, w * 0.55), (-h * 0.3, -w * 0.55), (-h / 2 - 0.02, -w * 0.4)], 0.015, 0.085, 0.06)), pivot="RingPivot")
    if t >= 3:
        d.pivot("Core", (0, 0, 0), spin=(0, -30, 0), bob=0.04, period=3.0)
        d.add("glow", gem(0.16 + 0.02 * t, 0.36 + 0.04 * t, 0.16 + 0.02 * t, 6), pivot="Core", wear={"w": 0.011, "tone": 1.0, "angle": 14, "least": 0.08})
    d.point("Core", (0, 0, 0)).point("RingPivot", (0, 0, 0)).point("Tip", (0, 0.3, 0))
    return d


def book_cover(d, t, W, H, x, pivot=None, group="blade"):
    """one board of a book: +Z from the spine, its outer face to +X"""
    o = [(-H / 2, 0.03), (H / 2, 0.03), (H / 2, W), (-H / 2, W)]
    g = [(group, plate(o, 0.018, 0.035, 0.022), wearing(t) if t > 1 else None)]
    if t >= 2:
        for s in (1, -1):
            c = [(s * H / 2 * 1.03, W * 0.68), (s * H / 2 * 1.03, W * 1.03), (s * H * 0.24, W * 1.03), (s * H * 0.36, W * 0.84)]
            if t >= 4:
                c[1:2] = [(s * H / 2 * 1.14, W * 0.9), (s * H / 2 * 1.16, W * 1.14), (s * H * 0.36, W * 1.08)]
            g.append(("trim", plate(c, 0.016, 0.055, 0.04), None if t < 3 else {"w": 0.011}))
    if t >= 3:
        fr = [(-H * 0.36, W * 0.2), (H * 0.36, W * 0.2), (H * 0.36, W * 0.8), (-H * 0.36, W * 0.8)]
        g.append(("trim", on_face(ribs([[(0.0, *p) for p in fr + fr[:1]]], 0.03, 0.014, two=False), 0.036, two=False), None))
    c = (0, W * 0.5)
    if t <= 2:
        g.append(("glow", on_face(ribs([[(0, 0.12, W * 0.5), (0, 0, W * 0.64), (0, -0.12, W * 0.5), (0, 0, W * 0.36), (0, 0.12, W * 0.5)]], 0.028, 0.012, two=False), 0.036, two=False), None))
    else:
        g.append(("trim", star(4, 0.06, 0.17, 0.05, up=0.25 + 0.02 * t).move(x=0.03, z=W * 0.5), {"w": 0.011}))
        g.append(("glow", gem(0.09, 0.2, 0.12, 4).move(x=0.075, z=W * 0.5), None))
    return g


@family("tome")
def tome(t):
    """a heavy book, clasped, its cover to the front"""
    d = base("tome", t, "book")
    d.info["view"] = "face"
    d.info["carry"] = "beltR"
    k = 0.9 + 0.05 * t
    W, H, D = 0.86 * k, 1.12 * k, 0.26 + 0.02 * t
    for s in (1, -1):
        for g_, g, wr in book_cover(d, t, W, H, 0):
            g = g.move(x=D / 2, z=-W / 2)
            d.add(g_, g if s > 0 else g.scale(-1, 1, 1), wear=wr)
    d.add("blade", box(D + 0.07, H, 0.09, 0.03).move(z=-W / 2 + 0.02), wear=wearing(t))
    d.col("paper", (236, 226, 200))
    pg = box(D * 0.94, H * 0.93, W * 0.92).move(z=0.02)
    d.add("paper" if t < 5 else "glow", pg.paint(lambda c, n, tt: 0.9 if t < 5 else 0.85))
    for y in ((0.0,) if t < 3 else (H * 0.26, -H * 0.26)):
        d.add("trim", box(D + 0.12, 0.13, 0.1, 0.03).move(y=y, z=W / 2 - 0.01), wear=None if t < 3 else 0.011)
    for y in (-H * 0.3, 0, H * 0.3):
        d.add("trim", box(D * 0.6, 0.06, 0.05, 0.015).move(y=y, z=-W / 2 - 0.03))
    if t >= 4:
        for s in (1, -1):
            d.add("trim", horn([(0, s * H * 0.46, -W * 0.46), (0, s * H * 0.6, -W * 0.56), (0, s * H * 0.72, -W * 0.42)], [0.16, 0.12, 0.004], [0.12, 0.09, 0.004]), wear=0.011)
    if t == 5:
        d.pivot("RingPivot", (0, 0, 0), spin=(0, 26, 0), bob=0.03, period=4.0)
        d.add("glow", round__(gem(0.07, 0.2, 0.07).move(0.78 * k, 0.1, 0), 4), pivot="RingPivot")
        d.point("RingPivot", (0, 0, 0))
    d.point("Core", (D / 2 + 0.1, 0, 0)).point("Tip", (0, H / 2, 0)).point("Spine", (0, 0, -W / 2))
    return d


@family("codex")
def codex(t):
    """a floating grimoire, open, its leaves lifting"""
    d = base("codex", t, "book")
    d.info["view"] = "face"
    d.col("paper", (240, 232, 210))
    d.soft.add("paper")
    k = 0.88 + 0.05 * t
    W, H = 0.78 * k, 0.98 * k
    for s in (1, -1):
        turn = lambda q: (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.04)
        for g_, g, wr in book_cover(d, t, W, H, 0):
            d.add(g_, turn(g), wear=wr)
        # the block of pages, and leaves lifting off it
        for i in range(2 + (t >= 3) + (t >= 5)):
            lift = 0.04 + 0.075 * i
            us = (0, 0.3, 0.65, 1.0)
            R_ = [(-0.045 - lift * math.sin(math.pi * min(1, u * 0.7 + 0.12)), 0.03 + (W * (0.95 - 0.05 * i)) * u) for u in us]
            V = [[x, -H * 0.46, z] for x, z in R_] + [[x, H * (0.46 + 0.02 * i), z] for x, z in R_]
            F = [[j, j + 1, 5 + j, 4 + j] for j in range(3)]
            F += [q[::-1] for q in F]
            gl = t >= 4 and i >= 1
            d.add("glow" if gl else "paper", turn(Geo(V, F, [0.9 - 0.1 * i] * len(F) if not gl else [0.66 + 0.1 * i] * len(F))))
            if i == 1 + (t >= 3) + (t >= 5):
                for r_ in range(4):
                    y = H * (0.3 - 0.18 * r_)
                    pts = [(R_[1][0] - 0.012, y, R_[1][1]), (R_[2][0] - 0.012, y, R_[2][1]), ((R_[2][0] + R_[3][0]) / 2 - 0.012, y, (R_[2][1] + R_[3][1]) / 2)]
                    d.add("dark" if t < 3 else "glow" if t == 3 else "dark", turn(tube(pts, 0.009, 3)))
    d.add("trim", lathe([(-H / 2 - 0.03, 0.05), (-H / 2 + 0.02, 0.07), (H / 2 - 0.02, 0.07), (H / 2 + 0.03, 0.05)], 6).move(x=0.05), wear=None if t < 3 else 0.011)
    if t >= 4:
        for s in (1, -1):
            d.add("glow", gem(0.1, 0.2, 0.1).move(x=0.05, y=s * (H / 2 + 0.12)))
    if t >= 3:
        d.pivot("Halo", (-0.3, 0, 0), spin=(20, 0, 0), bob=0.03, period=4.4)
        r = 0.24 + 0.03 * t
        d.add("glow", hoop(r, 0.02, 0.022, 20, axis="x").move(x=-0.42) + star(4, 0.03, r * 0.9, 0.012).move(x=-0.42), pivot="Halo")
        d.point("Halo", (-0.42, 0, 0))
    if t == 5:
        d.pivot("Shards", (0, 0, 0), spin=(0, 18, 0), bob=0.06, period=5.0)
        for i, a in enumerate((20, 90, 160, 230, 300)):
            d.add("trim", box(0.012, 0.22, 0.15).rot("x", 12 * i).move(1.0 * k, 0.12 * ((i * 2) % 5 - 2), 0).rot("y", a), pivot="Shards")
    d.point("Core", (-0.2, 0, 0)).point("Tip", (0, H / 2, 0)).point("Spine", (0, 0, 0))
    return d


@family("tablet")
def tablet(t):
    """a slab of carved stone, its lines alight"""
    d = base("tablet", t, "book")
    d.info["view"] = "face"
    k = 0.92 + 0.06 * t
    W, H = 0.5 * k, 0.62 * k
    o = {1: [(H, -W * 0.7), (H * 0.92, W * 0.2), (H * 0.6, W * 0.9), (-H * 0.7, W), (-H, W * 0.6), (-H * 0.94, -W * 0.8), (-H * 0.4, -W), (H * 0.6, -W * 0.92)],
         2: [(H, -W * 0.6), (H, W * 0.6), (H * 0.8, W), (-H * 0.8, W), (-H, W * 0.7), (-H, -W * 0.7), (-H * 0.8, -W), (H * 0.8, -W)],
         3: [(H * 1.1, 0), (H * 0.9, W * 0.8), (H * 0.6, W), (-H * 0.7, W), (-H * 1.05, W * 0.6), (-H * 1.05, -W * 0.6), (-H * 0.7, -W), (H * 0.6, -W), (H * 0.9, -W * 0.8)],
         4: [(H * 1.24, 0), (H * 0.94, W * 0.4), (H * 1.08, W * 0.94), (H * 0.5, W), (-H * 0.6, W), (-H * 1.0, W * 0.8), (-H * 1.16, 0), (-H * 1.0, -W * 0.8), (-H * 0.6, -W), (H * 0.5, -W), (H * 1.08, -W * 0.94), (H * 0.94, -W * 0.4)],
         5: [(H * 1.4, 0), (H * 0.96, W * 0.34), (H * 1.24, W * 1.0), (H * 0.6, W * 0.96), (H * 0.3, W * 1.24), (H * 0.0, W), (-H * 0.7, W), (-H * 0.96, W * 0.7), (-H * 1.36, 0), (-H * 0.96, -W * 0.7), (-H * 0.7, -W), (H * 0.0, -W), (H * 0.3, -W * 1.24), (H * 0.6, -W * 0.96), (H * 1.24, -W * 1.0), (H * 0.96, -W * 0.34)]}[t]
    d.add("blade", plate(o, 0.05, 0.09, 0.05), wear=wearing(max(t, 2)))
    ln = []
    for i in range(4 if t < 4 else 5):
        y = H * (0.62 - 0.3 * i)
        w = W * (0.62 if i % 2 == 0 else 0.44)
        ln.append([(0.092, y, -w), (0.092, y, -w * 0.3), (0.092, y - 0.06, -w * 0.1), (0.092, y, w * 0.1), (0.092, y, w)])
    d.add("glow", ribs(ln, 0.034, 0.012))
    if t >= 3:
        d.add("trim", on_face(plate([(p[0] * 0.96, p[1] * 0.94) for p in o], 0.01, 0.03, 0.02, [[(p[0] * 0.84, p[1] * 0.8) for p in o]], two=False), 0.085), wear=0.011)
    if t >= 4:
        d.add("trim", star(4, 0.05, 0.14, 0.05, up=0.2).move(x=0.1, y=H * 1.0) + star(4, 0.05, 0.14, 0.05, up=0.2).move(x=-0.1, y=H * 1.0), wear=0.01)
        d.add("glow", gem(0.3, 0.16, 0.1).move(y=H))
        # broken off, held near by whatever is written on it
        d.pivot("Shards", (0, 0, 0), sway=(0, 0, 5), bob=0.05, period=3.6)
        for y, z, q in ((-H * 1.45, W * 0.3, 0.24), (-H * 1.35, -W * 0.6, 0.18), (H * 0.2, W * 1.7, 0.2), (H * 0.5, -W * 1.7, 0.22)):
            d.add("blade", gem(0.12, q, q * 0.8, 5).move(y=y, z=z), pivot="Shards", wear={"to": "edge", "w": 0.011})
    d.point("Core", (0.1, 0, 0)).point("Tip", (0, H, 0))
    return d


@family("mirror")
def mirror(t):
    """a moon mirror: a disc of light in a frame that waxes"""
    d = base("mirror", t, "book")
    d.info["view"] = "face"
    k = 0.92 + 0.05 * t
    r = 0.44 * k
    ring_ = lambda q, n=16: [(q * math.cos(2 * math.pi * i / n), q * math.sin(2 * math.pi * i / n)) for i in range(n)]
    d.add("glow", relief(ring_(r), [(0, 0, 0.05), (r * 0.3, -r * 0.3, 0.05)], [], rim=0.04).paint(lambda c, n, tt: (0.9, 0.96, 1.0) if c[1] > c[2] else (0.68, 0.78, 0.9)))
    d.add("trim", plate(ring_(r * 1.24), 0.03, 0.075, 0.05, [ring_(r * 0.96)]), wear=None if t < 3 else 0.012)
    # the crescent on the frame
    o = [(r * 1.28 * math.cos(math.radians(a)), r * 1.28 * math.sin(math.radians(a))) for a in range(-110, 111, 20)]
    w = 0.1 + 0.05 * t
    i_ = [((r * 1.28 + w * math.cos(math.radians(a) * 0.8)) * math.cos(math.radians(a)), (r * 1.28 + w * math.cos(math.radians(a) * 0.8)) * math.sin(math.radians(a))) for a in range(100, -101, -20)]
    if t >= 2:
        d.add("blade", plate([(-p[0], p[1]) for p in o + i_], 0.022, 0.06, 0.02), wear=wearing(t))
    # a handle under it
    d.add("grip", lathe([(-r * 1.3 - 0.46, 0.05), (-r * 1.26, 0.06)], 8))
    d.add("cap", lathe([(-r * 1.3 - 0.56, 0.03), (-r * 1.3 - 0.5, 0.08), (-r * 1.3 - 0.42, 0.05)], 6))
    if t >= 3:
        d.add("trim", star(4, 0.05, 0.13, 0.06, up=0.24).move(y=r * 1.42), wear=0.01)
        d.add("glow", gem(0.14, 0.16, 0.09).move(y=r * 1.42))
    if t >= 4:
        for a in ((60, 120, 240, 300) if t == 4 else (40, 75, 105, 140, 220, 255, 285, 320)):
            b = math.radians(a)
            p, v = np.array([0, r * 1.2 * math.cos(b), r * 1.2 * math.sin(b)]), np.array([0, math.cos(b), math.sin(b)])
            d.add("trim", horn([tuple(p), tuple(p + v * 0.12), tuple(p + v * (0.22 + 0.03 * t))], [0.13, 0.09, 0.004], [0.09, 0.06, 0.004]))
    if t == 5:
        d.pivot("RingPivot", (0, 0, 0), spin=(16, 0, 0), period=4.0)
        d.add("glow", hoop(r * 1.9, 0.03, 0.03, 24, 0, 120, axis="x", taper=True) + hoop(r * 1.9, 0.03, 0.03, 24, 180, 300, axis="x", taper=True), pivot="RingPivot")
        d.point("RingPivot", (0, 0, 0))
    d.point("Core", (0.08, 0, 0)).point("Tip", (0, r * 1.5, 0))
    return d


@family("sundisc")
def sundisc(t):
    d = base("sundisc", t, "book")
    d.info["view"] = "face"
    k = 0.9 + 0.06 * t
    r = 0.42 * k
    ring_ = lambda q, n=16: [(q * math.cos(2 * math.pi * i / n), q * math.sin(2 * math.pi * i / n)) for i in range(n)]
    d.add("trim", plate(ring_(r), 0.05, 0.09, 0.05, [ring_(r * 0.5, 12)]), wear=None if t < 3 else 0.012)
    d.pivot("Core", (0, 0, 0), spin=(10, 0, 0), period=4.0)
    d.add("glow", relief(ring_(r * 0.5, 12), [(0, 0, 0.1)], [], rim=0.05).paint(lambda c, n, tt: 1.0 if n[1] > 0 else 0.8))
    n = {1: 8, 2: 8, 3: 12, 4: 12, 5: 16}[t]
    for i in range(n):
        a = 360 * i / n
        L = (0.26 + 0.05 * t) * k * (1 if i % 2 == 0 or t == 1 else 0.62)
        w = 0.15 * k if t < 5 else 0.12 * k
        o = [(r * 0.92, w * 0.8), (r + L * 0.35, w * 0.7), (r + L, 0.0 if t < 3 else w * 0.12), (r + L * 0.35, -w * 0.7), (r * 0.92, -w * 0.8)]
        g = relief(o, [(r * 0.95, 0, 0.06), (r + L * 0.7, 0, 0.035)], [(0, 1)], rim=0.012).rot("x", a)
        d.add("blade" if i % 2 == 0 or t < 4 else "glow", g, pivot="Core", wear=None if t < 2 else {"to": "edge", "w": 0.01, "least": 0.12, "angle": 14, "most": 8})
    if t >= 3:
        q = [(0.092, *p) for p in ring_(r * 0.76, 16)]
        d.add("glow", ribs([q + q[:1]], 0.03, 0.01))
    if t >= 4:
        d.pivot("RingPivot", (0, 0, 0), spin=(-16, 0, 0), period=4.0)
        R = r + 0.5 * k
        d.add("trim", hoop(R, 0.08, 0.04, 26, axis="x"), pivot="RingPivot", wear={"w": 0.01, "angle": 24, "least": 0.05, "most": 60})
        for a in range(0, 360, 90 if t == 4 else 45):
            d.add("trim" if t == 4 else "glow", gem(0.09, 0.26, 0.12).move(y=R).rot("x", a), pivot="RingPivot")
        d.point("RingPivot", (0, 0, 0))
    d.point("Core", (0.1, 0, 0)).point("Tip", (0, r, 0))
    return d


@family("vessel")
def vessel(t):
    """a cup of light, brimming"""
    d = base("vessel", t, "palm")
    d.info["view"] = "front"
    k = 0.92 + 0.06 * t
    n = {1: 8, 2: 8, 3: 8, 4: 8, 5: 6}[t]
    P = [(-0.44, 0.22), (-0.38, 0.24), (-0.34, 0.1), (-0.2, 0.06), (-0.12, 0.09), (-0.02, 0.3), (0.16, 0.4), (0.3, 0.38)] if t > 1 else [(-0.3, 0.2), (-0.24, 0.3), (0.0, 0.38), (0.2, 0.34)]
    d.add("blade", lathe([(y * k, r * k) for y, r in P], n), wear=wearing(t))
    top = P[-1][0] * k
    R = P[-1][1] * k
    d.add("trim", lathe([(top - 0.05, R * 1.02), (top, R * 1.12), (top + 0.05, R * 1.06), (top + 0.05, R * 0.9)], n), wear=None if t < 3 else 0.012)
    d.add("glow", lathe([(top + 0.03, R * 0.92), (top + 0.07, R * 0.6), (top + 0.1, 0.02)], n))
    if t >= 2:
        for s in (1, -1):
            h = tube(smooth([(s * R * 0.95, top - 0.06, 0), (s * R * 1.5, top - 0.02, 0), (s * R * 1.44, top - 0.3 * k, 0), (s * R * 0.72, top - 0.36 * k, 0)], 2), 0.035 + 0.003 * t, 5)
            d.add("trim", h)
    if t >= 3:
        for a in range(0, 360, 90):
            d.add("glow", gem(0.05, 0.16, 0.1).move(x=R * 1.0, y=top - 0.17 * k).rot("y", a + 45))
    if t >= 4:
        prongs(d, "trim", 6, [(R * 0.9, top - 0.02), (R * 1.15, top + 0.08), (R * 1.2, top + 0.2), (R * 1.0, top + 0.32 + 0.03 * t)], 0.12, 0.06, 30)
    d.pivot("Core", (0, top + 0.34, 0), spin=(0, 30, 0), bob=0.05, period=3.0)
    if t >= 2:
        d.add("glow", gem(0.13 + 0.015 * t, 0.26 + 0.03 * t, 0.13 + 0.015 * t, 5).move(y=top + 0.36), pivot="Core", wear={"w": 0.01, "tone": 1.0, "angle": 12, "least": 0.06})
    if t == 5:
        d.add("trim", hoop(0.32, 0.05, 0.03, 20, 0, 290, taper=True).rot("x", 14).move(y=top + 0.36), pivot="Core")
        d.add("glow", round__(gem(0.06, 0.16, 0.06).move(0.5, top + 0.36, 0), 3), pivot="Core")
    d.point("Core", (0, top + 0.36, 0)).point("Tip", (0, top + 0.5, 0))
    return d


@family("harp")
def harp(t):
    d = base("harp", t, "book")
    d.info["view"] = "face"
    k = 0.92 + 0.06 * t
    # the pillar, the neck's curve, the sounding board; strings of light between
    A, B, C = (-0.62 * k, -0.34 * k), (0.62 * k, -0.42 * k), (0.42 * k, 0.5 * k)
    d.add("wood" if t < 3 else "trim", tube([(0, *A), (0, 0, -0.42 * k), (0, *B)], [0.06, 0.05, 0.065], 6))
    neck = smooth([(0, *B), (0, 0.5 * k, -0.12 * k), (0, 0.4 * k, 0.12 * k), (0, 0.5 * k, 0.36 * k), (0, *C)], 2)
    d.add("wood" if t < 2 else "blade", horn(neck, [0.14] * (len(neck) - 1) + [0.1], [0.12] * len(neck), flat=0.5), wear=wearing(t))
    d.add("wood", horn([(0, *A), (0, -0.2 * k, 0.12 * k), (0, *C)], [0.13, 0.2, 0.11], [0.2, 0.17, 0.11], flat=0.5))
    n = 5 + t
    for i in range(n):
        u = (i + 0.8) / (n + 0.6)
        j = u * (len(neck) - 1)
        a = np.array(neck[int(j)]) + (np.array(neck[min(len(neck) - 1, int(j) + 1)]) - np.array(neck[int(j)])) * (j % 1)
        q = np.array([0, *A]) + (np.array([0, *C]) - np.array([0, *A])) * (0.06 + 0.86 * u)
        d.add("glow", tube([tuple(a), tuple(q)], 0.009 + 0.001 * t, 3))
    # the head of the pillar: a scroll, then a wing, then a wing of light
    if t >= 2:
        h = [(0, *B), (0, B[0] + 0.14, B[1] - 0.1), (0, B[0] + 0.12, B[1] - 0.26), (0, B[0] - 0.02, B[1] - 0.26)]
        d.add("trim", horn(h, [0.14, 0.13, 0.1, 0.004], [0.13, 0.11, 0.08, 0.004]), wear=None if t < 3 else 0.012)
    if t >= 3:
        for i in range(t - 1):
            L = (0.7 - 0.12 * i) * k
            a = math.radians(38 - 17 * i)
            b = np.array([B[0] - 0.04 - 0.13 * i, B[1] - 0.05])
            v, w = np.array([math.sin(a), -math.cos(a)]), np.array([math.cos(a), math.sin(a)])
            o = [tuple(b + w * 0.05), tuple(b + v * L * 0.6 + w * 0.08), tuple(b + v * L), tuple(b + v * L * 0.5 - w * 0.06), tuple(b - w * 0.04)]
            d.add("blade" if t < 5 else "trim", plate(o, 0.018, 0.045, 0.012).move(x=0.012 * i), wear={"to": "edge", "w": 0.01} if t < 5 else 0.01)
        d.add("glow", stone(B[0] - 0.02, B[1] + 0.02, 0.09, 0.06, 0.065, 0.04))
    if t >= 4:
        d.add("trim", horn([(0, *C), (0, C[0] + 0.06, C[1] + 0.14), (0, C[0] + 0.26, C[1] + 0.18)], [0.13, 0.1, 0.004], [0.1, 0.08, 0.004]))
        d.add("trim", lathe([(A[0] - 0.2, 0.004), (A[0] - 0.06, 0.1), (A[0] + 0.05, 0.08)], 6).move(z=A[1]), wear=0.011)
    if t == 5:
        d.pivot("RingPivot", (0, 0, 0), spin=(0, 22, 0), bob=0.05, period=4.0)
        d.add("glow", round__(gem(0.06, 0.18, 0.06).move(0.8, 0.2, 0), 4), pivot="RingPivot")
        d.point("RingPivot", (0, 0, 0))
    d.point("Core", (0, 0.05, 0)).point("Tip", (0, 0.7 * k, 0))
    return d


# ── things that hang from the fist (+Y runs down) ──────────────────────────────
@family("censer")
def censer(t):
    """a lantern on a ring and a short chain"""
    d = base("censer", t, "hang")
    d.info["view"] = "front"
    d.add("trim", hoop(0.16, 0.06, 0.05, 10, axis="z").move(y=0.06))
    d.pivot("Lamp", (0, 0.2, 0), sway=(7, 0, 7), period=2.8, level=(0, 1, 0))
    d.add("trim", chain([(0, 0.18, 0), (0, 0.5, 0)], 0.15, 0.022, 3, 6), pivot="Lamp")
    k = 0.92 + 0.06 * t
    n = {1: 4, 2: 4, 3: 6, 4: 6, 5: 8}[t]
    y0, h = 0.72, 0.66 * k
    r = 0.3 * k
    d.add("glow", lathe([(y0 + 0.04, r * 0.7), (y0 + h - 0.04, r * 0.76)], n).paint(lambda c, nn, tt: 1.0 if nn[0] > 0 else 0.8), pivot="Lamp")
    # (upside down here: the roof is at the small end of Y)
    roof = lathe([(y0 - 0.2 - 0.03 * t, 0.04), (y0 - 0.12, r * 0.6), (y0, r * 1.22), (y0 + 0.05, r * 1.18)], n)
    foot = lathe([(y0 + h - 0.05, r * 1.1), (y0 + h, r * 1.16), (y0 + h + 0.1, r * 0.8), (y0 + h + 0.14 + 0.05 * t, 0.03)], n)
    d.add("trim", roof + foot, pivot="Lamp", wear=None if t < 3 else 0.012)
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        d.add("trim", tube([(r * 0.96 * math.cos(a), y0, r * 0.96 * math.sin(a)), (r * 0.96 * math.cos(a), y0 + h, r * 0.96 * math.sin(a))], 0.03, 4), pivot="Lamp")
    if t >= 3:
        for y in (y0 + h * 0.3, y0 + h * 0.7) if t >= 4 else (y0 + h * 0.5,):
            d.add("trim", tube(ring_pts(r * 0.96, r * 0.96, y, n, 0.5), 0.02, 4, closed=True), pivot="Lamp")
    if t >= 4:
        d.add("trim", round__(horn([(r * 1.1, y0, 0), (r * 1.5, y0 + 0.02, 0), (r * 1.6, y0 - 0.2 - 0.02 * t, 0)], [0.12, 0.1, 0.004], [0.09, 0.07, 0.004]), n if t == 4 else 4, 180 / n), pivot="Lamp", wear=0.011)
        d.add("glow", gem(0.13, 0.24, 0.13).move(y=y0 + h + 0.42), pivot="Lamp")
    if t == 5:
        d.pivot("RingPivot", (0, y0 + h / 2, 0), spin=(0, 30, 0), bob=0.03, period=4.0)
        d.add("trim", hoop(r * 1.8, 0.07, 0.03, 24, 0, 160, taper=True).move(y=y0 + h / 2) + hoop(r * 1.8, 0.07, 0.03, 24, 180, 340, taper=True).move(y=y0 + h / 2), pivot="RingPivot")
        d.point("RingPivot", (0, y0 + h / 2, 0))
    d.point("Core", (0, y0 + h / 2, 0)).point("Tip", (0, y0 + h, 0))
    return d


@family("thurible")
def thurible(t):
    """a pierced bowl on three chains, smoke-lit from inside"""
    d = base("thurible", t, "hang")
    d.info["view"] = "front"
    d.add("trim", hoop(0.15, 0.06, 0.05, 10, axis="z").move(y=0.06))
    d.pivot("Lamp", (0, 0.2, 0), sway=(11, 0, 6), period=2.6, level=(0, 1, 0))
    d.add("trim", lathe([(0.2, 0.03), (0.26, 0.11), (0.3, 0.1)], 6), pivot="Lamp")
    k = 0.92 + 0.05 * t
    y = 1.02
    r = 0.3 * k
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.5
        d.add("trim", chain([(0.08 * math.cos(a), 0.3, 0.08 * math.sin(a)), (r * 0.98 * math.cos(a), y - 0.02, r * 0.98 * math.sin(a))], 0.13, 0.017, 3, 6), pivot="Lamp")
    n = 8
    d.add("blade", lathe([(y + 0.02, r), (y + 0.16 * k, r * 0.94), (y + 0.3 * k, r * 0.6), (y + 0.34 * k, r * 0.3), (y + 0.42 * k, r * 0.34), (y + 0.46 * k, r * 0.2)], n), pivot="Lamp", wear=wearing(t))
    lid = [(y - 0.36 * k, 0.03), (y - 0.3 * k, r * 0.22), (y - 0.2 * k, r * 0.6), (y - 0.04, r * 0.98)]
    if t < 3:
        d.add("blade", lathe(lid, n), pivot="Lamp", wear=wearing(t))
        for i in range(6):
            d.add("glow", stone(0, 0, 0.05, 0.035, 0.0, 0.02).move(x=r * 0.9).rot("z", 20).rot("y", 60 * i).move(y=y - 0.12), pivot="Lamp")
    else:
        d.add("glow", lathe([(y_, q * 0.86) for y_, q in lid], n), pivot="Lamp")
        for i in range(n):
            a = 2 * math.pi * (i + 0.5) / n
            d.add("trim", tube([(q * math.cos(a), y_, q * math.sin(a)) for y_, q in lid], 0.022, 3), pivot="Lamp")
        d.add("trim", tube(ring_pts(r * 0.62, r * 0.62, y - 0.19 * k, n, 0.5), 0.02, 3, closed=True), pivot="Lamp")
    d.add("trim", lathe([(y - 0.05, r * 1.04), (y, r * 1.12), (y + 0.05, r * 1.04)], n), pivot="Lamp", wear=None if t < 3 else 0.012)
    if t >= 4:
        d.add("trim", round__(horn([(r * 1.05, y, 0), (r * 1.4, y + 0.02, 0), (r * 1.46, y - 0.22, 0)], [0.12, 0.09, 0.004], [0.08, 0.06, 0.004]), 4 if t == 4 else 6), pivot="Lamp", wear=0.011)
        d.add("glow", gem(0.12, 0.3, 0.12).move(y=y + 0.62 * k), pivot="Lamp")
    if t == 5:
        d.pivot("RingPivot", (0, y, 0), spin=(0, -26, 0), bob=0.03, period=4.0)
        d.add("glow", round__(gem(0.07, 0.18, 0.07).move(r * 2.0, y, 0), 5), pivot="RingPivot")
    d.point("Core", (0, y, 0)).point("Tip", (0, y + 0.4, 0))
    return d


@family("bell")
def bell(t):
    """a handbell: the grip through the fist, the bell's mouth below"""
    d = base("bell", t, "hang")
    d.info["view"] = "front"
    d.info["rotgrip"] = True
    put_grip(d, t, -0.34, 0.34, 0.08)
    pommel(d, min(t, 3), -0.34, 0.09)
    k = 0.92 + 0.06 * t
    y = 0.36
    n = 10 if t < 4 else 8
    P = [(y, 0.09), (y + 0.06, 0.16 * k), (y + 0.16, 0.23 * k), (y + 0.42 * k, 0.28 * k), (y + 0.6 * k, 0.38 * k), (y + 0.7 * k, 0.45 * k)]
    d.add("trim" if t > 1 else "blade", lathe(P + [(y + 0.7 * k, 0.36 * k)], n), wear=None if t < 3 else {"w": 0.012, "angle": 24, "most": 40})
    for yy, r in ((y + 0.2, 0.25), (y + 0.52 * k, 0.345)):
        d.add("blade", lathe([(yy - 0.03, r * k * 1.02), (yy, r * k * 1.09), (yy + 0.03, r * k * 1.05)], n))
    d.pivot("Core", (0, y + 0.3, 0), sway=(12, 0, 9), period=1.8)
    d.add("glow" if t >= 3 else "blade", lathe([(y + 0.3, 0.02), (y + 0.64 * k, 0.02)], 5) + ico(0.09 * k, 0).move(y=y + 0.72 * k), pivot="Core")
    if t >= 3:
        for a in range(0, 360, 60):
            d.add("glow", gem(0.05, 0.17 * k, 0.09).rot("z", 10).move(x=0.3 * k, y=y + 0.37 * k).rot("y", a))
    if t >= 4:
        d.add("trim", round__(horn([(0.13, y + 0.04, 0), (0.34 * k, y + 0.02, 0), (0.42 * k, y - 0.18 - 0.02 * t, 0)], [0.13, 0.1, 0.004], [0.09, 0.07, 0.004]), 4), wear=0.011)
        for a in (0, 120, 240):
            d.pivot("Chime%d" % a, (0, y + 0.7 * k, 0), sway=(6, 0, 9), period=2.0 + a / 200)
            q = lathe([(0, 0.012), (0.12, 0.012), (0.13, 0.04), (0.28, 0.06)], 6).move(x=0.42 * k, y=y + 0.7 * k).rot("y", a)
            d.add("trim", q, pivot="Chime%d" % a)
    if t == 5:
        d.pivot("RingPivot", (0, y + 0.45 * k, 0), spin=(0, 24, 0), bob=0.03, period=4.0)
        d.add("trim", hoop(0.66 * k, 0.07, 0.03, 24, 0, 160, taper=True).move(y=y + 0.45 * k) + hoop(0.66 * k, 0.07, 0.03, 24, 180, 340, taper=True).move(y=y + 0.45 * k), pivot="RingPivot")
    d.point("Core", (0, y + 0.6 * k, 0)).point("Tip", (0, y + 0.8 * k, 0))
    return d


@family("beads")
def beads(t):
    """a loop of prayer beads over the fist, a great bead and a tassel at its foot"""
    d = base("beads", t, "hang")
    d.info["view"] = "front"
    d.pivot("Loop", (0, 0.0, 0), sway=(8, 0, 7), period=3.0, level=(0, 1, 0))
    k = 0.94 + 0.05 * t
    R, H = 0.36 * k, 0.62 * k
    n = 16
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        big = i % 4 == 0 and t >= 2
        r = (0.085 if not big else 0.11) * k
        p = (R * math.sin(a), H - H * math.cos(a) - 0.02, 0.05 * math.sin(2 * a))
        g = ico(r, 0 if t < 3 else 1) if not (big and t >= 4) else gem(r * 2, r * 2.6, r * 2, 6)
        d.add("glow" if big and t >= 3 else "trim" if big else "wood" if t < 3 else "blade", g.move(*p), pivot="Loop", wear=None)
    y = 2 * H + 0.12
    d.add("trim", lathe([(y - 0.06, 0.05), (y, 0.13 * k), (y + 0.09, 0.13 * k), (y + 0.15, 0.05)], 6), pivot="Loop", wear=None if t < 3 else 0.011)
    d.add("glow", ico(0.13 * k, 1 if t < 4 else 0).move(y=y + 0.26), pivot="Loop")
    if t >= 3:
        d.add("trim", star(4, 0.05, 0.12, 0.03, up=0.2).rot("y", 90).move(y=y + 0.26, z=0.0), pivot="Loop", wear=0.01)
    g = Geo()
    m = 5 if t < 3 else 7
    for i in range(m):
        a = 2 * math.pi * i / m
        g = g + tube([(0.03 * math.cos(a), y + 0.38, 0.03 * math.sin(a)), (0.08 * math.cos(a), y + 0.6, 0.08 * math.sin(a)), (0.07 * math.cos(a), y + 0.82, 0.07 * math.sin(a))], [0.016, 0.026, 0.018], 4)
    d.add("cloth", g.paint(lambda c, nn, tt: 0.8), pivot="Loop")
    if t >= 4:
        for s in (1, -1):
            o = [(y + 0.1, s * 0.1), (y - 0.02, s * 0.36), (y - 0.26, s * (0.46 + 0.05 * t)), (y - 0.12, s * 0.28), (y - 0.1, s * 0.12)]
            d.add("trim", plate(o, 0.018, 0.04, 0.015).rot("y", 90), pivot="Loop", wear=0.01)
    if t == 5:
        d.pivot("RingPivot", (0, H, 0), spin=(0, 24, 0), bob=0.03, period=4.0)
        d.add("glow", round__(gem(0.07, 0.2, 0.07).move(0.66, H, 0), 4), pivot="RingPivot")
    d.point("Core", (0, y + 0.26, 0)).point("Tip", (0, y + 0.8, 0))
    return d
