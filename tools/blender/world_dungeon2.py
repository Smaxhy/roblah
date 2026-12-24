"""
THE DUNGEONS' PROPS, REMADE (December), in place of world_dungeon.py's first versions: the same roles
at the same sizes. Rock is cut in facets and stacked in courses instead of rounded lumps; masonry has
deep joints, broken corners and a heavy foot and head; metal is thick, timber is hewn. Everything
reads from across a hall. Studs, in the part's own frame; see world_geo.py.
"""

import math

import world_geo as G
from world_city2 import box, clump, frame, remake
from world_geo import (arch_points, at, crystal, cyl, lathe_at, loft, merge, prism, ring, rot, scaled, slab_xy, span, tube,
                       xaxis, xup)

FLOOR = -17.5  # (an arch's part is 3 high at 17.5 over the floor)


class Roll:
    """The same numbers every time a mesh is made."""

    def __init__(self, seed):
        self.s = int(seed * 7919 + 1) % 2147483646 + 1

    def __call__(self, a, b):
        self.s = self.s * 48271 % 2147483647
        return a + (b - a) * self.s / 2147483647


def cut(sx, sy, sz, seed, bevel=0.24, lean=0.12, top=0.72):
    """One cut stone: an eight-sided block, its shoulders and its foot drawn in, its corners each
    a little off: 44 triangles, all flat."""
    r = Roll(seed)
    rings = []
    k = min(sx, sz) * bevel
    base = [(-1, -1, 1, 0), (1, -1, -1, 0), (1, -1, 0, 1), (1, 1, 0, -1), (1, 1, -1, 0), (-1, 1, 1, 0), (-1, 1, 0, -1), (-1, -1, 0, 1)]
    dx, dz = r(-lean, lean) * sx, r(-lean, lean) * sz
    for (y, w) in ((-0.5, 0.94), (-0.22, 1.0), (0.3, 0.9), (0.5, top)):
        ring_ = []
        for (cx, cz, ox, oz) in base:
            x = cx * sx / 2 * w + ox * k
            z = cz * sz / 2 * w + oz * k
            ring_.append([x * r(0.92, 1.06) + dx * (y + 0.5), y * sy + (r(-0.05, 0.05) * sy if abs(y) < 0.5 else 0), z * r(0.92, 1.06) + dz * (y + 0.5)])
        rings.append(ring_)
    return loft(rings, True, True)


def pile(sx, sy, sz, seed, n=4):
    """A mass of cut stone against a wall: a great block, others grown out of its foot and shoulders."""
    r = Roll(seed)
    parts = [cut(sx * 0.8, sy, sz * 0.86, seed, top=0.62)]
    for k in range(n):
        h = sy * r(0.34, 0.66)
        w = sx * r(0.34, 0.5)
        x = (-1 if k % 2 == 0 else 1) * sx * r(0.16, 0.33)
        parts.append(at(cut(w, h, sz * r(0.5, 0.74), seed + k * 3.7 + 1), x, -sy / 2 + h / 2, -sz * r(0.06, 0.22)))
    return merge(*parts)


# ══ rock, ice, crystal ══════════════════════════════════════════════════════════════
for _k in range(3):
    remake(f"rock_mass_{_k + 1}", (12, 14, 6), smooth=12)(lambda s=_k: [("self", pile(12.6, 14, 6.6, 2.3 + s * 5.1, 4))])


def spire(seed):
    r = Roll(seed)
    parts, y, w = [], -19.0, 8.2
    for k in range(5):
        h = 10.5 - k * 0.7
        parts.append(at(cut(w, h, w * 0.74, seed + k * 2.3, lean=0.1, top=0.78), r(-0.6, 0.6), y + h / 2, r(-0.3, 0.3)))
        y += h * 0.78
        w *= 0.77
    parts.append(at(cut(4.4, 9, 3.6, seed + 9), -2.8, -14.5, -1.4))
    return merge(*parts)


for _k in range(2):
    remake(f"rock_spire_{_k + 1}", (8.4, 38, 6), smooth=12)(lambda s=_k: [("self", spire(3.3 + s * 4.1))])


@remake("stalactite", (5, 13, 5), smooth=12)
def stalactite():
    r = Roll(5)
    parts = []
    y, w = 6.5, 5.0
    for k in range(4):
        h = (4.6, 4.2, 3.8, 3.6)[k]
        c = cut(w, h, w, 4 + k * 1.9, lean=0.05, top=0.6)
        parts.append(at(([[p[0], -p[1], p[2]] for p in c[0]], [list(reversed(f)) for f in c[1]]), r(-0.2, 0.2), y - h / 2, r(-0.2, 0.2)))
        y -= h * 0.76
        w *= 0.62
    side = cut(1.7, 5.4, 1.7, 21, lean=0.05, top=0.2)
    parts.append(at(([[p[0], -p[1], p[2]] for p in side[0]], [list(reversed(f)) for f in side[1]]), 1.7, 3.8, 0.8))
    return [("self", merge(*parts))]


@remake("crystal_shard", (1.6, 5, 1.6), smooth=10)
def crystal_shard():
    return [("self", merge(crystal(0.78, 5.0, 5, 0.42, 0.7), at(crystal(0.42, 2.8, 5, 0.45, 2.0, 0.24), 0.45, -1.2, 0.2), at(crystal(0.34, 2.1, 5, 0.45, 4.0, -0.26), -0.45, -1.5, -0.25)))]


@remake("ice_mass", (11.7, 14.4, 5.3), smooth=12)
def ice_mass():
    parts = [cut(8.6, 12.4, 4.8, 6.1, bevel=0.3, top=0.5)]
    for (x, h, r_, s, ln) in ((-3.6, 14.4, 1.7, 1.0, 0.03), (3.4, 11.0, 1.5, 2.0, -0.05), (0.8, 8.4, 1.3, 3.0, 0.08), (-1.2, 6.2, 1.1, 5.0, -0.1)):
        parts.append(at(crystal(r_, h, 5, 0.4, s, ln), x, -7.2 + h / 2, -1.2))
    return [("self", merge(*parts))]


@remake("ice_pillar", (5.1, 24, 5.1), smooth=12)
def ice_pillar():
    parts = []
    for (x, z, h, r_, up) in ((0, 0, 25, 1.9, 1), (1.3, 0.9, 13, 1.3, 1), (-1.4, 0.7, 10, 1.2, 1), (0.6, -1.4, 8, 1.1, 1), (-1.1, -0.9, 12, 1.2, -1), (1.3, -0.8, 9, 1.1, -1)):
        c = crystal(r_, h, 6, 0.3 if h < 20 else 0.02, h * 0.37)
        if up < 0:
            c = ([[p[0], -p[1], p[2]] for p in c[0]], [list(reversed(f)) for f in c[1]])
        parts.append(at(c, x, (-12.2 + h / 2) * up, z))
    return [("self", merge(*parts))]


@remake("icicle", (2, 15, 2), smooth=12)
def icicle():
    def spike(r_, h, x, z):
        return lathe_at([(7.5, r_), (7.5 - h * 0.2, r_ * 0.86), (7.5 - h * 0.6, r_ * 0.42), (7.5 - h, 0.02)], 5, x, 0, z)
    return [("self", merge(spike(0.95, 15, 0, 0), spike(0.6, 8.4, 0.75, 0.3), spike(0.5, 5.6, -0.7, -0.3)))]


@remake("basalt_column", (12.5, 4.6, 4.6), smooth=10)
def basalt_column():
    def six(r_, y0, y1, x, z, tilt):
        v, f = lathe_at([(y0, r_), (y1, r_ * 0.98)], 6, x, 0, z)
        return [[p[0], p[1] + (tilt * (p[0] - x) if p[1] > 0 else 0), p[2]] for p in v], f
    return [("self", xup(merge(six(1.7, -6.25, 6.0, 0, 0.3, 0.2), six(1.2, -6.25, 3.0, 1.2, -1.1, -0.2), six(1.15, -6.25, 0.2, -1.3, -1.0, 0.25), six(0.95, -6.25, -2.4, 0.2, -1.9, 0.1))))]


@remake("mushroom_stem", (4.1, 0.9, 0.9), smooth=30)
def mushroom_stem():
    return [("self", xup(merge(cyl(0.52, 4.1, 0, 0, 0, seg=6, r2=0.34), lathe_at([(-2.05, 0.85), (-1.5, 0.5)], 6), lathe_at([(0.8, 0.36), (1.0, 0.8), (1.25, 0.34)], 6))))]


