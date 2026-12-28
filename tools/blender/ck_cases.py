"""
THE WEAPON CASES (BitLeveling), what a monster was carrying: long boxes for arms, by rank, that stand on end and
open like a case, on a hinge along their side. In DESIGN SPACE they STAND: 4.6 to 5.4 studs high, the lid to +Z,
hinged on the left (-X), latched on the right. ck_core.py says how they are written, ck_pack.py packs them.
Told apart by their outline: a crate of slats, a hide case with round ends, a steel one with cut corners, a
coffin's shape with horns, a gilded one under an arch, and one like a great sword with its guard out.
"""
import math

import numpy as np

from ck_core import B, Chest, Geo, both, gem, horn, lathe, loft, planks, rivet

ALL = {}


def case(fn):
    ALL[fn.__name__] = fn
    return fn


def inset(P, d):
    """a convex outline (x, y) drawn in by d"""
    P = np.array(P, float)
    n = len(P)
    ccw = sum(P[i][0] * P[(i + 1) % n][1] - P[(i + 1) % n][0] * P[i][1] for i in range(n)) > 0
    L = []
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]
        u = (b - a) / max(1e-9, np.linalg.norm(b - a))
        m = np.array([-u[1], u[0]]) * (1 if ccw else -1)
        L.append((a + m * d, u))
    out = []
    for i in range(n):
        (p, u), (q, v) = L[i - 1], L[i]
        D = u[0] * v[1] - u[1] * v[0]
        out.append(p + u * (((q - p)[0] * v[1] - (q - p)[1] * v[0]) / D) if abs(D) > 1e-6 else q)
    return np.array(out)


def ring(P, z):
    return [[float(p[0]), float(p[1]), z] for p in P]


def tray(P, z, wall=0.12, deep=0.3, bevel=0.1):
    """half a case: an outline (x, y), z thick behind the plane z = 0, hollow from the front -> outside, hollow"""
    out = loft([ring(inset(P, bevel), -z), ring(P, -z + bevel), ring(P, 0), ring(inset(P, wall), 0)], cap1=False)
    g = loft([ring(inset(P, wall), 0), ring(inset(P, wall + 0.03), -deep)], cap0=False)
    return out, Geo(g.v, [q[::-1] for q in g.f], g.t)


def turned(g):
    return g.scale(1, 1, -1)


def band(P, z0, z1, e, w=0.0):
    """a rim round an outline, standing e out of it, from z0 to z1"""
    o, i = inset(P, -e), inset(P, 0.03 + w)
    return loft([ring(i, z0), ring(o, z0), ring(o, z1), ring(i, z1)], cap0=False, cap1=False)


def halves(c, P, z, shell="shell", trim=None, rim=0.05, wall=0.13, deep=0.34):
    a, b = tray(P, z, wall, deep)
    c.add("base", shell, a)
    c.add("base", "lining", b)
    c.add("lid", shell, turned(a).move(0, 0, 0.02))
    c.add("lid", "lining", turned(b).move(0, 0, 0.02))
    if trim:
        c.add("base", trim, band(P, -0.15, 0.0, rim), wear=dict(w=0.03, least=0.4, most=10))
        c.add("lid", trim, band(P, 0.02, 0.17, rim), wear=dict(w=0.03, least=0.4, most=10))


def begin(id, w, h, d, **o):
    c = Chest(id, **dict(dict(open=118, bw=w + 0.1, bh=h, bd=d + 0.1, by=0.0, case=1), **o))
    c.ink("lining", (86, 30, 40))
    c.joint("lid", (-w / 2 + 0.02, h / 2, 0.02))
    c.move("lid", 0.26, 0.92, turn=(0, 1, 0, -118))
    c.mark("mouth", (0, h * 0.5, 0.05))
    c.mark("glint", (w * 0.4, h * 0.6, d * 0.5))
    return c


