"""
THE CITY, REMADE (December): every building face, shopfront, roof, lamp, sign, vehicle and tree of the
world kit modelled again, in place of world_city.py's first versions (same roles, same sizes, so the
builders and the paths don't change). world.py loads this after world_city.py: what is registered
here replaces the old mesh of the same name; new roles are added at the end.

The style: chunky, bevelled, readable from across a street. Deep reveals instead of drawn lines, a
strong foot and a strong head on every building, two tones and one accent, no thin fussy rods.
Studs, in the part's own frame, -Z out of a facade / toward the street; see world_geo.py.
"""

import math

import world_geo as G
from world_geo import at, cyl, lathe_at, merge, prism, rot, scaled, slab_xy, span, tube, xaxis, xup

BAY = 7.2
FINE = 0.2  # a bevel this small is not worth its triangles: a plain box


def box(sx, sy, sz, x=0.0, y=0.0, z=0.0, r=0.0):
    """A box; with r over FINE a chamfered one, its 44 triangles all flat (G.box's rounding takes 108)."""
    if r <= FINE:
        return G.box(sx, sy, sz, x, y, z)
    a, b, c = sx / 2, sy / 2, sz / 2
    r = min(r, a * 0.9, b * 0.9, c * 0.9)
    v, idx = [], {}
    for i in (-1, 1):
        for j in (-1, 1):
            for k in (-1, 1):
                for ax, p in enumerate(((i * a, j * (b - r), k * (c - r)), (i * (a - r), j * b, k * (c - r)), (i * (a - r), j * (b - r), k * c))):
                    idx[(i, j, k, ax)] = len(v)
                    v.append([p[0], p[1], p[2]])
    f = []

    def face(ids, out):
        # (wound so its normal looks out)
        p = [v[q] for q in ids[:3]]
        e1, e2 = [p[1][t] - p[0][t] for t in range(3)], [p[2][t] - p[0][t] for t in range(3)]
        n = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]]
        f.append(list(ids) if sum(n[t] * out[t] for t in range(3)) > 0 else list(ids)[::-1])

    for s in (-1, 1):
        face([idx[(s, -1, -1, 0)], idx[(s, 1, -1, 0)], idx[(s, 1, 1, 0)], idx[(s, -1, 1, 0)]], (s, 0, 0))
        face([idx[(-1, s, -1, 1)], idx[(1, s, -1, 1)], idx[(1, s, 1, 1)], idx[(-1, s, 1, 1)]], (0, s, 0))
        face([idx[(-1, -1, s, 2)], idx[(1, -1, s, 2)], idx[(1, 1, s, 2)], idx[(-1, 1, s, 2)]], (0, 0, s))
        for t in (-1, 1):
            face([idx[(s, t, -1, 0)], idx[(s, t, 1, 0)], idx[(s, t, 1, 1)], idx[(s, t, -1, 1)]], (s, t, 0))
            face([idx[(s, -1, t, 0)], idx[(s, 1, t, 0)], idx[(s, 1, t, 2)], idx[(s, -1, t, 2)]], (s, 0, t))
            face([idx[(-1, s, t, 1)], idx[(1, s, t, 1)], idx[(1, s, t, 2)], idx[(-1, s, t, 2)]], (0, s, t))
            for u in (-1, 1):
                face([idx[(s, t, u, 0)], idx[(s, t, u, 1)], idx[(s, t, u, 2)]], (s, t, u))
    return at((v, f), x, y, z)


def remake(name, ref, covers=False, keep=False, smooth=30):
    """Register fn() as the mesh of `name`, over whatever had the name before."""
    def deco(fn):
        G.ENTRIES[name] = dict(ref=tuple(float(x) for x in ref), build=fn, covers=covers, keep=keep, smooth=smooth)
        if name not in G.ORDER:
            G.ORDER.append(name)
        return fn
    return deco


def frame(w, h, t, d, x=0.0, y=0.0, z=0.0):
    return merge(box(w, t, d, x, y + h / 2 - t / 2, z), box(w, t, d, x, y - h / 2 + t / 2, z),
                 box(t, h - 2 * t, d, x - w / 2 + t / 2, y, z), box(t, h - 2 * t, d, x + w / 2 - t / 2, y, z))


def round4(fn):
    """fn(length, out) drawn on the four faces of a w by d mass: out = -Z of each."""
    def run(w, d):
        a, b = fn(w, d / 2), fn(d, w / 2)
        return merge(a, rot(a, "y", 180), rot(b, "y", 90), rot(b, "y", -90))
    return run


# ══ the buildings' masses ══════════════════════════════════════════════════════════
def corners(w, d, h, t, out, y=0.0, r=0.25):
    return merge(*[box(t, h, t, sx * (w / 2 - t / 2 + out), y, sz * (d / 2 - t / 2 + out), r=r) for sx in (-1, 1) for sz in (-1, 1)])


@remake("facade_office", (63, 160, 63), covers=True)
def facade_office():
    w, h, d = 63, 160, 63
    top = h / 2
    # four great corner piers, paired fins between, belts at the thirds, a hooded entrance floor and
    # a crown that steps back twice
    parts = [corners(w, d, h - 4, 4.4, 0.9, -1)]

    def face(L, o):
        v = []
        for u in (-0.27, 0.0, 0.27):
            for s in (-1, 1):
                v.append(box(0.8, h - 18, 1.5, u * L + s * 1.5, 1, -o - 0.7))
        for y in (-h * 0.17, h * 0.16):
            v.append(box(L - 6, 2.4, 1.2, 0, y, -o - 0.5))
        return merge(*v)

    parts.append(round4(face)(w, d))
    foot = merge(box(w + 2.8, 3.0, d + 2.8, 0, -top + 1.5, 0, r=0.4), box(w + 3.4, 2.2, d + 3.4, 0, -top + 15.0, 0, r=0.4))
    crown = merge(box(w + 3.2, 3.0, d + 3.2, 0, top - 1.5, 0, r=0.4), box(w - 6, 4.4, d - 6, 0, top + 2.2, 0, r=0.3), box(w - 14, 3.0, d - 14, 0, top + 5.6, 0, r=0.3))
    return [("self", box(w, h, d)), ("host_trim", merge(*parts)), ("host_pale", merge(foot, crown), "crown")]


@remake("facade_apartment", (43, 67, 43), covers=True)
def facade_apartment():
    w, h, d = 43, 67, 43
    top = h / 2

    def face(L, o):
        v = []
        # two projecting bays up the front, and slim piers at the thirds
        for s in (-1, 1):
            v.append(box(1.6, h - 12, 1.3, s * L * 0.335, 3.4, -o - 0.5, r=0.2))
            v.append(box(1.6, h - 12, 1.3, s * L * 0.165, 3.4, -o - 0.5, r=0.2))
        return merge(*v)

    piers = merge(round4(face)(w, d), corners(w, d, h - 3, 2.6, 0.7, -0.5))
    eave = merge(box(w + 3.6, 1.5, d + 3.6, 0, top - 0.75, 0, r=0.3), box(w + 2.0, 1.2, d + 2.0, 0, top - 2.1, 0, r=0.2),
                 box(w + 1.6, 1.0, d + 1.6, 0, -top + 10.2, 0, r=0.2))
    foot = box(w + 1.4, 2.4, d + 1.4, 0, -top + 1.2, 0, r=0.3)
    return [("self", box(w, h, d)), ("host_trim", piers), ("host_pale", eave, "eave"), ("host_trim", foot, "base")]


@remake("facade_brick", (43, 66, 43), covers=True)
def facade_brick():
    w, h, d = 43, 66, 43
    top = h / 2
    quoin = []
    y, i = -top + 20.4, 0  # (over the shop floor: they stood in its windows)
    while y < top - 6:
        lw = 3.6 if i % 2 == 0 else 2.4
        for sx in (-1, 1):
            for sz in (-1, 1):
                quoin.append(box(lw, 4.6, lw, sx * (w / 2 - lw / 2 + 0.5), y, sz * (d / 2 - lw / 2 + 0.5), r=0.18))
        y += 5.4
        i += 1

    def head(L, o):
        # an arcade of corbels under a deep cornice, a raised middle over the street
        v = [box(1.1, 2.0, 1.4, -L / 2 + 2.6 + (L - 5.2) * k / 7, top - 3.6, -o - 0.6, r=0.15) for k in range(8)]
        v.append(box(L * 0.34, 3.4, 1.4, 0, top + 1.6, -o + 0.2, r=0.25))
        v.append(box(L * 0.2, 1.8, 1.4, 0, top + 4.0, -o + 0.2, r=0.25))
        return merge(*v)

    stone = merge(*quoin, round4(head)(w, d), box(w + 3.4, 1.7, d + 3.4, 0, top - 1.2, 0, r=0.3), box(w + 1.3, 1.0, d + 1.3, 0, -top + 10.4, 0, r=0.2))
    foot = box(w + 1.5, 2.8, d + 1.5, 0, -top + 1.4, 0, r=0.3)
    return [("brick", box(w, h, d)), ("host_pale", stone), ("host_trim", foot, "base")]


@remake("facade_shops", (43, 46, 43), covers=True)
def facade_shops():
    w, h, d = 43, 46, 43
    top = h / 2

    def face(L, o):
        v = [box(2.0, h - 6, 1.2, u * L, -1.5, -o - 0.45, r=0.2) for u in (-1 / 3, 1 / 3)]
        v.append(box(L * 0.4, 4.4, 1.2, 0, top + 1.6, -o + 0.3, r=0.3))
        return merge(*v)

    trim = merge(round4(face)(w, d), corners(w, d, h - 2, 2.8, 0.7, -0.5))
    band = merge(box(w + 2.8, 1.8, d + 2.8, 0, top - 0.9, 0, r=0.35), box(w + 1.8, 2.6, d + 1.8, 0, -top + 11.2, 0, r=0.3))
    foot = box(w + 1.4, 2.0, d + 1.4, 0, -top + 1.0, 0, r=0.3)
    return [("self", box(w, h, d)), ("host_trim", trim), ("host_pale", band, "band"), ("host_trim", foot, "base")]


