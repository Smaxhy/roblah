"""
THE CRYSTALS (BitLeveling): what monsters drop, by rank, the vein a miner works, and the splinter they break
into. Cut stones: six sides and a point off its middle, every facet a light of its own; you look through the
outside at a darker heart. ck_core.py says how they are written, ck_pack.py packs them (shared/Hunter/ChestLooks).
    slots: "gem" the stone's colour, "heart" the same much darker, "spark" the same nearly white (the game mixes both)
"""
import math
import random

import numpy as np

from ck_core import B, Chest, Geo, axis_turn, gem, loft

ALL = {}


def crystal(fn):
    ALL[fn.__name__] = fn
    return fn


def facets(g, seed, lo=0.58, hi=1.34):
    """each facet its own light, as a cut stone has: some turn it back at you, some swallow it"""
    rng = random.Random(seed)

    def tone(p, n, t):
        up = 0.5 + 0.5 * float(n[1])
        k = 0.45 * up + 0.55 * rng.random()
        return lo + (hi - lo) * k

    return g.paint(tone)


def column(w, L, seed, foot=0.7, cut=0.7, n=6, flat=0.86, both=False):
    """one stone standing on y = 0, L high and w wide: its point is off its middle, its sides aren't of a width"""
    rng = random.Random(seed)
    turn = rng.uniform(0, 60)
    an = [turn + 360 * i / n + rng.uniform(-9, 9) for i in range(n)]
    ring = lambda y, k, slant=0.0: [[w / 2 * k * math.cos(math.radians(a)), y + slant * math.cos(math.radians(a - turn - 40)) * w, w / 2 * k * flat * math.sin(math.radians(a))] for a in an]
    tip = (rng.uniform(-0.12, 0.12) * w, L, rng.uniform(-0.12, 0.12) * w * flat)
    point = [[tip[0] + 1e-3 * math.cos(math.radians(a)), tip[1], tip[2] + 1e-3 * math.sin(math.radians(a))] for a in an]
    low = [[1e-3 * math.cos(math.radians(a)), 0, 1e-3 * math.sin(math.radians(a))] for a in an] if both else ring(0, foot)
    rs = [low, ring(L * (0.24 if both else 0.16), 1.0, 0.1), ring(L * cut, 0.9, 0.22), point]
    return loft(rs)


def grow(c, joint, w, L, at=(0, 0, 0), lean=0.0, way=0.0, seed=1, heart=True, spark=False, both=False, clear="gem", plain=True):
    """a stone leaning `lean` degrees toward `way` (0: +X, 90: +Z), its foot at `at`"""
    def put(g):
        return g.rot("z", -lean).rot("y", -way).move(*at)
    R = axis_turn((0, 1, 0), -way) @ axis_turn((0, 0, 1), -lean)
    c.add(joint, clear, put(facets(column(w, L, seed, both=both), seed)))
    if heart:
        c.add(joint, "heart", put(facets(column(w * 0.56, L * 0.74, seed + 7, both=both), seed + 3, 0.8, 1.25).move(0, L * 0.05, 0)))
    if spark:
        c.add(joint, "spark", put(gem(w * 0.2, L * 0.44, w * 0.16, 4, 0.4).move(0, L * 0.42, 0)))
    if not plain:
        return c
    # the plain version: two boards crossed inside of it, a point on top, and the heart between them
    rot = [("y", 24 + seed * 31), ("z", -lean), ("y", -way)]
    p = lambda y: tuple(np.array(at) + R @ np.array([0, y, 0]))
    body = L * (0.42 if both else 0.7)
    mid = L * 0.5 if both else body / 2
    c.pb(joint, clear, w * 0.88, body, w * 0.5, *p(mid), rot=rot)
    if w > 0.6:
        c.pb(joint, clear, w * 0.5, body, w * 0.88 * 0.92, *p(mid), rot=rot, tone=0.9)
    c.spike(joint, clear, p(L * 0.7), w * 0.86, L * 0.3, w * 0.5, rot=rot, tone=1.2)
    if both:
        c.spike(joint, clear, p(L * 0.3), w * 0.86, L * 0.3, w * 0.5, rot=[("z", 180)] + rot, tone=0.8)
    if heart and w > 0.6:
        c.pb(joint, "heart", w * 0.4, body * 0.9, w * 0.4, *p(mid), rot=[("y", 45)] + rot)
    return c


