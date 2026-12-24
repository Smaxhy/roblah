"""
BODY GEAR (Hunter/Wearables: the shoulders, arms, chest, legs and aura slots): small modelled pieces
worn over any outfit, in the piece's own colours. Slots: main (its colour), gem (its glow or a
brighter main), gold (its trim), metal, leather, dark, white. Pads go on both shoulders (R6Rig takes
the outfit's own pauldrons off), rigs are strapped round the chest over the coat, bands sit on the
upper arm above any bracer, thigh pieces on the outside of the leg, and an aura floats behind.
"""
from parts import *
from piece import piece
from p_armor import ROUND, lames
from p_gear import tuft_ring
from p_lines import beads, hoop, shard


def b_(name, limb, **kw):
    kw.setdefault("group", "b_" + name)
    return piece("b_" + name, limb, **kw)


def side(x=0.60):
    """the outside of an arm or a leg: u toward the front, v up"""
    return plane((x, 0, 0), (0, 0, -1), (0, 1, 0))


def ball(c, r, n=8):
    c = V(*c)
    return tube([c + V(0, r * k, 0) for k in (-1, -0.6, 0, 0.6, 1)], r, n, radii=[0.15, 0.82, 1, 0.82, 0.15])


def stud(p, x, y, z, r=0.05, slot="gold"):
    p.add(gem((0, 0, 0), r, r, r * 0.6, 6).rot("y", -90).move(x, y, z), slot)


# ── shoulders ─────────────────────────────────────────────────────────────────
@b_("pad_plate", "arm")
def _(p):
    lames(p, ROUND, [(0.62, 0.30, 0.22, 0.03), (0.90, 0.52, 0.36, 0.05), (1.24, 0.74, 0.50, 0.08)], 1.4, "main", "gold", 0.055, 0.03)
    p.add(dome_cap(ROUND, 1.20, 0.10, 0.12), "main", flat=0.95)
    for z in (-0.30, 0.30):
        stud(p, 0.80, 0.72, z, 0.055)


@b_("pad_spike", "arm")
def _(p):
    lames(p, ROUND, [(0.68, 0.34, 0.24, 0.03), (1.24, 0.60, 0.48, 0.07)], 1.4, "main", "gold", 0.06, 0.03)
    p.add(dome_cap(ROUND, 1.20, 0.10, 0.12), "main", flat=0.95)
    for z, L in ((-0.30, 0.42), (0.02, 0.58), (0.34, 0.42)):
        p.add(lock([(0.52, 1.08, z), (0.80, 1.22, z), (0.92 + L * 0.3, 1.20 + L, z)], 0.24, 0.20, out=(1, 0.4, 0), root=1.0, peak=0.05, point=0.8), "gem", flat=0.95)
        p.add(band_ring((0.60, 1.10, z), 0.15), "gold")


def band_ring(c, r):
    return hoop(c, r, (0.7, 0.7, 0), 0.035, 8, 4)


@b_("pad_fur", "arm")
def _(p):
    p.add(dome_cap(ROUND, 1.10, 0.16, 0.10), "leather", flat=0.95)
    C = [((math.cos(a) * 0.52, 0.98, math.sin(a) * 0.62), (math.cos(a), 0.35, math.sin(a))) for a in np.radians(np.arange(-108, 109, 24))]
    tuft_ring(p, C, "main", 0.52, 0.19, 0.34, 4)
    tuft_ring(p, [((x * 0.72, 1.14, z * 0.72), (o[0], 1.0, o[2])) for (x, _, z), o in C[::2]], "main", 0.36, 0.17, 0.30, 5)
    p.add(gem((0, 0, 0), 0.12, 0.12, 0.08, turn=0).rot("y", -90).move(0.74, 0.86, -0.02), "gem")


