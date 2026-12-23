"""
WORN OVER THE HAIR AND THE CLOTHES: hats with a brim (over the short cut hair_hat), crowns and
circlets, headphones, glasses and masks, what's pinned in the hair, scarves and tags, and all that's
carried on the back. The hair stands out to about 0.80 round the head and 0.86 over it; the face is
at 0.625. Slots: main, trim, metal, leather, glow, dark, glass, white.
"""
from parts import *
from piece import piece
from p_hats import h_, ring_rows, SD, CUA, HR
from p_lines import cloth, hoop, shard, leaf, blade, beads
from p_star import ball, disc


def b_(name, limb="torso", **kw):
    kw.setdefault("group", "b_" + name)
    return piece("b_" + name, limb, **kw)


def rnd(r):
    """S(u, v) round the head at radius r: u studs from the face's middle toward +X"""
    return lambda u, v, off=0.0: V((r + off) * math.sin(u / r), v, -(r + off) * math.cos(u / r))


def arc(r, y, a0, a1, n=13, dip=0.0, lift=0.0):
    """a path round the head from a0 to a1 degrees (0 the face); dip: its middle lower; lift: its
    ends higher"""
    out = []
    for a in np.linspace(a0, a1, n):
        k = 1 - min(1.0, abs(a) / 26)
        out.append((r * math.sin(math.radians(a)), y - dip * k + lift * (abs(a) / 90) ** 2, -r * math.cos(math.radians(a))))
    return out


def hold(m, a, r, y, tilt=0.0):
    """a thing made at 0 facing the front, set on the head's side at a degrees"""
    if tilt:
        m.rot("x", tilt)
    return m.move(0, 0, -r).rot("y", -a).move(0, y, 0)


def plate(poly, t=0.05, b=0.018, z=0.0, **kw):
    """an outline as a small plate facing the front, at the origin"""
    return sheet(poly, FRONT(z), t=t, b=b, back=True, **kw)


def circle(r, n=12):
    return [(r * math.cos(a), r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]


# ══ HATS ══════════════════════════════════════════════════════════════════════
@h_("bandana")
def _(p):
    p.add(ring_rows([(0.89, 0.10), (0.83, 0.38), (0.68, 0.64), (0.46, 0.785), (0.24, 0.825), (0.22, 0.78, "e")], bottom=False), "main", flat=0.9)
    p.add(tube(arc(0.835, 0.27, -180, 172, 22), 0.045, 5, closed=True), "trim", flat=0.95)
    for a in range(-150, 180, 60):
        for y, r in ((0.42, 0.815), (0.64, 0.69)):
            p.add(sheet(at(star4(0.06, 0.06, 0.4), (a + (30 if y > 0.5 else 0)) * math.pi / 180 * r, y), rnd(r), t=0.03, b=0.008), "trim")
    p.add(ball((0, 0.28, 0.82), 0.12), "main")
    for s in (-1, 1):
        S = free(lambda u, v, s=s: (s * (0.05 + 0.34 * v) + u, 0.26 - 0.75 * v, 0.86 + 0.10 * math.sin(v * 5) + 0.10 * v))
        cloth(p, [(-0.07, 0), (0.07, 0), (0.13, 0.9), (0.0, 1.0), (-0.12, 0.84)], S, "main", "trim", 0.03, cv=3)


@h_("beret")
def _(p):
    m = ring_rows([(0.86, 0.10), (0.84, 0.45), (0.74, 0.86), (0.60, 0.99), (0.46, 0.90), (0.38, 0.76), (0.36, 0.74, "e")], bottom=False)
    m.map(lambda q: V(q[0] - 0.13 * max(0, q[1] - 0.36) / 0.4, q[1] - 0.20 * (q[0] + 0.2) * max(0, q[1] - 0.36) / 0.4 * -1.0 - 0.05 * max(0, -q[0]), q[2]))
    p.add(m, "main", flat=0.9)
    p.add(ring_rows([(0.42, 0.76), (0.42, 0.79, "e"), (0.27, 0.785), (0.26, 0.74, "e")], top=False, bottom=False), "trim", flat=0.9)
    p.add(tube([(-0.16, 0.84, 0), (-0.19, 0.97, 0.01)], 0.035, 5), "trim")
    p.add(hold(plate(star4(0.09, 0.09, 0.35), 0.03, 0.01), 34, 0.80, 0.35), "metal")


@h_("gat")
def _(p):
    """a scholar's hat: a wide thin brim, a tall crown, a string of beads"""
    p.add(ring_rows([(1.14, 0.30), (1.13, 0.50), (1.09, 0.54, "e"), (0.44, 0.63), (0.42, 0.66)], bottom=False), "main", flat=0.92)
    p.add(ring_rows([(0.50, 0.645), (0.50, 0.675, "e"), (0.43, 0.68), (0.43, 0.64, "e")], top=False, bottom=False), "trim")
    p.add(ring_rows([(0.44, 0.55), (0.43, 1.0), (0.385, 1.42), (0.365, 1.44, "e"), (0.345, 1.42, "e"), (0.385, 1.0), (0.38, 0.72, "e")], top=False, bottom=False), "main", flat=0.86)
    p.add(tube([(1.41 * math.sin(a), 0.366, -1.41 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)], 0.028, 4, closed=True), "trim")
    for s in (-1, 1):
        p.add(beads([(s * 0.78, 0.36, -0.10), (s * 0.80, 0.0, -0.22), (s * 0.66, -0.42, -0.40), (s * 0.34, -0.74, -0.62), (s * 0.10, -0.98, -0.72)], 0.042, 13), "metal", flat=0.95)


@h_("sedge")
def _(p):
    """a wanderer's straw hat: a wide shallow cone, its ribs, its cord"""
    R = [(0.98, 0.06), (0.90, 0.20), (0.66, 0.70), (0.42, 1.18), (0.30, 1.40)]
    p.add(ring_rows(R + [(0.27, 1.39, "e"), (0.36, 1.18), (0.56, 0.70), (0.60, 0.62, "e")], bottom=False), "main", flat=0.92)
    f = lambda t: [float(x) for x in keys([(1 - (y - 0.30) / 0.68, y, r) for y, r in R], t)]
    for i in range(16):
        a = 2 * math.pi * i / 16
        P = [((r + 0.012) * math.sin(a), y + 0.014, -(r + 0.012) * math.cos(a)) for y, r in (f(t) for t in (0.06, 0.4, 0.7, 1.0))]
        p.add(tube(P, 0.017, 4), "trim", flat=0.9)
    for t in (0.42, 0.72, 0.99):
        y, r = f(t)
        p.add(tube([((r + 0.01) * math.sin(a), y + 0.012, -(r + 0.01) * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 24, endpoint=False)], 0.024, 4, closed=True), "trim", flat=0.95)
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.74, 0.34, -0.12), (s * 0.72, -0.10, -0.26), (s * 0.42, -0.60, -0.50), (0, -0.70, -0.62)], 3), 0.03, 5), "leather")


def brim(r0, r1, y, wave=0.0, droop=0.0, up=0.0, n=20, t=0.05):
    def fn(u, v):
        a = 2 * math.pi * u
        r = lerp(r0, r1 * (1 + 0.05 * math.sin(3 * a + 1)), v)
        return (r * math.sin(a), y + v * v * (wave * math.sin(2 * a + 0.6) - droop + up * math.cos(a) ** 2), -r * math.cos(a))
    return grid(fn, n, 3, t=t, wrap=True)


@h_("witch")
def _(p):
    """the mage's hat: a wide soft brim, a tall crown that folds over"""
    p.add(brim(0.60, 1.36, 0.34, 0.09, 0.05), "main", flat=0.92)
    rows = [(0.34, 0.76, 0, 0), (0.62, 0.70, 0, 0.02), (0.95, 0.54, -0.02, 0.06), (1.25, 0.40, -0.05, 0.16), (1.42, 0.31, -0.02, 0.34), (1.44, 0.22, 0.05, 0.56), (1.33, 0.11, 0.12, 0.74), (1.24, 0.03, 0.15, 0.82)]
    P = [(x, y, z) for y, r, x, z in rows]
    p.add(tube(P, 1.0, 14, radii=[r for _, r, _, _ in rows]), "main", flat=0.86)
    p.add(ring_rows([(0.56, 0.735), (0.56, 0.775, "e"), (0.37, 0.80), (0.36, 0.75, "e")], top=False, bottom=False), "leather", flat=0.95)
    p.add(hold(buckle(0.26, 0.22, 0.06, 0.05), 0, 0.80, 0.465), "metal")
    p.add(tube([(1.355 * (1 + 0.05 * math.sin(3 * a + 1)) * math.sin(a), 0.315 + 0.09 * math.sin(2 * a + 0.6) - 0.05 + 0.03, -1.355 * (1 + 0.05 * math.sin(3 * a + 1)) * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)], 0.032, 4, closed=True), "trim")


@h_("pointed")
def _(p):
    """a tall straight wizard's hat, a star at the brow, rings round it"""
    p.add(brim(0.60, 1.10, 0.34, 0.0, 0.0, -0.06), "main", flat=0.92)
    f = lambda y: 0.76 * (1 - (y - 0.34) / 1.62) ** 0.92
    ys = [0.34, 0.6, 0.95, 1.3, 1.6, 1.84, 1.95]
    p.add(tube([(0, y, 0.05 * (y - 0.34)) for y in ys], 1.0, 12, radii=[max(0.02, f(y)) for y in ys]), "main", flat=0.86)
    for y, w in ((0.42, 0.05), (0.86, 0.026), (1.26, 0.022)):
        r = f(y) + 0.015
        p.add(tube([(r * math.sin(a), y, -r * math.cos(a) + 0.05 * (y - 0.34)) for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)], w, 5, closed=True), "trim", flat=0.95)
    p.add(hold(plate(star4(0.17, 0.24, 0.26), 0.05, 0.03), 0, f(0.64) + 0.0, 0.66, -22), "glow")
    for a, y in ((55, 1.02), (-70, 0.7), (150, 0.8), (-140, 1.1)):
        p.add(hold(plate(star4(0.06, 0.09, 0.3), 0.03, 0.012), a, f(y), y, -22), "trim")
    p.add(ball((0, 1.99, 0.08), 0.07, n=6), "metal")


