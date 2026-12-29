"""IONE (mage): a long white coat over navy, huge turned-back cuffs, purple knots and tassels,
violet flames painted up the tails. LYRA (healer): a hooded white capelet with gold lotuses, a mint
stole, a satchel."""
from parts import *
from piece import piece

# ── IONE ──────────────────────────────────────────────────────────────────────
G = "ione"
JL = limb_rows("torso", 0.06, [(1.0,), (0.0, -0.01), (-1.0, 0.03)])
WL = limb_rows("torso", 0.035)
EDGE = [(0.30, 1.0), (0.33, 0.3), (0.42, -0.35), (0.50, -1.0)]


@piece("ione_shirt", "torso", G)
def _(p):
    p.add(shirt(0.035), "main", flat=0.85)
    F = WL.at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.12, 0.95), (s * 0.12, 0.35), (s * 0.20, 0.20), (s * 0.20, -0.3)], F, w=0.014, t=0.014), "print")
    p.add(line([(0, 0.95), (0, -0.4)], F, w=0.02, t=0.014), "main", flat=1.0)
    m, rim = stand_collar(0.15, 0.46, 0.50, gap=14, t=0.05)
    p.add(m, "main")
    p.add(crest_line(rim, 0.018, 5), "print")


@piece("ione_coat", "torso", G)
def _(p):
    p.add(jacket(JL, EDGE, t=0.06), "main", flat=0.92)
    p.add(yoke(w=1.10, d=0.61, y=0.985, t=0.05, front=0.30), "main", flat=0.94)
    F, B = JL.at("f"), JL.at("b")
    for s in (-1, 1):
        # the edge trim, and a soft waist fold
        p.add(line([(s * (x + 0.035), y) for x, y in [(0.30, 0.98), (0.33, 0.3), (0.42, -0.35), (0.50, -0.98)]], F, w=0.032, t=0.02, off=0.055), "gold", flat=0.95)
        p.add(line([(s * 0.88, 0.5), (s * 0.74, -0.2), (s * 0.70, -0.45)], F, w=0.02, t=0.014, off=0.058, taper=[0.2, 1, 0.2]), "main", flat=1.0)
        # shoulder clouds
        for q in scroll("cloud"):
            p.add(sheet(at(q, s * 0.66, 0.66, 0.42, flip=s > 0), F, t=0.012, b=0.004, off=0.058), "print")
            p.add(sheet(at(q, s * 0.66, 0.60, 0.60, flip=s > 0), B, t=0.012, b=0.004, off=0.058), "print")
            p.add(sheet(at(q, s * 0.52, -0.30, 0.80, flip=s > 0), B, t=0.012, b=0.004, off=0.058), "print")
    # the star down the back, and the coat's vent seam
    p.add(sheet(at(star4(0.24, 0.46, 0.20), 0, 0.42), B, t=0.014, b=0.004, off=0.058), "print")
    p.add(sheet(at(star4(0.075, 0.14, 0.25), 0, 0.42), B, t=0.01, b=0.003, off=0.070), "main", flat=1.0)
    p.add(line([(0, 0.0), (0, -0.98)], B, w=0.012, t=0.012, off=0.058), "gold")
    # the high collar: white without, navy within
    m, rim = stand_collar(0.24, 0.62, 0.84, gap=30, t=0.06, back=0.08, dip=0.0, dz=0.80)
    p.add(m, "main", flat=0.94)
    p.add(crest_line(rim, 0.03, 5), "gold")

    def lin(u, v, off=0.0):
        a = math.radians(lerp(31, 329, u))
        r = lerp(0.755, 0.56, v) - off
        e = 2 / 3.0
        s, c = math.sin(a), math.cos(a)
        return V(r * math.copysign(abs(s) ** e, s), lerp(1.20 + 0.075 * (1 - abs(2 * u - 1)), 0.99, v), -r * 0.80 * math.copysign(abs(c) ** e, c))

    p.add(sheet([(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)], lin, t=0.012, b=0.003, cu=[i / 14 for i in range(1, 14)]), "navy")


