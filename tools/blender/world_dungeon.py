"""
THE DUNGEONS' ROLES (server/HunterLive/DungeonBuilder.luau) for the world kit (world.py): the arch
over each way through, the doors, rock and crystal and ice, fire, timber, webs and wax, the crypt's
stone, the ruin's columns, the shrine, the forge, the throne hall. Studs, in the part's own frame,
-Z into the room; a role on a cylinder part is modelled Y-up and turned with xup() (the part's X
is up), or round Y and laid with xaxis() (a wheel, a gear, a cell in the wall). See world_geo.py.
"""

import math

import kit
from world_geo import (arch_points, arch_slab, at, blob, box, crystal, cyl, entry, lathe_at, loft, merge, noise, prism, remap,
                       ring, rock, role, rot, row, scaled, slab_xy, span, tube, variants, xaxis, xup)

# ── the arches (the DoorFrame lintel: 26 by 3 by 10, 17.5 over the floor; the jambs, covered,
# stand at x +-11.5; the way through is 20 wide and 16 high) ─────────────────────────────────
FLOOR = -17.5


def ashlar_jamb(x, D, lo=FLOOR, hi=-3.0):
    blocks = []
    y = lo + 1.2
    i = 0
    while y < hi - 0.2:
        h = min(2.2, hi - y)
        w = 3.6 if i % 2 == 0 else 3.0
        blocks.append(box(w, h - 0.12, D, x + (0.3 if x > 0 else -0.3) * (i % 2), y + h / 2, 0, r=0.18))
        y += h
        i += 1
    blocks.append(box(4.2, 1.2, D + 0.6, x, lo + 0.6, 0, r=0.12))
    blocks.append(box(4.0, 0.8, D + 0.5, x, hi + 0.4, 0, r=0.1))
    return merge(*blocks)


@role("arch_stone", (26, 3, 10), covers=True, smooth=30)
def arch_stone():
    D = 10
    jambs = merge(ashlar_jamb(-11.6, D), ashlar_jamb(11.6, D))
    slab = arch_slab(26, 20, -2.2, 2.6, 1.5, D, 14)
    vous = []
    pts = arch_points(20, 2.6, 9, -2.2)
    R = (100 + 2.6 * 2.6) / (2 * 2.6)
    cy = -2.2 + 2.6 - R
    for i in range(9):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        def out(x, y, d):
            dx, dy = x, y - cy
            ln = math.hypot(dx, dy)
            return (x + dx / ln * d, y + dy / ln * d)
        o0, o1 = out(x0, y0, 1.7 if i != 4 else 2.4), out(x1, y1, 1.7 if i != 4 else 2.4)
        poly = [(x0, y0), (x1, y1), o1, o0]
        vous.append(slab_xy(poly[::-1], D + (0.5 if i == 4 else 0.3), 0))
    return [("self", merge(jambs, slab, *vous))]


@role("arch_rock", (26, 3, 10), covers=True, smooth=26)
def arch_rock():
    D = 10.5
    parts = []
    for s in (-1, 1):
        parts.append(at(rock(4.6, 9.0, D, seed=3.1 + s, amp=0.14, chunks=2, flat_back=None), s * 12.0, -13.2, 0))
        parts.append(at(rock(4.0, 8.0, D * 0.95, seed=5.7 + s, amp=0.16, chunks=2, flat_back=None), s * 11.8, -5.6, 0))
    top = blob(29, 5.0, D + 0.4, 0.5, 0.45, 22, 10, 0.12, 1.4, 2.2)
    parts.append(at(top, 0, 0.2, 0))
    for k in range(5):
        x = -8 + 4 * k
        parts.append(at(lathe_at([(0, 1.1 - 0.15 * (k % 2)), (-1.4 - 0.6 * (k % 3), 0.0)], 6), x, -2.0, (k % 2 - 0.5) * 3))
    return [("self", merge(*parts))]


@role("arch_timber", (26, 3, 10), covers=True, smooth=30)
def arch_timber():
    parts, iron = [], []
    for z in (-3.8, 3.8):
        for s in (-1, 1):
            parts.append(box(2.4, 17.4, 2.4, s * 11.5, FLOOR + 8.7, z, r=0.25))
            parts.append(span((s * 11.2, -4.6, z), (s * 7.8, -1.4, z), 1.1, 1.3, r=0.12))
            iron.append(box(2.6, 0.35, 2.6, s * 11.5, -4.0, z))
            iron.append(box(2.6, 0.35, 2.6, s * 11.5, FLOOR + 2.0, z))
        parts.append(box(29, 2.6, 2.8, 0, -0.1, z, r=0.25))
        iron.append(box(0.4, 2.8, 3.0, -8.5, -0.1, z))
        iron.append(box(0.4, 2.8, 3.0, 8.5, -0.1, z))
    parts.append(box(26, 1.0, 5.2, 0, 1.0, 0))
    for x in (-9, -3, 3, 9):
        iron.append(cyl(0.25, 9.0, x, -0.1, 0, axis="z", seg=6))
    return [("self", merge(*parts)), ("iron", merge(*iron), "iron")]


@role("arch_ice", (26, 3, 10), covers=True, smooth=22)
def arch_ice():
    parts = []
    for s in (-1, 1):
        for k, (dx, h, lean) in enumerate(((0.0, 19.0, 0.04), (1.2, 14.0, -0.06), (-0.9, 11.0, 0.1))):
            c = crystal(1.6 - 0.3 * k, h, 6, 0.18, seed=k + s, lean=lean * s)
            parts.append(at(scaled(c, 1.0, 1.0, 2.6 - 0.4 * k), s * (11.8 + dx), FLOOR + h / 2, (k - 1) * 2.4))
    top = blob(28, 3.6, 10.2, 0.35, 0.3, 18, 8, 0.08, 1.2, 4.0)
    parts.append(at(top, 0, 0.2, 0))
    for k in range(9):
        x = -9 + 2.25 * k
        ln = 2.2 + 1.6 * abs(math.sin(k * 1.7))
        parts.append(at(lathe_at([(0, 0.55), (-ln, 0.0)], 6), x, -1.4, ((k % 3) - 1) * 2.6))
    return [("self", merge(*parts))]


@role("arch_organic", (26, 3, 10), covers=True, smooth=55)
def arch_organic():
    parts = []
    for s in (-1, 1):
        for k in range(5):
            y = FLOOR + 1.8 + k * 3.4
            parts.append(at(blob(4.4 - 0.3 * (k % 2), 3.8, 10.4, 0.8, 0.8, 14, 8, 0.1, 1.5, k + s), s * (11.6 + 0.3 * (k % 2)), y, 0))
    pts = [(math.sin(a) * 11.6, -1.0 + math.cos(a) * 2.4, 0) for a in [-math.pi / 2 + math.pi * i / 12 for i in range(13)]]
    for z in (-3.2, 0, 3.2):
        parts.append(tube([(p[0], p[1], z) for p in pts], lambda t: 1.6 + 0.3 * math.sin(t * math.pi * 3), 8, True))
    return [("self", merge(*parts))]


@role("arch_shrine", (26, 3, 10), covers=True, smooth=40)
def arch_shrine():
    parts, black = [], []
    for z in (-3.8, 3.8):
        for s in (-1, 1):
            parts.append(cyl(1.15, 18.4, s * 11.6, FLOOR + 9.2, z, seg=14, r2=1.0))
            black.append(cyl(1.3, 1.4, s * 11.6, FLOOR + 0.7, z, seg=14))
        prof = [(-15, -0.2), (15, -0.2), (15.6, 1.6), (13.5, 0.8), (-13.5, 0.8), (-15.6, 1.6)]
        k = slab_xy(prof, 2.2, z)
        parts.append(at(k, 0, 0.4, 0))
        black.append(at(slab_xy([(-15.6, 1.6), (-13.5, 0.8), (13.5, 0.8), (15.6, 1.6), (15.6, 1.95), (-15.6, 1.95)], 2.4, z), 0, 0.4, 0))
        parts.append(box(27, 1.1, 1.4, 0, -3.6, z))
        parts.append(box(1.2, 2.6, 1.2, 0, -1.9, z))
    return [("self", merge(*parts)), ("black", merge(*black), "caps")]


@role("arch_steel", (26, 3, 2), covers=True, smooth=30)
def arch_steel():
    parts, hz = [], []
    for s in (-1, 1):
        parts.append(merge(box(3.0, 19, 0.4, s * 11.5, FLOOR + 8.0, -0.8), box(3.0, 19, 0.4, s * 11.5, FLOOR + 8.0, 0.8), box(0.5, 19, 1.4, s * 11.5, FLOOR + 8.0, 0)))
        parts.append(box(3.6, 0.6, 2.4, s * 11.5, FLOOR + 0.3, 0))
    parts.append(box(26.6, 3.0, 2.0, 0, 0, 0, r=0.1))
    for k in range(8):
        x = -11 + 3.1 * k
        hz.append(slab_xy([(x - 0.7, -1.2), (x + 0.3, -1.2), (x + 1.2, 1.2), (x + 0.2, 1.2)], 0.1, -1.05))
    rivets = merge(*[cyl(0.15, 0.12, x, y, -1.04, axis="z", seg=6) for x in range(-12, 13, 3) for y in (-1.2, 1.2)])
    return [("self", merge(*parts, rivets)), ("hazard", merge(*hz), "stripes")]


# ── doors ────────────────────────────────────────────────────────────────────────────
@role("door_slab", (22, 17, 3), smooth=30)
def door_slab():
    W, H = 22, 17
    border = merge(box(W, 1.6, 3, 0, H / 2 - 0.8, 0), box(W, 1.6, 3, 0, -H / 2 + 0.8, 0), box(1.6, H - 3.2, 3, W / 2 - 0.8, 0, 0), box(1.6, H - 3.2, 3, -W / 2 + 0.8, 0, 0))
    panel = box(W - 3.2, H - 3.2, 2.3)
    rings = merge(ring(5.0, 0.42, 0, 0.6, -1.05, axis="z", seg=28, sides=6), ring(5.0, 0.42, 0, 0.6, 1.05, axis="z", seg=28, sides=6),
                  ring(2.4, 0.3, 0, 0.6, -1.12, axis="z", seg=20, sides=5), ring(2.4, 0.3, 0, 0.6, 1.12, axis="z", seg=20, sides=5))
    bands = merge(box(0.9, H - 3.2, 2.7, 0, 0, 0), box(W - 3.2, 0.9, 2.7, 0, 0.6, 0))
    studs = merge(*[lathe_at([(s * 1.45, 0.34), (s * 1.75, 0.0)][:: s], 6, x, y, 0, axis="z") for x in (-10.2, 10.2) for y in (-6, -2, 2, 6) for s in (-1, 1)])
    return [("self", merge(border, panel, rings, bands, studs))]


@role("bar_post", (1, 17, 2.2), smooth=30)
def bar_post():
    # (deeper than the glowing door it stands in, so it shows on both faces)
    shaft = box(0.66, 16.0, 2.0, r=0.12)
    tip = at(scaled(rot(lathe_at([(0, 0.6), (1.4, 0.0)], 4), "y", 45), 1.0, 1.0, 2.6), 0, 8.0, 0)
    foot = at(scaled(rot(lathe_at([(0, 0.5), (-0.8, 0.0)], 4), "y", 45), 1.0, 1.0, 2.6), 0, -8.0, 0)
    collars = merge(*[box(0.95, 0.4, 2.2, 0, y, 0, r=0.06) for y in (-5.5, -1.5, 2.5, 6.0)])
    return [("self", merge(shaft, tip, foot, collars))]


@role("bar_rail", (22, 1, 2.4), smooth=30)
def bar_rail():
    bands = merge(box(22, 0.9, 0.45, 0, 0, -0.95, r=0.08), box(22, 0.9, 0.45, 0, 0, 0.95, r=0.08), box(22, 0.4, 1.5, 0, 0, 0))
    rivets = merge(*[cyl(0.17, 0.16, x, 0, s * 1.2, axis="z", seg=6) for x in [-10 + 2.5 * k for k in range(9)] for s in (-1, 1)])
    return [("self", merge(bands, rivets))]


# ── fire ─────────────────────────────────────────────────────────────────────────────
def flame_shape(h=2.6, r=0.8, seed=0.0, seg=10):
    prof = [(-h * 0.35, 0.0), (-h * 0.3, r * 0.7), (-h * 0.15, r), (h * 0.1, r * 0.82), (h * 0.35, r * 0.45), (h * 0.65, 0.0)]
    v, f = lathe_at(prof, seg)
    out = []
    for (x, y, z) in v:
        t = (y + h * 0.35) / h
        tw = 0.25 * t * math.sin(seed + t * 5)
        out.append([x * (1 + 0.15 * math.sin(math.atan2(z, x) * 3 + seed)) + tw, y, z + 0.2 * t * math.cos(seed + t * 4)])
    return out, f


@role("flame", (1.9, 1.9, 1.9), smooth=60)
def flame():
    main = flame_shape(2.6, 0.78, 0.4)
    side = merge(at(flame_shape(1.5, 0.42, 2.0, 8), 0.45, -0.25, 0.2), at(flame_shape(1.3, 0.38, 4.0, 8), -0.4, -0.3, -0.25))
    return [("self", merge(main, side))]


@role("ember", (1.8, 1.8, 1.8), smooth=24)
def ember():
    return [("self", rock(1.8, 1.2, 1.8, seed=4.2, amp=0.2, chunks=2, flat_back=None, nu=10, nv=7))]


@role("brazier", (6, 0.9, 0.9), covers=True, smooth=34)
def brazier():
    # (standing up: the post is a cylinder on its side, its X up; the ground is 3 below its middle)
    legs = merge(*[tube([(1.3 * math.cos(a), -3.0, 1.3 * math.sin(a)), (0.9 * math.cos(a), -1.2, 0.9 * math.sin(a)), (0.45 * math.cos(a), 2.6, 0.45 * math.sin(a))], 0.14, 6) for a in (0.5, 2.6, 4.7)])
    col = merge(lathe_at([(-3.0, 0.55), (-2.8, 0.45), (-2.4, 0.3), (2.4, 0.26), (2.6, 0.4)], 10))
    feet = merge(*[box(0.5, 0.25, 0.5, 1.35 * math.cos(a), -2.9, 1.35 * math.sin(a)) for a in (0.5, 2.6, 4.7)])
    bowl = lathe_at([(2.5, 0.4), (2.7, 1.0), (3.3, 1.55), (3.9, 1.75), (4.05, 1.8), (4.1, 1.5), (3.7, 1.35)], 16)
    rim = ring(1.75, 0.1, 0, 4.0, 0, seg=16, sides=4)
    coals = at(blob(2.6, 0.7, 2.6, 0.7, 0.7, 12, 6, 0.25, 2.2, 1.1), 0, 3.85, 0)
    return [("self", xup(merge(legs, col, feet, bowl, rim))), ("ember", xup(coals), "coals")]


