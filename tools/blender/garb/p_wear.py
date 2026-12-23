"""
THE SHARED WARDROBE: the pieces every other outfit is cut from (Hunter/GarbSets picks them by a
top's, a bottom's, a shoe's flags). Colour slots: main, trim (piping and edges), second (a lining,
a shirt under), metal, leather, glow, dark.
"""
from parts import *
from piece import piece

G = "wear"
TL = limb_rows("torso", 0.04)
AL = limb_rows("arm", 0.05)
LL = limb_rows("leg", 0.035)
JL = limb_rows("torso", 0.06, [(1.0,), (0.0, -0.01), (-1.0, 0.02)])


def p_(name, limb, **kw):
    kw.setdefault("group", name)
    return piece("w_" + name, limb, **kw)


# ── bodies ────────────────────────────────────────────────────────────────────
@p_("shirt", "torso")
def _(p):
    p.add(shirt(0.035, rows=[(0.3, 0.0), (-0.2, -0.012), (-0.45, 0.008), (-0.8, 0.0)]), "main", flat=0.88)
    F, B = TL.at("f"), TL.at("b")
    for s in (-1, 1):
        p.add(line([(s * 0.86, 0.35), (s * 0.62, 0.05), (s * 0.70, -0.25)], F, w=0.02, t=0.012, taper=[0.2, 1, 0.2]), "main", flat=0.98)
        p.add(line([(s * 0.80, -0.55), (s * 0.45, -0.72)], F, w=0.02, t=0.012, taper=[0.2, 1, 0.2]), "main", flat=0.98)
    m, rim = stand_collar(0.05, 0.47, 0.50, gap=0.5, t=0.05, nu=16, nv=1)
    p.add(m, "trim", flat=0.95)
    p.add(band(-0.93, -1.0, 1.0, 0.5, 0.05, b=0.01), "trim", flat=0.92)


@p_("tank", "torso")
def _(p):
    S = Limb([(1.0, 1.02, 0.54, 0.12), (-1.0, 1.02, 0.54, 0.12)])
    p.add(shirt(0.035, y1=0.42, rows=[(0.0, 0.0)]), "main", flat=0.88)
    for a in "fb":
        poly = [(-0.90, 0.40), (0.90, 0.40), (0.78, 0.62), (0.74, 1.0), (0.44, 1.0), (0.40, 0.72), (0.18, 0.56), (-0.18, 0.56), (-0.40, 0.72), (-0.44, 1.0), (-0.74, 1.0), (-0.78, 0.62)]
        p.add(sheet(poly, S.at(a), t=0.03, b=0.01, off=-0.02), "main", flat=0.88)
        p.add(line([(0.42, 1.0), (0.40, 0.72), (0.18, 0.57), (-0.18, 0.57), (-0.40, 0.72), (-0.42, 1.0)], S.at(a), w=0.02, t=0.016), "trim")
    for s in (-1, 1):
        p.add(box(s * 0.59, 1.0, 0, 0.30, 0.05, 1.06, 0.018), "main")


@p_("hoodie", "torso")
def _(p):
    p.add(shirt(0.075, rows=[(0.2, 0.0), (-0.3, 0.012), (-0.76, 0.02), (-0.80, -0.03, -0.03, "e")]), "main", flat=0.86)
    L = limb_rows("torso", 0.085)
    F = L.at("f")
    pk = [(-0.58, -0.70), (0.58, -0.70), (0.58, -0.46), (0.34, -0.12), (-0.34, -0.12), (-0.58, -0.46)]
    p.add(sheet(pk, F, t=0.05, b=0.018), "main", flat=0.96)
    for s in (-1, 1):
        p.add(line([(s * 0.56, -0.46), (s * 0.34, -0.14)], F, w=0.026, t=0.02, off=0.045), "trim", flat=0.9)
        S = L.at("f")
        p.add(tube([S(s * 0.20, 0.90, 0.05), S(s * 0.21, 0.60, 0.04), S(s * 0.19, 0.30, 0.04)], 0.022, 5), "trim")
        p.add(tube([S(s * 0.19, 0.31, 0.04), S(s * 0.19, 0.22, 0.04)], 0.032, 5), "metal")
    p.add(band(-0.82, -1.0, 1.0, 0.5, 0.055, b=0.02), "main", flat=0.95)
    for x in np.linspace(-0.85, 0.85, 12):
        for a in "fb":
            p.add(line([(x, -0.84), (x, -0.98)], limb_rows("torso", 0.055).at(a), w=0.010, t=0.008, step=None), "main", flat=0.75)


@p_("hood", "torso", fit="neck")
def _(p):
    m, rim, fn = hood_down(front=26, rim_y=1.24, rim_r=(0.76, 0.60), full=0.98, tip=0.26, sag=0.40, chest=0.76, nu=20)
    p.add(m, "main", flat=0.84)
    p.add(crest_line(rim, 0.032, 5), "trim", flat=0.95)


@p_("jacket", "torso")
def _(p):
    """an open jacket over the shirt: a zip, slant pockets, a ribbed hem"""
    E = [(0.30, 1.0), (0.32, 0.2), (0.34, -0.80)]
    p.add(jacket(JL, E, t=0.06), "main", flat=0.86)
    p.add(yoke(w=1.10, d=0.61, y=0.985, t=0.055, front=0.30), "main", flat=0.9)
    F, B = JL.at("f"), JL.at("b")
    for s in (-1, 1):
        p.add(line([(s * 0.325, 0.96), (s * 0.345, 0.2), (s * 0.365, -0.80)], F, w=0.024, t=0.03, off=0.05), "metal")
        p.add(line([(s * 0.52, -0.10), (s * 0.74, -0.50)], F, w=0.030, t=0.024, off=0.055), "trim")
        p.add(line([(s * 0.42, 0.55), (s * 0.92, 0.62)], F, w=0.012, t=0.012, off=0.058), "main", flat=1.0)
        p.add(line([(s * 0.60, 0.95), (s * 0.66, 0.40), (s * 0.55, -0.70)], B, w=0.012, t=0.012, off=0.058), "main", flat=1.0)
    p.add(line([(-0.9, 0.55), (0.9, 0.55)], B, w=0.012, t=0.012, off=0.058), "main", flat=1.0)


@p_("rib_hem", "torso")
def _(p):
    f = lambda s, y: (round_from_front(JL, s, y), y)
    right = [f(0.33, -0.78), f(0.33, -1.0)]
    poly = ccw([(u, y) for u, y in right] + [(-u, y) for u, y in right[::-1]])
    S = JL.at("b")
    p.add(sheet(poly, S, t=0.075, b=0.022, cu=S.corners(-0.9)), "trim", flat=0.9)


@p_("coat", "torso")
def _(p):
    """a long coat's body: edges piped, a back seam and a half belt"""
    E = [(0.30, 1.0), (0.33, 0.3), (0.40, -0.35), (0.46, -1.0)]
    p.add(jacket(JL, E, t=0.065), "main", flat=0.86)
    p.add(yoke(w=1.105, d=0.615, y=0.985, t=0.055, front=0.30), "main", flat=0.9)
    F, B = JL.at("f"), JL.at("b")
    for s in (-1, 1):
        p.add(line([(s * (x + 0.03), y) for x, y in E], F, w=0.028, t=0.022, off=0.06), "trim", flat=0.95)
        p.add(sheet([(s * 0.54, -0.30), (s * 0.88, -0.24), (s * 0.88, -0.36), (s * 0.54, -0.42)], F, t=0.03, b=0.012, off=0.06), "main", flat=0.97)
        p.add(line([(s * 0.80, 0.55), (s * 0.66, 0.0), (s * 0.72, -0.9)], F, w=0.012, t=0.012, off=0.06), "main", flat=1.0)
    p.add(line([(0, 0.8), (0, -0.98)], B, w=0.014, t=0.014, off=0.06), "main", flat=1.0)
    p.add(line([(-0.55, -0.34), (0.55, -0.34)], B, w=0.075, t=0.035, off=0.055), "main", flat=0.96)
    for s in (-1, 1):
        p.add(on(JL, gem((0, 0, 0), 0.045, 0.045, 0.03, 6), "b", s * 0.46, -0.34, 0.09), "metal")


@p_("lapels", "torso")
def _(p):
    F = JL.at("f")
    for s in (-1, 1):
        lap = [(s * 0.30, 0.98), (s * 0.62, 0.92), (s * 0.70, 0.66), (s * 0.56, 0.62), (s * 0.60, 0.50), (s * 0.35, -0.02)]
        p.add(sheet(lap, F, t=0.04, b=0.014, off=0.055), "main", flat=0.95)
        p.add(line([(s * 0.64, 0.90), (s * 0.70, 0.67)], F, w=0.01, t=0.01, off=0.09), "trim")
    m, rim = stand_collar(0.17, 0.62, 0.70, gap=30, t=0.05, back=0.03, dz=0.82)
    p.add(m, "main", flat=0.95)