@h_("mitre")
def _(p):
    """two tall pointed boards, a cross on each, ribbons down the back"""
    p.add(ring_rows([(0.44, 0.735), (0.44, 0.78, "e"), (0.27, 0.78), (0.26, 0.74, "e")], top=False, bottom=False), "trim", flat=0.95)
    q = [(-0.84, 0.40), (0.84, 0.40), (0.92, 0.86), (0.52, 1.36), (0.0, 1.74), (-0.52, 1.36), (-0.92, 0.86)]
    for s in (1, -1):
        def S(u, v, off=0.0, s=s):
            k = max(0.0, (v - 0.4) / 1.34)
            a = u / 0.76
            r = 0.75 - 0.10 * k + off
            return V(r * math.sin(a) * (1 + 0.12 * k), v, -s * (r * math.cos(a) * (1 - 0.55 * k) + 0.10 * k))
        cu, cv = [-0.6, -0.3, 0, 0.3, 0.6], [0.7, 1.05]
        p.add(sheet(q, S, t=0.05, b=0.02, cu=cu, cv=cv, back=True), "main", flat=0.92)
        p.add(border(q, S, w=0.07, t=0.03, b=0.01, off=0.047, cu=cu, cv=cv), "trim")
        c = [(-0.055, 0.34), (0.055, 0.34), (0.055, 0.12), (0.20, 0.12), (0.20, 0.0), (0.055, 0.0), (0.055, -0.34), (-0.055, -0.34), (-0.055, 0.0), (-0.20, 0.0), (-0.20, 0.12), (-0.055, 0.12)]
        p.add(sheet(at(c, 0, 0.98), S, t=0.035, b=0.012, off=0.045), "trim")
    for s in (-1, 1):
        S = free(lambda u, v, s=s: (s * (0.20 + 0.10 * v) + u, 0.34 - v, 0.80 + 0.07 * v))
        cloth(p, [(-0.09, 0), (0.09, 0), (0.12, 1.1), (-0.12, 1.1)], S, "main", "trim", 0.03, cv=3)


@h_("veil", sway=None)
def _(p):
    """a white veil from a gold band down the back"""
    p.add(ring_rows([(0.88, 0.08), (0.85, 0.36), (0.74, 0.62), (0.54, 0.80), (0.34, 0.85), (0.33, 0.80, "e")], bottom=False), "main", flat=0.93)

    def fn(u, v):
        a = math.radians(lerp(58, 302, u))
        f = 0.05 * math.sin(u * 26) * v
        r = 0.84 + 0.20 * v + f
        y = lerp(0.36, -0.95 - 0.25 * math.sin(math.pi * u), v)
        return (r * math.sin(a), y, -r * math.cos(a) + 0.10 * v)
    p.add(grid(fn, 22, 4, t=0.035), "main", flat=0.9)
    p.add(tube([fn(i / 22, 0.985) for i in range(23)], 0.028, 4), "trim")
    p.add(tube(arc(0.86, 0.37, -180, 164, 22, dip=0.05), 0.045, 5, closed=True), "trim", flat=0.98)
    p.add(hold(gem((0, 0, 0), 0.09, 0.12, 0.07, turn=0), 0, 0.88, 0.34), "glow")


@h_("ballcap")
def _(p):
    p.add(ring_rows([(0.84, 0.06), (0.80, 0.34), (0.68, 0.63), (0.46, 0.80), (0.27, 0.845), (0.25, 0.80, "e")], bottom=False), "main", flat=0.9)
    S = lambda u, v, off=0.0: V(0.84 * math.sin(u / 0.84) * (1 + 0.10 * v), 0.33 - 0.08 * (u / 0.6) ** 2 - 0.10 * v + off, -(0.80 * math.cos(u / 0.84) + v))
    q = [(-0.60, 0.02), (0.60, 0.02), (0.58, 0.30), (0.36, 0.52), (0.0, 0.58), (-0.36, 0.52), (-0.58, 0.30)]
    p.add(sheet(q, S, t=0.05, b=0.02, cu=[-0.4, -0.2, 0, 0.2, 0.4], cv=[0.3], back=True), "trim", flat=0.95)
    for a in range(0, 360, 60):
        P = [(r * math.sin(math.radians(a)), y, -r * math.cos(math.radians(a))) for y, r in ((0.845, 0.05), (0.80, 0.345), (0.68, 0.638), (0.46, 0.806), (0.28, 0.85))]
        p.add(tube(P, 0.012, 4), "main", flat=0.7)
    p.add(ball((0, 0.86, 0), 0.05, 0.7, 6), "trim")
    p.add(hold(plate(star4(0.14, 0.14, 0.34), 0.035, 0.012), 0, 0.775, 0.54, -18), "metal")


@h_("beanie")
def _(p):
    m = ring_rows([(0.94, 0.10), (0.90, 0.34), (0.76, 0.60), (0.56, 0.75), (0.36, 0.79)], bottom=False)
    p.add(m, "main", flat=0.9)
    for i in range(22):
        a = 2 * math.pi * i / 22
        P = [(r * math.sin(a), y, -r * math.cos(a)) for y, r in ((0.90, 0.35), (0.76, 0.61), (0.56, 0.76), (0.40, 0.79))]
        p.add(tube(P, 0.030, 4), "main", flat=0.98)
    p.add(ring_rows([(0.46, 0.79), (0.45, 0.845, "e"), (0.36, 0.86), (0.27, 0.85), (0.25, 0.79, "e")], top=False, bottom=False), "trim", flat=0.92)
    p.add(ball((0, 1.02, 0), 0.17), "trim", flat=0.95)


# ══ CROWNS AND CIRCLETS ═══════════════════════════════════════════════════════
@h_("circlet")
def _(p):
    p.add(tube(arc(0.885, 0.40, -86, 86, 15, dip=0.09), 0.042, 6), "metal", flat=0.95)
    p.add(hold(gem((0, 0, 0), 0.085, 0.13, 0.07, turn=0), 0, 0.875, 0.27), "glow")
    for a in (-22, 22):
        p.add(hold(gem((0, 0, 0), 0.045, 0.045, 0.04, 6), a, 0.875, 0.375), "metal")


@h_("tiara")
def _(p):
    p.add(tube(arc(0.85, 0.40, -92, 92, 15), 0.036, 6), "metal")
    for a, h in ((0, 0.42), (-15, 0.30), (15, 0.30), (-29, 0.20), (29, 0.20), (-42, 0.12), (42, 0.12)):
        p.add(hold(plate([(-0.075, 0), (0.075, 0), (0.05, h * 0.6), (0, h), (-0.05, h * 0.6)], 0.045, 0.02), a, 0.84, 0.40, -6), "metal", flat=0.95)
        p.add(hold(gem((0, 0, 0), 0.03, 0.05, 0.03, turn=0), a, 0.885, 0.40 + h * 0.45), "glow")


@h_("ornate")
def _(p):
    """a wrought circlet: two bands, a great stone, a wing of leaves each side"""
    p.add(tube(arc(0.885, 0.44, -96, 96, 17, dip=0.05), 0.036, 6), "metal")
    p.add(tube(arc(0.885, 0.34, -80, 80, 15, dip=0.06), 0.028, 5), "metal")
    p.add(hold(gem((0, 0, 0), 0.12, 0.17, 0.09, turn=0), 0, 0.885, 0.40), "glow")
    p.add(hold(border(spear(0.17, 0.23), FRONT(0), w=0.035, t=0.05, b=0.012, back=True), 0, 0.86, 0.40), "metal")
    for s in (-1, 1):
        for k, (a, L, d) in enumerate(((18, 0.30, 38), (29, 0.27, 52), (40, 0.22, 64))):
            m = plate(leaf(0.062, L), 0.04, 0.018).rot("z", -s * d)
            p.add(hold(m, s * a * 0.8, 0.88, 0.46), "metal", flat=0.95)


@h_("leaves")
def _(p):
    """a wreath of green leaves with a gold stem"""
    p.add(tube(arc(0.845, 0.40, -128, 128, 19), 0.03, 5), "metal")
    for i, a in enumerate(range(-120, 121, 20)):
        s = -1 if a < 0 else 1
        for k in (0, 1):
            m = plate(leaf(0.085, 0.34), 0.045, 0.02, puff=0.02).rot("z", -s * (46 if k else 118) if a else (30 if k else -30))
            p.add(hold(m, a, 0.865 + 0.02 * k, 0.40), "main" if (i + k) % 2 else "trim", flat=0.94)
    p.add(hold(gem((0, 0, 0), 0.07, 0.10, 0.06, turn=0), 0, 0.90, 0.40), "glow")


def crown_ring(p, y, r, h, n, slot="metal", points=None, lean=0.04):
    p.add(ring_rows([(y + h, r + lean), (y + h, r + lean + 0.05, "e"), (y, r + 0.06), (y - 0.02, r + 0.02, "e")], top=False, bottom=False), slot, flat=0.9)
    p.add(ring_rows([(y + h, r + lean), (y, r)], top=False, bottom=False).flip(), slot, flat=0.6)
    for yy, w in ((y + 0.02, 0.035), (y + h - 0.02, 0.028)):
        rr = r + 0.06 - (yy - y) * 0.05
        p.add(tube([(rr * math.sin(a), yy, -rr * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)], w, 5, closed=True), slot)


@h_("king")
def _(p):
    """a raid king's crown: eight points, a stone under each"""
    y, r, h = 0.70, 0.66, 0.17
    crown_ring(p, y, r, h, 8)
    for i in range(8):
        a = 45 * i
        L = 0.42 if i % 2 == 0 else 0.26
        p.add(hold(plate([(-0.17, 0), (0.17, 0), (0.09, L * 0.55), (0, L), (-0.09, L * 0.55)], 0.05, 0.02), a, r + 0.02, y + h - 0.02, 8), "metal", flat=0.95)
        p.add(hold(gem((0, 0, 0), 0.06, 0.07, 0.05, 6), a, r + 0.075, y + 0.09), "glow" if i % 2 == 0 else "trim")
        if i % 2 == 0:
            p.add(hold(ball((0, 0, 0), 0.055, n=6), a, r + 0.10, y + h + L + 0.0), "metal")