@role("torch_sconce", (0.7, 2.6, 0.7), smooth=40)
def torch_sconce():
    handle = lathe_at([(-1.3, 0.2), (0.7, 0.3), (0.9, 0.34)], 8)
    head = at(blob(0.8, 0.9, 0.8, 0.8, 0.8, 10, 7, 0.15, 3.0, 2.2), 0, 1.15, 0)
    bracket = merge(ring(0.38, 0.07, 0, -0.1, 0, seg=10, sides=4), span((0, -0.1, 0.38), (0, -0.4, 1.0), 0.12), box(0.5, 0.9, 0.12, 0, -0.45, 1.05))
    return [("self", handle), ("black", head, "head"), ("iron", bracket, "bracket")]


@role("candle", (0.8, 1.04, 0.8), covers=True, smooth=50)
def candle():
    flames = merge(flame_shape(0.95, 0.22, 0.3, 8), at(flame_shape(0.7, 0.16, 1.3, 7), 0.5, -0.45, 0.15), at(flame_shape(0.65, 0.15, 2.6, 7), -0.42, -0.6, -0.2))
    wax = merge(lathe_at([(-1.9, 0.26), (-0.4, 0.24), (-0.32, 0.12)], 10), lathe_at([(-1.9, 0.2), (-0.85, 0.19), (-0.78, 0.1)], 9, 0.5, 0, 0.15),
                lathe_at([(-1.9, 0.19), (-1.0, 0.18), (-0.93, 0.09)], 9, -0.42, 0, -0.2), at(blob(1.6, 0.25, 1.4, 0.8, 0.8, 10, 6, 0.2, 2.0, 1.0), 0, -1.85, 0))
    return [("self", flames), ("wax", wax, "wax")]


# ── chains, ropes, cloth, poles ─────────────────────────────────────────────────────────
# (long, heavy links: they read from across a hall, and a hall hangs twenty of these)
def chain(L, link=1.2):
    n = max(2, int(L / link))
    parts = []
    for i in range(n):
        y = -L / 2 + (i + 0.5) * L / n
        t = ring(0.46, 0.11, 0, 0, 0, axis="z", seg=6, sides=3)
        t = scaled(t, 0.52, 1.36, 1.0)
        parts.append(at(rot(t, "y", 90 * (i % 2)), 0, y, 0))
    return merge(*parts)


for L in (8, 12, 18):
    entry(f"chain_{L}", (0.6, L, 0.6), (lambda l=L: [("self", chain(l))]), smooth=50)
variants("chain", "y", [(8, "chain_8"), (12, "chain_12"), (18, "chain_18")], 1.0)


@role("rope_strand", (0.4, 18, 0.4), smooth=60)
def rope_strand():
    parts = []
    for k in range(2):
        pts = [(0.09 * math.cos(k * math.pi + y * 1.4), y, 0.09 * math.sin(k * math.pi + y * 1.4)) for y in [-9 + 18 * i / 40 for i in range(41)]]
        parts.append(tube(pts, 0.11, 5))
    return [("self", merge(*parts))]


@role("banner_cloth", (5, 12, 0.3), smooth=50)
def banner_cloth():
    def outline(u):
        return ((u - 0.5) * 5, -6 + 2.2 * (1 - abs(2 * u - 1)), 5.7)
    v, f = kit.slab(outline, 16, 12, lambda x, y, vv: 0.06)
    v = [[x, y, z + 0.16 * math.sin(x * 2.6) * (0.4 + 0.6 * (5.7 - y) / 11.7)] for (x, y, z) in v]
    rod = merge(cyl(0.14, 5.8, 0, 5.85, 0, axis="x", seg=8), lathe_at([(0, 0.24), (0.3, 0.0)], 8, 3.0, 5.85, 0), lathe_at([(0, 0.24), (0.3, 0.0)], 8, -3.0, 5.85, 0))
    return [("self", (v, f)), ("iron", rod, "rod")]


@role("banner_pole", (30, 1.2, 1.2), smooth=40)
def banner_pole():
    pole = lathe_at([(-15, 0.75), (-14.4, 0.7), (-14.2, 0.45), (13.2, 0.38), (13.4, 0.5), (13.6, 0.38)], 10)
    bar = cyl(0.18, 8.0, 0, 13.0, 0, axis="x", seg=8)
    tip = lathe_at([(13.6, 0.3), (14.0, 0.5), (15.0, 0.0)], 6)
    return [("self", xup(merge(pole, bar))), ("gold", xup(tip), "finial")]


@role("crate", (3.6, 3.6, 3.6), smooth=30)
def crate():
    s = 3.6
    core = box(s - 0.3, s - 0.3, s - 0.3)
    edges = []
    for a in (-1, 1):
        for b in (-1, 1):
            edges.append(box(s, 0.42, 0.42, 0, a * (s / 2 - 0.21), b * (s / 2 - 0.21)))
            edges.append(box(0.42, s, 0.42, a * (s / 2 - 0.21), 0, b * (s / 2 - 0.21)))
            edges.append(box(0.42, 0.42, s, a * (s / 2 - 0.21), b * (s / 2 - 0.21), 0))
    braces = [span((-s / 2 + 0.3, -s / 2 + 0.3, z), (s / 2 - 0.3, s / 2 - 0.3, z), 0.38, 0.2) for z in (-s / 2 + 0.12, s / 2 - 0.12)]
    planks = [box(s - 0.6, 0.05, 0.1, 0, y, z) for y in (-0.6, 0.0, 0.6) for z in (-s / 2 + 0.12, s / 2 - 0.12)]
    iron = merge(*[box(0.5, 0.5, 0.5, a * (s / 2 - 0.2), b * (s / 2 - 0.2), c * (s / 2 - 0.2)) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)])
    return [("self", merge(core, *edges, *braces, *planks)), ("iron", iron, "corners")]


@role("barrel", (4.6, 3.4, 3.4), smooth=40)
def barrel():
    body = lathe_at([(-2.3, 1.42), (-1.2, 1.65), (0, 1.72), (1.2, 1.65), (2.3, 1.42)], 18)
    lids = merge(cyl(1.3, 0.1, 0, 2.25, 0, seg=16), cyl(1.3, 0.1, 0, -2.25, 0, seg=16))
    hoops = merge(*[ring(r, 0.07, 0, y, 0, seg=20, sides=4) for (y, r) in ((-1.9, 1.5), (-0.9, 1.68), (0.9, 1.68), (1.9, 1.5))])
    return [("self", xup(merge(body, lids))), ("iron", xup(hoops), "hoops")]


@role("plinth", (7.4, 1.6, 7.4), smooth=30)
def plinth():
    return [("self", merge(box(7.4, 0.6, 7.4, 0, -0.5, 0, r=0.06), box(7.0, 0.55, 7.0, 0, 0.07, 0, r=0.22, k=2), box(6.5, 0.4, 6.5, 0, 0.6, 0, r=0.08)))]


@role("capital_block", (6.2, 1.6, 5.6), smooth=30)
def capital_block():
    return [("self", merge(box(6.2, 0.6, 5.6, 0, 0.5, 0, r=0.06), box(5.7, 0.5, 5.1, 0, -0.05, 0, r=0.2, k=2), box(5.1, 0.5, 4.5, 0, -0.55, 0, r=0.08)))]


@role("dais_step", (24, 2, 9), smooth=30)
def dais_step():
    step = box(24, 2, 9, r=0.3, k=2)
    band = merge(box(22, 0.3, 0.1, 0, 0.35, -4.52), box(22, 0.3, 0.1, 0, -0.45, -4.52))
    lozenges = merge(*[at(rot(box(0.5, 0.5, 0.1), "z", 45), x, -0.05, -4.52) for x in [-10 + 2 * k for k in range(11)]])
    return [("self", merge(step, band, lozenges))]


# ── rock, crystal, ice ─────────────────────────────────────────────────────────────────
for k in range(3):
    entry(f"rock_mass_{k + 1}", (12, 14, 6), (lambda s=k: [("self", rock(12, 14, 6, seed=1.7 + s * 2.9, amp=0.24, chunks=3, nu=11, nv=7))]), smooth=18)
variants("rock_mass", "hash", ["rock_mass_1", "rock_mass_2", "rock_mass_3"])


def spire(seed):
    parts = [at(blob(8.4, 14, 6, 0.5, 0.5, 14, 9, 0.15, 1.5, seed), 0, -12, 0.3)]
    parts.append(at(blob(6.6, 14, 5, 0.5, 0.45, 12, 9, 0.17, 1.7, seed + 1), 0.4, 0.5, 0))
    parts.append(at(crystal(2.4, 14, 5, 0.6, seed, 0.05), 0.2, 12.0, 0))
    parts.append(at(blob(3.4, 5, 3.0, 0.5, 0.5, 10, 7, 0.2, 2.0, seed + 2), -2.6, -6, -1.2))
    return merge(*parts)


for k in range(2):
    entry(f"rock_spire_{k + 1}", (8.4, 38, 6), (lambda s=k: [("self", spire(3.3 + s * 4.1))]), smooth=24)
variants("rock_spire", "hash", ["rock_spire_1", "rock_spire_2"])


@role("stalactite", (5, 13, 5), smooth=40)
def stalactite():
    v, f = lathe_at([(6.5, 2.5), (5.6, 2.1), (3.0, 1.5), (0.5, 1.0), (-3.0, 0.55), (-5.5, 0.2), (-6.5, 0.0)], 12)
    v = [[x * (1 + 0.14 * noise(x, y * 0.4, z, 1.2, 2.0)), y, z * (1 + 0.14 * noise(x, y * 0.4, z, 1.2, 5.0))] for (x, y, z) in v]
    small = lathe_at([(6.3, 0.9), (3.0, 0.5), (0.4, 0.0)], 8, 1.4, 0, 0.8)
    return [("self", merge((v, f), small))]


@role("crystal_shard", (1.6, 5, 1.6), smooth=20)
def crystal_shard():
    return [("self", merge(crystal(0.8, 5.0, 6, 0.3, 0.7), at(crystal(0.32, 1.9, 5, 0.35, 2.0, 0.22), 0.55, -1.7, 0.2)))]


@role("ice_mass", (11.7, 14.4, 5.3), smooth=20)
def ice_mass():
    return [("self", merge(rock(11.7, 14.4, 5.3, seed=6.1, amp=0.1, chunks=2, nu=12, nv=8), at(crystal(1.6, 7.0, 5, 0.3, 1.0, 0.1), -3.0, 3.5, -1.8)))]


@role("ice_pillar", (5.1, 24, 5.1), smooth=20)
def ice_pillar():
    rings = []
    for i in range(9):
        y = -12 + 24 * i / 8
        k = 1.0 + 0.12 * math.sin(i * 1.3) + (0.15 if i in (0, 8) else 0)
        rings.append([[2.4 * k * math.cos(a + i * 0.25), y, 2.4 * k * math.sin(a + i * 0.25)] for a in [2 * math.pi * j / 6 for j in range(6)]])
    return [("self", loft(rings, True, True))]


@role("icicle", (2, 15, 2), smooth=40)
def icicle():
    v, f = lathe_at([(7.5, 1.0), (6.0, 0.9), (2.0, 0.6), (-2.0, 0.38), (-6.0, 0.12), (-7.5, 0.0)], 8)
    v = [[x * (1 + 0.12 * math.sin(y * 2.2)), y, z * (1 + 0.12 * math.sin(y * 2.2))] for (x, y, z) in v]
    extra = merge(lathe_at([(7.4, 0.45), (2.5, 0.0)], 6, 0.65, 0, 0.3), lathe_at([(7.4, 0.35), (4.0, 0.0)], 6, -0.6, 0, -0.35))
    return [("self", merge((v, f), extra))]


@role("ice_fall", (7.4, 36, 3.3), smooth=30)
def ice_fall():
    def outline(u):
        x = (u - 0.5) * 7.4
        return (x, -18 + 1.2 * abs(math.sin(u * 9)), 18)
    v, f = kit.slab(outline, 18, 24, lambda x, y, vv: 0.9 + 0.5 * abs(math.sin(x * 1.7)))
    v = [[x, y, z + 0.5 * math.sin(x * 2.1 + y * 0.15)] for (x, y, z) in v]
    return [("self", (v, f))]


@role("ice_monolith", (5, 20, 3.4), smooth=20)
def ice_monolith():
    poly = [(-2.5, -10), (2.5, -10), (2.3, 5.5), (0.6, 10), (-1.4, 7.0), (-2.4, 5.0)]
    v, f = prism(poly, -1.7, 1.7)
    v = [[x * (0.85 if z > 0 else 1.0), y, z * (1.0 - 0.15 * (y + 10) / 20)] for (x, y, z) in v]
    return [("self", (v, f))]


@role("snow_cap", (13.4, 1.6, 7.2), smooth=55)
def snow_cap():
    return [("self", blob(14.2, 1.8, 7.8, 0.45, 0.5, 18, 8, 0.1, 1.6, 3.3))]


@role("basalt_column", (12.5, 4.6, 4.6), smooth=20)
def basalt_column():
    # (standing up: its own X is up; 12.5 tall, 4.6 across)
    body = lathe_at([(-6.25, 2.35), (5.2, 2.3)], 6)
    v, f = lathe_at([(5.2, 2.3), (5.9, 1.4), (6.25, 0.0)], 6)
    v = [[x, y + 0.35 * x / 2.3, z] for (x, y, z) in v]
    cracks = merge(*[ring(2.25, 0.08, 0, y, 0, seg=6, sides=3) for y in (-2.5, 1.8)])
    return [("self", xup(merge(body, (v, f), cracks)))]


@role("horn_rock", (7, 36, 6), smooth=30)
def horn_rock():
    pts = [(2.5 * math.sin(t * 1.2) - 1.0, -18 + 36 * t, -1.5 * t * t) for t in [i / 16 for i in range(17)]]
    v, f = tube(pts, lambda t: 3.3 * (1 - t) + 0.15, 10)
    v = [[x + 0.3 * noise(x, y * 0.3, z, 1.0, 1.0), y, z] for (x, y, z) in v]
    rings_ = merge(*[at(ring(3.3 * (1 - t) + 0.2, 0.18, 0, 0, 0, seg=10, sides=4), pts[int(t * 16)][0], pts[int(t * 16)][1], pts[int(t * 16)][2]) for t in (0.2, 0.4, 0.6)])
    return [("self", merge((v, f), rings_))]


