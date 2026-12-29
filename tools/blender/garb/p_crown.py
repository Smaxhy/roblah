"""
THE EIGHTEEN MONARCHS' SIGNATURES (Hunter/CrownSets): for each a crown and what stands at the back, one
great shape apiece, so a Monarch is known by the outline alone and stands over any S rank; and a
chest of their own for most. h_mon_<short> on the head, s_mon_<short> at the back, s_front_<short> on
the chest. Slots as p_lines'.
"""
from parts import *
from piece import piece
from p_armor import CH
from p_lines import cloth, hoop, shard, leaf
from p_hats import ring_rows
from p_over import arc, hold, plate, crown_ring
from p_star import ball, disc, feather


def h_(name, **kw):
    kw.setdefault("group", "mon_" + name)
    return piece("h_mon_" + name, "head", **kw)


def s_(name, **kw):
    kw.setdefault("group", "mon_" + name)
    return piece("s_mon_" + name, "torso", **kw)


def f_(name, **kw):
    kw.setdefault("group", "mon_" + name)
    return piece("s_front_" + name, "torso", **kw)


def back(x=0.0, y=0.0, z=0.95, deg=0.0, lean=0.0):
    """a plane at the back, facing away behind: v along `deg` from upright (toward +X), lean: its
    top away from the body"""
    a = math.radians(deg)
    return plane((x, y, z), (math.cos(a), -math.sin(a), 0), (math.sin(a), math.cos(a), lean))


def front(x=0.0, y=0.0, z=0.95, deg=0.0, lean=0.0):
    """the same facing the front: what shows over the shoulders"""
    a = math.radians(deg)
    return plane((x, y, z), (-math.cos(a), math.sin(a), 0), (math.sin(a), math.cos(a), lean))


def slab(p, q, x, y, z, deg, slot, t=0.09, b=0.03, lean=0.0, rim=None, w=0.04, flat=0.9, both=True):
    """a plate at the back, its rim on both faces"""
    S = back(x, y, z, deg, lean)
    p.add(sheet(q, S, t=t, b=b, back=True), slot, flat=flat)
    if rim:
        p.add(border(q, S, w=w, t=0.024, b=0.008, off=t - 0.004), rim, flat=0.95)
        if both:
            p.add(border([(-u, v) for u, v in q], front(x, y, z, deg, lean), w=w, t=0.024, b=0.008, off=-0.004), rim, flat=0.95)


def post(p, y=0.2, z=0.95, slot="metal", r=0.10):
    """what holds it to the back"""
    p.add(tube([(0, y, 0.52), (0, y + 0.05, z)], r, 7), slot, flat=0.9)


def round_(r, n=24, cx=0.0, cy=0.0):
    return [(cx + r * math.cos(a), cy + r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]


def sword(L, w):
    return [(-w * 0.8, 0), (w * 0.8, 0), (w, L * 0.80), (0, L), (-w, L * 0.80)]


def zig(L, w):
    """a bolt of lightning, L tall"""
    P = [(0, 0), (w * 1.5, L * 0.34), (-w * 0.4, L * 0.42), (w * 1.1, L * 0.72), (-w * 0.2, L * 0.76), (w * 0.5, L)]
    return ribbon2(P, [w * 0.75, w * 0.72, w * 0.62, w * 0.5, w * 0.4, 0.004])


# ══ FIGHTER ═══════════════════════════════════════════════════════════════════
@h_("edge")
def _(p):
    """seven swords standing in a ring"""
    y, r = 0.64, 0.70
    crown_ring(p, y, r, 0.12, 0, "metal", lean=0.01)
    for i, a in enumerate(range(-96, 97, 32)):
        L = 0.80 - 0.14 * abs(i - 3)
        p.add(hold(plate(sword(L, 0.080), 0.05, 0.022), a, r + 0.03, y + 0.16, 7), "metal", flat=0.96)
        p.add(hold(plate([(-0.14, 0), (0.14, 0), (0.11, 0.055), (-0.11, 0.055)], 0.075, 0.015), a, r + 0.045, y + 0.13, 7), "trim")
        p.add(hold(plate([(-0.016, 0.06), (0.016, 0.06), (0.006, L * 0.74), (-0.006, L * 0.74)], 0.02, 0.005), a, r + 0.10, y + 0.16, 7), "glow")
    p.add(hold(gem((0, 0, 0), 0.075, 0.12, 0.07, turn=0), 0, r + 0.09, y + 0.05), "glow")


@s_("edge")
def _(p):
    """a wheel of twelve swords, points out"""
    post(p, 0.62, 0.92)
    y = 0.86
    p.add(disc((0, y, 1.00), (0, 0, 1), 0.36, 0.10, 16, 0.03), "armor", flat=0.92)
    p.add(gem((0, 0, 0), 0.17, 0.17, 0.12, 8).rot("y", 180).move(0, y, 1.13), "glow")
    p.add(hoop((0, y, 0.98), 0.60, (0, 0, 1), 0.045, 28, 6), "trim")
    p.add(hoop((0, y, 0.98), 1.16, (0, 0, 1), 0.024, 34, 5), "glow")
    for i in range(12):
        a = 30 * i
        L = (1.46 if i in (0, 1, 2, 10, 11) else 1.24 if i in (3, 9) else 0.90) * (1.0 if i % 2 == 0 else 0.86)
        slab(p, [(u, v + 0.62) for u, v in sword(L, 0.150)], 0, y, 0.95, a, "metal", 0.055, 0.03, flat=0.96)
        S = back(0, y, 0.95, a)
        p.add(line([(0, 0.70), (0, 0.62 + L * 0.72)], S, w=0.02, t=0.018, b=0.006, off=0.05, step=None), "second", flat=0.9)
        p.add(sheet([(-0.21, 0.56), (0.21, 0.56), (0.16, 0.66), (-0.16, 0.66)], back(0, y, 0.935, a), t=0.09, b=0.02, back=True), "trim", flat=0.92)
        p.add(tube([S(0, 0.34, 0.03), S(0, 0.58, 0.03)], 0.042, 6), "leather")


@f_("edge")
def _(p):
    """three blades set in a chevron down the breast"""
    S = CH.at("f")
    q = [(-1.0, 0.90), (-0.34, 0.90), (0.0, 0.66), (0.34, 0.90), (1.0, 0.90), (1.0, 0.30), (0.46, 0.02), (0.0, -0.34), (-0.46, 0.02), (-1.0, 0.30)]
    p.add(sheet(q, S, t=0.07, b=0.022), "armor", flat=0.9)
    p.add(border(q, S, w=0.045, t=0.022, b=0.008, off=0.066), "trim", flat=0.95)
    for u, d, L in ((-0.44, -28, 0.66), (0.44, 28, 0.66), (0.0, 0, 0.92)):
        s = [(x, -v) for x, v in sword(L, 0.085)][::-1]
        p.add(sheet(at(s, u, 0.62 if u else 0.56, 1.0, d), S, t=0.05, b=0.025, off=0.075), "metal", flat=0.96)
        p.add(sheet(at([(-0.15, -0.03), (0.15, -0.03), (0.15, 0.03), (-0.15, 0.03)], u, 0.62 if u else 0.56, 1.0, d), S, t=0.07, b=0.015, off=0.075), "trim")
    p.add(on(CH, gem((0, 0, 0), 0.08, 0.11, 0.07, turn=0), "f", 0.0, 0.58, 0.16), "glow")


@h_("anvil")
def _(p):
    """a smith-king's band: an anvil on the brow, its horns out to the sides"""
    y, r = 0.52, 0.735
    crown_ring(p, y, r, 0.26, 0, "armor", lean=0.03)
    for a in range(-150, 181, 30):
        if a:
            p.add(hold(gem((0, 0, 0), 0.055, 0.055, 0.045, 6), a, r + 0.09, y + 0.13), "trim")
    p.add(hold(box(0, 0, 0, 0.44, 0.16, 0.20, 0.03), 0, r + 0.06, y + 0.10), "metal")
    p.add(hold(box(0, 0, 0, 0.26, 0.16, 0.16, 0.03), 0, r + 0.06, y + 0.24), "metal")
    p.add(hold(box(0, 0, 0, 0.66, 0.17, 0.26, 0.04), 0, r + 0.06, y + 0.40), "armor", flat=0.92)
    p.add(hold(box(0, 0, 0, 0.54, 0.03, 0.18, 0.01), 0, r + 0.06, y + 0.495), "glow")
    for s in (-1, 1):
        P = curve([(s * 0.30, y + 0.41, -0.80), (s * 0.70, y + 0.42, -0.74), (s * 1.12, y + 0.48, -0.56), (s * 1.42, y + 0.72, -0.40)], 4)
        p.add(tube(P, 0.125, 7, radii=[0.95, 1.2, 0.95, 0.04]), "armor", flat=0.9)
        p.add(tube([P[4], P[5]], 0.165, 7), "trim", flat=0.92)
        for a, L in ((58, 0.34), (90, 0.28), (122, 0.24)):
            p.add(hold(plate([(-0.15, 0), (0.15, 0), (0.13, L * 0.7), (0.05, L), (-0.05, L), (-0.13, L * 0.7)], 0.08, 0.03), s * a, r + 0.02, y + 0.23, 6), "armor", flat=0.9)


@s_("anvil")
def _(p):
    """two forge hammers crossed over a burning gear"""
    post(p, 0.45, 0.84, "armor", 0.14)
    cy = 0.62
    q = []
    for i in range(12):
        for d, r in ((-9.5, 0.86), (-6.5, 1.06), (6.5, 1.06), (9.5, 0.86)):
            a = math.radians(30 * i + d)
            q.append((r * math.sin(a), r * math.cos(a)))
    slab(p, q[::-1], 0, cy, 0.80, 0, "armor", 0.13, 0.03, rim="metal", w=0.05, both=False)
    p.add(disc((0, cy, 0.95), (0, 0, 1), 0.52, 0.05, 20, 0.02), "glow", flat=0.95)
    p.add(hoop((0, cy, 0.98), 0.54, (0, 0, 1), 0.055, 24, 6), "trim")
    for a in range(0, 180, 45):
        p.add(sheet([(-0.045, -0.52), (0.045, -0.52), (0.045, 0.52), (-0.045, 0.52)], back(0, cy, 0.97, a), t=0.045, b=0.012, back=True), "armor", flat=0.9)
    for s in (-1, 1):
        d = 38
        S = back(0, cy, 1.08 + (0.13 if s > 0 else 0), s * d)
        p.add(tube([S(0, -1.35, 0.0), S(0, 1.55, 0.0)], 0.075, 8), "leather", flat=0.92)
        for v in (-1.30, 0.95, 1.12):
            p.add(tube([S(0, v - 0.04, 0), S(0, v + 0.04, 0)], 0.105, 8), "trim")
        o = S(0, 1.60, 0)
        head, cap = Mesh(), Mesh()
        head.add(box(0, 0, 0, 0.80, 0.46, 0.44, 0.05))
        for e in (-1, 1):
            head.add(box(e * 0.45, 0, 0, 0.14, 0.56, 0.54, 0.04))
            cap.add(box(e * 0.545, 0, 0, 0.05, 0.42, 0.40, 0.012))
        p.add(head.rot("z", -s * d).move(*o), "armor", flat=0.9)
        p.add(cap.rot("z", -s * d).move(*o), "glow", flat=0.95)
        p.add(box(0, 0, 0, 0.12, 0.50, 0.48, 0.02).rot("z", -s * d).move(*o), "trim", flat=0.92)


@f_("anvil")
def _(p):
    """a furnace door: an iron slab, a barred mouth with the fire behind"""
    S = CH.at("f")
    q = [(-1.0, 0.88), (1.0, 0.88), (1.0, 0.10), (0.74, -0.32), (-0.74, -0.32), (-1.0, 0.10)]
    p.add(sheet(q, S, t=0.09, b=0.03), "armor", flat=0.88)
    p.add(border(q, S, w=0.06, t=0.03, b=0.01, off=0.086), "trim", flat=0.95)
    m = [(-0.50, 0.02), (0.50, 0.02), (0.50, 0.40), (0.30, 0.60), (-0.30, 0.60), (-0.50, 0.40)]
    p.add(sheet(m, S, t=0.03, b=0.008, off=0.088), "glow", flat=0.95)
    p.add(border([(u * 1.16, 0.30 + (v - 0.30) * 1.16) for u, v in m], S, w=0.055, t=0.07, b=0.015, off=0.088), "metal", flat=0.92)
    for u in (-0.30, -0.10, 0.10, 0.30):
        p.add(line([(u, 0.04), (u, 0.56)], S, w=0.035, t=0.05, b=0.012, off=0.11, step=None), "armor", flat=0.9)
    for u, v in ((-0.80, 0.68), (0.80, 0.68), (-0.80, 0.16), (0.80, 0.16), (0.0, -0.18), (-0.5, -0.18), (0.5, -0.18)):
        p.add(on(CH, gem((0, 0, 0), 0.055, 0.055, 0.045, 6), "f", u, v, 0.10), "metal")


@h_("wild")
def _(p):
    """a stag's antlers on a beast's skull"""
    y, r = 0.50, 0.72
    p.add(tube(arc(r + 0.06, y + 0.06, -110, 110, 19), 0.075, 6), "fur", flat=0.8)
    p.add(hold(plate([(-0.20, 0.34), (-0.26, 0.16), (-0.17, 0.0), (-0.10, -0.20), (0.0, -0.26), (0.10, -0.20), (0.17, 0.0), (0.26, 0.16), (0.20, 0.34), (0.0, 0.40)], 0.10, 0.035, puff=0.05), 0, 0.80, y + 0.16, -8), "bone", flat=0.88)
    for s in (-1, 1):
        p.add(hold(gem((s * 0.12, 0.10, -0.13), 0.055, 0.04, 0.04, 6), 0, 0.80, y + 0.16, -8), "glow")
        M = curve([(s * 0.30, 0.74, -0.56), (s * 0.72, 1.00, -0.44), (s * 1.12, 1.26, -0.22), (s * 1.26, 1.66, -0.06), (s * 1.08, 2.06, 0.02)], 4)
        p.add(tube(M, 0.10, 7, radii=[1.25, 1.05, 0.9, 0.7, 0.05]), "bone", flat=0.9)
        for k, e in ((5, (0.08, 0.48, -0.24)), (8, (0.50, 0.34, -0.10)), (11, (0.44, 0.40, 0.04)), (3, (-0.04, 0.34, -0.36))):
            c = V(*M[k])
            tip = c + V(s * e[0], e[1], e[2])
            p.add(tube(curve([c, (c + tip) / 2 + V(s * 0.09, -0.03, 0), tip], 3), 0.066, 6, radii=[1.1, 0.85, 0.05]), "bone", flat=0.9)
        p.add(tube([V(*M[1]) - V(s * 0.03, 0.02, 0), V(*M[1]) + V(s * 0.03, 0.02, 0)], 0.15, 8), "trim")


@s_("wild")
def _(p):
    """a hide at the back, three pairs of great claws rising out of it"""
    for s in (-1, 1):
        for x0, y0, x1, y1, x2, y2, k in ((0.34, 0.90, 0.96, 1.80, 0.72, 2.62, 1.12), (0.52, 0.62, 1.60, 1.24, 1.68, 2.06, 1.0), (0.52, 0.30, 1.66, 0.44, 2.10, 1.10, 0.86)):
            P = curve([(s * x0, y0, 0.60), (s * (x0 * 0.45 + x1 * 0.55), y0 * 0.55 + y1 * 0.45 - 0.05, 1.16), (s * x1, y1, 1.12), (s * x2, y2, 0.72)], 5)
            p.add(tube(P, 0.175 * k, 7, radii=[0.9, 1.1, 0.85, 0.03]), "bone", flat=0.88)
            for t in (2, 4):
                q0, q1 = V(*P[t]), V(*P[t + 1])
                d = unit(q1 - q0)
                p.add(tube([q0 - d * 0.03, q0 + d * 0.03], 0.21 * k, 7), "metal" if t == 2 else "trim", flat=0.92)
    S = free(lambda u, v: (u * (1 + 0.1 * v), 0.86 - 1.85 * max(0.0, v), 0.62 + 0.30 * v + 0.05 * math.cos(u * 3)))
    for i, (y0, w, n) in enumerate(((0.60, 0.80, 6), (0.40, 0.82, 7), (0.20, 0.86, 6), (0.0, 0.88, 7))):
        for j in range(n):
            u = lerp(-w, w, (j + 0.5) / n)
            q = at([(-0.17, 0), (0.17, 0), (0.15, -0.22), (0.02, -0.42), (-0.12, -0.24)], u, y0 + 0.10)
            p.add(sheet(q, S, t=0.07, b=0.02, off=0.03 * (i % 2) + 0.02 * i, back=True), "fur", flat=0.84)
    p.add(tube([(-0.86, 0.92, 0.60), (0, 0.80, 0.72), (0.86, 0.92, 0.60)], 0.10, 6), "trim", flat=0.9)


@f_("wild")
def _(p):
    """a hunter's trophies: fangs on a cord over crossed straps"""
    S = CH.at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.86, 0.94), (0.0, 0.18), (-s * 0.80, -0.62)], S, w=0.11, t=0.05, b=0.015, off=0.02 if s > 0 else 0.05), "leather", flat=0.9)
    for k, (h, y0, w) in enumerate(((0.20, 0.84, 0.72), (0.40, 0.88, 0.84))):
        A = np.linspace(-1, 1, 13)
        P = [(w * t, y0 - h - 0.10 + (h + 0.10) * t * t) for t in A]
        p.add(tube([S(u, v, 0.12) for u, v in P], 0.032, 5), "leather")
        n = 6 if k == 0 else 7
        for i in range(n):
            t = lerp(-0.78, 0.78, i / (n - 1))
            L = (0.34 if k else 0.24) * (1.25 - 0.5 * abs(t))
            o = S(w * t, y0 - h - 0.10 + (h + 0.10) * t * t, 0.13)
            p.add(tube(curve([o, o + V(-0.02 * np.sign(t), -L * 0.5, -0.05), o + V(-0.09 * t, -L, 0.0)], 3), 0.060, 6, radii=[1.0, 0.9, 0.04]), "bone", flat=0.92)
    p.add(on(CH, plate(star4(0.17, 0.17, 0.62), 0.06, 0.025), "f", 0.0, 0.16, 0.10), "metal", flat=0.95)
    p.add(on(CH, gem((0, 0, 0), 0.09, 0.09, 0.07, 6), "f", 0.0, 0.16, 0.17), "glow")


