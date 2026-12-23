"""
WEAPON KIT, EVERY WEAPON (BitLeveling): each weapon in Hunter/Weapons and WeaponsMore modelled as
itself: its own blade or head, from its name, its element and its grade. Grips, pommels and other
small parts are shared (wk_families); outlines are not (tests/weapon_kit_check compares them).

    @w("crane_hook", "hookswords", 4)        id, family (how it's held), tier (1 plain .. 5 awakened)
    def _(d): ...                            adds to a Design that has the family's hold and colours

The designs are in wk_each_s.py, _a, _b, _c, _d, _e. Look: weapons_kit.py each s   (or ids...)
Space: +Y to the tip, -Z the edge, X the thin way; outlines are lists of (y, z).
"""

import math
import random

from wk_core import *  # noqa: F401,F403
import wk_families as F
from wk_families import base, both_hands, collar, chain, crescent_blade, fist_shell, haft, pommel, points, prongs, put_grip, ring_set, round__, shaft, shell, shield_back, stone, sym, tassel, wearing, tube  # noqa: F401

EACH = {}
TIER = {}
_SK = {}


def _skeleton(fam, t):
    k = (fam, t)
    if k not in _SK:
        s = F.FAMILY[fam](t)
        _SK[k] = (s.hold, s.both or fam in F.BOTH, dict(s.info))
    return _SK[k]


def w(id, fam, t=5, **info):
    def put(fn):
        def make():
            hold, both, inf = _skeleton(fam, t)
            d = base(id, t, info.get("hold", hold), both)
            d.id = id
            d.seed = random.Random(id)
            d.info.update(inf)
            d.info.update({k: v for k, v in info.items() if k != "hold"})
            fn(d)
            if d.info.get("mirror"):
                both_hands(d)
            if d.info.pop("turn", None):  # (made facing the side: turned to face ahead)
                for g in d.groups.values():
                    g.v = [[p[2], p[1], -p[0]] for p in g.v]
                d.points = {k: (lb, (p[2], p[1], -p[0])) for k, (lb, p) in d.points.items()}
                d.info["flat"] = "z"
            if "Tip" not in d.points:
                ys = [p[1] for g in d.groups.values() for p in g.v]
                points(d, max(ys) * 0.4, max(ys))
            return d

        assert id not in EACH, id
        EACH[id] = make
        TIER[id] = t
        return fn

    return put


# ── outlines ──────────────────────────────────────────────────────────────────
def S(*half):
    """both sides from one: (y, z >= 0) from the foot up to the tip"""
    return sym(list(half))


def M(o):
    return [(y, -z) for y, z in o][::-1]


def Q(o, dy=0, dz=0, k=1.0, kz=None, turn=0):
    """an outline moved, scaled, turned (degrees, +Y toward +Z)"""
    a = math.radians(turn)
    kz = k if kz is None else kz
    return [((y * k) * math.cos(a) - (z * kz) * math.sin(a) + dy, (y * k) * math.sin(a) + (z * kz) * math.cos(a) + dz) for y, z in o]