def latches(c, ys, x, ink, z=0.3, w=0.26, h=0.3):
    """each is thrown open in turn, before the lid moves"""
    for i, y in enumerate(ys):
        j = "latch%d" % (i + 1)
        c.joint(j, (x + 0.06, y, -0.1))
        c.add(j, ink, B(0.1, h, 0.44, x + 0.08, y, 0.02, 0.03) + B(0.16, h * 0.55, 0.12, x + 0.1, y, 0.24, 0.03), wear=dict(w=0.025, least=0.3, most=6))
        c.add("base", ink, B(0.08, h * 1.5, 0.2, x + 0.05, y, -0.2, 0.02))
        c.add("lid", ink, B(0.08, h * 1.5, 0.14, x + 0.04, y, 0.26, 0.02))
        c.move(j, 0.02 + 0.06 * i, 0.12 + 0.06 * i, turn=(0, 1, 0, 105))
        c.pb(j, ink, 0.14, h, 0.46, x + 0.08, y, 0.04)


def handle(c, x, y, L, ink, grip=None):
    """on the side that is up when it is carried: the latches' side"""
    c.add("base", ink, B(0.36, 0.16, 0.16, x + 0.14, y + L / 2, -0.24, 0.03) + B(0.36, 0.16, 0.16, x + 0.14, y - L / 2, -0.24, 0.03))
    c.add("base", grip or ink, B(0.15, L + 0.1, 0.2, x + 0.34, y, -0.24, 0.05))
    c.pb("base", grip or ink, 0.16, L + 0.2, 0.2, x + 0.33, y, -0.24)


def hold(c, h, y=None, k=1.0):
    """what holds the weapon, seen when it stands open: two forks and the long hollow it lay in"""
    y = h / 2 if y is None else y
    c.ink("hollow", (44, 16, 24))
    c.add("base", "hollow", B(0.44 * k, h * 0.76, 0.03, 0, y, -0.31, 0) + B(0.9 * k, 0.3, 0.03, 0, y - h * 0.2, -0.305, 0))
    c.pb("base", "hollow", 0.44 * k, h * 0.76, 0.05, 0, y, 0.0)


def plain_halves(c, x0, x1, y0, y1, z, shell="shell", tone=1.0):
    w, h, x, y = x1 - x0, y1 - y0, (x0 + x1) / 2, (y0 + y1) / 2
    c.pb("base", shell, w, h, z, x, y, -z / 2, tone=tone)
    c.pb("lid", shell, w, h, z, x, y, z / 2 + 0.02, tone=tone)
    c.pb("base", "lining", w - 0.2, h - 0.2, 0.04, x, y, 0.0)
    c.pb("lid", "lining", w - 0.2, h - 0.2, 0.04, x, y, 0.02)