@piece("ione_knots", "torso", G)
def _(p):
    L = limb_rows("torso", 0.10)
    for y in (0.70, 0.40):
        p.add(on(L, frog(0.38, 0.037), "f", 0, y, 0.0), "cord")
    # the cord belt: two turns and the great knot at one side
    for y, o in ((-0.02, 0.0), (-0.12, 0.0)):
        path = [L.point(s, y - 0.10 * abs(math.sin(math.pi * s / 5.9)) * (1 if y < -0.1 else 0.4), 0.055) for s in np.linspace(0, 5.9, 28, endpoint=False)]
        p.add(tube(path, 0.030, 5, closed=True), "cord")
    p.add(on(L, flower_knot(0.135, 0.042), "f", 0.36, -0.10, 0.06), "cord")
    p.add(on(L, frog(0.30, 0.026), "f", -0.02, -0.06, 0.04), "cord")
    for x, y, ln in ((0.34, -0.22, 0.62), (0.18, -0.20, 0.42)):
        S = L.at("f")
        top = S(x, y, 0.07)
        p.add(tube([top, S(x + 0.015, y - ln * 0.45, 0.09), S(x, y - ln, 0.085)], 0.020, 5), "cord")
        k, t = tassel(S(x, y - ln + 0.02, 0.09), 0.34, 0.062, 0.05)
        p.add(k, "cord")
        p.add(t, "cord", flat=0.95)


@piece("ione_sleeve", "arm", G)
def _(p):
    p.add(sleeve(-0.55, 0.055, rows=[(0.3, 0.0), (0.05, 0.02)]), "main", flat=0.92)
    L = limb_rows("arm", 0.055, [(1.0,), (0.3, 0.0), (0.0, 0.02)])
    for a in "frb":
        S = L.at(a)
        for q in scroll("cloud"):
            p.add(sheet(at(q, 0.0, 0.30, 0.78, flip=a == "b"), S, t=0.014, b=0.004, cu=S.corners(0.3)), "print")
        p.add(line([(-0.50, 0.16), (0.50, 0.16)], S, w=0.016, t=0.012, off=0.004, step=None), "print")


@piece("ione_cuff", "arm", G)
def _(p):
    """the turned-back cuff, wider than the arm by far"""
    y1, y0 = 0.10, -1.02
    w1, w0 = 0.655, 0.72
    L = Limb([(y1, w1, w1, 0.15), (y0, w0, w0, 0.15)])
    p.add(loft([Row(y1 - 0.02, 0.54, 0.54, 0.12), Row(y1, w1 - 0.03, w1 - 0.03, 0.14), Row(y1 - 0.03, w1, w1, 0.15, kind="e"), Row(-0.4, 0.685, 0.685, 0.15), Row(y0 + 0.03, w0, w0, 0.15), Row(y0, w0 - 0.03, w0 - 0.03, 0.14, kind="e")], top=False, bottom=False, hem=(0.05, 0.28)), "main", flat=0.93)
    for a, b in ((y1 + 0.012, y1 - 0.085), (y0 + 0.095, y0 - 0.012)):
        wa, wb = lerp(w1, w0, (y1 - a) / (y1 - y0)), lerp(w1, w0, (y1 - b) / (y1 - y0))
        p.add(loft([Row(a, wa - 0.03, wa - 0.03, 0.15), Row(a, wa + 0.01, wa + 0.01, 0.15, kind="e"), Row(a - 0.018, wa + 0.03, wa + 0.03, 0.16, kind="e"), Row(b + 0.018, wb + 0.03, wb + 0.03, 0.16), Row(b, wb + 0.01, wb + 0.01, 0.15, kind="e"), Row(b, wb - 0.03, wb - 0.03, 0.15, kind="e")], top=False, bottom=False), "gold", flat=0.95)
    for a in "frb":
        S = L.at(a)
        p.add(on(L, flower_knot(0.135, 0.042), a, 0.0, -0.34, 0.01), "cord")
        o = S(0.0, -0.50, 0.045)
        k, t = tassel(o, 0.44, 0.065, 0.055)
        p.add(k, "cord")
        p.add(t, "cord", flat=0.95)


CT = Skirt([(1.5, 1.08, 0.61), (1.05, 1.08, 0.62), (0.4, 1.24, 0.80), (-0.6, 1.60, 1.14)], r=0.24)