@h_("spectral")
def _(p):
    """a crown of light: a thin ring and seven tall shards over it"""
    y, r = 0.92, 0.62
    p.add(tube([(r * math.sin(a), y, -r * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 22, endpoint=False)], 0.04, 6, closed=True), "metal")
    for i, a in enumerate(range(-120, 121, 40)):
        L = 0.40 - 0.09 * abs(i - 3)
        p.add(hold(shard((0, L * 0.5 + 0.04, 0), 0.085, L * 0.62 + 0.10, 0.06), a, r + 0.01, y, 6), "glow", flat=0.95)
    p.add(tube([(0, 0.70, -0.60), (0, 0.92, -0.62)], 0.04, 5), "metal")
    for s in (-1, 1):
        p.add(tube([(s * 0.62, 0.62, 0.0), (s * 0.62, 0.92, 0.0)], 0.04, 5), "metal")


@h_("starcrown")
def _(p):
    """a band of night with five stars standing on it"""
    y, r = 0.66, 0.70
    crown_ring(p, y, r, 0.10, 0, "metal", lean=0.01)
    for a, L, s in ((0, 0.44, 0.20), (-34, 0.32, 0.15), (34, 0.32, 0.15), (-68, 0.20, 0.12), (68, 0.20, 0.12)):
        p.add(hold(tube([(0, 0, 0), (0, L, 0)], 0.022, 5), a, r + 0.03, y + 0.08, 8), "metal")
        p.add(hold(plate(star4(s, s * 1.3, 0.24), 0.06, 0.04).move(0, L + s, 0), a, r + 0.05, y + 0.08, 8), "glow", flat=0.96)


@h_("warcrown")
def _(p):
    """a warlord's crown: an iron ring, two great horns, a burning stone"""
    y, r = 0.60, 0.72
    crown_ring(p, y, r, 0.20, 0, "metal", lean=0.02)
    for s in (-1, 1):
        P = curve([(s * 0.62, 0.72, -0.24), (s * 0.98, 0.86, -0.34), (s * 1.10, 1.22, -0.36), (s * 0.90, 1.60, -0.30)], 4)
        p.add(tube(P, 0.15, 8, radii=[1.1, 1.05, 0.9, 0.7, 0.04]), "main", flat=0.9)
        p.add(tube([P[1], P[2]], 0.175, 8), "metal")
        for a, L in ((22, 0.30), (48, 0.24)):
            p.add(hold(plate([(-0.10, 0), (0.10, 0), (0.0, L)], 0.05, 0.02), s * a, r + 0.03, y + 0.18, 6), "metal")
    p.add(hold(plate(spear(0.15, 0.27), 0.07, 0.03), 0, r + 0.02, y + 0.20), "metal", flat=0.95)
    p.add(hold(gem((0, 0, 0), 0.085, 0.15, 0.07, turn=0), 0, r + 0.09, y + 0.20), "glow")


@h_("dawncrown")
def _(p):
    """a crown like a sunrise: rays of gold fanned over the brow"""
    y, r = 0.64, 0.71
    crown_ring(p, y, r, 0.10, 0, "metal", lean=0.01)
    for i, a in enumerate(range(-90, 91, 15)):
        L = (0.62 if i % 2 == 0 else 0.36) * (1 - 0.45 * abs(a) / 90)
        p.add(hold(plate([(-0.062, 0), (0.062, 0), (0.035, L * 0.6), (0, L), (-0.035, L * 0.6)], 0.045, 0.02), a, r + 0.02, y + 0.09, 10), "metal" if i % 2 == 0 else "glow", flat=0.96)
    p.add(hold(gem((0, 0, 0), 0.10, 0.10, 0.07, 8), 0, r + 0.08, y + 0.05), "glow")


@h_("halo")
def _(p):
    c, ax = V(0, 1.42, 0.12), unit(V(0, 1, 0.24))
    p.add(hoop(c, 0.60, ax, 0.055, 26, 6), "glow", flat=0.98)
    p.add(hoop(c - ax * 0.02, 0.74, ax, 0.026, 26, 5), "metal")
    e1 = unit(np.cross(ax, V(0, 0, 1)))
    e2 = np.cross(ax, e1)
    for i in range(8):
        a = math.pi * i / 4
        d = e1 * math.cos(a) + e2 * math.sin(a)
        p.add(tube([c + d * 0.60, c + d * 0.74], 0.024, 4), "metal")


@h_("demonhorns")
def _(p):
    for s in (-1, 1):
        P = curve([(s * 0.30, 0.46, -0.60), (s * 0.44, 0.82, -0.72), (s * 0.60, 1.10, -0.56), (s * 0.56, 1.44, -0.28)], 4)
        p.add(tube(P, 0.13, 7, radii=[1.1, 1.0, 0.75, 0.45, 0.03]), "main", flat=0.92)
        for k in (2, 4, 6):
            q = V(*P[k])
            p.add(tube([q - V(0, 0.02, 0), q + V(0, 0.02, 0.0)], 0.15 - 0.012 * k, 7), "trim", flat=0.9)


# ══ PINNED IN THE HAIR, AND WORN ON THE EARS ══════════════════════════════════
@h_("headphones")
def _(p):
    P = [(0.93 * math.sin(a), 0.02 + 1.0 * math.cos(a), 0.02) for a in np.linspace(-1.5, 1.5, 15)]
    p.add(tube(P, 0.075, 6, flat=0.8), "main", flat=0.9)
    p.add(tube([(x * 0.985, y * 0.975, z) for x, y, z in P[4:11]], 0.085, 6), "dark", flat=0.8)
    for s in (-1, 1):
        for r, x0, x1, sl in ((0.30, 0.80, 0.96, "dark"), (0.25, 0.94, 1.05, "main"), (0.14, 1.04, 1.08, "trim")):
            p.add(tube([(s * x0, 0, 0.02), (s * x1, 0, 0.02)], r, 10), sl, flat=0.92)


@h_("hairpin")
def _(p):
    c = V(0.54, 0.44, -0.62)
    p.add(tube([c + V(-0.16, 0.13, -0.02), c + V(0.24, -0.16, 0.22)], 0.025, 5), "metal")
    for k, (d, w, h) in enumerate(((V(0, 0, 0), 0.10, 0.20), (V(-0.12, 0.10, 0.0), 0.075, 0.15), (V(0.11, -0.08, 0.10), 0.075, 0.15))):
        p.add(shard((0, 0, 0), w, h, 0.07, 32 - 20 * k).rot("y", -42).move(*(c + d)), "glow", flat=0.95)


@h_("ribbon")
def _(p):
    """a great bow at the back of the crown"""
    o = V(0, 0.52, 0.86)
    for s in (-1, 1):
        S = free(lambda u, v, s=s: (s * (0.05 + 0.62 * u), 0.52 + 0.24 * u + (v - 0.5) * (0.16 + 0.46 * u), 0.90 + 0.14 * math.sin(math.pi * u) - 0.10 * u))
        cloth(p, [(0, 0), (0.9, -0.06), (1.0, 0.5), (0.9, 1.06), (0, 1)], S, "main", "trim", 0.05, cu=3, cv=[0.5], t=0.07)
        T = free(lambda u, v, s=s: (s * (0.06 + 0.24 * v) + u, 0.44 - v, 0.92 + 0.08 * v))
        cloth(p, [(-0.09, 0), (0.09, 0), (0.15, 0.85), (0, 0.72), (-0.14, 0.90)], T, "main", "trim", 0.03, cv=2)
    p.add(box(0, 0.52, 0.96, 0.20, 0.26, 0.18, 0.05), "main", flat=0.95)


@h_("foxmask")
def _(p):
    """a festival fox mask, pushed round to the side"""
    q = [(0.0, -0.44), (0.15, -0.32), (0.31, -0.05), (0.40, 0.16), (0.42, 0.62), (0.19, 0.33), (0.0, 0.30), (-0.19, 0.33), (-0.42, 0.62), (-0.40, 0.16), (-0.31, -0.05), (-0.15, -0.32)]
    put = lambda m: hold(m, 64, 0.88, 0.30, 0)
    p.add(put(plate(q, 0.09, 0.04, puff=0.09, cu=[0.0], cv=[0.0])), "white", flat=0.97)
    for s in (-1, 1):
        p.add(put(plate([(s * 0.08, 0.02), (s * 0.28, 0.14), (s * 0.13, 0.12)], 0.03, 0.008, -0.13)), "dark")
        p.add(put(plate([(s * 0.25, 0.24), (s * 0.38, 0.52), (s * 0.35, 0.20)], 0.03, 0.008, -0.085)), "trim")
        p.add(put(plate([(s * 0.09, -0.08), (s * 0.28, -0.02), (s * 0.30, 0.01), (s * 0.10, -0.12)], 0.025, 0.006, -0.12)), "trim")
    p.add(put(plate(at(spear(0.04, 0.10), 0, 0.20), 0.03, 0.008, -0.15)), "trim")
    p.add(tube(arc(0.845, 0.36, 90, 390, 18), 0.022, 4), "trim")


@h_("browgoggles")
def _(p):
    p.add(tube(arc(0.845, 0.42, -150, 150, 19), 0.05, 5, flat=0.7), "leather", flat=0.9)
    for s in (-1, 1):
        p.add(hold(tube([(0, 0, 0.02), (0, 0, -0.13)], 0.20, 10), s * 17, 0.84, 0.44, -14), "metal", flat=0.9)
        p.add(hold(tube([(0, 0, -0.10), (0, 0, -0.15)], 0.215, 10), s * 17, 0.84, 0.44, -14), "leather")
        p.add(hold(disc((0, 0, -0.155), (0, 0, -1), 0.155, 0.02, 10, 0.008), s * 17, 0.84, 0.44, -14), "glass", flat=1.0)
    p.add(hold(box(0, 0, -0.06, 0.10, 0.08, 0.10, 0.02), 0, 0.85, 0.44), "metal")


