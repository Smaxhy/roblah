"""
EVERYDAY AND WORK CLOTHES, each cut its own way (Hunter/GarbSets' CIV recipes pick them): a pocket
tee, a baseball shirt, a cable knit with a rolled neck, a biker's jacket, a bomber, a cardigan, a
suit, a braided blazer, a sweater vest, a track top, a colour-block shell, a hanbok's short jacket
with its ribbon, a martial jacket with its knotted belt, and what's worn with them.
Colour slots: main, trim (piping, bands), second (what's under), metal, leather, dark.
"""
from parts import *
from p_wear import p_, TL, AL, JL

SL = limb_rows("arm", 0.075)


def seams(p, L, rows, w=0.012, slot="main", flat=1.0, off=0.0):
    for a, pts in rows:
        p.add(line(pts, L.at(a), w=w, t=0.012, off=off), slot, flat=flat)


def ribs(p, y1, y0, off, xs=12, slot="main", flat=0.74, hw=0.86):
    """the fine upright lines of a knitted band"""
    L = limb_rows("torso", off)
    for a in "fb":
        for x in np.linspace(-hw, hw, xs):
            p.add(line([(x, y1), (x, y0)], L.at(a), w=0.012, t=0.010, step=None), slot, flat=flat)


def arm_ribs(p, y1, y0, off, n=5, slot="main", flat=0.74):
    L = limb_rows("arm", off)
    for a in "frbl":
        for x in np.linspace(-0.36, 0.36, n):
            p.add(line([(x, y1), (x, y0)], L.at(a), w=0.012, t=0.010, step=None), slot, flat=flat)


# ── shirts ────────────────────────────────────────────────────────────────────
@p_("pocket", "torso")
def _(p):
    """a tee's chest pocket and its woven tag"""
    F = limb_rows("torso", 0.042).at("f")
    pk = [(0.24, 0.52), (0.74, 0.52), (0.74, 0.16), (0.49, 0.04), (0.24, 0.16)]
    p.add(sheet(pk, F, t=0.032, b=0.012), "main", flat=0.94)
    p.add(line([(0.24, 0.49), (0.74, 0.49)], F, w=0.045, t=0.018, off=0.026), "trim", flat=0.94)
    p.add(on(limb_rows("torso", 0.06), box(0, 0, -0.012, 0.10, 0.13, 0.03, 0.008), "r", -0.30, -0.80), "trim", flat=0.95)


@p_("raglan", "torso")
def _(p):
    """a baseball shirt's shoulders: another colour from the neck to under the arms, three buttons"""
    L = limb_rows("torso", 0.045)
    for a in "fb":
        S = L.at(a)
        for s in (-1, 1):
            p.add(sheet([(s * 0.36, 1.0), (s * 0.955, 1.0), (s * 0.955, 0.16)], S, t=0.026, b=0.010, off=-0.004), "trim", flat=0.92)
            p.add(line([(s * 0.36, 0.99), (s * 0.94, 0.17)], S, w=0.018, t=0.016, off=0.016), "trim", flat=1.0)
    for s in (-1, 1):
        p.add(box(s * 0.70, 1.02, 0, 0.62, 0.04, 1.06, 0.016), "trim", flat=0.94)
    F = L.at("f")
    p.add(sheet([(-0.085, 0.92), (0.085, 0.92), (0.085, 0.36), (0.0, 0.30), (-0.085, 0.36)], F, t=0.030, b=0.010), "main", flat=0.98)
    for y in (0.78, 0.62, 0.46):
        p.add(on(L, gem((0, 0, 0), 0.032, 0.032, 0.022, 6), "f", 0, y, 0.026), "metal")


@p_("knit", "torso")
def _(p):
    """a cable-knit jumper: two thick plaits down the front and back, a ribbed hem"""
    p.add(shirt(0.075, rows=[(0.2, 0.012), (-0.3, 0.0), (-0.74, 0.03), (-0.79, -0.025, -0.025, "e")]), "main", flat=0.88)
    L = limb_rows("torso", 0.094)
    for a in "fb":
        S = L.at(a)
        for cx in (-0.42, 0.42):
            for k in range(7):
                y = 0.78 - k * 0.22
                for s in (-1, 1):
                    p.add(line([(cx + s * 0.13, y), (cx + s * 0.02, y - 0.10), (cx - s * 0.07, y - 0.21)], S, w=0.052, t=0.046 if s > 0 else 0.032, b=0.020, step=None, taper=[0.7, 1, 0.55]), "main", flat=0.98 if s > 0 else 0.90)
            for d in (-0.24, 0.24):
                p.add(line([(cx + d, 0.90), (cx + d, -0.74)], S, w=0.016, t=0.016), "main", flat=0.78)
        for x in (-0.05, 0.05):
            p.add(line([(x, 0.86), (x, -0.74)], S, w=0.018, t=0.016), "main", flat=0.8)
    p.add(band(-0.79, -1.0, 1.0, 0.5, 0.062, b=0.02), "trim", flat=0.94)
    ribs(p, -0.81, -0.985, 0.063, 12, "trim")


@p_("collar_roll", "torso", fit="neck")
def _(p):
    """a jumper's fat rolled neck, folded over on itself"""
    m, rim = stand_collar(0.24, 0.52, 0.60, gap=0.5, t=0.09, nu=20, nv=2)
    p.add(m, "main", flat=0.9)
    m, rim2 = stand_collar(0.15, 0.62, 0.68, y=1.02, gap=0.5, t=0.07, nu=20, nv=1)
    p.add(m, "main", flat=0.98)
    p.add(crest_line(rim, 0.055, 6), "main", flat=1.0)
    n = len(rim2)
    for k in range(0, n - 1, 1):
        a, b = V(*rim2[k]), V(*rim2[k])
        p.add(tube([a * V(1.035, 1, 1.035) + V(0, -0.005, 0), a * V(0.985, 1, 0.985) + V(0, -0.13, 0)], 0.013, 4), "main", flat=0.72)