@piece("ione_tail", "leg", G, sway="tail")
def _(p):
    S = CT.S
    front = [(0.42, 1.06), (0.60, 0.3), (0.92, -0.18)]
    hem = [(0.33, -0.30), (0.42, -0.16), (0.60, -0.34), (0.80, -0.60)]
    back = [(0.03, 1.06), (0.05, 0.3), (0.46, -0.40)]
    poly = CT.poly(front, hem, back)
    cu = CT.cut(0.3, 3)
    cv = [0.7, 0.4, 0.0]
    p.add(sheet(poly, S, t=0.045, b=0.012, cu=cu, cv=cv, back=True), "main", flat=0.93)
    p.add(border(poly, S, w=0.055, t=0.02, b=0.007, off=0.04, cu=cu, cv=cv), "gold", flat=0.97)
    # the front corner's star; the flames climbing from the hem at the side and the back
    c = CT.f(0.92, 0.22)
    p.add(sheet(at(star4(0.12, 0.25, 0.2), *c), S, t=0.012, b=0.004, off=0.045), "print")
    p.add(sheet(at(star4(0.05, 0.10, 0.25), *c), S, t=0.008, b=0.003, off=0.056), "main", flat=1.0)
    for (t, y), s, fl in (((0.84, -0.42), 1.10, True), ((0.44, -0.12), 0.86, False)):
        x0, y0 = CT.k(t, y)
        for q in scroll("flame"):
            p.add(sheet(at(q, x0, y0, s, flip=fl), S, t=0.012, b=0.004, off=0.045, cu=cu, cv=cv), "print")


@piece("ione_apron", "leg", G, sway="tail")
def _(p):
    """the navy shirt's own short skirt, showing at the open front"""
    A = Skirt([(1.5, 1.04, 0.56), (1.05, 1.05, 0.58), (0.2, 1.14, 0.68)])
    poly = A.poly([(0.0, 1.06), (0.0, 0.52)], [(0.20, 0.52), (0.36, 0.66)], [])
    poly = ccw([A.f(0.0, 1.06), A.f(0.0, 0.50), A.f(0.42, 0.56), A.f(0.62, 0.74), A.f(0.74, 1.06)])
    p.add(sheet(poly, A.S, t=0.04, b=0.012, back=True), "navy", flat=0.9)
    p.add(line([A.f(0.02, 0.60), A.f(0.20, 0.61), A.f(0.26, 0.70), A.f(0.40, 0.67), A.f(0.58, 0.82)], A.S, w=0.016, t=0.014, off=0.036), "print")


@piece("ione_trousers", "leg", G)
def _(p):
    p.add(trousers(-0.70, 0.045, rows=[(0.3, 0.0), (-0.3, 0.02), (-0.6, 0.045)]), "navy", flat=0.88)
    L = limb_rows("leg", 0.045, [(1.0,), (0.3, 0.0), (-0.6, 0.045)])
    for a in "frbl":
        S = L.at(a)
        p.add(line([(-0.54, -0.60), (-0.2, -0.60), (0.0, -0.48), (0.2, -0.60), (0.54, -0.60)], S, w=0.028, t=0.016, off=0.004, step=None), "print")
        p.add(line([(-0.10, 0.2), (0.04, -0.3)], S, w=0.018, t=0.012, taper=[0.2, 1, 0.2]), "navy", flat=1.05)


@piece("low_boot", "leg")
def _(p):
    up, so = boot_foot(-0.62, 0.06, 0.06, sole=0.12)
    p.add(up, "main", flat=0.85)
    p.add(so, "sole")


# ── LYRA ──────────────────────────────────────────────────────────────────────
G = "lyra"
TL = limb_rows("torso", 0.045)
ML = Limb([(1.0, 1.10, 0.60, 0.20), (0.5, 1.14, 0.66, 0.22), (-0.4, 1.20, 0.74, 0.24)])
AM = Limb([(1.04, 0.60, 0.62, 0.20), (0.5, 0.63, 0.66, 0.2), (-0.1, 0.68, 0.71, 0.2)])