@p_("tie", "torso")
def _(p):
    F = limb_rows("torso", 0.04).at("f")
    p.add(sheet([(-0.075, 0.96), (0.075, 0.96), (0.05, 0.82), (-0.05, 0.82)], F, t=0.06, b=0.018), "main", flat=0.95)
    p.add(sheet([(-0.05, 0.82), (0.05, 0.82), (0.11, -0.10), (0.0, -0.26), (-0.11, -0.10)], F, t=0.045, b=0.015), "main", flat=0.88)
    for y in (0.5, 0.25, 0.0):
        p.add(line([(-0.08, y - 0.06), (0.08, y + 0.06)], F, w=0.016, t=0.01, off=0.04), "trim")


@p_("shirtfront", "torso")
def _(p):
    """a shirt's placket and its pointed collar"""
    F = TL.at("f")
    p.add(line([(0, 0.9), (0, -0.98)], F, w=0.05, t=0.014), "main", flat=0.96)
    for y in np.arange(0.7, -0.95, -0.3):
        p.add(on(TL, gem((0, 0, 0), 0.026, 0.026, 0.018, 6), "f", 0, y, 0.014), "trim")
    m, rim = stand_collar(0.13, 0.48, 0.53, gap=9, t=0.045)
    p.add(m, "main")
    for s in (-1, 1):
        p.add(sheet([(s * 0.05, 1.08), (s * 0.34, 1.06), (s * 0.30, 0.80), (s * 0.16, 0.84)], FRONT(-0.52), t=0.04, b=0.014), "main", flat=0.98)


@p_("vest", "torso")
def _(p):
    """a waistcoat: open V, points at the front"""
    L = limb_rows("torso", 0.06)
    p.add(shirt(0.06, y1=0.35, y0=-0.92, rows=[(0.1, 0.0), (-0.4, -0.01)]), "main", flat=0.86)
    for a in "fb":
        F = L.at(a)
        for s in (-1, 1):
            q = [(s * 0.02, -0.02), (s * 0.40, 0.98), (s * 0.80, 0.98), (s * 0.84, 0.60), (s * 0.95, 0.34), (s * 0.95, -0.02)] if a == "f" else [(0, 0.0), (0, 0.98), (s * 0.80, 0.98), (s * 0.84, 0.60), (s * 0.95, 0.34), (s * 0.95, 0.0)]
            p.add(sheet(q, F, t=0.03, b=0.012, off=-0.015), "main", flat=0.9)
            if a == "f":
                p.add(line([(s * 0.03, 0.0), (s * 0.40, 0.96)], F, w=0.018, t=0.016, off=0.012), "trim")
                p.add(sheet([(s * 0.0, -0.80), (s * 0.60, -0.80), (s * 0.22, -1.04)], F, t=0.03, b=0.01, off=-0.02), "main", flat=0.9)
                p.add(line([(s * 0.42, -0.42), (s * 0.80, -0.38)], F, w=0.026, t=0.018), "trim")
    for y in (-0.15, -0.38, -0.61):
        p.add(on(L, gem((0, 0, 0), 0.036, 0.036, 0.024, 6), "f", 0.06, y, 0.002), "metal")
    for s in (-1, 1):
        p.add(box(s * 0.60, 1.0, 0, 0.42, 0.06, 1.10, 0.02), "main")


@p_("apron", "torso")
def _(p):
    F = limb_rows("torso", 0.05).at("f")
    bib = [(-0.42, 0.62), (0.42, 0.62), (0.50, 0.0), (0.86, -0.18), (0.86, -1.02), (-0.86, -1.02), (-0.86, -0.18), (-0.50, 0.0)]
    p.add(sheet(bib, F, t=0.035, b=0.012), "main", flat=0.9)
    p.add(border(bib, F, w=0.03, t=0.012, b=0.004, off=0.033), "trim")
    p.add(sheet([(-0.40, -0.30), (0.40, -0.30), (0.40, -0.72), (-0.40, -0.72)], F, t=0.03, b=0.012, off=0.03), "main", flat=0.97)
    for s in (-1, 1):
        p.add(line([(s * 0.36, 0.60), (s * 0.34, 1.0)], F, w=0.045, t=0.03), "trim")
        p.add(line([(s * 0.36, 0.98), (-s * 0.62, -0.20)], limb_rows("torso", 0.05).at("b"), w=0.045, t=0.025), "trim")
    p.add(band(-0.14, -0.24, 1.0, 0.5, 0.06), "trim")


@p_("quilt", "torso")
def _(p):
    L = limb_rows("torso", 0.065)
    p.add(shirt(0.065, rows=[(0.1, 0.0), (-0.4, 0.0)]), "main", flat=0.8)
    for a in "fb":
        p.add(quilt(L.at(a), -0.86, 0.86, -0.82, 0.86, 0.29, w=0.012), "main", flat=1.0)
    for a in "rl":
        p.add(quilt(L.at(a), -0.36, 0.36, -0.82, 0.86, 0.29, w=0.012), "main", flat=1.0)
    p.add(line([(0, 0.95), (0, -0.98)], L.at("f"), w=0.055, t=0.03), "trim", flat=0.92)
    for y in (0.72, 0.36, 0.0, -0.36, -0.72):
        p.add(on(L, box(0, 0, -0.02, 0.22, 0.045, 0.04, 0.012), "f", 0, y, 0.02), "metal")


@p_("lamellar", "torso")
def _(p):
    """rows of small plates, each over the one below"""
    L = limb_rows("torso", 0.06)
    p.add(shirt(0.05), "main", flat=0.6)
    for k in range(5):
        y1 = 0.72 - k * 0.34
        for a, hw, n in (("f", 0.92, 6), ("b", 0.92, 6), ("r", 0.42, 3), ("l", 0.42, 3)):
            S = L.at(a)
            w = 2 * hw / n
            for i in range(n):
                x = -hw + w * (i + 0.5)
                p.add(sheet([(x - w * 0.47, y1), (x - w * 0.47, y1 - 0.28), (x, y1 - 0.38), (x + w * 0.47, y1 - 0.28), (x + w * 0.47, y1)], S, t=0.045, b=0.016, off=0.004 * (5 - k)), "metal" if k % 2 == 0 else "main", flat=0.88)
    p.add(band(0.80, 0.68, 1.0, 0.5, 0.115), "trim")


@p_("mail", "torso")
def _(p):
    L = limb_rows("torso", 0.05)
    p.add(shirt(0.05), "metal", flat=0.62)
    for k in range(9):
        y = 0.86 - k * 0.21
        for a, hw in (("f", 0.90), ("b", 0.90), ("r", 0.40), ("l", 0.40)):
            n = 9 if hw > 0.5 else 4
            pts = []
            for i in range(n * 2 + 1):
                pts.append((-hw + hw * i / n, y - (0.05 if i % 2 else 0.0)))
            p.add(line(pts, L.at(a), w=0.018, t=0.022, step=None), "metal", flat=0.98)


@p_("wrap", "torso")
def _(p):
    """crossed over at the front: a gi, a robe, a hanbok"""
    L = limb_rows("torso", 0.06)
    p.add(shirt(0.055, rows=[(0.2, 0.0), (-0.3, -0.01)]), "main", flat=0.88)
    F, B = L.at("f"), L.at("b")
    p.add(sheet([(-0.94, 0.98), (0.30, 0.98), (-0.50, -0.55), (-0.94, -0.55)][::1], F, t=0.035, b=0.012), "main", flat=0.94)
    p.add(line([(-0.40, 0.99), (0.02, 0.40), (0.22, 0.12)], F, w=0.065, t=0.030), "trim", flat=0.94)
    p.add(line([(0.36, 0.99), (0.0, 0.42), (-0.50, -0.42)], F, w=0.065, t=0.042, off=0.02), "trim", flat=0.94)
    p.add(line([(-0.38, 0.99), (0.0, 0.88), (0.38, 0.99)], B, w=0.05, t=0.025), "trim", flat=0.94)


@p_("kesa", "torso")
def _(p):
    L = limb_rows("torso", 0.10)
    for a, s in (("f", 1), ("b", -1)):
        p.add(line([(s * -0.70, 1.0), (s * -0.1, 0.25), (s * 0.80, -0.60)], L.at(a), w=0.26, t=0.045, b=0.016), "main", flat=0.88)
        for d in (-0.13, 0.13):
            p.add(line([(s * (-0.70 + d), 1.0 + d * 0.4), (s * (-0.1 + d), 0.25 + d), (s * (0.80 + d * 0.4), -0.60 + d)], L.at(a), w=0.012, t=0.012, off=0.043), "trim")


# ── what sits on a body ───────────────────────────────────────────────────────
@p_("buttons2", "torso")
def _(p):
    """double-breasted: the overlap and two rows"""
    L = limb_rows("torso", 0.09)
    F = L.at("f")
    p.add(sheet([(-0.44, 0.96), (0.44, 0.96), (0.38, -0.96), (-0.38, -0.96)], F, t=0.035, b=0.013), "main", flat=0.93)
    p.add(line([(0.43, 0.94), (0.37, -0.94)], F, w=0.018, t=0.014, off=0.03), "trim")
    for y in (0.70, 0.38, 0.06, -0.62):
        for s in (-1, 1):
            p.add(on(L, gem((0, 0, 0), 0.055, 0.055, 0.035, 8), "f", s * 0.27, y, 0.035), "metal")