def stone(id, **o):
    c = Chest(id, **dict(dict(open=0, most=3, bw=1.4, bh=1.6, bd=1.4, by=0.0), **o))
    c.ink("gem", (110, 180, 255), "glass", slot="gem", clear=0.42)
    c.ink("heart", (40, 70, 130), slot="heart")
    c.ink("spark", (214, 234, 255), "glow", slot="spark")
    c.joint("stone", (0, 0, 0))
    return c


@crystal
def shard1():
    """a splinter: what every crystal breaks into"""
    c = Chest("shard1", most=3)
    c.ink("stone", (110, 180, 255), slot="gem")
    c.add("base", "stone", facets(gem(0.34, 1.0, 0.28, 5, 0.4, 0.2), 3))
    c.spike("base", "stone", (0, 0.0, 0), 0.34, 0.5, 0.24)
    c.spike("base", "stone", (0, 0.02, 0), 0.34, 0.5, 0.24, rot=[("z", 180)])
    return c


@crystal
def cry1():
    """E: one short stone and the chip beside it"""
    c = stone("cry1", bh=1.3)
    c.info["float"] = 1
    grow(c, "stone", 0.62, 1.35, (0.05, 0, 0), 8, 180, 3)
    grow(c, "stone", 0.36, 0.72, (0.22, 0, 0.1), 38, 20, 5, heart=False)
    return c


@crystal
def cry2():
    """D: two that lean apart out of one foot"""
    c = stone("cry2", bh=1.6)
    grow(c, "stone", 0.62, 1.7, (-0.05, 0, 0), 17, 170, 8)
    grow(c, "stone", 0.52, 1.3, (0.1, 0, 0.05), 27, 0, 12)
    return c


@crystal
def cry3():
    """C: a tall one, and one on either side of it"""
    c = stone("cry3", bh=1.9)
    grow(c, "stone", 0.72, 2.1, (0, 0, 0), 4, 60, 4, spark=True)
    grow(c, "stone", 0.5, 1.4, (0.16, 0, 0.1), 34, 15, 9)
    grow(c, "stone", 0.46, 1.15, (-0.16, 0, -0.05), 40, 190, 2)
    return c


@crystal
def cry4():
    """B: a fan of five"""
    c = stone("cry4", bh=2.1, bw=2.0)
    grow(c, "stone", 0.74, 2.4, (0, 0, 0), 2, 0, 6, spark=True)
    grow(c, "stone", 0.56, 1.85, (0.2, 0, 0.02), 27, 5, 14)
    grow(c, "stone", 0.56, 1.75, (-0.2, 0, 0.02), 29, 175, 11)
    grow(c, "stone", 0.42, 1.15, (0.3, 0, 0.16), 56, 25, 5, heart=False)
    grow(c, "stone", 0.42, 1.1, (-0.3, 0, 0.16), 58, 155, 7, heart=False)
    return c


@crystal
def cry5():
    """A: a crown: one that stands over six that open outward"""
    c = stone("cry5", bh=2.4, bw=2.2)
    grow(c, "stone", 0.86, 2.8, (0, 0, 0), 0, 0, 21, spark=True)
    for i in range(6):
        big = i % 2 == 0
        grow(c, "stone", 0.48 if big else 0.4, 1.6 if big else 1.05, (0.24 * math.cos(math.radians(60 * i + 14)), 0, 0.24 * math.sin(math.radians(60 * i + 14))), 36 if big else 52, 60 * i + 14, 30 + i, heart=big)
    return c