@p_("sleeve_knit", "arm")
def _(p):
    p.add(sleeve(-0.60, 0.075, rows=[(0.35, 0.0), (0.05, 0.02), (-0.3, 0.012), (-0.48, 0.04)]), "main", flat=0.88)
    S = limb_rows("arm", 0.096).at("r")
    for k in range(5):
        y = 0.70 - k * 0.23
        for s in (-1, 1):
            p.add(line([(s * 0.13, y), (s * 0.02, y - 0.10), (-s * 0.07, y - 0.21)], S, w=0.052, t=0.046 if s > 0 else 0.032, b=0.020, step=None, taper=[0.7, 1, 0.55]), "main", flat=0.98 if s > 0 else 0.90)
    p.add(band(-0.52, -0.76, 0.5, 0.5, 0.062, b=0.022), "trim", flat=0.94)
    arm_ribs(p, -0.55, -0.74, 0.063, 5, "trim")


@p_("sweater_vest", "torso")
def _(p):
    """a school's knitted slipover: a deep V with stripes, ribbed arms and hem"""
    L = limb_rows("torso", 0.075)
    p.add(shirt(0.07, y1=0.30, rows=[(0.1, 0.0), (-0.4, 0.0), (-0.78, 0.018), (-0.82, -0.02, -0.02, "e")]), "main", flat=0.87)
    for a in "fb":
        F = L.at(a)
        for s in (-1, 1):
            v = 0.02 if a == "f" else 0.70
            p.add(sheet([(0, v), (s * 0.40, 1.0), (s * 0.84, 1.0), (s * 0.80, 0.62), (s * 0.95, 0.28), (s * 0.95, v - 0.02), (0, v - 0.02)] if a == "f" else [(0, 0.28), (0, 0.80), (s * 0.40, 1.0), (s * 0.84, 1.0), (s * 0.80, 0.62), (s * 0.95, 0.28)], F, t=0.034, b=0.012, off=-0.016), "main", flat=0.9)
            for i, (o, w) in enumerate(((0.05, 0.040), (0.155, 0.020))):
                if a == "f":
                    p.add(line([(s * (0.0 + o * 0.9), 0.02 - 0.06 * i), (s * (0.40 + o), 0.99)], F, w=w, t=0.022, off=0.012), "trim", flat=0.95)
    for s in (-1, 1):
        p.add(box(s * 0.61, 1.01, 0, 0.44, 0.06, 1.12, 0.02), "main", flat=0.95)
    p.add(band(-0.82, -1.0, 1.0, 0.5, 0.068, b=0.02), "trim", flat=0.94)
    ribs(p, -0.84, -0.985, 0.069, 12, "trim")


@p_("pens", "torso")
def _(p):
    """an office shirt's pocket with two pens, and the pass clipped on it"""
    F = limb_rows("torso", 0.045).at("f")
    p.add(sheet([(0.32, 0.46), (0.76, 0.46), (0.76, 0.08), (0.54, 0.0), (0.32, 0.08)], F, t=0.03, b=0.011), "main", flat=0.96)
    L = limb_rows("torso", 0.07)
    for x, sl in ((0.42, "dark"), (0.52, "trim")):
        p.add(on(L, box(0, 0, -0.012, 0.045, 0.16, 0.045, 0.012), "f", x, 0.47), sl)
        p.add(on(L, box(0, 0, -0.04, 0.016, 0.12, 0.02, 0.005), "f", x, 0.45), "metal")


# ── jackets ───────────────────────────────────────────────────────────────────
def studs(p, L, pts, r=0.026, off=0.0, a="f"):
    for u, v in pts:
        p.add(on(L, gem((0, 0, 0), r, r, r * 0.8, 6), a, u, v, off), "metal")


@p_("biker", "torso")
def _(p):
    """a biker's jacket: a slanting zip under wide studded lapels, a belted hem"""
    E = [(0.26, 1.0), (0.30, 0.2), (0.33, -0.86)]
    p.add(jacket(JL, E, t=0.065), "main", flat=0.86)
    p.add(yoke(w=1.10, d=0.61, y=0.985, t=0.055, front=0.28), "main", flat=0.9)
    F, B = JL.at("f"), JL.at("b")
    # the wide side folds over, its zip slanting
    p.add(sheet([(0.33, -0.86), (0.33, -0.10), (0.62, 0.40), (0.50, -0.86)], F, t=0.04, b=0.014, off=0.05), "main", flat=0.95)
    p.add(line([(0.34, -0.84), (0.35, -0.10), (0.64, 0.42)], F, w=0.026, t=0.030, off=0.075), "metal")
    p.add(line([(-0.335, 0.96), (-0.36, -0.84)], F, w=0.024, t=0.030, off=0.055), "metal")
    for s in (-1, 1):
        lap = [(s * 0.27, 0.99), (s * 0.70, 0.94), (s * 0.90, 0.60), (s * 0.66, 0.56), (s * 0.74, 0.34), (s * 0.35, -0.22)]
        p.add(sheet(lap, F, t=0.05, b=0.018, off=0.062), "main", flat=0.97)
        p.add(border(lap, F, w=0.022, t=0.012, b=0.004, off=0.108), "trim", flat=0.9)
        studs(p, JL, [(s * 0.74, 0.70), (s * 0.60, 0.80), (s * 0.60, 0.36)], 0.030, 0.118)
        p.add(line([(s * 0.52, -0.34), (s * 0.84, -0.22)], F, w=0.028, t=0.026, off=0.055), "metal")
        # the belt's two ends
        p.add(on(JL, box(0, 0, -0.10, 0.10, 0.14, 0.05, 0.015), "f", s * 0.44, -0.90), "metal")
    p.add(line([(-0.90, 0.52), (0.90, 0.52)], B, w=0.014, t=0.014, off=0.06), "main", flat=1.0)
    for x in (-0.55, 0.55):
        p.add(line([(x, 0.95), (x * 0.96, -0.80)], B, w=0.014, t=0.014, off=0.06), "main", flat=1.0)
    f = lambda s, y: (round_from_front(JL, s, y), y)
    right = [f(0.36, -0.80), f(0.36, -1.0)]
    S = JL.at("b")
    p.add(sheet(ccw(right + [(-u, y) for u, y in right[::-1]]), S, t=0.085, b=0.022, cu=S.corners(-0.9)), "trim", flat=0.9)