# ══ MAGE ══════════════════════════════════════════════════════════════════════
@h_("codex")
def _(p):
    """stars going round the brow on two rings"""
    y, r = 0.66, 0.72
    crown_ring(p, y, r, 0.10, 0, "metal", lean=0.01)
    p.add(hoop((0, 1.02, 0), 0.92, (0.30, 1, -0.16), 0.034, 32, 5), "trim")
    p.add(hoop((0, 1.02, 0), 1.10, (-0.34, 1, 0.12), 0.030, 34, 5), "glow")
    for x, y_, z, k in ((1.06, 1.36, 0.05, 0.17), (-1.06, 0.66, 0.0, 0.14), (-0.88, 1.28, -0.10, 0.13), (0.84, 0.78, -0.22, 0.12)):
        p.add(ball((x, y_, z), k * 0.72, n=8), "trim" if x > 0 else "glow", flat=0.97)
    for a, L, k in ((0, 0.62, 0.30), (180, 0.40, 0.20)):
        p.add(hold(tube([(0, 0, 0), (0, L, 0)], 0.026, 5), a, r + 0.03, y + 0.08, 4), "metal")
        p.add(hold(plate(star4(k * 0.8, k * 1.35, 0.24), 0.08, 0.05).move(0, L + k, 0), a, r + 0.05, y + 0.08, 4), "glow", flat=0.96)
    p.add(hold(gem((0, 0, 0), 0.09, 0.09, 0.07, 8), 0, r + 0.09, y + 0.05), "glow")


@s_("codex")
def _(p):
    """a great open book, its pages lifting"""
    post(p, 0.55, 0.86)
    X = [0.0, 0.4, 0.8, 1.2]

    def leafS(s, z, o):
        # (u: from the spine out to one side; both sides bend alike)
        return free(lambda u, v: (u, v, z + o * u * u * 0.5 + 0.10 * math.sin(min(1.0, abs(u) / 1.5) * math.pi)))
    for s in (-1, 1):
        def side(q):
            return [(s * u, v) for u, v in q]
        cu = sorted(s * x for x in X[1:])
        C = leafS(s, 0.86, -0.30)
        cover = side([(0.0, -0.35), (1.55, -0.18), (1.55, 1.95), (0.0, 1.78)])
        p.add(sheet(cover, C, t=0.09, b=0.02, cu=cu, back=True), "main", flat=0.9)
        p.add(border(cover, C, w=0.085, t=0.03, b=0.008, off=0.086, cu=cu), "metal", flat=0.95)
        F = lambda u, v, off=0.0, C=C: C(-u, v, -off)
        p.add(border([(-u, v) for u, v in cover], F, w=0.085, t=0.03, b=0.008, off=-0.004, cu=sorted(-c for c in cu)), "metal", flat=0.95)
        for k, (w, o, dz) in enumerate(((1.42, -0.26, 0.15), (1.30, -0.06, 0.20), (1.08, 0.26, 0.25))):
            P = leafS(s, 0.86 + dz, o)
            c2 = sorted(s * w * f for f in (0.3, 0.6, 0.85))
            p.add(sheet(side([(0.03, -0.24), (w, -0.10 + 0.04 * k), (w, 1.80 - 0.05 * k), (0.03, 1.66)]), P, t=0.03, b=0.008, cu=c2, back=True), "paper", flat=0.86)
            if k == 2:
                for y in np.linspace(0.10, 1.40, 7):
                    p.add(line(side([(0.16, y), (w * 0.5, y + 0.03), (w * 0.86, y + 0.05)]), P, w=0.024, t=0.02, b=0.004, off=0.03, step=None), "glow", flat=0.95)
        for y in (-0.22, 1.84):
            o = C(s * 1.46, y, 0.13)
            p.add(gem((0, 0, 0), 0.11, 0.11, 0.07, 4).rot("y", 180).move(*o), "trim")
    p.add(tube([(0, -0.40, 0.90), (0, 1.82, 0.90)], 0.085, 8), "metal", flat=0.9)
    p.add(sheet(star4(0.42, 0.74, 0.22), back(0, 0.72, 1.20), t=0.09, b=0.05, back=True), "glow", flat=0.96)
    p.add(hoop((0, 0.72, 1.24), 0.52, (0, 0, 1), 0.028, 26, 5), "trim")
    for x, y, d in ((1.66, 2.26, 18), (-1.76, 2.12, -24), (1.98, 1.40, 34), (-2.0, 1.16, -38)):
        S = back(x, y, 0.98, d, 0.2)
        p.add(sheet([(-0.18, -0.24), (0.18, -0.24), (0.18, 0.24), (-0.18, 0.24)], S, t=0.03, b=0.008, back=True), "paper", flat=0.9)
        p.add(line([(-0.10, 0.08), (0.10, 0.08)], S, w=0.02, t=0.012, b=0.004, off=0.028, step=None), "glow")
        p.add(line([(-0.10, -0.04), (0.06, -0.04)], S, w=0.02, t=0.012, b=0.004, off=0.028, step=None), "glow")


@f_("codex")
def _(p):
    """a great star clasp on two page-edged lapels"""
    S = CH.at("f")
    for s in (-1, 1):
        for k, (w, slot) in enumerate(((0.0, "metal"), (0.055, "paper"), (0.11, "second"))):
            q = [(s * u, v) for u, v in [(0.10, 0.10 - w), (0.96 - w, 0.62), (0.96 - w, 0.92 - w * 0.3), (0.46 + w * 0.4, 0.92 - w * 0.3)]]
            p.add(sheet(q, S, t=0.03, b=0.008, off=0.03 * k), slot, flat=0.92)
    p.add(on(CH, plate(star4(0.40, 0.56, 0.24), 0.07, 0.045), "f", 0.0, 0.34, 0.12), "metal", flat=0.96)
    p.add(on(CH, plate(star4(0.22, 0.32, 0.30), 0.05, 0.03), "f", 0.0, 0.34, 0.19), "glow", flat=0.96)
    p.add(tube([S(0.44 * math.sin(a), 0.34 + 0.44 * math.cos(a), 0.13) for a in np.linspace(0, 2 * math.pi, 24, endpoint=False)], 0.026, 5, closed=True), "trim")