@p_("buttons1", "torso")
def _(p):
    L = limb_rows("torso", 0.09)
    p.add(line([(0, 0.92), (0, -0.96)], L.at("f"), w=0.055, t=0.02), "main", flat=0.95)
    for y in (0.72, 0.38, 0.04, -0.30, -0.64):
        p.add(on(L, gem((0, 0, 0), 0.042, 0.042, 0.03, 8), "f", 0, y, 0.02), "metal")


@p_("frogs", "torso")
def _(p):
    L = limb_rows("torso", 0.10)
    for y in (0.72, 0.42, 0.12):
        p.add(on(L, frog(0.36, 0.028), "f", 0, y, 0.0), "metal")


@p_("zip", "torso")
def _(p):
    L = limb_rows("torso", 0.10)
    p.add(line([(0, 0.96), (0, -0.98)], L.at("f"), w=0.03, t=0.024), "metal")
    p.add(on(L, box(0, -0.05, -0.02, 0.05, 0.14, 0.035, 0.012), "f", 0, 0.88, 0.02), "metal")


@p_("stripes", "torso")
def _(p):
    L = limb_rows("torso", 0.095)
    for a in "fb":
        for s in (-1, 1):
            p.add(line([(s * 0.86, 0.70), (s * 0.70, 0.30), (s * 0.70, -0.96)], L.at(a), w=0.035, t=0.014), "trim")


@p_("pockets", "torso")
def _(p):
    L = limb_rows("torso", 0.09)
    F = L.at("f")
    for s in (-1, 1):
        for y, h in ((0.42, 0.34), (-0.42, 0.42)):
            p.add(on(L, box(0, 0, -0.045, 0.46, h, 0.09, 0.022), "f", s * 0.52, y - 0.02), "main", flat=0.92)
            p.add(on(L, box(0, 0, -0.055, 0.50, h * 0.36, 0.09, 0.02), "f", s * 0.52, y + h * 0.36), "main", flat=1.0)
            p.add(on(L, gem((0, 0, 0), 0.03, 0.03, 0.02, 6), "f", s * 0.52, y + h * 0.30, 0.10), "metal")


@p_("epaulettes", "arm")
def _(p):
    p.add(sheet([(-0.40, -0.30), (0.44, -0.34), (0.60, 0.0), (0.44, 0.34), (-0.40, 0.30)], plane((0, 1.06, 0), (1, 0, 0), (0, 0, -1)), t=0.06, b=0.022), "main", flat=0.95)
    p.add(border([(-0.40, -0.30), (0.44, -0.34), (0.60, 0.0), (0.44, 0.34), (-0.40, 0.30)], plane((0, 1.12, 0), (1, 0, 0), (0, 0, -1)), w=0.06, t=0.02, b=0.007), "metal")
    for k, z in enumerate(np.linspace(-0.44, 0.44, 9)):
        x = 0.615
        p.add(tube([(x - 0.02, 1.06, z), (x + 0.03, 0.96, z), (x + 0.03, 0.76, z)], 0.038, 5, radii=[0.8, 1, 0.9]), "metal")


@p_("collar_stand", "torso", fit="neck")
def _(p):
    m, rim = stand_collar(0.17, 0.52, 0.58, gap=10, t=0.055)
    p.add(m, "main", flat=0.94)
    p.add(crest_line(rim, 0.02, 5), "trim")


@p_("collar_high", "torso", fit="neck")
def _(p):
    m, rim = stand_collar(0.28, 0.56, 0.74, gap=22, t=0.06, back=0.08, dip=0.05)
    p.add(m, "main", flat=0.9)
    p.add(crest_line(rim, 0.028, 5), "trim")


@p_("collar_flare", "torso", fit="neck")
def _(p):
    m, rim = stand_collar(0.34, 0.58, 0.98, gap=36, t=0.06, back=0.30, dip=0.10, dz=0.76, sq=2.4)
    p.add(m, "main", flat=0.88)
    p.add(crest_line(rim, 0.034, 5), "trim")
    for q in (3, 7, 11):
        p.add(tube([V(*rim[q]), V(*rim[q]) * V(0.72, 1, 0.72) + V(0, -0.40, 0)], 0.02, 5, radii=[1, 0.3]), "trim")


@p_("collar_fur", "torso", fit="neck")
def _(p):
    rng = np.random.RandomState(2)
    for ring_, (r, y, n) in enumerate(((0.70, 1.12, 11), (0.88, 1.02, 13))):
        for i in range(n):
            a = 2 * math.pi * (i + ring_ * 0.5) / n
            c = V(math.sin(a) * r, y - 0.05 * max(0, math.cos(a)), -math.cos(a) * r * 0.80)
            o = V(math.sin(a), 0.0, -math.cos(a) * 0.8)
            p.add(lock(curve([c - o * 0.16 + V(0, 0.05, 0), c + V(0, 0.09, 0), c + o * 0.15 + V(rng.uniform(-0.05, 0.05), -0.02, 0), c + o * 0.20 + V(rng.uniform(-0.08, 0.08), -0.17, 0)], 1), 0.46, 0.14, out=lambda q: V(0, 1, 0) + o * 0.5, root=0.7, peak=0.4), "main", flat=0.88)


@p_("collar_sailor", "torso")
def _(p):
    L = limb_rows("torso", 0.075)
    B, F = L.at("b"), L.at("f")
    sq = [(-0.80, 0.98), (0.80, 0.98), (0.80, 0.26), (-0.80, 0.26)]
    p.add(sheet(sq, B, t=0.035, b=0.012), "main", flat=0.92)
    for d in (0.07, 0.13):
        p.add(line([(-0.80 + d, 0.96), (-0.80 + d, 0.26 + d), (0.80 - d, 0.26 + d), (0.80 - d, 0.96)], B, w=0.014, t=0.012, off=0.032), "trim")
    for s in (-1, 1):
        v = [(s * 0.30, 0.98), (s * 0.80, 0.98), (s * 0.72, 0.62), (s * 0.05, 0.16)]
        p.add(sheet(v, F, t=0.035, b=0.012), "main", flat=0.92)
        p.add(line([(s * 0.72, 0.96), (s * 0.66, 0.66), (s * 0.12, 0.28)], F, w=0.014, t=0.012, off=0.032), "trim")
        p.add(box(s * 0.62, 1.03, 0, 0.42, 0.05, 1.12, 0.018), "main")
    for s in (-1, 1):
        p.add(sheet([(0, 0.18), (s * 0.24, 0.30), (s * 0.26, 0.04)], F, t=0.05, b=0.018, off=0.03), "second")
        p.add(sheet([(0, 0.16), (s * 0.15, -0.20), (s * 0.04, -0.24)], F, t=0.04, b=0.014, off=0.03), "second")


@p_("belt", "torso")
def _(p):
    p.add(band(-0.52, -0.74, 1.0, 0.5, 0.095, b=0.022), "leather", flat=0.88)
    L = limb_rows("torso", 0.10)
    p.add(on(L, buckle(0.30, 0.28, 0.06, 0.055), "f", 0, -0.63, 0.0), "metal")
    for x in (-0.62, 0.62):
        for a in "fb":
            p.add(on(L, box(0, 0, -0.02, 0.07, 0.28, 0.045, 0.012), a, x, -0.63), "leather", flat=1.0)


@p_("belt_pouches", "torso")
def _(p):
    L = limb_rows("torso", 0.11)
    for a, u, w, h in (("f", -0.66, 0.34, 0.36), ("f", 0.60, 0.26, 0.30), ("r", 0.0, 0.40, 0.42), ("b", 0.55, 0.34, 0.34), ("b", -0.5, 0.40, 0.30)):
        b, f, c = pouch(w, h, 0.17)
        for m, sl, k in ((b, "leather", 0.76), (f, "leather", 1.0), (c, "metal", 0.95)):
            p.add(on(L, m, a, u, -0.72, 0.0), sl, flat=k)


@p_("sash", "torso")
def _(p):
    L = limb_rows("torso", 0.10)
    p.add(band(-0.34, -0.74, 1.0, 0.5, 0.10, b=0.03), "main", flat=0.86)
    for y in (-0.46, -0.62):
        p.add(band(y + 0.02, y - 0.02, 1.0, 0.5, 0.112, b=0.008), "main", flat=1.0)
    for s in (-1, 1):
        p.add(sheet([(0.36, -0.52), (0.36 + s * 0.20, -0.40), (0.36 + s * 0.22, -0.66)], L.at("f"), t=0.09, b=0.03), "main", flat=0.97)
    p.add(on(L, box(0, 0, -0.06, 0.15, 0.17, 0.10, 0.03), "f", 0.36, -0.53), "trim", flat=0.95)