@h_("headband")
def _(p):
    p.add(ring_rows([(0.45, 0.80), (0.44, 0.835, "e"), (0.30, 0.835), (0.29, 0.80, "e")], top=False, bottom=False), "main", flat=0.95)
    p.add(hold(plate([(-0.24, -0.085), (0.24, -0.085), (0.26, 0), (0.24, 0.085), (-0.24, 0.085), (-0.26, 0)], 0.04, 0.015), 0, 0.825, 0.37), "metal", flat=0.95)
    p.add(ball((0, 0.36, 0.86), 0.09, n=6), "main")
    for s, L in ((-1, 0.80), (1, 0.62)):
        S = free(lambda u, v, s=s: (s * (0.03 + 0.24 * v) + u, 0.35 - v, 0.88 + 0.14 * v + 0.04 * math.sin(v * 8)))
        cloth(p, [(-0.06, 0), (0.06, 0), (0.09, L), (-0.05, L + 0.10)], S, "main", None, cv=3)


@h_("comm")
def _(p):
    p.add(boxy(0.16, -0.16, 0.07, 0.12, 0.05, 0.03).move(0.84, 0, -0.02), "dark", flat=0.92)
    p.add(tube([(0.88, 0.14, -0.06), (0.88, 0.40, 0.02)], 0.016, 4), "metal")
    p.add(gem((0, 0, 0), 0.03, 0.03, 0.02, 6).rot("y", -90).move(0.915, 0.05, -0.04), "glow")


@h_("mic")
def _(p):
    p.add(tube(curve([(0.92, -0.10, -0.06), (0.86, -0.32, -0.42), (0.44, -0.42, -0.74)], 3), 0.022, 5), "dark")
    p.add(ball((0.40, -0.42, -0.76), 0.055, n=6), "dark")


def hair_jewel(name):
    def deco(fn):
        @h_("ear_" + name)
        def _(p):
            for s in (-1, 1):
                fn(p, s, V(s * 0.555, 0.10, -0.555), s * 45)
        return fn
    return deco


@hair_jewel("stud")
def _(p, s, c, a):
    p.add(gem((0, 0, 0), 0.075, 0.075, 0.06, 8).rot("y", -a).move(*c), "main")
    p.add(tube([c + V(-s * 0.10, 0.17, -0.05), c + V(s * 0.08, -0.12, 0.10)], 0.018, 4), "gold")


@hair_jewel("hoop")
def _(p, s, c, a):
    p.add(gem((0, 0, 0), 0.05, 0.05, 0.05, 6).rot("y", -a).move(*(c + V(0, 0.06, 0))), "gold")
    p.add(hoop(c + V(s * 0.02, -0.09, 0), 0.12, (1, 0, s * 0.8), 0.024, 14), "main")
    p.add(ball(c + V(s * 0.02, -0.22, 0), 0.045, n=6), "gem")


@hair_jewel("drop")
def _(p, s, c, a):
    p.add(tube([c + V(0, 0.12, 0), c + V(0, -0.06, 0)], 0.018, 4), "gold")
    p.add(shard((0, 0, 0), 0.07, 0.14, 0.06).rot("y", -a).move(*(c + V(0, -0.18, 0))), "gem")


@hair_jewel("cuff")
def _(p, s, c, a):
    for k in (0, 1):
        p.add(tube([c + V(0, 0.12 - 0.16 * k, 0.02), c + V(0, 0.05 - 0.16 * k, 0.02)], 0.125, 8), "main", flat=0.95)
    p.add(gem((0, 0, 0), 0.04, 0.05, 0.04, 6).rot("y", -a).move(*(c + V(s * 0.09, 0.08, -0.09))), "gem")


@hair_jewel("feather")
def _(p, s, c, a):
    p.add(gem((0, 0, 0), 0.05, 0.05, 0.05, 6).rot("y", -a).move(*c), "gold")
    for k, L in ((0, 0.52), (1, 0.38)):
        P = [c, c + V(s * (0.16 + 0.08 * k), L * 0.5, 0.16), c + V(s * (0.14 + 0.16 * k), L, 0.36)]
        p.add(lock(curve(P, 2), 0.15, 0.04, out=(s, 0, -0.6), root=0.4, peak=0.5), "main" if k == 0 else "gem")


# ══ ON THE FACE ═══════════════════════════════════════════════════════════════
FC = rnd(0.665)
EU, EY = 0.245, -0.03


def frames(p, out, slot="metal", lens="glass", w=0.030, solid=False):
    for s in (-1, 1):
        q = [(s * EU + x, EY + y) for x, y in out]
        p.add(border(q, FC, w=w, t=0.05, b=0.012, back=True), slot)
        p.add(sheet(q, FC, t=0.02, b=0.004, off=0.012), lens, flat=1.0)
        p.add(tube(curve([FC(s * (EU + 0.17), EY + 0.06, 0.03), V(s * 0.62, EY + 0.06, -0.34), V(s * 0.665, EY + 0.02, 0.10)], 2), 0.024, 4), slot)
    p.add(tube([FC(-0.10, EY + 0.05, 0.04), FC(0, EY + 0.075, 0.05), FC(0.10, EY + 0.05, 0.04)], 0.022, 4), slot)


@h_("glasses")
def _(p):
    frames(p, [(-0.16, 0.115), (0.16, 0.115), (0.175, 0.06), (0.14, -0.12), (-0.14, -0.12), (-0.175, 0.06)], "main")


@h_("roundglasses")
def _(p):
    frames(p, circle(0.165, 14), "main", w=0.024)


@h_("shades")
def _(p):
    frames(p, [(-0.17, 0.12), (0.17, 0.12), (0.19, 0.05), (0.10, -0.13), (-0.10, -0.13), (-0.19, 0.05)], "main", "dark")


@h_("monocle")
def _(p):
    q = [(EU + x, EY + y) for x, y in circle(0.17, 14)]
    p.add(border(q, FC, w=0.032, t=0.05, b=0.012), "main")
    p.add(sheet(q, FC, t=0.02, b=0.004, off=0.012), "glass", flat=1.0)
    p.add(beads([tuple(FC(EU + 0.17, EY - 0.02, 0.03)), (0.52, -0.40, -0.46), (0.44, -0.62, -0.44)], 0.020, 12), "main")


@h_("eyepatch")
def _(p):
    q = [(EU - 0.17, 0.11), (EU + 0.17, 0.11), (EU + 0.19, 0.0), (EU + 0.08, -0.20), (EU - 0.06, -0.20), (EU - 0.18, 0.0)]
    p.add(sheet(q, FC, t=0.05, b=0.03, puff=0.03), "main", flat=0.92)
    p.add(line([(-0.98, 0.56), (-0.5, 0.36), (EU - 0.16, 0.11)], rnd(0.655), w=0.025, t=0.03, step=0.2), "main")
    p.add(line([(EU + 0.16, 0.08), (0.75, -0.02), (1.05, -0.06)], rnd(0.655), w=0.025, t=0.03, step=0.2), "main")
    p.add(hold(gem((0, 0, 0), 0.03, 0.03, 0.02, 6), math.degrees(EU / 0.66), 0.755, 0.0), "metal")


LOW = [(-0.66, -0.10), (-0.40, -0.12), (0.0, -0.09), (0.40, -0.12), (0.66, -0.10), (0.64, -0.36), (0.36, -0.56), (0.0, -0.60), (-0.36, -0.56), (-0.64, -0.36)]
CF = [-0.5, -0.3, -0.1, 0.1, 0.3, 0.5]


def low_S(r=0.655, chin=0.10):
    """over the lower face: it follows the head in under the chin a little"""
    prof = [(0.1, r), (-0.12, r), (-0.34, r - 0.005), (-0.60, r - chin)]
    return lambda u, v, off=0.0: V((float(keys(prof, v)[0]) + off) * math.sin(u / 0.65), v, -(float(keys(prof, v)[0]) + off) * math.cos(u / 0.65))


LS = low_S()


def cloth_mask(p, slot, folds, loops=True, puff=0.05):
    p.add(sheet(LOW, LS, t=0.05, b=0.02, cu=CF, cv=[-0.25, -0.42], puff=puff), slot, flat=0.94)
    for y in folds:
        p.add(line([(-0.46, y + 0.01), (0, y), (0.46, y + 0.01)], LS, w=0.014, t=0.02, off=0.05 + puff * 0.8, step=0.2), slot, flat=0.75)
    if loops:
        for s in (-1, 1):
            p.add(tube(curve([LS(s * 0.64, -0.14, 0.03), V(s * 0.655, 0.02, -0.06), V(s * 0.655, -0.18, 0.06), LS(s * 0.62, -0.38, 0.03)], 2), 0.018, 4), slot)


@h_("clothmask")
def _(p):
    cloth_mask(p, "main", (-0.30,))


@h_("medmask")
def _(p):
    cloth_mask(p, "white", (-0.22, -0.32, -0.42))


@h_("halfmask")
def _(p):
    """a raider's mask: two leather plates meeting at a ridge, a lit seam"""
    q = [(-0.70, -0.06), (-0.34, -0.10), (0.0, 0.03), (0.34, -0.10), (0.70, -0.06), (0.66, -0.36), (0.36, -0.58), (0.0, -0.62), (-0.36, -0.58), (-0.66, -0.36)]
    p.add(sheet(q, LS, t=0.07, b=0.03, cu=CF + [0.0], cv=[-0.25, -0.42], puff=0.04), "main", flat=0.92)
    p.add(line([(0, 0.0), (0, -0.58)], LS, w=0.028, t=0.045, off=0.10, step=0.2), "main", flat=1.0)
    for s in (-1, 1):
        p.add(line([(s * 0.62, -0.14), (s * 0.30, -0.20), (s * 0.10, -0.12)], LS, w=0.016, t=0.03, off=0.10, step=0.2), "trim")
        for k in range(3):
            p.add(line([(s * (0.18 + 0.09 * k), -0.36), (s * (0.16 + 0.09 * k), -0.50)], LS, w=0.018, t=0.03, off=0.085, step=None), "dark")
        p.add(line([(s * 0.66, -0.12), (s * 0.95, 0.0), (s * 1.25, 0.05)], rnd(0.655), w=0.03, t=0.03, step=0.2), "main", flat=0.8)