@role("mushroom_stem", (4.1, 0.9, 0.9), smooth=50)
def mushroom_stem():
    stem = lathe_at([(-2.05, 0.7), (-1.6, 0.6), (-0.8, 0.42), (1.2, 0.36), (1.3, 0.65), (1.42, 0.62), (1.5, 0.34), (2.05, 0.3)], 12)
    return [("self", xup(stem))]


@role("mushroom_cap", (3, 3, 3), smooth=50)
def mushroom_cap():
    cap = lathe_at([(-0.45, 0.0), (-0.42, 1.0), (-0.35, 1.6), (-0.15, 1.75), (0.3, 1.5), (0.75, 1.0), (1.0, 0.45), (1.08, 0.0)], 18)
    spots = merge(*[at(blob(0.42, 0.14, 0.42, 0.8, 0.8, 8, 5), 1.1 * math.cos(a), 0.78 + 0.1 * math.sin(a * 2), 1.1 * math.sin(a)) for a in (0.3, 1.6, 2.9, 4.2, 5.4)] + [at(blob(0.4, 0.14, 0.4, 0.8, 0.8, 8, 5), 0.1, 1.08, -0.2)])
    return [("self", cap), ("pale", spots, "spots")]


# ── timber: the mine, the fort ────────────────────────────────────────────────────────
@role("timber_post", (2.6, 40, 2.6), smooth=30)
def timber_post():
    post = box(2.6, 40, 2.6, r=0.3)
    notches = merge(*[box(2.7, 0.12, 2.7, 0, y, 0) for y in (-11, 3, 15)])
    straps = merge(*[box(2.78, 0.45, 2.78, 0, y, 0) for y in (-18.5, -8, 8, 18.5)])
    return [("self", merge(post, notches)), ("iron", straps, "straps")]


@role("timber_beam", (9, 2, 2), smooth=30)
def timber_beam():
    beam = box(9, 2, 2, r=0.25)
    straps = merge(*[box(0.4, 2.16, 2.16, x, 0, 0) for x in (-3.4, 3.4)])
    bolts = merge(*[cyl(0.15, 2.3, x, 0, 0, axis="z", seg=6) for x in (-3.4, 3.4)])
    return [("self", beam), ("iron", merge(straps, bolts), "straps")]


@role("plank_deck", (12, 1, 8.5), smooth=30)
def plank_deck():
    planks = [box(12, 0.5, 0.98, 0.0, 0.25, -3.75 + 1.07 * k, r=0.06) for k in range(8)]
    joists = [box(0.8, 0.55, 8.5, x, -0.25, 0) for x in (-5.4, 0, 5.4)]
    return [("self", merge(*planks, *joists))]


@role("mine_cart", (5, 3.4, 8), smooth=30)
def mine_cart():
    tub = loft([[[x * 0.84, -1.6, z * 0.85] for (x, z) in ((-2.5, -4), (2.5, -4), (2.5, 4), (-2.5, 4))],
                [[x, 1.5, z] for (x, z) in ((-2.5, -4), (2.5, -4), (2.5, 4), (-2.5, 4))]], True, True)
    rim = merge(box(5.2, 0.35, 0.4, 0, 1.55, -4.0), box(5.2, 0.35, 0.4, 0, 1.55, 4.0), box(0.4, 0.35, 8.2, -2.55, 1.55, 0), box(0.4, 0.35, 8.2, 2.55, 1.55, 0))
    ribs = merge(*[span((s * 2.1, -1.5, z), (s * 2.55, 1.4, z), 0.3, 0.3) for s in (-1, 1) for z in (-2.5, 0, 2.5)])
    wheels = merge(*[at(xaxis(lathe_at([(-0.25, 0.72), (0.25, 0.72)], 12)), s * 2.0, -2.25, z) for s in (-1, 1) for z in (-2.6, 2.6)])
    axles = merge(*[cyl(0.14, 4.4, 0, -2.25, z, axis="x", seg=6) for z in (-2.6, 2.6)])
    return [("self", tub), ("iron", merge(rim, ribs, wheels, axles), "iron")]


@role("ore_heap", (4, 1.6, 7), smooth=22)
def ore_heap():
    mound = at(blob(4.0, 1.4, 7.0, 0.7, 0.8, 14, 8, 0.25, 2.0, 1.2), 0, -0.2, 0)
    shards = merge(*[at(crystal(0.35, 1.4, 5, 0.35, k, 0.15 * math.sin(k)), 1.2 * math.cos(k * 2.1), 0.5, 2.6 * math.sin(k * 1.3)) for k in range(5)])
    return [("self", merge(mound, shards))]


@role("lantern_cage", (2.4, 3.4, 2.4), covers=True, smooth=40)
def lantern_cage():
    glass = lathe_at([(-1.5, 0.5), (-0.8, 0.95), (0.6, 0.95), (1.4, 0.5)], 12)
    cage = merge(*[span((1.05 * math.cos(a), -1.6, 1.05 * math.sin(a)), (1.05 * math.cos(a), 1.5, 1.05 * math.sin(a)), 0.14) for a in (0.8, 2.4, 3.9, 5.5)])
    cage = merge(cage, lathe_at([(1.4, 1.3), (1.65, 1.3), (2.4, 0.4), (2.5, 0.0)], 12), lathe_at([(-1.8, 0.0), (-1.75, 1.2), (-1.5, 1.2), (-1.45, 0.0)], 12),
                 ring(0.4, 0.08, 0, 2.75, 0, axis="z", seg=10, sides=4))
    return [("self", glass), ("iron", cage, "cage")]


@role("palisade_log", (40, 4.6, 4.6), smooth=45)
def palisade_log():
    v, f = lathe_at([(-20, 2.35), (-19, 2.3), (17.5, 2.25), (18.6, 1.6), (20, 0.2)], 14)
    v = [[x * (1 + 0.07 * math.sin(math.atan2(z, x) * 7 + y * 0.2)), y, z * (1 + 0.07 * math.sin(math.atan2(z, x) * 7 + y * 0.2))] for (x, y, z) in v]
    lash = merge(ring(2.4, 0.18, 0, 6.0, 0, seg=14, sides=4), ring(2.4, 0.18, 0, 6.6, 0, seg=14, sides=4))
    return [("self", xup((v, f))), ("rope", xup(lash), "lashing")]


@role("log_wall", (13, 24, 2.4), smooth=45)
def log_wall():
    logs = [lathe_at([(-12, 1.2), (11, 1.2), (12, 0.6)], 10, x, 0, 0) for x in (-5.2, -2.6, 0, 2.6, 5.2)]
    bars = [cyl(0.9, 14.4, 0, y, -1.3, axis="x", seg=10) for y in (-6, 6)]
    lash = [ring(1.0, 0.14, x, y, -1.3, axis="x", seg=8, sides=4) for x in (-5.2, 5.2) for y in (-6, 6)]
    return [("self", merge(*logs, *bars)), ("rope", merge(*lash), "lashing")]


@role("weapon_rack", (10, 6, 1.2), smooth=30)
def weapon_rack():
    wood = merge(box(0.7, 6, 0.8, -4.4, 0, 0.1), box(0.7, 6, 0.8, 4.4, 0, 0.1), box(10, 0.5, 0.9, 0, 1.8, 0), box(10, 0.5, 0.9, 0, -1.6, 0))
    pegs = merge(*[cyl(0.12, 0.7, x, 1.8, -0.7, axis="z", seg=6) for x in (-3, -1, 1, 3)])
    spears = merge(*[span((x, -2.9, -0.5), (x + 0.4, 5.2, -0.5), 0.14) for x in (-2.2, 2.6)])
    tips = merge(*[at(lathe_at([(0, 0.22), (0.8, 0.0)], 4), x + 0.45, 5.4, -0.5) for x in (-2.2, 2.6)])
    return [("self", merge(wood, spears)), ("iron", merge(pegs, tips), "iron")]


@role("shield_round", (0.5, 3.6, 3.6), smooth=40)
def shield_round():
    disc = lathe_at([(-0.2, 1.75), (0.2, 1.75)], 20)
    planks = merge(*[box(0.06, 0.4, 3.2, 0, 0.22, z) for z in (-1.0, 0.0, 1.0)])
    planks = ([[p[2], p[1], p[0]] for p in planks[0]], planks[1])
    rim = ring(1.75, 0.13, 0, 0, 0, seg=24, sides=5)
    boss = merge(lathe_at([(0.18, 0.55), (0.35, 0.5), (0.55, 0.2), (0.6, 0.0)], 12), lathe_at([(-0.18, 0.55), (-0.35, 0.5), (-0.55, 0.2), (-0.6, 0.0)], 12))
    return [("self", xaxis(disc)), ("iron", xaxis(merge(rim, boss)), "rim")]


@role("fire_basket", (1.6, 5.4, 5.4), smooth=30)
def fire_basket():
    bars = merge(*[span((2.0 * math.cos(a), -0.8, 2.0 * math.sin(a)), (2.6 * math.cos(a), 0.9, 2.6 * math.sin(a)), 0.16) for a in [2 * math.pi * k / 10 for k in range(10)]])
    rings_ = merge(ring(2.6, 0.12, 0, 0.85, 0, seg=20, sides=4), ring(2.0, 0.12, 0, -0.75, 0, seg=18, sides=4))
    floor_ = cyl(2.0, 0.15, 0, -0.75, 0, seg=14)
    coals = at(blob(3.6, 1.0, 3.6, 0.7, 0.7, 12, 6, 0.25, 2.0, 3.3), 0, 0.0, 0)
    return [("self", xup(merge(bars, rings_, floor_))), ("ember", xup(coals), "coals")]


@role("tusk", (2.2, 16, 2.2), smooth=45)
def tusk():
    pts = [(0, -8 + 16 * t, -2.2 * t * t + 0.6 * t) for t in [i / 14 for i in range(15)]]
    return [("self", tube(pts, lambda t: 1.1 * (1 - t) ** 0.8 + 0.04, 10))]


@role("war_drum", (4.4, 6.4, 6.4), smooth=40)
def war_drum():
    body = lathe_at([(-2.2, 3.0), (0, 3.2), (2.2, 3.0)], 18)
    rims = merge(ring(3.05, 0.22, 0, 2.05, 0, seg=20, sides=5), ring(3.05, 0.22, 0, -2.05, 0, seg=20, sides=5))
    lace = merge(*[span((3.15 * math.cos(a), -1.9, 3.15 * math.sin(a)), (3.15 * math.cos(a + 0.35), 1.9, 3.15 * math.sin(a + 0.35)), 0.09) for a in [2 * math.pi * k / 14 for k in range(14)]])
    return [("self", xup(body)), ("wood", xup(rims), "rims"), ("rope", xup(lace), "lacing")]


@role("hide_seat", (11, 7, 5), smooth=50)
def hide_seat():
    seat = blob(11, 7, 5, 0.4, 0.4, 18, 10, 0.08, 1.4, 2.0)
    fringe = merge(*[at(lathe_at([(0, 0.35), (-0.9, 0.0)], 5), x, -3.0, -2.5) for x in [-4.8 + 1.2 * k for k in range(9)]])
    return [("self", merge(seat, fringe))]


# ── the spider nest ────────────────────────────────────────────────────────────────────
@role("egg_sac", (3, 3, 3), smooth=50)
def egg_sac():
    v, f = kit.superq(1.0, 1.0, 18, 12)
    v = [[x * 2.7 * (1 + 0.06 * noise(x, y, z, 6.0)), y * 3.4 * (1 + 0.06 * noise(x, y, z, 6.0, 2)), z * 2.7] for (x, y, z) in v]
    veins = merge(*[tube([(1.36 * math.cos(a) * math.cos(t), 1.72 * math.sin(t), 1.36 * math.sin(a) * math.cos(t)) for t in [-1.2 + 2.4 * i / 8 for i in range(9)]], 0.05, 4) for a in (0.4, 2.1, 3.9, 5.2)])
    return [("self", merge((v, f), veins))]


def web_plane(w, h, cx=0.0, cy=0.0, radials=12, rings_=8, thick=0.12):
    parts = []
    rad = []
    for i in range(radials):
        a = 2 * math.pi * i / radials
        ca, sa = math.cos(a), math.sin(a)
        # the edge of the rectangle along this direction
        tx = (w / 2 - abs(cx) * 0) / max(abs(ca), 1e-6)
        ty = (h / 2) / max(abs(sa), 1e-6)
        t = min(tx, ty) * 0.98
        rad.append((ca, sa, t))
        parts.append(span((cx, cy, 0), (cx + ca * t, cy + sa * t, 0), thick, thick))
    for k in range(1, rings_ + 1):
        f = k / (rings_ + 0.5)
        for i in range(radials):
            ca, sa, t = rad[i]
            cb, sb, tb = rad[(i + 1) % radials]
            parts.append(span((cx + ca * t * f, cy + sa * t * f, 0), (cx + cb * tb * f, cy + sb * tb * f, 0), thick * 0.8, thick * 0.8))
    return merge(*parts)


@role("web_sheet", (12.4, 40, 0.3), smooth=60)
def web_sheet():
    return [("solid", web_plane(12.4, 40, 0, 6.0, 12, 9, 0.13))]


@role("web_canopy", (75, 0.3, 29), smooth=60)
def web_canopy():
    v, f = web_plane(75, 29, 0, 0, 16, 8, 0.25)
    # (laid flat, sagging in the middle)
    v = [[x, -2.4 * max(0.0, 1 - (x / 37.5) ** 2 - (y / 14.5) ** 2) + z, y] for (x, y, z) in v]
    return [("solid", (v, [list(reversed(q)) for q in f]))]


@role("cocoon", (6.5, 3, 3), smooth=50)
def cocoon():
    body = lathe_at([(-3.25, 0.0), (-2.9, 0.9), (-1.6, 1.45), (0.6, 1.5), (2.2, 1.15), (3.0, 0.6), (3.25, 0.0)], 14)
    wraps = tube([(1.5 * math.cos(t * 9), -2.8 + 5.6 * t, 1.5 * math.sin(t * 9)) for t in [i / 40 for i in range(41)]], 0.12, 4)
    return [("self", xup(merge(body, wraps)))]