@p_("sleeve_biker", "arm")
def _(p):
    """a leather sleeve: ribbed pads at the shoulder and elbow, a zipped cuff"""
    p.add(sleeve(-0.74, 0.065, rows=[(0.4, 0.0), (0.12, 0.018), (0.04, 0.0), (-0.3, 0.014), (-0.55, -0.01)]), "main", flat=0.86)
    L = limb_rows("arm", 0.075)
    for a in "r":
        S = L.at(a)
        for k in range(4):
            p.add(line([(-0.36, 0.80 - k * 0.11), (0.36, 0.80 - k * 0.11)], S, w=0.048, t=0.034, b=0.018, step=None), "main", flat=0.98)
        for k in range(3):
            p.add(line([(-0.30, -0.02 - k * 0.11), (0.30, -0.02 - k * 0.11)], S, w=0.048, t=0.034, b=0.018, step=None), "main", flat=0.98)
    p.add(line([(0.12, -0.36), (0.16, -0.72)], L.at("f"), w=0.022, t=0.024), "metal")
    p.add(band(-0.62, -0.76, 0.5, 0.5, 0.085, b=0.016), "trim", flat=0.92)
    p.add(sheet([(-0.36, -0.10), (0.36, -0.10), (0.44, 0.0), (0.36, 0.10), (-0.36, 0.10)], plane((0.02, 1.06, 0), (1, 0, 0), (0, 0, -1)), t=0.045, b=0.016), "main", flat=0.98)
    p.add(gem((0.32, 1.12, 0), 0.05, 0.03, 0.05, 6), "metal")


@p_("bomber", "torso")
def _(p):
    """a bomber: full and gathered into a ribbed hem, a big zip, slant pockets"""
    E = [(0.20, 1.0), (0.24, 0.3), (0.26, -0.76)]
    LB = limb_rows("torso", 0.10, [(1.0, -0.03), (0.2, 0.0), (-0.5, 0.04), (-0.78, 0.03), (-1.0, -0.02)])
    p.add(jacket(LB, E, t=0.065), "main", flat=0.86)
    p.add(yoke(w=1.12, d=0.63, y=0.985, t=0.06, front=0.26), "main", flat=0.9)
    F, B = LB.at("f"), LB.at("b")
    for s in (-1, 1):
        p.add(line([(s * (x + 0.02), y) for x, y in E], F, w=0.030, t=0.034, off=0.05), "metal")
        pk = [(s * 0.46, -0.20), (s * 0.60, -0.14), (s * 0.86, -0.52), (s * 0.72, -0.60)]
        p.add(sheet(pk, F, t=0.032, b=0.012, off=0.058), "main", flat=0.98)
        p.add(line([(s * 0.53, -0.17), (s * 0.79, -0.56)], F, w=0.018, t=0.020, off=0.085), "trim")
        for x in (0.42, 0.62, 0.82):
            p.add(line([(s * x, -0.74), (s * (x - 0.02), -0.58)], F, w=0.016, t=0.014, off=0.055, taper=[1, 0.2]), "main", flat=0.78)
    for x in np.linspace(-0.8, 0.8, 7):
        p.add(line([(x, -0.74), (x, -0.54)], B, w=0.016, t=0.014, off=0.055, taper=[1, 0.2]), "main", flat=0.78)
    f = lambda s, y: (round_from_front(JL, s, y), y)
    right = [f(0.22, -0.78), f(0.22, -1.0)]
    S = JL.at("b")
    p.add(sheet(ccw(right + [(-u, y) for u, y in right[::-1]]), S, t=0.07, b=0.022, cu=S.corners(-0.9)), "trim", flat=0.92)
    LR = limb_rows("torso", 0.132)
    for a in "fb":
        for x in np.linspace(-0.88, 0.88, 14):
            if a == "b" or abs(x) > 0.26:
                p.add(line([(x, -0.81), (x, -0.97)], LR.at(a), w=0.012, t=0.010, step=None), "trim", flat=0.76)


@p_("collar_rib", "torso", fit="neck")
def _(p):
    """a ribbed band round a bomber's or a letter jacket's neck"""
    m, rim = stand_collar(0.15, 0.53, 0.60, gap=14, t=0.08, nu=18)
    p.add(m, "trim", flat=0.94)
    for q in rim[1:-1]:
        a = V(*q)
        p.add(tube([a * V(1.05, 1, 1.05), a * V(1.0, 1, 1.0) + V(0, -0.12, 0)], 0.012, 4), "trim", flat=0.74)


@p_("sleeve_bomber", "arm")
def _(p):
    """a full sleeve gathered into a ribbed cuff, a zipped pocket on the arm"""
    p.add(sleeve(-0.56, 0.075, rows=[(0.5, 0.0), (0.1, 0.03), (-0.25, 0.035), (-0.45, 0.045)]), "main", flat=0.87)
    L = limb_rows("arm", 0.09)
    S = L.at("r")
    p.add(sheet([(-0.24, 0.52), (0.24, 0.52), (0.24, 0.10), (-0.24, 0.10)], S, t=0.038, b=0.014, off=-0.004), "main", flat=0.97)
    p.add(line([(-0.17, 0.42), (0.17, 0.42)], S, w=0.020, t=0.018, off=0.03), "metal")
    for x in (-0.09, 0.09):
        p.add(line([(x, 0.32), (x, 0.14)], S, w=0.028, t=0.018, off=0.03), "trim")
    p.add(band(-0.52, -0.74, 0.5, 0.5, 0.065, b=0.022), "trim", flat=0.94)
    arm_ribs(p, -0.55, -0.72, 0.066, 5, "trim", 0.76)


