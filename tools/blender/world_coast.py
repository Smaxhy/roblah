"""
THE COAST (Saltwind and the islands after it): the boats, tents, palms and things of a fishing port,
for the world kit. world.py loads this last. Studs, in the part's own frame, upright, front to -Z;
see world_geo.py for how a role is registered and world_city2.py for the style: chunky, bevelled,
readable from the pier, no thin fussy rods.

A builder sets the role on one part of about the size in REF (server/HunterLive/IslandSaltwind...).
"""

import math

from world_geo import at, cyl, lathe, lathe_at, merge, prism, rot, span
from world_city2 import box, remake

PI = math.pi


def hull(stations, inner=None):
    """A boat's body: stations [(z, half width, sheer y, keel y)] from stern (+Z) to bow; a closed solid
    with a flat top, or with `inner` (its wall's thickness, its floor's height) an open one."""
    def ring_(z, w, top, keel, k=0.0):
        d = top - keel
        w = max(w - k, 0.05)
        return [[-w, top, z], [-w * 0.97, keel + d * 0.52, z], [-w * 0.66, keel + d * 0.16 + k, z], [0, keel + k, z],
                [w * 0.66, keel + d * 0.16 + k, z], [w * 0.97, keel + d * 0.52, z], [w, top, z]]

    def shell(rs, flip):
        n = len(rs[0])
        v = [p for r in rs for p in r]
        f = []
        for i in range(len(rs) - 1):
            for j in range(n - 1):
                q = [i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j]
                f.append(q if not flip else q[::-1])
        a, b = list(range(n)), [(len(rs) - 1) * n + j for j in range(n)]
        f.append(a[::-1] if not flip else a)
        f.append(b if not flip else b[::-1])
        return v, f

    out = [ring_(*s) for s in stations]
    v, f = shell(out, False)
    n, m = 7, len(out)
    if inner is None:
        # (the deck closes it)
        for i in range(m - 1):
            f.append([i * n + n - 1, i * n, (i + 1) * n, (i + 1) * n + n - 1])
        return v, f
    thick, floor = inner
    ins = []
    for q, (z, w, top, keel) in enumerate(stations):
        zz = z - thick if q == 0 else (z + thick * 2.2 if q == m - 1 else z)
        ins.append(ring_(zz, w, top, max(keel, floor), thick))
    v2, f2 = shell(ins, True)
    o = len(v)
    v = v + v2
    f = f + [[k + o for k in face] for face in f2]
    # (the rim)
    for i in range(m - 1):
        f.append([i * n, (i + 1) * n, o + (i + 1) * n, o + i * n][::-1])
        f.append([i * n + n - 1, (i + 1) * n + n - 1, o + (i + 1) * n + n - 1, o + i * n + n - 1])
    f.append([0, n - 1, o + n - 1, o][::-1])
    e = (m - 1) * n
    f.append([e, e + n - 1, o + e + n - 1, o + e])
    return v, f


def leaf(length, wide, rise, fall, bends=5, fold=0.34, thick=0.12, notch=0.0):
    """A frond: from the origin out along -Z, up by `rise` and then down by `fall`, folded along its
    middle like a roof, `wide` at its broadest; a closed thin solid that ends in a point."""
    top, low = [], []
    for i in range(bends + 1):
        u = i / bends
        z = -length * (u * (1 - 0.12 * u))
        y = rise * math.sin(u * PI * 0.62) - fall * u ** 2.2
        w = wide / 2 * math.sin(PI * min(1.0, 0.16 + 0.84 * u)) ** 0.7 if i < bends else 0.0
        if notch and i % 2 == 1 and i < bends:
            w *= 1 - notch
        top.append(([-w, y - w * fold, z], [0, y, z], [w, y - w * fold, z]))
        low.append(([-w, y - w * fold - thick * 0.4, z], [0, y - thick - 0.05, z], [w, y - w * fold - thick * 0.4, z]))
    v, f = [], []
    for a, b in zip(top, low):
        v += [*a, *b]
    for i in range(bends):
        o, q = i * 6, (i + 1) * 6
        f += [[o, o + 1, q + 1, q], [o + 1, o + 2, q + 2, q + 1], [o + 4, o + 3, q + 3, q + 4], [o + 5, o + 4, q + 4, q + 5],
              [o + 3, o, q, q + 3], [o + 2, o + 5, q + 5, q + 2]]
    f += [[2, 1, 0], [3, 4, 5], [0, 3, 5], [0, 5, 2]]
    return v, f