@remake("mushroom_cap", (3, 3, 3), smooth=16)
def mushroom_cap():
    cap = lathe_at([(-0.5, 0.5), (-0.5, 1.75), (-0.1, 1.95), (0.5, 1.6), (1.05, 0.85), (1.25, 0.05)], 8)
    under = lathe_at([(-0.75, 0.3), (-0.5, 1.6)], 8)
    spots = merge(*[at(rot(box(0.6, 0.3, 0.6), "y", 40 * k), 1.25 * math.cos(a), 0.66, 1.25 * math.sin(a)) for k, a in enumerate((0.3, 1.6, 2.9, 4.2, 5.4))], box(0.7, 0.3, 0.7, 0, 1.18, 0))
    return [("self", cap), ("pale", merge(spots, under), "spots")]


# ══ the ways through ════════════════════════════════════════════════════════════════
def jamb(x, D, seed, lo=FLOOR, hi=-2.4, w=4.2):
    """Courses of dressed stone, long and short, on a foot and under a cap."""
    parts = [box(w + 1.6, 2.0, D + 1.4, x, lo + 1.0, 0, r=0.3), box(w + 1.2, 1.3, D + 1.0, x, hi + 0.6, 0, r=0.3)]
    y, i = lo + 2.0, 0
    while y < hi - 0.5:
        h = min(3.1, hi - y)
        ww = w if i % 2 == 0 else w - 0.9
        parts.append(box(ww, h - 0.22, D - (0.0 if i % 2 == 0 else 0.7), x, y + h / 2, 0, r=0.28))
        y += h
        i += 1
    return merge(*parts)


@remake("arch_stone", (26, 3, 10), covers=True, smooth=14)
def arch_stone():
    D = 10
    vous = []
    pts = arch_points(20, 3.0, 7, -2.4)
    R = (100 + 9.0) / 6.0
    cy = -2.4 + 3.0 - R
    for i in range(7):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        d = 2.5 if i != 3 else 3.7

        def out(x, y):
            ln = math.hypot(x, y - cy)
            return (x + x / ln * d, y + (y - cy) / ln * d)
        g = 0.05
        a, b = (x0 + g, y0), (x1 - g, y1)
        vous.append(slab_xy([a, b, out(*b), out(*a)][::1], D + (1.4 if i == 3 else 0.5 if i % 2 else 0.1), 0))
    return [("self", merge(jamb(-12.1, D, 1), jamb(12.1, D, 2), *vous)), ("trim", box(27, 1.5, D - 0.6, 0, 2.2, 0, r=0.3), "head")]


@remake("arch_rock", (26, 3, 10), covers=True, smooth=12)
def arch_rock():
    parts = []
    for s in (-1, 1):
        y = FLOOR
        for k, h in enumerate((6.4, 5.6, 5.4)):
            parts.append(at(cut(5.4 - k * 0.5, h, 10.8 - k * 0.5, 3.1 * s + k * 2 + 7, lean=0.06, top=0.86), s * (12.6 - k * 0.45), y + h / 2, 0))
            y += h * 0.86
    for k in range(5):
        x = -10.4 + 5.2 * k
        parts.append(at(cut(6.6, 4.8 + 0.5 * (k % 2), 10.6, 11 + k * 1.7, lean=0.05, top=0.8), x, 0.0 + 1.1 * math.cos((k - 2) * 0.6), 0))
    return [("self", merge(*parts))]


@remake("arch_timber", (26, 3, 10), covers=True, smooth=14)
def arch_timber():
    parts, iron = [], []
    for z in (-3.7, 3.7):
        for s in (-1, 1):
            parts.append(box(2.9, 17.6, 2.7, s * 11.7, FLOOR + 8.8, z, r=0.34))
            parts.append(span((s * 11.4, -6.2, z), (s * 6.4, -1.0, z), 1.5, 1.7))
            iron += [box(3.2, 0.7, 3.0, s * 11.7, y, z) for y in (-4.6, FLOOR + 3.0)]
        parts.append(box(30, 3.0, 3.1, 0, 0.0, z, r=0.36))
        iron += [box(0.8, 3.3, 3.4, x, 0.0, z) for x in (-9.4, 9.4)]
    parts += [box(3.4, 1.1, 10.6, x, 1.9, 0, r=0.25) for x in (-10, -5, 0, 5, 10)]
    iron += [box(0.5, 0.5, 9.4, x, 0.0, 0) for x in (-7, 7)]
    return [("self", merge(*parts)), ("iron", merge(*iron), "iron")]


@remake("arch_ice", (26, 3, 10), covers=True, smooth=10)
def arch_ice():
    parts = []
    for s in (-1, 1):
        for k, (dx, h, z, ln) in enumerate(((0.0, 20.0, 0.0, -0.05), (1.6, 14.0, -3.0, -0.07), (-0.6, 11.0, 3.0, -0.12), (2.0, 9.0, 2.0, 0.05))):
            c = crystal(2.3 - 0.3 * k, h, 6, 0.24, seed=k + s, lean=ln * s)
            parts.append(at(scaled(c, 1.0, 1.0, 1.6), s * (12.4 + dx), FLOOR + h / 2, z))
    for k in range(5):
        parts.append(at(cut(7.0, 4.0, 10.0, 31 + k, bevel=0.3, lean=0.05), -10.8 + 5.4 * k, 0.4 + 0.9 * math.cos((k - 2) * 0.6), 0))
    for k in range(7):
        ln = 2.4 + 2.2 * abs(math.sin(k * 1.7))
        parts.append(lathe_at([(-1.0, 0.7), (-1.0 - ln, 0.02)], 5, -8.4 + 2.8 * k, 0, ((k % 3) - 1) * 2.8))
    return [("self", merge(*parts))]


@remake("door_slab", (22, 17, 3), smooth=14)
def door_slab():
    W, H = 22, 17
    edge = merge(box(W, 2.2, 3.4, 0, H / 2 - 1.1, 0, r=0.3), box(W, 2.2, 3.4, 0, -H / 2 + 1.1, 0, r=0.3), box(2.2, H - 4.4, 3.4, W / 2 - 1.1, 0, 0, r=0.3), box(2.2, H - 4.4, 3.4, -W / 2 + 1.1, 0, 0, r=0.3))
    leaves = merge(*[box(8.6, H - 4.6, 2.2, s * 4.4, 0, 0, r=0.24) for s in (-1, 1)])
    seal = merge(*[merge(ring(4.6, 0.6, 0, 0.6, z, axis="z", seg=12, sides=4), *[at(rot(box(1.5, 1.5, 0.9), "z", 45), 4.6 * math.cos(a), 0.6 + 4.6 * math.sin(a), z) for a in (0.785, 2.356, 3.927, 5.498)]) for z in (-1.3, 1.3)])
    bands = merge(*[box(W - 3.6, 1.1, 2.9, 0, y, 0) for y in (-4.6, 5.4)], *[box(1.0, 1.0, 3.6, x, y, 0) for x in (-8.2, -3.6, 3.6, 8.2) for y in (-4.6, 5.4)])
    return [("self", merge(edge, leaves)), ("trim", merge(seal, bands), "seal")]


# ══ masonry ═════════════════════════════════════════════════════════════════════════
@remake("pier_stone", (4.5, 40, 6), smooth=14)
def pier_stone():
    v = [box(5.7, 3.4, 7.2, 0, -18.3, 0, r=0.4), box(5.1, 1.5, 6.6, 0, -15.8, 0, r=0.3), box(5.7, 2.2, 7.2, 0, 18.9, 0, r=0.4), box(5.1, 1.4, 6.6, 0, 17.1, 0, r=0.3)]
    y, i = -15.0, 0
    while y < 16.2:
        h = 5.2
        v.append(box(4.4 if i % 2 == 0 else 3.8, h - 0.3, 6.0 if i % 2 == 0 else 5.2, 0, y + h / 2, 0, r=0.26))
        y += h
        i += 1
    return [("self", merge(*v))]


def fluted(r_, y0, y1, n=8):
    v = []
    for i in range(n * 2):
        a = math.pi * i / n
        k = r_ if i % 2 == 0 else r_ * 0.86
        v.append((k * math.cos(a), k * math.sin(a)))
    return loft([[[x, y0, z] for (x, z) in v], [[x * 0.9, y1, z * 0.9] for (x, z) in v]], True, True)


@remake("column_round", (40, 5.4, 5.4), smooth=14)
def column_round():
    foot = merge(box(6.4, 1.8, 6.4, 0, -19.1, 0, r=0.3), lathe_at([(-18.2, 3.0), (-17.4, 3.0), (-16.8, 2.5)], 12))
    head = merge(lathe_at([(15.6, 2.2), (17.0, 3.1), (17.8, 3.1)], 12), box(6.6, 2.2, 6.6, 0, 18.9, 0, r=0.3))
    band = lathe_at([(-6.0, 2.3), (-5.8, 2.66), (-4.8, 2.66), (-4.6, 2.3)], 12)
    return [("self", xup(merge(foot, fluted(2.5, -17.0, 16.0), head))), ("trim", xup(band), "band")]