@p_("cardigan", "torso")
def _(p):
    """a cardigan: a deep V with a thick knitted band, big buttons, patch pockets"""
    E = [(0.40, 1.0), (0.24, 0.30), (0.05, -0.10), (0.05, -0.80)]
    p.add(jacket(JL, E, t=0.06), "main", flat=0.87)
    p.add(yoke(w=1.10, d=0.61, y=0.985, t=0.055, front=0.38), "main", flat=0.9)
    F, B = JL.at("f"), JL.at("b")
    for s in (1, -1):
        up = 0.05 if s > 0 else 0.035
        p.add(line([(s * (x + 0.05), y) for x, y in E[:-1]] + [(s * 0.10, -0.98)], F, w=0.062, t=0.05, b=0.018, off=up), "trim", flat=0.95)
        p.add(sheet([(s * 0.36, -0.34), (s * 0.82, -0.34), (s * 0.82, -0.72), (s * 0.36, -0.72)], F, t=0.038, b=0.014, off=0.05), "main", flat=0.95)
        p.add(line([(s * 0.36, -0.37), (s * 0.82, -0.37)], F, w=0.045, t=0.018, off=0.082), "trim", flat=0.95)
    for y in (-0.16, -0.42, -0.68):
        p.add(on(JL, gem((0, 0, 0), 0.058, 0.058, 0.035, 8), "f", 0.10, y, 0.10), "metal")
    for a in "fb":
        for x in ((-0.8, -0.6, 0.6, 0.8) if a == "f" else np.linspace(-0.8, 0.8, 7)):
            p.add(line([(x, 0.80), (x, -0.28 if a == "f" else -0.76)], JL.at(a), w=0.014, t=0.012, off=0.056), "main", flat=0.78)
    f = lambda s, y: (round_from_front(JL, s, y), y)
    right = [f(0.17, -0.80), f(0.17, -1.0)]
    S = JL.at("b")
    p.add(sheet(ccw(right + [(-u, y) for u, y in right[::-1]]), S, t=0.07, b=0.02, cu=S.corners(-0.9)), "trim", flat=0.92)


def tailored(p, E, lap, buttons, pockets=True, slot="main", rows=1):
    """a jacket buttoned at the front with its lapels rolled back"""
    p.add(jacket(JL, E, t=0.062), "main", flat=0.87)
    p.add(yoke(w=1.105, d=0.615, y=0.985, t=0.055, front=0.34), "main", flat=0.9)
    F, B = JL.at("f"), JL.at("b")
    for s in (-1, 1):
        lp = [(s * x, y) for x, y in lap]
        p.add(sheet(lp, F, t=0.042, b=0.015, off=0.057), slot, flat=0.97)
        if pockets:
            p.add(sheet([(s * 0.46, -0.36), (s * 0.86, -0.32), (s * 0.86, -0.48), (s * 0.46, -0.52)], F, t=0.030, b=0.012, off=0.056), "main", flat=0.97)
        p.add(line([(s * 0.62, 0.30), (s * 0.55, -0.1), (s * 0.60, -0.34)], F, w=0.012, t=0.012, off=0.056), "main", flat=1.0)
        p.add(line([(s * 0.66, 0.70), (s * 0.50, 0.0), (s * 0.56, -0.96)], B, w=0.012, t=0.012, off=0.056), "main", flat=1.0)
    p.add(line([(0, 0.92), (0, -0.55)], B, w=0.012, t=0.012, off=0.056), "main", flat=1.0)
    p.add(line([(0.0, -0.55), (0.0, -1.0)], B, w=0.022, t=0.014, off=0.056), "main", flat=0.6)
    for u, y in buttons:
        p.add(on(JL, gem((0, 0, 0), 0.046, 0.046, 0.03, 8), "f", u, y, 0.066), "metal")


@p_("suit", "torso")
def _(p):
    """a suit: peaked lapels, one button done up, a folded handkerchief"""
    E = [(0.36, 1.0), (0.24, 0.45), (0.02, -0.12), (0.02, -0.58), (0.16, -0.94), (0.30, -1.0)]
    lap = [(0.34, 0.98), (0.60, 0.94), (0.62, 0.76), (0.86, 0.72), (0.64, 0.44), (0.05, -0.14)]
    tailored(p, E, lap, [(0.05, -0.22), (0.05, -0.48)])
    F = JL.at("f")
    p.add(line([(0.56, 0.24), (0.84, 0.28)], F, w=0.034, t=0.026, off=0.058), "main", flat=1.0)
    p.add(sheet([(0.58, 0.26), (0.82, 0.30), (0.76, 0.44), (0.70, 0.36), (0.64, 0.42)], F, t=0.026, b=0.010, off=0.056), "trim", flat=0.98)
    m, rim = stand_collar(0.15, 0.60, 0.68, gap=32, t=0.05, back=0.03, dz=0.82)
    p.add(m, "main", flat=0.96)


@p_("blazer", "torso")
def _(p):
    """a school blazer: its lapels, pockets and hem edged with braid"""
    E = [(0.36, 1.0), (0.26, 0.45), (0.03, -0.02), (0.03, -0.60), (0.12, -0.96)]
    lap = [(0.34, 0.98), (0.62, 0.92), (0.66, 0.70), (0.56, 0.66), (0.58, 0.46), (0.07, -0.02)]
    tailored(p, E, lap, [(0.07, -0.14), (0.07, -0.38), (0.07, -0.62)])
    F = JL.at("f")
    for s in (-1, 1):
        p.add(line([(s * x, y) for x, y in lap[1:]] + [(s * 0.055, -0.60), (s * 0.14, -0.95)], F, w=0.026, t=0.022, off=0.092 if s > 0 else 0.080), "trim", flat=0.98)
        p.add(line([(s * 0.46, -0.44), (s * 0.86, -0.40)], F, w=0.020, t=0.014, off=0.084), "trim", flat=0.98)
    p.add(line([(-0.99, -0.955), (-0.16, -0.955)], F, w=0.024, t=0.016, off=0.058), "trim", flat=0.98)
    p.add(line([(0.16, -0.955), (0.99, -0.955)], F, w=0.024, t=0.016, off=0.058), "trim", flat=0.98)
    p.add(line([(-0.99, -0.955), (0.99, -0.955)], JL.at("b"), w=0.024, t=0.016, off=0.058), "trim", flat=0.98)
    m, rim = stand_collar(0.15, 0.60, 0.68, gap=32, t=0.05, back=0.03, dz=0.82)
    p.add(m, "main", flat=0.96)
    p.add(crest_line(rim, 0.022, 5), "trim")


