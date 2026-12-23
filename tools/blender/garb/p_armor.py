"""
THE SHARED ARMOUR: chests, shoulders, greaves, bracers, belts, in grades from a recruit's leather to
an S rank's winged plate (Hunter/GarbSets builds each class's tiers from them). Slots: main (the
armour's colour), trim (its edges), metal, leather, glow.
"""
from parts import *
from piece import piece


def a_(name, limb, **kw):
    kw.setdefault("group", "a_" + name)
    return piece("a_" + name, limb, **kw)


CH = Limb([(1.0, 1.06, 0.60, 0.16), (0.55, 1.08, 0.70, 0.18), (0.1, 1.06, 0.66, 0.16), (-0.6, 1.04, 0.59, 0.14)])
BK = Limb([(1.0, 1.06, 0.60, 0.16), (0.5, 1.08, 0.65, 0.16), (-0.6, 1.04, 0.59, 0.14)])
CV = [0.72, 0.42, 0.1]


def plates(p, front, back, slot="main", t=0.06, rim="trim", w=0.05, flat=0.86, rt=0.035):
    for L, poly, a in ((CH, front, "f"), (BK, back, "b")):
        S = L.at(a)
        cu = sorted([c for c in S.corners(0.4) if abs(c) < 1.06] + [0.0])
        p.add(sheet(poly, S, t=t, b=0.02, cu=cu, cv=CV), slot, flat=flat)
        if rim:
            p.add(border(poly, S, w=w, t=rt, b=0.012, off=t - 0.005, cu=cu, cv=CV), rim, flat=0.9)
    p.add(loft([Row(1.05, 0.88, 0.46, 0.14), Row(1.0, 1.05, 0.61, 0.16, kind="e"), Row(0.90, 1.075, 0.64, 0.16)], bottom=False), slot, flat=flat)


FRONT_CUT = [(-1.04, 0.96), (-0.34, 0.96), (0.0, 0.84), (0.34, 0.96), (1.04, 0.96), (1.04, 0.24), (0.86, -0.14), (0.50, -0.34), (0.0, -0.44), (-0.50, -0.34), (-0.86, -0.14), (-1.04, 0.24)]
BACK_CUT = [(-1.04, 0.96), (1.04, 0.96), (1.04, 0.20), (0.55, -0.24), (0.0, -0.36), (-0.55, -0.24), (-1.04, 0.20)]


@a_("leather", "torso")
def _(p):
    plates(p, FRONT_CUT, BACK_CUT, "main", 0.05, "trim", 0.035, 0.84, 0.02)
    S = CH.at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.30, 0.84), (s * 0.34, 0.10), (s * 0.18, -0.34)], S, w=0.012, t=0.014, off=0.048, cu=[]), "main", flat=1.05)
        p.add(sheet([(s * 0.44, 0.74), (s * 0.92, 0.74), (s * 0.90, 0.34), (s * 0.46, 0.26)], S, t=0.03, b=0.014, off=0.045), "main", flat=0.98)
        for y in (0.64, 0.42):
            p.add(on(CH, gem((0, 0, 0), 0.03, 0.03, 0.02, 6), "f", s * 0.84, y, 0.075), "metal")
    for y in (0.60, 0.36, 0.12, -0.12):
        p.add(line([(-0.12, y), (0.12, y - 0.10)], S, w=0.018, t=0.022, off=0.048), "leather")
        p.add(line([(0.12, y), (-0.12, y - 0.10)], S, w=0.018, t=0.028, off=0.048), "leather")


@a_("shadow", "torso")
def _(p):
    """an assassin's: a dark ribbed vest, plates like folded wings"""
    plates(p, FRONT_CUT, BACK_CUT, "main", 0.045, None, flat=0.78)
    S, B = CH.at("f"), BK.at("b")
    for s in (-1, 1):
        for k in range(3):
            y = 0.80 - k * 0.32
            q = [(s * 0.08, y - 0.16), (s * 0.40, y), (s * 0.98, y + 0.06), (s * 0.98, y - 0.10), (s * 0.50, y - 0.20), (s * 0.10, y - 0.34)]
            p.add(sheet(q, S, t=0.045, b=0.018, off=0.035 + 0.006 * (3 - k), cv=CV), "main", flat=0.95)
            p.add(line([q[5], q[4], q[3]], S, w=0.012, t=0.012, off=0.082 + 0.006 * (3 - k)), "trim")
            p.add(sheet([(s * 0.06, y - 0.1), (s * 0.90, y + 0.02), (s * 0.80, y - 0.14), (s * 0.06, y - 0.28)], B, t=0.035, b=0.014, off=0.04), "main", flat=0.93)