@b_("pad_leaf", "arm")
def _(p):
    """broad overlapping leaves (or feathers) laid down the shoulder"""
    p.add(dome_cap(ROUND, 1.14, 0.12, 0.08), "main", flat=0.95)
    for row, (y, r, L, n) in enumerate(((0.98, 0.60, 0.62, 5), (1.12, 0.46, 0.46, 4))):
        for a in np.radians(np.linspace(-82, 82, n)):
            d = V(math.cos(a), 0, math.sin(a))
            c = V(0, y, 0) + d * r
            P = [c, c + d * 0.16 + V(0, -L * 0.40, 0), c + d * 0.15 + V(0, -L, 0)]
            p.add(lock(P, 0.36, 0.07, out=tuple(d), root=0.7, peak=0.45, point=0.8), "main", flat=0.92)
            p.add(tube([q + d * 0.045 for q in P[:2]] + [P[2] * 0.9 + P[1] * 0.1 + d * 0.03], 0.018, 4), "gold")
    p.add(gem((0, 1.30, 0), 0.13, 0.08, 0.13, 8), "gem")


@b_("pad_cloth", "arm")
def _(p):
    """a short folded cloth over the shoulder, held by a round clasp"""
    ks = [(0.0, 1.17, 0.26), (0.18, 1.12, 0.52), (0.55, 0.82, 0.68), (1.0, 0.42, 0.78)]

    def cloth(u, v):
        a = math.radians(lerp(128, -128, u))
        y, r = keys(ks, v)
        r *= 1 + 0.07 * v * math.cos(9 * a)
        return (math.cos(a) * r, y - 0.05 * v * math.cos(9 * a), math.sin(a) * r)

    p.add(grid(cloth, 26, 5, t=0.05), "main", flat=0.80)
    p.add(tube([V(*cloth(u, 0.99)) * (1.01, 1, 1.01) for u in np.linspace(0, 1, 27)], 0.034, 5), "gold")
    p.add(gem((0, 0, 0), 0.15, 0.15, 0.09, 8).rot("y", -90).move(0.70, 0.92, 0), "gem")
    p.add(hoop((0.68, 0.92, 0), 0.17, (1, 0, 0), 0.03, 12, 4), "gold")