def hoop(profile, seg=10, x=0.0, y=0.0, z=0.0, axis="y"):
    """A ring: a closed outline [(along the axis, radius)] turned round it, its hole left open."""
    return at(lathe(profile, seg, axis, False), x, y, z)


def wheel(r, w, x=0.0, y=0.0, z=0.0, spokes=6):
    rim = hoop([(-w / 2, r * 0.8), (-w / 2, r), (w / 2, r), (w / 2, r * 0.8), (-w / 2, r * 0.8)], 12, axis="x")
    s = [rot(box(w * 0.6, r * 0.9, w * 0.7, 0, r * 0.42, 0), "x", 360 / spokes * k) for k in range(spokes)]
    return at(merge(rim, *s, cyl(r * 0.22, w * 1.5, axis="x", seg=8)), x, y, z)


# ══ the boats ═══════════════════════════════════════════════════════════
@remake("boat_cutter", (13.6, 17, 40), covers=True)
def boat_cutter():
    # (a fishing cutter: high at the bow, a wheelhouse forward of its middle, a boom over the hold)
    deck = -4.0
    st = [(19.6, 5.4, -3.2, -7.4), (14, 6.3, -3.4, -8.3), (4, 6.6, -3.5, -8.5), (-6, 6.2, -3.0, -8.5), (-13, 4.4, -1.8, -8.2), (-17.6, 1.9, -0.4, -7.2), (-19.8, 0.25, 0.5, -5.6)]
    body = hull([(z, w, top - 0.9, keel) for z, w, top, keel in st])
    side = []
    for (z0, w0, t0, _), (z1, w1, t1, _) in zip(st, st[1:]):
        for s in (-1, 1):
            side.append(span((s * w0, t0 - 0.35, z0), (s * w1, t1 - 0.35, z1), 0.42, 1.5))
    side.append(box(10.6, 1.7, 0.5, 0, -3.5, 19.5))
    rail = []
    for (z0, w0, t0, _), (z1, w1, t1, _) in zip(st, st[1:]):
        for s in (-1, 1):
            rail.append(span((s * (w0 + 0.12), t0 + 0.5, z0), (s * (w1 + 0.12), t1 + 0.5, z1), 0.75, 0.42))
    rail.append(box(11.4, 0.4, 0.8, 0, -2.5, 19.6))
    keel = [box(1.0, 1.0, 30, 0, -8.2, 1.5), rot(box(0.9, 6.6, 1.0), "x", 34)]
    keel[1] = at(keel[1], 0, -4.0, -18.4)
    band = []
    for (z0, w0, t0, k0), (z1, w1, t1, k1) in zip(st[:-1], st[1:]):
        for s in (-1, 1):
            band.append(span((s * (w0 * 0.99 + 0.06), t0 - 1.6, z0), (s * (w1 * 0.99 + 0.06), t1 - 1.6, z1), 0.3, 0.8))
    planks = merge(box(11.2, 0.3, 17, 0, deck + 0.1, 10.4), box(10.4, 0.3, 9, 0, deck + 0.3, -3.4), box(6.4, 0.3, 5.4, 0, deck + 1.0, -11.8), box(5.2, 1.2, 5.4, 0, deck + 0.75, 9.2, r=0.25), box(4.4, 0.35, 4.6, 0, deck + 1.5, 9.2, r=0.12))
    # the wheelhouse: a waist, a band of windows leaning out, a roof with a brow
    house = merge(box(7.0, 3.4, 7.2, 0, deck + 1.9, -3.6, r=0.3), *[box(0.6, 2.7, 0.6, sx * 3.3, deck + 4.8, -3.6 + sz * 3.3) for sx in (-1, 1) for sz in (-1, 1)],
                  box(8.4, 0.7, 9.0, 0, deck + 6.4, -4.0, r=0.3), box(5.2, 0.9, 5.0, 0, deck + 7.1, -3.4, r=0.3), box(1.5, 1.2, 1.5, 2.0, deck + 8.0, -1.6, r=0.2))
    glass = merge(box(6.3, 2.5, 6.4, 0, deck + 4.8, -3.6))
    iron = merge(cyl(0.42, 11.6, 0, 2.6, 1.4, seg=8, r2=0.26), span((0, 5.6, 1.4), (0, 1.0, 15.6), 0.55), span((0, 7.9, 1.4), (0, 1.3, 15.2), 0.16), span((0, 7.9, 1.2), (0, 1.0, -18.6), 0.16),
                 span((0, 7.4, 1.4), (6.2, -2.8, 5.6), 0.14), span((0, 7.4, 1.4), (-6.2, -2.8, 5.6), 0.14), box(3.6, 0.35, 0.35, 0, 6.6, 1.4), cyl(1.1, 3.4, 0, deck + 1.4, 15.0, axis="x", seg=10), box(0.5, 1.8, 2.0, -2.1, deck + 1.0, 15.0), box(0.5, 1.8, 2.0, 2.1, deck + 1.0, 15.0),
                 *[box(0.7, 0.9, 0.7, s * 4.9, -2.0, 17.6) for s in (-1, 1)], box(0.8, 1.1, 0.8, 0, deck + 1.7, -13.6))
    gear = merge(lathe_at([(-0.6, 0.0), (-0.6, 1.9), (0.3, 1.6), (0.7, 0.6), (0.75, 0.0)], 9, 3.6, deck + 0.8, 15.9), *[lathe_at([(-0.5, 0.0), (-0.32, 0.5), (0.32, 0.5), (0.5, 0.0)], 7, s * 6.75, -4.6, z, axis="y") for s in (-1, 1) for z in (11.5, 5.5, -1.5)],
                 hoop([(-0.3, 0.62), (-0.3, 1.1), (0.3, 1.1), (0.3, 0.62), (-0.3, 0.62)], 10, 0, deck + 2.6, 0.35, axis="z"))
    lamp = merge(box(0.8, 0.8, 0.8, 0, 8.3, 1.4, r=0.22), box(0.5, 0.5, 0.3, 3.4, deck + 6.9, -8.3), box(0.5, 0.5, 0.3, -3.4, deck + 6.9, -8.3))
    return [("self", merge(body, *side)), ("wood", merge(planks, *rail), "deck"), ("white", merge(house, *band), "house"), ("window", glass, "panes"), ("iron", merge(iron, *keel), "gear"),
            ("hazard", gear, "floats"), ("lamp", lamp, "light")]