@remake("facade_warehouse", (36, 26, 50), covers=True)
def facade_warehouse():
    w, h, d = 36, 26, 50
    top = h / 2

    def side_(L, o):
        v = []
        n = 5
        for i in range(n + 1):
            u = -L / 2 + 1 + (L - 2) * i / n
            v.append(box(1.4, h - 1, 1.1, u, 0, -o - 0.45, r=0.15))
        for i in range(n):
            u = -L / 2 + 1 + (L - 2) * (i + 0.5) / n
            v.append(box((L - 2) / n - 1.6, 0.8, 0.6, u, top - 7.5, -o - 0.3))
        return merge(*v)

    trim = merge(round4(side_)(w, d), box(w + 2.4, 1.8, d + 2.4, 0, top - 0.9, 0, r=0.3))
    foot = box(w + 1.6, 3.2, d + 1.6, 0, -top + 1.6, 0, r=0.3)
    return [("self", box(w, h, d)), ("host_trim", trim), ("concrete", foot, "base")]


# ══ the rows of windows ═════════════════════════════════════════════════════════════
def window_row(style, n, band_d=0.2):
    W, z0 = n * BAY, -band_d / 2
    pane, bars, extra = [], [], []
    for i in range(n):
        x = -W / 2 + BAY * (i + 0.5)
        if style == "office":
            # a tall pane set back between deep posts, a shade over it, a solid sill
            pane.append(box(BAY - 0.9, 5.6, 0.12, x, -0.1, z0 - 0.06))
            bars.append(box(0.9, 7.6, 1.0, x - BAY / 2 + 0.2, -0.3, z0 - 0.45))
            extra.append(box(BAY - 0.7, 0.5, 1.5, x, 2.95, z0 - 0.7))
            extra.append(box(BAY - 0.7, 1.1, 0.7, x, -3.45, z0 - 0.32))
        elif style == "shop":
            # a deep shop window: a lit head, one great pane, a panelled foot, goods on the step
            pane.append(box(BAY - 1.0, 5.3, 0.12, x, -0.8, z0 - 0.05))
            bars.append(box(1.0, 8.3, 1.0, x - BAY / 2 + 0.2, -0.85, z0 - 0.45, r=0.12))
            bars.append(box(BAY - 0.8, 1.5, 0.8, x, -4.25, z0 - 0.36))
            bars.append(box(BAY - 0.8, 0.9, 1.0, x, 2.6, z0 - 0.45))
            extra.append(box(BAY - 1.6, 0.28, 0.4, x, 2.02, z0 - 0.62))
        elif style == "brick":
            # a sash window under a stone head, panelled shutters, a box of flowers on every other sill
            w, h = 3.3, 5.0
            pane.append(box(w, h, 0.12, x, 0.1, z0 - 0.05))
            bars.append(frame(w + 0.7, h + 0.7, 0.5, 0.6, x, 0.1, z0 - 0.26))
            bars.append(box(w, 0.36, 0.42, x, 0.3, z0 - 0.2))
            for s in (-1, 1):
                extra.append(box(1.15, h + 0.3, 0.34, x + s * (w / 2 + 1.0), 0.1, z0 - 0.17, r=0.08))
            extra.append(box(w + 1.5, 0.95, 0.75, x, h / 2 + 0.85, z0 - 0.34, r=0.12))
            extra.append(box(w + 1.3, 0.5, 1.0, x, -h / 2 - 0.45, z0 - 0.46, r=0.1))
        else:
            # an apartment: a wide window in a proud box frame; every other one a balcony with a solid front
            w, h = 4.5, 4.8
            pane.append(box(w, h, 0.12, x, 0.1, z0 - 0.05))
            bars.append(frame(w + 1.0, h + 1.0, 0.6, 0.9, x, 0.1, z0 - 0.4))
            bars.append(box(0.32, h, 0.4, x - 0.6, 0.1, z0 - 0.18))
            if i % 2 == 1:
                extra.append(box(w + 2.2, 0.55, 2.6, x, -h / 2 - 0.75, z0 - 1.25, r=0.1))
                extra.append(box(w + 2.2, 1.9, 0.34, x, -h / 2 + 0.45, z0 - 2.4, r=0.1))
                for s in (-1, 1):
                    extra.append(box(0.34, 1.9, 2.2, x + s * (w / 2 + 0.93), -h / 2 + 0.45, z0 - 1.2))
    if style in ("office", "shop"):
        bars.append(box(0.9, 7.6, 1.0, W / 2 - 0.2, -0.3, z0 - 0.45))
    if style == "shop":
        # (its end posts go on round the building's corner and meet the next face's: no slot between them)
        for s in (-1, 1):
            bars.append(box(1.9, 8.3, 1.02, s * (W / 2 + 0.5), -0.85, z0 - 0.45, r=0.1))
    looks = {"office": ("host_trim", "host_pale"), "shop": ("iron", "lamp"), "brick": ("white", "host_trim"), "apartment": ("host_pale", "host_trim")}[style]
    out = [("self", merge(*pane)), (looks[0], merge(*bars), "frame")]
    if extra:
        out.append((looks[1], merge(*extra), "trim"))
    return out


for _style in ("office", "apartment", "brick", "shop"):
    for _n in (2, 3, 4, 5, 6, 8, 10, 12):
        remake(f"windows_{_style}_{_n}", (_n * BAY, 2.6, 0.2))(lambda s=_style, k=_n: window_row(s, k))


def shopfront(n, bay=6.0):
    W = n * bay
    pane, bars, head = [], [], []
    for i in range(n):
        x = -W / 2 + bay * (i + 0.5)
        pane.append(box(bay - 0.9, 5.4, 0.12, x, -0.1, -0.04))
        bars.append(box(0.9, 7.5, 0.9, x - bay / 2 + 0.25, 0, -0.3, r=0.1))
        head.append(box(bay - 1.6, 0.26, 0.36, x, 2.62, -0.5))
    bars += [box(0.9, 7.5, 0.9, W / 2 - 0.25, 0, -0.3, r=0.1), box(W, 0.9, 0.8, 0, 3.25, -0.26), box(W, 1.0, 0.8, 0, -3.25, -0.26)]
    return [("self", merge(*pane)), ("iron", merge(*bars), "frame"), ("lamp", merge(*head), "light")]


for _n in (1, 2, 3, 4, 5):
    remake(f"shopfront_{_n}", (_n * 6.0, 7.5, 0.4))(lambda k=_n: shopfront(k))


@remake("facade_street", (24, 60, 14))
def facade_street():
    w, h, d = 24, 60, 14
    t = [box(2.4, h - 2, 1.5, s * (w / 2 - 1.2), -1, -d / 2 - 0.5, r=0.2) for s in (-1, 1)]
    t += [box(w + 1.8, 1.8, 2.6, 0, h / 2 - 0.9, -d / 2 - 0.7, r=0.3), box(w, 1.6, 1.4, 0, -h / 2 + 12.4, -d / 2 - 0.4, r=0.2),
          box(w * 0.4, 3.0, 1.6, 0, h / 2 + 1.3, -d / 2 + 0.2, r=0.3), box(w, 1.8, 0.8, 0, h / 2 + 0.8, 0.8)]
    t += [box(1.1, 1.8, 1.3, -w / 2 + 3 + (w - 6) * k / 5, h / 2 - 2.6, -d / 2 - 0.5, r=0.12) for k in range(6)]
    return [("self", box(w, h, d)), ("trim", merge(*t))]


# ══ roofs ═══════════════════════════════════════════════════════════════════════════
@remake("roof_parapet", (44, 1, 44))
def roof_parapet():
    w = 44
    wall = merge(*[rot(box(w, 2.6, 1.1, 0, 1.1, w / 2 - 0.55), "y", 90 * k) for k in range(4)])
    cope = merge(*[rot(box(w + 0.8, 0.5, 1.8, 0, 2.6, w / 2 - 0.55, r=0.12), "y", 90 * k) for k in range(4)],
                 *[box(2.4, 1.2, 2.4, sx * (w / 2 - 0.7), 2.9, sz * (w / 2 - 0.7), r=0.2) for sx in (-1, 1) for sz in (-1, 1)])
    return [("self", box(w, 1, w)), ("host_trim", wall, "parapet"), ("host_pale", cope, "coping")]


@remake("roof_unit_1", (6, 4, 6))
def roof_ac():
    # two cooling units side by side on a skid, their fans under guards
    body = merge(box(2.7, 2.9, 5.2, -1.5, -0.35, 0, r=0.22), box(2.7, 2.9, 5.2, 1.5, -0.35, 0, r=0.22))
    dark = [box(6, 0.4, 0.8, 0, -1.85, s * 1.9) for s in (-1, 1)]
    for s in (-1, 1):
        for z in (-1.25, 1.25):
            dark += [cyl(0.95, 0.24, s * 1.5, 1.18, z, seg=10), ]
        dark += [box(0.12, 0.3, 4.4, s * 2.9, -1.0 + 0.6 * k, 0) for k in range(3)]
    fan = [rot(box(1.7, 0.08, 0.3), "y", 45 * k) for k in range(2)]
    blades = merge(*[at(merge(*fan), s * 1.5, 1.33, z) for s in (-1, 1) for z in (-1.25, 1.25)])
    return [("self", body), ("iron", merge(*dark), "fan"), ("steel", blades, "blades")]