@case
def case1():
    """E: a crate of slats, nailed, two boards round it and a rope to carry it by"""
    w, h, z = 1.7, 4.5, 0.44
    c = begin("case1", w, h, 2 * z, most=24)
    c.ink("shell", (166, 120, 76)).ink("trim", (112, 78, 48), slot="trim").ink("iron", (92, 96, 106), "metal").ink("rope", (198, 174, 124))
    c.inks["lining"]["rgb"] = (92, 70, 48)
    for f, j in ((-1, "base"), (1, "lid")):
        for i, (x, s) in enumerate(planks(3, -w / 2, w / 2, 0.05)):
            c.add(j, "shell", B(s, h - 0.12 - 0.1 * (i % 2), 0.1, x, h / 2, f * (z - 0.05), 0.02), tone=[1.0, 0.84, 0.94][(i + (f > 0)) % 3])
        c.add(j, "shell", both(B(0.12, h, z - 0.05, w / 2 - 0.06, h / 2, f * z / 2, 0.02)) + B(w, 0.12, z - 0.05, 0, 0.06, f * z / 2, 0.02) + B(w, 0.12, z - 0.05, 0, h - 0.06, f * z / 2, 0.02), tone=0.8)
        for y in (0.9, h - 0.9):
            c.add(j, "trim", B(w + 0.14, 0.4, 0.1, 0, y, f * (z + 0.05), 0.03) + both(B(0.1, 0.4, z, w / 2 + 0.05, y, f * z / 2, 0.03)), wear=dict(w=0.03, least=0.5, most=8))
            for x in (-0.6, 0, 0.6):
                c.add(j, "iron", rivet((x, y, f * (z + 0.1)), (0, 0, f), r=0.065))
        c.add(j, "lining", B(w - 0.2, h - 0.2, 0.03, 0, h / 2, f * (z - 0.12), 0))
    c.add("lid", "trim", B(0.36, h * 0.6, 0.1, 0, h / 2, z + 0.05, 0.03, rot=[("z", 17)]), wear=dict(w=0.03, least=0.5, most=4))
    latches(c, (1.5, 3.0), w / 2, "iron")
    c.add("base", "rope", horn([(w / 2 + 0.02, 1.7, -0.2), (w / 2 + 0.42, 1.95, -0.22), (w / 2 + 0.5, 2.25, -0.22), (w / 2 + 0.42, 2.55, -0.22), (w / 2 + 0.02, 2.8, -0.2)], [0.14] * 5, 0.14, 0.1))
    plain_halves(c, -w / 2, w / 2, 0, h, z)
    for f, j in ((-1, "base"), (1, "lid")):
        for y in (0.9, h - 0.9):
            c.pb(j, "trim", w + 0.14, 0.4, z + 0.08, 0, y, f * (z / 2 + 0.07))
    c.pb("lid", "trim", 0.36, h * 0.62, 0.1, 0, h / 2, z + 0.05, rot=[("z", 17)])
    c.pc("base", "rope", 1.1, 0.14, w / 2 + 0.4, 2.25, -0.22, "y")
    hold(c, h)
    return c


@case
def case2():
    """D: a case of hide with round ends, two belts with buckles, a stitched handle"""
    w, h, z = 1.6, 4.7, 0.46
    c = begin("case2", w, h, 2 * z, most=26)
    c.ink("shell", (126, 78, 50)).ink("trim", (62, 42, 36), slot="trim").ink("brass", (212, 170, 92), "metal")
    P = []
    for cy, a0 in ((0.62, 180), (h - 0.72, 0)):
        for i in range(6):
            a = math.radians(a0 + 180 * i / 5)
            P.append((w / 2 * math.cos(a), cy + (0.62 if a0 else 0.72) * math.sin(a)))
    halves(c, P, z, trim="trim", rim=0.045)
    for y in (1.25, h - 1.35):
        for f, j in ((-1, "base"), (1, "lid")):
            c.add(j, "trim", B(w + 0.1, 0.26, 0.07, 0, y, f * (z + 0.02), 0.02) + both(B(0.07, 0.26, z, w / 2 + 0.04, y, f * z / 2, 0.02)))
            c.pb(j, "trim", w + 0.12, 0.26, z + 0.06, 0, y, f * (z / 2 + 0.05))
        c.add("lid", "brass", B(0.36, 0.4, 0.06, 0.28, y, z + 0.07, 0.03) , wear=dict(w=0.03, least=0.3, most=4))
        c.pb("lid", "brass", 0.36, 0.4, 0.08, 0.28, y, z + 0.08)
        for k in (-0.5, 0.0):
            c.add("lid", "brass", rivet((k - 0.1, y, z + 0.055), r=0.045))
    # corner leathers, stitched
    for cy, s in ((0.62, -1), (h - 0.72, 1)):
        c.add("lid", "trim", loft([ring([(-0.5, cy + s * 0.52), (0.5, cy + s * 0.52), (0.3, cy + s * 0.06), (0, cy - s * 0.1), (-0.3, cy + s * 0.06)], z), ring([(-0.42, cy + s * 0.48), (0.42, cy + s * 0.48), (0.26, cy + s * 0.1), (0, cy - s * 0.02), (-0.26, cy + s * 0.1)], z + 0.06)]))
    latches(c, (1.25, h - 1.35), w / 2, "brass", h=0.24)
    handle(c, w / 2, 2.3, 0.8, "brass", "trim")
    plain_halves(c, -w / 2, w / 2, 0.55, h - 0.65, z)
    for f, j in ((-1, "base"), (1, "lid")):
        c.pc(j, "shell", z, w, 0, 0.66, f * (z / 2 + 0.01), "z", tone=0.96)
        c.pc(j, "shell", z, w, 0, h - 0.76, f * (z / 2 + 0.01), "z", tone=1.04)
    hold(c, h - 0.6, h / 2)
    return c