@piece("lyra_tunic", "torso", G)
def _(p):
    p.add(shirt(0.045, rows=[(0.1, 0.0), (-0.4, -0.015)]), "main", flat=0.92)
    F = TL.at("f")
    p.add(line([(0, 0.9), (0, -0.98)], F, w=0.02, t=0.012), "main", flat=1.0)
    for s in (-1, 1):
        p.add(line([(s * 0.12, 0.9), (s * 0.12, -0.98)], F, w=0.012, t=0.012), "gold")
        p.add(line([(s * 0.66, 0.3), (s * 0.62, -0.96)], F, w=0.012, t=0.010), "main", flat=1.0)
    m, rim = stand_collar(0.16, 0.44, 0.47, gap=12)
    p.add(m, "main")


@piece("lyra_mantle", "torso", G)
def _(p):
    S = ML.at("b")
    f = lambda s, y: (round_from_front(ML, s, y), y)
    b = lambda s, y: (s, y)
    right = [f(0.13, 0.90), f(0.26, 0.55), f(0.62, 0.16), f(1.02, 0.08), f(1.30, 0.0)]
    # (over the arm the arm's own piece carries it; behind, it falls to a point)
    back = [b(-1.02, 0.02), b(-0.62, 0.0), b(-0.30, -0.14), b(0.0, -0.34)]
    half = [f(0.13, 1.0)] + right + back
    poly = ccw(half + [(-x, y) for x, y in half[-2::-1]])
    cu = [c for c in S.corners(0.5)] + [0.0, -0.5, 0.5]
    cu = sorted(set(cu))
    p.add(sheet(poly, S, t=0.05, b=0.016, cu=cu, cv=[0.5], back=False), "white", flat=0.94)
    p.add(yoke(w=1.13, d=0.63, y=0.965, t=0.075, front=0.13, b=0.03, neck=0.45, nd=0.38), "white", flat=0.96)
    n = len(poly)
    turn = poly
    skip = [k for k in range(n) if turn[k][1] > 0.98 and turn[(k + 1) % n][1] > 0.98]
    p.add(border(poly, S, w=0.045, t=0.024, b=0.008, off=0.045, cu=cu, cv=[0.5], open_=skip), "gold")
    # a second fine line, and the lotuses
    fine = [(x * 0.965, y + 0.10) for x, y in [b(-1.02, 0.02), b(-0.62, 0.0), b(-0.30, -0.14), b(0.0, -0.34), b(0.30, -0.14), b(0.62, 0.0), b(1.02, 0.02)]]
    p.add(line(fine, S, w=0.012, t=0.012, off=0.05), "gold")
    for q in lotus(1.05):
        p.add(sheet(at(q, 0.0, -0.10), S, t=0.012, b=0.004, off=0.05), "gold")
    F = ML.at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.30, 0.66), (s * 0.64, 0.27), (s * 1.0, 0.19)], F, w=0.012, t=0.012, off=0.05), "gold")


@piece("lyra_hood", "torso", G, fit="neck")
def _(p):
    m, rim, fn = hood_down(front=20, rim_y=1.26, rim_r=(0.74, 0.60), full=1.0, tip=0.22, sag=0.40, chest=0.80, nu=22, t=0.05, wide=1.0)
    p.add(m, "white", flat=0.92)
    p.add(crest_line([V(*q) + V(0, 0.01, 0) for q in rim], 0.03, 5), "white", flat=1.0)
    # a deep fold round it
    p.add(crest_line([fn(i / 22, 0.62) for i in range(2, 21)], 0.03, 5), "white", flat=0.98)


@piece("lyra_clasp", "torso", G)
def _(p):
    L = limb_rows("torso", 0.19)
    c = [(0.0, 0.0, 0.32, 0.115), (0.10, 34, 0.29, 0.095), (-0.10, -34, 0.29, 0.095), (0.17, 68, 0.27, 0.085), (-0.17, -68, 0.27, 0.085)]
    for k, (x, tilt, h, w) in enumerate(c):
        petal = curve([(0, -0.02), (w, h * 0.45), (0, h), (-w, h * 0.45)], 3, closed=True)
        p.add(on(L, sheet(at(petal, x * 0.5, 0, 1.0, -tilt), FRONT(0.012 * k), t=0.05 - 0.004 * k, b=0.02, puff=0.02), "f", 0, 0.66, 0.0), "gold")
    for s in (-1, 1):
        p.add(on(L, sheet(at(curve([(0, 0), (0.06, 0.10), (0, 0.22), (-0.06, 0.10)], 3, closed=True), 0, 0, 1, s * 105), FRONT(0), t=0.03, b=0.014), "f", 0, 0.68, 0.0), "gold")
    p.add(on(L, gem((0, 0, 0), 0.065, 0.10, 0.06, turn=0), "f", 0, 0.76, 0.045), "mint", flat=1.0)