@remake("roof_unit_2", (6, 4, 6))
def roof_tank():
    tank = merge(cyl(2.3, 3.0, 0, 0.9, 0, seg=12), lathe_at([(2.4, 2.5), (3.7, 0.2)], 12))
    hoops = merge(*[lathe_at([(y - 0.14, 2.3), (y - 0.14, 2.46), (y + 0.14, 2.46), (y + 0.14, 2.3)], 12) for y in (-0.1, 1.0, 2.0)])
    legs = merge(*[box(0.5, 1.9, 0.5, sx * 1.6, -1.1, sz * 1.6) for sx in (-1, 1) for sz in (-1, 1)], box(4.2, 0.4, 4.2, 0, -0.6, 0))
    return [("wood", tank), ("iron", merge(hoops, legs), "legs")]


@remake("roof_unit_3", (6, 4, 6))
def roof_hut():
    # the stair's head: a little house with a door and a lamp, two vents beside it
    hut = box(3.8, 3.8, 5.4, -0.9, -0.1, 0, r=0.15)
    cap = box(4.6, 0.5, 6.0, -0.9, 1.95, 0, r=0.12)
    door = box(2.0, 2.9, 0.2, -0.9, -0.5, -2.75)
    vents = merge(cyl(0.55, 2.6, 2.1, -0.7, -1.4, seg=8), lathe_at([(0.5, 0.5), (0.7, 0.95), (1.15, 0.3)], 8, 2.1, 0, -1.4), cyl(0.7, 1.6, 2.0, -1.2, 1.2, seg=8), lathe_at([(-0.5, 0.6), (-0.3, 1.1), (0.1, 0.3)], 8, 2.0, 0, 1.2))
    return [("self", hut), ("host_trim", cap, "cap"), ("iron", merge(door, vents), "door"), ("lamp", box(0.9, 0.3, 0.3, -0.9, 1.3, -2.85), "lamp")]


# ══ the shopfront's pieces, signs ═══════════════════════════════════════════════════
@remake("awning", (18, 0.4, 4))
def awning():
    # a deep canvas hood in broad stripes, a scalloped edge, round ends
    w, n = 18, 9
    self_, white = [], []
    for i in range(n):
        x0 = -w / 2 + w * i / n
        cw = w / n
        slope = [[[x0, 1.5, 2.0], [x0 + cw, 1.5, 2.0], [x0 + cw, -0.35, -2.2], [x0, -0.35, -2.2],
                  [x0, 1.75, 2.0], [x0 + cw, 1.75, 2.0], [x0 + cw, -0.1, -2.2], [x0, -0.1, -2.2]],
                 [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [2, 6, 7, 3], [1, 5, 6, 2], [3, 7, 4, 0]]]
        lip = slab_xy([(x0, -0.1), (x0, -1.0), (x0 + cw * 0.25, -1.35), (x0 + cw * 0.75, -1.35), (x0 + cw, -1.0), (x0 + cw, -0.1)], 0.16, -2.2)
        (self_ if i % 2 == 0 else white).extend([tuple(slope), lip])
    arms = merge(*[span((s * (w / 2 - 0.4), -0.3, -1.9), (s * (w / 2 - 0.4), -1.5, 1.9), 0.24) for s in (-1, 1)], box(w, 0.4, 0.4, 0, 1.55, 1.9))
    return [("self", merge(*self_)), ("white", merge(*white), "stripes"), ("iron", arms, "frame")]


@remake("door_shop", (5, 7.5, 0.3))
def door_shop():
    glass = merge(box(1.75, 5.0, 0.12, -1.1, 0.2, 0), box(1.75, 5.0, 0.12, 1.1, 0.2, 0), box(3.9, 0.8, 0.12, 0, 3.05, 0))
    fr = merge(frame(5.6, 7.7, 0.6, 0.8, 0, 0.1, -0.1), box(0.5, 6.0, 0.5, 0, -0.3, -0.05), box(4.6, 0.4, 0.5, 0, 2.6, -0.05), box(4.6, 0.9, 0.42, 0, -2.85, -0.05))
    bars = merge(box(0.18, 2.2, 0.3, -0.42, 0.0, -0.45, r=0.05), box(0.18, 2.2, 0.3, 0.42, 0.0, -0.45, r=0.05), box(5.4, 0.3, 1.5, 0, -3.65, -0.9, r=0.08))
    return [("self", glass), ("iron", fr, "frame"), ("chrome", bars, "handles")]


@remake("entrance_canopy", (18, 0.4, 4), covers=True)
def entrance_canopy():
    slab = merge(box(23, 1.3, 9.0, 0, 1.1, -2.6, r=0.35), box(17, 0.9, 6.4, 0, 2.1, -1.8, r=0.25))
    cols = merge(*[box(1.5, 8.2, 1.5, s * 8.6, -3.7, -5.6, r=0.3) for s in (-1, 1)], *[box(2.3, 0.8, 2.3, s * 8.6, y, -5.6, r=0.2) for s in (-1, 1) for y in (0.2, -7.9)])
    strip = merge(box(23.3, 0.36, 0.2, 0, 1.1, -7.1), box(0.2, 0.36, 8.6, -11.55, 1.1, -2.7), box(0.2, 0.36, 8.6, 11.55, 1.1, -2.7))
    down = merge(*[box(2.4, 0.16, 2.4, x, 0.4, -3.2) for x in (-5.4, 0, 5.4)])
    step = merge(box(22, 0.5, 9.4, 0, -8.2, -2.6, r=0.12), box(20, 0.5, 7.4, 0, -7.75, -1.8, r=0.12))
    return [("white", slab), ("chrome", cols, "columns"), ("blue", strip, "strip"), ("lamp", down, "soffit"), ("concrete", step, "step")]


@remake("tower_crown", (64.8, 6, 64.8))
def tower_crown():
    w = 64.8

    def face(L, o):
        v = []
        for i in range(7):
            u = -L / 2 + L * (i + 0.5) / 7
            tall = 9.0 if i % 2 == 0 else 6.4
            v.append(box(3.0, tall, 1.6, u, -3 + tall / 2, -o + 0.4))
        return merge(*v)

    fins = merge(round4(face)(w, w), *[box(5, 12, 5, sx * (w / 2 - 2), 2.2, sz * (w / 2 - 2), r=0.5) for sx in (-1, 1) for sz in (-1, 1)])
    glow = merge(*[rot(box(w - 8, 0.8, 0.5, 0, 1.2, -w / 2 - 0.5), "y", 90 * k) for k in range(4)])
    return [("host_pale", merge(fins, box(w + 1.4, 1.6, w + 1.4, 0, -2.4, 0, r=0.3))), ("self", glow, "glow")]


@remake("sign_blade", (2.6, 26, 0.6))
def sign_blade():
    h = 26
    face = box(1.9, h - 2.6, 0.62)
    case = merge(frame(2.9, h, 0.45, 0.9), box(3.3, 0.9, 1.2, 0, h / 2 + 0.2, 0, r=0.15), box(3.3, 0.9, 1.2, 0, -h / 2 - 0.2, 0, r=0.15),
                 *[box(0.5, 0.5, 1.4, 0, y, 0.9) for y in (h / 2 - 2.4, -h / 2 + 2.4)])
    bands = merge(*[box(1.92, 0.3, 0.7, 0, y, 0) for y in (-7.4, 0, 7.4)])
    return [("self", face), ("iron", merge(case, bands), "frame")]


@remake("sign_frame", (30, 5, 0.4), keep=True)
def sign_frame():
    w, h = 30, 5
    edge = merge(box(w + 1.6, 0.8, 1.1, 0, h / 2 + 0.36, 0.1, r=0.14), box(w + 1.6, 0.8, 1.1, 0, -h / 2 - 0.36, 0.1, r=0.14),
                 box(0.8, h + 0.4, 1.1, w / 2 + 0.36, 0, 0.1), box(0.8, h + 0.4, 1.1, -w / 2 - 0.36, 0, 0.1))
    lamps = merge(*[merge(box(0.3, 0.7, 1.5, x, h / 2 + 0.8, -0.8), box(1.8, 0.4, 0.5, x, h / 2 + 0.9, -1.5, r=0.1)) for x in (-w * 0.32, 0, w * 0.32)])
    return [("steel", edge), ("iron", lamps, "lamps")]


@remake("sign_box", (16, 2.4, 0.5))
def sign_box():
    return [("self", box(15.2, 1.8, 0.2, 0, 0, -0.3)), ("iron", merge(frame(16.4, 2.8, 0.5, 0.8), box(15.6, 2.0, 0.3, 0, 0, 0.1)), "casing")]


@remake("screen_frame", (44, 26, 2))
def screen_frame():
    w, h = 44, 26
    v = merge(frame(w + 2.4, h + 2.4, 1.8, 2.8), box(w, h, 1.4, 0, 0, 0.4), box(w * 0.5, 1.8, 3.4, 0, h / 2 + 1.8, 0, r=0.3))
    glow = merge(box(w + 1.0, 0.34, 0.3, 0, h / 2 + 0.3, -1.5), box(w + 1.0, 0.34, 0.3, 0, -h / 2 - 0.3, -1.5))
    return [("self", v), ("blue", glow, "strip")]


@remake("screen_post", (3, 14, 3))
def screen_post():
    v = merge(box(2.6, 14, 2.6, r=0.3), box(5.0, 1.6, 5.0, 0, -6.2, 0, r=0.3), box(4.0, 1.0, 4.0, 0, 6.5, 0, r=0.2), *[box(2.9, 0.4, 2.9, 0, y, 0) for y in (-2, 1, 4)])
    return [("self", v)]