# ── the hive ───────────────────────────────────────────────────────────────────────────
@role("hive_cell", (1.4, 10, 10), smooth=25)
def hive_cell():
    outer = [(5.0 * math.cos(a), 5.0 * math.sin(a)) for a in [math.pi / 6 + math.pi / 3 * k for k in range(6)]]
    inner = [(4.0 * math.cos(a), 4.0 * math.sin(a)) for a in [math.pi / 6 + math.pi / 3 * k for k in range(6)]]
    rim = []
    for k in range(6):
        a0, a1 = outer[k], outer[(k + 1) % 6]
        b0, b1 = inner[k], inner[(k + 1) % 6]
        rim.append(prism([a0, a1, b1, b0][::-1], -0.75, 0.75))
    cap = prism(inner, -0.5, 0.45)
    # (in the X-Y plane, thin along Z: lay it on the part, whose X is the cell's axis)
    turn = lambda vf: ([[p[2], p[1], p[0]] for p in vf[0]], [list(reversed(q)) for q in vf[1]])
    return [("self", turn(cap)), ("wax_rim", turn(merge(*rim)), "rim")]


def organic_limb(pts, r0, r1, seed):
    v, f = tube(pts, lambda t: r0 + (r1 - r0) * t, 10)
    return [[x * (1 + 0.1 * noise(x, y * 0.3, z, 1.5, seed)), y, z * (1 + 0.1 * noise(x, y * 0.3, z, 1.5, seed + 3))] for (x, y, z) in v], f


@role("resin_rib", (4.4, 32, 5), smooth=45)
def resin_rib():
    pts = [(1.2 * math.sin(t * 2.4), -16 + 32 * t, -1.0 * math.sin(t * math.pi)) for t in [i / 14 for i in range(15)]]
    knobs = merge(*[at(blob(3.0, 2.0, 3.4, 0.8, 0.8, 10, 6, 0.15, 2.0, k), pts[3 + k * 4][0], pts[3 + k * 4][1], pts[3 + k * 4][2]) for k in range(3)])
    return [("self", merge(organic_limb(pts, 2.1, 1.3, 1.0), knobs))]


@role("resin_beam", (73.5, 4, 4.4), smooth=45)
def resin_beam():
    pts = [(-36.75 + 73.5 * t, -0.6 * math.sin(t * math.pi), 0.3 * math.sin(t * 5)) for t in [i / 24 for i in range(25)]]
    v, f = tube(pts, lambda t: 1.9 + 0.25 * math.sin(t * 17), 10)
    return [("self", (v, f))]


@role("wax_swell", (19.4, 19.4, 19.4), smooth=50)
def wax_swell():
    v, f = kit.superq(1.0, 1.0, 24, 16)
    out = []
    for (x, y, z) in v:
        d = 1 + 0.06 * noise(x, y, z, 5.0) + 0.05 * abs(math.sin(x * 9) * math.sin(z * 9))
        out.append([x * 19.4 * d, y * 19.4 * d, z * 19.4 * d])
    return [("self", (out, f))]


@role("larva_pod", (7.5, 4, 4), smooth=45)
def larva_pod():
    prof = [(-3.75, 0.0)] + [(-3.6 + 7.2 * i / 20, 1.55 + 0.4 * abs(math.sin(i * math.pi / 4)) - 0.35 * ((i - 10) / 10) ** 2) for i in range(21)] + [(3.75, 0.0)]
    return [("self", xaxis(lathe_at(prof, 14)))]


@role("resin_stalk", (1.4, 18, 1.4), smooth=50)
def resin_stalk():
    prof = [(9, 0.7), (6, 0.55), (3, 0.62), (0, 0.42), (-3, 0.5), (-6, 0.36), (-8.4, 0.3), (-9, 0.0)]
    return [("self", lathe_at(prof, 10))]


@role("resin_drop", (5, 5, 5), smooth=50)
def resin_drop():
    return [("self", lathe_at([(-2.5, 0.0), (-2.3, 1.3), (-1.4, 2.3), (0.2, 2.4), (1.4, 1.6), (2.4, 0.6), (3.0, 0.0)], 16))]


@role("royal_cell", (20, 20, 20), smooth=20)
def royal_cell():
    dome = kit.superq(1.0, 1.0, 12, 8)
    dome = scaled(dome, 20, 20, 20)
    ribs = merge(*[tube([(10.1 * math.cos(a) * math.cos(t), 10.1 * math.sin(t), 10.1 * math.sin(a) * math.cos(t)) for t in [-1.4 + 2.8 * i / 12 for i in range(13)]], 0.35, 5) for a in [math.pi / 3 * k for k in range(6)]])
    bands = merge(*[ring(10.1 * math.cos(t), 0.3, 0, 10.1 * math.sin(t), 0, seg=24, sides=4) for t in (-0.6, 0.0, 0.6)])
    return [("self", dome), ("wax_rim", merge(ribs, bands), "ribs")]


# ── the crypt ──────────────────────────────────────────────────────────────────────────
@role("pier_stone", (4.5, 40, 6), smooth=30)
def pier_stone():
    base = merge(box(5.4, 1.6, 6.9, 0, -19.2, 0, r=0.1), box(5.0, 0.8, 6.5, 0, -18.0, 0, r=0.25))
    shaft = box(4.0, 34, 5.5, 0, -1.0, 0)
    rolls = merge(*[cyl(0.32, 34, sx * 2.0, -1.0, sz * 2.75, seg=8) for sx in (-1, 1) for sz in (-1, 1)])
    panels = merge(*[box(2.6, 26, 0.2, 0, -1.0, s * 2.8) for s in (-1, 1)])
    cap = merge(box(5.0, 0.9, 6.5, 0, 16.4, 0, r=0.25), box(5.4, 1.4, 6.9, 0, 17.6, 0, r=0.1), box(4.6, 1.0, 6.2, 0, 19.0, 0))
    return [("self", merge(base, shaft, rolls, panels, cap))]


@role("vault_rib", (138, 3, 3.4), smooth=40)
def vault_rib():
    L = 138
    roll = cyl(0.85, L, 0, -0.75, 0, axis="x", seg=10)
    upper = box(L, 1.8, 2.6, 0, 0.6, 0)
    fillets = merge(box(L, 0.4, 3.4, 0, -0.1, 0))
    boss = merge(lathe_at([(-2.4, 0.0), (-2.2, 1.3), (-1.4, 1.9), (-0.6, 1.5), (0, 0.8)], 12))
    petals = merge(*[at(rot(box(0.6, 0.3, 1.9), "y", 45 * k), 0, -1.95, 0) for k in range(4)])
    return [("self", merge(roll, upper, fillets, boss, petals))]


@role("coffin", (11, 3.2, 5), smooth=30)
def coffin():
    base = box(11.4, 0.6, 5.4, 0, -1.3, 0, r=0.08)
    chest = box(10.8, 2.6, 4.8, 0, 0.3, 0, r=0.1)
    frames = []
    for s in (-1, 1):
        for x in (-3.6, 0, 3.6):
            frames.append(merge(box(3.0, 0.2, 0.12, x, 1.1, s * 2.43), box(3.0, 0.2, 0.12, x, -0.6, s * 2.43), box(0.2, 1.5, 0.12, x - 1.4, 0.25, s * 2.43), box(0.2, 1.5, 0.12, x + 1.4, 0.25, s * 2.43)))
    feet = merge(*[box(0.8, 0.7, 0.8, sx * 5.1, -1.25, sz * 2.3) for sx in (-1, 1) for sz in (-1, 1)])
    return [("self", merge(base, chest, *frames, feet))]


@role("coffin_lid", (11.6, 0.9, 5.6), smooth=30)
def coffin_lid():
    lid = merge(box(11.6, 0.5, 5.6, 0, -0.2, 0, r=0.12), box(10.8, 0.35, 4.8, 0, 0.22, 0, r=0.12))
    sword = merge(box(7.0, 0.14, 0.4, -0.4, 0.44, 0), box(0.3, 0.14, 2.2, 3.2, 0.44, 0), box(1.4, 0.14, 0.3, 4.1, 0.44, 0), lathe_at([(0.37, 0.3), (0.51, 0.0)], 6, 4.9, 0, 0))
    return [("self", merge(lid, sword))]


@role("niche", (8, 13, 0.5), smooth=30)
def niche():
    pts = arch_points(8, 4.0, 10, 2.5)
    back = slab_xy([(-4, -6.5), (4, -6.5)] + pts[::-1], 0.5, 0)
    surround = []
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        surround.append(span((x0 * 1.1, y0 + 0.35, -0.5), (x1 * 1.1, y1 + 0.35, -0.5), 0.8, 0.7))
    surround += [box(0.8, 9.2, 0.7, s * 4.4, -2.1, -0.5) for s in (-1, 1)]
    surround.append(box(9.2, 0.6, 1.4, 0, -6.4, -0.8))
    return [("self", back), ("stone", merge(*surround), "surround")]


@role("skull", (2.6, 2.6, 2.6), smooth=40)
def skull():
    v, f = kit.skull()
    v = kit.fit_unit(v)
    return [("self", scaled((v, f), 2.4, 2.6, 2.4))]


def bone(length, r, seed):
    v, f = kit.bone_limb()
    v = kit.fit_unit(v)
    return scaled((v, f), r * 2, length, r * 2)


@role("bone_pile", (2.3, 2.3, 2.3), smooth=40)
def bone_pile():
    parts = []
    for k, (rx, ry, rz, x, y, z) in enumerate(((80, 10, 0, 0, -0.6, 0), (85, 70, 0, 0.2, -0.5, 0.2), (75, 130, 10, -0.2, -0.3, -0.1), (60, 200, 0, 0.1, -0.1, 0.3))):
        b = bone(2.6 - 0.3 * k, 0.22, k)
        parts.append(at(rot(rot(b, "x", rx), "y", ry), x, y, z))
    v, f = kit.skull()
    v = kit.fit_unit(v)
    parts.append(at(rot(scaled((v, f), 0.95, 1.0, 0.95), "x", -25), 0.35, 0.3, -0.25))
    return [("self", merge(*parts))]


@role("candle_ring", (0.8, 9, 9), smooth=40)
def candle_ring():
    hoop = ring(4.3, 0.24, 0, 0, 0, seg=28, sides=5)
    inner = ring(3.0, 0.12, 0, 0.05, 0, seg=24, sides=4)
    spokes = merge(*[span((3.0 * math.cos(a), 0, 3.0 * math.sin(a)), (4.3 * math.cos(a), 0, 4.3 * math.sin(a)), 0.16) for a in [math.pi / 4 * k for k in range(8)]])
    cups = merge(*[cyl(0.24, 0.25, 3.0 * math.cos(a), 0.15, 3.0 * math.sin(a), seg=8) for a in [math.pi / 4 * k + math.pi / 8 for k in range(8)]])
    wax = merge(*[cyl(0.15, 0.55, 3.0 * math.cos(a), 0.55, 3.0 * math.sin(a), seg=6) for a in [math.pi / 4 * k + math.pi / 8 for k in range(8)]])
    return [("self", xup(merge(hoop, inner, spokes, cups))), ("wax", xup(wax), "candles")]


@role("flame_ring", (1.2, 8, 8), smooth=50)
def flame_ring():
    flames = merge(*[at(flame_shape(1.2, 0.26, k * 1.3, 7), 3.6 * math.cos(a), 0.0, 3.6 * math.sin(a)) for k, a in enumerate([math.pi / 4 * j + math.pi / 8 for j in range(8)])])
    return [("self", xup(flames))]


@role("sarcophagus", (22, 5, 9), covers=True, smooth=30)
def sarcophagus():
    base = merge(box(22, 1.0, 9, 0, -2.0, 0, r=0.1), box(20.6, 4.0, 7.6, 0, 0.5, 0, r=0.15))
    panels = merge(*[box(5.4, 2.6, 0.14, x, 0.5, s * 3.82) for x in (-6.6, 0, 6.6) for s in (-1, 1)])
    lid = merge(box(19, 1.2, 7.2, 0, 3.1, 0, r=0.3), box(17.6, 0.6, 5.8, 0, 3.9, 0, r=0.2))
    figure = merge(at(blob(2.2, 1.4, 2.0, 0.8, 0.8, 12, 8), -6.6, 4.8, 0), box(9.4, 1.0, 3.4, 0.4, 4.6, 0, r=0.45, k=2),
                   at(blob(4.0, 0.9, 3.0, 0.7, 0.7, 10, 6), 6.6, 4.5, 0), box(0.3, 0.3, 2.8, -2.4, 5.2, 0, r=0.1))
    return [("self", merge(base, panels)), ("pale", merge(lid, figure), "lid")]


@role("statue_guardian", (5, 17, 4.4), covers=True, smooth=40)
def statue_guardian():
    rings = []
    for (y, hw, hd) in ((-8.5, 2.5, 2.2), (-4.0, 2.2, 1.9), (1.0, 1.9, 1.6), (4.5, 2.4, 1.6), (6.4, 2.3, 1.5), (7.4, 1.0, 0.9)):
        rings.append([[hw * math.cos(a) * (1 + 0.05 * math.sin(a * 6 + y)), y, hd * math.sin(a)] for a in [2 * math.pi * k / 14 for k in range(14)]])
    robe = loft(rings, True, True)
    head = at(blob(2.6, 3.2, 2.6, 0.75, 0.8, 14, 10), 0, 9.6, 0)
    hood = at(blob(3.2, 3.4, 3.1, 0.7, 0.7, 14, 10, flat_back=None), 0, 9.8, 0.25)
    arms = merge(tube([(-2.2, 5.4, 0), (-1.9, 2.2, -1.0), (-0.4, 1.0, -1.9)], 0.62, 8), tube([(2.2, 5.4, 0), (1.9, 2.2, -1.0), (0.4, 1.0, -1.9)], 0.62, 8))
    sword = merge(box(0.7, 9.0, 0.24, 0, -4.2, -2.3), box(3.2, 0.5, 0.5, 0, 0.5, -2.2), box(0.45, 1.6, 0.45, 0, 1.6, -2.1), at(blob(0.8, 0.8, 0.8, 0.9, 0.9), 0, 2.6, -2.1))
    return [("self", merge(robe, head, hood, arms, sword))]


@role("rose_window", (0.6, 15, 15), smooth=40)
def rose_window():
    glass = cyl(7.2, 0.3, seg=32)
    tracery = merge(ring(7.3, 0.4, seg=40, sides=5), ring(1.5, 0.3, seg=16, sides=5),
                    *[ring(1.55, 0.22, 4.4 * math.cos(a), 0, 4.4 * math.sin(a), seg=14, sides=4) for a in [math.pi / 4 * k for k in range(8)]],
                    *[span((1.5 * math.cos(a), 0, 1.5 * math.sin(a)), (7.0 * math.cos(a), 0, 7.0 * math.sin(a)), 0.3, 0.55) for a in [math.pi / 4 * k + math.pi / 8 for k in range(8)]])
    return [("self", xaxis(glass)), ("stone", xaxis(tracery), "tracery")]