def A(cy, cz, r, a0, a1, n=8, rz=None):
    """points of an arc: 0 = +Y, 90 = +Z"""
    rz = r if rz is None else rz
    return [(cy + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cz + rz * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def C(*pts, n=2):
    return smooth(list(pts), n)


def ST(path, hw):
    """the outline of a strip along `path`, `hw` half as wide at each point (a number, or a list); a
    width of 0 comes to a point"""
    P = [np.array(p, float) for p in path]
    m = len(P)
    if not isinstance(hw, (list, tuple)):
        hw = [hw] * m
    if len(hw) != m:
        hw = [float(np.interp(i / (m - 1), np.linspace(0, 1, len(hw)), hw)) for i in range(m)]
    a, b = [], []
    for i in range(m):
        t = P[min(i + 1, m - 1)] - P[max(i - 1, 0)]
        t /= max(1e-9, np.linalg.norm(t))
        n = np.array([-t[1], t[0]])
        a.append(tuple(P[i] + n * hw[i]))
        if hw[i] > 1e-4:
            b.append(tuple(P[i] - n * hw[i]))
    return a + b[::-1]


def NG(n, r, cy=0, cz=0, turn=0, rz=None):
    """a regular polygon"""
    rz = r if rz is None else rz
    return [(cy + r * math.cos(2 * math.pi * i / n + math.radians(turn)), cz + rz * math.sin(2 * math.pi * i / n + math.radians(turn))) for i in range(n)]


def STAR(n, r0, r1, cy=0, cz=0, turn=0, lean=0.0):
    """an n-pointed star: r1 the points, r0 the notches; lean swirls it"""
    o = []
    for i in range(n):
        a = 2 * math.pi * i / n + math.radians(turn)
        o.append((cy + r1 * math.cos(a + lean), cz + r1 * math.sin(a + lean)))
        b = a + math.pi / n
        o.append((cy + r0 * math.cos(b), cz + r0 * math.sin(b)))
    return o


def _cross(p, q, r, s):
    d = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    return d(p, q, r) * d(p, q, s) < -1e-12 and d(r, s, p) * d(r, s, q) < -1e-12


def _fits(o, i):
    if area2(o) * area2(i) <= 0:
        return False
    n = len(i)
    for a in range(n):
        for b in range(a + 1, n):
            if _cross(i[a], i[(a + 1) % n], i[b], i[(b + 1) % n]):
                return False
        for b in range(len(o)):
            if _cross(i[a], i[(a + 1) % n], o[b], o[(b + 1) % len(o)]):
                return False
    return all(inside(o, p) for p in i)


def best_inset(o, b):
    for k in (1, 0.8, 0.62, 0.46, 0.32, 0.2, 0.12):
        i = inset(o, b * k)
        if _fits(o, i):
            return i
    return None


# ── flat things ───────────────────────────────────────────────────────────────
def PL(d, g, o, b=0.03, t=0.06, rim=0.01, holes=(), x=None, wear=True, limb="R", pivot=None, two=True, tone=None, hb=None):
    """a slab with bevelled edges over an outline: rim half thick at its edge, t in the middle, b the
    bevel's width (less where it can't fit). x: laid on both flats there instead (one-sided)"""
    if x is not None:
        two = False
    hs = []
    for h in holes:
        hs.append(h)
    i = best_inset(o, b)
    inner, edges = [], []
    if i:
        inner = [(p[0], p[1], t) for p in i]
        edges = [(k, (k + 1) % len(i)) for k in range(len(i))]
    for h in hs:
        ring = inset(h, -(hb or b * 0.7))
        if (i is None) or all(inside(i, p) for p in ring):
            s = len(inner)
            inner += [(p[0], p[1], t) for p in ring]
            edges += [(s + k, s + (k + 1) % len(ring)) for k in range(len(ring))]
    geo = relief(o, inner, edges, hs, rim=rim if i else t * 0.7, two=two)
    if x is not None:
        geo = geo.move(x=x)
        geo = geo + geo.scale(-1, 1, 1)
    wr = wearing(d.t) if wear is True and d.t > 1 and limb else wear if wear is not True else None
    if g != "blade" and wear is True and wr:
        wr = {"w": 0.012, "least": 0.12} if d.t > 3 else None
    d.add(g, geo, limb, pivot, tone=tone, wear=wr)


def BL(d, o, t=0.062, b=0.09, rim=0.006, holes=(), g="blade", **kw):
    """a blade: sharp all round, its bevels as wide as they fit"""
    PL(d, g, o, b, t, rim, holes, **kw)


def RB(d, o, ridge, h=0.065, rim=0.006, g="blade", holes=(), edges=None, **kw):
    """a blade with a ridge: (y, z) or (y, z, height) points joined in a line, its faces falling away"""
    r = [(p[0], p[1], p[2] if len(p) > 2 else h) for p in ridge]
    geo = relief(o, r, edges if edges is not None else [(i, i + 1) for i in range(len(r) - 1)], holes, rim=rim)
    limb, pivot = kw.get("limb", "R"), kw.get("pivot")
    d.add(g, geo, limb, pivot, tone=kw.get("tone"), wear=(wearing(d.t) if g == "blade" else {"w": 0.012, "least": 0.12}) if d.t > 1 and kw.get("wear", True) else None)


def IN(d, o, x=0.06, g="glow", h=0.01, **kw):
    """a panel let into both flats at x"""
    geo = relief(o, [], [], rim=h, two=False)
    geo = geo.move(x=x)
    d.add(g, geo + geo.scale(-1, 1, 1), kw.get("limb", "R"), kw.get("pivot"), tone=kw.get("tone"))


def LN(d, *lines, x=0.062, w=0.03, g="glow", lift=0.01, limb="R", pivot=None, tone=None, two=True):
    """lines along both flats (y, z), or (x, y, z)"""
    L = [[(x, *p) if len(p) == 2 else p for p in ln] for ln in lines]
    d.add(g, ribs(L, w, lift, two=two), limb, pivot, tone=tone)


def GM(d, y, z=0.0, r=0.08, x=0.07, k=1.3, set_=True, limb="R", pivot=None, n=4):
    """a cut stone in a collar, on both flats"""
    if set_:
        o = NG(n * 2 if n == 4 else n, r * 1.42, y, z, 22.5 if n == 4 else 0)
        PL(d, "cap", [(y + (p[0] - y) * k, p[1]) for p in o], r * 0.3, 0.035, 0.012, x=x, wear=False, limb=limb, pivot=pivot)
    pts = [(y + r * k, z), (y, z + r), (y - r * k, z), (y, z - r)] if n == 4 else NG(n, r, y, z)
    d.add("glow", on_face(relief(pts, [(y, z, 0.045)], [(0, ("o", i)) for i in range(len(pts))], rim=0.0, two=False), x + (0.03 if set_ else 0)), limb, pivot)


def SP(d, g, pts, w0, th=None, x=0.0, limb="R", pivot=None, both=False, flip=False, wear=True):
    """a thorn or a horn along (y, z) or (x, y, z), w0 wide at its root, to a point; both: its twin
    on the other side of the middle (z)"""
    P = [(x, *p) if len(p) == 2 else p for p in pts]
    if len(P) == 2:
        P = [P[0], tuple((a + b) / 2 + e for a, b, e in zip(P[0], P[1], (0, 0.004, 0.004))), P[1]]
    n = len(P)
    ws = [w0 * (1 - (i / (n - 1)) ** 1.5) + 0.004 for i in range(n)]
    ts = [(th or w0 * 0.7) * (1 - (i / (n - 1)) ** 1.5) + 0.004 for i in range(n)]
    h = horn(P, ws, ts)
    if both:
        h = h + h.scale(1, 1, -1)
    if flip:
        h = h + h.scale(-1, 1, 1)
    d.add(g, h, limb, pivot, wear=(wearing(d.t) if g == "blade" else {"w": 0.011, "least": 0.12}) if wear and d.t > (1 if g == "blade" else 3) and g != "glow" else None)


def TB(d, g, pts, r, n=5, limb="R", pivot=None, closed=False, tone=None):
    P = [(0.0, *p) if len(p) == 2 else p for p in pts]
    d.add(g, tube(P, r, n, closed=closed), limb, pivot, tone=tone)


def LA(d, g, prof, n=8, at=(0, 0, 0), sz=1.0, limb="R", pivot=None, wear=True, tone=None, rot=None, turn=0.5):
    """turned: (y, r) up the middle"""
    q = lathe(prof, n, turn, sz=sz)
    for r in rot or ():
        q = q.rot(*r)
    d.add(g, q.move(*at), limb, pivot, tone=tone, wear=(wearing(d.t) if g == "blade" else {"w": 0.012, "least": 0.1}) if wear and d.t > (1 if g == "blade" else 3) and g not in ("glow", "grip", "wood", "dark") else None)


def BX(d, g, size, at=(0, 0, 0), ch=0.03, rot=None, limb="R", pivot=None, wear=True, tone=None, flip=False):
    q = box(*size, ch)
    for r in rot or ():
        q = q.rot(*r)
    q = q.move(*at)
    if flip:
        q = q + q.scale(1, 1, -1)
    d.add(g, q, limb, pivot, tone=tone, wear=(wearing(d.t) if g == "blade" else {"w": 0.012, "least": 0.1}) if wear and d.t > (1 if g == "blade" else 3) and g not in ("glow", "grip", "wood", "dark") else None)


def GE(d, size, at=(0, 0, 0), n=6, low=0.45, pivot=None, limb="R", g="glow", rot=None, waist=0.0):
    """a cut stone hanging free: width, height"""
    q = gem(size[0], size[1], size[0], n, low=low, waist=waist)
    for r in rot or ():
        q = q.rot(*r)
    q = q.move(*at)
    if g == "glow":
        q = q.paint(lambda c, nn, t: 1.0 if nn[0] > 0.15 else 0.8 if nn[0] > -0.4 else 0.66)
    d.add(g, q, limb, pivot, wear={"w": 0.011, "tone": 1.0, "angle": 14, "least": 0.1} if size[1] > 0.2 else None)


def RD(d, g, geo, n, start=0.0, pivot=None, limb="R", wear=True, tone=None):
    d.add(g, round__(geo, n, start), limb, pivot, tone=tone, wear=(wearing(d.t) if g == "blade" else {"w": 0.011, "least": 0.12}) if wear and d.t > (1 if g == "blade" else 3) and g not in ("glow", "grip", "wood") else None)


def HN(pts, w0, th=None):
    """a horn to turn round an axis: (r, y) points"""
    n = len(pts)
    P = [(p[0], p[1], 0.0) for p in pts]
    return horn(P, [w0 * (1 - (i / (n - 1)) ** 1.5) + 0.004 for i in range(n)], [(th or w0 * 0.7) * (1 - (i / (n - 1)) ** 1.5) + 0.004 for i in range(n)])


def RG(d, r, w=0.05, t=0.03, a0=0, a1=360, y=0.0, axis="y", g="trim", pivot=None, n=20, taper=False, x=0.0, z=0.0, limb="R", tilt=None):
    """a ring or part of one, about an axis"""
    q = hoop(r, w, t, n, a0, a1, axis=axis, taper=taper)
    for k in tilt or ():
        q = q.rot(*k)
    d.add(g, q.move(x, y, z), limb, pivot)


# ── the handles ───────────────────────────────────────────────────────────────
POMMELS = ("wedge", "ball", "ring", "moon", "drop", "claw", "disc", "star", "block", "horns", "crown")


def PM(d, kind, y, r=0.085):
    """a pommel at y; the kind from the weapon's own name if none is asked for"""
    t = d.t
    if kind is None:
        if t <= 2:
            kind = ("plain", "ball", "ring", "block")[sum(map(ord, d.id)) % 4]
        else:
            kind = POMMELS[sum(map(ord, d.id)) % len(POMMELS)]
    q = r * 1.1
    gl = t >= 4
    if kind in ("plain", "wedge"):
        pommel(d, t, y, q)
    elif kind == "ball":
        LA(d, "cap", [(y - 0.03, q), (y - 0.06, q * 0.8)], 8, wear=False)
        d.add("cap", ico(q * 1.7, 1 if t > 1 else 0).move(y=y - 0.06 - q * 1.5), wear=0.011 if t > 2 else None)
        if gl:
            d.add("glow", tube([(q * 1.72 * math.cos(a), y - 0.06 - q * 1.5, q * 1.72 * math.sin(a)) for a in [math.pi * k / 5 for k in range(10)]], 0.014, 3, closed=True))
    elif kind == "ring":
        LA(d, "cap", [(y + 0.01, q), (y - 0.05, q * 1.2), (y - 0.09, q * 0.7)], 8, wear=False)
        RG(d, 0.115, 0.05, 0.05, y=y - 0.2, axis="x", g="cap", n=8 if t < 3 else 12)
        if gl:
            d.add("glow", gem(0.07, 0.12, 0.07, 4).move(y=y - 0.2))
    elif kind == "moon":
        PL(d, "cap", ST(A(y - 0.18, 0, 0.17, 45, 315, 8), [0, 0.05, 0.075, 0.09, 0.075, 0.05, 0]), 0.02, 0.06, 0.02)
        LA(d, "cap", [(y + 0.01, q), (y - 0.06, q * 1.1), (y - 0.14, 0.03)], 8, wear=False)
        if gl:
            d.add("glow", ico(0.05, 0).move(y=y - 0.2))
    elif kind == "drop":
        LA(d, "cap", [(y - 0.42, 0.003), (y - 0.2, q * 1.45), (y - 0.1, q * 1.2), (y - 0.05, q * 0.8), (y, q)], 6)
        if gl:
            GM(d, y - 0.18, 0, 0.045, q * 1.2, 1.4, set_=False)
    elif kind == "claw":
        LA(d, "cap", [(y - 0.08, q * 1.4), (y - 0.03, q * 1.4), (y, q)], 6, wear=False)
        RD(d, "cap", HN([(q, y - 0.05), (q * 1.9, y - 0.16), (q * 0.7, y - 0.34)], 0.09, 0.07), 4, 45)
        d.add("glow" if gl else "cap", gem(0.12, 0.2, 0.12, 6).move(y=y - 0.19))
    elif kind == "disc":
        d.add("cap", lathe([(-0.05, q * 1.6), (-0.03, q * 1.9), (0.03, q * 1.9), (0.05, q * 1.6)], 10).rot("z", 90).move(y=y - q * 1.7), wear=0.011 if t > 2 else None)
        GM(d, y - q * 1.7, 0, 0.055, 0.05, 1.0, set_=False) if gl else None
    elif kind == "star":
        PL(d, "cap", STAR(6 if t < 5 else 5, 0.09, 0.2, y - 0.15, 0, 180), 0.03, 0.07, 0.015)
        GM(d, y - 0.15, 0, 0.045, 0.06, 1.0, set_=False) if gl else None
    elif kind == "block":
        BX(d, "cap", (0.2, 0.1, 0.24), (0, y - 0.03, 0), 0.03)
        BX(d, "cap", (0.16, 0.16, 0.18), (0, y - 0.15, 0), 0.05)
        GM(d, y - 0.15, 0, 0.045, 0.075, 1.0, set_=False) if gl else None
    elif kind == "horns":
        LA(d, "cap", [(y - 0.16, q * 0.8), (y - 0.08, q * 1.5), (y, q)], 6, wear=False)
        SP(d, "cap", [(y - 0.08, 0.04), (y - 0.2, 0.17), (y - 0.4, 0.13)], 0.1, 0.08, both=True)
        d.add("glow", gem(0.08, 0.22, 0.08, 4).move(y=y - 0.24)) if gl else None
    elif kind == "crown":
        LA(d, "cap", [(y - 0.12, q * 1.5), (y - 0.07, q * 1.25), (y, q)], 8, wear=False)
        RD(d, "cap", HN([(q * 1.3, y - 0.1), (q * 1.7, y - 0.2), (q * 1.6, y - 0.32)], 0.08, 0.05), 5)
        d.add("glow" if gl else "cap", ico(q * 1.0, 0).move(y=y - 0.2))


def HI(d, G=0.52, r=0.085, pom=True, t=None):
    t = t or d.t
    put_grip(d, t, -G, G, r)
    if pom is True or isinstance(pom, str):
        PM(d, pom if isinstance(pom, str) else None, -G, r)
    elif callable(pom):
        pom(-G)
    elif pom:  # (an outline below the grip: y down from its end)
        PL(d, "cap", [(-G - y, z) for y, z in (S(*pom))], 0.025, 0.085, 0.04)
    return G


def GD(d, half, th=0.1, b=0.026, y=0.0, holes=(), g="trim", rim=0.45):
    """a crossguard cut from a plate: half its outline (y, z), both sides alike"""
    PL(d, g, Q(S(*half), dy=y), b, th, th * rim, holes)


def PO(d, below, above, r=0.085, t=None, grip_at=(-0.55, 0.65), off=1.4):
    """a pole and where the left hand goes"""
    shaft(d, t or d.t, -below, above, r, grip_at)
    d.point("OffGrip", (0, off, 0))
    return above


def HA(d, top, r=0.085, G=0.52, pom=None):
    """a one-handed haft: the grip, then bare wood up to the head"""
    put_grip(d, d.t, -G, G, r)
    PM(d, pom, -G, r)
    d.add("wood", lathe([(G - 0.02, r * 0.92), (top, r * 0.85)], 8), tone=0.85 if d.t == 1 else 1.0)
    return top


def RIMGRIP(d, y, w, L=0.52):
    """a ring's lowest stretch, `w` wide, bound for the hand"""
    d.add("grip", grip(L, 0.075, 5, 8, sz=(w / 2 + 0.03) / 0.075).rot("x", 90).move(y=y))
    for z in (L / 2 - 0.02, 0.02 - L / 2):
        d.add("cap", box(0.19, w + 0.08, 0.05, 0.02).move(y=y, z=z))


def FL(d, name="Core", at=(0, 0, 0), limb="R", **kw):
    """a pivot; its name back, for pivot="""
    d.pivot(name, at, limb, **kw)
    if name in ("Core", "Star", "RingPivot", "Halo"):
        d.point(name, at, limb)
    return name


def clones(d, fn, n, pivot=None, g="glow"):
    for i in range(n):
        d.add(g, fn(i), pivot=pivot)


# ── shields and fists ─────────────────────────────────────────────────────────
def SH(d, o, x=0.09, b=0.06, rim=0.05, g="blade", holes=(), curve=0.12, grip_=True):
    """a shield's plate on the left arm: its outline (y up, z across)"""
    i = best_inset(o, b)
    geo = relief(o, [(p[0], p[1], x) for p in i], [(k, (k + 1) % len(i)) for k in range(len(i))], holes, rim=rim, two=False, cap=True)
    d.add(g, geo, "L", wear=wearing(d.t) if g == "blade" else None)
    if grip_:
        shield_back(d, d.t, 1)
    d.info["_curve"] = curve
    d.point("ShieldFace", (0.3, 0, 0), "L")


def SF(d, g, o, x, t=0.05, b=0.025, rim=0.02, holes=(), wear=True, tone=None):
    """a plate on a shield's face, its foot at x"""
    i = best_inset(o, b)
    inner = [(p[0], p[1], t) for p in i] if i else []
    e = [(k, (k + 1) % len(inner)) for k in range(len(inner))]
    for h in holes:
        r = inset(h, -b * 0.7)
        s = len(inner)
        inner += [(p[0], p[1], t) for p in r]
        e += [(s + k, s + (k + 1) % len(r)) for k in range(len(r))]
    d.add(g, relief(o, inner, e, holes, rim=rim if i else t * 0.7, two=False).move(x=x), "L", tone=tone, wear=({"w": 0.012, "least": 0.12} if g != "blade" else wearing(d.t)) if wear and d.t > (1 if g == "blade" else 3) and g not in ("glow", "wood", "dark") else None)


def RIM(d, o, w=0.13, x=0.06, t=0.09, g="trim"):
    """a raised rim inside a shield's outline"""
    i = best_inset(o, w)
    if i:
        d.add(g, plate(o, w * 0.22, t, t * 0.8, [i], two=False, hole_bevel=w * 0.22).move(x=x), "L", wear=0.013 if d.t > 1 else None)


def BEND(d):
    """a shield's plate curved back at its sides (call last)"""
    k = d.info.pop("_curve", 0)
    for (lb, g_, pv), g in d.groups.items():
        if lb == "L" and not pv:
            for p in g.v:
                p[0] -= k * p[2] ** 2


def LL(d, *lines, x=0.1, w=0.04, g="glow", lift=0.012, tone=None):
    """lines on a shield's face"""
    d.add(g, ribs([[(x, *p) for p in ln] for ln in lines], w, lift, two=False), "L", tone=tone)


def GL(d, y, z, r, x, k=1.3, limb="L"):
    """a stone in a collar on a shield's (or a hand's) face"""
    d.add("cap", plate([(y + (p[0] - y) * k, p[1]) for p in NG(8, r * 1.42, y, z, 22.5)], r * 0.3, 0.05, 0.02, two=False).move(x=x), limb, wear=0.011 if d.t > 2 else None)
    d.add("glow", relief([(y + r * k, z), (y, z + r), (y - r * k, z), (y, z - r)], [(y, z, 0.06)], [(0, ("o", i)) for i in range(4)], rim=0.0, two=False).move(x=x + 0.045), limb)


def KN(d, w=0.6, sleeve=0.66, big=0.0):
    """a gauntlet's body: sleeve, plates, four closed fingers (mirrored onto the left hand)"""
    fist_shell(d, d.t, "R", big)
    d.info["mirror"] = True
    q = 0.565 + 0.012 * d.t + big
    d.point("KnuckleR", (q * 0.6, -0.34, 0)).point("Tip", (q * 0.6, -0.34, 0)).point("EdgeTip", (q * 0.6, -0.3, 0.4)).point("EdgeBase", (q * 0.6, -0.3, -0.4))
    return q


def BK(d, g, o, x, t=0.06, b=0.025, rim=0.03, wear=True, holes=(), tone=None):
    """a plate on the back of the hand (+X), its foot at x: (y, z)"""
    i = best_inset(o, b)
    inner = [(p[0], p[1], t) for p in i] if i else []
    d.add(g, relief(o, inner, [(k, (k + 1) % len(inner)) for k in range(len(inner))], holes, rim=rim if i else t * 0.7, two=False).move(x=x), "R", tone=tone, wear=({"w": 0.012, "least": 0.12} if g != "blade" else wearing(d.t)) if wear and d.t > (1 if g == "blade" else 3) and g not in ("glow", "grip") else None)


# ── bows ──────────────────────────────────────────────────────────────────────
def LIMB(d, pts, ws, th=0.12, g="blade", flat=0.5, wear=True):
    """both limbs along (y, z) from the grip to the tip (-Z ahead)"""
    P = [(0, y, z) for y, z in pts]
    if len(ws) != len(P):
        ws = [float(np.interp(i / (len(P) - 1), np.linspace(0, 1, len(ws)), ws)) for i in range(len(P))]
    q = horn(P, ws, [th * (0.5 + 0.5 * w_ / max(ws)) for w_ in ws], flat=flat)
    d.add(g, q + q.scale(1, -1, 1), wear=wearing(d.t) if wear and d.t > 1 else None)


def BOTH(d, g, geo, wear=True, pivot=None, tone=None):
    """a piece and its twin on the other limb"""
    d.add(g, geo + geo.scale(1, -1, 1), pivot=pivot, tone=tone, wear=(wearing(d.t) if g == "blade" else {"w": 0.012, "least": 0.12}) if wear and d.t > (1 if g == "blade" else 3) and g not in ("glow", "grip", "wood") else None)


def FP(o, t=0.06, b=0.025, rim=0.02, holes=()):
    """a flat plate as geometry"""
    i = best_inset(o, b)
    inner = [(p[0], p[1], t) for p in i] if i else []
    e = [(k, (k + 1) % len(inner)) for k in range(len(inner))]
    return relief(o, inner, e, holes, rim=rim if i else t * 0.7)


def BOW(d, H, zs, tip=None, grip_len=0.62, L=1.9, r=0.085):
    """a bow's grip, string and arrow; its string at zs, tied at (y, z) = tip"""
    d.add("grip", grip(grip_len, r, 5, 8, sz=1.15) if d.t > 1 else lathe([(-0.3, r), (0.3, r)], 8, sz=1.2))
    y, z = tip or (H, zs)
    if abs(z - zs) > 0.02:  # (the string runs over the limb's back)
        pass
    F.bow_string(d, y, zs)
    F.arrow(d, d.t, zs, L)
    d.point("EdgeBase", (0, -H, zs)).point("EdgeTip", (0, H, zs)).point("Tip", (0, 0, zs - L - 0.2)).point("Core", (0, 0, 0))


def XB(d, k=1.0, limb="R", stock=True, prod=None, body=None, barrel=True):
    """a crossbow's works (stock, string, bolt, lock) for a bow of its own: prod = [(x, y)...] one
    side's outline path and its widths, in the X-Y plane"""
    y1 = 1.15 * k
    y0 = -0.95 * k if stock else -0.55
    o = body or ([(y0, 0.12 * k), (y0, -0.2 * k), (y0 + 0.24 * k, -0.18 * k), (-0.5, -0.08), (0.5, -0.09), (y1 - 0.2, -0.1), (y1, -0.03), (y1, 0.09), (0.5, 0.1), (-0.5, 0.08)] if stock else [(-0.55, 0.08), (-0.55, -0.09), (0.5, -0.09), (y1 - 0.1, -0.1), (y1, -0.03), (y1, 0.09), (0.5, 0.1)])
    PL(d, "wood", o, 0.03, 0.085, 0.05, limb=limb, wear=False)
    d.add("grip", lathe([(-0.5, 0.1), (0.5, 0.1)], 8, sz=1.1), limb, tone=0.8)
    path, ws, th = prod
    P = [(x, y, 0.05) for x, y in path]
    ws = [float(np.interp(i / (len(P) - 1), np.linspace(0, 1, len(ws)), ws)) for i in range(len(P))]
    q = horn(P, ws, [th] * len(P), flat=0.4)
    d.add("blade", q + q.scale(-1, 1, 1), limb, wear=wearing(max(2, d.t)))
    px, ys = max(path, key=lambda p: p[0])
    d.add("glow" if d.t >= 4 else "dark", tube([(-px, ys, 0.09), (0, ys - 0.24 * k, 0.12), (px, ys, 0.09)], 0.013, 4), limb)
    d.add("trim", lathe([(ys - 0.24 * k, 0.018), (y1 + 0.1, 0.018), (y1 + 0.12, 0.05), (y1 + 0.3, 0.003)], 5).move(z=0.15), limb)
    d.add("cap", box(0.13, 0.16, 0.12, 0.03).move(y=ys - 0.3 * k, z=0.12) + box(0.03, 0.05, 0.2, 0.01).rot("x", 20).move(y=0.56, z=-0.17), limb)
    d.info["flat"] = "z"
    d.point("EdgeBase", (-px, ys, 0.09), limb).point("EdgeTip", (px, ys, 0.09), limb).point("Tip", (0, y1 + 0.3, 0.12), limb)
    return y1


def XP(d, g, o, limb="R", z=0.05, t=0.06, b=0.025, rim=0.02, both=True, wear=True, holes=()):
    """a plate lying in the X-Y plane (a crossbow's): (y, x) outline, and its mirror"""
    q = FP(o, t, b, rim, holes).rot("y", -90).move(z=z)
    d.add(g, q + q.scale(-1, 1, 1) if both else q, limb, wear=(wearing(d.t) if g == "blade" else {"w": 0.012, "least": 0.12}) if wear and d.t > (1 if g == "blade" else 3) and g not in ("glow", "grip", "wood") else None)


# ── what floats, and books ────────────────────────────────────────────────────
def BOOK(d, W=0.95, H=1.25, D=0.34, front=None, cover="blade", pages="paper", spine=True):
    """a closed book, its cover ahead: front(x) adds to the board's face"""
    d.info["view"] = "face"
    o = front or [(-H / 2, 0.03 - W / 2), (H / 2, 0.03 - W / 2), (H / 2, W / 2), (-H / 2, W / 2)]
    g = FP(o, 0.035, 0.018, 0.022).move(x=D / 2)
    d.add(cover, g + g.scale(-1, 1, 1), wear=wearing(d.t))
    if spine:
        d.add(cover, box(D + 0.07, H, 0.09, 0.03).move(z=-W / 2 + 0.02), wear=wearing(d.t))
    d.col("paper", (236, 226, 200))
    d.add(pages, box(D * 0.94, H * 0.93, W * 0.92).move(z=0.02).paint(lambda c, n, t: 0.9 if pages == "paper" else 0.85))
    d.point("Core", (D / 2 + 0.1, 0, 0)).point("Tip", (0, H / 2, 0)).point("Spine", (0, 0, -W / 2))
    return D / 2 + 0.035


def FX(d, g, o, x, t=0.04, b=0.02, rim=0.015, wear=True, holes=(), pivot=None, tone=None):
    """a plate on both faces of a book or a slab, its foot at x"""
    i = best_inset(o, b)
    inner = [(p[0], p[1], t) for p in i] if i else []
    e = [(k, (k + 1) % len(inner)) for k in range(len(inner))]
    q = relief(o, inner, e, holes, rim=rim if i else t * 0.7, two=False).move(x=x)
    d.add(g, q + q.scale(-1, 1, 1), pivot=pivot, tone=tone, wear=(wearing(d.t) if g == "blade" else {"w": 0.011, "least": 0.12}) if wear and d.t > (1 if g == "blade" else 3) and g not in ("glow", "dark") else None)


def ORBIT(d, n, r, make, name="RingPivot", g="glow", spin=26, y=0.0, bob=0.04, tilt=0, limb="R", start=0):
    """things circling: make(i) -> Geo about (0, 0, 0)"""
    p = FL(d, name, (0, 0, 0), limb, spin=(0, spin, 0), bob=bob, period=4.0)
    q = Geo()
    for i in range(n):
        q += make(i).move(x=r).rot("y", start + 360 * i / n)
    d.add(g, q.rot("z", tilt).move(y=y), limb, p, wear=0.01 if g not in ("glow", "dark") and d.t > 1 else None)
    return p