# ══ the street ══════════════════════════════════════════════════════════════════════
@remake("curb", (110, 1.4, 0.8))
def curb():
    n = 11
    L = 110
    return [("self", merge(*[box(L / n - 0.16, 1.4, 1.3, -L / 2 + L * (i + 0.5) / n, 0.02, 0.18, r=0.16) for i in range(n)]))]


@remake("lamp_street", (0.5, 16, 0.5), covers=True)
def lamp_street():
    # a fluted post on a heavy foot, an arm that curves out over the pavement, a broad hooded head
    h = 16
    post = merge(box(1.9, 1.0, 1.9, 0, -h / 2 + 0.1, 0, r=0.2), box(1.4, 2.2, 1.4, 0, -h / 2 + 1.6, 0, r=0.2), cyl(0.36, h - 3, 0, 0.6, 0, seg=8, r2=0.26),
                 box(0.8, 0.5, 0.8, 0, h / 2 - 1.0, 0, r=0.1), lathe_at([(h / 2 - 0.9, 0.3), (h / 2 + 0.1, 0.42), (h / 2 + 0.5, 0.05)], 8))
    arm = merge(tube([(0, h / 2 - 2.6, 0), (0, h / 2 - 0.2, -0.9), (0, h / 2 + 0.5, -2.2), (0, h / 2 + 0.4, -3.4)], 0.2, 6), tube([(0, h / 2 - 3.6, 0), (0, h / 2 - 1.6, -1.2), (0, h / 2 + 0.1, -2.4)], 0.12, 5))
    hood = merge(box(1.9, 0.5, 2.9, 0, h / 2 + 0.4, -3.9, r=0.18), box(1.2, 0.4, 1.8, 0, h / 2 + 0.75, -3.9, r=0.14))
    lens = box(1.5, 0.22, 2.4, 0, h / 2 + 0.08, -3.9)
    return [("self", post), ("self", merge(arm, hood), "arm"), ("lamp", lens, "lens")]


def signal(lit):
    h = 17
    post = merge(box(1.6, 1.4, 1.6, 0, -h / 2 + 0.6, 0, r=0.2), cyl(0.36, h - 1, 0, 0.3, 0, seg=8, r2=0.3), box(0.6, 0.6, 9.4, 0, h / 2 - 0.4, -4.4, r=0.12),
                 span((0, h / 2 - 3.2, 0), (0, h / 2 - 0.6, -2.8), 0.3), box(1.0, 1.5, 0.8, 0.0, -h / 2 + 5.0, -0.5, r=0.12))
    head = merge(box(1.7, 4.6, 1.2, 0, h / 2 - 2.6, -8.2, r=0.25), *[box(1.5, 0.22, 1.0, 0, h / 2 - 1.05 - 1.4 * k + 0.35, -9.1) for k in range(3)])
    return post, head


@remake("traffic_signal", (0.55, 17, 0.55), covers=True)
def traffic_signal():
    h = 17
    post, head = signal(True)

    def lens(k):
        return cyl(0.5, 0.2, 0, h / 2 - 1.2 - 1.4 * k, -8.86, axis="z", seg=10)
    # (the lit lens by its place in this list: world_city.py's aliases traffic_signal_red and _green)
    return [("self", post), ("unlit", lens(0), "top"), ("unlit", lens(1), "middle"), ("unlit", lens(2), "bottom"), ("black", head, "head")]


@remake("bus_shelter", (12, 0.5, 4.6), covers=True)
def bus_shelter():
    roof = merge(box(13.4, 0.7, 5.4, 0, 0.3, -0.2, r=0.2), box(12.4, 0.5, 4.2, 0, 0.8, 0, r=0.15))
    posts = merge(*[box(0.55, 7.2, 0.55, sx * 5.9, -3.7, 1.9, r=0.1) for sx in (-1, 0, 1)], box(0.5, 7.2, 0.5, 5.9, -3.7, -1.9, r=0.1), box(12.2, 0.5, 0.5, 0, -6.9, 1.9))
    glass = merge(box(5.4, 5.2, 0.14, -2.95, -3.9, 1.9), box(5.4, 5.2, 0.14, 2.95, -3.9, 1.9))
    ad = box(0.3, 5.0, 3.5, 5.9, -3.8, 0.0, r=0.1)
    seat = merge(box(8.0, 0.4, 1.4, -0.8, -5.7, 1.0, r=0.12), box(8.0, 1.2, 0.3, -0.8, -4.5, 1.7, r=0.1))
    legs = merge(*[box(0.5, 1.4, 1.0, x - 0.8, -6.5, 1.0) for x in (-3.0, 3.0)])
    sign = merge(cyl(0.18, 9.2, -7.5, -2.9, -2.0, seg=6), box(1.2, 0.5, 1.2, -7.5, -7.3, -2.0, r=0.1))
    plate = merge(box(0.3, 2.2, 2.2, -7.5, 1.0, -2.0, r=0.3), box(0.26, 1.2, 1.8, -7.5, -0.9, -2.0, r=0.1))
    light = box(11.0, 0.12, 0.6, 0, -0.1, -0.6)
    return [("self", merge(roof, posts, legs, sign)), ("glass", glass, "glass"), ("screen", ad, "ad"), ("wood", seat, "bench"), ("sign_blue", plate, "sign"), ("lamp", light, "light")]


@remake("bench_park", (10, 1.6, 3))
def bench_park():
    slats = merge(*[box(10, 0.34, 0.72, 0, 0.15, -1.0 + 0.82 * k, r=0.1) for k in range(3)], *[box(10, 0.72, 0.32, 0, 1.0 + 0.86 * k, 1.35 + 0.18 * k, r=0.1) for k in range(2)])
    ends = merge(*[merge(box(0.7, 1.0, 2.7, s * 4.2, -0.45, 0, r=0.15), box(0.6, 2.5, 0.5, s * 4.2, 0.9, 1.5, r=0.1), box(0.8, 0.35, 2.6, s * 4.6, 0.95, -0.1, r=0.12)) for s in (-1, 1)])
    return [("self", slats), ("iron", ends, "legs")]


@remake("hydrant", (0.9, 2.2, 0.9), covers=True)
def hydrant():
    body = merge(box(1.3, 0.3, 1.3, 0, -0.98, 0, r=0.08), cyl(0.42, 1.5, 0, -0.1, 0, seg=8), box(1.1, 0.24, 1.1, 0, 0.55, 0, r=0.06), lathe_at([(0.66, 0.46), (1.0, 0.36), (1.2, 0.08)], 8))
    caps = merge(box(1.6, 0.42, 0.42, 0, 0.12, 0, r=0.08), box(0.52, 0.52, 0.5, 0, 0.02, -0.48, r=0.08), box(0.24, 0.24, 0.24, 0, 1.25, 0))
    return [("self", body), ("chrome", caps, "caps")]


@remake("trash_bin", (1.5, 2.5, 1.5), covers=True)
def trash_bin():
    body = merge(box(1.7, 2.1, 1.7, 0, -0.15, 0, r=0.16), box(2.0, 0.36, 2.0, 0, 1.35, 0, r=0.12), *[box(0.3, 0.5, 0.3, sx * 0.75, 0.95, sz * 0.75) for sx in (-1, 1) for sz in (-1, 1)])
    dark = merge(box(1.5, 0.4, 1.5, 0, 0.9, 0), box(1.8, 0.24, 1.8, 0, -1.2, 0))
    band = box(1.76, 0.36, 1.76, 0, 0.35, 0)
    return [("self", body), ("black", dark, "inner"), ("pale", band, "band")]


@remake("vending_machine", (3.2, 6.2, 2.4), covers=True)
def vending_machine():
    cab = merge(box(3.4, 6.2, 2.4, r=0.22), box(3.6, 0.6, 2.7, 0, 2.95, 0, r=0.12), box(3.5, 0.5, 2.6, 0, -2.9, 0, r=0.1))
    screen = box(2.1, 3.0, 0.1, -0.42, 1.0, -1.22)
    cans = merge(*[box(0.34, 0.62, 0.2, -1.2 + 0.52 * i, 0.05 + 0.95 * k, -1.32, r=0.05) for i in range(4) for k in range(3)])
    dark = merge(box(2.3, 0.9, 0.16, -0.3, -1.7, -1.22), box(0.7, 3.0, 0.12, 1.12, 1.0, -1.22))
    head = box(2.9, 0.42, 0.12, 0, 2.95, -1.38)
    return [("self", cab), ("screen", screen, "screen"), ("black", dark, "panel"), ("pale", cans, "cans"), ("lamp", head, "header")]


@remake("planter", (5, 2, 5))
def planter():
    body = merge(box(5, 1.7, 5, 0, -0.15, 0, r=0.2), box(5.7, 0.55, 5.7, 0, 0.8, 0, r=0.14), box(5.4, 0.35, 5.4, 0, -0.9, 0, r=0.08))
    return [("self", body), ("soil", box(4.4, 0.2, 4.4, 0, 1.05, 0), "soil")]


@remake("traffic_cone", (1.1, 1.7, 1.1))
def traffic_cone():
    cone = merge(cyl(0.42, 1.5, 0, 0.05, 0, seg=8, r2=0.1))
    bands = merge(cyl(0.355, 0.32, 0, 0.0, 0, seg=8, r2=0.29), cyl(0.22, 0.22, 0, 0.45, 0, seg=8, r2=0.18))
    return [("self", cone), ("white", scaled(bands, 1.05, 1, 1.05), "bands"), ("black", box(1.2, 0.2, 1.2, 0, -0.75, 0, r=0.06), "base")]