@h_("storm")
def _(p):
    """a crown of lightning"""
    y, r = 0.62, 0.72
    crown_ring(p, y, r, 0.12, 0, "metal", lean=0.01)
    for a, L in ((0, 1.02), (-34, 0.80), (34, 0.80), (-66, 0.62), (66, 0.62), (-100, 0.50), (100, 0.50)):
        q = zig(L, 0.13)
        if a > 0:
            q = [(-u, v) for u, v in q][::-1]
        p.add(hold(plate(q, 0.06, 0.02), a, r + 0.03, y + 0.09, 14), "glow" if a in (0, -66, 66) else "trim", flat=0.96)
    p.add(hold(gem((0, 0, 0), 0.11, 0.11, 0.08, 6), 0, r + 0.08, y + 0.06), "glow")


@s_("storm")
def _(p):
    """nine thunder drums on an arc"""
    post(p, 0.62, 0.92)
    c, R = V(0, 0.86, 0.98), 1.44
    p.add(tube([c + V(R * math.sin(a), R * math.cos(a), 0) for a in np.radians(np.linspace(-132, 132, 30))], 0.055, 6), "metal")
    p.add(tube([c + V((R - 0.42) * math.sin(a), (R - 0.42) * math.cos(a), 0) for a in np.radians(np.linspace(-118, 118, 24))], 0.028, 5), "glow")
    for s in (-1, 1):
        p.add(tube([(0, 0.70, 0.95), c + V(s * R * math.sin(1.05), R * math.cos(1.05), 0)], 0.045, 6), "metal")
        p.add(tube([(0, 0.70, 0.95), c + V(s * R * math.sin(1.9), R * math.cos(1.9), 0)], 0.045, 6), "metal")
    for i, a in enumerate(np.radians(np.linspace(-128, 128, 9))):
        o = c + V(R * math.sin(a), R * math.cos(a), 0)
        r = 0.34 if i % 2 == 0 else 0.28
        p.add(tube([o - V(0, 0, 0.16), o + V(0, 0, 0.16)], r, 12, caps=False), "second", flat=0.92)
        for f in (-1, 1):
            z = 0.15 * f
            p.add(hoop(o + V(0, 0, z), r * 0.97, (0, 0, 1), 0.038, 12, 4), "trim")
            p.add(tube([o + V(0, 0, z * 0.6), o + V(0, 0, z * 1.15)], r * 0.88, 12), "white", flat=0.95)
            S = plane(o + V(0, 0, z + f * 0.03), (f, 0, 0), (0, 1, 0))
            p.add(sheet([(u - r * 0.1, v - r * 0.62) for u, v in zig(r * 1.24, r * 0.26)], S, t=0.02, b=0.0), "glow", flat=0.96)


@f_("storm")
def _(p):
    """one drum on the breast, bolts thrown out of it"""
    S = CH.at("f")
    q = [(-1.0, 0.88), (-0.30, 0.94), (0.30, 0.94), (1.0, 0.88), (0.86, 0.52), (0.52, 0.20), (0.0, -0.10), (-0.52, 0.20), (-0.86, 0.52)]
    p.add(sheet(q, S, t=0.05, b=0.018), "second", flat=0.9)
    p.add(border(q, S, w=0.04, t=0.02, b=0.007, off=0.046), "trim", flat=0.95)
    for s in (-1, 1):
        for d, L, x, y in ((74, 0.62, 0.26, 0.56), (112, 0.60, 0.24, 0.40)):
            b = [(s * u, v) for u, v in at(zig(L, 0.10), 0, 0, 1.0, -d)]
            p.add(sheet([(u + s * x, v + y) for u, v in b], S, t=0.045, b=0.012, off=0.06), "glow", flat=0.96)
    c = V(*S(0, 0.46, 0.10))
    p.add(tube([c + V(0, 0, 0.08), c - V(0, 0, 0.10)], 0.32, 14), "metal", flat=0.92)
    p.add(hoop(c - V(0, 0, 0.11), 0.30, (0, 0, 1), 0.045, 18, 6), "trim")
    p.add(disc(c - V(0, 0, 0.10), (0, 0, -1), 0.27, 0.03, 16, 0.01), "white", flat=0.95)
    N = plane(c - V(0, 0, 0.13), (-1, 0, 0), (0, 1, 0))
    p.add(sheet([(u - 0.03, v - 0.21) for u, v in zig(0.42, 0.085)], N, t=0.025, b=0.006), "glow", flat=0.96)


def flame(L, w, y0=0.0, s=1, n=3):
    n = min(n, 2)
    return ribbon2(curve([(0, y0), (s * w * 0.55, y0 + L * 0.35), (-s * w * 0.45, y0 + L * 0.70), (s * w * 0.65, y0 + L)], n), [w * 0.9, w, w * 0.6, 0.006])


@h_("furnace")
def _(p):
    """a crown of flame"""
    y, r = 0.60, 0.72
    crown_ring(p, y, r, 0.16, 0, "armor", lean=0.02)
    for k, a in enumerate(range(-150, 181, 30)):
        L = 0.50 + 0.46 * max(0.0, math.cos(math.radians(a))) + (0.08 if k % 2 else 0)
        w = 0.17 if k % 2 else 0.14
        p.add(hold(plate(flame(L, w, 0, 1 if a <= 0 else -1), 0.07, 0.03), a, r + 0.02, y + 0.12, 8), "trim" if k % 2 else "glow", flat=0.94)
    for a in range(-75, 76, 25):
        p.add(hold(plate([(-0.05, -0.045), (0.05, -0.045), (0.05, 0.045), (-0.05, 0.045)], 0.03, 0.01), a, r + 0.075, y + 0.08), "glow")


@s_("furnace")
def _(p):
    """a burning wheel with an iron grate"""
    post(p, 0.55, 0.88, "armor", 0.13)
    c = V(0, 0.78, 0.98)
    p.add(disc(c - V(0, 0, 0.05), (0, 0, 1), 0.86, 0.06, 24, 0.02), "glow", flat=0.95)
    p.add(disc(c - V(0, 0, 0.07), (0, 0, -1), 0.86, 0.05, 24, 0.02), "armor", flat=0.9)
    p.add(tube([c + V(0.90 * math.sin(a), 0.90 * math.cos(a), 0) for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)], 0.12, 7, closed=True), "armor", flat=0.88)
    p.add(hoop(c + V(0, 0, 0.09), 0.92, (0, 0, 1), 0.035, 28, 5), "trim")
    for x in (-0.60, -0.30, 0.0, 0.30, 0.60):
        h = math.sqrt(0.84 ** 2 - x * x)
        p.add(tube([c + V(x, -h, 0.05), c + V(x, h, 0.05)], 0.045, 6), "armor", flat=0.9)
    p.add(tube([c + V(-0.84, 0, 0.07), c + V(0.84, 0, 0.07)], 0.05, 6), "metal", flat=0.9)
    for i in range(14):
        a = 360 / 14 * i
        up = max(0.0, math.cos(math.radians(a)))
        L = (0.54 + 0.70 * up) * (1.0 if i % 2 == 0 else 0.74)
        q = flame(L, 0.19 if i % 2 == 0 else 0.15, 0.90, 1 if a <= 180 else -1)
        slab(p, q, 0, c[1], 0.94, a, "trim" if i % 2 == 0 else "glow", 0.075, 0.03, flat=0.94)
        if i % 2 == 0:
            q2 = [(u * 0.5, 0.90 + (v - 0.90) * 0.72) for u, v in q]
            p.add(sheet(q2, back(0, c[1], 0.94, a), t=0.02, b=0.006, off=0.072), "glow", flat=0.95)
            p.add(sheet([(-u, v) for u, v in q2], front(0, c[1], 0.94, a), t=0.02, b=0.006, off=-0.002), "glow", flat=0.95)


@f_("furnace")
def _(p):
    """a breast of slag, split where the fire shows"""
    S = CH.at("f")
    q = [(-1.0, 0.90), (-0.42, 0.90), (0.0, 0.74), (0.42, 0.90), (1.0, 0.90), (1.0, 0.20), (0.60, -0.26), (0.0, -0.44), (-0.60, -0.26), (-1.0, 0.20)]
    p.add(sheet(q, S, t=0.06, b=0.01), "glow", flat=0.95)
    for t in ([(-1.02, 0.92), (-0.48, 0.92), (-0.20, 0.78), (-0.30, 0.56), (-0.62, 0.44), (-1.02, 0.52)], [(1.02, 0.92), (0.48, 0.92), (0.0, 0.72), (-0.12, 0.78), (-0.22, 0.54), (0.08, 0.40), (0.42, 0.52), (0.70, 0.40), (1.02, 0.50)],
              [(-1.02, 0.46), (-0.60, 0.37), (-0.34, 0.48), (-0.16, 0.20), (-0.30, -0.10), (-0.58, -0.26), (-1.02, 0.16)], [(-0.24, 0.46), (0.04, 0.33), (0.12, 0.02), (0.02, -0.42), (-0.52, -0.30), (-0.24, -0.12), (-0.09, 0.20)],
              [(0.11, 0.33), (0.42, 0.44), (0.66, 0.34), (0.56, 0.04), (0.20, 0.02)], [(0.74, 0.35), (1.02, 0.43), (1.02, 0.18), (0.62, -0.26), (0.10, -0.42), (0.19, -0.05), (0.60, -0.02)]):
        c = np.mean(np.array(t), axis=0)
        t = [(c[0] + (u - c[0]) * (0.90 if abs(u) < 1 else 1.0), c[1] + (v - c[1]) * 0.87) for u, v in t]
        p.add(sheet(t, S, t=0.085, b=0.025, off=0.02), "armor", flat=0.9)


# ══ ASSASSIN ══════════════════════════════════════════════════════════════════
@h_("veil")
def _(p):
    """a thin moon standing behind the head, a drop of light hung from each horn"""
    p.add(tube(arc(0.80, 0.44, -100, 100, 17, dip=0.10), 0.040, 6), "metal", flat=0.95)
    p.add(hold(gem((0, 0, 0), 0.075, 0.16, 0.07, turn=0), 0, 0.83, 0.32), "glow")
    a0, R, cy, z = math.radians(38), 1.24, 0.62, 0.64
    A, K = np.linspace(a0, 2 * math.pi - a0, 26), np.linspace(-1, 1, 26)
    out = [(R * math.sin(a), R * math.cos(a)) for a in A]
    inn = []
    for a, t in zip(A, K):
        r = R - 0.32 * math.cos(t * math.pi / 2) ** 0.8
        inn.append((r * math.sin(a), 0.06 * math.cos(t * math.pi / 2) + r * math.cos(a)))
    p.add(sheet(out + inn[::-1][1:-1], plane((0, cy, z), (1, 0, 0), (0, 1, 0)), t=0.08, b=0.02, back=True), "trim", flat=0.9)
    p.add(tube([((R - 0.01) * math.sin(a), cy + (R - 0.01) * math.cos(a), z + 0.04) for a in A], 0.036, 5), "metal")
    for s in (-1, 1):
        o = V(s * R * math.sin(a0), cy + R * math.cos(a0), z + 0.04)
        p.add(shard(tuple(o), 0.075, 0.20, 0.06), "glow")
        p.add(tube([o, o - V(0, 0.34, 0)], 0.016, 4), "metal")
        p.add(shard(tuple(o - V(0, 0.44, 0)), 0.055, 0.13, 0.05), "glow")
        p.add(tube([(s * 0.76, 0.46, 0.16), (s * 0.80, 0.40, z)], 0.035, 5), "metal")