@case
def case3():
    """C: the Association's steel: cut corners, ribs pressed into the lid, guards on every corner, three latches"""
    w, h, z = 1.8, 4.9, 0.46
    c = begin("case3", w, h, 2 * z, most=30)
    c.ink("shell", (74, 92, 124), "metal").ink("trim", (186, 198, 216), "metal", slot="trim").ink("rib", (96, 118, 154), "metal").ink("glow", (110, 180, 255), "glow", slot="gem")
    c.inks["lining"]["rgb"] = (34, 40, 58)
    k = 0.34
    P = [(-w / 2 + k, 0), (w / 2 - k, 0), (w / 2, k), (w / 2, h - k), (w / 2 - k, h), (-w / 2 + k, h), (-w / 2, h - k), (-w / 2, k)]
    halves(c, P, z, trim="trim")
    for x in (-0.44, 0, 0.44):
        for f, j in ((-1, "base"), (1, "lid")):
            y0, y1 = (0.8, h - 0.8) if x else (0.8, h - 2.4)
            c.add(j, "rib", B(0.22, y1 - y0, 0.08, x, (y0 + y1) / 2, f * (z + 0.02), 0.04))
            if f > 0:
                c.pb(j, "rib", 0.22, y1 - y0, 0.1, x, (y0 + y1) / 2, f * (z + 0.02))
    for f, j in ((-1, "base"), (1, "lid")):
        for y, s in ((0, 1), (h, -1)):
            g = loft([ring([(w / 2 + 0.07, y + s * 0.72), (w / 2 + 0.07, y + s * 0.3), (w / 2 - 0.3, y - s * 0.07), (w / 2 - 0.72, y - s * 0.07), (w / 2 - 0.5, y + s * 0.5)], q) for q in (0.03, z + 0.06)])
            g = g if f > 0 else turned(g)
            c.add(j, "trim", both(g), wear=dict(w=0.03, least=0.4, most=6))
            c.pb(j, "trim", 0.42, 0.66, z + 0.06, w / 2 - 0.2, y + s * 0.3, f * (z / 2 + 0.05), rot=[("z", -45 * s)], mirror=True)
    # a plate with a light in it: what rank it is
    c.add("lid", "trim", B(0.5, 0.86, 0.1, 0, h - 1.42, z + 0.05, 0.05), wear=dict(w=0.03, least=0.3, most=4))
    c.add("lid", "glow", gem(0.24, 0.46, 0.12, 6).move(0, h - 1.42, z + 0.12))
    c.pb("lid", "trim", 0.5, 0.86, 0.14, 0, h - 1.42, z + 0.05)
    c.pb("lid", "glow", 0.2, 0.2, 0.1, 0, h - 1.42, z + 0.1, rot=[("z", 45)])
    latches(c, (1.1, 2.45, 3.8), w / 2, "trim")
    handle(c, w / 2 + 0.04, 1.78, 0.6, "trim", "rib")
    plain_halves(c, -w / 2, w / 2, k * 0.8, h - k * 0.8, z)
    for f, j in ((-1, "base"), (1, "lid")):
        c.pb(j, "shell", w - 2 * k, h, z, 0, h / 2, f * (z / 2 + 0.01))
    hold(c, h)
    return c