@remake("boat_row", (5, 2.6, 13), covers=True)
def boat_row():
    st = [(6.3, 1.7, 0.75, -1.0), (3.4, 2.3, 0.7, -1.25), (0, 2.45, 0.7, -1.3), (-3.4, 1.95, 0.85, -1.25), (-5.6, 0.85, 1.1, -0.9), (-6.4, 0.12, 1.25, -0.3)]
    body = hull(st, inner=(0.26, -0.92))
    rail = [span((s * w0, t0 + 0.06, z0), (s * w1, t1 + 0.06, z1), 0.42, 0.24) for (z0, w0, t0, _), (z1, w1, t1, _) in zip(st, st[1:]) for s in (-1, 1)]
    seats = merge(box(4.2, 0.22, 1.0, 0, 0.25, 3.0), box(4.4, 0.22, 1.0, 0, 0.25, -0.6), box(2.6, 0.22, 1.3, 0, 0.4, -4.0), box(3.4, 0.3, 0.3, 0, 0.85, 6.3), *rail)
    oars = []
    for s in (-1, 1):
        oars += [span((s * 0.55, 0.55, 5.2), (s * 0.95, 0.62, -2.6), 0.22), at(box(0.62, 0.14, 1.9), s * 0.98, 0.66, -3.3)]
    return [("self", body), ("wood", seats, "seats"), ("pale", merge(*oars), "oars")]