@s_("veil")
def _(p):
    """eight long veils lifting on no wind"""
    p.add(tube([(-0.72, 0.86, 0.62), (-0.3, 0.72, 0.70), (0.3, 0.72, 0.70), (0.72, 0.86, 0.62)], 0.07, 6), "metal")
    p.add(gem((0, 0, 0), 0.13, 0.20, 0.09, turn=0).rot("y", 180).move(0, 0.74, 0.80), "glow")
    for s in (-1, 1):
        for i, (x, a0, a1, L, w) in enumerate(((0.62, 52, 4, 2.30, 0.22), (0.52, 82, 34, 2.55, 0.25), (0.36, 114, 74, 2.35, 0.27), (0.18, 150, 128, 2.00, 0.28))):
            Q, c = [], V(s * x, 0.80 - 0.05 * i, 0.70 + 0.03 * i)
            n = 9
            for k in range(n):
                Q.append(c.copy())
                t = k / (n - 1)
                a = math.radians(a0 + (a1 - a0) * t + 18 * math.sin(t * 7.5 + i * 1.3))
                c = c + V(s * math.sin(a), math.cos(a), 0.22 * math.cos(t * 5 + i)) * (L / (n - 1))

            def S(u, v, off=0.0, Q=Q):
                t = min(0.999, max(0.0, v)) * (len(Q) - 1)
                j = int(t)
                a, b = Q[j], Q[j + 1]
                d = unit(b - a)
                x_ = unit(np.cross(d, V(0, 0, 1)))
                return a + (b - a) * (t - j) + x_ * u + np.cross(x_, d) * off
            q = [(-w * 0.7, 0), (w * 0.7, 0), (w, 0.35), (w * 0.8, 0.75), (w * 0.15, 1.0), (-w * 0.3, 0.86), (-w * 0.9, 0.70), (-w, 0.35)]
            cv = [k / 8 for k in range(1, 8)]
            p.add(sheet(q, S, t=0.04, b=0.0, cv=cv, back=True), "main" if i % 2 == 0 else "armor", flat=0.84)
            for e in (-1, 1):
                p.add(tube([S(e * f * w, v, 0.02) for f, v in ((0.72, 0.0), (0.84, 0.18), (0.98, 0.35), (0.90, 0.55), (0.80, 0.74), (0.2 if e > 0 else 0.62, 0.90))], 0.026, 4), "glow" if (i % 2 == 0) == (e > 0) else "trim")


@h_("venom")
def _(p):
    """two serpents rising from the brow"""
    y, r = 0.60, 0.74
    p.add(tube([(r * math.sin(a), y + 0.04 * math.sin(3 * a), -r * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)], 0.075, 7, closed=True), "armor", flat=0.9)
    p.add(tube([(0.80 * math.sin(a), y + 0.10 + 0.05 * math.sin(3 * a + 1.5), -0.80 * math.cos(a)) for a in np.linspace(-2.2, 2.2, 22)], 0.035, 5), "trim")
    p.add(hold(gem((0, 0, 0), 0.09, 0.15, 0.08, turn=0), 0, 0.84, y + 0.06), "glow")
    for s in (-1, 1):
        P = curve([(s * 0.44, 0.58, -0.62), (s * 0.96, 0.84, -0.54), (s * 0.72, 1.20, -0.56), (s * 0.44, 1.46, -0.58), (s * 0.70, 1.78, -0.72), (s * 0.72, 1.74, -0.98)], 4)
        p.add(tube(P, 0.115, 7, radii=[0.9, 1.05, 1.0, 0.9, 0.95, 0.9]), "armor", flat=0.9)
        for k in (3, 6, 9, 12, 15):
            a, b = V(*P[k]), V(*P[k + 1])
            d = unit(b - a)
            p.add(tube([a - d * 0.02, a + d * 0.02], 0.138, 7), "trim", flat=0.92)
        c = V(*P[-1])
        p.add(loft([Row(0.14, 0.06, 0.12, 0.03), Row(0.06, 0.19, 0.24, 0.06), Row(-0.05, 0.18, 0.28, 0.06), Row(-0.12, 0.10, 0.19, 0.04)]).move(c[0], c[1] + 0.02, c[2] - 0.05), "armor", flat=0.88)
        for e in (-1, 1):
            p.add(gem((0, 0, 0), 0.05, 0.05, 0.04, 6).rot("y", -e * 55).move(c[0] + e * 0.15, c[1] + 0.06, c[2] - 0.18), "glow")
            p.add(tube([(c[0] + e * 0.06, c[1] - 0.06, c[2] - 0.28), (c[0] + e * 0.06, c[1] - 0.24, c[2] - 0.27)], 0.026, 5, radii=[1, 0.1]), "bone")


@s_("venom")
def _(p):
    """a scorpion's tail, its sting looking over the head"""
    P = curve([(0, -0.45, 0.66), (0, -0.20, 1.20), (0, 0.55, 1.66), (0, 1.45, 1.80), (0, 2.25, 1.56), (0, 2.80, 0.98), (0, 2.84, 0.36)], 3)
    n = len(P)
    for i in range(1, n - 1):
        c, d = V(*P[i]), unit(V(*P[i + 1]) - V(*P[i - 1]))
        w = 0.44 * (1.0 - 0.40 * i / n)
        o = V(0, d[2], -d[1])  # (across the tail, in its own plane)
        if o[2] + 0.6 * o[1] < 0:
            o = -o
        half = 0.165
        p.add(tube([c - d * half, c - d * half * 0.55, c + d * half * 0.45, c + d * half], w, 8, radii=[0.72, 1.0, 1.0, 0.72], flat=0.86, up=o), "armor", flat=0.88)
        x = V(1, 0, 0) if np.dot(np.cross(V(1, 0, 0), d), o) > 0 else V(-1, 0, 0)
        S = plane(c + o * (w * 0.80), x, d)
        p.add(sheet([(-w * 0.62, -half * 0.9), (w * 0.62, -half * 0.9), (w * 0.72, 0), (0.0, half * 1.5), (-w * 0.72, 0)], S, t=0.075, b=0.03, back=True), "second" if i % 2 else "armor", flat=0.9)
        p.add(line([(0, -half * 0.7), (0, half * 1.1)], S, w=0.036, t=0.03, b=0.008, off=0.07, step=None), "glow" if i % 2 else "trim")
        if i % 2 == 0:
            for s in (-1, 1):
                p.add(tube([c + V(s * w * 0.8, 0, 0), c + V(s * (w + 0.30), 0, 0) + d * 0.20], 0.065, 5, radii=[1, 0.05]), "bone")
    c = V(*P[-1])
    p.add(loft([Row(0.26, 0.12, 0.16, 0.05), Row(0.10, 0.31, 0.34, 0.10), Row(-0.10, 0.31, 0.34, 0.10), Row(-0.26, 0.14, 0.16, 0.05)]).move(0, c[1], c[2] - 0.06), "armor", flat=0.88)
    p.add(tube(curve([(0, c[1] - 0.02, c[2] - 0.28), (0, c[1] - 0.06, c[2] - 0.66), (0, c[1] - 0.40, c[2] - 0.90)], 4), 0.15, 7, radii=[1.2, 0.8, 0.03]), "bone", flat=0.92)
    for s in (-1, 1):
        p.add(gem((0, 0, 0), 0.12, 0.16, 0.06, 6).rot("y", -s * 90).move(s * 0.31, c[1], c[2] - 0.06), "glow")
        # its claws, open at the sides
        A = curve([(s * 0.40, 0.10, 0.66), (s * 0.95, 0.02, 1.06), (s * 1.62, 0.30, 1.04), (s * 1.92, 0.82, 0.98)], 4)
        p.add(tube(A, 0.13, 7, radii=[0.8, 0.95, 1.0, 1.1]), "armor", flat=0.88)
        for k in (4, 8):
            p.add(tube([A[k], A[k + 1]], 0.165, 7), "trim", flat=0.92)
        o = V(*A[-1])
        for e, L, r in ((1, 0.92, 0.19), (-1, 0.74, 0.14)):
            P2 = curve([o, o + V(s * 0.30 * e + s * 0.04, L * 0.42, 0), o + V(s * 0.06 * e, L, 0)], 4)
            p.add(tube(P2, r, 7, radii=[0.95, 1.0, 0.04]), "armor" if e > 0 else "second", flat=0.88)


@h_("winter")
def _(p):
    """tall ice, close together"""
    y, r = 0.60, 0.70
    p.add(ring_rows([(y + 0.10, r + 0.02), (y + 0.10, r + 0.08, "e"), (y - 0.02, r + 0.08), (y - 0.04, r + 0.03, "e")], top=False, bottom=False), "metal", flat=0.9)
    for k, a in enumerate(range(-160, 181, 20)):
        c = max(0.0, math.cos(math.radians(a)))
        L = 0.26 + 0.86 * c ** 1.6 + (0.22 if k % 2 == 0 else 0.0)
        w = 0.115 if k % 2 == 0 else 0.085
        p.add(hold(shard((0, L * 0.5, 0), w, L * 0.62, w * 0.8), a, r + 0.02, y + 0.06, 11), "glow" if k % 2 == 0 else "armor", flat=0.97)


@s_("winter")
def _(p):
    """a snowflake as tall as a door"""
    post(p, 0.75, 0.92)
    y = 0.88
    p.add(sheet(round_(0.34, 6), back(0, y, 0.98, 30), t=0.09, b=0.04, back=True), "armor", flat=0.95)
    p.add(gem((0, 0, 0), 0.17, 0.17, 0.10, 6).rot("y", 180).move(0, y, 1.12), "glow")
    for i in range(6):
        a = 60 * i
        L = 1.74 if i in (0, 1, 5) else 1.34
        S = back(0, y, 0.95, a)
        slab(p, [(-0.105, 0.2), (0.105, 0.2), (0.09, L * 0.78), (0, L), (-0.09, L * 0.78)], 0, y, 0.95, a, "armor", 0.075, 0.035, flat=0.95)
        p.add(line([(0, 0.34), (0, L * 0.86)], S, w=0.024, t=0.02, b=0.006, off=0.07, step=None), "glow")
        for v, w in ((0.42, 0.44), (0.72, 0.54), (1.04, 0.36)):
            if v > L * 0.72:
                continue
            for s in (-1, 1):
                q = ribbon2([(s * 0.03, v), (s * w * 0.55, v + w * 0.42), (s * w, v + w * 0.78)], [0.080, 0.070, 0.006])
                p.add(sheet(q, S, t=0.06, b=0.026, back=True), "glow" if v == 0.72 else "armor", flat=0.96)
        slab(p, [(-0.06, 0.28), (0.06, 0.28), (0.075, 0.50), (0, 0.80), (-0.075, 0.50)], 0, y, 0.965, a + 30, "trim", 0.05, 0.02, flat=0.95)


@f_("winter")
def _(p):
    """ice grown over the heart"""
    S = CH.at("f")
    q = [(-0.98, 0.90), (-0.36, 0.90), (0.0, 0.60), (0.36, 0.90), (0.98, 0.90), (0.92, 0.50), (0.50, 0.30), (0.0, 0.16), (-0.50, 0.30), (-0.92, 0.50)]
    p.add(sheet(q, S, t=0.05, b=0.018), "armor", flat=0.9)
    p.add(border(q, S, w=0.035, t=0.02, b=0.007, off=0.046), "trim", flat=0.95)
    for u, v, w, h, d, sl in ((0, 0.34, 0.13, 0.44, 0, "glow"), (-0.20, 0.42, 0.10, 0.34, 28, "armor"), (0.20, 0.42, 0.10, 0.34, -28, "armor"), (-0.40, 0.52, 0.085, 0.27, 52, "glow"), (0.40, 0.52, 0.085, 0.27, -52, "glow"), (-0.12, 0.18, 0.075, 0.24, 12, "trim"), (0.12, 0.18, 0.075, 0.24, -12, "trim")):
        p.add(on(CH, gem((0, 0, 0), w, h, 0.13, turn=0), "f", u, v, 0.05, d), sl, flat=0.97)