@case
def case4():
    """B: a coffin for a blade: wide at the shoulders, black steel, a horn on each, a violet eye for a lock"""
    w, h, z = 2.0, 5.0, 0.48
    c = begin("case4", w, h, 2 * z, most=34)
    c.ink("shell", (56, 58, 84), "metal").ink("trim", (164, 170, 206), "metal", slot="trim").ink("plate", (92, 92, 130), "metal").ink("glow", (176, 120, 255), "glow", slot="gem")
    c.inks["lining"]["rgb"] = (74, 40, 112)
    P = [(-0.56, 0), (0.56, 0), (w / 2, h - 1.35), (0.62, h), (-0.62, h), (-w / 2, h - 1.35)]
    halves(c, P, z, trim="trim")
    for f, j in ((-1, "base"), (1, "lid")):
        q = inset(P, 0.3)
        g = loft([ring(q, z - 0.02), ring(q, z + 0.05), ring(inset(P, 0.42), z + 0.12)], cap0=False)
        c.add(j, "plate", g if f > 0 else turned(g), wear=dict(w=0.03, least=0.3, most=8))
    # a rib down its middle, and the eye
    c.add("lid", "trim", loft([ring([(-0.14, 0.5), (0.14, 0.5), (0.2, h - 1.6), (0, h - 1.2), (-0.2, h - 1.6)], z + 0.1), ring([(-0.03, 0.62), (0.03, 0.62), (0.05, h - 1.66), (0, h - 1.4), (-0.05, h - 1.66)], z + 0.22)]))
    c.add("lid", "trim", lathe([(0, 0.4), (0.12, 0.36), (0.16, 0.24)], 8).rot("x", 90).move(0, h - 1.35, z + 0.08), wear=dict(w=0.03, least=0.3, most=8))
    c.add("lid", "glow", gem(0.3, 0.56, 0.22, 6).move(0, h - 1.35, z + 0.24))
    for s in (1, -1):
        for f, j in ((-1, "base"), (1, "lid")):
            c.add(j, "trim", horn([(s * (w / 2 - 0.03), h - 1.62, f * 0.24), (s * (w / 2 + 0.2), h - 1.24, f * 0.26), (s * (w / 2 + 0.36), h - 0.66, f * 0.26), (s * (w / 2 + 0.2), h - 0.1, f * 0.24)], [0.3, 0.4, 0.26, 0.04], 0.22, 0.3), wear=dict(w=0.03, least=0.3, most=6))
            c.pw(j, "trim", 0.24, 1.3, 0.42, s * (w / 2 + 0.12), h - 0.72, f * 0.26, rot=[("y", 90 * s), ("z", -8 * s)])
    latches(c, (1.3, 2.7), 0.72, "trim")
    c.info["bw"] = w
    # plain: two leaning sides and a block between them, a roof of two wedges
    for f, j in ((-1, "base"), (1, "lid")):
        zz = f * (z / 2 + 0.01)
        c.pb(j, "shell", 1.16, h, z, 0, h / 2, zz)
        c.pw(j, "shell", z, h - 1.35, w / 2 - 0.56, 0.56 + (w / 2 - 0.56) / 2, (h - 1.35) / 2, zz, rot=[("x", 180), ("y", 90)], mirror=True)
        c.pw(j, "shell", z, 1.35, w / 2 - 0.58, 0.58 + (w / 2 - 0.58) / 2, h - 1.35 / 2, zz, rot=[("y", -90)], mirror=True)
        c.pb(j, "lining", 1.0, h - 0.3, 0.04, 0, h / 2, 0.0 if f < 0 else 0.02)
    c.pb("lid", "plate", 0.8, h - 0.9, 0.1, 0, h / 2, z + 0.05)
    c.pb("lid", "trim", 0.22, h - 1.9, 0.14, 0, 0.5 + (h - 1.9) / 2, z + 0.13)
    c.pc("lid", "trim", 0.16, 0.8, 0, h - 1.35, z + 0.12, "z")
    c.pb("lid", "glow", 0.26, 0.26, 0.16, 0, h - 1.35, z + 0.2, rot=[("z", 45)])
    c.pb("base", "trim", 1.3, 0.14, 2 * z + 0.12, 0, 0.07, 0)
    hold(c, h, k=0.9)
    return c