@p_("lanyard", "torso")
def _(p):
    """a pass on a ribbon round the neck: its photograph and lines"""
    L = limb_rows("torso", 0.13)
    F = L.at("f")
    for s in (-1, 1):
        p.add(line([(s * 0.40, 0.99), (s * 0.22, 0.42), (s * 0.05, -0.06)], F, w=0.026, t=0.018, step=0.3), "trim")
    p.add(on(L, box(0, -0.02, -0.02, 0.06, 0.10, 0.04, 0.012), "f", 0, -0.08), "metal")
    p.add(on(L, box(0, 0, -0.022, 0.36, 0.48, 0.045, 0.014), "f", 0, -0.38), "second", flat=0.98)
    p.add(on(L, box(0, 0, -0.05, 0.36, 0.10, 0.012, 0.004), "f", 0, -0.21), "trim")
    p.add(on(L, box(0, 0, -0.05, 0.13, 0.16, 0.012, 0.004), "f", -0.07, -0.38), "dark")
    for y in (-0.34, -0.41, -0.52):
        p.add(on(L, box(0, 0, -0.05, 0.12 if y > -0.5 else 0.27, 0.025, 0.012, 0.004), "f", 0.08 if y > -0.5 else 0.0, y), "dark")


@p_("earpiece", "head")
def _(p):
    """an agent's earpiece and its coiled wire"""
    p.add(box(0.66, -0.02, -0.02, 0.08, 0.17, 0.13, 0.03), "dark")
    pts = [(0.67, -0.10 - 0.055 * k, 0.04 + 0.035 * math.sin(k * 1.9)) for k in range(9)]
    p.add(tube(pts, 0.018, 4), "dark", flat=1.0)


@p_("track", "torso")
def _(p):
    """a track top: a chevron right round the chest, a pull zip, piped shoulders"""
    L = limb_rows("torso", 0.095)
    for a in "fb":
        S = L.at(a)
        for dy, w in ((0.0, 0.075), (-0.22, 0.030)):
            for s in (-1, 1):
                p.add(line([(0.0, 0.10 + dy), (s * 0.94, 0.46 + dy)], S, w=w, t=0.016), "trim", flat=0.95)
    for s in (-1, 1):
        S = L.at("r" if s > 0 else "l")
        for dy, w in ((0.0, 0.075), (-0.22, 0.030)):
            p.add(line([(-0.46, 0.48 + dy), (0.46, 0.48 + dy)], S, w=w, t=0.016), "trim", flat=0.95)
        p.add(line([(s * 0.50, -0.34), (s * 0.78, -0.72)], L.at("f"), w=0.022, t=0.018), "trim")
    p.add(band(-0.86, -1.0, 1.0, 0.5, 0.075, b=0.02), "trim", flat=0.94)


@p_("block", "torso")
def _(p):
    """a windbreaker's slab of another colour across the chest, its storm flap and drawn hem"""
    L = limb_rows("torso", 0.092)
    for a, s in (("f", 1), ("b", -1)):
        S = L.at(a)
        p.add(sheet([(-0.95, 1.0), (0.95, 1.0), (0.95, 0.42 if s > 0 else 0.12), (0.0, 0.18), (-0.95, 0.12 if s > 0 else 0.42)], S, t=0.018, b=0.007), "trim", flat=0.93)
        p.add(line([(-0.95, 0.03 if s > 0 else 0.33), (0.0, 0.09), (0.95, 0.33 if s > 0 else 0.03)], S, w=0.026, t=0.016), "second", flat=0.98)
    F = limb_rows("torso", 0.11).at("f")
    p.add(line([(0.07, 0.97), (0.07, -0.90)], F, w=0.075, t=0.026, b=0.010), "main", flat=0.98)
    for y in (0.80, 0.30, -0.20, -0.70):
        p.add(on(limb_rows("torso", 0.11), gem((0, 0, 0), 0.034, 0.034, 0.02, 6), "f", 0.09, y, 0.026), "metal")
    for s in (-1, 1):
        p.add(sheet([(s * 0.40, -0.28), (s * 0.84, -0.20), (s * 0.84, -0.36), (s * 0.40, -0.44)], L.at("f"), t=0.03, b=0.012), "main", flat=0.98)
        p.add(tube([L.at("f")(s * 0.62, -0.92, 0.02), L.at("f")(s * 0.66, -1.06, 0.05), L.at("f")(s * 0.60, -1.16, 0.03)], 0.020, 4), "second")


@p_("neckerchief", "torso", fit="neck")
def _(p):
    """a cook's knotted neckerchief"""
    m, rim = stand_collar(0.12, 0.56, 0.62, y=1.02, gap=4, t=0.11, nu=18, nv=1)
    p.add(m, "trim", flat=0.94)
    p.add(crest_line(rim, 0.04, 5), "trim", flat=0.98)
    p.add(box(0, 0.98, -0.62, 0.20, 0.17, 0.13, 0.045), "trim", flat=0.98)
    for s in (-1, 1):
        S = plane((s * 0.02, 0.92, -0.655), (s, 0.0, 0), (0, 1, 0))
        q = [(0.0, 0.02), (0.10, 0.02), (0.30, -0.30), (0.14, -0.40), (0.02, -0.10)]
        S2 = plane((0, 0.92, -0.66), (-1, 0, 0), (0, 1, 0))
        p.add(sheet([(s * x, y) for x, y in q], S2, t=0.045, b=0.016, back=True), "trim", flat=0.92)


@p_("towel", "leg", sway="ribbon")
def _(p):
    """a folded cloth tucked in the waist"""
    S = plane((0.12, 1.0, -0.60), (-1, 0, 0), (0, 1, 0))
    p.add(sheet([(-0.17, 0.0), (0.17, 0.0), (0.19, -0.74), (-0.15, -0.70)], S, t=0.05, b=0.018, back=True), "main", flat=0.92)
    for y in (-0.54, -0.62):
        p.add(line([(-0.155, y), (0.18, y - 0.03)], S, w=0.018, t=0.010, off=0.048), "trim")