# ── the drowned ruin ───────────────────────────────────────────────────────────────────
def fluted(r, y0, y1, flutes=16, depth=0.16, taper=0.88, seg_y=2):
    rings = []
    n = flutes * 2
    for j in range(seg_y + 1):
        t = j / seg_y
        y = y0 + (y1 - y0) * t
        rr = r * (1 - (1 - taper) * t)
        rings.append([[(rr - (depth if i % 2 else 0)) * math.cos(2 * math.pi * i / n), y, (rr - (depth if i % 2 else 0)) * math.sin(2 * math.pi * i / n)] for i in range(n)])
    return rings


@role("column_round", (40, 5.4, 5.4), smooth=35)
def column_round():
    base = lathe_at([(-20, 2.75), (-19.3, 2.75), (-19.1, 2.55), (-18.6, 2.65), (-18.3, 2.45)], 20)
    shaft = loft(fluted(2.4, -18.3, 17.6, 16, 0.16, 0.86, 3), True, True)
    cap = merge(lathe_at([(17.6, 2.1), (18.3, 2.5), (18.9, 2.7)], 20), box(5.6, 1.1, 5.6, 0, 19.45, 0))
    return [("self", xup(merge(base, shaft, cap)))]


@role("column_broken", (16, 5.4, 5.4), smooth=35)
def column_broken():
    base = lathe_at([(-8, 2.75), (-7.3, 2.75), (-7.1, 2.55), (-6.6, 2.65), (-6.3, 2.45)], 20)
    rings = fluted(2.4, -6.3, 7.0, 16, 0.16, 0.95, 2)
    top = rings[-1]
    for i, p in enumerate(top):
        p[1] = 7.0 - 1.6 * (0.5 + 0.5 * math.sin(i * 0.9)) * (0.6 + 0.4 * math.cos(i * 0.37))
    shaft = loft(rings, True, True)
    chunk = at(rock(1.4, 0.9, 1.2, seed=2.0, amp=0.2, chunks=1, flat_back=None, nu=8, nv=6), 1.2, 7.4, 0.4)
    return [("self", xup(merge(base, shaft, chunk)))]


@role("column_drum", (7, 4.6, 4.6), smooth=35)
def column_drum():
    rings = fluted(2.3, -3.5, 3.5, 16, 0.15, 1.0, 2)
    for p in rings[0] + rings[-1]:
        p[1] += 0.25 * math.sin(p[0] * 3 + p[2] * 2)
    return [("self", xaxis(loft(rings, True, True)))]


@role("moss_hang", (1.2, 6, 1.2), smooth=55)
def moss_hang():
    parts = []
    for k in range(5):
        x = -0.45 + 0.22 * k
        z = 0.3 * math.sin(k * 2.1)
        L = 6 * (0.7 + 0.3 * math.sin(k * 1.7))
        pts = [(x + 0.12 * math.sin(t * 5 + k), 3 - L * t, z + 0.1 * math.cos(t * 4)) for t in [i / 8 for i in range(9)]]
        parts.append(tube(pts, lambda t: 0.16 * (1 - t) + 0.04, 5))
    parts.append(box(1.2, 0.3, 1.2, 0, 2.85, 0, r=0.1))
    return [("self", merge(*parts))]


@role("relief_panel", (9, 16, 0.5), smooth=30)
def relief_panel():
    border = merge(box(9, 0.8, 0.5, 0, 7.6, 0), box(9, 0.8, 0.5, 0, -7.6, 0), box(0.8, 14.4, 0.5, 4.1, 0, 0), box(0.8, 14.4, 0.5, -4.1, 0, 0))
    back = box(7.4, 14.4, 0.3, 0, 0, 0.1)
    figure = merge(slab_xy([(-1.6, -6.0), (1.6, -6.0), (1.1, 1.5), (2.4, 3.0), (2.0, 3.6), (0.6, 2.6), (-0.6, 2.6), (-2.0, 3.6), (-2.4, 3.0), (-1.1, 1.5)], 0.4, -0.15),
                   at(blob(1.6, 1.8, 0.4, 0.8, 0.8, 10, 6), 0, 4.4, -0.2), at(slab_xy([(-0.3, -1.0), (0.3, -1.0), (0.2, 1.2), (-0.2, 1.2)], 0.3, -0.2), 2.3, 4.5, 0))
    glyphs = merge(*[box(0.7, 0.7, 0.2, x, y, -0.15) for x in (-2.8, -1.4, 1.4, 2.8) for y in (-6.4, -5.2)])
    return [("self", merge(border, back, figure, glyphs))]


def tumbled(seed):
    parts = []
    for k, (w, h, d, x, y, z, ry) in enumerate(((9, 5.2, 9, 0, -4.4, 0, 0), (7.4, 4.6, 6.6, -0.6, 0.6, 0.4, 14 + seed * 7), (5.2, 4.0, 5.0, 0.8, 4.8, -0.2, -20 + seed * 5))):
        b = box(w, h, d, r=0.35, k=1)
        v, f = b
        v = [[p[0] + 0.25 * noise(p[0], p[1], p[2], 0.8, seed + k), p[1] + 0.2 * noise(p[1], p[2], p[0], 0.8, seed), p[2]] for p in v]
        parts.append(at(rot((v, f), "y", ry), x, y, z))
    return merge(*parts)


for k in range(2):
    entry(f"ruin_block_{k + 1}", (9, 14, 9), (lambda s=k: [("self", tumbled(1.3 + s * 2.2))]), smooth=28)
variants("ruin_block", "hash", ["ruin_block_1", "ruin_block_2"])


@role("glow_bloom", (3.4, 3.4, 3.4), smooth=50)
def glow_bloom():
    bulb = blob(1.8, 1.8, 1.8, 1.0, 1.0, 12, 8)
    petals = merge(*[at(rot(rot(blob(0.9, 0.18, 1.8, 0.8, 0.8, 8, 5), "x", -30), "y", 60 * k), 0.9 * math.cos(math.radians(60 * k)), 0.3, -0.9 * math.sin(math.radians(60 * k))) for k in range(6)])
    return [("self", merge(bulb, petals))]


@role("altar_block", (12, 4.4, 4), smooth=30)
def altar_block():
    base = box(12, 0.8, 4, 0, -1.8, 0, r=0.08)
    body = box(11, 2.8, 3.4, 0, -0.1, 0, r=0.1)
    top = box(12.4, 0.8, 4.3, 0, 1.6, 0, r=0.2)
    relief = merge(ring(1.0, 0.16, 0, -0.1, -1.75, axis="z", seg=16, sides=4), box(3.6, 0.2, 0.12, -3.4, -0.1, -1.74), box(3.6, 0.2, 0.12, 3.4, -0.1, -1.74))
    return [("self", merge(base, body, top, relief))]


@role("colossus_leg", (9, 26, 8), smooth=35)
def colossus_leg():
    foot = at(blob(8.4, 4.2, 10.5, 0.45, 0.5, 16, 8), 0, -10.8, -1.2)
    toes = merge(*[at(blob(1.6, 1.4, 2.2, 0.7, 0.7, 8, 6), x, -11.6, -6.0) for x in (-3.0, -1.5, 0.0, 1.5, 3.0)])
    leg = lathe_at([(-9.5, 3.4), (-6.0, 3.0), (0.0, 3.8), (6.0, 3.3), (11.0, 3.6), (13.0, 3.9)], 16)
    v, f = leg
    v = [[x, y + (0.7 * math.sin(x * 2) if y > 12.5 else 0), z] for (x, y, z) in v]
    strap = merge(ring(3.2, 0.3, 0, -7.5, 0, seg=16, sides=4), ring(3.1, 0.3, 0, -5.5, 0, seg=16, sides=4))
    return [("self", merge(foot, toes, (v, f), strap))]


# ── the throne hall ────────────────────────────────────────────────────────────────────
@role("pillar_marble", (7, 40, 7), smooth=30)
def pillar_marble():
    core = box(6.4, 40, 6.4, r=0.6, k=2)
    panels = merge(*[box(3.2, 32, 0.3, 0, 0, s * 3.2) for s in (-1, 1)] + [box(0.3, 32, 3.2, s * 3.2, 0, 0) for s in (-1, 1)])
    inlay = merge(*[box(0.25, 30, 0.12, x, 0, s * 3.42) for x in (-1.6, 1.6) for s in (-1, 1)] + [box(0.12, 30, 0.25, s * 3.42, 0, x) for x in (-1.6, 1.6) for s in (-1, 1)])
    bands = merge(*[box(7.0, 0.5, 7.0, 0, y, 0, r=0.1) for y in (-16.5, 16.5)])
    return [("self", merge(core, panels)), ("gold", merge(inlay, bands), "inlay")]


def lancet(w, h, x=0.0, y=0.0):
    """A pointed-arch outline (counter-clockwise), w wide and h high, centred at (x, y)."""
    spring = y + h / 2 - w * 0.8
    n = 7
    right, left = [], []
    for i in range(n + 1):
        t = i / n
        a = t * math.acos(0.5)
        px = x + w / 2 - w * (1 - math.cos(a))
        py = spring + w * math.sin(a) * 0.92
        right.append((px, py))
    left = [(2 * x - px, py) for (px, py) in reversed(right[:-1])]
    return [(x - w / 2, y - h / 2), (x + w / 2, y - h / 2)] + right + left


def window_lancet(lights, W, H):
    glass, tracery = [], []
    if lights == 1:
        g = lancet(W - 0.5, H - 0.5)
        glass.append(slab_xy(g, 0.28, 0))
        tracery.append(frame_outline(lancet(W + 0.3, H + 0.3), 0.45, 0.6))
        tracery += [box(W - 0.6, 0.12, 0.45, 0, y, 0) for y in (-H / 4, 0, H / 4)]
    else:
        lw = (W - 1.0) / lights
        for i in range(lights):
            x = -W / 2 + 0.5 + lw * (i + 0.5)
            g = lancet(lw - 0.45, H * 0.72, x, -H * 0.14)
            glass.append(slab_xy(g, 0.28, 0))
            tracery.append(frame_outline(lancet(lw - 0.1, H * 0.72 + 0.3, x, -H * 0.14), 0.32, 0.6))
        glass.append(at(cyl(W * 0.16, 0.28, axis="z", seg=20), 0, H * 0.33, 0))
        tracery.append(at(ring(W * 0.17, 0.25, axis="z", seg=24, sides=4), 0, H * 0.33, 0))
        tracery.append(frame_outline(lancet(W + 0.4, H + 0.4), 0.5, 0.6))
    return [("self", merge(*glass)), ("stone", merge(*tracery), "tracery")]


def frame_outline(poly, w, d):
    parts = []
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        parts.append(span((a[0], a[1], 0), (b[0], b[1], 0), w, d))
    return merge(*parts)


entry("window_lancet_1", (3, 20, 0.4), lambda: window_lancet(1, 3, 20), smooth=30)
entry("window_lancet_4", (16, 26, 0.4), lambda: window_lancet(4, 16, 26), smooth=30)
variants("window_lancet", "x", [(1, "window_lancet_1"), (4, "window_lancet_4")], 4.0)


@role("chandelier", (1, 11, 11), smooth=40)
def chandelier():
    outer = ring(5.2, 0.3, seg=32, sides=5)
    inner = ring(3.6, 0.2, 0, 0.2, 0, seg=28, sides=4)
    cups = merge(*[lathe_at([(0.0, 0.3), (0.35, 0.42), (0.45, 0.0)], 8, 3.6 * math.cos(a), 0.3, 3.6 * math.sin(a)) for a in [math.pi / 4 * k + math.pi / 8 for k in range(8)]])
    arms = merge(*[tube([(0.4 * math.cos(a), 1.8, 0.4 * math.sin(a)), (2.6 * math.cos(a), 1.4, 2.6 * math.sin(a)), (4.6 * math.cos(a), 0.6, 4.6 * math.sin(a)), (5.2 * math.cos(a), 0.0, 5.2 * math.sin(a))], 0.14, 5) for a in [math.pi / 4 * k for k in range(8)]])
    stem = merge(lathe_at([(-1.2, 0.0), (-0.9, 0.5), (0.0, 0.35), (1.5, 0.25), (2.0, 0.6), (2.5, 0.2), (3.2, 0.15)], 10))
    drops = merge(*[lathe_at([(0.0, 0.18), (-0.7, 0.0)], 6, 5.2 * math.cos(a), -0.25, 5.2 * math.sin(a)) for a in [math.pi / 6 * k for k in range(12)]])
    return [("self", xup(merge(outer, inner, cups, arms, stem, drops)))]


@role("throne", (9, 5, 5), smooth=35)
def throne():
    seat = box(8.0, 3.4, 4.6, 0, -0.8, 0.2, r=0.3)
    front = merge(*[box(1.2, 3.0, 0.2, x, -0.8, -2.15) for x in (-2.6, 0, 2.6)])
    arms = merge(*[merge(box(1.1, 3.2, 4.8, s * 4.0, 0.3, 0.1, r=0.3), at(xaxis(lathe_at([(-0.55, 0.0), (-0.5, 0.9), (0.5, 0.9), (0.55, 0.0)], 12)), s * 4.0, 1.9, -2.2)) for s in (-1, 1)])
    feet = merge(*[at(blob(1.4, 1.0, 1.4, 0.8, 0.8, 8, 6), sx * 3.6, -2.4, sz * 1.9) for sx in (-1, 1) for sz in (-1, 1)])
    cushion = box(6.6, 0.8, 4.0, 0, 1.25, 0.1, r=0.35, k=2)
    return [("self", merge(seat, front, arms, feet)), ("velvet", cushion, "cushion")]


@role("throne_back", (11, 24, 1.8), smooth=30)
def throne_back():
    outline = [(-5.5, -12), (5.5, -12), (5.5, 7), (4.6, 7.5), (3.8, 9.8), (0.0, 12.0), (-3.8, 9.8), (-4.6, 7.5), (-5.5, 7)]
    back = slab_xy(outline, 1.6, 0.1)
    trim = frame_outline([(x * 0.93, y * 0.97 + 0.2) for (x, y) in outline], 0.35, 1.9)
    spikes = merge(*[at(lathe_at([(0, 0.5), (3.0 - abs(k) * 0.6, 0.0)], 6), k * 1.9, 11.6 - abs(k) * 0.9, 0) for k in (-2, -1, 0, 1, 2)])
    gem = at(lathe_at([(0, 0.9), (0.4, 0.0)], 6), 0, 6.0, -0.95)
    return [("self", back), ("gold", merge(trim, spikes, rot(gem, "x", -90)), "trim")]