@case
def case5():
    """A: gold on dark blue: a pillar on either side, an arch over it, the sun for a lock"""
    w, h, z = 1.9, 5.2, 0.48
    c = begin("case5", w, h, 2 * z, most=36)
    c.ink("shell", (38, 52, 108)).ink("gold", (240, 192, 84), "metal").ink("pale", (250, 226, 160), "metal").ink("glow", (255, 186, 80), "glow", slot="gem")
    c.inks["lining"]["rgb"] = (128, 34, 50)
    top = h - 0.35
    P = [(-w / 2, 0.24), (w / 2, 0.24)] + [(w / 2 * math.cos(math.radians(a)), top - 0.95 + 0.95 * math.sin(math.radians(a))) for a in range(0, 181, 30)]
    halves(c, P, z, trim="gold", rim=0.06)
    for f, j in ((-1, "base"), (1, "lid")):
        # its foot, the pillars, their heads
        c.add(j, "gold", B(w + 0.36, 0.26, z + 0.1, 0, 0.13, f * (z / 2 + 0.06), 0.05), wear=dict(w=0.03, least=0.3, most=6))
        c.pb(j, "gold", w + 0.36, 0.26, z + 0.1, 0, 0.13, f * (z / 2 + 0.06))
        c.add(j, "pale", both(lathe([(0.26, 0.2), (0.4, 0.14), (0.5, 0.115), (top - 1.2, 0.1), (top - 1.1, 0.17), (top - 0.94, 0.2), (top - 0.9, 0.12)], 8).move(w / 2 - 0.02, 0, f * (z + 0.02))))
        c.pc(j, "pale", top - 1.4, 0.24, w / 2 - 0.02, (top - 1.4) / 2 + 0.3, f * (z + 0.02), "y", mirror=True)
        c.pb(j, "gold", 0.4, 0.24, 0.36, w / 2 - 0.02, top - 1.0, f * (z + 0.0), mirror=True)
    # the sun, its rays over the lid
    y = h - 1.75
    c.add("lid", "gold", lathe([(0, 0.42), (0.08, 0.42), (0.14, 0.3)], 12).rot("x", 90).move(0, y, z + 0.02), wear=dict(w=0.03, least=0.3, most=12))
    c.add("lid", "glow", gem(0.34, 0.34, 0.2, 8).move(0, y, z + 0.18))
    for i in range(12):
        L = 0.42 if i % 2 == 0 else 0.26
        c.add("lid", "gold", B(0.09, L, 0.05, 0, 0.44 + L / 2, 0, 0.0, top=(0.1, 1)).rot("z", 30 * i).move(0, y, z + 0.05))
    c.pc("lid", "gold", 0.14, 0.84, 0, y, z + 0.06, "z")
    for i in range(4):
        c.pb("lid", "gold", 0.12, 1.66, 0.06, 0, y, z + 0.04, rot=[("z", 45 * i)])
    c.pb("lid", "glow", 0.24, 0.24, 0.12, 0, y, z + 0.14, rot=[("z", 45)])
    # a vine of gold below it
    c.add("lid", "gold", B(0.1, 1.9, 0.06, 0, 1.45, z + 0.03, 0.0) + both(join_leaves()).move(0, 0, z + 0.03))
    c.pb("lid", "gold", 0.12, 1.9, 0.08, 0, 1.45, z + 0.03)
    # what stands on the arch
    c.add("base", "gold", gem(0.34, 0.8, 0.3, 6, 0.35).move(0, h - 0.02, -0.1))
    c.spike("base", "gold", (0, h - 0.34, -0.1), 0.34, 0.7, 0.3)
    c.add("base", "gold", both(horn([(0.3, top - 0.1, -0.14), (0.62, top + 0.02, -0.14), (0.86, top + 0.3, -0.14)], [0.24, 0.2, 0.04], 0.16, 0.3)))
    latches(c, (1.3, 2.9), w / 2 + 0.05, "gold")
    plain_halves(c, -w / 2, w / 2, 0.24, top - 0.9, z)
    for f, j in ((-1, "base"), (1, "lid")):
        c.pc(j, "shell", z, w, 0, top - 0.95, f * (z / 2 + 0.01), "z")
        c.pc(j, "gold", 0.12, w + 0.12, 0, top - 0.95, f * 0.1, "z")
    hold(c, h - 0.6, h / 2)
    return c