@p_("watch_chain", "torso")
def _(p):
    L = limb_rows("torso", 0.09)
    S = L.at("f")
    pts = [S(0.08, -0.16, 0.02), S(0.24, -0.34, 0.03), S(0.42, -0.40, 0.03), S(0.58, -0.34, 0.02)]
    p.add(tube(curve([tuple(q) for q in pts], 4), 0.017, 5), "metal")
    p.add(on(L, gem((0, 0, 0), 0.055, 0.055, 0.03, 8), "f", 0.24, -0.42, 0.02), "metal")


@p_("garter", "arm")
def _(p):
    p.add(band(0.24, 0.12, 0.5, 0.5, 0.085, b=0.016), "leather", flat=0.92)
    p.add(on(limb_rows("arm", 0.09), buckle(0.13, 0.13, 0.03, 0.028), "f", 0.1, 0.18), "metal")


# ── the old clothes ───────────────────────────────────────────────────────────
@p_("jeogori", "torso")
def _(p):
    """a hanbok's short jacket: it ends high, over a wide waistband; a curved collar with its white
    strip, and the long ribbon's bow"""
    L = limb_rows("torso", 0.085)
    p.add(shirt(0.055), "second", flat=0.9)
    p.add(shirt(0.085, y0=-0.16, rows=[(0.4, 0.0), (0.0, 0.03)]), "main", flat=0.9)
    F, B = L.at("f"), L.at("b")
    p.add(line([(-0.40, 0.99), (-0.05, 0.52), (0.16, 0.24)], F, w=0.075, t=0.032, b=0.012), "trim", flat=0.96)
    p.add(line([(0.40, 0.99), (0.16, 0.56), (-0.14, 0.20), (-0.30, -0.12)], F, w=0.085, t=0.046, b=0.016, off=0.010), "trim", flat=0.98)
    for s, P in ((1, [(0.33, 0.99), (0.10, 0.60)]), (-1, [(-0.33, 0.99), (-0.03, 0.60)])):
        p.add(line(P, F, w=0.028, t=0.022, off=0.046), "white", flat=1.0)
    p.add(line([(-0.40, 0.99), (0.0, 0.90), (0.40, 0.99)], B, w=0.07, t=0.03), "trim", flat=0.96)
    p.add(band(-0.10, -0.20, 1.0, 0.5, 0.125, b=0.014), "trim", flat=0.95)
    for k, y in enumerate((-0.40, -0.62, -0.84)):
        p.add(line([(-0.96, y), (0.96, y)], limb_rows("torso", 0.058).at("f"), w=0.010, t=0.010), "second", flat=0.76)


@p_("goreum", "torso")
def _(p):
    """the ribbon: one loop out to the side, two long ends down the front"""
    L = limb_rows("torso", 0.15)
    S = L.at("f")
    p.add(on(L, box(0, 0, -0.03, 0.15, 0.17, 0.09, 0.03), "f", -0.10, 0.20), "trim", flat=1.0)
    p.add(sheet([(-0.14, 0.26), (-0.14, 0.14), (-0.46, 0.02), (-0.56, 0.12), (-0.46, 0.26)], S, t=0.05, b=0.018), "trim", flat=0.95)
    p.add(sheet([(-0.17, 0.16), (-0.03, 0.16), (0.02, -0.96), (-0.20, -1.02)], S, t=0.028, b=0.010, off=0.010), "trim", flat=0.93)
    p.add(sheet([(-0.03, 0.16), (0.10, 0.14), (0.26, -0.70), (0.06, -0.78)], S, t=0.028, b=0.010, off=-0.008), "trim", flat=0.85)


@p_("gi", "torso")
def _(p):
    """a martial jacket: heavy cloth, thick quilted lapels crossing low, the slit skirt of it below
    the belt"""
    L = limb_rows("torso", 0.075)
    p.add(shirt(0.065, rows=[(0.2, 0.0), (-0.45, -0.02), (-0.62, 0.0), (-0.98, 0.045)]), "main", flat=0.88)
    F, B = L.at("f"), L.at("b")
    p.add(sheet([(-0.34, 0.98), (0.34, 0.98), (0.03, 0.18)], F, t=0.010, b=0.003, off=-0.008), "second", flat=0.95)
    p.add(line([(-0.44, 0.99), (0.02, 0.10), (0.34, -0.48)], F, w=0.095, t=0.034, b=0.014), "main", flat=0.99)
    p.add(line([(0.44, 0.99), (0.0, 0.10), (-0.36, -0.52), (-0.42, -0.98)], F, w=0.095, t=0.052, b=0.018, off=0.010), "main", flat=1.0)
    for s, o in ((-1, 0.030), (1, 0.058)):
        for d in (-0.045, 0.045):
            p.add(line([(s * 0.44 + d, 0.98), (d, 0.10)], F, w=0.009, t=0.008, off=o), "main", flat=0.72)
    p.add(line([(-0.44, 0.99), (0.0, 0.88), (0.44, 0.99)], B, w=0.08, t=0.034), "main", flat=0.99)
    for s in (-1, 1):
        p.add(line([(s * 0.95, -0.70), (s * 0.93, -1.0)], F, w=0.018, t=0.014), "main", flat=0.65)


@p_("obi", "torso")
def _(p):
    """a cloth belt, wound twice, its square knot"""
    p.add(band(-0.50, -0.61, 1.0, 0.5, 0.115, b=0.025), "main", flat=0.95)
    p.add(band(-0.58, -0.70, 1.0, 0.5, 0.125, b=0.025), "main", flat=0.99)
    p.add(box(0, -0.60, -0.70, 0.24, 0.20, 0.13, 0.045), "main", flat=1.0)
    p.add(box(0, -0.60, -0.76, 0.09, 0.22, 0.05, 0.018), "main", flat=0.9)


@p_("obi_end", "leg", sway="ribbon")
def _(p):
    """its hanging end, stitched and striped"""
    S = plane((-0.40, 1.42, -0.70), (-1, 0, 0), (0, 1, 0))
    p.add(sheet([(-0.03, 0.02), (0.10, 0.02), (0.04, -0.86), (-0.12, -0.84)], S, t=0.05, b=0.018, back=True), "main", flat=0.93)
    for y in (-0.62, -0.70):
        p.add(line([(-0.095, y), (0.045, y - 0.01)], S, w=0.022, t=0.012, off=0.046), "trim")