@remake("barrier_panel", (10, 3, 0.5))
def barrier_panel():
    board = box(10, 1.5, 0.4, 0, 0.6, 0, r=0.08)
    chev = []
    for i in range(4):
        x = -4.0 + i * 2.5
        chev.append(slab_xy([(x - 0.3, -0.12), (x + 0.6, -0.12), (x + 1.5, 1.32), (x + 0.6, 1.32)], 0.5, 0))
    feet = merge(*[merge(box(0.5, 2.8, 0.5, s * 4.0, -0.2, 0), box(1.2, 0.4, 2.6, s * 4.0, -1.4, 0, r=0.1)) for s in (-1, 1)])
    lamps = merge(*[box(0.7, 0.6, 0.5, s * 4.0, 1.6, 0, r=0.12) for s in (-1, 1)])
    return [("self", board), ("white", merge(*chev), "stripes"), ("iron", feet, "feet"), ("amber", lamps, "lamps")]


@remake("shipping_container", (8, 8.5, 20))
def shipping_container():
    w, h, d = 8, 8.5, 20
    core = box(w - 0.6, h - 0.5, d - 0.5)
    ribs = []
    for i in range(9):
        z = -d / 2 + 1.6 + (d - 3.2) * i / 8
        ribs += [box(0.4, h - 1.6, 0.9, s * (w / 2 - 0.25), 0, z) for s in (-1, 1)]
    ribs += [box(1.0, h - 1.6, 0.34, x, 0, d / 2 - 0.2) for x in (-2.4, 0, 2.4)]
    fr = [box(0.9, h, 0.9, sx * (w / 2 - 0.4), 0, sz * (d / 2 - 0.4), r=0.12) for sx in (-1, 1) for sz in (-1, 1)]
    fr += [box(w, 0.7, 0.7, 0, sy * (h / 2 - 0.35), sz * (d / 2 - 0.35)) for sy in (-1, 1) for sz in (-1, 1)]
    fr += [box(0.7, 0.7, d, sx * (w / 2 - 0.35), sy * (h / 2 - 0.35), 0) for sx in (-1, 1) for sy in (-1, 1)]
    bars = merge(*[box(0.24, h - 1.4, 0.3, x, 0, -d / 2 + 0.05) for x in (-2.7, -1.0, 1.0, 2.7)], *[box(1.6, 0.3, 0.4, x, -0.6, -d / 2 + 0.02) for x in (-1.8, 1.8)], box(0.3, h - 1.2, 0.2, 0, 0, -d / 2 + 0.1))
    # its line's band and name board down both sides, and the paper a yard sticks on
    band = merge(*[box(0.16, 1.5, d - 2.0, sx * (w / 2 - 0.02), 1.5, 0) for sx in (-1, 1)], *[box(0.18, 2.6, 3.4, sx * (w / 2 + 0.02), -1.4, sx * 5.6) for sx in (-1, 1)])
    ink = merge(*[box(0.2, 0.34, 2.4 - 0.5 * k, sx * (w / 2 + 0.06), -0.7 - 0.62 * k, sx * 5.6) for sx in (-1, 1) for k in range(3)],
                *[box(0.2, 1.0, 0.8, sx * (w / 2 + 0.04), 1.5, z) for sx in (-1, 1) for z in (-3.4, -2.0, -0.6, 1.4, 2.8)])
    vent = merge(*[box(0.3, 0.9, 1.5, sx * (w / 2 - 0.02), h / 2 - 1.5, sx * -7.4) for sx in (-1, 1)])
    return [("self", merge(core, *ribs)), ("trim", merge(*fr), "frame"), ("steel", merge(bars, vent), "bars"), ("pale", band, "band"), ("dark", ink, "ink")]


# ══ vehicles: broad-shouldered, a bevelled block each, big arches over big wheels ═════════
def hull(profile, half, lean=0.0):
    """A body from its side outline [(z, y)] (counter-clockwise seen from +X), `half` wide each way."""
    v, f = prism([(-z, y) for (z, y) in profile], -half, half)
    # (the outline's plane is Z-Y: turned so its depth runs along X)
    v = [[p[2] * (1 - lean * max(0.0, p[1])), p[1], -p[0]] for p in v]
    return v, f


CARS = {
    # the lower body's outline, the cabin's, the roof (front z, back z, height)
    "sedan": ([(-6.5, -1.0), (6.5, -1.0), (6.5, 0.7), (6.2, 1.05), (3.6, 1.2), (-2.6, 1.1), (-6.1, 0.75), (-6.5, 0.35)],
              [(-2.5, 1.0), (4.2, 1.1), (2.7, 3.05), (-0.8, 3.05)], (-0.8, 2.7, 3.05)),
    "hatch": ([(-6.3, -1.0), (6.3, -1.0), (6.3, 1.0), (5.9, 1.3), (-2.4, 1.15), (-5.9, 0.8), (-6.3, 0.35)],
              [(-2.4, 1.0), (6.0, 1.2), (4.9, 3.15), (-0.7, 3.2)], (-0.7, 4.9, 3.18)),
    "suv": ([(-6.5, -0.9), (6.5, -0.9), (6.5, 1.35), (6.2, 1.6), (-2.7, 1.6), (-6.1, 1.35), (-6.5, 0.9)],
            [(-2.8, 1.5), (6.2, 1.5), (5.8, 3.85), (-1.3, 3.85)], (-1.3, 5.8, 3.85)),
    "van": ([(-6.5, -1.0), (6.5, -1.0), (6.5, 1.3), (-4.7, 1.3), (-6.2, 0.9), (-6.5, 0.4)],
            [(-4.9, 1.2), (6.4, 1.2), (6.4, 4.1), (-3.3, 4.1)], (-3.3, 6.4, 4.1)),
}


def car(kind):
    low, cab, (rz0, rz1, ry) = CARS[kind]
    arch = []
    for s in (-1, 1):
        for z in (-4, 4):
            # (a flared arch: a bevelled hood over each wheel)
            arch.append(box(0.7, 0.55, 3.7, s * 3.05, 0.62, z, r=0.15))
            arch += [box(0.7, 1.2, 0.55, s * 3.05, -0.05, z + q * 1.72, r=0.12) for q in (-1, 1)]
    paint = merge(hull(low, 3.0), box(6.5, 0.42, 9.6 if kind != "van" else 11.0, 0, 0.35, 0.3, r=0.12), box(5.1, 0.3, rz1 - rz0 + 0.2, 0, ry + 0.1, (rz0 + rz1) / 2, r=0.12), *arch)
    glass = hull(cab, 2.75, 0.05)
    posts = []
    zs = [rz0 + 0.1, (rz0 + rz1) / 2 + 0.3, rz1 - 0.2]
    for s in (-1, 1):
        for z in zs[1:]:
            posts.append(box(0.3, ry - 1.0, 0.45, s * 2.62, (ry + 1.0) / 2, z))
        front = cab[0]
        posts.append(span((s * 2.66, 1.15, front[0] + 0.2), (s * 2.5, ry, rz0 + 0.1), 0.34))
    if kind == "van":
        # (a panel van: solid sides behind the driver)
        posts += [box(0.3, ry - 1.3, 8.2, s * 2.72, (ry + 1.25) / 2, 2.1) for s in (-1, 1)]
    y0 = 0.15 if kind != "suv" else 0.6
    trim = merge(box(6.4, 0.75, 0.8, 0, -0.75, -6.4, r=0.16), box(6.4, 0.75, 0.8, 0, -0.75, 6.4, r=0.16), box(6.2, 0.5, 11.6, 0, -1.1, 0), box(2.8, 0.7, 0.24, 0, y0, -6.5, r=0.06),
                 *[box(0.7, 0.5, 0.5, s * 3.15, 1.5 if kind != "suv" else 1.95, -1.9 if kind != "van" else -4.2, r=0.1) for s in (-1, 1)],
                 *[box(0.12, 0.16, 0.8, s * 3.04, 0.85, 1.4) for s in (-1, 1)])
    if kind == "suv":
        trim = merge(trim, *[box(0.24, 0.34, 6.0, s * 2.2, ry + 0.4, 2.2) for s in (-1, 1)], *[box(4.6, 0.2, 0.3, 0, ry + 0.46, z) for z in (0.4, 2.4, 4.4)])
    lamps = merge(*[box(1.35, 0.5, 0.3, s * 2.15, y0 + 0.05, -6.42, r=0.08) for s in (-1, 1)])
    tails = merge(*[box(1.1, 0.6, 0.3, s * 2.3, 0.45 if kind != "suv" else 0.95, 6.44, r=0.08) for s in (-1, 1)])
    return [("self", merge(paint, *posts)), ("glass", glass, "glass"), ("black", trim, "trim"), ("lamp", lamps, "lamps"), ("red", tails, "tails")]


for _k in CARS:
    remake("car_" + _k, (6.4, 2.4, 13), covers=True, smooth=28)(lambda k=_k: car(k))


@remake("car_police", (6.4, 2.4, 13), covers=True, smooth=28)
def car_police():
    out = car("sedan")
    bar = merge(box(4.6, 0.24, 1.1, 0, 3.4, 0.9), box(0.5, 0.5, 0.9, 0, 3.7, 0.9), *[box(0.35, 1.3, 0.3, x, -0.2, -6.95) for x in (-1.3, 1.3)], box(3.4, 0.3, 0.3, 0, 0.3, -6.95))
    red, blue = box(1.9, 0.55, 0.9, -1.25, 3.75, 0.9, r=0.14), box(1.9, 0.55, 0.9, 1.25, 3.75, 0.9, r=0.14)
    stripe = merge(*[box(0.1, 0.62, 9.4, s * 3.27, 0.36, 0.3) for s in (-1, 1)], box(3.0, 0.1, 3.0, 0, 1.12, -4.2))
    out[2] = ("black", merge(out[2][1], bar), "trim")
    return out + [("red", red, "beacon_red"), ("blue", blue, "beacon_blue"), ("police", stripe, "stripe")]