# ══ the camp ════════════════════════════════════════════════════════════
@remake("tent_canvas", (17.6, 11.2, 18), covers=True)
def tent_canvas():
    # (a ridge tent, open at +Z, its flaps thrown back; the cloth sags between its poles)
    t, half, top, foot = 0.32, 8.2, 5.3, -5.6
    cuts = 6

    def cloth(side):
        v, f = [], []
        for i in range(cuts + 1):
            z = -8.4 + 16.8 * i / cuts
            dip = 0.5 * math.sin(PI * i / cuts)
            pts = [(0.0, top), (half * 0.5, (top + foot) / 2 + 0.7 - dip * 0.8), (half, foot + 1.5), (half + 0.55, foot)]
            for x, y in pts:
                v.append([side * x, y, z])
            for x, y in pts:
                v.append([side * (x - t * 0.8), y - t, z])
        n = 8
        for i in range(cuts):
            o, q = i * n, (i + 1) * n
            for j in range(3):
                a = [o + j, q + j, q + j + 1, o + j + 1]
                b = [o + 4 + j, o + 5 + j, q + 5 + j, q + 4 + j]
                f += [a if side > 0 else a[::-1], b if side > 0 else b[::-1]]
            a, b = [o, o + 4, q + 4, q], [o + 3, q + 3, q + 7, o + 7]
            f += [a if side > 0 else a[::-1], b if side > 0 else b[::-1]]
        e = cuts * n
        for j in range(3):
            a, b = [j, j + 1, j + 5, j + 4], [e + j, e + j + 4, e + j + 5, e + j + 1]
            f += [a if side > 0 else a[::-1], b if side > 0 else b[::-1]]
        return v, f

    back = prism([(-half, foot), (half, foot), (half * 0.96, foot + 1.5), (half * 0.48, 0.5), (0, top - 0.3), (-half * 0.48, 0.5), (-half * 0.96, foot + 1.5)], -8.3, -8.0)
    flaps = []
    for sd in (-1, 1):
        # (from the ridge to the hem, narrow above and wide below, one thickness over the roof)
        edge = [(0.0, top), (half * 0.5, (top + foot) / 2 + 0.7), (half, foot + 1.5), (half + 0.55, foot)]
        wide, v, f = [0.5, 2.0, 3.2, 3.7], [], []
        for (x, y), w in zip(edge, wide):
            for up in (0.62, 0.0):
                v += [[sd * (x + up * 0.72), y + up * 0.62, 8.75], [sd * (x + up * 0.72), y + up * 0.62, 8.75 - w]]
        for i in range(3):
            o, q = i * 4, i * 4 + 4
            for face in ([o, q, q + 1, o + 1], [o + 2, o + 3, q + 3, q + 2], [o, o + 2, q + 2, q], [o + 1, q + 1, q + 3, o + 3]):
                f.append(face if sd > 0 else face[::-1])
        for face in ([0, 1, 3, 2], [12, 14, 15, 13]):
            f.append(face if sd > 0 else face[::-1])
        flaps.append((v, f))
    hem = merge(*[box(0.7, 0.5, 16.8, s * (half + 0.35), foot + 0.25, 0) for s in (-1, 1)], box(0.95, 0.45, 17.4, 0, top + 0.1, 0, r=0.18))
    poles = merge(box(0.55, 11.0, 0.55, 0, -0.1, 7.6), box(0.55, 11.0, 0.55, 0, -0.1, -7.6), box(0.5, 0.5, 17.6, 0, top - 0.55, 0))
    pegs = []
    for z in (-6.4, 0, 6.4):
        for s in (-1, 1):
            pegs += [span((s * (half * 0.62), -0.4, z), (s * 8.75, foot + 0.3, z), 0.13), box(0.34, 0.9, 0.34, s * 8.75, foot + 0.35, z)]
    return [("self", merge(cloth(1), cloth(-1), back)), ("pale", merge(*flaps), "flaps"), ("trim", hem, "hem"), ("wood", poles, "poles"), ("rope", merge(*pegs), "ropes")]


@remake("sandbags", (16, 5, 4.4), covers=True)
def sandbags():
    def bag(k):
        w = 3.3 + 0.25 * math.sin(k * 2.4)
        return rot(rot(box(w, 1.42, 2.15, r=0.5), "z", 3.2 * math.sin(k * 1.9)), "y", 5 * math.sin(k * 3.1))
    light, dark = [], []
    k = 0
    for row_ in range(4):
        n = 5 - (row_ % 2) - (1 if row_ == 3 else 0)
        y = -2.5 + 0.68 + row_ * 1.24
        deep = (-1.05, 1.05) if row_ < 2 else ((0.0,))
        for z in deep:
            for i in range(n):
                k += 1
                (light if (k + row_) % 3 else dark).append(at(bag(k), (i - (n - 1) / 2) * 3.18 + (0.3 if z > 0 else 0), y, z + 0.16 * math.sin(k * 1.3)))
    return [("self", merge(*light)), ("trim", merge(*dark), "worn")]