# ══ TANKER ════════════════════════════════════════════════════════════════════
def peak(p, w, h, x, y, z, deg, slot="armor", cap="trim", t=0.24, seed=1):
    """a crag: a broken outline with a pale top"""
    rng = np.random.RandomState(seed)

    def j(k):
        return float(rng.uniform(-k, k))
    q = [(-w, 0), (w, 0), (w * 0.86, h * 0.30 + j(0.05)), (w * 0.62, h * 0.38), (w * 0.52, h * 0.66 + j(0.05)), (w * 0.28, h * 0.74), (w * 0.08 + j(0.03), h), (-w * 0.20, h * 0.80), (-w * 0.36, h * 0.60 + j(0.04)), (-w * 0.64, h * 0.52), (-w * 0.82, h * 0.24)]
    S = back(x, y, z, deg)
    p.add(sheet(q, S, t=t, b=0.06, back=True), slot, flat=0.94)
    top = [(w * 0.38, h * 0.68), (w * 0.27, h * 0.75), (w * 0.09, h * 1.02), (-w * 0.21, h * 0.82), (-w * 0.32, h * 0.66), (-w * 0.12, h * 0.74), (0.0, h * 0.60), (w * 0.16, h * 0.74)]
    p.add(sheet(top, S, t=0.05, b=0.015, off=t - 0.02), cap, flat=0.95)
    p.add(sheet([(-u, v) for u, v in top], front(x, y, z, deg), t=0.05, b=0.015, off=-0.02), cap, flat=0.95)


@h_("mountain")
def _(p):
    """a ring of peaks"""
    y, r = 0.56, 0.73
    crown_ring(p, y, r, 0.16, 0, "second", lean=0.02)
    for i, (a, w, h) in enumerate(((0, 0.30, 0.86), (-40, 0.26, 0.60), (40, 0.26, 0.64), (-80, 0.25, 0.48), (80, 0.25, 0.44), (-122, 0.24, 0.36), (122, 0.24, 0.38), (180, 0.28, 0.48))):
        f = -1 if i % 2 else 1
        q = [(-w, 0), (w, 0), (w * 0.72, h * 0.42), (w * 0.40, h * 0.50), (w * 0.06, h), (-w * 0.34, h * 0.62), (-w * 0.70, h * 0.36)]
        c = [(w * 0.27, h * 0.66), (w * 0.05, h * 1.03), (-w * 0.28, h * 0.72), (-w * 0.06, h * 0.78), (w * 0.08, h * 0.62)]
        p.add(hold(plate([(f * u, v) for u, v in q], 0.13, 0.05), a, r - 0.02, y + 0.12, 6), "armor", flat=0.94)
        p.add(hold(plate([(f * u, v) for u, v in c], 0.17, 0.02), a, r - 0.02, y + 0.12, 6), "trim", flat=0.95)
    for a in (-60, -20, 20, 60):
        p.add(hold(gem((0, 0, 0), 0.06, 0.09, 0.06, turn=0), a, r + 0.09, y + 0.09), "glow")


@s_("mountain")
def _(p):
    """the back of a throne cut from the rock, three peaks over it"""
    peak(p, 0.78, 2.05, 0.0, 1.05, 0.86, 0, seed=2, t=0.26)
    peak(p, 0.66, 1.55, -1.06, 0.76, 0.80, -10, seed=5, t=0.24)
    peak(p, 0.66, 1.48, 1.06, 0.76, 0.80, 10, seed=9, t=0.24)
    q = [(-1.30, -1.0), (1.30, -1.0), (1.42, 1.06), (1.10, 1.18), (0.0, 1.30), (-1.10, 1.18), (-1.42, 1.06)]
    slab(p, q, 0, 0.0, 0.70, 0, "armor", 0.24, 0.05, rim="trim", w=0.08, both=False)
    for x in (-0.98, 0.98):
        p.add(boxy(1.25, -1.10, 0.20, 0.20, 0.06, 0.05).move(x, 0, 0.96), "second", flat=0.9)
        for y in (1.29, -1.07):
            p.add(boxy(y + 0.08, y - 0.08, 0.27, 0.27, 0.06, 0.04).move(x, 0, 0.96), "trim", flat=0.92)
    S = back(0, 0.10, 0.94)
    p.add(sheet(star4(0.44, 0.80, 0.32), S, t=0.09, b=0.045, back=True), "metal", flat=0.95)
    p.add(gem((0, 0, 0), 0.17, 0.27, 0.12, turn=0).rot("y", 180).move(0, 0.10, 1.05), "glow")
    for y in (-0.72, 0.92):
        p.add(line([(-0.68, y), (0.68, y)], back(0, 0, 0.94), w=0.035, t=0.03, b=0.01, step=None), "glow")


@f_("mountain")
def _(p):
    """cut stone laid in steps"""
    S = CH.at("f")
    for i, (y1, y0, w) in enumerate(((0.92, 0.58, 1.02), (0.56, 0.22, 0.86), (0.20, -0.14, 0.62), (-0.16, -0.46, 0.36))):
        n = (4, 3, 3, 1)[i]
        for j in range(n):
            u0, u1 = lerp(-w, w, j / n) + 0.012, lerp(-w, w, (j + 1) / n) - 0.012
            p.add(sheet([(u0, y0), (u1, y0), (u1, y1), (u0, y1)], S, t=0.12 - 0.012 * ((i + j) % 2), b=0.035), "armor" if (i + j) % 2 else "second", flat=0.92)
    for s in (-1, 1):
        p.add(line([(s * 1.0, 0.57), (s * 0.88, 0.57), (s * 0.88, 0.21), (s * 0.64, 0.21), (s * 0.64, -0.15), (s * 0.38, -0.15), (s * 0.38, -0.47), (0, -0.47)], S, w=0.035, t=0.03, b=0.01, off=0.10, step=None), "trim", flat=0.95)
    p.add(on(CH, gem((0, 0, 0), 0.15, 0.22, 0.10, turn=0), "f", 0.0, 0.39, 0.12), "glow")


@h_("bastion")
def _(p):
    """over a winged helm: a halo set with blades, and a crest of gold"""
    p.add(hoop((0, 0.86, 0.10), 0.86, (0, 0, 1), 0.055, 32, 6), "trim", flat=0.98)
    for i, a in enumerate(range(-84, 85, 14)):
        L = (0.52 if i % 2 == 0 else 0.30) * (1.25 - 0.35 * abs(a) / 84)
        d = math.radians(a)
        S = plane((0, 0.86, 0.06), (math.cos(d), -math.sin(d), 0), (math.sin(d), math.cos(d), 0))
        p.add(sheet([(-0.065, 0.86), (0.065, 0.86), (0.0, 0.86 + L)], S, t=0.06, b=0.022, back=True), "metal" if i % 2 == 0 else "glow", flat=0.96)
    p.add(hold(plate([(-0.12, 0), (0.12, 0), (0.08, 0.32), (0, 0.46), (-0.08, 0.32)], 0.10, 0.03), 0, 0.74, 0.52), "trim", flat=0.95)
    p.add(hold(gem((0, 0, 0), 0.07, 0.12, 0.07, turn=0), 0, 0.85, 0.68), "glow")


@s_("bastion")
def _(p):
    """two gates of a last keep, folded like wings"""
    post(p, 0.55, 0.84)
    p.add(boxy(1.02, -0.30, 0.20, 0.13, 0.05, 0.04).move(0, 0, 0.80), "metal", flat=0.9)
    for s in (-1, 1):
        d, x, y, z = s * 16, s * 1.10, 0.90, 0.86
        q = [(-0.64, -1.30), (0.0, -1.62), (0.64, -1.30), (0.72, 0.76), (0.54, 1.18), (0.0, 1.42), (-0.54, 1.18), (-0.72, 0.76)]
        slab(p, q, x, y, z, d, "armor", 0.12, 0.04, rim="trim", w=0.10)
        S = back(x, y, z, d)
        for T, o in ((S, 0.116), (front(x, y, z, d), -0.004)):
            p.add(sheet([(-0.075, -1.36), (0.075, -1.36), (0.075, 1.18), (-0.075, 1.18)], T, t=0.04, b=0.014, off=o), "metal", flat=0.95)
            p.add(sheet([(-0.58, 0.22), (0.58, 0.22), (0.58, 0.37), (-0.58, 0.37)], T, t=0.04, b=0.014, off=o), "metal", flat=0.95)
            p.add(sheet(at(star4(0.32, 0.50, 0.34), 0, 0.295), T, t=0.07, b=0.03, off=o), "trim", flat=0.95)
        p.add(gem((0, 0, 0), 0.13, 0.17, 0.10, turn=0).rot("y", 180).move(*S(0, 0.295, 0.20)), "glow")
        for u, v in ((-0.42, 0.92), (0.42, 0.92), (-0.44, -1.02), (0.44, -1.02)):
            p.add(gem((0, 0, 0), 0.06, 0.06, 0.045, 6).rot("y", 180).move(*S(u, v, 0.13)), "metal")


def surl(x, y, k, s=1, w=0.20, n=16):
    """a wave: it rises, breaks and curls in on itself -> its outline"""
    P, W = [], []
    for t in np.linspace(0, 1, n):
        if t < 0.45:
            u = t / 0.45
            P.append((-0.95 + 0.62 * u, -0.80 + 1.35 * u ** 1.3))
        else:
            u = (t - 0.45) / 0.55
            a = math.pi - u * math.pi * 1.55
            r = 0.52 * (1 - 0.66 * u)
            P.append((0.19 + r * math.cos(a), 0.55 + r * math.sin(a)))
        W.append(w * (1.15 - 0.95 * t))
    return [(s * k * u + x, k * v + y) for u, v in ribbon2(P, W)]


@h_("tide")
def _(p):
    """waves breaking round the brow, coral and pearls between"""
    y, r = 0.60, 0.72
    crown_ring(p, y, r, 0.12, 0, "metal", lean=0.01)
    for i, (a, k) in enumerate(((0, 0.50), (-40, 0.42), (40, 0.42), (-80, 0.34), (80, 0.34), (-118, 0.26), (118, 0.26))):
        p.add(hold(plate(surl(0, 0.72 * k, k, 1 if a <= 0 else -1, 0.25), 0.07, 0.02), a, r + 0.03, y + 0.10, 8), "trim" if i % 2 == 0 else "armor", flat=0.95)
        p.add(hold(ball((0, 0, 0), 0.055, n=7), a, r + 0.10, y + 0.06), "white", flat=0.98)
    for s in (-1, 1):
        for a, L, b in ((20, 0.70, 1), (60, 0.56, -1)):
            m = Mesh()
            m.add(tube([(0, 0, 0), (0.03 * b, L * 0.5, 0), (-0.02 * b, L, 0)], 0.045, 5, radii=[1.2, 1, 0.5]))
            m.add(tube([(0.02 * b, L * 0.40, 0), (0.18 * b, L * 0.80, 0)], 0.034, 5, radii=[1, 0.5]))
            m.add(tube([(0.01 * b, L * 0.58, 0), (-0.16 * b, L * 0.92, 0)], 0.032, 5, radii=[1, 0.5]))
            p.add(hold(m, s * a, r + 0.06, y + 0.10, 8), "bone", flat=0.95)
    p.add(hold(gem((0, 0, 0), 0.10, 0.10, 0.07, 8), 0, r + 0.12, y + 0.05), "glow")