@a_("brigandine", "torso")
def _(p):
    plates(p, FRONT_CUT, BACK_CUT, "main", 0.055, "trim", 0.045, 0.82, 0.03)
    for L, a in ((CH, "f"), (BK, "b")):
        S = L.at(a)
        for y in (0.68, 0.42, 0.16, -0.08):
            w = 0.86 if y > 0 else 0.66
            p.add(line([(-w, y), (0, y - 0.03), (w, y)], S, w=0.012, t=0.012, off=0.052), "main", flat=1.05)
            for x in np.linspace(-w + 0.06, w - 0.06, 7):
                p.add(on(L, gem((0, 0, 0), 0.028, 0.028, 0.02, 6), a, x, y - 0.12, 0.05), "metal")


@a_("scale", "torso")
def _(p):
    plates(p, FRONT_CUT, BACK_CUT, "main", 0.04, "trim", 0.05, 0.6, 0.05)
    for L, a in ((CH, "f"), (BK, "b")):
        S = L.at(a)
        for k in range(6):
            y = 0.86 - k * 0.20
            w = 0.90 if y > 0.15 else (0.72 if y > -0.1 else 0.46)
            n = max(3, int(w * 2 / 0.27))
            for i in range(n + (k % 2)):
                x = -w + 2 * w * (i + (0 if k % 2 else 0.5)) / n
                if abs(x) > 0.95:
                    continue
                q = [(x - 0.13, y), (x - 0.12, y - 0.14), (x, y - 0.26), (x + 0.12, y - 0.14), (x + 0.13, y)]
                p.add(sheet(q, S, t=0.035, b=0.02, off=0.035 + 0.005 * (6 - k)), "main", flat=[0.84, 0.94][(i + k) % 2])


@a_("plate", "torso")
def _(p):
    plates(p, FRONT_CUT, BACK_CUT, "main", 0.07, "trim", 0.05, 0.86)
    S = CH.at("f")
    p.add(line([(0, 0.80), (0, -0.38)], S, w=0.04, t=0.03, off=0.062, b=0.018), "main", flat=1.0)
    for s in (-1, 1):
        p.add(line([(s * 0.10, 0.22), (s * 0.50, 0.10), (s * 0.96, 0.22)], S, w=0.02, t=0.02, off=0.064), "main", flat=1.0)
        p.add(sheet([(s * 0.08, -0.28), (s * 0.60, -0.18), (s * 0.94, 0.0), (s * 0.94, -0.18), (s * 0.60, -0.42), (s * 0.08, -0.54)], CH.at("f"), t=0.05, b=0.02, off=0.02), "main", flat=0.9)
        for y in (0.80, 0.28):
            p.add(on(CH, gem((0, 0, 0), 0.04, 0.04, 0.026, 6), "f", s * 0.90, y, 0.068), "metal")


@a_("muscle", "torso")
def _(p):
    """a champion's plate: the chest in two swelling plates over banded lames"""
    plates(p, FRONT_CUT, BACK_CUT, "main", 0.055, "trim", 0.05, 0.80)
    S, B = CH.at("f"), BK.at("b")
    for s in (-1, 1):
        pec = [(s * 0.04, 0.76), (s * 0.34, 0.88), (s * 0.94, 0.86), (s * 0.94, 0.40), (s * 0.60, 0.22), (s * 0.04, 0.32)]
        p.add(sheet(pec, S, t=0.07, b=0.03, off=0.045, cv=[0.6], puff=0.03), "main", flat=0.92)
        p.add(line([(s * 0.05, 0.28), (s * 0.60, 0.17), (s * 0.95, 0.35)], S, w=0.024, t=0.035, off=0.05, b=0.012), "trim", flat=0.92)
        for k in range(2):
            y = 0.10 - k * 0.20
            p.add(sheet([(s * 0.03, y - 0.02), (s * 0.80 - k * s * 0.12, y + 0.06), (s * 0.74 - k * s * 0.16, y - 0.10), (s * 0.03, y - 0.18)], S, t=0.05, b=0.022, off=0.045), "main", flat=0.88)
        p.add(sheet([(s * 0.05, 0.80), (s * 0.80, 0.84), (s * 0.62, 0.30), (s * 0.05, 0.06)], B, t=0.05, b=0.024, off=0.045), "main", flat=0.92)
    p.add(on(CH, sheet(spear(0.12, 0.20, 0.2), FRONT(0), t=0.05, b=0.025), "f", 0, 0.56, 0.08), "trim")