@remake("wheel", (1, 2.4, 2.4), smooth=40)
def wheel():
    tire = lathe_at([(-0.55, 0.7), (-0.55, 1.15), (-0.38, 1.3), (0.38, 1.3), (0.55, 1.15), (0.55, 0.7)], 14)
    rim = []
    for s in (-1, 1):
        rim.append(at(cyl(0.72, 0.12, seg=10), 0, s * 0.5, 0))
        rim += [at(rot(box(1.5, 0.16, 0.34), "y", 60 * k), 0, s * 0.56, 0) for k in range(3)]
        rim.append(at(cyl(0.24, 0.2, seg=8), 0, s * 0.6, 0))
    return [("self", xaxis(tire)), ("chrome", xaxis(merge(*rim)), "rim")]


@remake("bus", (7, 6.6, 30), covers=True, smooth=28)
def bus():
    side = [(-15.0, -3.3), (15.0, -3.3), (15.0, 3.0), (14.4, 3.5), (-14.2, 3.5), (-15.0, 2.6)]
    body = merge(hull(side, 3.5), box(5.6, 0.9, 9.0, 0, 3.85, 4.0, r=0.3), box(5.0, 0.8, 4.0, 0, 3.8, -8.0, r=0.3), box(7.3, 0.7, 29.0, 0, -0.35, 0, r=0.14))
    glass = merge(*[box(7.14, 2.5, 3.7, 0, 1.5, -10.6 + 4.2 * k) for k in range(6)], box(6.2, 3.3, 0.24, 0, 0.9, -15.02), box(5.6, 1.9, 0.24, 0, 1.5, 15.02))
    doors = merge(*[box(0.3, 5.4, 3.2, 3.5, -0.3, z) for z in (-12.6, 2.1)])
    trim = [box(7.4, 1.2, 0.8, 0, -2.8, s * 15.0, r=0.2) for s in (-1, 1)] + [box(7.3, 0.7, 28, 0, -3.1, 0)]
    trim += [box(0.8, 1.7, 0.6, s * 4.0, 1.2, -15.0, r=0.15) for s in (-1, 1)]
    trim += [box(7.5, 0.5, 4.2, 0, -1.3, z, r=0.12) for z in (-9.5, 9.5)]
    lamps = merge(*[box(1.4, 0.7, 0.3, s * 2.4, -1.9, -15.1, r=0.1) for s in (-1, 1)])
    tails = merge(*[box(0.9, 1.6, 0.3, s * 2.8, -1.4, 15.1, r=0.1) for s in (-1, 1)])
    return [("self", body), ("glass", merge(glass, doors), "glass"), ("black", merge(*trim), "trim"), ("lamp", lamps, "lamps"), ("red", tails, "tails"), ("amber", box(5.2, 0.9, 0.2, 0, 2.9, -15.1), "sign")]


# ══ green things: clusters of soft blocks, the same hand as the mountains ═════════════════
def clump(size, seed, n=6, squash=0.86):
    """A crown: a big soft-edged block and smaller ones grown out of it, each turned."""
    out = [rot(box(size, size * squash, size, r=size * 0.16), "y", 20 + seed * 37)]
    for k in range(n):
        a = seed * 1.9 + k * 2.39996
        s = size * (0.44 + 0.13 * math.sin(a * 2.7))
        y = size * (0.34 * math.sin(k * 1.7 + seed))
        d = size * 0.44
        out.append(at(rot(rot(box(s, s * 0.92, s, r=s * 0.16), "y", 57 * k + 11), "x", 9 * math.sin(k * 2.1)), math.cos(a) * d, y, math.sin(a) * d))
    return merge(*out)


@remake("foliage", (5.8, 5.8, 5.8))
def foliage():
    return [("self", clump(4.6, 1.3))]


@remake("shrub", (4.4, 4.4, 4.4))
def shrub():
    return [("self", clump(3.3, 4.1, 5, 0.8))]


@remake("tree_trunk", (5.5, 1.0, 1.0))
def tree_trunk():
    t = merge(cyl(0.62, 5.6, 0, 0, 0, seg=6, r2=0.4), *[rot(at(box(0.5, 0.9, 1.0, r=0.12), 0, -2.5, -0.6), "y", 120 * k + 15) for k in range(3)],
              span((0, 0.9, 0), (1.3, 3.0, 0.4), 0.42), span((0, 0.4, 0), (-1.1, 2.7, -0.7), 0.36))
    return [("self", xup(t))]


@remake("crown_block", (7.4, 7.4, 7.4))
def crown_block():
    # (a street tree's crown: Map's StreetCrown)
    return [("self", clump(6.2, 2.2, 8))]


@remake("pine_tier", (8, 5, 8))
def pine_tier():
    # (one storey of a blocky pine: a skirt of boughs, notched at its corners)
    skirt = merge(*[rot(at(box(4.4, 3.0, 4.2, r=0.4), 0, -0.7, -2.0), "y", 90 * k) for k in range(4)], *[rot(at(box(3.0, 2.6, 3.0, r=0.4), 0, -1.0, -2.9), "y", 45 + 90 * k) for k in range(4)])
    return [("self", merge(skirt, box(4.6, 3.6, 4.6, 0, 0.7, 0, r=0.5)))]


def _cliff(green):
    """The rock round the city (its +Z face looks at the street): courses of broken blocks that bulge
    and step back, turf and bushes on the shelves between them, dark clefts running down."""
    w, h, d = 75, 80, 80
    core = box(w - 2, h, d - 19, 0, 0, -9.5)
    pale, dark, turf, bush = [], [], [], []
    s = 7

    def roll():
        nonlocal s
        s = (s * 1103515245 + 12345) % 2147483648
        return s / 2147483648

    # (how far each course stands out: a foot, a deep shelf, a belly, a shelf, the brow)
    lean = [7.6, 4.0, 7.0, 1.6, 6.4]
    tall = [0.2, 0.17, 0.25, 0.17, 0.21]
    y0 = -h / 2
    for r_ in range(5):
        bh = h * tall[r_]
        x = -w / 2
        while x < w / 2 - 1:
            u = roll()
            bw = min(12 + 13 * u, w / 2 - x)
            if w / 2 - (x + bw) < 8:
                bw = w / 2 - x
            q = roll()
            z = d / 2 - 15 + lean[r_] + (q - 0.5) * 3.6
            b = rot(box(bw + 1.2, bh + 0.8, 14, r=1.0), "y", (q - 0.5) * 9)
            (pale if roll() > 0.34 else dark).append(at(b, x + bw / 2, y0 + bh / 2, z))
            if green and r_ in (0, 2) and roll() > 0.25:
                turf.append(box(bw - 0.6, 1.3, 6.4, x + bw / 2, y0 + bh + 0.6, z + 3.4, r=0.4))
                if roll() > 0.4:
                    k = 2.6 + 2.6 * roll()
                    bush.append(rot(box(k * 1.5, k, k * 1.2, r=0.7), "y", 40 * roll()))
                    bush[-1] = at(bush[-1], x + bw * (0.3 + 0.4 * roll()), y0 + bh + 1.0 + k / 2, z + 3.6)
            x += bw
        y0 += bh
    # clefts: three crooked dark seams from the brow to the grass
    cleft = []
    for x in (-23.5, 4.0, 27.0):
        y, k = -h / 2, 0
        while y < h / 2 - 1:
            seg = 9 + 8 * roll()
            top = min(y + seg, h / 2)
            cleft.append(box(1.5, top - y + 0.6, 12.5, x + (1.3 if k % 2 else -0.8), (y + top) / 2, d / 2 - 6.0 + (0 if k % 2 else 0.4)))
            y, k = top, k + 1
    out = [("self", merge(core, *pale)), ("trim", merge(*dark), "dark"), ("dark", merge(*cleft), "clefts")]
    if green:
        out.append(("leaf", merge(box(w - 1, 1.2, d - 14, 0, h / 2 - 0.4, -6), *turf, *bush), "green"))
    return out


@remake("cliff_face", (75, 80, 80))
def cliff_face():
    return _cliff(True)


@remake("cliff_bare", (75, 80, 80))
def cliff_bare():
    return _cliff(False)


@remake("waterfall", (13, 70, 11))
def waterfall():
    """A stream down a cleft in the rock (+Z looks at the street): sheets at different depths, white
    where they break on a ledge, stone cheeks either side."""
    w, h, d = 13, 70, 11
    sheet = [box(7.4, h * 0.46, 6, 0, h * 0.27, -1.0, r=0.4), box(9.6, h * 0.34, 7.6, 0, -h * 0.12, -0.4, r=0.4), box(w - 1, h * 0.24, d - 1, 0, -h * 0.38, 0, r=0.4)]
    foam = [box(8.4, 1.6, 7.4, 0, h * 0.045, 0.3, r=0.5), box(11.4, 1.8, 9.4, 0, -h * 0.27, 0.6, r=0.5), box(w + 3, 2.4, d + 3, 0, -h / 2 + 0.8, 1.2, r=0.7)]
    foam += [box(0.8, h * f, 0.6, x, y * h, z) for (x, y, z, f) in ((-2.0, 0.26, 2.2, 0.4), (1.6, 0.3, 2.2, 0.32), (-3.0, -0.12, 3.6, 0.28), (0.6, -0.1, 3.6, 0.3), (3.2, -0.14, 3.6, 0.24), (-4.2, -0.38, 5.2, 0.2), (1.8, -0.38, 5.2, 0.22))]
    rock = []
    for sx in (-1, 1):
        for k, (y, bh, out) in enumerate(((-0.4, 0.2, 1.6), (-0.2, 0.2, 0.6), (0.0, 0.2, 1.2), (0.2, 0.2, -0.4), (0.4, 0.2, 0.5))):
            rock.append(rot(box(5.4, h * bh + 0.6, d - 1, r=0.8), "y", sx * (8 - 4 * k)))
            rock[-1] = at(rock[-1], sx * (w / 2 + 1.2 - (0.8 if k > 2 else 0)), y * h, out - 0.6)
    return [("self", merge(*sheet)), ("white", merge(*foam), "foam"), ("stone", merge(*rock), "rock")]