@role("throne_spire", (3, 30, 3), smooth=35)
def throne_spire():
    return [("self", lathe_at([(-15, 1.5), (-14.3, 1.5), (-14, 1.1), (-6, 1.0), (-5.6, 1.35), (-5.2, 1.0), (8, 0.9), (8.4, 1.3), (8.8, 0.9), (11.5, 0.8), (12.0, 1.4), (12.6, 0.4), (15, 0.0)], 12))]


# ── the forest shrine ───────────────────────────────────────────────────────────────────
@role("tree_giant", (40, 5.6, 5.6), smooth=40)
def tree_giant():
    v, f = lathe_at([(-20, 3.6), (-18.5, 3.0), (-16, 2.8), (18, 2.6), (20, 2.5)], 16)
    v = [[x * (1 + 0.1 * math.sin(math.atan2(z, x) * 7 + y * 0.12) + 0.05 * noise(x, y * 0.2, z, 1.0)), y, z * (1 + 0.1 * math.sin(math.atan2(z, x) * 7 + y * 0.12) + 0.05 * noise(x, y * 0.2, z, 1.0, 2.0))] for (x, y, z) in v]
    roots = merge(*[tube([(2.2 * math.cos(a), -15.0, 2.2 * math.sin(a)), (3.6 * math.cos(a), -18.2, 3.6 * math.sin(a)), (5.4 * math.cos(a), -19.8, 5.4 * math.sin(a))], lambda t: 1.2 * (1 - t) + 0.3, 6) for a in (0.2, 1.5, 2.8, 4.0, 5.3)])
    knots = merge(*[at(blob(1.4, 1.8, 0.8, 0.8, 0.8, 8, 6), 2.6 * math.cos(a), y, 2.6 * math.sin(a)) for (a, y) in ((0.9, -4.0), (3.3, 6.0), (5.0, 12.0))])
    return [("self", xup(merge((v, f), roots, knots)))]


@role("foliage_mass", (29, 8, 31), smooth=55)
def foliage_mass():
    parts = [blob(26, 6.6, 28, 0.8, 0.8, 18, 10, 0.12, 1.2, 1.0)]
    for k in range(8):
        a = k * 0.785 + 0.3
        parts.append(at(blob(10, 5.4, 10, 0.85, 0.85, 12, 8, 0.15, 1.8, k), 9.5 * math.cos(a), -0.8 + 0.6 * math.sin(k), 10.5 * math.sin(a)))
    return [("self", merge(*parts))]


@role("shimenawa", (0.5, 0.5, 96), smooth=55)
def shimenawa():
    parts = []
    for k in range(2):
        pts = [(0.14 * math.cos(k * math.pi + t * 120), -0.9 * 4 * t * (1 - t) + 0.14 * math.sin(k * math.pi + t * 120), -48 + 96 * t) for t in [i / 90 for i in range(91)]]
        parts.append(tube(pts, 0.2, 5))
    return [("self", merge(*parts))]


@role("shide", (0.2, 2.4, 1.6), smooth=20)
def shide():
    pts = [(-0.3, 1.2), (0.3, 1.2), (0.3, 0.5), (0.8, 0.5), (0.8, -0.2), (0.3, -0.2), (0.3, -0.9), (-0.2, -0.9), (-0.2, -1.2), (-0.7, -1.2), (-0.7, -0.5), (-0.2, -0.5), (-0.2, 0.2), (-0.8, 0.2), (-0.8, 0.9), (-0.3, 0.9)]
    v, f = slab_xy(pts, 0.06, 0)
    return [("self", ([[p[2], p[1], p[0]] for p in v], [list(reversed(q)) for q in f]))]


@role("stone_lantern", (2.2, 4.4, 2.2), covers=True, smooth=30)
def stone_lantern():
    base = lathe_at([(-2.2, 1.5), (-1.7, 1.4), (-1.6, 0.9), (-1.4, 0.65)], 6)
    post = cyl(0.6, 3.4, 0, 0.3, 0, seg=10)
    deck = lathe_at([(2.0, 0.7), (2.25, 1.35), (2.55, 1.3), (2.6, 0.7)], 6)
    posts = merge(*[box(0.42, 1.7, 0.42, sx * 0.85, 3.45, sz * 0.85) for sx in (-1, 1) for sz in (-1, 1)])
    roof = lathe_at([(4.3, 0.9), (4.35, 1.95), (4.6, 2.1), (4.9, 1.3), (5.5, 0.5), (5.8, 0.3)], 4)
    roof = rot(roof, "y", 45)
    finial = merge(lathe_at([(5.8, 0.3), (6.1, 0.45), (6.5, 0.35), (6.9, 0.0)], 8))
    return [("self", merge(base, post, deck, posts, roof, finial))]


@role("paper_lantern", (4.4, 3, 3), covers=True, smooth=40)
def paper_lantern():
    prof = [(-2.0, 0.9)]
    for i in range(1, 12):
        t = i / 12
        y = -2.0 + 4.0 * t
        r = 0.9 + 0.62 * math.sin(math.pi * t) + (0.05 if i % 2 else 0.0)
        prof.append((y, r))
    prof.append((2.0, 0.9))
    body = lathe_at(prof, 14)
    rims = merge(lathe_at([(-2.3, 0.95), (-1.95, 0.95)], 14), lathe_at([(1.95, 0.95), (2.7, 0.95)], 14))
    tassel = merge(cyl(0.05, 0.6, 0, -2.6, 0, seg=4), lathe_at([(-2.9, 0.15), (-3.6, 0.22), (-3.7, 0.0)], 6))
    return [("self", xup(body)), ("black", xup(merge(rims, tassel)), "rims")]


@role("shrine", (14, 9, 6), covers=True, smooth=30)
def shrine():
    pillars = merge(*[cyl(0.45, 9.0, sx * 6.4, 0, sz * 2.6, seg=10) for sx in (-1, 1) for sz in (-1, 1)])
    walls = merge(box(12.4, 7.4, 0.3, 0, 0.2, 2.6), box(0.3, 7.4, 4.8, -6.4, 0.2, 0), box(0.3, 7.4, 4.8, 6.4, 0.2, 0))
    lattice = merge(*[box(0.14, 5.0, 0.2, x, 0.6, -2.7) for x in [-5 + k * 1.0 for k in range(11) if abs(-5 + k * 1.0) > 1.6]] + [box(12.0, 0.14, 0.2, 0, y, -2.7) for y in (-1.6, 1.0, 3.2)])
    beams = merge(box(14, 0.7, 6.4, 0, 4.5, 0), box(14.6, 0.5, 6.8, 0, -4.3, 0))
    prof = [(-6.4, 0.0), (6.4, 0.0), (5.4, 0.9), (0.0, 4.2), (-5.4, 0.9)]
    v, f = prism([(-6.6, 4.8), (6.6, 4.8), (5.6, 5.6), (1.2, 8.2), (-1.2, 8.2), (-5.6, 5.6)], -11, 11)
    roof = ([[p[2], p[1], p[0]] for p in v], [list(reversed(q)) for q in f])
    eaves = merge(*[span((-11.5, 4.9, s * 6.8), (11.5, 4.9, s * 6.8), 0.35, 0.6) for s in (-1, 1)])
    ridge = box(24, 0.7, 1.2, 0, 8.5, 0)
    return [("self", merge(pillars, walls, lattice, beams)), ("lacquer", merge(roof, eaves), "roof"), ("black", ridge, "ridge")]


@role("torii", (48, 2.2, 3.2), covers=True, smooth=35)
def torii():
    kasagi = slab_xy([(-24.5, -0.9), (24.5, -0.9), (26, 1.6), (23, 0.9), (-23, 0.9), (-26, 1.6)], 3.2, 0)
    cap = slab_xy([(-26, 1.6), (-23, 0.9), (23, 0.9), (26, 1.6), (26.2, 2.1), (-26.2, 2.1)], 3.4, 0)
    shimaki = box(46, 0.9, 2.6, 0, -1.4, 0)
    nuki = box(42, 1.6, 1.4, 0, -4.6, 0)
    posts = merge(*[cyl(1.4, 24, s * 19, -12.6, 0, seg=16, r2=1.25) for s in (-1, 1)])
    strut = box(1.2, 2.4, 1.2, 0, -2.9, 0)
    plaque = box(3.0, 2.0, 0.4, 0, -2.9, -0.7)
    sleeves = merge(*[cyl(1.6, 1.6, s * 19, -23.8, 0, seg=16) for s in (-1, 1)])
    return [("self", merge(kasagi, shimaki, nuki, posts, strut)), ("black", merge(cap, sleeves, plaque), "caps")]


# ── the dwarves' forge ──────────────────────────────────────────────────────────────────
@role("pillar_dwarf", (5, 40, 4.6), smooth=25)
def pillar_dwarf():
    core = box(4.4, 40, 4.0)
    edges = merge(*[rot(box(0.7, 40, 0.7), "y", 45) for _ in (0,)])
    corners = merge(*[at(edges, sx * 2.2, 0, sz * 2.0) for sx in (-1, 1) for sz in (-1, 1)])
    bands = []
    for y in (-14, -6, 2, 10):
        bands.append(box(5.0, 0.8, 4.6, 0, y, 0))
        for x in (-1.6, 1.6):
            bands.append(at(rot(box(0.6, 0.6, 0.2), "z", 45), x, y + 1.0, -2.35))
    base = merge(box(5.4, 2.4, 5.0, 0, -18.8, 0), box(5.0, 0.8, 4.7, 0, -17.2, 0))
    top = merge(box(5.4, 2.0, 5.0, 0, 19.0, 0), box(5.0, 0.8, 4.7, 0, 17.6, 0))
    return [("self", merge(core, corners, *bands, base, top))]


@role("anvil", (4.4, 2.6, 3.4), covers=True, smooth=30)
def anvil():
    stump = loft([[[x, -1.3, z] for (x, z) in ((-2.2, -1.7), (2.2, -1.7), (2.2, 1.7), (-2.2, 1.7))], [[x, 1.2, z] for (x, z) in ((-1.3, -1.0), (1.3, -1.0), (1.3, 1.0), (-1.3, 1.0))]], True, True)
    waist = box(2.0, 0.8, 1.5, 0, 1.6, 0)
    face = box(4.6, 1.3, 2.6, 0.6, 2.6, 0, r=0.1)
    horn = at(rot(lathe_at([(0, 1.05), (1.4, 0.7), (2.6, 0.0)], 10), "z", 90), -1.7, 2.65, 0)
    heel = box(1.2, 0.9, 2.0, 3.4, 2.8, 0)
    return [("self", merge(stump, waist, face, horn, heel))]


@role("ingot_stack", (5, 0.8, 3), smooth=25)
def ingot_stack():
    bars = []
    for k in range(4):
        bars.append(prism([(-0.36, -0.4), (0.36, -0.4), (0.26, 0.0), (-0.26, 0.0)], -2.4, 2.4))
    bars = [([[p[2], p[1], p[0] + (-1.15 + 0.77 * k)] for p in b[0]], [list(reversed(q)) for q in b[1]]) for k, b in enumerate(bars)]
    top = [([[p[0] * 0.9, p[1] + 0.4, p[2]] for p in b[0]], b[1]) for b in bars[1:3]]
    return [("self", merge(*bars, *top))]


@role("gear", (1.2, 11, 11), covers=True, smooth=25)
def gear():
    rim = lathe_at([(-0.6, 4.4), (0.6, 4.4), (0.6, 3.6), (-0.6, 3.6)], 32)
    teeth = merge(*[rot(box(1.1, 1.2, 1.3, 4.9, 0, 0), "y", 360 * k / 16) for k in range(16)])
    spokes = merge(*[rot(box(3.4, 0.8, 0.9, 2.0, 0, 0), "y", 60 * k) for k in range(6)])
    hub = cyl(1.2, 1.6, seg=12)
    # (round the Y axis, laid onto the part whose own X is the gear's axle)
    return [("self", xaxis(merge(rim, teeth, spokes, hub)))]


for name, (L, R) in (("pipe_long", (144, 1.3)), ("pipe_short", (16, 2.5))):
    def make_pipe(L=L, R=R):
        body = lathe_at([(-L / 2, R), (L / 2, R)], 14)
        n = 5 if L > 50 else 2
        flanges = merge(*[lathe_at([(y - 0.3 * R, R * 1.3), (y + 0.3 * R, R * 1.3)], 14) for y in [-L / 2 + R * 0.4 + (L - R * 0.8) * k / (n - 1) for k in range(n)]])
        bolts = merge(*[cyl(R * 0.1, R * 0.7, R * 1.3 * math.cos(a), y, R * 1.3 * math.sin(a), seg=5) for y in [-L / 2 + R * 0.4 + (L - R * 0.8) * k / (n - 1) for k in range(n)] for a in [math.pi / 3 * j for j in range(6)]])
        return [("self", xaxis(merge(body, flanges, bolts)))]
    entry(name, (L, R * 2, R * 2), make_pipe, smooth=40)
variants("pipe", "x", [(16, "pipe_short"), (144, "pipe_long")], 1.0)


@role("crucible", (3.4, 7, 7), smooth=40)
def crucible():
    pot = lathe_at([(-1.7, 0.0), (-1.7, 2.3), (-0.8, 3.0), (1.3, 3.4), (1.6, 3.55), (1.7, 3.3), (1.4, 3.0)], 18)
    spout = span((0, 1.3, -3.2), (0, 1.7, -4.0), 0.9, 0.5)
    trunnions = merge(cyl(0.45, 8.4, 0, 0.6, 0, axis="x", seg=8))
    return [("self", xup(merge(pot, spout, trunnions)))]


@role("furnace_lintel", (38, 5, 6.4), smooth=25)
def furnace_lintel():
    beam = merge(box(38, 4.0, 6.0, 0, -0.3, 0), box(39, 0.8, 6.4, 0, 2.1, 0), box(36, 0.6, 6.2, 0, -2.3, 0))
    rivets = merge(*[cyl(0.25, 0.2, x, y, -3.05, axis="z", seg=6) for x in [-17 + 2.6 * k for k in range(14)] for y in (-1.6, 1.3)])
    face = merge(slab_xy([(-4, -1.6), (4, -1.6), (5, 1.6), (-5, 1.6)], 0.4, -3.2), box(2.2, 0.6, 0.5, -1.8, 0.6, -3.45), box(2.2, 0.6, 0.5, 1.8, 0.6, -3.45),
                 slab_xy([(-1.2, -1.4), (1.2, -1.4), (0.6, -0.4), (-0.6, -0.4)], 0.5, -3.45))
    return [("self", merge(beam, rivets, face))]