# ══ what grows ══════════════════════════════════════════════════════════
@remake("palm_crown", (20, 8, 20), covers=True)
def palm_crown():
    big, small = [], []
    for k in range(8):
        big.append(rot(at(leaf(10.2, 3.5, 3.0, 5.6 + 0.9 * math.sin(k * 2.2), bends=6, fold=0.5, notch=0.2), 0, 1.0, -0.5), "y", 45 * k + 6 * math.sin(k * 1.7)))
    for k in range(6):
        small.append(rot(at(leaf(7.4, 2.8, 4.0, 2.4 + 0.5 * math.sin(k * 1.4), bends=5, fold=0.5, notch=0.2), 0, 1.2, -0.3), "y", 60 * k + 24))
    heart = merge(cyl(0.95, 2.4, 0, 0.2, 0, seg=7, r2=0.7), *[at(box(1.35, 1.5, 1.35, r=0.42), 1.25 * math.cos(a), -0.9, 1.25 * math.sin(a)) for a in (0.4, 2.5, 4.6)])
    return [("self", merge(*big)), ("pale", merge(*small), "young"), ("wood", heart, "nuts")]


@remake("palm_trunk", (2.3, 22, 2.3), covers=True)
def palm_trunk():
    # (it leans out and back, so its foot and its head are both on the part's middle)
    parts, n = [], 9
    for i in range(n):
        y0, y1 = -11 + 22 * i / n, -11 + 22 * (i + 1) / n
        x0, x1 = 1.0 * math.sin(PI * i / n), 1.0 * math.sin(PI * (i + 1) / n)
        r = 1.15 - 0.055 * i
        lean = math.degrees(math.atan2(x1 - x0, y1 - y0))
        parts.append(at(rot(cyl(r * 0.8, y1 - y0 + 0.35, seg=7, r2=r), "z", -lean), (x0 + x1) / 2, (y0 + y1) / 2, 0))
    foot = merge(*[rot(at(box(0.8, 1.5, 1.6, r=0.25), 0, -10.4, -0.9), "y", 120 * k + 20) for k in range(3)])
    return [("self", merge(*parts, foot))]


@remake("fern", (6, 3, 6), covers=True)
def fern():
    a = merge(*[rot(at(leaf(3.4, 1.15, 2.0, 1.9 + 0.3 * math.sin(k * 2.1), bends=4, fold=0.4, thick=0.08, notch=0.22), 0, -1.45, -0.1), "y", 51.4 * k + 8 * math.sin(k)) for k in range(7)])
    b = merge(*[rot(at(leaf(2.1, 0.9, 2.5, 0.5, bends=3, fold=0.4, thick=0.08), 0, -1.45, -0.05), "y", 90 * k + 30) for k in range(4)])
    return [("self", a), ("pale", b, "young")]


@remake("grass_tuft", (3, 3, 3), covers=True)
def grass_tuft():
    def blade(k):
        h, w, bend = 2.3 + 0.7 * math.sin(k * 2.3) ** 2, 0.34, 0.75 + 0.35 * math.sin(k * 1.7)
        v = [[-w / 2, 0, 0], [w / 2, 0, 0], [0, 0, 0.2], [-w * 0.36, h * 0.6, -bend * 0.35], [w * 0.36, h * 0.6, -bend * 0.35], [0, h * 0.6, -bend * 0.35 + 0.14], [0, h, -bend]]
        f = [[1, 0, 3, 4], [2, 1, 4, 5], [0, 2, 5, 3], [4, 3, 6], [5, 4, 6], [3, 5, 6], [0, 1, 2]]
        return rot(at((v, f), 0, -1.5, -0.12 - 0.3 * (k % 3) / 2), "y", 36 * k + 9 * math.sin(k * 2.9))
    return [("self", merge(*[blade(k) for k in range(10) if k % 3])), ("pale", merge(*[blade(k) for k in range(10) if not k % 3]), "dry")]