@h_("demonmask")
def _(p):
    """a snarling half mask: nose, bared teeth, tusks"""
    q = [(-0.70, -0.02), (-0.36, -0.10), (-0.14, 0.02), (0.14, 0.02), (0.36, -0.10), (0.70, -0.02), (0.68, -0.38), (0.40, -0.62), (0.0, -0.66), (-0.40, -0.62), (-0.68, -0.38)]
    p.add(sheet(q, LS, t=0.07, b=0.03, cu=CF + [0.0], cv=[-0.25, -0.42], puff=0.05), "main", flat=0.92)
    p.add(hold(loft([Row(0.06, 0.05, 0.06, 0.03), Row(-0.10, 0.12, 0.13, 0.05), Row(-0.16, 0.09, 0.08, 0.04)]), 0, 0.74, 0.0), "main", flat=1.0)
    mouth = [(-0.44, -0.26), (-0.20, -0.22), (0.20, -0.22), (0.44, -0.26), (0.36, -0.46), (0.0, -0.50), (-0.36, -0.46)]
    p.add(sheet(mouth, LS, t=0.02, b=0.004, off=0.105, cu=CF), "dark")
    p.add(border(mouth, LS, w=0.035, t=0.05, b=0.015, off=0.10, cu=CF), "trim", flat=0.95)
    for k in range(-3, 4):
        x = k * 0.11
        p.add(sheet([(x - 0.045, -0.24), (x + 0.045, -0.24), (x, -0.36)], LS, t=0.04, b=0.012, off=0.115), "white")
    for s in (-1, 1):
        o = LS(s * 0.34, -0.44, 0.12)
        p.add(lock([o, o + V(s * 0.05, 0.12, -0.08), o + V(s * 0.03, 0.30, -0.07)], 0.09, 0.07, out=(0, 0, -1), root=1, peak=0.05), "white")
        p.add(line([(s * 0.30, -0.12), (s * 0.50, -0.06), (s * 0.66, 0.0)], LS, w=0.03, t=0.04, off=0.07, step=0.2, taper=[0.4, 1, 0.3]), "trim")


@h_("faceveil")
def _(p):
    """a light veil below the eyes, weighted with coins"""
    def fn(u, v):
        a = math.radians(lerp(-68, 68, u))
        r = 0.70 + 0.10 * v + 0.022 * math.sin(u * 30) * v
        return (r * math.sin(a), -0.12 - v * (0.62 - 0.16 * abs(2 * u - 1) ** 2), -r * math.cos(a))
    p.add(grid(fn, 16, 3, t=-0.025), "main", flat=0.95)
    p.add(tube(arc(0.71, -0.10, -96, 96, 15), 0.026, 5), "metal")
    for i in range(1, 16, 2):
        q = V(*fn(i / 16, 1.0))
        p.add(gem((0, 0, 0), 0.035, 0.045, 0.02, 6).move(*(q + V(0, -0.04, 0))), "metal")


@h_("respirator")
def _(p):
    q = [(-0.44, -0.12), (0.0, 0.0), (0.44, -0.12), (0.46, -0.40), (0.20, -0.60), (-0.20, -0.60), (-0.46, -0.40)]
    p.add(sheet(q, LS, t=0.10, b=0.04, cu=CF, cv=[-0.3], puff=0.07), "dark", flat=0.95)
    p.add(hold(tube([(0, 0, 0), (0, 0, -0.16)], 0.14, 8), 0, 0.72, -0.34, 10), "metal", flat=0.92)
    p.add(hold(tube([(0, 0, -0.14), (0, 0, -0.19)], 0.10, 8), 0, 0.72, -0.34, 10), "dark")
    for s in (-1, 1):
        p.add(hold(tube([(0, 0, 0.05), (0, 0, -0.14)], 0.17, 9), s * 48, 0.70, -0.42, 14), "main", flat=0.9)
        p.add(hold(tube([(0, 0, -0.13), (0, 0, -0.18)], 0.185, 9), s * 48, 0.70, -0.42, 14), "metal")
        p.add(line([(s * 0.44, -0.22), (s * 0.90, -0.10), (s * 1.3, 0.0)], rnd(0.655), w=0.035, t=0.03, step=0.2), "leather")


@h_("bandagecheek")
def _(p):
    q = [(-0.46, -0.10), (-0.18, -0.10), (-0.18, -0.30), (-0.46, -0.30)]
    p.add(sheet(q, rnd(0.63), t=0.03, b=0.012, cu=[-0.32]), "white", flat=0.98)
    for x0, y0, x1, y1 in ((-0.50, -0.14, -0.14, -0.26), (-0.50, -0.26, -0.14, -0.14)):
        p.add(line([(x0, y0), (x1, y1)], rnd(0.63), w=0.026, t=0.02, off=0.028, step=0.15), "main", flat=0.98)


@h_("plaster")
def _(p):
    p.add(sheet([(-0.17, -0.10), (0.17, -0.10), (0.19, -0.145), (0.17, -0.19), (-0.17, -0.19), (-0.19, -0.145)], rnd(0.63), t=0.03, b=0.012, cu=[0]), "main", flat=0.98)
    p.add(sheet([(-0.05, -0.11), (0.05, -0.11), (0.05, -0.18), (-0.05, -0.18)], rnd(0.63), t=0.012, b=0.003, off=0.028), "white")


# ══ ROUND THE NECK ════════════════════════════════════════════════════════════
@b_("scarf", fit="neck")
def _(p):
    """a thick scarf wound twice, one end down the front"""
    for k, (y, r, t) in enumerate(((1.02, 0.74, 0.15), (1.17, 0.68, 0.13))):
        P = [(math.sin(a) * r, y + 0.04 * math.sin(2 * a + 1.3 * k), -math.cos(a) * r * 0.86) for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)]
        p.add(tube(P, t, 7, closed=True), "main", flat=0.90 + 0.06 * k)
    for x, L, z in ((-0.30, 1.05, -0.70), (-0.10, 0.80, -0.75)):
        S = free(lambda u, v, x=x, z=z: (x + u + 0.03 * v, 0.95 - v, z + 0.05 * v))
        q = [(-0.17, 0), (0.17, 0), (0.19, L), (-0.19, L)]
        M = lambda u, v, off=0.0, S=S: S(u, v, -off)
        p.add(sheet(q, M, t=0.07, b=0.02, cv=3, back=True), "main", flat=0.94)
        for y in (L - 0.14, L - 0.24):
            p.add(line([(-0.185, y), (0.185, y)], M, w=0.028, t=0.02, off=0.066, step=None), "trim")
        for i in range(5):
            u = -0.15 + 0.075 * i
            p.add(tube([S(u, L - 0.02), S(u, L + 0.10)], 0.022, 4), "trim")


@b_("scarf_long", sway="ribbon")
def _(p):
    """its two long ends, down the back"""
    for x, L, k in ((0.22, 2.7, 0.0), (0.44, 2.2, 1.5)):
        S = free(lambda u, v, x=x, k=k: (x + u + 0.10 * v, 1.0 - v, 0.74 + 0.16 * v + 0.07 * math.sin(v * 3.6 + k)))
        cloth(p, [(-0.14, 0), (0.14, 0), (0.22, L), (0.0, L - 0.20), (-0.20, L + 0.04)], S, "main", "trim", 0.035, cv=6)


@b_("gaiter", fit="neck")
def _(p):
    p.add(ring_rows([(1.30, 0.60, 0.60), (1.28, 0.67, 0.66, "e"), (1.18, 0.72, 0.68), (1.06, 0.76, 0.66), (0.96, 0.84, 0.62), (0.94, 0.78, 0.56, "e")], top=False, bottom=False), "main", flat=0.92)
    for y, r in ((1.20, 0.72), (1.10, 0.76)):
        p.add(tube([(r * math.sin(a), y + 0.02 * math.sin(3 * a), -r * 0.93 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)], 0.03, 5, closed=True), "main", flat=0.98)


@b_("tags")
def _(p):
    P = [(math.sin(a) * 0.62, 1.0 - 0.52 * max(0, math.cos(a)) ** 1.4, -math.cos(a) * 0.60 - 0.02) for a in np.linspace(-math.pi * 0.9, math.pi * 0.9, 13)]
    p.add(tube(P, 0.022, 4), "metal")
    F = limb_rows("torso", 0.10).at("f")
    for x, y, d in ((-0.05, 0.32, 8), (0.07, 0.27, -7)):
        q = at([(-0.09, -0.15), (0.09, -0.15), (0.10, 0), (0.09, 0.15), (-0.09, 0.15), (-0.10, 0)], x, y, 1, d)
        p.add(sheet(q, F, t=0.03, b=0.012, off=0.02 if x > 0 else 0.0), "metal", flat=0.95)


@b_("lanyard")
def _(p):
    F = limb_rows("torso", 0.10).at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.36, 1.0), (s * 0.18, 0.50), (0.0, 0.10)], F, w=0.035, t=0.02), "main")
    p.add(sheet([(-0.17, 0.08), (0.17, 0.08), (0.17, -0.36), (-0.17, -0.36)], F, t=0.035, b=0.012), "white", flat=0.98)
    p.add(sheet([(-0.17, 0.08), (0.17, 0.08), (0.17, -0.02), (-0.17, -0.02)], F, t=0.012, b=0.004, off=0.034), "main")
    p.add(sheet([(-0.12, -0.08), (0.02, -0.08), (0.02, -0.24), (-0.12, -0.24)], F, t=0.012, b=0.004, off=0.034), "dark")