@p_("sash_tail", "leg", sway="ribbon")
def _(p):
    for d, ln, x in ((0.0, 1.05, -0.10), (0.03, 0.80, 0.10)):
        S = free(lambda u, v, d=d, x=x: (x + u + 0.05 * v, 1.42 - v, -(0.66 + d + 0.05 * v)))
        poly = [(-0.10, 0.0), (0.10, 0.0), (0.14, ln), (0.0, ln - 0.09), (-0.14, ln)]
        p.add(sheet(poly, S, t=0.03, b=0.01, cv=2, back=True), "main", flat=0.9)
        p.add(line([(-0.135, ln - 0.10), (0.0, ln - 0.18), (0.135, ln - 0.10)], S, w=0.02, t=0.012, off=0.028), "trim")


@p_("rope", "torso")
def _(p):
    L = limb_rows("torso", 0.09)
    for k in (0, 1):
        P = [L.point(s, -0.56 - 0.05 * math.sin(s * 9 + k * math.pi), 0.05 + 0.03 * math.cos(s * 9 + k * math.pi)) for s in np.linspace(0, 5.9, 40, endpoint=False)]
        p.add(tube(P, 0.048, 5, closed=True), "main")
    p.add(on(L, flower_knot(0.09, 0.034), "f", 0.12, -0.56, 0.05), "main")
    S = L.at("f")
    for x, ln in ((0.06, 0.36), (0.20, 0.44)):
        p.add(tube([S(x, -0.62, 0.06), S(x, -0.62 - ln, 0.07)], 0.034, 5), "main")


@p_("stole", "torso")
def _(p):
    L = limb_rows("torso", 0.115)
    for s in (-1, 1):
        for a in "fb":
            y0 = -1.02 if a == "f" else 0.35
            S = L.at(a)
            p.add(sheet([(s * 0.30, 1.0), (s * 0.62, 1.0), (s * 0.60, y0), (s * 0.28, y0)], S, t=0.035, b=0.012), "main", flat=0.92)
            for x in (0.31, 0.585):
                p.add(line([(s * x, 0.98), (s * x, y0 + 0.02)], S, w=0.014, t=0.012, off=0.032), "trim")
        p.add(box(s * 0.46, 1.03, 0, 0.32, 0.06, 1.24, 0.02), "main")
        p.add(on(L, sheet(at(star4(0.09, 0.15, 0.3), 0, 0), FRONT(0), t=0.02, b=0.007), "f", s * 0.445, 0.45, 0.035), "trim")


@p_("stole_end", "leg", sway="ribbon")
def _(p):
    S = free(lambda u, v: (-0.06 + u, 1.03 - v, -(0.63 + 0.06 * v)))
    poly = [(-0.16, 0), (0.16, 0), (0.18, 0.80), (0.0, 0.96), (-0.18, 0.80)]
    p.add(sheet(poly, S, t=0.032, b=0.01, cv=2, back=True), "main", flat=0.92)
    p.add(border(poly, S, w=0.03, t=0.014, b=0.005, off=0.03, cv=2), "trim")
    p.add(sheet(at(star4(0.09, 0.15, 0.3), 0, 0.58), S, t=0.016, b=0.005, off=0.03), "trim")


@p_("straps", "torso")
def _(p):
    """a crossed harness with buckles and a ring"""
    L = limb_rows("torso", 0.105)
    for a in "fb":
        S = L.at(a)
        for s in (-1, 1):
            p.add(line([(s * 0.70, 1.0), (s * 0.10, 0.22), (-s * 0.0, 0.10)], S, w=0.055, t=0.035), "leather", flat=0.9)
            p.add(line([(s * 0.06, 0.06), (s * 0.60, -0.36), (s * 0.94, -0.46)], S, w=0.055, t=0.035), "leather", flat=0.9)
        o = S(0, 0.12, 0.05)
        p.add(tube([S(0.10 * math.cos(t), 0.12 + 0.10 * math.sin(t), 0.045) for t in np.linspace(0, 2 * math.pi, 10, endpoint=False)], 0.024, 5, closed=True), "metal")
    for s in (-1, 1):
        p.add(on(L, buckle(0.17, 0.15, 0.045, 0.032), "f", s * 0.46, 0.68, 0.03, deg=s * -52), "metal")
        p.add(box(s * 0.70, 1.05, 0, 0.12, 0.05, 1.24, 0.015), "leather")


@p_("strap1", "torso")
def _(p):
    L = limb_rows("torso", 0.105)
    for a, s in (("f", 1), ("b", -1)):
        p.add(line([(s * -0.70, 1.0), (s * 0.05, 0.10), (s * 0.90, -0.62)], L.at(a), w=0.065, t=0.035), "leather", flat=0.9)
    p.add(on(L, buckle(0.20, 0.18, 0.05, 0.036), "f", -0.18, 0.38, 0.03, deg=40), "metal")
    p.add(box(-0.70, 1.05, 0, 0.14, 0.05, 1.24, 0.015), "leather")


@p_("knives", "torso")
def _(p):
    L = limb_rows("torso", 0.15)
    for k in range(3):
        x, y = 0.18 + k * 0.17, 0.36 - k * 0.21
        for m, sl in ((box(0, 0.10, -0.03, 0.05, 0.13, 0.05, 0.012), "leather"), (box(0, 0.02, -0.035, 0.11, 0.035, 0.06, 0.01), "metal"), (sheet([(-0.04, 0.0), (0.04, 0.0), (0.04, -0.16), (0, -0.24), (-0.04, -0.16)], FRONT(0), t=0.05, b=0.018), "metal")):
            p.add(on(L, m, "f", -x, y, 0.0, deg=0), sl)


@p_("runes", "torso")
def _(p):
    """glowing marks: a column down the front, an arc over the back"""
    L = limb_rows("torso", 0.10)
    F, B = L.at("f"), L.at("b")
    for s in (-1, 1):
        p.add(line([(s * 0.62, 0.80), (s * 0.62, 0.45), (s * 0.48, 0.30), (s * 0.48, -0.10), (s * 0.62, -0.24)], F, w=0.017, t=0.016), "glow")
        p.add(line([(s * 0.74, 0.62), (s * 0.74, 0.30)], F, w=0.013, t=0.014), "glow")
        p.add(line([(s * 0.20, 0.10), (s * 0.60, 0.35), (s * 0.60, 0.70)], B, w=0.017, t=0.016), "glow")
    p.add(sheet(at(star4(0.10, 0.22, 0.25), 0, 0.42), B, t=0.02, b=0.006), "glow")
    ringp = [(0.26 * math.cos(t), 0.42 + 0.26 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 16, endpoint=False)]
    p.add(line(ringp, B, w=0.014, t=0.014, closed=True, step=None), "glow")


@p_("emblem", "torso")
def _(p):
    L = limb_rows("torso", 0.115)
    sh = [(-0.13, 0.12), (0.13, 0.12), (0.13, -0.04), (0.0, -0.18), (-0.13, -0.04)]
    p.add(on(L, sheet(sh, FRONT(0), t=0.035, b=0.014), "f", -0.52, 0.55), "metal")
    p.add(on(L, sheet(at(star4(0.07, 0.10, 0.3), 0, -0.01), FRONT(-0.034), t=0.014, b=0.005), "f", -0.52, 0.55), "trim")


@p_("cross", "torso")
def _(p):
    L = limb_rows("torso", 0.115)
    c = [(-0.05, 0.16), (0.05, 0.16), (0.05, 0.05), (0.16, 0.05), (0.16, -0.05), (0.05, -0.05), (0.05, -0.16), (-0.05, -0.16), (-0.05, -0.05), (-0.16, -0.05), (-0.16, 0.05), (-0.05, 0.05)]
    p.add(on(L, sheet(c, FRONT(0), t=0.028, b=0.01), "f", -0.55, 0.52), "main")
    p.add(on(L, sheet([(x * 2, y * 2) for x, y in c], FRONT(0), t=0.028, b=0.01), "b", 0, 0.42), "main")


@p_("print", "torso")
def _(p):
    L = limb_rows("torso", 0.04)
    F = L.at("f")
    ringp = [(0.34 * math.cos(t), 0.25 + 0.34 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 18, endpoint=False)]
    p.add(line(ringp, F, w=0.035, t=0.010, closed=True, step=None), "trim")
    p.add(sheet(at(star4(0.20, 0.36, 0.2), 0, 0.25), F, t=0.012, b=0.004), "trim")


@p_("mantle", "torso")
def _(p):
    ML = Limb([(1.0, 1.10, 0.62, 0.20), (0.5, 1.14, 0.68, 0.22), (-0.2, 1.18, 0.74, 0.24)])
    for a in "fb":
        S = ML.at(a)
        poly = [(-1.02, 0.99), (1.02, 0.99), (1.03, 0.30), (0.55, 0.22), (0.0, 0.02), (-0.55, 0.22), (-1.03, 0.30)]
        cu = sorted([c for c in S.corners(0.5) if abs(c) < 1.04] + [0.0])
        p.add(sheet(poly, S, t=0.05, b=0.016, cu=cu, cv=[0.6], back=True), "main", flat=0.9)
        p.add(line([(x, y + 0.04) for x, y in poly[2:]], S, w=0.035, t=0.024, off=0.045, cu=cu), "trim")
    p.add(loft([Row(1.10, 0.86, 0.44, 0.2), Row(1.06, 1.08, 0.60, 0.2, kind="e"), Row(0.97, 1.13, 0.66, 0.2)], bottom=False), "main", flat=0.94)