@s_("tide")
def _(p):
    """one great wave, about to break over the shoulder"""
    post(p, 0.40, 0.84, "armor", 0.12)
    for i, (x, y, k, z, w, slot) in enumerate(((0.10, 1.12, 1.95, 0.90, 0.27, "armor"), (-0.02, 0.98, 1.52, 1.00, 0.21, "main"), (-0.12, 0.82, 1.10, 1.10, 0.18, "trim"))):
        q = surl(x, y, k, 1, w)
        S = back(0, 0, z)
        p.add(sheet(q, S, t=0.10, b=0.03, back=True), slot, flat=0.9)
        # (a line of foam along the middle of each water, and at the outer lip of the great one)
        mid = [((q[k][0] + q[-1 - k][0]) / 2, (q[k][1] + q[-1 - k][1]) / 2) for k in range(len(q) // 2)]
        for T, o, m in ((S, 0.095, 1), (front(0, 0, z), -0.004, -1))[: 2 if i == 0 else 1]:
            p.add(line([(m * u, v) for u, v in mid[1:-1]], T, w=0.05 if i == 0 else 0.03, t=0.03, b=0.01, off=o, step=None, taper=[0.6, 1, 0.5]), "white" if i < 2 else "glow", flat=0.96)
    # the foam: fingers along the crest
    cx, cy = 0.10 + 1.95 * 0.19, 1.12 + 1.95 * 0.55
    for a in np.linspace(172, -20, 10):
        u = (180 - a) / 279
        r = 1.95 * (0.52 * (1 - 0.66 * u) + 0.27 * (0.72 - 0.52 * u))
        c = V(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)), 0.95)
        d = math.radians(a - 58)
        P = curve([c, c + V(0.20 * math.cos(d), 0.20 * math.sin(d), 0.02), c + V(0.36 * math.cos(d - 0.8), 0.36 * math.sin(d - 0.8), 0.02)], 3)
        p.add(tube(P, 0.10, 6, radii=[1.15, 0.9, 0.35]), "white", flat=0.97)
    for x, y, r in ((1.62, 1.00, 0.11), (1.40, 0.62, 0.075), (-1.36, 0.45, 0.10), (1.86, 1.52, 0.08), (-1.62, 0.90, 0.07)):
        p.add(ball((x, y, 1.0), r, n=7), "glow", flat=0.98)
    for s in (-1, 1):
        p.add(sheet(surl(s * 0.62, -0.10, 0.80, -s, 0.24), back(0, 0, 0.84), t=0.09, b=0.03, back=True), "main", flat=0.9)


@f_("tide")
def _(p):
    """scales of a deep fish, a rope of pearls and a shell over them"""
    S = CH.at("f")
    for k in range(5):
        y, n = 0.84 - 0.22 * k, (7, 6, 7, 6, 5)[k]
        for i in range(n):
            u = (i - (n - 1) / 2) * 0.29
            q = [(u - 0.155, y), (u + 0.155, y), (u + 0.15, y - 0.17), (u + 0.08, y - 0.28), (u, y - 0.32), (u - 0.08, y - 0.28), (u - 0.15, y - 0.17)]
            p.add(sheet(q, S, t=0.045, b=0.018, off=0.018 * (5 - k)), "armor" if (i + k) % 2 else "trim", flat=0.92)
    for t in np.linspace(-1, 1, 11):
        p.add(ball(tuple(S(0.80 * t, 0.38 + 0.48 * t * t, 0.17)), 0.062, n=5), "white", flat=0.98)
    for i, a in enumerate(range(-60, 61, 20)):
        q = at([(-0.035, 0.0), (0.035, 0.0), (0.085, 0.26), (0.0, 0.31), (-0.085, 0.26)], 0, 0, 1.0, -a)
        p.add(sheet([(u, 0.14 + v) for u, v in q], S, t=0.09, b=0.025, off=0.13), "bone", flat=0.93)
    p.add(on(CH, gem((0, 0, 0), 0.08, 0.08, 0.06, 8), "f", 0.0, 0.14, 0.22), "glow")


# ══ RANGER ════════════════════════════════════════════════════════════════════
def arrow(L, w=0.028, head=0.12):
    return [(-w, 0), (w, 0), (w, L - head * 1.7), (head, L - head * 1.9), (0, L), (-head, L - head * 1.9), (-w, L - head * 1.7)]


@h_("horizon")
def _(p):
    """a half sun on the brow, its rays arrows"""
    y, r = 0.60, 0.73
    p.add(tube(arc(r + 0.05, y, -140, 140, 23), 0.055, 6), "metal", flat=0.95)
    p.add(tube(arc(r + 0.07, y + 0.11, -70, 70, 15), 0.028, 5), "trim")
    for i, a in enumerate(range(-70, 71, 14)):
        L = (0.92 if i % 2 == 1 else 0.56) * (1 - 0.28 * abs(a) / 70)
        p.add(hold(plate(arrow(L, 0.026, 0.11 if i % 2 == 1 else 0.075), 0.05, 0.016).rot("z", -a * 0.55), a * 0.50, r + 0.07, y + 0.08, 4), "metal" if i % 2 == 1 else "glow", flat=0.96)
    p.add(hold(plate([(0.26 * math.cos(a), 0.26 * math.sin(a)) for a in np.linspace(0, math.pi, 11)], 0.08, 0.03), 0, r + 0.09, y), "trim", flat=0.95)
    p.add(hold(gem((0, 0.09, 0), 0.075, 0.075, 0.06, 8), 0, r + 0.17, y), "glow")


@s_("horizon")
def _(p):
    """the sun coming up behind the shoulders, its rays arrows, a great bow lying under it"""
    post(p, 0.55, 0.86)
    cy = 0.96
    q = [(0.78 * math.cos(a), 0.78 * math.sin(a)) for a in np.linspace(-0.12, math.pi + 0.12, 20)]
    slab(p, q, 0, cy, 0.88, 0, "trim", 0.09, 0.03, rim="metal", w=0.07)
    for T, o, m in ((back(0, cy, 0.88), 0.086, 1), (front(0, cy, 0.88), -0.004, -1)):
        p.add(sheet([(m * u * 0.62, v * 0.62) for u, v in q], T, t=0.03, b=0.01, off=o), "glow", flat=0.95)
    for i, a in enumerate(np.linspace(-84, 84, 11)):
        big = i % 2 == 1
        L = 1.52 if i == 5 else 1.34 if big else 0.62
        slab(p, [(u, v + 0.84) for u, v in arrow(L, 0.04, 0.17 if big else 0.12)], 0, cy, 0.90, a, "metal" if big else "trim", 0.06, 0.02, flat=0.95)
        if big:
            for s in (-1, 1):
                p.add(sheet([(s * 0.03, 0.88), (s * 0.15, 1.02), (s * 0.15, 1.22), (s * 0.03, 1.12)], back(0, cy, 0.90, a), t=0.045, b=0.012, back=True), "white", flat=0.95)
    B = [V(1.74 * t, -0.52 * (1 - abs(t) ** 1.8) + 0.26 * max(0.0, (abs(t) - 0.78) / 0.22) ** 1.5, 0) for t in np.linspace(-1, 1, 21)]
    o = V(0, 0.60, 1.06)
    p.add(tube([o + b for b in B], 0.095, 7, radii=[0.35, 0.75, 1.0, 1.2, 1.0, 0.75, 0.35]), "armor", flat=0.9)
    p.add(tube([o + b + V(0, -0.05, 0.07) for b in B[2:-2]], 0.030, 5), "metal")
    p.add(tube([o + B[0], o + B[-1]], 0.018, 4), "glow")
    for k in (3, 6, 9, 11, 14, 17):
        d = unit(B[k + 1] - B[k - 1])
        p.add(tube([o + B[k] - d * 0.05, o + B[k] + d * 0.05], 0.135, 8), "metal")


@f_("horizon")
def _(p):
    """an archer's harness: a broad baldric with three arrows through it"""
    S = CH.at("f")
    p.add(line([(-0.92, 0.94), (0.86, -0.52)], S, w=0.20, t=0.06, b=0.02, off=0.03), "armor", flat=0.9)
    for e in (-1, 1):
        p.add(line([(-0.92 + e * 0.02, 0.94 + e * 0.19), (0.86 + e * 0.02, -0.52 + e * 0.19)], S, w=0.026, t=0.02, b=0.007, off=0.088), "trim", flat=0.95)
    for i, (u, v) in enumerate(((-0.40, 0.34), (-0.10, 0.12), (0.20, -0.10))):
        a = at(arrow(0.94, 0.03, 0.11), 0, 0, 1.0, -38 + 4 * i)
        p.add(sheet([(x + u, y + v) for x, y in a], S, t=0.045, b=0.014, off=0.10), "metal" if i != 1 else "glow", flat=0.96)
    q = [(0.12, 0.92), (1.0, 0.92), (1.0, 0.44), (0.66, 0.30), (0.28, 0.56)]
    p.add(sheet(q, S, t=0.06, b=0.02), "armor", flat=0.9)
    p.add(border(q, S, w=0.035, t=0.02, b=0.007, off=0.056), "trim", flat=0.95)
    p.add(on(CH, plate([(0.20 * math.cos(a), 0.20 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)], 0.06, 0.02), "f", 0.62, 0.64, 0.07), "trim", flat=0.95)
    p.add(on(CH, gem((0, 0, 0), 0.10, 0.10, 0.07, 8), "f", 0.62, 0.64, 0.14), "glow")


@h_("sky")
def _(p):
    """a circlet of long feathers swept back"""
    p.add(tube(arc(0.82, 0.42, -118, 118, 19, dip=0.09), 0.045, 6), "metal", flat=0.95)
    p.add(hold(gem((0, 0, 0), 0.085, 0.15, 0.07, turn=0), 0, 0.88, 0.32), "glow")
    for s in (-1, 1):
        for i, (y, L, up, w) in enumerate(((0.44, 1.30, 1.15, 0.155), (0.42, 1.22, 0.78, 0.15), (0.38, 1.06, 0.44, 0.14), (0.32, 0.84, 0.14, 0.125))):
            feather(p, (s * (0.80 + 0.02 * i), y, -0.18 + 0.05 * i), (s * (0.62 + 0.05 * i), up, 0.70), (s, 0.0, -0.35), L, w, "armor" if i % 2 == 0 else "trim", t=0.045, vein="glow" if i == 0 else None)
        p.add(gem((0, 0, 0), 0.11, 0.11, 0.07, 6).rot("y", -s * 78).move(s * 0.88, 0.42, -0.18), "metal")
        for i, (a, L, d) in enumerate(((14, 0.30, 26), (27, 0.26, 40), (40, 0.22, 54))):
            p.add(hold(plate(leaf(0.06, L), 0.04, 0.018).rot("z", -s * d), s * a, 0.84, 0.44), "armor" if i % 2 == 0 else "trim", flat=0.95)


@s_("sky")
def _(p):
    """four sails set to the wind"""
    p.add(boxy(1.00, 0.30, 0.17, 0.14, 0.05, 0.04).move(0, 0, 0.70), "metal", flat=0.9)
    p.add(gem((0, 0, 0), 0.12, 0.20, 0.09, turn=0).rot("y", 180).move(0, 0.66, 0.88), "glow")
    for s in (-1, 1):
        for up, (root, tip, low, slot, bow) in enumerate((((0.12, 0.88), (2.25, 2.50), (1.50, 0.30), "armor", 0.34), ((0.12, 0.45), (2.05, -0.30), (0.92, -1.10), "trim", 0.24))):
            r0, T, Lw = V(s * root[0], root[1], 0.80), V(s * tip[0], tip[1], 0.92), V(s * low[0], low[1], 1.06)

            def S(u, v, off=0.0, r0=r0, T=T, Lw=Lw, bow=bow, s=s):
                # u along the yard (0 its root, 1 its tip; mirrored on the left), v down toward the foot
                u = u * s
                o = r0 + (T - r0) * u + (Lw - (r0 + T) / 2) * v
                return o + V(0, 0, bow * math.sin(math.pi * min(1.0, max(0.0, u * 0.5 + v * 0.5))) + off)
            q = [(s * u, v) for u, v in ((0.03, 0.0), (0.98, 0.0), (0.86, 0.30), (0.72, 0.62), (0.52, 1.0), (0.34, 0.62), (0.14, 0.30))]
            # (the outline goes round the other way here: v runs down)
            p.add(sheet(q, lambda u, v, off=0.0, S=S: S(u, v, off), t=0.045, b=0.0, cu=4, cv=4, back=True).flip(), slot, flat=0.86)
            p.add(tube(curve([tuple(S(s * u, 0.0, 0.02)) for u in (0.0, 0.25, 0.5, 0.75, 1.02)], 3), 0.060, 6, radii=[1.3, 1.1, 0.9, 0.7, 0.25]), "metal", flat=0.92)
            p.add(tube([S(s * u, v, 0.03) for u, v in ((0.98, 0.0), (0.86, 0.30), (0.72, 0.62), (0.52, 1.0), (0.34, 0.62), (0.14, 0.30))], 0.032, 5), "glow" if up == 0 else "metal")
            for a, b in (((0.30, 0.0), (0.42, 0.78)), ((0.62, 0.0), (0.62, 0.80))):
                p.add(tube([S(s * lerp(a[0], b[0], t), lerp(a[1], b[1], t), 0.02) for t in (0, 0.33, 0.66, 1)], 0.034, 4), "metal")