@remake("column_broken", (16, 5.4, 5.4), smooth=14)
def column_broken():
    v, f = fluted(2.5, -5.4, 6.0)
    n = len(v) // 2
    v = [[p[0], p[1] + (2.4 * math.sin(i * 1.9) + 0.6 * p[0] if i >= n else 0), p[2]] for i, p in enumerate(v)]
    foot = merge(box(6.4, 1.8, 6.4, 0, -7.1, 0, r=0.3), lathe_at([(-6.2, 3.0), (-5.4, 3.0), (-4.8, 2.5)], 12))
    return [("self", xup(merge(foot, (v, f), at(cut(2.4, 1.8, 2.2, 8), 3.0, -7.0, -2.2))))]


@remake("column_drum", (7, 4.6, 4.6), smooth=14)
def column_drum():
    return [("self", xup(merge(fluted(2.3, -3.5, 3.3), lathe_at([(-3.5, 2.1), (-3.2, 2.42), (-2.6, 2.2)], 12))))]


@remake("pillar_marble", (7, 40, 7), smooth=14)
def pillar_marble():
    core = merge(box(5.6, 34, 5.6, 0, 0, 0, r=0.7), box(7.8, 3.4, 7.8, 0, -18.3, 0, r=0.4), box(7.0, 1.6, 7.0, 0, -15.9, 0, r=0.3), box(7.8, 2.6, 7.8, 0, 18.7, 0, r=0.4), box(6.8, 1.8, 6.8, 0, 16.6, 0, r=0.3))
    gold = merge(*[box(6.1, 0.8, 6.1, 0, y, 0) for y in (-14.4, -5.0, 5.0, 14.8)], *[rot(at(rot(box(1.7, 1.7, 0.4), "z", 45), 0, 0, -2.95), "y", 90 * k) for k in range(4)])
    return [("self", core), ("gold", gold, "inlay")]


@remake("pillar_dwarf", (5, 40, 4.6), smooth=12)
def pillar_dwarf():
    def oct_(w, d, h, y, c):
        poly = [(-w / 2 + c, -d / 2), (w / 2 - c, -d / 2), (w / 2, -d / 2 + c), (w / 2, d / 2 - c), (w / 2 - c, d / 2), (-w / 2 + c, d / 2), (-w / 2, d / 2 - c), (-w / 2, -d / 2 + c)]
        return loft([[[x, y - h / 2, z] for (x, z) in poly][::-1], [[x, y + h / 2, z] for (x, z) in poly][::-1]], True, True)
    v = [oct_(4.4, 4.0, 36, 0, 1.0), oct_(6.2, 5.8, 4.0, -18.0, 1.0), oct_(5.4, 5.0, 1.6, -15.2, 1.0), oct_(6.2, 5.8, 3.0, 18.5, 1.0), oct_(5.4, 5.0, 1.8, 16.2, 1.0)]
    band = [oct_(5.0, 4.6, 1.5, y, 1.0) for y in (-9.0, 0.0, 9.0)]
    runes = [at(rot(box(1.4, 1.4, 0.4), "z", 45), 0, y, -2.15) for y in (-4.5, 4.5)]
    return [("self", merge(*v)), ("trim", merge(*band, *runes), "bands")]


@remake("plinth", (7.4, 1.6, 7.4), smooth=14)
def plinth():
    return [("self", merge(box(8.0, 0.9, 8.0, 0, -0.35, 0, r=0.25), box(6.8, 0.9, 6.8, 0, 0.4, 0, r=0.25)))]


@remake("capital_block", (6.2, 1.6, 5.6), smooth=14)
def capital_block():
    return [("self", merge(box(6.8, 0.9, 6.2, 0, 0.4, 0, r=0.25), box(5.6, 0.9, 5.0, 0, -0.4, 0, r=0.25)))]


@remake("dais_step", (24, 2, 9), smooth=14)
def dais_step():
    n = 6
    face = merge(*[box(24 / n - 0.24, 1.1, 0.6, -12 + 24 * (k + 0.5) / n, -0.35, -4.4) for k in range(n)])
    return [("self", merge(box(24, 1.9, 8.6, 0, -0.1, 0.1), face)), ("pale", box(24.6, 0.55, 9.5, 0, 0.8, 0, r=0.22), "tread")]


@remake("vault_rib", (138, 3, 3.4), smooth=14)
def vault_rib():
    L = 138
    v = [box(L, 2.0, 3.6, 0, 0.5, 0), box(L, 1.2, 2.0, 0, -1.0, 0)]
    n = 12
    joints = [box(1.0, 2.5, 4.1, -L / 2 + L * (k + 0.5) / n, 0.4, 0) for k in range(n)]
    boss = merge(box(4.6, 2.6, 4.6, 0, -1.0, 0, r=0.5), rot(box(3.0, 1.4, 3.0, 0, -2.6, 0, r=0.4), "y", 45))
    return [("self", merge(*v, boss)), ("trim", merge(*joints), "joints")]


@remake("ruin_block_1", (9, 14, 9), smooth=12)
def ruin_block_1():
    return [("self", merge(at(cut(9, 5.4, 9, 3), 0, -4.3, 0), at(cut(7.4, 4.8, 7.8, 5), 0.6, 0.2, 0.3), at(cut(5.4, 4.2, 5.8, 8, lean=0.2), -0.6, 4.4, -0.4), at(cut(3.2, 2.6, 3.0, 12), 3.8, -5.7, -3.4)))]


@remake("ruin_block_2", (9, 14, 9), smooth=12)
def ruin_block_2():
    return [("self", merge(rot(at(box(8.6, 4.6, 8.6, r=0.6), 0, -4.7, 0), "y", 12), rot(at(box(8.0, 4.6, 7.4, r=0.6), 0.3, 0, 0), "y", -9), at(rot(rot(box(7.0, 4.2, 6.6, r=0.6), "z", 14), "y", 24), -0.4, 4.3, 0.2), at(cut(3.0, 2.4, 2.8, 15), -4.2, -5.8, -3.2)))]


# ══ the dead ════════════════════════════════════════════════════════════════════════
@remake("coffin", (11, 3.2, 5), smooth=14)
def coffin():
    v = [box(12.0, 0.9, 6.0, 0, -1.25, 0, r=0.24), box(10.6, 2.4, 4.6, 0, 0.2, 0), *[box(1.4, 2.9, 1.2, sx * 4.9, 0.05, sz * 2.05, r=0.24) for sx in (-1, 1) for sz in (-1, 1)]]
    mark = merge(*[merge(box(2.6, 0.36, 0.3, 0, 0.35, s * 2.4), box(0.36, 1.7, 0.3, -0.5, 0.2, s * 2.4)) for s in (-1, 1)])
    return [("self", merge(*v)), ("pale", mark, "mark")]


@remake("coffin_lid", (11.6, 0.9, 5.6), smooth=14)
def coffin_lid():
    v = loft([[[x * w, y, z * d] for (x, z) in ((-1, -1), (-1, 1), (1, 1), (1, -1))] for (w, d, y) in ((5.9, 2.9, -0.45), (5.9, 2.9, 0.05), (4.7, 1.5, 0.65))], True, True)
    return [("self", v), ("trim", merge(box(8.0, 0.3, 0.6, 0, 0.72, 0), box(0.6, 0.3, 2.2, 2.2, 0.72, 0)), "cross")]


@remake("sarcophagus", (22, 5, 9), covers=True, smooth=14)
def sarcophagus():
    v = [box(24, 1.5, 11, 0, -1.8, 0, r=0.35), box(22, 1.2, 9.4, 0, -0.6, 0, r=0.3), box(20.4, 3.4, 7.8, 0, 1.3, 0)]
    v += [box(1.8, 4.0, 1.8, sx * 9.8, 1.4, sz * 3.6, r=0.3) for sx in (-1, 1) for sz in (-1, 1)]
    v += [box(1.2, 3.2, 0.8, x, 1.2, s * 4.0) for x in (-5.4, 0, 5.4) for s in (-1, 1)]
    lid = merge(box(22.6, 1.4, 9.8, 0, 3.6, 0, r=0.35), loft([[[x * w, y, z * d] for (x, z) in ((-1, -1), (-1, 1), (1, 1), (1, -1))] for (w, d, y) in ((10.6, 4.2, 4.2), (8.6, 1.4, 6.0))], True, True))
    # (the sleeper on it: a shield and a sword over a long shape)
    top = merge(box(12, 1.3, 3.0, -0.6, 6.0, 0, r=0.4), box(2.6, 1.7, 2.4, 6.6, 6.2, 0, r=0.5), box(9.0, 0.5, 0.7, -1.6, 6.9, 0), box(0.7, 0.6, 2.8, 2.4, 6.9, 0))
    return [("self", merge(*v)), ("pale", merge(lid, top), "lid")]