@piece("lyra_arm_mantle", "arm", G)
def _(p):
    """the capelet over the arm: it lifts with it"""
    S = AM.at("r")
    a, d, q = AM.around(0.5)
    e = a + q + d
    poly = [(-e - 0.40, 1.02), (-e - 0.40, 0.16), (-0.85, 0.06), (-0.4, -0.02), (0.0, -0.10), (0.4, -0.02), (0.85, 0.06), (e + 0.40, 0.16), (e + 0.40, 1.02)]
    cu = sorted([c for c in S.corners(0.5)] + [0.0])
    p.add(sheet(poly, S, t=0.05, b=0.016, cu=cu, cv=[0.5]), "white", flat=0.94)
    p.add(line([(u, y + 0.03) for u, y in poly[1:8]], S, w=0.03, t=0.028, off=0.045, cu=cu), "gold")
    p.add(line([(u, y + 0.13) for u, y in poly[1:8]], S, w=0.012, t=0.012, off=0.05, cu=cu), "gold")
    p.add(loft([Row(1.09, 0.50, 0.50, 0.2), Row(1.05, 0.61, 0.63, 0.22, kind="e"), Row(0.98, 0.645, 0.665, 0.22, kind="e")], bottom=False), "white", flat=0.97)
    for x in (-0.95, 0.0, 0.95):
        for q in lotus(0.85):
            p.add(sheet(at(q, x * 0.86, 0.17 if x == 0 else 0.24), S, t=0.012, b=0.004, off=0.05, cu=cu), "gold")


@piece("lyra_sleeve", "arm", G)
def _(p):
    p.add(sleeve(-0.60, 0.07, rows=[(0.2, 0.0), (-0.2, 0.01)]), "main", flat=0.92)
    L = limb_rows("arm", 0.08)
    for y, w in ((-0.38, 0.018), (-0.50, 0.03)):
        for a in "frbl":
            p.add(line([(-0.53, y), (0.53, y)], L.at(a), w=w, t=0.018, step=None), "gold")


@piece("lyra_belt", "torso", G)
def _(p):
    p.add(band(-0.30, -0.48, 1.0, 0.5, 0.085), "leather", flat=0.9)
    L = limb_rows("torso", 0.09)
    F = L.at("f")
    ringp = [F(0.0 + 0.14 * math.cos(t), -0.38 + 0.14 * math.sin(t), 0.035) for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)]
    p.add(tube(ringp, 0.032, 5, closed=True), "gold")
    p.add(line([(0.08, -0.40), (0.34, -0.56), (0.62, -0.70)], F, w=0.06, t=0.045, off=0.03), "leather", flat=0.9)


@piece("lyra_satchel", "leg", G)
def _(p):
    b, f, c = pouch(0.54, 0.50, 0.26, 0.62)
    k = lambda m: m.rot("y", -10).move(-0.02, 0.66, -0.66)
    p.add(k(b), "leather", flat=0.82)
    p.add(k(f), "leather", flat=1.0)
    for x in (-0.20, 0.20):
        p.add(k(box(x, 0.06, -0.135, 0.06, 0.52, 0.29, 0.012)), "leather", flat=0.7)
    for q in ((0, 0, 0.2, 0.05), (0.03, 40, 0.17, 0.045), (-0.03, -40, 0.17, 0.045)):
        petal = curve([(0, 0), (q[3], q[2] * 0.45), (0, q[2]), (-q[3], q[2] * 0.45)], 3, closed=True)
        p.add(k(sheet(at(petal, q[0], -0.10, 1, -q[1]), FRONT(-0.30), t=0.025, b=0.01)), "gold")