@f_("sky")
def _(p):
    """a collar of long feathers"""
    S = CH.at("f")
    for k, (y, L, n, w) in enumerate(((0.62, 0.62, 7, 0.86), (0.78, 0.48, 6, 0.80))):
        for i in range(n):
            t = lerp(-1, 1, i / (n - 1))
            d = 24 * t
            q = [(-0.06, 0), (0.06, 0), (0.135, -L * 0.42), (0.115, -L * 0.76), (0.0, -L), (-0.115, -L * 0.76), (-0.135, -L * 0.42)]
            u, v = w * t, y + 0.10 * t * t
            p.add(sheet(at(q, u, v, 1.0, d), S, t=0.045, b=0.016, off=0.05 * k + 0.012 * (i % 2)), "armor" if (i + k) % 2 == 0 else "trim", flat=0.9)
    p.add(tube([S(0.90 * t, 0.80 + 0.12 * t * t, 0.11) for t in np.linspace(-1, 1, 13)], 0.055, 6), "metal", flat=0.95)
    p.add(on(CH, gem((0, 0, 0), 0.13, 0.19, 0.09, turn=0), "f", 0.0, 0.74, 0.16), "glow")


@h_("host")
def _(p):
    """a general's crown with a tall crest of plumes"""
    y, r = 0.58, 0.73
    crown_ring(p, y, r, 0.18, 0, "metal", lean=0.02)
    for a, L in ((0, 0.40), (-32, 0.28), (32, 0.28), (-64, 0.22), (64, 0.22), (-100, 0.18), (100, 0.18)):
        p.add(hold(plate([(-0.13, 0), (0.13, 0), (0.15, L * 0.45), (0, L), (-0.15, L * 0.45)], 0.055, 0.02), a, r + 0.02, y + 0.15, 7), "metal", flat=0.95)
        p.add(hold(gem((0, 0, 0), 0.055, 0.07, 0.05, turn=0), a, r + 0.10, y + 0.09), "glow" if a == 0 else "main")
    for i, t in enumerate(np.linspace(0, 1, 8)):
        a = math.radians(lerp(-34, 80, t))
        c = V(0, 0.84 * math.cos(a) + 0.06, 0.76 * math.sin(a))
        d = V(0, math.cos(a), math.sin(a) + 0.35)
        L = 0.90 + 0.34 * math.sin(math.pi * min(1, t * 1.1))
        for e in (-1, 1):
            feather(p, c + V(e * 0.05, 0, 0), d + V(e * 0.16, 0, 0), (e, 0, 0.0), L, 0.15, "main" if (i + (e > 0)) % 2 else "armor", t=0.05)
    p.add(tube([(0, 0.84 * math.cos(a) + 0.07, 0.76 * math.sin(a)) for a in np.radians(np.linspace(-50, 90, 12))], 0.085, 6), "metal", flat=0.92)


@s_("host")
def _(p):
    """an army's spears and their colours"""
    p.add(tube([(-0.95, 0.50, 0.78), (0, 0.40, 0.90), (0.95, 0.50, 0.78)], 0.08, 7), "metal", flat=0.92)
    p.add(disc((0, 0.44, 0.94), (0, 0, 1), 0.27, 0.07, 14, 0.025), "metal", flat=0.95)
    p.add(gem((0, 0, 0), 0.13, 0.13, 0.09, 8).rot("y", 180).move(0, 0.44, 1.06), "glow")
    for i, (d, L) in enumerate(((0, 2.45), (-19, 2.25), (19, 2.25), (-38, 2.00), (38, 2.00), (-58, 1.70), (58, 1.70))):
        x, z = 0.27 * d / 19, 0.88 + 0.05 * (i % 2)
        S = back(x, 0.45, z, d)
        p.add(tube([S(0, -1.05, 0), S(0, L - 0.35, 0)], 0.048, 6), "wood", flat=0.92)
        h = [(-0.06, 0), (0.06, 0), (0.15, 0.14), (0, 0.56), (-0.15, 0.14)]
        p.add(sheet([(u, v + L - 0.38) for u, v in h], back(x, 0.45, z - 0.03, d), t=0.06, b=0.028, back=True), "metal", flat=0.96)
        p.add(tube([S(0, L - 0.46, 0), S(0, L - 0.36, 0)], 0.080, 7), "trim")
        top = S(0, L - 0.56, 0)
        if d == 0:
            W = 0.38
            F = free(lambda u, v, o=top: (o[0] + u, o[1] + v, o[2] + 0.07 + 0.05 * math.sin(v * 5)))
            q = [(W, 0), (-W, 0), (-W, -0.92), (0, -1.16), (W, -0.92)]
            p.add(sheet(q, F, t=0.04, b=0.01, cv=3, back=True), "main", flat=0.86)
            p.add(border(q, F, w=0.05, t=0.02, b=0.006, off=0.036, cv=3), "trim", flat=0.95)
            p.add(tube([(-W - 0.06, top[1], top[2] + 0.05), (W + 0.06, top[1], top[2] + 0.05)], 0.036, 5), "metal")
            p.add(sheet(at(star4(0.20, 0.32, 0.28), 0, -0.48), F, t=0.04, b=0.018, off=0.036), "trim", flat=0.96)
        else:
            s = 1 if d > 0 else -1
            F = free(lambda u, v, o=top, s=s: (o[0] + u, o[1] + v - 0.10 * abs(u) + 0.05 * math.sin(abs(u) * 7), o[2] + 0.04 + 0.07 * math.sin(abs(u) * 6 - v * 2)))
            q = [(s * u, v) for u, v in ((0.03, 0.0), (0.80, -0.08), (0.58, -0.27), (0.80, -0.48), (0.03, -0.56))]
            p.add(sheet(q, F, t=0.04, b=0.01, cu=4, back=True), "main" if i % 4 in (1, 2) else "armor", flat=0.86)


@f_("host")
def _(p):
    """a marshal's breast: a sash, braids across, a row of medals"""
    S = CH.at("f")
    p.add(line([(0.94, 0.96), (-0.90, -0.50)], S, w=0.17, t=0.05, b=0.016, off=0.03), "white", flat=0.9)
    for e in (-1, 1):
        p.add(line([(0.94, 0.96 + e * 0.17), (-0.90, -0.50 + e * 0.17)], S, w=0.026, t=0.02, b=0.007, off=0.076), "trim", flat=0.95)
    for i, y in enumerate((0.72, 0.46, 0.20, -0.06)):
        w = 0.60 - 0.07 * i
        for s in (-1, 1):
            p.add(tube([S(0, y, 0.12), S(s * w * 0.5, y - 0.07, 0.13), S(s * w, y + 0.03, 0.12)], 0.034, 5), "metal")
            p.add(on(CH, gem((0, 0, 0), 0.055, 0.055, 0.045, 6), "f", s * w, y + 0.03, 0.12), "trim")
    for i, u in enumerate((-0.82, -0.64, -0.46)):
        p.add(sheet([(u - 0.065, 0.66), (u + 0.065, 0.66), (u + 0.065, 0.48), (u, 0.42), (u - 0.065, 0.48)], S, t=0.04, b=0.01, off=0.10), "white" if i == 1 else "second", flat=0.95)
        p.add(on(CH, plate(star4(0.10, 0.10, 0.52), 0.035, 0.012), "f", u, 0.36, 0.11), "glow" if i == 1 else "metal", flat=0.96)


# ══ HEALER ════════════════════════════════════════════════════════════════════
def petal(w, L):
    return [(-w * 0.28, 0), (w * 0.28, 0), (w * 0.86, L * 0.36), (w, L * 0.62), (w * 0.66, L * 0.88), (w * 0.16, L), (0, L * 0.94), (-w * 0.16, L), (-w * 0.66, L * 0.88), (-w, L * 0.62), (-w * 0.86, L * 0.36)]


def bloom(r=0.17, n=5, heart=0.05):
    a, b = Mesh(), Mesh()
    for i in range(n):
        a.add(plate([(-r * 0.16, 0), (r * 0.16, 0), (r * 0.56, r * 0.60), (r * 0.30, r * 0.96), (-r * 0.30, r * 0.96), (-r * 0.56, r * 0.60)], 0.035, 0.0).rot("x", 20).rot("z", 360 / n * i))
    b.add(gem((0, 0, -0.05), heart, heart, 0.05, 8))
    return a, b


@h_("bloom")
def _(p):
    """branches grown into a crown, in blossom"""
    y, r = 0.50, 0.80
    for k in (0, 1):
        p.add(tube([((r + 0.03 * math.sin(5 * a + k * 3)) * math.sin(a), y + 0.05 * math.sin(4 * a + k * math.pi), -(r + 0.03 * math.sin(5 * a + k * 3)) * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 30, endpoint=False)], 0.040, 5, closed=True), "wood", flat=0.9)
    for s in (-1, 1):
        M = curve([(s * 0.52, 0.52, -0.60), (s * 0.84, 0.92, -0.50), (s * 0.94, 1.34, -0.30), (s * 0.74, 1.76, -0.14)], 4)
        p.add(tube(M, 0.065, 6, radii=[1.25, 1.0, 0.8, 0.35]), "wood", flat=0.9)
        for k, e, z in ((4, (0.36, 0.30, 0.02), 0.22), (7, (0.32, 0.32, 0.10), 0.20), (6, (-0.28, 0.34, -0.10), 0.20), (12, (0.0, 0.06, 0.0), 0.22)):
            c = V(*M[k])
            t = c + V(s * e[0], e[1], e[2])
            p.add(tube([c, (c + t) / 2 + V(0, -0.02, 0), t], 0.040, 5, radii=[1.1, 0.8, 0.4]), "wood", flat=0.9)
            a_, b_ = bloom(z)
            p.add(a_.move(*(t + V(0, 0, -0.05))), "bone", flat=0.95)
            p.add(b_.move(*(t + V(0, 0, -0.05))), "glow")
    for i, a in enumerate((-100, -72, -46, -20, 20, 46, 72, 100, 135, -135, 180)):
        p.add(hold(plate(leaf(0.09, 0.32), 0.04, 0.018).rot("z", (-1 if a > 0 else 1) * (50 if i % 2 else 96)), a, r + 0.05, y), "main" if i % 2 else "trim", flat=0.94)
    for a, k in ((0, 0.26), (-34, 0.17), (34, 0.17), (-86, 0.15), (86, 0.15)):
        a_, b_ = bloom(k, heart=0.06)
        p.add(hold(a_, a, r + 0.08, y + 0.05), "bone", flat=0.95)
        p.add(hold(b_, a, r + 0.09, y + 0.05), "glow")


@s_("bloom")
def _(p):
    """a flower as wide as the arms, open"""
    post(p, 0.70, 0.88, "wood", 0.12)
    y = 0.90
    for n, L, w, z, lean, slot, off in ((8, 1.62, 0.50, 0.88, 0.14, "bone", 0), (8, 1.18, 0.38, 0.95, 0.34, "fur", 22.5), (6, 0.72, 0.28, 1.02, 0.75, "bone", 0)):
        for i in range(n):
            S = back(0, y, z, 360 / n * i + off, lean)
            p.add(sheet([(u, v + 0.12) for u, v in petal(w, L)], S, t=0.05, b=0.02, back=True), slot, flat=0.9)
            if n == 8:
                p.add(line([(0, 0.30), (0, L * 0.80)], S, w=0.030, t=0.02, b=0.006, off=0.046, step=None, taper=[1, 0.3]), "bone" if off else "fur", flat=0.95)
    p.add(ball((0, y, 1.20), 0.25, n=10), "metal", flat=0.95)
    for i in range(9):
        a = 2 * math.pi * i / 9
        p.add(ball((0.30 * math.cos(a), y + 0.30 * math.sin(a), 1.26), 0.06, n=6), "glow", flat=0.98)
    for s in (-1, 1):
        for d, L in ((112, 1.85), (144, 1.75)):
            S = back(0, y, 0.80, s * d, 0.08)
            p.add(sheet([(u, v + 0.2) for u, v in leaf(0.36, L)], S, t=0.05, b=0.02, back=True), "main", flat=0.9)
            p.add(line([(0, 0.4), (0, L)], S, w=0.03, t=0.02, b=0.006, off=0.046, step=None), "trim")