@remake("statue_guardian", (5, 17, 4.4), covers=True, smooth=14)
def statue_guardian():
    v = [box(5.0, 5.6, 4.0, 0, -5.7, 0.1, r=0.5), box(4.5, 5.0, 3.5, 0, -1.2, 0.2, r=0.5), box(5.0, 4.4, 3.3, 0, 2.7, 0.2, r=0.6)]  # skirt, waist, chest
    v += [box(2.4, 2.2, 3.4, s * 3.0, 5.0, 0.2, r=0.5) for s in (-1, 1)]  # pauldrons
    v += [span((s * 3.0, 4.2, 0), (s * 2.5, 0.6, -1.1), 1.5, 1.6) for s in (-1, 1)]
    v += [span((s * 2.5, 0.8, -1.2), (s * 0.5, 0.2, -2.6), 1.3, 1.4) for s in (-1, 1)]
    v += [box(1.6, 1.0, 1.6, 0, 5.5, 0.1), box(2.7, 3.0, 2.8, 0, 7.4, 0.1, r=0.5), box(0.6, 1.8, 3.4, 0, 9.0, 0.3, r=0.2), box(3.0, 0.8, 3.1, 0, 8.3, 0.0, r=0.2)]
    sword = merge(box(1.1, 8.6, 0.6, 0, -4.2, -2.9), box(4.4, 0.8, 0.9, 0, 0.0, -2.9, r=0.2), box(0.8, 2.0, 0.8, 0, 1.2, -2.9), box(1.3, 1.1, 1.2, 0, 2.5, -2.9, r=0.25))
    return [("self", merge(*v)), ("pale", sword, "sword"), ("glow", merge(box(0.7, 0.24, 0.3, -0.6, 7.2, -1.32), box(0.7, 0.24, 0.3, 0.6, 7.2, -1.32)), "eyes")]


@remake("niche", (8, 13, 0.5), smooth=14)
def niche():
    w, h = 8, 13
    back = slab_xy([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2 - 3), (w / 4, h / 2 - 0.4), (0, h / 2 + 0.3), (-w / 4, h / 2 - 0.4), (-w / 2, h / 2 - 3)], 0.3, 0.1)
    fr = [box(1.4, h - 2.4, 1.3, s * (w / 2 + 0.2), -1.0, -0.4, r=0.24) for s in (-1, 1)] + [box(w + 3.4, 1.2, 1.9, 0, -h / 2 + 0.2, -0.6, r=0.24)]
    fr += [span((s * (w / 2 + 0.2), h / 2 - 2.6, -0.4), (0, h / 2 + 1.0, -0.4), 1.4, 1.3) for s in (-1, 1)] + [box(1.8, 2.2, 1.7, 0, h / 2 + 0.9, -0.5, r=0.3)]
    return [("self", back), ("stone", merge(*fr), "frame")]


@remake("gravestone", (3.6, 5.2, 0.9), smooth=14)
def gravestone():
    W, H, D = 3.6, 5.2, 1.0
    out = [(-W / 2, -H / 2), (W / 2, -H / 2), (W / 2, H / 2 - 1.6), (W / 4, H / 2 - 0.3), (0, H / 2), (-W / 4, H / 2 - 0.3), (-W / 2, H / 2 - 1.6)]
    v = merge(slab_xy(out, D, 0), box(W + 1.2, 1.0, D + 1.2, 0, -H / 2 + 0.4, 0, r=0.22), at(cut(1.3, 0.9, 1.0, 4), 1.6, -H / 2 + 0.5, -1.0))
    mark = merge(box(0.5, 2.3, 0.3, 0, 0.6, -0.5), box(1.7, 0.5, 0.3, 0, 1.1, -0.5), box(2.2, 0.3, 0.3, 0, -1.1, -0.5))
    return [("self", v), ("dark", mark, "panel")]


@remake("skull", (2.6, 2.6, 2.6), smooth=14)
def skull():
    v = merge(box(2.5, 2.0, 2.6, 0, 0.35, 0.1, r=0.5), box(1.7, 1.0, 1.5, 0, -0.85, -0.45, r=0.25), box(2.3, 0.4, 0.5, 0, 0.35, -1.2, r=0.15))
    dark = merge(box(0.72, 0.62, 0.3, -0.58, -0.1, -1.2), box(0.72, 0.62, 0.3, 0.58, -0.1, -1.2), box(0.3, 0.4, 0.24, 0, -0.55, -1.22), *[box(0.1, 0.44, 0.2, x, -1.1, -1.2) for x in (-0.45, -0.15, 0.15, 0.45)])
    return [("self", v), ("black", dark, "eyes")]


@remake("bone_pile", (2.3, 2.3, 2.3), smooth=14)
def bone_pile():
    def bone(a, b, w=0.34):
        return merge(span(a, b, w), *[at(box(w * 1.9, w * 1.7, w * 1.9, r=0.1), *p) for p in (a, b)])
    return [("self", merge(bone((-1.2, -0.9, 0.3), (1.0, -0.6, -0.5)), bone((-0.7, -0.8, -0.9), (0.6, -0.3, 0.9)), bone((-0.9, -0.2, 0.6), (0.7, 0.5, -0.2), 0.3), at(scaled(skull()[0][1], 0.5, 0.5, 0.5), 0.3, 0.3, -0.5), box(1.8, 0.4, 1.8, 0, -1.0, 0)))]


# ══ fire and lamps ══════════════════════════════════════════════════════════════════
@remake("flame", (1.9, 1.9, 1.9), smooth=10)
def flame():
    def lick(h, r_, x, y, z, turn):
        return at(rot(lathe_at([(-h * 0.4, r_ * 0.5), (-h * 0.18, r_), (h * 0.18, r_ * 0.7), (h * 0.6, 0.02)], 5), "y", turn), x, y, z)
    return [("self", merge(lick(2.7, 0.86, 0, 0, 0, 0), lick(1.7, 0.5, 0.52, -0.25, 0.2, 30), lick(1.5, 0.46, -0.46, -0.3, -0.24, 60)))]


@remake("brazier", (6, 0.9, 0.9), covers=True, smooth=14)
def brazier():
    foot = merge(box(2.6, 0.7, 2.6, 0, -2.65, 0, r=0.24), box(1.8, 0.7, 1.8, 0, -2.0, 0, r=0.22), box(1.0, 4.4, 1.0, 0, 0.3, 0, r=0.24), box(1.5, 0.6, 1.5, 0, 0.6, 0, r=0.2), box(1.8, 0.6, 1.8, 0, 2.5, 0, r=0.2))
    bowl = lathe_at([(2.6, 0.8), (3.2, 1.8), (4.1, 2.1), (4.1, 1.7), (3.6, 1.5)], 8)
    horns = merge(*[at(box(0.6, 1.3, 0.6, r=0.2), 1.9 * math.cos(a), 4.2, 1.9 * math.sin(a)) for a in (0.785, 2.356, 3.927, 5.498)])
    coals = merge(*[at(cut(1.2, 0.8, 1.2, 40 + k), 0.8 * math.cos(k * 2.1), 3.8, 0.8 * math.sin(k * 2.1)) for k in range(3)])
    return [("self", xup(merge(foot, bowl, horns))), ("ember", xup(coals), "coals")]


@remake("torch_sconce", (0.7, 2.6, 0.7), smooth=14)
def torch_sconce():
    return [("self", merge(cyl(0.24, 2.4, 0, -0.2, 0, seg=6, r2=0.36))), ("black", box(0.95, 0.9, 0.95, 0, 1.0, 0, r=0.22), "head"),
            ("iron", merge(box(1.0, 0.4, 1.0, 0, 0.35, 0), box(0.4, 0.4, 1.2, 0, -0.2, 0.7), box(1.0, 1.7, 0.4, 0, -0.3, 1.2, r=0.1)), "bracket")]


@remake("candle_ring", (0.8, 9, 9), smooth=14)
def candle_ring():
    n = 8
    hoop = merge(ring(4.1, 0.34, 0, 0, 0, seg=16, sides=4), rot(box(8.2, 0.4, 0.5), "y", 0), rot(box(8.2, 0.4, 0.5), "y", 90), box(1.3, 1.1, 1.3, 0, 0, 0, r=0.24), *[span((3.7 * math.cos(a), 0.2, 3.7 * math.sin(a)), (0, 4.6, 0), 0.16) for a in (0.785, 2.356, 3.927, 5.498)])
    cups = merge(*[at(box(0.9, 0.4, 0.9, r=0.1), 4.1 * math.cos(a), 0.4, 4.1 * math.sin(a)) for a in [2 * math.pi * k / n for k in range(n)]])
    wax = merge(*[at(cyl(0.26, 0.9, seg=6), 4.1 * math.cos(a), 1.0, 4.1 * math.sin(a)) for a in [2 * math.pi * k / n for k in range(n)]])
    return [("self", xup(merge(hoop, cups))), ("wax", xup(wax), "wax")]