@a_("ornate", "torso")
def _(p):
    """the finest: layered plates, filigree, a crest at the heart"""
    plates(p, FRONT_CUT, BACK_CUT, "main", 0.055, "trim", 0.07, 0.80, 0.05)
    S, B = CH.at("f"), BK.at("b")
    for s in (-1, 1):
        wing = [(s * 0.10, 0.40), (s * 0.30, 0.86), (s * 0.95, 0.88), (s * 0.95, 0.52), (s * 0.72, 0.30), (s * 0.40, 0.18)]
        p.add(sheet(wing, S, t=0.07, b=0.03, off=0.045, cv=[0.6], puff=0.02), "main", flat=0.94)
        p.add(border(wing, S, w=0.04, t=0.025, b=0.01, off=0.11, cv=[0.6]), "trim", flat=0.92)
        for k in range(3):
            f = [(s * 0.14, 0.24 - k * 0.17), (s * (0.78 - k * 0.14), 0.22 - k * 0.15), (s * (0.62 - k * 0.14), 0.06 - k * 0.15), (s * 0.12, 0.08 - k * 0.17)]
            p.add(sheet(f, S, t=0.05, b=0.022, off=0.045 + 0.008 * (3 - k)), "second", flat=0.9)
            p.add(line([f[3], f[2]], S, w=0.014, t=0.014, off=0.095 + 0.008 * (3 - k)), "trim")
        for q in scroll("flame"):
            p.add(sheet(at(q, s * 0.36, 0.42, 0.44, flip=s < 0), S, t=0.016, b=0.006, off=0.112), "trim")
            p.add(sheet(at(q, s * 0.20, -0.10, 0.80, flip=s < 0), B, t=0.018, b=0.006, off=0.052), "trim")
    p.add(sheet([(0.0, -0.40), (0.14, -0.06), (0.17, 0.34), (0.0, 0.74), (-0.17, 0.34), (-0.14, -0.06)], S, t=0.08, b=0.035, off=0.06, cv=[0.42, 0.1]), "trim", flat=0.94)


@a_("breast", "torso")
def _(p):
    """a half breastplate over robes"""
    half = [(-1.02, 0.90), (-0.40, 0.90), (0.0, 0.70), (0.40, 0.90), (1.02, 0.90), (1.02, 0.42), (0.60, 0.16), (0.0, 0.02), (-0.60, 0.16), (-1.02, 0.42)]
    plates(p, half, [(-1.02, 0.94), (1.02, 0.94), (1.02, 0.40), (0.0, 0.06), (-1.02, 0.40)], "main", 0.07, "trim", 0.05, 0.9)
    S = CH.at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.10, 0.34), (s * 0.56, 0.44), (s * 0.92, 0.66)], S, w=0.018, t=0.018, off=0.065), "trim")


@a_("vest", "torso")
def _(p):
    """a raid vest: plate carrier, pouches, straps"""
    L = limb_rows("torso", 0.08)
    q = [(-0.72, 0.62), (0.72, 0.62), (0.94, 0.40), (0.94, -0.60), (-0.94, -0.60), (-0.94, 0.40)]
    for a in "fb":
        p.add(sheet(q, L.at(a), t=0.10, b=0.03), "main", flat=0.86)
        for y in (-0.05, -0.28):
            p.add(line([(-0.90, y), (0.90, y)], L.at(a), w=0.035, t=0.02, off=0.095), "leather", flat=0.9)
        for s in (-1, 1):
            p.add(line([(s * 0.52, 0.55), (s * 0.52, 1.02)], L.at(a), w=0.12, t=0.06, off=0.02), "main", flat=0.94)
    for s in (-1, 1):
        p.add(box(s * 0.52, 1.05, 0, 0.26, 0.07, 1.16, 0.02), "main")
        p.add(band(0.05, -0.12, 1.0, 0.5, 0.10), "leather", flat=0.8) if s == 1 else None
    L2 = limb_rows("torso", 0.18)
    for x in (-0.60, -0.20, 0.20, 0.60):
        b, f, c = pouch(0.34, 0.42, 0.12)
        for m, sl, k in ((b, "main", 0.8), (f, "main", 1.0), (c, "metal", 1.0)):
            p.add(on(L2, m, "f", x, -0.34, 0.0), sl, flat=k)
    p.add(on(L2, box(0, 0, -0.03, 0.30, 0.16, 0.05, 0.015), "f", -0.40, 0.42), "trim")