# ══ ON THE BACK ═══════════════════════════════════════════════════════════════
Z0 = 0.62
BK = plane((0, 0, Z0), (1, 0, 0), (0, 1, 0))
F1 = limb_rows("torso", 0.12).at("f")


def straps(p, slot="leather", x=0.56):
    for s in (-1, 1):
        p.add(line([(s * x, 1.0), (s * (x + 0.04), 0.3), (s * (x + 0.28), -0.36)], F1, w=0.075, t=0.04), slot, flat=0.92)
        p.add(box(s * x, 1.09, 0.02, 0.15, 0.06, 1.25, 0.02), slot, flat=0.92)


@b_("pack")
def _(p):
    """a raid pack: a big body, a lid, side pouches, a bed roll"""
    p.add(boxy(0.80, -0.78, 0.68, 0.30, 0.12, 0.09, rows=[(0.7, 0.05, 0.05)]).move(0, 0, 0.94), "main", flat=0.86)
    p.add(boxy(0.98, 0.56, 0.73, 0.35, 0.14, 0.09).move(0, 0, 0.95), "main", flat=0.95)
    p.add(boxy(0.10, -0.62, 0.46, 0.12, 0.08, 0.05).move(0, 0, 1.32), "main", flat=0.92)
    for s in (-1, 1):
        p.add(boxy(0.0, -0.70, 0.13, 0.22, 0.07, 0.05).move(s * 0.80, 0, 0.94), "main", flat=0.82)
        p.add(box(s * 0.32, 0.20, 1.31, 0.09, 1.0, 0.04, 0.015), "leather")
        p.add(buckle(0.17, 0.14, 0.05, 0.035).rot("y", 180).move(s * 0.32, 0.36, 1.34), "metal")
        p.add(box(s * 0.44, 1.18, 0.95, 0.10, 0.40, 0.44, 0.03), "leather")
    p.add(tube([(-0.74, 1.18, 0.95), (0.74, 1.18, 0.95)], 0.19, 9), "trim", flat=0.88)
    straps(p)


@b_("satchelback")
def _(p):
    """a school bag: a neat box, a wide flap, two clasps"""
    p.add(boxy(0.74, -0.52, 0.66, 0.22, 0.09, 0.06).move(0, 0, 0.86), "main", flat=0.88)
    p.add(sheet([(-0.70, 0.78), (0.70, 0.78), (0.70, -0.14), (0.56, -0.26), (-0.56, -0.26), (-0.70, -0.14)], plane((0, 0, 1.08), (1, 0, 0), (0, 1, 0)), t=0.06, b=0.025), "main", flat=0.97)
    p.add(border([(-0.70, 0.78), (0.70, 0.78), (0.70, -0.14), (0.56, -0.26), (-0.56, -0.26), (-0.70, -0.14)], plane((0, 0, 1.135), (1, 0, 0), (0, 1, 0)), w=0.04, t=0.02, b=0.007), "trim")
    p.add(tube(curve([(-0.20, 0.76, 0.86), (0, 0.98, 0.86), (0.20, 0.76, 0.86)], 3), 0.045, 5), "leather")
    for s in (-1, 1):
        p.add(box(s * 0.34, -0.24, 1.15, 0.12, 0.22, 0.05, 0.02), "metal")
    straps(p, "main")


@b_("guitar", fit="stiff")
def _(p):
    """an instrument's hard case, slung across"""
    q = [(-0.42, -1.30), (0.42, -1.30), (0.60, -1.0), (0.58, -0.62), (0.42, -0.36), (0.48, 0.02), (0.36, 0.34), (0.17, 0.46), (0.15, 1.34), (0.26, 1.44), (0.24, 1.86), (-0.24, 1.86), (-0.26, 1.44), (-0.15, 1.34), (-0.17, 0.46), (-0.36, 0.34), (-0.48, 0.02), (-0.42, -0.36), (-0.58, -0.62), (-0.60, -1.0)]
    N = plane((0, 0, 0.66), (1, 0, 0), (0, 1, 0))
    m = Mesh()
    m.add(sheet(q, N, t=0.34, b=0.07, back=True))
    p.add(m.rot("z", 28).move(0.05, 0.05, 0), "main", flat=0.9)
    b = border(q, plane((0, 0, 0.80), (1, 0, 0), (0, 1, 0)), w=0.03, t=0.24, b=0.02)
    p.add(b.scale(1.03, 1.02, 1).rot("z", 28).move(0.05, 0.05, -0.02), "trim", flat=0.85)
    for x, y in ((0.52, -0.75), (-0.52, -0.75), (0.0, 0.0)):
        p.add(box(x, y, 1.02, 0.12, 0.10, 0.05, 0.02).rot("z", 28).move(0.05, 0.05, 0), "metal")
    for a, s in (("f", 1),):
        p.add(line([(-0.72, 1.0), (0.05, 0.1), (0.92, -0.70)], F1, w=0.08, t=0.04), "leather")


@b_("scrolls", fit="stiff")
def _(p):
    """a bundle of scrolls in a leather harness"""
    for i, (x, y, z, L, a) in enumerate(((-0.34, 0.10, 0.80, 1.7, 14), (0.0, 0.20, 0.86, 1.95, 2), (0.36, 0.06, 0.80, 1.6, -13), (0.16, 0.10, 1.06, 1.45, -6), (-0.20, 0.04, 1.06, 1.5, 8))):
        for r, l, sl in ((0.135, L, "paper"), (0.155, 0.14, "trim")):
            for o in ((0,) if sl == "paper" else (0.32 * L, -0.32 * L)):
                m = tube([(0, o - l / 2, 0), (0, o + l / 2, 0)], r, 8)
                p.add(m.rot("z", a).move(x, y, z), sl, flat=0.94)
        for e in (-1, 1):
            p.add(tube([(0, e * L / 2, 0), (0, e * (L / 2 + 0.11), 0)], 0.055, 6).rot("z", a).move(x, y, z), "leather")
    for y in (0.36, -0.30):
        p.add(boxy(y + 0.07, y - 0.07, 0.62, 0.36, 0.16, 0.02).move(0, 0, 0.92), "leather", flat=0.9)
        p.add(buckle(0.20, 0.17, 0.05, 0.04).rot("y", 180).move(0, y, 1.29), "metal")
    straps(p)


@b_("crate", fit="stiff")
def _(p):
    """an open crate of mana crystals"""
    p.add(boxy(0.10, -0.86, 0.72, 0.36, 0.04, 0.03).move(0, 0, 1.0), "leather", flat=0.6)
    for y in (0.02, -0.30, -0.62):
        for z in (0.62, 1.38):
            p.add(box(0, y, z, 1.56, 0.24, 0.07, 0.02), "leather", flat=0.95)
        for s in (-1, 1):
            p.add(box(s * 0.76, y, 1.0, 0.07, 0.24, 0.72, 0.02), "leather", flat=0.9)
    for s in (-1, 1):
        for z in (0.62, 1.38):
            p.add(box(s * 0.74, -0.32, z, 0.14, 1.06, 0.14, 0.03), "metal", flat=0.88)
    for x, z, a, L, w in ((-0.40, 0.92, 14, 0.62, 0.20), (0.02, 1.04, -6, 0.86, 0.24), (0.42, 0.90, -18, 0.58, 0.19), (-0.18, 1.18, 8, 0.44, 0.16), (0.30, 1.20, 22, 0.40, 0.15)):
        p.add(tube([(0, 0, 0), (0, L * 0.7, 0), (0, L, 0)], w, 6, radii=[0.8, 1, 0.05]).rot("z", a).move(x, 0.02, z), "glow", flat=0.9)
    straps(p)


@b_("banner", fit="stiff")
def _(p):
    """a guild's banner on a tall pole, hung from a cross bar"""
    p.add(tube([(0.34, -0.9, 0.74), (0.34, 3.05, 0.86)], 0.05, 6), "leather")
    p.add(tube([(-0.62, 2.78, 0.88), (0.62, 2.78, 0.88)], 0.045, 6), "leather")
    p.add(lock([(0.34, 3.0, 0.86), (0.34, 3.2, 0.86), (0.34, 3.46, 0.86)], 0.20, 0.07, out=(0, 0, 1), root=0.6, peak=0.4), "metal")
    for s in (-1, 1):
        p.add(ball((s * 0.64, 2.78, 0.88), 0.07, n=6), "metal")
    S = free(lambda u, v: (-u, 2.72 - v, 0.92 + 0.05 * math.sin(v * 3.5 + u * 2)))
    q = [(-0.54, 0), (0.54, 0), (0.54, 1.45), (0.27, 1.25), (0, 1.52), (-0.27, 1.25), (-0.54, 1.45)]
    p.add(sheet(q, S, t=0.035, b=0.01, cu=[0], cv=[0.5, 1.0], back=True), "main", flat=0.92)
    M = lambda u, v, off=0.0: S(u, v, off)
    p.add(border(q, M, w=0.055, t=0.02, b=0.007, off=0.033, cu=[0], cv=[0.5, 1.0]), "trim")
    p.add(sheet(at(star4(0.24, 0.36, 0.26), 0, 0.68), M, t=0.02, b=0.007, off=0.033), "trim")
    for y in (0.62, -0.35):
        p.add(box(0.34, y, 0.70, 0.22, 0.13, 0.28, 0.03), "metal")
    p.add(line([(-0.72, 1.0), (0.05, 0.1), (0.92, -0.70)], F1, w=0.07, t=0.04), "leather")


def slung(m, deg=32, x=0.0, y=0.0, z=0.78):
    return m.rot("z", deg).move(x, y, z)