# ── the snowfield, the eyrie, the lair ───────────────────────────────────────────────────
@role("pine_dead", (22, 1.6, 1.6), smooth=40)
def pine_dead():
    v, f = lathe_at([(-11, 1.0), (-10, 0.8), (8, 0.35), (11, 0.08)], 8)
    v = [[x * (1 + 0.15 * noise(x, y * 0.5, z, 2.0)), y, z * (1 + 0.15 * noise(x, y * 0.5, z, 2.0, 3.0))] for (x, y, z) in v]
    stubs = []
    for k in range(14):
        y = -6 + 16 * k / 13
        a = k * 2.4
        r = 0.8 - 0.6 * (y + 11) / 22
        L = 1.6 * (1 - (y + 6) / 18) + 0.6
        stubs.append(span((r * 0.5 * math.cos(a), y, r * 0.5 * math.sin(a)), ((r + L) * math.cos(a), y - L * 0.4, (r + L) * math.sin(a)), 0.18))
    return [("self", xup(merge((v, f), *stubs)))]


@role("branch_bare", (8, 0.5, 0.5), smooth=45)
def branch_bare():
    main = tube([(-4, 0, 0), (-1.5, 0.12, 0.05), (1.2, -0.08, -0.06), (4, 0.06, 0.0)], lambda t: 0.25 * (1 - t) + 0.06, 6)
    twigs = merge(tube([(0.0, 0.05, 0.0), (1.4, 0.3, 0.35), (2.4, 0.4, 0.5)], 0.06, 4), tube([(-1.8, 0.1, 0.0), (-0.9, -0.25, -0.4)], 0.07, 4))
    return [("self", merge(main, twigs))]


@role("tree_dead", (1.8, 17, 1.8), smooth=45)
def tree_dead():
    trunk = tube([(0, -8.5, 0), (0.3, -4, 0.1), (-0.2, 1.0, -0.1), (0.25, 5.0, 0.1), (0.0, 8.5, 0)], lambda t: 0.9 * (1 - t) + 0.25, 8)
    forks = merge(tube([(0.2, 4.0, 0.0), (0.9, 6.4, 0.3), (1.2, 8.4, 0.6)], lambda t: 0.3 * (1 - t) + 0.08, 5), tube([(0.0, 2.0, 0.0), (-0.9, 4.0, -0.2), (-1.3, 5.6, -0.6)], lambda t: 0.28 * (1 - t) + 0.08, 5))
    roots = merge(*[tube([(0, -7.8, 0), (1.0 * math.cos(a), -8.4, 1.0 * math.sin(a)), (1.6 * math.cos(a), -8.5, 1.6 * math.sin(a))], 0.22, 5) for a in (0.4, 2.5, 4.5)])
    return [("self", merge(trunk, forks, roots))]


@role("stick_bundle", (8, 1.3, 1.3), smooth=45)
def stick_bundle():
    parts = []
    for k in range(7):
        a = k * 0.9
        dy, dz = 0.4 * math.cos(a), 0.4 * math.sin(a)
        parts.append(tube([(-4, dy, dz), (0, dy * 0.6, dz * 0.6 + 0.05), (4, dy * 1.1, dz * 1.1)], 0.17, 5))
    return [("self", merge(*parts))]


@role("egg", (2.4, 2.4, 2.4), smooth=50)
def egg():
    return [("self", lathe_at([(-1.3, 0.0), (-1.15, 0.75), (-0.5, 1.15), (0.3, 1.1), (1.0, 0.75), (1.5, 0.3), (1.65, 0.0)], 16))]


@role("hoard_pile", (8, 8, 8), smooth=40)
def hoard_pile():
    mound = blob(8, 5.6, 8, 0.85, 0.8, 18, 10, 0.1, 1.6, 2.0)
    coins = merge(*[at(rot(cyl(0.38, 0.1, seg=8), "x", 25 * math.sin(k)), 3.2 * math.cos(k * 2.4) * (0.4 + 0.6 * (k % 3) / 2), 1.5 + 0.9 * math.sin(k), 3.2 * math.sin(k * 2.4) * (0.4 + 0.6 * (k % 3) / 2)) for k in range(18)])
    goblet = lathe_at([(0, 0.5), (0.15, 0.12), (0.9, 0.1), (1.1, 0.45), (1.6, 0.5)], 10, 1.0, 2.4, -0.6)
    crown = merge(lathe_at([(0, 0.7), (0.5, 0.7)], 10, -1.2, 2.5, 0.8), *[at(lathe_at([(0, 0.15), (0.4, 0.0)], 4), -1.2 + 0.6 * math.cos(a), 3.0, 0.8 + 0.6 * math.sin(a)) for a in [k * 1.257 for k in range(5)]])
    return [("self", merge(mound, coins, goblet, crown))]


@role("treasure_chest", (3.3, 2.3, 2.3), smooth=35)
def treasure_chest():
    body = box(3.2, 1.4, 2.2, 0, -0.45, 0, r=0.06)
    lid = scaled(cyl(1.1, 3.2, 0, 0, 0, axis="x", seg=12), 1.0, 0.75, 1.0)
    lid = ([[p[0], max(p[1], 0) + 0.25, p[2]] for p in lid[0]], lid[1])
    bands = merge(*[box(0.25, 2.25, 2.3, x, -0.05, 0) for x in (-1.2, 1.2)], box(0.5, 0.6, 0.15, 0, 0.05, -1.15))
    return [("wood", merge(body, lid)), ("self", bands, "bands")]


# ── the hall pieces that are dungeon-like ─────────────────────────────────────────────
def frame_ring_xy(w, h, t, d):
    return merge(box(w, t, d, 0, h / 2 - t / 2, 0), box(w, t, d, 0, -h / 2 + t / 2, 0), box(t, h - 2 * t, d, w / 2 - t / 2, 0, 0), box(t, h - 2 * t, d, -w / 2 + t / 2, 0, 0))


# ── the new places' set pieces (server/HunterLive/Themes/*.luau) ──────────────────────
@role("bamboo_stalk", (28, 1.3, 1.3), smooth=40)
def bamboo_stalk():
    # a stalk Y-up in segments, a swelling ring at every node, a sprig of leaves at the top
    L, R = 28.0, 0.62
    prof = []
    nodes = 7
    for k in range(nodes + 1):
        y = -L / 2 + L * k / nodes
        prof += [(y - 0.12, R), (y, R * 1.12), (y + 0.12, R)]
    prof = [(max(-L / 2, min(L / 2, y)), r) for (y, r) in prof]
    clean = []
    for p in prof:
        if not clean or p[0] > clean[-1][0] + 1e-4:
            clean.append(p)
    stalk = lathe_at(clean, 10)
    leaves = merge(*[at(rot(rot(scaled(blob(2.6, 0.08, 0.5, 0.8, 0.8, 8, 4), 1, 1, 1), "z", -25), "y", 72 * k), 1.2 * math.cos(math.radians(72 * k)), L / 2 - 1.6 - 0.6 * (k % 2), -1.2 * math.sin(math.radians(72 * k))) for k in range(5)])
    return [("self", xup(stalk)), ("leaf", xup(leaves), "leaves")]


@role("kelp_strand", (20, 0.6, 0.6), smooth=45)
def kelp_strand():
    pts = [(0.5 * math.sin(t * 2.2), -10 + 20 * t / 4, 0.4 * math.cos(t * 1.7)) for t in [i * 0.5 for i in range(9)]]
    stem = tube(pts, 0.22, 6)
    blades = merge(*[at(rot(blob(0.18, 1.8, 0.9, 0.8, 0.8, 6, 6), "z", 25 * (1 if k % 2 else -1)), pts[k][0] + 0.5 * (1 if k % 2 else -1), pts[k][1], pts[k][2]) for k in range(1, 9)])
    return [("self", xup(merge(stem, blades)))]


@role("coral_branch", (1.4, 6, 1.4), smooth=40)
def coral_branch():
    # a limb of coral, Y-up, budding into knobbed tips
    trunk = tube([(0, -3, 0), (0.1, -1, 0.05), (-0.05, 1.2, 0), (0, 2.6, 0)], lambda t: 0.62 - 0.25 * t, 7)
    arms = merge(tube([(0, -0.6, 0), (0.45, 0.6, 0.1), (0.62, 1.8, 0.2)], lambda t: 0.36 - 0.12 * t, 6),
                 tube([(0, 0.4, 0), (-0.5, 1.3, -0.1), (-0.6, 2.3, -0.2)], lambda t: 0.32 - 0.1 * t, 6))
    knobs = merge(*[at(blob(0.48, 0.48, 0.48, 0.9, 0.9, 8, 5), x, y, z) for (x, y, z) in ((0, 2.85, 0), (0.64, 2.0, 0.22), (-0.62, 2.45, -0.2))])
    return [("self", merge(trunk, arms)), ("pale", knobs, "tips")]


@role("root_coil", (40, 8, 8), smooth=40)
def root_coil():
    # a root along its own X (a post's: up; a fallen one's: along it), gnarled, a root or two off it
    v, f = lathe_at([(-20, 3.9), (-16, 3.4), (-6, 3.6), (6, 3.3), (16, 3.5), (20, 3.8)], 14)
    v = [[x * (1 + 0.14 * math.sin(math.atan2(z, x) * 5 + y * 0.2)), y, z * (1 + 0.14 * math.cos(math.atan2(z, x) * 4 + y * 0.17))] for (x, y, z) in v]
    off = merge(*[tube([(2.8 * math.cos(a), y, 2.8 * math.sin(a)), (4.6 * math.cos(a), y + 3, 4.6 * math.sin(a)), (5.6 * math.cos(a), y + 7, 5.6 * math.sin(a))], lambda t: 1.0 * (1 - t) + 0.25, 6) for (a, y) in ((0.6, -14), (2.6, -2), (4.4, 9))])
    return [("self", xup(merge((v, f), off)))]


@role("root_column", (6, 40, 5), smooth=40)
def root_column():
    # a root climbing a wall, Y-up: flattened, twisting, knotted
    pts = [(0.6 * math.sin(i * 0.9), -20 + i * 4, 0.3 * math.cos(i * 0.7)) for i in range(11)]
    body = tube(pts, lambda t: 2.4 - 0.4 * math.sin(t * 6), 8)
    body = scaled(body, 1.0, 1.0, 0.78)
    knots = merge(*[at(blob(1.6, 2.2, 1.2, 0.8, 0.8, 8, 6), pts[k][0] + 0.8, pts[k][1], pts[k][2] - 0.4) for k in (2, 6, 9)])
    return [("self", merge(body, knots))]


@role("bookshelf", (12, 20, 3.4), covers=True, smooth=30)
def bookshelf():
    W, H, D = 12.0, 20.0, 3.4
    case = merge(box(W, 0.6, D, 0, H / 2 - 0.3, 0), box(W, 0.6, D, 0, -H / 2 + 0.3, 0), box(0.6, H, D, -W / 2 + 0.3, 0, 0), box(0.6, H, D, W / 2 - 0.3, 0, 0), box(W, H, 0.3, 0, 0, D / 2 - 0.15))
    shelves = merge(*[box(W - 1.2, 0.4, D - 0.3, 0, -H / 2 + H * k / 5, 0) for k in range(1, 5)])
    books, dark = [], []
    for k in range(5):
        y0 = -H / 2 + H * k / 5 + 0.25
        x = -W / 2 + 0.8
        i = 0
        while x < W / 2 - 1.2:
            w = 0.45 + 0.25 * ((i * 7 + k * 3) % 4) / 3
            h = H / 5 * (0.6 + 0.25 * ((i * 5 + k) % 3) / 2)
            (books if (i + k) % 3 else dark).append(box(w - 0.05, h, D * 0.72, x + w / 2, y0 + h / 2, -0.25))
            x += w
            i += 1
    return [("self", merge(case, shelves)), ("velvet", merge(*books), "books"), ("paper", merge(*dark), "pages")]


@role("gravestone", (3.6, 5.2, 0.9), smooth=30)
def gravestone():
    W, H, D = 3.6, 5.2, 0.9
    outline = [(-W / 2, -H / 2), (W / 2, -H / 2), (W / 2, H / 2 - W / 2)] + [(W / 2 * math.cos(a), H / 2 - W / 2 + W / 2 * math.sin(a)) for a in [math.pi * i / 10 for i in range(1, 10)]] + [(-W / 2, H / 2 - W / 2)]
    slab = slab_xy(outline, D, 0)
    inner = [(x * 0.78, y * 0.86 - 0.1) for (x, y) in outline]
    panel = slab_xy(inner, 0.12, -D / 2 - 0.03)
    base = box(W + 0.6, 0.5, D + 0.6, 0, -H / 2 + 0.25, 0, r=0.08)
    return [("self", merge(slab, base)), ("dark", panel, "panel")]


def frame_mold(w, h, t, d):
    # a moulded frame: an outer ring and a raised inner lip
    return merge(frame_ring_xy(w, h, t, d), frame_ring_xy(w - t * 0.8, h - t * 0.8, t * 0.35, d + 0.25))


@role("mirror_frame", (11.4, 20, 0.6), covers=False, smooth=30)
def mirror_frame():
    W, H = 11.4, 20.0
    ring = frame_mold(W, H, 0.9, 0.6)
    crest = merge(at(blob(2.4, 1.2, 0.6, 0.7, 0.7, 10, 6), 0, H / 2 + 0.3, 0), *[at(blob(0.9, 0.9, 0.5, 0.8, 0.8, 8, 5), s * (W / 2), s2 * (H / 2), 0) for s in (-1, 1) for s2 in (-1, 1)])
    return [("self", merge(ring, crest))]


@role("portrait_frame", (8.4, 10.4, 0.6), smooth=30)
def portrait_frame():
    W, H = 8.4, 10.4
    ring = frame_mold(W, H, 1.0, 0.6)
    plate = box(2.2, 0.5, 0.2, 0, -H / 2 + 0.25, -0.35)
    return [("gold", ring), ("self", plate, "plate")]


@role("clock_tall", (4, 12, 3), smooth=30)
def clock_tall():
    base = box(4, 2.4, 3, 0, -4.8, 0, r=0.08)
    waist = box(3.2, 6, 2.5, 0, -0.6, 0, r=0.06)
    hood = box(4, 3.2, 3, 0, 4.4, 0, r=0.08)
    pediment = slab_xy([(-2.1, 0), (2.1, 0), (0, 1.0)], 3.1, 0)
    pediment = at(pediment, 0, 6.0, 0)
    window = box(1.4, 3.6, 0.1, 0, -0.6, -1.3)
    face = at(rot(cyl(1.25, 0.12, seg=20), "x", 90), 0, 4.4, -1.55)
    return [("self", merge(base, waist, hood, pediment)), ("glass", window, "pendulum"), ("paper", face, "face")]