@p_("mantle_arm", "arm")
def _(p):
    AM = Limb([(1.04, 0.60, 0.62, 0.20), (0.5, 0.63, 0.66, 0.2), (0.0, 0.66, 0.69, 0.2)])
    S = AM.at("r")
    a, d, q = AM.around(0.5)
    e = a + q + d + 0.40
    poly = [(-e, 1.0), (-e, 0.36), (-0.6, 0.26), (0.0, 0.10), (0.6, 0.26), (e, 0.36), (e, 1.0)]
    cu = sorted([c for c in S.corners(0.5)] + [0.0])
    p.add(sheet(poly, S, t=0.05, b=0.016, cu=cu, cv=[0.6], back=True), "main", flat=0.9)
    p.add(line([(u, y + 0.04) for u, y in poly[1:6]], S, w=0.035, t=0.024, off=0.045, cu=cu), "trim")
    p.add(loft([Row(1.10, 0.48, 0.50, 0.2), Row(1.06, 0.60, 0.62, 0.22, kind="e"), Row(0.97, 0.64, 0.665, 0.22)], bottom=False), "main", flat=0.94)


# ── sleeves ───────────────────────────────────────────────────────────────────
def creases(p, L, slot="main", k=1.0):
    for a, s in (("f", 1), ("b", -1)):
        S = L.at(a)
        p.add(line([(s * -0.40, 0.30), (s * 0.05, 0.16), (s * 0.40, -0.12)], S, w=0.018, t=0.012, taper=[0.2, 1, 0.3]), slot, flat=k)
        p.add(line([(s * -0.40, -0.02), (s * 0.10, 0.02), (s * 0.40, 0.22)], S, w=0.016, t=0.012, taper=[0.2, 1, 0.3]), slot, flat=k)


@p_("sleeve_short", "arm")
def _(p):
    p.add(sleeve(0.22, 0.055, rows=[(0.5, 0.0), (0.3, 0.018)], hem=0.045), "main", flat=0.88)
    p.add(band(0.30, 0.21, 0.5, 0.5, 0.08, b=0.012), "trim", flat=0.92)


@p_("sleeve_long", "arm")
def _(p):
    p.add(sleeve(-0.68, 0.055, rows=[(0.35, 0.0), (0.12, 0.018), (0.04, 0.0), (-0.3, 0.012), (-0.5, 0.02)]), "main", flat=0.86)
    creases(p, AL, k=0.97)
    p.add(band(-0.60, -0.70, 0.5, 0.5, 0.085, b=0.014), "trim", flat=0.92)


@p_("sleeve_rolled", "arm")
def _(p):
    p.add(sleeve(-0.02, 0.055, rows=[(0.4, 0.0), (0.15, 0.02)]), "main", flat=0.86)
    p.add(band(0.10, -0.12, 0.5, 0.5, 0.105, b=0.035), "main", flat=0.95)
    p.add(band(0.02, -0.04, 0.5, 0.5, 0.12, b=0.02), "trim", flat=0.92)


@p_("sleeve_puffy", "arm")
def _(p):
    R = []
    for k in range(4):
        y = 0.62 - k * 0.38
        R += [(y + 0.02, -0.01, -0.01, "e"), (y - 0.12, 0.09), (y - 0.26, 0.09)]
    p.add(sleeve(-0.72, 0.075, rows=[(0.78, 0.07)] + R[:-1] + [(-0.66, 0.0, 0.0, "e")]), "main", flat=0.9)
    p.add(band(-0.64, -0.78, 0.5, 0.5, 0.07, b=0.02), "trim", flat=0.92)


@p_("sleeve_wide", "arm")
def _(p):
    """a kimono sleeve: it widens to a deep square mouth"""
    L = Limb([(1.0, 0.55, 0.55), (0.3, 0.57, 0.60), (-0.78, 0.68, 0.80)])
    p.add(loft([Row(1.03, 0.50, 0.50, 0.09), Row(0.98, 0.55, 0.55, 0.11, kind="e"), Row(0.3, 0.57, 0.60, 0.12), Row(-0.75, 0.675, 0.79, 0.12), Row(-0.78, 0.65, 0.765, 0.12, kind="e")], bottom=False, hem=(0.05, 0.4)), "main", flat=0.88)
    p.add(loft([Row(-0.60, 0.63, 0.74, 0.12), Row(-0.60, 0.675, 0.785, 0.12, kind="e"), Row(-0.62, 0.69, 0.80, 0.12, kind="e"), Row(-0.79, 0.705, 0.825, 0.12), Row(-0.81, 0.69, 0.81, 0.12, kind="e"), Row(-0.81, 0.62, 0.74, 0.12, kind="e")], top=False, bottom=False), "trim", flat=0.94)


@p_("sleeve_bell", "arm")
def _(p):
    p.add(loft([Row(1.03, 0.50, 0.50, 0.09), Row(0.98, 0.55, 0.55, 0.11, kind="e"), Row(0.1, 0.56, 0.57, 0.12), Row(-0.3, 0.62, 0.64, 0.14), Row(-0.80, 0.74, 0.78, 0.16), Row(-0.83, 0.71, 0.75, 0.16, kind="e")], bottom=False, hem=(0.05, 0.45)), "main", flat=0.88)
    p.add(loft([Row(-0.66, 0.68, 0.72, 0.15), Row(-0.66, 0.72, 0.755, 0.16, kind="e"), Row(-0.68, 0.73, 0.77, 0.16, kind="e"), Row(-0.83, 0.765, 0.805, 0.16), Row(-0.85, 0.75, 0.79, 0.16, kind="e"), Row(-0.85, 0.68, 0.72, 0.16, kind="e")], top=False, bottom=False), "trim", flat=0.94)
    L = Limb([(0.4, 0.55, 0.56), (0.2, 0.56, 0.57)])
    p.add(band(0.26, 0.18, 0.5, 0.5, 0.085, b=0.014), "trim", flat=0.94)


@p_("sleeve_under", "arm")
def _(p):
    """a tight sleeve showing past a wide one"""
    p.add(sleeve(-0.90, 0.03, rows=[(0.0, 0.0)], hem=0.03), "main", flat=0.85)
    p.add(band(-0.84, -0.92, 0.5, 0.5, 0.05, b=0.012), "trim")


@p_("cuff", "arm")
def _(p):
    p.add(cuff(-0.36, -0.74, 0.09, 0.03, b=0.026), "main", flat=0.92)
    p.add(band(-0.38, -0.44, 0.5, 0.5, 0.12, b=0.012), "trim")
    L = limb_rows("arm", 0.115)
    for y in (-0.52, -0.64):
        p.add(on(L, gem((0, 0, 0), 0.036, 0.036, 0.026, 6), "r", 0.28, y), "metal")


@p_("cuff_fur", "arm")
def _(p):
    rng = np.random.RandomState(5)
    for i in range(14):
        a = 2 * math.pi * i / 14
        o = V(math.sin(a), 0, -math.cos(a))
        m = max(abs(o[0]), abs(o[2]))
        c = o / m * 0.60 + V(0, -0.48, 0)
        p.add(lock(curve([c + V(0, 0.12, 0) - o * 0.06, c + o * 0.10, c + o * 0.10 + V(0, -0.16, 0), c + o * 0.03 + V(rng.uniform(-0.05, 0.05), -0.30, 0)], 2), 0.32, 0.10, out=lambda q, o=o: o, root=0.7, peak=0.4), "main", flat=0.88)


@p_("sleeve_mail", "arm")
def _(p):
    p.add(sleeve(-0.60, 0.045, rows=[(0.0, 0.0)]), "metal", flat=0.62)
    L = limb_rows("arm", 0.05)
    for k in range(7):
        y = 0.80 - k * 0.21
        for a in "frbl":
            p.add(line([(-0.44 + 0.11 * i, y - (0.05 if i % 2 else 0)) for i in range(9)], L.at(a), w=0.018, t=0.022, step=None), "metal", flat=0.98)
    p.add(band(-0.56, -0.66, 0.5, 0.5, 0.08), "leather")


@p_("sleeve_stripe", "arm")
def _(p):
    L = limb_rows("arm", 0.06)
    for u in (-0.09, 0.09):
        p.add(line([(u, 1.0), (u, -0.58)], L.at("r"), w=0.035, t=0.014), "trim")


@p_("armband", "arm")
def _(p):
    p.add(band(0.56, 0.24, 0.5, 0.5, 0.085, b=0.016), "main", flat=0.93)
    L = limb_rows("arm", 0.09)
    p.add(sheet(at(star4(0.12, 0.13, 0.3), 0, 0.40), L.at("r"), t=0.016, b=0.005), "trim")