def stole(p, L, S, y1, y0, tip):
    x = 0.42
    w = 0.155
    poly = [(x - w, y1), (x + w, y1), (x + w + 0.02, y0)] + ([(x + 0.01, y0 - 0.22)] if tip else []) + [(x - w - 0.01, y0)]
    return poly


@piece("lyra_stole", "torso", G)
def _(p):
    L = limb_rows("torso", 0.125)
    for a in "fb":
        S = L.at(a)
        for s in (-1, 1):
            poly = [(s * 0.27, 0.62), (s * 0.58, 0.62), (s * 0.60, -1.02), (s * 0.29, -1.02)]
            p.add(sheet(poly, S, t=0.03, b=0.01), "mint", flat=0.95)
            for x in (0.29, 0.575):
                p.add(line([(s * x, 0.6), (s * (x + 0.012), -1.0)], S, w=0.014, t=0.012, off=0.026), "gold")


def stole_end(p, side):
    f = -1 if side == "f" else 1
    S = free(lambda u, v: (-0.065 + u * (1 + 0.10 * v) + 0.03 * v, 1.03 - v, f * (0.635 + 0.07 * v)))
    poly = [(-0.155, 0.0), (0.155, 0.0), (0.185, 0.78), (0.0, 1.06), (-0.185, 0.78)]
    p.add(sheet(poly, S, t=0.03, b=0.01, cv=2, back=True), "mint", flat=0.95)
    p.add(border(poly, S, w=0.03, t=0.014, b=0.005, off=0.028, cv=2, open_=None), "gold")
    p.add(border([(-0.185, 0.76), (0.185, 0.76), (0.0, 1.06)], S, w=0.055, t=0.02, b=0.006, off=0.028), "gold")
    for q in lotus(0.62):
        p.add(sheet([(x, 0.66 - y) for x, y in q], S, t=0.012, b=0.004, off=0.028), "white")
    p.add(sheet([(x, 0.72 - y * 0.9) for x, y in spear(0.05, 0.05)], S, t=0.012, b=0.004, off=0.028), "white")


piece("lyra_stole_front", "leg", G, sway="ribbon")(lambda p: stole_end(p, "f"))
piece("lyra_stole_back", "leg", G, sway="ribbon")(lambda p: stole_end(p, "b"))


@piece("lyra_skirt", "leg", G)
def _(p):
    A = Skirt([(1.5, 1.05, 0.56), (1.05, 1.06, 0.57), (0.5, 1.13, 0.63)])
    poly = A.poly([(0.0, 1.06), (0.03, 0.66)], [(0.0, 0.66), (0.5, 0.60), (1.0, 0.66)], [(0.0, 1.06), (0.03, 0.66)])
    cu = A.cut(0.8, 2)
    p.add(sheet(poly, A.S, t=0.045, b=0.014, cu=cu, back=True), "main", flat=0.92)
    p.add(line([A.k(t, y) for t, y in ((0.01, 0.75), (0.5, 0.69), (0.99, 0.75))], A.S, w=0.02, t=0.016, off=0.04, cu=cu), "gold")


@piece("lyra_trousers", "leg", G)
def _(p):
    p.add(trousers(-0.30, 0.03, rows=[(0.2, 0.0), (-0.1, 0.02)]), "main", flat=0.92)


@piece("lyra_boot", "leg", G)
def _(p):
    p.add(shaft(-0.12, -0.66, 0.06, 0.05), "main", flat=0.94)
    L = limb_rows("leg", 0.105)
    for a in "frbl":
        S = L.at(a)
        k = 1 if a in "fr" else 0
        p.add(line([(-0.53, -0.34), (-0.26, -0.34), (-0.13, -0.40 + 0.0), (0.0, -0.40 + 0.16 * k), (0.13, -0.40), (0.26, -0.34), (0.53, -0.34)], S, w=0.024, t=0.02, off=-0.01, step=None), "gold")
        p.add(line([(-0.53, -0.46), (0.53, -0.46)], S, w=0.012, t=0.014, off=-0.015, step=None), "gold")
    up, so = boot_foot(-0.62, 0.06, 0.09, sole=0.13)
    p.add(up, "main", flat=0.92)
    p.add(so, "gold", flat=0.75)