@remake("fall_pool", (30, 0.7, 20))
def fall_pool():
    # a worn basin: the water, stones round its rim (none at the back, where the fall comes in)
    w, d = 30, 20
    rim = []
    for k in range(13):
        a = math.pi * (-0.08 + 1.16 * k / 12)
        rim.append(at(rot(box(4.6, 1.7 + (k * 7 % 3) * 0.7, 3.4, r=0.5), "y", 90 - math.degrees(a) + (k * 37 % 40 - 20)), math.cos(a) * (w / 2 - 1.6), 0.3, math.sin(a) * (d - 3) - d / 2 + 0.8))
    return [("self", box(w - 4, 0.7, d - 3, 0, 0, -1.0, r=0.3)), ("stone", merge(*rim), "rim")]


@remake("snow_drift", (30, 4, 16))
def snow_drift():
    # wind-blown snow: a long back, steep to leeward, in three soft blocks
    a = rot(box(27, 4.0, 9.5, r=1.7), "x", -9)
    b = rot(box(17, 3.0, 9, r=1.3), "y", 14)
    c = rot(box(13, 2.4, 7, r=1.0), "y", -17)
    return [("self", merge(at(a, 0, -0.5, -1.6), at(b, -6.5, -0.9, 2.8), at(c, 8.0, -1.0, 3.0)))]


@remake("end_wall", (28, 12.4, 0.5))
def end_wall():
    """The end of a building at the height of the eye (-Z looks out): a roller shutter, a service door
    under a lamp, a board of posters, a high window, the drainpipe and the meters."""
    w, h, d = 28, 12.4, 0.5
    base = -h / 2
    f = -d / 2
    wall = merge(box(w, h, d), box(w, 0.7, 0.9, 0, h / 2 - 0.35, f - 0.1, r=0.1), box(w, 1.5, 0.8, 0, base + 0.75, f - 0.1, r=0.1))
    shut = [box(9.2, 0.62, 0.36, -7.6, base + 1.0 + 0.78 * k, f - 0.12) for k in range(10)]
    steel = merge(*shut, box(10.2, 1.3, 1.0, -7.6, base + 9.3, f - 0.4, r=0.15), box(1.5, 2.0, 0.6, 10.6, base + 3.6, f - 0.25, r=0.1), box(1.3, 1.6, 0.6, 12.3, base + 3.8, f - 0.25, r=0.1))
    iron = merge(*[box(0.5, 9.4, 0.8, -7.6 + s * 5.0, base + 4.7, f - 0.3) for s in (-1, 1)],
                 box(4.0, 7.7, 0.45, 1.0, base + 3.85, f - 0.12), box(5.2, 0.4, 2.2, 1.0, base + 8.6, f - 1.0),
                 box(0.6, h, 0.6, 13.4, 0, f - 0.4), box(4.5, 0.35, 0.3, 8.0, base + 10.9, f - 0.15), box(0.35, 1.4, 0.35, 1.0, base + 9.2, f - 0.5))
    door = merge(box(3.2, 7.0, 0.3, 1.0, base + 3.6, f - 0.3, r=0.08))
    frame = box(6.4, 5.6, 0.3, 7.4, base + 7.4, f - 0.14)
    pap = merge(box(2.5, 3.4, 0.14, 5.9, base + 8.0, f - 0.36), box(2.3, 1.2, 0.14, 8.9, base + 5.6, f - 0.36), box(1.9, 1.2, 0.14, 1.0, base + 5.4, f - 0.5))
    hot = merge(box(2.3, 3.0, 0.14, 8.9, base + 8.2, f - 0.36), box(2.5, 0.5, 0.18, 5.9, base + 7.2, f - 0.4), box(9.2, 0.5, 0.2, -7.6, base + 0.75, f - 0.4))
    navy = merge(box(2.5, 1.2, 0.16, 5.9, base + 5.6, f - 0.36), box(1.5, 0.9, 0.18, 8.9, base + 8.5, f - 0.42), box(1.7, 1.3, 0.18, 5.9, base + 8.6, f - 0.42))
    lamp = box(1.0, 0.45, 0.6, 1.0, base + 8.25, f - 1.4, r=0.1)
    return [("host_trim", wall), ("steel", steel, "shutter"), ("iron", iron, "iron"), ("host_pale", door, "door"), ("wood", frame, "board"),
            ("paper", pap, "paper"), ("hazard", hot, "bright"), ("police", navy, "navy"), ("lamp", lamp, "lamp")]


# ══ the pieces the first kit left as plain parts ════════════════════════════════════
@remake("sign_fascia", (22, 2.2, 0.4), keep=True)
def sign_fascia():
    # a shop's name board: a moulded surround, a cap, two brackets with a lamp over it (the board is the part)
    w, h = 22, 2.2
    edge = merge(box(w + 1.0, 0.42, 0.9, 0, h / 2 + 0.16, 0.05), box(w + 0.8, 0.34, 0.7, 0, -h / 2 - 0.12, 0.05), box(0.5, h, 0.7, -w / 2 - 0.12, 0, 0.05), box(0.5, h, 0.7, w / 2 + 0.12, 0, 0.05))
    lamps = merge(*[merge(box(0.2, 0.2, 1.2, x, h / 2 + 0.6, -0.6), box(1.7, 0.3, 0.44, x, h / 2 + 0.5, -1.2)) for x in (-w * 0.28, w * 0.28)])
    return [("steel", edge), ("iron", lamps, "lamps")]


@remake("roof_saw", (34, 1, 21))
def roof_saw():
    # a ribbed metal pitch, a ridge cap and a gutter
    ribs = merge(*[box(0.5, 0.5, 21, -15.4 + 30.8 * k / 7, 0.6, 0) for k in range(8)])
    return [("self", merge(box(34, 0.7, 21), ribs)), ("steel", merge(box(35, 0.9, 1.0, 0, 0.6, -10.4), box(35, 1.0, 1.0, 0, -0.1, 10.5)), "caps")]


@remake("post_arcade", (0.85, 11.5, 0.85))
def post_arcade():
    return [("self", merge(box(0.85, 11.5, 0.85, r=0.18), box(1.5, 1.3, 1.5, 0, -5.1, 0, r=0.24), box(1.2, 0.4, 1.2, 0, -4.2, 0), box(1.5, 0.7, 1.5, 0, 5.3, 0, r=0.2), box(1.1, 0.36, 1.1, 0, 4.5, 0)))]


@remake("planter_long", (2.8, 1.1, 9))
def planter_long():
    return [("self", merge(box(2.6, 1.0, 8.8, 0, -0.1, 0, r=0.22), box(3.1, 0.34, 9.3, 0, 0.4, 0), *[box(3.0, 0.5, 0.8, 0, -0.4, z) for z in (-3.4, 0, 3.4)])), ("soil", box(2.2, 0.2, 8.4, 0, 0.52, 0), "soil")]


@remake("hedge_box", (12, 2.4, 12))
def hedge_box():
    # a clipped hedge: a square mass with a lighter top course, its corners knocked off
    top = merge(*[at(rot(box(5.6, 0.9, 5.6, r=0.3), "y", 7 * ((i * 3 + k) % 4)), -2.9 + 5.8 * i, 1.0, -2.9 + 5.8 * k) for i in range(2) for k in range(2)])
    return [("self", merge(box(11.8, 2.0, 11.8, 0, -0.2, 0, r=0.45), top))]


@remake("lantern_ball", (2.6, 4, 2.6))
def lantern_ball():
    # a paper lantern in flats, its caps, a tassel
    body = lathe_at([(-1.5, 0.75), (-0.9, 1.25), (0.0, 1.45), (0.9, 1.25), (1.5, 0.75)], 8)
    return [("self", body), ("wood", merge(box(1.3, 0.4, 1.3, 0, 1.65, 0), box(1.2, 0.36, 1.2, 0, -1.65, 0), box(0.22, 0.9, 0.22, 0, 2.2, 0), box(0.4, 1.1, 0.4, 0, -2.3, 0)), "caps")]


@remake("turnstile", (1.2, 3.2, 5))
def turnstile():
    return [("self", merge(box(1.2, 2.9, 4.6, 0, -0.1, 0, r=0.24), box(1.4, 0.4, 5.0, 0, 1.4, 0, r=0.12), box(1.4, 0.4, 5.0, 0, -1.45, 0))), ("steel", merge(*[rot(at(box(0.3, 2.0, 0.3), 0, 0.9, -1.0), "x", 0) for _ in (0,)], box(2.2, 0.26, 0.26, 1.2, 0.7, 0.0), box(0.9, 0.5, 0.9, 0.7, 0.7, 0, r=0.12)), "arm")]