@crystal
def cry6():
    """S: a heart with a point at both ends that touches nothing, and six blades of it going round"""
    c = stone("cry6", bh=2.9, bw=2.4, spin="ring:46:90")
    c.joint("ring", (0, 1.6, 0))
    grow(c, "stone", 1.05, 3.1, (0, 0.05, 0), 5, 30, 40, spark=True, both=True)
    for i in range(6):
        a = 60 * i
        r = 1.02 if i % 2 == 0 else 0.9
        y = 1.02 if i % 2 == 0 else 1.42
        L = 1.25 if i % 2 == 0 else 0.8
        at = (r * math.cos(math.radians(a)), y, r * math.sin(math.radians(a)))
        c.add("ring", "gem", facets(gem(0.34, L, 0.2, 4, 0.42), 60 + i).rot("z", -16).rot("y", -a).move(at[0], at[1] + L / 2 - 0.1, at[2]))
        c.pb("ring", "gem", 0.26, L * 0.7, 0.14, at[0], at[1] + L * 0.4, at[2], rot=[("z", 9), ("y", -a)])
    return c


@crystal
def vein():
    """what a miner works: the rock split open, and the stones growing out of the split"""
    c = stone("vein", bw=3.4, bh=3.4, bd=3.0, most=6)
    c.ink("rock", (92, 96, 108))
    rng = random.Random(4)
    for x, z, w, h, t in ((-1.15, 0.0, 1.5, 1.75, 14), (1.2, -0.15, 1.45, 1.4, 52), (0.1, -1.05, 1.9, 2.05, 80), (0.15, 1.15, 1.5, 0.75, 20)):
        k = 7
        an = [t + 360 * i / k + rng.uniform(-14, 14) for i in range(k)]
        ring = lambda y, s, d=0.0: [[x + w / 2 * s * math.cos(math.radians(a)) + d * x * 0.3, y + rng.uniform(-0.06, 0.06), z + w / 2 * s * 0.86 * math.sin(math.radians(a))] for a in an]
        c.add("base", "rock", facets(loft([ring(-0.1, 1.1), ring(h * 0.45, 1.0, 0.2), ring(h * 0.8, 0.72, 0.5), ring(h, 0.3, 0.6)]), 9 + int(h * 10), 0.7, 1.12))
        c.pb("base", "rock", w * 0.92, h * 0.72, w * 0.8, x, h * 0.32, z, rot=[("y", t), ("z", -7 * (1 if x > 0 else -1))], tone=0.95)
        c.pw("base", "rock", w * 0.7, h * 0.42, w * 0.56, x * 1.04, h * 0.76, z, rot=[("y", t + 60)], tone=1.1)
    grow(c, "stone", 1.0, 3.5, (0, 0.2, 0.05), 5, 200, 51, spark=True)
    grow(c, "stone", 0.72, 2.5, (0.36, 0.2, 0.3), 30, 35, 52)
    grow(c, "stone", 0.66, 2.3, (-0.36, 0.2, 0.25), 33, 150, 53)
    grow(c, "stone", 0.5, 1.5, (0.1, 0.2, 0.6), 48, 88, 54, heart=False)
    grow(c, "stone", 0.52, 1.7, (0.3, 0.4, -0.5), 40, 310, 55, heart=False)
    c.mark("mouth", (0, 2.0, 0))
    return c


@crystal
def gem1():
    """a great stone that stands in a place (client/WorldGlow fits it to the part it stands for)"""
    c = stone("gem1", bw=1.4, bh=4.0)
    grow(c, "stone", 1.3, 4.0, (0, 0, 0), 0, 0, 77, spark=True, both=True)
    return c


for _n in ("gem1", "cry1", "cry2", "cry3", "cry4", "cry5", "cry6", "vein"):
    def _wrap(fn):
        def f():
            c = fn()
            hi = c.bounds()[1][1]
            c.mark("mouth", (0, hi * 0.5, 0))
            c.mark("glint", (0.1, hi * 0.72, 0.3))
            c.info.pop("float", None)
            return c
        f.__name__, f.__doc__ = fn.__name__, fn.__doc__
        return f
    ALL[_n] = _wrap(ALL[_n])