# ── skirts, tails, robes (half on each leg) ───────────────────────────────────
def tails(name, hem, flare, front0, front1, tear=0, **kw):
    SK = Skirt([(1.5, 1.09, 0.63), (1.05, 1.09, 0.64), (0.4, 1.09 + flare * 0.35, 0.64 + flare * 0.35), (-0.95, 1.09 + flare, 0.64 + flare)], r=0.22)

    @piece("w_" + name, "leg", "w_" + name, sway="tail")
    def _(p):
        S = SK.S
        ym = lerp(1.05, hem, 0.5)
        he = [(0.30, hem + 0.06), (0.5, hem), (0.72, hem + 0.02), (0.86, hem - 0.03)]
        if tear:
            he = torn([(0.26, hem + 0.10), (0.5, hem), (0.75, hem - 0.04), (0.92, hem + 0.02)], tear, 0.10, 3)[1:-1]
        poly = SK.poly([(front0, 1.06), (lerp(front0, front1, 0.5), ym), (front1, hem + 0.10)], he, [(0.02, 1.06), (0.03, ym), (0.10, hem)])
        cu = SK.cut(ym)
        cv = [lerp(1.0, hem, t) for t in (0.33, 0.66)]
        p.add(sheet(poly, S, t=0.045, b=0.013, cu=cu, cv=cv, back=True), "main", flat=0.88)
        p.add(border(poly, S, w=0.045, t=0.02, b=0.007, off=0.042, cu=cu, cv=cv), "trim", flat=0.95)
        for t in (0.36, 0.66):
            p.add(line([SK.k(t, 1.0), SK.k(t + 0.01, ym), SK.k(t, hem + 0.12)], S, w=0.022, t=0.014, off=0.04, taper=[0.2, 1, 0.3]), "main", flat=1.0)


tails("tails_knee", -0.05, 0.34, 0.42, 0.62)
tails("tails_ankle", -0.62, 0.50, 0.42, 0.72)
tails("tails_tatter", -0.45, 0.42, 0.42, 0.66, tear=7)


def robe(name, hem, flare, split=False, floor=False):
    SK = Skirt([(1.5, 1.07, 0.60), (1.05, 1.07, 0.60), (0.4, 1.07 + flare * 0.3, 0.60 + flare * 0.3), (-1.0, 1.07 + flare, 0.60 + flare)], r=0.26)

    @piece("w_" + name, "leg", "w_" + name)
    def _(p):
        S = SK.S
        ym = lerp(1.05, hem, 0.5)
        fr = [(0.0, 1.06), (0.0, ym), (0.0, hem)] if not split else [(0.10, 1.06), (0.22, ym), (0.42, hem)]
        bk = [(0.0, 1.06), (0.0, ym), (0.0, hem)]
        poly = SK.poly(fr[:-1] + ([fr[-1]] if split else []), [(0.0 if not split else 0.22, hem), (0.25, hem), (0.5, hem), (0.75, hem), (1.0, hem)], bk[:-1])
        cu = SK.cut(ym)
        cv = [lerp(1.0, hem, t) for t in (0.33, 0.66)]
        p.add(sheet(poly, S, t=0.045, b=0.013, cu=cu, cv=cv, back=True), "main", flat=0.88)
        t0 = 0.24 if split else 0.005
        for y, w, off in ((hem + 0.06, 0.055, 0.042), (hem + 0.20, 0.018, 0.042)):
            p.add(line([SK.k(t, y) for t in np.linspace(t0, 0.995, 9)], S, w=w, t=0.022, off=off, cu=cu, b=0.008), "trim", flat=0.94)
        if split:
            p.add(line([SK.f(0.13, 1.04), SK.f(0.25, ym), SK.f(0.45, hem + 0.02)], S, w=0.03, t=0.022, off=0.042), "trim", flat=0.94)
        for t in (0.16, 0.36, 0.64, 0.84):
            if split and t < 0.3:
                continue
            p.add(line([SK.k(t, 0.98), SK.k(t, ym), SK.k(t, hem + 0.26)], S, w=0.03, t=0.018, off=0.04, taper=[0.15, 0.7, 1]), "main", flat=0.98)


robe("robe_knee", 0.05, 0.22)
robe("robe_long", -0.78, 0.34)
robe("robe_floor", -0.94, 0.46)
robe("robe_split", -0.55, 0.36, split=True)


@p_("robe_rune", "leg")
def _(p):
    """glowing marks for a robe's or a coat's hem"""
    SK = Skirt([(1.5, 1.07, 0.60), (1.05, 1.07, 0.60), (0.4, 1.18, 0.71), (-1.0, 1.42, 0.95)], r=0.26)
    for t in (0.18, 0.34, 0.5, 0.66, 0.82):
        x, y = SK.k(t, -0.42)
        p.add(sheet(at(star4(0.07, 0.13, 0.25), x, y), SK.S, t=0.016, b=0.005, off=0.06), "glow")
    p.add(line([SK.k(t, -0.60 + (0.05 if i % 2 else 0)) for i, t in enumerate(np.linspace(0.06, 0.94, 13))], SK.S, w=0.014, t=0.016, off=0.06), "glow")


@p_("tabard", "leg", sway="tail")
def _(p):
    S2 = Skirt([(1.5, 1.08, 0.66), (1.05, 1.10, 0.69), (-0.3, 1.22, 0.80)])
    for a in "fb":
        S = S2.L.at(a)
        k = 1 if a == "f" else -1
        poly = [(0.0, 1.06), (k * 0.42, 1.06), (k * 0.46, 0.02), (0.0, -0.20)]
        t = ccw(poly)
        skip = [i for i in range(4) if abs(t[i][0]) < 1e-6 and abs(t[(i + 1) % 4][0]) < 1e-6]
        p.add(sheet(poly, S, t=0.045, b=0.012, cv=3, back=True), "main", flat=0.9)
        p.add(border(poly, S, w=0.055, t=0.022, b=0.008, off=0.04, cv=3, open_=skip), "trim", flat=0.95)


@p_("tabard_top", "torso")
def _(p):
    L = limb_rows("torso", 0.10)
    for a in "fb":
        S = L.at(a)
        poly = [(-0.46, 0.98), (0.46, 0.98), (0.44, -1.0), (-0.44, -1.0)]
        p.add(sheet(poly, S, t=0.04, b=0.012), "main", flat=0.9)
        for s in (-1, 1):
            p.add(line([(s * 0.43, 0.97), (s * 0.41, -0.98)], S, w=0.03, t=0.02, off=0.036), "trim", flat=0.95)
        p.add(sheet(at(star4(0.22, 0.34, 0.2), 0, 0.36), S, t=0.02, b=0.007, off=0.036), "trim", flat=0.95)


# ── trousers ──────────────────────────────────────────────────────────────────
def leg_folds(p, L, k=0.98):
    F, B, R = L.at("f"), L.at("b"), L.at("r")
    p.add(line([(-0.38, 0.70), (0.0, 0.48), (0.30, 0.52)], F, w=0.02, t=0.012, taper=[0.2, 1, 0.2]), "main", flat=k)
    p.add(line([(-0.34, 0.02), (0.05, -0.08), (0.38, 0.02)], F, w=0.022, t=0.012, taper=[0.2, 1, 0.2]), "main", flat=k)
    p.add(line([(-0.36, -0.10), (0.0, 0.0), (0.36, -0.12)], B, w=0.022, t=0.012, taper=[0.2, 1, 0.2]), "main", flat=k)


@p_("trousers", "leg")
def _(p):
    p.add(trousers(-0.78, 0.03, rows=[(0.4, 0.0), (0.02, 0.015), (-0.05, 0.0), (-0.45, 0.012), (-0.62, 0.028)]), "main", flat=0.86)
    leg_folds(p, LL)
    p.add(line([(0.0, 0.98), (0.0, -0.76)], LL.at("r"), w=0.012, t=0.010), "trim")


@p_("jeans", "leg")
def _(p):
    p.add(trousers(-0.78, 0.03, rows=[(0.4, 0.0), (0.02, 0.018), (-0.05, 0.0), (-0.5, 0.02)]), "main", flat=0.86)
    leg_folds(p, LL)
    F, B, R = LL.at("f"), LL.at("b"), LL.at("r")
    p.add(line([(0.0, 0.98), (0.0, -0.70)], R, w=0.016, t=0.012), "trim")
    p.add(line([(0.42, 0.94), (0.22, 0.78), (-0.08, 0.92)][::-1], F, w=0.014, t=0.012), "trim")
    p.add(sheet([(-0.30, 0.82), (0.24, 0.82), (0.24, 0.46), (-0.03, 0.36), (-0.30, 0.46)], B, t=0.025, b=0.01), "main", flat=0.96)
    p.add(band(-0.66, -0.80, 0.5, 0.5, 0.075, b=0.022), "main", flat=1.05)


@p_("rips", "leg")
def _(p):
    F = LL.at("f")
    for y, w in ((0.30, 0.22), (0.02, 0.28), (-0.22, 0.18)):
        p.add(sheet([(-w, y), (-w * 0.4, y - 0.05), (w, y - 0.02), (w * 0.5, y + 0.06), (-w * 0.3, y + 0.05)], F, t=0.012, b=0.004), "second", flat=0.95)