@remake("chandelier", (1, 11, 11), smooth=14)
def chandelier():
    n = 8
    pts = [2 * math.pi * k / n for k in range(n)]
    hoop = merge(ring(5.0, 0.42, 0, 0, 0, seg=16, sides=4), ring(2.6, 0.36, 0, 1.6, 0, seg=12, sides=4), box(1.6, 3.4, 1.6, 0, 1.4, 0, r=0.3), box(2.2, 0.8, 2.2, 0, -0.5, 0, r=0.25),
                 *[span((0, -0.2, 0), (5.0 * math.cos(a), 0, 5.0 * math.sin(a)), 0.36) for a in pts[::2]], *[at(box(0.9, 0.5, 0.9), 5.0 * math.cos(a), 0.5, 5.0 * math.sin(a)) for a in pts])
    lit = merge(*[at(lathe_at([(0.0, 0.3), (0.5, 0.42), (1.3, 0.04)], 5), 5.0 * math.cos(a), 0.9, 5.0 * math.sin(a)) for a in pts])
    drops = merge(*[at(crystal(0.34, 1.7, 4, 0.6, k), 5.0 * math.cos(a), -1.2, 5.0 * math.sin(a)) for k, a in enumerate(pts)])
    return [("self", xup(hoop)), ("flame", xup(lit), "flames"), ("pale", xup(drops), "drops")]


@remake("lantern_cage", (2.4, 3.4, 2.4), covers=True, smooth=14)
def lantern_cage():
    cage = merge(box(2.7, 0.5, 2.7, 0, -1.6, 0, r=0.12), box(3.2, 0.5, 3.2, 0, 1.3, 0, r=0.21), box(2.2, 0.7, 2.2, 0, 1.9, 0, r=0.24), *[box(0.32, 2.6, 0.32, sx * 1.1, -0.2, sz * 1.1) for sx in (-1, 1) for sz in (-1, 1)], ring(0.42, 0.13, 0, 2.6, 0, axis="z", seg=8, sides=4))
    return [("self", box(1.7, 2.4, 1.7, 0, -0.2, 0, r=0.3)), ("iron", cage, "cage")]


# ══ timber, stores ═══════════════════════════════════════════════════════════════════
@remake("timber_post", (2.6, 40, 2.6), smooth=14)
def timber_post():
    post = merge(box(2.7, 39, 2.7, r=0.5), box(3.9, 2.0, 3.9, 0, -19, 0, r=0.4), box(4.6, 1.8, 3.0, 0, 18.8, 0, r=0.35), *[span((s * 0.8, 14.2, 0), (s * 4.0, 18.6, 0), 1.2, 1.4) for s in (-1, 1)])
    return [("self", post), ("iron", merge(*[box(3.1, 1.0, 3.1, 0, y, 0) for y in (-15.4, -3.0, 11.6)]), "straps")]


@remake("timber_beam", (9, 2, 2), smooth=14)
def timber_beam():
    return [("self", box(9, 2.1, 2.1, r=0.34)), ("iron", merge(*[box(0.8, 2.4, 2.4, x, 0, 0) for x in (-3.3, 3.3)]), "straps")]


@remake("crate", (3.6, 3.6, 3.6), smooth=14)
def crate():
    s = 3.6
    fr = [box(s + 0.2, 0.62, 0.62, 0, a * (s / 2 - 0.22), b * (s / 2 - 0.22)) for a in (-1, 1) for b in (-1, 1)] + [box(0.62, s, 0.62, a * (s / 2 - 0.22), 0, b * (s / 2 - 0.22)) for a in (-1, 1) for b in (-1, 1)] + [box(0.62, 0.62, s, a * (s / 2 - 0.22), b * (s / 2 - 0.22), 0) for a in (-1, 1) for b in (-1, 1)]
    br = [span((-1.3, -1.3, z), (1.3, 1.3, z), 0.6, 0.3) for z in (-1.68, 1.68)] + [span((x, -1.3, -1.3), (x, 1.3, 1.3), 0.3, 0.6) for x in (-1.68, 1.68)]
    return [("self", merge(box(s - 0.5, s - 0.5, s - 0.5), *br)), ("trim", merge(*fr), "frame")]


@remake("barrel", (4.6, 3.4, 3.4), smooth=20)
def barrel():
    return [("self", xup(lathe_at([(-2.3, 1.34), (-0.9, 1.72), (0.9, 1.72), (2.3, 1.34)], 10))), ("iron", xup(merge(*[lathe_at([(y - 0.2, r0), (y - 0.2, r0 + 0.16), (y + 0.2, r0 + 0.16), (y + 0.2, r0)], 10) for (y, r0) in ((-1.7, 1.46), (0, 1.7), (1.7, 1.46))])), "hoops")]


@remake("treasure_chest", (3.3, 2.3, 2.3), smooth=14)
def treasure_chest():
    body = box(3.3, 1.35, 2.3, 0, -0.5, 0, r=0.1)
    v, f = prism([(-1.15, 0.0), (1.15, 0.0), (1.15, 0.35), (0.7, 0.85), (-0.7, 0.85), (-1.15, 0.35)], -1.65, 1.65)
    lid = at(([[p[2], p[1], p[0]] for p in v], [list(reversed(q)) for q in f]), 0, 0.24, 0)
    bands = merge(*[merge(box(0.44, 1.5, 2.5, x, -0.45, 0), at(rot(box(0.44, 0.3, 1.5, 0, 0, 0), "x", 0), x, 1.08, 0)) for x in (-1.15, 1.15)], box(3.5, 0.24, 2.5, 0, 0.2, 0), box(0.8, 0.8, 0.4, 0, 0.2, -1.2, r=0.1))
    return [("wood", merge(body, lid)), ("self", bands, "bands")]


@remake("bookshelf", (12, 20, 3.4), covers=True, smooth=14)
def bookshelf():
    w, h, d = 12, 20, 3.4
    case = merge(box(1.0, h, d, -w / 2 + 0.5, 0, 0), box(1.0, h, d, w / 2 - 0.5, 0, 0), box(w, h, 0.4, 0, 0, d / 2 - 0.2), box(w + 1.0, 1.4, d + 0.7, 0, h / 2 - 0.7, 0, r=0.3), box(w + 0.8, 1.6, d + 0.6, 0, -h / 2 + 0.8, 0, r=0.3), *[box(w - 1.6, 0.5, d - 0.4, 0, y, 0) for y in (-5.0, -1.0, 3.0, 6.6)])
    books = {"red": [], "blue": [], "tan": []}
    r = Roll(9)
    for row_, y in enumerate((-8.2, -4.75, -0.75, 3.25)):
        x = -w / 2 + 1.3
        k = 0
        while x < w / 2 - 1.8:
            bw, bh = r(0.5, 1.1), r(2.2, 3.1)
            books[("red", "blue", "tan")[(k + row_) % 3]].append(box(bw - 0.06, bh, 1.9, x + bw / 2, y + bh / 2, -0.3))
            x += bw * (1 if k % 5 else 1.8)
            k += 1
    return [("self", case), ("velvet", merge(*books["red"]), "red"), ("police", merge(*books["blue"]), "blue"), ("bone", merge(*books["tan"]), "tan")]


# ══ the throne room ═════════════════════════════════════════════════════════════════
@remake("throne", (9, 5, 5), smooth=14)
def throne():
    v = [box(8.4, 3.2, 5.0, 0, -0.9, 0.1, r=0.35), box(9.8, 1.0, 6.0, 0, -2.2, -0.1, r=0.3)]
    v += [box(1.7, 2.6, 5.2, s * 4.0, 1.6, 0, r=0.35) for s in (-1, 1)] + [box(2.0, 1.5, 1.8, s * 4.0, 3.0, -2.2, r=0.4) for s in (-1, 1)]
    return [("self", merge(*v)), ("velvet", box(6.2, 0.9, 4.4, 0, 1.0, -0.1, r=0.3), "cushion"), ("gold", merge(*[box(2.1, 0.4, 1.9, s * 4.0, 2.1, -2.2) for s in (-1, 1)], box(8.6, 0.5, 0.4, 0, 0.3, -2.5)), "trim")]