# ── a Hunter's working clothes ────────────────────────────────────────────────
@p_("side_panel", "torso")
def _(p):
    """a jacket that closes over to one side: a slab of the other colour edged and toggled"""
    L = limb_rows("torso", 0.062)
    S = L.at("f")
    q = [(-0.30, 0.98), (0.52, 0.98), (0.80, 0.62), (0.62, -0.10), (0.70, -0.98), (0.10, -0.98), (-0.12, 0.10)]
    p.add(sheet(q, S, t=0.034, b=0.013), "main", flat=0.93)
    p.add(line([(0.50, 0.96), (0.77, 0.62), (0.60, -0.10), (0.67, -0.96)], S, w=0.026, t=0.018, off=0.030), "trim", flat=0.98)
    for u, v in ((0.68, 0.50), (0.61, 0.18), (0.59, -0.14)):
        p.add(on(L, box(0, 0, -0.03, 0.17, 0.045, 0.045, 0.014), "f", u - 0.06, v, 0.03), "metal")


@p_("radio", "torso")
def _(p):
    """a radio clipped at the shoulder, its wire going round"""
    L = limb_rows("torso", 0.05)
    p.add(on(L, box(0, 0, -0.06, 0.17, 0.30, 0.12, 0.03), "f", 0.66, 0.60), "dark", flat=0.98)
    p.add(on(L, box(0.04, 0.26, -0.06, 0.035, 0.26, 0.035, 0.010), "f", 0.66, 0.60), "dark")
    p.add(on(L, box(0, -0.03, -0.125, 0.10, 0.10, 0.012, 0.004), "f", 0.66, 0.60), "trim")
    S = L.at("f")
    p.add(tube(curve([tuple(S(0.60, 0.46, 0.06)), tuple(S(0.44, 0.30, 0.05)), tuple(S(0.34, 0.62, 0.05)), tuple(S(0.30, 0.98, 0.03))], 5), 0.016, 4), "dark")


@p_("elbow", "arm")
def _(p):
    """a hard elbow pad on its strap"""
    p.add(band(0.10, 0.00, 0.5, 0.5, 0.080, b=0.016), "leather", flat=0.9)
    L = limb_rows("arm", 0.085)
    q = [(-0.30, 0.16), (-0.20, 0.30), (0.20, 0.30), (0.30, 0.16), (0.30, -0.12), (0.0, -0.26), (-0.30, -0.12)]
    p.add(sheet(q, L.at("r"), t=0.075, b=0.030, off=0.0), "main", flat=0.96)
    p.add(line([(-0.16, 0.10), (0.0, -0.04), (0.16, 0.10)], L.at("r"), w=0.026, t=0.018, off=0.070), "trim")


@p_("lamellar_arm", "arm")
def _(p):
    """three rows of small plates hanging over the shoulder"""
    L = limb_rows("arm", 0.075)
    p.add(band(1.05, 0.86, 0.5, 0.5, 0.115, b=0.03), "trim", flat=0.95)
    for k in range(3):
        y1 = 0.90 - k * 0.27
        for a in "frb":
            S = L.at(a)
            w = 0.96 / 3
            for i in range(3):
                x = -0.48 + w * (i + 0.5)
                p.add(sheet([(x - w * 0.47, y1), (x - w * 0.47, y1 - 0.22), (x, y1 - 0.32), (x + w * 0.47, y1 - 0.22), (x + w * 0.47, y1)], S, t=0.045, b=0.016, off=0.016 * (3 - k)), "metal" if k % 2 == 0 else "main", flat=0.9)


@p_("chest_laces", "torso")
def _(p):
    """a leather jerkin's thong laced up the front"""
    L = limb_rows("torso", 0.075)
    S = L.at("f")
    ys = [0.62, 0.40, 0.18, -0.04]
    for a, b in zip(ys, ys[1:]):
        for s in (-1, 1):
            p.add(line([(s * 0.20, a), (-s * 0.20, b)], S, w=0.022, t=0.022, step=None), "leather")
    for y in ys:
        for s in (-1, 1):
            p.add(on(L, gem((0, 0, 0), 0.036, 0.036, 0.02, 6), "f", s * 0.21, y, 0.01), "metal")
    p.add(tube([S(-0.20, -0.04, 0.02), S(-0.12, -0.24, 0.03), S(-0.16, -0.40, 0.02)], 0.020, 4), "leather")
    p.add(tube([S(0.20, -0.04, 0.02), S(0.10, -0.20, 0.03), S(0.12, -0.34, 0.02)], 0.020, 4), "leather")


# ── below the waist ───────────────────────────────────────────────────────────
@p_("turnup", "leg")
def _(p):
    """jeans rolled at the ankle, the pale inside showing"""
    p.add(band(-0.40, -0.62, 0.5, 0.5, 0.085, b=0.028), "trim", flat=0.94)
    p.add(line([(0.0, -0.42), (0.0, -0.60)], limb_rows("leg", 0.088).at("r"), w=0.020, t=0.012), "second")


@p_("crease", "leg")
def _(p):
    """pressed trousers: the crease down the front and back, a turned hem"""
    L = limb_rows("leg", 0.034)
    for a in "fb":
        p.add(line([(0.0, 0.92), (0.0, -0.58)], L.at(a), w=0.020, t=0.020, b=0.012), "main", flat=1.0)
    p.add(line([(-0.02, 0.86), (0.10, 0.58)], L.at("r"), w=0.016, t=0.012), "main", flat=0.7)
    p.add(band(-0.50, -0.62, 0.5, 0.5, 0.048, b=0.014), "main", flat=0.94)


@p_("cord", "torso")
def _(p):
    """a uniform's braided cord: from under the left shoulder tab to the middle button, twice"""
    L = limb_rows("torso", 0.075)
    S = L.at("f")
    for dip, end in ((0.10, (0.03, 0.52)), (0.34, (0.03, 0.30))):
        pts = [S(0.86, 0.97, 0.02), S(0.62, 0.62 - dip, 0.03), S(0.30, 0.50 - dip, 0.03), S(*end, 0.02)]
        p.add(tube(curve([tuple(q) for q in pts], 5), 0.030, 6), "trim", flat=0.98)
    p.add(tube([S(0.03, 0.30, 0.03), S(0.05, 0.12, 0.03)], 0.034, 6, radii=[0.7, 1.2]), "metal")
    p.add(on(L, gem((0, 0, 0), 0.055, 0.055, 0.035, 8), "f", 0.03, 0.52, 0.02), "metal")