@role("piston", (40, 6, 6), smooth=40)
def piston():
    # a cylinder and its rod, Y-up (laid on a post: its X is up), banded, bolted
    cylb = lathe_at([(-20, 3.0), (-18.5, 3.0), (-18.3, 2.7), (2, 2.7), (2.2, 3.0), (3.4, 3.0), (3.6, 2.6)], 18)
    rod = lathe_at([(3.6, 1.1), (18, 1.1), (18.2, 2.4), (20, 2.4)], 14)
    bands = merge(*[ring(2.75, 0.18, 0, y, 0, seg=24, sides=5) for y in (-12, -4)])
    bolts = merge(*[cyl(0.22, 0.5, 2.95 * math.cos(a), 3.2, 2.95 * math.sin(a), seg=5) for a in [math.pi / 4 * k for k in range(8)]])
    return [("self", xup(merge(cylb, bands, bolts))), ("steel", xup(rod), "rod")]


@role("seat_tier", (27, 3, 6), smooth=30)
def seat_tier():
    # two steps of stone seats along X, worn at the front edge, a drain every so often
    lower = box(27, 1.5, 6, 0, -0.75, 0, r=0.12)
    upper = box(27, 1.5, 3, 0, 0.75, 1.5, r=0.12)
    lips = merge(box(27, 0.3, 0.4, 0, -0.05, -2.9, r=0.06), box(27, 0.3, 0.4, 0, 1.45, -0.1, r=0.06))
    cuts = merge(*[box(0.3, 1.6, 6.2, x, -0.1, 0) for x in (-9, 0, 9)])
    return [("self", merge(lower, upper, lips)), ("dark", cuts, "joints")]


@role("spike_barricade", (10, 4.4, 3), smooth=30)
def spike_barricade():
    # sharpened stakes crossed in a row along X, lashed to a rail
    stakes = []
    for k in range(6):
        x = -4.2 + k * 1.68
        lean = 30 if k % 2 else -30
        stakes.append(at(rot(lathe_at([(-2.6, 0.3), (1.6, 0.28), (2.6, 0.0)], 6), "x", lean), x, 0.2, 0))
    rail = box(10, 0.5, 0.5, 0, -0.6, 0, r=0.1)
    rope = merge(*[ring(0.42, 0.08, -4.2 + k * 1.68, -0.6, 0, axis="x", seg=8, sides=4) for k in range(6)])
    return [("wood", merge(*stakes, rail)), ("rope", rope, "lashings")]


@role("tent_hide", (5, 1, 9), smooth=35)
def tent_hide():
    # one side of a ridge tent: a hide sheet sagging between its seams, stitched
    v, f = box(5, 0.3, 9, 0, 0, 0)
    v = [[x, y - 0.25 * math.cos(z / 9 * math.pi) * (1 - abs(x) / 2.5), z] for (x, y, z) in v]
    seams = merge(*[box(0.12, 0.35, 9.1, x, 0.05, 0) for x in (-1.6, 1.6)])
    return [("self", (v, f)), ("dark", seams, "seams")]


@role("lightning_rod", (26, 1.6, 1.6), smooth=35)
def lightning_rod():
    # an iron rod Y-up (on a post: its X is up), a coil round it, fins, a spike of a tip
    rod = lathe_at([(-13, 0.8), (-12, 0.55), (10, 0.45), (11, 0.7), (11.4, 0.4), (13, 0.0)], 8)
    coil = tube([(0.9 * math.cos(t), -6 + t * 0.45, 0.9 * math.sin(t)) for t in [i * 0.5 for i in range(30)]], 0.15, 5)
    fins = merge(*[rot(box(0.12, 2.4, 1.6, 0.9, 8.6, 0), "y", 90 * k) for k in range(4)])
    return [("self", xup(merge(rod, fins))), ("gold", xup(coil), "coil")]


@role("meteorite", (8, 8, 8), smooth=28)
def meteorite():
    # a lump of fallen star: pitted, glassy, veins of its own light in it
    body = rock(8, 8, 8, seed=7.3, amp=0.2, chunks=2, flat_back=None)
    veins = merge(*[tube([(3.6 * math.cos(a), y, 3.6 * math.sin(a)), (3.9 * math.cos(a + 0.6), y + 1.6, 3.9 * math.sin(a + 0.6)), (3.5 * math.cos(a + 1.1), y + 2.8, 3.5 * math.sin(a + 1.1))], 0.2, 5) for (a, y) in ((0.3, -2.6), (2.4, -0.6), (4.3, -1.8))])
    return [("self", body), ("glow", veins, "veins")]


@role("toy_block", (8, 8, 8), smooth=28)
def toy_block():
    # a painted wooden block: bevelled, a raised letter-panel on each side face
    s = 8.0
    core = box(s, s, s, r=0.5)
    panels = merge(*[rot(box(5.2, 5.2, 0.3, 0, 0, -s / 2 - 0.1, r=0.2), "y", 90 * k) for k in range(4)])
    glyphs = merge(*[rot(merge(box(0.7, 3.2, 0.3, -1.1, 0, -s / 2 - 0.3), box(0.7, 3.2, 0.3, 1.1, 0, -s / 2 - 0.3), box(2.9, 0.7, 0.3, 0, 0.2, -s / 2 - 0.3)), "y", 90 * k) for k in range(4)])
    return [("self", core), ("pale", panels, "panels"), ("white", glyphs, "letters")]


# ── the Double Dungeon (DungeonBuilder.hollow, blackDoor, doubleDress): its lamps' bowls and signs,
# the bell, the obelisks, the silver rings, the long stair's treads ─────────────────────────────
def band_xy(outer, inner, depth, z=0.0):
    """A flat band between two matching outlines in the X-Y plane (a crescent, a ring with a
    gap), extruded `depth` along Z: quads only, so a concave band stays whole."""
    n = len(outer)
    z0, z1 = z - depth / 2, z + depth / 2
    v = [[p[0], p[1], z1] for p in outer] + [[p[0], p[1], z1] for p in inner] + [[p[0], p[1], z0] for p in outer] + [[p[0], p[1], z0] for p in inner]
    O1, I1, O0, I0 = 0, n, 2 * n, 3 * n
    f = []
    for i in range(n - 1):
        j = i + 1
        f.append([O1 + i, O1 + j, I1 + j, I1 + i])  # the front (+Z), the outlines counter-clockwise
        f.append([O0 + i, I0 + i, I0 + j, O0 + j])  # the back
        f.append([O1 + i, O0 + i, O0 + j, O1 + j])  # the outer edge
        f.append([I1 + i, I1 + j, I0 + j, I0 + i])  # the inner edge
    f.append([O1, I1, I0, O0])
    f.append([O1 + n - 1, O0 + n - 1, I0 + n - 1, I1 + n - 1])
    return v, f


@role("lamp_bowl", (1, 4.8, 4.8), smooth=40)
def lamp_bowl():
    # a shallow silver bowl on a short foot, a beaded rim (upright: the part is a cylinder, X up)
    bowl = lathe_at([(-0.5, 0.9), (-0.42, 1.2), (-0.3, 0.7), (-0.18, 1.1), (0.0, 1.9), (0.3, 2.3), (0.42, 2.4), (0.5, 2.25), (0.38, 2.05), (0.1, 1.6), (-0.05, 0.4)], 20)
    beads = merge(*[at(blob(0.22, 0.18, 0.22, 0.9, 0.9, 6, 4), 2.35 * math.cos(a), 0.46, 2.35 * math.sin(a)) for a in [math.pi * k / 8 for k in range(16)]])
    return [("self", xup(bowl)), ("trim", xup(beads), "beads")]


@role("sign_moon", (3.2, 3.2, 0.8), covers=True, smooth=40)
def sign_moon():
    # a crescent moon standing on its points' line, a raised rim round it
    n = 26
    outer, inner = [], []
    for i in range(n):
        t = i / (n - 1)
        a = math.radians(45 + 270 * t)
        outer.append((1.6 * math.cos(a), 1.6 * math.sin(a)))
        inner.append((0.55 + 1.15 * math.cos(a), 1.15 * math.sin(a)))
    # (the inner curve closes on the outer at both tips)
    inner[0], inner[-1] = outer[0], outer[-1]
    face = band_xy(outer, inner, 0.5)
    rim = band_xy([(p[0] * 1.06, p[1] * 1.06) for p in outer], outer, 0.8)
    return [("self", merge(face, rim))]


@role("sign_star", (0.55, 4, 0.55), covers=True, smooth=30)
def sign_star():
    # a six-pointed star (the part is its upright bar: the star reaches past it either side)
    pts = []
    for k in range(6):
        a = math.radians(90 + 60 * k)
        b0, b1 = a - math.radians(30), a + math.radians(30)
        tip = (2.0 * math.cos(a), 2.0 * math.sin(a))
        pts.append(prism([(0.82 * math.cos(b0), 0.82 * math.sin(b0)), tip, (0.82 * math.cos(b1), 0.82 * math.sin(b1))], -0.25, 0.25))
    hexagon = prism([(0.95 * math.cos(math.radians(60 * k)), 0.95 * math.sin(math.radians(60 * k))) for k in range(6)], -0.32, 0.32)
    boss = at(blob(0.7, 0.7, 0.5, 0.8, 0.8, 10, 6), 0, 0, -0.3)
    return [("self", merge(hexagon, boss, *pts))]


@role("sign_sun", (2.4, 2.4, 2.4), covers=True, smooth=40)
def sign_sun():
    # a sun: a domed disc and eight rays, straight and wavy by turns
    disc = merge(cyl(1.2, 0.5, axis="z", seg=24), at(blob(1.9, 1.9, 0.7, 0.8, 0.8, 16, 8), 0, 0, -0.25))
    rays = []
    for k in range(8):
        a = math.radians(45 * k)
        ln = 2.55 if k % 2 == 0 else 2.2
        b0, b1 = a - math.radians(9), a + math.radians(9)
        tri = [(1.15 * math.cos(b0), 1.15 * math.sin(b0)), (ln * math.cos(a), ln * math.sin(a)), (1.15 * math.cos(b1), 1.15 * math.sin(b1))]
        rays.append(prism(tri, -0.18, 0.18))
    return [("self", merge(disc, *rays))]


@role("bell_great", (5, 6, 6), covers=True, smooth=45)
def bell_great():
    # a great bell hung mouth down (the part is a cylinder, X up): flared lip, waist, shoulder,
    # a domed head and the crown it hangs by; two raised bands round it
    shell = lathe_at([(-2.5, 3.05), (-2.3, 3.1), (-2.05, 2.85), (-1.2, 2.45), (0.4, 2.25), (1.8, 2.25), (2.6, 2.05), (3.3, 1.55), (3.8, 0.8), (4.0, 0.1)], 24)
    inside = lathe_at([(-2.45, 2.75), (-1.5, 2.2), (1.2, 1.9), (2.6, 1.3)], 20)
    bands = merge(ring(2.33, 0.1, 0, 0.9, 0, seg=24, sides=4), ring(2.3, 0.1, 0, 1.6, 0, seg=24, sides=4), ring(2.9, 0.09, 0, -2.0, 0, seg=24, sides=4))
    crown = merge(ring(0.6, 0.18, 0, 4.55, 0, axis="z", seg=12, sides=5), ring(0.6, 0.18, 0, 4.55, 0, axis="x", seg=12, sides=5))
    return [("self", xup(merge(shell, crown))), ("dark", xup(inside), "mouth"), ("trim", xup(bands), "bands")]


@role("obelisk", (5, 26, 5), smooth=25)
def obelisk():
    # a black obelisk: a stepped foot, a shaft narrowing to a pyramid, silver lines cut down it
    foot = merge(box(5.0, 1.0, 5.0, 0, -12.5, 0, r=0.06), box(4.4, 0.8, 4.4, 0, -11.6, 0, r=0.06))
    shaft = loft([[[3.6 / 2 * sx, -11.2, 3.6 / 2 * sz] for (sx, sz) in ((-1, -1), (1, -1), (1, 1), (-1, 1))],
                  [[2.5 / 2 * sx, 10.6, 2.5 / 2 * sz] for (sx, sz) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]], True, False)
    tip = loft([[[2.5 / 2 * sx, 10.6, 2.5 / 2 * sz] for (sx, sz) in ((-1, -1), (1, -1), (1, 1), (-1, 1))],
                [[0.05 * sx, 13.0, 0.05 * sz] for (sx, sz) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]], False, True)
    lines = []
    for k in range(4):
        face = merge(box(0.22, 17.0, 0.1, 0, -1.4, -1.55), box(1.6, 0.22, 0.1, 0, 6.6, -1.3), box(1.4, 0.22, 0.1, 0, -9.6, -1.75))
        lines.append(rot(face, "y", 90 * k))
    return [("self", merge(foot, shaft, tip)), ("trim", merge(*lines), "inlay")]


@role("ring_seal", (0.3, 12, 12), covers=True, smooth=30)
def ring_seal():
    # a silver ring set on its side (the part is a cylinder, its X the ring's axis): a flat band, a
    # raised rim on each edge and a notch every eighth of the way round
    band = lathe_at([(-0.15, 5.4), (-0.15, 6.0), (0.15, 6.0), (0.15, 5.4)], 32)
    rims = merge(ring(5.95, 0.07, 0, 0.13, 0, seg=32, sides=4), ring(5.95, 0.07, 0, -0.13, 0, seg=32, sides=4))
    notches = merge(*[at(box(0.5, 0.4, 0.5), 5.7 * math.cos(a), 0, 5.7 * math.sin(a)) for a in [math.pi * k / 4 for k in range(8)]])
    return [("self", xaxis(merge(band, rims, notches)))]


@role("stair_tread", (16, 0.3, 0.8), smooth=30)
def stair_tread():
    # a stone step's nosing on a stair's slope: a rounded front edge, worn low in the middle
    prof = [(-0.4, -0.15), (0.4, -0.15), (0.4, 0.1), (0.2, 0.15), (-0.25, 0.15), (-0.4, 0.05)]
    n = 12
    rows = []
    for i in range(n + 1):
        x = -8 + 16 * i / n
        wear = 0.06 * math.cos(math.pi * x / 16) ** 2
        rows.append([[x, y - (wear if y > 0 else 0.0), z] for (z, y) in prof])
    return [("self", loft(rows, True, True, True))]