def join_leaves():
    g = None
    for i, y in enumerate((0.8, 1.25, 1.7, 2.15)):
        q = gem(0.16, 0.5, 0.05, 4, 0.4).rot("z", -58 if i % 2 else -50).move(0.24, y, 0)
        g = q if g is None else g + q
    return g


@case
def case6():
    """S: like the sword it holds: a long black body, the guard out to both sides, wings of red glass, a crown"""
    w, h, z = 1.5, 5.6, 0.5
    c = begin("case6", w, h, 2 * z, most=40)
    c.ink("shell", (50, 42, 64), "metal").ink("trim", (232, 196, 116), "metal").ink("plate", (92, 72, 104), "metal").ink("gem", (255, 92, 96), "glass", slot="gem", clear=0.15).ink("glow", (255, 92, 96), "glow", slot="gem")
    c.inks["lining"]["rgb"] = (132, 24, 44)
    g0 = 3.55  # (the guard's height)
    P = [(0, 0), (w / 2 - 0.1, 0.85), (w / 2, g0), (w / 2 - 0.12, h - 0.55), (0.3, h), (-0.3, h), (-w / 2 + 0.12, h - 0.55), (-w / 2, g0), (-w / 2 + 0.1, 0.85)]
    halves(c, P, z, trim="trim", rim=0.05)
    # it stands on two claws: its point only just touches the floor
    c.add("base", "trim", both(horn([(0.6, 1.05, -0.24), (0.8, 0.5, -0.24), (0.66, 0.02, -0.24)], [0.36, 0.3, 0.12], 0.3, 0.3)) + horn([(0, 0.8, -0.44), (0, 0.4, -0.74), (0, 0.02, -0.7)], [0.36, 0.28, 0.12], 0.3, 0.3))
    for f, j in ((-1, "base"), (1, "lid")):
        zz = f * 0.27
        # the guard, bent down at its ends like a beak
        c.add(j, "trim", both(horn([(w / 2 - 0.04, g0, zz), (w / 2 + 0.42, g0 + 0.06, zz), (w / 2 + 0.86, g0 - 0.14, zz), (w / 2 + 1.02, g0 - 0.6, zz)], [0.6, 0.46, 0.32, 0.05], 0.4, 0.3)), wear=dict(w=0.03, least=0.3, most=10))
        c.pb(j, "trim", 0.86, 0.46, 0.42, w / 2 + 0.24, g0 + 0.02, zz, mirror=True)
        c.pw(j, "trim", 0.4, 0.8, 0.44, w / 2 + 0.82, g0 - 0.2, zz, rot=[("x", 180), ("y", -90)], mirror=True)
        # wings of glass behind it
        for i, (L, a) in enumerate(((1.9, 20), (1.5, 38), (1.05, 58))):
            q = gem(0.36, L, 0.12, 4, 0.36).move(0, L / 2, 0).rot("z", -a).move(w / 2 + 0.02, g0 + 0.2 - 0.12 * i, f * 0.2)
            c.add(j, "gem", both(q))
            c.pb(j, "gem", 0.26, L * 0.8, 0.1, w / 2 - 0.1 + math.sin(math.radians(a)) * L * 0.46, g0 + 0.2 - 0.12 * i + math.cos(math.radians(a)) * L * 0.46, f * 0.2, rot=[("z", -a)], mirror=True)
    # the blade down its lid
    c.add("lid", "plate", loft([ring([(0, 0.34), (0.34, 1.0), (0.4, g0 - 0.3), (-0.4, g0 - 0.3), (-0.34, 1.0)], z), ring([(0, 0.52), (0.26, 1.06), (0.3, g0 - 0.36), (-0.3, g0 - 0.36), (-0.26, 1.06)], z + 0.09)]))
    c.add("lid", "trim", loft([ring([(0, 0.7), (0.12, 1.1), (0.16, g0 - 0.3), (-0.16, g0 - 0.3), (-0.12, 1.1)], z + 0.08), ring([(0, 0.9), (0.02, 1.2), (0.03, g0 - 0.4), (-0.03, g0 - 0.4), (-0.02, 1.2)], z + 0.2)]))
    c.add("lid", "trim", B(w + 0.1, 0.34, 0.16, 0, g0, z + 0.06, 0.05), wear=dict(w=0.03, least=0.3, most=6))
    c.add("lid", "trim", lathe([(0, 0.4), (0.12, 0.38), (0.18, 0.26)], 8).rot("x", 90).move(0, g0, z + 0.06), wear=dict(w=0.03, least=0.3, most=8))
    c.add("lid", "glow", gem(0.36, 0.62, 0.26, 6).move(0, g0, z + 0.26))
    c.add("lid", "plate", loft([ring([(-0.26, g0 + 0.5), (0.26, g0 + 0.5), (0.34, h - 0.62), (0, h - 0.3), (-0.34, h - 0.62)], z), ring([(-0.18, g0 + 0.58), (0.18, g0 + 0.58), (0.24, h - 0.68), (0, h - 0.44), (-0.24, h - 0.68)], z + 0.08)]))
    # the crown
    for i, (x, L) in enumerate(((0.0, 0.8), (0.26, 0.6), (-0.26, 0.6))):
        c.add("base", "trim", gem(0.2, L, 0.18, 4, 0.3).rot("z", -x * 60).move(x, h + L * 0.3, -0.2))
        c.spike("base", "trim", (x, h - 0.1, -0.2), 0.22, L * 0.8, 0.18, rot=[("z", -x * 60)])
    latches(c, (1.5, 2.7), w / 2 - 0.04, "trim")
    for f, j in ((-1, "base"), (1, "lid")):
        zz = f * (z / 2 + 0.01)
        c.pb(j, "shell", w - 0.12, h - 1.5, z, 0, 0.9 + (h - 1.5) / 2, zz)
        c.pw(j, "shell", z, 0.92, w / 2 - 0.06, (w / 2 - 0.06) / 2, 0.45, zz, rot=[("x", 180), ("y", 90)], mirror=True)
        c.pb(j, "shell", 0.62, 0.62, z, 0, h - 0.31, zz)
        c.pw(j, "shell", z, 0.62, 0.38, 0.31 + 0.19, h - 0.31, zz, rot=[("y", -90)], mirror=True)
        c.pb(j, "lining", w - 0.36, h - 1.7, 0.04, 0, 0.95 + (h - 1.5) / 2, 0.0 if f < 0 else 0.02)
    c.pb("lid", "plate", 0.7, g0 - 1.2, 0.12, 0, 0.9 + (g0 - 1.2) / 2, z + 0.05)
    c.pb("lid", "trim", 0.22, g0 - 1.2, 0.16, 0, 0.9 + (g0 - 1.2) / 2, z + 0.1)
    c.pb("lid", "trim", w + 0.1, 0.34, 0.18, 0, g0, z + 0.07)
    c.pc("lid", "trim", 0.18, 0.8, 0, g0, z + 0.12, "z")
    c.pb("lid", "glow", 0.3, 0.3, 0.18, 0, g0, z + 0.2, rot=[("z", 45)])
    c.pb("base", "trim", 0.24, 0.9, 0.3, 0.6, 0.45, -0.24, rot=[("z", 14)], mirror=True)
    c.pb("base", "trim", 0.24, 0.8, 0.26, 0, 0.4, -0.6, rot=[("x", 8)])
    hold(c, h - 1.2, h / 2 + 0.1)
    return c