@p_("shoulder_tab", "arm")
def _(p):
    q = [(-0.40, -0.19), (0.36, -0.19), (0.50, 0.0), (0.36, 0.19), (-0.40, 0.19)]
    S = plane((0, 1.05, 0), (1, 0, 0), (0, 0, -1))
    p.add(sheet(q, S, t=0.05, b=0.018), "main", flat=0.97)
    p.add(border(q, S, w=0.035, t=0.014, b=0.005, off=0.048), "trim")
    p.add(gem((-0.24, 1.115, 0), 0.05, 0.03, 0.05, 6), "metal")


@p_("baji", "leg")
def _(p):
    """hanbok trousers: full as a balloon, drawn in and tied at the ankle"""
    p.add(trousers(-0.40, 0.05, rows=[(0.6, 0.03), (0.15, 0.115), (-0.12, 0.125), (-0.30, 0.07)]), "main", flat=0.88)
    L = limb_rows("leg", 0.12)
    for a in "fbr":
        for x in (-0.26, 0.0, 0.26):
            p.add(line([(x * 0.8, -0.38), (x, -0.14)], L.at(a), w=0.020, t=0.014, off=-0.02, taper=[1, 0.2]), "main", flat=0.74)
    p.add(band(-0.38, -0.50, 0.5, 0.5, 0.085, b=0.024), "trim", flat=0.96)
    p.add(trousers(-0.62, 0.035, rows=[(-0.55, 0.0)], top=-0.44), "main", flat=0.82)
    S = limb_rows("leg", 0.10).at("f")
    p.add(on(limb_rows("leg", 0.10), box(0, 0, -0.02, 0.11, 0.12, 0.07, 0.025), "f", 0.26, -0.44), "trim", flat=1.0)
    for s, q in ((1, [(0.28, -0.42), (0.44, -0.30), (0.48, -0.42)]), (-1, [(0.24, -0.46), (0.16, -0.68), (0.06, -0.62)])):
        p.add(sheet(q, S, t=0.035, b=0.012, off=0.01), "trim", flat=0.93)


@p_("flare", "leg")
def _(p):
    """wide trousers: they fall straight from the hip and open out over the shoe, one sharp crease"""
    p.add(trousers(-0.80, 0.035, rows=[(0.4, 0.02), (-0.1, 0.06), (-0.5, 0.11)], r=0.12), "main", flat=0.88)
    W = Limb([(1.0, 0.535, 0.535), (0.4, 0.555, 0.555), (-0.1, 0.595, 0.595), (-0.5, 0.645, 0.645), (-0.80, 0.68, 0.68)])
    for a in "fb":
        p.add(line([(0.0, 0.90), (0.0, -0.76)], W.at(a), w=0.024, t=0.022, b=0.014, off=-0.004), "main", flat=1.0)
    p.add(line([(0.0, 0.90), (0.0, -0.76)], W.at("r"), w=0.030, t=0.014, off=-0.002), "trim", flat=0.95)


# ── shoes ─────────────────────────────────────────────────────────────────────
@p_("runner", "leg")
def _(p):
    """a running shoe: a thick wedge of a sole that kicks up at the heel, a knitted upper"""
    up, so = boot_foot(-0.66, 0.045, toe=0.13, sole=0.20)
    p.add(up, "main", flat=0.92)
    p.add(so, "second", flat=0.98)
    L = limb_rows("leg", 0.06)
    p.add(box(0, -0.86, 0.50, 0.98, 0.20, 0.20, 0.06), "second", flat=0.96)
    for a, d in (("r", 1), ("l", -1)):
        S = L.at(a)
        p.add(line([(-d * 0.52, -0.84), (0.0, -0.70), (d * 0.40, -0.80)], S, w=0.040, t=0.020, taper=[0.3, 1, 0.5]), "trim", flat=0.98)
        p.add(line([(-d * 0.10, -0.68), (-d * 0.26, -0.86)], S, w=0.030, t=0.018), "trim", flat=0.98)
    for k in range(3):
        p.add(box(0, -0.69 - 0.035 * k, -0.55 - 0.055 * k, 0.40, 0.030, 0.05, 0.010), "trim")


@p_("loafer", "leg")
def _(p):
    """a loafer: bare at the instep, a saddle and a tassel over a thin sole"""
    up, so = boot_foot(-0.74, 0.035, toe=0.12, sole=0.10)
    p.add(up, "main", flat=0.92)
    p.add(so, "dark", flat=0.95)
    p.add(box(0, -0.79, -0.58, 0.98, 0.05, 0.13, 0.02), "main", flat=1.0)
    p.add(box(0, -0.765, -0.585, 0.30, 0.045, 0.15, 0.015), "metal")


@p_("geta", "leg")
def _(p):
    """a wooden clog on its two teeth"""
    p.add(box(0, -0.80, -0.05, 1.02, 0.09, 1.22, 0.025), "main", flat=0.95)
    for z in (-0.34, 0.26):
        p.add(box(0, -0.92, z, 0.98, 0.16, 0.15, 0.02), "main", flat=0.85)
    p.add(band(-0.60, -0.76, 0.5, 0.5, 0.03, b=0.012), "second", flat=0.98)
    for s in (-1, 1):
        p.add(tube([(0, -0.755, -0.57), (s * 0.30, -0.60, -0.555), (s * 0.535, -0.70, -0.1)], 0.045, 5), "trim")


@p_("work_boot", "leg")
def _(p):
    """a work boot's stitched toe cap, padded collar and thick welt (over w_boot)"""
    p.add(band(-0.22, -0.34, 0.5, 0.5, 0.115, b=0.04), "main", flat=0.98)
    p.add(box(0, -0.83, -0.64, 0.90, 0.16, 0.16, 0.05), "trim", flat=0.95)