@p_("cargo", "leg")
def _(p):
    p.add(trousers(-0.74, 0.045, rows=[(0.4, 0.0), (0.05, 0.02), (-0.04, 0.0), (-0.5, 0.03)]), "main", flat=0.86)
    L = limb_rows("leg", 0.05)
    leg_folds(p, L)
    p.add(on(L, box(0, 0, -0.05, 0.56, 0.44, 0.10, 0.025), "r", 0.0, 0.30), "main", flat=0.9)
    p.add(on(L, box(0, 0, -0.06, 0.60, 0.15, 0.10, 0.022), "r", 0.0, 0.50), "main", flat=1.0)
    p.add(on(L, gem((0, 0, 0), 0.03, 0.03, 0.02, 6), "r", 0.0, 0.48, 0.11), "metal")
    p.add(band(-0.62, -0.76, 0.5, 0.5, 0.075, b=0.02), "main", flat=0.98)


@p_("joggers", "leg")
def _(p):
    p.add(trousers(-0.62, 0.05, rows=[(0.4, 0.0), (0.0, 0.02), (-0.35, 0.035), (-0.56, -0.01)]), "main", flat=0.87)
    leg_folds(p, limb_rows("leg", 0.05))
    p.add(band(-0.58, -0.76, 0.5, 0.5, 0.04, b=0.02), "trim", flat=0.92)


@p_("leg_stripe", "leg")
def _(p):
    L = limb_rows("leg", 0.065)
    for u in (-0.09, 0.09):
        p.add(line([(u, 0.98), (u, -0.56)], L.at("r"), w=0.035, t=0.014), "trim")


@p_("shorts", "leg")
def _(p):
    p.add(loft([Row(0.99, 0.51, 0.51, 0.1), Row(0.95, 0.545, 0.545, 0.11, kind="e"), Row(0.4, 0.57, 0.57, 0.11), Row(0.06, 0.60, 0.60, 0.11), Row(0.03, 0.58, 0.58, 0.11, kind="e")], bottom=False, hem=(0.05, 0.3)), "main", flat=0.88)
    p.add(line([(0.0, 0.95), (0.0, 0.05)], limb_rows("leg", 0.075).at("r"), w=0.03, t=0.012), "trim")


@p_("wide", "leg")
def _(p):
    R = [Row(0.99, 0.50, 0.51, 0.1), Row(0.95, 0.535, 0.55, 0.11, kind="e"), Row(0.2, 0.56, 0.62, 0.12), Row(-0.80, 0.58, 0.72, 0.12), Row(-0.83, 0.55, 0.69, 0.12, kind="e")]
    p.add(loft(R, bottom=False, hem=(0.05, 0.3)), "main", flat=0.86)
    L = Limb([(1.0, 0.535, 0.55), (0.2, 0.56, 0.62), (-0.83, 0.58, 0.72)])
    for a in "fb":
        for x in (-0.28, 0.0, 0.28):
            p.add(line([(x, 0.90), (x, -0.80)], L.at(a), w=0.035, t=0.028, taper=[0.3, 1]), "main", flat=0.96)
    p.add(line([(-0.02, 0.9), (0.0, -0.8)], L.at("r"), w=0.02, t=0.014), "trim")


@p_("pleats", "leg")
def _(p):
    """half a pleated skirt"""
    SK = Skirt([(1.5, 1.06, 0.58), (1.05, 1.06, 0.58), (0.30, 1.30, 0.82)], r=0.2)
    n = 9
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        poly = ccw([SK.k(t0 + 0.004, 1.06), SK.k(t1 - 0.004, 1.06), SK.k(t1 + 0.012, 0.32), SK.k(t0 + 0.004, 0.32)])
        S = lambda u, v, off=0.0, t0=t0, t1=t1: SK.S(u, v, off + 0.05 * max(0, min(1, ((u + SK.half(v)) / (2 * SK.half(v)) - t0) / (t1 - t0))))
        p.add(sheet(poly, S, t=0.03, b=0.01, back=True), "main", flat=0.88)
        p.add(line([SK.k(t0 + 0.012, 0.42), SK.k(t1 - 0.004, 0.42)], S, w=0.018, t=0.012, off=0.028, step=None), "trim")


@p_("wraps_leg", "leg")
def _(p):
    p.add(trousers(-0.70, 0.02, rows=[(0.0, 0.0)]), "main", flat=0.84)
    for k in range(6):
        y = 0.02 - k * 0.13
        p.add(band(y + 0.045, y - 0.075, 0.5, 0.5, 0.055 + 0.006 * (k % 2), b=0.018, tilt=0.10 if k % 2 else -0.08), "trim", flat=0.9)


@p_("thigh_strap", "leg")
def _(p):
    p.add(band(0.42, 0.28, 0.5, 0.5, 0.075), "leather", flat=0.92)
    L = limb_rows("leg", 0.08)
    b, f, c = pouch(0.32, 0.36, 0.15)
    for m, sl, k in ((b, "leather", 0.76), (f, "leather", 1.0), (c, "metal", 1.0)):
        p.add(on(L, m, "r", 0.0, 0.30), sl, flat=k)


@p_("kneepads", "leg")
def _(p):
    L = limb_rows("leg", 0.055)
    k = [(-0.34, 0.22), (0.34, 0.22), (0.38, 0.0), (0.26, -0.24), (-0.26, -0.24), (-0.38, 0.0)]
    p.add(sheet(k, L.at("f"), t=0.09, b=0.04), "leather", flat=0.9)
    p.add(sheet([(x * 0.55, y * 0.55) for x, y in k], L.at("f"), t=0.03, b=0.015, off=0.088), "metal", flat=0.95)
    for y in (0.13, -0.13):
        p.add(band(y + 0.04, y - 0.04, 0.5, 0.5, 0.06), "leather", flat=0.8)


@p_("laces", "leg")
def _(p):
    L = limb_rows("leg", 0.045)
    S = L.at("r")
    for k in range(7):
        y = 0.80 - k * 0.20
        p.add(line([(-0.10, y), (0.10, y - 0.12)], S, w=0.018, t=0.02), "leather")
        p.add(line([(0.10, y), (-0.10, y - 0.12)], S, w=0.018, t=0.026), "leather")


# ── shoes ─────────────────────────────────────────────────────────────────────
@p_("sneaker", "leg")
def _(p):
    up, so = boot_foot(-0.66, 0.05, 0.10, sole=0.13)
    p.add(up, "main", flat=0.9)
    p.add(so, "second", flat=0.95)
    L = Limb([(-0.66, 0.555, 0.555), (-0.87, 0.565, 0.60, 0.12, -0.05)])
    p.add(line([(-0.34, -0.72), (0.02, -0.82), (0.36, -0.74)], L.at("r"), w=0.032, t=0.016), "trim")
    T = lambda u, v, off=0.0: V(-u, -0.70 - 0.10 * v + off * 0.6, -0.50 - 0.13 * v - off)
    for k in range(3):
        p.add(line([(-0.16, k * 0.4), (0.16, k * 0.4)], T, w=0.10, t=0.03), "second")
    p.add(band(-0.60, -0.70, 0.5, 0.5, 0.045, b=0.02), "trim", flat=0.92)


@p_("hightop", "leg")
def _(p):
    p.add(shaft(-0.34, -0.66, 0.045, 0.02), "main", flat=0.9)
    p.add(band(-0.34, -0.44, 0.5, 0.5, 0.085, b=0.02), "trim", flat=0.92)
    F = limb_rows("leg", 0.06).at("f")
    for k in range(3):
        p.add(line([(-0.15, -0.50 - k * 0.075), (0.15, -0.50 - k * 0.075)], F, w=0.018, t=0.025), "second")


@p_("dress", "leg")
def _(p):
    up, so = boot_foot(-0.74, 0.03, 0.14, r=0.18, sole=0.09)
    p.add(up, "main", flat=0.92)
    p.add(so, "dark")
    p.add(line([(-0.40, -0.80), (0.40, -0.80)], limb_rows("leg", 0.14).at("f"), w=0.012, t=0.012), "main", flat=0.7)


@p_("sandal", "leg")
def _(p):
    p.add(loft([Row(-0.86, 0.52, 0.60, 0.16, 0, -0.05), Row(-0.89, 0.55, 0.63, 0.17, 0, -0.05, kind="e"), Row(-0.97, 0.55, 0.63, 0.17, 0, -0.05), Row(-1.0, 0.53, 0.61, 0.17, 0, -0.05, kind="e")]), "main", flat=0.9)
    p.add(band(-0.66, -0.76, 0.5, 0.5, 0.03, b=0.012), "leather")
    for s in (-1, 1):
        p.add(tube([(s * 0.46, -0.84, -0.12), (s * 0.30, -0.70, -0.44), (0.0, -0.80, -0.58)], 0.045, 5), "leather")