@a_("guard", "torso")
def _(p):
    """an archer's half chest guard and its strap"""
    S = CH.at("f")
    q = [(-1.02, 0.94), (-0.20, 0.90), (0.10, 0.60), (-0.10, 0.10), (-0.60, -0.10), (-1.02, 0.10)]
    p.add(sheet(q, S, t=0.06, b=0.024, off=0.0, cv=CV, cu=[c for c in S.corners(0.4) if -1.04 < c < 0]), "main", flat=0.88)
    p.add(border(q, S, w=0.045, t=0.025, b=0.01, off=0.055, cv=CV, cu=[c for c in S.corners(0.4) if -1.04 < c < 0]), "trim")
    p.add(line([(0.05, 0.40), (0.92, 0.05)], S, w=0.05, t=0.035), "leather")
    p.add(sheet(at(star4(0.16, 0.28, 0.2), -0.52, 0.46), S, t=0.025, b=0.01, off=0.058), "trim")


# ── shoulders ─────────────────────────────────────────────────────────────────
def _reach(L, y):
    a, d, q = L.around(y)
    return a + a + q + d - 0.02


CU = [-1.35, -0.95, -0.70, -0.48, 0, 0.48, 0.70, 0.95, 1.35]


def lames(p, SH, rows, w=1.45, slot="main", rim="trim", t=0.055, rw=0.045, flat=0.86, rt=0.028):
    """stacked shoulder plates: rows of (top, bottom at the sides, its point in the middle, off)"""
    S = SH.at("r")
    for y1, y0, tip, off in rows:
        poly = [(-w, y1), (-w, y0 + 0.08), (-0.62, y0), (0.0, tip), (0.62, y0), (w, y0 + 0.08), (w, y1)]
        poly = [(max(-_reach(SH, y), min(_reach(SH, y), u)), y) for u, y in poly]
        p.add(sheet(poly, S, t=t, b=0.02, off=off, cu=CU, cv=[0.9, 1.12]), slot, flat=flat)
        if rim:
            p.add(line([(u, y + rw) for u, y in poly[1:6]], S, w=rw, t=rt, off=off + t - 0.006, cu=CU, b=0.012), rim, flat=0.9)


ROUND = shoulder_shell([(0.15, 0.60, 0.60, 0.2, 0, 0.02), (0.55, 0.66, 0.65, 0.24, 0, 0.03), (0.92, 0.64, 0.63, 0.28, 0, 0.01), (1.14, 0.50, 0.50, 0.28, 0, -0.03), (1.24, 0.34, 0.34, 0.24, 0, -0.07)])
BIG = shoulder_shell([(0.05, 0.62, 0.61, 0.18, 0, 0.03), (0.45, 0.70, 0.67, 0.2, 0, 0.05), (0.85, 0.71, 0.68, 0.24, 0, 0.04), (1.12, 0.60, 0.58, 0.24, 0, -0.01), (1.28, 0.42, 0.42, 0.2, 0, -0.07)])


@a_("sh_leather", "arm")
def _(p):
    lames(p, ROUND, [(0.66, 0.34, 0.24, 0.0), (1.24, 0.60, 0.50, 0.03)], 1.35, "main", "trim", 0.05, 0.028, 0.84, 0.018)
    p.add(dome_cap(ROUND, 1.20, 0.08, 0.05), "main", flat=0.92)
    S = ROUND.at("r")
    for u in (-0.6, 0.0, 0.6):
        p.add(on(ROUND, gem((0, 0, 0), 0.035, 0.035, 0.024, 6), "r", u, 0.84, 0.08), "metal")
    p.add(band(0.30, 0.18, 0.5, 0.5, 0.07), "leather", flat=0.85)


@a_("sh_round", "arm")
def _(p):
    lames(p, ROUND, [(1.24, 0.46, 0.34, 0.0)], 1.4, "main", "trim", 0.07, 0.05)
    p.add(dome_cap(ROUND, 1.20, 0.10, 0.07), "main", flat=0.95)
    p.add(on(ROUND, gem((0, 0, 0), 0.10, 0.10, 0.06, 8), "r", 0.0, 0.84, 0.065), "trim")