# ══ the market ══════════════════════════════════════════════════════════════════════
@remake("stall_counter", (10, 3.4, 5))
def stall_counter():
    # a trader's bench: a thick top, a panelled front, legs, a shelf of sacks behind
    top = merge(box(10.8, 0.6, 5.6, 0, 1.4, 0), box(10.4, 0.5, 0.5, 0, 1.0, -2.7))
    front = merge(*[box(2.9, 2.0, 0.4, x, -0.1, -2.3) for x in (-3.25, 0, 3.25)], *[box(0.7, 3.2, 0.7, sx * 4.9, -0.2, sz * 2.3) for sx in (-1, 1) for sz in (-1, 1)], box(9.6, 0.4, 4.4, 0, -1.2, 0))
    sacks = merge(*[at(rot(box(1.9, 1.7, 1.9, r=0.5), "y", 23 * k), x, -0.2, 1.2) for k, x in enumerate((-3.4, -1.2, 1.4, 3.6))])
    return [("self", merge(top, front)), ("rope", sacks, "sacks")]


@remake("stall_tray", (2.7, 0.9, 3))
def stall_tray():
    # a slatted tray heaped with whatever it sells (the part's colour)
    tray = merge(box(2.9, 0.3, 3.2, 0, -0.35, 0), *[box(0.24, 0.8, 3.2, s * 1.36, -0.05, 0) for s in (-1, 1)], *[box(2.9, 0.8, 0.24, 0, -0.05, s * 1.5) for s in (-1, 1)])
    heap = merge(*[at(rot(box(0.86, 0.8, 0.86, r=0.24), "y", 31 * (i + 3 * k)), -0.84 + 0.84 * i, 0.12 + (0.34 if (i, k) == (1, 1) else 0), -0.95 + 0.95 * k) for i in range(3) for k in range(3)])
    return [("self", heap), ("wood", tray, "tray")]


@remake("stall_canopy", (12, 0.4, 6), covers=True)
def stall_canopy():
    # a pitched cloth roof over a frame of poles, striped, its edges scalloped
    n = 6
    a, b = [], []
    for i in range(n):
        x0, cw = -6.3 + 12.6 * i / n, 12.6 / n
        for s in (-1, 1):
            q = [[x0, 1.7, 0], [x0 + cw, 1.7, 0], [x0 + cw, 0.0, s * 3.3], [x0, 0.0, s * 3.3], [x0, 1.95, 0], [x0 + cw, 1.95, 0], [x0 + cw, 0.25, s * 3.3], [x0, 0.25, s * 3.3]]
            f = [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [2, 6, 7, 3], [1, 5, 6, 2], [3, 7, 4, 0]]
            if s < 0:
                f = [list(reversed(g)) for g in f]
            (a if i % 2 == 0 else b).append((q, f))
            (a if i % 2 == 0 else b).append(slab_xy([(x0, 0.25), (x0, -0.6), (x0 + cw / 2, -1.05), (x0 + cw, -0.6), (x0 + cw, 0.25)], 0.16, s * 3.3))
    poles = merge(*[box(0.42, 8.6, 0.42, sx * 5.7, -4.2, sz * 2.7) for sx in (-1, 1) for sz in (-1, 1)], box(12.6, 0.3, 0.3, 0, 1.6, 0))
    return [("self", merge(*a)), ("white", merge(*b), "stripes"), ("wood", poles, "poles")]


# ══ the yard, the site, the station, the old lamps ══════════════════════════════════
@remake("crane_mast", (3, 90, 3), smooth=14)
def crane_mast():
    h, c = 90, 1.35
    v = [box(0.6, h, 0.6, sx * c, 0, sz * c) for sx in (-1, 1) for sz in (-1, 1)]
    n = 14
    for i in range(n):
        y0, y1 = -h / 2 + h * i / n, -h / 2 + h * (i + 1) / n
        d = 1 if i % 2 == 0 else -1
        v += [span((-c * d, y0, z), (c * d, y1, z), 0.32) for z in (-c, c)] + [span((x, y0, c * d), (x, y1, -c * d), 0.32) for x in (-c, c)]
    return [("self", merge(*v)), ("concrete", box(5.4, 3.0, 5.4, 0, -h / 2 + 1.4, 0, r=0.4), "foot")]


@remake("crane_jib", (70, 3, 3), smooth=14)
def crane_jib():
    L = 70
    v = [box(L, 0.55, 0.55, 0, -1.3, z) for z in (-1.3, 1.3)] + [box(L * 0.94, 0.55, 0.55, 0, 1.3, 0)]
    n = 12
    for i in range(n):
        x0, x1 = -L / 2 + L * i / n, -L / 2 + L * (i + 1) / n
        for s in (-1, 1):
            v.append(span((x0, -1.3, s * 1.3), ((x0 + x1) / 2, 1.3, 0), 0.3))
            v.append(span(((x0 + x1) / 2, 1.3, 0), (x1, -1.3, s * 1.3), 0.3))
    v += [box(0.5, 9.0, 0.5, -26, 5.2, 0), span((-26, 9.4, 0), (10, 1.4, 0), 0.24), span((-26, 9.4, 0), (-34, 1.4, 0), 0.24)]
    cab = merge(box(3.4, 3.8, 3.0, -26.4, -3.35, 2.4, r=0.24))
    hook = merge(box(2.6, 1.0, 3.0, 14, -2.0, 0, r=0.2), box(0.2, 21, 0.2, 14, -13, 0), box(1.6, 1.8, 1.2, 14, -24.2, 0, r=0.24), box(0.5, 1.6, 0.5, 14.3, -25.8, 0), box(1.3, 0.5, 0.5, 13.8, -26.5, 0))
    return [("self", merge(*v)), ("concrete", merge(*[box(2.4, 4.2, 3.2, -33.6 + 2.7 * k, -3.4, 0, r=0.24) for k in range(2)]), "weights"),
            ("white", cab, "cab"), ("glass", box(3.6, 1.6, 2.4, -26.3, -3.1, 2.3), "glass"), ("iron", hook, "hook")]


@remake("subway_entrance", (16, 8, 10), smooth=14)
def subway_entrance():
    v = [box(0.8, 7.8, 0.8, sx * 7.5, -0.1, sz * 4.5, r=0.16) for sx in (-1, 1) for sz in (-1, 1)]
    v += [box(17.6, 0.9, 11.4, 0, 3.7, 0, r=0.25), box(1.2, 3.2, 9.8, -7.5, -2.4, 0, r=0.24), box(1.2, 3.2, 9.8, 7.5, -2.4, 0, r=0.24), box(16, 3.2, 1.2, 0, -2.4, 4.5, r=0.24)]
    glass = merge(box(14.2, 4.0, 0.3, 0, 1.2, 4.5), *[box(0.3, 4.0, 8.2, s * 7.5, 1.2, 0) for s in (-1, 1)])
    bars = [box(0.3, 4.2, 0.6, x, 1.2, 4.5) for x in (-3.6, 0, 3.6)] + [box(0.6, 4.2, 0.3, s * 7.5, 1.2, 0) for s in (-1, 1)]
    steps = merge(*[box(12.6, 0.5, 1.3, 0, -3.7 + 0.42 * (5 - k), -4.0 + 1.3 * k) for k in range(6)])
    rails = merge(*[box(0.3, 0.3, 8.6, x, -0.5, 0) for x in (-6.5, 0, 6.5)], *[box(0.3, 1.6, 0.3, x, -1.2, z) for x in (-6.5, 0, 6.5) for z in (-3.6, 3.6)])
    return [("self", merge(*v, *bars)), ("glass", glass, "glass"), ("black", box(12.8, 5.4, 1.0, 0, -0.8, 3.6), "pit"), ("concrete", steps, "steps"), ("chrome", rails, "rails"),
            ("green", merge(box(17.8, 0.7, 0.4, 0, 3.7, -5.7), box(2.2, 2.2, 0.5, -6.6, 5.4, -5.2, r=0.2)), "band")]


@remake("fountain", (2, 22, 22), smooth=14)
def fountain():
    n = 12
    rim = lathe_at([(-1.0, 11.3), (0.6, 11.3), (0.6, 11.9), (1.35, 11.9), (1.35, 10.2), (-0.5, 10.0), (-0.5, 0.0)], n)
    blocks = merge(*[rot(at(box(1.8, 2.7, 1.0, r=0.2), 0, 0.1, -11.4), "y", 360 / n * (k + 0.5)) for k in range(n)])
    col = merge(lathe_at([(-0.6, 2.6), (0.6, 2.2), (0.8, 1.3), (2.8, 1.0), (3.1, 4.4), (3.9, 4.8), (3.9, 4.0), (3.5, 3.6), (3.5, 0.9), (5.6, 0.7), (5.9, 2.4), (6.6, 2.7), (6.6, 2.0), (6.2, 0.6), (8.2, 0.4)], 8), at(rot(box(1.3, 1.3, 1.3, r=0.2), "y", 45), 0, 8.8, 0))
    return [("self", xup(merge(rim, blocks, col)))]


@remake("lamp_post", (17, 0.9, 0.9), smooth=14)
def lamp_post():
    return [("self", xup(merge(box(1.9, 1.4, 1.9, 0, -7.8, 0, r=0.24), box(1.3, 1.2, 1.3, 0, -6.5, 0, r=0.22), box(0.7, 14.0, 0.7, 0, 0.6, 0, r=0.16), box(1.1, 0.5, 1.1, 0, 2.6, 0), box(1.1, 0.6, 1.1, 0, 7.8, 0, r=0.2))))]


@remake("scaffold_pole", (1, 50, 1), smooth=14)
def scaffold_pole():
    v = [box(0.6, 50, 0.6), box(1.8, 0.4, 1.8, 0, -24.8, 0)] + [box(1.0, 0.8, 1.0, 0, y, 0) for y in (-15, -5, 5, 15, 24)]
    return [("self", merge(*v))]