@p_("boot", "leg")
def _(p):
    p.add(shaft(-0.18, -0.64, 0.06, 0.03), "main", flat=0.82)
    p.add(band(-0.16, -0.27, 0.5, 0.5, 0.10, b=0.03), "main", flat=0.96)
    p.add(band(-0.46, -0.56, 0.5, 0.5, 0.085, b=0.02), "leather", flat=0.92)
    L = limb_rows("leg", 0.09)
    p.add(on(L, buckle(0.15, 0.14, 0.04, 0.03), "r", -0.1, -0.51), "metal")
    F = limb_rows("leg", 0.075).at("f")
    for k in range(3):
        p.add(line([(-0.14, -0.33 - k * 0.09), (0.14, -0.33 - k * 0.09)], F, w=0.02, t=0.03), "trim")
    up, so = boot_foot(-0.60, 0.055, 0.12, sole=0.15)
    p.add(up, "main", flat=0.82)
    p.add(so, "dark")
    p.add(loft([Row(-0.70, 0.40, 0.20, 0.1, 0, -0.54), Row(-0.74, 0.50, 0.24, 0.12, 0, -0.50, kind="e"), Row(-0.86, 0.585, 0.30, 0.13, 0, -0.46)], bottom=False), "main", flat=0.97)


@p_("boot_knee", "leg")
def _(p):
    p.add(shaft(0.02, -0.66, 0.055, 0.045, rows=[(-0.45, 0.0)]), "main", flat=0.84)
    F = limb_rows("leg", 0.10).at("f")
    S = limb_rows("leg", 0.095)
    for a in "frbl":
        p.add(sheet([(-0.50, 0.08), (0.50, 0.08), (0.50, -0.10), (0.0, -0.18 if a == "f" else -0.10), (-0.50, -0.10)], S.at(a), t=0.03, b=0.012), "main", flat=0.98)
        p.add(line([(-0.53, 0.05), (0.53, 0.05)], S.at(a), w=0.022, t=0.018, off=0.026, step=None), "trim")
    p.add(band(-0.50, -0.60, 0.5, 0.5, 0.08), "leather", flat=0.92)
    p.add(on(S, buckle(0.15, 0.14, 0.04, 0.03), "r", 0.1, -0.55), "metal")
    up, so = boot_foot(-0.62, 0.05, 0.12, sole=0.14)
    p.add(up, "main", flat=0.84)
    p.add(so, "dark")


@p_("tabi", "leg")
def _(p):
    p.add(shaft(-0.20, -0.66, 0.035, 0.015), "main", flat=0.84)
    for k in range(4):
        y = -0.24 - k * 0.12
        p.add(band(y + 0.03, y - 0.05, 0.5, 0.5, 0.058, b=0.014, tilt=0.08 if k % 2 else -0.08), "trim", flat=0.92)
    up, so = boot_foot(-0.62, 0.03, 0.10, sole=0.08)
    p.add(up, "main", flat=0.84)
    p.add(so, "dark")
    p.add(box(-0.12, -0.84, -0.60, 0.025, 0.16, 0.12, 0.008), "dark")


@p_("curled", "leg")
def _(p):
    up, so = boot_foot(-0.62, 0.04, 0.12, r=0.2, sole=0.08)
    p.add(up, "main", flat=0.9)
    p.add(so, "trim", flat=0.85)
    p.add(lock(curve([(0, -0.88, -0.50), (0, -0.86, -0.78), (0, -0.74, -0.92), (0, -0.62, -0.84)], 3), 0.52, 0.12, out=(0, 1, -0.3), root=1.0, peak=0.05, point=0.8), "main", flat=0.92)
    p.add(band(-0.58, -0.68, 0.5, 0.5, 0.055, b=0.02), "trim", flat=0.94)


@p_("boot_fur", "leg")
def _(p):
    rng = np.random.RandomState(9)
    for i in range(14):
        a = 2 * math.pi * i / 14
        o = V(math.sin(a), 0, -math.cos(a))
        m = max(abs(o[0]), abs(o[2]))
        c = o / m * 0.58 + V(0, 0.02, 0)
        p.add(lock(curve([c + V(0, 0.14, 0) - o * 0.06, c + o * 0.09, c + o * 0.09 + V(0, -0.16, 0), c + V(rng.uniform(-0.05, 0.05), -0.30, 0)], 2), 0.32, 0.10, out=lambda q, o=o: o, root=0.7, peak=0.4), "main", flat=0.88)


# ── gloves ────────────────────────────────────────────────────────────────────
@p_("glove", "arm")
def _(p):
    p.add(boxy(-0.62, -1.03, 0.52, 0.52, 0.11, 0.06), "main", flat=0.88)
    p.add(band(-0.58, -0.70, 0.5, 0.5, 0.055, b=0.022), "main", flat=1.0)
    for x in (-0.26, 0.0, 0.26):
        p.add(line([(x, -0.80), (x, -0.98)], limb_rows("arm", 0.02).at("f"), w=0.018, t=0.012), "trim", flat=0.8)


@p_("glove_half", "arm")
def _(p):
    p.add(sleeve(-0.84, 0.02, rows=[], top=-0.50), "main", flat=0.88)
    p.add(band(-0.52, -0.62, 0.5, 0.5, 0.045, b=0.018), "trim", flat=0.95)
    p.add(on(limb_rows("arm", 0.02), box(0, 0, -0.03, 0.60, 0.12, 0.06, 0.02), "r", 0, -0.74), "metal", flat=0.9)


@p_("glove_long", "arm")
def _(p):
    p.add(boxy(0.05, -1.03, 0.515, 0.515, 0.11, 0.05, rows=[(0.3, 0.0, 0.0)]), "main", flat=0.86)
    p.add(band(0.06, -0.06, 0.5, 0.5, 0.05, b=0.02), "trim", flat=0.95)


@p_("wraps_arm", "arm")
def _(p):
    for k in range(7):
        y = -0.06 - k * 0.13
        p.add(band(y + 0.05, y - 0.08, 0.5, 0.5, 0.03 + 0.008 * (k % 2), b=0.016, tilt=0.12 if k % 2 else -0.10), "main", flat=0.92)
    p.add(boxy(-0.90, -1.02, 0.505, 0.505, 0.11, 0.05), "main", flat=0.86)


# ── capes ─────────────────────────────────────────────────────────────────────
def cape(name, y1, w0, w1, fold=0.06, shape=None, tear=0, x=0.0, sway="cape"):
    @piece("w_" + name, "torso", "w_" + name, sway=sway)
    def _(p):
        n = 5

        def S(u, v, off=0.0):
            k = max(0.0, v / y1)
            w = lerp(w0, w1, k ** 0.8)
            z = 0.70 + 0.16 * k + fold * math.cos(u * math.pi * n) * (0.35 + 0.65 * k) - 0.10 * abs(u) ** 2 * (1 - k * 0.5)
            return V(x + u * w, 1.02 - v, z + off)

        low = [(-1, y1), (1, y1)]
        low = shape or [(1.0, y1 - 0.02), (0.0, y1 + 0.05), (-1.0, y1 - 0.02)]
        if tear:
            low = torn(low, tear, 0.22, 4)
        poly = [(-1.0, 0.0), (1.0, 0.0)] + low
        cu = [(i + 1) / 10 * 2 - 1 for i in range(9)]
        cv = [y1 * t for t in (0.25, 0.5, 0.75)]
        p.add(sheet(poly, S, t=0.05, b=0.014, cu=cu, cv=cv, back=True), "main", flat=0.88)
        p.add(border(poly, S, w=0.05, t=0.02, b=0.007, off=0.046, cu=cu, cv=cv, open_=None), "trim", flat=0.95)


cape("cape", 2.35, 0.92, 1.22)
cape("cape_long", 3.55, 0.95, 1.40)
cape("cape_half", 2.6, 0.46, 0.66, x=0.52, shape=[(1.0, 2.3), (0.2, 2.65), (-1.0, 1.9)])
cape("cape_torn", 2.75, 0.92, 1.24, tear=17)


@p_("cape_collar", "torso")
def _(p):
    """a cape's fold round the shoulders and its two clasps"""
    P = []
    for t in np.linspace(-1, 1, 13):
        a = t * 2.35
        P.append((1.02 * math.sin(a), 1.04 - 0.05 * abs(t) ** 3, 0.62 * math.cos(a) + 0.02))
    p.add(tube(P, 0.115, 7, radii=[0.7, 1, 1.05, 1, 0.7]), "main", flat=0.92)
    p.add(tube([(q[0], q[1] - 0.10, q[2] * 1.05) for q in P], 0.08, 6), "main", flat=0.82)
    for s in (-1, 1):
        p.add(gem((s * 0.70, 0.98, -0.60), 0.13, 0.15, 0.08, n=6), "metal")
    P = [(-0.66, 0.95, -0.66), (-0.3, 0.86, -0.70), (0.0, 0.83, -0.71), (0.3, 0.86, -0.70), (0.66, 0.95, -0.66)]
    p.add(tube(curve(P, 3), 0.028, 5), "metal")