@a_("sh_plate", "arm")
def _(p):
    lames(p, BIG, [(0.70, 0.22, 0.10, 0.0), (1.28, 0.58, 0.44, 0.045)], 1.45)
    p.add(dome_cap(BIG, 1.24, 0.09, 0.07), "main", flat=0.95)
    S = BIG.at("r")
    p.add(line([(0, 1.20), (0, 0.54)], S, w=0.05, t=0.04, off=0.095, b=0.02), "main", flat=1.0)
    for u in (-0.42, 0.42):
        p.add(on(BIG, gem((0, 0, 0), 0.045, 0.045, 0.03, 6), "r", u, 0.80, 0.095), "metal")


@a_("sh_layered", "arm")
def _(p):
    lames(p, BIG, [(0.50, 0.04, -0.10, -0.02), (0.84, 0.36, 0.22, 0.025), (1.28, 0.68, 0.54, 0.07)], 1.5, rw=0.05)
    p.add(dome_cap(BIG, 1.24, 0.10, 0.10), "main", flat=0.95)
    S = BIG.at("r")
    p.add(sheet([(x, 0.98 + y) for x, y in spear(0.16, 0.24, 0.25)], S, t=0.06, b=0.03, off=0.12, puff=0.03), "trim")
    # a raised guard by the neck
    for z in (-1, 1):
        N = plane((0, 0, z * 0.72), (-z, 0, 0), (0, 1, 0))
        q = [(-z * x, y) for x, y in [(-0.58, 0.70), (-0.58, 1.34), (-0.32, 1.44), (-0.08, 1.26), (0.0, 0.96), (-0.2, 0.70)]]
        p.add(sheet(q, N, t=0.05, b=0.02, off=-0.03, back=True), "main", flat=0.92)
        p.add(border(q, N, w=0.06, t=0.05, b=0.018, off=-0.01), "trim", flat=0.9)


@a_("sh_winged", "arm")
def _(p):
    lames(p, BIG, [(0.50, 0.02, -0.14, -0.02), (0.84, 0.34, 0.18, 0.03), (1.28, 0.66, 0.48, 0.08)], 1.5, rw=0.055)
    p.add(dome_cap(BIG, 1.24, 0.11, 0.11), "main", flat=0.95)
    # a fan of blades sweeping up and out from the shoulder's crown
    for z0, k in ((-0.36, 0.86), (0.0, 1.0), (0.36, 0.86)):
        for i, (dx, dy, w) in enumerate(((0.40, 0.72, 0.26), (0.66, 0.46, 0.22))):
            P = [(0.30 + i * 0.16, 1.02 - i * 0.18, z0), (0.52 + i * 0.16, 1.18 - i * 0.14, z0 * 1.1), (0.42 + dx * k * 0.8, 1.06 + dy * k * 0.7, z0 * 1.12), (0.36 + dx * k, 1.10 + dy * k * 1.05, z0)]
            p.add(lock(curve(P, 3), w, 0.09, out=(0.7, 0.3, 0), root=0.9, peak=0.2, point=0.7), "trim" if i == 0 else "main", flat=0.92)
    S = BIG.at("r")
    p.add(sheet([(x, 0.92 + y) for x, y in spear(0.17, 0.30, 0.25)], S, t=0.07, b=0.035, off=0.13, puff=0.03), "trim")


@a_("sh_rune", "arm")
def _(p):
    """light in the shoulder's seams"""
    S = BIG.at("r")
    for y, tip in ((0.40, 0.26), (0.74, 0.60)):
        p.add(line([(-1.05, y + 0.06), (-0.62, y), (0.0, tip), (0.62, y), (1.05, y + 0.06)], S, w=0.02, t=0.03, off=0.085, cu=CU), "glow")
    p.add(on(BIG, gem((0, 0, 0), 0.075, 0.12, 0.05, turn=0), "r", 0.0, 0.94, 0.19), "glow")


# ── the rest ──────────────────────────────────────────────────────────────────
@a_("gorget", "torso", fit="neck")
def _(p):
    m, rim = stand_collar(0.18, 0.60, 0.74, gap=14, t=0.06, dip=0.06, back=0.06, dz=0.82)
    p.add(m, "main", flat=0.9)
    p.add(crest_line(rim, 0.038, 5), "trim", flat=0.92)
    p.add(tube([V(*rim[0]), V(0.05, 0.94, -0.64), V(*rim[-1])], 0.036, 5), "trim")


TS = Skirt([(1.5, 1.08, 0.61), (1.05, 1.10, 0.64), (0.2, 1.24, 0.76)])