@remake("throne_back", (11, 24, 1.8), smooth=14)
def throne_back():
    v = slab_xy([(-5.5, -12), (5.5, -12), (5.5, 6), (3.4, 9.5), (0, 13.4), (-3.4, 9.5), (-5.5, 6)], 1.8, 0)
    posts = merge(*[merge(box(1.9, 21, 2.6, s * 5.4, -1.5, 0, r=0.4), at(crystal(1.0, 4.4, 4, 0.7, 1.0), s * 5.4, 11.0, 0)) for s in (-1, 1)])
    gold = merge(*[span((s * 5.0, 6.2, -1.0), (0, 13.0, -1.0), 0.8, 0.6) for s in (-1, 1)], at(rot(box(3.2, 3.2, 0.7), "z", 45), 0, 6.4, -1.0), box(8.8, 0.7, 0.6, 0, -6.5, -1.0))
    return [("self", merge(v, posts)), ("velvet", box(7.2, 14, 0.5, 0, -2.6, -1.0, r=0.2), "velvet"), ("gold", gold, "gold")]


@remake("altar_block", (12, 4.4, 4), smooth=14)
def altar_block():
    v = [box(13, 1.1, 5.0, 0, -1.7, 0, r=0.28), box(10.6, 2.6, 3.4, 0, -0.1, 0), box(13, 1.1, 5.0, 0, 1.7, 0, r=0.28)] + [box(1.5, 2.8, 4.0, s * 5.0, -0.1, 0, r=0.24) for s in (-1, 1)]
    mark = merge(at(rot(box(1.9, 1.9, 0.4), "z", 45), 0, 0, -1.8), *[box(2.2, 0.4, 0.4, s * 2.8, 0, -1.75) for s in (-1, 1)])
    return [("self", merge(*v)), ("pale", mark, "mark")]


@remake("relief_panel", (9, 16, 0.5), smooth=14)
def relief_panel():
    w, h = 9, 16
    v = merge(box(w, h, 0.5), frame(w + 1.0, h + 1.0, 1.2, 1.2, 0, 0, -0.2), at(rot(box(3.8, 3.8, 0.6), "z", 45), 0, 2.4, -0.4), ring(3.1, 0.34, 0, 2.4, -0.4, axis="z", seg=12, sides=4), box(5.2, 0.7, 0.6, 0, -3.0, -0.4), box(3.6, 0.7, 0.6, 0, -4.6, -0.4))
    return [("self", v)]


# ══ the woods ═══════════════════════════════════════════════════════════════════════
@remake("tree_giant", (40, 5.6, 5.6), smooth=12)
def tree_giant():
    def poly(r_, y, tw, n=7):
        return [[r_ * (1.0 if i % 2 == 0 else 0.86) * math.cos(2 * math.pi * i / n + tw), y, r_ * (1.0 if i % 2 == 0 else 0.86) * math.sin(2 * math.pi * i / n + tw)] for i in range(n)][::-1]
    trunk = loft([poly(4.0, -20, 0), poly(3.0, -16, 0.1), poly(2.7, -4, 0.3), poly(2.6, 8, 0.45), poly(2.5, 20, 0.6)], True, True)
    roots = merge(*[rot(at(cut(2.2, 5.0, 4.6, 50 + k, top=0.3), 0, -18.0, -3.6), "y", 72 * k + 12) for k in range(5)])
    limbs = merge(span((0, 9, 0), (5.2, 14.5, 1.6), 1.5), span((0, 4.5, 0), (-4.6, 10.0, -2.2), 1.3), span((0, 13, 0), (1.4, 18.5, -4.6), 1.2))
    moss = merge(*[rot(at(box(2.4, 3.6, 0.7, r=0.25), 0, y, -2.75), "y", a) for (y, a) in ((-12.0, 20), (-7.5, 150), (-13.5, 265))])
    return [("self", xup(merge(trunk, roots, limbs))), ("leaf", xup(moss), "moss")]


@remake("foliage_mass", (29, 8, 31), smooth=14)
def foliage_mass():
    r = Roll(6)
    parts = [box(19, 6.6, 21, r=1.8)]
    for k in range(9):
        a = k * 0.698 + 0.3
        s = r(8.5, 12)
        parts.append(at(rot(box(s, s * 0.56, s, r=1.4), "y", 37 * k), 9.6 * math.cos(a), r(-1.5, 1.4), 10.6 * math.sin(a)))
    return [("self", merge(*parts))]


@remake("stone_lantern", (2.2, 4.4, 2.2), covers=True, smooth=14)
def stone_lantern():
    # (the part is the post; the lamp's light is the builder's, between the four posts over it)
    v = merge(box(3.4, 0.8, 3.4, 0, -1.8, 0, r=0.24), box(2.4, 0.5, 2.4, 0, -1.2, 0, r=0.2), box(1.3, 2.8, 1.3, 0, 0.3, 0, r=0.24), box(3.0, 0.6, 3.0, 0, 1.9, 0, r=0.24), *[box(0.5, 1.9, 0.5, sx * 1.1, 3.2, sz * 1.1) for sx in (-1, 1) for sz in (-1, 1)],
              loft([[[x * w, y, z * w] for (x, z) in ((-1, -1), (-1, 1), (1, 1), (1, -1))] for (w, y) in ((2.4, 4.2), (2.3, 4.7), (0.7, 6.0))], True, True), box(0.9, 0.9, 0.9, 0, 6.3, 0, r=0.24))
    return [("self", v)]


@remake("torii", (48, 2.2, 3.2), covers=True, smooth=14)
def torii():
    H = 24
    posts = merge(*[merge(box(2.6, H, 2.6, s * 19, -H / 2, 0, r=0.5)) for s in (-1, 1)])
    feet = merge(*[box(3.6, 2.4, 3.6, s * 19, -H + 0.6, 0, r=0.4) for s in (-1, 1)])
    cap = slab_xy([(-26, 1.0), (-22, -0.6), (22, -0.6), (26, 1.0), (26.6, 3.0), (22, 1.9), (-22, 1.9), (-26.6, 3.0)], 3.6, 0)
    lid = slab_xy([(-26.8, 3.0), (-22, 1.9), (22, 1.9), (26.8, 3.0), (26.8, 3.8), (22, 2.7), (-22, 2.7), (-26.8, 3.8)], 4.4, 0)
    beam = merge(box(40, 2.0, 2.0, 0, -5.6, 0, r=0.3), box(3.4, 4.6, 1.6, 0, -2.8, 0, r=0.25))
    return [("self", merge(posts, cap, beam)), ("black", merge(feet, lid), "caps")]


@remake("gear", (1.2, 11, 11), covers=True, smooth=12)
def gear():
    n = 12
    hub = merge(ring(3.9, 0.7, 0, 0, 0, seg=16, sides=4), cyl(1.4, 1.5, seg=8), *[rot(box(1.1, 0.8, 7.6), "y", 60 * k) for k in range(3)])
    teeth = merge(*[rot(at(box(1.4, 1.2, 1.9, r=0.22), 0, 0, -4.7), "y", 360 * k / n) for k in range(n)])
    return [("self", xaxis(merge(hub, teeth))), ("trim", xaxis(cyl(0.7, 1.9, seg=6)), "pin")]


@remake("anvil", (4.4, 2.6, 3.4), covers=True, smooth=14)
def anvil():
    # (the part is the stump; the anvil stands on it)
    v = merge(box(3.4, 0.7, 2.4, 0.3, 1.55, 0, r=0.22), box(1.9, 0.7, 1.4, 0.3, 2.1, 0), box(4.6, 1.1, 2.4, 0.6, 2.95, 0, r=0.24), at(rot(cyl(1.0, 2.4, seg=4, r2=0.08), "z", 90), -2.8, 3.0, 0))
    return [("self", v), ("wood", merge(box(4.2, 2.5, 3.3, 0, -0.05, 0, r=0.35), box(4.5, 0.5, 3.6, 0, 0.5, 0)), "stump")]


# ══ the places' own arches and big pieces ═══════════════════════════════════════════
@remake("arch_organic", (26, 3, 10), covers=True, smooth=14)
def arch_organic():
    # a mouth of grown plates: ribs either side, a brow over it, blunt teeth
    parts, teeth = [], []
    for s in (-1, 1):
        for k in range(4):
            parts.append(at(rot(box(4.6 - 0.35 * k, 4.9, 10.6 - (k % 2) * 1.4, r=1.0), "z", s * (4 - 3 * k)), s * (12.2 - 0.2 * k), FLOOR + 2.3 + 4.3 * k, 0))
            teeth.append(at(rot(crystal(0.8, 2.6, 4, 0.7, k), "z", s * 78), s * 9.4, FLOOR + 5.0 + 3.9 * k, -3.6))
    for k in range(5):
        parts.append(at(rot(box(6.2, 4.2, 10.4 - (k % 2) * 1.2, r=1.0), "z", (2 - k) * 11), -10.6 + 5.3 * k, 0.8 + 1.5 * math.cos((k - 2) * 0.7), 0))
    for k in range(4):
        teeth.append(at(rot(crystal(0.8, 2.8, 4, 0.7, k + 9), "z", 180), -6.6 + 4.4 * k, -2.0, -3.6))
    return [("self", merge(*parts)), ("bone", merge(*teeth), "teeth")]


