"""
THE CITY'S ROLES (server/HunterLive/Map.luau), THE STREET OF A BREAK (DungeonBuilder's street) AND
THE SPARRING HALL (Arena.build), for the world kit (world.py). Studs, in the part's own frame,
-Z out of a facade / toward the street; see world_geo.py.
"""

import math

from world_geo import (alias, arch_slab, at, blob, box, cyl, entry, lathe_at, loft, merge, mirror_x, noise, prism, ring,
                       role, rot, row, scaled, slab_xy, span, tube, variants, xaxis, xup)

BAY = 7.2  # a city window bay (studs): a 43.2 face has six


# ── helpers ───────────────────────────────────────────────────────────────────────
def rrect(hw, yb, yt, z, r, top=1.0, n=3):
    """A rounded-rectangle ring at z: half width hw (top half width hw * top), from yb to yt."""
    pts = []
    r = min(r, hw * 0.9, (yt - yb) * 0.45)
    corners = [(hw - r, yb + r, -90, 0), (hw * top - r, yt - r, 0, 90), (-hw * top + r, yt - r, 90, 180), (-hw + r, yb + r, 180, 270)]
    for (cx, cy, a0, a1) in corners:
        for i in range(n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            pts.append([cx + r * math.cos(a), cy + r * math.sin(a), z])
    return pts


def loft_stations(stations, r=0.4, n=3):
    """A body lofted through [(z, half width, y bottom, y top, top width factor)]."""
    rings = [rrect(hw, yb, yt, z, r, top, n) for (z, hw, yb, yt, top) in stations]
    return loft(rings, True, True)


def frame_ring(w, h, t, d, x=0.0, y=0.0, z=0.0):
    """A rectangular frame (outer w by h, bars t wide, d deep) in the X-Y plane."""
    return merge(
        box(w, t, d, x, y + h / 2 - t / 2, z), box(w, t, d, x, y - h / 2 + t / 2, z),
        box(t, h - 2 * t, d, x - w / 2 + t / 2, y, z), box(t, h - 2 * t, d, x + w / 2 - t / 2, y, z),
    )


# ── facades: the building's mass, with its corners, cornice and base ────────────────
def facade_shell(w, h, d, style):
    wall = box(w, h, d)
    trims = []
    top = h / 2
    if style == "office":
        # a glass tower: mullion fins up every face, a crown and a base band of metal
        n = 8
        for i in range(n + 1):
            u = -w / 2 + w * i / n
            v = -d / 2 + d * i / n
            trims.append(box(0.4, h - 3, 0.7, u, -1, -d / 2 - 0.2))
            trims.append(box(0.4, h - 3, 0.7, u, -1, d / 2 + 0.2))
            trims.append(box(0.7, h - 3, 0.4, -w / 2 - 0.2, -1, v))
            trims.append(box(0.7, h - 3, 0.4, w / 2 + 0.2, -1, v))
        trims.append(box(w + 1.2, 3.2, d + 1.2, 0, top - 1.6, 0, r=0.3))
        trims.append(box(w + 0.8, 1.2, d + 0.8, 0, -top + 0.6, 0))
        return [("self", wall), ("host_trim", merge(*trims))]
    if style == "warehouse":
        # a shed: steel posts every few strides, a band at the eaves, a plinth of concrete
        for i in range(7):
            u = -w / 2 + w * i / 6
            trims.append(box(0.8, h - 1.2, 0.5, u, 0, -d / 2 - 0.25))
            trims.append(box(0.8, h - 1.2, 0.5, u, 0, d / 2 + 0.25))
        for i in range(9):
            v = -d / 2 + d * i / 8
            trims.append(box(0.5, h - 1.2, 0.8, -w / 2 - 0.25, 0, v))
            trims.append(box(0.5, h - 1.2, 0.8, w / 2 + 0.25, 0, v))
        trims.append(box(w + 1.0, 1.4, d + 1.0, 0, top - 0.7, 0))
        base = box(w + 0.6, 1.6, d + 0.6, 0, -top + 0.8, 0)
        return [("self", wall), ("host_trim", merge(*trims)), ("concrete", base, "base")]
    # masonry: corners, a cornice in two steps, a base course; brick has quoins and dentils
    k = 1.5
    for sx in (-1, 1):
        for sz in (-1, 1):
            if style == "brick":
                y = -top + 1.4
                i = 0
                while y < top - 2.4:
                    big = i % 2 == 0
                    lw = 2.6 if big else 1.8
                    trims.append(box(lw, 1.75, 1.0, sx * (w / 2 - lw / 2 + 0.25), y + 0.9, sz * (d / 2 + 0.2)))
                    trims.append(box(1.0, 1.75, lw, sx * (w / 2 + 0.2), y + 0.9, sz * (d / 2 - lw / 2 + 0.25)))
                    y += 1.95
                    i += 1
            else:
                trims.append(box(k, h - 2.2, k, sx * (w / 2 - k / 2 + 0.35), -0.6, sz * (d / 2 - k / 2 + 0.35)))
    trims.append(box(w + 2.0, 1.0, d + 2.0, 0, top - 0.5, 0))
    trims.append(box(w + 1.2, 0.7, d + 1.2, 0, top - 1.35, 0))
    if style == "brick":
        for i in range(10):
            u = -w / 2 + 1.5 + (w - 3) * i / 9
            v = -d / 2 + 1.5 + (d - 3) * i / 9
            for s in (-1, 1):
                trims.append(box(0.6, 0.6, 0.7, u, top - 2.0, s * (d / 2 + 0.3)))
                trims.append(box(0.7, 0.6, 0.6, s * (w / 2 + 0.3), top - 2.0, v))
    if style in ("apartment", "shops"):
        # piers between pairs of windows (a 43-stud face has six windows: piers at 0 and a third out)
        for u in (-w / 3, 0, w / 3):
            for s in (-1, 1):
                trims.append(box(1.1, h - 13, 0.5, u, 3.8, s * (d / 2 + 0.25)))
                trims.append(box(0.5, h - 13, 1.1, s * (w / 2 + 0.25), 3.8, u * d / w))
    base = box(w + 0.4, 1.2, d + 0.4, 0, -top + 0.6, 0)
    look = "brick" if style == "brick" else "self"
    trim_look = "host_pale" if style == "brick" else "host_trim"
    return [(look, wall), (trim_look, merge(*trims)), ("host_trim", base, "base")]


for style, ref in (("office", (63, 160, 63)), ("apartment", (43, 67, 43)), ("brick", (43, 66, 43)), ("shops", (43, 46, 43)), ("warehouse", (36, 26, 50))):
    entry("facade_" + style, ref, (lambda s=style, r=ref: facade_shell(r[0], r[1], r[2], s)), covers=True, smooth=30)


# ── window rows: a floor of windows on one face (the band's mesh, turned to look out) ──
def window_row(style, n, bay=BAY, band_h=2.6, band_d=0.2):
    W = n * bay
    panes, frames, extra = [], [], []
    z0 = -band_d / 2  # the wall's face (the band's centre is on it)
    for i in range(n):
        x = -W / 2 + bay * (i + 0.5)
        if style == "office":
            # floor-to-ceiling glass, mullions at the bay's edges, a spandrel at the floor
            panes.append(box(bay - 0.3, 6.6, 0.1, x, -0.2, z0 - 0.08))
            frames.append(box(0.36, 7.4, 0.42, x - bay / 2 + 0.18, -0.2, z0 - 0.21))
            frames.append(box(bay, 0.3, 0.3, x, 1.6, z0 - 0.15))
            frames.append(box(bay, 0.9, 0.36, x, -3.95, z0 - 0.18))
            if i == n - 1:
                frames.append(box(0.36, 7.4, 0.42, x + bay / 2 - 0.18, -0.2, z0 - 0.21))
        elif style == "shop":
            # a shopfront: big panes over a kick plate, a transom light above
            panes.append(box(bay - 0.5, 4.8, 0.1, x, -1.2, z0 - 0.1))
            panes.append(box(bay - 0.5, 1.2, 0.1, x, 2.1, z0 - 0.1))
            frames.append(box(0.32, 6.8, 0.42, x - bay / 2 + 0.16, -0.7, z0 - 0.21))
            frames.append(box(bay, 0.32, 0.36, x, 1.4, z0 - 0.18))
            frames.append(box(bay, 0.3, 0.36, x, 2.85, z0 - 0.18))
            frames.append(box(bay, 0.8, 0.3, x, -4.0, z0 - 0.15))
            if i == n - 1:
                frames.append(box(0.32, 6.8, 0.42, x + bay / 2 - 0.16, -0.7, z0 - 0.21))
        elif style == "brick":
            # a tall sash window under a segmental arch of stone, a stone sill
            w, h = bay * 0.48, 5.2
            panes.append(box(w - 0.3, h - 0.4, 0.1, x, 0.0, z0 - 0.06))
            frames.append(frame_ring(w, h, 0.22, 0.24, x, 0.0, z0 - 0.12))
            frames.append(box(w - 0.3, 0.16, 0.2, x, 0.3, z0 - 0.12))
            frames.append(box(0.14, h - 0.4, 0.2, x, 0.0, z0 - 0.12))
            extra.append(at(arch_slab(w + 1.1, w, 0, 0.55, 1.2, 0.36, 8), x, h / 2 - 0.15, z0 - 0.18))
            extra.append(box(0.5, 0.7, 0.42, x, h / 2 + 0.75, z0 - 0.22))
            extra.append(box(w + 0.8, 0.32, 0.65, x, -h / 2 - 0.15, z0 - 0.32))
        else:
            # apartment: a framed window with a transom, a sill; a balcony on every other one
            w, h = bay * 0.56, 4.8
            panes.append(box(w - 0.3, h - 0.3, 0.1, x, 0.1, z0 - 0.06))
            frames.append(frame_ring(w, h, 0.24, 0.26, x, 0.1, z0 - 0.13))
            frames.append(box(w - 0.3, 0.18, 0.22, x, 1.3, z0 - 0.12))
            frames.append(box(0.16, h * 0.6, 0.22, x, -0.8, z0 - 0.12))
            extra.append(box(w + 0.7, 0.3, 0.55, x, -h / 2 - 0.05, z0 - 0.27))
            extra.append(box(w + 0.5, 0.35, 0.35, x, h / 2 + 0.32, z0 - 0.18))
            if i % 2 == 1:
                # (a balcony: a slab and a railing in front of the window)
                bx = w + 1.4
                extra.append(box(bx, 0.32, 1.6, x, -h / 2 - 0.4, z0 - 0.8))
                extra.append(box(bx, 0.16, 0.12, x, -h / 2 + 1.5, z0 - 1.55))
                for k in range(7):
                    extra.append(box(0.1, 1.6, 0.1, x - bx / 2 + 0.1 + (bx - 0.2) * k / 6, -h / 2 + 0.6, z0 - 1.55))
    frame_look = {"office": "host_trim", "shop": "iron", "brick": "white", "apartment": "host_pale"}[style]
    out = [("self", merge(*panes)), (frame_look, merge(*frames), "frame")]
    if extra:
        out.append(("host_pale" if style != "apartment" else "host_trim", merge(*extra), "trim"))
    return out


WINDOW_N = (2, 3, 4, 5, 6, 8, 10, 12)
for style in ("office", "apartment", "brick", "shop"):
    items = []
    for n in WINDOW_N:
        name = f"windows_{style}_{n}"
        entry(name, (n * BAY, 2.6, 0.2), (lambda s=style, k=n: window_row(s, k)), smooth=30)
        items.append((n, name))
    variants("windows_" + style, "x", items, BAY)


# the street's shopfronts (a break's street: a pane 7.5 high the length of the shop)
def shopfront(n, bay=6.0):
    W = n * bay
    panes, frames = [], []
    for i in range(n):
        x = -W / 2 + bay * (i + 0.5)
        panes.append(box(bay - 0.4, 5.0, 0.12, x, -0.35, -0.06))
        panes.append(box(bay - 0.4, 1.2, 0.12, x, 3.05, -0.06))
        frames.append(box(0.34, 7.5, 0.5, x - bay / 2 + 0.17, 0, -0.15))
    frames.append(box(0.34, 7.5, 0.5, W / 2 - 0.17, 0, -0.15))
    frames.append(box(W, 0.34, 0.46, 0, 2.3, -0.13))
    frames.append(box(W, 0.3, 0.46, 0, 3.6, -0.13))
    frames.append(box(W, 0.9, 0.4, 0, -3.3, -0.1))
    return [("self", merge(*panes)), ("iron", merge(*frames), "frame")]


items = []
for n in (1, 2, 3, 4, 5):
    entry(f"shopfront_{n}", (n * 6.0, 7.5, 0.4), (lambda k=n: shopfront(k)), smooth=30)
    items.append((n, f"shopfront_{n}"))
variants("shopfront", "x", items, 6.0)


@role("facade_street", (24, 60, 14), smooth=30)
def facade_street():
    w, h, d = 24, 60, 14
    trims = [box(1.6, h - 2, 1.0, s * (w / 2 - 0.8), -1, -d / 2 - 0.3) for s in (-1, 1)]
    trims.append(box(w + 0.6, 1.0, 1.6, 0, h / 2 - 0.5, -d / 2 - 0.5))
    trims.append(box(w + 0.2, 0.6, 1.1, 0, h / 2 - 1.3, -d / 2 - 0.3))
    trims.append(box(w, 0.7, 0.8, 0, -h / 2 + 12.6, -d / 2 - 0.2))
    trims.append(box(w, 1.6, 0.6, 0, h / 2 + 0.8, 0))
    return [("self", box(w, h, d)), ("trim", merge(*trims))]


# ── the roof, the shopfront's pieces, signs ─────────────────────────────────────────
@role("roof_parapet", (44, 1, 44), smooth=30)
def roof_parapet():
    w, d = 44, 44
    slab = box(w, 1, d)
    par = merge(box(w, 1.6, 0.7, 0, 0.8, d / 2 - 0.35), box(w, 1.6, 0.7, 0, 0.8, -d / 2 + 0.35),
                box(0.7, 1.6, d - 1.4, w / 2 - 0.35, 0.8, 0), box(0.7, 1.6, d - 1.4, -w / 2 + 0.35, 0.8, 0))
    cope = merge(box(w + 0.3, 0.25, 1.0, 0, 1.72, d / 2 - 0.35), box(w + 0.3, 0.25, 1.0, 0, 1.72, -d / 2 + 0.35),
                 box(1.0, 0.25, d - 1.7, w / 2 - 0.35, 1.72, 0), box(1.0, 0.25, d - 1.7, -w / 2 + 0.35, 1.72, 0))
    return [("self", slab), ("host_trim", par, "parapet"), ("host_pale", cope, "coping")]


def roof_ac():
    body = box(5.6, 2.8, 5.6, 0, -0.4, 0, r=0.2)
    fan = merge(ring(1.6, 0.18, 0, 1.05, 0, seg=20), cyl(1.45, 0.12, 0, 1.0, 0, seg=20), cyl(0.3, 0.5, 0, 1.1, 0, seg=8))
    for k in range(4):
        fan = merge(fan, rot(box(2.6, 0.08, 0.5, 0, 1.08, 0), "y", 45 * k + 20))
    rails = merge(box(6, 0.3, 0.4, 0, -1.85, -2.3), box(6, 0.3, 0.4, 0, -1.85, 2.3))
    louv = merge(*[box(0.08, 0.18, 4.6, s * 2.82, -1.2 + 0.4 * k, 0) for s in (-1, 1) for k in range(5)])
    return [("self", body), ("iron", merge(fan, rails, louv), "fan")]


def roof_tank():
    tank = lathe_at([(-0.4, 1.9), (1.5, 2.0), (1.55, 2.1), (1.6, 0.0)], 16)
    hoops = merge(*[ring(2.0, 0.07, 0, y, 0, seg=20, sides=4) for y in (-0.2, 0.5, 1.2)])
    roof = lathe_at([(1.55, 2.2), (2.0, 0.05)], 16)
    legs = merge(*[box(0.3, 1.6, 0.3, sx * 1.3, -1.2, sz * 1.3) for sx in (-1, 1) for sz in (-1, 1)])
    legs = merge(legs, box(3, 0.2, 3, 0, -0.5, 0))
    return [("wood", tank), ("iron", merge(hoops, legs), "legs"), ("self", roof, "roof")]


def roof_vents():
    base = box(5, 1.2, 4, 0, -1.4, 0, r=0.15)
    pipes = merge(cyl(0.45, 3.6, -1.2, 0.2, -0.8, seg=10), cyl(0.35, 2.6, 0.4, -0.3, 0.9, seg=10), cyl(0.6, 2.2, 1.6, -0.5, -0.7, seg=12))
    caps = merge(lathe_at([(2.0, 0.5), (2.2, 0.75), (2.45, 0.05)], 10, -1.2, 0, -0.8), lathe_at([(1.0, 0.45), (1.2, 0.6), (1.35, 0.05)], 10, 0.4, 0, 0.9))
    return [("self", base), ("iron", merge(pipes, caps), "pipes")]


for k, fn in enumerate((roof_ac, roof_tank, roof_vents)):
    entry(f"roof_unit_{k + 1}", (6, 4, 6), fn)
variants("roof_unit", "hash", ["roof_unit_1", "roof_unit_2", "roof_unit_3"])


@role("sign_blade", (2.6, 26, 0.6))
def sign_blade():
    h = 26
    face = box(2.1, h - 0.6, 0.5)
    frame = merge(frame_ring(2.6, h, 0.25, 0.62), box(2.4, 0.4, 0.7, 0, h / 2 + 0.2, 0), box(2.4, 0.4, 0.7, 0, -h / 2 - 0.2, 0))
    brackets = merge(*[box(0.25, 0.25, 1.1, s * 0.8, y, 0.85) for s in (-1, 1) for y in (h / 2 - 1.5, -h / 2 + 1.5)])
    return [("self", face), ("iron", merge(frame, brackets), "frame")]


@role("sign_frame", (30, 5, 0.4), keep=True)
def sign_frame():
    w, h = 30, 5
    ring_ = merge(box(w + 0.8, 0.45, 0.7, 0, h / 2 + 0.2, 0), box(w + 0.8, 0.45, 0.7, 0, -h / 2 - 0.2, 0),
                  box(0.45, h + 0.8, 0.7, w / 2 + 0.2, 0, 0), box(0.45, h + 0.8, 0.7, -w / 2 - 0.2, 0, 0))
    stand = merge(*[cyl(0.12, 0.7, sx * (w / 2 - 1), sy * (h / 2 - 0.6), 0.55, axis="z", seg=6) for sx in (-1, 1) for sy in (-1, 1)])
    return [("chrome", ring_), ("iron", stand, "standoffs")]


@role("sign_box", (16, 2.4, 0.5))
def sign_box():
    face = box(15.4, 1.9, 0.12, 0, 0, -0.22)
    casing = merge(box(16, 2.4, 0.4, 0, 0, 0.03, r=0.1))
    return [("self", face), ("iron", casing, "casing")]


@role("awning", (18, 0.4, 4), smooth=30)
def awning():
    w = 18
    # (a slope in the Z-Y plane, run along X: high at the wall, low over the street)
    v, f = slab_xy([(2.0, 0.95), (-2.0, -0.45), (-2.0, -0.3), (2.0, 1.1)], w, 0)
    top = ([[p[2], p[1], p[0]] for p in v], [list(reversed(x)) for x in f])
    val = []
    n = 12
    pts = [(-w / 2, -0.35)]
    for i in range(n):
        x0 = -w / 2 + w * i / n
        x1 = -w / 2 + w * (i + 1) / n
        for k in range(1, 6):
            t = k / 6
            pts.append((x0 + (x1 - x0) * t, -1.25 + 0.35 * (1 - math.sin(math.pi * t))))
        pts.append((x1, -0.95 if i < n - 1 else -0.35))
    pts.append((w / 2, -0.35))
    valance = slab_xy(pts[::-1], 0.08, -2.0)
    cv, cf = slab_xy([(-2.0, -0.45), (2.0, 0.95), (2.0, 1.0), (-2.0, -0.35)], 0.06, 0)
    cheeks = merge(*[([[s * w / 2 + p[2], p[1], p[0]] for p in cv], [list(reversed(q)) for q in cf]) for s in (-1, 1)])
    stripes = []
    for i in range(0, 9):
        x = -w / 2 + w * (2 * i + 0.5) / 18
        sv, sf = slab_xy([(2.0, 1.12), (-2.0, -0.28), (-2.0, -0.26), (2.0, 1.14)], w / 18, 0)
        stripes.append(([[p[2] + x, p[1], p[0]] for p in sv], sf))
    frame = merge(tube([(-w / 2, -0.4, -2.05), (w / 2, -0.4, -2.05)], 0.1, 6), tube([(-w / 2, 1.0, 2.0), (w / 2, 1.0, 2.0)], 0.1, 6),
                  *[tube([(s * (w / 2 - 0.3), -0.4, -1.9), (s * (w / 2 - 0.3), -1.6, 1.9)], 0.08, 6) for s in (-1, 1)])
    return [("self", merge(top, valance, cheeks)), ("white", merge(*stripes), "stripes"), ("iron", frame, "frame")]


@role("door_shop", (5, 7.5, 0.3))
def door_shop():
    glass = merge(box(2.0, 6.6, 0.08, -1.15, -0.1, 0), box(2.0, 6.6, 0.08, 1.15, -0.1, 0))
    frame = merge(frame_ring(5, 7.5, 0.3, 0.36), box(0.26, 6.9, 0.34, 0, 0, 0), box(5, 0.3, 0.34, 0, 2.2, 0))
    bars = merge(cyl(0.07, 1.8, -0.45, -0.3, -0.32, seg=6), cyl(0.07, 1.8, 0.45, -0.3, -0.32, seg=6),
                 *[box(0.08, 0.08, 0.2, s * 0.45, -0.3 + d * 0.8, -0.22) for s in (-1, 1) for d in (-1, 1)])
    return [("self", glass), ("iron", frame, "frame"), ("chrome", bars, "handles")]


@role("entrance_canopy", (18, 0.4, 4), covers=True, smooth=30)
def entrance_canopy():
    slab = box(22, 0.9, 7.6, 0, 1.0, -1.8, r=0.2)
    cols = merge(*[cyl(0.42, 8.4, s * 8.4, -3.8, -4.8, seg=14) for s in (-1, 1)])
    caps = merge(*[box(1.2, 0.3, 1.2, s * 8.4, 0.45, -4.8) for s in (-1, 1)] + [box(1.4, 0.4, 1.4, s * 8.4, -8.2, -4.8) for s in (-1, 1)])
    strip = box(22.2, 0.3, 0.1, 0, 0.85, -5.65)
    soffit = box(18, 0.06, 5.4, 0, 0.53, -1.6)
    step = box(20, 0.5, 6.5, 0, -8.15, -1.6, r=0.1)
    return [("white", slab), ("chrome", merge(cols, caps), "columns"), ("blue", strip, "strip"), ("glass", soffit, "soffit"), ("concrete", step, "step")]


@role("tower_crown", (64.8, 6, 64.8), smooth=30)
def tower_crown():
    w = 64.8
    fins = []
    n = 10
    for i in range(n):
        u = -w / 2 + w * (i + 0.5) / n
        for s in (-1, 1):
            fins.append(box(0.9, 9, 2.0, u, 1.5, s * (w / 2 - 1.0)))
            fins.append(box(2.0, 9, 0.9, s * (w / 2 - 1.0), 1.5, u))
    band = merge(box(w, 1.0, w, 0, -1.6, 0), box(w - 6, 0.6, w - 6, 0, 6.3, 0))
    frame = merge(box(w + 1.2, 1.4, w + 1.2, 0, -3.0, 0), box(w + 0.4, 0.8, w + 0.4, 0, 6.3, 0))
    spire = merge(lathe_at([(-2, 4.0), (6, 2.2), (14, 1.0), (30, 0.35), (36, 0.1)], 8))
    lattice = merge(*[span((sx * 12, 6.5, sz * 12), (0, 22, 0), 0.6) for sx in (-1, 1) for sz in (-1, 1)])
    beacon = cyl(0.55, 0.9, 0, 36.2, 0, seg=10)
    return [("self", merge(*fins, band)), ("steel", merge(frame, spire, lattice), "frame"), ("red", beacon, "beacon")]


@role("screen_frame", (44, 26, 2), smooth=30)
def screen_frame():
    w, h = 44, 26
    body = box(w, h, 1.6, 0, 0, 0.2, r=0.4)
    bezel = merge(box(w, 1.1, 0.5, 0, h / 2 - 0.55, -0.95), box(w, 1.1, 0.5, 0, -h / 2 + 0.55, -0.95),
                  box(1.1, h - 2.2, 0.5, w / 2 - 0.55, 0, -0.95), box(1.1, h - 2.2, 0.5, -w / 2 + 0.55, 0, -0.95))
    ribs = merge(*[box(w - 4, 0.5, 0.5, 0, -h / 2 + 4 + 6 * k, 1.2) for k in range(4)])
    cap = box(w + 1.0, 0.8, 2.4, 0, h / 2 + 0.3, 0)
    strip = box(w - 2, 0.2, 0.1, 0, h / 2 + 0.2, -1.22)
    return [("self", merge(body, bezel, ribs, cap)), ("lamp", strip, "strip")]


@role("screen_post", (3, 14, 3))
def screen_post():
    plate = box(4.6, 0.5, 4.6, 0, -6.75, 0, r=0.1)
    bolts = merge(*[cyl(0.18, 0.4, sx * 1.8, -6.35, sz * 1.8, seg=6) for sx in (-1, 1) for sz in (-1, 1)])
    shaft = box(2.4, 12.6, 2.4, 0, -0.1, 0, r=0.35)
    top = box(3.0, 0.8, 3.0, 0, 6.6, 0, r=0.15)
    gussets = merge(*[span((s * 1.2, -6.5, 0), (s * 1.2, -4.8, 0), 0.25, 1.6) for s in (-1, 1)])
    return [("self", merge(plate, bolts, shaft, top, gussets))]


@role("fountain", (2, 22, 22), smooth=40)
def fountain():
    # (modelled standing up: the part is a cylinder on its side, its X up)
    basin = lathe_at([(-1.0, 11.0), (0.7, 11.0), (1.0, 11.35), (1.25, 11.2), (1.25, 10.3), (-0.55, 10.2), (-0.55, 0.0)], 40)
    col = lathe_at([(-0.6, 1.6), (0.2, 1.3), (1.0, 0.9), (2.6, 0.7), (3.0, 3.4), (3.4, 3.6), (3.5, 0.6), (5.2, 0.45), (5.5, 2.0), (5.8, 2.1), (5.9, 0.35), (7.2, 0.25), (7.6, 0.55), (8.2, 0.02)], 24)
    return [("self", xup(merge(basin, col)))]


@role("bench_park", (10, 1.6, 3), smooth=30)
def bench_park():
    slats = merge(*[box(9.4, 0.22, 0.5, 0, 0.62, -1.1 + 0.62 * k, r=0.06) for k in range(4)])
    back = merge(*[rot(box(9.4, 0.5, 0.18, 0, 0, 0, r=0.06), "x", -12) for _ in range(1)])
    backs = merge(*[at(back, 0, 1.7 + 0.62 * k, 1.35 + 0.12 * k) for k in range(3)])
    ends = []
    for s in (-1, 0, 1):
        x = s * 4.3
        prof = [(-1.2, -0.8), (-0.9, -0.8), (-0.6, 0.45), (1.0, 0.45), (1.1, -0.8), (1.4, -0.8), (1.3, 0.55), (1.55, 3.2), (1.35, 3.2), (1.1, 0.75), (-1.15, 0.75)]
        v, f = slab_xy([(pz, py) for (pz, py) in prof], 0.22, 0)
        ends.append(([[x + p[2], p[1], p[0]] for p in v], [list(reversed(q)) for q in f]))
        if s != 0:
            ends.append(box(0.25, 0.18, 2.2, x, 1.25, -0.1))
    return [("self", merge(slats, backs)), ("iron", merge(*ends), "frame")]


@role("curb", (110, 1.4, 0.8), smooth=30)
def curb():
    n = 30
    L = 110
    parts = []
    for i in range(n):
        x = -L / 2 + L * (i + 0.5) / n
        prof = [(-0.4, -0.7), (0.4, -0.7), (0.4, 0.7), (-0.15, 0.7), (-0.4, 0.45)]
        v, f = slab_xy([(pz, py) for (pz, py) in prof], L / n - 0.06, 0)
        parts.append(([[p[2] + x, p[1], p[0]] for p in v], [list(reversed(q)) for q in f]))
    return [("self", merge(*parts))]


# ── the street: lamps, signals, the shelter, cars, the bus ───────────────────────────
@role("lamp_street", (0.5, 16, 0.5), covers=True)
def lamp_street():
    base = lathe_at([(-8.0, 0.55), (-7.75, 0.55), (-7.6, 0.42), (-6.8, 0.34), (-6.55, 0.38), (-6.45, 0.26)], 12)
    shaft = lathe_at([(-6.5, 0.22), (7.6, 0.15)], 10)
    collars = merge(ring(0.22, 0.07, 0, 1.5, 0, seg=12, sides=4), ring(0.17, 0.06, 0, 7.4, 0, seg=12, sides=4))
    arm = tube([(0, 7.45, 0), (0, 7.85, -0.6), (0, 8.0, -1.6), (0, 7.92, -2.7), (0, 7.75, -3.3)], 0.11, 6)
    brace = tube([(0, 6.6, 0), (0, 7.3, -0.7), (0, 7.8, -1.6)], 0.06, 5)
    head = merge(blob(1.4, 0.45, 2.4, 0.45, 0.6, 14, 8), )
    head = at(head, 0, 7.65, -3.85)
    lens = box(1.0, 0.12, 1.7, 0, 7.42, -3.95, r=0.05)
    return [("self", merge(base, shaft, collars, arm, brace, head)), ("lamp", lens, "lens")]


@role("traffic_signal", (0.55, 17, 0.55), covers=True)
def traffic_signal():
    base = lathe_at([(-8.5, 0.5), (-8.2, 0.5), (-8.0, 0.32), (-7.6, 0.28)], 12)
    pole = lathe_at([(-7.6, 0.26), (8.3, 0.2)], 10)
    cap = lathe_at([(8.3, 0.24), (8.55, 0.02)], 10)
    arm = tube([(0, 8.1, 0.05), (0, 8.15, -4.5), (0, 8.1, -9.0)], 0.17, 8)
    brace = tube([(0, 6.0, 0), (0, 7.4, -2.0), (0, 8.05, -4.0)], 0.09, 6)
    hang = box(0.2, 0.5, 0.2, 0, 7.85, -8.2)
    housing = box(1.0, 3.3, 0.95, 0, 6.1, -8.2, r=0.14)
    plate = box(0.08, 3.9, 1.55, 0, 6.1, -8.2)
    visors = merge(*[box(0.5, 0.08, 0.85, s * 0.72, 6.1 + dy + 0.45, -8.2) for s in (-1, 1) for dy in (-1.05, 0, 1.05)])
    ped = merge(box(0.7, 1.0, 0.7, 0.45, -1.2, 0, r=0.06))
    name = box(0.06, 0.7, 3.4, 0, 8.65, -4.6)
    body = merge(base, pole, cap, arm, brace, hang, housing, plate, visors, ped)
    lens = lambda dy: merge(cyl(0.36, 1.12, 0, 6.1 + dy, -8.2, axis="x", seg=12))
    return [("self", body), ("unlit", lens(1.05), "top"), ("unlit", lens(0.0), "mid"), ("unlit", lens(-1.05), "bottom"), ("street_sign", name, "sign")]


alias("traffic_signal_red", "traffic_signal", {1: "red"})
alias("traffic_signal_green", "traffic_signal", {3: "green"})


@role("bus_shelter", (12, 0.5, 4.6), covers=True, smooth=30)
def bus_shelter():
    roof = merge(*[box(12.6, 0.32, 1.25, 0, 0.12 - 0.05 * k, 1.85 - 1.25 * k, r=0.08) for k in range(4)])
    posts = merge(*[box(0.26, 7.6, 0.26, sx * 6.0, -3.8, sz) for sx in (-1, 1) for sz in (-2.0, 2.0)])
    rails = merge(box(12, 0.2, 0.2, 0, -6.9, 2.0), box(12, 0.25, 0.25, 0, -0.9, 2.0), box(0.2, 0.2, 4, -6.0, -6.9, 0), box(0.2, 0.2, 4, 6.0, -6.9, 0))
    glass = merge(box(11.6, 5.6, 0.08, 0, -3.9, 2.0), box(0.08, 5.6, 2.0, -6.0, -3.9, 1.0))
    ad = box(0.12, 4.6, 1.8, 6.0, -3.9, 1.0)
    bench = merge(*[box(7.0, 0.16, 0.34, 0, -5.8, 0.95 + 0.38 * k, r=0.05) for k in range(3)])
    legs = merge(*[box(0.2, 1.5, 0.9, sx * 3.0, -6.6, 1.3) for sx in (-1, 1)])
    sign_pole = cyl(0.12, 9.0, -7.4, -2.9, -2.0, seg=8)
    sign = box(0.12, 1.6, 1.6, -7.4, 0.6, -2.0, r=0.1)
    return [("self", merge(roof, posts, rails, legs, sign_pole)), ("glass", glass, "glass"), ("screen", ad, "ad"), ("wood", bench, "bench"), ("sign_blue", sign, "sign")]


def car_shape(kind):
    """A car's body, greenhouse, trim and lamps, on the Body part (6.4 by 2.4 by 13; the ground
    is 2 below its centre, the wheels 1.2 across at z = +-4)."""
    if kind == "van":
        body = [(-6.55, 2.95, -1.0, 0.0, 1.0), (-6.3, 3.15, -1.05, 0.6, 1.0), (-5.4, 3.2, -1.05, 0.9, 0.98), (-4.2, 3.2, -1.05, 1.0, 0.97),
                (6.0, 3.2, -1.05, 1.0, 0.97), (6.5, 3.05, -1.0, 0.9, 0.97)]
        cab = [(-4.4, 3.05, 0.7, 1.0, 0.95), (-3.0, 3.0, 0.7, 3.75, 0.92), (6.2, 3.0, 0.7, 3.75, 0.92), (6.45, 2.95, 0.7, 3.5, 0.92)]
        roof = (-3.0, 6.2, 3.75)
    elif kind == "suv":
        body = [(-6.55, 2.95, -0.85, 0.2, 1.0), (-6.25, 3.15, -0.95, 0.85, 1.0), (-3.0, 3.2, -0.95, 1.25, 0.98), (5.9, 3.2, -0.95, 1.3, 0.97),
                (6.5, 3.05, -0.85, 1.1, 0.97)]
        cab = [(-3.1, 3.0, 1.0, 1.3, 0.95), (-1.4, 2.95, 1.0, 3.55, 0.9), (5.6, 2.95, 1.0, 3.55, 0.9), (6.35, 2.9, 1.0, 1.5, 0.92)]
        roof = (-1.4, 5.6, 3.55)
    elif kind == "hatch":
        body = [(-6.5, 2.85, -0.9, 0.1, 1.0), (-6.2, 3.1, -1.0, 0.45, 1.0), (-2.6, 3.15, -1.0, 0.8, 0.98), (5.4, 3.15, -1.0, 0.95, 0.97),
                (6.4, 2.95, -0.9, 0.7, 0.96)]
        cab = [(-2.6, 2.95, 0.75, 0.85, 0.95), (-0.8, 2.85, 0.75, 2.95, 0.88), (3.9, 2.85, 0.75, 2.95, 0.88), (6.05, 2.8, 0.75, 1.0, 0.92)]
        roof = (-0.8, 3.9, 2.95)
    else:  # sedan (and the police car)
        body = [(-6.5, 2.85, -0.9, 0.1, 1.0), (-6.2, 3.1, -1.0, 0.45, 1.0), (-2.4, 3.15, -1.0, 0.75, 0.98), (3.6, 3.15, -1.0, 0.85, 0.97),
                (6.2, 3.05, -1.0, 0.8, 0.97), (6.5, 2.85, -0.9, 0.45, 0.96)]
        cab = [(-2.4, 2.95, 0.7, 0.8, 0.95), (-0.7, 2.8, 0.7, 2.95, 0.86), (2.4, 2.8, 0.7, 2.95, 0.86), (4.0, 2.9, 0.7, 0.85, 0.92)]
        roof = (-0.7, 2.4, 2.95)
    paint = loft_stations(body, 0.45)
    glass = loft_stations(cab, 0.35)
    rz0, rz1, ry = roof
    rooftop = box(5.0, 0.18, rz1 - rz0 + 0.3, 0, ry + 0.02, (rz0 + rz1) / 2, r=0.08)
    pillars = merge(*[box(0.18, ry - 0.8, 0.35, s * 2.65, (ry + 0.7) / 2, rz) for s in (-1, 1) for rz in (rz0 + 0.1, (rz0 + rz1) / 2, rz1 - 0.1)])
    trim = merge(box(6.0, 0.55, 0.45, 0, -0.75, -6.45, r=0.12), box(6.0, 0.55, 0.45, 0, -0.75, 6.45, r=0.12),
                 box(3.0, 0.45, 0.08, 0, -0.1, -6.55), box(6.3, 0.3, 9.0, 0, -1.05, 0))
    for s in (-1, 1):
        for z in (-4, 4):
            trim = merge(trim, at(xaxis(lathe_at([(-0.15, 1.45), (0.15, 1.45)], 14)), s * 3.05, -0.75, z))
        trim = merge(trim, box(0.3, 0.25, 0.45, s * 3.35, 0.95, -2.0))
    lamps = merge(box(1.1, 0.35, 0.12, -2.1, 0.05, -6.5), box(1.1, 0.35, 0.12, 2.1, 0.05, -6.5))
    tails = merge(box(1.2, 0.35, 0.12, -2.1, 0.35, 6.48), box(1.2, 0.35, 0.12, 2.1, 0.35, 6.48))
    out = [("self", merge(paint, rooftop, pillars)), ("glass", glass, "glass"), ("black", trim, "trim"), ("lamp", lamps, "lamps"), ("red", tails, "tails")]
    return out


for kind in ("sedan", "hatch", "suv", "van"):
    entry("car_" + kind, (6.4, 2.4, 13), (lambda k=kind: car_shape(k)), covers=True, smooth=34)


@role("car_police", (6.4, 2.4, 13), covers=True, smooth=34)
def car_police():
    out = car_shape("sedan")
    bar = merge(box(4.0, 0.12, 0.9, 0, 3.1, 0.5), )
    red = box(1.8, 0.4, 0.8, -1.0, 3.35, 0.5, r=0.12)
    blue = box(1.8, 0.4, 0.8, 1.0, 3.35, 0.5, r=0.12)
    stripe = merge(box(0.06, 0.5, 8.6, -3.18, 0.2, 0.2), box(0.06, 0.5, 8.6, 3.18, 0.2, 0.2), box(5.6, 0.06, 2.4, 0, 0.83, -4.4))
    out[2] = ("black", merge(out[2][1], bar), "trim")
    return out + [("red", red, "beacon_red"), ("blue", blue, "beacon_blue"), ("police", stripe, "stripe")]


@role("wheel", (1, 2.4, 2.4), smooth=40)
def wheel():
    # (round the Y axis, then laid on the part, whose own X is the axle)
    tire = lathe_at([(-0.5, 0.85), (-0.45, 1.1), (-0.3, 1.2), (0.3, 1.2), (0.45, 1.1), (0.5, 0.85)], 18)
    rims = []
    for s in (-1, 1):
        rims.append(lathe_at([(s * 0.44, 0.84), (s * 0.5, 0.84), (s * 0.53, 0.3), (s * 0.56, 0.0)][:: s], 14))
        rims += [rot(box(1.3, 0.1, 0.2, 0.0, s * 0.5, 0.0), "y", 36 * k) for k in range(5)]
    return [("self", xaxis(tire)), ("chrome", xaxis(merge(*rims)), "rim")]


@role("car_wheels", (6.8, 1.5, 10), smooth=40)
def car_wheels():
    tires, rims = [], []
    for sx in (-1, 1):
        for z in (-3.6, 3.6):
            t = lathe_at([(-0.45, 0.85), (-0.4, 1.15), (-0.25, 1.25), (0.25, 1.25), (0.4, 1.15), (0.45, 0.85)], 16)
            tires.append(at(xaxis(t), sx * 2.95, 0.45, z))
            rims.append(at(xaxis(lathe_at([(-0.47, 0.0), (-0.47, 0.75), (0.47, 0.75), (0.47, 0.0)], 12)), sx * 2.95, 0.45, z))
    under = box(5.2, 0.6, 9.4, 0, 0.6, 0, r=0.2)
    return [("rubber", merge(*tires, under)), ("chrome", merge(*rims), "rims")]


@role("bus", (7, 6.6, 30), covers=True, smooth=34)
def bus():
    body = loft_stations([(-15.0, 3.3, -3.3, 2.6, 0.97), (-14.8, 3.5, -3.3, 3.2, 0.96), (14.8, 3.5, -3.3, 3.2, 0.96), (15.0, 3.3, -3.3, 2.8, 0.97)], 0.55)
    glass = merge(box(7.12, 2.3, 22.5, 0, 1.4, 1.5), box(6.2, 3.3, 0.14, 0, 0.9, -15.02, r=0.2), box(5.8, 1.6, 0.14, 0, 1.6, 15.02))
    doors = merge(box(0.14, 5.0, 2.6, 3.52, -0.6, -11.6), box(0.14, 5.0, 2.6, 3.52, -0.6, 2.0))
    trim = merge(box(7.1, 0.9, 0.5, 0, -2.9, -15.05, r=0.15), box(7.1, 0.9, 0.5, 0, -2.9, 15.05, r=0.15), box(7.2, 0.6, 26, 0, -2.9, 0),
                 box(4.2, 0.9, 6.0, 0, 3.7, 2.0, r=0.3))
    for z in (-9.5, 9.5):
        for s in (-1, 1):
            trim = merge(trim, at(xaxis(lathe_at([(-0.2, 1.85), (0.2, 1.85)], 14)), s * 3.45, -3.1, z))
    lamps = merge(box(1.2, 0.5, 0.1, -2.4, -2.3, -15.06), box(1.2, 0.5, 0.1, 2.4, -2.3, -15.06))
    tails = merge(box(0.9, 1.4, 0.1, -2.8, -1.6, 15.06), box(0.9, 1.4, 0.1, 2.8, -1.6, 15.06))
    dest = box(5.0, 0.8, 0.1, 0, 2.85, -15.06)
    return [("self", body), ("glass", merge(glass, doors), "glass"), ("black", trim, "trim"), ("lamp", lamps, "lamps"), ("red", tails, "tails"), ("amber", dest, "sign")]


# ── street furniture ──────────────────────────────────────────────────────────────
@role("hydrant", (0.9, 2.2, 0.9), covers=True, smooth=40)
def hydrant():
    body = lathe_at([(-1.1, 0.45), (-0.95, 0.45), (-0.9, 0.32), (0.35, 0.3), (0.38, 0.4), (0.55, 0.4), (0.6, 0.33), (0.85, 0.3), (1.0, 0.2), (1.05, 0.0)], 14)
    nozzles = merge(cyl(0.13, 0.4, 0.42, 0.1, 0, axis="x", seg=10), cyl(0.13, 0.4, -0.42, 0.1, 0, axis="x", seg=10), cyl(0.18, 0.36, 0, 0.0, -0.4, axis="z", seg=10))
    caps = merge(cyl(0.16, 0.1, 0.65, 0.1, 0, axis="x", seg=6), cyl(0.16, 0.1, -0.65, 0.1, 0, axis="x", seg=6), cyl(0.21, 0.1, 0, 0.0, -0.6, axis="z", seg=6),
                 cyl(0.12, 0.18, 0, 1.12, 0, seg=5))
    return [("self", merge(body, nozzles)), ("chrome", caps, "caps")]


@role("trash_bin", (1.5, 2.5, 1.5), covers=True)
def trash_bin():
    inner = cyl(0.62, 2.2, 0, -0.1, 0, seg=14)
    slats = merge(*[rot(box(0.22, 2.1, 0.08, 0, -0.1, 0.7), "y", 360 * k / 14) for k in range(14)])
    rims = merge(ring(0.7, 0.07, 0, 0.95, 0, seg=16, sides=4), ring(0.7, 0.07, 0, -1.0, 0, seg=16, sides=4))
    lid = lathe_at([(1.0, 0.78), (1.15, 0.78), (1.3, 0.6), (1.4, 0.0)], 16)
    base = cyl(0.55, 0.15, 0, -1.18, 0, seg=12)
    return [("self", merge(slats, rims, lid)), ("black", merge(inner, base), "inner")]


@role("vending_machine", (3.2, 6.2, 2.4), covers=True, smooth=30)
def vending_machine():
    cab = box(3.2, 6.2, 2.4, 0, 0, 0, r=0.18)
    screen = box(2.0, 3.6, 0.1, -0.45, 0.8, -1.22)
    shelves = merge(*[box(1.9, 0.08, 0.06, -0.45, -0.6 + 0.7 * k, -1.29) for k in range(5)])
    dark = merge(box(2.2, 0.9, 0.12, -0.3, -2.2, -1.22), box(0.6, 2.2, 0.1, 1.05, 0.8, -1.22))
    buttons = merge(*[box(0.3, 0.22, 0.08, 1.05, 1.6 - 0.36 * k, -1.29) for k in range(5)])
    header = box(3.0, 0.6, 0.1, 0, 2.75, -1.22)
    return [("self", cab), ("screen", screen, "screen"), ("black", merge(dark, shelves), "panel"), ("chrome", buttons, "buttons"), ("lamp", header, "header")]


@role("planter", (5, 2, 5), smooth=30)
def planter():
    body = box(5, 1.75, 5, 0, -0.125, 0, r=0.1)
    rim = merge(box(5.4, 0.3, 0.7, 0, 0.85, 2.35), box(5.4, 0.3, 0.7, 0, 0.85, -2.35), box(0.7, 0.3, 4.0, 2.35, 0.85, 0), box(0.7, 0.3, 4.0, -2.35, 0.85, 0))
    soil = box(4.1, 0.12, 4.1, 0, 0.8, 0)
    return [("self", merge(body, rim)), ("soil", soil, "soil")]


def foliage_ball(r, seed, lumps=7):
    parts = [blob(r * 1.5, r * 1.35, r * 1.5, 0.9, 0.9, 16, 10, 0.18, 1.8, seed)]
    for k in range(lumps):
        a = seed + k * 2.39
        y = math.sin(a * 1.7) * 0.35 * r
        d = r * 0.62
        cx, cz = math.cos(a) * d, math.sin(a) * d
        s = r * (0.72 + 0.12 * math.sin(a * 3.1))
        parts.append(at(blob(s, s * 0.9, s, 0.9, 0.9, 12, 8, 0.2, 2.2, seed + k), cx, y, cz))
    return merge(*parts)


@role("foliage", (5.8, 5.8, 5.8), smooth=60)
def foliage():
    return [("self", foliage_ball(2.0, 1.3))]


@role("shrub", (4.4, 4.4, 4.4), smooth=60)
def shrub():
    return [("self", foliage_ball(1.5, 4.1, 6))]


@role("traffic_cone", (1.1, 1.7, 1.1), smooth=40)
def traffic_cone():
    base = box(1.1, 0.14, 1.1, 0, -0.78, 0, r=0.12)
    cone = lathe_at([(-0.71, 0.42), (0.75, 0.07), (0.85, 0.0)], 14)
    bands = merge(lathe_at([(-0.2, 0.32), (0.1, 0.27)], 14), lathe_at([(0.3, 0.22), (0.5, 0.17)], 14))
    bands = scaled(bands, 1.04, 1.0, 1.04)
    return [("self", cone), ("white", bands, "bands"), ("black", base, "base")]


@role("cordon_post", (0.45, 3.2, 0.45), smooth=40)
def cordon_post():
    pole = merge(cyl(0.08, 2.9, 0, -0.05, 0, seg=10), lathe_at([(1.3, 0.14), (1.55, 0.14), (1.6, 0.1)], 12))
    base = lathe_at([(-1.6, 0.45), (-1.5, 0.45), (-1.4, 0.3), (-1.35, 0.1)], 16)
    return [("self", pole), ("black", base, "base")]


@role("cordon_belt", (0.12, 0.3, 4.6))
def cordon_belt():
    pts = []
    n = 10
    for i in range(n + 1):
        t = i / n
        pts.append((-2.3 + 4.6 * t, -0.35 * 4 * t * (1 - t)))
    top = [(z, y + 0.15) for (z, y) in pts]
    bot = [(z, y - 0.15) for (z, y) in reversed(pts)]
    v, f = slab_xy(top + bot, 0.08, 0)
    return [("self", ([[p[2], p[1], p[0]] for p in v], [list(reversed(q)) for q in f]))]


@role("tree_trunk", (5.5, 1.0, 1.0), smooth=50)
def tree_trunk():
    # (standing up; the part is a cylinder on its side, its X up)
    trunk = lathe_at([(-2.75, 0.85), (-2.5, 0.55), (-2.0, 0.45), (1.0, 0.38), (2.75, 0.3)], 10)
    v, f = trunk
    v = [[p[0] * (1 + 0.12 * noise(p[0], p[1] * 0.3, p[2], 3.0, 1.0)), p[1], p[2] * (1 + 0.12 * noise(p[0], p[1] * 0.3, p[2], 3.0, 2.0))] for p in v]
    roots = merge(*[tube([(0, -2.6, 0), (0.7 * math.cos(a), -2.72, 0.7 * math.sin(a)), (1.0 * math.cos(a), -2.75, 1.0 * math.sin(a))], 0.16, 5) for a in (0.3, 2.4, 4.4)])
    branches = merge(tube([(0, 1.2, 0), (0.6, 2.2, 0.2), (1.1, 3.2, 0.3)], 0.2, 6), tube([(0, 0.6, 0), (-0.5, 1.8, -0.4), (-0.9, 3.0, -0.6)], 0.17, 6),
                     tube([(0, 2.0, 0), (0.1, 2.9, 0.5), (0.2, 3.4, 0.9)], 0.14, 6))
    return [("self", xup(merge((v, f), roots, branches)))]


@role("shipping_container", (8, 8.5, 20), covers=True, smooth=30)
def shipping_container():
    w, h, d = 8, 8.5, 20
    core = box(w - 0.4, h - 0.4, d - 0.2)
    ribs = []
    n = 22
    for i in range(n):
        z = -d / 2 + 0.6 + (d - 1.2) * (i + 0.5) / n
        for s in (-1, 1):
            ribs.append(box(0.3, h - 1.1, 0.42, s * (w / 2 - 0.2), 0, z))
        ribs.append(box(w - 1.0, 0.22, 0.42, 0, h / 2 - 0.15, z))
    for i in range(9):
        x = -w / 2 + 0.6 + (w - 1.2) * (i + 0.5) / 9
        ribs.append(box(0.42, h - 1.1, 0.3, x, 0, -d / 2 + 0.05))
    rails = merge(box(w, 0.5, d, 0, -h / 2 + 0.25, 0), box(w, 0.4, d, 0, h / 2 - 0.2, 0, r=0.05))
    doors = merge(box(w / 2 - 0.25, h - 1.0, 0.15, -w / 4, 0, d / 2 - 0.05), box(w / 2 - 0.25, h - 1.0, 0.15, w / 4, 0, d / 2 - 0.05))
    bars = merge(*[cyl(0.1, h - 0.9, x, 0, d / 2 + 0.12, seg=6) for x in (-2.9, -1.1, 1.1, 2.9)])
    handles = merge(*[box(0.12, 0.12, 0.6, x + 0.3, -0.5, d / 2 + 0.3) for x in (-2.9, -1.1, 1.1, 2.9)])
    corners = merge(*[box(0.8, 0.8, 0.8, sx * (w / 2 - 0.4), sy * (h / 2 - 0.4), sz * (d / 2 - 0.4)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)])
    return [("self", merge(core, *ribs, rails, doors)), ("iron", merge(bars, handles, corners), "iron")]


@role("scaffold_pole", (1, 50, 1))
def scaffold_pole():
    pole = cyl(0.3, 50, seg=10)
    couplers = merge(*[box(0.8, 0.5, 0.8, 0, -25 + 2 + 6.5 * k, 0, r=0.1) for k in range(8)])
    stubs = merge(*[box(0.25, 0.25, 1.6, 0, -25 + 2 + 6.5 * k, -0.9) for k in range(8)], *[box(1.6, 0.25, 0.25, 0.9, -25 + 2 + 6.5 * k, 0) for k in range(8)])
    plate = box(1.0, 0.2, 1.0, 0, -24.9, 0)
    return [("self", merge(pole, stubs)), ("iron", merge(couplers, plate), "couplers")]


@role("crane_mast", (3, 90, 3), smooth=30)
def crane_mast():
    h = 90
    c = 1.3
    parts = [box(0.42, h, 0.42, sx * c, 0, sz * c) for sx in (-1, 1) for sz in (-1, 1)]
    step = 3.0
    n = int(h / step)
    for i in range(n):
        y0 = -h / 2 + i * step
        y1 = y0 + step
        for face in range(4):
            if face == 0:
                a, b = (-c, y0, -c), (c, y1, -c)
            elif face == 1:
                a, b = (c, y0, -c), (c, y1, c)
            elif face == 2:
                a, b = (c, y0, c), (-c, y1, c)
            else:
                a, b = (-c, y0, c), (-c, y1, -c)
            parts.append(span(a, b, 0.18))
        if i % 2 == 0:
            parts.append(box(2 * c, 0.18, 0.18, 0, y0, -c))
            parts.append(box(2 * c, 0.18, 0.18, 0, y0, c))
    return [("self", merge(*parts))]


@role("crane_jib", (70, 3, 3), smooth=30)
def crane_jib():
    L = 70
    parts = [box(L, 0.36, 0.36, 0, -1.3, -1.3), box(L, 0.36, 0.36, 0, -1.3, 1.3), box(L, 0.36, 0.36, 0, 1.3, 0)]
    n = 20
    for i in range(n):
        x0 = -L / 2 + L * i / n
        x1 = x0 + L / n
        for s in (-1, 1):
            parts.append(span((x0, -1.3, s * 1.3), (x1, 1.3, 0), 0.16))
            parts.append(span((x1, 1.3, 0), (x1, -1.3, s * 1.3), 0.16))
        parts.append(box(0.16, 0.16, 2.6, x0, -1.3, 0))
    weights = merge(*[box(2.0, 3.5, 2.4, -34 + 2.2 * k, -3.6, 0, r=0.1) for k in range(2)])
    cab = box(2.8, 2.6, 2.6, -27.0, -3.2, 2.2, r=0.2)
    cab_glass = box(2.82, 1.2, 2.0, -26.9, -2.8, 2.0)
    trolley = box(2.0, 0.8, 2.4, 14, -1.9, 0)
    cable = cyl(0.06, 22, 14, -13.3, 0, seg=5)
    hook = merge(box(1.2, 1.4, 0.8, 14, -24.8, 0, r=0.15), tube([(14, -25.5, 0), (14, -26.4, 0), (14.5, -26.8, 0), (14.9, -26.2, 0)], 0.15, 6))
    return [("self", merge(*parts)), ("concrete", weights, "weights"), ("white", cab, "cab"), ("glass", cab_glass, "glass"), ("iron", merge(trolley, cable, hook), "hook")]


@role("barrier_panel", (10, 3, 0.5), smooth=30)
def barrier_panel():
    boards = merge(box(9.6, 0.9, 0.15, 0, 0.9, 0, r=0.04), box(9.6, 0.9, 0.15, 0, -0.35, 0, r=0.04))
    stripes = []
    for y in (0.9, -0.35):
        for k in range(6):
            x = -4.4 + 1.76 * k
            v, f = slab_xy([(x - 0.3, y - 0.45), (x + 0.2, y - 0.45), (x + 0.6, y + 0.45), (x + 0.1, y + 0.45)], 0.18, 0)
            stripes.append((v, f))
    legs = []
    for s in (-1, 1):
        legs.append(span((s * 4.5, 1.5, 0), (s * 4.5, -1.5, -0.7), 0.18))
        legs.append(span((s * 4.5, 1.5, 0), (s * 4.5, -1.5, 0.7), 0.18))
    return [("self", boards), ("white", merge(*stripes), "stripes"), ("steel", merge(*legs), "legs")]


@role("subway_entrance", (16, 8, 10), smooth=30)
def subway_entrance():
    frame = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            frame.append(box(0.45, 7.6, 0.45, sx * 7.7, -0.2, sz * 4.7))
    frame += [box(16, 0.5, 0.5, 0, 3.6, sz * 4.7) for sz in (-1, 1)]
    frame += [box(0.5, 0.5, 9.5, sx * 7.7, 3.6, 0) for sx in (-1, 1)]
    frame += [box(0.25, 0.3, 9.5, x, 3.75, 0) for x in (-4, 0, 4)]
    walls = merge(box(0.6, 3.0, 9.4, -7.6, -2.5, 0), box(0.6, 3.0, 9.4, 7.6, -2.5, 0), box(16, 3.0, 0.6, 0, -2.5, 4.7))
    roof = box(15.6, 0.12, 9.6, 0, 3.75, 0)
    back = box(15.4, 4.4, 0.12, 0, 1.4, 4.7)
    pit = box(13.6, 3.9, 8.4, 0, -2.0, 0.4)
    steps = merge(*[box(10, 0.4, 1.0, 0, -0.4 - 0.75 * k, -3.9 + 1.0 * k) for k in range(5)])
    rails = merge(tube([(-7.6, -0.6, -4.7), (-7.6, -0.6, 4.6)], 0.09, 6), tube([(7.6, -0.6, -4.7), (7.6, -0.6, 4.6)], 0.09, 6))
    band = box(16.2, 0.5, 0.1, 0, 3.1, -4.98)
    return [("self", merge(*frame, walls)), ("glass", merge(roof, back), "glass"), ("black", pit, "pit"), ("concrete", steps, "steps"), ("chrome", rails, "rails"), ("green", band, "band")]


# ── the break's street: its lamps and its barriers ───────────────────────────────────
@role("lamp_post", (17, 0.9, 0.9), smooth=40)
def lamp_post():
    base = lathe_at([(-8.5, 0.75), (-8.0, 0.75), (-7.8, 0.6), (-6.6, 0.5), (-6.3, 0.62), (-6.1, 0.42)], 14)
    shaft = lathe_at([(-6.1, 0.4), (7.6, 0.3)], 12)
    flutes = merge(*[rot(box(0.1, 13, 0.12, 0, 0.7, 0.38), "y", 360 * k / 8) for k in range(8)])
    collar = merge(ring(0.38, 0.1, 0, 3.0, 0, seg=14, sides=5), lathe_at([(7.6, 0.45), (8.2, 0.4), (8.5, 0.1)], 12))
    return [("self", xup(merge(base, shaft, flutes, collar)))]


@role("lamp_arm", (0.6, 0.6, 8))
def lamp_arm():
    arm = tube([(0, -0.1, 4.0), (0, 0.15, 2.0), (0, 0.25, 0.0), (0, 0.1, -2.5), (0, -0.2, -3.9)], 0.22, 8)
    scroll = tube([(0, -0.2, 3.6), (0, -1.0, 2.8), (0, -1.1, 1.8), (0, -0.6, 1.2), (0, -0.2, 1.4)], 0.1, 6)
    hook = tube([(0, -0.2, -3.9), (0, -0.7, -4.0)], 0.1, 6)
    return [("self", merge(arm, scroll, hook))]


@role("lamp_head", (1.6, 2.08, 1.6), smooth=30)
def lamp_head():
    glass = lathe_at([(-0.9, 0.45), (0.5, 0.72), (0.75, 0.6)], 6)
    frame = merge(lathe_at([(-1.04, 0.3), (-0.9, 0.55), (-0.8, 0.5)], 6), lathe_at([(0.7, 0.82), (0.9, 0.82), (1.3, 0.25), (1.45, 0.08)], 6),
                  *[span((0.5 * math.cos(a), -0.9, 0.5 * math.sin(a)), (0.76 * math.cos(a), 0.75, 0.76 * math.sin(a)), 0.08) for a in [math.pi / 3 * k for k in range(6)]])
    return [("self", glass), ("iron", frame, "frame")]


@role("barrier_jersey", (7, 3.4, 1.2), smooth=30)
def barrier_jersey():
    prof = [(-0.6, -1.7), (0.6, -1.7), (0.6, -1.2), (0.35, -0.6), (0.3, 1.4), (0.15, 1.7), (-0.15, 1.7), (-0.3, 1.4), (-0.35, -0.6), (-0.6, -1.2)]
    v, f = slab_xy(prof, 6.6, 0)
    body = ([[p[2], p[1], p[0]] for p in v], [list(reversed(q)) for q in f])
    lugs = merge(box(0.5, 2.6, 0.5, -3.45, 0, 0, r=0.1), box(0.5, 2.6, 0.5, 3.45, 0, 0, r=0.1))
    caps = merge(*[cyl(0.22, 0.12, x, 1.74, 0, seg=10) for x in (-2, 2)])
    return [("self", merge(body, lugs)), ("white", caps, "caps")]


@role("rubble_chunk", (7.9, 3.4, 4.3), smooth=25)
def rubble_chunk():
    slabs = []
    for k, (x, y, z, rx, ry, rz, w, d) in enumerate(((-1.8, -0.4, 0.2, 18, 10, -12, 4.4, 3.2), (1.6, 0.1, -0.4, -14, 40, 20, 3.8, 2.8), (0.2, 0.9, 0.9, 30, -20, 8, 2.6, 2.0))):
        s = slab_xy([(-w / 2, -d / 2), (w / 2 * 0.9, -d / 2), (w / 2, d / 2 * 0.6), (w / 4, d / 2), (-w / 2, d / 2 * 0.8)], 0.7, 0)
        s = ([[p[0], p[2], p[1]] for p in s[0]], [list(reversed(q)) for q in s[1]])
        s = rot(rot(rot(s, "x", rx), "y", ry), "z", rz)
        slabs.append(at(s, x, y, z))
    rebar = merge(tube([(-1.0, -0.2, 0.6), (-0.4, 0.9, 1.4), (0.1, 1.6, 1.7)], 0.07, 5), tube([(1.2, 0.3, -0.6), (2.2, 1.1, -1.2)], 0.07, 5),
                  tube([(-2.4, 0.0, -0.4), (-3.1, 0.8, -1.0), (-3.3, 1.3, -0.9)], 0.06, 5))
    return [("self", merge(*slabs)), ("iron", rebar, "rebar")]


# ── the sparring hall ────────────────────────────────────────────────────────────────
@role("gym_mat", (112, 0.4, 8), smooth=40)
def gym_mat():
    n = 14
    L = 112
    pads = [box(L / n - 0.12, 0.4, 8, -L / 2 + L * (i + 0.5) / n, 0, 0, r=0.14, k=1) for i in range(n)]
    return [("self", merge(*pads))]


@role("bench_gym", (14, 0.6, 2.6), covers=True, smooth=30)
def bench_gym():
    slats = merge(*[box(14, 0.3, 0.75, 0, 0.1, -0.9 + 0.9 * k, r=0.08) for k in range(3)])
    legs = []
    for x in (-6, 6):
        legs.append(box(0.3, 1.9, 0.3, x, -1.15, -1.0))
        legs.append(box(0.3, 1.9, 0.3, x, -1.15, 1.0))
        legs.append(box(0.3, 0.25, 2.3, x, -1.9, 0))
        legs.append(box(0.3, 0.25, 2.3, x, -0.25, 0))
    legs.append(box(12.2, 0.2, 0.2, 0, -1.6, 0))
    return [("self", slats), ("steel", merge(*legs), "legs")]


@role("weapon_rack_wall", (14, 0.6, 1.4), covers=True, smooth=30)
def weapon_rack_wall():
    uprights = merge(box(0.6, 5.9, 0.7, -6.9, -1.85, -0.3, r=0.08), box(0.6, 5.9, 0.7, 6.9, -1.85, -0.3, r=0.08))
    top = box(14.2, 0.5, 1.3, 0, 0, 0, r=0.1)
    slots = merge(*[box(0.6, 0.55, 0.9, x * 2.6, 0.02, 0.2) for x in (-2.5, -1.5, -0.5, 0.5, 1.5, 2.5)])
    low = box(14.2, 0.5, 1.6, 0, -3.3, 0, r=0.1)
    cups = merge(*[cyl(0.3, 0.3, x * 2.6, -2.95, 0.1, seg=8) for x in range(-2, 3)])
    # (the hall's wall is behind it, at -Z; the practice swords stand in front)
    back = box(14.2, 4.6, 0.2, 0, -1.5, -0.75)
    brackets = merge(*[box(0.3, 0.6, 0.5, x, -1.0, -0.75) for x in (-6.9, 6.9)])
    return [("self", merge(uprights, top, low, back)), ("dark", merge(slots, cups), "slots"), ("iron", brackets, "brackets")]


@role("practice_sword", (0.35, 6, 0.9), smooth=40)
def practice_sword():
    blade = lathe_at([(-1.0, 0.16), (2.6, 0.15), (2.9, 0.06), (3.0, 0.0)], 6)
    blade = scaled(blade, 1.0, 1.0, 2.6)
    guard = cyl(0.42, 0.14, 0, -1.1, 0, seg=10)
    grip = lathe_at([(-3.0, 0.17), (-1.2, 0.16)], 6)
    return [("self", merge(blade)), ("black", merge(guard, grip), "grip")]


@role("lamp_shade", (4, 1, 4), smooth=40)
def lamp_shade():
    shade = lathe_at([(-0.5, 2.0), (-0.42, 2.0), (0.1, 1.2), (0.4, 0.5), (0.5, 0.3), (0.6, 0.0)], 20)
    rim = ring(1.98, 0.06, 0, -0.48, 0, seg=20, sides=4)
    return [("self", merge(shade, rim))]


@role("truss_steel", (120, 2, 1.4), smooth=30)
def truss_steel():
    L = 120
    parts = [box(L, 0.3, 1.2, 0, 0.85, 0), box(L, 0.3, 1.2, 0, -0.85, 0)]
    n = 40
    for i in range(n):
        x0 = -L / 2 + L * i / n
        x1 = x0 + L / n
        if i % 2 == 0:
            parts.append(span((x0, -0.7, 0), (x1, 0.7, 0), 0.2, 0.6))
        else:
            parts.append(span((x0, 0.7, 0), (x1, -0.7, 0), 0.2, 0.6))
    return [("self", merge(*parts))]


@role("mullion_steel", (1, 17, 1.4))
def mullion_steel():
    return [("self", merge(box(1.0, 17, 0.22, 0, 0, -0.59), box(1.0, 17, 0.22, 0, 0, 0.59), box(0.26, 17, 1.0), box(1.2, 0.3, 1.6, 0, -8.35, 0)))]


@role("scoreboard_frame", (27.4, 10.4, 0.4), smooth=30)
def scoreboard_frame():
    w, h = 27.4, 10.4
    ring_ = merge(box(w, 0.7, 1.1, 0, h / 2 - 0.35, -0.3), box(w, 0.7, 1.1, 0, -h / 2 + 0.35, -0.3),
                  box(0.7, h - 1.4, 1.1, w / 2 - 0.35, 0, -0.3), box(0.7, h - 1.4, 1.1, -w / 2 + 0.35, 0, -0.3))
    back = box(w, h, 0.3, 0, 0, 0.1)
    cap = box(w + 0.6, 0.5, 1.6, 0, h / 2 + 0.25, -0.4, r=0.1)
    grilles = merge(*[box(0.08, h - 2.4, 0.05, s * (w / 2 - 0.35), 0, -0.86) for s in (-1, 1)])
    return [("self", merge(ring_, back, cap)), ("black", grilles, "grilles")]


from kit import cone  # noqa: E402  (a cone along an axis)
from world_geo import remap  # noqa: E402


# ── a street after a Dungeon Break (server/HunterLive/Events: E.wreck) and a shop shut against it
# (Map.closeShops): scorch marks, snapped lamp posts, a wrecked car, the barrier tape, a shutter ──
@role("scorch_mark", (0.1, 10, 9), smooth=30)
def scorch_mark():
    # a burnt blot on the road (the part is a flat cylinder, X up): a ragged edge, soot streaks
    # flung out from it, the middle a little raised where the tar bubbled
    n = 40
    rim = []
    for i in range(n):
        a = 2 * math.pi * i / n
        r = 4.6 * (1 + 0.16 * math.sin(a * 5 + 0.7) + 0.08 * math.sin(a * 11 + 2.1) + 0.05 * math.sin(a * 17))
        rim.append((r * math.cos(a), r * math.sin(a)))
    rows = [[[p[0] * k, h, p[1] * k] for p in rim] for (k, h) in ((1.0, -0.05), (0.98, 0.0), (0.6, 0.03), (0.25, 0.05))]
    blot = loft(rows, True, True)
    streaks = []
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.4
        r0, r1 = 3.6, 5.6 + 0.5 * math.sin(k * 2.3)
        tri = [(r0 * math.cos(a - 0.12), r0 * math.sin(a - 0.12)), (r1 * math.cos(a), r1 * math.sin(a)), (r0 * math.cos(a + 0.12), r0 * math.sin(a + 0.12))]
        s = prism(tri, -0.05, 0.0)
        streaks.append(([[p[0], p[2], p[1]] for p in s[0]], [list(reversed(q)) for q in s[1]]))
    return [("self", xup(merge(blot, *streaks)))]


@role("lamp_stump", (0.6, 3.2, 0.6), smooth=35)
def lamp_stump():
    # a lamp post snapped off: its foot and flange bolted down, the shaft torn off in points, two
    # wires hanging out of it
    foot = lathe_at([(-1.6, 0.62), (-1.45, 0.62), (-1.35, 0.45), (-1.0, 0.34), (-0.7, 0.3)], 14)
    shaft = lathe_at([(-0.7, 0.3), (0.9, 0.29)], 12)
    teeth = merge(*[at(rot(cone(0.13, 0.7 + 0.25 * math.sin(k * 2.1), 5, "y"), "z", 8 * math.sin(k)), 0.24 * math.cos(a), 1.2, 0.24 * math.sin(a)) for k, a in enumerate([2 * math.pi * j / 7 for j in range(7)])])
    bolts = merge(*[cyl(0.07, 0.12, 0.48 * math.cos(a), -1.36, 0.48 * math.sin(a), seg=6) for a in [math.pi / 4 + math.pi / 2 * k for k in range(4)]])
    wires = merge(tube([(0.05, 1.1, 0.0), (0.25, 1.6, 0.1), (0.45, 1.4, 0.3), (0.6, 0.9, 0.4)], 0.04, 5), tube([(-0.05, 1.1, 0.05), (-0.2, 1.7, -0.1), (-0.35, 1.5, -0.3)], 0.04, 5))
    return [("self", merge(foot, shaft, teeth)), ("iron", bolts, "bolts"), ("black", wires, "wires")]


@role("lamp_fallen", (0.5, 0.5, 13), smooth=35)
def lamp_fallen():
    # the rest of the post lying in the road (along Z): torn at its foot end (-Z), kinked where it
    # hit, its arm's bracket at the top end (+Z)
    def at_z(z):
        bend = 0.18 * max(0.0, 1 - abs(z - 1.5) / 3.0)
        return 0.0, -bend

    rings = []
    for i in range(14):
        z = -6.5 + 13 * i / 13
        dx, dy = at_z(z)
        r = 0.25 - 0.04 * (z + 6.5) / 13
        rings.append([[dx + r * math.cos(a), dy + r * math.sin(a), z] for a in [2 * math.pi * k / 10 for k in range(10)]])
    pole = loft(rings, False, True)
    torn = merge(*[at(rot(cone(0.1, 0.45, 5, "y"), "x", -90), 0.18 * math.cos(a), 0.18 * math.sin(a), -6.6) for a in [2 * math.pi * j / 5 for j in range(5)]])
    collar = ring(0.27, 0.07, 0, 0, 3.0, axis="z", seg=12, sides=4)
    bracket = merge(box(0.18, 0.7, 0.18, 0, 0.35, 6.1), box(0.14, 0.14, 0.8, 0, 0.7, 5.8))
    return [("self", merge(pole, torn, collar)), ("iron", bracket, "bracket")]


@role("car_wreck", (6.4, 2.2, 13), covers=True, smooth=30)
def car_wreck():
    # a wrecked sedan: its body crumpled and its panels dented, the roof pushed in, the windows
    # dark and broken, the bonnet bent up, a bumper hanging (its cabin and its bonnet, as parts,
    # stand in for it without the kit: WorldCover)
    body = blob(6.2, 2.1, 12.8, 0.25, 0.3, 24, 14, amp=0.07, freq=1.4, seed=3.1)
    body = remap(body, lambda x, y, z: (x * (1 - 0.06 * math.exp(-((z - 2.0) / 1.6) ** 2) * (1 if x > 0 else 0)), y - 0.25 * math.exp(-((z + 4.5) / 1.8) ** 2) * (1 if y > 0 else 0), z))
    cabin = blob(5.3, 1.25, 6.2, 0.3, 0.35, 16, 10, amp=0.1, freq=1.6, seed=1.7)
    cabin = remap(cabin, lambda x, y, z: (x, y - 0.35 * math.exp(-((x - 0.8) / 1.6) ** 2 - (z / 2.4) ** 2) * (1 if y > 0 else 0), z))
    cabin = at(cabin, 0, 1.6, 0.8)
    roof = at(blob(5.0, 0.22, 5.2, 0.3, 0.3, 12, 6, amp=0.15, freq=1.4, seed=4.2), 0, 2.2, 0.8)
    bonnet = at(rot(box(5.8, 0.25, 3.4, r=0.1), "x", 24), 0, 1.35, -5.0)
    bumper = merge(at(rot(box(6.0, 0.5, 0.4, r=0.12), "z", 14), 0.2, -0.55, -6.55), box(6.0, 0.5, 0.4, 0, -0.5, 6.55, r=0.12))
    lamps = merge(box(1.1, 0.4, 0.2, -2.2, 0.1, -6.45, r=0.05), box(1.1, 0.4, 0.2, 2.2, 0.1, -6.45, r=0.05))
    return [("self", merge(body, roof, bonnet)), ("window", cabin, "glass"), ("iron", bumper, "bumpers"), ("unlit", lamps, "lamps")]


@role("tape_barrier", (0.08, 0.5, 48), smooth=30)
def tape_barrier():
    # barrier tape strung between two posts (along Z): sagging, twisting a little, a black chevron
    # printed every couple of studs
    n = 48
    top, bot = [], []
    for i in range(n + 1):
        t = i / n
        z = -24 + 48 * t
        sag = -0.9 * 4 * t * (1 - t)
        tw = 0.05 * math.sin(t * math.pi * 6)
        top.append((z, sag + 0.25, tw))
        bot.append((z, sag - 0.25, -tw))
    v, f = [], []
    for i in range(n + 1):
        for (z, y, x) in (top[i], bot[i]):
            v.append([x - 0.03, y, z])
            v.append([x + 0.03, y, z])
    for i in range(n):
        a, b = 4 * i, 4 * (i + 1)
        f += [[a + 0, b + 0, b + 2, a + 2], [a + 1, a + 3, b + 3, b + 1], [a + 0, a + 1, b + 1, b + 0], [a + 2, b + 2, b + 3, a + 3]]
    f += [[0, 2, 3, 1], [4 * n, 4 * n + 1, 4 * n + 3, 4 * n + 2]]
    ribbon = (v, f)
    marks = []
    for k in range(20):
        t = (k + 0.5) / 20
        z = -24 + 48 * t
        sag = -0.9 * 4 * t * (1 - t)
        for s in (-1, 1):
            marks.append(at(rot(box(0.1, 0.12, 0.9), "x", 35), s * 0.04, sag, z))
    return [("self", ribbon), ("black", merge(*marks), "chevrons")]


@role("shutter_roll", (6.4, 8.2, 0.35), smooth=30)
def shutter_roll():
    # a roller shutter pulled down over a shop door: ribbed slats, the guides either side, the
    # drum's box over it and a bar at its foot with a handle
    slats = merge(*[box(6.0, 0.34, 0.12, 0, -3.7 + 0.4 * k, 0.0 + (0.04 if k % 2 else 0.0)) for k in range(19)])
    guides = merge(box(0.22, 8.2, 0.4, -3.1, -0.1, 0.0), box(0.22, 8.2, 0.4, 3.1, -0.1, 0.0))
    drum = box(6.6, 0.9, 0.7, 0, 3.85, 0.1, r=0.12)
    foot = box(6.0, 0.28, 0.26, 0, -3.95, -0.02, r=0.06)
    handle = merge(box(0.9, 0.12, 0.12, 0, -3.7, -0.24), box(0.1, 0.12, 0.22, -0.4, -3.7, -0.14), box(0.1, 0.12, 0.22, 0.4, -3.7, -0.14))
    return [("self", slats), ("trim", merge(guides, drum, foot), "frame"), ("iron", handle, "handle")]