@a_("tasset_leather", "leg")
def _(p):
    S = TS.S
    for t0, t1, y in ((0.10, 0.34, 0.42), (0.36, 0.64, 0.30), (0.66, 0.90, 0.42)):
        poly = ccw([TS.k(t0, 1.06), TS.k(t1, 1.06), TS.k(t1, y + 0.08), TS.k((t0 + t1) / 2, y - 0.04), TS.k(t0, y + 0.08)])
        cu = TS.cut(0.8, 2)
        p.add(sheet(poly, S, t=0.045, b=0.016, cu=cu, back=True), "main", flat=0.84)
        p.add(border(poly, S, w=0.03, t=0.018, b=0.007, off=0.042, cu=cu), "trim")
        x, yy = TS.k((t0 + t1) / 2, 0.72)
        p.add(sheet(at(spear(0.05, 0.07), x, yy), S, t=0.02, b=0.01, off=0.045), "metal")


@a_("tasset_plate", "leg")
def _(p):
    S = TS.S
    cu = TS.cut(0.7)
    for y, off in ((0.36, 0.0), (0.62, 0.04)):
        poly = TS.poly([(0.22, 1.08), (0.26, y + 0.08)], [(0.20, y), (0.36, y - 0.02), (0.5, y - 0.12), (0.64, y - 0.02), (0.80, y)], [(0.22, 1.08), (0.26, y + 0.08)])
        p.add(sheet(poly, S, t=0.055, b=0.02, off=off, cu=cu, cv=[0.8], back=True), "second" if off == 0 else "main", flat=0.86)
        p.add(border(poly, S, w=0.05, t=0.03, b=0.012, off=off + 0.048, cu=cu, cv=[0.8]), "trim", flat=0.9)


@a_("greave_leather", "leg")
def _(p):
    L = limb_rows("leg", 0.085)
    q = [(-0.36, 0.14), (0.0, 0.26), (0.36, 0.14), (0.34, -0.50), (0.0, -0.62), (-0.34, -0.50)]
    p.add(sheet(q, L.at("f"), t=0.055, b=0.022), "main", flat=0.86)
    p.add(border(q, L.at("f"), w=0.03, t=0.016, b=0.006, off=0.052), "trim")
    for y in (0.0, -0.36):
        p.add(band(y + 0.04, y - 0.04, 0.5, 0.5, 0.10), "leather", flat=0.85)


@a_("greave_plate", "leg")
def _(p):
    p.add(shaft(-0.06, -0.62, 0.085, 0.02, b=0.026), "second", flat=0.84)
    L = limb_rows("leg", 0.095)
    F = L.at("f")
    knee = [(-0.40, 0.10), (-0.24, 0.26), (0.0, 0.36), (0.24, 0.26), (0.40, 0.10), (0.24, -0.10), (0.0, -0.22), (-0.24, -0.10)]
    p.add(sheet(knee, F, t=0.10, b=0.05, puff=0.03), "main", flat=0.95)
    p.add(border(knee, F, w=0.045, t=0.03, b=0.012, off=0.085), "trim", flat=0.92)
    p.add(line([(0, -0.18), (0, -0.60)], F, w=0.045, t=0.04, off=0.0, b=0.02), "main", flat=1.0)
    for a in "frbl":
        p.add(line([(-0.53, -0.56), (0.53, -0.56)], L.at(a), w=0.035, t=0.03, off=0.0, b=0.012, step=None), "trim", flat=0.9)
    p.add(loft([Row(-0.64, 0.46, 0.26, 0.12, 0, -0.42), Row(-0.68, 0.57, 0.32, 0.14, 0, -0.38, kind="e"), Row(-0.88, 0.605, 0.36, 0.14, 0, -0.36)], bottom=False), "main", flat=0.92)


@a_("knee", "leg")
def _(p):
    L = limb_rows("leg", 0.06)
    k = [(-0.34, 0.16), (0.0, 0.30), (0.34, 0.16), (0.30, -0.12), (0.0, -0.26), (-0.30, -0.12)]
    p.add(sheet(k, L.at("f"), t=0.09, b=0.04, puff=0.02), "main", flat=0.9)
    p.add(border(k, L.at("f"), w=0.035, t=0.02, b=0.008, off=0.082), "trim")
    p.add(band(0.06, -0.04, 0.5, 0.5, 0.065), "leather", flat=0.8)