@remake("arch_shrine", (26, 3, 10), covers=True, smooth=14)
def arch_shrine():
    parts, black = [], []
    for z in (-3.7, 3.7):
        for s in (-1, 1):
            parts.append(box(2.5, 18.2, 2.5, s * 11.7, FLOOR + 9.1, z, r=0.5))
            black.append(box(3.4, 2.0, 3.4, s * 11.7, FLOOR + 1.0, z, r=0.4))
        parts.append(at(slab_xy([(-15, -0.6), (15, -0.6), (16, 1.3), (12.5, 0.8), (-12.5, 0.8), (-16, 1.3)], 2.6, z), 0, 0.4, 0))
        black.append(at(slab_xy([(-16.4, 1.3), (-12.5, 0.8), (12.5, 0.8), (16.4, 1.3), (16.4, 2.3), (12.5, 1.7), (-12.5, 1.7), (-16.4, 2.3)], 3.4, z), 0, 0.4, 0))
        parts.append(box(27.6, 1.5, 1.7, 0, -3.8, z, r=0.25))
        parts.append(box(2.6, 2.8, 1.3, 0, -1.7, z, r=0.22))
    black += [box(1.0, 1.0, 7.4, s * 11.7, -5.6, 0) for s in (-1, 1)]
    return [("self", merge(*parts)), ("black", merge(*black), "caps")]


@remake("arch_steel", (26, 3, 2), covers=True, smooth=14)
def arch_steel():
    parts = [box(26.8, 3.0, 2.2, 0, 0, 0, r=0.24)]
    for s in (-1, 1):
        parts += [box(3.2, 18.4, 0.6, s * 11.6, FLOOR + 8.2, z) for z in (-0.9, 0.9)] + [box(1.0, 18.4, 1.6, s * 11.6, FLOOR + 8.2, 0), box(4.0, 1.2, 3.0, s * 11.6, FLOOR + 0.6, 0, r=0.24)]
        parts += [box(3.6, 0.7, 2.6, s * 11.6, FLOOR + y, 0) for y in (6.0, 11.6)] + [span((s * 10.2, -5.0, 0), (s * 6.0, -1.2, 0), 0.9, 1.4)]
    hz = merge(*[slab_xy([(x - 1.0, -1.1), (x + 0.4, -1.1), (x + 1.5, 1.1), (x + 0.1, 1.1)], 0.16, z) for x in (-10.5, -7.0, -3.5, 0, 3.5, 7.0, 10.5) for z in (-1.15, 1.15)])
    return [("self", merge(*parts)), ("hazard", hz, "stripes")]


@remake("shrine", (14, 9, 6), covers=True, smooth=14)
def shrine():
    v = [box(15.4, 1.0, 7.4, 0, -4.2, 0, r=0.25), box(12.6, 7.4, 0.5, 0, 0, 2.6), box(14.4, 0.9, 6.6, 0, 4.4, 0, r=0.2)]
    v += [box(1.1, 8.6, 1.1, sx * 6.3, 0, sz * 2.6, r=0.22) for sx in (-1, 1) for sz in (-1, 1)] + [box(0.5, 7.4, 4.6, s * 6.3, 0, 0) for s in (-1, 1)]
    v += [box(0.4, 6.0, 0.4, x, 0.4, -2.7) for x in (-4.6, -3.2, 3.2, 4.6)] + [box(4.6, 0.4, 0.5, s * 3.9, y, -2.7) for s in (-1, 1) for y in (-1.6, 1.2, 3.2)]
    poly = [(-7.4, 4.6), (-7.0, 5.6), (-2.0, 8.0), (2.0, 8.0), (7.0, 5.6), (7.4, 4.6)]
    q, f = prism(poly[::-1], -11, 11)
    roof = ([[p[2], p[1], p[0]] for p in q], [list(reversed(g)) for g in f])
    ribs = merge(*[merge(span((x, 5.7, s * 7.2), (x, 8.2, s * 2.0), 0.6, 0.5)) for x in (-9.6, -4.8, 0, 4.8, 9.6) for s in (-1, 1)])
    return [("self", merge(*v)), ("lacquer", merge(roof, ribs), "roof"), ("black", merge(box(23.4, 1.2, 1.8, 0, 8.4, 0, r=0.3), *[box(1.4, 2.2, 2.4, s * 11.2, 8.8, 0, r=0.3) for s in (-1, 1)]), "ridge")]


@remake("ice_fall", (7.4, 36, 3.3), smooth=12)
def ice_fall():
    v = []
    for (x, w, y0, z, d) in ((-2.7, 2.1, -18.0, 0.2, 2.2), (-0.9, 2.2, -15.0, -0.4, 2.8), (0.9, 2.1, -18.0, 0.1, 2.4), (2.6, 2.2, -13.0, -0.2, 2.2)):
        h = 18 - y0
        q, f = lathe_at([(y0, w * 0.2), (y0 + h * 0.12, w * 0.42), (y0 + h * 0.5, w * 0.62), (18, w * 0.68)], 6, x, 0, z)
        v.append(([[p[0], p[1], z + (p[2] - z) * d / w] for p in q], f))
    return [("self", merge(*v, *[at(cut(3.0, 2.4, 2.6, 60 + k), -2.4 + 2.4 * k, -17.0, -0.6) for k in range(3)]))]


@remake("ice_monolith", (5, 20, 3.4), smooth=10)
def ice_monolith():
    return [("self", merge(at(crystal(2.4, 20, 5, 0.34, 1.0), 0, 0, 0), at(crystal(1.4, 11, 5, 0.4, 2.0, 0.06), -1.7, -4.5, -0.6), at(crystal(1.2, 8, 5, 0.4, 3.0, -0.08), 1.8, -6.0, -0.7)))]


@remake("pine_dead", (22, 1.6, 1.6), smooth=12)
def pine_dead():
    stubs = []
    for k in range(9):
        y, a = -5.5 + 15 * k / 8, k * 2.4
        ln = 2.2 * (1 - (y + 6) / 20) + 0.6
        stubs.append(span((0, y + 0.3, 0), (ln * math.cos(a), y - ln * 0.35, ln * math.sin(a)), 0.32))
    return [("self", xup(merge(lathe_at([(-11, 1.25), (-9.8, 0.85), (8, 0.4), (11, 0.05)], 6), *stubs)))]


@remake("tree_dead", (1.8, 17, 1.8), smooth=12)
def tree_dead():
    v = [span((0.1, -8.5, 0), (0.35, -2.5, 0.1), 1.7), span((0.35, -3.0, 0.1), (-0.25, 3.0, -0.1), 1.3), span((-0.25, 2.6, -0.1), (0.3, 8.6, 0.2), 0.8)]
    v += [span((-0.1, 1.6, 0), (-2.2, 5.0, -0.7), 0.6), span((-1.8, 4.4, -0.6), (-2.0, 7.0, -0.4), 0.36), span((0.0, 3.8, 0), (1.9, 6.8, 0.8), 0.55), span((0.2, -1.2, 0), (1.5, 1.2, -0.9), 0.45)]
    v += [rot(at(cut(0.9, 1.6, 1.5, 70 + k, top=0.3), 0, -7.9, -0.9), "y", 90 * k + 20) for k in range(4)]
    return [("self", merge(*v))]


@remake("egg_sac", (3, 3, 3), smooth=14)
def egg_sac():
    body = lathe_at([(-1.7, 0.7), (-1.0, 1.3), (0.1, 1.5), (1.1, 1.1), (1.75, 0.35)], 8)
    wraps = merge(*[rot(at(box(0.3, 2.9, 0.34), 0, -0.1, -1.36), "y", a) for a in (20, 140, 262)], box(2.4, 0.4, 2.4, 0, -1.6, 0, r=0.18), at(cut(1.1, 0.8, 1.0, 80), 1.1, -1.4, -0.8))
    return [("self", body), ("pale", wraps, "wraps")]


@remake("cocoon", (6.5, 3, 3), smooth=14)
def cocoon():
    body = lathe_at([(-3.25, 0.2), (-2.4, 1.1), (-0.4, 1.5), (1.4, 1.35), (2.5, 0.8), (3.25, 0.15)], 7)
    bands = merge(*[rot(at(lathe_at([(-0.2, r), (0.2, r)], 7), 0, y, 0), "z", t) for (y, r, t) in ((-1.6, 1.38, 8), (0.1, 1.6, -7), (1.6, 1.36, 9))])
    return [("self", xup(body)), ("pale", xup(bands), "bands")]