@b_("pad_round", "arm")
def _(p):
    """a small round shield on each shoulder"""
    p.add(dome_cap(ROUND, 1.12, 0.10, 0.08), "leather", flat=0.95)
    S = plane((0.78, 0.74, 0), (0, 0, -1), (-0.28, 0.96, 0))
    ring = lambda r, n=16: [(r * math.sin(t), r * math.cos(t)) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    p.add(sheet(ring(0.50), S, t=0.09, b=0.04, back=True), "main", flat=0.9)
    p.add(border(ring(0.50), S, w=0.09, t=0.045, b=0.014, off=0.085), "gold")
    p.add(gem((0, 0, 0), 0.17, 0.17, 0.12, 8).rot("y", -90).move(0.86, 0.76, 0), "gem")
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        q = S(0.32 * math.sin(t), 0.32 * math.cos(t), 0.10)
        stud(p, *q, 0.045)


@b_("pad_crystal", "arm")
def _(p):
    p.add(dome_cap(ROUND, 1.16, 0.10, 0.10), "main", flat=0.95)
    lames(p, ROUND, [(1.22, 0.70, 0.55, 0.05)], 1.4, "main", "gold", 0.05, 0.03)
    for x, y, z, h, t in ((0.62, 1.20, -0.30, 0.34, -28), (0.70, 1.26, 0.04, 0.52, -34), (0.60, 1.18, 0.36, 0.30, -26), (0.36, 1.34, -0.10, 0.34, -10), (0.34, 1.30, 0.22, 0.26, -12)):
        p.add(shard((x, y, z), h * 0.38, h, h * 0.38, t), "gem", flat=0.95)


# ── arms ──────────────────────────────────────────────────────────────────────
@b_("band_strap", "arm")
def _(p):
    for y in (0.34, 0.08):
        p.add(band(y + 0.07, y - 0.07, 0.5, 0.5, 0.115, b=0.02), "leather", flat=0.86)
        p.add(buckle(0.18, 0.18).rot("y", -90).move(0.63, y, 0.0), "gold")
    p.add(sheet([(-0.20, 0.44), (0.20, 0.44), (0.20, -0.02), (0, -0.16), (-0.20, -0.02)], side(0.60), t=0.07, b=0.03), "main")
    p.add(gem((0, 0, 0), 0.08, 0.10, 0.05, turn=0).rot("y", -90).move(0.69, 0.22, 0), "gem")


@b_("band_plate", "arm")
def _(p):
    p.add(cuff(0.42, -0.04, 0.10, 0.03, b=0.024), "main", flat=0.86)
    for y in (0.40, 0.00):
        p.add(band(y + 0.04, y - 0.04, 0.5, 0.5, 0.145, b=0.014), "gold")
    p.add(line([(-0.26, 0.10), (0, 0.30), (0.26, 0.10)], side(0.625), w=0.05, t=0.04), "gem")


@b_("band_scarf", "arm")
def _(p):
    p.add(band(0.34, 0.10, 0.5, 0.5, 0.12, b=0.05), "main", flat=0.80)
    p.add(band(0.24, 0.20, 0.5, 0.5, 0.135, b=0.01), "main", flat=1.0)
    p.add(ball((0.65, 0.22, 0.02), 0.11), "main")
    for z, L, k in ((-0.10, 0.62, 0.02), (0.14, 0.80, -0.03)):
        P = [V(0.66, 0.18, z * 0.4), V(0.76, 0.18 - L * 0.4, z), V(0.72 + k, 0.18 - L, z * 1.6)]
        p.add(lock(P, 0.20, 0.04, out=(1, 0, 0), root=0.5, peak=0.8, point=0.3), "main", flat=0.85)
        p.add(ball(tuple(P[2] + V(0, -0.02, 0)), 0.05, 6), "gold")


@b_("band_beads", "arm")
def _(p):
    for y, r, slot, n in ((0.36, 0.60, "main", 18), (0.20, 0.61, "gem", 18), (0.04, 0.60, "main", 18)):
        P = [(r * math.copysign(abs(math.cos(t)) ** 0.55, math.cos(t)), y, r * math.copysign(abs(math.sin(t)) ** 0.55, math.sin(t))) for t in np.linspace(0, 2 * math.pi, 28)]
        p.add(beads(P, 0.062, n), slot)
    p.add(gem((0, 0, 0), 0.10, 0.15, 0.06, turn=0).rot("y", -90).move(0.68, 0.20, 0), "gold")


@b_("band_coil", "arm")
def _(p):
    """a coil of metal wound up the arm, a gem at its head"""
    P = []
    for t in np.linspace(0, 2 * math.pi * 1.9, 40):
        r = 0.60
        P.append((r * math.copysign(abs(math.cos(t)) ** 0.5, math.cos(t)), -0.04 + 0.44 * t / (2 * math.pi * 1.9), r * math.copysign(abs(math.sin(t)) ** 0.5, math.sin(t))))
    p.add(tube(P, 0.052, 6), "main")
    p.add(ball(P[-1], 0.10, 7), "gem")
    p.add(ball(P[0], 0.07, 6), "gold")


@b_("band_wing", "arm")
def _(p):
    p.add(band(0.30, 0.10, 0.5, 0.5, 0.12, b=0.024), "main", flat=0.86)
    for i, (y, L, a) in enumerate(((0.30, 0.62, 58), (0.20, 0.52, 40), (0.10, 0.40, 22))):
        d = V(0.42, math.sin(math.radians(a)), math.cos(math.radians(a)))
        c = V(0.60, y, 0.06)
        p.add(lock([c, c + d * L * 0.5, c + d * L], 0.17, 0.05, out=(1, 0, 0), root=0.8, peak=0.45, point=0.8), "gold", flat=0.94)
    p.add(gem((0, 0, 0), 0.12, 0.14, 0.08, turn=0).rot("y", -90).move(0.66, 0.20, 0), "gem")


# ── the chest ─────────────────────────────────────────────────────────────────
D = 0.63  # (how far out a rig's straps lie: R6Rig brings them out over a suit of armour)
FR = plane((0, 0, -D), (-1, 0, 0), (0, 1, 0))  # (u = -x)
BK = plane((0, 0, D), (1, 0, 0), (0, 1, 0))


def strap(p, x0, x1, y1, slot="leather", w=0.17, t=0.05):
    """a strap over the shoulder at x0 and down to the side at x1 (its sign the side), y1"""
    s = 1 if x1 > 0 else -1
    for S, k in ((FR, -1), (BK, 1)):
        p.add(line([(k * x0, 1.02), (k * x1, y1)], S, w=w / 2, t=t), slot, flat=0.9)
    p.add(box(x0, 1.05, 0, w, 0.05, D * 2 + 0.04, 0.016), slot, flat=0.9)
    p.add(box(s * 1.075, y1 + 0.02, 0, 0.06, w * 1.15, D * 2 + 0.02, 0.016), slot, flat=0.9)


@b_("rig_bandolier", "torso")
def _(p):
    strap(p, -0.60, 0.96, -0.50)
    for k in range(6):
        t = 0.14 + k * 0.135
        x, y = -0.60 + 1.56 * t, 1.02 - 1.52 * t
        p.add(box(0, 0, -0.03, 0.13, 0.22, 0.10, 0.025).rot("z", 45).move(x, y, -D - 0.05), "main", flat=0.95)
        p.add(gem((0, 0.15, -0.03), 0.055, 0.075, 0.05, 6).rot("z", 45).move(x, y, -D - 0.05), "gem")
    p.add(buckle(0.26, 0.22).rot("z", 45).move(0.70, -0.24, -D - 0.05), "gold")


@b_("rig_harness", "torso")
def _(p):
    strap(p, -0.56, 0.96, -0.36)
    strap(p, 0.56, -0.96, -0.36)
    o = [(0.24 * math.sin(t), 0.33 + 0.24 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)]
    p.add(sheet(o, plane((0, 0, -D - 0.04), (-1, 0, 0), (0, 1, 0)), t=0.06, b=0.022), "main")
    p.add(gem((0, 0.33, -D - 0.10), 0.13, 0.13, 0.08, 8), "gem", flat=1.0)
    p.add(hoop((0, 0.33, -D - 0.09), 0.20, (0, 0, 1), 0.028, 14, 4), "gold")
    for x in (-0.50, 0.50):
        p.add(buckle(0.22, 0.20).move(x, 0.76, -D - 0.05), "gold")
        a, b, c = pouch(0.32, 0.30, 0.15)
        for m, s in ((a, "main"), (b, "main"), (c, "gold")):
            p.add(m.move(x * 1.28, -0.24, -D - 0.03), s)


@b_("rig_guard", "torso")
def _(p):
    """a breast guard on straps: two plates over the ribs and a ridge between"""
    strap(p, -0.62, -0.96, -0.20)
    strap(p, 0.62, 0.96, -0.20)
    S = plane((0, 0, -D - 0.03), (-1, 0, 0), (0, 1, 0))
    for s in (-1, 1):
        q = [(s * 0.07, 0.74), (s * 0.66, 0.78), (s * 0.80, 0.34), (s * 0.58, -0.10), (s * 0.07, -0.26)]
        q = q if s > 0 else q[::-1]
        p.add(sheet(q, S, t=0.09, b=0.04), "main", flat=0.9)
        p.add(border(q, S, w=0.055, t=0.03, b=0.01, off=0.085), "gold")
    p.add(gem((0, 0, 0), 0.10, 0.28, 0.08, turn=0).move(0, 0.26, -D - 0.12), "gem")


@b_("rig_scrolls", "torso")
def _(p):
    strap(p, 0.60, -0.96, -0.50, "main")
    for k, (t, L) in enumerate(((0.30, 0.44), (0.50, 0.50), (0.70, 0.44))):
        x, y = 0.60 - 1.56 * t, 1.02 - 1.52 * t
        z = -D - 0.13
        p.add(tube([(x - L / 2, y, z), (x + L / 2, y, z)], 0.095, 9), "white", flat=0.92)
        for s in (-1, 1):
            p.add(tube([(x + s * L / 2, y, z), (x + s * (L / 2 + 0.05), y, z)], 0.05, 7), "gold")
        p.add(tube([(x - 0.05, y, z), (x + 0.05, y, z)], 0.112, 9), "gem")


@b_("rig_cross", "torso")
def _(p):
    """a healer's chest straps: a white panel with a mark, a small bag at the side"""
    strap(p, -0.56, -0.96, -0.44, "white")
    strap(p, 0.56, 0.96, -0.44, "white")
    S = plane((0, 0, -D - 0.02), (-1, 0, 0), (0, 1, 0))
    q = [(-0.34, 0.60), (0.34, 0.60), (0.34, 0.10), (0, -0.08), (-0.34, 0.10)]
    p.add(sheet(q, S, t=0.06, b=0.025), "white")
    p.add(border(q, S, w=0.05, t=0.025, b=0.008, off=0.055), "gold")
    p.add(line([(0, 0.48), (0, 0.10)], S, w=0.06, t=0.035, off=0.055), "main")
    p.add(line([(-0.19, 0.30), (0.19, 0.30)], S, w=0.06, t=0.035, off=0.056), "main")
    for s in (-1, 1):
        p.add(tube([(s * 0.62, -0.10, -D - 0.10), (s * 0.62, -0.40, -D - 0.10)], 0.085, 8), "gem")
        p.add(tube([(s * 0.62, -0.06, -D - 0.10), (s * 0.62, 0.0, -D - 0.10)], 0.055, 7), "gold")


@b_("rig_knives", "torso")
def _(p):
    strap(p, -0.56, 0.96, -0.36, "dark")
    strap(p, 0.56, -0.96, -0.36, "dark")
    for s in (-1, 1):
        for k in range(3):
            x, y = s * (0.72 - k * 0.20), 0.62 - k * 0.27
            z = -D - 0.07
            p.add(box(x, y, z, 0.12, 0.26, 0.07, 0.02), "main", flat=1.0)
            p.add(tube([(x, y + 0.13, z), (x, y + 0.30, z)], 0.036, 6), "dark")
            p.add(ball((x, y + 0.33, z), 0.05, 6), "gem")
    p.add(gem((0, 0.32, -D - 0.08), 0.11, 0.11, 0.07, turn=0), "gem")
    p.add(hoop((0, 0.32, -D - 0.06), 0.15, (0, 0, 1), 0.03, 4, 4), "gold")


@b_("rig_core", "torso")
def _(p):
    """a crystal core in a setting of metal arms, on a harness"""
    strap(p, -0.60, -0.96, -0.30, "main", 0.14)
    strap(p, 0.60, 0.96, -0.30, "main", 0.14)
    c = V(0, 0.30, -D - 0.08)
    p.add(gem(tuple(c), 0.19, 0.24, 0.13, 8), "gem", flat=1.0)
    p.add(hoop(tuple(c + V(0, 0, 0.02)), 0.27, (0, 0, 1), 0.045, 16, 5), "gold")
    for a in (45, 135, 225, 315):
        d = V(math.sin(math.radians(a)), math.cos(math.radians(a)), 0)
        e = V(d[0] * 0.98, 0.30 + d[1] * 0.70, 0) if d[1] > 0 else V(d[0] * 1.10, 0.30 + d[1] * 0.80, 0)
        q = c + d * 0.27
        p.add(lock([q, q + d * 0.24, q + d * 0.50], 0.15, 0.06, out=(0, 0, -1), root=1, peak=0.3, point=0.7), "main", flat=0.94)
    for s in (-1, 1):
        p.add(shard((s * 0.52, 0.32, -D - 0.06), 0.07, 0.15, 0.06, 0), "gem")


# ── the legs ──────────────────────────────────────────────────────────────────
@b_("thigh_holster", "leg")
def _(p):
    for y in (0.36, 0.02):
        p.add(band(y + 0.055, y - 0.055, 0.5, 0.5, 0.125, b=0.016), "leather", flat=0.86)
    p.add(sheet([(-0.17, 0.44), (0.17, 0.44), (0.13, -0.24), (-0.05, -0.30)], side(0.64), t=0.13, b=0.04), "main")
    p.add(tube([(0.74, 0.40, -0.02), (0.76, 0.62, 0.06)], 0.062, 7), "dark")
    p.add(ball((0.76, 0.66, 0.08), 0.07, 6), "gem")
    p.add(box(0.735, 0.44, 0, 0.12, 0.06, 0.32, 0.015), "gold")


@b_("thigh_pouches", "leg")
def _(p):
    p.add(band(0.40, 0.28, 0.5, 0.5, 0.125, b=0.018), "leather", flat=0.86)
    for z, w in ((-0.24, 0.36), (0.22, 0.36)):
        for m, s in zip(pouch(w, 0.40, 0.17), ("main", "main", "gold")):
            p.add(m.rot("y", -90).move(0.63, 0.16, z), s)
    a, b, c = pouch(0.32, 0.30, 0.14)
    for m, s in ((a, "leather"), (b, "leather"), (c, "gem")):
        p.add(m.move(0.04, 0.16, -0.63), s)


@b_("thigh_knives", "leg")
def _(p):
    for y in (0.34, 0.06):
        p.add(band(y + 0.045, y - 0.045, 0.5, 0.5, 0.125, b=0.014), "dark", flat=0.86)
    for z in (-0.28, 0.0, 0.28):
        p.add(sheet([(z - 0.075, 0.36), (z + 0.075, 0.36), (z + 0.06, -0.12), (z, -0.26), (z - 0.06, -0.12)], side(0.635), t=0.07, b=0.02), "main")
        p.add(tube([(0.68, 0.36, -z), (0.68, 0.56, -z)], 0.036, 6), "dark")
        p.add(ball((0.68, 0.60, -z), 0.05, 6), "gem")


@b_("thigh_plate", "leg")
def _(p):
    p.add(band(0.10, 0.00, 0.5, 0.5, 0.115, b=0.018), "leather", flat=0.86)
    for y, h, off in ((0.46, 0.44, 0.60), (0.12, 0.42, 0.57)):
        q = [(-0.42, y), (0.42, y), (0.38, y - h * 0.7), (0, y - h), (-0.38, y - h * 0.7)]
        for S in (side(off + 0.03), plane((0, 0, -off - 0.02), (-1, 0, 0), (0, 1, 0))):
            p.add(sheet(q, S, t=0.07, b=0.03, back=True), "main", flat=0.92)
            p.add(line([q[4], q[3], q[2]], S, w=0.045, t=0.03, off=0.06), "gold")
    p.add(gem((0, 0, 0), 0.09, 0.12, 0.06, turn=0).rot("y", -90).move(0.71, 0.24, 0), "gem")


@b_("thigh_wrap", "leg")
def _(p):
    for k, y in enumerate((0.42, 0.24, 0.06, -0.12)):
        p.add(band(y + 0.10, y - 0.08, 0.5, 0.5, 0.10 + 0.012 * (k % 2), b=0.035, tilt=0.10 if k % 2 else -0.08), "main", flat=0.82)
    p.add(ball((0.62, 0.30, 0.06), 0.09), "gem")
    for z, L in ((0.0, 0.50), (0.16, 0.66)):
        p.add(lock([V(0.63, 0.28, z), V(0.72, 0.28 - L * 0.5, z + 0.04), V(0.68, 0.28 - L, z + 0.10)], 0.15, 0.035, out=(1, 0, 0), root=0.6, peak=0.7, point=0.4), "main", flat=0.85)


@b_("thigh_vials", "leg")
def _(p):
    p.add(band(0.40, 0.29, 0.5, 0.5, 0.125, b=0.018), "leather", flat=0.86)
    p.add(band(0.05, -0.04, 0.5, 0.5, 0.12, b=0.014), "leather", flat=0.86)
    for z in (-0.27, 0.0, 0.27):
        p.add(tube([(0.70, 0.30, z), (0.70, 0.02, z), (0.70, -0.06, z)], 0.085, 8, radii=[1, 1, 0.6]), "gem", flat=0.92)
        p.add(tube([(0.70, 0.30, z), (0.70, 0.38, z)], 0.06, 7), "gold")
    p.add(box(0.70, 0.14, 0, 0.21, 0.07, 0.80, 0.02), "main")


# ── auras: what floats behind (A and S) ───────────────────────────────────────
ZB = 1.02


@b_("aura_halo", "torso", sway="hang")
def _(p):
    """a broken ring of light behind the shoulders, with small points round it"""
    c = V(0, 1.45, ZB)
    for a0, a1 in ((20, 160), (200, 340)):
        P = [c + V(1.15 * math.sin(t), 1.15 * math.cos(t), 0) for t in np.radians(np.linspace(a0, a1, 16))]
        p.add(tube(P, 0.050, 6, radii=[0.3] + [1] * 14 + [0.3]), "gem")
        P = [c + V(0.92 * math.sin(t), 0.92 * math.cos(t), 0) for t in np.radians(np.linspace(a0 + 12, a1 - 12, 14))]
        p.add(tube(P, 0.028, 5), "gold")
    for a in (0, 90, 180, 270, 45, 135, 225, 315):
        d = V(math.sin(math.radians(a)), math.cos(math.radians(a)), 0)
        big = a % 90 == 0
        p.add(shard(tuple(c + d * (1.18 if big else 1.32)), 0.10 if big else 0.06, 0.24 if big else 0.14, 0.07, -a), "main" if big else "gem", flat=0.94)


@b_("aura_shards", "torso", sway="hang")
def _(p):
    for a, r, h in ((-78, 1.35, 0.34), (-46, 1.50, 0.46), (-15, 1.55, 0.58), (15, 1.55, 0.58), (46, 1.50, 0.46), (78, 1.35, 0.34)):
        d = V(math.sin(math.radians(a)), math.cos(math.radians(a)), 0)
        c = V(0, 0.62, ZB) + d * r
        p.add(shard(tuple(c), h * 0.34, h, h * 0.26, -a), "gem", flat=0.95)
        p.add(shard(tuple(c - d * (h + 0.13)), 0.05, 0.09, 0.05, -a), "main", flat=0.95)


@b_("aura_swords", "torso", sway="hang")
def _(p):
    for a in (-72, -44, 44, 72):
        d = V(math.sin(math.radians(a)), math.cos(math.radians(a)), 0)
        n = V(d[1], -d[0], 0)
        c = V(0, 0.55, ZB) + d * 0.72
        p.add(lock([c + d * 0.12, c + d * 0.60, c + d * 1.15], 0.17, 0.06, out=(0, 0, 1), root=0.9, peak=0.5, point=0.9), "gem", flat=0.97)
        p.add(tube([c - n * 0.17 + d * 0.10, c + n * 0.17 + d * 0.10], 0.042, 6), "gold")
        p.add(tube([c - d * 0.16, c + d * 0.10], 0.036, 6), "main")
        p.add(ball(tuple(c - d * 0.20), 0.05, 6), "gold")


@b_("aura_plates", "torso", sway="hang")
def _(p):
    """four floating shield plates, two each side"""
    for s in (-1, 1):
        for y, w, t in ((1.05, 0.42, 14), (0.05, 0.36, -14)):
            r = math.radians(t)
            up = V(s * math.sin(r), math.cos(r), 0)
            q = [(-w * 0.72, w * 1.05), (0, w * 1.30), (w * 0.72, w * 1.05), (w * 0.66, -w * 0.45), (0, -w * 1.25), (-w * 0.66, -w * 0.45)]
            for k in (1, -1):  # (the same on both its faces)
                S = plane((s * 1.62, y, 0.80), (-k * s * math.cos(0.9), 0, k * math.sin(0.9)), tuple(up))
                p.add(sheet(q, S, t=0.045, b=0.03), "main", flat=0.92)
                p.add(border(q, S, w=0.06, t=0.03, b=0.01, off=0.04), "gold")
                p.add(line([(0, w * 0.8), (0, -w * 0.7)], S, w=0.05, t=0.03, off=0.04), "gem")


@b_("aura_petals", "torso", sway="hang")
def _(p):
    """a flower of light opened behind the back"""
    c = V(0, 0.75, ZB)
    for r, L, w, slot, As in ((0.30, 1.05, 0.46, "main", (-90, -45, 0, 45, 90)), (0.22, 0.72, 0.34, "gem", (-112, -67, -22, 22, 67, 112))):
        for a in As:
            d = V(math.sin(math.radians(a)), math.cos(math.radians(a)), 0)
            z = V(0, 0, -0.07 if slot == "gem" else 0)
            p.add(lock([c + z + d * r, c + z + d * (r + L * 0.5) + V(0, 0, 0.06), c + z + d * (r + L)], w, 0.06, out=(0, 0, 1), root=0.35, peak=0.6, point=0.9), slot, flat=0.94)


@b_("aura_wings", "torso", sway="hang")
def _(p):
    """slim wings of light: five blades a side, apart from the back"""
    for s in (-1, 1):
        for i, (a, L) in enumerate(((22, 1.35), (42, 1.50), (62, 1.35), (84, 1.10), (108, 0.80))):
            d = V(s * math.sin(math.radians(a)), math.cos(math.radians(a)), 0.10)
            c = V(s * (0.44 + 0.05 * i), 0.78 - 0.16 * i, ZB - 0.08)
            p.add(lock([c, c + d * L * 0.45 + V(0, 0.06, 0), c + d * L], 0.24 - 0.02 * i, 0.045, out=(0, 0, 1), root=0.5, peak=0.5, point=0.9), "gem" if i % 2 else "main", flat=0.95)
        p.add(gem((s * 0.44, 0.46, ZB - 0.08), 0.12, 0.16, 0.08, turn=0), "gold")


@b_("aura_orbit", "torso", sway="hang")
def _(p):
    """three small moons on a tilted ring round the shoulders"""
    n = V(0.10, 1, 0.30)
    n = unit(n)
    u = unit(np.cross(n, V(0, 0, 1)))
    w = np.cross(n, u)
    at_ = lambda t, r=1.62: V(0, 1.10, 0.10) + u * r * math.cos(t) + w * r * math.sin(t)
    for a0 in (10, 130, 250):
        P = [at_(t) for t in np.radians(np.linspace(a0 + 14, a0 + 104, 12))]
        p.add(tube(P, 0.030, 5, radii=list(np.linspace(0.2, 1, 12))), "gold")
        c = at_(math.radians(a0 + 118))
        p.add(ball(c, 0.17), "gem", flat=0.95)
        p.add(hoop(tuple(c), 0.25, tuple(n), 0.022, 10, 4), "main")