@a_("bracer_leather", "arm")
def _(p):
    p.add(cuff(-0.10, -0.74, 0.075, 0.01, b=0.022), "main", flat=0.84)
    L = limb_rows("arm", 0.085)
    for y in (-0.16, -0.68):
        p.add(band(y + 0.045, y - 0.045, 0.5, 0.5, 0.10), "trim", flat=0.9)
    S = L.at("r")
    p.add(sheet([(-0.26, -0.22), (0.26, -0.22), (0.20, -0.56), (0.0, -0.66), (-0.20, -0.56)], S, t=0.035, b=0.016), "main", flat=1.0)
    for y in (-0.28, -0.42, -0.56):
        p.add(line([(-0.16, y), (0.16, y - 0.07)], L.at("l"), w=0.016, t=0.02), "leather")


@a_("bracer_plate", "arm")
def _(p):
    p.add(cuff(0.0, -0.78, 0.085, 0.02, b=0.026), "main", flat=0.85)
    L = limb_rows("arm", 0.10)
    for y in (-0.04, -0.72):
        p.add(band(y + 0.055, y - 0.055, 0.5, 0.5, 0.125, b=0.026), "trim", flat=0.9)
    S = L.at("r")
    q = [(-0.32, -0.06), (0.0, 0.16), (0.32, -0.06), (0.24, -0.52), (0.0, -0.70), (-0.24, -0.52)]
    p.add(sheet(q, S, t=0.07, b=0.03), "main", flat=0.96)
    p.add(border(q, S, w=0.04, t=0.022, b=0.009, off=0.065), "trim", flat=0.92)


@a_("bracer_rune", "arm")
def _(p):
    p.add(cuff(-0.10, -0.74, 0.07, 0.015, b=0.022), "main", flat=0.88)
    L = limb_rows("arm", 0.085)
    for y in (-0.15, -0.69):
        p.add(band(y + 0.04, y - 0.04, 0.5, 0.5, 0.105), "trim", flat=0.92)
    for a in "frb":
        S = L.at(a)
        p.add(line([(-0.30, -0.42), (-0.14, -0.30), (0.0, -0.42), (0.14, -0.54), (0.30, -0.42)], S, w=0.018, t=0.018), "glow")
        p.add(sheet(at(star4(0.06, 0.09, 0.3), 0.0, -0.42), S, t=0.022, b=0.008), "glow")


@a_("gauntlet", "arm")
def _(p):
    """plate to the knuckles"""
    p.add(cuff(-0.02, -0.62, 0.085, 0.05, b=0.026), "main", flat=0.86)
    p.add(band(0.02, -0.10, 0.5, 0.5, 0.12, b=0.028), "trim", flat=0.9)
    p.add(boxy(-0.60, -1.04, 0.545, 0.545, 0.12, 0.06), "second", flat=0.82)
    L = limb_rows("arm", 0.05)
    for a in "rf":
        S = L.at(a)
        for k in range(3):
            y = -0.66 - k * 0.115
            p.add(sheet([(-0.42, y), (0.42, y), (0.42, y - 0.08), (0.0, y - 0.13), (-0.42, y - 0.08)], S, t=0.045, b=0.02, off=0.004 * (3 - k)), "main", flat=0.96)
    p.add(on(L, box(0, 0, -0.05, 0.84, 0.10, 0.09, 0.03), "r", 0, -0.94), "trim", flat=0.92)


@a_("claws", "arm")
def _(p):
    p.add(cuff(-0.20, -0.66, 0.075, 0.03, b=0.022), "main", flat=0.84)
    p.add(boxy(-0.62, -1.02, 0.53, 0.53, 0.12, 0.06), "main", flat=0.8)
    for z in (-0.34, -0.11, 0.12, 0.35):
        p.add(lock(curve([(0.50, -0.78, z), (0.62, -0.96, z), (0.60, -1.22, z), (0.48, -1.42, z)], 3), 0.13, 0.055, out=(1, 0, 0), root=0.9, peak=0.15, point=0.7), "trim", flat=0.95)
        p.add(on(limb_rows("arm", 0.04), box(0, 0, -0.03, 0.15, 0.20, 0.06, 0.02), "r", z, -0.76), "main", flat=1.0)