@remake("tent_hide", (5, 1, 9), smooth=14)
def tent_hide():
    v = merge(box(5, 0.36, 9.2), *[box(1.9, 0.3, 2.6, x, 0.28, z) for (x, z) in ((-1.1, -2.4), (1.0, 1.0), (-0.9, 3.0))])
    poles = merge(*[box(5.6, 0.5, 0.5, 0, -0.3, z) for z in (-4.0, 0, 4.0)])
    return [("self", v), ("wood", poles, "poles"), ("dark", merge(*[box(0.3, 0.44, 9.3, x, 0.1, 0) for x in (-2.3, 2.3)]), "seams")]


@remake("log_wall", (13, 24, 2.4), smooth=14)
def log_wall():
    logs = [lathe_at([(-12, 1.3), (10.4 + 0.5 * (k % 2), 1.3), (12.2 + 0.5 * (k % 2), 0.15)], 7, -5.2 + 2.6 * k, 0, 0) for k in range(5)]
    bars = [box(14.6, 1.7, 1.2, 0, y, -1.4, r=0.24) for y in (-6, 6)]
    return [("self", merge(*logs, *bars)), ("rope", merge(*[box(0.8, 2.1, 1.7, x, y, -1.4) for x in (-5.2, 0, 5.2) for y in (-6, 6)]), "lashing")]


@remake("palisade_log", (40, 4.6, 4.6), smooth=14)
def palisade_log():
    return [("self", xup(merge(lathe_at([(-20, 2.6), (-18.6, 2.35), (16.6, 2.25), (20, 0.2)], 8), at(box(0.7, 2.6, 0.7), 2.1, -4, 0.6), at(box(0.6, 1.9, 0.6), -1.6, 3, -1.6)))), ("rope", xup(merge(*[lathe_at([(y, 2.55), (y + 0.7, 2.55)], 8) for y in (5.0, 6.4)])), "lashing")]


@remake("mirror_frame", (11.4, 20, 0.6), smooth=14)
def mirror_frame():
    W, H = 11.4, 20.0
    v = merge(frame(W + 0.6, H + 0.6, 1.4, 1.2), *[box(2.2, 2.2, 1.6, sx * (W / 2 - 0.3), sy * (H / 2 - 0.3), 0, r=0.3) for sx in (-1, 1) for sy in (-1, 1)], at(rot(box(3.0, 3.0, 1.4, r=0.3), "z", 45), 0, H / 2 + 0.6, 0))
    return [("self", v)]


@remake("coral_branch", (1.4, 6, 1.4), smooth=12)
def coral_branch():
    v = merge(span((0, -3, 0), (0.1, 0.2, 0), 0.9), span((0.1, 0.0, 0), (-0.1, 2.8, 0.1), 0.62), span((0, -1.0, 0), (1.1, 0.6, 0.2), 0.5), span((1.05, 0.4, 0.2), (1.15, 2.2, 0.3), 0.42), span((0, 0.4, 0), (-1.0, 1.5, -0.2), 0.46), span((-0.95, 1.3, -0.2), (-0.95, 2.6, -0.2), 0.38), box(1.7, 0.6, 1.7, 0, -2.8, 0, r=0.24))
    return [("self", v), ("pale", merge(*[at(box(0.8, 0.7, 0.8, r=0.24), x, y, z) for (x, y, z) in ((-0.1, 2.9, 0.1), (1.15, 2.3, 0.3), (-0.95, 2.7, -0.2))]), "tips")]


@remake("root_column", (6, 40, 5), smooth=12)
def root_column():
    v = []
    for (dx, dz, w, ph) in ((0.0, 0.4, 3.6, 0.0), (1.9, -0.9, 2.0, 1.5), (-1.9, -0.7, 1.8, 3.1)):
        pts = [(dx + 0.8 * math.sin(i * 1.1 + ph), -20 + i * 8, dz + 0.4 * math.cos(i * 0.9 + ph)) for i in range(6)]
        v += [span(a, (b[0], b[1] + 0.6, b[2]), w * (1.05 - 0.05 * i), w * 0.86) for i, (a, b) in enumerate(zip(pts, pts[1:]))]
    return [("self", merge(*v, *[at(cut(3.4, 3.4, 3.0, 90 + k, top=0.3), x, -18.6, -1.4) for k, x in enumerate((-2.6, 2.4))]))]


# ══ the rest, cut the same way ══════════════════════════════════════════════════════
@remake("crowd_row", (17, 3.4, 2.4), smooth=10)
def crowd_row():
    # eight people on a bench, no two alike: some lean, some have their arms up, two are on their feet
    mine, other, heads = [], [], []
    r = Roll(23)
    for k in range(8):
        x = -7.4 + k * 2.1 + r(-0.2, 0.2)
        up = 0.75 if k in (2, 5) else 0.0
        out = mine if k % 3 else other
        lean = r(-7, 7)
        body = [box(1.25, 1.5, 0.8, 0, 0.1 + up, 0.3)]
        if up:
            body.append(box(1.15, 1.5, 0.7, 0, -0.95, 0.35))
        else:
            body.append(box(1.2, 0.5, 1.2, 0, -0.8, -0.2))
            body.append(box(1.2, 0.9, 0.42, 0, -1.25, -0.72))
        if k in (1, 2, 5, 6):
            for s in (-1, 1):
                body.append(at(rot(box(0.36, 1.3, 0.36), "z", -s * 16), s * 0.86, 1.05 + up * 0.6, 0.3))
        else:
            for s in (-1, 1):
                body.append(box(0.36, 1.2, 0.5, s * 0.8, 0.0 + up, 0.1))
        out.append(at(rot(merge(*body), "z", lean), x, 0, 0))
        heads.append(at(rot(box(0.8, 0.8, 0.8, 0, 1.25 + up * 0.55, 0.25), "z", lean), x, 0, 0))
    return [("self", merge(*mine)), ("rope", merge(*other), "tunics"), ("bone", merge(*heads), "heads")]


def facet(mod):
    """What is still built by the first kit's own functions (webs, resin, coral, clocks, toys, lamps) is
    cut like the rest: few sides, flat faces, hard edges, no bevel too small to see. The shapes stay."""
    import kit

    def few(n, most):
        return max(3, min(int(n), most))

    def lathe_(profile, seg=16, x=0.0, y=0.0, z=0.0, axis="y"):
        wide = max(r for (_, r) in profile)
        return G.lathe_at(profile, few(seg, 12 if wide > 5 else 8), x, y, z, axis)

    def cyl_(r, h, x=0.0, y=0.0, z=0.0, axis="y", seg=12, r2=None, caps=True):
        return G.cyl(r, h, x, y, z, axis, few(seg, 12 if r > 5 else 8 if r > 0.5 else 6), r2, caps)

    def ring_(R, r, x=0.0, y=0.0, z=0.0, axis="y", seg=24, sides=6):
        return G.ring(R, r, x, y, z, axis, few(seg, 16 if R > 4 else 10), few(sides, 4))

    def tube_(path, r, seg=6, caps=True):
        if len(path) > 14:
            path = [path[round(i * (len(path) - 1) / 13)] for i in range(14)]
        return G.tube(path, r, few(seg, 5), caps)

    def blob_(sx, sy, sz, e1=0.7, e2=0.7, nu=20, nv=12, amp=0.0, freq=1.0, seed=0.0, flat_back=None):
        return G.blob(sx, sy, sz, e1, e2, few(nu, 8), few(nv, 5), amp, freq, seed, flat_back)

    def box_(sx, sy, sz, x=0.0, y=0.0, z=0.0, r=0.0, k=1):
        return box(sx, sy, sz, x, y, z, r=r if r > 0.2 else 0.0)

    class Kit:
        def __getattr__(self, name):
            return getattr(kit, name)

        def superq(self, e1, e2, nu=20, nv=12, *rest):
            return kit.superq(e1, e2, few(nu, 9), few(nv, 6), *rest)

    for name, fn in (("lathe_at", lathe_), ("cyl", cyl_), ("ring", ring_), ("tube", tube_), ("blob", blob_), ("box", box_)):
        if hasattr(mod, name):
            setattr(mod, name, fn)
    if hasattr(mod, "kit"):
        mod.kit = Kit()
    for e in G.ENTRIES.values():
        if e.get("build") is not None and getattr(e["build"], "__module__", "") == mod.__name__:
            e["smooth"] = min(e["smooth"], 16)


import world_city  # noqa: E402
import world_dungeon  # noqa: E402

facet(world_city)
facet(world_dungeon)