@b_("quiver", fit="stiff")
def _(p):
    """a quiver of long arrows over the right shoulder"""
    D, X, Y, Z = -28, 0.30, 0.18, 0.86
    p.add(slung(loft([Row(0.72, 0.22, 0.18, 0.12), Row(0.66, 0.27, 0.23, 0.14, kind="e"), Row(-0.1, 0.24, 0.21, 0.13), Row(-0.98, 0.18, 0.16, 0.10), Row(-1.04, 0.14, 0.12, 0.08, kind="e")]), D, X, Y, Z), "main", flat=0.88)
    for y, w in ((0.62, 0.075), (-0.10, 0.05), (-0.86, 0.075)):
        k = lerp(0.29, 0.20, (0.66 - y) / 1.6)
        p.add(slung(boxy(y + w, y - w, k + 0.015, k - 0.025, 0.14, 0.02), D, X, Y, Z), "trim", flat=0.93)
    for i, (x, z, L) in enumerate(((-0.13, -0.06, 0.62), (0.0, 0.06, 0.74), (0.13, -0.05, 0.58), (-0.06, 0.10, 0.52), (0.09, 0.10, 0.66))):
        p.add(slung(tube([(x, 0.5, z), (x * 1.3, 0.72 + L, z)], 0.022, 4), D, X, Y, Z), "leather")
        for a in (0, 90):
            f = plate([(-0.085, 0.06), (0.0, 0.0), (0.085, 0.06), (0.085, 0.30), (0.0, 0.36), (-0.085, 0.30)], 0.02, 0.006).rot("y", a).move(x * 1.25, 0.72 + L - 0.36, z)
            p.add(slung(f, D, X, Y, Z), "white" if i % 2 else "glow", flat=0.97)
    p.add(line([(0.72, 1.0), (-0.05, 0.1), (-0.92, -0.70)], F1, w=0.08, t=0.04), "leather")
    p.add(buckle(0.2, 0.18, 0.05, 0.04).rot("z", 45).move(-0.05, 0.1, -0.67), "metal")


@b_("bow", fit="stiff")
def _(p):
    D, X, Y, Z = 26, 0.0, 0.10, 0.80
    for s in (-1, 1):
        P = curve([(0, 0, 0), (0.20, s * 0.55, 0), (0.12, s * 1.15, 0), (-0.22, s * 1.62, 0), (-0.14, s * 1.86, 0)], 4)
        p.add(slung(tube(P, 0.085, 6, radii=[1.1, 1.1, 0.95, 0.7, 0.45]), D, X, Y, Z), "main", flat=0.9)
        p.add(slung(tube([P[5], P[6]], 0.105, 6), D, X, Y, Z), "trim")
        p.add(slung(tube([(-0.17, s * 1.66, 0), (-0.17, 0, 0)], 0.012, 4), D, X, Y, Z), "white")
    p.add(slung(tube([(0.0, -0.22, 0), (0.0, 0.22, 0)], 0.115, 7), D, X, Y, Z), "leather")
    p.add(line([(-0.72, 1.0), (0.05, 0.1), (0.92, -0.70)], F1, w=0.07, t=0.04), "leather")


@b_("spear", fit="stiff")
def _(p):
    D, X, Y, Z = -34, 0.0, 0.10, 0.76
    p.add(slung(tube([(0, -1.9, 0), (0, 1.75, 0)], 0.055, 6), D, X, Y, Z), "wood")
    q = [(0, 1.70), (0.17, 1.92), (0.13, 2.20), (0, 2.66), (-0.13, 2.20), (-0.17, 1.92)]
    for f in (1, -1):
        p.add(slung(sheet(q, plane((0, 0, 0), (f, 0, 0), (0, 1, 0)), t=0.05, b=0.045), D, X, Y, Z), "metal", flat=0.97)
    p.add(slung(tube([(0, 1.62, 0), (0, 1.80, 0)], 0.10, 7), D, X, Y, Z), "trim")
    p.add(slung(tube([(0, -1.86, 0), (0, -2.02, 0)], 0.07, 6, radii=[1, 0.4]), D, X, Y, Z), "metal")
    S = free(lambda u, v: (0.05 + u, 1.62 - v, 0.06 + 0.05 * math.sin(v * 8)))
    m = sheet([(-0.03, 0), (0.12, 0.02), (0.20, 0.52), (0.06, 0.42), (-0.02, 0.60)], S, t=0.03, b=0.01, cv=2, back=True)
    p.add(slung(m, D, X, Y, Z), "main")
    p.add(line([(0.72, 1.0), (-0.05, 0.1), (-0.92, -0.70)], F1, w=0.07, t=0.04), "leather")


def scabbard(L=1.9, w=0.15, d=0.085, hilt="metal"):
    """a sheathed sword down from y = 0: -> [(mesh, slot, flat)]"""
    out = [(loft([Row(0.0, w, d, 0.05), Row(-0.06, w + 0.01, d + 0.01, 0.05, kind="e"), Row(-L * 0.8, w * 0.86, d * 0.9, 0.05), Row(-L, w * 0.35, d * 0.5, 0.03)]), "main", 0.88)]
    for y in (-0.08, -0.52, -L * 0.8):
        out.append((boxy(y + 0.06, y - 0.06, w + 0.03, d + 0.03, 0.05, 0.018), "trim", 0.95))
    out.append((loft([Row(-L * 0.86, w * 0.8 + 0.02, d + 0.02, 0.04), Row(-L - 0.06, 0.05, 0.05, 0.03)]), "metal", 0.92))
    out.append((boxy(0.10, 0.0, w + 0.20, d + 0.05, 0.05, 0.03), hilt, 0.95))
    out.append((tube([(0, 0.08, 0), (0, 0.60, 0)], 0.065, 7), "leather", 0.9))
    for k in range(4):
        out.append((tube([(0, 0.15 + 0.12 * k, 0), (0, 0.19 + 0.12 * k, 0)], 0.078, 7), "dark", 0.9))
    out.append((ball((0, 0.66, 0), 0.10, n=7), hilt, 0.95))
    return out


@b_("sheath", fit="stiff")
def _(p):
    for m, s, f in scabbard():
        p.add(slung(m.move(0, 0.85, 0), -34, 0.05, 0.05, 0.76), s, flat=f)
    p.add(line([(0.72, 1.0), (-0.05, 0.1), (-0.92, -0.70)], F1, w=0.08, t=0.04), "leather")
    p.add(buckle(0.2, 0.18, 0.05, 0.04).rot("z", 45).move(-0.05, 0.1, -0.67), "metal")


@b_("twinsheath", fit="stiff")
def _(p):
    for k, a in ((0, 38), (1, -38)):
        for m, s, f in scabbard(1.45, 0.12, 0.07):
            p.add(slung(m.move(0, 0.80, 0), a, 0, 0.10, 0.70 + 0.19 * k), s, flat=f)
    p.add(boxy(0.26, -0.06, 0.22, 0.05, 0.05, 0.03).move(0, 0, 1.0), "leather")
    straps(p)


@b_("greatsword", fit="stiff")
def _(p):
    D, X, Y, Z = -30, 0.0, 0.05, 0.80
    q = [(-0.30, 0.95), (0.30, 0.95), (0.34, -0.9), (0.26, -1.55), (0.0, -1.95), (-0.26, -1.55), (-0.34, -0.9)]
    for f in (1, -1):
        N = plane((0, 0, 0), (f, 0, 0), (0, 1, 0))
        p.add(slung(sheet(q, N, t=0.08, b=0.07), D, X, Y, Z), "metal", flat=0.95)
        p.add(slung(sheet([(-0.09, 0.95), (0.09, 0.95), (0.07, -1.2), (0, -1.4), (-0.07, -1.2)], N, t=0.03, b=0.012, off=0.075), D, X, Y, Z), "main", flat=0.8)
        p.add(slung(line([(0, 0.7), (0, -1.0)], N, w=0.02, t=0.02, off=0.10, step=None), D, X, Y, Z), "glow")
    p.add(slung(sheet([(-0.62, 1.16), (-0.30, 0.90), (0.30, 0.90), (0.62, 1.16), (0.52, 1.24), (0.22, 1.10), (-0.22, 1.10), (-0.52, 1.24)], plane((0, 0, -0.10), (1, 0, 0), (0, 1, 0)), t=0.20, b=0.04, back=True).move(0, 0, 0), D, X, Y, Z), "trim", flat=0.93)
    p.add(slung(tube([(0, 1.05, 0), (0, 1.85, 0)], 0.075, 7), D, X, Y, Z), "leather")
    p.add(slung(gem((0, 1.95, 0), 0.13, 0.15, 0.12, 6), D, X, Y, Z), "trim")
    p.add(slung(gem((0, 1.95, 0), 0.13, 0.15, 0.12, 6).rot("y", 180), D, X, Y, Z), "trim")
    for y in (0.35, -0.55):
        p.add(slung(boxy(y + 0.07, y - 0.07, 0.38, 0.13, 0.05, 0.02), D, X, Y, Z), "leather")
    p.add(line([(0.72, 1.0), (-0.05, 0.1), (-0.92, -0.70)], F1, w=0.08, t=0.04), "leather")


def shield(p, q, z=0.74, boss=None, w=0.10, puff=0.10, y=0.0, cu=None, emblem=None):
    N = plane((0, y, z), (1, 0, 0), (0, 1, 0))
    p.add(sheet(q, N, t=0.10, b=0.035, puff=puff, back=True, cu=cu), "main", flat=0.92)
    p.add(border(q, N, w=w, t=0.07, b=0.028, off=0.08), "metal", flat=0.92)
    if boss:
        p.add(gem((0, 0, 0), boss, boss, 0.14, 8).rot("y", 180).move(0, y, z + 0.18), "metal", flat=0.95)
        p.add(tube([(boss * 1.15 * math.cos(a), y + boss * 1.15 * math.sin(a), z + 0.19) for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)], 0.035, 5, closed=True), "trim")
    if emblem:
        p.add(sheet(emblem, N, t=0.06, b=0.025, off=0.10 + puff), "trim", flat=0.95)
    p.add(line([(-0.72, 1.0), (0.05, 0.1), (0.92, -0.70)], F1, w=0.08, t=0.04), "leather")
    p.add(box(0, y, z - 0.06, 0.5, 0.30, 0.14, 0.03), "leather")