@f_("bloom")
def _(p):
    """a blossom over the heart, vines round to the shoulders"""
    S = CH.at("f")
    for s in (-1, 1):
        P = [(s * 0.10, 0.40), (s * 0.34, 0.62), (s * 0.58, 0.60), (s * 0.80, 0.80), (s * 0.96, 0.90)]
        Q = [(s * 0.08, 0.28), (s * 0.30, 0.06), (s * 0.24, -0.20), (s * 0.44, -0.44)]
        for k, (path, n) in enumerate(((P, 5), (Q, 4))):
            C = curve(path, 4)
            p.add(tube([S(u, v, 0.07) for u, v in C], 0.034, 5), "wood", flat=0.9)
            for i in range(n):
                j = 3 + i * (len(C) - 4) // max(1, n - 1)
                u, v = C[min(j, len(C) - 1)]
                p.add(on(CH, plate(leaf(0.085, 0.27), 0.035, 0.014).rot("z", (60 if i % 2 else -20) * s - 90 * s * k), "f", u, v, 0.09), "trim" if i % 2 else "main", flat=0.93)
    for k, (r, d, sl) in enumerate(((0.40, 0, "bone"), (0.27, 36, "fur"))):
        for i in range(5):
            q = at(petal(r * 0.56, r), 0, 0, 1.0, 72 * i + d)
            p.add(sheet([(u, v + 0.34) for u, v in q], S, t=0.05, b=0.02, off=0.10 + 0.05 * k), sl, flat=0.92)
    p.add(on(CH, gem((0, 0, 0), 0.10, 0.10, 0.08, 8), "f", 0.0, 0.34, 0.22), "glow")


@h_("dawn")
def _(p):
    """a sunburst standing behind the head"""
    y, r = 0.60, 0.72
    crown_ring(p, y, r, 0.10, 0, "metal", lean=0.01)
    p.add(hold(gem((0, 0, 0), 0.11, 0.14, 0.08, turn=0), 0, r + 0.08, y + 0.06), "glow")
    c = V(0, 0.42, 0.70)
    p.add(hoop(c, 0.94, (0, 0, 1), 0.058, 34, 6), "metal", flat=0.98)
    p.add(hoop(c, 0.78, (0, 0, 1), 0.028, 32, 5), "glow", flat=0.98)
    for i in range(20):
        a = 18 * i
        if 126 < a < 234:
            continue
        L = 0.72 if i % 2 == 0 else 0.36
        d = math.radians(a)
        S = plane(c - V(0, 0, 0.03), (math.cos(d), -math.sin(d), 0), (math.sin(d), math.cos(d), 0))
        q = [(-0.085, 0.94), (0.085, 0.94), (0.05, 0.94 + L * 0.5), (0, 0.94 + L), (-0.05, 0.94 + L * 0.5)] if i % 2 == 0 else [(-0.05, 0.94), (0.05, 0.94), (0, 0.94 + L)]
        p.add(sheet(q, S, t=0.06, b=0.022, back=True), "metal" if i % 2 == 0 else "glow", flat=0.96)
    for s in (-1, 1):
        p.add(tube([(s * 0.66, 0.62, 0.20), (s * 0.78, 0.60, 0.66)], 0.035, 5), "metal")


@s_("dawn")
def _(p):
    """the whole sun, and two stoles of light"""
    post(p, 0.52, 0.88)
    y = 0.62
    slab(p, round_(0.74, 26), 0, y, 0.92, 0, "armor", 0.10, 0.03, rim="white", w=0.05)
    p.add(disc((0, y, 1.05), (0, 0, 1), 0.44, 0.05, 20, 0.02), "glow", flat=0.96)
    p.add(sheet(star4(0.32, 0.36, 0.42), back(0, y, 1.08), t=0.05, b=0.025), "metal", flat=0.96)
    p.add(hoop((0, y, 0.97), 1.02, (0, 0, 1), 0.04, 34, 5), "glow", flat=0.98)
    for i in range(16):
        a = 22.5 * i
        up = 0.62 + 0.38 * abs(math.sin(math.radians(a)))
        if i % 2 == 0:
            L = 0.55 + 0.75 * up
            slab(p, [(-0.14, 0.78), (0.14, 0.78), (0.08, 0.78 + L * 0.55), (0, 0.78 + L), (-0.08, 0.78 + L * 0.55)], 0, y, 0.93, a, "armor", 0.07, 0.03, flat=0.96)
            p.add(line([(0, 0.86), (0, 0.78 + L * 0.72)], back(0, y, 0.93, a), w=0.024, t=0.018, b=0.006, off=0.066, step=None, taper=[1, 0.3]), "white")
        else:
            slab(p, flame(0.46 + 0.44 * up, 0.095, 0.78), 0, y, 0.945, a, "white", 0.05, 0.018, flat=0.96)
    for s in (-1, 1):
        S = free(lambda u, v, s=s: (s * (0.46 + 0.20 * v) + u, 0.30 - 1.8 * max(0.0, v), 0.76 + 0.26 * v + 0.05 * math.sin(v * 8 + s)))
        cloth(p, [(-0.17, 0), (0.17, 0), (0.22, 0.92), (0.0, 1.0), (-0.22, 0.92)], S, "white", "armor", w=0.045, cv=5)


@f_("dawn")
def _(p):
    """a sun as broad as the breast"""
    S = CH.at("f")
    for i in range(16):
        L = 0.40 if i % 2 == 0 else 0.26
        q = at([(-0.085, 0.36), (0.085, 0.36), (0.0, 0.36 + L)], 0, 0, 1.0, 22.5 * i)
        p.add(sheet([(u * 1.18, v * 0.92 + 0.36) for u, v in q], S, t=0.05, b=0.018, off=0.03), "metal" if i % 2 == 0 else "white", flat=0.95)
    p.add(sheet([(u * 1.12, v + 0.36) for u, v in round_(0.38, 20)], S, t=0.08, b=0.03, off=0.04), "armor", flat=0.92)
    p.add(tube([S(0.40 * math.cos(a), 0.36 + 0.36 * math.sin(a), 0.12) for a in np.linspace(0, 2 * math.pi, 22, endpoint=False)], 0.034, 5, closed=True), "white")
    p.add(on(CH, plate(star4(0.25, 0.25, 0.44), 0.05, 0.022), "f", 0.0, 0.36, 0.12), "metal", flat=0.96)
    p.add(on(CH, gem((0, 0, 0), 0.12, 0.12, 0.09, 8), "f", 0.0, 0.36, 0.18), "glow")


@h_("choir")
def _(p):
    """tuning forks and small bells round a band"""
    y, r = 0.60, 0.72
    crown_ring(p, y, r, 0.12, 0, "metal", lean=0.01)
    for a, L, w in ((0, 1.02, 0.15), (-45, 0.72, 0.12), (45, 0.72, 0.12), (-90, 0.52, 0.10), (90, 0.52, 0.10)):
        P = [(-w, L, 0), (-w, L * 0.46, 0), (-w * 0.7, L * 0.34, 0), (0, L * 0.29, 0), (w * 0.7, L * 0.34, 0), (w, L * 0.46, 0), (w, L, 0)]
        p.add(hold(tube(P, 0.050, 6), a, r + 0.04, y + 0.10, 8), "metal", flat=0.95)
        p.add(hold(tube([(0, 0, 0), (0, L * 0.30, 0)], 0.055, 6), a, r + 0.04, y + 0.10, 8), "metal")
        p.add(hold(shard((0, L * 0.72, 0), 0.045, L * 0.24, 0.035), a, r + 0.04, y + 0.10, 8), "glow", flat=0.97)
    for a in (-112, -68, -23, 23, 68, 112, 150, -150):
        b = loft([Row(0.05, 0.02, 0.02, 0.018), Row(0.0, 0.055, 0.055, 0.05), Row(-0.09, 0.07, 0.07, 0.065), Row(-0.13, 0.10, 0.10, 0.095, kind="e")])
        p.add(hold(b, a, r + 0.12, y + 0.02), "trim", flat=0.95)
        p.add(hold(ball((0, -0.15, 0), 0.034, n=5), a, r + 0.12, y + 0.02), "metal")
    p.add(hold(gem((0, 0, 0), 0.085, 0.085, 0.06, 8), 0, r + 0.09, y + 0.05), "glow")


@s_("choir")
def _(p):
    """the pipes of an organ, stepped like wings"""
    p.add(boxy(0.62, 0.30, 1.42, 0.16, 0.06, 0.05).move(0, 0, 0.84), "metal", flat=0.9)
    p.add(boxy(-0.46, -0.72, 1.12, 0.15, 0.06, 0.05).move(0, 0, 0.82), "metal", flat=0.9)
    for i in range(-5, 6):
        k = abs(i)
        x = i * 0.27
        top = [1.36, 1.60, 1.90, 2.24, 2.62, 2.16][k]
        r = [0.130, 0.120, 0.125, 0.130, 0.135, 0.110][k]
        z, low = 0.98 - 0.010 * k * k, -0.92 + 0.12 * k
        p.add(tube([(x, low, z), (x, low + 0.20, z), (x, top, z)], r, 9, radii=[0.45, 1.0, 1.0]), "armor" if i % 2 == 0 else "trim", flat=0.93)
        for y in (top - 0.03, 0.75):
            p.add(tube([(x, y - 0.03, z), (x, y + 0.03, z)], r + 0.028, 9), "metal", flat=0.95)
        p.add(tube([(x, top + 0.002, z), (x, top + 0.012, z)], r * 0.72, 8), "second")
        p.add(sheet([(-r * 0.55, 0), (r * 0.55, 0), (r * 0.30, 0.17), (-r * 0.30, 0.17)], back(x, 0.92, z + r * 0.92), t=0.03, b=0.008), "second", flat=0.95)
        p.add(sheet([(-r * 0.40, 0), (r * 0.40, 0), (r * 0.40, 0.035), (-r * 0.40, 0.035)], back(x, 0.88, z + r * 0.92), t=0.035, b=0.008), "glow", flat=0.95)
    p.add(sheet(star4(0.25, 0.25, 0.4), back(0, 0.46, 1.02), t=0.10, b=0.04), "trim", flat=0.96)
    p.add(gem((0, 0, 0), 0.10, 0.10, 0.07, 8).rot("y", 180).move(0, 0.46, 1.16), "glow")


@f_("choir")
def _(p):
    """a golden lyre, its strings lit"""
    S = CH.at("f")
    for s in (-1, 1):
        A = curve([(0.0, -0.08), (s * 0.34, 0.02), (s * 0.50, 0.34), (s * 0.34, 0.62), (s * 0.44, 0.88), (s * 0.60, 0.84)], 4)
        p.add(tube([S(u, v, 0.11) for u, v in A], 0.068, 6, radii=[1.1, 1.2, 1.1, 0.85, 0.75, 0.4]), "metal", flat=0.94)
    p.add(tube([S(-0.40, 0.68, 0.13), S(0.40, 0.68, 0.13)], 0.050, 6), "trim", flat=0.95)
    for u in (-0.18, -0.06, 0.06, 0.18):
        p.add(tube([S(u, 0.02, 0.12), S(u, 0.68, 0.14)], 0.016, 4), "glow")
    p.add(on(CH, plate(star4(0.20, 0.15, 0.5), 0.06, 0.025), "f", 0.0, -0.06, 0.12), "trim", flat=0.96)
    for s in (-1, 1):
        p.add(line([(s * 0.30, -0.12), (s * 0.60, -0.02), (s * 0.94, 0.30)], S, w=0.026, t=0.022, b=0.007, off=0.05, taper=[1, 1, 0.3]), "trim")