@remake("shells", (3, 0.6, 3), covers=True)
def shells():
    def fan(r):
        n = 6
        v, f = [[0, 0.02, r * 0.55]], []
        for i in range(n + 1):
            a = PI * (0.08 + 0.84 * i / n)
            v.append([r * math.cos(a), 0.05 + (0.16 if i % 2 else 0.04) * r, r * 0.55 - r * math.sin(a) * 1.05])
        v.append([0, 0.36 * r, r * 0.1])
        v.append([0, 0.0, 0.0])
        top, low = n + 2, n + 3
        for i in range(1, n + 1):
            f += [[top, i, i + 1], [low, i + 1, i]]
        f += [[0, 1, top], [n + 1, 0, top], [1, 0, low], [0, n + 1, low]]
        return v, [face[::-1] for face in f]
    a = merge(at(rot(fan(0.62), "y", 20), -0.7, -0.3, -0.5), at(rot(fan(0.48), "y", 160), 0.8, -0.3, 0.4))
    b = merge(at(rot(fan(0.4), "y", 260), 0.3, -0.3, -1.0), at(rot(lathe_at([(-0.55, 0.02), (-0.3, 0.2), (0.0, 0.16), (0.12, 0.3), (0.34, 0.24), (0.5, 0.02)], 7, axis="z"), "y", 40), -0.5, -0.08, 0.8))
    return [("self", a), ("pale", b, "small")]


# ══ the port ════════════════════════════════════════════════════════════
@remake("mill_sail", (5.4, 23, 0.9), covers=True)
def mill_sail():
    # (one sail, its foot at the hub: a stock, a lattice, cloth over most of it)
    stock = merge(box(0.8, 23, 0.8, -1.2, 0, 0.0), box(0.4, 17.6, 0.4, 2.4, 2.4, 0.05), *[box(4.6, 0.4, 0.42, 0.75, -6.0 + 2.8 * k, 0.1) for k in range(7)], box(1.1, 3.2, 1.1, -1.2, -9.8, 0, r=0.2))
    cuts, v, f = 6, [], []
    for i in range(cuts + 1):
        y = -5.6 + 16.6 * i / cuts
        puff = 0.32 * math.sin(PI * i / cuts)
        for x, z in ((-0.9, -0.32), (0.75, -0.5 - puff), (2.45, -0.3)):
            v.append([x, y, z])
        for x, z in ((-0.9, -0.16), (0.75, -0.34 - puff), (2.45, -0.14)):
            v.append([x, y, z])
    for i in range(cuts):
        o, q = i * 6, (i + 1) * 6
        f += [[o, q, q + 1, o + 1], [o + 1, q + 1, q + 2, o + 2], [o + 3, o + 4, q + 4, q + 3], [o + 4, o + 5, q + 5, q + 4], [o, o + 3, q + 3, q], [o + 2, q + 2, q + 5, o + 5]]
    e = cuts * 6
    f += [[0, 1, 4, 3], [1, 2, 5, 4], [e, e + 3, e + 4, e + 1], [e + 1, e + 4, e + 5, e + 2]]
    return [("self", (v, f)), ("wood", stock, "stock")]


@remake("net_rack", (14, 9, 3), covers=True)
def net_rack():
    posts = merge(*[box(0.6, 9, 0.6, s * 6.2, 0, 0) for s in (-1, 1)], *[span((s * 6.2, 1.6, 0), (s * 6.2, -4.4, 1.4), 0.4) for s in (-1, 1)], *[span((s * 6.2, 1.6, 0), (s * 6.2, -4.4, -1.4), 0.4) for s in (-1, 1)], box(13.6, 0.5, 0.5, 0, 3.9, 0))
    net = []
    for i in range(9):
        x = -5.4 + 1.35 * i
        drop = 5.4 + 0.9 * math.sin(i * 1.3)
        net.append(span((x, 3.8, -0.05), (x + 0.5, 3.8 - drop, -0.32), 0.14))
    for k in range(5):
        y = 2.9 - 1.2 * k
        for i in range(4):
            x0, x1 = -5.4 + 2.7 * i, -5.4 + 2.7 * (i + 1)
            net.append(span((x0, y + 0.12 * math.sin(i + k), -0.12 - 0.05 * k), (x1, y + 0.12 * math.sin(i + k + 1), -0.12 - 0.05 * k), 0.14))
    floats = merge(*[lathe_at([(-0.42, 0.0), (-0.26, 0.42), (0.26, 0.42), (0.42, 0.0)], 7, -5.2 + 1.75 * i, 3.75 - 0.1 * (i % 2), -0.45, axis="x") for i in range(7)])
    return [("wood", posts), ("self", merge(*net), "net"), ("hazard", floats, "floats")]