@a_("belt_ornate", "torso")
def _(p):
    p.add(band(-0.46, -0.78, 1.0, 0.5, 0.09, b=0.028), "leather", flat=0.86)
    for y in (-0.49, -0.75):
        p.add(band(y + 0.025, y - 0.025, 1.0, 0.5, 0.108, b=0.01), "trim", flat=0.94)
    L = limb_rows("torso", 0.10)
    o = [(-0.24, -0.62), (-0.14, -0.44), (0.14, -0.44), (0.24, -0.62), (0.14, -0.82), (0.0, -0.92), (-0.14, -0.82)]
    p.add(sheet(o, L.at("f"), t=0.08, b=0.035), "trim", flat=0.94)
    p.add(on(L, gem((0, 0, 0), 0.09, 0.12, 0.05, turn=0), "f", 0, -0.64, 0.075), "metal", flat=1.0)
    for s in (-1, 1):
        for x in (0.46, 0.74):
            p.add(sheet(at(spear(0.07, 0.10), s * x, -0.62), L.at("f"), t=0.035, b=0.016), "trim")
        p.add(sheet(at(spear(0.07, 0.10), s * 0.5, -0.62), L.at("b"), t=0.035, b=0.016), "trim")


@a_("book", "torso")
def _(p):
    """a chained spell book at the hip"""
    L = limb_rows("torso", 0.12)
    for m, sl, k in ((box(0, 0, -0.10, 0.40, 0.50, 0.18, 0.02), "main", 0.9), (box(0.02, 0, -0.10, 0.40, 0.44, 0.12, 0.01), "metal", 1.0), (box(-0.19, 0, -0.10, 0.05, 0.52, 0.20, 0.02), "leather", 0.8), (sheet(at(star4(0.12, 0.16, 0.25), 0, 0), FRONT(-0.19), t=0.02, b=0.008), "trim", 1.0)):
        p.add(on(L, m, "f", 0.62, -0.78, 0.0, deg=4), sl, flat=k)
    S = L.at("f")
    p.add(tube([S(0.50, -0.52, 0.10), S(0.36, -0.66, 0.06), S(0.10, -0.60, 0.02)], 0.024, 5), "trim")


@a_("core", "torso")
def _(p):
    """a lit heart"""
    p.add(on(CH, gem((0, 0, 0), 0.14, 0.18, 0.09, turn=0), "f", 0.0, 0.42, 0.13), "glow")
    S = CH.at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.18, 0.46), (s * 0.40, 0.62), (s * 0.80, 0.66)], S, w=0.017, t=0.02, off=0.12, taper=[1, 1, 0.3]), "glow")
        p.add(line([(s * 0.16, 0.36), (s * 0.34, 0.14), (s * 0.30, -0.12)], S, w=0.017, t=0.02, off=0.10, taper=[1, 1, 0.3]), "glow")


@a_("plate_rune", "torso")
def _(p):
    S = CH.at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.22, 0.66), (s * 0.52, 0.52), (s * 0.70, 0.60), (s * 0.90, 0.50)], S, w=0.017, t=0.02, off=0.115, taper=[0.4, 1, 1, 0.3]), "glow")
        p.add(line([(s * 0.10, -0.02), (s * 0.40, 0.03), (s * 0.60, 0.12)], S, w=0.015, t=0.02, off=0.10, taper=[1, 1, 0.3]), "glow")
        p.add(line([(s * 0.12, 0.70), (s * 0.40, 0.46), (s * 0.44, 0.0)], BK.at("b"), w=0.017, t=0.02, off=0.09, taper=[0.4, 1, 0.3]), "glow")


@a_("sun", "torso")
def _(p):
    q = []
    for k in range(24):
        r = (0.27 if k % 3 == 0 else 0.15) if k % 2 == 0 else 0.13
        q.append((r * math.sin(2 * math.pi * k / 24), r * math.cos(2 * math.pi * k / 24)))
    p.add(on(CH, sheet(q, FRONT(0), t=0.04, b=0.016), "f", 0, 0.44, 0.12), "trim")
    p.add(on(CH, gem((0, 0, 0), 0.10, 0.10, 0.06, 8), "f", 0, 0.44, 0.155), "glow")


@a_("leg_rune", "leg")
def _(p):
    L = limb_rows("leg", 0.13)
    p.add(line([(-0.14, -0.20), (0.0, -0.30), (0.14, -0.20)], L.at("f"), w=0.018, t=0.02), "glow")
    p.add(line([(-0.30, -0.46), (0.0, -0.40), (0.30, -0.46)], limb_rows("leg", 0.095).at("r"), w=0.018, t=0.022), "glow")
    p.add(line([(0.0, -0.10), (0.0, -0.40)], limb_rows("leg", 0.095).at("r"), w=0.016, t=0.022), "glow")