@b_("kite", fit="stiff")
def _(p):
    shield(p, [(-0.72, 0.95), (0, 1.12), (0.72, 0.95), (0.76, 0.30), (0.52, -0.50), (0, -1.30), (-0.52, -0.50), (-0.76, 0.30)], cu=[0.0], emblem=at(star4(0.36, 0.70, 0.2), 0, 0.16))


@b_("round", fit="stiff")
def _(p):
    shield(p, circle(0.98, 18), boss=0.24, puff=0.12, y=0.05)
    for a in range(0, 360, 60):
        t = math.radians(a + 30)
        p.add(gem((0, 0, 0), 0.055, 0.055, 0.05, 6).rot("y", 180).move(0.92 * math.cos(t), 0.05 + 0.92 * math.sin(t), 0.90), "trim")


@b_("tower", fit="stiff")
def _(p):
    q = [(-0.80, 1.10), (-0.40, 1.28), (0.40, 1.28), (0.80, 1.10), (0.86, -1.05), (0.50, -1.36), (-0.50, -1.36), (-0.86, -1.05)]
    shield(p, q, w=0.13, puff=0.08, cu=[0.0], emblem=[(0, -0.62), (0.26, 0.0), (0.30, 0.46), (0, 0.92), (-0.30, 0.46), (-0.26, 0.0)])
    N = plane((0, 0, 0.98), (1, 0, 0), (0, 1, 0))
    p.add(line([(0, -0.34), (0, 0.66)], N, w=0.045, t=0.03, taper=[0.2, 1, 0.2]), "glow")
    for y in (0.86, -0.92):
        p.add(line([(-0.72, y), (0.72, y)], N, w=0.05, t=0.03, off=-0.05, step=None), "metal")


@b_("staff", fit="stiff")
def _(p):
    D, X, Y, Z = -30, 0.0, 0.1, 0.76
    p.add(slung(tube(curve([(0, -1.95, 0), (0.03, -0.8, 0), (-0.03, 0.5, 0), (0, 1.65, 0)], 3), 0.06, 6), D, X, Y, Z), "wood")
    for s in (-1, 1):
        p.add(slung(tube(curve([(0, 1.55, 0), (s * 0.26, 1.80, 0), (s * 0.27, 2.12, 0), (s * 0.08, 2.40, 0)], 3), 0.05, 6, radii=[1.1, 1, 0.8, 0.2]), D, X, Y, Z), "metal")
    p.add(slung(shard((0, 1.98, 0), 0.14, 0.24, 0.12), D, X, Y, Z), "glow", flat=0.95)
    p.add(slung(tube([(0, 1.40, 0), (0, 1.60, 0)], 0.10, 7), D, X, Y, Z), "metal")
    p.add(line([(0.72, 1.0), (-0.05, 0.1), (-0.92, -0.70)], F1, w=0.07, t=0.04), "leather")


@b_("tome", fit="stiff")
def _(p):
    """a great chained book"""
    p.add(boxy(0.78, -0.62, 0.52, 0.16, 0.03, 0.02).move(0, 0, 0.84), "paper", flat=0.86)
    for z in (0.66, 1.03):
        p.add(boxy(0.86, -0.70, 0.60, 0.045, 0.03, 0.02).move(0, 0, z), "main", flat=0.92)
    p.add(tube([(0.60, 0.86, 0.845), (0.60, -0.70, 0.845)], 0.17, 7), "main", flat=0.9)
    N = plane((0, 0, 1.075), (1, 0, 0), (0, 1, 0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = V(sx * 0.58, 0.08 + sy * 0.76)
            p.add(sheet([tuple(c), (c[0] - sx * 0.30, c[1]), (c[0], c[1] - sy * 0.30)], N, t=0.045, b=0.018), "metal")
    p.add(sheet(at(star4(0.26, 0.40, 0.24), 0, 0.10), N, t=0.04, b=0.016), "glow")
    p.add(tube([V(0, 0.10, 1.09) + V(math.cos(a), math.sin(a), 0) * 0.34 for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)], 0.028, 4, closed=True), "metal")
    for s in (-1, 1):
        p.add(beads([(s * 0.66, 1.05, -0.40), (s * 0.60, 1.10, 0.30), (s * 0.50, 0.90, 0.90), (s * 0.10, 0.55, 1.12)], 0.055, 14), "metal")


@b_("lantern", fit="stiff")
def _(p):
    """a spirit lantern hung from a crook over the shoulder"""
    p.add(tube(curve([(-0.46, -0.8, 0.72), (-0.46, 0.8, 0.76), (-0.46, 1.75, 0.92), (-0.56, 2.15, 1.10), (-0.80, 2.10, 1.24), (-0.86, 1.88, 1.26)], 4), 0.05, 6), "leather")
    c = V(-0.86, 1.36, 1.26)
    p.add(hoop(c + V(0, 0.46, 0), 0.075, (1, 0, 0), 0.022, 10), "metal")
    p.add(tube([c + V(0, 0.40, 0), c + V(0, 0.30, 0), c + V(0, 0.22, 0)], 0.30, 6, radii=[0.15, 0.9, 1.05]), "metal", flat=0.92)
    p.add(tube([c + V(0, 0.22, 0), c + V(0, 0, 0), c + V(0, -0.24, 0)], 0.215, 6, radii=[0.9, 1.05, 0.85]), "glow", flat=0.97)
    p.add(tube([c + V(0, -0.24, 0), c + V(0, -0.34, 0)], 0.29, 6, radii=[1, 0.6]), "metal")
    for k in range(6):
        a = math.pi * k / 3 + math.pi / 6
        d = V(math.cos(a), 0, math.sin(a)) * 0.25
        p.add(tube([c + d + V(0, 0.24, 0), c + d * 1.06, c + d * 0.95 + V(0, -0.26, 0)], 0.026, 4), "metal")
    k, t = tassel(tuple(c + V(0, -0.36, 0)), 0.36, 0.06, 0.04)
    p.add(k, "trim")
    p.add(t, "trim")
    for y in (0.60, -0.40):
        p.add(box(-0.46, y, 0.68, 0.20, 0.13, 0.24, 0.03), "metal")
    p.add(line([(-0.72, 1.0), (0.05, 0.1), (0.92, -0.70)], F1, w=0.07, t=0.04), "leather")


@b_("runering", fit="stiff")
def _(p):
    """a whole wheel of runes on a gold arm fixed to the back"""
    c = V(0, 0.80, 1.0)
    N = plane(c, (-1, 0, 0), (0, 1, 0))
    M = plane(c, (1, 0, 0), (0, 1, 0))
    o, i_ = circle(1.22, 28), circle(1.08, 28)
    for S in (N, M):
        for k in range(28):
            a, b = k, (k + 1) % 28
            m = Mesh()
            q = [m.vert(S(*x, off)) for x, off in ((o[a], 0.035), (o[b], 0.035), (i_[b], 0.035), (i_[a], 0.035))]
            m.face(q, "f")
            p.add(m, "metal", flat=0.95)
    for r, w in ((1.23, 0.04), (1.07, 0.03)):
        p.add(tube([c + V(math.cos(a), math.sin(a), 0) * r for a in np.linspace(0, 2 * math.pi, 28, endpoint=False)], w, 5, closed=True), "metal")
    for k in range(12):
        a = 2 * math.pi * k / 12
        d = V(math.sin(a), math.cos(a), 0)
        p.add(shard(c + d * 1.15, 0.05, 0.075, 0.055, -math.degrees(a)), "glow")
        if k % 3 == 0:
            p.add(lock([c + d * 1.22, c + d * 1.40, c + d * 1.62], 0.24, 0.07, out=(0, 0, 1), root=1, peak=0.1), "metal")
    for k in range(3):
        a = 2 * math.pi * k / 3 + math.pi / 3
        d = V(math.sin(a), math.cos(a), 0)
        p.add(tube([c + V(0, 0, -0.10), c + d * 0.6 + V(0, 0, -0.05), c + d * 1.07], 0.05, 5), "metal")
    p.add(tube([(0, 0.62, 0.56), tuple(c + V(0, 0, 0.02))], 0.13, 8), "metal")
    p.add(gem((0, 0, 0), 0.17, 0.17, 0.10, 8).rot("y", 180).move(*(c + V(0, 0, 0.03))), "glow")


@b_("lightwings", fit="stiff")
def _(p):
    """wings of clear light: long crystal feathers off a bright bone"""
    p.add(gem((0, 0, 0), 0.19, 0.24, 0.10, turn=0).rot("y", 180).move(0, 0.55, 0.74), "metal")
    for s in (-1, 1):
        P = [V(*q) for q in curve([(s * 0.14, 0.55, 0.72), (s * 0.72, 1.20, 0.90), (s * 1.45, 1.50, 0.95)], 5)]
        p.add(tube(P, 0.07, 6, radii=[1.2, 1, 0.5]), "metal")
        for i in range(8):
            t = (i + 0.3) / 7.6
            c = P[int(t * (len(P) - 1))]
            a = math.radians(lerp(172, 70, t))
            d = V(s * math.sin(a), math.cos(a), 0.06)
            L = lerp(1.0, 1.65, t ** 0.7)
            n = V(0, 0, 1)
            p.add(lock([c + d * 0.10, c + d * L * 0.5 + n * 0.05, c + d * L], 0.24, 0.05, out=(0, 0, 1), root=0.5, peak=0.55, point=0.5), "glow" if i % 2 else "main", flat=0.95)


@b_("cross", fit="stiff")
def _(p):
    """a green first-aid cross on the pack's pocket"""
    c = [(-0.09, 0.26), (0.09, 0.26), (0.09, 0.09), (0.26, 0.09), (0.26, -0.09), (0.09, -0.09), (0.09, -0.26), (-0.09, -0.26), (-0.09, -0.09), (-0.26, -0.09), (-0.26, 0.09), (-0.09, 0.09)]
    p.add(sheet(at(c, 0, -0.26), plane((0, 0, 1.44), (1, 0, 0), (0, 1, 0)), t=0.03, b=0.01), "main", flat=1.0)