@remake("anchor", (5, 7, 1.4), covers=True)
def anchor():
    arc = []
    for i in range(6):
        a, b = PI * (1.12 + 0.76 * i / 6), PI * (1.12 + 0.76 * (i + 1) / 6)
        arc.append(span((2.3 * math.cos(a), -0.9 + 2.4 * math.sin(a), 0), (2.3 * math.cos(b), -0.9 + 2.4 * math.sin(b), 0), 0.75, 0.75))
    flukes = [at(rot(prism([(-0.8, -0.6), (0.8, -0.6), (0, 1.1)], -0.35, 0.35), "z", s * -26), s * 2.1, -1.5, 0) for s in (-1, 1)]
    stem = merge(box(0.7, 5.6, 0.7, 0, -0.2, 0), box(3.4, 0.55, 0.55, 0, 1.7, 0, r=0.1), hoop([(-0.2, 0.42), (-0.2, 0.8), (0.2, 0.8), (0.2, 0.42), (-0.2, 0.42)], 10, 0, 2.9, 0, axis="z"))
    return [("self", merge(stem, *arc, *flukes))]


@remake("crab_pot", (4, 2.4, 4), covers=True)
def crab_pot():
    bars = merge(*[box(0.26, 2.3, 0.26, sx * 1.75, 0, sz * 1.75) for sx in (-1, 1) for sz in (-1, 1)], *[box(3.8, 0.26, 0.26, 0, y, s * 1.75) for y in (-1.05, 1.05) for s in (-1, 1)], *[box(0.26, 0.26, 3.8, s * 1.75, y, 0) for y in (-1.05, 1.05) for s in (-1, 1)],
                 *[box(0.16, 0.16, 3.6, -1.2 + 0.8 * k, 1.05, 0) for k in range(4)], *[box(3.6, 0.16, 0.16, 0, -0.35 + 0.7 * k, s * 1.75) for k in range(2) for s in (-1, 1)], *[box(0.16, 0.16, 3.6, s * 1.75, -0.35 + 0.7 * k, 0) for k in range(2) for s in (-1, 1)])
    mouth = hoop([(-0.5, 0.5), (-0.5, 0.95), (0.3, 0.62), (0.3, 0.42), (-0.5, 0.5)], 8, 0, 0, -1.5, axis="z")
    return [("wood", bars), ("self", merge(mouth, box(3.4, 0.2, 3.4, 0, -1.05, 0)), "net")]


@remake("handcart", (5, 4.6, 10), covers=True)
def handcart():
    bed = merge(box(4.4, 0.35, 6.4, 0, 0.1, 1.0), *[box(0.3, 1.5, 6.4, s * 2.1, 0.9, 1.0) for s in (-1, 1)], box(4.4, 1.5, 0.3, 0, 0.9, 4.1), box(4.4, 0.9, 0.3, 0, 0.6, -2.1), *[box(0.42, 1.9, 0.42, s * 2.1, 0.75, z) for s in (-1, 1) for z in (-2.0, 4.0)])
    shafts = merge(*[span((s * 1.8, -0.1, 4.0), (s * 1.5, 0.5, -4.8), 0.34) for s in (-1, 1)], box(3.6, 0.34, 0.34, 0, 0.5, -4.7), box(0.4, 2.1, 0.4, 0, -1.2, -1.6))
    wheels = merge(wheel(1.9, 0.42, -2.65, -0.4, 1.4), wheel(1.9, 0.42, 2.65, -0.4, 1.4))
    return [("wood", merge(bed, shafts)), ("trim", wheels, "wheels"), ("iron", cyl(0.2, 5.6, 0, -0.4, 1.4, axis="x", seg=8), "axle")]
